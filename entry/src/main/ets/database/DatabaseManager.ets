import { relationalStore } from '@kit.ArkData';
import { common } from '@kit.AbilityKit';
import { BusinessError } from '@kit.BasicServicesKit';
import { Member, MemberRequest, MemberRole } from '../model/Member';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { AccountType, PasswordRecord, PasswordRecordRequest } from '../model/PasswordRecord';


export class DatabaseManager {
  private static store: relationalStore.RdbStore | undefined = undefined;
  // 数据库配置
  private static readonly STORE_CONFIG: relationalStore.StoreConfig = {
    name: 'MeowMeowPass.db',
    securityLevel: relationalStore.SecurityLevel.S3 // S3 级别，适合存储密码类敏感数据
  };
  private static readonly SQL_CREATE_TABLE: string = `
    CREATE TABLE IF NOT EXISTS members (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      role TEXT NOT NULL,
      remark TEXT,
      passwordCount INTEGER DEFAULT 0,
      avatar TEXT,
      themeColor TEXT
    )`;
  private static readonly SQL_CREATE_PASSWORDS: string = `
    CREATE TABLE IF NOT EXISTS passwords (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      member_id INTEGER NOT NULL,
      title TEXT NOT NULL,
      web_url TEXT,
      account TEXT,
      account_type TEXT,
      user_name TEXT,
      password_enc TEXT NOT NULL,
      notes TEXT,
      create_time INTEGER,
      update_time INTEGER,
      is_favorite INTEGER DEFAULT 0,
      FOREIGN KEY (member_id) REFERENCES members (id) ON DELETE CASCADE
    )`;
  // 1. 当插入新密码时，对应成员的计数 +1
  private static readonly TRIGGER_INSERT_PASSWORD: string = `
    CREATE TRIGGER IF NOT EXISTS count_insert_password
    AFTER INSERT ON passwords
    BEGIN
      UPDATE members SET passwordCount = passwordCount + 1 WHERE id = NEW.member_id;
    END;`;
  // 2. 当删除密码时，对应成员的计数 -1
  private static readonly TRIGGER_DELETE_PASSWORD: string = `
  CREATE TRIGGER IF NOT EXISTS count_delete_password
  AFTER DELETE ON passwords
  BEGIN
    UPDATE members SET passwordCount = passwordCount - 1 WHERE id = OLD.member_id;
  END;`;

  // 初始化数据库并创建成员表
  static async init(context: common.Context) {
    if (DatabaseManager.store) {
      return;
    }
    try {
      DatabaseManager.store = await relationalStore.getRdbStore(context, DatabaseManager.STORE_CONFIG);
      await DatabaseManager.store.executeSql(DatabaseManager.SQL_CREATE_TABLE);
      await DatabaseManager.store.executeSql(DatabaseManager.SQL_CREATE_PASSWORDS);

      // 执行触发器
      await DatabaseManager.store.executeSql(DatabaseManager.TRIGGER_INSERT_PASSWORD);
      await DatabaseManager.store.executeSql(DatabaseManager.TRIGGER_DELETE_PASSWORD);
      console.info('数据库初始化成功');
    } catch (err) {
      console.error(`数据库初始化失败: ${(err as BusinessError).message}`);
    }
  }

  // 获取 Store 实例
  static getStore(): relationalStore.RdbStore {
    return DatabaseManager.store!;
  }

  // 成员
  // 成员 增
  static async insertMember(request: MemberRequest): Promise<number> {
    const store = DatabaseManager.getStore();
    const valueBucket: relationalStore.ValuesBucket = {
      'role': request.role,
      'remark': request.remark,
      'avatar': request.avatar,
      'passwordCount': 0,
      'themeColor': request.themeColor
    };

    return await store.insert('members', valueBucket);
  }

  // 成员 删
  static async deleteMember(id: number): Promise<void> {
    const store = DatabaseManager.getStore();
    let predicates = new relationalStore.RdbPredicates('members');
    predicates.equalTo('id', id);
    await store.delete(predicates);
  }

  // 成员 改
  // 成员 改
  static async updateMember(
    id: number,
    request: Partial<MemberRequest>
  ): Promise<void> {
    const store = DatabaseManager.getStore();

    const valueBucket: relationalStore.ValuesBucket = {};

    if (request.role !== undefined) {
      valueBucket['role'] = request.role;
    }
    if (request.remark !== undefined) {
      valueBucket['remark'] = request.remark;
    }
    if (request.avatar !== undefined) {
      valueBucket['avatar'] = request.avatar;
    }
    if (request.themeColor !== undefined) {
      valueBucket['themeColor'] = request.themeColor;
    }

    if (Object.keys(valueBucket).length === 0) {
      return;
    }

    let predicates = new relationalStore.RdbPredicates('members');
    predicates.equalTo('id', id);

    await store.update(valueBucket, predicates);
  }

