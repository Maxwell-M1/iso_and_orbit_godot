<!-- translation of docs/en/configurations.md @ f80399c7b60c -->
# 配置可操控英雄

[← 文档目录](index.md)

> 本文是[英文原文](../en/configurations.md)的翻译。两者不一致时，以英文版为准。

完成[将演示中的英雄迁移到你的项目](integration.md#将演示中的英雄迁移到你的项目)后，请以 `gdscript/player/playable_hero.tscn` 为起点进行配置。以下三套预设保留随附的胶囊体尺寸、`LocomotionSettings` 资源和相机碰撞遮罩不变，仅调整玩家操控英雄与控制相机的方式。

| 方案 | 最适用场景 | 主要权衡 |
|---|---|---|
| [默认方案：手动环绕](#默认方案手动环绕) | 稳定构图，同时兼顾左键点击寻路与按住左键直接引导 | 玩家需用右键手动旋转相机 |
| [鼠标沿路径移动](#鼠标沿路径移动) | 按住左键时绕开已烘焙的障碍物前行 | 坡道和悬空结构附近路径可能在备选路线间跳变 |
| [跟随相机探索](#跟随相机探索) | 长距离奔跑时希望相机自动柔顺跟到角色背后 | 移动方向变化时相机会自动旋转 |

## 应该在哪里修改设置

属性值来自三个层级——修改前先确认自己正在编辑哪一层：

| 来源 | 生效时机 | 示例 |
|---|---|---|
| 脚本默认值 | 新建且无场景覆盖的节点 | `PointClickMoveInput.keys_with_camera` 默认为 `SIDESTEP` |
| 已保存的场景或 `.tres` 资源 | `playable_hero.tscn` / `player_locomotion.tres` 的实例 | `playable_hero.tscn` 设置了 `TURN` 与 `follow_time = 1.1 s` |
| 演示设置（`SettingsApplier`） | 演示启动时及游戏内**设置（F10）**修改 | 即使场景中关闭了相机跟随，`user://settings.cfg` 仍可能开启它 |

在演示中比较各预设前，请先点击**设置（F10）→ 全部重置**。菜单修改会持久化到 `user://settings.cfg`；在 **Scene → Remote**（场景 → 远程）中所做的实时修改仅在当前运行中有效。若使用独立英雄，请直接编辑复制后的场景，或为每种变体创建继承场景（在 **Scene**（场景）面板右键点击实例并启用 **Editable Children**（子节点可编辑）即可编辑内部子节点）。除非你希望演示的已保存设置覆盖场景属性，否则请勿添加 `SettingsApplier`。

下表节点路径均相对于 `PlayableHero` 根节点：

| 调整目标 | 节点或资源 |
|---|---|
| 左键点击／按住、右键 + WASD、光标 | `PlayerInput`（`PointClickMoveInput`） |
| 冲刺按键模式与跳跃输入 | `PlayerActionInput`（`CharacterActionInput`） |
| 速度、加速度、制动减速、转向速率 | `Character/NavigationMover` → `settings`（`player_locomotion.tres`） |
| 移动控制器到角色的桥接 | `Character/Drive`（`NavigationMoverDrive`，`mover = Character/NavigationMover`） |
| 跳跃、重力、台阶、体力消耗 | `Character`（`GroundCharacter`） |
| 边缘防护／体力恢复 | `Character/LedgeGuard` / `Character/Stamina` |
| 右键环绕、跟随、俯仰角与缩放 | `CameraRig`（`OrbitCameraRig`） |
| 相机碰撞、遮挡拉近与近距离淡化 | `CameraRig/CameraArm`（`CameraArm`） |
| 视觉悬浮模式 | `Character/Visual/Hover`（`CharacterHover`） |

`OrbitCameraRig` 的角度属性和 `LocomotionSettings.turn_speed` 在 **Inspector**（检查器）中以**度数**显示，而 GDScript 中赋值为**弧度**（`deg_to_rad(30.0)`）。`Camera3D.fov` 在 **Inspector**（检查器）和代码中均使用度数。向下的相机俯仰角（pitch）在代码中为负值，而**设置（F10）→ 相机 → 向下倾角**显示为正度数；**高度**显示为 0–100%（`55%` 对应 `follow_zoom_level = 0.55`，单位并非米）。

## 默认方案：手动环绕

对应未修改的 `playable_hero.tscn` 以及点击**全部重置**后的演示项目。左键点击沿路径绕开障碍物，按住左键直接引导，右键 + WASD 相对相机移动。相机跟随身体位置移动，但不会自动旋转。

| 部件 | 关键数值 |
|---|---|
| `LocomotionSettings` | `max_speed = 5.5`、`sprint_speed_multiplier = 1.5`、`acceleration_time = 0.18`、`stop_time = 0.22`、`turn_speed = 720°/s` |
| `GroundCharacter` | `jump_height = 1.0`、`gravity_scale = 3.0`、`max_step_height = 0.3`、`sprint_tires = true`、`sprint_duration = 5.0` |
| `PointClickMoveInput` | `hold_mode = STEER`、`hold_delay = 0.2`，两种按键模式均为 `TURN`、`look_around_while_held = true`、`keep_aim_on_camera_turn = true` |
| `OrbitCameraRig` | `follow_movement = false`、`follow_pitch = false`、`follow_zoom = false`、`mouse_pitch = false`、`height_follow_time = 0.15 s` |
| 初始视角 | `start_yaw = 45°`、`start_zoom = 0.55`、`Camera3D.fov = 45°` |
| `CameraArm` | `keep_out_of_geometry = true`、`pull_in_on_occlusion = false`、`collision_mask` = 第 1 层与第 3 层 |

请保持 `LedgeGuard.enabled = true` 以及 `CameraArm.fade_target = Character/Visual`。`OccludedSilhouette` 负责隔墙渲染英雄剪影，而 `CameraArm` 负责防止相机穿入几何体——两者各司其职。

**验证步骤：** 在一面可绕行的墙后方左键点击，再按住左键撞向墙壁，接着在按住左键期间按住右键环顾四周。点击应绕墙寻路，按住左键应沿碰撞滑动或停下，环顾四周时应保持原有路线。在调整移动参数前，先测试 0.2 米台阶和一次 Space（空格）跳跃。

## 鼠标沿路径移动

从默认预设出发，修改 `PlayerInput` 上的以下属性：

| 属性 | 值 | 效果 |
|---|---|---|
| `hold_mode` | `FOLLOW_POINT` | 按住左键时持续更新导航目的地，而不是直接引导 |
| `stop_on_release` | `true` | 松开左键时原地制动，不再继续跑完剩余路径 |
| `keys_with_camera` | `OFF` | 禁用右键 + WASD |
| `keys_with_camera_steer` | `OFF` | 禁用左键 + 右键时的 A / D 斜向引导 |

保持三项相机跟随开关全部关闭，使相机角度仍由手动控制。无需更改 `LocomotionSettings`。

短促的左键点击依然会完整跑向点击点。`stop_on_release` 仅对**按住**生效，需在 **Inspector**（检查器）或代码中设置（演示设置菜单中未公开此项）。将两种按键模式设为 `OFF` **不会**禁用左键 + 右键的沿相机方向奔跑（该方式依然无寻路直行）。

当关卡拥有无缺口的已烘焙导航网格且地面射线命中明确时，适合采用此方案。在坡道或上下重叠平台附近，射线可能切换高度并重建路径——若希望在这些区域获得直接手动控制，请优先选择 `STEER`。切记空路径会回退为直线移动；若英雄径直撞墙，请检查烘焙好的导航网格。

**验证步骤：** 在墙的另一侧按住左键，将光标扫向另一个可达位置并在中途松开：英雄应绕墙寻路、实时重设目标，并在松开时制动。随后进行一次短促的左键点击，确认它会一直跑到标记处。

## 跟随相机探索

从默认的 `STEER` 和 `TURN` 输入配置出发，在 `CameraRig` 上启用以下属性：

| 属性 | 值 | 原因 |
|---|---|---|
| `follow_movement` | `true` | 在左键点击和光标引导奔跑时将相机偏航角柔顺转到角色后方 |
| `follow_time` | `1.1 s` | 为英雄场景调校好的稳定回正时间 |
| `follow_toward_camera_angle` | `30°` | 忽略几乎正对相机方向的奔跑 |
| `sharp_turn_speed` | `360°/s` | 为 `LocomotionSettings.turn_speed`（720°/秒）的一半，用于过滤突然掉头 |
| `follow_wait_after_rotate` | `true` | 手动环绕后保持所选视角，直到英雄停下或收到新的移动命令 |
| `follow_pitch` / `follow_pitch_angle` / `follow_pitch_time` | `true` / `−22°` / `1.1 s` | 奔跑时将俯仰角放平至便于眺望前方的角度 |
| `follow_zoom` / `follow_zoom_level` / `follow_zoom_time` | `true` / `0.55` / `1.5 s` | 奔跑时平滑回到默认缩放档位 |

偏航角、俯仰角和缩放跟随彼此独立：若希望鼠标滚轮的缩放停留在手动位置，请保持 `follow_zoom` 关闭；若希望鼠标滚轮继续单独控制俯仰角，请保持 `follow_pitch` 关闭。

在演示中，可在**设置（F10）→ 相机**下开启**相机随奔跑方向转动**、**奔跑时对齐相机倾角**和**奔跑时对齐相机高度**（它们的默认目标值与上表一致）。

手动右键环绕始终优先于自动跟随，而右键 + WASD 奔跑时因按住右键也绝不会被跟随。请保持 `PlayerInput.run_requested` 连接到 `CameraRig.end_follow_wait` 以及 `PlayerInput.keep_aim_on_camera_turn = true`，这样发出新的左键命令即可结束手动环绕后的等待，且相机旋转绝不会拉弯光标引导的路线。

**验证步骤：** 横穿屏幕奔跑、转弯 90°，再径直掉头朝相机奔跑：90° 转弯时相机应柔顺转到背后，而掉头时不应猛甩相机。在奔跑途中按住右键手动旋转并松开：所选视角应一直保持，直到停步或发出新的左键命令。随后在墙边重复测试以验证 `CameraArm`。

独立英雄的等效代码（写在游戏场景的 `_ready()` 中）：

```gdscript
extends Node3D

@onready var hero: PlayableHero = $Hero


func _ready() -> void:
    hero.place_at($Spawn, false)
    var rig := hero.camera_rig
    rig.follow_movement = true
    rig.follow_time = 1.1
    rig.follow_toward_camera_angle = deg_to_rad(30.0)
    rig.sharp_turn_speed = deg_to_rad(360.0)
    rig.follow_wait_after_rotate = true
    rig.follow_pitch = true
    rig.follow_pitch_angle = deg_to_rad(-22.0)
    rig.follow_pitch_time = 1.1
    rig.follow_zoom = true
    rig.follow_zoom_level = 0.55
    rig.follow_zoom_time = 1.5
```

在完整演示项目中，请改用**设置（F10）**或 `Settings.set_value()` 修改偏好，以保证已保存设置保持同步。

## 可选：悬浮英雄

以上任意预设都可与悬浮模式组合使用：在 **Inspector**（检查器）中启用 `Character/Visual/Hover.enabled = true`，或在演示中开启**设置（F10）→ 角色 → 悬浮在地面上方**。请保留 `height = 0.35 m`、`glide_time = 0.3 s` 以及 `player_floating_fall.tres`（`gravity_scale = 0.5`、`max_speed = 2 m/s`）。

悬浮仅移动视觉模型——碰撞体依然照常攀爬台阶、从高处落下并遵循 `LedgeGuard`。跳跃达到相同最高点后以 2 米/秒缓降（低于 `landing_min_speed = 2.5 m/s`），从而抑制脚步声与落地音效。由于抬高的模型超出胶囊体顶部，请注意检查天花板净空。详见[角色](systems/characters.md)和[移动](systems/locomotion.md)。

## 调参而不破坏整体配置

- **针对单个角色编辑前先将共享资源唯一化：** 在 **Inspector**（检查器）中点击 `NavigationMover.settings` 上的 **Make Unique**（唯一化）并另存为新的 `.tres` 路径，再针对单个角色修改；直接编辑共享资源会影响所有引用它的移动控制器，而替换 `mover.settings` 则只会立即影响当前移动控制器。
- **考虑冲刺制动距离：** `acceleration_time` 和 `stop_time` 对应基础速度。由于冲刺保持相同的减速率，1.5 倍速冲刺需要 1.5 倍时间才能停下（8.25 米/秒时约 0.33 秒、1.36 米，而 5.5 米/秒时约 0.22 秒、0.61 米）。
- **保持 `sharp_turn_speed` 与 `turn_speed` 联动：** 每当调整转向速率时，应使 `OrbitCameraRig.sharp_turn_speed` 保持在 `LocomotionSettings.turn_speed` 的一半或更低。
- **保持身体、边缘防护与导航设置一致：** 调整胶囊体尺寸或修改 `max_step_height` / `floor_max_angle` 后，需复核 `LedgeGuard.max_drop` 和 `NavigationMesh` 的 **Agents**（代理）属性，并重新烘焙导航网格。
- **每次只调整一个变量：** 利用**设置（F10）→ 界面 → 角色路径线**与**角色状态和事件**（以及编辑器中的 **Debug → Visible Navigation**（调试 → 显示导航））来隔离寻路、碰撞、输入和相机问题。

完整参考：[输入](systems/input.md)、[移动](systems/locomotion.md)和[相机](systems/camera.md)。

---

*本页对应 Iso & Orbit 2.0.1。*
