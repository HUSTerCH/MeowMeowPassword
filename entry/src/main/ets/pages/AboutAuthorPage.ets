// pages/AboutAuthorPage.ets
import { DocumentParams } from "../model/RouteParam";

@Component
export struct AboutAuthorPage {
  @Consume('pageStack') pageStack: NavPathStack;
  @StorageProp('statusBarHeight') statusBarHeight: number = 0;

  build() {
    NavDestination() {
      Column() {
        // --- 1. 作者头像与简介 ---
        this.AuthorHeader()

        List({ space: 12 }) {
          // --- 2. 项目与透明度 ---
          ListItemGroup({ header: this.GroupTitle('项目信息'), space: 5 }) {
            this.InfoItem('隐私政策', '', () => {
              this.pageStack.pushPathByName('DocumentViewer', {
                title: "隐私政策",
                content: $r("app.string.privacy_policy")
              } as DocumentParams);
            })
            this.InfoItem('用户协议', '', () => {
              this.pageStack.pushPathByName('DocumentViewer',
                {
                  title: "用户协议",
                  content: $r("app.string.user_agreement")
                } as DocumentParams);
            })
            this.InfoItem('项目开源', 'Gitee', () => {
              // 跳转个人主页
            })
          }

          // --- 3. 联系与反馈 ---
          ListItemGroup({ header: this.GroupTitle('联系作者'), space: 5 }) {
            this.InfoItem('电子邮件', '3114334825@qq.com', () => {
              // 触发系统邮件客户端
            })
            this.InfoItem('微信', 'chang_HUST', () => {
              // 复制公众号 ID 并提示
            })
          }

          // --- 4. 赞赏 (可选，务实点，开发者也得喝咖啡) ---
          ListItemGroup({ header: this.GroupTitle('支持开发'), space: 5 }) {
            this.InfoItem('请作者喝杯咖啡', '', () => {
              // 弹出赞赏码弹窗
            })
          }
        }
        .width('100%')
        .layoutWeight(1)
        .padding({ left: 16, right: 16 })
        .edgeEffect(EdgeEffect.Spring)
      }
      .width('100%')
      .height('100%')
      .backgroundColor('#F1F3F5')
    }
    .title('关于作者')
    .backgroundColor('#F1F3F5')
    .padding({ top: px2vp(this.statusBarHeight), bottom: px2vp(this.statusBarHeight / 2.2) })
  }

  @Builder
  AuthorHeader() {
    Column({ space: 10 }) {
      // 头像
      Image($r('app.media.author_avatar'))
        .width(90)
        .height(90)
        .borderRadius(45)
        .border({ width: 2, color: Color.White })
        .shadow({ radius: 10, color: '#20000000' })

      Text('风声 (FengSheng)')
        .fontSize(22)
        .fontWeight(FontWeight.Bold)
        .fontColor('#182431')

      Text('独立开发者 / 鸿蒙开发者')
        .fontSize(14)
        .fontColor('#666')

      Text('“追求极致的本地化安全体验”')
        .fontSize(13)
        .fontStyle(FontStyle.Italic)
        .fontColor('#999')
        .margin({ top: 5 })
    }
    .width('100%')
    .padding({ top: 20, bottom: 20 })
  }

  @Builder
  GroupTitle(title: string) {
    Text(title)
      .fontSize(13)
      .fontColor('#999')
      .margin({ left: 8, bottom: 8, top: 12 })
  }

  @Builder
  InfoItem(title: string, value: string, onClick: () => void) {
    ListItem() {
      Row() {
        Text(title).fontSize(16).fontColor('#182431')
        Blank()
        Text(value).fontSize(14).fontColor('#007DFF').margin({ right: 4 })
        SymbolGlyph($r('sys.symbol.chevron_right'))
          .fontSize(18)
          .fontColor(['#BBBBBB'])
      }
      .width('100%')
      .padding(16)
      .backgroundColor(Color.White)
      .borderRadius(12)
      .onClick(() => {
        // VibratorUtil.triggerLight();
        onClick();
      })
    }
  }
}