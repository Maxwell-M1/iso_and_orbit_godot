# Debug panels

[← Documentation index (demo repository)](../../../docs/en/index.md)

**English** · [Español](README.es.md) · [日本語](README.ja.md) · [Português (Brasil)](README.pt_BR.md) · [Русский](README.ru.md) · [Türkçe](README.tr.md) · [简体中文](README.zh_CN.md)

Panels over the game that show what a node, the engine or your code reports, laid out in resources: sections of
rows, chips, bars, graphs, tables and the last lines of a log. A layout is a `.tres` file edited in the **Inspector**,
with a live preview; each value names where it is in the data, so the same layout shows any source of the same
shape. The panels keep their size while their values change, cost nothing between their refreshes, and keep their
text size on the screen whatever the interface scale.

Part of Iso & Orbit. Tested on Godot 4.7.2 and 4.8. MIT license (see `LICENSE`).

## Contents

| File | Class | Responsibility |
|---|---|---|
| `debug_panel.gd` | `DebugPanel` (`Control`) | Reads its data at `refresh_seconds` from a node (`source_node`, optionally `source_method`), the engine or `set_data()`, and draws its `layout` in its `style`; `toggle_action`, `preview()`, `get_missing_paths()` |
| `debug_panel_layout.gd` | `DebugPanelLayout` (`Resource`) | The widgets of a panel from top to bottom; shared by any number of panels |
| `debug_panel_widget.gd` | `DebugPanelWidget` (`Resource`) | Base of the widgets; its `path` names the widget's own part of the data |
| `debug_panel_section.gd`, `debug_panel_row.gd` | `DebugPanelSection`, `DebugPanelRow` (`Resource`) | Rows under a title, a label and cells in each, lined up in columns |
| `debug_panel_cell.gd` | `DebugPanelCell` (`Resource`) | Base of the cells: `path` into the data, `judge` (`HIGH_IS_BAD`, `LOW_IS_BAD`) with `warn_at` and `bad_at`, `negative_unknown` |
| `debug_panel_value.gd` | `DebugPanelValue` (`Resource`) | A value as text: `format`, `scale`, `unit`, a fixed-width place (`sample`, `clip`) and `colors` for exact texts |
| `debug_panel_bar.gd` | `DebugPanelBar` (`Resource`) | A number as a bar of a fixed `length` from `min_value` to `max_value` |
| `debug_panel_chips.gd` | `DebugPanelChips` (`Resource`) | Values in colored boxes side by side, for states and names |
| `debug_panel_graph.gd` | `DebugPanelGraph` (`Resource`) | A number over its last `samples` refreshes, with its judged limits drawn across |
| `debug_panel_table.gd`, `debug_panel_column.gd` | `DebugPanelTable`, `DebugPanelColumn` (`Resource`) | One row for each element of an array, for example one for each player, up to `max_rows` |
| `debug_panel_log.gd` | `DebugPanelLog` (`Resource`) | The last `lines` lines of a list of texts, newest at the bottom, cut to `length` |
| `debug_panel_style.gd`, `default_style.tres` | `DebugPanelStyle` (`Resource`) | Text size (`size`: Tiny, Small, Medium, Large in pixels of the screen), font, thin and bare sizes, colors; the shared style of every panel without its own |
| `debug_panel_dock.gd` | `DebugPanelDock` (`Container`) | Stands its panels in the corners they name (`DebugPanel.dock_corner`) without covering one another |
| `layouts/frame_time.tres` | — | A ready layout: frames a second and the frame time, judged, for a panel whose `source` is the engine |
| `editor/` | — | The editor plugin: a preview of a layout at the top of its **Inspector**, and the previews of the panels in the edited scene drawn again after every edit, undo and redo |

Standalone—requires no other addon. A module exposes its state as data (the Iso & Orbit packages give
`get_debug_facts()` and `get_debug_log()`), and a panel reads it by paths: no module depends on this package.

## Setup

1. Copy this folder to `res://addons/iso_orbit/debug_panels/`. Enable **Iso & Orbit – Debug panels** in
   **Project → Project Settings → Plugins** for the previews in the editor; the panels work in the game without it.
