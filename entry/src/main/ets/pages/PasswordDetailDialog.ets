import { PasswordRecord } from '../model/PasswordRecord';
import { SecurityUtil } from '../utils/SecurityUtil';
import { pasteboard } from '@kit.BasicServicesKit';
import { promptAction } from '@kit.ArkUI';
import { VibratorUtil } from '../utils/VibratorUtil';
import { util } from '@kit.ArkTS';


@CustomDialog
export struct PasswordDetailDialog {
  private decoder = new util.TextDecoder();
  controller: CustomDialogController;
  record: PasswordRecord | undefined = undefined;
  @State isPasswordVisible: boolean = false;
  // @State decryptedText: string = '';
  decryptedPasswordData: Uint8Array | null = null

  aboutToDisappear(): void {
    if (this.decryptedPasswordData) {
      this.decryptedPasswordData.fill(0);
      this.decryptedPasswordData = null;
      console.info('安全清理：原生内存已物理擦除');
      promptAction.showToast({ message: '安全清理：密码已在内存中物理擦除' });
    }
  }

  convertUnit8ArrayToString(array: Uint8Array | null): string {
    if (!array || array.length === 0) {
      return '';
    }
    try {
      return this.decoder.decode(array);
    } catch (e) {
      console.error('解码失败');
      return '';
    }
  }

  build() {
    Column({ space: 10 }) {
      Text(this.record?.title)
        .fontSize(18)
        .fontWeight(FontWeight.Bold)
        .margin({ bottom: 10 })

      // 详情条目展示
      this.DetailItem('用户名', this.record?.userName || '未填写', false);
      this.DetailItem('账号', this.record?.account || '未填写', true)


      // 密码项带复制按钮
      Row() {
        Column() {
          Text('密码').fontSize(12).fontColor($r('app.color.text_color_grey_lighter'))
          // Text(this.isPasswordVisible ? this.convertUnit8ArrayToString(this.decryptedPasswordData) : '••••••')
          //   .fontSize(16)
          //   .margin({ top: 4 })
          //   .fontFamily(this.isPasswordVisible ? 'Monospace' : 'System')
          //   .maxLines(1)
          Scroll() {
            Text(this.isPasswordVisible ? this.convertUnit8ArrayToString(this.decryptedPasswordData) : '••••••')
              .fontSize(16)
              .fontFamily(this.isPasswordVisible ? 'Monospace' : 'System')
              .fontColor($r('app.color.text_color_black'))
              .maxLines(1) // 保持单行显示
              // 务实设置：明文模式下不使用省略号，确保文字能被完整渲染以便滚动
              .textOverflow({ overflow: TextOverflow.None })
              .alignSelf(ItemAlign.Start)
          }
          .width('100%') // 容器宽度撑满
          .scrollable(ScrollDirection.Horizontal) // 【关键】设置横向滑动
          .scrollBar(BarState.Off) // 密码查看通常不需要滚动条，保持界面简洁
          .edgeEffect(EdgeEffect.Spring) // 增加丝滑的回弹效果
          .margin({ top: 4 })
          .align(Alignment.Start)
        }
        .layoutWeight(1)
        .alignItems(HorizontalAlign.Start)
        .margin({ right: 5 })

        // 切换显隐按钮
        SymbolGlyph(this.isPasswordVisible ? $r('sys.symbol.eye') : $r('sys.symbol.eye_slash'))
          .fontSize(22)
          .fontColor([$r('app.color.text_color_grey')]) // 眼睛图标用灰色，避免抢戏
          .onClick(async () => {
            VibratorUtil.triggerSharp();
            // 如果是从隐藏变显示，且还没解密过，则执行解密
            if (!this.isPasswordVisible) {
              this.decryptedPasswordData = await SecurityUtil.decrypt(this.record?.passwordEnc || '');
            }
            this.isPasswordVisible = !this.isPasswordVisible;
          })
          .padding({ right: 10 })

        SymbolGlyph($r('sys.symbol.clipboard_sharing'))
          .fontSize(22)
          .fontColor([$r('app.color.huawei_classical_blue')])
          .fontWeight(FontWeight.Medium)
          .onClick(async () => {
            VibratorUtil.triggerSharp();
            if (!this.decryptedPasswordData) {
              this.decryptedPasswordData = await SecurityUtil.decrypt(this.record?.passwordEnc || '');
            }
            const data = pasteboard.createData(pasteboard.MIMETYPE_TEXT_PLAIN,
              this.convertUnit8ArrayToString(this.decryptedPasswordData));
            pasteboard.getSystemPasteboard().setDataSync(data);
            promptAction.showToast({ message: '密码已复制到剪贴板' });
          })
      }
      .width('100%')
      .padding(10)
      .backgroundColor($r('app.color.detail_item_background_color'))
      .borderRadius(10)

      this.DetailItem('类型', this.record?.accountType || '默认', false)
      this.DetailItem('网址', this.record?.webURL || '未填写', true)
      this.DetailItem('备注', this.record?.notes || '无备注', true)

      // --- 底部按钮组重构 ---
      Row({ space: 12 }) {
        // 1. 复制全部按钮
        Button('复制全部信息')
          .layoutWeight(1)
          .height(40)
          .fontColor($r('app.color.huawei_classical_blue'))
          .backgroundColor(Color.Transparent)
          .onClick(async () => {
            // 触觉反馈
            VibratorUtil.triggerSharp();

            // 获取解密后的密码
            if (!this.decryptedPasswordData) {
              this.decryptedPasswordData = await SecurityUtil.decrypt(this.record?.passwordEnc || '');
            }
            const decryptedPassword = this.convertUnit8ArrayToString(this.decryptedPasswordData);

            // 聚合所有信息
            const allInfo = [
              `标题：${this.record?.title || ''}`,
              `用户名：${this.record?.userName || ''}`,
              `账号：${this.record?.account || ''}`,
              `密码: ${decryptedPassword}`,
              `类型: ${this.record?.accountType || ''}`,
              `网址：${this.record?.webURL || ''}`,
              `备注: ${this.record?.notes || ''}`
            ].join('\n');

            // 写入剪贴板
            const data = pasteboard.createData(pasteboard.MIMETYPE_TEXT_PLAIN, allInfo);
            pasteboard.getSystemPasteboard().setDataSync(data);
            promptAction.showToast({ message: '所有信息已聚合复制' });
          })

        // 2. 原有的关闭按钮
        Button('关闭')
          .layoutWeight(1)
          .height(40)
          .onClick(() => this.controller.close())
      }
      .width('100%')
      .margin({ top: 10 })
    }
    .padding(20)
    .backgroundColor($r('app.color.item_background_color'))
    .borderRadius(20)
    .width('90%')
  }

  @Builder
  DetailItem(label: string, value: string, canScroll?: boolean) {
    Column() {
      Text(label).fontSize(12).fontColor($r('app.color.text_color_grey_lighter'))
      if (canScroll) {
        Scroll() {
          Text(value)
            .fontSize(16)
            .lineHeight(22) // 【关键】固定行高
            .fontColor($r('app.color.text_color_black'))
            .width('100%')
        }
        .constraintSize({
          maxHeight: 66
        })
        .width('100%')
        .scrollBar(BarState.Auto)
        .edgeEffect(EdgeEffect.Spring)
      } else {
        Text(value).fontSize(16).margin({ top: 4 }).maxLines(1)
      }
    }
    .width('100%')
    .padding(10)
    .backgroundColor($r('app.color.detail_item_background_color'))
    .borderRadius(10)
    .alignItems(HorizontalAlign.Start)
  }
}