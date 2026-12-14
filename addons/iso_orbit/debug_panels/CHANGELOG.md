# Debug panels Changelog

## 2.0.0

- Added `DebugPanel` (`Control`): a panel over the game that reads its data every `refresh_seconds` from a node
  (`source_node`, optionally `source_method`), the engine (frame rate and time, process and physics time, draw calls,
  objects, memory) or `set_data()`, draws again only when a text or a color has changed, keeps its size while its
  values change, reads nothing while hidden, lets the mouse through and keeps working while the game is paused;
  `toggle_action` shared by several panels, `preview()` with the samples of the values, and `get_missing_paths()` for
  checks of a layout against its data.
- Added the layout resources: `DebugPanelLayout` with the widgets `DebugPanelSection` (rows of `DebugPanelRow`),
  `DebugPanelChips`, `DebugPanelGraph`, `DebugPanelTable` (`DebugPanelColumn`) and `DebugPanelLog`, and the cells
  `DebugPanelValue` (format, scale, unit, fixed-width place, colors for exact texts) and `DebugPanelBar`; paths into
  the data through dictionaries, arrays, properties and methods, and judged colors (`HIGH_IS_BAD`, `LOW_IS_BAD`).
- Added `DebugPanelStyle` (`Resource`) and the shared `default_style.tres`: text sizes in pixels of the screen
  (Tiny 14 px, Small 15 px, Medium 19 px, Large 24 px) whatever the interface scale, one `size` for every panel of
  the shared style, a monospace system font by default, thin and bare sizes as options, and the colors.
- Added `DebugPanelDock` (`Container`): stands its panels in the corners they name (`DebugPanel.dock_corner`) in
  columns, without covering one another and without leaving the dock.
- Added `layouts/frame_time.tres`: frames a second and the frame time from the engine, judged.
- Added the editor plugin: a preview of a layout at the top of its **Inspector**, and the previews of the panels in
  the edited scene drawn again after every edit, undo and redo.

See the [migration guide from 1.3.0](../../../docs/en/migration-2.0.md) in the demo repository.
