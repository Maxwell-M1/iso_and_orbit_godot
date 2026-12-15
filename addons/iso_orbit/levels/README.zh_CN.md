<!-- translation of addons/iso_orbit/levels/README.md @ d415bdfa2e10 -->
# 关卡

[← 文档目录（演示仓库）](../../../docs/zh_CN/index.md)

[English](README.md) · [Español](README.es.md) · [日本語](README.ja.md) · [Português (Brasil)](README.pt_BR.md) · [Русский](README.ru.md) · [Türkçe](README.tr.md) · **简体中文**

> 本文是[英文原文](README.md)的翻译。两者不一致时，以英文版为准。

在加载画面背后完成持久化的关卡切换，同时让玩家角色、相机和界面始终保持存活：包含异步加载下一关卡、交换场景并通过信号报告各阶段的关卡宿主；支持可选确认的传送门；具备碰撞感知的出生点；面向多世界服务端的关卡集合托管；以及带有上一帧模糊截屏、关卡标题、单调进度条和小贴士的加载画面。

这是 Iso & Orbit 的一部分。已在 Godot 4.7.2 和 4.8 上通过测试。采用 MIT 许可证（见 `LICENSE`）。

## 内容

| 文件 | 类 | 职责 |
|---|---|---|
| `level_host.gd` | `LevelHost`（`Node3D`） | 持有当前活动关卡；`change_level(path, spawn_name, title, held)` 异步加载、交换场景并发出生命周期信号；挂起切换会在 `level_built` 暂停直到调用 `release_change()`，`cancel_change()` 可在任意阶段中止；将传送门重叠事件（含动态新增传送门）转发为 `portal_entered` 和 `portal_exited` |
| `level_set.gd` | `LevelSet`（`Node`） | 同时托管多个关卡，每个关卡位于隔离的物理/导航世界（`SubViewport`）中，适用于玩家分散在不同关卡的服务端：后台加载、卸载、生命周期信号、预定位迁移（`move_into()`）以及节点到关卡的反查 |
| `level_portal.gd` | `LevelPortal`（`Area3D`） | 关卡出口触发器：检测旅行者，通过 `travel()` 或在 `auto_travel` 为 `true` 时立即传送，在可选标牌上显示 `title`，并暴露 `has_body()` 和 `is_traveller()` |
| `spawn_point.gd` | `SpawnPoint`（`Marker3D`） | 沿标记 −Z 轴朝向的具名抵达点；`find_free_place()` 和 `find_free_place_around()` 按 `spacing` 间距将多名角色摆放在无重叠刚体与无重叠监控区域（`keep_out_of_areas`）的空位上 |
| `loading_screen.gd`、`loading_screen.tscn`、`loading_background.gdshader`、`loading_screen_theme.tres` | `LoadingScreen`（`CanvasLayer`） | 过渡遮罩：上一帧的模糊、压暗与缓慢放大截图、关卡标题、永不回退的进度条和小贴士；显示期间拦截玩法输入，仅放行经 `let_input_through()` 注册的控件 |

独立可用——不依赖任何其他插件。`LevelHost` 不依赖角色、相机或界面，由你的主场景通过其信号将它们串联起来。

## 配置步骤

1. 将此文件夹复制到 `res://addons/iso_orbit/levels/`。
2. 在持久驻留的主场景中添加一个挂载 `level_host.gd` 的 `Node3D`，并将起始关卡实例化为其子节点。如果在 **Inspector**（检查器）中指定了 `initial_level` 则使用它，否则取首个 `Node3D` 子节点。如果宿主下还有其他 `Node3D` 子节点（如标记或灯光），请显式指定 `initial_level` 以消除警告。务必将角色、相机和界面放在 `LevelHost` 之外的同级位置，切勿放在关卡场景内部。
3. 在主场景中实例化 `loading_screen.tscn`，并在 **Inspector**（检查器）中将其赋给 `LevelHost.loading_screen`（留空则无加载画面直接切换）。
4. 在每个关卡场景的地面上添加一个挂载 `spawn_point.gd` 的 `Marker3D`，将 `spawn_name` 设为 `default`，并按需添加更多具名出生点供传送门抵达使用。
5. 为每个传送门添加一个挂载 `level_portal.gd` 的 `Area3D` 与 `CollisionShape3D`。确保其 `collision_mask` 包含角色的碰撞层，并在 **Inspector**（检查器）中设置 `target_level`（场景文件路径）、`target_spawn` 和 `title`。将角色刚体加入 `player` 分组（或修改 `traveller_group` 保持一致）。
6. 在主场景脚本中连接 `LevelHost` 信号：
   - `level_change_started`：隐藏不应出现在加载截图中的元素（如操作提示或调试标记）并禁用玩法输入；
   - `level_loaded(level, spawn)`：将角色移至 `spawn`（使用 `GroundCharacter.teleport()` 避免插值拖影）并调整相机朝向；
   - `level_change_finished`：恢复玩法输入；
   - `level_change_failed(path, error)`：恢复玩法输入和被隐藏的 UI，当前关卡保持活动。失败时仅触发此信号——绝不触发 `level_change_finished`；
   - `level_change_cancelled(path)`（如果你调用了 `cancel_change()`）：按与失败相同的方式处理；
   - `portal_entered(portal)` 与 `portal_exited(portal)`：显示与隐藏传送操作提示，确认后调用 `portal.travel()`。

