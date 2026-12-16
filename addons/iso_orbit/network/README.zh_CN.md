<!-- translation of addons/iso_orbit/network/README.md @ 07c093217320 -->
# 网络联机

[← 文档目录（演示仓库）](../../../docs/zh_CN/index.md)

> 本文是[英文原文](README.md)的翻译。两者不一致时，以英文版为准。

适用于 Godot 的服务端权威多人联机框架。服务端随时接受玩家加入；断线玩家拥有一段可配置的宽限时间（默认 60 秒），可通过原连接或新连接回到同一槽位——即使客户端崩溃重启后亦然——而主动离开或超时的玩家绝不会干扰其余玩家的会话。

传输层支持 ENet（UDP），也支持用于自动化测试与本地主机客户端的进程内回环网络（in-process loopback）。在服务端上，`session.world` 统一管理所有网络对象（种类、空间/关卡、所有权与生命周期）。每个客户端接收视野内对象的网络副本（network replica），在服务端时间之后略微延迟渲染以消除网络抖动并保持动作平滑，自动跟随所属玩家跨越关卡，为受控对象逐物理刻（physics tick）上报输入帧，并发送在服务端严格执行一次的可靠命令。

这是 Iso & Orbit 的一部分。已在 Godot 4.7.2 和 4.8 上通过测试。采用 MIT 许可证（见 `LICENSE`）。

## 内容

| 文件 | 类 | 职责 |
|---|---|---|
| `session/net_session.gd` | `NetSession`（`Node`） | 会话端点：服务端（`start_server()`、`open()`、`stop()`）或客户端（`start_client()`、`start_return()`、`leave()`）；负责加入、断线、重连、固定逐刻阶段、暂停所有权（`request_pause()`）、命令（`register_command()`、`send_command()`）以及玩家选择校验（`choice_rule`） |
| `session/player_slot.gd` | `PlayerSlot`（`RefCounted`） | 服务端玩家记录：槽位 ID、唯一名称、本地标志、状态（`ACTIVE`、`LOST`、`LEFT`）、离开原因及纪元 |
| `session/net_session_settings.gd` | `NetSessionSettings`（`Resource`） | 玩家上限、连接/重连超时、带宽预算、插值延迟与输入队列调参 |
| `session/net_return_file.gd` | `NetReturnFile`（`RefCounted`） | 持久化会话令牌，支持客户端崩溃后回到同一槽位 |
| `session/net_packets.gd`、`session/net_stream.gd` | `NetPackets`、`NetStream`（`RefCounted`） | 带边界校验的数据包序列化、断开码、序号与确认应答 |
| `session/net_clock.gd` | `NetClock`（`RefCounted`） | 往返时延估算、推算服务端物理刻以及用于网络副本插值的客户端显示刻 |
| `transport/net_transport.gd`、`transport/net_host.gd`、`transport/net_host_event.gd` | `NetTransport`、`NetHost`、`NetHostEvent` | 传输抽象层：主机、对等端、上限 1200 字节的不可靠数据包以及带原因码的断开 |
| `transport/enet_transport.gd`、`transport/enet_host.gd` | `ENetTransport`、`ENetHost` | 基于 Godot `ENetConnection` 的 UDP 传输，支持区间编码器压缩（`compression`，默认开启）与可选的 DTLS 加密（`tls_options`、`tls_hostname`） |
| `transport/loopback_network.gd`、`transport/loopback_transport.gd`、`transport/loopback_host.gd` | `LoopbackNetwork`、`LoopbackTransport`、`LoopbackHost` | 确定性的进程内回环网络（in-process loopback），模拟类 ENet 握手、延迟、抖动、丢包/重复、突发丢包、单向/双向断连与地址变更，并可按随机种子精确复现 |
| `world/net_world.gd` | `NetWorld`（`Node`） | 权威对象注册表（`session.world`）：ID、所有者、空间、纪元、服务端延迟请求（`spawn()`、`despawn()`、`set_owner_slot()`、`set_controlled()`、`set_carrier()`、`move_to_space()`、`add_space()`、`remove_space()`、`mark_teleported()`、`mark_dirty()`、`emit_event()`、`emit_space_event()`）及生命周期信号；客户端网络副本、关卡跟随（`describe_space()`、`release_space()`）及英雄接管（`adopt()`、`release()`） |
| `world/net_space.gd` | `NetSpace`（`RefCounted`） | 已注册的关卡或全局空间：关卡对象 ID、场景对象列表哈希与激活状态 |
| `world/net_kinds.gd`、`world/net_kind.gd` | `NetKinds`、`NetKind`（`Resource`） | 运行时可生成对象种类的目录（场景加 `NetSchema`） |
| `world/net_schema_registry.gd` | `NetSchemaRegistry`（`Resource`） | 按场景或脚本将预置关卡对象映射到 `NetSchema` 条目 |
| `world/net_operation.gd` | `NetOperation`（`RefCounted`） | 绑定到玩家与对象的多刻服务端操作，任一方消失或切换纪元时自动取消 |
| `replication/net_schema.gd`、`replication/net_property.gd` | `NetSchema`、`NetProperty`（`Resource`） | 复制属性列表、插值模式、`server_only` 节点、可见性规则与生命周期回调名 |
| `replication/net_state_codec.gd` | `NetStateCodec`（`Resource`） | 面向复杂对象（如角色）的自定义二进制状态编解码器：读取、编码、解码、混合、应用及对等端模拟控制 |
| `prediction/net_input_source.gd` | `NetInputSource`（`Resource`） | 在客户端记录逐刻玩家输入，并在服务端将其喂给权威对象 |
| `prediction/net_predictor.gd` | `NetPredictor`（`RefCounted`） | 由 `NetWorld` 管理的客户端预测引擎：保存输入/状态历史、与服务端状态比对、不一致时重放并平滑消除视觉纠偏 |
| `replication/net_codec.gd`、`replication/net_layout.gd`、`replication/net_reader.gd` | `NetCodec`、`NetLayout`、`NetReader`（`RefCounted`） | 带边界校验的线协议编码、精度量化、插值及按受众划分的对象布局 |
| `replication/net_server_stream.gd`、`replication/net_slot_view.gd` | `NetServerStream`、`NetSlotView`（`RefCounted`） | 服务端复制流：逐玩家可见性、确认追踪与重传 |
| `replication/net_client_stream.gd`、`replication/net_copy.gd` | `NetClientStream`、`NetCopy`（`RefCounted`） | 客户端复制流：网络副本状态缓冲、事件及按显示刻插值 |
| `replication/net_entries.gd`、`replication/net_event.gd` | `NetEntries`、`NetEvent`（`RefCounted`） | 流数据包条目与一次性对象/空间事件 |
| `ui/net_connection_overlay.tscn`、`ui/net_connection_overlay.gd` | `NetConnectionOverlay`（`CanvasLayer`） | 现成的连接状态覆盖层：连接中提示条、带**退出**按钮的断线倒计时以及带**确定**按钮的断开原因提示 |

独立可用——不依赖任何其他插件。

## 配置步骤

1. 将此文件夹复制到 `res://addons/iso_orbit/network/`。
2. 在服务端（专用服务器或主机游戏）中，将 `NetSession` 节点加入场景树并启动：

   ```gdscript
   var transports: Array[NetTransport] = [ENetTransport.new(7000)]
   session.start_server(transports)
   ```

   `NetSession` 必须位于场景树内，因为它按物理刻运行。连接 `slot_joined`、`slot_lost`、`slot_returned` 和 `slot_left` 以生成玩家角色、处理断线并清理离开的玩家；每次槽位状态转换后都会触发 `slots_changed`（客户端在玩家列表更新时也会触发）。调用 `open(transport)` 可在运行时增加传输通道（例如把本地单人会话开放给局域网客户端），调用 `stop()` 会关闭服务端并立即通知所有已连接客户端。
