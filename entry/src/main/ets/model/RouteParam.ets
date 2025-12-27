export class RouteParam {
  memberId: string = '';
}

// 定义传递参数的接口规范
export interface DocumentParams {
  title: string;
  content: string |Resource;
}