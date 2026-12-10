@tool
class_name DebugPanelSection
extends DebugPanelWidget
## Rows of a [DebugPanel] under a title, lined up in columns: the labels in the first, then the first cells of the
## rows, and so on. A column is as wide as its widest cell, so a value that changes moves nothing around it.

## The title above the rows, in the color of titles; empty for none.
@export var title := ""
## The rows from top to bottom.
@export var rows: Array[DebugPanelRow] = []
