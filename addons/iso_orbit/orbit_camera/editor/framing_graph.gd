@tool
extends Control
## One graph of the framing editor: a value over the path of the camera from the top (left, the zoom 1) down (right,
## the zoom 0). With a [member curve] to edit, its points are dragged, a double click adds one and a right click removes
## one (two stay at least). The end points move only up and down. A point that moves or comes in gets smooth tangents,
## the other points keep theirs.

## The points of [param curve] changed from [param before] to [param after], both in the curve's own storage form (its
## _data property), for one step of undo. The curve already holds [param after].
signal curve_edited(curve: Curve, before: Array, after: Array)

# How near to a point, in pixels at the editor scale 1, the mouse picks it.
const _PICK_RADIUS := 9.0
# How many steps the curves are drawn with, across the whole path.
const _STEPS := 200

## The name of the graph, drawn above it.
var title := ""
## The unit after the numbers of the scale, for example "°" or " m".
var unit := ""
## The value at the bottom of the graph.
var value_min := 0.0
## The value at the top of the graph.
var value_max := 1.0
## The values that get a grid line and a number.
var ticks := PackedFloat64Array()
## Shaded bands across the graph, each [from, to, label].
var bands: Array = []
## Dashed lines across the graph, each [value, label].
var marks: Array = []
## The color of the value and of the points.
var color := Color.WHITE
## The value at a zoom (0 to 1): what the graph shows. INF is drawn at the top, its stretch shaded and labeled with
## [member unbounded_label].
var sample := Callable()
## Another value at a zoom, drawn faint and dashed for comparison; not drawn when not set.
var reference := Callable()
## The label of the stretch where [member sample] is INF.
var unbounded_label := ""
## The curve whose points are edited here; empty: the graph only shows.
var curve: Curve
## The step of the values of points dragged or added.
var value_step := 0.1
## The zoom marked on the graph.
var zoom := 0.5
## The scale of the editor's interface.
var interface_scale := 1.0

var _dragged := -1
var _hovered := -1
var _before: Array = []


func _gui_input(event: InputEvent) -> void:
	if curve == null:
		return
	var button := event as InputEventMouseButton
	if button != null:
		_press(button)
		return
	var motion := event as InputEventMouseMotion
	if motion == null:
		return
	if _dragged >= 0:
		_move_point(_dragged, motion.position)
		accept_event()
		return
	var hovered := _point_at(motion.position)
	if hovered != _hovered:
		_hovered = hovered
		queue_redraw()


func _notification(what: int) -> void:
	if what == NOTIFICATION_MOUSE_EXIT and _hovered >= 0 and _dragged < 0:
		_hovered = -1
		queue_redraw()


func _press(button: InputEventMouseButton) -> void:
	if button.button_index == MOUSE_BUTTON_LEFT:
		if button.pressed and button.double_click:
			if _point_at(button.position) < 0 and _plot_rect().has_point(button.position):
				_before = _get_data()
				_hovered = _add_point(button.position)
				_finish()
			accept_event()
		elif button.pressed:
			_dragged = _point_at(button.position)
			if _dragged >= 0:
				_before = _get_data()
				accept_event()
		elif _dragged >= 0:
			_dragged = -1
			_finish()
			accept_event()
	elif button.button_index == MOUSE_BUTTON_RIGHT and button.pressed:
		var index := _point_at(button.position)
		if index >= 0 and curve.point_count > 2:
			_before = _get_data()
			curve.remove_point(index)
			_hovered = -1
			_finish()
			accept_event()


func _finish() -> void:
	var after := _get_data()
	if after != _before:
		curve_edited.emit(curve, _before, after)
	queue_redraw()


func _get_data() -> Array:
	return curve.get(&"_data")


## Moves the point [param index] to [param at]: an end point only up and down, the others also along the path, though
## never past their neighbors.
func _move_point(index: int, at: Vector2) -> void:
	var span := curve.max_domain - curve.min_domain
	var offset := curve.get_point_position(index).x
	if index > 0 and index < curve.point_count - 1:
		var gap := span * 0.01
		var lowest := curve.get_point_position(index - 1).x + gap
		var highest := curve.get_point_position(index + 1).x - gap
		offset = curve.min_domain + snappedf(_zoom_at(at.x), 0.005) * span
		offset = clampf(offset, lowest, highest) if lowest <= highest else (lowest + highest) / 2.0
	curve.set_point_value(index, _value_for(at.y))
	_dragged = curve.set_point_offset(index, offset)
	_smooth(_dragged)
	queue_redraw()


## Adds a point at [param at], unless a point stands at that place on the path. Returns its index or -1.
func _add_point(at: Vector2) -> int:
	var span := curve.max_domain - curve.min_domain
	var offset := curve.min_domain + snappedf(_zoom_at(at.x), 0.005) * span
	for index in curve.point_count:
		if absf(curve.get_point_position(index).x - offset) < span * 0.01:
			return -1
	var index := curve.add_point(Vector2(offset, _value_for(at.y)))
	_smooth(index)
	return index


