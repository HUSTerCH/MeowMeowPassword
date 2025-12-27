// import { userAuth } from '@kit.UserAuthenticationKit';
// import { BusinessError } from '@kit.BasicServicesKit';
//
// @Component
// export struct AuthPage {
//   @StorageLink("isAuthOK") isAuthOK: boolean = false
//
//   build() {
//     Column() {
//       Image($r('app.media.startIcon'))
//         .width(80)
//         .height(80)
//         .margin({ bottom: 30 })
//
//       Text('喵喵密码本')
//         .fontSize(24)
//         .fontWeight(FontWeight.Bold)
//         .margin({ bottom: 50 })
//       Button('验证后解锁')
//         .width('80%')
//         .height(50)
//         .onClick(() => {
//           this.execAuth()
//         })
//     }
//     .width('100%').height('100%').justifyContent(FlexAlign.Center).backgroundColor($r('app.color.item_background_color')) // 确保全屏白色挡住后面的内容
//   }
//
//   // 执行核心判定逻辑
//   execAuth() {
//     // 1. 设置认证参数：支持指纹、人脸、PIN码
//     const authParam: userAuth.AuthParam = {
//       challenge: new Uint8Array([1, 2, 3, 4, 5, 6, 7, 8]), // 挑战值，用于防重放
//       authType: [userAuth.UserAuthType.FINGERPRINT, userAuth.UserAuthType.PIN, userAuth.UserAuthType.FACE],
//       authTrustLevel: userAuth.AuthTrustLevel.ATL1 // 只要 ATL1 级别，适配 2D 人脸
//     };
//
//     // 2. 配置认证界面样式（系统会自动弹出原生认证弹窗）
//     const widgetParam: userAuth.WidgetParam = {
//       title: '请验证后解锁进入喵喵密码本'
//     };
//
//     try {
//       // 3. 发起认证
//       const userAuthInstance = userAuth.getUserAuthInstance(authParam, widgetParam);
//       userAuthInstance.on("result", {
//         onResult: (result) => {
//           if (result.result === userAuth.UserAuthResultCode.SUCCESS) {
//             // 【判定成功】：替换当前页面为正式的主界面
//             setTimeout(()=> {
//               animateToImmediately({
//                 duration: 900, // 动画时长，建议比系统弹窗消失稍慢一点点
//                 curve: Curve.FastOutSlowIn, // 典型的“解锁”曲线，由快到慢
//                 onFinish: () => {
//                   console.info('解锁动画完成');
//                 }
//               }, () => {
//                 this.isAuthOK = true;
//               });
//             },650);
//           } else {
//             // 【判定失败】：可以提示用户重试
//             console.error('认证失败');
//           }
//         }
//       });
//       userAuthInstance.start();
//     } catch (error) {
//       const err: BusinessError = error as BusinessError;
//       console.error(`认证异常: ${err.code} ${err.message}`);
//     }
//   }
// }