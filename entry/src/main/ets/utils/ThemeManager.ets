import { preferences } from '@kit.ArkData';
import { ConfigurationConstant } from '@kit.AbilityKit';

export class ThemeManager {
  private static readonly PREF_NAME = 'theme_pref';
  private static readonly KEY_MODE = 'theme_mode';

  // 保存模式到本地
  static async saveThemeMode(context: Context, mode: string) {
    const pref = await preferences.getPreferences(context, ThemeManager.PREF_NAME);
    await pref.put(ThemeManager.KEY_MODE, mode);
    await pref.flush();
  }

  // 获取本地保存的模式
  static async getThemeMode(context: Context): Promise<string> {
    const pref = await preferences.getPreferences(context, ThemeManager.PREF_NAME);
    return (await pref.get(ThemeManager.KEY_MODE, '跟随系统')) as string;
  }

  // 将字符串映射为系统常量并应用
  static applyTheme(context: Context, mode: string) {
    let colorMode = ConfigurationConstant.ColorMode.COLOR_MODE_NOT_SET;
    if (mode === '浅色') {
      colorMode = ConfigurationConstant.ColorMode.COLOR_MODE_LIGHT;
    } else if (mode === '深色') {
      colorMode = ConfigurationConstant.ColorMode.COLOR_MODE_DARK;
    }
    // 调用系统级 API 切换主题
    context.getApplicationContext().setColorMode(colorMode);
  }
}