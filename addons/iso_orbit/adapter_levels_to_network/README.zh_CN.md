<!-- translation of addons/iso_orbit/adapter_levels_to_network/README.md @ 58e76b16fcfb -->
# 关卡 → 网络联机

[← 文档目录（演示仓库）](../../../docs/zh_CN/index.md)

> 本文是[英文原文](README.md)的翻译。两者不一致时，以英文版为准。

用于连接 `levels`（`addons/iso_orbit/levels/`）与 `network`（`addons/iso_orbit/network/`）的适配器。两个插件互不依赖：`network` 管理复制空间并通知客户端跟随哪个空间，而 `levels` 负责加载与切换关卡场景。本适配器将两者桥接在一起：在服务端上，`LevelSet` 中的每个关卡都会成为一个 `NetSpace`，供所有请求系统共享同一份加载，并支持感知出生点的跨关传送；在每个客户端上，`LevelHost` 会自动跟随玩家当前所在的关卡。

本适配器只提供机制——游戏策略（谁可以传送、集体还是单人切关、抵达出生点选择以及何时卸载空关卡）留在你的游戏代码中决定。需要多关卡多人联机时请复制此适配器；单人项目可省略。

这是 Iso & Orbit 的一部分。已在 Godot 4.7.2 和 4.8 上通过测试。采用 MIT 许可证（见 `LICENSE`）。

## 内容

| 文件 | 类 | 职责 |
|---|---|---|
| `net_levels.gd` | `NetLevels`（`Node`） | 服务端：将 `LevelSet` 关卡注册为网络空间、合并并发的重复关卡加载请求并执行基于出生点的跨关传送。客户端：驱动 `LevelHost` 跟随玩家当前空间 |
| `net_level_load.gd` | `NetLevelLoad`（`RefCounted`） | `load_level()` 返回的服务端加载句柄：发出一次 `ready(space)` 或 `failed(error)`，并在调用 `release()` 之前保持该关卡处于已加载状态 |

需要 `addons/iso_orbit/levels/` 与 `addons/iso_orbit/network/`。未指定 `session` 时，**Inspector**（检查器）会显示警告。`level_set` 和 `level_host` 只在节点进入场景树时检查，因此游戏代码可以在添加节点前为它们赋值；两者都未指定时，适配器会输出一条警告日志。

## 配置步骤

1. 将此文件夹与 `levels` 和 `network` 一并复制到 `res://addons/iso_orbit/`。
2. 在服务端上，将 `NetLevels` 节点放在 `NetSession` 和 `LevelSet` 旁：

   ```gdscript
   var net_levels := NetLevels.new()
   net_levels.session = session
   net_levels.level_set = $Levels      # 一个 LevelSet
   add_child(net_levels)
   ```

   服务端启动时 `LevelSet` 中已有的关卡（含 `initial_level`）会自动注册为网络空间。之后新增的关卡会在 `LevelSet.level_made`（进入各自隔离世界之前）注册为空间。切勿再手动为它们调用 `world.add_space()`。
3. 在每个客户端上，指定 `level_host` 而非 `level_set`：

   ```gdscript
   net_levels.session = session
   net_levels.level_host = $LevelHost
   ```

   将连接状态覆盖层注册到 `NetLevels`，确保关卡加载期间鼠标点击与键盘焦点能穿透 `LoadingScreen`。使用 `NetConnectionOverlay` 时，注册其面板并在 `following_failed`（触发后客户端会话会立即结束）时设置关闭提示文案：

   ```gdscript
   net_levels.register_overlay(overlay.panel)
   net_levels.following_failed.connect(func(_reason: StringName) -> void:
       overlay.set_close_message("The level could not be loaded"))
   ```

### 服务端 API

