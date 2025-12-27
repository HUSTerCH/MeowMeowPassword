import { MasterPasswordManager } from "../utils/MasterPasswordManager";
import { PasscodeView } from "./NumericKeyboard";
import { promptAction } from "@kit.ArkUI";
import { VibratorUtil } from "../utils/VibratorUtil";

@Component
export struct SetupMasterPasswordPage {
  @Consume('pageStack') pageStack: NavPathStack;
  @State step: number = 1; // 1: 第一次输入, 2: 确认输入
  @State firstInput: string = '';
  @State secondInput: string = '';
  @State currentInput: string = '';
  @State passcodeNotMatchNotice: string = "   ";
  @StorageProp('statusBarHeight') statusBarHeight: number = 0;
  @StorageLink('hasMasterPasscode') hasMasterPwd: boolean = false;
  @StorageLink('isAuthOK') isAuthOK: boolean = false;

  build() {
    NavDestination() {
      Column() {
        Text(this.step === 1 ? '设置 6 位独立密码' : '请再次输入以确认')
          .fontSize(24).fontWeight(FontWeight.Bold).margin({ top: 130 })

        Text(this.step === 2 ? "   " : this.passcodeNotMatchNotice)
          .fontSize(16).fontColor(Color.Red).margin({ top: 10 }).height(20)

        PasscodeView({
          passcode: $currentInput,
          onComplete: async (): Promise<void> => this.handleComplete()
        })
      }
      .width('100%').height('100%')
    }
    .padding({ top: px2vp(this.statusBarHeight), bottom: px2vp(this.statusBarHeight / 2.2) })
  }

  async handleComplete() {
    if (this.step === 1) {
      this.firstInput = this.currentInput;
      this.currentInput = '';
      this.step = 2;
    } else {
      if (this.currentInput === this.firstInput) {
        // 匹配成功，保存
        await MasterPasswordManager.saveMasterPassword(getContext(this), this.currentInput);
        this.isAuthOK = true;
        this.hasMasterPwd = true;
        promptAction.showToast({ message: '独立密码设置成功' });
      } else {
        // promptAction.showToast({ message: '两次密码不一致，请重新开始' });
        this.passcodeNotMatchNotice = '两次密码不一致，请重新开始';
        this.currentInput = '';
        this.step = 1;
        VibratorUtil.triggerSoft();
      }
    }
  }
}