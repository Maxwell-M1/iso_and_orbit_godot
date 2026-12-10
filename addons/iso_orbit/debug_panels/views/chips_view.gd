extends "widget_view.gd"
## What shows a [DebugPanelChips] on one panel: boxes side by side, each in the color of its value or the plain chip
## color, with the value's text in the plain text color.

const ValueView := preload("value_view.gd")

var _views: Array[ValueView] = []


func _init(widget: DebugPanelChips) -> void:
	for chip in widget.chips:
		if chip != null:
			_views.append(ValueView.new(chip, false))


func measure(look: Look) -> void:
	for view in _views:
		view.measure(look)
	_arrange(look)


func update(data: Variant, look: Look) -> int:
	var found := CellView.SAME
	for view in _views:
		found |= view.update(data, look)
	if found & CellView.GREW:
		_arrange(look)
	return found


func preview(look: Look) -> void:
	for view in _views:
		view.preview(look)
	_arrange(look)


func draw(canvas: CanvasItem, position: Vector2, look: Look) -> void:
	var inner := _get_inner(look)
	var left := position.x
	for view in _views:
		var box := Rect2(left, position.y, view.width + 2.0 * inner.x, size.y)
		look.chip_box.bg_color = look.style.chip_color if view.color == look.style.text_color \
				else Color(view.color.darkened(0.55), 0.9)
		canvas.draw_style_box(look.chip_box, box)
		view.draw_colored(canvas, box.position + inner, look, look.style.text_color)
		left += box.size.x + look.gap


# The room between a chip's edge and its text.
func _get_inner(look: Look) -> Vector2:
	return Vector2(roundf(0.4 * look.em), roundf(0.12 * look.em))


func _arrange(look: Look) -> void:
	var inner := _get_inner(look)
	var width := 0.0
	for view in _views:
		width += view.width + 2.0 * inner.x
	width += look.gap * maxi(_views.size() - 1, 0)
	size = Vector2(ceilf(width), look.line_height + 2.0 * inner.y if not _views.is_empty() else 0.0)