2. Create a `DebugPanelLayout` resource and add widgets under `widgets`: a `DebugPanelSection` with rows of
   `DebugPanelValue` and `DebugPanelBar` cells, `DebugPanelChips`, a `DebugPanelGraph`, a `DebugPanelTable` with
   columns, or a `DebugPanelLog`. Give each cell the `path` of its value and a `sample` as wide as its widest value.
   The preview at the top of the **Inspector** shows the layout with these samples as you edit it.
3. Add a `DebugPanel` under a `CanvasLayer` and set its `layout` and where its data comes from:
   - `source` `NODE`: `source_node`, and `source_method` to call a method of it that returns the data (a dictionary
     is usual); without a method the cells read the node's properties.
   - `source` `ENGINE`: `fps`, `frame_ms`, `frame_ms_max`, `process_ms`, `physics_ms`, `draw_calls`, `primitives`,
     `objects_drawn`, `objects`, `nodes`, `orphan_nodes`, `memory_mib` and `video_mib` (`layouts/frame_time.tres`
     reads the first two).
   - `source` `CODE`: call `set_data()` with any value the paths read.
4. Put the panels of a game in a `DebugPanelDock` stretched over the screen (the **Full Rect** anchors preset) on a
   `CanvasLayer` above the game, and pick each panel's `dock_corner`. A single panel may instead be anchored to a
   corner, with its grow direction away from it.
5. Optionally give panels a `toggle_action` from the **Input Map**; several panels may share one.

## Paths into the data

A path joins keys of dictionaries, indexes of arrays and properties of objects with `/`, for example
`slots/0/round_trip_ms`; an index below zero counts from the end, and a part that ends with `()` calls that method
without arguments. A widget's `path` is where its own part of the data starts, so a panel that shows a node can give
one section `get_debug_facts()` and a log `get_debug_log()`: each method is called once a refresh, however many
widgets name it. A value that is not in the data shows as `?` (`DebugPanelCell.UNKNOWN_TEXT`), and so does a negative
number of a cell with `negative_unknown`, as in facts that give -1 for "not measured yet". `get_missing_paths()` lists
the paths that find nothing in the data now, for a check of a layout against its source.

## Sizes, colors and the dock

- Text sizes are pixels of the screen: neither the interface scale nor the size of the window changes them. The
  shared style (`default_style.tres`) has one `size` for all panels without a style of their own, so a settings
  window resizes them all at once: Tiny 14 px, Small 15 px, Medium 19 px (readable on a recorded video), Large 24 px
  (`tiny_px` and the others). Every size has regular text on the panel background; `thin_sizes` and `bare_sizes`
  make a size thin, or bare with a shadow under the text instead of the background.
- Without a `font` the style takes the first monospace font found on the computer (`SYSTEM_FONTS`), so digits keep
  their places. A judged value takes `good_color`, `warn_color` or `bad_color`; an exact text listed in a value's
  `colors` comes first.
- `DebugPanelDock` stands the panels of a corner in columns from it, down from a top corner and up from a bottom
  one; the two corners of a side share their columns, and a panel goes into the first column with room for it.
  Hidden panels take no place. When the room runs out, no panel leaves the dock: a column that would cross its far
  edge stands at that edge, over the columns before it. `margin` and `gap` set the spaces. The dock lets the mouse
  through.

## Performance and behavior

- A panel reads its data every `refresh_seconds` (0.25 s by default, in real time, also while the game is paused)
  and draws again only when a text or a color has changed. A hidden panel reads nothing.
- Every value has a place of a fixed width, so the panel keeps its size while its values change; a value wider
  than its place widens the panel until it is hidden. A table keeps the height of the most rows it has shown, and a
  log is always `lines` lines high.
- Labels, titles and values are shown as given: the panel translates nothing. A source that shows translated text
  translates it itself.
- A panel lets the mouse through, so it never takes a click from the game.

## Checks and scope

In the demo repository, run `tests/run_checks.gd -- debug_panels` (command in `docs/en/testing.md`). The demo shows
the frame rate, the character's state, the interactables, the controls hint and, in a game over the network, the
player's and the server's panels this way (`gdscript/demo/*_layout.tres`, `gdscript/network/net_*_layout.tres`).

---

*This page matches Iso & Orbit 2.0.0.*
