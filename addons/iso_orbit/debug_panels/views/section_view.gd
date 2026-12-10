extends "widget_view.gd"
## What shows a [DebugPanelSection] on one panel: its title, its labels in a column and its cells in columns as wide
## as their widest cell.

const CellViews := preload("cell_views.gd")
const ValueView := preload("value_view.gd")

var _title := ""
var _title_line := TextLine.new()
# A label line for each row, null for a row without a label.
var _labels: Array[TextLine] = []
var _label_texts := PackedStringArray()
# The views of the cells of each row.
var _cells: Array[Array] = []
var _label_width := 0.0
# The width of each column of cells.
var _columns := PackedFloat32Array()


func _init(section: DebugPanelSection) -> void:
	_title = section.title
	for row in section.rows:
		if row == null:
			continue
		_label_texts.append(row.label)
		_labels.append(TextLine.new() if not row.label.is_empty() else null)
		var views := []
		for cell in row.cells:
			var view := CellViews.make(cell)
			if view != null:
				views.append(view)
		_cells.append(views)


func measure(look: Look) -> void:
	if not _title.is_empty():
		look.shape(_title_line, _title)
	_label_width = 0.0
	for index in _labels.size():
		if _labels[index] != null:
			look.shape(_labels[index], _label_texts[index])
			_label_width = maxf(_label_width, _labels[index].get_line_width())
	for views in _cells:
		for view: CellView in views:
			view.measure(look)
	_arrange(look)


func update(data: Variant, look: Look) -> int:
	var found := CellView.SAME
	for views in _cells:
		for view: CellView in views:
			found |= view.update(data, look)
	if found & CellView.GREW:
		_arrange(look)
	return found


func preview(look: Look) -> void:
	for views in _cells:
		for view: CellView in views:
			view.preview(look)
	_arrange(look)


func draw(canvas: CanvasItem, position: Vector2, look: Look) -> void:
	var top := position.y
	if not _title.is_empty():
		look.draw_line(canvas, _title_line, Vector2(position.x, top), look.style.title_color)
		top += look.line_height
	var start := position.x + _get_cells_offset(look)
	for index in _cells.size():
		if _labels[index] != null:
			look.draw_line(canvas, _labels[index], Vector2(position.x, top), look.style.label_color)
		var left := start
		var column := 0
		for view: CellView in _cells[index]:
			view.draw(canvas, Vector2(left, top), look)
			left += _columns[column] + look.gap
			column += 1
		top += look.line_height


# Where the first column of cells starts: after the labels and a gap, if there are labels.
func _get_cells_offset(look: Look) -> float:
	return _label_width + look.gap if _label_width > 0.0 else 0.0


# Sets the widths of the columns and the size of the section from the measured cells. The values of a column first
# take the widest place and unit room among them, so that their numbers and units line up.
func _arrange(look: Look) -> void:
	var rooms := {}
	for views in _cells:
		for column in views.size():
			var value := views[column] as ValueView
			if value != null:
				var room: Vector2 = rooms.get(column, Vector2.ZERO)
				rooms[column] = room.max(Vector2(value.get_place(), value.get_unit_room()))
	for views in _cells:
		for column in views.size():
			var value := views[column] as ValueView
			if value != null:
				value.align(rooms[column].x, rooms[column].y)
	_columns.clear()
	for views in _cells:
		for column in views.size():
			var cell_width: float = views[column].width
			if column < _columns.size():
				_columns[column] = maxf(_columns[column], cell_width)
			else:
				_columns.append(cell_width)
	var width := _get_cells_offset(look)
	for column in _columns.size():
		width += _columns[column] + (look.gap if column > 0 else 0.0)
	if not _title.is_empty():
		width = maxf(width, _title_line.get_line_width())
	var lines := _cells.size() + (0 if _title.is_empty() else 1)
	size = Vector2(ceilf(width), lines * look.line_height)
