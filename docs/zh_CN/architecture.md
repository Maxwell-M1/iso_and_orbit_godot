<!-- translation of docs/en/architecture.md @ 0b0e441a349c -->
# 架构

[← 文档目录](index.md)

> 本文是[英文原文](../en/architecture.md)的翻译。两者不一致时，以英文版为准。

演示项目的常驻场景是 `gdscript/main.tscn`，承载当前活动关卡、可操控英雄和 UI。项目的主场景（`gdscript/boot.tscn`）在存在 `gdscript/network/` 和 `network` 插件时通过本地单人会话运行游戏，否则直接回退到 `gdscript/main.tscn`。每项职责都归属各自独立的节点：节点读取自身导出的属性，暴露带类型的方法与信号，并通过 **Inspector**（检查器）引用和信号连接与相邻节点协作。只有少数可配置的查找依赖分组或名称：`DiscoveryToast` 和 `main.gd` 通过分组发现 `PointOfInterest` 节点，`LevelHost` 通过分组发现 `LevelPortal` 和 `SpawnPoint` 节点，`PointOfInterest` 和 `LevelPortal` 按 `player` 分组过滤（`player_group`、`traveller_group`），`CharacterAppearance` 通过导出的名称定位模型与手部节点，而 `CharacterSounds` 在 `character` 为空时回退到父节点。

## 主场景

```
Main (Node3D, main.gd)          连接关卡、英雄与 UI 的游戏框架
├── Levels                      LevelHost：在 LoadingScreen 后方切换活动关卡（initial_level = World）
│   └── World                   shared/world/levels/world/world.tscn：WorldLighting、导航网格、地点、NPC、传送台
├── Hero                        gdscript/player/playable_hero.tscn：PlayableHero
│   ├── Character               gdscript/player/player.tscn：GroundCharacter（分组 "player"）
│   │   ├── CollisionShape3D    胶囊体（半径 0.35 米，高 1.8 米）
│   │   ├── Visual              朝向移动朝向旋转
│   │   │   └── Hover           CharacterHover：视觉悬浮模式（默认关闭）
│   │   │       └── Model       当前英雄外观；RightHand 握持法杖
│   │   ├── Silhouette          OccludedSilhouette：障碍物后的剪影
│   │   ├── Appearance          CharacterAppearance：运行时切换 Visual/Hover/Model
│   │   ├── RightHandSway       HandSway：RightHand 的步幅摆动与惯性
│   │   ├── NavigationMover     寻路与水平速度数学计算
│   │   ├── Drive               NavigationMoverDrive：包装 NavigationMover 的 CharacterDrive 适配器
│   │   ├── LedgeGuard          防跌落保护与沿边滑动
│   │   ├── Stamina             冲刺体力池
│   │   └── Sounds              CharacterSounds + 五个 AudioStreamPlayer3D 节点
│   ├── PlayerInput             PointClickMoveInput：左键、右键和右键 + WASD → Character/NavigationMover
│   ├── PlayerActionInput       CharacterActionInput：Shift 和 Space → Character
│   ├── CameraRig               OrbitCameraRig：跟随 Character，右键环绕，鼠标滚轮缩放，平移
│   │   └── CameraArm           CameraArm：障碍物碰撞、可选遮挡拉近、近距离淡化
│   │       └── Camera3D
│   ├── ClickMarker             点击目的地处贴合坡度的地面圆环
│   └── PathView                NavigationPathView：可选调试路径线（默认隐藏）
├── Hud                         DiscoveryToast、StaminaBar、ActionPrompt、Subtitles
├── DebugPanels                 DebugPanelDock：Controls（操作提示和速度）、FpsCounter、CharacterState、
│                               InteractablesState、联机游戏的面板；切换关卡时
│                               仍保留在屏幕上
├── ControlsHint                DemoControlsHint：操作提示的各行与速度行
├── SettingsApplier             Settings 自动加载 → 英雄／相机／HUD 属性（仅演示）
├── UiRoot                      DemoUiRoot（一种 UiRoot）：带暂停的窗口栈；F10 打开设置窗口
│   └── UpdateChecker           可选开启的版本更新检查器（仅演示）
├── LoadingScreen               LoadingScreen：全屏关卡切换浮层
└── ImageSettings               DemoImageSettings：画面设置 → 当前关卡光照（仅演示）
```

