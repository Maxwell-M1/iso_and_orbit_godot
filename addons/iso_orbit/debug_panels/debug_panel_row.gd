@tool
class_name DebugPanelRow
extends Resource
## A row of a [DebugPanelSection]: a label, then cells. The rows of a section line up in columns: the labels in one,
## the first cells in the next, and so on.

## The text before the cells, in the color of labels; empty for none.
@export var label := ""
## The values of the row, from left to right.
@export var cells: Array[DebugPanelCell] = []
