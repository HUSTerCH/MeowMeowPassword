// import { AuthPage } from './AuthPage';
import { HomeView } from './HomeView';
import { AboutView } from './AboutView';
import { PasswordListView } from './PasswordListView';
import { Member } from '../model/Member';
import { AddPasswordPage } from './AddPasswordPage';
import { MasterPasscodeAuthPage } from './MasterPasscodeAuthPage';
import { SetupMasterPasswordPage } from './SetupMasterPasswordPage';
import { MasterPasswordManager } from '../utils/MasterPasswordManager';
import { ModifyMasterPassword } from './ModifyMasterPasswordPage';
import { AboutAuthorPage } from './AboutAuthorPage';
import { ModifyPasswordPage } from './ModifyPasswordPage';
import { PasswordRecord } from '../model/PasswordRecord';
import { DocumentViewerPage } from './DocumentViewerPage';

@Entry
@Component
struct Index {
  @State currentIndex: number = 0 // 当前选中的页签索引
  private controller: TabsController = new TabsController()
  @StorageProp('isAuthOK') isAuthOK: boolean = false;
  @StorageProp('statusBarHeight') statusBarHeight: number = 0;
  @Provide('pageStack') pageStack: NavPathStack = new NavPathStack();
  @StorageLink("hasMasterPasscode") hasMasterPwd: boolean = false;

  aboutToAppear(): void {
    // 异步检查首选项
    MasterPasswordManager.hasSetMasterPassword(getContext(this)).then(res => {
      this.hasMasterPwd = res;
    })
  }

  @Builder
  PageMap(name: string, param: Object) {
    if (name === 'PasswordList') {
      PasswordListView({ member: param as Member })
    } else if (name === "AddPassword") {
      AddPasswordPage()
    } else if (name === "ModifyPassword") {
      ModifyPasswordPage()
    } else if (name === "SetupMasterPassword") {
      SetupMasterPasswordPage()
    } else if (name === "ModifyMasterPassword") {
      ModifyMasterPassword()
    } else if (name === "AboutAuthor") {
      AboutAuthorPage()
    } else if (name === "DocumentViewer") {
      DocumentViewerPage()
    }
    // 以后有新页面在这里继续 if (name === 'xxx')
  }

  // 自定义页签的外观
  @Builder
  TabBuilder(title: string, index: number, icon: Resource) {
    Column() {
      SymbolGlyph(icon)
        .fontSize(24)
        .margin({ bottom: 4 })
        .align(Alignment.Center)
        .fontColor([this.currentIndex === index ? '#007DFF' : '#182431']) // 选中时变蓝色
      Text(title)
        .fontSize(10)
        .fontColor(this.currentIndex === index ? '#007DFF' : '#182431')
    }
    .width('100%')
    .height(50)
    .justifyContent(FlexAlign.Center)
  }

  build() {
    Stack() {
      if (this.isAuthOK) {
        Navigation(this.pageStack) {
          Column() {
            Tabs({ barPosition: BarPosition.End, controller: this.controller }) {
              // --- 子页面 1：主页 ---
              TabContent() {
                HomeView() // 成员列表组件
              }.tabBar(this.TabBuilder('主页', 0, $r('sys.symbol.house_circle')))

              // --- 子页面 2：关于 ---
              TabContent() {
                AboutView() // 设置组件
              }.tabBar(this.TabBuilder('设置', 1, $r('sys.symbol.gearshape')))
            }
            .onChange((index: number) => {
              this.currentIndex = index
            })
            .vertical(false)
            .barHeight(56)
            .width('100%')
            .height('100%')
            .backgroundColor('#EDEFF1')
            // .background('#FF0000')
            .padding({ top: px2vp(this.statusBarHeight), bottom: px2vp(this.statusBarHeight / 2.2) })
          }
        }
        .navDestination(this.PageMap) // 绑定映射关系
        .mode(NavigationMode.Stack) // 强制栈模式，适合手机体验
        .transition(
          TransitionEffect.OPACITY
            .combine(TransitionEffect.scale({ x: 0.95, y: 0.95 }))
            .animation({ duration: 700, curve: Curve.Friction })
        )
      } else {
        // AuthPage()
        if (this.hasMasterPwd) {
          MasterPasscodeAuthPage()
            .transition(
              TransitionEffect.OPACITY
                .combine(TransitionEffect.scale({ x: 1.05, y: 1.05 }))
                .animation({ duration: 700, curve: Curve.Sharp })
            )
        } else {
          SetupMasterPasswordPage()
        }
      }
    }
    .width('100%')
    .height('100%')
  }
}