3. 在每个客户端上添加 `NetSession` 节点并发起连接：

   ```gdscript
   session.start_client(ENetTransport.new(), "192.168.1.20", 7000, "Wanderer")
   ```

   实例化 `ui/net_connection_overlay.tscn`，为其指定 `session`，并在会话结束时返回菜单：

   ```gdscript
   overlay.session = session
   overlay.finished.connect(func(_reason: NetSession.CloseReason) -> void:
       get_tree().change_scene_to_file(MENU))
   ```

   如需自建连接 UI，请改连 `state_changed` 与 `closed(reason)`：`CONNECTED` 表示正常游玩；`LOST` 和 `RECONNECTING` 表示连接中断，可用 `get_return_time_left()` 显示剩余时间并提供调用 `leave()` 的按钮；`closed` 标志客户端会话结束。
4. 若要支持崩溃恢复，启动时检查是否存在返回令牌文件：

   ```gdscript
   var file := NetReturnFile.read(settings.return_file)
   if file != null and file.can_return():
       session.start_return(ENetTransport.new(), file)
   ```

服务端与客户端必须在物理刻率、`kinds`、`schemas` 与 `game_hash`（涵盖游戏版本等其他须一致信息的数值）上保持一致；不匹配会被以 `VERSION` 拒绝。

在演示仓库中，`gdscript/network/` 串联了完整联机栈：`demo_net_game.gd` 在一处统一配置两种角色，`net_server.tscn` 运行服务端，`net_client.tscn` 运行带覆盖层、断线玩家徽章和崩溃恢复的客户端，`net_launcher.tscn` 用于启动它们。

## 加入、断线与重连

正在连接的客户端会持续发送问候包，直到服务端回应。服务端会分配一个带唯一显示名的槽位：重名玩家会获得从 2 起的最小未用后缀（`"Wanderer 2"`），查重忽略大小写、剔除控制字符和双向文本标记，名称上限 24 个字符。人数已满的服务端会以 `FULL` 拒绝新玩家，而回归玩家仍可取回其保留槽位。

被接纳后，双方每个物理刻互发一个数据包。双方各自收到对方的首个物理刻数据包后玩家即进入游戏：服务端在收到客户端首个包时发出 `slot_joined`，客户端在收到服务端首个包时进入 `CONNECTED`（此前该槽位在玩家表中隐藏）。如果首次尝试在 4 秒内未被接纳，客户端会发起新一轮尝试，总计不超过 10 秒的 `connect_timeout`；同一次启动的所有尝试共用同一个随机客户端令牌，因此服务端能识别重试并保留相同槽位与名称。如果客户端放弃连接（`CONNECT_FAILED`），服务端会在收到其最后一次问候包 4 秒后静默丢弃该未确认槽位。

在默认设置下：

| 事件 | 客户端状态 | 服务端与其他玩家 |
|---|---|---|
| 连续 2 秒未收到服务端包或无新确认（可识别单向断流） | `LOST`（界面显示连接已断开） | — |
| 连续 3 秒未收到客户端包 | — | 槽位进入 `LOST`（`slot_lost`）；其他玩家不受影响继续游玩 |
| 原连接恢复收包 | `CONNECTED` | 槽位回到 `ACTIVE`（`slot_returned`，纪元递增） |
| 断线后原连接继续静默 3 秒 | `RECONNECTING`：使用槽位令牌逐一尝试新连接（每次 4 秒）；支持客户端更换 IP/端口 | 槽位迁移到新连接（`slot_returned`）；旧连接丢弃 |
| 连续 60 秒未能双向收发数据包（在客户端上：收不到服务端包，或没有新确认） | `CLOSED`（`TIMEOUT`） | 移除槽位（`slot_left`，`TIMEOUT`） |
| 客户端因收到无法读取的数据包而关闭 | `CLOSED`（`PROTOCOL_ERROR`）；返回文件被删除 | 立即移除槽位（`slot_left`，`PROTOCOL_ERROR`） |
| 玩家调用 `leave()` | 立即进入 `CLOSED`（`LEFT`） | 断开时移除槽位（`slot_left`，`LEFT`）；若正在重连，新连接的问候包会指明要离开的是哪次启动，因此即使服务端尚未应答，槽位也会立即移除 |
| 服务端调用 `stop()` | 断开时进入 `CLOSED`（`SERVER_STOPPED`） | — |

所有超时都按未暂停的物理刻计数，因此暂停单人或主机会话绝不会引发超时。唯一例外是始终不发送问候包的未知连接，即使在暂停期间也会在 `attempt_timeout` 后断开，以防陌生连接占满对等端池。正常退出会删除返回令牌文件；崩溃则会保留它，使玩家在 `return_window` 内重启后可通过 `start_return()` 回到同一槽位与名称（并从头重建客户端世界状态）。同一台机器上再开第二个客户端时会看到生效中的返回文件，从而以新玩家身份加入；来自另一次启动（通过其随机客户端令牌区分）、指向当前正活跃槽位的返回会被以 `SLOT_BUSY` 拒绝。一旦另一次启动接管了该槽位，较早的那次启动若带着它原先持有的世界重新连接（例如玩家重启游戏之后，先前卡死的那个游戏又恢复运行），同样会被以 `SLOT_BUSY` 拒绝：槽位归属于较新的启动。始终未能抵达服务端的返回（`CONNECT_FAILED`）会保留返回文件，因此玩家可以在 `return_window` 期间再次尝试。

`get_return_time_left()` 会预留最近测得的往返时延：服务端从它收到的最后一个数据包开始计时，而客户端看不到这一时刻，因此客户端倒计时绝不会高估服务端剩余的宽限期（比服务端放弃连接提前这段时延归 `0`）。客户端从连接最后一次双向畅通的时刻开始计时：如果服务端包持续到达，但服务端没有确认客户端的任何新数据（单向链路），剩余时间也不会因此延长。

## 暂停所有权

在多人联机中，场景树暂停权归 `NetSession` 所有。请通过服务端会话的 `request_pause(source, on)` 请求暂停，而不要直接修改 `SceneTree.paused`，同时关闭其他插件的独立暂停行为（`LevelHost.pause_game = false` 且 `UiRoot.pause_game = false`）。

只要至少有一个来源请求暂停，且当前没有任何远程玩家（来自其他进程）已加入、断线保留或正在加入——例如本地单人会话或尚无人连入的主机——服务端就会暂停场景树。一旦存在任意远程玩家，暂停请求会转入排队，任何外部暂停也会伴随警告被清除，防止单个玩家冻结整个服务端。当最后一名远程玩家离开后，排队中的暂停请求会重新生效。没有远程玩家时，非本会话创建的外部暂停会保持原样。

被销毁的请求来源会自动释放。场景树只在物理刻之间暂停与恢复（绝不在刻中途），且服务端停止时必定解除暂停。在远程客户端上调用 `request_pause()` 不起作用（调试构建中会记录警告）。暂停期间，会话仍会泵送并响应网络流量以维持连接存活，但会话刻计数、RTT 采样以及应用/显示/输入阶段都会挂起。

## 连接状态覆盖层

`NetConnectionOverlay` 是位于第 30 层、带有顶部面板的 `CanvasLayer`。指定 `session` 后，其显示内容如下：

| 会话状态 | 覆盖层显示 |
|---|---|
| `CONNECTING` | “正在连接服务器…”与**退出**按钮（立即中止）；若游戏自带连接画面，可将 `show_while_connecting` 设为 `false` |
| `CONNECTED` | 隐藏 |
| `LOST`、`RECONNECTING` | “连接已断开”、剩余整秒数（`get_return_time_left()`）以及**退出**按钮（立即断开） |
| 以 `LEFT` 或服务端 `STOPPED` 关闭 | 隐藏；立即发出 `finished(reason)` |
| 因其他任意原因关闭 | 原因提示（例如 `TIMEOUT` 显示“无法返回游戏”，`FULL` 显示“服务器已满”）与**确定**按钮，点击后发出 `finished(reason)` |

