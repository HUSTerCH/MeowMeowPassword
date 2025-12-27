// pages/ModifyMasterPassword.ets
import { MasterPasswordManager } from '../utils/MasterPasswordManager';
import { PasscodeView } from './NumericKeyboard';
import { promptAction } from '@kit.ArkUI';
import { VibratorUtil } from '../utils/VibratorUtil';
import { emitter } from '@kit.BasicServicesKit';
import { EVENT_BIO_AUTH_CLOSED } from '../model/Event';

@Component
export struct ModifyMasterPassword {
  @Consume('pageStack') pageStack: NavPathStack;

  @State step: number = 0; // 0:验证旧密码, 1:输入新密码, 2:确认新密码
  @State title: string = '验证旧密码';
  @State passcode: string = '';
  @State passcodeWrongNotice: string = '';
  @StorageProp('statusBarHeight') statusBarHeight: number = 0;

  private firstNewPasscode: string = '';

  build() {
    NavDestination() {
      Column() {
        Text(this.title)
          .fontSize(24)
          .fontWeight(FontWeight.Bold)
          .margin({ top: 130 })

        Text(this.passcodeWrongNotice)
          .fontSize(16)
          .fontColor(Color.Red)
          .margin({ top: 10 })
          .height(20)

        PasscodeView({
          passcode: $passcode,
          onComplete: (): Promise<void> => this.handlePasscodeComplete()
        })
      }
      .width('100%')
      .height('100%')
    }
    .hideTitleBar(true)
    .padding({ top: px2vp(this.statusBarHeight), bottom: px2vp(this.statusBarHeight / 2.2) })
  }

  // 统一处理密码输入完成后的逻辑
  private async handlePasscodeComplete(): Promise<void> {
    if (this.step === 0) {
      await this.verifyOldPassword();
    } else if (this.step === 1) {
      await this.prepareConfirm();
    } else if (this.step === 2) {
      await this.saveNewPassword();
    }
  }

  // 步骤 0：验证旧密码
  private async verifyOldPassword() {
    const isCorrect = await MasterPasswordManager.verifyPassword(getContext(this), this.passcode);
    if (isCorrect) {
      // 进入下一阶段
      this.step = 1;
      this.title = '设置新独立密码';
      this.passcode = '';
      this.passcodeWrongNotice = '';
      VibratorUtil.triggerSharp(); // 成功反馈
    } else {
      this.passcode = '';
      this.passcodeWrongNotice = '旧密码错误，请重新输入';
      // 抖动提醒（可选）
    }
  }

  // 步骤 1：记录第一次输入的新密码
  private async prepareConfirm() {
    this.firstNewPasscode = this.passcode;
    this.passcode = '';
    this.step = 2;
    this.title = '确认新独立密码';
    this.passcodeWrongNotice = '';
  }

  // 步骤 2：校验并保存新密码
  private async saveNewPassword() {
    if (this.passcode === this.firstNewPasscode) {
      // 两次输入一致，物理保存
      await MasterPasswordManager.saveMasterPassword(getContext(this), this.passcode);
      await MasterPasswordManager.setBiometricEnabled(getContext(this), false);
      // 发送事件
      emitter.emit({ eventId: EVENT_BIO_AUTH_CLOSED });
      promptAction.showToast({ message: '独立密码已成功修改，生物识别已重置' });
      VibratorUtil.triggerSharp();

      // 修改成功后返回
      this.pageStack.pop();
    } else {
      // 输入不一致，退回重设
      this.passcode = '';
      this.step = 1;
      this.title = '设置新独立密码';
      this.passcodeWrongNotice = '两次密码不一致，请重新设置';
    }
  }
}