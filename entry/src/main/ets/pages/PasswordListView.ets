import { Member } from '../model/Member';
import { PasswordRecord, AccountType, CATEGORY_OPTIONS, CategoryOption } from '../model/PasswordRecord';
import { DatabaseManager } from '../database/DatabaseManager';
import { RouteParam } from '../model/RouteParam';
import { promptAction } from '@kit.ArkUI';
import { PasswordDetailDialog } from './PasswordDetailDialog';
import { emitter } from '@kit.BasicServicesKit';
import { EVENT_ABILITY_ON_BACKGROUND, EVENT_PASSWORD_CHANGED } from '../model/Event';
import { VibratorUtil } from '../utils/VibratorUtil';

class PasswordDataSource implements IDataSource {
  private records: PasswordRecord[] = [];
  private listeners: DataChangeListener[] = [];

  totalCount(): number {
    return this.records.length;
  }

  getData(index: number): PasswordRecord {
    return this.records[index];
  }

  registerDataChangeListener(listener: DataChangeListener): void {
    if (!this.listeners.includes(listener)) {
      this.listeners.push(listener);
    }
  }

  unregisterDataChangeListener(listener: DataChangeListener): void {
    const index: number = this.listeners.indexOf(listener);
    if (index >= 0) {
      this.listeners.splice(index, 1);
    }
  }

  reload(records: PasswordRecord[]): void {
    this.records = records;
    this.listeners.forEach((listener: DataChangeListener) => listener.onDataReloaded());
  }
}

@Component
export struct PasswordListView {
  @Consume('pageStack') pageStack: NavPathStack;
  @StorageProp('statusBarHeight') statusBarHeight: number = 0;
  // 核心数据
  member: Member | undefined = undefined;
  @State @Watch('refreshPasswordList') passwords: PasswordRecord[] = [];
  @State isSearching: boolean = false; // 控制是否处于搜索模式
  @State @Watch('refreshPasswordList') searchText: string = '';
  @State selectedRecord: PasswordRecord | undefined = undefined;
  @State @Watch('refreshPasswordList') filterCategory: string | null = "全部"; // 当前选中的分类筛选

  private passwordSource: PasswordDataSource = new PasswordDataSource();

  private refreshPasswordList(): void {
    this.passwordSource.reload(this.getFilteredPasswords());
  }

  // 页面加载时查询数据
  aboutToAppear() {
    // this.loadPasswords();
    emitter.on({ eventId: EVENT_ABILITY_ON_BACKGROUND }, () => {
      this.dialogController?.close();
      this.selectedRecord = undefined;
    });
    emitter.on({ eventId: EVENT_PASSWORD_CHANGED }, () => {
      console.info('接收到刷新通知');
      // 稍微给数据库一点缓冲时间
      setTimeout(() => {
        this.loadPasswords();
      }, 50);
    });
  }

  private mapStringToType(value: string | null): AccountType | null {
    switch (value) {
      case "未分类":
        return AccountType.DEFAULT;
      case '社交/资讯':
        return AccountType.SOCIAL_OR_NEWS;
      case '网页/邮箱':
        return AccountType.WEB_OR_EMAIL;
      case '金融/支付':
        return AccountType.BANK_OR_PAY;
      case '购物/生活':
        return AccountType.SHOPPING_OR_LIFE;
      case '工作/商务':
        return AccountType.WORK_OR_BUSINESS;
      case '教育/学习':
        return AccountType.EDU_OR_STUDENT;
      case '影音/娱乐':
        return AccountType.MEDIA_OR_ENT;
      case '出行/旅游':
        return AccountType.TRAVEL_OR_NAV;
      case '健康/医疗':
        return AccountType.MEDICAL_OR_HEALTH;
      case '创作/设计':
        return AccountType.CREATIVE_OR_DESIGN;
      case '全部':
      default:
        return null; // 返回 null 代表不进行类别过滤
    }
  }

  private getCurrentIcon(): Resource {
    const opt = CATEGORY_OPTIONS.find(o => o.value === this.filterCategory);
    return opt ? opt.icon : $r('sys.symbol.square_grid_2x2');
  }

