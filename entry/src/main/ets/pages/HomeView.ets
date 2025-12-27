import { Member, MemberRole } from "../model/Member"
import { DatabaseManager } from "../database/DatabaseManager";
import { emitter } from "@kit.BasicServicesKit";
import { EVENT_PASSWORD_CHANGED } from "../model/Event";
import { VibratorUtil } from "../utils/VibratorUtil";
import { promptAction } from "@kit.ArkUI";
import { HashUtil } from "../utils/HashUtil";

@Component
export struct HomeView {
  @State members: Member[] = []
  @State selectedMember: Member | undefined = undefined;
  // 刷新计数器，用于强制触发 UI 重建
  @State refreshTrigger: number = 0;
  @State isEditMode: boolean = false; // 核心状态：是否处于编辑模式

  aboutToAppear(): void {
    this.refreshMembers();
    // 【核心新增】订阅事件
    emitter.on({ eventId: EVENT_PASSWORD_CHANGED }, () => {
      console.info('接收到刷新通知');
      // 稍微给数据库一点缓冲时间
      setTimeout(() => {
        this.refreshMembers();
      }, 50);
    });
  }

  aboutToDisappear(): void {
    emitter.off(EVENT_PASSWORD_CHANGED);
  }

  dialogController: CustomDialogController = new CustomDialogController({
    builder: AddMemberDialog({
      confirm: async (role: MemberRole, remark: string, themeColor: string): Promise<void> => {
        // this.saveMemberToRDB(role, remark);
        try {
          await DatabaseManager.insertMember({
            role: role,
            remark: remark,
            passwordCount: 0,
            avatar: 'app.media.startIcon',
            themeColor: themeColor
          });
          this.refreshMembers();
        } catch (err) {
          console.log("插入失败")
        }

      }
    }),
    alignment: DialogAlignment.Bottom, // 弹窗从底部弹出，方便单手操作
    offset: { dx: 0, dy: -20 }
  });
  editMemberDialogController: CustomDialogController = new CustomDialogController({
    builder: EditMemberDialog({
      member: this.selectedMember,
      confirm: async (id, role, remark, color) => {
        await DatabaseManager.updateMember(id, {
          role,
          remark,
          themeColor: color
        });
        this.refreshMembers();
        promptAction.showToast({ message: "修改成功" })
      }
    }),
    alignment: DialogAlignment.Bottom,
    offset: { dx: 0, dy: -20 }
  });

  // 3. 封装查询逻辑
  async refreshMembers() {
    try {
      const data = await DatabaseManager.queryAllMembers();
      // ArkTS 的 @State 变量一旦被赋值，UI 会自动重新渲染
      this.members = [...data];
      this.refreshTrigger++;
    } catch (err) {
      console.error('刷新列表失败');
    }
  }

  // --- 3. 删除确认逻辑 ---
  private confirmDelete(member: Member) {
    AlertDialog.show({
      title: '删除成员',
      message: `确定要删除“${member.remark}”及其所有关联密码吗？此操作不可撤销。`,
      autoCancel: true,
      alignment: DialogAlignment.Bottom,
      offset: { dx: 0, dy: -20 },
      primaryButton: {
        value: '取消',
        action: () => {
        }
      },
      secondaryButton: {
        value: '确认删除',
        fontColor: Color.Red,
        action: () => {
          this.doDeleteMember(member);
        }
      }
    })
  }

  private async doDeleteMember(member: Member) {
    // 务实处理：1. 数据库删除成员 2. 数据库级联删除该成员所有密码 3. 更新 UI
    await DatabaseManager.deleteMember(Number(member.id));
    promptAction.showToast({ message: '成员已删除' });
    this.refreshMembers();
  }