  // 成员 查
  static async queryAllMembers(): Promise<Member[]> {
    const store = DatabaseManager.getStore();

    // 务实方案：不再直接 SELECT *，而是用子查询实时计算总数
    // 这样即便触发器没跑完，由于查询是在同一个数据库连接里，它能读到最新的 count
    const sql = `
    SELECT
      m.*,
      (SELECT COUNT(*) FROM passwords WHERE member_id = m.id) as realCount
    FROM members m
    ORDER BY m.id DESC`;

    let resultSet = await store.querySql(sql);
    let result: Member[] = [];

    while (resultSet.goToNextRow()) {
      result.push({
        id: resultSet.getLong(resultSet.getColumnIndex('id')).toString(),
        role: resultSet.getString(resultSet.getColumnIndex('role')) as MemberRole,
        remark: resultSet.getString(resultSet.getColumnIndex('remark')),
        // 【关键点】这里改读 realCount，绕过触发器同步延迟
        passwordCount: resultSet.getLong(resultSet.getColumnIndex('realCount')),
        avatar: resultSet.getString(resultSet.getColumnIndex('avatar')),
        themeColor: resultSet.getString(resultSet.getColumnIndex('themeColor'))
      });
    }
    resultSet.close();
    return result;
  }

  // 成员 查 按ID
  static async queryMemberById(id: number): Promise<Member | null> {
    const store = DatabaseManager.getStore();

    const sql = `
    SELECT
      m.*,
      (SELECT COUNT(*) FROM passwords WHERE member_id = m.id) as realCount
    FROM members m
    WHERE m.id = ?
    LIMIT 1
  `;

    let resultSet = await store.querySql(sql, [id]);

    try {
      if (resultSet.goToFirstRow()) {
        return {
          id: resultSet.getLong(resultSet.getColumnIndex('id')).toString(),
          role: resultSet.getString(resultSet.getColumnIndex('role')) as MemberRole,
          remark: resultSet.getString(resultSet.getColumnIndex('remark')),
          passwordCount: resultSet.getLong(resultSet.getColumnIndex('realCount')),
          avatar: resultSet.getString(resultSet.getColumnIndex('avatar')),
          themeColor: resultSet.getString(resultSet.getColumnIndex('themeColor'))
        };
      }
      return null;
    } finally {
      resultSet.close();
    }
  }

  // 密码 增
  static async insertPassword(request: PasswordRecordRequest): Promise<number> {
    const store = DatabaseManager.getStore();
    const now = Date.now();
    const valueBucket: relationalStore.ValuesBucket = {
      'member_id': request.memberId,
      'title': request.title,
      'web_url': request.webURL,
      'account': request.account,
      'account_type': request.accountType,
      'user_name': request.userName,
      'password_enc': request.passwordEnc,
      'notes': request.notes,
      'create_time': now,
      'update_time': now,
      'is_favorite': request.isFavorite
    };
    return await store.insert('passwords', valueBucket);
  }

  // 密码 删 按照ID
  static async deletePassword(id: number): Promise<void> {
    const store = DatabaseManager.getStore();
    let predicates = new relationalStore.RdbPredicates('passwords');
    predicates.equalTo('id', id);
    await store.delete(predicates);
  }

  // 密码 删 按成员ID 最好不调用
  private static async deletePasswordByMember(memberId: number): Promise<void> {
    const store = DatabaseManager.getStore();
    let predicates = new relationalStore.RdbPredicates('passwords');
    predicates.equalTo('member_id', memberId);
    await store.delete(predicates);
  }

  // 密码 改
  static async updatePassword(
    id: number,
    request: Partial<PasswordRecordRequest>
  ): Promise<void> {
    const store = DatabaseManager.getStore();
    const valueBucket: relationalStore.ValuesBucket = {};

    if (request.title !== undefined) {
      valueBucket['title'] = request.title;
    }
    if (request.webURL !== undefined) {
      valueBucket['web_url'] = request.webURL;
    }
    if (request.account !== undefined) {
      valueBucket['account'] = request.account;
    }
    if (request.accountType !== undefined) {
      valueBucket['account_type'] = request.accountType;
    }
    if (request.userName !== undefined) {
      valueBucket['user_name'] = request.userName;
    }
    if (request.passwordEnc !== undefined) {
      valueBucket['password_enc'] = request.passwordEnc;
    }
    if (request.notes !== undefined) {
      valueBucket['notes'] = request.notes;
    }
    if (request.isFavorite !== undefined) {
      valueBucket['is_favorite'] = request.isFavorite;
    }

    valueBucket['update_time'] = Date.now();

    let predicates = new relationalStore.RdbPredicates('passwords');
    predicates.equalTo('id', id);

    await store.update(valueBucket, predicates);
  }

