<!-- translation of addons/iso_orbit/debug_panels/README.md @ d726acc04c1d -->
# 调试面板

[← 文档目录（演示仓库）](../../../docs/zh_CN/index.md)

[English](README.md) · [Español](README.es.md) · [日本語](README.ja.md) · [Português (Brasil)](README.pt_BR.md) · [Русский](README.ru.md) · [Türkçe](README.tr.md) · **简体中文**

> 本文是[英文原文](README.md)的翻译。两者不一致时，以英文版为准。

叠加在游戏画面上的面板，用于显示节点、引擎或你自己的代码所报告的内容，其布局由资源定义：由若干行组成的分区、标签块、数值条、曲线图、表格以及日志的最后几行。布局是一个在 **Inspector**（检查器）中编辑、带实时预览的 `.tres` 文件；每个值都以名称指明它在数据中的位置，因此同一布局可以显示任何结构相同的数据源。面板在数值变化时保持尺寸不变，两次刷新之间不产生任何开销，并且无论界面缩放如何，屏幕上的文字大小都保持不变。

这是 Iso & Orbit 的一部分。已在 Godot 4.7.2 和 4.8 上通过测试。采用 MIT 许可证（见 `LICENSE`）。

## 内容

| 文件 | 类 | 职责 |
|---|---|---|
| `debug_panel.gd` | `DebugPanel`（`Control`） | 每隔 `refresh_seconds` 从节点（`source_node`，可选 `source_method`）、引擎或 `set_data()` 读取数据，并按其 `style` 绘制 `layout`；`toggle_action`、`preview()`、`get_missing_paths()` |
| `debug_panel_layout.gd` | `DebugPanelLayout`（`Resource`） | 面板中自上而下排列的部件；可供任意数量的面板共享 |
| `debug_panel_widget.gd` | `DebugPanelWidget`（`Resource`） | 部件的基类；其 `path` 指明数据中属于该部件的部分 |
| `debug_panel_section.gd`、`debug_panel_row.gd` | `DebugPanelSection`、`DebugPanelRow`（`Resource`） | 标题下的若干行，每行包含一个标签和若干单元格，按列对齐 |
| `debug_panel_cell.gd` | `DebugPanelCell`（`Resource`） | 单元格的基类：指向数据的 `path`、带 `warn_at` 和 `bad_at` 的 `judge`（`HIGH_IS_BAD`、`LOW_IS_BAD`）、`negative_unknown` |
| `debug_panel_value.gd` | `DebugPanelValue`（`Resource`） | 以文本显示的值：`format`、`scale`、`unit`、固定宽度的占位（`sample`、`clip`），以及为特定文本指定颜色的 `colors` |
| `debug_panel_bar.gd` | `DebugPanelBar`（`Resource`） | 将一个数字显示为从 `min_value` 到 `max_value`、长度固定为 `length` 的数值条 |
| `debug_panel_chips.gd` | `DebugPanelChips`（`Resource`） | 并排显示在彩色方框中的值，适用于状态和名称 |
| `debug_panel_graph.gd` | `DebugPanelGraph`（`Resource`） | 显示一个数字在最近 `samples` 次刷新中的变化，并横向绘制其判定阈值 |
| `debug_panel_table.gd`、`debug_panel_column.gd` | `DebugPanelTable`、`DebugPanelColumn`（`Resource`） | 数组的每个元素对应一行（例如每名玩家一行），最多 `max_rows` 行 |
| `debug_panel_log.gd` | `DebugPanelLog`（`Resource`） | 文本列表的最后 `lines` 行，最新的在最下方，按 `length` 的宽度截断 |
| `debug_panel_style.gd`、`default_style.tres` | `DebugPanelStyle`（`Resource`） | 文字大小（`size`：Tiny、Small、Medium、Large，以屏幕像素计）、字体、使用细体或无背景的尺寸、颜色；所有没有自身样式的面板共享的样式 |
| `debug_panel_dock.gd` | `DebugPanelDock`（`Container`） | 将其面板放在各自指定的角落（`DebugPanel.dock_corner`），且互不遮挡 |
| `layouts/frame_time.tres` | — | 现成的布局：为 `source` 为引擎的面板显示带判定的每秒帧数与帧时间 |
| `editor/` | — | 编辑器插件：在布局的 **Inspector**（检查器）顶部显示预览，并在每次编辑、撤销和重做后重新绘制所编辑场景中各面板的预览 |

独立可用——不依赖任何其他插件。模块以数据形式公开自身状态（Iso & Orbit 的各个包提供 `get_debug_facts()` 和 `get_debug_log()`），面板按路径读取这些数据：没有任何模块依赖本包。

## 配置步骤

