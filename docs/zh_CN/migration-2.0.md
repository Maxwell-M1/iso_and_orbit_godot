<!-- translation of docs/en/migration-2.0.md @ 73131a1f5b45 -->
# 从 1.3.0 迁移到 2.0.0

[← 文档目录](index.md)

> 本文是[英文原文](../en/migration-2.0.md)的翻译。两者不一致时，以英文版为准。

本指南说明如何从已发布的 1.3.0 代码（`d6cacf6`）升级到 2.0.0。框架中有两处变更需要修改代码：`GroundCharacter` 与 `NavigationMover` 之间的连接（`GroundCharacter` 现已改为接收 `CharacterDrive`，并由单独的适配器将其连接到 `NavigationMover`）；以及仅在重写了 `LevelHost.change_level()` 的 GDScript 子类中，该方法新增的第四个参数（第 6 步）。原有的移动默认值和 **Input Map**（输入映射）动作均保持不变。

下文所有路径均相对于项目根目录（`project.godot` 所在位置）；Godot 内的 `res://` 指向同一根目录。更新插件目录时请保留你自己的场景和调校过的 `.tres` 资源，在 Godot 编辑器中完成场景修改，并在重新指定引用后保存每个场景。

## 1. 更新插件包文件夹

对于点击移动角色配置，请更新前两个插件文件夹，并新增适配器文件夹：

```text
addons/iso_orbit/click_to_move/
addons/iso_orbit/ground_character/
addons/iso_orbit/adapter_click_to_move_to_ground_character/
```

请整目录复制每个文件夹——包含 `.gd.uid` 文件、资源、`LICENSE` 以及 `module.json`（记录包 ID、类别、版本及显式依赖；可在其中查看每个包的版本）。适配器声明了它所连接的两个包，而 `ground_character` 不再依赖 `click_to_move`。