  build() {
    Column() {
      // // 标题栏
      // Text('首页')
      //   .fontSize(26)
      //   .fontWeight(FontWeight.Bold)
      //   .width('100%')
      //   .margin({ top: 15, bottom: 10, left: 25 })
      // --- 修改后的标题栏 ---
      Row() {
        Text('首页')
          .fontSize(26)
          .fontWeight(FontWeight.Bold)

        Blank() // 自动撑开中间空间

        // 编辑/完成 按钮
        Button() {
          SymbolGlyph(this.isEditMode ? $r('sys.symbol.checkmark') : $r('sys.symbol.square_and_pencil'))
            .fontSize(28)
            .fontColor([this.isEditMode ? $r('app.color.huawei_classical_blue') : $r('app.color.text_color_black')])
            .fontWeight(FontWeight.Regular)
        }
        .backgroundColor(Color.Transparent)
        .onClick(() => {
          if (this.members.length <= 0) {
            promptAction.showToast({ message: '暂无成员' });
            return;
          }
          VibratorUtil.triggerSharp(); // 增加点击反馈
          this.isEditMode = !this.isEditMode;
        })
        .margin({ right: 40 })
      }
      .width('100%')
      .margin({ top: 15, bottom: 10, left: 25 })

      // 成员网格
      Grid() {
        ForEach(this.members, (item: Member) => {
          GridItem() {
            MemberCard({ member: item, isInEditMode: this.isEditMode, onDelete: (): void => this.confirmDelete(item) })
          }.gesture(
            LongPressGesture({ repeat: false, duration: 600 })
              .onAction((event: GestureEvent) => {
                this.selectedMember = item;
                this.editMemberDialogController.open();
              })
          )
        }, (item: Member) => {
          return HashUtil.calculateSyncHash(item.id + "_" + item.passwordCount + "_" + item.themeColor + "_" +
          item.role + "_" + item.remark);
        })

        // “添加成员”占位按钮
        if (!this.isEditMode) {
          GridItem() {
            AddMemberCard()
          }
          .onClick(() => {
            this.dialogController.open()
          })
        }
      }
      .columnsTemplate('1fr 1fr') // 2列布局
      .columnsGap(12)
      .rowsGap(12)
      .padding(16)
      .layoutWeight(1) // 占满剩余高度
    }
    .width('100%')
    .height('100%')
    .backgroundColor($r('app.color.background_color'))

    // .onVisibleAreaChange([0.0, 1.0], (isVisible: boolean, currentRatio: number) => {
    //   // isVisible 为 true 且 currentRatio >= 1.0
    //   // 意味着该组件完全显示在了屏幕上（从后台回到了前台）
    //   if (isVisible && currentRatio >= 0.3) {
    //     console.info('HomeView 重新可见，刷新成员数据');
    //     this.refreshMembers();
    //   }
    // })
  }
}


// --- 单个成员卡片组件 ---
@Component
struct MemberCard {
  member: Member | undefined = undefined;
  onDelete: () => void = () => {
  };
  @Prop @Watch('onEditModeChange') isInEditMode: boolean = false;
  @Consume('pageStack') pageStack: NavPathStack;
  @State shakeAngle: number = 0;
  private shakeTimer: number = -1;

  // 当 isEditMode 改变时触发动画
  onEditModeChange() {
    console.error("onEditModeChange：" + this.isInEditMode);
    if (this.isInEditMode) {
      this.startShake();
    } else {
      // 退出编辑模式时，重置角度
      this.stopShake();
      this.shakeAngle = 0;
    }
  }

  private startShake() {
    if (this.shakeTimer !== -1) {
      return; // 防止重复启动
    }

    let direction = 1;

    this.shakeTimer = setInterval(() => {
      animateTo({
        duration: 120,
        iterations: 1,
        curve: Curve.EaseInOut
      }, () => {
        this.shakeAngle = direction * 1.2;
      });

      direction *= -1;
    }, 140);
  }

  private stopShake() {
    if (this.shakeTimer !== -1) {
      clearInterval(this.shakeTimer);
      this.shakeTimer = -1;
    }

    animateTo({
      duration: 150,
      iterations: 1,
      curve: Curve.EaseOut
    }, () => {
      this.shakeAngle = 0;
    });
  }

