extends "widget_view.gd"
## What shows a [DebugPanelGraph] on one panel: its title and value on one line, the graph below them with the number
## at its top, the limits of a judged value across it and the line through the last values.

const ValueView := preload("value_view.gd")
## How far above the largest value shown the top of a graph without a [member DebugPanelGraph.max_value] is at
## least, as a share of the range: a steady line stays clear of the top edge.
const HEADROOM := 1.1

var _graph: DebugPanelGraph
var _title_line := TextLine.new()
var _value: ValueView
var _kind := ""
# The last values, oldest first from _next; NAN for an unknown one.
var _values := PackedFloat32Array()
var _next := 0
var _count := 0
var _top_line := TextLine.new()
var _top_text := ""
var _top := 1.0


func _init(graph: DebugPanelGraph) -> void:
	_graph = graph
	if graph.value != null:
		_value = ValueView.new(graph.value)
		_kind = DebugPanelValue.get_format_kind(graph.value.format)
	_values.resize(maxi(graph.samples, 2))
	_values.fill(NAN)


func measure(look: Look) -> void:
	look.shape(_title_line, _graph.title)
	if _value != null:
		_value.measure(look)
	look.shape(_top_line, _top_text)
	_arrange(look)


func update(data: Variant, look: Look) -> int:
	var found := CellView.REDRAW
	var number := NAN
	if _value != null:
		found |= _value.update(data, look)
		var read: Variant = DebugPanelCell.read(data, _value.parts)
		if DebugPanelCell.is_number(read) and _graph.value.get_tone(read) != DebugPanelCell.Tone.UNKNOWN:
			number = float(read)
	_values[_next] = number
	_next = (_next + 1) % _values.size()
	_count = mini(_count + 1, _values.size())
	_top = _get_top()
	var text := _graph.value.format_of_kind(_top, _kind) if _value != null else ""
	if text != _top_text:
		_top_text = text
		look.shape(_top_line, text)
	if found & CellView.GREW:
		_arrange(look)
	return found


# The value's sample, and a wave across the middle of the graph's range.
func preview(look: Look) -> void:
	if _value != null:
		_value.preview(look)
	var low := _graph.min_value
	var high := _graph.max_value if _graph.max_value > low else low + 1.0
	for index in _values.size():
		_values[index] = low + (high - low) * (0.45 + 0.25 * sin(index * 0.3))
	_next = 0
	_count = _values.size()
	_top = high
	_top_text = ""
	look.shape(_top_line, "")
	_arrange(look)


func draw(canvas: CanvasItem, position: Vector2, look: Look) -> void:
	var left := position.x
	if not _graph.title.is_empty():
		look.draw_line(canvas, _title_line, position, look.style.title_color)
		left += _title_line.get_line_width() + look.gap
	if _value != null:
		_value.draw(canvas, Vector2(left, position.y), look)
	var plot := Rect2(position + Vector2(0.0, look.line_height),
			Vector2(roundf(_graph.length * look.em), roundf(_graph.height * look.em)))
	canvas.draw_rect(plot, look.style.track_color)
	var thickness := maxf(1.0, roundf(0.15 * look.em))
	if _value != null and _graph.value.judge != DebugPanelCell.Judge.NONE:
		var limits := [[_graph.value.warn_at, look.style.warn_color], [_graph.value.bad_at, look.style.bad_color]]
		for limit: Array in limits:
			var y := _get_y(limit[0], plot)
			if y > plot.position.y and y < plot.end.y:
				var tint: Color = limit[1]
				canvas.draw_line(Vector2(plot.position.x, y), Vector2(plot.end.x, y), Color(tint, 0.5),
						thickness * 0.5)
	var step := plot.size.x / (_values.size() - 1)
	var points := PackedVector2Array()
	var color := _value.color if _value != null else look.style.title_color
	for index in _count:
		var value := _values[(_next - _count + index + _values.size()) % _values.size()]
		if is_nan(value):
			_draw_points(canvas, points, color, thickness)
			points.clear()
			continue
		points.append(Vector2(plot.end.x - (_count - 1 - index) * step, _get_y(value, plot)))
	_draw_points(canvas, points, color, thickness)
	if not _top_text.is_empty():
		look.draw_line(canvas, _top_line, plot.position + Vector2(roundf(0.2 * look.em), 0.0), look.style.label_color)


# Where [param value] is on [param plot], kept within it.
func _get_y(value: float, plot: Rect2) -> float:
	var share := clampf((value - _graph.min_value) / maxf(_top - _graph.min_value, 0.000001), 0.0, 1.0)
	return roundf(plot.end.y - share * plot.size.y)


# The number at the top: the graph's own, or the largest value it shows.
func _get_top() -> float:
	var low := _graph.min_value
	if _graph.max_value > low:
		return _graph.max_value
	var top := low
	for value in _values:
		if not is_nan(value):
			top = maxf(top, value)
	return low + get_round_above((top - low) * HEADROOM)


## The smallest of 1, 2, 2.5 and 5 times a power of ten that is [param span] or more; 1 for a span of zero or less.
static func get_round_above(span: float) -> float:
	if span <= 0.0:
		return 1.0
	var power := pow(10.0, floorf(log(span) / log(10.0)))
	for step: float in [1.0, 2.0, 2.5, 5.0]:
		if step * power >= span:
			return step * power
	return 10.0 * power


static func _draw_points(canvas: CanvasItem, points: PackedVector2Array, color: Color, thickness: float) -> void:
	if points.size() == 1:
		canvas.draw_rect(Rect2(points[0] - Vector2.ONE * thickness * 0.5, Vector2.ONE * thickness), color)
	elif points.size() > 1:
		canvas.draw_polyline(points, color, thickness, true)


func _arrange(look: Look) -> void:
	var header := _title_line.get_line_width() + look.gap if not _graph.title.is_empty() else 0.0
	if _value != null:
		header += _value.width
	size = Vector2(ceilf(maxf(roundf(_graph.length * look.em), header)),
			look.line_height + roundf(_graph.height * look.em))
