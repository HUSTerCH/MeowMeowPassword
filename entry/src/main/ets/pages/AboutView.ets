import { promptAction } from '@kit.ArkUI';
import { MasterPasswordManager } from '../utils/MasterPasswordManager';
import { VibratorUtil } from '../utils/VibratorUtil';
import { common, Want } from '@kit.AbilityKit';
import { emitter } from '@kit.BasicServicesKit';
import { EVENT_BIO_AUTH_CLOSED, EVENT_PASSWORD_CHANGED } from '../model/Event';
import { productViewManager } from '@kit.AppGalleryKit';
import { ThemeManager } from '../utils/ThemeManager';

@Component
export struct AboutView {
  @Consume('pageStack') pageStack: NavPathStack;
  @StorageProp('statusBarHeight') statusBarHeight: number = 0;
  // 模拟设置状态
  @State themeMode: string = '跟随系统';
  @State isBioAuthEnabled: boolean = false;
  @State autoLockTime: string = '立即';
  private isInitialRender: boolean = true; // 锁：标记是否为初始渲染
  // 定义主题模式选项
  private themeOptions: SelectOption[] = [
    { value: '跟随系统' },
    { value: '浅色' },
    { value: '深色' }
  ];

  async aboutToAppear(): Promise<void> {
    // 1. 读取保存的主题模式
    const savedMode = await ThemeManager.getThemeMode(getContext(this));
    this.themeMode = savedMode;

    this.isBioAuthEnabled = await MasterPasswordManager.isBiometricEnabled(getContext(this));
    // console.error("isBioAuthEnabled:", this.isBioAuthEnabled);
    setTimeout(() => {
      this.isInitialRender = false;
    }, 100)
    emitter.on({ eventId: EVENT_BIO_AUTH_CLOSED }, async () => {
      this.isBioAuthEnabled = await MasterPasswordManager.isBiometricEnabled(getContext(this));
    })
  }

  aboutToDisappear(): void {
    emitter.off(EVENT_PASSWORD_CHANGED)
  }

  build() {
    Column() {
      // --- 1. 顶部 Header ---
      this.HeaderSection()

      List({ space: 12 }) {
        // --- 2. 安全设置组 ---
        ListItemGroup({ header: this.GroupTitle('安全与认证'), space: 5 }) {
          this.SettingItem('独立密码', '修改', () => {
            this.pageStack.pushPathByName('ModifyMasterPassword', null);
          })
          this.SettingItemWithToggle('生物识别验证', (v) => {
            this.isBioAuthEnabled = v;
            VibratorUtil.triggerHard();
            MasterPasswordManager.setBiometricEnabled(getContext(this), this.isBioAuthEnabled);
            promptAction.showToast({ message: v ? '已开启生物识别' : '已关闭生物识别' });
          })
        }

        // --- 3. 个性化组 ---
        ListItemGroup({ header: this.GroupTitle('个性化'), space: 5 }) {
          this.SettingItemWithSelect('外观模式', this.themeOptions, this.themeMode, (index, val) => {
            this.themeMode = val;
            this.handleThemeChange(val);
          })
        }

        // --- 4. 关于与支持 ---
        ListItemGroup({ header: this.GroupTitle('支持'), space: 5 }) {
          this.SettingItem('关于', ``, () => {
            this.pageStack.pushPathByName('AboutAuthor', null);
          })
          this.SettingItem('去吐槽', '', () => {
            const context = getContext(this) as common.UIAbilityContext;
            this.jumpToAppGallery(context);
          })
        }
      }
      .width('100%')
      .layoutWeight(1)
      .padding({ left: 16, right: 16 })
      .edgeEffect(EdgeEffect.Spring)
      .sticky(StickyStyle.Header)
    }
    .width('100%')
    .height('100%')
    .backgroundColor($r('app.color.background_color'))
  }

  // 顶部 Logo 与 版本信息
  @Builder
  HeaderSection() {
    Column({ space: 8 }) {
      // 占位 Logo
      Image($r('app.media.startIconMeowMeow_144')) // 确保你有这个图标
        .width(80)
        .height(80)
        .borderRadius(20)
        .shadow({ radius: 10, color: '#20000000' })

      Text('喵喵密码本')
        .fontSize(20)
        .fontWeight(FontWeight.Bold)

      Text('本地硬件级加密密码本')
        .fontSize(14)
        .fontColor($r('app.color.text_color_grey'))
      Text('v1.0.0')
        .fontSize(14)
        .fontColor($r('app.color.text_color_grey_lighter'))
    }
    .width('100%')
    .padding({ top: 40, bottom: 30 })
  }

