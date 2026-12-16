<!-- translation of docs/en/systems/ui.md @ b5ec18443736 -->
# 界面

[← 文档目录](../index.md)

> 本文是[英文原文](../../en/systems/ui.md)的翻译。两者不一致时，以英文版为准。

可暂停的窗口栈（`UiRoot` / `UiScreen`）、演示项目设置系统与设置窗口、HUD 组件、主题变体，以及支持实时按键名称替换的动态本地化系统。

## 窗口：UiRoot 与 UiScreen

`UiRoot`（`CanvasLayer`，`addons/iso_orbit/ui_screens/ui_root.gd`；在演示项目中实例化为 `gdscript/ui/ui_root.tscn`）以栈结构管理覆盖窗口：

- `open(scene)` 将窗口压入栈顶，`close_top()` 关闭栈顶窗口，`toggle(scene)` 在该窗口已打开时将其（连同其上方所有窗口）一并关闭，否则打开它。Esc（`ui_cancel`）关闭栈顶窗口；F10（`toggle_settings`）切换 `settings_screen`。
- 只要有窗口打开且 `pause_game` 为 `true`，`UiRoot` 会暂停场景树并显示鼠标光标。它只暂停正在运行的游戏，也只释放由自己发起的暂停：如果打开窗口时游戏已被其他模块暂停，原持有者仍保留暂停控制权（见[关卡切换](levels.md#关卡切换)）。`UiRoot` 以 `PROCESS_MODE_ALWAYS` 运行，其窗口默认继承该模式。当 `pause_game` 为 `false`（例如多人游戏期间）时，游戏会在打开的窗口背后继续运行，而游戏外壳通过 `screen_opened` / `screen_closed` 禁用角色操作。在同样的信号上，主机的游戏和单人游戏会向本进程内的服务端会话请求暂停（`NetSession.request_pause()`）；只有当游戏中没有来自其他计算机的玩家时，暂停才会生效。
- 键盘焦点会在窗口打开后的下一帧移至窗口的 `initial_focus`（待布局完成后执行，以确保 `ScrollContainer` 准确滚动）。`screen_opened` 处理函数也可以把焦点改移到窗口内的其他控件。关闭窗口时，若此前持有焦点的 `Control` 仍然有效且可见，则自动恢复其焦点；即使该控件已被释放，也不会妨碍窗口关闭或游戏恢复。
- 将 `UiRoot` 移出场景树会释放它拥有的暂停并取消待处理的焦点任务；带着打开窗口重新入树时会重新获取暂停并重新调度焦点（即使在同一帧内重新入树亦然）。由其他模块发起的暂停仍归其持有者所有；即使 `pause_game` 在此期间发生变化，关闭窗口时也会释放根节点自己的暂停。
- 信号：`screen_opened(screen)`、`screen_closed(screen)`。查询：`has_open_screens()`、`get_top_screen()`。

每个窗口场景都使用继承自 `UiScreen`（全屏 `Control`）的根节点。窗口绝不自行销毁——而是调用 `request_close()` 发出 `close_requested`，交由 `UiRoot` 规范关闭、维护栈状态并恢复焦点与暂停状态。可覆写 `_screen_opened()` 和 `_screen_closed()` 来响应生命周期转换。如果 `_screen_opened()` 中直接调用了 `request_close()`，`open()` 会返回 `null` 且不会发出无效的 `screen_opened`。

**添加新窗口：** 创建一个以 `UiScreen` 为根节点的场景，用容器排版并套用主题样式，然后通过 `UiRoot.open(scene)` 打开即可。

## 设置

### GameSettings

`Settings` 自动加载（`gdscript/settings/game_settings.gd`，`class_name GameSettings`）负责存储并应用设置：

- 键名为 `StringName` 常量（例如 `GameSettings.LEDGE_GUARD = &"gameplay/ledge_guard"`），因此可以在 `match` 块中使用。`/` 之前的前缀即 `ConfigFile` 的节名。
- `DEFAULTS` 将每个键映射到其默认值与期望类型；手动编辑 `user://settings.cfg` 导致类型不匹配的值会自动回退到默认值。
- 公开 API：`get_value(key)`、`set_value(key, value)`、`reset_to_defaults()`、`set_scene_defaults(values)` 以及信号 `changed(key, value)`。`set_scene_defaults()` 让场景中配置的属性值在无保存覆写时充当默认值，点击**全部重置**也会恢复到这些值。
- 数值在首次访问时惰性加载（且不晚于 `Settings._ready()`，早于场景节点）自 `path`（`user://settings.cfg`），并在关闭设置窗口或退出应用时保存。将 `persistent = false` 可禁止写盘（自动化测试以此避免改动玩家偏好）。
- 列在 `_OBSOLETE_KEYS` 中的废弃键会在加载时自动清理。
- 引擎与渲染设置直接在 `_apply_to_engine()` 中生效（全屏、FPS 上限、垂直同步、物理插值、界面缩放、语言、主音量，以及根视口和渲染服务器的 `graphics/*` 设置，其默认值就是项目和视口启动时的值）。场景级属性由 `gdscript/demo/settings_applier.gd`（英雄/相机/HUD）和 `gdscript/demo/image_settings_applier.gd`（`DemoImageSettings`：`image/*` 设置以及图形设置中属于关卡的部分，如太阳阴影和环境效果，应用到当前关卡）应用。
- 读取及界面修改的数值会按 `GRAPHICS_RANGES` / `IMAGE_RANGES` 钳制，无效枚举选项则按 `GRAPHICS_CHOICES` 回退到默认值。

**添加新设置：**

1. 在 `gdscript/settings/game_settings.gd` 的 `DEFAULTS` 中添加键常量与默认值条目。
2. 在 `gdscript/ui/settings/settings_screen.tscn` 中添加一个自绑定控件（窗口脚本本身无需改动）。
3. 在 `gdscript/demo/settings_applier.gd` 中应用该键（并在 `_capture_scene_defaults()` 中记录其场景初始值），若为引擎级偏好则在 `GameSettings._apply_to_engine()` 中处理。
4. 将其界面文本添加到 `l10n/ui/*.po`（见[翻译](#翻译)）。

### 设置窗口

`gdscript/ui/settings/settings_screen.tscn` 中的选项卡从左到右依次为**操作**、**相机**、**角色**、**界面**、**显示**、**图形**、**画面**、**声音**、**网络**和**更新**。仅在项目包含网络模块时才显示**网络**选项卡。**更新**始终位于最右侧。完整的选项列表见[设置](../settings.md)。

`SettingGroup` 用边框将相关控件分组，第一行用作标题。边框利用页面边距和行间距绘制。

- 自绑定控件脚本与 `GameSettings` 双向同步：
  - `SettingCheckButton`：布尔开关。
  - `SettingOptionButton`：按 **Inspector**（检查器）中每个选项的 item ID 映射整数枚举（允许自由调整选项排列顺序）。
  - `SettingSlider`：带格式化 `value_label`（`value_format`）、可选 `zero_text`（如“立即”）的数值滑块，以及适用于会触发布局重排滑块的 `apply_on_release`。其上下限和步长取自它的 `Range` 属性。
  - `SettingLanguageButton`：根据已加载翻译填充的界面语言选择器。
  - `SettingFramingButton`：相机配置选择器，选项来自 `GameSettings.CAMERA_FRAMING_FOLDER`（`gdscript/player/framing/`）中的 `OrbitCameraFraming` 资源。
- 当父级功能关闭时，依赖项会自动变灰并禁用（`_update_dependent_rows()`、`_update_render_controls()` 和 `GameSettings.supports_render_setting()`）：未选**侧移**时的后退减速、关闭跳跃时的跳跃高度、关闭冲刺时的冲刺子项、关闭疲劳时的体力持续时间、对应跟随开关关闭时的相机跟随用时与倾角/高度目标、悬浮时的脚步声、对应开关关闭时的辉光/雾/阴影/SSAO/体积雾子项、启用 FSR 2.2 时的 TAA、双线性缩放时的 FSR 锐度，以及当前渲染器不支持的效果。
- `DemoUiRoot` 会在多次打开之间记住当前选项卡及各选项卡的滚动偏移（`get_view_state()` / `restore_view_state()`），并将焦点放在首个可见行而不跳动滚动条。**图形**与**画面**选项卡会隐藏深色背景遮罩，便于直接观察实时画面变化。
- 每个页面都位于 `ScrollContainer` 内（`TabContainer` 的 `custom_minimum_size.y = 440`），确保较长的选项卡（**相机**、**角色**）在 100% 缩放下也能在屏幕内滚动。
- **全部重置**调用 `reset_to_defaults()`。关闭窗口时写入 `user://settings.cfg`。
- 垂直同步提示文案会动态插入显示器刷新率。

### 界面缩放

**设置 (F10) → 界面 → 界面缩放**会设置根窗口的 `content_scale_factor`。配合 `display/window/stretch/mode = "canvas_items"`，它能缩放所有 2D UI 而不影响 3D 渲染（`100%` 为设计原尺寸，`50%` 为一半）。用鼠标拖动滑块时会在松开后才生效（`apply_on_release`），防止滑块在光标下移位；键盘和鼠标滚轮调整则立即生效。

## HUD

| `gdscript/main.tscn` 中的节点 | 脚本 | 显示内容 |
|---|---|---|
| `Hud` | —（`CanvasLayer`） | 覆盖在游戏画面上的界面，在底部按固定的行排列：从下往上依次为体力条、操作提示和字幕。无论其他元素是否显示，每一行都保持原位，因此操作提示出现或消失时不会有任何移动 |
| `DebugPanels/Dock` | `DebugPanelDock`（`Container`） | 演示项目的调试面板，分开放置在屏幕各角：`Controls`（操作提示，左上角）、`FpsCounter`（每秒帧数与帧时间，右上角，暂停时仍持续更新）、`CharacterState`（`GroundCharacter.get_debug_facts()` 和 `get_debug_log()`）及其下方的 `InteractablesState`，后两者默认隐藏；联机游戏会在右下角添加自己的面板。它位于 `Hud` 之下的独立图层上（`layer = 0`），因此关卡切换期间 `Hud` 隐藏时这些面板仍留在屏幕上。面板区域在字幕行的上方结束，超过一行的字幕会绘制在面板之上 |
| `Hud/DiscoveryToast` | `DiscoveryToast`（`Label`） | 首次进入 `PointOfInterest` 时在 `show_time`（3.5 秒）内显示“发现地点：…”。通过 `points_of_interest` 分组自动发现地点（当 `watch_added_places` 为 `true` 时覆盖动态加载的关卡），并限定在自身 3D 世界内（`own_world_only = true` 使同进程托管的服务端关卡保持静音）；需要时也可手动调用 `show_discovery(title)` |
| `Hud/StaminaBar` | `StaminaBar`（`ProgressBar`） | 体力低于满槽时出现，力竭时切换为 `StaminaBarExhausted` 主题变体，回满后在 0.6 秒内淡出 |
| `Hud/Subtitles` | `SubtitleDisplay`（`PanelContainer`，`gdscript/ui/subtitle_display.gd`） | 底部居中的定时语音字幕（`display_time = 5 s`），带已翻译的说话人名称（`%s: %s`），位于操作提示上方的固定行中；较长的字幕从同一下边缘向上扩展。`main.gd` 将关卡角色的 `speech_requested` 信号连接到 `show_line()`，切换关卡时自动清空 |
| `Hud/ActionPrompt` | `ActionPrompt`（`Control`，`gdscript/ui/action_prompt.gd`） | 体力条上方的单一活动操作提示，展示 `interact` 按键徽章与已翻译标签（例如“传送至<地点>”或“拉动拉杆”）。按下 E（即使同时按住修饰键）或左键点击仅确认该来源（`confirmed(source)`）。绝不抢占键盘焦点，以免影响 Space（空格）跳跃 |

`LoadingScreen`（位于 `gdscript/main.tscn`，来自 `addons/iso_orbit/levels/`）独立于 `Hud`，在关卡切换期间覆盖整个视口（见[加载画面](levels.md#加载画面)）。`LoadingScreen` 截取背景帧时 `Hud` 会短暂隐藏，随后在其背后恢复显示。

`Controls` 显示 `ControlsHint`（`DemoControlsHint`，`gdscript/demo/controls_hint.gd`）提供的数据：为其 `lines`（`DemoHintLine` 资源）中的每项操作显示一行已翻译的文字，并填入当前绑定的按键（见[文本中的按键名称](#文本中的按键名称)）；下方显示实际速度（`GroundCharacter.get_move_speed()`），点击移动期间还会附上来自 `NavigationMover.get_distance_left()` 的剩余路径距离。`settings_applier.gd` 会关闭已禁用功能对应的行（`set_line_shown()`）；被关闭的行会留出空位，因此面板尺寸保持不变。

可在 **设置 (F10) → 界面** 中开关操作提示、FPS 计数器、路径线和角色状态监视器。

## 主题

`shared/ui/ui_theme.tres`（`gui/theme/custom`）通过 `theme_type_variation` 为所有演示项目窗口与 HUD 元素定义样式：`WindowPanel`、`WindowLayout`、`TabPage`、`SettingsList`、`HintLabel`、`FpsCounter`、`DiscoveryToast`、`StaminaBar`、`StaminaBarExhausted`、`KeyBadge`、`TravelButton`、`SubtitlePanel` 和 `SubtitleText`。`LoadingScreen` 在 `addons/iso_orbit/levels/` 内自带独立的 `loading_screen_theme.tres`，确保在任何项目中呈现一致的外观。

## 翻译

场景与脚本均以英文编写。翻译文件为 `l10n/ui/<locale>.po` 中的 gettext `.po` 文件，注册在 **Project → Project Settings → Localization → Translations**（项目 → 项目设置 → 本地化 → 翻译，`internationalization/locale/translations`）下。切换 **设置 (F10) → 界面 → 语言**（`interface/language`，默认英文）会调用 `TranslationServer.set_locale()`，无需重启即可立即更新界面。

文本翻译机制：

- **场景内编写的文本：** 由 Godot 自动翻译（`Label`、`Button`、`CheckButton`、`OptionButton` 选项、提示气泡、选项卡标题、NPC/传送门 `Label3D` 标牌，以及通过 `auto_translate_mode` 翻译的 `LoadingScreen` 标题）。
- **脚本拼接的文本：** 使用 `tr()`（发现横幅、如 `"Teleport to %s"` 的操作提示、格式化滑块单位、垂直同步提示以及操作提示的各行），在收到 `NOTIFICATION_TRANSLATION_CHANGED` 时重建，并设置 `auto_translate_mode = AUTO_TRANSLATE_MODE_DISABLED` 以免 Godot 对拼接结果重复翻译。
- **语言名称：** 通过 `GameSettings.LOCALE_NAMES`（别名 `SettingLanguageButton.NATIVE_NAMES`）保留各语言自身的母语书写形式（`"English"`、`"Русский"` 等）。

`LanguagePrompt`（`CanvasLayer`，`gdscript/ui/language_prompt.tscn`，`gdscript/ui/language_prompt.gd`）是一个可复用的首次启动语言选择器，可实例化添加到任意场景中。当开启 `enabled` 与 `auto_show` 时（默认值，与 `gdscript/main.tscn` 一致），若 `interface/language_chosen` 为 `false`，它会在 `_ready()` 中自动打开，通过 `LanguagePrompt.detect_system_locale()` 将焦点预先定位到操作系统语言，在 `pause_tree` 为 `true` 时暂停场景树，并在 `remember_choice` 为 `true` 时保存选择。自行编排启动流程的场景（`gdscript/boot.tscn`、`gdscript/network/net_launcher.tscn`）会关闭 `auto_show` 与 `pause_tree`，改为调用 `prompt_if_needed()` 并等待 `completed(locale)` 信号后再继续执行（从而让启动器以已翻译好的界面打开首次 DTLS 提示）。

**添加新语言：**

1. 复制 `l10n/ui/ru.po` 为 `l10n/ui/<locale>.po`，更新文件头中的 `Language` 和 `Plural-Forms`，并翻译所有 `msgstr`（例如使用 Poedit）。
2. 在 **Project → Project Settings → Localization → Translations**（项目 → 项目设置 → 本地化 → 翻译）中注册该 `.po` 文件。
3. 在 `gdscript/settings/game_settings.gd` 的 `LOCALE_NAMES` 中添加该语言的母语显示名。
4. 运行 `tests/localization_checks.gd` 检查缺失文本、废弃条目或损坏的 `{action}` 占位符。

**添加新的 UI 文本：** 用英文编写（按键名用 `{action}` 占位符），在每个 `l10n/ui/*.po` 中补全对应的 `msgid` / `msgstr` 条目；如果该文本仅出现在代码里的 `tr()` 调用中，请将其登记到 `tests/localization_checks.gd` 的 `SCRIPT_STRINGS` 里。

### 文本中的按键名称

文案模板从不硬编码物理按键，而是在花括号中嵌入 **Input Map**（输入映射）动作名，使改键后显示依然准确。例如 `{sprint} — run faster` 会渲染为“Shift — 加速奔跑”，如果将 `sprint` 改绑到 Ctrl，则会显示为“Ctrl — 加速奔跑”。`InputNames`（`addons/iso_orbit/ui_screens/`）支持三种占位符格式：

- `{action}`：绑定到 `action` 的首个按键或鼠标按钮，按玩家当前键盘布局显示（QWERTY/俄语布局显示 W，AZERTY 显示 Z），附带修饰键（`Ctrl+S`），或短鼠标键名（“左键”、“右键”、“中键”、“滚轮上”）。限定左右侧修饰键的物理绑定会标出左右（Ctrl+右 Shift），逻辑绑定则不区分左右。输入符号的按键显示该符号（“[”、“;”），数字小键盘上的按键显示为“Num”加上其符号或名称（“Num +”、“Num Enter”）。仅绑定到游戏手柄的动作按控件所在位置命名（“Bottom action”、“Left stick up”）。
- `{a/b}`：用 `/` 连接多个动作（`{move_left/move_right}` → `"A/D"`）。不带修饰键且成对的滚轮上与滚轮下动作会折叠为“滚轮”。
- `{a+b+c+d}`：将单字母键名直接拼合（`{move_forward+move_left+move_back+move_right}` → `"WASD"`）；否则用 `/` 连接。
- 未绑定任何事件的动作显示为“未绑定”。未知动作会原样保留为 `{token}`，以便一眼发现拼写错误；混用 `/` 与 `+` 的占位符同样如此。

鼠标键名（`InputNames.get_mouse_names()`）、游戏手柄名称（`InputNames.get_gamepad_names()`）、`"Space"` 等引擎按键名、`"Unbound"`、`"Left %s"`、`"Right %s"` 与 `"Num %s"` 通过 `l10n/ui/*.po` 在消息上下文 `input` 中本地化（`InputNames.CONTEXT`，即 `msgid` 之前的一行 `msgctxt "input"`），因此与界面文本同名的按键（Home、Back）绝不会被当作该界面文本翻译。演示项目会翻译它所显示的名称（例如俄语中的 `"ЛКМ"`、`"Пробел"`、`"Правый Shift"`）；常规按键标签在各语言间保持一致。每份翻译都必须完整保留所有 `{action}` 占位符（由 `tests/localization_checks.gd` 强制检查）。

占位符的解析位置：

- **`ActionTexts` 节点：** 扫描父节点（或 `root`）下的所有后代，对文本、提示气泡或选项条目中含有占位符（无论在原文还是其译文中）的控件缓存模板，并按控件自身的翻译方式（`atr()`）翻译这些文本、填入按键名后再设置回去。它会在启动、切换语言以及玩家切换键盘布局时重新格式化（用于 `settings_screen.tscn`）。控件保留自己的翻译，因此其脚本中的 `tr()` 仍然有效；如果生成的文本恰好与译文中的另一条消息相同，会发出点名该控件的警告。不含占位符的控件保持原样；可编辑的 `LineEdit` 和 `TextEdit` 内容仍归用户所有，仅更新其提示气泡和占位文本。由脚本写入文本的控件应放入 `ActionTexts.IGNORE_GROUP` 分组（`action_texts_ignore`，包括其后代），并在该脚本中自行格式化。运行时修改 `InputMap` 后，调用 `get_tree().call_group(ActionTexts.GROUP, &"refresh")`（暂停状态下同样有效）。
- **代码直调：** 完整文本调用 `InputNames.format(tr(text))`，单个按键徽章调用 `InputNames.of_action(&"interact")`（`ActionPrompt` 已加入 `ActionTexts.GROUP`，刷新时会同步更新徽章）。`DemoControlsHint` 在其面板每次读取时都以这种方式格式化各行，因此改键会在下一次读取时显示出来。
- **`LoadingScreen` 提示：** `gdscript/main.gd` 将 `LoadingScreen.tip_format = InputNames.format` 并把 `LoadingScreen` 注册进 `ActionTexts.GROUP`（`LoadingScreen.refresh()` 会刷新当前提示而不重置计时器）。由于 `levels` 不依赖 `ui_screens`，未设置 `tip_format` 时会原样显示翻译后的提示。

启动前在 **Project → Project Settings → Input Map**（项目 → 项目设置 → 输入映射）中所做的修改会自动生效；运行时通过 `InputMap` 所做的修改会在调用 `ActionTexts.GROUP` 刷新后立即更新。

---

*本页对应 Iso & Orbit 2.0.1。*