`LevelHost` 不会为初始关卡发出信号；请在主场景的 `_ready()` 中使用 `get_current_level()` 和 `find_spawn_point()` 完成初始化。

### 切换、取消与暂停行为

传送门默认等待确认：由游戏显示操作提示并在确认后调用 `portal.travel()`。将 `auto_travel` 设为 `true` 时，合法旅行者一进入即刻触发（适合门洞或地图边界）。切换会在请求之后延迟启动，确保传送门可以安全地从物理重叠回调中触发。

在标准切换过程中，`LevelHost` 会在加载与场景交换期间暂停场景树，在暂停状态下等待导航地图纳入新关卡，随后解除暂停并在加载画面背后渲染若干帧，让着色器在视线之外完成编译后再淡出加载画面。关键参数：`min_loading_time`（加载画面最短显示 0.6 秒）、`warmup_frames`（画面背后预热 3 帧）以及 `navigation_timeout`（等待导航地图就绪的最长 2 秒）。可用 `is_changing()` 查询是否正在切换。

如果已有切换正在进行或宿主正在离开场景树，`change_level()` 返回 `ERR_BUSY`；场景路径无效则返回 `ERR_FILE_NOT_FOUND` 或 `ERR_INVALID_PARAMETER`。异步加载失败时会保留当前关卡、发出 `level_change_failed`，并允许后续请求重新干净加载。`LevelHost` 只释放由自己持有的暂停——带有暂停功能的模态窗口请等到 `level_change_finished` 之后再打开。加载画面动画与所有等待均采用真实时间，不受 `Engine.time_scale` 影响。

在 `LevelHost` 位于场景树之外时接受的切换请求会等待宿主进入（或重新进入）场景树并在初始化后启动。再次离树会取消排队中的恢复，销毁等待中的宿主会回收其挂起的加载。一次请求结束后，保留下来的宿主立即可接受下一次切换。

`LevelHost` 在 `SceneTree.process_frame` 上推进状态机，不使用协程。另有两条信号框住场景交换本身：`level_built(level)` 在新关卡实例化完毕（入树前）触发，`level_leaving(level)` 在旧关卡即将离树前触发。向 `change_level(path, spawn_name, title, true)` 传入 `held = true` 可让切换在 `level_built` 处挂起，直至调用 `release_change()`（用于网络联机中等待服务端同步关卡）。调用 `cancel_change()` 可在任意阶段中止并发出 `level_change_cancelled(path)`：在 `level_leaving` 之前取消则保留旧关卡并释放新建关卡；在 `level_leaving` 之后取消则保留新关卡并立即结束剩余等待；交换中途请求取消会在 `level_loaded` 后立即触发。无论哪种情况，宿主都会结束自己拥有的暂停、关闭加载画面，且信号处理函数中可以直接启动新的切换。没有进行中（或挂起中）切换时，`cancel_change()` 与 `release_change()` 返回 `ERR_DOES_NOT_EXIST`。

### 多世界服务端、出生点选位与边界情况

在多人游戏中，请将 `pause_game` 设为 `false` 以免阻塞其他玩家的玩法进程，并将 `portals_change_level` 设为 `false`，使传送门发出 `portal_travel_requested(portal)` 而不是在本地直接切关（从而让客户端向服务端发起请求）。

在服务端上，`LevelSet` 将每个关卡托管在各自独立的隔离世界中：`initial_level` 立即进入世界，`add_level(path)` 异步加载额外关卡（在关卡进入世界前发出 `level_made` 供服务端注册，随后发出 `level_added`），`remove_level()` 在发出 `level_leaving` 后移除关卡及其内容，`move_into(node, level, at)` 在入树前把刚体按变换 `at` 迁入目标世界。无论路径写法如何，关卡都按规范化后的场景文件匹配（`LevelSet.file_of()` 会规范化 `uid://` 与 `..` 路径）。

