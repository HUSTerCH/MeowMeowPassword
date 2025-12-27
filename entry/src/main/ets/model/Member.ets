export enum MemberRole {
  SELF = "自己",
  FATHER = '爸爸',
  MOTHER = '妈妈',
  GRANDPA = '爷爷',
  GRANDMA = '奶奶',
  SPOUSE = '爱人',
  OTHER = '其他'
}

// 成员类
export interface Member {
  id: string;
  role: MemberRole;
  remark: string;
  passwordCount: number;
  avatar: string; // 鸿蒙资源类型
  themeColor: string; // 之前提到的专属主题色
}

export interface MemberRequest {
  role: MemberRole;
  remark: string;
  passwordCount: number;
  avatar: string;
  themeColor: string;
}