  build() {
    Stack({ alignContent: Alignment.TopEnd }) {
      Column() {
        // 头像
        // 1. 头像显示 (分层设计：背景色 + 前景图标)
        Stack() {
          // 背景色层
          Circle()
            .width(60)
            .height(60)
            .fill(this.member?.themeColor)
            .animation({ duration: 300 }) // 颜色切换平滑过渡

          // 图标层 (白色半透明或纯白)
          SymbolGlyph($r('sys.symbol.person_fill'))
            .fontSize(40)
            .fontColor([$r('app.color.item_background_color')])
        }
        .width(60)
        .height(60)
        .margin({ bottom: 16 })

        // Image($r(this.member?.avatar))
        //   .width(48)
        //   .height(48)
        //   .margin({ bottom: 12 })
        Text(this.member?.remark)
          .fontSize(16)
          .fontWeight(FontWeight.Medium)
          .fontColor($r('app.color.text_color_black'))


        Text(`${this.member?.passwordCount} 条密码`)
          .fontSize(14)
          .fontColor($r('app.color.text_color_grey'))
          .margin({ top: 8 })

        Text(this.member?.role)
          .fontSize(12)
          .fontColor($r('app.color.text_color_grey_lighter'))
          .maxLines(1)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
          .margin({ top: 8 })
      }
      .width('100%')
      .padding(12)
      .aspectRatio(1)
      .backgroundColor($r('app.color.item_background_color'))
      .borderRadius(24) // 鸿蒙经典大圆角

      .shadow({
        radius: 10,
        color: '#10000000',
        offsetX: 0,
        offsetY: 4
      }) // 微阴影提升质感
      .onClick(() => {
        if (!this.isInEditMode) {
          console.info(`进入 ${this.member?.role} 的库`);
          // 后面在这里实现跳转
          this.pageStack.pushPathByName("PasswordList", this.member);
        }
      })

      // --- 编辑模式下的红色删除叉叉 ---
      if (this.isInEditMode) {
        Button() {
          SymbolGlyph($r('sys.symbol.xmark_circle_fill'))
            .fontSize(26)
            .fontColor([Color.Red])
            .backgroundColor($r('app.color.item_background_color')) // 给图标垫个白底，防止在深色背景下看不清
            .borderRadius(11)
        }
        .padding(0)
        .width(22)
        .height(22)
        .backgroundColor(Color.Transparent)
        .offset({ x: 5, y: -5 }) // 向外稍微偏移一点，更有悬浮感
        .transition(TransitionEffect.scale({ x: 0, y: 0 }).combine(TransitionEffect.OPACITY))
        .onClick((event) => {
          // 阻止事件冒泡，防止点击删除却触发了卡片的跳转
          this.onDelete();
        })
      }
    } // --- 应用旋转效果 ---
    // 务实提示：旋转中心设置在卡片中心点
    .rotate({
      angle: this.shakeAngle,
      x: 0,
      y: 0,
      z: 1
    })

  }
}

// --- “添加成员”卡片组件 ---
@Component
struct AddMemberCard {
  build() {
    Column() {
      SymbolGlyph($r('sys.symbol.plus')) // 使用系统图标库
        .fontSize(32)
        .fontColor([$r('app.color.text_color_dark_grey')])
      Text('添加成员')
        .fontSize(16)
        .fontColor($r('app.color.text_color_grey_lighter'))
        .margin({ top: 8 })
    }
    .width('100%')
    .aspectRatio(1) // 保持正方形
    .justifyContent(FlexAlign.Center)
    .border({ width: 2, color: $r('app.color.border_color_dashed'), style: BorderStyle.Dashed }) // 虚线边框
    .borderRadius(24)
  }
}