`player.tscn` 仅包含角色身体与表现组件；玩家输入节点放在 `playable_hero.tscn` 中，使 AI、过场动画或网络层能够直接驱动同一份角色场景。`Hero` 与 `Levels` 同级而非置于任何关卡内部，因此切换关卡时它保持原位（见[关卡](systems/levels.md)）。

## 数据流

```
左键, 右键, WASD ──► PointClickMoveInput ──move_to(point)────► NavigationMover ──► GroundMotion
                                         ──steer(direction)──► （路径或方向）       （加速、制动、
                                         ──stop()────────────►                      转向：纯数学）
                                                                      ▲
                                                                      │ 经由 NavigationMoverDrive 调用 compute_velocity(delta)
Shift, Space ────► CharacterActionInput ──sprint_requested──► GroundCharacter ──► LedgeGuard.constrain()
                                        ──jump()────────────►  （CharacterBody3D） ──► move_and_slide()
                                                                         │
          信号：state_changed, stepped, jumped, left_floor, touched_floor, landed, sprint_changed, stair_taken,
                teleported（以及 LedgeGuard.constraining_changed）
                                                                         ▼
                          CharacterSounds, HandSway, CharacterHover, CharacterMonitor, HUD, 动画

中键或 C + 左键, 右键, 鼠标滚轮 ──► OrbitCameraRig ──► CameraArm ──► Camera3D
                  （跟踪目标插值变换、环绕、缩放、可选跟随）

LevelPortal ──traveller_entered──► LevelHost ──portal_entered──► main.gd ──► ActionPrompt
     ▲                                  │                                       │ E 或左键点击
     └───────────── travel() ───────────┼─────────── main.gd ◄── confirmed ─────┘
                                        ▼
    change_level()：暂停、LoadingScreen、多线程加载、切换 ──level_loaded──► main.gd ──► PlayableHero.place_at()
```

输入绝不直接操作身体——它只向 `NavigationMover` 发送命令。移动控制器绝不移动身体——它通过 `CharacterDrive` 返回水平速度。`GroundCharacter` 只认识它的 `CharacterDrive`（不认识 `NavigationMover`），而 `OrbitCameraRig` 与 `PointClickMoveInput` 之间也没有直接依赖。

`OrbitCameraRig` 负责捕获鼠标并记录镜头偏移量。平移开始时，`PlayableHero` 收到 `pan_gesture_changed`，取消待处理的点击和悬停高亮，并通过 `CursorController` 在按下鼠标的位置显示光标。主场景设置 `cursor_controller_path`，并通过 `pan_changed` 更新回到主角的按钮。两个插件均可独立使用。

## 一个物理刻

1. `PatrolController` 最先运行（`process_physics_priority = -2`），使 NPC 的巡逻命令在同一物理刻（physics tick）内生效。
2. `CharacterActionInput` 紧随其后（`process_physics_priority = -1`），将 `sprint_requested` 和 `jump()` 转发给 `GroundCharacter`，不引入额外的物理刻延迟。
3. `GroundCharacter.simulate(delta)`（在 `AUTOMATIC` 模式下由 `_physics_process()` 调用）：
   1. 评估冲刺资格（是否请求、是否允许、是否在移动、是否未力竭）并消耗 `Stamina`。
   2. 调用 `drive.compute_velocity(delta)`（`NavigationMoverDrive` → `NavigationMover`）计算水平 X/Z 速度。
   3. 若处于地面或离地宽限时间（coyote time，土狼时间）内，则执行任何已缓冲的跳跃。
   4. 在空中施加重力（上升阶段用 `gravity_scale`；下落阶段用生效中的 `get_fall_settings()`）。
   5. 非跳跃状态下执行 `LedgeGuard.constrain()`，并根据驱动速度计算 `get_local_acceleration()`。
   6. 执行 `move_and_slide()`，并在之前处理上台阶、之后处理下台阶（`max_step_height`）。
   7. 发出 `left_floor`、`touched_floor`、`landed`、`stair_taken` 和 `stepped` 信号，将 `Visual` 转向 `drive.get_facing()`，并在状态变化时发出 `state_changed`。
   8. 推进已注册的 `CharacterTickComponent` 条目（含 `CharacterHover` 的升起／回落），确保回滚重放保持确定性。