如果你只将 `NavigationMover` 用于自己的身体控制器，只需单独更新 `click_to_move`（所有既有移动方法的签名保持不变）。如果你的角色已经使用自定义转向引导代码，也可以直接实现 `CharacterDrive`，而无需引入 `click_to_move` 或该适配器（见 [CharacterDrive：是什么在驱动角色](systems/locomotion.md#characterdrive是什么在驱动角色)）。

## 2. 通过移动驱动源连接每个现有的 GroundCharacter

`NavigationMover` 保持为身体的直接子节点，以便读取身体位置与导航地图。在同一身体下添加 `Drive` 作为其兄弟子节点：

迁移前（1.3.0）：

```text
Character (CharacterBody3D, ground_character.gd)
├── CollisionShape3D
├── Visual
└── NavigationMover (Node, navigation_mover.gd)

Character.mover = NavigationMover
```

迁移后（2.0.0）：

```text
Character (CharacterBody3D, ground_character.gd)
├── CollisionShape3D
├── Visual
├── NavigationMover (Node, navigation_mover.gd)
└── Drive (Node, navigation_mover_drive.gd)

Drive.mover = NavigationMover
Character.drive = Drive
```

1. 打开定义该角色的基础场景（而不是包含其实例的无关场景）。
2. 在 **Scene**（场景）面板中，在 `Character` 下添加一个名为 `Drive` 的子 `Node`，并附加 `addons/iso_orbit/adapter_click_to_move_to_ground_character/navigation_mover_drive.gd`。
3. 选中 `Drive`，在 **Inspector → Mover**（检查器 → Mover）中指定现有的 `NavigationMover` 子节点。
4. 选中 `Character`，在 **Inspector → Drive**（检查器 → Drive）中指定 `Drive`。
5. 保存场景，再打开所有继承场景或实例，清除仍为旧 `mover` 属性赋值的本地覆盖（保留原有的 `NavigationMover.settings` 资源）。
6. 确认 **Scene**（场景）面板中 `Character` 和 `Drive` 上没有任何配置警告，然后运行场景，确认 **Debugger**（调试器）／**Output**（输出）中没有旧版 mover 错误。

随附的 `gdscript/player/player.tscn` 与 `gdscript/npc/patrol_actor.tscn` 已完成此项接线；如果你没有它们的独立副本或覆盖，更新这两个文件即可。请对自己的角色场景、NPC 以及代码实例化的角色应用相同修改。

旧的 `GroundCharacter.mover` 属性只为检测未迁移的场景而保留：它会输出一条运行时迁移错误并显示编辑器配置警告，不会实际接入移动控制器。请改为完成上述移动驱动源（drive）配置。

## 3. 更新通过 character.mover 访问的代码

只要代码需要调用导航方法或编辑 `LocomotionSettings`，都应直接持有对 `NavigationMover` 的引用。

迁移前：

```gdscript
character.mover.move_to(destination)
character.mover.settings.max_speed = 6.0
var run_speed := character.mover.settings.max_speed
```

迁移后（使用 `NavigationMoverDrive`）：

```gdscript
var mover := (character.drive as NavigationMoverDrive).mover
mover.move_to(destination)
mover.settings.max_speed = 6.0
var run_speed := character.get_run_speed()
```

`get_run_speed()` 返回移动驱动源的基础奔跑速度（不含冲刺倍率）；如需获取实际水平速度，请读取 `character.get_move_speed()`。通用的停止／重置代码可直接调用 `CharacterDrive`；路径与 `LocomotionSettings` 则归属 `NavigationMover`。

在 `PlayableHero` 上，请使用其导出的 `mover` 属性：

```gdscript
hero.mover.move_to(destination)
hero.mover.stop()
```

`gdscript/player/playable_hero.tscn` 已将 `mover` 指向 `Character/NavigationMover`；请在任何自定义复制的英雄场景中补上这一引用。`PointClickMoveInput`、`PatrolController`、`NavigationPathView` 和 `ClickMarker` 继续直接面向 `NavigationMover` 工作，`CharacterActionInput` 也继续面向 `GroundCharacter`。

`GroundCharacter` 仍掌管冲刺判定：请读取 `character.is_sprinting()`，而不要通过已移除的属性查询 `mover`。自定义移动驱动源通过 `set_sprinting()` 接收冲刺状态更新，并通过 `get_run_speed()` 报告基础速度。

## 4. 检查场景连接与复制的演示文件

在 `gdscript/player/playable_hero.tscn` 中，`PlayableHero._ready()` 现在改为在代码中连接三个标记信号：`PlayerInput.destination_picked`（查询 `character.get_ground_surface()` 使 `ClickMarker.show_at(point, normal)` 贴合斜坡）、`NavigationMover.arrived` 和 `NavigationMover.destination_cancelled`（防止保存场景时丢失移动控制器连接）。如果你的自定义英雄脚本已经连接了这些处理函数，请确保每个信号只保留一条连接。`PlayerInput.hold_started → ClickMarker.fade_out` 和 `PlayerInput.run_requested → CameraRig.end_follow_wait` 仍保留在场景中。

`NavigationPathView` 现在继承 `Node3D` 而非 `MeshInstance3D`，并通过一个内部子节点绘制路径线，因此 **Inspector**（检查器）中只显示它自己的设置：**Mover** 和 **Color**。用 1.3.0 保存的路径视图仍是 `MeshInstance3D` 节点，并会显示两条警告：缺少网格，以及要求改用 `Node3D` 类型。请在 **Scene**（场景）面板右键点击该节点，选择 **Change Type...**（更改类型...），然后选择 `Node3D`；脚本、**Mover**、**Color** 以及对该节点的引用都会保留。演示中的 `playable_hero.tscn` 已完成转换。

演示的旅行提示已通用化为 `ActionPrompt`：

| 1.3.0 演示 | 2.0.0 演示 |
|---|---|
| `gdscript/ui/travel_prompt.gd`、`.tscn` | `gdscript/ui/action_prompt.gd`、`.tscn` |
| `TravelPrompt` | `ActionPrompt` |
| `Main.travel_prompt`、`Hud/TravelPrompt` | `Main.action_prompt`、`Hud/ActionPrompt` |
| `show_for(portal)` | `show_for(source, text, arguments)`；传送门示例：`show_for(portal, "Teleport to %s", [portal.title])` |
| 在提示上导出 `text_format` | 作为 `text` 传入 `show_for()`，格式占位符参数通过 `arguments` 传入 |
| `get_portal() -> LevelPortal` | `get_offer() -> Node`（仅处理传送门的调用方可以写 `get_offer() as LevelPortal`） |
| `confirmed(portal)` | `confirmed(source)`；由游戏框架分派传送门传送或 `Interactable` 交互 |

重命名过程中脚本 UID 已完整保留。请一并更新复制的场景路径、类名、导出引用和调用点（使用自定义提示的游戏无需修改）。演示将拉杆、火盆和帆船的脚本放在 `gdscript/things/` 中；拉杆和火盆的预制体位于 `shared/world/levels/world/brazier/`。

`application/run/main_scene` 现已改为 `gdscript/boot.tscn`，当存在网络插件时通过本地会话启动单人游戏，否则回退到 `gdscript/main.tscn`。基于 `main.tscn` 构建的项目可继续保留自己的主场景。

`PlayableHero.teleport()` 保持完全相同的参数顺序和默认值（仅第一个参数改名为 `place`），因此按位置传参的调用 `teleport(point, facing, turn_camera)` 和 `place_at(marker, turn_camera)` 照常有效。

1.3.0 的 `shared/world/world_environment.tres` 预设已被 `shared/world/lighting/world_environment_vibrant.tres` 取代。若复制的关卡仍引用旧路径，请保留你自己的环境资源，或在 **Inspector**（检查器）中改配新预设；可复用的相机和移动包不受影响。复制更新后的演示关卡也会带来它们新配置的光照，因此如果想保留游戏以前的外观，请保留你自己的环境资源。演示的**设置（F10）→ 画面**选项卡使用每个关卡的 `WorldLighting` 根节点（见[设置：画面](settings.md#画面)）。

如果你复制过演示关卡或道具，请注意 `shared/` 已重新组织（规则见 [shared/README.zh_CN.md](../../shared/README.zh_CN.md)）：`shared/world/world.tscn` 现为 `shared/world/levels/world/world.tscn`，岛屿从 `shared/world/island/` 移到了 `shared/world/levels/island/`，山体移入 `shared/world/levels/world/mountain/`，所有世界着色器和包含文件移入 `shared/world/shaders/`，环境预设移入 `shared/world/lighting/`。只被一个关卡或道具使用的材质移到了其旁边，被多个对象共用的材质仍留在 `shared/world/materials/` 中；道具移入了 `shared/world/props/` 的子文件夹（例如 `house/house.tscn`、`trees/`、`stones/`）。请整目录重新复制这些文件夹，或在 **FileSystem**（文件系统）面板中移动你自己的文件，让 Godot 改写它们的引用。在后台加载这些关卡的游戏还需要 `ShaderIncludes` 自动加载（`res://shared/world/shaders/shader_includes.gd`），它让世界的着色器包含文件保持已加载状态；没有它，Godot 4.7 会在退出时报告泄漏（见[已知问题](known-issues.md#项目文件)）。网络演示新增了 **Input Map**（输入映射）动作 `watch_player`（Tab）：`DemoNetClient` 会把相机交给本关卡的下一位玩家，再切换回来。它还新增了 `toggle_net_debug`（F3），用于显示和隐藏调试面板（`DemoNetDebugPanel`）。只有复制网络演示时才需要添加它们（见[项目配置](project-setup.md#输入动作)）。

演示设置窗口现可通过 `get_view_state()` / `restore_view_state(state)` 保存当前选项卡与滚动位置，并通过 `setup_updates(checker)` 绑定更新检查器。若使用演示设置 UI，请将场景和脚本一并复制。`GameSettings` 新增了画面、图形和可选更新偏好以及 `supports_render_setting(key)`；所有原有键保持原意，插件也依旧不依赖 `Settings`。

## 5. 留意两处时序变更

- **延迟设置窗口初始焦点：** `UiRoot.open()` 会在添加界面后立即发出 `screen_opened`，随后在布局完成的下一帧才分配 `initial_focus`（且尊重 `screen_opened` 处理函数中手动设置的焦点）。在 `open()` 后立即断言自动焦点的代码应等待一帧，或在信号处理函数中显式设置焦点。
- **与物理刻耦合的 `CharacterHover` 升起进度：** `CharacterHover` 现已在 `GroundCharacter` 的模拟物理刻（physics tick）内推进升起／回落进度，而视觉弹簧继续在身体之后运行。`snap()` 和 `GroundCharacter.teleport()` 依然会立即完成升起；`reset_physics_interpolation()` 或超过 1 米的直接位移现在只会重置视觉滑行和弹簧，同时保留正在进行的升起过程。真正的传送请使用角色的传送方法；如果只想跳过升起而不移动角色，请使用 `hover.snap()`。

`OrbitCameraRig` 的编辑器预览会在无舍入漂移的情况下保留原始缩放，`CameraArm.occlusion_points` 改用了共享默认常量——两项均无需重新调参。

## 6. 更新 `LevelHost.change_level()` 的重写

使用三个参数的调用照常有效。如果某个 GDScript 子类重写了该方法，请在重写中添加可选的第四个参数 `held` 并将其转发给基类方法，使 `adapter_levels_to_network` 能在宿主显示网络关卡之前完成其加载：

```gdscript
func change_level(path: String, spawn_name := &"default", title := "", held := false) -> Error:
	return super(path, spawn_name, title, held)
```

## 2.0.0 新增 API（1.3.0 无对应项，无需迁移）

以下所有 API 均为新增内容；现有的单人游戏无需接入重放或网络功能。

| 领域 | 2.0.0 新增内容 |
|---|---|
| 角色移动驱动源 | `CharacterDrive`、`CharacterDriveState`、`NavigationMoverDrive`、`NavigationMoverDriveState`、`GroundCharacter.get_run_speed()` |
| 角色模拟 | `simulation_mode`（默认 `AUTOMATIC`，另支持 `MANUAL`、`REPLICA`）、`simulate()`、`show_state()`、`is_on_ground()` |
| 地面表面查询 | `GroundSurface`、`GroundCharacter.get_ground_surface()`、`get_ground_normal()`、`get_ground_angle()`（对网络副本安全） |
| 边缘防护可观测性 | `LedgeGuard.constraining_changed`、`is_constraining()`、`reset()`；用于重放的 `notify_restored()`、`set_replaying()`、`notify_replayed()`（由 `GroundCharacter` 调用） |
| 角色命令与快照 | `command_given`、`apply_command()`、`get_commands()`、`CharacterState`、`create_state()`、`capture_state()`、`restore_state()`、`notify_replayed()`、`set_replaying()`、`is_replaying()` |
| 物理刻组件 | `CharacterTickComponent`、`CharacterComponentState`、`add_tick_component()`、`remove_tick_component()`（供 `CharacterHover` 使用） |
| 移动控制器与巡逻可观测性 | `NavigationMover.get_distance_left()`、`command_given`、`COMMANDS`、`reset()`、`apply_command()`、`MoverState`、`capture_state()`、`restore_state()`、`notify_replayed()`；`PatrolController.state_changed`、`get_blocker()` |
| 输入与点击标记 | `PointClickMoveInput.hold_ended`、`is_holding()`、`HoldSteer`、`get_hold_steer()`、`hold_steer_changed`；`ClickMarker.show_at(point, normal = Vector3.UP)` |
| 镜头平移 | 现有相机默认关闭平移。启用 `pan_enabled` 即可使用。启用 `pan_require_button` 后，需要同时按住修饰键和鼠标按钮。直接绑定的平移按钮仍然有效。调用 `recenter()` 可回到目标。 |
| 相机可观测性 | `OrbitCameraRig.rotating_changed`、`end_rotation()`（在持续运行的游戏上打开窗口时释放环绕，如网络游戏中）；`CameraArm.get_fade()`（以及更换 `fade_target` 时自动清理淡出） |
| 体力与监视器 | `StaminaState`、`recovers_by_itself`、`advance()`、`capture_state()`、`restore_state()`、`notify_replayed()`；`CharacterMonitor` 运行时切换 `character` 与网络副本坡度读数 |
| 外观 | `CharacterAppearance.look` 属性（`get_look()`/`set_look()`）；`slot` 未设置时 `get_model()` 返回 `null` |
| 关卡与出生点 | `LevelSet`；`LevelHost.pause_game`、`portals_change_level`、`portal_travel_requested`；`LevelPortal.has_body()`、`is_traveller()`；`SpawnPoint.spacing`、`keep_out_of_areas`、`find(level, point_name)`、`find_free_place(body, ignored)`、`find_free_place_with_basis()`、`find_free_place_around()` |
| 兴趣点 | `DiscoveryToast.own_world_only` |

`GroundCharacter` 让边缘防护的报告在恢复状态和重放之间保持一致：恢复状态不会带来 `constraining_changed` 信号，在防护再次运行之前 `is_constraining()` 返回 `false`，监听者只会收到相对于上次所收到结果的变化。

`DiscoveryToast.own_world_only` 默认为 `true`，防止同进程托管的服务器世界触发客户端发现横幅；如果你的 HUD 视口与 `PointOfInterest` 节点位于不同的 `World3D`，请关闭此项。

指定 `GroundCharacter.stamina` 时会自动配置 `Stamina.recovers_by_itself`（在 `AUTOMATIC` 模式下为 `true`，在 `MANUAL` 模式下为 `false` 并由 `simulate()` 调用 `Stamina.advance()`）。切勿在同一个物理刻内同时触发两条恢复路径。

对于同时需要支持网络副本（network replica，`REPLICA`）的动画、视觉特效、音频或 UI，请改查 `GroundCharacter.is_on_ground()`、`get_ground_normal()` 和 `get_ground_angle()`，而不要调用 `CharacterBody3D` 的本地 `is_on_floor()`/`get_floor_normal()`/`get_floor_angle()`。

快照使用带类型对象和 `StreamPeerBuffer`（2.0.0 新增）；编写自定义移动驱动源或物理刻组件前，请先阅读[从外部驱动与重放](systems/locomotion.md#从外部驱动与重放)。

## 验证迁移后的游戏

1. 重新导入已更新的插件文件夹，确认所有类和资源都能无错误地加载。
2. 运行你的角色场景，确认 **Scene**（场景）／**Debugger**（调试器）中没有任何旧版 mover 错误或配置警告；测试左键点击寻路、按住左键引导、停步、冲刺、跳跃、台阶和传送。
3. 逐一检查每一个 NPC 以及所有独立复制的角色场景，而不仅仅是主英雄。
4. 检查 `ClickMarker` 的坡度贴合、到达淡出与取消，以及打开／关闭窗口时的键盘焦点。
5. 如果使用了复制的演示 UI 或关卡，请检查 `ActionPrompt` 路径、环境资源以及 `WorldLighting`。
6. 如果 `LevelHost` 的某个子类重写了 `change_level()`，请检查它是否把 `held` 转发给了基类方法（第 6 步）。
7. 如需运行演示项目的无头回归测试套件，见[测试](testing.md)。

---

*本页对应 Iso & Orbit 2.0.1。*
