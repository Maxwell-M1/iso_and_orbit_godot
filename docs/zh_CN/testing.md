<!-- translation of docs/en/testing.md @ 4b452591aca2 -->
# 测试

[← 文档目录](index.md)

> 本文是[英文原文](../en/testing.md)的翻译。两者不一致时，以英文版为准。

测试套件在无头模式下以真实输入事件和真实物理运行演示项目，将实测结果与预期容差进行比对。

```bash
godot --headless --fixed-fps 60 --path . --script res://tests/run_checks.gd
```

将 `godot` 替换为你的 Godot 4.7.2 或 4.8 可执行文件。在 Windows 上，请使用 `_console.exe` 版本：普通版本会与终端分离，你既看不到输出，也拿不到退出码。在新克隆的仓库上，请先完成一次导入——在编辑器中打开或运行 `godot --headless --path . --import`。

你也可以直接使用可执行文件的完整路径，无需将其加入 `PATH`（在 PowerShell 中，给带引号的路径加上 `&` 前缀）：

```powershell
& 'C:\path\to\Godot_console.exe' --headless --fixed-fps 60 --path . --script res://tests/run_checks.gd
```

如果只想运行特定套件（例如在修改相机或输入代码期间），可在 `--` 后传入名称子串：

```bash
godot --headless --fixed-fps 60 --path . --script res://tests/run_checks.gd -- camera input
```

只要任意检查失败或出现预期之外的引擎／脚本错误或警告，运行器便以退出码 `1` 退出，并在末尾打印各套件的通过／失败计数。

## 插件包

完整运行会先执行包检查；只运行包检查可使用 `godot --headless --path . --script res://tests/run_checks.gd -- package`。依赖图检查会把每个 `module.json`（ID、类别、版本、依赖：无循环、无未使用的条目、适配器恰好依赖其名称中的两个独立插件）与插件文件中的类型引用以及字面 `res://` 和 `uid://` 路径进行比对。随后，每个插件会连同它声明的依赖一起被复制到一个全新项目中并导入，其中每个 `.gd`、`.tscn` 和 `.tres` 文件都必须能加载（非抽象脚本和场景必须能实例化）；每个适配器所连接的两个插件还会在不含该适配器的情况下一起加载。演示项目本身也会在不含网络部分的情况下接受检查：复制一份移除了 `network` 插件、依赖它的插件、`gdscript/network/` 及网络检查的项目副本并导入，其中的每个 `.gd`、`.tscn` 和 `.tres` 文件都必须能加载，启动场景必须能在无网络情况下启动游戏，且设置窗口必须隐藏其**网络**选项卡。反向对照检查确认这些检查能发现未声明的引用、缺失的资源，以及演示中遗留的对网络插件的引用。隔离项目及其日志写入 `.godot/package-checks/` 下；通过的运行会将其清理。

包检查和关卡加载检查会用运行检查的那个可执行文件启动 Godot 子进程。若要通过其他启动器运行它们，请为测试进程设置 `ISO_ORBIT_TEST_GODOT_COMMAND`，其值为一个 JSON 数组：可执行文件后跟它的前缀参数；运行器会在后面追加 Godot 参数。该启动器必须原样传回 Godot 的退出码，并保留其输出和日志文件。

生成的场景和配置夹具会写入 `.godot/check-fixtures/` 下每个测试进程各自的目录中。

## 测试套件

各套件按 `tests/run_checks.gd` 中声明的顺序运行，共享同一个主场景。日常迭代时可使用定向过滤词，合入跨系统修改前请运行完整测试套件。

