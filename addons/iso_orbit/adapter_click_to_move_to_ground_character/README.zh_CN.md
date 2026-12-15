<!-- translation of addons/iso_orbit/adapter_click_to_move_to_ground_character/README.md @ 1d2894ac7b77 -->
# 点击移动 → 地面角色

[← 文档目录（演示仓库）](../../../docs/zh_CN/index.md)

> 本文是[英文原文](README.md)的翻译。两者不一致时，以英文版为准。

用于连接 `NavigationMover`（`addons/iso_orbit/click_to_move/`）与 `GroundCharacter`（`addons/iso_orbit/ground_character/`）的适配器。两个插件互不依赖：`GroundCharacter` 每个物理刻（physics tick）向其移动驱动源（`CharacterDrive`，即 `GroundCharacter.drive`）查询运动，而 `NavigationMoverDrive` 基于 `NavigationMover` 实现这一接口。当角色通过点击移动、相对相机 WASD 或导航 AI 移动时请复制此适配器；若使用自定义 `CharacterDrive` 驱动 `GroundCharacter`，则无需复制。

这是 Iso & Orbit 的一部分。已在 Godot 4.7.2 和 4.8 上通过测试。采用 MIT 许可证（见 `LICENSE`）。

## 内容

| 文件 | 类 | 职责 |
|---|---|---|
| `navigation_mover_drive.gd` | `NavigationMoverDrive`（`Node`） | 将 `NavigationMover` 桥接到 `GroundCharacter`：每物理刻计算水平速度与朝向、向角色转发命令、应用冲刺倍率、暴露用于动画混合的移动速度，并为重放捕获与恢复驱动源状态 |
| `navigation_mover_drive_state.gd` | `NavigationMoverDriveState`（`RefCounted`） | 包装 `MoverState` 的强类型驱动源快照；完整状态包含导航路径，所属客户端的预测快照省略路径，远端网络副本（network replica）则无需携带 |

需要 `addons/iso_orbit/click_to_move/` 与 `addons/iso_orbit/ground_character/`。

## 配置步骤

1. 将此文件夹与 `click_to_move` 和 `ground_character` 一并复制到 `res://addons/iso_orbit/`。
2. 在 **Scene**（场景）面板中，于 `GroundCharacter` 刚体下方（与 `NavigationMover` 并列）添加一个挂载 `navigation_mover_drive.gd` 的 `Node`。在 **Inspector**（检查器）中，将驱动源的 `mover` 属性指向 `NavigationMover`，并将角色的 `drive` 属性指向该驱动源节点：

   ```
   Player           挂载 ground_character.gd 的 CharacterBody3D；drive = Drive
   ├── NavigationMover
   └── Drive        navigation_mover_drive.gd；mover = NavigationMover
   ```

3. 照常向 `NavigationMover` 下达命令：`PointClickMoveInput`、`PatrolController` 或自定义 AI 调用 `move_to()`、`steer()` 和 `stop()`。`GroundCharacter` 会跟随移动控制器的速度、在 `sprint_requested` 为 `true` 时冲刺，并将模型转向移动控制器的朝向。

如果 `mover` 未指定或与驱动源不共用同一个父级 `GroundCharacter`，`NavigationMoverDrive` 会在 **Scene**（场景）面板中显示配置警告。Iso & Orbit 2.0 之前保存且仍引用已移除 `GroundCharacter.mover` 属性的场景会在加载时记录一次迁移提示，并在编辑器中显示相同的配置警告。

## 检查与适用范围

在演示仓库中，按照 `docs/zh_CN/testing.md` 中的命令运行 `tests/run_checks.gd -- drive replay`。这些测试套件验证命令转发、速度与冲刺倍率、强类型状态捕获/恢复以及搭配 `GroundCharacter` 的确定性重放。

`NavigationMover` 和 `NavigationMoverDrive` 都必须是同一个 `GroundCharacter` 的直接子节点。此适配器仅提供水平速度与朝向；重力、跳跃、楼梯、跌落防护与刚体碰撞仍由 `GroundCharacter` 负责。迁移 2.0 之前的角色时可保留原有的 `NavigationMover` 设置和节点引用——完整的场景与代码迁移步骤见 `docs/zh_CN/migration-2.0.md`。

## 相关文档

在演示仓库中：`docs/zh_CN/systems/locomotion.md` 与 `docs/zh_CN/integration.md`。

---

*本页对应 Iso & Orbit 2.0.0。*
