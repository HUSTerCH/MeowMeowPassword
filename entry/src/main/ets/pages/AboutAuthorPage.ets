import { DocumentParams } from "../model/RouteParam";
import { promptAction } from "@kit.ArkUI";
import { common, Want } from "@kit.AbilityKit";
import { pasteboard } from "@kit.BasicServicesKit";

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
            this.InfoItem('使用说明', '', () => {
              this.pageStack.pushPathByName('DocumentViewer', {
                title: "使用说明",
                content: $r("app.string.use_introduction")
              } as DocumentParams);
            })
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
              // 1. 获取当前上下文并断言为 UIAbilityContext
              const context = getContext(this) as common.UIAbilityContext;

              // 2. 配置跳转地址
              const githubUrl = 'https://gitee.com/chang_xiang_wei_lai/MeowMeowPassword';

              // 3. 构造 Want 参数
              const want: Want = {
                action: 'ohos.want.action.viewData', // 声明查看数据的意图
                entities: ['entity.system.browsable'], // 声明是可浏览的
                uri: githubUrl
              };

              // 4. 执行跳转
              try {
                context.startAbility(want).then(() => {
                  console.info('成功跳转到浏览器打开 GitHub');
                }).catch((err: Error) => {
                  console.error(`跳转失败: ${err.message}`);
                  // 务实处理：如果跳转失败，提示用户
                  promptAction.showToast({ message: '无法打开浏览器' });
                });
              } catch (error) {
                console.error('触发跳转异常');
              }
            })
          }

          // --- 3. 联系与反馈 ---
          ListItemGroup({ header: this.GroupTitle('联系作者'), space: 5 }) {
            this.InfoItem('电子邮件', '3114334825@qq.com', () => {
              const email = "3114334825@qq.com"

              // 1. 创建剪贴板数据
              const pasteData = pasteboard.createData(pasteboard.MIMETYPE_TEXT_PLAIN, email);

              // 2. 写入剪贴板
              const systemPasteboard = pasteboard.getSystemPasteboard();
              systemPasteboard.setData(pasteData).then(() => {
                // 3. 成功反馈
                promptAction.showToast({ message: '电子邮件已复制' });

                // 务实建议：这里可以加一个轻微震动提示
                // this.triggerSubtleVibration();
              }).catch((err: Error) => {
                promptAction.showToast({ message: '复制失败' });
              });
            })
            this.InfoItem('微信', 'chang_HUST', () => {
              const wxId = 'chang_HUST';

              // 1. 创建剪贴板数据
              const pasteData = pasteboard.createData(pasteboard.MIMETYPE_TEXT_PLAIN, wxId);

              // 2. 写入剪贴板
              const systemPasteboard = pasteboard.getSystemPasteboard();
              systemPasteboard.setData(pasteData).then(() => {
                // 3. 成功反馈
                promptAction.showToast({ message: '微信号已复制' });

                // 务实建议：这里可以加一个轻微震动提示
                // this.triggerSubtleVibration();
              }).catch((err: Error) => {
                promptAction.showToast({ message: '复制失败' });
              });
            })
          }

          // // --- 4. 赞赏 (可选，务实点，开发者也得喝咖啡) ---
          // ListItemGroup({ header: this.GroupTitle('支持开发'), space: 5 }) {
          //   this.InfoItem('请作者喝杯咖啡', '', async () => {
          //
          //   })
          // }
        }
        .width('100%')
        .layoutWeight(1)
        .padding({ left: 16, right: 16 })
        .edgeEffect(EdgeEffect.Spring)
      }
      .width('100%')
      .height('100%')
      .backgroundColor($r('app.color.background_color'))
    }
    .title('关于')
    .backgroundColor($r('app.color.background_color'))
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
        .border({ width: 2, color: $r('app.color.item_background_color') })
        .shadow({ radius: 10, color: '#20000000' })

      Text('风声 (FengSheng)')
        .fontSize(22)
        .fontWeight(FontWeight.Bold)
        .fontColor($r('app.color.text_color_black'))

      Text('独立开发者 / 鸿蒙开发者')
        .fontSize(14)
        .fontColor($r('app.color.text_color_grey'))

      Text('“追求极致的本地化安全体验”')
        .fontSize(13)
        .fontStyle(FontStyle.Italic)
        .fontColor($r('app.color.text_color_grey_lighter'))
        .margin({ top: 5 })
    }
    .width('100%')
    .padding({ top: 20, bottom: 20 })
  }

  @Builder
  GroupTitle(title: string) {
    Text(title)
      .fontSize(13)
      .fontColor($r('app.color.text_color_grey_lighter'))
      .margin({ left: 8, bottom: 8, top: 12 })
  }

  @Builder
  InfoItem(title: string, value: string, onClick: () => void) {
    ListItem() {
      Row() {
        Text(title).fontSize(16).fontColor($r('app.color.text_color_black'))
        Blank()
        Text(value).fontSize(14).fontColor($r('app.color.huawei_classical_blue')).margin({ right: 4 })
        SymbolGlyph($r('sys.symbol.chevron_right'))
          .fontSize(18)
          .fontColor(['#BBBBBB'])
      }
      .width('100%')
      .padding(16)
      .backgroundColor($r('app.color.item_background_color'))
      .borderRadius(12)
      .onClick(() => {
        // VibratorUtil.triggerLight();
        onClick();
      })
    }
  }
}