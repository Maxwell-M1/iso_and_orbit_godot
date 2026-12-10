@tool
class_name DebugPanelTable
extends DebugPanelWidget
## Rows of a [DebugPanel] from an array of its data, one for each element, for example one for each player: the
## widget's [member DebugPanelWidget.path] names the array, each column's cell names a value within an element. The
## columns are as wide as their title or their widest cell, and the table keeps the height of the most rows it has
## shown while the panel is shown, so that the panel does not jump as rows come and go.

## The title above the table, in the color of titles; empty for none.
@export var title := ""
## The columns from left to right.
@export var columns: Array[DebugPanelColumn] = []
## The most rows shown; the elements after them are left out, and the last row says how many.
@export_range(1, 200, 1) var max_rows := 16
## The text of a table without rows, in the color of labels.
@export var empty_text := "none"
