<!-- translation of docs/en/systems/levels.md @ 5d4d04d0212f -->
# 关卡

[← 文档目录](../index.md)

> 本文是[英文原文](../../en/systems/levels.md)的翻译。两者不一致时，以英文版为准。

本页介绍关卡的管理与切换：`LevelHost` 和 `LoadingScreen`、`LevelPortal` 和 `SpawnPoint`、面向多关卡服务端的 `LevelSet`、`PlayableHero`，以及演示项目的三个关卡。可复用插件包位于 `addons/iso_orbit/levels/`；`PlayableHero`、`ActionPrompt` 和游戏外壳（`gdscript/main.tscn`）是由这些插件组装而成的演示项目文件。

## 外壳场景

`gdscript/main.tscn` 是在关卡切换过程中始终驻留的持久场景。当前活动关卡位于 `LevelHost` 之下，而英雄与 UI 作为 `LevelHost` 的同级节点保留在外，使关卡可以在它们周围切换。

| 节点 | 类 | 职责 |
|---|---|---|
| `Levels` | `LevelHost` | 持有当前活动关卡并执行切换（`initial_level` 指定起始关卡） |
| `Levels/World` | — | 起始关卡（`shared/world/levels/world/world.tscn`），在编辑器中预先实例化 |
| `Hero` | `PlayableHero` | 玩家角色，整合输入、相机、点击标记与路径预览 |
| `Hud/ActionPrompt` | `ActionPrompt` | 传送阵与可交互物体共用的操作提示 |
| `Hud/Subtitles` | `SubtitleDisplay` | 定时显示的角色语音字幕 |
| `LoadingScreen` | `LoadingScreen` | 关卡加载期间显示的全屏过渡遮罩 |

`gdscript/main.gd` 将它们串联起来：

| 信号 | 外壳响应 |
|---|---|
| `LevelHost.portal_entered(portal)` | 显示 `portal` 的操作提示（除非 `auto_travel` 为 `true`）。同时重叠多个候选项时，先按最高 `priority`、再按最近水平距离选择 |
| `LevelHost.portal_exited(portal)` | 隐藏该提示；若英雄仍站在另一传送门或 `Interactable` 内，恢复其操作提示 |
| `ActionPrompt.confirmed(source)` | 验证英雄仍可与 `source` 交互，随后调用 `portal.travel()` 或激活 `Interactable` |
| `LevelHost.level_change_started` | 隐藏操作提示、字幕和 HUD；禁用英雄操作 |
| `LevelHost.level_loaded(level, spawn)` | 恢复之前已发现的 `PointOfInterest` 状态，将关卡角色语音连接到 `SubtitleDisplay`，把英雄摆放到 `spawn` 并将相机对准其背后，然后在加载画面背后恢复 HUD 可见性 |
| `LevelHost.level_change_finished` | 重新启用英雄操作 |
| `LevelHost.level_change_failed` | 恢复 HUD、重新启用英雄操作，并在未切换的原关卡上恢复仍有效的传送门操作提示 |

启动时，外壳会把英雄放到起始关卡的 `default` 出生点，同时保留相机初始的 `OrbitCameraRig.start_yaw`；经由传送门到达新关卡时，则会将相机对齐到出生点 −Z 朝向的后方。已发现地点在本次会话中按关卡路径和节点路径记录：重新加载同一关卡时会调用 `PointOfInterest.mark_discovered()`，避免重复弹出发现横幅（存档系统也可以直接保存这份列表）。

`Hero` 实例在关卡切换之间保持存活，保留体力、已选外观和悬浮状态。传送会清空活动移动并重置相机追踪；保存的偏好设置保留在 `Settings` 自动加载中。

传送门与启用近距离追踪的 `Interactable` 节点（`addons/iso_orbit/interactables/`）在外壳中共用同一个活动操作提示。当多个候选项重叠时，外壳先按最高 `priority`、再按最近水平距离选择（带有滞回和轻微的朝向打破平局机制），并随英雄移动实时更新，还可选择高亮所选物体。按一次 E 或左键点击提示仅确认当前活动候选项。关卡开始切换时会隐藏提示，切换成功会清空列表，切换失败则恢复当前关卡上仍有效的提示。