@CustomDialog
export struct AddMemberDialog {
  controller: CustomDialogController;
  // 定义输入状态
  @State nameRemark: string = '';
  @State selectedRole: MemberRole = MemberRole.SELF;
  @State selectIndex: number = 0;
  // --- 新增：颜色选择状态 ---
  @State selectedColor: string = '#007DFF'; // 默认华为蓝
  private commonColors: string[] = [
    // 红 / 粉
    '#F57C7C', // 柔和红
    '#EF9A9A', // 浅红
    '#F06292', // 玫瑰粉
    '#F48FB1', // 浅粉

    // 橙
    '#FFB74D', // 暖橙
    '#FFCC80', // 浅橙
    '#FFAB91', // 浅深橙

    // 黄
    '#FFF176', // 柠檬黄
    '#FFF59D', // 浅黄
    '#FFE082', // 琥珀色
    '#E6EE9C', // 浅黄绿

    // 绿
    '#C5E1A5', // 浅青柠
    '#A5D6A7', // 浅绿
    '#81C784', // 薄荷绿

    // 青
    '#80CBC4', // 浅青
    '#4DB6AC', // 柔青

    // 蓝
    '#81D4FA', // 天蓝
    '#90CAF9', // 浅蓝
    '#64B5F6', // 天空蓝
    '#9FA8DA', // 浅靛蓝

    // 紫
    '#7986CB', // 丁香紫
    '#BA68C8', // 薰衣草
    '#CE93D8', // 浅紫

    // 灰
    '#B0BEC5', // 蓝灰
    '#90A4AE', // 深蓝灰
    '#D7CCC8', // 暖灰
    '#CFD8DC'// 冷灰
  ];
  // 点击确认的回调函数（增加 color 参数）
  confirm: (role: MemberRole, remark: string, color: string) => void = (role, remark, color) => {

  };

