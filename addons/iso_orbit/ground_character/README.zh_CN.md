<!-- translation of addons/iso_orbit/ground_character/README.md @ f04163af6cd9 -->
# 地面角色

[← 文档目录（演示仓库）](../../../docs/zh_CN/index.md)

[English](README.md) · [Español](README.es.md) · [日本語](README.ja.md) · [Português (Brasil)](README.pt_BR.md) · [Русский](README.ru.md) · [Türkçe](README.tr.md) · **简体中文**

> 本文是[英文原文](README.md)的翻译。两者不一致时，以英文版为准。

开箱即用的 3D 角色刚体（`GroundCharacter`），内置重力、与物理刻率无关的跳跃（离地宽限时间（coyote time，土狼时间）与跳跃输入缓冲）、可定制的下落重力与终端速度、带体力系统的冲刺、上下楼梯，以及可选的跌落防护。水平移动来自可插拔的 `CharacterDrive`（移动驱动源，配合 `NavigationMover` 请使用 `adapter_click_to_move_to_ground_character`，或自行编写驱动源）。暴露信号与查询供动画、特效、音频和界面使用——包括地面表面/法线/坡度查询、`CharacterSounds`、`CharacterMonitor`、`HandSway`、`CharacterHover` 与 `CharacterAppearance`。

这是 Iso & Orbit 的一部分。已在 Godot 4.7.2 和 4.8 上通过测试。采用 MIT 许可证（见 `LICENSE`）。

## 内容

| 文件 | 类 | 职责 |
|---|---|---|
| `ground_character.gd` | `GroundCharacter`（`CharacterBody3D`） | 重力、跳跃、冲刺、楼梯、`move_and_slide()`、视觉转向、状态/动画信号与查询（`get_ground_surface()`、`get_ground_normal()`、`get_ground_angle()`）、`teleport()`、外部步进（`simulation_mode`、`simulate()`）、命令、快照及 `REPLICA` 播放（`show_state()`） |
| `ground_surface.gd` | `GroundSurface`（`RefCounted`） | 可站立地面命中信息（`position`、`height`、`normal`、`collider`、`get_slope_angle()`） |
| `character_drive.gd` | `CharacterDrive`（`Node`，抽象类） | 按物理刻（physics tick）提供水平速度、朝向、奔跑/冲刺参考速度、命令及重放状态 |
| `character_state.gd` | `CharacterState`（`RefCounted`） | 完整的单刻快照，可按 `FULL`、`OWNER` 和 `VISIBLE` 三种切片序列化 |
| `character_drive_state.gd` | `CharacterDriveState`（`RefCounted`，抽象类） | 驱动源专属状态基类 |
| `character_tick_component.gd`、`character_component_state.gd` | `CharacterTickComponent`、`CharacterComponentState`（`RefCounted`，抽象类） | 随 `CharacterState` 携带的按刻同步组件状态（供 `CharacterHover` 使用） |
| `stamina_state.gd` | `StaminaState`（`RefCounted`） | 可序列化的 `Stamina` 快照 |
| `fall_settings.gd` | `FallSettings`（`Resource`） | 下落重力倍率、终端下落速度与制动时间 |
| `ledge_guard.gd` | `LedgeGuard`（`Node`） | 在悬崖边缘拦停或沿边缘引导水平移动；提供 `constraining_changed`、`is_constraining()` 与 `reset()`。`GroundCharacter.restore_state()` 之后不会发出信号，且在防护再次运行前 `is_constraining()` 为 `false`；重放的物理刻只报告相对于监听者上次收到的结果的变化（`notify_restored()`、`set_replaying()`、`notify_replayed()`，由 `GroundCharacter` 调用） |
| `stamina.gd` | `Stamina`（`Node`） | 解耦的冲刺体力池 |
| `character_action_input.gd` | `CharacterActionInput`（`Node`） | 将 Shift 和 Space（空格）的 **Input Map**（输入映射）动作映射到 `sprint_requested` 与 `jump()` |
| `character_sounds.gd` | `CharacterSounds`（`Node3D`） | 由角色信号驱动的 3D 空间音效 |
| `hand_sway.gd` | `HandSway`（`Node`） | 手持道具的步幅摆动与弹簧惯性 |
| `character_hover.gd` | `CharacterHover`（`Node3D`） | 离地视觉悬浮、楼梯平滑滑移、上下起伏、模型倾斜、脚步抑制与可选下落覆写 |
| `damped_spring.gd` | `DampedSpring`（`RefCounted`） | 自动细分的标量阻尼弹簧 |
| `character_monitor.gd` | `CharacterMonitor`（`Label`） | 实时显示状态查询与事件历史的文本面板；未设置 `character` 时观察其父级角色。`character` 可在运行中更改，并支持网络副本（network replica） |
| `character_appearance.gd` | `CharacterAppearance`（`Node`） | 运行时模型切换器 |
| `stamina_bar.gd`、`stamina_bar.tscn` | `StaminaBar`（`ProgressBar`） | 由 `Stamina` 信号驱动的 HUD 体力条 |