`SpawnPoint.find_free_place(body)` 会为抵达角色查找最近的无遮挡空位。待抵达角色启用的碰撞形状会在同一世界的所有出生点之间保留占位直到下一个物理刻（physics tick），防止同时抵达的多个角色与较大刚体重叠。对于抵达时需要旋转的刚体，`find_free_place_with_basis(body, body_basis, ignored = [])` 可以在不修改刚体本身的前提下按其目标全局基矩阵（含缩放）测试并占位；标准查询则使用刚体当前的基矩阵（已入树时包含旋转父节点的世界朝向，未入树时为局部基矩阵）。当 `keep_out_of_areas` 为 `true`（默认）时，会避开所有掩码匹配刚体层的监控中区域——如传送门、交互区或地点发现区。`SpawnPoint.find_free_place_around(near, origin, body, body_basis)` 使用同一套占位机制在 `near` 所在世界的任意变换周围搜索，找不到空位时返回 `NAN`，由调用方决定如何处理拥挤情况。

`LevelPortal.has_body(body)` 针对当前变换执行实时形状重叠检测，即使在角色刚移动的同一帧也能立即生效，且刚体切入另一关卡后立即返回 `false`。传送门订阅关系跟随当前活动关卡：改挂父节点的传送门只会向新宿主报告，而有人站在其中的传送门离开关卡时会自动撤回其传送操作提示。

在后台加载进行期间销毁 `LevelHost` 或 `LevelSet`（包括退出游戏时）会等待加载完成，避免后台线程在关闭时报错。宿主离开场景树时会取消活动切换、释放其暂停、断开未完成的导航等待，并释放其加载画面与输入拦截。取消操作严格指向实际打开的那个画面实例，不会干扰更新的画面操作，调用自定义画面的公开 `close()` 而不等待过期的 `open()`，并避免重复派发关闭。如果可选的加载画面在切换中途被销毁，存活的宿主会在无画面的情况下继续完成切换。

### 自定义加载画面

`LoadingScreen.open(title)` 与 `close()` 异步启动并立即返回。`LevelHost` 通过 `is_covering()`（信号 `covered`）和 `is_open()`（信号 `gone`）追踪进度；覆写 `open()` 或 `close()` 的自定义子类必须遵守该契约。加载画面会在 `open()` 两帧后截取视口画面。如果在已可见或淡出期间再次打开，会复用现有截图并从当前透明度平滑重新淡入。

对于加载期间仍必须响应交互的覆盖层（例如断线面板），调用 `let_input_through(control)` 即可让落在 `control` 上的鼠标事件以及焦点位于 `control` 内时的非鼠标事件送达界面（注意这些事件也会经过树中更靠前节点的 `_input()`；界面未消费的事件仍会被加载画面的快捷键和未处理输入处理器拦截）。调用 `stop_letting_through(control)` 停止放行。

视觉样式定义在 `loading_screen_theme.tres`（`LoadingTitle`、`LoadingBar` 和 `LoadingTip` 主题类型变体）。你可以为画面根节点换用其他主题，或复制 `loading_screen.tscn` 搭建自定义布局——脚本仅要求存在 `Root` 节点以及唯一命名的 `Background`、`Title`、`Bar` 和 `Tip` 节点。向 `tips` 添加字符串即可显示加载小贴士；每条贴士都会经过翻译，并可按需传入 `tip_format` 格式化（例如 `ui_screens` 的 `InputNames.format` 会把 `{sprint}` 替换为当前绑定的按键）。

## 示例、检查与适用范围

在主场景中接好 `LevelHost` 后，可用如下代码发起本地切换：

```gdscript
var error := host.change_level("res://levels/island.tscn", &"dock", "Island")
if error != OK:
	print("Level change did not start: ", error_string(error))
```

请连接 `level_change_failed` 来处理 `change_level()` 返回 `OK` 之后才发生的异步错误。

在演示仓库中，按照 `docs/zh_CN/testing.md` 中的命令运行 `tests/run_checks.gd -- level_checks`。该测试套件验证加载与失败路径、传送门、出生点选位、隔离世界、取消与重新入树、加载画面所有权以及主场景摆放行为。

每个关卡根节点都必须是 `Node3D`。`LevelHost` 一次仅管理一个活动关卡；`LevelSet` 提供隔离世界，但不负责同步对象或生成玩家。`find_free_place()` 在标记周围的有限网格内搜索，无空位时会记录警告，因此请在出生点周围为预期玩家数量留出足够开阔地面。`LoadingScreen` 截取的是它所在的视口——请放在玩家的可见视口内，绝不要放进纯服务端世界。

> **Godot 4.7 说明：** 在后台加载关卡时，如果某个着色器包含文件（或其他资源）首次在加载线程中被加载，退出时会泄漏一个对象（`godotengine/godot#120661`）。请在自动加载脚本启动时预加载共享着色器包含文件。演示项目已对其世界着色器包含文件执行预加载，并通过 `tests/run_checks.gd -- level_load_leak` 在独立进程中逐关验证退出无泄漏。

## 相关文档

在演示仓库中：`docs/zh_CN/systems/levels.md` 与 `docs/zh_CN/integration.md`。

---

*本页对应 Iso & Orbit 2.0.0。*
