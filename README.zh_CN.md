<!-- translation of README.md @ 8884791a4708 -->
# Iso & Orbit - 相机与角色控制器框架

[English](README.md) · [Español](README.es.md) · [日本語](README.ja.md) · [Português (Brasil)](README.pt_BR.md) · [Русский](README.ru.md) · [Türkçe](README.tr.md) · **简体中文**

> 本文是[英文原文](README.md)的翻译。两者不一致时，以英文版为准。

版本 2.0.1 · Godot 4.7（已在 4.7.2 和 4.8 上测试）· GDScript · MIT

适用于等距视角和俯视角 RPG 的点击移动角色控制器与环绕相机框架。左键点击地面，英雄就会绕开障碍物沿路径跑向该点；按住左键，英雄会跟随光标。右键环绕旋转相机，鼠标滚轮缩放视角，相机遇到墙壁时会自动避让。

**第一次使用本项目？**先[运行演示](docs/zh_CN/getting-started.md)，再[将演示中的英雄迁移到你的项目](docs/zh_CN/integration.md#将演示中的英雄迁移到你的项目)，然后[选择移动与相机配置方案](docs/zh_CN/configurations.md)。

**正在升级 1.3.0 项目？**请按照 [2.0.0 迁移指南](docs/zh_CN/migration-2.0.md)接入 `NavigationMoverDrive`，并更新已复制的场景和代码。

![点击移动、按住转向、环绕和缩放相机、发现地点](docs/images/demo.gif)

不含第三方素材：角色模型由脚本使用基本几何体构建，表面图案由着色器生成并烘焙为无缝纹理，音效均为程序合成。默认视角使用 45° 视场角的透视 `Camera3D`。所有可复用包都是纯 GDScript（`class_name`）组件，无需启用任何编辑器插件。

**鼠标滚轮缩放**。在 Godot 检查器的曲线编辑器中，设置每个缩放级别下相机与角色的距离和相机的俯仰角。拖动滑块即可预览角色前方有多少地面会出现在画面中。

![编辑缩放曲线并拖动滑块预览相机的移动效果](docs/images/wheel-zoom.gif)

## 快速上手

1. 安装 Godot 4.7.2 或 4.8（标准版或 .NET 版均可）。Jolt Physics 已内置于引擎，渲染器为 Forward+。
2. 克隆仓库，打开项目管理器，点击 **Import**（导入），选择 `project.godot` 并打开项目。等待首次导入完成（`.godot/` 不受 git 追踪）。
3. 按 F5 运行演示项目（`res://gdscript/boot.tscn`，默认在本地运行单人模式；若不存在网络模块，则回退到 `res://gdscript/main.tscn`）。

当前生效的操作提示显示在左上角。如需隐藏，可打开**设置（F10）→ 界面**，关闭**操作提示和速度**。界面语言也在同一选项卡中选择。

## 操作

| 输入 | 动作 |
|---|---|
| 左键点击地面 | 沿导航路径跑向该点 |
| 左键点击可交互对象 | 悬停时高亮并切换光标；左键点击会走近并激活它 |
| 按住左键 | 持续跟随光标转向奔跑 |
| 按住左键，再按右键 | 奔跑时环顾四周，同时英雄保持原路线 |
| 按住右键，再按左键 | 朝相机前方奔跑；A 和 D 斜向前方偏转 |
| 右键 + 鼠标 | 围绕英雄环绕旋转相机 |
| 中键或 C | [镜头平移](docs/zh_CN/systems/camera.md#镜头平移)。光标停留在操作开始时的位置。开启**按住左键**后，使用 C + 左键或中键。 |
| 右键 + WASD | 相对相机方向移动 |
| 鼠标滚轮 | 缩放：向上滚动压低视角并拉近，向下滚动抬高视角并拉远 |
| Shift | 按住时冲刺（或在**设置**中改为按下切换） |
| Space（空格） | 跳跃 |
| E | 确认当前显示的操作提示（传送台、附近的拉杆或巡逻 NPC） |
| Tab | 在联网游戏中，切换到同一关卡的下一位玩家或切回自己的英雄。 |
| F10 | 打开或关闭**设置**（单人模式下暂停游戏；Esc 也可关闭） |

完整输入模式与组合操作见[操作](docs/zh_CN/controls.md)。

## 功能特性

**移动**

- 左键点击地面，沿 `NavigationMesh` 绕过障碍物寻路；目的地会显示贴合坡度的点击标记。
- 按住左键跟随光标：默认采用直接引导（沿障碍物边缘滑动），也可切换为持续沿导航路径跟随。
- 0.2 秒的 `hold_delay` 用于区分左键点击与按住左键，避免开始按住时英雄先偏向初始按下点。
- 先按住右键再按左键（或在 0.2 秒内同时按下）可朝相机所看方向奔跑；先按住左键再按右键可在保持路线的同时环顾四周；右键 + WASD 可在**侧移**或**转向**模式下相对相机移动。
- 恒定加速度与制动减速、精准停步无过冲、受限转向速率，以及静止起步时的即时原地转身。
- 搭配 `Stamina` 的冲刺、带离地宽限时间（coyote time，土狼时间）与跳跃输入缓冲的跳跃（跳跃高度与物理刻率无关），以及可配置的 `FallSettings`（重力缩放、终端下落速度、制动时间）。
- `LedgeGuard`：在落差超过 `max_drop` 的边缘处拦停角色，或让斜向奔跑沿边缘滑动，同时提供实时约束状态与信号。
- 无需离开地面即可上下最高 0.3 米的台阶，并可攀爬最大 45° 的斜坡。
- 可选悬浮模式（`CharacterHover`）：将模型抬离地面、平滑滑过台阶、随移动摆动和倾斜、抑制脚步声，并应用更缓慢的下落设置。
- `PatrolController`：沿关卡中的 `Path3D` 路线巡逻、在循环间隙等待、遇阻暂停并暴露阻挡角色，以及发出状态变化和长时间受阻信号。
- 确定性外部模拟（`MANUAL`）、带延迟信号的状态捕获／恢复／重放，以及用于回放或多人联机的 `REPLICA` 快照播放。

**相机**

- 右键环绕旋转，鼠标滚轮缩放。距离与相机俯仰角（pitch）遵循联动曲线，拉近时平滑放平俯仰角，确保前方地面始终可见。取景配置可用你自己的曲线替换这条曲线：这些曲线在 **Inspector**（检查器）中的一个编辑器里调整，它会让编辑器中的相机沿相机路径移动，并显示前方仍有多远的地面留在视野中。
- 可选的偏航角、俯仰角和缩放自动跟随——每项均由独立弹簧驱动，耗时与帧率无关，并针对朝相机奔跑和急转弯做了防护。
- 按住左键奔跑期间相机旋转时，隐藏光标会锁定在同一个地面点上（`keep_aim_on_camera_turn`），使英雄保持直线路线而不会绕圈。
- `CameraArm`：遇到相机后方的墙壁、山体和屋顶时自动停下，可选择在角色被遮挡时拉近，并在近距离时淡化角色（`get_fade()`）。`OrbitCameraRig` 会报告鼠标环绕旋转的开始和结束（`rotating_changed`）。
- `OccludedSilhouette`：当英雄被障碍物遮挡时，将其渲染为带装备描边和边缘光的纯色剪影。

**关卡**

- `LevelHost` 在带模糊背景的 `LoadingScreen`（标题、进度条、操作提示）后方切换关卡，而 `PlayableHero` 和 UI 保留在关卡之外。
- `LevelPortal` 同时支持确认提示（演示项目中的“E 传送至……”传送台）和即时切换。
- `PlayableHero` 将角色、输入、相机支架、相机臂、相机、点击标记和路径预览打包为一个可复用场景，并提供 `place_at()` 和 `teleport()` 辅助方法。

**编辑器体验**

- 组件会自动校验自身配置，并在 **Scene**（场景）面板中实时显示配置警告，提示缺失的节点引用、错误的父节点或缺失的 **Input Map**（输入映射）动作。
- 编辑器预览可直观显示相机初始视角、巡逻角色模型与名称标签、传送门标牌标题以及 `StaticProp` 尺寸，且绝不将预览状态写入 `.tscn` 文件。

**同时包含**

- 游戏内**设置（F10）**窗口（操作、相机、角色、界面、显示、图形、画面、声音、可选的网络、更新），配置保存至 `user://settings.cfg`，支持实时切换界面语言。
- 面向动画、视觉特效、音频和 UI 的角色可观测接口：状态信号、脚步／左右脚／步态查询、局部移动与加速度向量、转向速率、地面表面／法线／坡度查询（`GroundSurface`），以及供调试面板使用的 `get_debug_facts()`（**设置（F10）→ 界面 → 角色状态和事件**）。
- 以 `.tres` 资源定义布局、可在 **Inspector**（检查器）中预览的调试面板：帧率、角色状态、可交互对象、操作提示和网络，分开放置在屏幕各角，尺寸以屏幕像素计（**设置（F10）→ 界面 → 调试面板大小**）。
- 由 `LevelPortal` 连接的三个演示关卡（展示导航、台阶与斜坡、巡逻路线、兴趣点、点击交互与按近距离优先级排序的可交互对象、DPI 感知自定义光标、遮挡剪影和可选英雄外观），以及支持最多 8 名玩家的网络演示（`gdscript/network/net_launcher.tscn`）。
- 无头测试套件，覆盖移动、输入、动作、状态观测、台阶／斜坡、相机与相机臂、外观、设置／本地化（l10n）、调试面板、关卡、巡逻、可交互对象、自定义光标、道具、重放与网络，另附编辑器侧检查。

**不包含：** 手柄支持、游戏内按键重绑定菜单以及骨骼角色动画。输入绑定在 **Project → Project Settings → Input Map**（项目 → 项目设置 → 输入映射）中编辑，UI 会动态读取当前绑定。角色模型为静态基本几何体组合。

## 整体协作方式

```
鼠标, WASD ──► PointClickMoveInput ──move_to(point)────► NavigationMover ──► GroundMotion
                                   ──steer(direction)──► （路径或方向）       （加速、制动、
                                                                             转向：纯数学）
                                                              │ 经由 NavigationMoverDrive 输出速度
                                                              ▼
Shift, Space ──► CharacterActionInput ──────────────────► GroundCharacter
                                                          （CharacterBody3D：重力、跳跃、冲刺、
                                                           move_and_slide、模型转向）

鼠标 ──► OrbitCameraRig ──► CameraArm ──► Camera3D
```

- **只有 `GroundCharacter` 负责移动身体。**移动驱动源只返回水平速度，绝不调用 `move_and_slide()`，从而将重力、跳跃、边缘限制以及未来的击退效果集中在同一处处理。
- **`GroundMotion` 是不含场景节点的纯数学模块**，因此可以独立测试。
- **角色本身对玩家输入一无所知。**输入节点位于 `playable_hero.tscn` 而非 `player.tscn` 中。制作 NPC 时，只需实例化不含 `Silhouette` 和 `Appearance` 的 `player.tscn`，并由 AI 调用 `NavigationMover.move_to()`。
- **英雄独立于关卡之外。**在 `gdscript/main.tscn` 中，`Hero` 是 `LevelHost` 的兄弟节点，关卡会在它周围切换。
- **插件从不读取 `Settings`。**每个节点仅读取自身导出的属性；只有演示中的 `settings_applier.gd`、`image_settings_applier.gd`、`demo_ui_root.gd` 和设置窗口使用 `Settings` 自动加载。

详见[架构](docs/zh_CN/architecture.md)。

## 在你的项目中使用

将所需的包从 `addons/iso_orbit/` 复制到项目中的相同路径。11 个独立模块既可以单独使用，也可以组合使用。另有 4 个可选的适配器。使用某个适配器时，还需安装其 `module.json` 文件的 `dependencies` 字段中列出的两个模块。例如，要让角色在点击地面后移动，请安装 `click_to_move`、`ground_character` 和 `adapter_click_to_move_to_ground_character`。

| 插件 | 提供的组件 |
|---|---|
| `orbit_camera` | `OrbitCameraRig` 和 `CameraArm`；适用于任意 `Node3D` 目标 |
| `click_to_move` | `NavigationMover`、`GroundMotion`、`LocomotionSettings`、`PointClickMoveInput`、`ClickMarker`、`NavigationPathView` 和 `PatrolController` |
| `ground_character` | `GroundCharacter`、`CharacterDrive`、`GroundSurface`、`FallSettings`、`LedgeGuard`、`Stamina`、`CharacterActionInput`、`CharacterSounds`、`HandSway`、`CharacterHover`、`CharacterAppearance`、`CharacterMonitor` 和 `StaminaBar` |
| `occluded_silhouette` | 障碍物后的纯色剪影 + 装备描边 + 边缘光着色器浮层 |
| `points_of_interest` | `PointOfInterest` 区域和 `DiscoveryToast` 发现提示 |
| `interactables` | `Interactable`、`InteractablePointer` 和 `InteractableDebugView`：悬停高亮、墙壁遮挡、统一的距离／近距离校验与优先级选择 |
| `cursors` | `CursorStyle`、`CursorBinding` 和 `CursorController`：绑定到 `Input.CursorShape` 的 DPI 感知静态与动态硬件鼠标光标 |
| `ui_screens` | 支持暂停的 `UiRoot` 窗口栈、`FpsCounter`、`InputNames` 和 `ActionTexts` |
| `debug_panels` | `DebugPanel` 及其布局资源、`DebugPanelStyle` 和 `DebugPanelDock`：叠加在游戏画面上的调试面板，布局保存在 `.tres` 文件中，并可在 **Inspector**（检查器）中预览 |
| `levels` | `LevelHost`、`LevelSet`、`LevelPortal`、`SpawnPoint` 和 `LoadingScreen` |
| `network` | 权威服务器-客户端网络框架（`ENetTransport`、`LoopbackNetwork`、预测、重连、世界／空间模式、连接浮层） |
| `adapter_click_to_move_to_ground_character` | `NavigationMoverDrive`：将 `click_to_move` 接入 `ground_character` |
| `adapter_click_to_move_to_interactables` | `ClickToInteract`：将 `click_to_move` 接入 `interactables`，实现远距离点击交互 |
| `adapter_ground_character_to_network` | `GroundCharacterNetCodec` 和 `GroundCharacterNetInput`：将 `ground_character` 接入 `network` |
| `adapter_levels_to_network` | `NetLevels` 和 `NetLevelLoad`：将 `levels` 接入 `network` |

若想最快跑通集成，请按[将演示中的英雄迁移到你的项目](docs/zh_CN/integration.md#将演示中的英雄迁移到你的项目)的步骤搭建最小测试关卡并核对验证清单。可操控英雄不依赖演示的设置窗口或关卡系统。

若使用自定义身体或 AI，请调用 `NavigationMover.move_to(point)` 或 `steer(direction)`，并在每个物理刻（physics tick）应用一次 `compute_velocity(delta)`；详见[使用自己的身体](docs/zh_CN/integration.md#使用自己的身体)。

请参阅[配置方案](docs/zh_CN/configurations.md)比较各预设方案，以及[项目配置](docs/zh_CN/project-setup.md)了解必需的输入动作、物理层和可选的演示依赖。

## 文档

- **入门：** [快速上手](docs/zh_CN/getting-started.md) · [操作](docs/zh_CN/controls.md) · [配置方案](docs/zh_CN/configurations.md) · [设置](docs/zh_CN/settings.md)
- **代码：** [架构](docs/zh_CN/architecture.md) · [在你的项目中使用](docs/zh_CN/integration.md) · [项目配置](docs/zh_CN/project-setup.md) · [迁移到 2.0.0](docs/zh_CN/migration-2.0.md)
- **系统：** [移动](docs/zh_CN/systems/locomotion.md) · [相机](docs/zh_CN/systems/camera.md) · [输入](docs/zh_CN/systems/input.md) · [角色](docs/zh_CN/systems/characters.md) · [音频](docs/zh_CN/systems/audio.md) · [UI](docs/zh_CN/systems/ui.md) · [世界与导航](docs/zh_CN/systems/world-and-navigation.md) · [关卡](docs/zh_CN/systems/levels.md)
- **维护：** [测试](docs/zh_CN/testing.md) · [已知问题](docs/zh_CN/known-issues.md) · [术语表](docs/zh_CN/glossary.md) · [路线图](docs/zh_CN/roadmap.md)

## 仓库结构

| 文件夹 | 内容 |
|---|---|
| `addons/iso_orbit/` | 独立可复用插件与显式 `adapter_*` 适配器包 |
| `gdscript/` | 组装各插件的演示应用：`boot.tscn`、`main.tscn`、`playable_hero.tscn`、设置、HUD、NPC、可交互道具与网络演示 |
| `shared/` | 供 GDScript 与未来 C# 示例共用的演示内容：关卡（`shared/world/levels/`）、道具（`shared/world/props/`）、角色、装备、着色器、纹理、音频与 UI 主题（见 [shared/README.zh_CN.md](shared/README.zh_CN.md)）。这里还有 `WorldLighting`、`ShaderIncludes` 自动加载和三个道具脚本；关卡中摆放了来自 `gdscript/npc/` 的演示角色和来自 `gdscript/things/` 的对象 |
| `l10n/` | 界面翻译（gettext `.po`） |
| `tests/` | 无头验证测试套件 |
| `docs/` | 多语言文档 |

## 测试

```bash
godot --headless --fixed-fps 60 --path . --script res://tests/run_checks.gd
```

将 `godot` 替换为你的 Godot 4.7.2 或 4.8 可执行文件路径（在 Windows 上请使用 `_console.exe` 版本以获取标准输出和退出码）。如需仅运行指定套件，请在 `--` 后传入名称过滤词，例如 `-- camera input`。任意一项失败即以退出码 `1` 退出。详见[测试](docs/zh_CN/testing.md)。

## 路线图

- 在 `csharp/` 中提供共享 `shared/world/levels/` 关卡的 C# 示例。
- 由 `GroundCharacter` 信号和查询在 `AnimationTree` 中驱动的骨骼绑定动画。

## 许可证

MIT — 详见 [LICENSE](LICENSE)。例外：`icon.svg` 是由 Andrea Calabró 设计的 Godot 标志，采用 CC BY 4.0 许可。

---

*本页对应 Iso & Orbit 2.0.1。*
