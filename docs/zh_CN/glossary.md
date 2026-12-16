<!-- translation of docs/en/glossary.md @ bcb22f4629d4 -->
# 术语表

[← 文档目录](index.md)

> 本文是[英文原文](../en/glossary.md)的翻译。两者不一致时，以英文版为准。

本文档与代码库中使用的规范术语。鼠标按钮在全文中均使用简称：**左键**指鼠标左键（LMB），**右键**指鼠标右键（RMB）。

| 术语 | 含义 |
|---|---|
| **操作提示（Action prompt）** | `ActionPrompt`：屏幕底部为英雄身旁的可交互区域或物体显示的按键提示与本地化标签（例如传送台上的“传送至……”或拉杆旁的“拉动拉杆”）；多个重叠时，显示优先级最高的那个，优先级相同时显示距离最近的那个。按 E（`interact`）或左键点击提示只会确认该动作；离开后显示下一个 |
| **适配器（Adapter）** | 命名为 `adapter_<one>_to_<other>` 的插件，通过将一个独立插件的输出转为另一个插件的输入来衔接两者，使二者互不依赖。例如，`adapter_click_to_move_to_ground_character` 让 `NavigationMover` 驱动 `GroundCharacter` |
| **代理半径（Agent radius）** | 烘焙后的导航网格在障碍物周围保留的水平间距：0.5 米（大于角色 0.35 米的碰撞胶囊体半径），使路径与拐角保持安全余量 |
| **相机臂（Arm）** | `CameraArm`：`OrbitCameraRig` 的子节点，沿局部 +Z 轴放置 `Camera3D`，遇附近几何体时缩短，并可在近距离淡化目标 |
| **混合值（Blend）** | `GroundCharacter.get_locomotion_blend()`：用于一维动画混合的归一化速度——站立为 `0`，奔跑为 `1`，冲刺为 `2` |
| **边界（Bounds）** | 第 4 物理层（`bounds`）：关卡边缘的隐形墙。角色会与其碰撞，但左键点击射线和 `CameraArm` 会穿透它 |
| **仅阻挡相机的物体（Camera-only body）** | 位于第 3 物理层（`camera`）上的物理体：阻挡 `CameraArm`，但不影响左键点击、导航网格烘焙或角色移动 |
| **角色状态（Character state）** | 高层移动状态（`GroundCharacter.State`）：`IDLE`、`RUNNING`、`SPRINTING`、`JUMPING` 或 `FALLING`（通过 `get_state()` 读取，通过 `state_changed` 通知） |
| **点击（Click）** | 在 `hold_delay` 到期前松开的左键按下操作。角色会沿导航路径跑向按下时采样到的地面位置 |
| **命令（Command）** | 玩家输入、AI 或脚本发送给角色的离散意图：`jump()`，以及当前移动驱动源的命令（`move_to`、`steer`、`stop`、`halt`、`face`）。通过 `GroundCharacter.command_given` 携带名称及最多两个向量发出，并可通过 `apply_command()` 重放 |
| **配置警告（Configuration warning）** | 当节点配置不完整或无效时（如缺少节点引用、父节点错误或缺少 **Input Map**（输入映射）动作），在 **Scene**（场景）面板中该节点旁显示的警告图标。组件会自动复查，修正后警告即消失 |
| **离地宽限时间（Coyote time，土狼时间）** | 走出边缘后的一小段宽限窗口，在此期间调用 `jump()` 仍可起跳（默认 0.1 秒） |
| **尺寸（Dimensions）** | `StaticProp.dimensions`：实体道具沿自身局部轴的米制尺寸，同时缩放网格与碰撞体。某轴为 `0` 时保留其子部件原有尺寸 |
| **移动驱动源（Drive）** | `CharacterDrive`（`GroundCharacter.drive`）：在每个物理刻（physics tick）提供水平速度与朝向的组件。内置的 `NavigationMoverDrive` 封装了 `NavigationMover` |
| **编辑器预览（Editor preview）** | 直接在 Godot 编辑器中可视化的运行时配置：相机初始视角、巡逻模型与名称、传送门标牌标题以及 `StaticProp` 尺寸。预览绝不会保存到 `.tscn` 文件中 |
| **力竭（Exhausted）** | `Stamina` 降至 `0` 后的状态：在体力恢复至 `recover_ratio`（默认 30%）前无法冲刺 |
| **朝向（Facing）** | 角色模型面朝的方向；侧移或后退时可独立于移动方向（`NavigationMover.get_facing()`） |
| **下落设置（Fall settings）** | `FallSettings`：在跳跃到达顶点后或走出边缘时生效的向下重力缩放、最大下落速度与制动时间。不影响跳跃上升阶段 |
| **悬浮（Floating）** | 视觉悬浮模式（`CharacterHover`）：将模型抬离地面并平滑滑过台阶，而碰撞体仍正常行走。默认抑制脚步声并应用更缓慢的下落设置 |
| **跟随（Follow）** | 目标奔跑时的自动相机对齐（`follow_movement`、`follow_pitch`、`follow_zoom`），每项由独立平滑弹簧驱动。手动右键环绕后，可等待目标停下或发起新的移动命令再恢复跟随（`follow_wait_after_rotate`） |
| **步态周期（Gait cycle）** | 归一化到 `[0, 1)` 的两步走／跑循环（`GroundCharacter.get_gait_cycle()`），按地面行进距离而非时间推进 |
| **地面表面（Ground surface）** | `GroundSurface`：`GroundCharacter.get_ground_surface()` 返回的可站立地面命中信息，包含世界坐标 `position`、`height`、`normal`、`collider` 及 `get_slope_angle()` |
| **行进方向（Heading）** | 水平移动方向（`NavigationMover.get_heading()`） |
| **英雄外观（Hero look）** | 十种可选玩家角色模型之一，通过 `CharacterAppearance` 以从 1 开始的编号切换 |
| **按住（Hold）** | 持续时间超过 `hold_delay` 的左键按下操作，使角色跟随光标（或配合右键沿相机视线方向移动） |
| **按住延迟（Hold delay）** | 区分左键点击与按住左键的时间阈值：0.2 秒（`PointClickMoveInput.hold_delay`） |
| **跳跃输入缓冲（Jump buffer）** | 落地前的宽限窗口，在此期间按下的 `jump()` 会排队并在触地时触发（默认 0.12 秒） |
| **保持瞄准（Keeping the aim）** | 按住左键且相机旋转时，让隐藏光标随世界移动以停留在同一地面点上（`keep_aim_on_camera_turn`） |
| **边缘防护（Ledge guard）** | `LedgeGuard`：在落差超过 `max_drop`（默认 0.5 米）处拦停角色，或让斜向移动沿边缘滑动 |
| **关卡容器（Level host）** | `LevelHost`：管理当前活动关卡并在加载画面后方切换关卡的节点，同时将可操控英雄与 UI 保留在关卡之外 |
| **关卡集（Level set）** | `LevelSet`：同时加载多个关卡，每个关卡位于各自独立的 `SubViewport` 3D 世界中，供网络服务器在玩家分布于不同关卡时使用 |
| **左键（LMB）** | 鼠标左键 |
| **加载画面（Loading screen）** | `LoadingScreen`：关卡切换期间显示的全屏浮层，展示模糊的最后一帧、目的地标题、进度条和操作提示 |
| **外观（Look）** | 见**英雄外观** |
| **环顾四周（Looking around）** | 按住左键已开始朝光标引导奔跑后再按下右键：右键旋转相机，同时角色保持原路线（`look_around_while_held`）。若先按右键（或在 `hold_delay` 内同时按下两键），则改为沿相机视线引导奔跑 |
| **标记（Marker）** | `ClickMarker`：在点击目的地地面上显示的圆环，可选择贴合表面法线 |
| **移动控制器（Mover）** | `NavigationMover`：在每个物理刻将命令（`move_to`、`steer`、`stop`、`halt`、`face`）转换为水平速度，本身不直接移动身体 |
| **导航网格（Navigation mesh）** | 根据第 1 物理层的关卡碰撞体（以及配置了的第 4 层边界）烘焙而成的可行走 `NavigationMesh`，保存在各个关卡场景中 |
| **网络副本（Network replica）** | 处于 `GroundCharacter.SimulationMode.REPLICA` 模式、由外部快照（`show_state()`）而非本地物理驱动的角色，例如客户端上的远程玩家或服务器模拟的 NPC。其报告的呈现信号与查询与本地模拟角色完全一致 |
| **巡逻（Patrol）** | 沿 `Path3D` 路线自主移动、在循环间等待并在受阻时停下的角色（`PatrolController`） |
| **物理插值（Physics interpolation）** | 在物理刻之间按显示帧率平滑渲染物理体（`physics/common/physics_interpolation`） |
| **相机俯仰角（Pitch）** | 相机的垂直俯仰角度。代码中以负弧度存储（向下看），在演示设置窗口中以正值“向下倾角”度数显示 |
| **原地转身（Pivot）** | 静止起步且速度低于 `LocomotionSettings.pivot_speed`（默认 1 米/秒）时的即时转向 |
| **地点（Place）** | `PointOfInterest`：玩家首次进入时显示发现通知（“发现地点：……”）的触发区域 |
| **可操控英雄（Playable hero）** | `PlayableHero`（`gdscript/player/playable_hero.tscn`）：完整的玩家控制英雄预制体，整合了 `Character`、输入节点、`OrbitCameraRig`、`CameraArm`、`Camera3D`、`ClickMarker` 和 `NavigationPathView` |
| **传送门（Portal）** | `LevelPortal`：通往另一关卡的区域；演示中的传送台即传送门 |
| **道具（Prop）** | 以 `StaticProp` 为根节点的实体关卡物体：通过根节点移动，并通过 `dimensions` 统一调整尺寸 |
| **拉近（Pull-in）** | 可选的 `CameraArm` 模式（`pull_in_on_occlusion`），当障碍物遮挡目标时将相机前移至障碍物前方 |
| **重放（Replay）** | 在单个物理刻内从恢复的 `CharacterState` 快照重新执行已记录命令，期间延迟发出信号（`restore_state()`、`set_replaying()`、`notify_replayed()`） |
| **右键（RMB）** | 鼠标右键 |
| **路线（Route）** | 关卡中供 `PatrolController` 跟随的 `Path3D` 曲线 |
| **急转弯（Sharp turn）** | 速率超过 `OrbitCameraRig.sharp_turn_speed`（默认 360°/秒）的方向变化（如掉头）：相机自动跟随会忽略中间过渡角度，直接在新方向上恢复跟随 |
| **游戏框架（Shell）** | 常驻顶层游戏场景（`gdscript/main.tscn` 及 `main.gd`），承载 `LevelHost`、`PlayableHero`、`UiRoot` 和 `LoadingScreen` |
| **侧移（Sidestep）** | 右键 + WASD 按键模式（`KeysMode.SIDESTEP`）：横向或向后移动时，角色始终面朝相机前方 |
| **剪影（Silhouette）** | 当障碍物遮挡角色时绘制的纯色描边剪影（`OccludedSilhouette`） |
| **模拟模式（Simulation mode）** | `GroundCharacter.SimulationMode`，用于决定由谁推进物理刻：角色自身（`AUTOMATIC`）、外部调用方通过 `simulate()` 推进（`MANUAL`），或作为网络副本播放快照（`REPLICA`） |
| **出生点（Spawn point）** | `SpawnPoint`：关卡中带名称的到达标记；每个关卡都提供 `default` 出生点 |
| **冲刺（Sprint）** | 按住或切换开启 Shift 时跑得更快（默认 ×1.5 倍速），消耗 `Stamina` |
| **台阶高度（Stair height）** | 无需跳跃或离开地面即可上下迈过的最大台阶高度：0.3 米（`GroundCharacter.max_step_height`） |
| **体力（Stamina）** | 冲刺资源（`Stamina`）：冲刺时消耗，等待 `recovery_delay` 后开始恢复 |
| **起始关卡（Start level）** | 置于 `LevelHost` 下并在 `initial_level` 中指定的初始关卡：`shared/world/levels/world/world.tscn`（在演示项目中名为翠谷） |
| **直接引导（Steer）** | 不经寻路、直接朝指定方向移动（`NavigationMover.steer()`），按住左键时默认使用 |
| **字幕（Subtitles）** | 屏幕底部带说话者名称的限时角色台词（`SubtitleDisplay`） |
| **传送（Teleport）** | 不产生动态模糊、加速度突变或相机拖拽的瞬时位置迁移（`GroundCharacter.teleport()`、`PlayableHero.teleport()`） |
| **物理刻（Tick）** | 单次物理步进（`_physics_process`）；默认每秒 60 个物理刻（`physics/common/physics_ticks_per_second`） |
| **旅行者（Traveller）** | 允许触发 `LevelPortal` 的物体：属于 `traveller_group` 分组的任意节点（默认 `player`，由 `LevelPortal.is_traveller()` 检查） |
| **转向模式（Turn mode）** | 右键 + WASD 按键模式（`KeysMode.TURN`）：角色会转向并面朝自身移动方向 |
| **预热（Warm-up）** | 关卡加载后在 `LoadingScreen` 后方额外渲染的帧数，用于编译着色器并让物理稳定（`LevelHost.warmup_frames`，默认 3 帧） |
| **偏航角（Yaw）** | 相机绕世界竖直轴（+Y）的水平旋转角度 |
| **缩放（Zoom）** | 从 `0`（最近）到 `1`（最远）的归一化数值，联动控制相机臂长度与基础俯仰角 |

---

*本页对应 Iso & Orbit 2.0.1。*
