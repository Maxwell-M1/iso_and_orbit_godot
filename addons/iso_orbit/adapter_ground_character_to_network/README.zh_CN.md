<!-- translation of addons/iso_orbit/adapter_ground_character_to_network/README.md @ 38f330b7ddd5 -->
# 地面角色 → 网络联机

[← 文档目录（演示仓库）](../../../docs/zh_CN/index.md)

> 本文是[英文原文](README.md)的翻译。两者不一致时，以英文版为准。

用于连接 `GroundCharacter`（`addons/iso_orbit/ground_character/`）与 `network`（`addons/iso_orbit/network/`）的适配器。两个插件互不依赖：`network` 向每个模式的 `NetStateCodec` 请求复制状态、向 `NetInputSource` 请求玩家输入，而本适配器为 `GroundCharacter` 实现了这两者。制作多人联机角色时请复制此适配器；单人项目可省略。

这是 Iso & Orbit 的一部分。已在 Godot 4.7.2 和 4.8 上通过测试。采用 MIT 许可证（见 `LICENSE`）。

## 内容

| 文件 | 类 | 职责 |
|---|---|---|
| `ground_character_net_codec.gd` | `GroundCharacterNetCodec`（`NetStateCodec`） | 为网络副本（network replica）编码公开角色状态，并为所属客户端编码完整预测状态；通过 `GroundCharacter` 自身信号驱动远端网络副本，使动画、脚步声与特效表现与本地模拟完全一致；按对等端切换模拟模式，并负责所属玩家角色的预测与纠偏 |
| `ground_character_net_input.gd` | `GroundCharacterNetInput`（`NetInputSource`） | 捕获单物理刻（physics tick）的玩家输入（跳跃、目标点、引导方向和冲刺请求），发送给服务端进行权威步进，并在预测纠偏后于本地重放 |

需要 `addons/iso_orbit/ground_character/` 与 `addons/iso_orbit/network/`。

## 配置步骤

1. 将此文件夹与 `ground_character` 和 `network` 一并复制到 `res://addons/iso_orbit/`。
2. 将编解码器赋给角色的 `NetSchema`，并为玩家控制的角色添加输入源：

   ```gdscript
   var hero := NetSchema.new()
   hero.codec = GroundCharacterNetCodec.new()
   hero.input = GroundCharacterNetInput.new()
   session.kinds = NetKinds.new().add(&"hero", preload("res://characters/hero.tscn"), hero)
   ```

   如果网络对象的根节点位于 `GroundCharacter` 上方（例如外层角色包装节点），请在编解码器和输入源上都将 `character` 设为指向 `GroundCharacter` 的相对 `NodePath`。请将 NPC 控制器（如 `PatrolController` 或自定义 AI）列入 `NetSchema.server_only`，以便客户端网络副本在入树前剥离它们。
3. 在服务端上，为玩家槽位生成其英雄并授予控制权：

   ```gdscript
   var node := session.world.spawn(&"hero", space, at, {}, slot.id)
   session.world.set_controlled(node)
   ```

4. 在客户端上，像单人游戏一样喂入输入：通过输入回调或优先级低于 `0` 的 `_physics_process()` 调用 `GroundCharacter.jump()`、驱动源命令（例如经由 `adapter_click_to_move_to_ground_character` 调用 `NavigationMover.move_to()`、`steer()`、`stop()`）并设置 `sprint_requested`。`GroundCharacter.command_given` 会把每条命令捕获进当前输入帧。若要保留场景中已有且已接好相机与 UI 的英雄节点，调用 `session.world.adopt(&"hero", $Hero)` 接管即可。

### 各对等端的模拟模式

| 角色身份 | `SimulationMode` | 驱动方式 |
|---|---|---|
| 服务端 NPC（不受玩家控制） | `AUTOMATIC` | 自身的移动驱动源与 AI 控制器 |
| 服务端玩家角色 | `MANUAL` | 网络层：应用每个客户端输入帧，再调用 `simulate()` 步进一物理刻 |
| 客户端自有角色（`PREDICTED`） | `MANUAL` | 网络层：每物理刻立即应用本地输入，并与服务端状态对账纠偏 |
| 客户端网络副本（其他玩家、NPC，或收到首份状态前、搭乘载具期间、或将 `predict` 设为 `false` 时的本地玩家） | `REPLICA` | 对服务端状态插值，并通过 `GroundCharacter` 自身信号应用表现 |

