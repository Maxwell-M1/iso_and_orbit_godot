@tool
class_name DebugPanelChips
extends DebugPanelWidget
## Values of a [DebugPanel] in boxes side by side, for states and names: each box takes the color of its value
## ([member DebugPanelValue.colors] or the judged one), or the plain chip color.

## The chips from left to right.
@export var chips: Array[DebugPanelValue] = []