## Gives the point [param index] smooth tangents: the same on both sides, from the slopes to its neighbors, flat at a
## peak or a valley, so the curve does not swing past its points.
func _smooth(index: int) -> void:
	var here := curve.get_point_position(index)
	var before_slope := NAN
	var after_slope := NAN
	if index > 0:
		var previous := curve.get_point_position(index - 1)
		before_slope = (here.y - previous.y) / (here.x - previous.x)
	if index < curve.point_count - 1:
		var next := curve.get_point_position(index + 1)
		after_slope = (next.y - here.y) / (next.x - here.x)
	var slope := 0.0
	if is_nan(before_slope):
		slope = 0.0 if is_nan(after_slope) else after_slope
	elif is_nan(after_slope):
		slope = before_slope
	elif before_slope * after_slope > 0.0:
		slope = 2.0 / (1.0 / before_slope + 1.0 / after_slope)
	curve.set_point_left_tangent(index, slope)
	curve.set_point_right_tangent(index, slope)


func _value_for(y: float) -> float:
	return clampf(snappedf(_value_at(y), value_step), curve.min_value, curve.max_value)


func _point_at(at: Vector2) -> int:
	var best := -1
	var best_distance := _PICK_RADIUS * interface_scale
	for index in curve.point_count:
		var distance := at.distance_to(_point_position(index))
		if distance <= best_distance:
			best = index
			best_distance = distance
	return best


func _point_position(index: int) -> Vector2:
	var point := curve.get_point_position(index)
	return Vector2(_x_of(inverse_lerp(curve.min_domain, curve.max_domain, point.x)), _y_of(point.y))


func _font_size() -> int:
	return get_theme_font_size(&"font_size", &"Label")


func _plot_rect() -> Rect2:
	var line := _font_size() + 4.0 * interface_scale
	var left := 46.0 * interface_scale
	var right := 10.0 * interface_scale
	return Rect2(left, line, size.x - left - right, size.y - line * 2.0)


func _x_of(at_zoom: float) -> float:
	var plot := _plot_rect()
	return plot.position.x + (1.0 - at_zoom) * plot.size.x


func _y_of(value: float) -> float:
	var plot := _plot_rect()
	return plot.end.y - inverse_lerp(value_min, value_max, clampf(value, value_min, value_max)) * plot.size.y


func _zoom_at(x: float) -> float:
	var plot := _plot_rect()
	return clampf(1.0 - (x - plot.position.x) / plot.size.x, 0.0, 1.0)


func _value_at(y: float) -> float:
	var plot := _plot_rect()
	return lerpf(value_min, value_max, (plot.end.y - y) / plot.size.y)


func _draw() -> void:
	var plot := _plot_rect()
	if plot.size.x < 2.0 or plot.size.y < 2.0 or not sample.is_valid():
		return
	var font := get_theme_font(&"font", &"Label")
	var font_size := _font_size()
	var ink := get_theme_color(&"font_color", &"Label")
	var faint := Color(ink, 0.6)
	draw_rect(plot, Color(ink, 0.04))
	var fitted_title := _fitted(font, font_size, title, size.x - plot.position.x)
	_text(font, font_size, Vector2(plot.position.x, font_size), fitted_title, HORIZONTAL_ALIGNMENT_LEFT, ink)
	for band: Array in bands:
		var top := _y_of(maxf(band[0], band[1]))
		var bottom := _y_of(minf(band[0], band[1]))
		draw_rect(Rect2(plot.position.x, top, plot.size.x, bottom - top), Color(ink, 0.08))
		_text(font, font_size, Vector2(plot.end.x - 4.0, (top + bottom + font_size * 0.7) / 2.0), band[2],
				HORIZONTAL_ALIGNMENT_RIGHT, faint)
	_draw_unbounded(font, font_size, plot, faint)
	for value: float in ticks:
		var y := _y_of(value)
		draw_line(Vector2(plot.position.x, y), Vector2(plot.end.x, y), Color(ink, 0.12))
		_text(font, font_size, Vector2(plot.position.x - 6.0 * interface_scale, y + font_size * 0.35),
				_number(value) + unit, HORIZONTAL_ALIGNMENT_RIGHT, faint)
	_draw_path_labels(font, font_size, faint)
	for mark: Array in marks:
		var y := _y_of(mark[0])
		draw_dashed_line(Vector2(plot.position.x, y), Vector2(plot.end.x, y), Color(ink, 0.45),
				1.5 * interface_scale, 6.0 * interface_scale)
		_text(font, font_size, Vector2(plot.end.x - 4.0, y - 4.0 * interface_scale), mark[1],
				HORIZONTAL_ALIGNMENT_RIGHT, faint)
	if reference.is_valid():
		for step in _STEPS:
			# Every other short stretch: a dashed line.
			if step % 8 < 4:
				var from := Vector2(_x_of(float(step) / _STEPS), _y_of(reference.call(float(step) / _STEPS)))
				var to := Vector2(_x_of(float(step + 1) / _STEPS), _y_of(reference.call(float(step + 1) / _STEPS)))
				draw_line(from, to, Color(ink, 0.45), 1.5 * interface_scale, true)
	var line := PackedVector2Array()
	for step in _STEPS + 1:
		var at_zoom := float(step) / _STEPS
		line.append(Vector2(_x_of(at_zoom), _y_of(sample.call(at_zoom))))
	draw_polyline(line, color, 2.5 * interface_scale, true)
	var marker := _x_of(zoom)
	draw_dashed_line(Vector2(marker, plot.position.y), Vector2(marker, plot.end.y), faint, 1.0 * interface_scale,
			3.0 * interface_scale)
	draw_circle(Vector2(marker, _y_of(sample.call(zoom))), 4.0 * interface_scale, ink)
	if curve != null:
		_draw_points(font, font_size, ink)


