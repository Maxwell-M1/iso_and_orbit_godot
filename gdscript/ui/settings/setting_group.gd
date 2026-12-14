@tool
class_name SettingGroup
extends VBoxContainer
## A compact frame for related settings. Use the SettingsList theme variation inside a TabPage.
## The first row doubles as the caption. It can be a label, a switch or a row starting with a label.
## The frame occupies the existing page margins and row spacing, so it adds no height or focus stops.


func _notification(what: int) -> void:
	if what == NOTIFICATION_SORT_CHILDREN:
		queue_redraw()
	elif what == NOTIFICATION_CHILD_ORDER_CHANGED and Engine.is_editor_hint() and is_inside_tree():
		update_configuration_warnings()


func _header() -> Control:
	if get_child_count() == 0:
		return null
	var first := get_child(0)
	if first is Label or first is CheckButton:
		return first
	if first is HBoxContainer and first.get_child_count() >= 2 \
			and first.get_child(0) is Label and first.get_child(1) is Control:
		return first
	return null


func _get_configuration_warnings() -> PackedStringArray:
	if _header() == null:
		return ["Start the group with a Label, a CheckButton or a labelled settings row."]
	return []


func _draw() -> void:
	var header := _header()
	if header == null or not header.visible:
		return
	var rtl := is_layout_rtl()
	var gap := float(get_theme_constant(&"separation"))
	var top := header.get_rect().get_center().y
	var bottom := size.y + gap * 0.5
	var left := -gap
	var right := size.x + gap
	var caption_end := header.get_minimum_size().x
	var field_start := size.x
	if header is CheckButton:
		var icon := header.get_theme_icon(&"checked").get_width()
		caption_end -= icon + header.get_theme_constant(&"h_separation")
		field_start -= icon + header.get_theme_stylebox(&"normal").get_margin(SIDE_RIGHT)
	elif header is HBoxContainer:
		var label := header.get_child(0) as Label
		var field := header.get_child(1) as Control
		caption_end = label.get_minimum_size().x
		field_start = size.x - field.get_rect().end.x if rtl else field.position.x
	if rtl:
		draw_set_transform(Vector2(size.x, 0), 0.0, Vector2(-1, 1))
	var color := get_theme_color(&"font_color", &"HintLabel")
	color.a *= 0.42
	var radius := minf(4.0, gap * 0.5)
	var frame := PackedVector2Array([
		Vector2(0, top), Vector2(left + radius, top), Vector2(left, top + radius),
		Vector2(left, bottom - radius), Vector2(left + radius, bottom),
		Vector2(right - radius, bottom), Vector2(right, bottom - radius),
		Vector2(right, top + radius), Vector2(right - radius, top), Vector2(size.x, top),
	])
	draw_polyline(frame, color, 1.3, true)
	var start := caption_end + gap
	var end := field_start - gap if not header is Label else size.x
	if end > start:
		draw_line(Vector2(start, top), Vector2(end, top), color, 1.3, true)