  // 分组标题
  @Builder
  GroupTitle(title: string) {
    Text(title)
      .fontSize(13)
      .fontColor($r('app.color.text_color_grey_lighter'))
      .margin({ left: 8, bottom: 8, top: 12 })
  }

  // 通用设置项（带右箭头）
  @Builder
  SettingItem(title: string, value: string, onClick: () => void) {
    ListItem() {
      Row() {
        Text(title).fontSize(16).fontColor($r('app.color.text_color_black'))
        Blank()
        Text(value).fontSize(14).fontColor($r('app.color.text_color_grey_lighter')).margin({ right: 4 })
        SymbolGlyph($r('sys.symbol.chevron_right'))
          .fontSize(18)
          .fontColor(['#BBBBBB'])
      }
      .width('100%')
      .padding(16)
      .backgroundColor($r('app.color.item_background_color'))
      .borderRadius(12)
    }
    .onClick(onClick)
  }

  @Builder
  SettingItemWithSelect(title: string, options: SelectOption[], value: string,
    onSelect: (index: number, value: string) => void) {
    ListItem() {
      Row() {
        Text(title).fontSize(16).fontColor($r('app.color.text_color_black'))

        Blank()

        // --- 核心修改：无边框 Select ---
        Select(options)
          .value(this.themeMode)
          .font({ size: 14, weight: FontWeight.Regular })
          .fontColor($r('app.color.text_color_grey_lighter')) // 与之前的 Text(value) 颜色保持一致
          .selectedOptionFont({ size: 14, weight: FontWeight.Medium })
          .optionFont({ size: 14, weight: FontWeight.Regular })
          // 务实处理：隐藏背景和边框，使其看起来像普通文字
          .backgroundColor(Color.Transparent)
          .height(40)
          .padding({ left: 10, right: 0 }) // 减小内边距，靠右对齐
          .onSelect((index, val) => {
            onSelect(index, val);
          })

        // 下拉框自带箭头，所以不需要再额外写 SymbolGlyph($r('sys.symbol.chevron_right'))
      }
      .width('100%')
      .padding({
        left: 16,
        right: 10,
        top: 4,
        bottom: 4
      }) // 调整 padding 适配 Select 的高度
      .backgroundColor($r('app.color.item_background_color'))
      .borderRadius(12)
    }
  }

  // 带开关的设置项
  @Builder
  SettingItemWithToggle(title: string, onChange: (v: boolean) => void) {
    ListItem() {
      Row() {
        Text(title).fontSize(16).fontColor($r('app.color.text_color_black'))
        Blank()
        Toggle({ type: ToggleType.Switch, isOn: this.isBioAuthEnabled })
          .selectedColor($r('app.color.huawei_classical_blue'))
          .onChange((v: boolean) => {
            // --- 核心修正：如果是初始化阶段的变化，闭嘴，不准弹窗 ---
            if (this.isInitialRender) {
              return;
            }
            onChange(v);
          })
      }
      .width('100%')
      .padding({
        top: 10,
        bottom: 10,
        left: 16,
        right: 16
      })
      .backgroundColor($r('app.color.item_background_color'))
      .borderRadius(12)
    }
  }

  private async jumpToAppGallery(context: common.UIAbilityContext) {
    const bundleName = 'com.fengsheng.meowmeowpass';

    try {
      const request: Want = {
        parameters: {
          // 此处填入要加载的应用包名，例如： bundleName: "com.huawei.hmsapp.appgallery"
          bundleName: bundleName
        }
      };
      productViewManager.loadProduct(this.getUIContext().getHostContext() as common.UIAbilityContext, request, {});
    } catch (err) {
    }
  }

  // AboutView 内部增加处理函数
  private handleThemeChange(mode: string) {
    // let colorMode = ConfigurationConstant.ColorMode.COLOR_MODE_NOT_SET;
    //
    // if (mode === '浅色') {
    //   colorMode = ConfigurationConstant.ColorMode.COLOR_MODE_LIGHT;
    // } else if (mode === '深色') {
    //   colorMode = ConfigurationConstant.ColorMode.COLOR_MODE_DARK;
    // }
    //
    // // 提示：实际应用中需要获取当前的 windowStage 并设置
    // getContext(this).getApplicationContext().setColorMode(colorMode);
    // 1. 应用主题
    ThemeManager.applyTheme(getContext(this), mode);
    // 2. 持久化存储
    ThemeManager.saveThemeMode(getContext(this), mode);

    promptAction.showToast({ message: `外观已切换为：${mode}` });
  }
}