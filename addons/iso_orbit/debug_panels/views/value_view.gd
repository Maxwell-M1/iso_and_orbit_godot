extends "cell_view.gd"
## What shows a [DebugPanelValue] on one panel: its text in a place as wide as its sample, the unit after it.

## The color of the text now, also for the chip around it.
var color := Color.WHITE

var _value: DebugPanelValue
var _kind := ""
var _text := DebugPanelCell.UNKNOWN_TEXT
var _line := TextLine.new()
var _unit_line := TextLine.new()
# The width of the place of the value's text; the unit comes after it, a gap apart, in a room of _unit_width.
var _place := 0.0
var _unit_width := 0.0
var _unit_gap := 0.0
var _right := false
# Whether a number may stand at the right end of its place: in columns, not in chips.
var _right_numbers := true
# Whether a wider text is cut to the place: only a place of a sample can cut.
var _clipped := false


## A view of [param value]; [param right_numbers] false puts its numbers at the left of their place, after the words
## of the format, as in a chip.
func _init(value: DebugPanelValue, right_numbers := true) -> void:
	super(value)
	_value = value
	_right_numbers = right_numbers
	_kind = DebugPanelValue.get_format_kind(value.format)
	_right = right_numbers and _kind == "n"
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
	_unit_gap = 0.0
	if not _value.unit.is_empty():
		look.shape(_unit_line, _value.unit)
		_unit_gap = roundf(0.3 * look.em)
		_unit_width = _unit_gap + _unit_line.get_line_width()
	width = _place + _unit_width


## The width of the place of the value's text, its unit not included.
func get_place() -> float:
	return _place


## The room of the unit after the place, the gap before it included; zero without a unit.
func get_unit_room() -> float:
	return _unit_width


## Widens the place and the room of the unit to those of the other values of a column, so that the numbers of the
## column end at one place and their units start at one place.
func align(place: float, unit_room: float) -> void:
	_place = maxf(_place, place)
	_unit_width = maxf(_unit_width, unit_room)
	if _clipped:
		_line.width = _place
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
		_right = _right_numbers and (_kind == "n" or DebugPanelCell.is_number(value))
		look.shape(_line, text)
		if _clipped:
			_line.alignment = HORIZONTAL_ALIGNMENT_RIGHT if _right else HORIZONTAL_ALIGNMENT_LEFT
		elif _line.get_line_width() > _place:
			_place = _line.get_line_width()
			width = _place + _unit_width
			found |= GREW
	return found


func preview(look: Look) -> void:
	var text := _value.sample if not _value.sample.is_empty() else DebugPanelCell.UNKNOWN_TEXT
	color = look.style.text_color
	_right = _right_numbers and _kind == "n"
	_text = text
	look.shape(_line, text)
	if _clipped:
		_line.alignment = HORIZONTAL_ALIGNMENT_RIGHT if _right else HORIZONTAL_ALIGNMENT_LEFT
	else:
		_place = maxf(_place, _line.get_line_width())
		width = _place + _unit_width


func draw(canvas: CanvasItem, position: Vector2, look: Look) -> void:
	draw_colored(canvas, position, look, color)


## Draws the value as [method draw] does, in [param text_color].
func draw_colored(canvas: CanvasItem, position: Vector2, look: Look, text_color: Color) -> void:
	var shift := _place - _line.get_line_width() if _right and not _clipped else 0.0
	look.draw_line(canvas, _line, position + Vector2(roundf(shift), 0.0), text_color)
	if _unit_width > 0.0:
		look.draw_line(canvas, _unit_line, position + Vector2(_place + _unit_gap, 0.0), look.style.label_color)