独立可用——不依赖任何其他插件：将任何实现了 `CharacterDrive` 的节点赋给 `GroundCharacter.drive` 即可。若需点击移动导航，请搭配 `addons/iso_orbit/click_to_move/` 与 `addons/iso_orbit/adapter_click_to_move_to_ground_character/`（`NavigationMoverDrive`）使用；见[点击移动说明](../../../docs/zh_CN/integration.md#使用现成身体实现点击移动)。

## 配置步骤

1. 将此文件夹复制到 `res://addons/iso_orbit/ground_character/`（若使用导航移动，再一并复制 `click_to_move/` 和 `adapter_click_to_move_to_ground_character/`）。
2. 组装角色层级结构：

   ```
   Player               挂载 ground_character.gd 的 CharacterBody3D
   ├── CollisionShape3D
   ├── Visual           持有面向 −Z 模型的 Node3D
   ├── NavigationMover  来自 click_to_move
   ├── Drive            来自 adapter_click_to_move_to_ground_character 的 NavigationMoverDrive
   ├── LedgeGuard       可选
   └── Stamina          可选
   ```

   在 **Inspector**（检查器）中，将 `Drive.mover` 指向 `NavigationMover`，并设置 `Player` 的 `drive`、`visual`、`ledge_guard` 与 `stamina`。演示项目启用了 `floor_constant_speed`（角色在坡道上保持速度），并将角色放在物理层 2、与层 1、2、4（关卡、其他角色、隐形墙）碰撞。`get_ground_height()` 以及 `floor_mask` 为默认值 `0` 时的 `LedgeGuard` 都用刚体的碰撞掩码搜索地面，因此其他角色也算作可站立地面；若要排除它们，请将 `LedgeGuard.floor_mask` 设为层 1 和层 4。防护从不把比刚体的 `floor_max_angle` 更陡的表面算作地面。请让 `NavigationMesh` 的 **Agents → Max Climb** 匹配 `max_step_height`（0.3 米），并用实际碰撞体测试烘焙出的路线；保持 `LedgeGuard.max_drop >= max_step_height`；如果希望下台阶时发出 `stair_taken`，保持 `floor_snap_length < max_step_height`。刚体在关卡中可以旋转摆放：角色只相对刚体转动 `Visual`，一开始面朝刚体的 −Z 方向，之后由 `teleport(position, facing)` 改变朝向。
3. 若需键盘冲刺与跳跃，添加一个挂载 `character_action_input.gd` 的 `Node`，指定 `character`，并在 **Project → Project Settings → Input Map**（项目 → 项目设置 → 输入映射）中添加 `sprint`（Shift）和 `jump`（Space）（缺失动作会在启动时记录一次错误并保持未激活）。
4. 可选辅助组件：带 `AudioStreamPlayer3D` 子节点的 `CharacterSounds`、连接 `character` 与手部节点的 `HandSway`、配置 `slot` 与 `models` 的 `CharacterAppearance`，以及放在 `CanvasLayer` 内的 `CharacterMonitor`。
5. 若需视觉悬浮，在 `Visual` 与 `Model` 之间插入挂载 `character_hover.gd` 的 `Node3D`（`Visual/Hover/Model`），并将 `CharacterAppearance.slot` 指向 `Hover`。悬浮只移动视觉模型，默认抑制脚步，并可附带更缓慢的 `FallSettings`。
6. 可选：为 `GroundCharacter.fall` 分配一份 `FallSettings` 资源以定制基础下落重力与终端速度。

配置错误会在启动时打印警告（缺失 `drive` 也会在 **Scene**（场景）面板实时显示警告）。演示的 `gdscript/player/player.tscn` 包含 1.8 米高的胶囊体、已启用的 `floor_constant_speed`、边缘防护、体力，以及一个初始禁用、带更缓慢悬浮 `FallSettings` 的悬浮组件；演示的 `settings_applier.gd` 会在启动时和每次设置变更时，用已保存的设置覆盖其中部分值。复制装配好的英雄见 `docs/zh_CN/integration.md`，替换模型见 `docs/zh_CN/systems/characters.md`。

AI 可以通过 `NavigationMover.move_to()`、`GroundCharacter.jump()` 和 `sprint_requested` 直接控制同一刚体。

若用于重放或多人联机，将 `simulation_mode = SimulationMode.MANUAL` 并以 `simulate(delta)` 步进物理刻；配合 `create_state()`、`capture_state()`、`restore_state()`、`command_given` 和 `apply_command()` 即可实现确定性回滚（包括重放安全的 `LedgeGuard` 状态）。恢复的状态还会还原当前生效的各个下落覆写（`set_fall_override()`）被设置的相对顺序，因此同优先级的覆写保持原有顺序；这一顺序只写入 `FULL` 字节，拥有者的校正会保留接收方对等端自己的顺序，而快照既不会让某个来源保持存活，也不会恢复已释放或已移除的来源。对于网络副本，将 `simulation_mode = SimulationMode.REPLICA` 并调用 `show_state()`：网络副本会像模拟角色一样报告脚步、跳跃和落地，视觉与音频组件均通过 `is_on_ground()`、`get_ground_normal()` 和 `get_ground_angle()` 查询地面，因此在网络副本上表现完全一致。

命令设定的是角色打算做什么（一有机会就跳跃、目的地、方向、朝向、停止），因此同一物理刻内发出两次的命令与只发出一次的效果相同。网络对等端校正其玩家的角色时依赖这一点：它恢复较早的状态，重放此后的物理刻，再在此基础上重新发出当前物理刻的命令。自定义移动驱动源与自定义 `CharacterTickComponent` 实现必须遵守两条不变量：每个按刻变化的字段都必须纳入状态，且在同一物理刻内重复应用同一命令必须幂等。

在 `GodotPhysics3D` 上，刚体进入其物理空间后，直到第一次物理步之前读到的重力都是零；Jolt Physics 则立即可知。在这一步之前由外部步进的刚体（例如网络对等端在玩家角色入树的那一帧就开始预测的角色）在此之前使用空间自身的重力，与 Jolt Physics 给出的值相同；重力区域从它的第一步起生效。这是针对 Godot 4.7.2 的规避措施，每次引擎更新时都会重新检查。

## 示例与检查

接好 `Player`、`NavigationMover` 和 `NavigationMoverDrive` 后：

```gdscript
mover.move_to(Vector3(0, 0, -8))
character.sprint_requested = true
character.jump()
```

在演示仓库中运行 `tests/run_checks.gd -- movement character_actions character_state replay drive`（命令格式见 `docs/zh_CN/testing.md`）。这些测试套件在 Jolt Physics 与 `GodotPhysics3D` 两种物理引擎上验证移动、跳跃/体力、地面表面与法线、`LedgeGuard` 约束信号与重放安全、`CharacterMonitor` 运行时切换、楼梯、传送、`CharacterDrive`、确定性重放、同一物理刻内发出两次的命令，以及刚进入世界就立即运行第一个物理刻的刚体。

`GroundCharacter` 要求 `up_direction = Vector3.UP` 并在入树前分配好 `drive`。导航和输入是独立的包；声音和模型场景属于游戏本身。互相交换 `CharacterState` 快照的对等端必须按相同顺序注册刻组件。

## 相关文档

在演示仓库中：`docs/zh_CN/integration.md`、`docs/zh_CN/systems/locomotion.md`、`docs/zh_CN/systems/input.md`（`CharacterActionInput`）、`docs/zh_CN/systems/audio.md`、`docs/zh_CN/systems/characters.md` 以及 `docs/zh_CN/systems/levels.md`。

---

*本页对应 Iso & Orbit 2.0.0。*