  // 使用计算属性来获取过滤后的列表，这样 UI 会自动响应 searchText 的变化
  // 增强版的过滤逻辑
  getFilteredPasswords(): PasswordRecord[] {
    let list = this.passwords;

    // A. 分类筛选
    const targetType = this.mapStringToType(this.filterCategory);
    if (targetType !== null) {
      list = list.filter(item => item.accountType === targetType);
    }

    // B. 搜索词筛选
    if (this.searchText.trim()) {
      const keyword = this.searchText.toLowerCase();
      list = list.filter(item =>
      item.title.toLowerCase().includes(keyword) ||
      item.account.toLowerCase().includes(keyword) ||
        (item.notes && item.notes.toLowerCase().includes(keyword))
      );
    }
    return list;
  }

  async loadPasswords() {
    console.info("触发loadPasswords函数")
    if (this.member) {
      // 这里传入 memberId 的数字类型
      this.passwords = [...await DatabaseManager.queryPasswordsByMember(Number(this.member.id))];
      // this.refreshTrigger++;
    }
  }

  // 二次确认删除
  confirmDelete(item: PasswordRecord) {
    promptAction.showDialog({
      title: '确认删除',
      message: `确定要删除“${item.title}”吗？此操作将不可撤销。`,
      buttons: [
        { text: '取消', color: '#000000' },
        { text: '删除', color: '#FF0000' }
      ]
    }).then(async data => {
      if (data.index === 1) {
        await DatabaseManager.deletePassword(item.id);
        this.loadPasswords();
      }
    });
  }

  dialogController: CustomDialogController | null = new CustomDialogController({
    builder: PasswordDetailDialog({ record: this.selectedRecord }),
    alignment: DialogAlignment.Center,
    customStyle: true
  });

  @Builder
  SwipeActions(item: PasswordRecord) {
    Row() {
      // 1. 置顶/收藏按钮 (黄底白图标)
      Button() {
        // 使用置顶图标 (arrow_up_to_line)
        SymbolGlyph(item.isFavorite ? $r('sys.symbol.arrow_up_to_line_slash') : $r('sys.symbol.arrow_up_to_line'))
          .fontSize(24)
          .fontColor([Color.White])
          .fontWeight(FontWeight.Medium)
      }
      .type(ButtonType.Circle)
      .backgroundColor('#FFC107') // 明亮的黄色
      .width(44)
      .height(44)
      .margin({ left: 12 }) // 按钮间的间距
      .onClick(async () => {
        await DatabaseManager.toggleFavorite(item.id, item.isFavorite);
        this.loadPasswords();
      })

      // 2. 编辑按钮 (蓝底白图标)
      Button() {
        SymbolGlyph($r('sys.symbol.square_and_pencil'))
          .fontSize(24)
          .fontColor([Color.White])
          .fontWeight(FontWeight.Medium)
      }
      .type(ButtonType.Circle)
      .backgroundColor($r('app.color.huawei_classical_blue')) // 华为经典蓝
      .width(44)
      .height(44)
      .margin({ left: 12 })
      .onClick(() => {
        this.pageStack.pushPathByName('ModifyPassword', item);
      })

      // 3. 删除按钮 (红底白图标)
      Button() {
        SymbolGlyph($r('sys.symbol.trash'))
          .fontSize(24)
          .fontColor([Color.White])
          .fontWeight(FontWeight.Medium)
      }
      .type(ButtonType.Circle)
      .backgroundColor('#F44336') // 警示红
      .width(44)
      .height(44)
      .margin({ left: 12, right: 12 }) // 最后一个按钮右边也留点空隙
      .onClick(() => {
        this.confirmDelete(item);
      })
    }
    .justifyContent(FlexAlign.End) // 按钮向右靠齐
    .height('100%') // 这里的 Row 会撑满整个 ListItem 的高度，但里面的按钮是居中的
  }

  // 菜单构造器：专门负责弹出的那一张表
  @Builder
  CategoryMenuBuilder() {
    Menu() {
      ForEach(CATEGORY_OPTIONS, (item: CategoryOption) => {
        MenuItem({
          startIcon: item.icon,
          content: item.value,
        })
          .backgroundColor(this.filterCategory === item.value ? '#1A007DFF' : Color.Transparent)
          // 2. 设置文字颜色：选中时加粗并变蓝
          .contentFont({
            size: 16,
            weight: this.filterCategory === item.value ? FontWeight.Bold : FontWeight.Regular
          })
          .contentFontColor(this.filterCategory === item.value ? $r('app.color.huawei_classical_blue') : $r('app.color.text_color_black'))
          .onClick(() => {
            VibratorUtil.triggerSharp(); // 震动反馈
            this.filterCategory = item.value;
            console.info(`已切换分类到: ${this.filterCategory}`);
          })

      })
    }
  }

