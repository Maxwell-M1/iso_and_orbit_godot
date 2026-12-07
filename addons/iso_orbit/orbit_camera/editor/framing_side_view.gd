@tool
extends Control
## The side view of the framing editor, in the vertical plane the camera looks along: the target and the point the
## camera looks at, the path of the camera over all heights, the camera at the current height with its line of sight,
## and the top and bottom edges of its frame down to the ground, which mark the ground in view.

const FramingPose := preload("framing_pose.gd")

# How many poses the path of the camera is drawn with.
const _STEPS := 50

## The pose of the camera at a zoom (0 to 1): a Callable that returns a FramingPose.
var pose_at := Callable()
## The zoom of the camera drawn.
var zoom := 0.5
## Where the camera looks, above the target's origin, in meters.
var focus_height := 1.2
var sight_color := Color.WHITE
var ground_color := Color.WHITE
## The scale of the editor's interface.
var interface_scale := 1.0

# The drawing: the target's origin on the control and pixels per meter.
var _origin := Vector2.ZERO
var _pixels_per_meter := 1.0


func _draw() -> void:
	if not pose_at.is_valid() or size.x < 4.0 or size.y < 4.0:
		return
	var font := get_theme_font(&"font", &"Label")
	var font_size := get_theme_font_size(&"font_size", &"Label")
	var ink := get_theme_color(&"font_color", &"Label")
	var faint := Color(ink, 0.6)
	var unit := interface_scale
	var path := PackedVector2Array()
	var farthest_back := 1.0
	var highest := focus_height + 1.0
	var farthest_ahead := 20.0
	for step in _STEPS + 1:
		var along: FramingPose = pose_at.call(float(step) / _STEPS)
		path.append(Vector2(-along.back, along.height))
		farthest_back = maxf(farthest_back, along.back)
		highest = maxf(highest, along.height)
		if not is_inf(along.ahead):
			farthest_ahead = maxf(farthest_ahead, along.ahead)
	var left := -farthest_back - 2.0
	# Up to 50 m ahead: near the horizon the ground in view runs to hundreds of meters, and the camera and the target
	# would shrink to dots.
	var right := clampf(farthest_ahead * 1.15, 25.0, 50.0)
	var margin := font_size * 1.6
	var room := size.y - margin * 2.0
	_pixels_per_meter = minf(size.x / (right - left), room / (highest + 1.0))
	# Centered in the height the drawing leaves free; one scale for both axes, so the angles are true.
	_origin = Vector2(-left * _pixels_per_meter, size.y - margin - (room - (highest + 1.0) * _pixels_per_meter) / 2.0)
	draw_rect(Rect2(Vector2.ZERO, size), Color(ink, 0.04))

	# The ground with a mark every 10 m, or every 20 or 50 m when the labels would run into each other.
	draw_line(_at(Vector2(left, 0.0)), _at(Vector2(right, 0.0)), Color(ink, 0.5), 1.5 * unit)
	var label_width := font.get_string_size("−10 m", HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x + 8.0 * unit
	var spacing := 10.0
	for wider: float in [20.0, 50.0]:
		if spacing * _pixels_per_meter < label_width:
			spacing = wider
	var meters := ceilf(left / spacing) * spacing
	while meters <= right:
		var mark := _at(Vector2(meters, 0.0))
		draw_line(mark, mark + Vector2(0.0, 4.0 * unit), Color(ink, 0.5), 1.0 * unit)
		_text(font, font_size, mark + Vector2(0.0, font_size + 4.0 * unit), ("%d m" % meters).replace("-", "−"),
				HORIZONTAL_ALIGNMENT_CENTER, faint)
		meters += spacing
	# The path of the camera, dashed, from the bottom (zoom 0) to the top (zoom 1).
	for index in path.size() - 1:
		if index % 2 == 0:
			draw_line(_at(path[index]), _at(path[index + 1]), Color(ink, 0.35), 1.5 * unit, true)
	_text(font, font_size, _at(path[path.size() - 1]) + Vector2(-8.0 * unit, 4.0), "top", HORIZONTAL_ALIGNMENT_RIGHT,
			faint)

	var pose: FramingPose = pose_at.call(zoom)
	var camera := Vector2(-pose.back, pose.height)
	var down := -pose.pitch
	# The frame: from the camera to the ground under its bottom edge, along the ground and back up its top edge.
	var near := Vector2(pose.near, 0.0)
	var far := Vector2(pose.ahead, 0.0)
	var frame := PackedVector2Array([_at(camera), _at(near)])
	if is_inf(pose.ahead) or pose.ahead > right:
		# The top edge leaves the drawing on the right, above the ground.
		far = Vector2(right, pose.height - (right + pose.back) * tan(pose.top_angle))
		frame.append(_at(Vector2(right, 0.0)))
	frame.append(_at(far))
	draw_colored_polygon(frame, Color(ground_color, 0.15))
	draw_line(_at(camera), _at(near), ground_color, 1.5 * unit, true)
	draw_line(_at(camera), _at(far), ground_color, 1.5 * unit, true)
	var ground_end := minf(pose.ahead, right)
	draw_line(_at(Vector2(maxf(pose.near, left), 0.0)), _at(Vector2(ground_end, 0.0)), ground_color, 5.0 * unit)
	# The line of sight, through the point the camera looks at down to the ground.
	var sight_end := Vector2(-pose.back + pose.height / tan(down), 0.0)
	draw_dashed_line(_at(camera), _at(sight_end), sight_color, 1.5 * unit, 6.0 * unit)
	# The target, 1.8 m tall, and the point the camera looks at.
	draw_rect(Rect2(_at(Vector2(-0.3, 1.8)), Vector2(0.6, 1.8) * _pixels_per_meter), Color(ink, 0.45))
	draw_circle(_at(Vector2(0.0, focus_height)), 4.0 * unit, sight_color)
	# The camera, turned along its line of sight.
	draw_set_transform(_at(camera), down)
	draw_rect(Rect2(Vector2(-12.0, -6.0) * unit, Vector2(14.0, 12.0) * unit), sight_color)
	draw_colored_polygon(PackedVector2Array([Vector2(2.0, -4.0) * unit, Vector2(9.0, -7.0) * unit,
			Vector2(9.0, 7.0) * unit, Vector2(2.0, 4.0) * unit]), sight_color)
	draw_set_transform(Vector2.ZERO)
	_text(font, font_size, _at(camera) + Vector2(14.0, -10.0) * unit,
			"%s°, %.1f m" % [String.num(rad_to_deg(pose.pitch), 1).replace("-", "−"), pose.distance],
			HORIZONTAL_ALIGNMENT_LEFT, ink)
	var ground_label := "top edge over the horizon →"
	if not is_inf(pose.ahead):
		ground_label = "ground in view %.1f m ahead%s" % [pose.ahead, " →" if pose.ahead > right else ""]
	# In the top right corner, above the drawing: on the ground the label covered the marks and the frame.
	_text(font, font_size, Vector2(size.x - 4.0 * unit, font_size + 2.0 * unit), ground_label,
			HORIZONTAL_ALIGNMENT_RIGHT, ink)


## The point of the control for the point [param world] of the view (meters: x ahead of the target, y up).
func _at(world: Vector2) -> Vector2:
	return _origin + Vector2(world.x, -world.y) * _pixels_per_meter


func _text(font: Font, font_size: int, at: Vector2, text: String, alignment: HorizontalAlignment,
		text_color: Color) -> void:
	var width := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	var x := at.x
	if alignment == HORIZONTAL_ALIGNMENT_RIGHT:
		x -= width
	elif alignment == HORIZONTAL_ALIGNMENT_CENTER:
		x -= width / 2.0
	draw_string(font, Vector2(clampf(x, 0.0, maxf(size.x - width, 0.0)), at.y), text, HORIZONTAL_ALIGNMENT_LEFT, -1,
			font_size, text_color)