新建的网络副本会在进入场景树前就摆放到位，因此绝不会在世界原点误触重叠区域。如果客户端停止发送输入帧，服务端会让角色原地保持直至超过 `input_idle_time`（0.5 秒），随后平滑停止移动驱动源并清除冲刺请求。

### 预测与纠偏

当 `predict` 为 `true`（默认）时，所属客户端会立即步进自己的角色——跳跃与转向与单人游戏一样在当前物理刻即时响应。客户端在每个输入帧后保存角色状态，并在对应的服务端状态抵达时进行比对：

| 服务端状态比对结果 | 客户端响应 |
|---|---|
| 一致，或位置误差小于 `correction_threshold`（0.01 米） | 不纠偏 |
| 位置误差超过阈值，或速度、朝向、着地状态、状态枚举或驱动源命令存在差异 | 恢复服务端状态并在抑制信号的前提下立即重放后续所有输入帧；视觉模型在 `correction_time`（0.15 秒）内平滑消除 95% 的视觉偏移 |
| 服务端传送了角色，或位置误差超过 `snap_distance`（3 米） | 不做滑移，立即瞬时对齐 |

纠偏会精确重放服务端已处理的各个输入帧（每刻的冲刺标志与命令），接着重新应用玩家当前按住的冲刺状态以及上一帧之后新下达的命令。重放期间不会重复触发脚步声、落地和跳跃。搭乘载具（例如移动升降台）期间预测会暂停——客户端展示服务端的乘客状态同时继续发送输入——待角色走下载具后从服务端状态无缝恢复预测。

| 编解码器设置 | 默认值 | 用途 |
|---|---|---|
| `predict` | `true` | 收到输入时在本地立即步进所属玩家角色。设为 `false` 时，客户端滞后于往返时延加 `interpolation_delay` 显示服务端角色，且仅接收体力状态。服务端与客户端必须使用相同设置 |
| `correction_threshold` | `0.01` 米 | 触发纠偏前允许的最大位置误差 |
| `correction_time` | `0.15` 秒 | 视觉模型平滑消除纠偏偏移的时长（`0` 为瞬时对齐） |
| `snap_distance` | `3.0` 米 | 位置误差超过此阈值时跳过滑移直接瞬时对齐 |

预测依赖两条确定性规则，任何自定义 `CharacterDrive` 或刻组件也必须同样遵守（见 `addons/iso_orbit/ground_character/README.md`）：所有按刻变化的字段都必须保存在角色快照中，且在同一物理刻内重复下达同一命令的结果必须与只下达一次完全相同。

## 检查与适用范围

在演示仓库中，按照 `docs/zh_CN/testing.md` 中的命令运行 `tests/run_checks.gd -- net_character net_prediction net_choice`。这些测试套件在隔离世界中同时运行服务端和客户端，覆盖巡逻 NPC 同步（含 3 刻轮询间隔）、入树前出生定位、输入驱动的玩家移动与体力、非法或过期纪元帧拒绝、空闲客户端、帧窗口与快时钟丢帧、英雄接管/停放、经进程内回环网络（in-process loopback）与真实 ENet 的延迟及仅服务端障碍物纠偏、重放边界情形（同刻引导加跳跃、悬浮、重复帧、暂停、断连、静默传送、丢弃转向、升降台载具、所有权移交），以及纠偏期间的玩家选项。所有套件均在 `docs/zh_CN/testing.md` 列出的两种物理引擎与全部物理刻率下通过。

每个输入帧携带单个物理刻内的最多 16 条命令（保留最新），向量均为世界空间坐标。驱动源与组件子状态仅向所属客户端复制以支持预测；其他玩家的远端网络副本绝不会收到这些数据。

## 相关文档

在演示仓库中：`addons/iso_orbit/network/README.md` 与 `docs/zh_CN/systems/characters.md`。

---

*本页对应 Iso & Orbit 2.0.0。*