  build() {
    Column({ space: 15 }) {
      Text('添加新成员')
        .fontSize(20)
        .fontWeight(FontWeight.Bold)
        .margin({ top: 5, bottom: 5 })

      // 1. 头像显示 (分层设计：背景色 + 前景图标)
      Stack() {
        // 背景色层
        Circle()
          .width(80)
          .height(80)
          .fill(this.selectedColor)
          .animation({ duration: 300 }) // 颜色切换平滑过渡

        // 图标层 (白色半透明或纯白)
        SymbolGlyph($r('sys.symbol.person_fill'))
          .fontSize(50)
          .fontColor([$r('app.color.item_background_color')])
      }
      .width(80)
      .height(80)

      // 2. 颜色选择器 (参考图 ee7487db)
      Row({ space: 12 }) {

        // 常用颜色遍历
        Scroll() {
          Row({ space: 12 }) {
            ForEach(this.commonColors, (color: string) => {
              // 使用 Stack 容器来实现叠加效果，内容居中对齐
              Stack({ alignContent: Alignment.Center }) {
                // --- 底层：主色大圆 ---
                Circle()
                  .width(28)
                  .height(28)
                  .fill(color)
                // 原来的边框逻辑可以去掉了，因为用同心圆代替了
                /* .border({ ... }) */

                // --- 顶层：白色内部同心圆 (仅选中时显示) ---
                if (this.selectedColor === color) {
                  Circle()
                  // 大小设置为外圆的一半左右，视觉效果较好
                    .width(14)
                    .height(14)
                    .fill($r('app.color.item_background_color'))
                    // 可选：添加一个简单的透明度过渡，让出现更自然
                    .transition(TransitionEffect.OPACITY.animation({ duration: 150 }))
                }
              }
              // --- 交互效果核心 ---
              // 1. 放大效果：选中时整体放大 1.2 倍，未选中恢复原状
              .scale(this.selectedColor === color ? { x: 1.1, y: 1.1 } : { x: 1, y: 1 })
              // 2. 动画过渡：让放大和同心圆出现的过程平滑顺畅
              .animation({ duration: 200, curve: Curve.EaseInOut })
              // 3. 点击事件
              .onClick(() => {
                // 务实建议：加上轻微震动反馈提升手感
                // VibratorUtil.triggerLight();
                this.selectedColor = color;
              })
            })
          }
          .padding({
            left: 5,
            right: 15,
            top: 5,
            bottom: 5
          })
        }
        .scrollable(ScrollDirection.Horizontal)
        .scrollBar(BarState.Off)
        .layoutWeight(1)
        .edgeEffect(EdgeEffect.Spring) // 关键：增加边缘回弹

      }
      .width('100%')
      .justifyContent(FlexAlign.Center)
      .margin({ bottom: 10 })

      // 3. 备注输入
      Column() {
        Text('备注名称').fontSize(14).fontColor($r('app.color.text_color_grey')).margin({ bottom: 8, left: 4 })
        TextInput({ placeholder: '例：自己/阿华/喵喵，限制6个字符', text: this.nameRemark })
          .id('remarkInput')
          .onChange((value: string) => this.nameRemark = value)
          .width('100%')
          .height(45)
          .maxLength(6)
      }
      .width('100%')
      .defaultFocus(true)
      .alignItems(HorizontalAlign.Start)

      // 4. 身份选择
      Column() {
        Text('身份关系').fontSize(14).fontColor($r('app.color.text_color_grey')).margin({ bottom: 8, left: 4 })
        Select([
          { value: '自己' }, { value: '爸爸' }, { value: '妈妈' },
          { value: '爷爷' }, { value: '奶奶' }, { value: '爱人' }, { value: '其他' }
        ])
          .selected(this.selectIndex)
          .value(this.selectedRole)
          .font({ size: 16 })
          .width('100%')
          .height(45)
          .onSelect((index: number, value: string) => {
            this.selectIndex = index;
            this.selectedRole = value as MemberRole;
          })
      }
      .width('100%')
      .alignItems(HorizontalAlign.Start)

      // 操作按钮
      Row({ space: 40 }) {
        Button('取消')
          .backgroundColor(Color.Transparent)
          .fontColor(Color.Gray)
          .onClick(() => this.controller.close())

        Button('确定')
          .width(100)
          .onClick(() => {
            if (this.nameRemark.trim() === '') {
              return;
            }
            // 提交时带上选中的颜色
            this.confirm(this.selectedRole, this.nameRemark, this.selectedColor);
            this.controller.close();
          })
      }
      .margin({ top: 10, bottom: 10 })
    }
    .padding(24)
    .backgroundColor($r('app.color.item_background_color'))
    .borderRadius(32)
    .width('100%')
  }
}

@CustomDialog
export struct EditMemberDialog {
  controller: CustomDialogController;
  @Prop member: Member;
  @State nameRemark: string = '';
  @State selectedRole: MemberRole = MemberRole.SELF;
  @State selectIndex: number = 0;
  @State selectedColor: string = '#007DFF';
  private commonColors: string[] = [
    '#F57C7C', '#EF9A9A', '#F06292', '#F48FB1',
    '#FFB74D', '#FFCC80', '#FFAB91',
    '#FFF176', '#FFF59D', '#FFE082', '#E6EE9C',
    '#C5E1A5', '#A5D6A7', '#81C784',
    '#80CBC4', '#4DB6AC',
    '#81D4FA', '#90CAF9', '#64B5F6', '#9FA8DA',
    '#7986CB', '#BA68C8', '#CE93D8',
    '#B0BEC5', '#90A4AE', '#D7CCC8', '#CFD8DC'
  ];
  confirm: (id: number, role: MemberRole, remark: string, color: string) => void =
    (id, role, remark, color) => {
    };

  aboutToAppear() {
    this.nameRemark = this.member.remark ?? '';
    this.selectedRole = this.member.role;
    this.selectedColor = this.member.themeColor;

    const roleIndexMap: Record<MemberRole, number> = {
      '自己': 0,
      '爸爸': 1,
      '妈妈': 2,
      '爷爷': 3,
      '奶奶': 4,
      '爱人': 5,
      '其他': 6
    };

    this.selectIndex = roleIndexMap[this.member.role] ?? 0;
  }

