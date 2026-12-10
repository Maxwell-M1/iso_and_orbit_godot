extends RefCounted
## What shows a [DebugPanelCell] on one panel: the cell's state there. The view of a row or of chips calls
## [method measure] when the panel is laid out, then [method update] at each refresh of the panel's data, and
## [method draw] when the panel is drawn.

const Look := preload("look.gd")

## What [method update] found: nothing to do.
const SAME := 0
## What [method update] found: the cell draws something else.
const REDRAW := 1
## What [method update] found: the cell has grown, and what holds it is laid out again.
const GREW := 2

## The parts of the cell's [member DebugPanelCell.path].
var parts: PackedStringArray
## How wide the cell is, in units of the panel's canvas.
var width := 0.0


func _init(cell: DebugPanelCell) -> void:
	parts = cell.path.split("/", false)


## Lays the cell out for [param look]: sets [member width].
func measure(_look: Look) -> void:
	pass


## Takes the cell's value from [param data]: [constant SAME], or [constant REDRAW] and [constant GREW] combined.
func update(_data: Variant, _look: Look) -> int:
	return SAME


## Shows the cell's samples in place of values, for a preview of the layout ([method DebugPanel.preview]).
func preview(_look: Look) -> void:
	pass


## Draws the cell with the top left corner of its line at [param position].
func draw(_canvas: CanvasItem, _position: Vector2, _look: Look) -> void:
	pass
