import { DocumentParams } from '../model/RouteParam';


@Component
export struct DocumentViewerPage {
  @Consume('pageStack') pageStack: NavPathStack;
  @StorageProp('statusBarHeight') statusBarHeight: number = 0;
  // 接收外部传入的标题和内容
  @State docTitle: string = '';
  @State docContent: string | Resource = '';

  aboutToAppear() {
    // 务实获取路由参数
    const params = this.pageStack.getParamByName("DocumentViewer")[0] as DocumentParams;
    if (params) {
      this.docTitle = params.title || '文档说明';
      // 处理文本中的换行符，确保 markdown 风格的换行能正确显示
      this.docContent = params.content || '暂无内容';
    }
    console.error("DocumentViewer"+params.title)
  }

  build() {
    NavDestination() {
      Column() {
        // 使用 Scroll 支持长文本滚动
        Scroll() {
          Column() {
            Text(this.docContent)
              .fontSize(16)
              .fontColor($r('app.color.text_color_black'))
              .lineHeight(26) // 设置舒适的行高
              .padding(20)
              .textAlign(TextAlign.Start)
          }
          .width('100%')
        }
        .layoutWeight(1) // 占满剩余空间
        .align(Alignment.TopStart)
        .scrollBar(BarState.Auto)
        .edgeEffect(EdgeEffect.Spring) // 增加鸿蒙风格的回弹效果
      }
      .width('100%')
      .height('100%')
      .backgroundColor($r('app.color.item_background_color'))
    }
    .title(this.docTitle) // 使用 NavDestination 自带的标题栏和返回按钮
    .backgroundColor($r('app.color.item_background_color'))
    .padding({ top: px2vp(this.statusBarHeight), bottom: px2vp(this.statusBarHeight / 2.2) })
  }
}