import { preferences } from '@kit.ArkData';
import { cryptoFramework } from '@kit.CryptoArchitectureKit';
import { util } from '@kit.ArkTS';

export class MasterPasswordManager {
  private static readonly STORE_NAME = 'MeowMeowConfig';
  private static readonly KEY_MASTER_PWD = 'master_password_hash';
  private static readonly KEY_BIOMETRIC_ENABLE = 'biometric_enable';

  // 1. 检查是否设置过主密码
  static async hasSetMasterPassword(context: Context): Promise<boolean> {
    const pref = await preferences.getPreferences(context, MasterPasswordManager.STORE_NAME);
    const hash = await pref.get(MasterPasswordManager.KEY_MASTER_PWD, '');
    console.error("主密码哈希：" + hash.toString());
    return hash.toString().length > 0;
  }

  // 2. 保存主密码（存储 SHA-256 哈希）
  static async saveMasterPassword(context: Context, password: string): Promise<void> {
    const pref = await preferences.getPreferences(context, MasterPasswordManager.STORE_NAME);
    const hashData = await MasterPasswordManager.hashPassword(password);
    await pref.put(MasterPasswordManager.KEY_MASTER_PWD, hashData);
    await pref.flush();
  }

  // 3. 校验主密码
  static async verifyPassword(context: Context, input: string): Promise<boolean> {
    const pref = await preferences.getPreferences(context, MasterPasswordManager.STORE_NAME);
    const savedHash = await pref.get(MasterPasswordManager.KEY_MASTER_PWD, '') as string;
    const inputHash = await MasterPasswordManager.hashPassword(input);
    return savedHash === inputHash;
  }

  // 4. 生物识别开关管理
  static async setBiometricEnabled(context: Context, enabled: boolean) {
    const pref = await preferences.getPreferences(context, MasterPasswordManager.STORE_NAME);
    await pref.put(MasterPasswordManager.KEY_BIOMETRIC_ENABLE, enabled);
    await pref.flush();
  }

  static async isBiometricEnabled(context: Context): Promise<boolean> {
    const pref = await preferences.getPreferences(context, MasterPasswordManager.STORE_NAME);
    return await pref.get(MasterPasswordManager.KEY_BIOMETRIC_ENABLE, false) as boolean;
  }

  private static async hashPassword(password: string): Promise<string> {
    const encoder = new util.TextEncoder();
    const data = encoder.encodeInto(password);
    console.error("hashPassword() data:" + data);
    const md = cryptoFramework.createMd('SHA256');
    await md.update({ data: data });
    const result = await md.digest();
    return new util.Base64Helper().encodeToStringSync(result.data);
  }
}