4. `HandSway` 和 `CharacterHover` 在身体之后运行（`process_physics_priority = 1`），依据身体的最新状态更新视觉偏移与弹簧。

在 `SimulationMode.MANUAL` 模式下，外部重放器或网络预测器直接调用 `simulate(delta)`（每个物理刻一次，或回滚时在单刻内调用多次）。在 `SimulationMode.REPLICA` 模式下，外部代码通过 `show_state()` 喂入快照。

`PointClickMoveInput._physics_process()` 在同一处解析命令优先级（正在进行的按住左键优先，其次是右键 + WASD），并向 `NavigationMover` 发出 `move_to()`、`steer()` 或 `stop()`。

每个渲染帧（`_process()`）中，`OrbitCameraRig`（`process_priority = 0`）将自身定位到目标的插值变换并更新 `CameraArm`，随后 `PointClickMoveInput`（`process_priority = 1`）在相机落位后调整隐藏光标的瞄准点。

## 组件

可复用包位于 `addons/iso_orbit/`，每个独立插件占一个文件夹；每个脚本文件名都是其 `class_name` 的蛇形命名形式（例如 `OrbitCameraRig` → `addons/iso_orbit/orbit_camera/orbit_camera_rig.gd`）。

| 插件 | 类 | 职责 |
|---|---|---|
| `orbit_camera` | `OrbitCameraRig`（`Node3D`） | 跟踪任意 `Node3D` 目标，右键环绕（`rotating_changed`）、鼠标滚轮缩放、可选平滑跟随，平移 (`pan_gesture_changed`) |
| | `CameraArm`（`Node3D`） | 放置 `Camera3D`，防止穿透几何体，可选遮挡拉近，近距离淡化（`get_fade()`） |
| `click_to_move` | `LocomotionSettings`（`Resource`） | 速度、加速度、制动、转向速率、冲刺／后退倍率（可在角色间共享） |
| | `GroundMotion`（`RefCounted`） | 无节点运动学：方向与剩余距离 → 水平速度 |
| | `NavigationMover`（`Node`） | 寻路（`move_to()`、`get_distance_left()`）、直接引导（`steer()`）、制动（`stop()`/`halt()`）；绝不直接移动身体 |
| | `MoverState`（`RefCounted`） | 包含路径在内的物理刻可变移动控制器快照，用于重放与网络同步 |
| | `PointClickMoveInput`（`Node`） | 将左键、右键和右键 + WASD 转为移动控制器命令；光标隐藏、瞄准跟踪、`hold_started`/`hold_ended`/`is_holding()`、`get_hold_steer()`/`hold_steer_changed` |
| | `ClickMarker`（`Node3D`） | 支持贴合坡度的地面圆环（`click_marker.tscn`，`show_at(point, normal)`） |
| | `NavigationPathView`（`Node3D`） | 绘制移动控制器剩余的导航路径 |
| | `PatrolController`（`Node`） | 沿关卡 `Path3D` 驱动角色巡逻，报告 `state_changed`、`get_blocker()`、`cycle_completed` 和 `blocked_long_enough` |
| `ground_character` | `GroundCharacter`（`CharacterBody3D`） | 重力、跳跃、冲刺、台阶、`move_and_slide()`、视觉转向、状态信号／查询、地面表面／法线／坡度查询 |
| | `GroundSurface`（`RefCounted`） | 可站立地面射线命中结果（`position`、`height`、`normal`、`collider`、`get_slope_angle()`） |
| | `CharacterDrive`（`Node`，抽象类） | 向 `GroundCharacter` 提供水平速度、朝向与命令的移动驱动源（drive）契约 |
| | `CharacterState`、`CharacterDriveState`、`StaminaState`（`RefCounted`） | 用于回滚重放与网络复制的可序列化快照 |
| | `CharacterTickComponent`、`CharacterComponentState` | 辅助的物理刻同步状态（供 `CharacterHover` 使用） |
| | `FallSettings`（`Resource`） | 向下重力缩放、终端下落速度与制动时间（可在角色间共享） |
| | `LedgeGuard`（`Node`） | 防跌落保护与沿边滑动，提供 `constraining_changed`、`is_constraining()` 与 `reset()` |
| | `Stamina`（`Node`） | 解耦的体力池，支持恢复延迟与力竭阈值 |
| | `CharacterActionInput`（`Node`） | 将 Shift 和 Space（空格）转发给 `GroundCharacter.sprint_requested` 与 `jump()` |
| | `CharacterSounds`（`Node3D`） | 由 `GroundCharacter` 信号驱动的空间 3D 音频 |
| | `HandSway`（`Node`） | 手持物品的步幅摆动与弹簧惯性 |
| | `CharacterHover`（`Node3D`） | 离地视觉悬浮、平滑滑过台阶、上下浮动、模型倾斜、抑制脚步及可选下落覆盖 |
| | `DampedSpring`（`RefCounted`） | `HandSway` 与 `CharacterHover` 共用的子步阻尼弹簧 |
| | `CharacterMonitor`（`Label`） | 实时显示角色查询与事件历史的文本浮层（支持运行时切换 `character` 及观测网络副本（network replica）） |
| | `CharacterAppearance`（`Node`） | 在运行时切换角色模型场景 |
| | `StaminaBar`（`ProgressBar`） | HUD 体力条（`stamina_bar.tscn`） |
| `occluded_silhouette` | `OccludedSilhouette`（`Node`） | 基于模板缓冲的障碍物后纯色剪影、装备描边和边缘光浮层 |
| `points_of_interest` | `PointOfInterest`（`Area3D`） | 玩家首次进入时发出 `discovered(title)` 的发现区域 |
| | `DiscoveryToast`（`Label`） | 限时显示的“发现地点：……”横幅（`discovery_toast.tscn`） |
| `interactables` | `Interactable`（`Area3D`） | 位于独立物理层的可点击悬停体积、统一的 `can_interact()` / `get_refusal_reason()`、`pick_nearby()`、`approach_point`、可选的 `track_proximity` 以及非破坏性 `material_overlay` 高亮 |
| | `InteractablePointer`（`Node`） | 按帧节流的相机射线检测、`priority` 排序、墙壁遮挡（`occluder_mask`）、UI／光标抑制、光标形状恢复以及 `get_debug_facts()` |
| | `InteractableDebugView`（`Node3D`） | 当 `visible` 为 `true` 时以 3D 方式显示点击体积、接近点和交互范围的可选叠层 |
| `cursors` | `CursorStyle`、`CursorBinding`（`Resource`） | 可复用的静态／动态硬件光标定义（`frames`、`fps`、`hotspot`、`base_size`、`loop`）与强类型形状绑定 |
| | `CursorController`（`Node`） | DPI 感知硬件光标烘焙（16–256 px）、实时 `cursor_scale` 更新与活动形状动画推进，固定光标 (`pin_cursor()`) |
| `ui_screens` | `UiRoot`（`CanvasLayer`） | 管理 Esc/F10、暂停归属、光标可见性与焦点的窗口栈 |
| | `UiScreen`（`Control`） | 窗口基类（`initial_focus`、`close_requested`） |
| | `FpsCounter`（`Label`） | 实时 FPS 显示（`fps_counter.tscn`） |
| | `InputNames`（`RefCounted`） | 根据当前 **Input Map**（输入映射）绑定格式化 `{action}` 占位符 |
| | `ActionTexts`（`Node`） | 在启动及语言切换时填充并刷新 UI 控件中的按键占位符 |
| `debug_panels` | `DebugPanel`（`Control`） | 每隔 `refresh_seconds` 从节点、引擎或 `set_data()` 读取数据并绘制其布局，数值变化时保持尺寸不变 |
| | `DebugPanelLayout` 及其部件（`Resource`） | 由行组成的分区、标签块、数值条、曲线图、表格和日志；每个单元格通过 `path` 指向数据中的值 |
| | `DebugPanelStyle`（`Resource`） | 以屏幕像素计的文字大小、字体和颜色；所有面板共享 `default_style.tres` |
| | `DebugPanelDock`（`Container`） | 将各面板放在各自的角落，互不遮挡 |
| `levels` | `LevelHost`（`Node3D`） | 在 `LoadingScreen` 后方执行多线程关卡切换，包含导航同步与预热 |
| | `LevelSet`（`Node`） | 多关卡服务器容器，将每个关卡隔离在各自的 `SubViewport` 3D 世界中 |
| | `LevelPortal`（`Area3D`） | 支持确认提示或即时 `auto_travel` 的传送触发区域 |
| | `SpawnPoint`（`Marker3D`） | 带名称的到达标记，提供无碰撞多人落点查找（`find_free_place()`） |
| | `LoadingScreen`（`CanvasLayer`） | 模糊背景、目的地标题、进度条与本地化操作提示（`loading_screen.tscn`） |
| `network` | `NetSession`、`PlayerSlot`、`NetSessionSettings`、`NetReturnFile`、`NetConnectionOverlay` | 权威服务器／客户端会话生命周期、重连、超时截止、暂停协调与连接横幅 |
| | `NetTransport`、`NetHost`、`ENetTransport`、`LoopbackNetwork` | 数据包传输抽象：真实 ENet UDP 或可注入故障的确定性进程内回环网络（in-process loopback） |
| | `NetWorld`、`NetSpace`、`NetOperation` | 网络对象注册表、空间、所有权、应用阶段变更与可取消异步操作 |
| | `NetKinds`、`NetSchemaRegistry`、`NetSchema`、`NetProperty`、`NetStateCodec`、`NetInputSource` | 动态生成目录、场景模式、属性复制、自定义编解码器与逐刻输入流 |
| | `NetServerStream`、`NetClientStream`、`NetClock`、`NetPredictor` | 快照流、兴趣与带宽预算管理、插值／外推以及客户端预测 |
| `adapter_click_to_move_to_ground_character` | `NavigationMoverDrive`（`Node`） | 将 `NavigationMover` 桥接到 `GroundCharacter` |
| `adapter_click_to_move_to_interactables` | `ClickToInteract`（`Node`） | 拦截指向可交互对象的左键点击（`PointClickMoveInput.click_filter`），通过 `NavigationMover` 走近，并在到达时调用 `interact_action` 或 `Interactable.interact()` |
| `adapter_ground_character_to_network` | `GroundCharacterNetCodec`、`GroundCharacterNetInput`（`Resource`） | 将 `GroundCharacter` 复制到网络副本，并传输／预测拥有者输入 |
| `adapter_levels_to_network` | `NetLevels`（`Node`）、`NetLevelLoad`（`RefCounted`） | 将服务器 `LevelSet` 和客户端 `LevelHost` 桥接到 `NetSession` |

