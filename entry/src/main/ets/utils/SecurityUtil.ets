import { huks } from '@kit.UniversalKeystoreKit';
import { cryptoFramework } from '@kit.CryptoArchitectureKit';
import { util } from '@kit.ArkTS';

export class SecurityUtil {
  // 最好不要再动这个了
  private static readonly KEY_ALIAS = 'MeowMeow_AesGcm_Key';
  private static readonly AES_KEY_SIZE = huks.HuksKeySize.HUKS_AES_KEY_SIZE_256;
  private static readonly IV_SIZE = 12; // GCM 标准

  /* =========================
   *  Key Generation Options
   * ========================= */
  private static readonly genOptions: huks.HuksOptions = {
    properties: [
      { tag: huks.HuksTag.HUKS_TAG_ALGORITHM, value: huks.HuksKeyAlg.HUKS_ALG_AES },
      { tag: huks.HuksTag.HUKS_TAG_KEY_SIZE, value: SecurityUtil.AES_KEY_SIZE },
      {
        tag: huks.HuksTag.HUKS_TAG_PURPOSE,
        value:
        huks.HuksKeyPurpose.HUKS_KEY_PURPOSE_ENCRYPT |
        huks.HuksKeyPurpose.HUKS_KEY_PURPOSE_DECRYPT
      },
      { tag: huks.HuksTag.HUKS_TAG_BLOCK_MODE, value: huks.HuksCipherMode.HUKS_MODE_GCM },
      { tag: huks.HuksTag.HUKS_TAG_PADDING, value: huks.HuksKeyPadding.HUKS_PADDING_NONE },
      // { tag: huks.HuksTag.HUKS_TAG_DIGEST, value: huks.HuksKeyDigest.HUKS_DIGEST_NONE },
    ]
  };

  /* =========================
   *  Key Initialization
   * ========================= */
  static async initKey(): Promise<void> {
    const emptyOptions: huks.HuksOptions = { properties: [] };

    const exists = await huks.hasKeyItem(SecurityUtil.KEY_ALIAS, emptyOptions);
    if (exists) {
      return;
    }

    await huks.generateKeyItem(SecurityUtil.KEY_ALIAS, SecurityUtil.genOptions);
  }

  /* =========================
   *  Encrypt
   * ========================= */
  static async encrypt(plainText: string): Promise<string> {
    // console.error(plainText);
    const encoder = new util.TextEncoder();
    const plainData = encoder.encodeInto(plainText);
    // console.error(SecurityUtil.uint8ArrayToHex(plainData));

    // 生成随机 IV
    const random = cryptoFramework.createRandom();
    const iv = random.generateRandomSync(SecurityUtil.IV_SIZE).data;

    const encryptOptions: huks.HuksOptions = {
      properties: [
        { tag: huks.HuksTag.HUKS_TAG_ALGORITHM, value: huks.HuksKeyAlg.HUKS_ALG_AES },
        { tag: huks.HuksTag.HUKS_TAG_KEY_SIZE, value: SecurityUtil.AES_KEY_SIZE },
        { tag: huks.HuksTag.HUKS_TAG_PURPOSE, value: huks.HuksKeyPurpose.HUKS_KEY_PURPOSE_ENCRYPT },
        { tag: huks.HuksTag.HUKS_TAG_BLOCK_MODE, value: huks.HuksCipherMode.HUKS_MODE_GCM },
        { tag: huks.HuksTag.HUKS_TAG_PADDING, value: huks.HuksKeyPadding.HUKS_PADDING_NONE },
        { tag: huks.HuksTag.HUKS_TAG_NONCE, value: iv }
      ],
      inData: plainData
    };
    const session = await huks.initSession(SecurityUtil.KEY_ALIAS, encryptOptions);
    const result = await huks.finishSession(
      session.handle,
      encryptOptions,
      // plainData
    );

    const cipherWithTag = result.outData as Uint8Array;

    // 约定：最后 16 字节是 GCM Tag
    const tagLenBytes = 16;

    const cipherText = cipherWithTag.slice(0, cipherWithTag.length - tagLenBytes);
    const authTag = cipherWithTag.slice(cipherWithTag.length - tagLenBytes);

    // 存储：IV || CipherText || AuthTag
    const combined = new Uint8Array(
      iv.length + cipherText.length + authTag.length
    );
    combined.set(iv, 0);
    combined.set(cipherText, iv.length);
    combined.set(authTag, iv.length + cipherText.length);
    // console.error(`combined=${SecurityUtil.uint8ArrayToHex(combined)}`);
    // console.error(`iv=${SecurityUtil.uint8ArrayToHex(iv)}`);
    // console.error(`chipherText=${SecurityUtil.uint8ArrayToHex(cipherText)}`);
    // console.error(`authTag=${SecurityUtil.uint8ArrayToHex(authTag)}`);

    return new util.Base64Helper().encodeToStringSync(combined);
  }

  /* =========================
   *  Decrypt
   * ========================= */
  static async decrypt(cipherBase64: string): Promise<Uint8Array> {
    const base64Helper = new util.Base64Helper();
    const combined = base64Helper.decodeSync(cipherBase64);

    const iv = combined.slice(0, SecurityUtil.IV_SIZE);
    const tagLenBytes = 16;
    const cipherText = combined.slice(
      SecurityUtil.IV_SIZE,
      combined.length - tagLenBytes
    );
    const authTag = combined.slice(combined.length - tagLenBytes);

    // console.error(`combined=${SecurityUtil.uint8ArrayToHex(combined)}`);
    // console.error(`iv=${SecurityUtil.uint8ArrayToHex(iv)}`);
    // console.error(`chipherText=${SecurityUtil.uint8ArrayToHex(cipherText)}`);
    // console.error(`authTag=${SecurityUtil.uint8ArrayToHex(authTag)}`);

    const decryptOptions: huks.HuksOptions = {
      properties: [
        { tag: huks.HuksTag.HUKS_TAG_ALGORITHM, value: huks.HuksKeyAlg.HUKS_ALG_AES },
        { tag: huks.HuksTag.HUKS_TAG_KEY_SIZE, value: SecurityUtil.AES_KEY_SIZE },
        { tag: huks.HuksTag.HUKS_TAG_PURPOSE, value: huks.HuksKeyPurpose.HUKS_KEY_PURPOSE_DECRYPT },
        { tag: huks.HuksTag.HUKS_TAG_BLOCK_MODE, value: huks.HuksCipherMode.HUKS_MODE_GCM },
        { tag: huks.HuksTag.HUKS_TAG_PADDING, value: huks.HuksKeyPadding.HUKS_PADDING_NONE },
        { tag: huks.HuksTag.HUKS_TAG_NONCE, value: iv },
        { tag: huks.HuksTag.HUKS_TAG_AE_TAG, value: authTag }
      ],
      inData: cipherText
    };

    const session = await huks.initSession(SecurityUtil.KEY_ALIAS, decryptOptions);
    // console.error("执行完了huks.initSession(SecurityUtil.KEY_ALIAS, decryptOptions)")
    const result = await huks.finishSession(
      session.handle,
      decryptOptions,
    );
    // console.error(SecurityUtil.uint8ArrayToHex(result.outData as Uint8Array))
    // return new util.TextDecoder().decodeWithStream(
    //   result.outData as Uint8Array
    // );
    return result.outData as Uint8Array;
  }

  static uint8ArrayToHex(data: Uint8Array): string {
    return Array.from(data)
      .map(b => b.toString(16).padStart(2, '0'))
      .join(' ');
  }
}