  // 密码 改 切换收藏状态
  static async toggleFavorite(id: number, currentStatus: number): Promise<void> {
    const store = DatabaseManager.getStore();
    const newStatus = currentStatus == 1 ? 0 : 1; // 0变1, 1变0
    const valueBucket: relationalStore.ValuesBucket = {
      'is_favorite': newStatus,
      'update_time': Date.now()
    };
    let predicates = new relationalStore.RdbPredicates('passwords');
    predicates.equalTo('id', id);
    await store.update(valueBucket, predicates);
  }

  // 密码 查 按member
  static async queryPasswordsByMember(memberId: number): Promise<PasswordRecord[]> {
    const store = DatabaseManager.getStore();
    // 1. 构建谓词：指定表名
    let predicates = new relationalStore.RdbPredicates('passwords');
    // 2. 筛选条件：member_id 等于 传入的 ID
    // 务实提示：数据库存的是数字，这里强制转一下
    predicates.equalTo('member_id', memberId);
    // 3. 排序：收藏的置顶 (is_favorite 降序)，然后按创建时间倒序
    predicates.orderByDesc('is_favorite');
    predicates.orderByDesc('create_time');
    // 4. 执行查询
    let resultSet = await store.query(predicates);
    let result: PasswordRecord[] = [];

    try {
      // 5. 遍历结果集
      while (resultSet.goToNextRow()) {
        const record: PasswordRecord = {
          id: resultSet.getLong(resultSet.getColumnIndex('id')),
          memberId: resultSet.getLong(resultSet.getColumnIndex('member_id')),
          title: resultSet.getString(resultSet.getColumnIndex('title')),
          webURL: resultSet.getString(resultSet.getColumnIndex('web_url')),
          account: resultSet.getString(resultSet.getColumnIndex('account')),
          // 强制转换为枚举类型
          accountType: resultSet.getString(resultSet.getColumnIndex('account_type')) as AccountType,
          userName: resultSet.getString(resultSet.getColumnIndex('user_name')),
          passwordEnc: resultSet.getString(resultSet.getColumnIndex('password_enc')),
          notes: resultSet.getString(resultSet.getColumnIndex('notes')),
          createTime: resultSet.getLong(resultSet.getColumnIndex('create_time')),
          updateTime: resultSet.getLong(resultSet.getColumnIndex('update_time')),
          isFavorite: resultSet.getLong(resultSet.getColumnIndex('is_favorite'))
        };
        result.push(record);
      }
    } catch (err) {
      console.error(`查询失败: ${JSON.stringify(err)}`);
    } finally {
      // 6. 关闭结果集
      resultSet.close();
    }
    return result;
  }

  // 密码 单条查
  static async queryPasswordById(id: number): Promise<PasswordRecord | null> {
    const store = DatabaseManager.getStore();
    let predicates = new relationalStore.RdbPredicates('passwords');
    predicates.equalTo('id', id);

    let resultSet = await store.query(predicates);

    try {
      if (resultSet.goToFirstRow()) {
        return {
          id: resultSet.getLong(resultSet.getColumnIndex('id')),
          memberId: resultSet.getLong(resultSet.getColumnIndex('member_id')),
          title: resultSet.getString(resultSet.getColumnIndex('title')),
          webURL: resultSet.getString(resultSet.getColumnIndex('web_url')),
          account: resultSet.getString(resultSet.getColumnIndex('account')),
          accountType: resultSet.getString(resultSet.getColumnIndex('account_type')) as AccountType,
          userName: resultSet.getString(resultSet.getColumnIndex('user_name')),
          passwordEnc: resultSet.getString(resultSet.getColumnIndex('password_enc')),
          notes: resultSet.getString(resultSet.getColumnIndex('notes')),
          createTime: resultSet.getLong(resultSet.getColumnIndex('create_time')),
          updateTime: resultSet.getLong(resultSet.getColumnIndex('update_time')),
          isFavorite: resultSet.getLong(resultSet.getColumnIndex('is_favorite'))
        };
      }
      return null;
    } finally {
      resultSet.close();
    }
  }
}