独立插件彼此之间零依赖；只有 `adapter_<one>_to_<other>` 包依赖文件夹名中所指明的两个插件。各插件的具体前置要求见[在你的项目中使用](integration.md)。

`gdscript/` 下的演示应用将这些包组装在一起：

| 文件 | 职责 |
|---|---|
| `boot.tscn`、`boot.gd` | `DemoBoot`（主场景）：若存在本地 `network/net_host.tscn` 则借其启动单人游戏，否则直接运行 `main.tscn`（对网络类无静态依赖） |
| `main.tscn`、`main.gd` | 常驻游戏框架，连接 `LevelHost`、`PlayableHero`、`ActionPrompt`、`Interactable`、`CursorController`、`SubtitleDisplay` 和 `LoadingScreen`。`use_action` 是把一次激活变为动作的唯一位置（为空时英雄立即调用 `Interactable.interact()`），`places_hero = false` 则把英雄的摆放交给其他部分，例如网络服务器 |
| `player/player.tscn`、`player_locomotion.tres` | 可复用角色身体组件装配与默认 `LocomotionSettings` |
| `player/playable_hero.tscn`、`.gd` | `PlayableHero`：角色 + 输入 + 相机 + 贴合坡度的点击标记 + 路径预览 + `InteractablePointer` / `ClickToInteract` / `InteractableDebugView` |
| `ui/action_prompt.tscn`、`.gd` | `ActionPrompt`：传送门与 `Interactable` 对象共用的操作提示 |
| `demo/hero_dissolve.tscn`、`.gd` | `DemoHeroDissolve`：使用传送门的英雄会从脚下开始化作光芒消散，并有火花向上飘起；通过角色着色器的实例参数实现 |
| `things/` | 拉杆与火盆的脚本（其预制体位于 `shared/world/levels/world/brazier/`）、帆船场景，以及按物理刻推进帆船的 `DemoBoatSailing` |
| `ui/subtitle_display.tscn`、`.gd` | `SubtitleDisplay`：屏幕底部的角色台词字幕 |
| `npc/patrol_actor.tscn`、`.gd`、`knight_patrol.tscn`、`island_patrol.tscn` | `PatrolActor`：带模型／名称预览及受阻时转头／转身注视阻挡者的巡逻 NPC（`state_changed` + `get_blocker()`） |
| `network/demo_travel_policy.gd` | `DemoTravelPolicy`：演示在 `NetLevels` 上的传送规则：传送门命令，以及当传送让角色留在原关卡时只发给该玩家游戏的通知（`STAYS_ON_LEVEL`：被拒绝、被取消或在同一关卡内传送）、单独或集体传送（`travel_together`）、新加入者出现的位置，以及何时卸载没有玩家的关卡 |
| `network/demo_use_policy.gd` | `DemoUsePolicy`：客户端请求服务器激活某个 `Interactable`（通过 `main.gd` 的 `use_action`），服务器用该玩家的角色进行校验并激活；玩家的游戏从不在网络副本上自行激活其可交互对象 |
| `network/demo_lost_badges.gd`、`lost_badge.tscn` | `DemoLostBadges`：在每个客户端上，为服务器已失去连接的玩家的每个对象显示头顶标记（从玩家表读取）；近距离时随 `CameraArm.get_fade()` 淡出 |
| `network/demo_net_game.gd` | `DemoNetGame`：服务器与客户端共享的内容：英雄类型及玩家的选择、拉杆／火盆／小船／巡逻模式（含巡逻 `look_offset`）、版本与启动器选项 |
| `network/net_launcher.tscn`、`.gd` | `DemoNetLauncher`：网络演示的启动界面：本地测试、加入、主持、在本窗口运行服务器，以及崩溃后返回 |
| `network/net_host.tscn`、`.gd` | `DemoNetHost`：在同一进程中通过内存传输运行服务器及其玩家的客户端；除非是单人游戏（`single`），其他玩家通过 ENet 加入；客户端向自己的服务器请求暂停 |
| `network/net_server.tscn`、`.gd` | `DemoNetServer`：专用服务器，包含关卡、各项规则，并以事件形式发送巡逻台词；使用 `--headless` 时无窗口运行 |
| `network/net_client.tscn`、`.gd` | `DemoNetClient`：客户端：不含内置关卡的 `main.tscn`，加上会话、各项规则、连接浮层、标记、光柱、状态行以及按 Tab 观战（同步 `CameraArm.fade_target` 和 `CharacterMonitor.character`）；在主机内部时向自己的服务器请求暂停（`pause_session`） |
| `network/travel_effect.tscn`、`.gd` | `DemoTravelEffect`：玩家出现或消失处的光柱 |
| `demo/controls_hint.gd`、`hint_line.gd` | `DemoControlsHint`：以数据形式向调试面板提供操作提示以及速度与剩余路径距离；`DemoHintLine`：其中的一行 |
| `demo/settings_applier.gd`、`image_settings_applier.gd` | 演示胶水层，将 `Settings` 键映射到节点属性（`SettingsApplier`）与关卡光照（`DemoImageSettings`） |
| `settings/game_settings.gd`、`ui/ui_root.tscn`、`ui/settings/*` | `Settings` 自动加载、`DemoUiRoot`（设置窗口、可选开启的更新检查）和自绑定设置控件 |