  build() {
    NavDestination() {
      Column() {
        // --- 1. 自定义标题行 ---
        Row() {
          if (!this.isSearching) {
            Text(`${this.member?.remark}的密码本`)
              .fontSize(22)
              .fontWeight(FontWeight.Bold)
              .layoutWeight(1)
              .animation({ duration: 300, curve: Curve.FastOutSlowIn })
          } else {
            // 搜索状态：显示搜索组件
            Search({ value: this.searchText, placeholder: '搜索标题、账号或备注...' })
              .height(40)
              .layoutWeight(1)
              .maxFontSize(18)
              .defaultFocus(true)
              .backgroundColor($r('app.color.item_background_color'))
              .onChange((value: string) => {
                this.searchText = value;
              })
              .onDisAppear(() => {
                this.searchText = '';
                this.isSearching = false;
              })
              // .padding({ right: 10 })
              .margin({ right: 10 })
              // .onCancel(() => {
              //   this.isSearching = false;
              //   this.searchText = '';
              // })
              .transition(TransitionEffect.OPACITY.combine(TransitionEffect.move(TransitionEdge.END)))
          }
          // 按钮组
          Row({ space: 15 }) {
            SymbolGlyph(this.isSearching ? $r('sys.symbol.xmark') : $r('sys.symbol.magnifyingglass')) // 搜索
              .fontSize(24)
              .fontWeight(FontWeight.Medium)
              .fontColor([$r('app.color.text_color_black')])
              .onClick(() => {
                this.isSearching = !this.isSearching;
                this.searchText = '';
              })

            // --- 标题栏中的筛选部分 ---
            SymbolGlyph(this.getCurrentIcon())
              .fontSize(24)
              .fontColor([$r('app.color.text_color_black')])
              .fontWeight(FontWeight.Medium)
              // 绑定菜单：点击图标即触发
              .bindMenu(this.CategoryMenuBuilder())
              .margin({ right: 5 })
              // .padding({ left: 8, right: 4 })
              // .backgroundColor('#EDEFEF') // 给整个组合加一个浅色微醺背景
              .borderRadius(20) // 胶囊形状

            SymbolGlyph($r('sys.symbol.plus')) // 添加
              .fontSize(24)
              .fontWeight(FontWeight.Medium)
              .fontColor([$r('app.color.huawei_classical_blue')])
              .onClick(() => {
                // 跳转到添加密码页，带上 memberId
                let param: RouteParam = { memberId: this.member?.id ?? '' };
                this.pageStack.pushPathByName('AddPassword', param);
              })
          }
        }
        .width('100%')
        .height(70)
        .padding({
          left: 20,
          right: 20,
          top: 10,
          bottom: 20
        })

        // --- 2. 密码列表 ---
        if (this.passwords.length > 0) {
          List({ space: 12 }) {
            LazyForEach(this.passwordSource, (item: PasswordRecord) => {
              ListItem() {
                PasswordItemCard({ record: item })
              }.swipeAction({ end: this.SwipeActions(item) })
              .onClick(() => {
                this.selectedRecord = item;
                this.dialogController?.open();
              })
            }, (item: PasswordRecord): string => `${item.id}|${item.updateTime}`)
          }
          .width('100%')
          .layoutWeight(1)
          .padding({ left: 16, right: 16 })
          .edgeEffect(EdgeEffect.Spring)
        } else {
          // 空状态
          this.EmptyState()
        }
      }
      .width('100%')
      .height('100%')
    }
    .hideTitleBar(true) // 隐藏系统默认标题栏，使用自定义的
    .padding({
      top: px2vp(this.statusBarHeight),
      bottom: px2vp(this.statusBarHeight / 2)
    })
    .backgroundColor($r('app.color.background_color'))

    .onShown(() => {
      this.loadPasswords();
    })
  }

  @Builder
  EmptyState() {
    Column({ space: 10 }) {
      SymbolGlyph($r('sys.symbol.clock'))
        .fontSize(60)
        .fontColor(['#BBBBBB'])
      Text('暂无密码记录')
        .fontColor($r('app.color.text_color_dark_grey'))
    }
    .width('100%')
    .margin({ top: 100 })
    .justifyContent(FlexAlign.Center)
  }
}

