@tool
class_name DebugPanelLayout
extends Resource
## What a [DebugPanel] shows: its widgets from top to bottom. Kept in a [code].tres[/code] file and edited in the
## Inspector; several panels may share it. Each cell of the widgets names where its value is in the panel's data
## ([member DebugPanelCell.path]), so the same layout shows the data of any source of the same shape.

## The blocks of the panel from top to bottom.
@export var widgets: Array[DebugPanelWidget] = []
