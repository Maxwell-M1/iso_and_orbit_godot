<!-- translation of docs/en/integration.md @ f84c5c1ef50c -->
# 在你的项目中使用

[← 文档目录](index.md)

> 本文是[英文原文](../en/integration.md)的翻译。两者不一致时，以英文版为准。

如果你想在另一个项目中直接使用演示项目的移动与相机系统，请从组装好的可操控英雄入手。如果你已有自己的角色控制器，或只需要相机，可以单独取用对应的插件。所有包都是纯 GDScript 类（`class_name`）：无需启用任何编辑器插件，也不要求 `Settings` 自动加载。

| 目标 | 从这里开始 |
|---|---|
| 带输入与相机的完整英雄 | [将演示中的英雄迁移到你的项目](#将演示中的英雄迁移到你的项目)，再[选择配置方案](configurations.md) |
| 为现有角色接入环绕相机 | [仅使用相机](#仅使用相机) |
| 搭配自有角色模型使用本项目的移动系统 | [使用现成身体实现点击移动](#使用现成身体实现点击移动)，再[在可操控英雄上使用自己的模型](systems/characters.md#在可操控英雄上使用自己的模型) |
| 为自定义控制器或 AI 接入导航移动 | [使用自己的身体](#使用自己的身体)与[控制移动控制器](#控制移动控制器) |

下文文件路径均相对于项目根目录（`project.godot` 所在目录）；Godot 内的 `res://` 指向同一根目录。首次跑通集成时请保留随附的文件夹路径。

## 插件列表

| 插件 | 包含的类 | 前置要求 |
|---|---|---|
| `orbit_camera` | `OrbitCameraRig`、`CameraArm` | **Input Map**（输入映射）动作 `camera_rotate`、`camera_zoom_in`、`camera_zoom_out`；`CameraArm` 所需的物理层 |
| `click_to_move` | `LocomotionSettings`、`GroundMotion`、`NavigationMover`、`MoverState`、`PointClickMoveInput`、`ClickMarker`、`NavigationPathView`、`PatrolController` | 关卡中已烘焙的 `NavigationRegion3D`（若缺失，移动控制器会回退为直线移动）。若需玩家输入：任意 `Camera3D` 以及动作 `move_to_cursor`、`camera_rotate`、`move_forward`、`move_back`、`move_left`、`move_right` |
| `ground_character` | `GroundCharacter`、`CharacterDrive`、`GroundSurface`、`CharacterState`、`CharacterDriveState`、`CharacterTickComponent`、`CharacterComponentState`、`FallSettings`、`LedgeGuard`、`Stamina`、`StaminaState`、`CharacterActionInput`、`CharacterSounds`、`HandSway`、`CharacterHover`、`DampedSpring`、`CharacterAppearance`、`CharacterMonitor`、`StaminaBar` | 一个 `CharacterDrive`（下方适配器中的 `NavigationMoverDrive`，或自定义移动驱动源）。按键需要 `sprint` 和 `jump` 动作。音频需要自有文件或 `shared/audio/character/`。`HandSway` 和 `CharacterAppearance` 需要面朝 −Z 且带手部挂点的模型 |
| `occluded_silhouette` | `OccludedSilhouette`（含着色器与材质） | 无——适用于任意 3D 模型 |
| `points_of_interest` | `PointOfInterest`、`DiscoveryToast` | 玩家身体位于 `player` 分组，且处于触发区域检测的物理层上 |
| `interactables` | `Interactable`、`InteractablePointer`、`InteractableDebugView` | 供可点击 `Interactable` 体积使用的专用物理层（默认为第 5 层）以及一个活动 `Camera3D` |
| `cursors` | `CursorStyle`、`CursorBinding`、`CursorController` | 仅需引擎本身。在 `CursorController` 中将 `CursorStyle` 资源绑定到 `Input.CursorShape` 槽位 |
| `ui_screens` | `UiRoot`、`UiScreen`、`FpsCounter`、`InputNames`、`ActionTexts` | 内置 `ui_cancel`；若要按键打开窗口，还需 `toggle_settings`。按键格式化直接读取 **Input Map**（输入映射） |
| `debug_panels` | `DebugPanel`、`DebugPanelLayout` 及其部件、`DebugPanelStyle`、`DebugPanelDock` | 仅需引擎本身。每个面板需要一个数据源：节点、引擎或 `set_data()`；编辑器插件仅用于在编辑器中预览 |
| `levels` | `LevelHost`、`LevelSet`、`LevelPortal`、`SpawnPoint`、`LoadingScreen` | 仅需引擎本身。旅行者身体位于 `player` 分组，且处于传送门检测的物理层上 |
| `network` | `NetSession`、`PlayerSlot`、`NetSessionSettings`、`NetReturnFile`、`NetTransport`、`ENetTransport`、`LoopbackNetwork`、`NetWorld`、`NetSpace`、`NetKinds`、`NetSchemaRegistry`、`NetSchema`、`NetProperty`、`NetStateCodec`、`NetInputSource`、`NetPredictor`、`NetOperation`、`NetEvent`、`NetConnectionOverlay` | 仅需引擎本身。`NetSession` 必须位于场景树中（在物理刻（physics tick）内运行）；服务器与客户端必须共享相同的物理刻率、类型目录、模式与命令。客户端加载并描述（`describe_space()`）世界所宣告的关卡 |
| `adapter_click_to_move_to_ground_character` | `NavigationMoverDrive`、`NavigationMoverDriveState` | `click_to_move` + `ground_character`：将 `NavigationMover` 连接到 `GroundCharacter` |
| `adapter_click_to_move_to_interactables` | `ClickToInteract` | `click_to_move` + `interactables`：引导角色沿导航走到被点击的可交互对象并在到达时激活 |
| `adapter_ground_character_to_network` | `GroundCharacterNetCodec`、`GroundCharacterNetInput` | `ground_character` + `network`：将 `GroundCharacter` 状态复制到网络副本（network replica），并传输／预测玩家输入 |
| `adapter_levels_to_network` | `NetLevels`、`NetLevelLoad` | `levels` + `network`：将服务器 `LevelSet` 关卡暴露为世界空间，并同步客户端 `LevelHost` 切换（游戏传送规则保留在游戏代码中，例如 `gdscript/network/demo_travel_policy.gd`） |

每个插件文件夹都包含各自的 `README.md`、`module.json` 和 `LICENSE`。独立插件彼此互不依赖——只有 `adapter_<one>_to_<other>` 包会依赖其名称中的两个插件。请整目录复制每个插件：内部类按类型相互引用，未使用的文件没有任何运行开销。请保持目录位于 `res://addons/iso_orbit/<addon>/` 下，因为随附场景与材质按路径引用同级资产；如果日后想挪动插件位置，请在 **FileSystem**（文件系统）面板中移动，让 Godot 自动重写内部路径。

HUD 控件（`StaminaBar`、`DiscoveryToast`、`FpsCounter`）会查找 `shared/ui/ui_theme.tres` 中对应的 `theme_type_variation` 条目；缺少该主题时会回退为 Godot 默认主题。

演示专属文件位于 `addons/` 之外，负责将演示项目组装在一起：`gdscript/settings/game_settings.gd`、`gdscript/ui/settings/`（见[设置](#设置)）、`gdscript/ui/ui_root.tscn`、`gdscript/player/playable_hero.tscn`（见[可操控英雄](#可操控英雄)）、`gdscript/ui/action_prompt.tscn`、`gdscript/main.gd` 和 `gdscript/demo/settings_applier.gd`。

示例交互物体包括拉杆和火盆（脚本位于 `gdscript/things/`，预制体位于 `shared/world/levels/world/brazier/`）、巡逻 NPC（`gdscript/npc/`）以及小船（`gdscript/things/boat.tscn`）。每个交互物体都挂载可复用的 `Interactable`（`addons/iso_orbit/interactables/`），负责校验资格并在确认后发出 `interacted(actor)`；游戏框架从附近选择优先级最高、距离最近的传送门或 `Interactable`（带有滞回与朝向打破平局机制），将其传给 `ActionPrompt.show_for(source, text, arguments)`，后者在语言切换时自动重新翻译，并在按 E 或左键点击时发出 `confirmed(source)`。可复制这些脚本作为参考——没有任何插件依赖它们。

## 仅使用相机

适用于任意 `Node3D` 目标，只需复制 `addons/iso_orbit/orbit_camera/`。

1. 将一个挂载 `orbit_camera_rig.gd` 的 `Node3D` 添加为目标的兄弟节点（不要作为其子节点）。
2. 在其下添加一个挂载 `camera_arm.gd` 的子 `Node3D`，再在相机臂下添加一个 `Camera3D` 子节点。
3. 在 **Inspector**（检查器）中，将支架的 `target` 指向移动的身体节点，`arm` 指向相机臂节点。在相机上启用 **Inspector → Camera3D → Current**（检查器 → Camera3D → Current）。可按需将相机臂的 `fade_target` 指向近距离需要淡化的模型根节点（或留空）。
4. 按[项目配置](project-setup.md)添加相机 **Input Map**（输入映射）动作与物理层。

请保持支架、相机臂、相机及其所有祖先节点的 **Transform → Scale** 为 `(1, 1, 1)`，并保持 `Camera3D` 的局部变换为单位变换（运行时由 `CameraArm` 驱动）。请通过支架属性而非节点缩放来调整取景。

如果不需要障碍物碰撞，可以省略 `CameraArm`，直接将 `Camera3D` 放在 `OrbitCameraRig` 下。由于相机支架在 `_process()` 中读取 `target.get_global_transform_interpolated()`，只要目标在物理刻中移动，就请开启 **Project → Project Settings → General → Physics → Common → Physics Interpolation**（项目 → 项目设置 → 常规 → 物理 → 通用 → 物理插值，位于 **Advanced Settings**（高级设置）下）。详见[相机](systems/camera.md)。

## 使用现成身体实现点击移动

复制 `addons/iso_orbit/click_to_move/`、`addons/iso_orbit/ground_character/` 和 `addons/iso_orbit/adapter_click_to_move_to_ground_character/`。

1. 为你的关卡烘焙 `NavigationMesh`：在 **Scene**（场景）面板中选中 `NavigationRegion3D`，点击 3D 视口工具栏中的 **Bake NavigationMesh**（烘焙 NavigationMesh），确保代理半径与最大攀爬高度与角色匹配（见[物理层与导航](systems/world-and-navigation.md#物理层与导航)）。
2. 创建一个挂载 `ground_character.gd` 的 `CharacterBody3D`，添加 `CollisionShape3D`、承载面朝 −Z 模型的 `Visual` 节点，以及以下子节点：`NavigationMover`（挂载 `navigation_mover.gd` 的 `Node`）、`Drive`（挂载 `navigation_mover_drive.gd` 的 `Node`，将其 `mover` 属性设为 `NavigationMover`），以及可选的 `LedgeGuard` 和 `Stamina`。在 **Inspector**（检查器）中为 `GroundCharacter` 指定 `drive`、`visual`、`ledge_guard` 和 `stamina`。
3. 为 `NavigationMover.settings` 指定一个 `LocomotionSettings` 资源，或留空以使用脚本默认值。
4. 在场景中任意位置添加一个挂载 `point_click_move_input.gd` 的 `Node`，并指定其 `mover` 和 `camera` 属性。
5. 如需冲刺与跳跃，可再添加一个挂载 `character_action_input.gd` 的 `Node` 并指定其 `character` 属性。

`gdscript/player/player.tscn` 提供的正是这套完整装配，并额外包含 `CharacterSounds`、`HandSway`、`CharacterHover`（默认关闭，搭配 `player_floating_fall.tres`）、`CharacterAppearance` 和 `OccludedSilhouette`。可直接实例化它并删去不需要的部件。配置失误会在启动时输出警告，缺少 `drive` 或 `Drive.mover` 会在 **Scene**（场景）面板中实时显示配置警告。

## 可操控英雄

`gdscript/player/playable_hero.tscn` 打包了完整的玩家控制英雄：`Character`（`player.tscn`，属于 `player` 分组）、`PointClickMoveInput`、`CharacterActionInput`、`OrbitCameraRig` + `CameraArm` + `Camera3D`、`ClickMarker` 以及 `NavigationPathView`，且已预先配好场景与脚本连接。请将其在主场景中实例化一次，作为关卡的兄弟节点（切勿放在关卡内部）。它的脚本（`playable_hero.gd`）仅使用插件中的类：

- `place_at(marker, turn_camera = true)` 和 `teleport(place, facing = Vector3.ZERO, turn_camera = true)` 会取消正在进行的鼠标输入、无顿挫地迁移角色位置（`GroundCharacter.teleport()`）、按需对齐相机偏航角，并立即让相机到位。传入 `turn_camera = false` 可保留当前相机偏航角（与演示启动时一致）。
- 将 `controls_enabled = false` 会取消正在进行的鼠标输入，并禁用移动、冲刺和跳跃输入，同时仍允许相机环绕旋转并让已有的点击移动路径跑完（调用 `hero.mover.stop()` 可制动减速，调用 `hero.mover.halt()` 可立即停住）。这与场景树暂停相互独立。
- 带类型的节点引用：`character`、`mover`、`input`、`actions`、`camera_rig`、`camera_arm`、`camera`、`click_marker`、`path_view`，以及 `sounds`、`appearance`、`hover` 和 `silhouette`。

如需使用自己的模型，可复制 `playable_hero.tscn` 并替换 `Character`，或手动组装这些节点。相机跟随唯一必需的信号连接是 `PointClickMoveInput.run_requested` → `OrbitCameraRig.end_follow_wait`（以便新的移动命令结束手动环绕后的等待）。其余连接用于显示、贴合坡度并隐藏 `ClickMarker`（源自实例化 `Character` 场景内部的连接写在 `playable_hero.gd` 中，避免保存英雄场景时丢失连接；见[场景中建立的连接](architecture.md#场景中建立的连接)）。不要把 `hold_pending_changed` 连接到 `set_follow_paused()`（那是 1.3.0 之前版本的做法）。请保持 `CameraRig.sharp_turn_speed` 为 `LocomotionSettings.turn_speed` 的一半或更低（当它不低于 `turn_speed` 时，`PlayableHero` 会在启动时发出警告）。

## 将演示中的英雄迁移到你的项目

请使用 Godot 4.7.2 或 4.8、Jolt Physics 和 Forward+ 渲染器以匹配经过验证的演示环境。先在最小测试关卡中验证迁移后的英雄，再替换为自己的模型、关卡和设置。

1. **按原始路径复制必需文件夹。** 将以下文件夹原样复制到你的项目根目录（与 `project.godot` 同级），不要重命名：
   - `addons/iso_orbit/click_to_move/`、`addons/iso_orbit/ground_character/`、`addons/iso_orbit/adapter_click_to_move_to_ground_character/`、`addons/iso_orbit/orbit_camera/` 和 `addons/iso_orbit/occluded_silhouette/`；
   - `gdscript/player/`：可操控英雄场景、角色场景、英雄脚本以及角色设置资源；
   - `shared/characters/`：10 个英雄模型、法杖与法书以及全部角色材质（`materials/` 与 `materials/looks/`，完全自包含，无外部材质依赖）；
   - `shared/audio/character/`：脚步、跳跃、落地与冲刺音效。

   请一并带上同级的 `.uid` 和 `.import` 文件，让场景同时通过 UID 和路径解析脚本、材质与音频。不要复制 `.godot/`：编辑器会自动重新生成缓存。如果日后希望调整目录结构，请先按原路径复制、打开项目，再在 **FileSystem**（文件系统）面板中移动，让 Godot 更新内部引用。

2. **配置 Project Settings（项目设置）。** 打开 **Project → Project Settings**（项目 → 项目设置）并配置以下条目（完整动作绑定与物理层参考见[项目配置](project-setup.md)）：
   - **Input Map**（输入映射）选项卡：添加 `move_to_cursor`、`camera_rotate`、`camera_pan`、`camera_pan_modifier`、`camera_pan_drag`、`camera_zoom_in`、`camera_zoom_out`、`move_forward`、`move_back`、`move_left`、`move_right`、`sprint` 和 `jump`（WASD 请使用物理键位事件）。缺失的动作会在启动时记录一条错误，并使对应绑定不生效。
   - **General → Navigation → 3D → Default Cell Height**（常规 → 导航 → 3D → 默认单元格高度，`navigation/3d/default_cell_height`）：设为 `0.025`，以匹配第 4 步中的导航网格单元格高度。导航地图与分配给它的每个 `NavigationMesh` 必须使用相同的单元格大小和单元格高度。
   - **General → Physics → Common → Physics Interpolation**（常规 → 物理 → 通用 → 物理插值，`physics/common/physics_interpolation`）：打开对话框右上角的 **Advanced Settings**（高级设置），然后启用此项，让相机顺滑跟踪角色的插值位置。
   - **General → Physics → 3D → Physics Engine**（常规 → 物理 → 3D → 物理引擎，`physics/3d/physics_engine`）：选择 `Jolt Physics`（经过验证的物理后端；修改此项会重启编辑器）。
   - **物理层**（可选在 **General → Layer Names → 3D Physics**（常规 → 层名称 → 3D 物理）中命名）：真正起作用的是层号而非名称。`Character` 位于第 2 层并与第 1、2、4 层碰撞；左键点击射线读取第 1 层；`CameraArm` 与第 1、3 层碰撞。请将关卡地面与墙体放在第 1 层，或在你的 `playable_hero.tscn` 副本中调整这些遮罩。

3. **在 `NavigationRegion3D` 下搭建测试关卡。** 新建一个 3D 场景（`Node3D` 根节点命名为 `Game`），添加一个 `NavigationRegion3D` 子节点，并在 `NavigationRegion3D` 下放入以下子节点：
   - `Ground`：碰撞层设为第 1 层（**Inspector → CollisionObject3D → Collision → Layer**）的 `StaticBody3D`，搭配 20 × 1 × 20 米 `BoxShape3D` 的 `CollisionShape3D` 与同等尺寸 `BoxMesh` 的 `MeshInstance3D`，位置设为 `(0, -0.5, 0)`，使可行走顶面位于 Y = 0。
   - `Obstacle`：位于第 1 碰撞层的 `StaticBody3D`，搭配同等尺寸 2 × 2 × 2 米的 `BoxShape3D` 与 `BoxMesh`，位置设为 `(0, 1, -4)`，挡住从 `(0, 0, 4)` 到 `(0, 0, -8)` 的直线路径。
   - 可选测试台阶：位于第 1 层的 `StaticBody3D`，搭配 3 × 0.2 × 3 米方块，位置设为 `(5, 0.1, 0)`。

   为 `Game` 添加一盏 `DirectionalLight3D`。单独的 `MeshInstance3D` 没有物理碰撞。

4. **创建并烘焙导航网格。** 在 **Scene**（场景）面板选中 `NavigationRegion3D`。在 **Inspector → NavigationRegion3D → Navigation Mesh** 中选择 **New NavigationMesh**（新建 NavigationMesh），点击展开新资源并设置以下属性：

   | 检查器分组 → 属性 | 测试关卡值 | 原因 |
   |---|---|---|
   | **Geometry → Parsed Geometry Type** | `Static Colliders` | 烘焙与阻挡身体一致的碰撞几何体 |
   | **Geometry → Collision Mask** | 第 1 层 | 包含地面与障碍物，排除第 2 层的英雄 |
   | **Agents → Radius** | `0.5 m` | 在英雄 0.35 米胶囊体半径外留出余量 |
   | **Agents → Height** | `1.8 m` | 至少等于胶囊体全高；请对照你的最低天花板核验 |
   | **Agents → Max Climb** | `0.3 m` | 匹配 `GroundCharacter.max_step_height` |
   | **Agents → Max Slope** | `40°` | 低于身体的 45° `floor_max_angle` 上限 |
   | **Cells → Cell Height** / **Cell Size** | `0.025 m` / `0.25 m` | 匹配 `default_cell_height`，获得精细的台阶分辨率 |
   | **Filters → Walkable Low Height Spans** | **开启**（`true`） | 排除净空低于 **Agents → Height** 的地面区域 |

   确认 `Ground` 和 `Obstacle` 是 `NavigationRegion3D` 的子节点，然后点击 3D 视口工具栏（选中 `NavigationRegion3D` 时出现在 3D 编辑器顶部）中的 **Bake NavigationMesh**（烘焙 NavigationMesh）并保存场景。演示项目中预烘焙的关卡使用 1.75 米代理高度且关闭了 **Walkable Low Height Spans**；对于带天花板的新关卡，请使用完整的 1.8 米高度并保持该过滤器开启。导航网格只负责规划路径，不能替代物理碰撞：没有有效路径时，`NavigationMover` 会回退为直线移动而无法绕墙（见[物理层与导航](systems/world-and-navigation.md#物理层与导航)）。

5. **实例化英雄并添加出生点标记。** 在 **Scene**（场景）面板中将 `gdscript/player/playable_hero.tscn` 实例化为 `NavigationRegion3D` 的兄弟节点，命名为 `Hero`。添加一个位于 `(0, 0, 4)`、名为 `Spawn` 的 `Marker3D`。保持 `Hero` 的 **Transform → Scale** 为 `(1, 1, 1)`，并确认 `Hero/CameraRig/CameraArm/Camera3D` 已开启 **Inspector → Camera3D → Current**。你的最小场景树应如下所示：

   ```text
   Game (Node3D)
   ├── NavigationRegion3D
   │   ├── Ground (StaticBody3D，带 CollisionShape3D 与 MeshInstance3D)
   │   └── Obstacle (StaticBody3D，带 CollisionShape3D 与 MeshInstance3D)
   ├── Hero (playable_hero.tscn 的实例)
   ├── Spawn (Marker3D)
   └── DirectionalLight3D
   ```

   将以下脚本附加到 `Game` 并运行场景：

   ```gdscript
   extends Node3D

   @onready var hero: PlayableHero = $Hero


   func _ready() -> void:
       hero.place_at($Spawn, false)
   ```

   传入 `false` 会保留相机初始的 45° 偏航角；省略该参数（或传入 `true`）则将相机对齐至 `Spawn` 的 −Z 方向后方。移动或传送角色时请始终调用 `PlayableHero.place_at()` 或 `PlayableHero.teleport()`。`Hero` 根节点是一个静止容器，不会随身体移动；读取玩家的世界坐标应访问 `hero.character.global_position`。

6. **在自定义之前验证每一项操作。** 在障碍物后方 `(0, 0, -8)` 附近左键点击地面：英雄应绕过障碍物并停在点击的位置（必要时向下滚动鼠标滚轮拉远视角）。按住左键：英雄应直接朝光标引导，松开后平稳制动。测试右键环绕、鼠标滚轮缩放、右键 + WASD、Shift 和 Space（空格）。在随附的 `LocomotionSettings` 下，基础速度为 5.5 米/秒、冲刺速度为 8.25 米/秒、跳跃高度为 1 米，且无需跳跃即可迈上可选的 0.2 米台阶。检查 **Debugger**（调试器）和 **Output**（输出）面板，确认没有缺失动作、缺失资源或配置警告。

脱离演示设置系统时，复制的英雄场景采用其自身编辑的默认值：两种右键按键模式均为 `TURN`、相机跟随与倾角／高度对齐关闭、悬浮关闭、冲刺音效关闭，外观为 8 号（死灵法师）。精确节点路径、默认层和现成控制预设见[配置方案](configurations.md)。

### 迁移故障排查

| 现象 | 首先检查 |
|---|---|
| 缺少全局类或资源 | 确认五个插件文件夹和资产文件夹均已复制到原路径，并等待 Godot 完成导入 |
| 英雄穿地掉落 | 确认地面 `StaticBody3D` 拥有位于第 1 物理层的 `CollisionShape3D`；单独的 `MeshInstance3D` 只是视觉对象 |
| 左键点击无反应 | 检查 **Input Map**（输入映射）中的 `move_to_cursor`、**Camera3D → Current**、`PlayerInput.camera` 和 `PointClickMoveInput.ground_mask`；检查是否有可见 `Control` 拦截了鼠标输入 |
| 英雄撞墙而不绕行 | 确认碰撞体是 `NavigationRegion3D` 的子节点，核对区域与 `NavigationMover` 的导航层，并在 3D 视口中检查烘焙好的网格 |
| 路径跨过英雄上不去的台阶 | 让 **Agents → Max Climb** 匹配 `GroundCharacter.max_step_height`，采用精细的 **Cells → Cell Height**，重新烘焙，并测试真实碰撞几何体 |
| 场景修改在启动时消失 | 复制过来的 `SettingsApplier` 可能从 `user://settings.cfg` 覆盖了属性：禁用 `use_saved_settings` 或移除独立英雄并不需要的 `SettingsApplier` |
| 修改移动参数后相机意外转动 | 核对 `LocomotionSettings.turn_speed` 与 `OrbitCameraRig.sharp_turn_speed`（保持 `sharp_turn_speed` 不超过 `turn_speed` 的一半）；见[调参而不破坏整体配置](configurations.md#调参而不破坏整体配置) |

注意事项：

- 这些插件和 `playable_hero.gd` 会注册全局 `class_name` 类型（`GroundCharacter`、`NavigationMover`、`OrbitCameraRig`、`PlayableHero` 及[插件列表](#插件列表)中所列的类）。如果你的项目已定义了同名类，请重命名其中之一。
- 调整 `LocomotionSettings.turn_speed` 时，请保持 `CameraRig.sharp_turn_speed` 为 `turn_speed` 的一半或更低，否则朝相机掉头可能被误判为侧向转弯。若 `sharp_turn_speed` 未严格小于 `turn_speed`，`PlayableHero` 会在启动时记录警告。
- `Settings` 自动加载与设置窗口均非必需。HUD（`StaminaBar`、`DiscoveryToast`）也不属于 `playable_hero.tscn`：演示项目是在 `gdscript/main.tscn` 中添加它们的（见[插件列表](#插件列表)中的主题说明）。
- 所有角色模型与音频文件与代码一样，均采用本项目的 MIT 许可证。

## 关卡

复制 `addons/iso_orbit/levels/`。在主场景中放置一个 `LevelHost`，将起始关卡作为其子节点（若容器下有多个 3D 子节点，请设置 `initial_level`），将可操控英雄作为其兄弟节点，并放入 `loading_screen.tscn`。在主脚本中连接 `LevelHost` 的信号：在 `level_change_started` 时禁用控制，在 `level_loaded(level, spawn)` 时将英雄放置到 `spawn`，在 `level_change_finished` 和 `level_change_failed` 时恢复控制（失败时会留在原关卡且不会触发 `level_change_finished`），并在 `portal_entered` / `portal_exited` 时显示／隐藏操作提示（`gdscript/main.gd` 实现了这一模式）。每个关卡都需要一个 `spawn_name = &"default"` 的 `SpawnPoint`；传送门是指向目标关卡场景路径的 `LevelPortal` 区域。

如果你使用自己的关卡加载器，只需取用 `PlayableHero`，并在关卡加载完成后调用 `place_at()`（若使用自定义英雄，则调用 `GroundCharacter.teleport()`）。详见[关卡](systems/levels.md)。

## 使用自己的身体

若要保留自己的角色控制器，只需复制 `addons/iso_orbit/click_to_move/`。接入契约非常简洁：

- 将 `NavigationMover` 作为身体（`Node3D` 或 `CharacterBody3D`）的直接子节点；它会自动读取身体位置和 3D 世界导航地图。
- 每个物理刻在 `move_and_slide()` 之前调用一次 `mover.compute_velocity(delta)`，应用其 X 和 Z 分量；`NavigationMover` 本身绝不移动身体。
- 竖直方向速度（重力、跳跃、击退）继续由你自己的身体脚本负责。

```gdscript
extends CharacterBody3D

@onready var mover: NavigationMover = $NavigationMover


func _physics_process(delta: float) -> void:
	var planar := mover.compute_velocity(delta)
	velocity.x = planar.x
	velocity.z = planar.z
	if not is_on_floor():
		velocity += get_gravity() * delta
	move_and_slide()
```

添加你自己的 `CollisionShape3D`、地面、相机，以及沿 −Z 朝向的 `Visual` 子节点（在世界空间将 −Z 指向 `mover.get_facing()` 即可面朝移动方向；若不想自己编写旋转父节点处理和平滑视觉转向，可以直接使用 `GroundCharacter`）。

`LedgeGuard` 为可选项（位于 `addons/iso_orbit/ground_character/`）：将其加为身体的子节点，并在 `move_and_slide()` 之前调用 `velocity = ledge_guard.constrain(velocity, delta)`。如需冲刺，只需设置 `mover.sprinting = true` 即可按 `LocomotionSettings.sprint_speed_multiplier` 提高速度上限。跳跃、体力、台阶、状态信号和视觉平滑全部由你自行掌控。

## 控制移动控制器

玩家输入、AI、过场动画或网络层都可以通过同一组方法驱动 `NavigationMover`：

| 调用 | 效果 |
|---|---|
| `move_to(point)` | 沿导航路径前往全局坐标点（不可达点可能会停在最近可达位置；空路径会回退为直线移动）。若新目标与当前目的地距离在 `retarget_tolerance`（0.1 米）以内，则跳过重建路径 |
| `steer(direction, facing = Vector3.ZERO)` | 不经寻路直接沿水平方向移动，直至收到下一条命令；传入 `facing` 可在移动时面向指定方向（侧移／后退） |
| `stop()` | 平稳制动至停下 |
| `halt()` | 立即清零水平速度（例如受到眩晕时） |
| `face(direction)` | 立即旋转静止角色的行进方向与朝向（例如出生时） |

如需在无速度尖峰的情况下整体迁移角色位置，请调用 `GroundCharacter.teleport(position, facing)`：它会立即重置其移动驱动源（`CharacterDrive.reset()`，对 `NavigationMoverDrive` 而言即 `NavigationMover.reset()`）、旋转身体与模型并重置插值。每条移动命令都会发出 `NavigationMover.command_given(command, first, second)`，并可通过 `apply_command()` 重放（见[从外部驱动与重放](systems/locomotion.md#从外部驱动与重放)）。

信号：`destination_changed(point)`、`path_changed`、`arrived`、`destination_cancelled`（因 `steer()` 或 `stop()` 放弃路径时触发）、`command_given(command, first, second)`。查询：`is_moving()`、`is_steering()`、`has_destination()`、`get_destination()`、`get_distance_left()`、`get_speed()`、`get_heading()`、`get_facing()`、`get_remaining_path()`。详见[移动](systems/locomotion.md)。

## NPC

实例化 `gdscript/player/player.tscn`（或你自带 `NavigationMover` 与 `NavigationMoverDrive` 的身体场景），删去仅限玩家使用的 `Silhouette` 和 `Appearance` 节点，且不要添加任何输入节点：从 AI 调用 `NavigationMover.move_to()`（或挂载 `PatrolController`）并连接 `arrived`。将任意演示角色模型放在 `Visual/Hover` 下命名为 `Model`。在编辑器中旋转 NPC 可设定其初始朝向；运行时请使用 `GroundCharacter.teleport()` 或 `NavigationMover.face()`。注意：演示中静止的地标 NPC 是 `StaticBody3D` 道具而非移动角色（见[地点与 NPC](systems/world-and-navigation.md#地点与-npc)）。

## 设置

框架组件从不读取 `Settings`——每个组件只读取自身的导出属性。要在你自己的菜单中暴露选项，只需在设置变更时写入节点属性即可（`gdscript/demo/settings_applier.gd` 展示了用单个 `match` 将键映射到节点属性的做法）。如果你也想复用演示的设置系统，可复制 `gdscript/settings/game_settings.gd`，在 **Project → Project Settings → Globals → Autoload**（项目 → 项目设置 → 全局 → 自动加载）中注册为自动加载 `Settings`，替换其中的键和 `DEFAULTS`，并复用 `gdscript/ui/settings/` 中的自绑定控件（见[UI：设置](systems/ui.md#设置)）。

---

*本页对应 Iso & Orbit 2.0.1。*