1. 将此文件夹复制到 `res://addons/iso_orbit/debug_panels/`。若要在编辑器中预览，请在 **Project → Project Settings → Plugins**（项目 → 项目设置 → 插件）中启用 **Iso & Orbit – Debug panels**；不启用该插件，面板在游戏中也能正常工作。
2. 创建一个 `DebugPanelLayout` 资源，并在 `widgets` 下添加部件：由 `DebugPanelValue` 和 `DebugPanelBar` 单元格组成若干行的 `DebugPanelSection`、`DebugPanelChips`、`DebugPanelGraph`、带列的 `DebugPanelTable` 或 `DebugPanelLog`。为每个单元格指定其值的 `path`，以及与其最宽的值等宽的 `sample`。编辑时，**Inspector**（检查器）顶部的预览会用这些示例值显示布局。
3. 在 `CanvasLayer` 下添加一个 `DebugPanel`，设置其 `layout` 以及数据来源：
   - `source` 为 `NODE`：设置 `source_node`；若要调用该节点上返回数据（通常为字典）的方法，再设置 `source_method`。不指定方法时，单元格读取节点的属性。
   - `source` 为 `ENGINE`：可读取 `fps`、`frame_ms`、`frame_ms_max`、`process_ms`、`physics_ms`、`draw_calls`、`primitives`、`objects_drawn`、`objects`、`nodes`、`orphan_nodes`、`memory_mib` 和 `video_mib`（`layouts/frame_time.tres` 读取前两项）。
   - `source` 为 `CODE`：以路径所读取的任意值调用 `set_data()`。
4. 将游戏的各个面板放入一个铺满屏幕的 `DebugPanelDock`（锚点预设 **Full Rect**（整个矩形）），并将它置于游戏上方的 `CanvasLayer` 中，然后为每个面板选择 `dock_corner`。如果只有一个面板，也可以改为将它锚定到某个角落，并让其扩展方向背离该角落。
5. 可选：从 **Input Map**（输入映射）中为面板指定 `toggle_action`；多个面板可以共用同一个动作。

## 数据路径

路径用 `/` 连接字典的键、数组的索引和对象的属性，例如 `slots/0/round_trip_ms`；小于零的索引从末尾开始计数，以 `()` 结尾的部分会不带参数地调用该方法。部件的 `path` 是数据中属于该部件的部分的起点，因此显示某个节点的面板可以让一个分区读取 `get_debug_facts()`，让一个日志读取 `get_debug_log()`：无论有多少部件引用同一个方法，每次刷新时它都只调用一次。数据中不存在的值显示为 `?`（`DebugPanelCell.UNKNOWN_TEXT`）；启用了 `negative_unknown` 的单元格中的负数也会这样显示，适用于用 -1 表示“尚未测量”的数据。`get_missing_paths()` 会列出当前在数据中找不到任何内容的路径，可用于检查布局与其数据源是否一致。

## 尺寸、颜色与停靠容器

- 文字大小以屏幕像素计：界面缩放和窗口尺寸都不会改变它。共享样式（`default_style.tres`）为所有没有自身样式的面板提供同一个 `size`，因此设置窗口可以一次性调整所有面板的大小：Tiny 14 px、Small 15 px、Medium 19 px（在录制的视频中也清晰可读）、Large 24 px（由 `tiny_px` 等属性设置）。每种尺寸默认都在面板背景上显示常规粗细的文字；`thin_sizes` 和 `bare_sizes` 可将某个尺寸设为细体，或设为不带背景、改在文字下方加阴影。
- 未指定 `font` 时，样式会使用在计算机上找到的第一个等宽字体（`SYSTEM_FONTS`），使数字保持在固定位置。经过判定的值使用 `good_color`、`warn_color` 或 `bad_color`；值的 `colors` 中列出的特定文本优先。
- `DebugPanelDock` 将同一角落的面板从该角落起按列排列：上方角落向下排，下方角落向上排；同一侧的两个角落共享各列，面板会放进第一个还有空间的列。隐藏的面板不占位置。空间用尽时，也不会有面板超出停靠容器：会越过对侧边缘的列将停在该边缘，覆盖在之前的列之上。`margin` 和 `gap` 用于设置间距。停靠容器允许鼠标穿透。

## 性能与行为

- 面板每隔 `refresh_seconds`（默认 0.25 s，按真实时间计，游戏暂停时也照常读取）读取一次数据，并且仅在文本或颜色发生变化时重新绘制。隐藏的面板不读取任何数据。
- 每个值都有固定宽度的占位，因此面板在数值变化时保持尺寸不变；比占位更宽的值会撑宽面板，直到面板被隐藏为止。表格保持其显示过的最多行数的高度，日志的高度始终为 `lines` 行。
- 标签、标题和值按原样显示：面板不翻译任何内容。需要显示译文的数据源应自行翻译。
- 面板允许鼠标穿透，因此绝不会拦截游戏中的点击。

## 检查与适用范围

在演示仓库中，运行 `tests/run_checks.gd -- debug_panels`（命令见 `docs/zh_CN/testing.md`）。演示项目正是以这种方式显示帧率、角色状态、可交互对象、操作提示，以及联机游戏中玩家和服务器的面板（`gdscript/demo/*_layout.tres`、`gdscript/network/net_*_layout.tres`）。

---

*本页对应 Iso & Orbit 2.0.0。*