| 套件 | 主要覆盖范围 |
|---|---|
| `movement_checks.gd` | 加速度、制动减速、重设目标、转向、可达／不可达目的地、绕障路线、坡道、边缘，以及 `NavigationMover.get_distance_left()`（刚调用 `move_to()` 之后返回到新目的地的直线距离，绝不是旧路径的剩余长度） |
| `world_checks.gd` | 演示地形导航、`PointOfInterest` 区域（含通过 `own_world_only` 实现的多世界隔离）、地标 NPC 碰撞以及英雄外观队列 |
| `hero_look_checks.gd` | 切换全部 10 种英雄外观、装备挂点、`OccludedSilhouette` 以及 `HandSway` |
| `character_actions_checks.gd` | 冲刺与疲劳、`HOLD`/`TOGGLE` 输入、改键与修饰键释放、跳跃输入缓冲、离地宽限时间（coyote time，土狼时间）、下落设置覆盖、角色信号以及 `CharacterSounds` |
| `character_state_checks.gd` | 配置警告、状态／动画查询、`GroundSurface` 与 `get_ground_normal()`/`get_ground_angle()`、`LedgeGuard.constraining_changed`/`is_constraining()`、台阶／斜坡、传送、`CharacterHover`、插值、`Engine.time_scale = 0` 以及 `CharacterMonitor`（含运行时切换 `character`） |
| `replay_checks.gd` | 确定性外部 `MANUAL` 模拟、命令记录／重放、0.1 毫米精度内的快照捕获／恢复、成对触地对账、恢复状态和重放物理刻之后的 `LedgeGuard`（恢复时不发信号，之后只报告相对于上次报告结果的变化）、`CharacterHover` 物理刻组件、二进制序列化（`FULL`/`OWNER`/`VISIBLE` 与损坏缓冲区拒绝）、`REPLICA` 快照播放（含地面坡度查询），以及位于其角色之下、只连接一次的 `CharacterMonitor` |
| `drive_checks.gd` | 自定义 `CharacterDrive` 实现、冲刺／混合值缩放、传送重置、无泄漏移动驱动源（drive）状态清理、`NavigationMoverDrive` 警告，以及旧版 `GroundCharacter.mover` 迁移诊断 |
| `input_checks.gd` | 左键点击与按住区分、左键／右键按下顺序、`STEER` 与 `FOLLOW_POINT` 模式、`hold_ended`/`is_holding()`（包括松开与新的按下发生在两个物理刻之间的情况）、每种按住方式的 `get_hold_steer()`/`hold_steer_changed`、右键 + WASD 按键模式、光标捕获／隐藏、`cancel()`、贴合坡度的 `ClickMarker`，以及缺失的 **Input Map**（输入映射）动作 |
| `camera_checks.gd` | 右键环绕（`rotating_changed`）、鼠标滚轮缩放、跨帧率／物理刻率的自动跟随、急转弯与朝相机奔跑防护、环绕后等待、不打断跟随的左键点击、俯仰角／缩放／高度对齐、取景配置（与支架设置一致的曲线、任意曲线定义域、运行中移除、已保存的空曲线），以及 `snap()` |
| `camera_arm_checks.gd` | 墙体／障碍物避让、碰撞遮罩、`ignored_groups`、可选遮挡拉近、`get_fade()` 以及运行时更换 `fade_target` 的透明度清理（淡化期间切换 `fade_target` 会让新目标立即变得透明、旧目标恢复不透明） |
| `settings_window_checks.gd` | 暂停／焦点生命周期、所有设置选项卡、`SettingsApplier` 属性映射、相机配置列表（包括已不存在的配置）、依赖控件锁定、界面缩放、**全部重置**以及关闭／保存 |
| `image_settings_checks.gd` | 经典（1.3.0）与当前预设、私有环境克隆、暂停期间手动微调、锁定控件、选项卡／滚动位置记忆、重置、持久化、异常值处理以及跨关卡切换 |
| `graphics_settings_checks.gd` | 项目／视口基准默认值、全部视口／RenderingServer／太阳光控件、FSR／TAA／超采样互锁、阴影级联混合与淡出起点、重置以及跨关卡切换 |
| `localization_checks.gd` | 所有 `.po` 文件的翻译覆盖率、`{action}` 占位符保留、实时切换语言、全部 12 个动作改键后的格式化、已打开的工具提示／窗口／加载提示，以及网络 UI 翻译目录 |
| `debug_panels_checks.gd` | 数据路径、格式、单位与判定颜色；在任何界面语言下都能保持面板尺寸的固定宽度占位；仅在显示时读取、仅在变化时绘制；在任何界面缩放下都以屏幕像素计的文字大小，以及作用于所有面板的单一尺寸设置；引擎数值；共享的切换动作；布局警告；曲线图、表格与日志末尾；布局预览；停靠容器；包内各脚本之间没有循环引用 |
| `updates_checks.gd` | 针对 GitHub 与 Godot Asset Store 模拟数据的语义化版本比较、错误处理、**更新**选项卡角标，以及可选开启的启动检查（完全离线，无真实网络调用） |
| `level_checks.gd` | `SpawnPoint` 查找与多人 `find_free_place()` 占位预约、操作提示、传送台传送前英雄的消散效果以及传送失败或无人应答时英雄完好如初地恢复、被取消的关卡切换会交还界面、操作与操作提示、`LoadingScreen` 进度与暂停归属、多线程关卡切换、英雄状态保留、失败恢复、暂停保持与取消的切换、`LevelSet` 多世界隔离，以及 `let_input_through()` |
| `level_load_leak_checks.gd` | `tests/boot_probe.gd` 在独立进程中启动演示，等到玩家可以控制英雄时退出。`tests/level_load_probe.gd` 分别通过 `LevelSet` 和 `LevelHost` 加载每个关卡。两项测试都会检测错误、警告和退出时仍留在内存中的资源。 [已知问题](known-issues.md#项目文件) |
| `things_checks.gd` | 拉杆与火盆（E、修饰键、左键点击、距离、`user_group`、直接网络副本状态）、它们的实体（可按实例移动和调整尺寸，阻挡手动移动）、从八个方向走向拉杆并在其底座外停下而不来回摆动、为胶囊体留出空间的导航路径、绕过火盆以及从东到西和沿另一条对角线绕过拉杆的预设路线、拉杆与传送门操作提示的优先级，以及孤岛循环航行的帆船（其图案随船一起移动） |
| `cursors_checks.gd` | `CursorStyle` 烘焙（16–256 px 钳制、`AtlasTexture` 裁剪、无损光标图像的像素原样保留、热点缩放）、显示缩放（Windows 上为屏幕的 DPI，macOS 为逻辑点）及其变化、被移到其他父节点下的控制器、`CursorController` 静态／动态帧推进、`fps`/`loop`、切换形状重置、重复形状处理以及配置警告 |
| `interactables_checks.gd` | `Interactable` 资格／拒绝原因、非破坏性 `material_overlay` 恢复、动态网格发现、`InteractablePointer` 优先级／遮挡／抑制／静止光标刷新、`ClickToInteract` 即时／远距离／追逐／取消／可达性、交互模式与近处高亮、经传送台前往交互演练场并返回、其全部 8 个展示站台、被移到其他父节点下的节点、调试面板设置、空世界中的 `InteractableDebugView`，以及 130 个带种子的随机不变量 |
| `patrol_checks.gd` | 骑士与游侠巡逻、曲线 **Bake Interval** 采样、路点／循环等待、前方阻挡检测（`state_changed`、`get_blocker()`、`blocked_long_enough`）、`PatrolActor` 转向注视阻挡者、在与其交谈的操作提示出现又消失时仍保持原位的骑士台词、脚本提供的路线，以及缺失引用警告 |
| `editor_authoring_checks.gd` | 共享／替换 `LocomotionSettings`、`SettingsApplier.use_saved_settings`、`initial_level`、配置警告、`StaticProp` 整道具缩放／材质／动画锚点、相机跟随角度开关，以及取景编辑器（视图几何、拖动、添加与删除点、撤销数据、预览滑块） |
| `resource_checks.gd` | `shared/` 与 [shared/README.zh_CN.md](../../shared/README.zh_CN.md) 的一致性：没有除测试外无人使用的资源，没有被覆盖遮蔽的网格材质，`.glb` 模型不含图像，已导入的模型内部没有改动，世界模型的具名材质在导入时关联到对应的 `.tres` 文件，所有引用（包括模型导入设置中的引用）只沿 `levels/` → `props/` → `materials/` → `textures/` 和 `shaders/` 方向，`shared/` 中除[已知问题](known-issues.md#项目文件)列出的之外没有对 `gdscript/` 的引用，`.webp` 纹理边长为 2 的幂且在尺寸上限内、启用 VRAM 压缩和 Mipmap 并正确导入法线贴图，以及 `shared/world/materials/` 中最多 30 个 `.tres` 文件；在整个项目中，场景和资源只含已知的元数据键 |

这些套件中的回归测试还覆盖了独立于 `StaticProp` `dimensions` 的预制体交互区域、宿主退出时立即断开的导航回调、切换中途取消与保留宿主复用、在加载中途被释放的关卡宿主或关卡集从加载器收回该加载、传送门宿主转移、地图变更后分离状态 `NavigationMover` 的重建、旋转／偏移出生点占位（也包括显式给出的未来基矩阵）、跨重放与序列化的同优先级下落覆盖排序、在添加的同一帧内被移除的可交互对象，以及离树 `UiRoot` 的暂停／焦点清理。

测试输入／相机配置时，建议先运行 `-- movement character_actions input camera settings_window`（`camera` 会同时匹配 `camera_checks` 和 `camera_arm_checks`）。本仓库测试通过并不代表你目标项目中的迁移无误——请务必也在目标项目中执行[迁移验证步骤](integration.md#将演示中的英雄迁移到你的项目)。

## 物理刻率与可选测试套件

`movement`、`character_actions`、`character_state`、`replay` 和 `drive` 套件同样在 Jolt Physics 的每秒 25 物理刻（physics tick）／60 帧和 60／240 组合下通过，也在 `GodotPhysics3D` 的 60／60 组合下通过。所有检查都会从 `Engine.physics_ticks_per_second` 推导物理刻时长，并按游戏时间等待淡出完成。

如需测试其他物理配置，请先关闭 Godot 编辑器，并在项目根目录创建临时的 `override.cfg`：

```ini
[physics]
common/physics_ticks_per_second=25
```

使用 `--fixed-fps 60 -- movement character_actions character_state replay drive` 运行（测试 60／240 时设为 `60` 并使用 `--fixed-fps 240`；测试 `GodotPhysics3D` 时在 `[physics]` 下添加 `3d/physics_engine="GodotPhysics3D"` 并使用 `--fixed-fps 60`）。重新打开编辑器前请删除 `override.cfg`，以免改变编辑器启动设置。

`replay`、`net_character`、`net_prediction`、`net_choice` 和 `net_command` 在 Jolt 与 `GodotPhysics3D` 的 60／60、25／60、60／240 以及 60／20（`--fixed-fps 20`，每帧运行 3 个物理刻）下也均能通过。

可选包的测试套件注册在 `tests/run_checks.gd` 的 `OPTIONAL_SUITES` 中，只要对应文件存在就会自动运行（移除可选插件时仅跳过其对应套件）：

| 套件 | 主要覆盖范围 |
|---|---|
| `net_transport_checks.gd` | `LoopbackNetwork` 延迟、丢包、抖动、重复、突发、断流（按种子可复现）、三次握手、半开连接清理、满员拒绝、断开原因码、静默重置及包大小上限 |
| `net_session_checks.gd` | 数据包校验、唯一名称、加入／满员／版本不匹配／离开／停止、跨 20 个弱网种子的单向链路与重连竞态、链路始终单向时的倒计时、会立即结束其槽位的客户端协议错误、恰在重连发出问候包的同一刻离开、较新的启动接管槽位后对较早启动的拒绝、通过 `NetReturnFile` 崩溃返回（始终未抵达服务器的返回会保留文件）、在某一刻中途被自身信号移出树的会话、玩家表准确性、主机／单人暂停协调，以及调试指标与日志（每秒速率、按数据包编号统计的丢包、累计值、JSON 友好值、128 行日志） |
| `net_enet_checks.gd` | 位于 `127.0.0.1` 的真实 `ENetTransport`：加入、拒绝、网络副本（network replica）、40 个移动对象、载体／乘客搭乘、拥有者与观察者差异复制、逐刻输入流、有序命令以及 DTLS 加密（校验、已验证／非安全客户端、最大 1200 字节载荷、不匹配拒绝、崩溃恢复） |
| `net_world_checks.gd` | 服务器 `NetWorld`：目录校验与模式哈希、入树前变换／参数、批量生成、嵌套销毁、拥有者／纪元、重入通知、手动释放、空间生命周期、可见性，以及 `NetOperation` 完成／取消 |
| `net_world_random_checks.gd` | 50 个带种子的 240 物理刻模糊场景，覆盖加入／掉线、随机变更、手动节点释放和服务器重启，校验场景树与注册表一致性及严格的生成／销毁通知顺序 |
| `net_stream_checks.gd` | 全部属性类型、量化、角度／周期回绕、损坏数据拒绝、RTT／显示刻、可靠增量、短生命周期对象、不保留已消失对象任何信息的玩家视野、网络副本、插值／传送瞬移对齐、场景文件增量同步、所有权交接、兴趣预算、载体、自定义编解码器、英雄接管与身份摘要 |
| `net_stream_random_checks.gd` | 50 个带种子的 600 物理刻 4 客户端模糊场景，在延迟、抖动、丢包、重复、断流、客户端崩溃／重连、紧凑带宽预算和偏快客户端时钟下校验网络副本一致性、身份摘要、命令送达与客户端预测 |
| `net_command_checks.gd` | 共享命令表校验、丢包链路上的有序执行、过期纪元／所有权／洪泛拒绝、网络追赶以及偏快时钟输入限流 |
| `net_character_checks.gd` | 隔离服务器／客户端世界下的 `adapter_ground_character_to_network`：NPC 巡逻复制（脚步、跳跃、落地、状态）、玩家移动与体力复制、输入停滞／超时、畸形输入帧、突发上限，以及英雄接管／停放 |
| `net_prediction_checks.gd` | 经由回环网络（loopback）与真实 ENet 的客户端英雄预测：抖动／丢包下的零纠偏奔跑、仅服务器障碍物的平滑视觉纠偏、纠偏途中的转向／跳跃／悬浮升起重放、移动升降台、断流、静默传送以及静止英雄交接 |
| `net_choice_checks.gd` | 复制的玩家偏好（如 `jump_height`、外观、悬浮）：服务器校验、策略拒绝后的回滚重放、纠偏途中的开关切换、仅拥有者可见字段、接管英雄默认值，以及共享资源隔离 |
| `net_levels_checks.gd` | `adapter_levels_to_network`：`LevelSet` 空间、共享加载、带空位查找的多人传送门传送、客户端 `LevelHost` 不暂停的保持切换、超时／不匹配断开，以及 `NetConnectionOverlay` 输入透传 |
| `net_travel_checks.gd` | `DemoTravelPolicy` 单人与集体传送门传送、无效传送门拒绝、只发给该玩家游戏的 `STAYS_ON_LEVEL`（被拒绝、同一关卡内传送、无法加载的关卡）、`uid://` 路径、空关卡清理、ENet 往返传送，以及 `DemoLostBadges` 断线标记 |
| `net_travel_random_checks.gd` | 30 个带种子的弱网传送模糊场景，校验场景树与注册表一致性、跨传送保留仅拥有者对象，以及稳定的关卡／网络副本收敛 |
| `net_overlay_checks.gd` | `NetConnectionOverlay` 各状态（连接中、已连接、带 RTT 余量的断线倒计时、结束原因）、暂停时点击**退出**按钮（忽略 Space（空格）／Enter），以及点击**确定**重启 |
| `net_demo_objects_checks.gd` | `DemoNetGame` 与 `DemoUsePolicy`：版本检查、服务器校验的拉杆／火盆同步（近距离以及客户端远距离点击交互）、巡逻网络副本注视阻挡者（`look_offset`）同步、循环帆船网络副本，以及英雄外观／偏好复制 |
| `net_demo_checks.gd` | 经由 ENet 与内存传输的端到端 `DemoNetServer`、`DemoNetClient`、`DemoNetLauncher`、`DemoNetHost`、`DemoNetTls` 和 `DemoBoot`：双人加入／光柱、Tab 观战（同步 `CameraArm.fade_target`、`CharacterMonitor.character` 与 `DemoLostBadges` 淡出；即使被拒绝的传送台让英雄恢复原样，观战期间操作仍保持禁用；被观看的玩家前往本游戏仍在加载的关卡时，相机会切回）、拉杆／传送门切换（英雄先消散，服务器拒绝的传送会让英雄恢复原样）、断线／重连浮层、可选 DTLS 首次提示／错误恢复／加密加入、单人主机暂停、F3 网络调试面板，以及无网络时的启动回退 |

## 测试的运行机制

- 测试始终以默认值运行，绝不覆盖 `user://settings.cfg`。设置测试在 `.godot/` 中写入自己的文件，生成的夹具（例如移动驱动源迁移检查的 `drive-old-hero.tscn`）则写入 `.godot/check-fixtures/` 下当前进程的目录中。
- 除 `patrol_checks.gd` 之外，所有套件均暂停巡逻 NPC，使其不会干扰无关路线。
- 跑步、转向、跳跃和避障测试需要一块空地。首次调用 `_strip()` 时，`check_suite.gd` 会在远离关卡的位置创建一块带有独立导航网格的平地，以免关卡布局影响测量结果。如果该区域内有关卡对象，测试会失败并报告对象的路径。测试套件结束后，脚本会移除这块平地。
- 每项检查都会清理自身变更并将 `Engine.time_scale = 1.0` 复位，既能全量运行也能单独通过。
- 通过 `OS.add_logger()` 挂钩，所有预期之外的引擎／脚本错误与警告都会计为测试失败，除非显式使用 `expect_error()` / `take_expected_errors()` 包裹。
- 当断言失败时，套件会为每项检查打印一次场景树中每个网络会话的调试指标（`NetSession.get_debug_facts()`，JSON 格式）以及协议日志（`get_debug_log()`）；随机网络套件会在遇到第一个问题时打印这些信息。
- 在 `--fixed-fps` 模式下，`_physics_process()` 每个物理刻排空一个工作线程池任务，以防触发 Jolt 任务队列警告（见[已知问题：测试](known-issues.md#测试)）。
- 600 秒的真实墙钟看门狗会终止挂起的套件，且不会因 `--fixed-fps` 加速游戏时间而误报。
- 退出前，运行器会释放主场景并等待 0.1 秒，让音频服务器释放实时播放，而不报告泄漏的 `AudioStreamPlayback` 对象。
- 由于无头窗口无法移动系统光标或修改 `Input.mouse_mode`，光标隐藏检查会直接查询 `PointClickMoveInput.is_cursor_hidden()`。
- 限值尽可能根据组件设置计算得出，因此调整 `LocomotionSettings` 本身不会让测试失败。

## 在编辑器中进行检查

编辑器 `@tool` 行为无法在无头模式下运行，需在 Godot 编辑器内测试：

1. 在编辑器中打开 `tests/editor_tool_checks.tscn`。
2. 在 **Scene**（场景）面板中选中场景根节点，并在 **Inspector**（检查器）中点击 **Run Checks**。
3. 在 **Inspector**（检查器）中查看 **Status** 和 **Results**（两者均不会保存到场景中），或查看 **Output**（输出）面板中的汇总行以及 `.godot/editor_tool_checks/results.json`。

这些检查会验证实时配置警告更新、`OrbitCameraRig`／`StaticProp`／`PatrolActor`／`LevelPortal` 的无损预览、继承道具的更新、编辑器内的项目 **Input Map**（输入映射）校验，以及非 `@tool` `CameraArm` 子类的预览。所有临时场景均存放在 `.godot/editor_tool_checks/` 中（每次运行时清空）。

## 编写新检查

在现有套件中添加 `_check_…` 方法并在 `_checks()` 中注册，或在 `tests/<topic>_checks.gd` 新建继承 `check_suite.gd` 的套件并将其注册到 `tests/run_checks.gd` 的 `SUITES`（可选插件则注册到 `OPTIONAL_SUITES`）。`check_suite.gd` 提供的公共辅助方法如下：

| 辅助方法 | 用途 |
|---|---|
| `_teleport(position)` | 传送英雄、停止运动并静置数个物理刻 |
| `_run_until_arrived(target, max_time)` | 发出 `move_to(target)` 命令并记录耗时、速度、距离及卡顿物理刻数 |
| `_check_route(title, from, to, max_time)` | 验证按时到达且无卡顿，并校验可达目标处的精确地面高度 |
| `_ticks(count)`、`_frames(count)`、`_wait_until(condition, max_ticks)` | 确定性的物理刻／帧等待 |
| `_send_key()`、`_send_button()`、`_send_motion()` | 注入真实 Godot 输入事件 |
| `_expect(condition, what)` | 记录并打印单条通过／失败断言 |
| `_error_count()` | 当前预期外引擎／脚本错误与警告计数 |
| `_tree.call(&"expect_error", substring)`、`_tree.call(&"take_expected_errors")` | 允许并断言预期错误日志的运行器方法 |
| `_tree.call(&"get_errors_since", count)` | 返回在 `count` 之后记录的预期外错误消息的运行器方法 |
| `_find_non_finite(found)` | 扫描主场景中所有 3D 节点的 `INF`/`NAN` 变换 |
| `_same_values(a, b)` | 两个数组是否逐个包含相同的值；与数组之间的 `==` 不同，`NAN` 永远不与 `NAN` 匹配 |
| `_median()`、`_min()`、`_max()`、`_first_time_at_most()` | 对采样指标做汇总统计 |

切勿在测试脚本中将依赖 `Settings` 自动加载的类写成静态类型——测试脚本在自动加载全局变量生效之前编译。应改为通过 `_tree.root.get_node(^"Settings")` 获取节点并使用无类型访问。

---

*本页对应 Iso & Orbit 2.0.1。*
