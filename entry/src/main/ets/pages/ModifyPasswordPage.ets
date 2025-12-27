import { AccountType, PasswordRecord, PasswordRecordRequest } from '../model/PasswordRecord';
import { DatabaseManager } from '../database/DatabaseManager';
import { promptAction } from '@kit.ArkUI';
import { emitter } from '@kit.BasicServicesKit';
import { SecurityUtil } from '../utils/SecurityUtil';
import { EVENT_PASSWORD_CHANGED } from '../model/Event';
import { util } from '@kit.ArkTS';

@Component
export struct ModifyPasswordPage {
  private decoder = new util.TextDecoder();
  // private passwordController: TextInputController = new TextInputController();
  @Consume('pageStack') pageStack: NavPathStack;
  @StorageProp('statusBarHeight') statusBarHeight: number = 0;
  // 核心数据状态
  @State memberId: number = -1;
  @State recordId: number = -1; // 用于标识要修改的记录
  @State title: string = '';
  @State webURL: string = 'https://';
  @State account: string = '';
  @State selectedType: AccountType = AccountType.DEFAULT;
  @State userName: string = '';
  @State passwordRaw: string = '';
  // decryptedPasswordData: Uint8Array | null = null
  @State notes: string = '';
  @State showPassword: boolean = false;

  // 页面进入时，解析传递过来的参数
  async aboutToAppear(): Promise<void> {
    const passwordRecordOld = this.pageStack.getParamByName('ModifyPassword')[0] as PasswordRecord;
    if (passwordRecordOld) {
      this.memberId = passwordRecordOld.memberId;
      this.recordId = passwordRecordOld.id;
      // 初始化页面数据
      this.title = passwordRecordOld.title || '';
      this.userName = passwordRecordOld.userName || '';
      this.account = passwordRecordOld.account || '';
      this.webURL = passwordRecordOld.webURL || 'https://';
      this.notes = passwordRecordOld.notes || '';
      this.selectedType = passwordRecordOld.accountType || AccountType.DEFAULT;
      const decryptedPasswordData = await SecurityUtil.decrypt(passwordRecordOld.passwordEnc);
      console.error(this.convertUnit8ArrayToString(decryptedPasswordData));
      this.passwordRaw = this.convertUnit8ArrayToString(decryptedPasswordData);
      if (decryptedPasswordData) {
        decryptedPasswordData.fill(0); // 解密完就清理原 Uint8Array
      }
    }
  }

  // aboutToDisappear(): void {
  //   if (this.decryptedPasswordData) {
  //     this.decryptedPasswordData.fill(0);
  //     this.decryptedPasswordData = null;
  //     console.info('安全清理：原生内存已物理擦除');
  //     // promptAction.showToast({ message: '安全清理：密码已在内存中物理擦除' });
  //   }
  // }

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

  @Builder
  FormItem(label: string, placeholder: string, value: string, onUpdate: (v: string) => void, isPassword?: boolean,
    must?: boolean, maxLength?: number) {
    Row() {
      Row() {
        Text(label)
          .fontSize(16)
          .fontColor($r('app.color.text_color_black'))
        if (must) {
          Text("*")
            .fontSize(12)
            .fontColor('#ffef1212')
            .align(Alignment.TopStart)
        }
      }
      .width(80)

      TextInput({
        placeholder: placeholder,
        text: value,
      })
        .layoutWeight(1)
        .backgroundColor(Color.Transparent)
        .type(isPassword ? InputType.Password : InputType.Normal)
        .onChange((v: string) => onUpdate(v))
        .maxLength(maxLength)
        .cancelButton({ style: CancelButtonStyle.INPUT })
    }
    .width('100%')
    .padding({
      left: 14,
      right: 14,
      top: 9,
      bottom: 9
    })
    .backgroundColor($r('app.color.item_background_color'))
    .borderRadius(16)
  }

