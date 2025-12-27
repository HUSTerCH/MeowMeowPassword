import { VibratorUtil } from "../utils/VibratorUtil";

@Component
export struct PasscodeView {
  @Link passcode: string; // 外部绑定
  onComplete: () => void = () => {
  };
  private numbers: string[] = ['1', '2', '3', '4', '5', '6', '7', '8', '9', '', '0', '删除'];

  build() {
    Column() {
      // 1. 6个小圆点
      Row({ space: 20 }) {
        ForEach([1, 2, 3, 4, 5, 6], (item: number) => {
          Circle({ width: 15, height: 15 })
            .fill(this.passcode.length >= item ? $r('app.color.text_color_black') : Color.Transparent)
            .stroke($r('app.color.text_color_black'))
            .strokeWidth(1.5)
        })
      }
      .margin({ top: 30, bottom: 40 })

      // 2. 数字键盘
      Grid() {
        ForEach(this.numbers, (item: string) => {
          GridItem() {
            if (item === '') {
              // 空白格
            } else {
              Button() {
                if (item === '删除') {
                  SymbolGlyph($r('sys.symbol.delete_left'))
                    .fontSize(28) // 图标稍微大一点更有视觉重心
                    .fontColor([$r('app.color.text_color_black')])
                } else {
                  Text(item)
                    .fontSize(24)
                    .fontColor($r('app.color.text_color_black'))
                }
              }
              .fontSize(24)
              .fontColor($r('app.color.text_color_black'))
              .backgroundColor(item === '删除' ? Color.Transparent : $r('app.color.keyboard_button_bg_color'))
              .width(75)
              .height(75)
              .type(ButtonType.Circle)
              .onClick(() => {
                VibratorUtil.triggerSharp();
                this.handleInput(item)
              })
            }
          }
        })
      }
      .columnsTemplate('1fr 1fr 1fr')
      .rowsGap(20)
      .columnsGap(20)
      .width('80%')
    }
  }

  private handleInput(val: string) {
    if (val === '删除') {
      this.passcode = this.passcode.slice(0, -1);
    } else if (this.passcode.length < 6) {
      this.passcode += val;
      if (this.passcode.length === 6) {
        // 延迟一点点让最后一个圆点变黑，增强视觉反馈
        setTimeout(() => this.onComplete(), 100);
      }
    }
  }
}