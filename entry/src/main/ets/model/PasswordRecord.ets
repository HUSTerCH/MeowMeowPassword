export enum AccountType {
  DEFAULT = "未分类",
  // 社交、新闻、资讯
  SOCIAL_OR_NEWS = "社交/资讯",
  // 网页 邮箱
  WEB_OR_EMAIL= "网页/邮箱",
  // 金融理财、银行、支付
  BANK_OR_PAY = "金融/支付",
  // 购物、美食、生活服务、汽车、房产
  SHOPPING_OR_LIFE = "购物/生活",
  // 商务、效率、教育、工具、阅读
  WORK_OR_BUSINESS = "工作/商务",
  // 教育、学习
  EDU_OR_STUDENT = "教育/学习",
  // 音乐、影视、直播、游戏、休闲
  MEDIA_OR_ENT = "影音/娱乐",
  // 导航、旅游
  TRAVEL_OR_NAV = "出行/旅游",
  // 医疗、运动健康、体育
  MEDICAL_OR_HEALTH = "健康/医疗",
  // 拍摄美化、艺术、设计
  CREATIVE_OR_DESIGN = "创作/设计",
}

export interface CategoryOption {
  value: string;
  icon: Resource;
}

export const CATEGORY_OPTIONS: CategoryOption[] = [
  { value: '全部', icon: $r('sys.symbol.square_grid_2x2') },
  { value: '未分类', icon: $r('sys.symbol.folder') },
  { value: '社交/资讯', icon: $r('sys.symbol.person_2') },
  { value: '网页/邮箱', icon: $r('sys.symbol.envelope') },
  { value: '金融/支付', icon: $r('sys.symbol.creditcard') },
  { value: '购物/生活', icon: $r('sys.symbol.cart') },
  { value: '工作/商务', icon: $r('sys.symbol.briefcase') },
  { value: '教育/学习', icon: $r('sys.symbol.graduationcap') },
  { value: '影音/娱乐', icon: $r('sys.symbol.play_square') },
  { value: '出行/旅游', icon: $r('sys.symbol.map_badge_local') },
  { value: '健康/医疗', icon: $r('sys.symbol.heart') },
  { value: '创作/设计', icon: $r('sys.symbol.brush') }
];

export interface PasswordRecord {
  id: number;         // 记录ID
  memberId: number;   // 关联成员表的 ID (外键)
  title: string;      // 比如：GitHub、招商银行 必填
  webURL: string;     // 网址 选填
  account: string;    // 账号 选填
  accountType:AccountType // 账号类别
  userName:string;    // 账户名称 选填
  passwordEnc: string;// 加密后的密码（存明文是密码本的大忌） 必填
  notes: string;      // 备注 选填
  createTime: number; // 创建时间戳 自动生成
  updateTime: number; // 修改时间
  isFavorite:number; // 是否加入收藏（会置顶）
}

export interface PasswordRecordRequest {
  memberId: number;   // 关联成员表的 ID (外键)
  title: string;      // 比如：GitHub、招商银行 必填
  webURL: string;     // 网址 选填
  account: string;    // 账号 选填
  accountType:AccountType // 账号类别
  userName:string;    // 账户名称 选填
  passwordEnc: string;// 加密后的密码（存明文是密码本的大忌） 必填
  notes: string;      // 备注 选填
  isFavorite:number; // 是否加入收藏（会置顶）
}