  build() {
    NavDestination() {
      Column() {
        // --- 自定义顶部栏 ---
        Row() {
          Text('取消')
            .fontSize(18)
            .fontColor('#fff52929')
            .onClick(() => this.pageStack.pop())
            .textAlign(TextAlign.Center)
            .align(Alignment.Center)
            .padding({ left: 10 })

          Text('修改密码')
            .fontSize(20)
            .fontWeight(FontWeight.Bold)
            .layoutWeight(1)
            .textAlign(TextAlign.Center)
            .align(Alignment.Top)

          Text('保存')
            .fontSize(18)
            .fontColor(this.title && this.passwordRaw ? $r('app.color.huawei_classical_blue') : $r('app.color.text_color_grey_lighter'))
            .fontWeight(FontWeight.Bold)
            .onClick(() => this.handleSave())
            .textAlign(TextAlign.Center)
            .align(Alignment.Center)
            .padding({ right: 10 })
        }
        .width('100%')
        .height(56)
        .padding(10)
        .alignItems(VerticalAlign.Center)

        // --- 表单内容 ---
        List({ space: 8 }) {
          ListItem() {
            this.FormItem('标题', '必填，最长15个字符', this.title, (v) => this.title = v, false, true, 15)
          }

          ListItem() {
            this.FormItem('用户名', '选填，最长20个字符', this.userName, (v) => this.userName = v, false, false, 20)
          }

          ListItem() {
            this.FormItem('账号', '如账号/邮箱等', this.account, (v) => this.account = v, false, false)
          }

          ListItem() {
            CustomInput({
              label: "密码",
              placeholder: "请输入密码 (必填)",
              value: this.passwordRaw,
              isPassword: true,
              must:true,
              onUpdate: (v) => {
                this.passwordRaw = v
              }
            })
          }

          ListItem() {
            this.FormItem('网址', '', this.webURL, (v) => this.webURL = v, false, false)
          }

          ListItem() {
            this.FormItem('备注', '其他补充信息', this.notes, (v) => this.notes = v, false, false)
          }

          ListItem() {
            Row() {
              Text('分类').width(80).fontSize(16)
              Select([
                { value: '未分类' },
                { value: '社交/资讯' },
                { value: '网页/邮箱' },
                { value: '金融/支付' },
                { value: '购物/生活' },
                { value: '工作/商务' },
                { value: '教育/学习' },
                { value: '影音/娱乐' },
                { value: '出行/旅游' },
                { value: '健康/医疗' },
                { value: '创作/设计' }
              ])
                .value(this.selectedType)
                .optionWidth('100%')
                .layoutWeight(1)
                .onSelect((index: number, value: string) => {
                  this.selectedType = value as AccountType;
                })
            }
            .width('100%')
            .padding({
              top: 9,
              bottom: 9,
              left: 14,
              right: 14
            })
            .backgroundColor($r('app.color.item_background_color'))
            .borderRadius(16)
          }
        }
        .width('100%')
        .padding({ left: 16, right: 16 })
        .layoutWeight(1)
      }
      .width('100%')
      .height('100%')
    }
    .hideTitleBar(true)
    .padding({
      top: px2vp(this.statusBarHeight),
      bottom: px2vp(this.statusBarHeight / 2.2)
    })
    .backgroundColor($r('app.color.background_color'))
  }

  // 修改数据到 RDB
  async handleSave(): Promise<void> {
    if (!this.title.trim() || !this.passwordRaw.trim()) {
      promptAction.showToast({ message: '请填写标题和密码' });
      return;
    }
    const encryptedPassword = await SecurityUtil.encrypt(this.passwordRaw);

    const request: PasswordRecordRequest = {
      memberId: Number(this.memberId),
      title: this.title,
      webURL: this.webURL,
      account: this.account,
      accountType: this.selectedType,
      userName: this.userName,
      passwordEnc: encryptedPassword,
      notes: this.notes,
      isFavorite: 0
    };

    try {
      await DatabaseManager.updatePassword(Number(this.recordId), request);
      promptAction.showToast({ message: '修改成功' });
      emitter.emit({ eventId: EVENT_PASSWORD_CHANGED });
      this.pageStack.pop();
    } catch (err) {
      console.error('修改密码失败', err);
      promptAction.showToast({ message: '修改失败，请检查数据库' });
    }
  }
}

@Component
struct CustomInput {
  @Prop label: string = '';
  @Prop placeholder: string = '';
  @Prop isPassword: boolean = false;
  @Prop must: boolean = false;
  @Link value: string; // 使用 @Link 与父组件双向绑定
  onUpdate: (value: string) => void = (value) => {
  };

  build() {
    Row() {
      Row() {
        Text(this.label)
          .fontSize(16)
          .fontColor($r('app.color.text_color_black'))
        if (this.must) {
          Text("*")
            .fontSize(12)
            .fontColor('#ffef1212')
            .align(Alignment.TopStart)
        }
      }
      .width(80)

      TextInput({
        placeholder: this.placeholder,
        text: this.value,
      })
        .layoutWeight(1)
        .backgroundColor(Color.Transparent)
        .type(InputType.Password)
        .onChange((v: string) => this.onUpdate(v))
        .cancelButton({ style: CancelButtonStyle.INPUT })
    }
    .width('100%')
    .padding({
      left: 14,
      right: 14,
      top: 9,
      bottom: 9
    })
    .backgroundColor($r('app.color.item_background_color'))
    .borderRadius(16)
  }
}
