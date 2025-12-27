export class HashUtil {
  static  calculateSyncHash(str: string): string {
    let hash = 0x811c9dc5;
    for (let i = 0; i < str.length; i++) {
      hash ^= str.charCodeAt(i);
      // 这里的位运算是为了模拟 32 位无符号整数乘法
      hash += (hash << 1) + (hash << 4) + (hash << 7) + (hash << 8) + (hash << 24);
    }
    // 返回 16 进制字符串，保证唯一性且易读
    return (hash >>> 0).toString(16).padStart(8, '0');
  }
}