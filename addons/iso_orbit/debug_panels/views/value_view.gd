extends "cell_view.gd"
## What shows a [DebugPanelValue] on one panel: its text in a place as wide as its sample, the unit after it.

## The color of the text now, also for the chip around it.
var color := Color.WHITE

var _value: DebugPanelValue
var _kind := ""
var _text := DebugPanelCell.UNKNOWN_TEXT
var _line := TextLine.new()
var _unit_line := TextLine.new()
# The width of the place of the value's text; the unit comes after it.
var _place := 0.0
var _unit_width := 0.0
var _right := false
# Whether a wider text is cut to the place: only a place of a sample can cut.
var _clipped := false


func _init(value: DebugPanelValue) -> void:
	super(value)
	_value = value
	_kind = DebugPanelValue.get_format_kind(value.format)
	_right = _kind == "n"
	_clipped = value.clip and not value.sample.is_empty()
	_line.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS


func measure(look: Look) -> void:
	_line.width = -1.0
	look.shape(_line, _value.sample)
	_place = _line.get_line_width()
	look.shape(_line, _text)
	if _clipped:
		_line.width = _place
		_line.alignment = HORIZONTAL_ALIGNMENT_RIGHT if _right else HORIZONTAL_ALIGNMENT_LEFT
	else:
		_place = maxf(_place, _line.get_line_width())
	_unit_width = 0.0
	if not _value.unit.is_empty():
		look.shape(_unit_line, _value.unit)
		_unit_width = roundf(0.3 * look.em) + _unit_line.get_line_width()
	width = _place + _unit_width


func update(data: Variant, look: Look) -> int:
	var value: Variant = DebugPanelCell.read(data, parts)
	var text := _value.format_of_kind(value, _kind)
	var new_color: Color = _value.colors.get(text, look.get_tone_color(_value.get_tone(value)))
	if text == _text and new_color == color:
		return SAME
	var found := REDRAW
	color = new_color
	if text != _text:
		_text = text
		_right = _kind == "n" or DebugPanelCell.is_number(value)
		look.shape(_line, text)
		if _clipped:
			_line.alignment = HORIZONTAL_ALIGNMENT_RIGHT if _right else HORIZONTAL_ALIGNMENT_LEFT
		elif _line.get_line_width() > _place:
			_place = _line.get_line_width()
			width = _place + _unit_width
			found |= WIDER
	return found


func draw(canvas: CanvasItem, position: Vector2, look: Look) -> void:
	draw_colored(canvas, position, look, color)


## Draws the value as [method draw] does, in [param text_color].
func draw_colored(canvas: CanvasItem, position: Vector2, look: Look, text_color: Color) -> void:
	var shift := _place - _line.get_line_width() if _right and not _clipped else 0.0
	look.draw_line(canvas, _line, position + Vector2(roundf(shift), 0.0), text_color)
	if _unit_width > 0.0:
		look.draw_line(canvas, _unit_line, position + Vector2(width - _unit_line.get_line_width(), 0.0),
				look.style.label_color)
