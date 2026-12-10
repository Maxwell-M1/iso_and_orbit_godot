<!-- translation of docs/en/systems/locomotion.md @ cbaab8d32e76 -->
# 移动

[← 文档目录](../index.md)

> 本文是[英文原文](../../en/systems/locomotion.md)的翻译。两者不一致时，以英文版为准。

本页介绍角色如何奔跑、停步、转向、冲刺、跳跃、上下楼梯、防止从边缘跌落、沿路线巡逻，以及在重放或多人联机下运行。若要将装配好的英雄迁移到你的项目，请先阅读[将演示中的英雄迁移到你的项目](../integration.md#将演示中的英雄迁移到你的项目)；预设的移动与相机配置见[配置方案](../configurations.md)。五个类跨三个插件分工协作：寻路与运动数学在 `click_to_move`，物理刚体在 `ground_character`，两者的桥接在 `adapter_click_to_move_to_ground_character`。

| 类 | 类型 | 职责 |
|---|---|---|
| `LocomotionSettings` | `Resource` | 基础速度、加速、制动、转向速率、冲刺与后退速度倍率 |
| `GroundMotion` | `RefCounted` | 纯数学计算：期望方向与剩余距离 → 水平速度 |
| `NavigationMover` | `Node`（刚体的子节点） | 导航路径与移动命令；返回水平速度，但不直接移动刚体 |
| `NavigationMoverDrive` | `Node`（刚体的子节点） | 包装 `NavigationMover` 的 `CharacterDrive` 适配器：向刚体转发速度、朝向、冲刺和命令 |
| `GroundCharacter` | `CharacterBody3D` | 重力、跳跃、冲刺、楼梯、`move_and_slide()`、模型转向与状态报告；每刻查询其 `CharacterDrive` |

另有两项可选组件可挂载到 `GroundCharacter`：`Stamina`（冲刺体力资源）与 `LedgeGuard`（跌落防护）。`FallSettings` 资源用于配置下落重力与终端下落速度。`CharacterMonitor` 以文本形式实时显示角色状态和近期事件。`CharacterHover` 使视觉模型悬浮在地面上方（见 [CharacterHover：悬浮在地面上方](characters.md#characterhover悬浮在地面上方)）。

## 奔跑手感

- **恒定加速与制动：** 速度按 `acceleration_time` 和 `stop_time` 线性变化。
- **精准停稳不冲过头：** 接近目标点时，速度上限为 `√(2 · braking · distance_left)`，使角色在恰好能稳稳停在目标点上的时刻开始制动。
- **中途改目标不重置速度：** 制动过程中点击新目的地会保留当前速度，并在此基础上平滑重新加速。
- **有界转向速率：** 奔跑中航向按 `turn_speed` 旋转，同时 `turn_slowdown` 会在朝向尚未跟上时压低速度，形成紧凑利落的转弯弧线，而非宽大的漂移。
- **静止瞬间转身：** 低于 `pivot_speed` 时角色立即转向，从静止朝任意方向起步都没有滞后或多余弧度。
- **紧急制动：** 如果在奔跑中的角色正前方很近处指定新目标，制动力可最高放大至 `max_braking_multiplier` 倍，以便及时停稳。

## LocomotionSettings

下表列出脚本默认值，与 `gdscript/player/player_locomotion.tres` 一致。将英雄的资源独立存放，可以让演示项目的设置窗口调整玩家冲刺与后退速度而不影响其他角色。

| 属性 | 默认值 | 说明 |
|---|---|---|
| `max_speed` | 5.5 米/秒 | 基础奔跑速度 |
| `acceleration_time` | 0.18 秒 | 从静止加速至 `max_speed` 的时间 |
| `stop_time` | 0.22 秒 | 从 `max_speed` 制动至静止的时间；制动距离为 `max_speed × stop_time / 2`（约 0.61 米） |
| `turn_speed` | 720°/s | 航向转向速率。请将 `OrbitCameraRig.sharp_turn_speed` 保持在此值的一半或更低（见[跟随模式](camera.md#跟随模式)） |
| `turn_slowdown` | `0.75` | 转向时的降速程度：`0` 保持全速（弧线较宽），`1` 在 90° 及以上转向时制动至零速 |
| `pivot_speed` | 1 米/秒 | 低于此速度时角色可瞬间原地转身 |
| `max_braking_multiplier` | `3` | 为停在前方近距目标点上而允许的最大额外制动倍率 |
| `sprint_speed_multiplier` | `1.5` | 冲刺时的基础速度倍率（默认 8.25 米/秒）；加速与制动速率保持不变 |
| `backward_speed_multiplier` | `0.7` | 正后退（移动方向与面朝方向相反）时的速度系数 |

因为冲刺只提高速度上限，全速冲刺后的制动距离会更长（8.25 米/秒时约 1.36 米，对比 5.5 米/秒时约 0.61 米）。在正前方极近处点击可触发 `max_braking_multiplier` 以更快停下。

在演示项目中，`SettingsApplier` 会根据已保存的设置更新 `sprint_speed_multiplier` 和 `backward_speed_multiplier`。若想在编辑器运行演示项目时实时调参，请打开 **Scene**（场景）面板，切换到 **Remote**（远程）选项卡，选中 `Hero/Character/NavigationMover`，并在 **Inspector**（检查器）中编辑 `settings`。`NavigationMover` 每个物理刻（physics tick）都会读取资源字段，但 **Remote**（远程）下的修改不会保存——调好后请将数值抄回你的 `.tres` 文件。若要让每个角色拥有独立的运行时参数，请分配单独的 `.tres` 文件，或在 **Inspector**（检查器）中点击 **Make Unique**（唯一化）。运行时重新赋值 `mover.settings` 会在下一物理刻生效；同一类 NPC 也可以共用一份 `.tres` 资源。

## NavigationMover

必须作为移动刚体（任意 `Node3D`，通常是 `CharacterBody3D`）的直接子节点。支持两种移动方式：

- `move_to(point)`：沿 `NavigationServer3D` 计算的导航路径绕过障碍物，并精准停在路径终点。如果返回空路径（包括没有烘焙 `NavigationMesh` 的世界），移动控制器会回退为朝 `point` 直线移动。
- `steer(direction, facing = Vector3.ZERO)`：不经寻路直接沿世界水平方向奔跑，直到调用 `stop()`、`halt()` 或 `move_to()`；绕过障碍依靠物理碰撞滑动。传入非零 `facing` 可让角色边移动边朝向该方向（侧移或后退）。该朝向在 `stop()` 后依然保持，并会在调用 `move_to()`、不带 `facing` 的 `steer()`、`halt()` 或 `face()` 时清除。

刚体在每个物理刻调用 `move_and_slide()` 之前调用一次 `compute_velocity(delta)`。`stop()` 执行平滑制动，`halt()` 立即急停（例如陷入眩晕时），`face(direction)` 立即转动站立角色的航向与朝向（`GroundCharacter` 随后会按 `visual_turn_speed` 旋转模型；只有 `GroundCharacter.teleport(position, facing)` 会同时让模型瞬间到位）。`reset(facing)` 会作为 `GroundCharacter.teleport()` 的一部分执行立即停止并重置朝向。

刚体可以携带其 `NavigationMover` 离开并重新进入场景树：脱离期间，移动控制器会释放全局导航地图订阅同时保留目的地；重新入树后重新订阅，并在下一次速度计算刻针对当前世界的导航地图重建路径。

每条移动命令（`move_to()`、`steer()`、`stop()`、`halt()`、`face()`）都会发出 `command_given(command, first, second)`，携带命令名与最多两个向量（`steer` 带方向和朝向；`move_to` 和 `face` 带一个向量；`stop` 和 `halt` 不带向量；未使用的向量为 `Vector3.ZERO`，各命令的参数个数列于 `COMMANDS`）。`apply_command(command, first, second)` 用于重放一条命令（`reset()` 不属于命令）。`capture_state(into)` 和 `restore_state(from)` 通过 `MoverState` 快照并恢复完整的单刻状态——包括当前路径（见[从外部驱动与重放](#从外部驱动与重放)）。

| 属性 | 默认值 | 说明 |
|---|---|---|
| `settings` | — | `LocomotionSettings`；留空时会在 `_ready()` 中创建默认实例 |
| `use_navigation` | `true` | 是否查询导航路径；为 `false`（或无导航网格）时直接朝目标点直线移动 |
| `navigation_layers` | `1` | 路径查询允许使用的导航层 |
| `waypoint_radius` | 0.4 米 | 中间路点被视为已通过的距离阈值（数值越大越提前切弯） |
| `arrive_distance` | 0.005 米 | 路径终点的吸附停步距离（极小，因为制动已将角色稳稳带到目标点上） |
| `retarget_tolerance` | 0.1 米 | 新目标距离当前目标小于此值时跳过重建路径（对 `FOLLOW_POINT` 按住模式尤为重要） |
| `max_path_deviation` | 2 米 | 偏离路径超过此距离时重建路线 |
| `sprinting` | `false` | 启用 `sprint_speed_multiplier`。该标志由刚体拥有：配合 `GroundCharacter` 和 `NavigationMoverDrive` 使用时，请改为设置 `GroundCharacter.sprint_requested` |

信号：`destination_changed(point)`、`path_changed`、`arrived`、`destination_cancelled` 以及 `command_given(command, first, second)`。

当角色到达路径终点时触发 `arrived`。由于导航路径可能在最近的可达点而非请求坐标处结束，如果业务关心精确坐标请另行比对位置。直线回退移动仅靠碰撞滑动避开障碍。

| 查询 | 返回值 |
|---|---|
| `is_moving()` | 正在被命令前往目标或按方向引导时为 `true`（反映移动意图而非速度：刚起步尚未加速时即为 `true`，调用 `stop()` 后仍在制动滑行时为 `false`） |
| `is_steering()` | 当前通过 `steer()` 而非 `move_to()` 移动时为 `true` |
| `has_destination()`、`get_destination()` | 是否存在生效中的 `move_to()` 目标（直至到达或取消）；该全局目标点坐标 |
| `get_distance_left()` | 沿当前路径到 `get_destination()` 的剩余水平距离，单位米（无活动目标时为 `0`）。刚调用 `move_to()` 之后、下一物理刻搜索新路径之前，返回到新目的地的直线距离 |
| `get_speed()` | 当前受控水平速度，单位米/秒 |
| `get_heading()` | 单位水平行进方向（站立时为上次行进方向） |
| `get_facing()` | 期望的水平面朝向量：`get_heading()` 或 `steer()` 指定的显式 `facing` |
| `get_body()` | 此移动控制器驱动的父级 `Node3D` |
| `get_remaining_path()` | 从下一个路点起剩余的路径点列表，位于导航网格高度（直线移动时为空） |

**水平路点比较：** Recast 导航网格悬浮在物理地面上方约两个单元格高度处（此处约 0.05 米）。若拿 3D 距离直接和脚底位置比较会引入恒定偏差，这正是 `NavigationMover` 直接在 XZ 平面推进路点而不使用 `NavigationAgent3D` 的原因。

**后退速度缩放：** 当 `steer()` 收到显式 `facing` 时，速度会随行进方向与 `facing` 相反的程度平滑衰减：正后退完整应用 `backward_speed_multiplier`，斜后退应用部分衰减（`SIDESTEP` 模式下 S + D 会减慢 21%），纯横向侧移无减速惩罚（见[输入](input.md)）。

## PatrolController：沿路线巡逻

`PatrolController` 通过向角色的 `NavigationMover` 下达命令，驱动自主角色沿关卡中的 `Path3D` 路线行走（物理移动仍由刚体自身的脚本执行）。沿路线行走时，控制器不经过寻路直接朝前瞻点平滑引导，因此请将曲线绘制在可行走区域内；仅在从起点走向第一个路点以及一轮结束返回起点时使用导航寻路。演示项目中的骑士和孤岛游侠都使用了该组件（见[地点与 NPC](world-and-navigation.md#地点与-npc)）。

在关卡中（角色节点之外）用 `Path3D` 节点绘制路线。角色会严格遵循编辑器中显示的曲线（与 `PathFollow3D` 一致），由控制点位置、贝塞尔手柄和曲线的 **Bake Interval**（默认 0.2 米）决定：手柄为空且 **Bake Interval** 较短时形成直线段，拉出手柄则形成圆角弯道。巡逻启动时（调用 `restart()` 或启用 `enabled`），控制器沿烘焙曲线每隔 `sample_spacing` 采样路点。角色朝路线前方 `look_ahead` 处的点引导，平滑过弯并精准停在最后一个点。启用 `return_to_start` 时，角色会寻路返回起始位置、等待 `cycle_wait` 后继续循环（`repeat`）；关闭 `return_to_start` 时，则会在最后一点等待后再走回第一点。若希望角色全程贴合所绘曲线，请将角色放在第一个点上并在 `Curve3D` 上启用 **Closed**。对曲线的修改会在下一次巡逻启动时生效。脚本也可以通过 `set_route_points()` 直接提供点列；没有路线时角色会保持静止待命。

正前方有其他角色挡路时巡逻会停下：检测范围是从刚体碰撞体前方伸出 `blocking_distance`、向两侧各张开 `blocking_angle` 的手电筒形通道（位于身侧或身后的角色不会阻挡）。巡逻会在原地等待而不跳过当前路点，道路清空后继续前进。若持续受阻达 `blocked_delay`，每次停顿会触发一次 `blocked_long_enough(blocker)`（演示项目中的骑士会借此说出一句字幕台词）。要检测到挡路角色，巡逻刚体的碰撞掩码必须包含角色所在物理层（演示项目中为层 2）。

| 属性 | 默认值 | 说明 |
|---|---|---|
| `character`、`mover` | —（父刚体及其首个 `NavigationMover` 子节点） | 执行巡逻的 `CharacterBody3D` 及其直接 `NavigationMover` 子节点 |
| `route` | — | 要跟随的关卡 `Path3D` 曲线 |
| `sample_spacing` | 0.25 米 | 沿路线采样点之间的最大间距 |
| `look_ahead` | 0.75 米 | 沿路线前瞻瞄准的距离（数值越大过弯越圆润） |
| `enabled` | `true` | 设为 `false` 会原地停下；重新启用会从当前位置开启新一轮巡逻 |
| `repeat`、`return_to_start` | `true`、`true` | 持续循环巡逻；走完最后一点后返回起始位置 |
| `cycle_wait` | 10 秒 | 每完成一轮后的停顿时间（按游戏时间计时） |
| `waypoint_wait` | 0 秒 | 在每个原始 `Path3D` 控制点处的停留时长 |
| `blocked_delay` | 6 秒 | 触发 `blocked_long_enough(blocker)` 前所需的连续受阻时长 |
| `blocking_distance` | 1 米 | 刚体正前方的阻挡检测距离 |
| `blocking_angle` | 25° | 前方检测通道向单侧张开的半角 |

启用 `NavigationMover.use_navigation` 时，巡逻会先停在 `State.WAITING_FOR_NAVIGATION`，直到导航地图就绪。`stop()` 会立即急停角色并关闭 `enabled`。

信号：`state_changed(state, previous)`（当 `PatrolController.State` 在 `IDLE`、`WAITING_FOR_NAVIGATION`、`MOVING`、`BLOCKED` 和 `WAITING` 之间切换时触发）、`cycle_completed`（每完成一轮触发）以及 `blocked_long_enough(blocker)`（每次受阻达到 `blocked_delay` 后触发一次）。查询方法：`get_state()`、`get_blocker()`（当前阻挡巡逻的 `CharacterBody3D`，不处于 `State.BLOCKED` 时为 `null`）、`get_waypoint_index()`、`get_completed_cycles()` 以及 `get_blocked_time()`。

演示项目的 `PatrolActor`（`gdscript/npc/patrol_actor.tscn`）在此控制器之外封装了可切换模型、头顶名称标签以及注视挡路者反应（在 `state_changed` 时平滑转向 `get_blocker()`）：在关卡中实例化它并在 **Inspector**（检查器）中指定 **Route** 即可（见[巡逻](../editor_authoring.md#巡逻)）。

## CharacterDrive：是什么在驱动角色

`GroundCharacter` 不直接依赖 `NavigationMover`。每个物理刻，它都会向自己的 `drive`（一个 `CharacterDrive`，即移动驱动源）询问水平速度和朝向，然后自行处理重力、跳跃、冲刺、楼梯、跌落限制和 `move_and_slide()`。移动驱动源（drive）本身绝不移动刚体，这使得 `ground_character` 可以脱离 `click_to_move` 运行，或搭配任意自定义控制器。

内置的移动驱动源是 `NavigationMoverDrive`（`addons/iso_orbit/adapter_click_to_move_to_ground_character/`）：将其放在 `GroundCharacter` 下与 `NavigationMover` 并列，并把它的 `mover` 属性指向该移动控制器即可。玩家输入和 AI 仍直接向 `NavigationMover` 下达命令。`NavigationMoverDrive` 负责把速度、朝向与命令转发给 `GroundCharacter`，同步 `mover.sprinting`，并提供用于动画混合的奔跑/冲刺参考速度。缺失或放错位置的 `mover` 引用会在 **Scene**（场景）面板中显示配置警告。

自定义移动驱动源（例如载具、轨道移动或定制 AI 引导）只需继承 `CharacterDrive` 并实现以下契约：

| 方法 | `GroundCharacter` 期望的契约 |
|---|---|
| `compute_velocity(delta)` | 每个物理刻在运动前调用一次：返回期望的水平速度（米/秒） |
| `get_facing()` | 期望的模型朝向方向（单位水平向量） |
| `is_moving()` | 角色当前是否被主动命令移动（仅当为 `true` 时冲刺才会生效） |
| `set_sprinting(sprinting)` | 应用角色的冲刺裁决（由 `GroundCharacter` 结合请求、`can_sprint` 和体力决定） |
| `get_run_speed()`、`get_sprint_speed()` | 奔跑与冲刺参考速度（米/秒），在 `get_locomotion_blend()` 中分别映射到 `1` 和 `2` |
| `stop()` | 原地平滑停步（例如网络输入中断时） |
| `reset(facing)` | 立即停止并重置航向/朝向（属于 `teleport()` 的一部分，不作为命令发出） |
| `get_commands()`、`apply_command(command, first, second)` | 与 `command_given` 一致的命令参数个数映射（每条命令 0、1 或 2 个向量）；以及重放一条命令 |
| `create_state()`、`capture_state(into)`、`restore_state(from)`、`notify_replayed(before)` | 通过自定义 `CharacterDriveState` 进行状态快照与信号对账（见[从外部驱动与重放](#从外部驱动与重放)） |
| `set_replaying(replaying)` | 在回滚重放期间抑制驱动源及其底层组件的中间信号 |

带有完整快照状态的最小自定义 `CharacterDrive` 示例见 `tests/drive_checks.gd`。

## GroundCharacter

唯一直接移动角色刚体的节点。每个物理刻它会更新冲刺状态，从 `drive` 读取水平速度，应用跳跃与重力（或 `FallSettings`），交由 `LedgeGuard` 约束水平速度，执行 `move_and_slide()` 并在前后分别处理上台阶与下台阶，朝 `drive.get_facing()` 旋转视觉模型，最后发出状态信号。

在 **Inspector**（检查器）中，属性顶部为引用配置，其下分为 **Ground**、**Jump and fall**、**Sprint** 和 **Steps** 四个分组：

| 分组 | 属性 | 默认值 | 说明 |
|---|---|---|---|
| | `drive` | — | 必填的 `CharacterDrive`（通常为与 `NavigationMover` 并列的 `NavigationMoverDrive`）。仍引用已移除 `mover` 属性的 2.0 之前场景会在运行时记录错误并在编辑器显示警告 |
| | `visual` | — | 相对刚体朝 `drive.get_facing()` 旋转的模型容器（正面为 −Z） |
| | `visual_turn_speed` | 1080°/s | 视觉模型转向速度 |
| | `simulation_mode` | `AUTOMATIC` | 由谁推进物理刻：`AUTOMATIC`、`MANUAL`（`simulate()`）或 `REPLICA`（`show_state()`）。见[从外部驱动与重放](#从外部驱动与重放) |
| **Ground** | `max_step_height` | 0.3 米 | 无需跳跃即可跨上、且无需离地即可走下的最大台阶高度（`0` 禁用上下台阶） |
| **Ground** | `ledge_guard` | — | 可选的 `LedgeGuard` 子节点；未指定时角色可从任意高度边缘走落 |
| **Jump and fall** | `can_jump` | `true` | 允许跳跃；为 `false` 时 `jump()` 不起作用 |
| **Jump and fall** | `jump_height` | 1 米 | 脚底高于起跳点的最高顶点高度 |
| **Jump and fall** | `coyote_time` | 0.1 秒 | 离开边缘后的离地宽限时间（coyote time，土狼时间），期间仍可起跳 |
| **Jump and fall** | `jump_buffer_time` | 0.12 秒 | 落地前提前按下跳跃的跳跃输入缓冲时长 |
| **Jump and fall** | `gravity_scale` | `3` | 跳跃上升阶段的重力倍率，未设置 `fall` 覆写时也用于下落阶段（避免 RPG 奔跑速度下的漂浮感：1.6 米落差耗时 0.33 秒而非 0.57 秒） |
| **Jump and fall** | `fall` | — | 可选的 `FallSettings`，用于定制下落加速度和终端下落速度（见[下落](#下落)） |
| **Jump and fall** | `landing_min_speed` | 2.5 米/秒 | 触发 `landed` 信号的最小下落速度（更慢的着陆仅触发 `touched_floor`） |
| **Sprint** | `can_sprint` | `true` | 允许冲刺；冲刺途中关闭会平滑减速回到奔跑速度 |
| **Sprint** | `stamina` | — | 可选的 `Stamina`；未指定时冲刺不会耗尽体力 |
| **Sprint** | `sprint_tires` | `true` | 冲刺是否消耗体力 |
| **Sprint** | `sprint_duration` | 5 秒 | 满体力条可持续冲刺的秒数（每秒消耗 `max_value / sprint_duration`） |
| **Steps** | `steps_enabled` | `true` | 启用 `stepped` 信号和步态周期追踪（无腿角色可关闭） |
| **Steps** | `stride_length` | 1.5 米 | 相邻两次脚步之间的地面行进距离 |
| **Steps** | `first_step_distance` | 0.3 米 | 从静止起步到第一步的地面距离 |

最大可行走坡度由 `CharacterBody3D.floor_max_angle` 控制（**Inspector**（检查器）中的 **CharacterBody3D → Floor → Max Angle**，默认 45°）。更陡的表面在移动、楼梯和 `LedgeGuard` 中都一律视为墙壁。`up_direction` 必须保持为 `Vector3.UP`（+Y）。

调整胶囊尺寸或修改关卡楼梯时，请同步调整以下四项参数：保持 `max_step_height` 至少不低于你的台阶高度，`LedgeGuard.max_drop` 至少不低于 `max_step_height`，`NavigationMesh` 的 **Agents → Max Climb** 匹配可通行台阶高度（随后重新烘焙），并且如果希望下台阶时触发 `stair_taken` 事件，让 `floor_snap_length` 小于 `max_step_height`。演示项目采用 1.8 米高、0.35 米半径的胶囊，0.3 米的 `max_step_height`，0.5 米的 `LedgeGuard.max_drop`，以及 0.3 米 **Max Climb**、0.025 米 **Cell Height** 的 `NavigationMesh`（见[物理层与导航](world-and-navigation.md#物理层与导航)）。

刚体在关卡中可以带初始旋转（例如在编辑器中摆放的 NPC 或旋转后的 `PlayableHero`）：`GroundCharacter` 只相对刚体旋转 `visual`，并取刚体的 −Z 轴作为初始航向。之后可通过 `teleport(position, facing)` 或 `NavigationMover.face()` 改变朝向。

辅助组件可通过 `set_steps_suppressed(self, true)` 临时抑制脚步而不修改 `steps_enabled`，并用 `false` 解除抑制（`CharacterHover` 悬浮时即采用此方式）。只有当 `steps_enabled` 为 `true` 且没有任何组件持有抑制时，脚步才会计数（`is_counting_steps()`）。被释放的组件会在下一物理刻自动解除抑制。下落覆写也采用相同的归属模型（见[下落](#下落)）。

配置错误会在入树时打印警告，并可通过 `get_setup_warnings()` 查询：包括 `ledge_guard` 不是刚体子节点、`LedgeGuard.max_drop < max_step_height`、`floor_snap_length >= max_step_height`、启用 `can_jump` 但 `jump_height` 或 `gravity_scale` 为零、`fall.max_speed < landing_min_speed`，或 `up_direction` 不为 +Y。缺失 `drive` 或配置有误的 `NavigationMoverDrive` 也会在 **Scene**（场景）面板中实时显示配置警告。

将 `sprint_requested = true` 设为请求冲刺，调用 `jump()` 请求跳跃（玩家由 `CharacterActionInput` 调用，AI 也可直接调用同一 API）。

`teleport(position, facing)` 用于瞬移角色（例如前往出生点或切换关卡）：它会重置移动驱动源（`CharacterDrive.reset()`；对 `NavigationMoverDrive` 而言即 `NavigationMover.reset()`），重置 `LedgeGuard`，清零速度、加速度和转向率，重置物理插值（同时让 `CharacterHover` 瞬间到位），清空缓冲跳跃，并在提供 `facing` 时立即同时转向角色和 `visual`。体力和着地状态会保留，因此目标位置应落在地面上。最后发出 `teleported` 信号，让相机和拖尾瞬间跟到新位置。传送不会通过 `command_given` 发出：例如在网络游戏中，由服务器把角色放到应在的位置，玩家的游戏随之跟进。

由于 Godot 物理服务器会在下一个物理步才更新运动学刚体的位置，在那个物理步之前，物理查询仍会在旧位置找到刚体。新生成的角色请先摆放到目标位置再加入场景树，不要入树后再传送。在同一帧内传送的多个角色，在那个物理步之前同样无法在物理查询中看到彼此。

`GroundCharacter.teleport()` 不会改变玩家输入或相机状态。对于玩家英雄，请调用 `PlayableHero.teleport()` 或 `PlayableHero.place_at()`（见[可操控英雄](levels.md#可操控英雄)），它们还会一并取消活动中的鼠标输入并让相机瞬间到位。若直接调用 `GroundCharacter.teleport()`，请先调用 `PointClickMoveInput.cancel()` 并把 `teleported` 连接到 `OrbitCameraRig.snap()`。

当 `Engine.time_scale` 为 `0` 时，物理刻仍以 `delta = 0` 执行，角色会冻结：位置、`get_move_velocity()`、状态、步态相位、`CharacterHover` 和 `HandSway` 全部保持原值，而加速度与转向率报告 `0`。时间恢复后，一切都从这些值继续。冻结期间到达的输入仍会传到角色（冲刺请求和地面跳跃会触发）；若需在暂停时屏蔽输入，请设置 `PlayableHero.controls_enabled = false`。

### 角色报告的状态与事件

动画、视觉特效、音频和界面无需从原始速度反推角色状态：离散事件通过信号推送，连续量则可在每帧或每个物理刻通过查询方法读取。

| 信号 | 触发时机 |
|---|---|
| `state_changed(state, previous)` | `get_state()` 发生变化时。在物理刻末尾、该刻所有其他信号之后发出 |
| `stepped(sprinting)` | 有一只脚触地（`get_step_foot()` 指出左右脚）：在地面每行进 `stride_length` 触发一次，从静止起步的第一步在 `first_step_distance` 处触发。脚步按距离而非时间计数：奔跑时约 3.7 步/秒，冲刺时约 5.5 步/秒，顶墙或滞空时不触发 |
| `jumped` | 角色蹬地起跳时；同一物理刻稍后会触发 `left_floor` |
| `left_floor` | 角色因起跳或走下边缘而进入空中。在 `max_step_height` 范围内走下台阶不会触发 |
| `touched_floor(fall_speed)` | 角色在任意滞空过程后重新着地（与每次 `left_floor` 一一配对）；`fall_speed` 为触地时的向下速度，单位米/秒 |
| `landed(impact_speed)` | 触地速度不低于 `landing_min_speed` 的 `touched_floor` 事件：表示重落地而非轻触 |
| `sprint_changed(sprinting)` | 冲刺开始（`true`）或结束（`false`） |
| `stair_taken(height)` | 角色踏上或走下台阶：`height` 为地面到地面的高度差，单位米（上为正、下为负；演示项目中为 ±0.2 米），在刻末、`state_changed` 之前发出。低到足以让胶囊底部直接滚过的台阶（`radius × (1 − cos floor_max_angle)`，此处为 0.1 米）或由 `floor_snap_length` 自动贴下的落差不会触发 |
| `teleported` | 在 `teleport()` 末尾发出，通知跟随者（相机、拖尾）直接瞬移到新位置，而不是横跨地图插值 |
| `command_given(command, first, second)` | 下达命令时触发：`jump()` 或驱动源命令（`CharacterDrive.command_given`，经由 `NavigationMoverDrive` 转发 `NavigationMover` 命令），携带命令名和最多两个向量（见[从外部驱动与重放](#从外部驱动与重放)） |

| 状态（`GroundCharacter.State`） | 含义 |
|---|---|
| `IDLE` | 在地面上且移动速度低于 `IDLE_SPEED`（0.1 米/秒），包括顶着墙推挤的情况 |
| `RUNNING` | 在地面上，移动速度不低于 `IDLE_SPEED`，未冲刺 |
| `SPRINTING` | 在地面上且正在冲刺 |
| `JUMPING` | 起跳离地后向上升腾阶段，直至到达顶点 |
| `FALLING` | 滞空且向下坠落，无论来自跳跃顶点之后还是走下边缘 |

| 查询 | 返回值 |
|---|---|
| `get_state()` | 当前 `GroundCharacter.State` 枚举值 |
| `get_move_velocity()`、`get_move_speed()` | 刚体实际走过的水平速度与速率（米/秒）。与 `CharacterBody3D.get_real_velocity()` 不同，它包含上台阶的位移，并在 `Engine.time_scale` 为 `0` 时保留上一个值 |
| `get_locomotion_blend()` | 归一化的一维动画混合值：站立为 `0`（低于 `IDLE_SPEED`），基础奔跑速度为 `1`，满速冲刺为 `2`，不受具体速度调参影响 |
| `get_local_movement()` | 模型局部水平平面上的二维动画混合值：`x` 为右（负为左），`y` 为前（负为后），向量长度等于 `get_locomotion_blend()`。示例：奔跑 `(0, 1)`，冲刺 `(0, 2)`，向右侧移 `(1, 0)`，向左侧移 `(−1, 0)`，左前斜跑 `(−0.71, 0.71)`，后退 `(0, −0.7)` |
| `get_local_acceleration()` | 同一局部坐标系下的水平加速、制动与转向惯性（米/秒²：`y > 0` 加速，`y < 0` 制动，`x < 0` 左转）。由驱动速度计算得出，因此上台阶不会产生尖峰，撞墙也不会造成污染 |
| `get_turn_rate()` | 模型角转向速率（弧度/秒）：左转为正，右转为负 |
| `get_air_time()` | 滞空持续秒数；着地时为 `0` |
| `get_step_phase()` | 浮点数形式的累计步数：每次脚步触发落在整数点，小数部分随两步间的行进距离线性增长 |
| `get_gait_cycle()` | 落在 `[0, 1)` 内的双步步态周期：左脚落地为 `0`，右脚落地为 `0.5` |
| `get_step_foot()` | 最近一步的落脚：`Foot.LEFT` 或 `Foot.RIGHT`（左右交替，停步后再起步也不例外） |
| `is_sprinting()`、`is_exhausted()`、`get_jump_speed()` | 当前是否在冲刺；体力是否处于力竭状态；一次跳跃的向上起跳初速度（米/秒） |
| `is_on_ground()` | 上一物理刻的着地状态，或在网络副本（network replica，`SimulationMode.REPLICA`）上返回同步的着地标志。在视觉、音频和 UI 中请优先使用此方法而非 `is_on_floor()`，以保证网络副本同样有效 |
| `get_ground_normal()`、`get_ground_angle()` | 脚下地面的法线（滞空时为 `Vector3.ZERO`）以及弧度制坡度角（平地或滞空时为 `0`）。对本地模拟角色和网络副本均有效 |
| `get_ground_height(point, above, below)` | `point` 下方可站立地面沿 `up_direction` 的高度（米），沿刚体碰撞掩码从 `point` 上方 `above` 米向下方 `below` 米发射单条射线。未命中可站立地面或射线起点位于几何体内部时返回 `NAN` |
| `get_ground_surface(point, above, below)` | 与 `get_ground_height()` 相同的射线检测，返回一个 `GroundSurface`（`position`、`height`、`normal`、`collider`、`get_slope_angle()`）或 `null` |
| `is_counting_steps()` | 当 `steps_enabled` 为 `true` 且当前没有任何组件抑制脚步时返回 `true` |
| `get_fall_settings()` | 当前生效的 `FallSettings`：优先级最高的覆写（同优先级取最新注册），否则为 `fall`，若均无则返回 `null`（使用无上限的 `gravity_scale`） |

常见需求对应的推荐 API：

- **移动动画混合：** 将 `get_locomotion_blend()` 传给 `BlendSpace1D`（节点在 `0`、`1`、`2`），需要支持侧移和后退时将 `get_local_movement()` 传给 `BlendSpace2D`。
- **速度驱动的特效与音频：** 使用 `get_move_velocity()` 替代 `CharacterBody3D.get_real_velocity()`。`get_real_velocity()` 会在每次上台阶时骤降（因为 `GroundCharacter` 在 `move_and_slide()` 之外重定位了刚体），且在 `Engine.time_scale` 为 `0` 时会变成 `NAN`（`0 / 0`）。
- **次级惯性**（手持道具、模型倾斜、披风）：读取 `get_local_acceleration()`。
- **转向倾斜与原地转身：** 读取 `get_turn_rate()`。因为它是角速度而非角度，转向期间每刻都会波动并在朝向对齐后回落到 `0`——驱动姿态前应先平滑。
- **短暂踏空与长距离下落：** 读取 `get_air_time()`，在跨过小落差时跳过下落动画，或按滞空时长缩放落地强度。
- **`touched_floor` 与 `landed`：** 务必用 `touched_floor` 退出滞空动画状态（每次 `left_floor` 都保证配对触发）；把 `landed` 留给重落地反馈，例如落地闷响、屏幕震动或下蹲缓冲。
- **脚印、扬尘与分脚音效：** 在 `stepped` 处理函数中检查 `get_step_foot()`。
- **脚步材质、坡面贴合与足部 IK：** 使用 `get_ground_normal()`、`get_ground_angle()` 或 `get_ground_surface()`（还可拿到命中的 `collider`，且在网络副本上表现一致）。
- **楼梯音效或上阶点缀：** 连接 `stair_taken(height)`。不要用它来做爬阶视觉平滑——信号触发时刚体已经站在台阶上了。

当脚步被禁用或抑制（`is_counting_steps()` 返回 `false`）时，`stepped` 不会触发，`get_step_phase()`、`get_gait_cycle()` 和 `get_step_foot()` 会冻结在上一次的值；腿部动画在此状态下不应继续追踪它们。奔跑、跳跃和上下楼梯不受影响。

`HandSway` 就是根据 `get_step_phase()` 驱动法杖摆动的；骨骼动画也可以遵循同样模式。驱动 `AnimationTree` 的标准做法是在每帧通过查询更新混合参数，并通过信号触发状态转换：

```gdscript
@export var character: GroundCharacter
@export var tree: AnimationTree


func _ready() -> void:
	character.state_changed.connect(_on_state_changed)
	character.landed.connect(func(_speed: float) -> void:
		tree.set("parameters/land/request", AnimationNodeOneShot.ONE_SHOT_REQUEST_FIRE))


func _process(_delta: float) -> void:
	# BlendSpace1D 在 0 处站立、1 处奔跑、2 处冲刺；需要侧移时改用 BlendSpace2D 和 get_local_movement()。
	tree.set("parameters/ground/blend_position", character.get_locomotion_blend())


func _on_state_changed(state: GroundCharacter.State, _previous: GroundCharacter.State) -> void:
	var in_air := state == GroundCharacter.State.JUMPING or state == GroundCharacter.State.FALLING
	var playback: AnimationNodeStateMachinePlayback = tree.get("parameters/playback")
	playback.travel("air" if in_air else "ground")
```

若要杜绝滑步，请按距离而非流逝时间驱动奔跑循环：将动画定位到 `get_gait_cycle()` 乘以片段时长（通过 `AnimationTree` 中的 `TimeSeek` 节点，或用 `seek()` 更新暂停中的 `AnimationPlayer`）。制作循环动画时让左脚在时间 `0` 处落地。

### CharacterMonitor：文本形式的状态面板

一个用于显示 `GroundCharacter` 实时查询值与近期信号的 `Label`，适合动画调参和调试。因为它只读取上述公开信号和查询（包括 `get_ground_angle()`，因此网络副本上也能显示坡度），其脚本本身也是一个可直接参考的集成示例。运行时重新赋值 `character` 会断开上一个角色、清空事件日志并连接到新角色。演示项目改用调试面板显示同样的状态（`DebugPanels/Dock/CharacterState`，数据来自 `get_debug_facts()` 和 `get_debug_log()`），可通过 **设置 (F10) → 界面 → 角色状态和事件** 开关；网络演示中按 Tab 切换观战玩家时，面板会随之指向当前观战的玩家。

```
奔跑
速度 5.5 米/秒 · 混合 1.00
向前 +1.00 · 向右 +0.00
转向 +0°/秒
在地面 · 坡度 0°
第 38 步 · 左脚 · 周期 0.03
体力 100%

11.83 秒  跳跃 → 下落
12.08 秒  以 7.8 米/秒触地
12.08 秒  以 7.8 米/秒落地
12.08 秒  下落 → 奔跑
12.35 秒  迈步，右脚
12.62 秒  迈步，左脚
```

逐行说明：

1. 来自 `get_state()` 的当前状态。
2. 实际水平速率（`get_move_speed()`）和一维混合值（`get_locomotion_blend()`）。
3. 局部移动（`get_local_movement()`）：向前 `+1.00` 为全速奔跑，`−0.70` 为后退；向右 `−1.00` 为向左侧移。
4. 模型转向速率（`get_turn_rate()`），以度/秒显示（左转为正）；对齐后回落到 `0`。
5. 着地状态与坡度角（`get_ground_angle()`），或滞空时长与垂直速度。
6. 步数、最近落脚（`get_step_foot()`）和步态周期（`get_gait_cycle()`）；脚步被抑制时显示“无脚步”。
7. 体力百分比，冲刺锁定期间附加“力竭”。

状态行下方按从旧到新的顺序列出最近事件及其时间戳。面板可见时每帧重建文本；隐藏时跳过文本格式化，但仍继续缓存事件（并在 `log_events` 为 `true` 时打印日志）。

| 属性 | 默认值 | 说明 |
|---|---|---|
| `character` | — | 要监视的 `GroundCharacter`（留空默认取父节点；运行时可安全重绑） |
| `history_size` | `6` | 状态行下方显示的最近事件条数（`0` 隐藏日志） |
| `log_events` | `false` | 同时将每条事件连同时间戳与角色名打印到 **Output**（输出） |
| `include_steps` | `true` | 是否记录高频的 `stepped` 和 `stair_taken` 事件 |

方法：`get_text_now()`、`get_state_lines()`、`get_event_lines()`、`get_state_name(state, translated)`。屏幕显示文本通过 `tr()` 进行本地化；**Output**（输出）日志保持英文。

### 楼梯与斜坡

**斜坡**由 `move_and_slide()` 原生处理：刚体可攀爬不超过 `floor_max_angle` 的斜面，并在更陡的墙面前停下。启用 `floor_constant_speed`（演示项目默认开启）后，在坡道上奔跑能保持恒定速度。

**楼梯：** 胶囊体自然滚上台阶的上限仅为 `radius × (1 − cos floor_max_angle)`（0.35 米胶囊约为 0.1 米）。更高但不超过 `max_step_height` 的台阶会由系统显式处理：

- **上台阶：** 当水平移动（向前探测 5 厘米）碰到陡到无法行走的墙面时，`GroundCharacter` 会试探跨阶：向上抬升最多 `max_step_height`（受天花板限制），沿本刻水平位移前移，再向下落到可行走表面。接着通过射线验证落脚高度不超过脚底上方 `max_step_height`，从而拒绝对 0.4 米方块或陡坡误判。刚体会在 `move_and_slide()` 结算前移动到台阶上。
- **下台阶：** 若本刻开始前着地、结束后却在未起跳的情况下离地，向下检测会把刚体贴合到 `max_step_height` 内的可站立地面，避免触发 `left_floor` 和坠落。
- 每次成功处理的上下台阶都会发出 `stair_taken(height)`，携带地面到地面的高度差（演示项目楼梯为上阶 +0.2 米、下阶 −0.2 米）。
- 因为圆底胶囊会在完全越过阶缘前就以不可行走角度碰触台阶边缘，上台阶会以 2 厘米步进向前试探，使刚体略微超过本刻标称位移几厘米。

每级台阶大约需要一个物理刻越过阶缘，期间 `get_move_speed()` 会短暂降至约 70%（`HandSway` 读取 `get_local_acceleration()`，因此不受影响）。对于长段楼梯，使用隐形斜坡碰撞体可以获得最丝滑的移动效果。

在物理层面，刚体会立刻跨上台阶（对于 0.2 米台阶，接触刻抬升约 0.1 米，随后两三刻完成其余部分）。物理插值会将其分摊到多个渲染帧中，但屏幕上仍会有短暂的垂直阶跃；`CharacterHover` 能让模型平滑滑过楼梯，而 `OrbitCameraRig.height_follow_time`（演示项目中为 0.15 秒；见[相机属性](camera.md#属性)）可平滑相机的垂直跟随。

请保持导航网格与可行走台阶高度一致：演示项目中 **Agents → Max Climb** 设为 0.3 米，与 `max_step_height` 相同（见[物理层与导航](world-and-navigation.md#物理层与导航)）。

### 跳跃

起跳初速度为 `v = √(2·g·h)`。在起跳那一物理刻（包括离地宽限时间内的跳跃），刚体直接获得 `v − g·dt/2` 且该刻不再叠加重力，使后续每一刻都落在精确抛物线上，从而让跳跃顶点高度与物理刻率无关（直接赋予 `v` 会在 60 Hz 下多冲出 `v·dt/2`，跳到 1.064 米而非 1 米）。演示项目中，在 `gravity_scale = 3` 下一次 1 米高的跳跃滞空 0.52 秒。

滞空期间水平引导照常生效。`LedgeGuard` 绝不阻挡跳跃——从边缘起跳被视为有意行为。

### 下落

越过跳跃顶点或走下边缘后的向下运动遵循一份 `FallSettings` 资源——可能是 `GroundCharacter.fall`，也可能是某个生效中的组件覆写。跳跃上升始终使用 `gravity_scale`，因此无论下落设置如何，`jump_height` 都保持不变。未配置 `FallSettings` 时，重力统一乘以 `gravity_scale` 且没有终端速度上限。配置 `FallSettings` 后，水平区域重力仍正常生效，向上的重力（如上升气流）也不会被改动。

| 属性 | 默认值 | 说明 |
|---|---|---|
| `gravity_scale` | `0` | 下落重力倍率（较小的值会让下落比跳跃上升更缓慢）。`0` 表示沿用角色的 `gravity_scale` |
| `max_speed` | 0 米/秒 | 终端下落速度（`0` 取消上限） |
| `braking_time` | 0.3 秒 | 被向下抛掷或在下落中途启用时，消减 95% 超出 `max_speed` 的多余下落速度所用时间（`0` 立即钳制） |

组件可通过 `set_fall_override(self, settings, priority)` 临时覆写 `fall`，传入 `null` 即可释放。多个覆写同时存在时，优先级高者胜出（默认 `0`），同优先级下最后注册的来源胜出（更新同一来源的设置或优先级会保留其原注册顺序）。角色自身的 `fall` 属性绝不会被改写，所有覆写释放（或来源对象被销毁）后会自动恢复。`get_fall_settings()` 返回当前生效的 `FallSettings`。`CharacterHover` 每次升起时以优先级 `0` 注册其 `fall` 覆写（见 [CharacterHover：下落](characters.md#下落)），因此优先级为 `1` 的玩法法术覆写始终优先于它。

`touched_floor` 和 `landed` 都会报告触地时的向下速度。当 `max_speed < landing_min_speed` 时，普通跳跃只会触发 `touched_floor`（仅当角色在制动至低于 `landing_min_speed` 之前就落地时才会触发 `landed`）。在角色自身设置 `fall.max_speed < landing_min_speed` 会输出配置警告，而演示项目中的 `CharacterHover` 正是有意利用它实现轻柔的悬浮触地。`max_speed` 等于 `landing_min_speed` 时会触发 `landed`。

演示项目的英雄未设置 `fall`，其 `CharacterHover` 绑定了 `gdscript/player/player_floating_fall.tres`（`gravity_scale = 0.5`，`max_speed = 2 m/s`），把一次 1 米跳跃的滞空时间拉长到 0.95 秒并以 2 米/秒轻柔触地，对比普通状态的 0.52 秒和 7.8 米/秒。自定义刚体也可以直接调用 `FallSettings.get_next_speed(speed, acceleration, delta)` 和 `get_gravity_scale(own)`。

## 冲刺与体力

当 `sprint_requested` 为 `true` 且角色正被主动命令移动（通过点击、按住、左键 + 右键或右键 + WASD）时，速度会乘以 `sprint_speed_multiplier` 并消耗 `Stamina`。原地站立时按住 Shift 不会消耗体力。体力降至 `0` 后角色进入力竭状态并降回基础速度，直到体力恢复到 `recover_ratio`，此时如果仍按住 Shift 便会自动恢复冲刺。

`Stamina` 与 `GroundCharacter` 解耦：

| 属性 | 默认值 | 说明 |
|---|---|---|
| `max_value` | `100` | 满体力值 |
| `recovery_rate` | 12.5 / 秒 | 从空槽回满需 8 秒 |
| `recovery_delay` | 1 秒 | 停止消耗后开始恢复前的等待延迟 |
| `recover_ratio` | `0.3` | 解除力竭所需的恢复比例（1 秒延迟 + 2.4 秒恢复） |

方法：`spend(amount)`、`can_spend()`、`get_ratio()`、`is_exhausted()`、`refill()`。信号：`changed(ratio)`、`exhausted_changed(exhausted)`（供 HUD 中的 `StaminaBar` 消费）。

默认情况下，`Stamina` 在自身的 `_physics_process()` 中恢复（`recovers_by_itself = true`）。处于 `SimulationMode.MANUAL` 的 `GroundCharacter` 会关闭该标志，并在 `simulate()` 末尾调用 `Stamina.advance(delta)`，确保回滚物理刻中的体力恢复具有确定性。`capture_state(into)`、`restore_state(from)` 和 `notify_replayed(before)` 通过 `StaminaState` 对体力进行快照与信号对账。

## LedgeGuard

阻止着地角色走下深于 `max_drop` 的落差。`GroundCharacter` 在 `move_and_slide()` 之前调用 `constrain(velocity, delta)`。如果本刻水平移动会让角色悬空于深坑之上，`LedgeGuard` 会将速度向量旋转到沿边缘最近的安全方向，并按转角余弦缩放速率（与贴墙滑动一致）。径直冲向悬崖时角色会停下。

| 属性 | 默认值 | 说明 |
|---|---|---|
| `enabled` | `true` | 启用跌落防护（关闭后会立即清除当前生效的约束） |
| `max_drop` | 0.5 米 | 深于此值的落差会被拦住；较浅的落差允许跨越（仅 `GroundCharacter.max_step_height` 以内的落差会走下而不坠落） |
| `edge_margin` | 0.15 米 | 角色中心与边缘之间保持的最小水平安全距离 |
| `margin_probes` | `6` | 均匀分布在 `edge_margin` 圆周上的探测射线数量 |
| `probe_height` | 0.5 米 | 射线高于脚底的起始高度，以便探测上坡或台阶 |
| `floor_mask` | `0` | 视为可站立地面的物理层（`0` 沿用刚体的 `collision_mask`） |
| `slide_iterations` | `6` | 细化滑动角度的二分迭代次数（`6` 次精度约 1.4°） |

`LedgeGuard` 的信号与方法：

- `constraining_changed(constraining)`：防护开始（`true`）或停止（`false`）阻挡或沿边缘引导角色时发出——可用于边缘失衡/维持平衡动画、脚下提示特效或 HUD 提醒。
- `is_constraining()`：如果防护在其上一个物理刻阻挡或沿边缘引导了水平移动，则返回 `true`。
- `reset()`：清除当前生效的约束，若此前报告过 `true` 则发出 `constraining_changed(false)`（`GroundCharacter` 在起跳、`teleport()` 以及网络副本上的 `show_state()` 时会自动调用）。
- `notify_restored()`、`set_replaying(replaying)`、`notify_replayed()`：由 `GroundCharacter` 在状态恢复和重放前后调用。`restore_state()` 之后，防护会忘记上一次的结果而不发出信号，因为实际上什么都没发生；在防护再次运行之前，`is_constraining()` 返回 `false`。重放期间信号会被暂缓；重放之后，以及恢复后的下一个物理刻，只有当结果与监听者上次收到的不同时才会发出信号。

射线开销在开阔地面为每刻 7 条，在悬崖边缘最多 98 条，滞空时为 0 条。可站立表面坡度不得超过 `floor_max_angle + GroundCharacter.FLOOR_ANGLE_MARGIN`。如果在 `floor_mask` 中勾选了刚体 `collision_mask` 中不存在的层，会触发配置警告，因为这会让防护把非实体表面误判为安全地面。

## 从外部驱动与重放

外部控制器——例如输入重放记录器或客户端预测网络层——可以一次推进 `GroundCharacter` 一个物理刻，并将其回卷到更早的快照。`GroundCharacter.simulation_mode` 决定由谁驱动物理刻：

| 模式（`GroundCharacter.SimulationMode`） | 由谁推进物理刻 | 典型用途 |
|---|---|---|
| `AUTOMATIC` | `GroundCharacter._physics_process()` | 单人游戏；服务端 NPC |
| `MANUAL` | 外部调用方通过 `simulate(delta)` 推进（每刻一次，或在回滚重放时一帧内推进多刻） | 录制输入重放；客户端与服务端双方预测的玩家角色 |
| `REPLICA` | 外部调用方通过 `show_state(state, delta, snap)` 展示收到的快照 | 在其他对等端模拟的角色之网络副本（network replica） |

- **命令。** 每条角色命令都通过 `command_given(command, first, second)` 发出，包含命令名和最多两个 `Vector3` 参数：`jump()` 以及当前移动驱动源的命令（使用 `NavigationMoverDrive` 时为 `move_to()`、`steer()`、`stop()`、`halt()` 和 `face()`）。`get_commands()` 返回支持的命令及其向量参数个数，`apply_command(command, first, second)` 用于重放单条命令。记录每个物理刻的命令及 `sprint_requested` 就足以完整重现模拟。即使 `can_jump` 为 `false`，`jump()` 仍会发出：命令记录的是玩家意图，是否执行由 `GroundCharacter` 决定。`teleport()` 和 `CharacterDrive.reset()` 属于状态重置，不是命令。
- **状态快照。** 为每个槽位调用一次 `create_state()` 以分配与当前驱动源和 `Stamina` 匹配的可复用 `CharacterState`。`capture_state(into)` 将全部按刻变化的数据拷贝进 `into`：刚体变换、速度、地面接触、跳跃与下落计时器、步态相位、视觉偏航角、`State`、`sprint_requested`、当前冲刺标志、累计计数器（跳跃、落地、台阶、传送）、驱动源状态（`NavigationMoverDrive` 对应含路径的 `MoverState`）、`StaminaState` 以及刻组件状态（如 `CharacterHover` 的升降进度）。`restore_state(from)` 恢复所有这些数据而不移动刚体、也不触发信号；同时会在刻组件重新注册后恢复存活下落覆写的相对激活顺序，保证同优先级覆写的裁决一致；快照之后新激活的覆写保持较新，已销毁的覆写不会被复活。被标记为 `path_dirty` 的 `MoverState` 会在下一刻重建路径。
- **二进制序列化。** `CharacterState.write(buffer, part)` 和 `read(buffer, part)` 通过 `StreamPeerBuffer` 按三种切片（`CharacterState.Part`）序列化快照：
  - `FULL`：完整的本地快照，包含导航路径和存活下落覆写的实例 ID（仅存 ID，不持有对象引用），用于本地回滚重放。
  - `OWNER`：发送给所属玩家的权威服务端纠偏数据，保留客户端本地驱动数据与下落覆写实例 ID（且在目的地一致时复用客户端现有路径）。网络切片绝不发送或比较远端实例 ID。
  - `VISIBLE`：供网络副本消费的最小表现快照。

  `read()` 会拒绝截断的缓冲区、非有限浮点数以及超过 1024 个点的路径并返回 `false`；由于失败的读取可能只写入部分字段，请先读入临时 `CharacterState`。`differs_from(other, position_tolerance)` 通过比较位置、速度、着地状态、状态枚举、冲刺、跳跃与传送计数器、目的地和体力，判断是否需要触发预测纠偏。出于性能考虑，`MoverState.path` 与 `NavigationMover` 共享数组引用——务必赋值新数组而不要原地修改 `path`。
- **刻组件。** 任何会影响物理刻行为的辅助组件——例如施加下落覆写并抑制脚步的 `CharacterHover`——都通过 `add_tick_component(component)` 注册一个 `CharacterTickComponent`（例如在 `_ready()` 中）。`GroundCharacter` 会在每次 `simulate()` 和 `show_state()` 末尾步进已注册的组件，将 `teleport()` 转发给它们（使 `CharacterHover` 跳过升起动画），在重放期间推迟它们的信号，并将各组件的 `CharacterComponentState` 存入 `CharacterState.components`。回滚重放后发生传送时仅发出 `teleported`，因为恢复的快照中已经包含了组件效果。在组件注册前就分配好的快照会在下一次 `capture_state()` 时自动补建其槽位。若没有刻组件，回滚物理刻就会读到组件在回滚后的最新状态（例如在纠偏窗口内切换覆写会导致连锁误预测）。
- **重放后的信号对账。** 用 `set_replaying(true)` 与 `set_replaying(false)` 包裹回滚物理刻，使 `GroundCharacter`、其移动驱动源、`NavigationMover`、`Stamina`、`LedgeGuard` 以及刻组件共同抑制中间信号。随后传入回滚前拍摄的快照调用 `notify_replayed(before)`，仅发出净状态差异：冲刺、目的地变更、到达或取消、路径更新、体力、跌落约束以及 `state_changed`。地面接触按配对规则对账——回滚前着地、重放后滞空会发出 `jumped`（若跳跃计数增加）和 `left_floor`；回滚前滞空、重放后着地会发出 `touched_floor` 和 `landed`（若落地计数增加）——确保每次 `left_floor` 都与 `touched_floor` 成对出现。脚步不会重发，因为它们已在原始物理刻触发过。如果传送计数增加，则会重置物理插值并发出 `teleported`。
- **网络副本（`REPLICA`）。** 一份 `VISIBLE` 快照包含远端网络副本所需的全部信息：位置、实际水平与垂直速度、模型朝向、着地状态、下落速度、冲刺、`State`，以及跳跃、落地（含末次冲击速度）、台阶（含末次高度）和传送计数器。每个物理刻调用 `show_state(state, delta, snap)` 即可驱动 `REPLICA` 角色。`CharacterState.interpolate(older, newer, weight)` 在两份 `VISIBLE` 快照间插值（跨越传送时保持 `older`），`extrapolate(from, seconds)` 可沿地面短暂外推。网络副本会发出与模拟角色相同的表现信号——冲刺、跳跃、触地、落地、台阶、基于距离的脚步、模型转向和 `state_changed`——并支持相同的查询（速度、混合值、局部移动与加速度、步态相位及地面法线/坡度）。由于离散事件使用单调递增计数器，即使跳过个别服务端物理刻也不会漏掉事件。传入 `snap = true` 或收到递增的传送计数都会让网络副本立即到位、重置物理插值并让 `CharacterHover` 瞬间对齐。
- **着地与体力规则。** 视觉与调试组件（`CharacterHover`、`HandSway`、`CharacterMonitor`）应查询 `is_on_ground()` 和 `get_ground_angle()` 而不是 `is_on_floor()`，因为 `REPLICA` 刚体是直接设置位置而不调用 `move_and_slide()` 的。在 `MANUAL` 模式下，`GroundCharacter` 会关闭 `Stamina` 自身的物理循环并在 `simulate()` 末尾调用 `Stamina.advance(delta)`，确保回滚刻中的体力恢复完全确定。

模拟是确定性的：给定相同的起始 `CharacterState`、命令与 `sprint_requested`，`simulate()` 会产出完全一致的物理刻。在 `tests/replay_checks.gd` 中，由外部驱动的英雄在包含楼梯、冲刺与跳跃的 220 个物理刻中与 `AUTOMATIC` 英雄完全吻合；回滚重放后的每个快照和路径偏差均在 0.1 毫米以内。序列化能无损往返所有字段，在 `OWNER` 更新中保留所属客户端的路径，拒绝损坏的缓冲区，并能以完全一致的跳跃、落地、台阶、冲刺、状态和传送驱动 `REPLICA`（脚步总数误差至多为 1）。

## 实测表现

无头场景测试套件（`tests/movement_checks.gd`、`tests/character_actions_checks.gd` 和 `tests/character_state_checks.gd`）在每秒 60 个物理刻下对随附英雄进行了验证：

- 在默认 5.5 米/秒速度和 0.18 秒加速时间下，英雄在 0.18 秒内达到 95% 速度，并从 95% 速度用约 0.20 秒制动停稳。制动中重新指定目标会保留速度，点击身后则通过平滑弧线转身。
- 冲刺可达 8.25 米/秒；体力耗尽后进入力竭，恢复超过 `recover_ratio` 且仍按住 Shift 时自动恢复冲刺。
- 1 米高的跳跃精准到达 1.000 米顶点，滞空约 0.52 秒；跳跃输入缓冲与离地宽限时间均能稳定触发。
- 演示项目的 0.2 米楼梯上下过程不离地，每级均触发 `stair_taken`。0.4 米方块与 50° 斜坡会阻挡前进。`LedgeGuard` 能拦停径直冲出平台边缘的奔跑、引导斜向奔跑沿边缘滑动，并准确报告 `constraining_changed`。
- 启用 `CharacterHover` 的 0.5 倍下落重力与 2 米/秒终端速度后，跳跃顶点仍保持 1 米，而触地速度降至 2 米/秒（低于 2.5 米/秒的 `landing_min_speed` 阈值）。每次修改胶囊尺寸、碰撞体、导航网格设置或参数资源后，请重新运行验证。

---

*本页对应 Iso & Orbit 2.0.0。*
