<!-- translation of addons/iso_orbit/click_to_move/README.md @ 25ab93bf29e4 -->
# 点击移动

[← 文档目录（演示仓库）](../../../docs/zh_CN/index.md)

[English](README.md) · [Español](README.es.md) · [日本語](README.ja.md) · [Português (Brasil)](README.pt_BR.md) · [Русский](README.ru.md) · [Türkçe](README.tr.md) · **简体中文**

> 本文是[英文原文](README.md)的翻译。两者不一致时，以英文版为准。

适用于等距视角与俯视角游戏的点击移动系统：左键点击地面后沿导航路径奔跑，并在可达路径终点停下而不冲过头；按住左键则持续跟随光标。提供恒定加速与制动、有界转向速率、静止瞬间转身、右键 + WASD 相对相机移动，以及按住左键奔跑时按右键环顾四周且不偏离航向。

这是 Iso & Orbit 的一部分。已在 Godot 4.7.2 和 4.8 上通过测试。采用 MIT 许可证（见 `LICENSE`）。

## 内容

| 文件 | 类 | 职责 |
|---|---|---|
| `locomotion_settings.gd` | `LocomotionSettings`（`Resource`） | 基础速度、加速、制动、转向速率、冲刺与后退速度倍率 |
| `ground_motion.gd` | `GroundMotion`（`RefCounted`） | 无节点纯运动学计算：期望方向与剩余距离 → 水平速度 |
| `navigation_mover.gd` | `NavigationMover`（`Node`） | `move_to()`、`steer()`、`stop()`、`halt()`、`face()`、`get_distance_left()`；返回速度但不直接移动刚体。发出 `command_given` 并支持 `apply_command()`、`capture_state()` 与 `restore_state()` 以用于重放或联机 |
| `mover_state.gd` | `MoverState`（`RefCounted`） | 按物理刻（physics tick）变化的移动控制器状态快照，包含路径；可带路径或不带路径进行二进制序列化 |
| `point_click_move_input.gd` | `PointClickMoveInput`（`Node`） | 左键、右键及右键 + WASD → 移动控制器命令；发出 `hold_started`、`hold_ended`（每个 `hold_started` 都有对应的 `hold_ended`）、`hold_steer_changed`、`destination_picked`、`run_requested`；提供 `is_holding()`、`get_hold_steer()`（按住由什么引导：光标、相机或环顾）与 `cancel()`；`click_filter` 允许其他节点优先处理左键按下 |
| `click_marker.gd`、`click_marker.tscn` | `ClickMarker`（`Node3D`） | 地面目的地光环（`show_at(point, normal = Vector3.UP)` 支持贴合坡度） |
| `navigation_path_view.gd` | `NavigationPathView`（`Node3D`） | 可选的调试折线，用于可视化剩余导航路径 |
| `patrol_controller.gd` | `PatrolController`（`Node`） | 沿关卡 `Path3D` 曲线驱动角色巡逻，支持 `waypoint_wait`、`cycle_wait` 与前方挡路检测（`state_changed`、`get_blocker()`、`blocked_long_enough`） |

独立可用——不依赖任何其他插件。若需要自带重力、跳跃、楼梯、冲刺与跌落防护的现成角色刚体，请同时添加 `addons/iso_orbit/ground_character/` 与 `addons/iso_orbit/adapter_click_to_move_to_ground_character/`（`NavigationMoverDrive`）。

## 配置步骤

1. 将此文件夹复制到 `res://addons/iso_orbit/click_to_move/`。
2. 为关卡烘焙 `NavigationMesh`：在 **Scene**（场景）面板选中 `NavigationRegion3D`，将 **Agents → Radius** 和 **Max Climb** 匹配到你的角色，然后点击 **3D 视口工具栏**中的 **Bake NavigationMesh**（烘焙 NavigationMesh）。没有导航网格或路径为空时，移动控制器会回退为直线移动；部分路径会停在最近的可达点。你的刚体仍需自行配备物理碰撞体与地面几何体。
3. 将 `NavigationMover` 作为角色刚体的直接子节点添加，并在每个物理刻调用 `move_and_slide()` 前调用一次 `compute_velocity(delta)`：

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

   向 `NavigationMover.settings` 分配一份 `LocomotionSettings` 资源（留空则使用脚本默认值）。需要每个角色独立调参时，在 **Inspector**（检查器）中点击 **Make Unique**（唯一化）；直接编辑字段会影响所有共享该资源的角色，而重新赋值 `mover.settings` 仅立即作用于当前角色。
4. 若需玩家操作，在场景任意位置添加一个挂载 `point_click_move_input.gd` 的 `Node`，并在 **Inspector**（检查器）中指定 `mover` 和 `camera`。打开 **Project → Project Settings → Input Map**（项目 → 项目设置 → 输入映射），添加 `move_to_cursor`（左键）、`camera_rotate`（右键）以及 `move_forward`、`move_back`、`move_left`、`move_right`（WASD，物理按键）；缺失动作会在启动时记录一次错误并保持未激活。左键射线检测使用 `ground_mask`（默认层 1）——请将角色和隐形边界排除在该掩码之外。搭配 `addons/iso_orbit/orbit_camera/` 使用时，请将 `run_requested` 连接到 `OrbitCameraRig.end_follow_wait()`（不要把 `hold_pending_changed` 连接到 `set_follow_paused()`）。`look_around_while_held` 假设 `camera_steer_action` 与 `OrbitCameraRig.rotate_action` 一致（均为 `camera_rotate`）。
5. 若用于 AI，直接通过 `move_to(point)`、`steer(direction)` 和 `stop()` 向 `NavigationMover` 下达命令，监听 `arrived` 并查询 `get_distance_left()`。
6. 若用于巡逻，在刚体下与 `NavigationMover` 并列添加一个挂载 `patrol_controller.gd` 的 `Node`，在关卡可行走区域内绘制 `Path3D` 并赋给 `route`。可连接 `state_changed(state, previous)` 和 `blocked_long_enough(blocker)`，或轮询 `get_blocker()`。要检测到挡路角色，请将其物理层包含在巡逻刚体的 `collision_mask` 中。

迁移预装配英雄的指南见 `docs/zh_CN/integration.md`；输入模式与光标处理的详细说明见 `docs/zh_CN/systems/input.md`。

## 检查与适用范围

在演示仓库中运行 `tests/run_checks.gd -- movement input patrol drive`（命令格式见 `docs/zh_CN/testing.md`）。这些测试套件覆盖路径到达、`get_distance_left()`、加速、左键/右键按下顺序、`hold_ended`/`is_holding()`、每种按住方式的 `get_hold_steer()`/`hold_steer_changed`、贴坡 `ClickMarker`、相对相机引导、巡逻状态与挡路检测、延迟巡逻启动、离树移动控制器重建以及 `NavigationMoverDrive`。

`NavigationMover` 仅计算水平速度——碰撞与重力归刚体负责。它从父级刚体所在的世界获取导航地图。`ground_mask`（物理射线检测层）与 `navigation_layers`（可行走导航区域）是两个相互独立的掩码。路径只能部分到达时，`arrived` 表示可达部分已走完，而不是已到达请求的点。

## 相关文档

在演示仓库中：`docs/zh_CN/integration.md`、`docs/zh_CN/systems/locomotion.md` 以及 `docs/zh_CN/systems/input.md`。

---

*本页对应 Iso & Orbit 2.0.1。*