## 关卡切换

当玩家站在传送阵上并按 E 或左键点击操作提示时：

1. `portal.travel()` 请求切换。`LevelHost` 校验目标场景路径，发起后台线程加载并立即返回。切换会延迟启动（离开不能移出节点的物理回调之后），并发出 `level_change_started`。
2. 除非游戏本已暂停或 `pause_game` 为 `false`，宿主会暂停场景树（同时释放相机的光标捕获并恢复隐藏的光标）。
3. `LoadingScreen` 截取下一渲染帧（此时 HUD 已隐藏），对其进行模糊与压暗，在 0.35 秒内淡入并轻柔放大 6%，显示目的地标题与操作小贴士，并开始推进进度条。
4. `ResourceLoader.load_threaded_request()` 在后台加载关卡（进度 0–85%），随后实例化（90%）并发出 `level_built(level)`。挂起的切换（`held = true`）会在此暂停，直到调用 `release_change()`。
5. 触发 `level_leaving(old_level)`，旧关卡断开其传送门并移出场景树等待释放，新关卡入树并连接传送门，接着触发 `level_loaded(new_level, spawn)` 让外壳安放英雄。如果在加载期间有其他代码取消了暂停，宿主会在交换场景时重新暂停。
6. 仍在暂停状态下，宿主按真实时间最多等待 `navigation_timeout`，直到新关卡中所有 `NavigationRegion3D` 都注册进 `NavigationServer3D`（95%）。因为导航服务器在暂停状态下也会同步，进入首个活动帧时路径就已经就绪。
7. 宿主解除由自己创建的暂停，在加载画面背后渲染 `warmup_frames` 帧，让着色器完成编译并让英雄稳稳落到地面。
8. 自启动起经过至少 `min_loading_time` 后，进度条抵达 100%，加载画面淡出，触发 `level_change_finished(level)`。

`LevelHost` 在 `SceneTree.process_frame` 上推进这套状态机而不使用协程，因此暂停场景树绝不会卡住它自身的切换步骤。

`LevelHost` 属性：

| 属性 | 默认值 | 说明 |
|---|---|---|
| `initial_level` | —（演示项目中为 `World`） | 启动时激活的子关卡（留空时取首个 `Node3D` 子节点；留空且存在多个 3D 子节点时会在 **Scene**（场景）面板显示配置警告） |
| `loading_screen` | —（演示项目中为 `LoadingScreen`） | 可选的 `LoadingScreen` 遮罩；留空时场景切换直接可见 |
| `min_loading_time` | 0.6 秒 | 加载画面保持可见的最短真实时长（避免加载过快导致刺眼闪烁） |
| `warmup_frames` | `3` | 取消暂停后在加载画面背后预热的帧数，用于编译着色器与稳定物理 |
| `navigation_timeout` | 2 秒 | 等待新关卡所有导航区域同步的最长真实时间（`0` 跳过等待） |
| `pause_game` | `true` | 切换期间暂停场景树；对于必须持续推进的多人客户端请设为 `false` |
| `portals_change_level` | `true` | 传送门发出 `travel_requested` 时自动调用 `change_level()`；设为 `false` 可在游戏代码中自行处理 `portal_travel_requested` |

`LevelHost` 信号与方法：