由于 `LOST`/`RECONNECTING` 期间玩法仍在继续，显示**退出**按钮时覆盖层不会抢占键盘焦点——游玩中按下 Space（空格）或 Enter 绝不会误把玩家踢出游戏。玩家必须用左键点击**退出**（或主动将焦点移至该按钮）；而关闭后的**确定**按钮则会立即获取焦点。除非游戏在按下**确定**前就重启了会话，否则每次关闭只触发一次 `finished`，且处理函数可以直接在 `finished` 回调中重启会话。

当游戏代码因自身原因关闭客户端会话时，请先调用 `set_close_message(text)`，使覆盖层无论关闭原因为何都展示该文案并等待点击**确定**。例如搭配 `adapter_levels_to_network` 时：

```gdscript
net_levels.following_failed.connect(func(_reason: StringName) -> void:
    overlay.set_close_message("The level could not be loaded"))
```

`NetConnectionOverlay` 继承项目主题（或其面板上的自定义主题）。所有标签文案均为导出属性并通过 Godot 本地化系统翻译（演示项目的翻译目录已收录这些条目）。场景树暂停时覆盖层仍能正常工作。如需在加载画面显示期间接受点击，请将其面板注册到加载画面（例如 `net_levels.register_overlay(overlay.panel)`）。

断线玩家在其他玩家眼中如何呈现交由游戏代码决定。在服务端上，受控对象会收到中性输入使角色原地停步。在演示仓库中，`gdscript/network/demo_lost_badges.gd`（`DemoLostBadges`）读取 `session.get_slots()` 并在每位断线玩家的对象头顶显示状态徽章（通过其导出的 `badge` 场景配置；留空即禁用）。

## 服务端上的网络对象

网络对象就是普通的 Godot 节点，配上一份定义其复制属性、仅服务端存在的子节点、可见性范围与生命周期回调的 `NetSchema`。拉杆、门、宝箱等道具无需编写任何联机样板代码。关卡中预置的对象按场景、脚本或基类脚本匹配 `session.schemas` 中的模式；运行时生成的对象则来自 `session.kinds`：

```gdscript
var lever := NetSchema.of([^":on"])
lever.spawned_method = &"net_spawned"           # net_spawned(role)：对象进入游玩
lever.despawning_method = &"net_despawning"     # net_despawning(reason)：离场前的最后回调
session.schemas = NetSchemaRegistry.new().add_script(Lever, lever)
session.kinds = NetKinds.new().add(&"crate", preload("res://things/crate.tscn"), NetSchema.of([^":opened"]))
```

`NetSession` 在启动时会校验两份目录：缺失场景或模式、重复属性或无效属性路径都会以 `ERR_INVALID_DATA` 中止启动并逐条报告错误。

### 空间

每个关卡在进入场景树前注册为一个 `NetSpace`：

```gdscript
var space := session.world.add_space(level)
add_child(level)
```

关卡对象按场景树顺序获得确定性 ID，同时空间会计算对象列表哈希，供客户端与本地关卡场景副本核对。对象在关卡入树就绪后的首个应用阶段激活（`space_activated`）。调用 `remove_space(space)` 会将它们移出游玩（以 `SPACE_REMOVED` 调用每个对象的离场回调，随后发出 `space_removed`），但节点释放仍留给关卡持有者决定。未调用 `remove_space()` 就直接销毁关卡会以一条警告拆除其空间。

由于客户端直接从 `.tscn` 文件实例化关卡，`add_space()` 会在树外短暂实例化一份场景副本以采样基线状态并随即释放。无论是在 `add_space()` 之前还是之后在服务端做的修改（例如载入世界存档）都会自动同步，而未改动的关卡对象零带宽开销。由代码构建、没有场景文件的关卡则会同步所有对象的完整状态。

不归属于具体关卡物理位置的对象（例如背包物品或任务状态）存放在 `world.global_space` 中，贯穿整个会话并随场景树一同暂停。可见性规则如下：

| `visibility` | 允许所在空间 | 可见对象 |
|---|---|---|
| `SPACE`（默认） | 关卡空间 | 当前跟随该关卡的玩家（即其任一受控对象最近生成或迁入的关卡） |
| `OWNER` | 全局空间 | 仅所属玩家 |
| `ALL` | 全局空间 | 所有玩家 |

违反上表的 `spawn()` 和 `move_to_space()` 调用会被拒绝；预置关卡对象必须使用 `SPACE`。

### 请求与通知

服务端游戏代码向 `NetWorld` 提交请求，后者会立即校验并在下一个应用阶段执行。每个物理刻运行两次应用阶段：一次紧接在收到网络流量之后，一次在刻末发送出站数据包之前。

| 请求 | 即时效果 | 应用阶段效果 |
|---|---|---|
| `spawn(kind, space, at, params, owner)` | 在树外实例化节点并分配其 ID（`get_id()`、`find_pending()`） | 在 `_ready()` 之前应用 `params`，按变换 `at` 加入场景树，再调用 `spawned_method` 并发出 `object_spawned`（同一批次的所有节点都会先全部入树再触发任何回调） |
| `despawn(node, reason)` | 立即从 `find()` 中移除节点 | 调用 `despawning_method`、发出 `object_despawning` 并释放节点（嵌套的网络对象按顺序跟随离场）。尚未入树的待生成对象会被静默释放 |
| `set_owner_slot(node, slot)` | — | 更改所有者、递增纪元、清除控制权、重发适配新受众的状态、发出 `owner_changed` |
| `set_controlled(node, on)` | — | 为所属槽位授予或收回玩家输入控制权（一名玩家可控制多个对象；服务端槽位 `0` 不控制任何对象） |
| `set_in_transit(node, on)` | — | 将受控对象标记为传送途中：应用一次中性输入（`NetInputSource.neutral()`）、在无输入状态下步进、丢弃客户端帧、立即执行命令。客户端停止生成输入帧并展示服务端状态直至清除，之后重新开始预测（双方均可查 `is_in_transit()`）。该标志的其他含义由游戏自行决定。变更所有者会自动清除该标志 |
| `move_to_space(node, space, at)` | — | 通过目标空间的 `placement` 迁移对象、递增纪元、连同嵌套网络对象一并迁移、发出 `space_changed`。预置关卡对象不可跨空间移动（`ERR_INVALID_PARAMETER`） |

回调与信号处理函数可以自由发起新请求、停止会话或销毁节点——`NetWorld` 绝不在变更中途触发回调，而会在同一应用阶段的下一轮处理后续请求（每阶段最多 `MAX_ROUNDS = 16` 轮；超出轮数会报错并推迟到下一阶段）。

服务端上不经 `despawn()` 的直接场景树操作：

| 服务端操作 | 结果 |
|---|---|
| `queue_free()` | 视同原因码为 `FREED` 的 `despawn()`（删除前仍触发回调） |
| `free()` | 不触发回调直接丢弃记录并记录警告（释放整张关卡仅记录一条警告） |
| 移出场景树 | 对象保持注册并标记为脱离（`is_detached()`），直至重新加入其空间 |
| 挂载到任何空间之外 | 视为脱离并记录警告 |
| 手动改挂到另一空间 | 运行时生成的对象会伴随警告迁移并递增纪元；预置关卡对象则伴随警告变为脱离，直至放回原关卡 |
| 在同一空间内改挂到另一节点下 | 合法；客户端看到该对象相对于空间根节点的变换 |
| 停止会话 | 以 `SESSION_ENDED` 调用所有对象的 `despawning_method`，随后释放运行时生成的对象，保留预置关卡对象不动。把运行中的 `NetSession` 移出树会不经回调直接关闭；若它在某一刻中途被自身某个信号的处理函数移出树（例如在 `slot_left` 时切换场景），它会像在信号中调用 `stop()` 之后那样跳过该刻的剩余部分，并在当前阶段结束时关闭 |

玩家离开时，其名下对象仍归属该槽位，由你的 `slot_left` 处理函数决定如何处置：

```gdscript
func _on_slot_left(slot: PlayerSlot) -> void:
	for node in session.world.get_owned(slot.id):   # 包含待生成对象
		session.world.despawn(node, &"left")
```

### 长时操作

