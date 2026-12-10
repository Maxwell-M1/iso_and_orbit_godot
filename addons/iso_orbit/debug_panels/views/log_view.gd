extends "widget_view.gd"
## What shows a [DebugPanelLog] on one panel: its title and its last lines, each cut to the block's width.

var _log: DebugPanelLog
var _title_line := TextLine.new()
var _lines: Array[TextLine] = []
var _texts := PackedStringArray()


func _init(widget: DebugPanelLog) -> void:
	_log = widget
	for index in widget.lines:
		var line := TextLine.new()
		line.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		_lines.append(line)
	_texts.resize(widget.lines)


func measure(look: Look) -> void:
	look.shape(_title_line, _log.title)
	var width := roundf(_log.length * look.em)
	for index in _lines.size():
		_lines[index].width = width
		look.shape(_lines[index], _texts[index])
	var lines := _lines.size() + (0 if _log.title.is_empty() else 1)
	size = Vector2(ceilf(maxf(width, _title_line.get_line_width())), lines * look.line_height)


func update(data: Variant, look: Look) -> int:
	var all := PackedStringArray()
	if typeof(data) == TYPE_STRING or typeof(data) == TYPE_STRING_NAME:
		all = String(data).split("\n", false)
	elif typeof(data) >= TYPE_ARRAY:
		for item: Variant in data:
			all.append(str(item))
	var found := CellView.SAME
	var start := all.size() - _lines.size()
	for index in _lines.size():
		var text := all[start + index] if start + index >= 0 else ""
		if text != _texts[index]:
			_texts[index] = text
			look.shape(_lines[index], text)
			found = CellView.REDRAW
	return found


# Numbered lines.
func preview(look: Look) -> void:
	for index in _lines.size():
		_texts[index] = "log line %d" % (index + 1)
		look.shape(_lines[index], _texts[index])


func draw(canvas: CanvasItem, position: Vector2, look: Look) -> void:
	var top := position.y
	if not _log.title.is_empty():
		look.draw_line(canvas, _title_line, Vector2(position.x, top), look.style.title_color)
		top += look.line_height
	for line in _lines:
		look.draw_line(canvas, line, Vector2(position.x, top), look.style.text_color)
		top += look.line_height