| 成员 | 说明 |
|---|---|
| `level_change_started(path)` | 切换开始；旧关卡此时仍处于活动状态 |
| `level_built(level)` | 新关卡已在树外实例化；挂起切换在此等待 `release_change()` |
| `level_leaving(level)` | 旧关卡即将离开场景树并在帧末释放 |
| `level_loaded(level, spawn)` | 新关卡已入树；趁加载画面仍遮挡画面时把角色移到 `spawn` |
| `level_change_finished(level)` | 切换完成且加载画面已淡出 |
| `level_change_failed(path, error)` | 切换失败（加载出错返回 `ERR_CANT_OPEN`，根节点非 `Node3D` 返回 `ERR_INVALID_DATA`）；当前关卡保持活动。替代 `level_change_finished` 发出 |
| `level_change_cancelled(path)` | 通过 `cancel_change()` 取消了切换；在 `level_leaving` 之前取消则保留旧关卡，之后则保留新关卡。替代 `level_change_finished` 发出 |
| `portal_entered(portal)`、`portal_exited(portal)` | 有旅行者进入或离开当前活动关卡的某个传送门 |
| `portal_travel_requested(portal)` | 某个传送门发起了传送请求（`portals_change_level` 为 `true` 时自动处理） |
| `change_level(path, spawn_name = &"default", title = "", held = false)` | 校验 `path` 并启动切换（`held = true` 会在 `level_built` 暂停至调用 `release_change()`） |
| `release_change()` | 放行挂起中的切换：从 `level_built` 处在下一帧继续；若切换尚未到达该处，则不在那里停留（无挂起切换时返回 `ERR_DOES_NOT_EXIST`） |
| `cancel_change()` | 在任意阶段中止进行中的切换（无进行中切换时返回 `ERR_DOES_NOT_EXIST`） |
| `get_current_level()` | 当前活动关卡节点；初始化前为 `null` |
| `is_changing()` | 自接受 `change_level()` 起至完成、失败或取消期间为 `true` |
| `find_spawn_point(spawn_name = &"default", level = null)` | 查找指定名称的出生点（见[出生点](#出生点)） |

初始关卡（`initial_level`）不会触发 `level_loaded`；请像 `gdscript/main.gd` 一样在 `_ready()` 中通过 `get_current_level()` 和 `find_spawn_point()` 完成初始化。

在 `is_changing()` 为 `true` 时发起新请求会返回 `ERR_BUSY`。`change_level()` 会立即校验路径，缺失文件返回 `ERR_FILE_NOT_FOUND`，非场景路径返回 `ERR_INVALID_PARAMETER`。异步加载失败时会记录错误、释放宿主创建的暂停、不等待 `min_loading_time` 立即淡出画面、回收失败的加载器条目以便重试时重新加载，并发出 `level_change_failed`。

挂起的切换（`held = true`）会在 `level_built` 处停住，此时旧关卡仍在加载画面背后运行，直到调用 `release_change()`——网络客户端借此等到服务端发来该关卡。调用 `cancel_change()` 可在任意阶段中止：在 `level_leaving` 之前，已构建的新关卡会被释放且旧关卡保留；在 `level_leaving` 之后，新关卡保留并立即结束剩余等待（若在交换中途请求取消，会在 `level_loaded` 之后立刻触发取消）。宿主会释放自己拥有的暂停，开始淡出画面，并发出 `level_change_cancelled`（在该信号处理函数中直接发起新的 `change_level()` 会让画面从当前淡出进度重新淡入，并保留其图像）。

`LevelHost` 只释放由它自己创建的暂停。请避免在 `level_change_finished` 之前打开拥有暂停控制权的菜单（`UiRoot`）（演示项目中 `LoadingScreen` 打开期间会拦截 F10）。在切换中途将 `LevelHost` 移出场景树会取消该次切换、断开未完成的导航等待、释放它的暂停，并关闭由它打开的加载画面（即使加载画面作为同级节点继续存活，也不会干扰更新的画面持有者）。自定义加载画面在其覆写的 `open()` 仍在等待时也会收到公开的 `close()` 调用，且绝不会收到两次。重新添加保留下来的宿主即可接受新请求，在入树前排队的请求会在入树后启动（再次离开场景树会取消它们）。被取消的后台加载在被回收之前仍归宿主所有，再次请求同一文件时会复用它。销毁 `LevelHost`（包括退出游戏时）会等待正在进行的后台线程加载完成，确保 Godot 退出时不会泄漏挂起的加载器资源。

如果可选的 `LoadingScreen` 在切换中途离树或被销毁，`LevelHost` 仍会在没有画面的情况下继续完成切换。`LoadingScreen` 的动画计时和 `min_loading_time` 按真实墙钟时间运行，不受 `Engine.time_scale` 影响。请注意 `warmup_frames` 能掩盖常见的首帧着色器编译，但无法覆盖所有延迟资源加载卡顿——请使用你的实际关卡内容与渲染器做性能分析。

## 传送门

`LevelPortal` 是一个 `Area3D`（传送阵、门洞或地图边界）。为它添加 `CollisionShape3D`，并将 `collision_mask` 设为能检测到旅行者所在层（层 2，`characters`）；传送门本身无需占据碰撞层。`LevelHost` 会追踪活动关卡中的所有传送门，包括运行时动态添加的传送门。将传送门移入另一关卡会自动迁移其订阅关系，移除已有角色站在其中的传送门会发出 `portal_exited`，从而清除对应的操作提示。如果某个信号处理函数在 `travel_requested` 期间把传送门移走了，原宿主会跳过自动切换关卡。

| 属性 | 默认值 | 说明 |
|---|---|---|
| `target_level` | — | 目标关卡的场景路径（`res://` 或 `uid://`）；以路径而非 `PackedScene` 存储，以便关卡间可以循环互连 |
| `target_spawn` | `default` | 目标关卡中的 `SpawnPoint.spawn_name` |
| `title` | — | 显示在操作提示、加载画面和可选标牌上的目的地名称（在显示处自动翻译） |
| `title_label` | — | 传送门上方可选的 `Label3D`；游戏内自动填充，编辑器中即时预览且不污染保存的场景文本 |
| `traveller_group` | `player` | 允许使用该传送门的分组（本地和网络服务端均通过 `is_traveller(body)` 检查，因此玩家的角色必须属于该分组） |
| `auto_travel` | `false` | 进入时立即触发传送，不显示操作提示 |

常见用法：

- **确认式传送阵（演示项目默认）：** `auto_travel = false`。发出 `traveller_entered`/`traveller_exited`（转发为 `LevelHost.portal_entered`/`portal_exited`）；外壳显示“E 传送至<地点>”（按住 Shift 时同样可用）；确认后先让英雄化作光芒消散（`DemoHeroDissolve`，约一秒，期间操作被禁用），然后调用 `portal.travel()`。若传送没有把英雄带到另一个关卡，英雄会完好如初地重新出现：宿主拒绝切换关卡，或在联网时服务器发送 `DemoTravelPolicy.STAYS_ON_LEVEL`（传送被拒绝或被取消，或目的地位于同一关卡）。如果在 `travel_answer_wait`（20 秒；服务器的答复可能随连接一起丢失）内没有开始任何关卡切换，英雄会自行恢复原样；失败或被取消的切换会交还界面、操作与操作提示。
- **即时门洞 / 地图边界：** `auto_travel = true`。进入瞬间立即调用 `travel()`，不弹出操作提示。
- **无加载画面：** 将 `LevelHost.loading_screen` 留空，后台加载完成后直接切换场景。
- **脚本触发切换：** 在过场动画或菜单中直接调用 `LevelHost.change_level(path, spawn_name, title)`。

`travel()` 和 `auto_travel` 都会发出 `travel_requested(portal)`。`has_traveller()` 报告传送门内是否有任意旅行者；`has_body(body)` 则直接针对 `body` 当前物理位置执行即时形状重叠检测——绕过 `Area3D.get_overlapping_bodies()` 的一物理刻延迟，使网络服务端能在请求到达的同一刻立刻验证（跨不同 `LevelSet` 3D 世界、碰撞掩码不匹配或禁用监控时均返回 `false`）。`is_traveller(body)` 检查节点是否属于 `traveller_group`。每个 `LevelPortal` 都会加入 `level_portals` 分组。

请将目标 `SpawnPoint` 摆放在传送阵旁边而非其 `Area3D` 触发形状内部，以免抵达的角色立即再次触发返程提示或陷入 `auto_travel` 死循环。

## 出生点

`SpawnPoint` 是一个带 `spawn_name`（默认为 `default`）的 `Marker3D`。角色在其原点处生成，面向其 −Z 前方轴（与 3D 变换手柄的蓝色 +Z 箭头相反）；`get_facing()` 返回该水平单位向量。请将每个 `SpawnPoint` 贴平地面摆放，使角色双脚稳稳落地。每个 `SpawnPoint` 都会加入 `spawn_points` 分组。

`LevelHost.find_spawn_point(name, level)` 在 `level`（省略则为当前关卡）中查找匹配的 `SpawnPoint`，找不到时回退到 `default` 或 `null`（关卡切换时找不到会记录警告并回退到根节点）。每个关卡都应定义一个 `default` 出生点；注意查找匹配的是 `spawn_name` 而非节点名（演示项目中 `Start` 和 `Arrival` 均具有 `spawn_name = &"default"`）。若有多个点共用同一 `spawn_name`，场景树顺序最靠前的生效。没有 `LevelHost` 时可用 `SpawnPoint.find(level, name)` 执行相同查找。

多名角色在同一个标记处生成（例如多人游戏玩家）时，`find_free_place(body, ignored = [])` 会在间距为 `spacing`（1.5 米）的网格中查找最近的无遮挡空位——先查标记中心，再左右交替，再逐排向后。候选点有效的条件是：`body` 启用的碰撞形状不与任何碰撞世界几何体或角色重叠（排除 `ignored`），下方有非角色的实体地面，且当 `keep_out_of_areas` 为 `true` 时不与任何掩码匹配刚体物理层的监控中 `Area3D` 重叠（避免生成在传送门、近距离区域或地点发现区内）。返回的位置会保留占位直到下一个物理步，防止同时生成的多个角色叠在一起（占位按各自 3D 世界隔离，并完整考虑 `body` 的碰撞形状变换）。该刚体此时不必已在场景树中。搜索使用刚体在世界中的朝向（若不在场景树中，则使用其自身的基矩阵）；如果摆放时还会旋转刚体，请调用 `find_free_place_with_basis(body, body_basis, ignored = [])` 并传入目标全局基矩阵。若找不到空位，`find_free_place()` 会回退到标记原点并记录警告。

若需围绕任意变换搜索空位（例如让新加入的玩家生成在主机玩家身旁），请调用 `SpawnPoint.find_free_place_around(near, origin, body, body_basis)`（可选参数 `ignored = []`、`spacing = 1.5`、`keep_out_of_areas = true`）。它在 `near` 所在的世界中搜索，各排沿 `origin` 的 x 轴横向排布并沿其 z 轴向后延伸，共享同一套按世界隔离的占位机制，找不到空位时返回 `NAN` 向量。

## 同时托管多个关卡

当多人服务端上的玩家分散在不同关卡时，服务端使用 `LevelSet`（`addons/iso_orbit/levels/level_set.gd`），将每个关卡放入各自不渲染的 `SubViewport` 并开启 `own_world_3d = true`，使各关卡的物理、导航地图和光照相互隔离。

| 成员 | 说明 |
|---|---|
| `initial_level` | `LevelSet` 入树时立即加载的场景路径（可选） |
| `add_level(path)` | 异步加载关卡（返回 `OK`、`ERR_ALREADY_EXISTS`、`ERR_BUSY`、`ERR_FILE_NOT_FOUND` 或 `ERR_INVALID_PARAMETER`） |
| `level_made(level)` | 关卡实例化后、进入其隔离世界前发出（含 `initial_level`）；网络服务端在此于 `_ready()` 前注册空间对象 |
| `level_added(level)`、`level_add_failed(path, error)` | 关卡已加入其世界，或加载失败（`ERR_CANT_OPEN` / `ERR_INVALID_DATA`） |
| `remove_level(level)` | 连同其隔离世界一起卸载关卡 |
| `level_leaving(level)` | 在 `remove_level()` 将关卡节点移出树前发出 |
| `get_level(path)`、`get_levels()`、`is_loading(path)` | 按路径查找已加载关卡、按插入顺序列出所有已加载关卡，或查询是否正在加载 |
| `get_level_of(node)` | 返回拥有 `node` 所在世界的关卡，若无则返回 `null` |
| `get_container(level)`、`move_into(node, level, at)` | 返回该世界中用于存放动态实体（如玩家）的同级容器，并在入树前把 `node` 放到全局变换 `at` 处迁入，确保物理不会看到其旧世界坐标 |
| `find_spawn_point(level, name)` | 在 `level` 中查找指定名称的 `SpawnPoint` |

由于 `NavigationMover` 与物理查询始终读取节点当前的 `World3D`，迁移后的角色能在新世界中继续正常运作。调用 `remove_level()` 前请先将玩家移出该关卡。`LevelSet.file_of(path)` 会把 `uid://` 与相对路径规范化为底层场景路径。销毁 `LevelSet` 时会等待所有后台加载结束，防止退出时泄漏加载器。

在多人游戏中，`adapter_levels_to_network` 负责将服务端的 `LevelSet` 和客户端的 `LevelHost` 桥接到 `NetSession`（见 [adapter_levels_to_network README](../../../addons/iso_orbit/adapter_levels_to_network/README.zh_CN.md)）。

## 加载画面

`LoadingScreen` 是位于第 20 层（高于 `UiRoot` 窗口）的 `CanvasLayer`，在游戏暂停期间依然运行。打开期间会拦截游戏输入——包括左键点击和 F10——仅放行显式允许的覆盖控件。

`open(title)` 和 `close()` 均异步启动并立即返回。调用 `open()` 两帧后（待 HUD 隐藏完毕），`LoadingScreen` 抓取视口画面、淡入、将 `is_covering()` 置为 `true` 并发出 `covered`。`close()` 让进度条补齐至满、淡出、将 `is_open()` 置为 `false` 并发出 `gone`。最后一次 `open()` 或 `close()` 调用决定画面从当前状态走向何处：淡出过程中再次打开会复用已截取的画面，在截屏前关闭则会直接退出而不截屏。离开场景树会结束画面的当前操作。

| 属性 | 默认值 | 说明 |
|---|---|---|
| `tips` | 空（`gdscript/main.tscn` 中配了 6 条） | 随机轮播并经 `tip_format` 格式化的已翻译提示文本 |
| `tip_format` | 空（`gdscript/main.gd` 中设为 `InputNames.format`） | 可选的 `Callable`，用于替换 `{action}` 按键占位符（见[文本中的按键名称](ui.md#文本中的按键名称)） |
| `tip_time` | 6 秒 | 每条提示的展示时长（切换间含 0.25 秒淡出 / 0.25 秒淡入） |
| `fade_time` | 0.35 秒 | 画面淡入与淡出时长 |
| `zoom` | `0.06` | 加载期间背景轻柔放大的比例 |
| `zoom_time` | 12 秒 | 背景放大的持续时长 |

截取的画面会缩小 8 倍，再由 `loading_background.gdshader` 进行模糊、压暗与暗角处理；在无头模式或窗口最小化导致无画面可截时，则显示纯深色背景。进度条单调递增，永不回退。

视觉样式由 `loading_screen_theme.tres`（`LoadingTitle`、`LoadingBar`、`LoadingTip` 变体）提供。若要自定义布局，请复制 `loading_screen.tscn`，同时保留 `Root`（`Control`）和唯一命名节点 `%Background`（`TextureRect`）、`%Title`（`Label`）、`%Tip`（`Label`）与 `%Bar`（`ProgressBar`）。子类可覆写 `open()`、`set_progress()` 和 `close()`，但需遵守 `is_covering()` 和 `is_open()` 契约。查询与方法：`is_covering()`（画面遮住游戏且未在关闭）、`is_open()`（画面已显示、正在出现或正在消失）、`get_shown_progress()`（`0`–`1`）、`get_tip()` 以及 `refresh()`（在不重置计时器的情况下重新翻译并格式化当前提示；演示项目将其加入了 `ActionTexts.GROUP`）。

若需让关键覆盖层在加载期间保持可交互（例如断线弹窗），请调用 `let_input_through(control)`：位于该控件上方的鼠标事件，以及焦点位于其内部时的其他事件，都会到达 UI；`stop_letting_through(control)` 结束这一行为。这些事件也会到达场景树中更靠前节点的 `_input()`（演示在关卡切换期间禁用英雄的操作）；UI 未处理的事件，由加载画面在其快捷键和未处理输入处理函数中消耗掉。请像 `main.tscn` 中那样把 `LoadingScreen` 放在场景树中玩法节点的后面，避免这类输入穿透到关卡中。在该控件上按下的鼠标按键，即使在控件外松开也会把松开事件送达该控件，因此控件绝不会停留在按下状态。

## 可操控英雄

`gdscript/player/playable_hero.tscn` 打包了完整的玩家英雄：`Character`（`player.tscn`，分组 `player`）、`PointClickMoveInput`、`CharacterActionInput`、`OrbitCameraRig` + `CameraArm` + `Camera3D`、`ClickMarker` 与 `NavigationPathView`，并在场景和脚本中全部预先连好（`playable_hero.gd` 还会通过 `GroundCharacter.get_ground_surface()` 和 `ClickMarker.show_at(point, normal)` 让 `ClickMarker` 贴合点击处的地面坡度）。由于输入节点位于此处而非 `player.tscn` 内部，AI 可以直接驱动 `player.tscn`。

`PlayableHero`（`playable_hero.gd`）暴露了带类型的节点引用（`character`、`mover`、`input`、`actions`、`camera_rig`、`camera_arm`、`camera`、`click_marker`、`path_view`，以及 `sounds`、`appearance`、`hover`、`silhouette`）和三项高层控制：

| 成员 | 效果 |
|---|---|
| `teleport(place, facing = Vector3.ZERO, turn_camera = true)` | 取消活动鼠标输入（`PointClickMoveInput.cancel()`），立即传送 `character`（`GroundCharacter.teleport()`），在 `turn_camera` 为 `true` 时将相机偏航对齐到 `facing`，让相机瞬间到位并重置跟随历史。将 `facing` 保持为 `Vector3.ZERO` 则保留当前角色与相机朝向 |
| `place_at(marker, turn_camera = true)` | 调用 `teleport()` 传送至 `marker.global_position`，并面向 `marker` 的 −Z 轴 |
| `controls_enabled` | 设为 `false` 时：取消活动鼠标输入、清除冲刺请求并暂停输入节点，但保持相机环绕可用（已启动的点击移动路径会继续执行，除非同时调用 `mover.stop()` 或 `teleport()`）。设为 `true` 时恢复输入处理 |

运行时切勿移动 `PlayableHero` 根节点——移动的是其内部的 `Character`，相机也追踪 `Character`。`PlayableHero` 可脱离 `LevelHost` 独立使用：在你自己的关卡加载器完成后调用 `place_at()` 即可。

## 演示项目的关卡

**翠谷**（`shared/world/levels/world/world.tscn`；见[世界与导航](world-and-navigation.md)）在 `Travel` 节点下包含：位于原点面朝北方的 `Start`（`spawn_name = &"default"`），位于出生点以北 12 米远古石环旁的 `IslandPad` 和 `YardPad`，以及紧邻这些传送阵的 `FromIsland`（`spawn_name = &"from_island"`）和 `FromYard`（`spawn_name = &"from_yard"`）。出生点附近的 `Things/Lever` 控制 `Things/Brazier` 的开关（可从远处左键点击它，或走近后按 E；两个预制件位于 `shared/world/levels/world/brazier/`）。三个关卡都复用 `shared/world/props/teleport_pad/teleport_pad.tscn` 并按实例配置目标参数。

**孤岛**（`shared/world/levels/island/island.tscn`）是一座直径 30 米的小岛，由翠谷的共享道具和着色器加两份岛屿专属材质搭建而成：

- `island_ground.tres`：禁用 `roads` 的山谷草地着色器（因为土路是按翠谷世界坐标绘制的）；
- `lake_water.tres`：600 米宽的地平线水面，色调更浅蓝且波纹更强；
- 岩石海岸线与九块花岗岩/石英原石巨砾；
- 位于物理层 4（`bounds`）的隐形边界环（`Edge`，半径 14.5 米处的 24 个方盒），阻挡角色但允许左键点击和 `CameraArm` 穿过（已按层 1 和层 4 烘焙进孤岛导航网格）；
- 北部的隐士营地（帐篷、篝火、木桶以及 `Places` 下的一个 `PointOfInterest`）；
- 南侧面向北方的 `Arrival`（`spawn_name = &"default"`），以及返回翠谷 `from_island` 出生点的 `HomePad`；
- 独立内嵌的 `NavigationMesh`（见[重新烘焙导航网格](world-and-navigation.md#重新烘焙导航网格)）。

`Things/Boat` 沿 `Routes/BoatRoute`（孤岛边界外的一条闭合曲线）以 2 米/秒航行，纯粹依据循环绕行的米制路程计算位置和起伏。小船没有碰撞；禁用其 `Sailing` 子节点后即可由外部代码（例如网络模式）直接驱动其进度。

**交互演练场**（`shared/world/levels/interact_yard/interact_yard.tscn`）可经由翠谷的 `YardPad` 前往，并通过 `HomePad` 返回 `from_yard`，是一处带有 8 个展台的校准场地，用于演示各种 `Interactable` 配置：相同优先级重叠、优先级覆盖、嵌套范围、自定义点击 `approach_point`、墙壁遮挡、禁用与不可达状态、三方重叠以及单侧 `proximity_area`。

三个关卡共用 `shared/world/lighting/world_environment_vibrant.tres`，并通过 `WorldLighting` 绑定各关卡的 `Sun` 节点，供 **设置 (F10) → 画面** 选项卡调整（见[设置：画面](../settings.md#画面)）。传送阵预制件不含碰撞体，以保持其下方导航网格连续不断裂。

## 添加新关卡

1. 创建一个以 `Node3D` 为根节点的场景，添加光照、包含层 1 可行走地面和障碍物碰撞体的 `NavigationRegion3D`，以及一个贴地摆放且 `spawn_name = &"default"` 的 `SpawnPoint`。将任何隐形外围边界墙放在物理层 4（`bounds`）。
2. 在 **Scene**（场景）面板中选中 `NavigationRegion3D`，分配一个新的唯一 `NavigationMesh`，并按项目配置调整参数（**Geometry → Parsed Geometry Type** = `Static Colliders`，**Geometry → Collision Mask** = 层 1（若使用边界再加层 4），**Cells → Cell Height** = `0.025 m`，**Cells → Cell Size** = `0.25 m`，**Agents → Radius** = `0.5 m`，**Agents → Height** = `1.8 m`，**Agents → Max Climb** = `0.3 m`，**Agents → Max Slope** = `40°`，**Filters → Walkable Low Height Spans** = **启用**）。点击 **3D 视口工具栏**中的 **Bake NavigationMesh**（烘焙 NavigationMesh）并保存（若复制了现有演示关卡的 `NavigationMesh`，请先点击 **Make Unique**（唯一化）并核对高度与过滤项）。见[物理层与导航](world-and-navigation.md#物理层与导航)。
3. 使用 `teleport_pad.tscn`（或自定义 `LevelPortal`）设置 `target_level` 和 `target_spawn` 来连接关卡，并将返程出生点放在各传送门触发区之外。
4. 将每个传送门和 `PointOfInterest` 的标题添加到 `l10n/ui/*.po`：`tests/localization_checks.gd` 会遍历从起始关卡经由传送门可达的所有关卡并检查遗漏翻译（仅通过代码调用 `change_level()` 进入的关卡不会被自动遍历）。

---

*本页对应 Iso & Orbit 2.0.0。*