`start_operation(slot_id, node, timeout)` 用于追踪跨越多物理刻的服务端流程，例如传送前加载目标关卡。它会在某个应用阶段以恰好一条信号结束——满足全部前置条件后调用 `complete()` 触发 `finished`，否则触发 `cancelled(reason)`：

- `SLOT_LEFT`：玩家已离开；
- `DESPAWNED`：对象已离场；
- `EPOCH_CHANGED`：对象更换了所有者或空间；
- `TIMEOUT`：已超时；
- 显式调用 `cancel()`；或
- `SESSION_ENDED`：会话已停止。

长时流程因此无需在每个回调里手动反复检查玩家和对象是否仍存活。

## 客户端上的网络副本

每个客户端都持有所属玩家可见的一切对象的网络副本（network replica）：全局空间中的 `ALL` 对象与本玩家拥有的 `OWNER` 对象，以及玩家当前跟随关卡中的对象（其任一受控对象最近生成或移入的关卡；即便玩家英雄阵亡，客户端也会留在该关卡直到关卡被移除）。运行时生成种类的网络副本由对应种类的场景剥离 `server_only` 节点后实例化而来；预置关卡对象的网络副本就是客户端本地关卡场景副本中的对应节点。

每个网络副本都会在 `_ready()` 运行之前收到初始服务端状态，因此 `Area3D` 节点绝不会在世界原点误触重叠。网络副本默认滞后于推算的服务端物理刻 `interpolation_delay`（0.1 秒）渲染（`session.get_display_tick()`）。在内存进程内回环网络（本地主机客户端）上，由于数据包不会迟到且更长延迟会导致与主机英雄的接触不同步，网络副本仅滞后 1 刻。

客户端 `NetWorld` 会将修改类服务端请求作为错误拒绝，而只读查询在网络副本上行为完全一致：`find()`、`get_id()`、`get_owner_slot()`、`get_epoch()`、`get_space()`、`get_role()`、`same_space()`、`get_spaces()` 以及 `get_controlled()`（针对本地玩家槽位）。`session.get_slots()` 与 `slots_changed` 暴露同步后的玩家列表。

### 跟随玩家所在关卡

客户端游戏代码负责加载关卡场景，而 `NetWorld` 决定应跟随哪个空间以及初始状态何时同步完毕：

```gdscript
var world := session.world
world.space_announced.connect(func(space: NetSpace) -> void:
	var level: Node = load(space.key).instantiate()   # space.key 与传入 add_space() 的键一致
	world.describe_space(space, level))               # 同步完成前先不要加入场景树
world.space_synced.connect(func(space: NetSpace) -> void: levels.add_child(space.root))
world.space_removed.connect(func(space: NetSpace) -> void:
	if is_instance_valid(space.root) and not space.root.is_queued_for_deletion():
		space.root.queue_free())
```

| 事件 | 客户端行为 |
|---|---|
| 受控对象在某关卡生成或移入某关卡 | 发出 `space_announced(space)`；游戏实例化关卡场景并调用 `describe_space()` |
| `describe_space(space, root)` | 向服务端核对关卡对象哈希（不匹配返回 `ERR_INVALID_DATA`），剥离 `server_only` 节点，并通知服务端下发改动过的关卡对象、已销毁列表与运行时生成对象 |
| 初始同步完成 | 旧关卡网络副本以 `SPACE_LEFT` 收到 `despawning_method` 并离场；发出 `space_synced(space)`，游戏将 `space.root` 加入场景树并激活其中对象（`space_activated`）。从旧关卡直接迁入新关卡的对象会直接转移而不经历销毁 |
| 加载途中通告了更新的关卡 | 丢弃加载中的空间（`space_removed`）；以最新通告为准 |
| 服务端移除了该关卡 | 网络副本收到 `SPACE_REMOVED`，随后触发 `space_removed` |

调用 `release_space(space)` 可在初始同步完成前放弃一个空间。

在服务端上，当客户端确认收齐某空间的完整初始状态后，每次 `describe_space()` 会触发一次 `slot_space_synced(slot, space)`（`is_space_synced(slot_id, space)` 可查询同一状态）。使用 `LevelSet` 和 `LevelHost` 的项目可直接通过 `addons/iso_orbit/adapter_levels_to_network/` 自动化整套流程（含跨关传送）。

### 网络副本如何展示状态

模式中的每个 `NetProperty` 可指定网络副本在两份服务端快照间的插值方式：

| `display` | 支持类型 | 网络副本插值方式 |
|---|---|---|
| `HOLD`（默认） | 任意支持类型 | 取显示刻及之前最新值（适用于低频变化） |
| `SNAP` | 任意支持类型 | 取显示刻及之前最新值（适用于高频离散变化） |
| `LINEAR` | `float`、向量、`Color` | 线性插值；带 `period` 的 `float` 会沿最短环绕路径插值（适用于循环进度） |
| `ANGLE` | `float`（弧度） | 最短弧角插值 |
| `BASIS` | `Basis`、`Quaternion` | 球面/圆弧旋转插值 |
| `TRANSFORM` | `Transform3D` | 旋转走圆弧插值，位置与缩放走线性插值 |

支持的 Variant 类型：`bool`、`int`、`float`、`String`、`StringName`、`Vector2`、`Vector2i`、`Vector3`、`Vector3i`、`Vector4`、`Color`、`Quaternion`、`Basis`、`Transform3D` 以及 `PackedByteArray`（根据节点上该属性的值自动推断）。

- `audience` 控制接收方：`ALL`、`OWNER`、`OTHERS`（除所有者外的所有人）或 `SPAWN`（用于不可变视觉属性，仅在首次出现时发送一次）。变更所有者会为每位受影响玩家重发对应视图。
- `precision` 将浮点数量化为固定步长（例如 `0.001` 表示毫米精度；`0` 发送完整 32 位浮点）。
- `notify` 会在显示刻属性值变化时调用 `NetSchema.changed_method`。
- 单个对象对单个玩家的编码状态不得超过 1000 字节（包括生成或注册关卡时的 `params`）；后续若增长超过 1000 字节会记录一次警告并跳过该对象，不会阻塞其他对象。

```gdscript
var schema := NetSchema.of([^":position", ^":quaternion", ^":health"])
schema.properties[0].display = NetProperty.Display.LINEAR
schema.properties[0].precision = 0.001
schema.properties[1].display = NetProperty.Display.BASIS
schema.properties[2].notify = true             # 在网络副本上调用 net_changed(^":health")
schema.changed_method = &"net_changed"
```

根节点摆放属性（`position`、`rotation`、`quaternion`、`basis`、`scale`、`transform`）均相对于空间根节点（在所有对等端都位于原点）复制，因此在服务端空间内改挂父节点后客户端仍保持对齐。`mark_teleported(node)` 和 `move_to_space()` 会让网络副本直接瞬时到位而非跨越空隙插值，更新暂停也不会导致网络副本在空闲时段漂移。

网络副本遵循单一写入者原则：如果客户端代码在本地覆写了 `HOLD` 或 `SNAP` 属性，复制流会在 15 个物理刻内恢复权威值并记录警告。在客户端手动释放网络副本会记录警告，且只要该对象仍在视野内服务端就会重新创建它。

### 编解码器托管的状态