## 场景中建立的连接

节点引用是在 `main.tscn`、`playable_hero.tscn` 和 `player.tscn` 中配置的导出属性。`PlayableHero` 中的信号连接如下：

| 信号 | 连接目标 | 效果 |
|---|---|---|
| `PlayerInput.destination_picked(point)` | `PlayableHero._on_destination_picked`（位于 `playable_hero.gd`） | 查询 `character.get_ground_surface(point, 0.5, 1.0)` 并调用 `ClickMarker.show_at(point, normal)`，使圆环平整贴合斜坡 |
| `PlayerInput.hold_started` | `ClickMarker.fade_out`（位于 `playable_hero.tscn`） | 按住左键取代点击路径时淡出点击标记 |
| `Character/NavigationMover.arrived` | `ClickMarker.fade_out`（位于 `playable_hero.gd`） | 到达目的地时淡出标记 |
| `Character/NavigationMover.destination_cancelled` | `ClickMarker.fade_out`（位于 `playable_hero.gd`） | 路径被取消时淡出标记 |
| `PlayerInput.run_requested` | `CameraRig.end_follow_wait`（位于 `playable_hero.tscn`） | 发起新的移动命令时结束相机手动环绕后的等待 |

源自实例化子场景 `player.tscn` 内部（`NavigationMover`）的信号连接在 `playable_hero.gd` 中建立，因为 Godot 保存场景时不会保留编辑器中从嵌套场景实例内部发起的信号连接。`main.gd` 在代码中连接 `LevelHost`、`Interactable`、`ActionPrompt` 和 `SubtitleDisplay`（见[外壳场景](systems/levels.md#外壳场景)）。

## 设置

`Settings`（`GameSettings`）保存偏好并发出 `changed(key, value)`，直接应用引擎／视口／渲染器选项。`gdscript/demo/settings_applier.gd` 将角色、移动、输入、相机和 HUD 键映射到场景节点，`gdscript/demo/image_settings_applier.gd`（`DemoImageSettings`）将光照预设、画面调整以及关卡侧的图形偏好（太阳阴影、SSAO 强度、SSR、SSIL、体积雾）应用到当前活动关卡的环境和太阳上。`DemoUiRoot` 读取可选开启的更新检查设置，设置窗口中的控件则绑定到各自的键。可复用插件从不依赖 `Settings`（见[设置](settings.md)）。

## 为何如此设计

- **单一身体移动者（`GroundCharacter`）：** 移动驱动源只返回水平速度而不调用 `move_and_slide()`，让重力、跳跃、边缘限制和击退在同一处整合。
- **无节点运动学（`GroundMotion`）：** 纯数学实现，极易进行单元测试或移植到 C#。
- **与输入解耦的角色：** 玩家控制逻辑位于 `playable_hero.tscn` 中，使 AI、巡逻、过场动画或网络回放都能原样复用 `player.tscn`。
- **英雄位于关卡之外：** `PlayableHero` 是 `LevelHost` 的兄弟节点，跨关卡切换时自动保留体力、外观与相机状态，且无需在每个关卡中重复放置。
- **确定性模拟与网络副本：** 外部调用方可通过 `simulate()` 推进 `GroundCharacter`，通过 `CharacterState` 捕获／恢复／重放，或通过 `REPLICA` + `show_state()` 驱动远程角色。
- **与帧率无关的同级相机：** `OrbitCameraRig` 在 `_process()` 中根据目标的插值变换配合子步弹簧更新，在任意显示器刷新率下都保持顺滑。
- **无损编辑器预览：** `@tool` 脚本在编辑器中实时校验配置并预览运行时状态，不会向保存的 `.tscn` 文件写入预览噪声。
- **解耦的设置体系：** 各组件只读取导出属性，保持每个插件自包含。
- **容器驱动的 UI：** 窗口使用 Godot 容器、主题变体、**Input Map**（输入映射）动作占位符、规范的焦点恢复以及带归属权的暂停管理。

## 文件夹

| 文件夹 | 内容 |
|---|---|
| `addons/iso_orbit/` | 独立可复用插件与 `adapter_*` 适配器包 |
| `gdscript/` | GDScript 演示：启动／框架场景、英雄、巡逻、交互对象、设置、HUD 与网络演示 |
| `shared/` | 供 GDScript 与未来 C# 示例共用的演示内容：关卡、道具、角色、着色器、纹理、音频与 UI 主题（见 [shared/README.zh_CN.md](../../shared/README.zh_CN.md)） |
| `l10n/` | 界面翻译（`.po`） |
| `tests/` | 无头与编辑器内验证套件（见[测试](testing.md)） |
| `docs/` | 多语言文档 |

`shared/` 中目前仍保留三处临时的 GDScript 耦合（关卡中的 `PointOfInterest`/`SpawnPoint`/`LevelPortal` 脚本、演示关卡和预制体使用的演示巡逻角色（来自 `gdscript/npc/`）与对象（来自 `gdscript/things/`），以及 `WorldLighting`/`shader_includes.gd`/道具脚本）；见[已知问题](known-issues.md#项目文件)。

---

*本页对应 Iso & Orbit 2.0.0。*