func _draw_points(font: Font, font_size: int, ink: Color) -> void:
	var shown := _dragged if _dragged >= 0 else _hovered
	for index in curve.point_count:
		var center := _point_position(index)
		var radius := (7.0 if index == shown else 5.0) * interface_scale
		draw_circle(center, radius + 1.5 * interface_scale, Color(0.0, 0.0, 0.0, 0.5))
		draw_circle(center, radius, color)
	if shown >= 0 and shown < curve.point_count:
		var point := curve.get_point_position(shown)
		var path_share := 1.0 - inverse_lerp(curve.min_domain, curve.max_domain, point.x)
		var label := "path %.2f: %s%s" % [path_share, _number(point.y, 1), unit]
		var at := _point_position(shown) + Vector2(0.0, -10.0 * interface_scale)
		var alignment := HORIZONTAL_ALIGNMENT_RIGHT if at.x > _plot_rect().get_center().x else HORIZONTAL_ALIGNMENT_LEFT
		_text(font, font_size, at, label, alignment, ink)


## Labels the path under the graph: its ends first, then the middle and the quarters, each only where it does not run
## into a label already drawn, so a narrow graph keeps fewer labels instead of overlapping ones.
func _draw_path_labels(font: Font, font_size: int, faint: Color) -> void:
	var taken: Array[Vector2] = []
	var gap := 8.0 * interface_scale
	for path_share: float in [0.0, 1.0, 0.5, 0.25, 0.75]:
		var label := "top" if path_share == 0.0 else ("bottom" if path_share == 1.0 else str(path_share))
		var width := font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
		var center := _x_of(1.0 - path_share)
		var left := clampf(center - width / 2.0, 0.0, maxf(size.x - width, 0.0))
		if path_share == 0.0:
			left = center
		elif path_share == 1.0:
			left = minf(center, size.x) - width
		var has_room := true
		for span in taken:
			if left < span.y + gap and left + width > span.x - gap:
				has_room = false
		if has_room:
			taken.append(Vector2(left, left + width))
			_text(font, font_size, Vector2(left, size.y - 3.0 * interface_scale), label, HORIZONTAL_ALIGNMENT_LEFT,
					faint)


## Shades the stretches of the path where the value is unbounded (INF) and labels the first one.
func _draw_unbounded(font: Font, font_size: int, plot: Rect2, faint: Color) -> void:
	var start := -1.0
	var labeled := false
	for step in _STEPS + 1:
		var at_zoom := float(step) / _STEPS
		var unbounded := is_inf(sample.call(at_zoom))
		if unbounded and start < 0.0:
			start = at_zoom
		if start >= 0.0 and (not unbounded or step == _STEPS):
			var end := at_zoom if not unbounded else 1.0
			var left := minf(_x_of(start), _x_of(end))
			var width := maxf(absf(_x_of(end) - _x_of(start)), 1.0)
			draw_rect(Rect2(left, plot.position.y, width, plot.size.y), Color(color, 0.12))
			if not labeled and not unbounded_label.is_empty():
				_text(font, font_size, Vector2(left + 4.0, plot.end.y - 4.0), unbounded_label,
						HORIZONTAL_ALIGNMENT_LEFT, faint)
				labeled = true
			start = -1.0


func _text(font: Font, font_size: int, at: Vector2, text: String, alignment: HorizontalAlignment,
		text_color: Color) -> void:
	var width := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	var x := at.x
	if alignment == HORIZONTAL_ALIGNMENT_RIGHT:
		x -= width
	elif alignment == HORIZONTAL_ALIGNMENT_CENTER:
		x -= width / 2.0
	# Kept inside the graph: a label near an edge moves in instead of being cut off.
	draw_string(font, Vector2(clampf(x, 0.0, maxf(size.x - width, 0.0)), at.y), text, HORIZONTAL_ALIGNMENT_LEFT, -1,
			font_size, text_color)


## [param text] shortened with an ellipsis to fit [param width] pixels.
static func _fitted(font: Font, font_size: int, text: String, width: float) -> String:
	var fitted := text
	while fitted.length() > 1 and font.get_string_size(fitted, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x > width:
		fitted = fitted.left(-2) + "…"
	return fitted


## [param value] with [param decimals] decimals and a true minus sign.
static func _number(value: float, decimals := 0) -> String:
	var rounded := snappedf(value, pow(10.0, -decimals))
	if is_zero_approx(rounded):
		rounded = 0.0
	return (("%." + str(decimals) + "f") % rounded).replace("-", "−")
