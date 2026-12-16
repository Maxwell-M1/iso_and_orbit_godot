<!-- translation of docs/en/roadmap.md @ 45fef9eae761 -->
# 路线图

[← 文档目录](index.md)

> 本文是[英文原文](../en/roadmap.md)的翻译。两者不一致时，以英文版为准。

计划中的工作，不分先后顺序。以下内容尚未实现。

- **无脚本的 `shared/` 内容。** 关卡场景目前附加了 GDScript 组件（`point_of_interest.gd`、`spawn_point.gd`、`level_portal.gd`）、来自 `gdscript/npc/` 的演示巡逻角色，以及来自 `gdscript/things/` 的可交互对象；`WorldLighting`（`shared/world/lighting/world_lighting.gd`）、`shader_includes.gd`（`shared/world/shaders/`）和四个道具脚本（`shared/world/props/`）也位于 `shared/world/` 中。这些内容需要调整为 C# 演示也能使用的形式（见[已知问题](known-issues.md#项目文件)）。
- **C# 示例：** 位于 `csharp/`，在 `shared/world/levels/` 的关卡之上提供相同的组件与游戏框架。由于 GDScript 的 `class_name` 与 C# 的 `[GlobalClass]` 共用同一个全局命名空间，C# 中的全局类名必须与 GDScript 名称有所区分。
- **骨骼动画。** 带骨骼绑定的角色模型，使用由 `GroundCharacter` 信号和查询驱动的 `AnimationTree`：用 `get_locomotion_blend()` 或 `get_local_movement()` 驱动待机／奔跑／冲刺混合，用 `get_gait_cycle()` 将脚步锁定到地面行进距离，用 `get_ground_surface()`/`get_ground_normal()` 实现坡度贴合与脚部 IK，并用状态与触地信号驱动跳跃和落地动作。

---

*本页对应 Iso & Orbit 2.0.1。*