状态无法用一组扁平属性表示的复杂对象（如角色）可为 `NetSchema.codec` 指定一份 `NetStateCodec`。编解码器负责读取对象状态、编码所有者与非所有者视图、解码快照、混合状态、应用到网络副本、在入树前摆放新网络副本，以及控制各对等端的模拟模式。模式中额外的普通属性仍会与编解码器状态在同一版本号下共同复制，共享 `poll_ticks`、`mark_dirty()`、载具、带宽预算与重传。具备预测能力的编解码器还能让所属客户端立即步进自身对象（见[客户端预测](#客户端预测)）。`addons/iso_orbit/adapter_ground_character_to_network/` 提供了 `GroundCharacter` 的编解码器。

### 搭乘其他物体

```gdscript
world.set_carrier(crate, cart)    # 木箱搭乘在推车上
world.set_carrier(crate, null)    # 木箱离开推车
```

`set_carrier(node, carrier)` 会相对于 `carrier` 复制 `node` 的变换，使乘客（如升降台、移动推车上的物体）每一帧都稳稳锁定在载具的网络副本上。实际物理移动仍由游戏代码负责（改挂父节点、物理或脚本）。两个节点必须都是同一关卡空间内的网络 `Node3D` 实例，且载具链不能成环或超过 `MAX_CARRIERS`（4 级）；非法调用会被立即拒绝。

登乘与离开载具都会在世界空间中过渡而不跳变。如果载具离场或离开场景树，或者载具与乘客中任一方切换了空间，乘客会自动下车并留在当前世界位置。在客户端上，乘客只会在其载具就绪后才进入游玩；`get_carrier()` 返回网络副本当前显示刻生效的载具。搭乘载具期间，客户端预测会暂停（转为 `CONTROLLED` 角色）同时继续上报输入，离开载具后从服务端状态恢复预测。

### 带宽预算与优先级

每个物理刻，服务端向每个客户端至多发送一个 1200 字节的数据包，受 `slot_budget`（默认每玩家 64000 B/s；`0` 表示不限）和可选的 `server_budget`（跨全体玩家的总上行上限，按轮询公平分配）约束。包头、确认应答和玩家列表更新永远优先发送；生成、销毁与事件在有状态更新排队时至多占用剩余预算的一半；其余空间先分配给玩家受控对象的状态，再按累计等待时间乘以 `NetSchema.priority` 排序分配给其他可见对象（杜绝饥饿）。

服务端默认每个物理刻采样对象属性。设置 `poll_ticks = N` 可将读取分散到每隔 `N` 刻一次；设置 `poll_ticks = 0` 则仅在游戏代码调用 `world.mark_dirty(node)` 时读取。生成、切空间、变更所有者或变更载具时始终全量采样。无论有多少观察者，每个变动状态在每刻至多为所有者编码一次、为非所有者编码一次。

任何每隔 `N` 刻轮询一次的插值属性（`LINEAR`、`ANGLE`、`BASIS`、`TRANSFORM` 或编解码器状态）都要求 `interpolation_delay` 大于 `N` 刻加上网络延迟——否则网络副本会因等待下一个采样点而卡顿。对于轮询周期本身就达到或超过 `interpolation_delay` 的种类或关卡对象，客户端会各自记录一次警告。

未发生变化的对象会在数据包有空闲空间时每隔 5–10 秒顺带重播一次。如果网络副本的可比对状态偏离了服务端（不含 `SPAWN` 专用或受众受限属性），客户端会将其纠正并记录一条漂移警告（测试中视为失败）。

### 网络副本角色与通知

`get_role()` 返回网络副本当前的角色：`CONTROLLED`（归本地玩家拥有并控制，展示服务端状态）、`PREDICTED`（本地预测——见[客户端预测](#客户端预测)）或 `OBSERVER`（其余所有网络副本）。网络副本除调用模式的生命周期回调外，还会触发三个客户端专属钩子：

| 回调 | 触发时机 |
|---|---|
| `spawned_method(role)` | 网络副本进入游玩 |
| `changed_method(path)` | 带有 `notify = true` 的属性在显示刻发生变化 |
| `role_method(role)` | 本地玩家获得/失去控制权，或预测开始/停止 |
| `event_method(name, args)` | 对象事件在显示刻到达 |
| `despawning_method(reason)` | 网络副本离场：服务端原因（`DESPAWNED`、`FREED`、`SPACE_REMOVED`），或 `OUT_OF_VIEW`（玩家不再看到该对象）、`DETACHED`（在服务端被移出场景树）、`SPACE_LEFT`（玩家去了另一个关卡）、`RELEASED`（网络副本交还了被接管的节点）、`SESSION_ENDED` |

`NetWorld` 也会在客户端上发出对应信号，包括 `object_event`、`space_event`、`space_announced` 和 `space_synced`。

### 事件

事件用于传递瞬时一次性效果（音效、闪光、台词）。由服务端发出，观看中的客户端会在显示刻（且早于同刻可能发生的销毁）收到：

```gdscript
world.emit_event(lever, &"creak")                                         # 拉杆的所有观察者
world.emit_event(hero, &"hurt", [12], NetEvent.Audience.EXCEPT_OWNER)     # 所有者已在本地播放
world.emit_space_event(space, &"thunder", [], Vector3(10.0, 0.0, 4.0))    # 空间内所有人在该位置收到
```

事件名上限 32 字节，参数上限 256 字节（使用支持的 Variant 类型）。每条事件在其 `lifetime`（默认 1 秒）内至多投递一次。若对象在两次数据包之间就完成生成与销毁，其事件会降级为该对象位置上的空间事件。丢包重传可能导致事件乱序到达——任何持久状态变化都应放进复制状态而非事件中。

## 玩家输入与命令

### 输入帧

被标记为受控（`set_controlled()`）且在 `NetSchema.input` 中配置了 `NetInputSource` 的对象，会在服务端按客户端逐刻输入帧步进。客户端在物理优先级 `0` 的输入阶段将输入采样为每刻一帧——请从输入回调或优先级低于 `0` 的 `_physics_process()` 提交输入，确保落在当前物理刻。每个数据包会重发全部未确认帧，上限 600 字节与 1 秒历史（优先丢弃最旧帧；单帧上限 512 字节），使偶发丢包对玩法透明。

服务端按序号每刻应用一帧，同时编解码器会阻止该对象自行步进：

| 情形 | 服务端行为 |
|---|---|
| 本刻没有可用输入帧 | 保持对象停在原地并维持先前输入状态，同时把本刻记入追赶额度，确保严格 1:1 物理刻步进 |
| 连续 `input_idle_time`（0.5 秒）无输入帧 | 调用一次 `NetInputSource.neutral()` 并在无输入状态下步进对象 |
| 队列超过 `input_queue_frames`（3）且存有追赶额度 | 每刻消费两帧直至用完追赶额度，在延迟抖动后无缝追赶而不丢帧 |
| 队列持续超过 `input_queue_frames` 达 1 秒 | 识别为客户端时钟偏快、抢先发包或服务端卡顿；在约 2 秒内每刻丢弃一帧多余帧（计入 `PlayerSlot.dropped_frames`），防止客户端跑在服务端时间前面并触发客户端纠偏 |
| 队列超过 1 秒的帧数 | 丢弃最旧帧 |
| 来自旧纪元（所有者或空间已变更）的帧 | 确认应答并忽略 |
| 针对非受控对象或载荷损坏的帧 | 丢弃并计入 `PlayerSlot.dropped_frames`；只收到损坏帧期间，对象按未收到任何帧的情况等待 |

### 客户端预测

当受控对象的模式同时提供 `NetInputSource` 与具备预测能力的 `NetStateCodec`（`predicts()` 返回 `true`，例如 `predict = true` 的 `GroundCharacterNetCodec`）时，所属客户端会在收到输入时立即在本地步进对象——实现零延迟的跳跃与转向，同时维持服务端权威（`PREDICTED` 角色）：

1. 在服务端确认了首个玩家输入帧的状态到达之前，对象以服务端网络副本展示（`CONTROLLED`）。收到该状态后，客户端恢复该状态、重放后续本地帧，并在之后的每个输入阶段本地步进新帧。
2. 客户端保留最多 2 秒的（输入帧、刻后状态）历史。每个服务端数据包都标注了最后应用的帧号及对应状态版本号；该状态到达后，编解码器通过 `mismatch()` 将其与存储的快照比对。
3. 若出现差异，客户端用服务端状态调用 `restore()`，随即带着记录的玩家选择项立即重放其后的全部输入帧（`begin_replay()`、`end_replay()`），再通过 `NetInputSource.give_again()` 重新应用上一帧之后新触发的实时输入。视觉输出经由 `shift_shown()` 在 `correction_time`（0.15 秒）内平滑消除 95% 的偏移；超过 `snap_distance`（3 米）或被编解码器标为 `PLACED` 的纠偏则直接瞬时对齐。
4. 来自新纪元的状态会让预测从该状态重新开始。如果确认的帧早于 2 秒历史缓冲区，则触发一次完整纠偏。

由于服务端与客户端严格 1:1 执行输入帧，并在相同的帧边界之间应用命令与选择项，正常网络延迟、抖动和短暂丢包会产生零纠偏。只有当服务端状态发生分歧（仅服务端存在的障碍或冲量、传送、永久丢失的帧或因时钟偏快丢弃的帧）时才会触发纠偏。搭乘载具期间会暂停预测（见[搭乘其他物体](#搭乘其他物体)）。

自定义预测编解码器需实现 `predicts()`、`mismatch()`、`restore()`、`begin_replay()`、`end_replay()`、`place_of()` 与 `shift_shown()`；自定义输入源需实现 `hold_live()` 与 `give_again()`。参与模拟的对象必须能从任意恢复快照确定性重放，且同一物理刻内重复下达命令必须幂等，因为重放后会重新应用实时输入。

### 接管玩家英雄

客户端场景通常已预先搭好接完相机、输入和 HUD 的本地英雄。调用 `adopt(kind, node)` 可将该已有节点绑定到本地玩家名下 `kind` 的网络副本，而不再额外生成重复节点：

```gdscript
session.world.adopt(&"hero", $Hero)    # 仅客户端可用；节点必须已在场景树中
```

当首个归属于本玩家的 `kind` 网络副本抵达时，它会就地接管该节点并将其传送到服务端的变换位置。该节点不得包含 `server_only` 路径（网络世界拒绝剥离由游戏场景自管的节点），且 `kind` 必须存在于 `session.kinds` 中。只要当前没有匹配的活动网络副本（生成前、销毁后或关卡加载期间），`NetWorld` 会停放该节点——将其隐藏、暂停处理并禁用碰撞——待下一个网络副本到达时再自动重新挂载。修改停放中的节点会触发警告并回滚改动。调用 `release(kind)` 可解除接管（活动网络副本以 `RELEASED` 离场，由标准网络副本替代，同时恢复节点停放前的状态）。在服务端调用、对已联网节点调用或对同一种类重复调用 `adopt()` 都会返回错误。

### 命令

命令是由客户端发起的可靠一次性动作（拉动拉杆、确认传送门、发送聊天）。服务端与客户端在启动前注册完全一致的命令表；处理函数仅在服务端执行：

```gdscript
# 在服务端和客户端两端都注册；客户端上的处理函数不会被调用。
session.register_command(&"use", [TYPE_INT], _on_use, true)    # 绑定到对象纪元
session.register_command(&"say", [TYPE_STRING], _on_say)

func _on_use(slot: PlayerSlot, object: Node, lever_id: int) -> void:
	...

# 从客户端发送：
session.send_command(&"use", [lever_id], hero)    # 指向玩家受控英雄
session.send_command(&"say", ["Hello"])           # 指向玩家槽位
```

`send_command()` 返回命令 ID 并可靠重传（即使跨越短暂断线），直到服务端严格执行一次或发出 `command_refused`。槽位命令以及针对无输入对象的命令会在首个应用阶段按序执行；针对输入驱动对象的命令则会在紧接 `send_command()` 之前录制的输入帧与下一帧之间执行，使其作用于玩家看到的确切状态（输入帧等待时随之等待，对象空闲时立即执行）。如果目标对象在此期间切换了空间或所有者，绑定纪元的命令会被拒绝；未绑定纪元的命令仍会执行。

| 拒绝码 | 原因 |
|---|---|
| `OTHER_EPOCH` | 绑定纪元的命令到达时，对象已经更换了空间或所有者 |
| `OBJECT_GONE` | 目标对象已销毁或正在离场 |
| `NOT_IN_PLAY` | 服务端已将该对象移出场景树（同时会拒绝等待输入帧的命令） |
| `NOT_CONTROLLED` | 发送玩家并不控制目标对象 |
| `TOO_MANY` | 超出 `commands_per_second`（30）及同等突发配额 |
| `INVALID` | 未知命令码或参数类型不匹配 |
| `RESTARTED` | 客户端崩溃重连后不再持有原有世界状态（针对崩溃前排队的帧命令） |
| `SLOT_LEFT` | 玩家已离开会话 |

参数上限 255 字节。单个数据包最多携带 16 条命令（总计 400 字节），客户端最多排队 256 条未确认命令。如果对象不受控制或队列已满，`send_command()` 不发送并返回 `0`；非法调用（在服务端调用、未知名称、参数类型错误或无目标对象却绑定纪元）则会记录错误。

### 玩家选择项

受控对象上允许玩家自行调节的属性（例如跳跃高度）可在其 `NetProperty` 上标记 `choice = true`：

```gdscript
var jump := NetProperty.of(^":jump_height")
jump.choice = true
schema.properties.append(jump)

# 服务端校验钩子（在范围与有限值检查之后运行）：
session.choice_rule = func(slot: PlayerSlot, node: Node, path: NodePath, value: Variant) -> bool:
	return path != ^":jump_height" or value <= 1.2
```

客户端可以像单人游戏一样直接修改选择项属性。每次变更会通过 `NetSession.CHOICE_COMMAND` 传输（受 `commands_per_second` 限流），并在两端相同的输入帧边界之间生效，从而让预测与重放保持一致。服务端只接受符合属性 `@export_range`、为有限数值且通过 `choice_rule` 的值；被拒绝、超界或超过 255 字节的值会在客户端回滚并发出 `world.choice_refused(node, path, value)`。控制对象期间，所属客户端显示自己的选择值（被接管的英雄还会自动发送本地初始值）；其他客户端——以及失去控制权后的原所有者——均显示服务端的值。选择项属性要求模式具备输入源、不能指向根节点摆放属性，且受众必须为 `ALL` 或 `OWNER`。

选择项路径上的任何 `Resource`（例如 `^"NavigationMover:settings:sprint_speed_multiplier"`）都会在服务端对象上自动复制一份独立副本——同时每条模式属性路径上的资源也会在客户端网络副本入树前（或 `adopt()` 时）自动复制——确保修改单个实例绝不会污染场景共享资源。

## 设置

`NetSessionSettings` 中的默认值同时适用于本插件与演示项目：

| 设置 | 默认值 | 说明 |
|---|---|---|
| `max_players` | `8` | 同时在线玩家上限，包含本地主机客户端 |
| `lost_after` | `3.0` 秒 | 服务端：将槽位标记为 `LOST` 前的静默时长（应长于关卡加载等最坏客户端卡顿） |
| `client_lost_after` | `2.0` 秒 | 客户端：进入 `LOST` 前的无包或无新确认时长 |
| `reconnect_after` | `3.0` 秒 | 客户端：进入 `LOST` 后在原连接上等待、开始尝试新连接前的时长 |
| `return_window` | `60.0` 秒 | 找回断线槽位的宽限期（双方各自按本地刻计时，因此服务端调试暂停时会比客户端等待得更久） |
| `attempt_timeout` | `4.0` 秒 | 客户端：单次加入/重连尝试（及欢迎包后等待）的超时；服务端：静默连接与未确认槽位的超时 |
| `connect_timeout` | `10.0` 秒 | 客户端：首次连接跨多轮尝试的总时间预算 |
| `hello_interval` | `0.25` 秒 | 客户端：收到回应前重发问候包的间隔 |
| `busy_slot_window` | `1.0` 秒 | 服务端：用于以 `SLOT_BUSY` 拒绝重复启动的近期活跃判定窗口 |
| `slot_budget` | `64000` B/s | 服务端：含包头在内的单玩家出站带宽上限（`0` = 不限；对本地主机客户端不生效） |
| `server_budget` | `0` B/s | 服务端：全体玩家合计上行带宽上限（`0` = 不限） |
| `return_file` | `user://net_return.cfg` | 客户端：崩溃恢复令牌文件路径（留空则禁用崩溃恢复） |
| `peers_per_player` | `3` | 监听主机上每个 `max_players` 槽位对应的 ENet 对等端池倍率 |
| `interpolation_delay` | `0.1` 秒 | 客户端：网络副本落后于服务端时间的渲染延迟（更大可吸收更多抖动/丢包，更小延迟更低；对插值属性必须大于 `poll_ticks` 加网络延迟；在内存进程内回环网络上强制为 1 刻） |
| `input_queue_frames` | `3` | 服务端：受控对象触发追赶前的目标抖动缓冲深度（更大在抖动下更平滑，更小延迟更低） |
| `input_idle_time` | `0.5` 秒 | 服务端：输入帧停止到达后施加中性输入前的等待时间（`0` = 立即） |
| `commands_per_second` | `30` | 服务端：每玩家每秒命令速率限制，附带同等突发配额（超出以 `TOO_MANY` 拒绝） |

`NetSession` 会在启动时对自相矛盾的配置记录警告——例如 `return_window` 短于 `client_lost_after + reconnect_after`，或带宽预算低于 `8000` B/s（勉强大于包头开销）——同时客户端会对插值轮询周期超过 `interpolation_delay` 的每个种类或关卡对象记录一次警告。

## 加密（DTLS）

默认情况下，ENet 以明文发送 UDP 数据包。在共享网络（公共 Wi-Fi、局域网或不受信任的路由器）中，任何监听流量的人都可以读取数据包内容，或截获玩家的崩溃恢复槽位令牌（`NetReturnFile`）并接管其槽位。

`ENetTransport` 通过两个可选属性支持 Godot 内置的 **DTLS**（数据报传输层安全协议——相当于 UDP 上的 HTTPS）：

- `tls_options: TLSOptions` — 默认为 `null`（不加密）。监听端服务端传输传入 `TLSOptions.server(key, certificate)`，客户端传输传入 `TLSOptions.client(trusted_chain)`（本地测试时可传入 `TLSOptions.client_unsafe()`）。
- `tls_hostname: String` — 经过校验的客户端所核对的可选证书主机名。留空时，传输层将使用传给 `start_client()`（或保存在 `NetReturnFile` 中）的服务端地址。

`ENetTransport.create_host()` 会在启用 DTLS 前验证 `TLSOptions` 的角色（服务端与客户端），并确认服务端同时具备私钥和证书；若配置有误，则返回 `null` 并通过 `get_error()` 给出明确错误消息。已加密的传输会在 `describe()` 中附加 `(DTLS)`。通信双方必须匹配：明文客户端无法加入 DTLS 服务端（握手会以 `CONNECT_FAILED` 超时失败），而 `LoopbackNetwork` 在内存中运行，始终保持不加密。

### DTLS 能防范什么

两种不同的证书配置提供两个级别的防护：

| 配置方案 | 防范窃听与令牌窃取 | 防范主动服务端冒充（中间人攻击 / MITM） | 典型用途 |
|---|---|---|---|
| **自签名证书**（`TLSOptions.client_unsafe()`） | 是——所有 UDP 数据包与槽位令牌在网络传输中均经过加密 | 否——客户端不依据受信任机构验证服务端身份 | 本地游玩、局域网联机，以及没有域名的演示环境 |
| **CA 签发并验证的证书**（`TLSOptions.client(ca_chain)`） | 是——所有 UDP 数据包与槽位令牌在网络传输中均经过加密 | 是——客户端会校验证书链与服务端主机名 | 拥有域名和受信任证书的正式生产服务器 |

### 在游戏中接入 DTLS

```gdscript
# 服务端：加载私钥与 X.509 证书链。
var key := CryptoKey.new()
key.load("res://certs/server.key")
var cert := X509Certificate.new()
cert.load("res://certs/server.crt")

var server_transport := ENetTransport.new(7777)
server_transport.tls_options = TLSOptions.server(key, cert)
session.start_server([server_transport])

# 客户端：使用受信任的 CA 链（若为 null 则使用系统 CA）校验服务端证书。
var ca := X509Certificate.new()
ca.load("res://certs/ca.crt")

var client_transport := ENetTransport.new()
client_transport.tls_options = TLSOptions.client(ca)
client_transport.tls_hostname = "game.example.com"
session.start_client(client_transport, "game.example.com", 7777, "Wanderer")
```

### 演示项目如何配置加密

在演示仓库（`gdscript/network/demo_net_tls.gd`）中，加密为可选项，绝不强迫玩家手动配置证书：

- 首次打开 `gdscript/network/net_launcher.tscn` 时，会弹出一次性对话框询问是否立即配置 DTLS。选择**否**会在 `user://settings.cfg` 中记录 `network/dtls_prompted`（即使点击**全部重置**也会保留该标记）且不再询问。单人模式（`gdscript/boot.tscn`）在内存中运行，从不弹出此提示。
- 选择**是，立即配置**会使用 Godot 内置的 `Crypto` 类在本地生成 2048 位 RSA 密钥与自签名证书，保存到 `user://net_dtls.key` 和 `user://net_dtls.crt`，并启用 `network/dtls_enabled`。
- 即使创建或保存证书失败（例如被杀毒软件拦截或目录权限受限），演示项目也绝不会崩溃或阻断游玩：加密保持关闭，错误提示会引导玩家前往**设置（F10）→ 网络**稍后重试，启动器本身继续正常运行。
- 开启 `network/dtls_enabled` 后，若证书文件缺失或无法读取，服务端绝不会静默回退到明文；启动器会发出警告，并提供**打开网络设置**按钮以重新生成证书或关闭加密。
- 面向专用服务器与测试的命令行覆盖参数：`--dtls` / `--no-dtls`、`--cert <path>`、`--key <path>`、`--ca <path>`（将演示客户端切换为带校验的 `TLSOptions.client()`），以及 `--tls-hostname <name>`。

## 调试

`NetSession.get_debug_facts()` 以可直接传给 `JSON.stringify()` 的纯值（数字、字符串，以及使用字符串键的数组与字典）返回会话网络当前正在进行的状态。丢包基于复制流自身的数据包编号计数，字节数统计的是不含传输层头部的流数据包体积，因此通过 ENet 和回环网络（loopback）读到的指标口径完全一致。会话未运行时，仅包含 `state` 和 `close_reason`。

| 键名 | 所属方 | 含义 |
|---|---|---|
| `role`、`state`、`tick`、`tick_rate`、`paused` | 双方 | `"server"` 或 `"client"`、会话状态、当前刻号、每秒物理刻数，以及场景树是否处于暂停状态 |
| `net_time_usec` | 双方 | 过去 5 秒内每个物理帧中会话自身工作的耗时微秒数：`mean`、`p99` 与 `max` |
| `round_trip_ms` | 双方，服务端按玩家统计 | 往返时延（毫秒）；首次采样前为 −1 |
| `loss_in_pct`、`loss_out_pct`、`late_in_pct` | 双方，服务端按玩家统计 | 最近 32 个数据包中的丢包占比：对方发送的包丢包率，以及本方发送的包丢包率（根据确认回执统计）；首个数据包前为 −1。客户端只使用服务端最新的数据包：在更新的包之后抵达的包不算丢失，而是算作迟到（`late_in_pct`，服务端恒为 0）。客户端不会对其进行确认，因此在服务端会计入 `loss_out_pct` |
| `packets_out_s`、`bytes_out_s`、`packets_in_s`、`bytes_in_s` | 双方，服务端按玩家统计 | 最近一整秒内的流数据包数量与字节数 |
| `packets_out`、`bytes_out`、`packets_in`、`bytes_in` | 双方，服务端按玩家统计 | 自连接建立以来的累计值 |
| `spaces` | 双方 | 每个空间的 `id`、`key`、`state` 以及活跃 `objects` 数量 |
| `slots` | 服务端 | 每名玩家一条记录：`id`、`name`、`state`、`epoch`、`local`、`connected`、`dropped_frames`、`commands_run`、`commands_refused`、上述流统计键以及下列键 |
| `budget_use_pct` | 服务端，按玩家统计 | 过去一秒内该玩家的数据包占 `slot_budget` 的比例；未设预算或本地玩家为 −1 |
| `seen`、`waiting`、`followed`、`frames_queued` | 服务端，按玩家统计 | 玩家视野内的对象数、仍有待发送数据的对象数、玩家正在跟随的关卡，以及按对象编号统计的排队输入帧数 |
| `objects`、`digest` | 服务端，按玩家统计 | 该玩家游戏端应当持有的状态：对象数量及其身份摘要 |
| `joining`、`unknown_connections`、`objects` | 服务端 | 正在接入的玩家数、尚未声明身份的连接数，以及全部网络对象数 |
| `slot`、`name`、`attempt` | 客户端 | 玩家槽位、名称与连接尝试次数 |
| `buffer_ticks`、`display_delay_ticks` | 客户端 | 最新服务端状态领先显示刻的刻数（小于零时网络副本需等待数据抵达），以及显示端的目标延迟 |
| `copies` | 客户端 | 按角色分类的网络副本数：`controlled`、`predicted` 与 `observer` |
| `objects`、`digest`、`followed` | 客户端 | 当前持有的网络副本数、其身份摘要，以及最新通告的关卡 |
| `corrections`、`last_correction_m`、`last_correction_reason` | 客户端 | 预测纠偏次数、最近一次纠偏幅度（米）以及具体差异项 |
| `set_back`、`resent_differ` | 客户端 | 在网络之外被改动并被拉回的网络副本数，以及重发状态与网络副本不一致的次数 |
| `commands_sent`、`commands_waiting`、`frames_waiting` | 客户端 | 已发出的命令数、尚未收到确认的命令数，以及尚未收到确认的输入帧数 |

摘要是按对象编号顺序，对每个对象的编号、拥有者、空间与纪元计算 MD5 哈希后取前 12 位十六进制字符：当服务端上某位玩家的 `digest` 与客户端一致时，说明双方对该玩家拥有哪些对象以及各自归属达成一致。服务端上离场的关卡对象在客户端关卡中仍保留最后一次身份，因此若其拥有者或纪元在离场期间发生变化，两端摘要会在其重新回到场内之前保持不同。

`NetSession.get_debug_log()` 按从旧到新返回会话协议最近的 128 条事件，每条均附带发生时的会话刻号：会话状态与连接尝试、拒绝与断连、玩家加入／掉线／回归／离开、被拒命令、关卡的通告／完成／移除、预测纠偏，以及被拉回的网络副本。该日志在会话多次重启之间持续保留。

在演示仓库中，断言失败的检查会打印场景树中每个会话的调试指标与协议日志（见[测试](../../../docs/zh_CN/testing.md)），演示项目本身也会在调试面板中展示这些指标：按 **F3**（`toggle_net_debug`）或在命令行传入 `--net-debug`。玩家客户端会显示自身连接、网络副本、预测与命令；服务端以及主机游戏还会列出所有玩家。

## 检查

在演示仓库中，所有联机测试套件均为可选套件，只要存在本插件就会由 `tests/run_checks.gd` 自动运行：

- `tests/net_transport_checks.gd`：按种子复现的进程内回环网络故障、握手丢包与未确认连接、对等端池耗尽、断开码与静默重置。
- `tests/net_session_checks.gd`：加入、重名去重、拒绝、离开、停止、单向/双向断连、多传输服务端、重连竞态（20 个种子）、超时过期、`SLOT_BUSY`（也包括较新的启动接管其槽位后才恢复运行的较早启动）、经 `NetReturnFile` 的崩溃恢复（返回失败时保留文件）、首次加入丢包、满服伴随半开对等端恢复、单向链路下的倒计时、客户端协议错误、恰在重连发出问候包的同一刻离开、被自身信号移出树的会话、玩家表同步，以及有无远程玩家时的暂停所有权。
- `tests/net_overlay_checks.gd`：覆盖层状态、扣除 RTT 预留的倒计时、各种状态下（含暂停）点击**退出**而不被 Space/Enter 误触、关闭原因、自定义关闭文案以及从 `finished` 重启会话。
- `tests/net_enet_checks.gd`：进程内真实 ENet 传输，覆盖网络副本生命周期、同关卡双玩家、移动物体、载具乘客、受众过滤、输入帧、命令以及 DTLS 加密（角色校验、经验证与自签名客户端、完整的 1200 字节 `NetHost.MAX_PAYLOAD` 数据包、明文/DTLS 不匹配拒绝以及通过 DTLS 的崩溃恢复）。
- `tests/net_world_checks.gd` 与 `tests/net_world_random_checks.gd`：目录校验、哈希、层级生成/销毁、所有权/控制权、应用轮次、`free()`/`queue_free()`、回调中途关闭、空间、迁移、可见性、长时操作，外加 50 个随机种子、240 刻的模糊测试场景，验证每一刻的场景树/注册表一致性、每个对象最多各收到一次生成与离场回调且顺序正确，以及零孤儿节点。
- `tests/net_stream_checks.gd`、`tests/net_command_checks.gd` 与 `tests/net_stream_random_checks.gd`：量化、时钟与 1 刻回环延迟、短命对象、墓碑、会忘掉已消失对象的玩家视野、关卡跟随与哈希不匹配、相对空间变换、无世界状态的崩溃恢复、事件、预算/优先级、空闲重同步、载具、`poll_ticks` 与 `mark_dirty()`、编解码器状态、命令排序/拒绝、快时钟丢帧，外加 50 个随机种子、600 刻的四客户端模糊测试场景（覆盖丢包、乱序、重复、断连、崩溃、快时钟与紧凑预算）。每段平静期之后，每个客户端的网络副本恰好是其玩家看到的那些对象，且所有者、空间、纪元、角色、载具和数值都与服务端一致；没有事件出现两次；每条命令恰好执行或被拒绝一次。

## 限制与边界

- ENet 默认使用其区间编码器压缩数据包（`ENetTransport.compression`），可将线上传输的字节数减少约三分之一。服务端与玩家必须使用相同的模式：ENet 仅在压缩后体积更小时才以压缩形式发送数据包，因此模式不一致时，玩家可能会先成功加入，随后掉线。
- 加密为可选启用：当 `ENetTransport.tls_options` 为 `null` 时，ENet 会以明文发送数据包和槽位令牌。使用自签名证书（`TLSOptions.client_unsafe()`）启用 DTLS 后，通信流量可在共享网络中免遭窃听；而要防范主动服务端冒充（MITM），仍需使用受信任证书并配合 `TLSOptions.client()`。
- 服务端与客户端必须运行在相同的物理刻率下，因为所有超时和序号均以物理刻计数。
- 与对等端断开事件同时抵达的数据包会被丢弃（与 ENet 一致）；断开原因应通过 `NetPackets.Code` 传递。
- 仅当受控对象的编解码器支持预测（`NetStateCodec.predicts()`）且当前未搭乘载具时才会启用预测；否则按服务端状态展示（`CONTROLLED`），延迟为往返时延加 `interpolation_delay`。
- 复制流 CPU 开销随服务端每个变化对象与客户端每个移动网络副本的 GDScript 调用次数增长。在笔记本电脑上的 60 Hz 发布构建中，4 名玩家配 1000 个网络对象（其中 100 个移动，每 2 刻轮询一次）在服务端耗时约 4 ms/刻，在每个客户端约 3.3 ms/刻。更大规模场景可通过提高 `poll_ticks` 或降低 `priority` 优化。
- 在默认的 64000 B/s `slot_budget` 与 60 刻/秒下，客户端流每刻大约可承载 45 个移动对象状态（每个约 22 字节）；对象更多时会按优先级轮转共享带宽。
- 每个客户端一次只跟随一个关卡空间。
- `add_space()` 会在服务端于树外实例化一份临时关卡场景副本以采集基线值（不会调用 `_ready()`）。
- 运行时生成种类内部的嵌套网络节点不会被追踪为独立网络对象；预置关卡对象内部的嵌套网络节点会被追踪，并随父节点一起迁移和销毁。
- 场景树暂停期间不会运行应用阶段：请求会等待至首个解除暂停的物理刻，按会话刻计数的操作超时也会随之暂停。

---

*本页对应 Iso & Orbit 2.0.1。*
