import { AbilityConstant, common, ConfigurationConstant, UIAbility, Want } from '@kit.AbilityKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { window } from '@kit.ArkUI';
import { DatabaseManager } from '../database/DatabaseManager';
import { KeyboardAvoidMode } from '@ohos.arkui.UIContext'
import { SecurityUtil } from '../utils/SecurityUtil';
import { emitter } from '@kit.BasicServicesKit';
import { EVENT_ABILITY_ON_BACKGROUND, EVENT_PASSWORD_CHANGED } from '../model/Event';
import { MasterPasswordManager } from '../utils/MasterPasswordManager';
import { ThemeManager } from '../utils/ThemeManager';

const DOMAIN = 0x0000;

export default class EntryAbility extends UIAbility {
  // public static isAuthPassed:boolean = false;
  onCreate(want: Want, launchParam: AbilityConstant.LaunchParam): void {
    DatabaseManager.init(this.context);
    try {
      this.context.getApplicationContext().setColorMode(ConfigurationConstant.ColorMode.COLOR_MODE_NOT_SET);
    } catch (err) {
      hilog.error(DOMAIN, 'testTag', 'Failed to set colorMode. Cause: %{public}s', JSON.stringify(err));
    }
    hilog.info(DOMAIN, 'testTag', '%{public}s', 'Ability onCreate');
  }

  onDestroy(): void {
    hilog.info(DOMAIN, 'testTag', '%{public}s', 'Ability onDestroy');
  }

  // 挂载UI的地方
  // Main window is created, set main page for this ability
  async onWindowStageCreate(windowStage: window.WindowStage): Promise<void> {
    //初始化秘钥
    await SecurityUtil.initKey();
    windowStage.getMainWindow().then((windowClass) => {
      // windowClass.setWindowPrivacyMode(true);
      // 设置窗口全屏（内容延伸到状态栏和导航栏下方）
      windowClass.setWindowLayoutFullScreen(true);
      // 设置状态栏属性
      // windowClass.setWindowSystemBarProperties({
      //   statusBarColor: '#00000000', // 设置状态栏背景为透明
      //   // statusBarContentColor: '#182431', // 设置状态栏文字/图标颜色（黑灰色，适合浅色背景）
      // });

      // 获取遮挡区域（避让区），这步可选，但在处理顶部边距时很有用
      let type = window.AvoidAreaType.TYPE_SYSTEM;
      let avoidArea = windowClass.getWindowAvoidArea(type);
      let topRectHeight = avoidArea.topRect.height;
      AppStorage.setOrCreate('statusBarHeight', topRectHeight);

      // windowClass.getUIContext().setKeyboardAvoidMode(KeyboardAvoidMode.NONE);
    });

    AppStorage.setOrCreate('isAuthOK', false);

    hilog.info(DOMAIN, 'testTag', '%{public}s', 'Ability onWindowStageCreate');
    windowStage.loadContent('pages/Index', (err) => {
      if (err.code) {
        hilog.error(DOMAIN, 'testTag', 'Failed to load the content. Cause: %{public}s', JSON.stringify(err));
        return;
      }
      hilog.info(DOMAIN, 'testTag', 'Succeeded in loading the content.');
    });
  }

  onWindowStageDestroy(): void {
    // Main window is destroyed, release UI related resources
    hilog.info(DOMAIN, 'testTag', '%{public}s', 'Ability onWindowStageDestroy');
    emitter.off(EVENT_ABILITY_ON_BACKGROUND);
    emitter.off(EVENT_PASSWORD_CHANGED);
  }

  onForeground(): void {
    // Ability has brought to foreground
    // UI露脸时刻
    hilog.info(DOMAIN, 'testTag', '%{public}s', 'Ability onForeground');
    AppStorage.setOrCreate('isAppForeground', Date.now());

    // if (EntryAbility.isAuthPassed) {
    //   EntryAbility.isAuthPassed = false;
    // }
  }

  onBackground(): void {
    // Ability has back to background
    // 用户按了 Home 键或切到别的 App
    hilog.info(DOMAIN, 'testTag', '%{public}s', 'Ability onBackground');
    AppStorage.setOrCreate("isAuthOK", false);
    emitter.emit({ eventId: EVENT_ABILITY_ON_BACKGROUND })
  }
}