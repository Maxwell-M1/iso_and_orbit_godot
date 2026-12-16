<!-- translation of addons/iso_orbit/ui_screens/README.md @ 540495774f3c -->
# UI 窗口

[← 文档目录（演示仓库）](../../../docs/zh_CN/index.md)

[English](README.md) · [Español](README.es.md) · [日本語](README.ja.md) · [Português (Brasil)](README.pt_BR.md) · [Русский](README.ru.md) · [Türkçe](README.tr.md) · **简体中文**

> 本文是[英文原文](README.md)的翻译。两者不一致时，以英文版为准。

叠放在玩法之上的栈式模态窗口系统：支持逐层叠加打开窗口、按 Esc 关闭顶层窗口、在任意窗口打开期间自动暂停游戏并显示鼠标光标、将键盘焦点移入活动窗口并在关闭后恢复焦点。同时包含暂停期间仍正常工作的 FPS 计数器，以及面向屏幕文案的本地化按键/鼠标按钮名称格式化工具。

这是 Iso & Orbit 的一部分。已在 Godot 4.7.2 和 4.8 上通过测试。采用 MIT 许可证（见 `LICENSE`）。

## 内容

| 文件 | 类 | 职责 |
|---|---|---|
| `ui_root.gd` | `UiRoot`（`CanvasLayer`） | 窗口栈（`open()`、`close_top()`、`toggle()`）、暂停所有权、光标可见性与焦点调度 |
| `ui_screen.gd` | `UiScreen`（`Control`） | 模态窗口基类：提供 `initial_focus` 与 `close_requested` 信号 |
| `fps_counter.gd`、`fps_counter.tscn` | `FpsCounter`（`Label`） | 在暂停状态下仍能正常刷新的帧率读数 |
| `input_names.gd` | `InputNames`（`RefCounted`，静态工具类） | 根据当前键盘布局与语言环境解析动作绑定的按键或鼠标按钮（`of_action()`、`of_event()`）；`format()` 将文本中的 `{sprint}` 等动作占位符替换为实际键名 |
| `action_texts.gd` | `ActionTexts`（`Node`） | 展开父节点下控件中的 `{action}` 占位符，并在语言切换和 `refresh()` 时自动更新 |

独立可用——不依赖任何其他插件。

## 配置步骤

1. 将此文件夹复制到 `res://addons/iso_orbit/ui_screens/`。
2. 在主场景中添加一个挂载 `ui_root.gd` 的 `CanvasLayer`。场景树暂停期间它仍会持续运行。
3. 将每个模态窗口做成根节点继承 `UiScreen` 的场景。窗口绝不直接释放自身——应调用 `request_close()`，交由 `UiRoot` 关闭它。
4. 通过 `UiRoot.open(scene)` 打开窗口。若要绑定切换快捷键（如 F10），在 **Inspector**（检查器）中指定 `settings_screen`，并在 **Project → Project Settings → Input Map**（项目 → 项目设置 → 输入映射）中定义 `toggle_settings` 动作（或将 `settings_action` 设为已有动作）。若该动作缺失，`UiRoot` 会在启动时记录一次警告且切换快捷键不起作用。关闭顶层窗口使用 Godot 内置的 `ui_cancel` 动作（Esc）。
5. 可选：在 HUD 下实例化 `fps_counter.tscn`。
6. 可选：在界面标签与提示气泡中使用 `{action}` 占位符编写操作提示（例如 `{jump} — jump`），并在容纳这些控件的容器下添加一个 `ActionTexts` 节点。玩家改键后调用 `get_tree().call_group(ActionTexts.GROUP, &"refresh")` 即可刷新。自行拼接格式化文案的自定义控件可以实现 `refresh()` 并加入 `ActionTexts.GROUP`；由脚本写入文本的控件应放入 `ActionTexts.IGNORE_GROUP`。若要本地化按键名称，请在消息上下文 `InputNames.CONTEXT`（`msgctxt "input"`）中为 `InputNames.get_mouse_names()`、`InputNames.get_gamepad_names()`、`"Space"` 等引擎按键名、`InputNames.UNBOUND`、`InputNames.LEFT_KEY`、`InputNames.RIGHT_KEY` 和 `InputNames.KEYPAD_KEY` 提供翻译条目（后三项保留 `%s` 表示键名）。

### 暂停所有权与生命周期

`UiRoot` 只暂停未暂停的游戏，也只释放由自己创建的暂停。如果打开窗口时游戏本已处于暂停状态（例如关卡切换期间），原暂停持有者继续掌管暂停；一旦原持有者解除暂停，玩法会在窗口背后恢复运行。

当 `UiRoot` 离开场景树时，它会释放自己拥有的暂停并取消待处理的焦点任务；重新入树时会为保留下来的打开窗口恢复暂停和焦点。外部持有的暂停不受影响，同一帧内离开并重新入树也会安全替换排队中的焦点恢复任务。

在多人联机游戏中，请将 `pause_game` 设为 `false`，让世界在打开的窗口背后继续运行，并通过监听 `screen_opened` 和 `screen_closed` 自行禁用本地玩法操作。

视觉样式沿用项目主题；`FpsCounter` 使用 `FpsCounter` 主题类型变体。

## 示例、检查与适用范围

对于任意根节点继承 `UiScreen` 的 `PackedScene`，调用 `ui_root.open(menu_scene)` 即可将其压入栈顶，调用 `ui_root.close_top()` 即可关闭。将窗口的关闭按钮连接到 `request_close()`，并在 **Inspector**（检查器）中把 `initial_focus` 指向应最先获得焦点的控件。自动聚焦在布局完成后的下一帧执行；如果 `screen_opened` 处理函数已先将焦点移至窗口内的某个控件，`UiRoot` 会尊重该焦点。

`screen_opened` 或 `_ready()` 钩子可以立即调用 `request_close()`：被取消的 `open()` 会返回 `null`，且不会发出无效的 `screen_opened` 信号。刷新或切换语言时，`ActionTexts` 会更新可编辑控件上的操作提示气泡而不覆盖用户输入的内容，同时保留静态标题和占位文本的翻译。

在演示仓库中，按照 `docs/zh_CN/testing.md` 中的命令运行 `tests/run_checks.gd -- settings_window localization input`。这些测试套件覆盖窗口堆叠、暂停所有权、键盘焦点、本地化动作名称以及 UI 输入拦截。

本插件仅管理窗口生命周期与输入名称格式化，不负责持久化设置或将设置绑定到游戏系统。当 `pause_game` 为 `false` 时，由你的游戏负责在模态窗口打开期间屏蔽玩法输入。

## 相关文档

在演示仓库中：`docs/zh_CN/systems/ui.md`，以及介绍窗口与关卡切换协作的 `docs/zh_CN/systems/levels.md`。

---

*本页对应 Iso & Orbit 2.0.1。*