// --- 3. 密码卡片子组件 ---
@Component
struct PasswordItemCard {
  record: PasswordRecord | undefined = undefined;

  build() {
    Column() {
      // 第一行：色条 + 标题
      Row() {
        // 左边的小颜色条
        Column()
          .width(4) // 宽度不要太粗，4-6vp 比较精致
          .height(18) // 高度与文字高度接近
          .backgroundColor(this.getCategoryColor(this.record?.accountType ?? AccountType.DEFAULT))
          .borderRadius(2) // 微圆角
          .margin({ right: 10 })

        Text(this.record?.title)
          .fontSize(17)
          .fontWeight(FontWeight.Bold)
          .fontColor($r('app.color.text_color_black'))
          .maxLines(1)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
          .layoutWeight(1)
      }
      .width('100%')
      .alignItems(VerticalAlign.Center)

      // 第二行：灰色备注或网址
      Row() {
        // 为了对齐上面的文字（避开色条的宽度），这里加个空间隙
        // 4 (色条) + 10 (margin) = 14
        // Blank().width(14)
        if (this.record?.isFavorite) {
          SymbolGlyph($r('sys.symbol.pin_fill')) // 使用置顶/大头针图标
            .fontSize(12)
            .fontColor(['#FFC107']) // 置顶使用醒目的黄色
            .margin({ left: -3, right: 5 }) // 留一点间距给文字
        } else {
          // 未置顶时，依然保留 14vp 的占位，确保文字左对齐
          Blank().width(14)
        }

        Text(this.getSubContent())
          .fontSize(14)
          .fontColor($r('app.color.text_color_grey_lighter'))
          .maxLines(1)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
      }
      .width('100%')
      .margin({ top: 6 })
    }
    .width('100%')
    .padding(16)
    .backgroundColor($r('app.color.item_background_color'))
    .borderRadius(12)
    .shadow({
      radius: 2,
      color: '#10000000',
      offsetX: 0,
      offsetY: 2
    }) // 微阴影增强卡片感

  }

  // 务实逻辑：优先显示备注，没备注显示网址，都没就显示账号
  private getSubContent(): string {
    let datePrefix = '';
    if (this.record?.updateTime) {
      const date = new Date(this.record.updateTime);
      datePrefix = `${date.getMonth() + 1}月${date.getDate()}日 `;
      const now = new Date();
      if (date.getFullYear() < now.getFullYear()) {
        datePrefix = date.getFullYear() + "年" + datePrefix;
      }
    }


    // 2. 务实逻辑：优先显示备注 > 网址 > 账号
    let mainContent = '';
    if (this.record?.notes) {
      mainContent = this.record.notes;
    } else if (this.record?.webURL) {
      mainContent = this.record.webURL;
    } else {
      mainContent = this.record?.account ?? '无备注信息';
    }

    return datePrefix + mainContent;
  }

  private getCategoryColor(type: AccountType): string {
    switch (type) {
      case AccountType.SOCIAL_OR_NEWS:
        return '#F6BD16'; // 黄色 (明亮、活跃)
      case AccountType.WEB_OR_EMAIL:
        return '#5B8FF9'; // 蓝色 (互联网经典色)
      case AccountType.BANK_OR_PAY:
        return '#E8684A'; // 橙红 (金融、资产)
      case AccountType.SHOPPING_OR_LIFE:
        return '#FF9D4D'; // 珊瑚橙 (消费、生活)
      case AccountType.WORK_OR_BUSINESS:
        return '#5D7092'; // 深蓝灰 (商务、稳重)
      case AccountType.EDU_OR_STUDENT:
        return '#FF99C3'; // 粉色 (青春、学习)
      case AccountType.MEDIA_OR_ENT:
        return '#9270CA'; // 紫色 (影音、神秘、娱乐)
      case AccountType.TRAVEL_OR_NAV:
        return '#26D0CE'; // 青色 (出行、清爽)
      case AccountType.MEDICAL_OR_HEALTH:
        return '#5AD8A6'; // 绿色 (医疗、健康)
      case AccountType.CREATIVE_OR_DESIGN:
        return '#F05F8D'; // 玫瑰红 (创作、艺术)
      case AccountType.DEFAULT:
      default:
        return '#8D8C8C'; // 灰色 (未分类)
    }
  }
}