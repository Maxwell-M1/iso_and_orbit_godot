extends "widget_view.gd"
## What shows a [DebugPanelTable] on one panel: its title, the titles of its columns, a row for each element of its
## array up to [member DebugPanelTable.max_rows] and a line for the elements left out, or the text of an empty table.
## It keeps the height of the most rows it has shown: rows that go leave their lines empty.

const CellViews := preload("cell_views.gd")
## How many rows of samples a preview of the table shows.
const PREVIEW_ROWS := 3

var _table: DebugPanelTable
var _title_line := TextLine.new()
var _headers: Array[TextLine] = []
var _empty_line := TextLine.new()
var _more_line := TextLine.new()
var _more := 0
# The views of the cells of each row made so far, null for a column without a cell; the first _shown have data.
var _rows: Array[Array] = []
var _shown := 0
# The most lines of rows shown since the table was laid out, the line of the elements left out included.
var _most := 1
var _columns := PackedFloat32Array()


func _init(table: DebugPanelTable) -> void:
	_table = table
	for column in table.columns:
		_headers.append(TextLine.new())


func measure(look: Look) -> void:
	look.shape(_title_line, _table.title)
	look.shape(_empty_line, _table.empty_text)
	look.shape(_more_line, _more_text())
	for index in _headers.size():
		var column := _table.columns[index]
		look.shape(_headers[index], column.title if column != null else "")
	_rows.clear()
	_shown = 0
	_most = 1
	size = Vector2.ZERO
	_arrange(look)


func update(data: Variant, look: Look) -> int:
	var count: int = data.size() if typeof(data) >= TYPE_ARRAY else 0
	var shown := mini(count, _table.max_rows)
	var found := CellView.SAME
	while _rows.size() < shown:
		var views := []
		for column in _table.columns:
			var view: CellView = CellViews.make(column.cell) if column != null else null
			if view != null:
				view.measure(look)
			views.append(view)
		_rows.append(views)
		found |= CellView.GREW
	if shown != _shown:
		_shown = shown
		found |= CellView.REDRAW
	for row in shown:
		for view: CellView in _rows[row]:
			if view != null:
				found |= view.update(data[row], look)
	if count - shown != _more:
		_more = count - shown
		look.shape(_more_line, _more_text())
		found |= CellView.REDRAW | CellView.GREW
	var lines := maxi(shown + (1 if _more > 0 else 0), 1)
	if lines > _most:
		_most = lines
		found |= CellView.GREW
	if found & CellView.GREW:
		_arrange(look)
	return found


# Rows of samples, as many as PREVIEW_ROWS within the table's limit.
func preview(look: Look) -> void:
	var rows := mini(PREVIEW_ROWS, _table.max_rows)
	update([], look)
	while _rows.size() < rows:
		var views := []
		for column in _table.columns:
			var view: CellView = CellViews.make(column.cell) if column != null else null
			if view != null:
				view.measure(look)
			views.append(view)
		_rows.append(views)
	for row in rows:
		for view: CellView in _rows[row]:
			if view != null:
				view.preview(look)
	_shown = rows
	_most = maxi(_most, rows)
	_arrange(look)


func draw(canvas: CanvasItem, position: Vector2, look: Look) -> void:
	var top := position.y
	if not _table.title.is_empty():
		look.draw_line(canvas, _title_line, Vector2(position.x, top), look.style.title_color)
		top += look.line_height
	var left := position.x
	for index in _headers.size():
		look.draw_line(canvas, _headers[index], Vector2(left, top), look.style.label_color)
		left += _columns[index] + look.gap
	top += look.line_height
	if _shown == 0 and _more == 0:
		look.draw_line(canvas, _empty_line, Vector2(position.x, top), look.style.label_color)
		return
	for row in _shown:
		left = position.x
		for index in _rows[row].size():
			var view: CellView = _rows[row][index]
			if view != null:
				view.draw(canvas, Vector2(left, top), look)
			left += _columns[index] + look.gap
		top += look.line_height
	if _more > 0:
		look.draw_line(canvas, _more_line, Vector2(position.x, top), look.style.label_color)


func _more_text() -> String:
	return "+%d more" % _more if _more > 0 else ""


# Sets the widths of the columns from their titles and cells, and the size of the table.
func _arrange(look: Look) -> void:
	_columns.resize(_headers.size())
	for index in _headers.size():
		_columns[index] = _headers[index].get_line_width()
	for views in _rows:
		for index in views.size():
			if views[index] != null:
				_columns[index] = maxf(_columns[index], views[index].width)
	var width := 0.0
	for index in _columns.size():
		width += _columns[index] + (look.gap if index > 0 else 0.0)
	width = maxf(width, maxf(_empty_line.get_line_width(), _more_line.get_line_width()))
	if not _table.title.is_empty():
		width = maxf(width, _title_line.get_line_width())
	var lines := 1 + _most + (0 if _table.title.is_empty() else 1)
	# Never narrower than before while shown: the text of the elements left out may get shorter.
	size = Vector2(maxf(size.x, ceilf(width)), maxf(size.y, lines * look.line_height))