| 调用 | 行为 |
|---|---|
| `load_level(path)` | 返回一个 `NetLevelLoad`。若关卡尚未加载或未在加载中，将其加入 `LevelSet`；并发调用方共用同一次加载。每个句柄在世界应用阶段内仅发出一次 `ready(space)`（包括关卡已就绪的情况，且对象已激活）或一次 `failed(error)`。如果会话未处于服务端运行状态，记录错误并返回 `null` |
| `NetLevelLoad.release()` | 释放此加载句柄。当所有句柄都释放了一个由本适配器添加、且尚无对象迁入的关卡时，本适配器会卸载该关卡 |
| `travel(node, path, spawn_name, timeout)` | 为运行时生成的对象返回一个 `NetOperation`（见[长时操作](../network/README.zh_CN.md#长时操作)）。将对象标记为传送途中（`NetWorld.set_in_transit()`）并加载目标关卡；关卡激活后在应用阶段完成传送，将对象移至 `spawn_name` 处最近的空位并朝向标记方向。目标也可以是对象当前所在的关卡 |
| `remove_level(level)` | 先移除该关卡的 `NetSpace`（对象在下一应用阶段收到 `SPACE_REMOVED`），再将其从 `LevelSet` 移除。若直接从 `LevelSet` 移除关卡，则会立即丢弃其空间 |
| `get_space(level)`、`get_level(space)` | 在 `LevelSet` 关卡根节点与其 `NetSpace` 之间互相转换 |

迁入关卡的对象（无论是通过 `travel()` 还是 `NetWorld.move_to_space()`）都直接挂载在关卡根节点之下——与客户端网络副本（network replica）保持一致——绝不挂载在 `LevelSet.get_container()` 下，因为 `NetWorld` 按空间根节点来追踪空间归属。

玩家控制的对象抵达后仍会保持传送途中状态，直到其客户端完成目标关卡同步（`NetWorld.slot_space_synced`），最长等待 `arrival_timeout`。传送途中，服务端在无玩家输入的状态下步进该对象，客户端则渲染服务端状态而不做预测。以下任一情况发生时，传送操作会自动取消：

- 对象更换了所有者或空间、被销毁，或其所属玩家离开；
- 超过 `timeout` 超时；
- 目标关卡加载失败；
- 显式调用了 `cancel()`；或
- 对同一对象启动了更新的 `travel()`。

取消时会释放加载句柄并清除传送途中标志。

### 客户端关卡跟随

可通过 `get_following()` 查询客户端当前的切换阶段：

| 触发条件 | 客户端行为（`get_following()` 状态） |
|---|---|
| 玩家受控对象之一在某关卡生成或移入某关卡 | `LevelHost` 在加载画面背后启动一次挂起加载（`LOADING`） |
| 新关卡场景实例化完毕 | 调用 `NetWorld.describe_space()`，服务端开始下发该关卡对象流（`WAIT_SYNC`） |
| 该关卡初始同步完成 | `LevelHost` 放行挂起交换（`SWAPPING`），随后结束切换（`NONE`） |
| 切换中途通告了更新的关卡 | 取消进行中的切换并转而加载新关卡 |
| 加载失败、关卡对象与服务端不一致，或已连接状态下同步超过 `sync_timeout` | 发出 `following_failed(reason)`（`load_failed`、`level_differs` 或 `sync_timeout`）并退出会话 |

会话处于活动状态期间，`NetLevels` 会将 `LevelHost.pause_game` 和 `LevelHost.portals_change_level` 设为 `false`，并在会话停止时恢复它们原来的值。会话期间手动调用 `LevelHost.change_level()` 会报错并被取消。传送门会发出 `LevelHost.portal_travel_requested`，由客户端代码向服务端发出请求（通常经由网络命令）。

关卡交换期间，玩家角色的网络副本会离开旧关卡并在新关卡中生成。如果你的客户端通过 `NetWorld.adopt()` 保留了一个持久的英雄节点（挂载着相机与 HUD），加载期间该英雄会被停放隐藏，并在目标关卡就绪后自动重新挂载。

| 设置 | 默认值 | 用途 |
|---|---|---|
| `arrival_timeout` | `30.0` 秒 | 服务端：玩家受控对象抵达新关卡后保持传送途中状态的最长时长 |
| `sync_timeout` | `15.0` 秒 | 客户端：已声明关卡等待初始同步完成的最长已连接时长（断线期间不消耗该计时器） |

## 演示项目的传送策略

在演示仓库中，传送规则放在游戏代码而非本插件里：`gdscript/network/demo_travel_policy.gd`（`DemoTravelPolicy`），在服务端和客户端上都摆放在 `NetLevels` 旁。玩家确认传送门后，客户端发送携带传送门路径的 `travel` 命令；服务端先校验该传送门属于角色当前关卡、允许该旅行者通过且此刻正与角色重叠，然后才发起 `travel()`。

| 策略设置 | 默认值 | 行为 |
|---|---|---|
| `travel_together` | `true` | 任意一次传送门切换都会带走该关卡上的所有玩家，新加入的玩家会生成在队伍当前所在的关卡。设为 `false` 时玩家各自独立切关，新玩家生成在 `LevelSet.initial_level` |
| `character_kind` | `&"hero"` | 为每位新玩家在抵达关卡 `default` 出生点附近空位生成的对象种类；留空则由你自己的代码生成角色 |
| `newcomers_near_host` | `true` | 将新玩家生成在主机玩家所在关卡的主机角色身旁。若没有活动主机（专用服务器）、主机正在传送途中、全员集体切关或附近没有空位，则回退到出生点 |
| `empty_level_delay` | `5.0` 秒 | 关卡内所有玩家离开后卸载该关卡前的宽限延迟。当前抵达关卡及尚有进行中传送指向的关卡绝不会被卸载 |

需要不同规则的游戏可以在相同的 `NetLevels` 接口上编写自己的策略。

## 检查与适用范围

在演示仓库中，按照 `docs/zh_CN/testing.md` 中的命令运行 `tests/run_checks.gd -- net_levels net_travel`：

- `net_levels_checks.gd`：关卡即空间、共享加载、出生点传送与取消、客户端全阶段跟随、新通告覆盖旧切换、失败、断连、本地会话暂停，以及穿透 `LoadingScreen` 点击 `NetConnectionOverlay` 上的**退出**按钮。
- `net_travel_checks.gd`：演示项目传送策略（单人与集体切关、加载途中新玩家加入、加载途中变更目标、加载途中卸载关卡、玩家断线、NPC 走入传送门、`127.0.0.1` 上的真实 ENet 切关以及断线徽章）。
- `net_travel_random_checks.gd`：在丢包、延迟和抖动下的 30 个随机种子切关场景。

服务端对每个关卡只保留一份场景副本（`LevelSet` 每个场景文件仅持有一个实例）。每个客户端从同一场景文件实例化自己的本地场景副本，因此服务端与客户端必须发布一致的关卡场景。后台加载受 `addons/iso_orbit/levels/README.md` 中记录的限制约束。

## 相关文档

在演示仓库中：`addons/iso_orbit/network/README.md`、`addons/iso_orbit/levels/README.md` 以及 `docs/zh_CN/systems/levels.md`。

---

*本页对应 Iso & Orbit 2.0.0。*
