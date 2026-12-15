<!-- translation of docs/en/project-setup.md @ 83a1f5fee103 -->
# 项目配置

[← 文档目录](index.md)

> 本文是[英文原文](../en/project-setup.md)的翻译。两者不一致时，以英文版为准。

框架各组件对 `project.godot` 和你的场景提出的全部要求。将独立插件移入其他项目时，只需复制你所用插件对应的配置项。

若要迁移组装好的英雄，请先按[将演示中的英雄迁移到你的项目](integration.md#将演示中的英雄迁移到你的项目)操作。它需要移动、相机、冲刺和跳跃的 **Input Map**（输入映射）动作、匹配的导航设置以及对齐的物理层。演示的自动加载、UI 主题、翻译、显示设置和关卡系统均为可选项。

## 物理层

可在 **Project → Project Settings → General → Layer Names → 3D Physics**（项目 → 项目设置 → 常规 → 层名称 → 3D 物理）下配置可选的层名称（运行时碰撞仅取决于层号）：

| 层 | 名称 | 所在对象 | 读取方 |
|---|---|---|---|
| 1 | `world` | 地面、墙体、道具、山体以及关卡中的静止 NPC | 左键点击射线（`PointClickMoveInput.ground_mask`）、玩家与巡逻角色身体、`LedgeGuard`（其 `floor_mask = 0` 继承身体的遮罩）、`CameraArm.collision_mask`，以及导航网格烘焙 |
| 2 | `characters` | 玩家身体与巡逻角色（`collision_layer = 2`） | `PointOfInterest` 和 `LevelPortal` 区域（`collision_mask = 2`）；玩家与巡逻角色身体（使彼此相互阻挡，并通过身体遮罩间接供 `LedgeGuard` 使用）；被 `CameraArm` 忽略 |
| 3 | `camera` | 仅阻挡相机的碰撞体，例如 `shared/world/props/house/house.tscn` 中的 `RoofCameraBlocker` | 仅 `CameraArm.collision_mask` |
| 4 | `bounds` | 隐形关卡边界墙，例如孤岛的 `Edge` | 玩家与巡逻角色身体（`collision_mask` = 第 1、2、4 层）、`LedgeGuard`，以及显式启用时的导航网格烘焙（孤岛） |
| 5 | `interactables` | 可点击的 `Interactable` `Area3D` 体积（`collision_layer = 16`，`collision_mask = 0`） | 仅 `InteractablePointer.interactable_mask` |

`CameraArm.collision_mask` 默认包含第 1 层和第 3 层（`0b101`），因此第 2 层的角色永远不会顶撞相机。位于第 3 层的物体会挡住相机，但对左键点击、导航烘焙和角色完全不可见（适合阻挡相机进入屋顶内部，同时不让屋顶变为可行走表面）。第 4 层的作用相反：它阻挡角色，但左键点击和 `CameraArm` 会穿透它，因此点击隐形边界外的地面或水面时绝不会误点中边界墙。

第 1 导航层命名为 `ground`（**General → Layer Names → 3D Navigation**（常规 → 层名称 → 3D 导航）），`NavigationMover.navigation_layers` 默认使用该层。物理层与导航层相互独立：碰撞体的物理层决定射线检测和身体碰撞，而 `NavigationRegion3D` 的导航层决定 `NavigationMover` 可以在哪些区域寻路。在代码中，遮罩是位掩码：第 1、2、4 层等于 `1 | 2 | 8 = 11`，第 1、3 层等于 `1 | 4 = 5`。在 **Inspector**（检查器）中直接勾选对应编号的复选框即可。

## 输入动作

在 **Project → Project Settings → Input Map**（项目 → 项目设置 → 输入映射）中添加以下动作，字母键请使用物理键位事件：

| 动作 | 默认绑定 | 使用方 |
|---|---|---|
| `move_to_cursor` | 左键 | `PointClickMoveInput.move_action` |
| `camera_rotate` | 右键 | `OrbitCameraRig.rotate_action`、`PointClickMoveInput.camera_steer_action` |
| `camera_zoom_in` | 鼠标滚轮向上 | `OrbitCameraRig.zoom_in_action` |
| `camera_zoom_out` | 鼠标滚轮向下 | `OrbitCameraRig.zoom_out_action` |
| `move_forward`、`move_back`、`move_left`、`move_right` | W、S、A、D | `PointClickMoveInput`（按住右键时生效） |
| `sprint` | Shift | `CharacterActionInput.sprint_action` |
| `jump` | Space（空格） | `CharacterActionInput.jump_action` |
| `toggle_settings` | F10 | `UiRoot.settings_action` |
| `interact` | E | `ActionPrompt.action`：确认当前显示的操作提示（演示中的传送台或可交互对象） |
| `ui_cancel` | Esc（内置） | `UiRoot`：关闭最顶层窗口 |
| `watch_player` | Tab | 网络演示 `DemoNetClient`：在当前关卡的其他玩家间切换视角并切回 |
| `toggle_net_debug` | F3 | 网络演示 `DemoNetDebugPanel`：显示和隐藏网络调试面板 |
| `camera_pan` | 中键 | `OrbitCameraRig.pan_action` |
| `camera_pan_modifier` | C（物理按键） | `OrbitCameraRig.pan_modifier_action` |
| `camera_pan_drag` | 左键 | `OrbitCameraRig.pan_drag_action` |

演示项目为三个平移动作都设置了绑定，方便玩家切换操作方式。启用 `pan_enabled` 后，只有在 `pan_require_button` 开启时，使用 C 键平移才需要 `camera_pan_drag`。

独立可操控英雄需要前七行（共 10 个动作）。`toggle_settings`、`interact` 和 `ui_cancel` 属于可选的演示 UI 与交互框架，`watch_player` 和 `toggle_net_debug` 属于网络演示。你也可以从本仓库的 `project.godot` 中复制 `[input]` 节内所需的条目到自己的项目中——切勿直接覆盖整个项目文件。

字母键按物理键位绑定，使 WASD 在不同键盘布局下保持相同的物理键群位置。每个组件都将动作名暴露为导出属性，因此你也可以改为绑定自己的动作名称。如果配置的动作在 **Input Map**（输入映射）中缺失，对应组件（以及 `UiRoot` 和 `ActionPrompt`）会在启动时记录一条错误，此后跳过读取该动作：该绑定不会生效且不会刷屏报错，其余已存在的移动按键仍照常工作。

HUD、设置窗口和加载提示都会从这些动作动态生成按键标签。如果在运行时修改了 `InputMap`，请调用 `get_tree().call_group(ActionTexts.GROUP, &"refresh")` 刷新这些标签。演示项目不包含游戏内改键菜单（见[文本中的按键名称](systems/ui.md#文本中的按键名称)）。

## 分组

| 分组 | 含义 |
|---|---|
| `player` | 玩家角色身体。`PointOfInterest`（`player_group`）、`LevelPortal`（`traveller_group`）和 `Interactable`（`user_group`）均按此过滤。在 `gdscript/player/playable_hero.tscn` 中分配给 `Character` |
| `camera_ignore` | 被 `CameraArm` 忽略的物体（`CameraArm.ignored_groups`）。递归作用于所有后代节点，因此只需设置在道具根节点或关卡文件夹节点上（演示中未使用） |
| `points_of_interest` | 由每个 `PointOfInterest` 自动加入；`DiscoveryToast` 和演示框架据此发现地点 |
| `level_portals`、`spawn_points` | 由每个 `LevelPortal` 和 `SpawnPoint` 自动加入；`LevelHost` 据此发现关卡传送门与出生点 |
| `interactables` | 由每个 `Interactable` 自动加入；`InteractablePointer`、`InteractableDebugView` 和演示框架据此发现当前关卡中活跃的可交互对象 |

## 自动加载

在 **Project → Project Settings → Globals → Autoload**（项目 → 项目设置 → 全局 → 自动加载）下配置：

- `Settings` → `res://gdscript/settings/game_settings.gd`：供演示设置窗口及其控件（`gdscript/ui/settings/`）、`DemoUiRoot`（`gdscript/ui/demo_ui_root.gd`，用于可选开启的更新检查）以及设置和画面应用器（`gdscript/demo/settings_applier.gd`、`image_settings_applier.gd`）使用。插件的 `UiRoot`、更新检查器、其他可复用插件和独立可操控英雄都不依赖它（见[设置](settings.md)）。
- `ShaderIncludes` → `res://shared/world/shaders/shader_includes.gd`（无全局 `class_name`）：在启动时保持世界着色器包含文件已加载，避免后台加载关卡时触发 Godot 4.7 的多线程 include 加载器泄漏（见[已知问题](known-issues.md#项目文件)）。代码中没有任何地方引用它；带有后台关卡加载的自定义项目也可以用相同方式预加载自身的 `.gdshaderinc` 文件。

## 其他项目设置

在 **Project → Project Settings → General**（项目 → 项目设置 → 常规）下配置（打开对话框右上角的 **Advanced Settings**（高级设置）开关才能看到 `physics/common/physics_interpolation`）：

| 设置 | 值 | 说明 |
|---|---|---|
| `application/run/main_scene` | `res://gdscript/boot.tscn` | 演示启动入口：通过本地会话启动单人游戏，若缺少网络模块则回退到 `res://gdscript/main.tscn` |
| `physics/3d/physics_engine` | `Jolt Physics` | Godot 内置。在 Godot 4.7.2 和 4.8 上使用 Jolt 时，包括 `CameraArm` 在内的所有测试均已通过。 |
| `physics/common/physics_interpolation` | `true`（**Advanced Settings**（高级设置）） | 在物理刻（physics tick）之间按显示帧率平滑物理体；运行时可在**设置（F10）→ 显示**中开关 |
| `navigation/3d/default_cell_height` | `0.025` | 必须与各 `NavigationMesh` 的 **Cells → Cell Height** 匹配以支持台阶；见[世界与导航](systems/world-and-navigation.md) |
| `display/window/stretch/mode` | `canvas_items` | 界面缩放通过 `content_scale_factor` 缩放 2D 内容而不缩放 3D 视口 |
| `display/window/stretch/aspect` | `expand` | 支持任意窗口宽高比 |
| `gui/theme/custom` | `res://shared/ui/ui_theme.tres` | 演示窗口与 HUD 控件使用的主题 |
| `internationalization/locale/translations` | `res://l10n/ui/*.po` | 界面翻译；见[UI](systems/ui.md) |
| `rendering/rendering_device/driver.windows` | `d3d12` | Windows 平台的 Direct3D 12 后端 |
| `rendering/lights_and_shadows/directional_shadow/soft_shadow_filter_quality` | `5`（`Ultra`） | 柔和阴影；`shared/world/levels/world/world.tscn` 中的太阳光还设置了 `shadow_blur = 1.25` 与 70 米距离 |
| `rendering/anti_aliasing/quality/msaa_3d` | `2`（`4×`） | 多重采样抗锯齿 |

物理模拟以默认的每秒 60 个物理刻运行（`physics/common/physics_ticks_per_second`）。

## 保存的数据

演示设置保存在项目用户数据文件夹中的 `user://settings.cfg`（可在编辑器中通过 **Project → Open User Data Folder**（项目 → 打开 “用户数据” 文件夹）打开该目录）。删除该文件或在**设置（F10）**中点击**全部重置**即可恢复默认设置。

---

*本页对应 Iso & Orbit 2.0.0。*
