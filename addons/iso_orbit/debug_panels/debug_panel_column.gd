@tool
class_name DebugPanelColumn
extends Resource
## A column of a [DebugPanelTable]: its title and the cell it shows for each row, whose path starts at the row.

## The text above the column, in the color of labels.
@export var title := ""
## What the column shows of each row: a [DebugPanelValue] or a [DebugPanelBar], its path within the row.
@export var cell: DebugPanelCell
