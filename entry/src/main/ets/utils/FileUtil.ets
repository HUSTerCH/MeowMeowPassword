// import { fileIo as fs } from '@kit.CoreFileKit';
// import { common } from '@kit.AbilityKit';
//
// export class FileUtil {
//   // 将外部 URI 图片拷贝到应用内部，并返回内部路径
//   static async saveUserAvatar(context: common.Context, uri: string): Promise<string> {
//     // 1. 获取应用沙盒目录
//     const filesDir = context.filesDir;
//     // 2. 生成一个唯一的文件名
//     const fileName = `avatar_${Date.now()}.jpg`;
//     const destPath = `${filesDir}/${fileName}`;
//
//     // 3. 拷贝文件 (从系统相册 URI 拷贝到私有目录)
//     let file = await fs.open(uri, fs.OpenMode.READ_ONLY);
//     let destFile = await fs.open(destPath, fs.OpenMode.CREATE | fs.OpenMode.READ_WRITE);
//     await fs.copyFile(file.fd, destFile.fd);
//
//     fs.closeSync(file);
//     fs.closeSync(destFile);
//
//     return fileName; // 只返回文件名，这样即便应用升级路径变了，我们也能拼接出来
//   }
// }