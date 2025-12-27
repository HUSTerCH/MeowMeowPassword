import { userAuth } from '@kit.UserAuthenticationKit';
import { MasterPasswordManager } from '../utils/MasterPasswordManager';
import { PasscodeView } from './NumericKeyboard';
import { VibratorUtil } from '../utils/VibratorUtil';

@Component
export struct MasterPasscodeAuthPage {
  @Consume('pageStack') pageStack: NavPathStack;
  @State passcode: string = '';
  @State title: string = '输入独立密码';
  @State passcodeWrongNotice: string = '    ';
  @State isBio: boolean = false;
  @StorageLink('isAuthOK') isAuthOK: boolean = false;
  @StorageProp('statusBarHeight') statusBarHeight: number = 0;
  @StorageProp('isAppForeground') @Watch('onAppForeground') foregroundSignal: number = 0;

  async aboutToAppear(): Promise<void> {
    this.isBio = await MasterPasswordManager.isBiometricEnabled(getContext(this));
  }

  // 当 App 回到前台时触发
  async onAppForeground() {
    console.info("检测到 App 回到前台，尝试触发生物识别");
    // 如果开启了生物识别，自动弹出
    console.error("生物识别开启：" + this.isBio)
    if (this.isBio) {
      this.execBioAuth();
    }
  }

  // async aboutToAppear() {
  //   // 1. 如果没设置过，去设置页
  //   const hasSet = await MasterPasswordManager.hasSetMasterPassword(getContext(this));
  //   console.error("设置了独立密码：" + hasSet);
  //   if (!hasSet) {
  //     // console.error("执行this.pageStack.pushPathByName('SetupMasterPassword',null);");
  //     this.pageStack.pushPathByName('SetupMasterPassword', null);
  //     this.pageStack.clear();
  //     return;
  //   }
  // }

  build() {
    NavDestination() {
      Column() {
        Text(this.title)
          .fontSize(24).fontWeight(FontWeight.Bold).margin({ top: 130 })

        Text(this.passcodeWrongNotice)
          .fontSize(16).fontColor(Color.Red).margin({ top: 10 }).height(20)

        PasscodeView({
          passcode: $passcode,
          onComplete: (): Promise<void> => this.verifyMasterPassword()
        }).layoutWeight(1)
        if (this.isBio) {
          Button() {
            SymbolGlyph($r('sys.symbol.touchid'))
              .fontSize(45)
              .fontColor([$r('app.color.huawei_classical_blue')])
          }
          .backgroundColor(Color.Transparent)
          .onClick(() => {
            this.execBioAuth();
          })
          Text("点按以开启生物识别")
            .fontSize(14).fontColor("#007DFF").height(20).margin({top: 5, bottom: this.statusBarHeight / 2.5 })
        }
      }
      .width('100%').height('100%')
    }
    .hideTitleBar(true)
    .padding({ top: px2vp(this.statusBarHeight), bottom: px2vp(this.statusBarHeight / 2.2) })
  }

  // 校验数字密码
  async verifyMasterPassword() {
    const isCorrect = await MasterPasswordManager.verifyPassword(getContext(this), this.passcode);
    if (isCorrect) {
      this.passcodeWrongNotice = '    ';
      this.isAuthOK = true;
    } else {
      this.passcode = ''; // 清空
      // promptAction.showToast({ message: '密码错误，请重试' });
      this.passcodeWrongNotice = '密码错误，请重试';
      VibratorUtil.triggerSoft();
      // setTimeout(()=> {
      //   VibratorUtil.triggerSoft();
      // },100);
    }
  }

  // // 启动生物识别（面部/指纹）
  // startBiometricAuth() {
  //   const authParam: userAuth.AuthParam = {
  //     challenge: new Uint8Array([1, 2, 3]), // 随机 challenge
  //     authType: [userAuth.UserAuthType.FACE, userAuth.UserAuthType.FINGERPRINT],
  //     authTrustLevel: userAuth.AuthTrustLevel.ATL1 // 基础信任等级
  //   };
  //   const widgetParam: userAuth.WidgetParam = { title: '解锁 MeowMeowPass' };
  //
  //   try {
  //     const userAuthInstance = userAuth.getUserAuthInstance(authParam, widgetParam);
  //     userAuthInstance.on('result', {
  //       onResult: (result) => {
  //         if (result.result === userAuth.UserAuthResultCode.SUCCESS) {
  //           // this.enterApp();
  //
  //         }
  //       }
  //     });
  //     userAuthInstance.start();
  //   } catch (e) {
  //     console.error('生物识别启动失败');
  //   }
  // }
  // 执行核心判定逻辑
  execBioAuth() {
    // 1. 设置认证参数：支持指纹、人脸、PIN码
    const authParam: userAuth.AuthParam = {
      challenge: new Uint8Array([1, 2, 3, 4, 5, 6, 7, 8]), // 挑战值，用于防重放
      authType: [userAuth.UserAuthType.FINGERPRINT, userAuth.UserAuthType.PIN, userAuth.UserAuthType.FACE],
      authTrustLevel: userAuth.AuthTrustLevel.ATL1 // 只要 ATL1 级别，适配 2D 人脸
    };

    // 2. 配置认证界面样式（系统会自动弹出原生认证弹窗）
    const widgetParam: userAuth.WidgetParam = {
      title: '请验证后解锁进入喵喵密码本'
    };

    try {
      // 3. 发起认证
      const userAuthInstance = userAuth.getUserAuthInstance(authParam, widgetParam);
      userAuthInstance.on("result", {
        onResult: (result) => {
          if (result.result === userAuth.UserAuthResultCode.SUCCESS) {
            // 【判定成功】：替换当前页面为正式的主界面
            setTimeout(() => {
              animateToImmediately({
                duration: 900, // 动画时长，建议比系统弹窗消失稍慢一点点
                curve: Curve.FastOutSlowIn, // 典型的“解锁”曲线，由快到慢
                onFinish: () => {
                  console.info('解锁动画完成');
                }
              }, () => {
                this.isAuthOK = true;
              });
            }, 650);
          } else {
            // 【判定失败】：可以提示用户重试
            console.error('认证失败');
          }
        }
      });
      userAuthInstance.start();
    } catch (error) {
      const err: BusinessError = error as BusinessError;
      console.error(`认证异常: ${err.code} ${err.message}`);
    }
  }

  // enterApp() {
  //   this.pageStack.replacePathByName('Home', null); // 成功进入主页
  // }
}