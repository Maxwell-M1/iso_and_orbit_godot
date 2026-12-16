<!-- translation of docs/en/known-issues.md @ 5339a8efc4d1 -->
# 已知问题

[← 文档目录](index.md)

> 本文是[英文原文](../en/known-issues.md)的翻译。两者不一致时，以英文版为准。

已知的项目局限、Godot 引擎怪癖以及实用的应对方案。

## 局限性

- **仅支持鼠标与键盘：** 不支持手柄输入。
- **没有游戏内改键菜单：** 请在 **Project → Project Settings → Input Map**（项目 → 项目设置 → 输入映射）中编辑绑定，或在代码中通过 `InputMap` 修改。UI 会自动刷新按键名称，但不包含改键界面、冲突检查或绑定保存文件（见[文本中的按键名称](systems/ui.md#文本中的按键名称)）。
- **无骨骼动画：** 随附的角色模型均为带程序化法杖摆动（`HandSway`）的静态基本几何体。`GroundCharacter` 已暴露 `AnimationTree` 所需的全部信号与查询——状态、移动混合值、局部移动与加速度、步态周期以及地面表面（见[角色报告的状态与事件](systems/locomotion.md#角色报告的状态与事件)）。
- **胶囊体边缘在台阶上滚动：** 由于胶囊体圆弧底部以陡峭角度接触台阶边缘，每迈一级台阶时水平速度会在约一个物理刻（physics tick）内降至约 70%，且上台阶会将身体推过边缘几厘米。长段楼梯请使用隐形斜坡碰撞体（见[楼梯与斜坡](systems/locomotion.md#楼梯与斜坡)）。
- **悬浮仅为视觉效果：** `CharacterHover` 只抬高模型而不抬高碰撞胶囊体，因此低矮天花板可能与模型穿插，`OrbitCameraRig.focus_height` 和 `CameraArm.occlusion_points` 仍保持在身体高度，身体跨过缺口时也依然会下落。
- **向上轴必须为 +Y：** `GroundCharacter` 及其辅助组件要求 `up_direction = Vector3.UP`。
- **移动角色之间没有动态避让：** `NavigationMover` 未使用 RVO 避让。第 2 物理层上的移动角色会相互碰撞阻挡，`PatrolController` 会暂停直至道路畅通。静止的地标 NPC 位于第 1 层并已烘焙进导航网格。
- **导航网格为预烘焙：** 运行时移动障碍物不会更新路径；编辑关卡几何体后请在编辑器中重新烘焙（见[重新烘焙导航网格](systems/world-and-navigation.md#重新烘焙导航网格)）。
- **已验证的引擎与渲染器：** 完整演示已在 Godot 4.7.2 和 4.8、Jolt Physics 与 Forward+ 上验证。核心移动、角色、重放和移动驱动源测试套件同样可在 GodotPhysics3D 上通过（见[物理刻率与可选测试套件](testing.md#物理刻率与可选测试套件)）。`OccludedSilhouette` 需要模板缓冲支持。

## 输入

- **左键点击在松开时执行：** 由于 `PointClickMoveInput` 最多等待 `hold_delay`（0.2 秒）以区分点击与按住，点击会在按下约 0.1 秒后触发，而非按下瞬间触发。这可以防止按住操作一开始先转向按下点走一段路径（见[点击还是按住](systems/input.md#点击还是按住)）。
- **部分平台限制光标定位：** `keep_aim_on_camera_turn` 通过 `Viewport.warp_mouse()` 移动系统指针。在禁止光标跳转的显示服务器（如 Wayland）上，奔跑方向仍会正确保持，但可见光标会停留在屏幕原位。
- **`FOLLOW_POINT` 按住模式下的路线跳变：** 在坡道或高架平台附近持续重建路径可能在候选路线之间跳变；需要直接精确掌控高低落差时请使用默认的 `STEER` 模式。
- **嵌入式 Game 选项卡中的修饰键释放：** 将焦点从 Godot 的嵌入式 **Game**（游戏）选项卡切回编辑器可能吞掉按键释放事件。`CharacterActionInput` 会在下一次鼠标或键盘事件时清除卡住的修饰键冲刺。如果触发了 Windows 粘滞键（连按五次 Shift），请在 Windows 设置中关闭粘滞键（见[避免 Shift 卡键](systems/input.md#避免-shift-卡键)）。

## 相机

- **障碍物后方紧邻的其他碰撞体：** Jolt 的形状投射不会报告起始位置已重叠的碰撞体。当包裹相机的障碍物正后方紧贴另一个碰撞体时（例如悬崖前的围栏），`CameraArm` 会单独检测起始体积并朝目标方向更近处搜索（见[相机障碍物检测](systems/camera.md#相机臂如何区分障碍物后方有空位与身处物体内部)）。
- **关闭物理插值时的步进感：** 物理插值默认开启。如果关闭它（**设置（F10）→ 显示 → 物理插值（角色和相机）**），角色与相机位置会按 60 Hz 步进，在高于 60 Hz 的显示器上显得不够平顺，并在相机自动跟随转向时产生抖动。

## 测试

- **`--fixed-fps` 下 Jolt 任务队列耗尽：** Jolt 只有在工作线程池完成任务后才会释放物理任务（池上限：2048 个任务）。在无头 `--fixed-fps` 模式下，帧连续执行的速度超过工作线程唤醒速度，会打印 *“Jolt Physics job system exceeded the maximum number of jobs”*，导致统计警告的测试运行器失败。`tests/run_checks.gd` 通过在 `_physics_process()` 中每物理刻同步一次已排队的工作任务来规避此问题；以同样方式步进物理的自有运行器或工具也需要同样的等待。实时运行的游戏不受影响。

## 渲染

- **实验性模板缓冲：** `OccludedSilhouette` 在透明通道中读取模板缓冲（在 Godot 4.5+ 中仍属实验特性）；如果未来 Godot 版本改动模板着色器语法，请优先检查此插件。
- **Godot 4.7 中着色器投影矩阵 Y 轴翻转：** 在 D3D12 和 Vulkan 下，着色器中的 `PROJECTION_MATRIX[1][1]` 为负值。剪影边缘光着色器使用 `abs()` 处理，确保屏幕比例到米的换算不会变为负值而隐藏描边。

## 项目文件

- **四舍五入的旋转触发“non-uniform scale”警告：** 在 `.tscn` 中仅保留 4 位小数保存 `Transform3D` 基向量会导致轴长误差超过 `1e-5`。请始终以完整精度（9 位有效数字）序列化 `Transform3D` 数值。
- **`shared/` 中仍存在少量 GDScript 耦合：** 关卡场景、`teleport_pad.tscn` 和 `brazier_lever.tscn` 附加了 `point_of_interest.gd`、`spawn_point.gd`、`level_portal.gd` 和 `interactable.gd`；演示关卡摆放了 `gdscript/npc/` 巡逻角色和 `gdscript/things/` 中的船，拉杆和火盆的预制件附加了 `gdscript/things/` 中的 `lever.gd` 和 `brazier.gd`，`shared/world/` 也包含 `WorldLighting`、`shader_includes.gd` 以及四个道具脚本（`static_prop.gd`、`flicker.gd`、`hover_spin.gd`、`interact_zone_ring.gd`）。未来制作 C# 移植版时，需要对应的 C# 组件或语言中立标记。
- **无头模式立即退出时的音频播放泄漏：** 在 `--fixed-fps` 下，模拟游戏时间快于真实时间的音频播放，因此在脚步声之后立刻退出可能报告 `AudioStreamPlayback` 对象泄漏。退出前应先释放场景并短暂等待（`tests/run_checks.gd` 等待 0.1 秒）。
- **退出时的多线程着色器 include 泄漏（Godot 4.7）：** 当某个 `.gdshaderinc` 包含文件从未在主线程加载过时，通过 `LevelHost.change_level()` 或 `LevelSet.add_level()` 后台加载关卡会在退出时对每个 include 泄漏一个 `RefCounted`（[godotengine/godot#120661](https://github.com/godotengine/godot/issues/120661)）。请在启动时预加载所有着色器包含文件（如 `shared/world/shaders/shader_includes.gd` 通过 **Project → Project Settings → Globals → Autoload**（项目 → 项目设置 → 全局 → 自动加载）所做；你自己游戏的包含文件也以同样方式列出）。`tests/level_load_leak_checks.gd` 会在单独的 Godot 进程中加载每个演示关卡，只要退出时出现任何泄漏就判定失败，因此能发现该列表中漏掉的 include。

---

*本页对应 Iso & Orbit 2.0.1。*
