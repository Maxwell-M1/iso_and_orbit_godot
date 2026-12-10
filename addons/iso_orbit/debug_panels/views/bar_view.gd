extends "cell_view.gd"
## What shows a [DebugPanelBar] on one panel: a track and the filled part of it.

var _bar: DebugPanelBar
# The filled length in units of the canvas, rounded to them so that small changes draw nothing; below zero empty.
var _filled := -1.0
var _color := Color.WHITE


func _init(bar: DebugPanelBar) -> void:
	super(bar)
	_bar = bar


func measure(look: Look) -> void:
	width = roundf(_bar.length * look.em)


func update(data: Variant, look: Look) -> int:
	var value: Variant = DebugPanelCell.read(data, parts)
	var fill := _bar.get_fill(value)
	var filled := roundf(fill * width) if fill >= 0.0 else -1.0
	var color := look.get_tone_color(_bar.get_tone(value))
	if _bar.judge == DebugPanelCell.Judge.NONE:
		color = look.style.title_color
	if filled == _filled and color == _color:
		return SAME
	_filled = filled
	_color = color
	return REDRAW


# Half full, in the color of titles.
func preview(look: Look) -> void:
	_filled = roundf(0.5 * width)
	_color = look.style.title_color


func draw(canvas: CanvasItem, position: Vector2, look: Look) -> void:
	var height := roundf(0.45 * look.em)
	var track := Rect2(position + Vector2(0.0, roundf((look.line_height - height) * 0.5)), Vector2(width, height))
	canvas.draw_rect(track, look.style.track_color)
	if _filled > 0.0:
		canvas.draw_rect(Rect2(track.position, Vector2(_filled, height)), _color)