  build() {
    Column({ space: 15 }) {
      // 标题
      Text('修改成员信息')
        .fontSize(20)
        .fontWeight(FontWeight.Bold)
        .margin({ top: 5, bottom: 5 });

      // 头像显示
      Stack() {
        Circle()
          .width(80)
          .height(80)
          .fill(this.selectedColor)
          .animation({ duration: 300 });

        SymbolGlyph($r('sys.symbol.person_fill'))
          .fontSize(50)
          .fontColor([$r('app.color.item_background_color')]);
      }
      .width(80)
      .height(80);

      // 颜色选择器
      Row({ space: 12 }) {
        Scroll() {
          Row({ space: 12 }) {
            ForEach(this.commonColors, (color: string) => {
              Stack({ alignContent: Alignment.Center }) {
                Circle()
                  .width(28)
                  .height(28)
                  .fill(color);

                if (this.selectedColor === color) {
                  Circle()
                    .width(14)
                    .height(14)
                    .fill($r('app.color.item_background_color'))
                    .transition(TransitionEffect.OPACITY.animation({ duration: 150 }));
                }
              }
              .scale(this.selectedColor === color ? { x: 1.1, y: 1.1 } : { x: 1, y: 1 })
              .animation({ duration: 200, curve: Curve.EaseInOut })
              .onClick(() => {
                // 可选震动反馈
                // VibratorUtil.triggerLight();
                this.selectedColor = color;
              });
            });
          }
          .padding({
            left: 5,
            right: 15,
            top: 5,
            bottom: 5
          });
        }
        .scrollable(ScrollDirection.Horizontal)
        .scrollBar(BarState.Off)
        .layoutWeight(1)
        .edgeEffect(EdgeEffect.Spring);
      }
      .width('100%')
      .justifyContent(FlexAlign.Center)
      .margin({ bottom: 10 });

      // 备注输入
      Column() {
        Text('备注名称')
          .fontSize(14)
          .fontColor($r('app.color.text_color_grey'))
          .margin({ bottom: 8, left: 4 });

        TextInput({
          placeholder: '例：自己/阿华/喵喵，限制6个字符',
          text: this.nameRemark
        })
          .id('remarkInput')
          .onChange(v => this.nameRemark = v)
          .width('100%')
          .height(45)
          .maxLength(6);
      }
      .width('100%')
      .defaultFocus(true)
      .alignItems(HorizontalAlign.Start);

      // 身份选择
      Column() {
        Text('身份关系')
          .fontSize(14)
          .fontColor($r('app.color.text_color_grey'))
          .margin({ bottom: 8, left: 4 });

        Select([
          { value: '自己' }, { value: '爸爸' }, { value: '妈妈' },
          { value: '爷爷' }, { value: '奶奶' }, { value: '爱人' }, { value: '其他' }
        ])
          .selected(this.selectIndex)
          .value(this.selectedRole)
          .font({ size: 16 })
          .width('100%')
          .height(45)
          .onSelect((index: number, value: string) => {
            this.selectIndex = index;
            this.selectedRole = value as MemberRole;
          });
      }
      .width('100%')
      .alignItems(HorizontalAlign.Start);

      // 操作按钮
      Row({ space: 40 }) {
        Button('取消')
          .backgroundColor(Color.Transparent)
          .fontColor(Color.Gray)
          .onClick(() => this.controller.close());

        Button('保存')
          .width(100)
          .onClick(() => {
            if (this.nameRemark.trim() === '') {
              return;
            }
            this.confirm(
              Number(this.member.id),
              this.selectedRole,
              this.nameRemark,
              this.selectedColor
            );
            this.controller.close();
          });
      }
      .margin({ top: 10, bottom: 10 });
    }
    .padding(24)
    .backgroundColor($r('app.color.item_background_color'))
    .borderRadius(32)
    .width('100%');
  }
}

