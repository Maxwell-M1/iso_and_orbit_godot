extends RefCounted
## What shows a [DebugPanelWidget] on one panel: the widget's state there. The panel calls [method measure] when it is
## laid out, [method update] at each refresh of its data and [method draw] when it is drawn.

const Look := preload("look.gd")
const CellView := preload("cell_view.gd")

## How much room the widget takes, in units of the panel's canvas.
var size := Vector2.ZERO


## Lays the widget out for [param look]: sets [member size].
func measure(_look: Look) -> void:
	pass


## Takes the widget's values from [param data]: [constant CellView.SAME], or [constant CellView.REDRAW] and
## [constant CellView.WIDER] combined. A widget that has grown has already set its new [member size].
func update(_data: Variant, _look: Look) -> int:
	return CellView.SAME


## Draws the widget with its top left corner at [param position].
func draw(_canvas: CanvasItem, _position: Vector2, _look: Look) -> void:
	pass
