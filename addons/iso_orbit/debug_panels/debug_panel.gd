@tool
class_name DebugPanel
extends Control
## A debug panel over the game: the values of its data laid out by a [DebugPanelLayout] (sections of rows, chips,
## bars, graphs, tables, the last lines of a log) and drawn in a [DebugPanelStyle]. The data comes from a node
## ([member source_node], with or without [member source_method]), from the engine (frame rate, frame time, draw
## calls, memory) or from code ([method set_data]); each cell of the layout names where its value is in it, and each
## widget may name its own part of the data ([member DebugPanelWidget.path]).
## [br][br]
## The panel reads its data [member refresh_seconds] apart and draws again only when a text or a color has changed:
## in between it costs the game nothing. Every value has a place of a fixed width, so the panel keeps its size while
## its values change; a value wider than its place widens the panel until it is hidden. A hidden panel reads nothing.
## Its size is the size of its contents, in pixels of the screen set by the style: put it in a [DebugPanelDock],
## which keeps the panels of a game apart, or anchor it to a corner, with its grow direction away from the corner;
## a larger rectangle holds the contents on the side it grows from. It lets the mouse through and keeps working while
## the game is paused.
## [br][br]
## In the editor the panel shows its layout with the samples of its values ([method preview]), at the scale of the
## project's base window, and reads no data.

const Look := preload("views/look.gd")
const CellView := preload("views/cell_view.gd")
const WidgetView := preload("views/widget_view.gd")
const SectionView := preload("views/section_view.gd")
const ChipsView := preload("views/chips_view.gd")
const GraphView := preload("views/graph_view.gd")
const TableView := preload("views/table_view.gd")
const LogView := preload("views/log_view.gd")
## The group of the panels that show a preview in the editor: the editor plugin of the package previews them again
## after every edit, undo and redo.
const PREVIEW_GROUP := &"debug_panel_previews"
## The group of the docks of panels: a panel whose parent is in it shows [member dock_corner] in the Inspector.
const DOCK_GROUP := &"debug_panel_docks"

## Where the data of the panel comes from.
enum Source {
	## [member source_node]: what [member source_method] returns, or the node itself without a method.
	NODE,
	## The engine: [code]fps[/code] and [code]frame_ms[/code] over the time since the last refresh,
	## [code]frame_ms_max[/code], the longest frame among them while the panel is shown,
	## [code]process_ms[/code] and [code]physics_ms[/code] of the last frame, [code]draw_calls[/code],
	## [code]primitives[/code] and [code]objects_drawn[/code] of the last frame, [code]objects[/code],
	## [code]nodes[/code], [code]orphan_nodes[/code], [code]memory_mib[/code] and [code]video_mib[/code].
	ENGINE,
	## What the game gives to [method set_data].
	CODE,
}

## What the panel shows.
@export var layout: DebugPanelLayout:
	set(value):
		layout = value
		update_configuration_warnings()
		_relayout()
## How the panel looks; empty: the style of [constant DebugPanelStyle.DEFAULT_PATH], shared by all panels without
## a style of their own.
@export var style: DebugPanelStyle:
	set(value):
		style = value
		if is_node_ready():
			_watch_style()
			_relayout()
## Where the panel's data comes from.
@export var source := Source.NODE:
	set(value):
		source = value
		notify_property_list_changed()
		update_configuration_warnings()
## The node whose data the panel shows, for [constant NODE].
@export var source_node: Node:
	set(value):
		source_node = value
		update_configuration_warnings()
## The method of [member source_node] that returns the data, called without arguments at each refresh; empty: the
## data is the node itself, and the cells read its properties.
@export var source_method := &"":
	set(value):
		source_method = value
		update_configuration_warnings()
## How long apart the panel reads its data, in real time.
@export_range(0.05, 5.0, 0.05, "or_greater", "suffix:s") var refresh_seconds := 0.25
## The input action that shows and hides the panel; empty for none. Several panels may share one: the press goes on to
## the others.
@export_custom(PROPERTY_HINT_INPUT_NAME, "") var toggle_action := &"":
	set(value):
		toggle_action = value
		update_configuration_warnings()
		set_process_unhandled_input(toggle_action != &"" and not Engine.is_editor_hint())
## The corner of its dock the panel stands in, when its parent is a dock of panels.
@export var dock_corner := CORNER_TOP_RIGHT:
	set(value):
		dock_corner = value
		var dock := get_parent() as Container
		if dock != null and dock.is_in_group(DOCK_GROUP):
			dock.queue_sort()

var _look: Look
var _views: Array[WidgetView] = []
# The parts of the path of each view's widget.
var _view_parts: Array[PackedStringArray] = []
# The size of the contents in pixels of the screen.
var _content := Vector2.ZERO
# The screen pixels of one pixel of the canvas when the panel was laid out.
var _scale := 1.0
# Where the panel's corner was on the screen when it was drawn, less whole pixels: it is drawn on whole pixels.
var _drawn_fraction := Vector2.ZERO
var _next_refresh_usec := 0
var _watched_style: DebugPanelStyle
# The style of DEFAULT_PATH, held while the panel lives: every panel gets the same one from the resource cache.
var _shared_style: DebugPanelStyle
var _data: Variant
var _frames_at := 0
var _usec_at := 0
# When the last frame began, and the longest frame since the engine's values were read, for ENGINE.
var _frame_usec_at := 0
var _longest_frame_usec := 0
var _missing_method_reported := false


# In the editor the game's values are not set: the editor would save them into every scene with a panel. The panel
# joins the group of previews here, not in _ready: a script attached to a node that is ready already gets no _ready.
func _init() -> void:
	if Engine.is_editor_hint():
		add_to_group(PREVIEW_GROUP)
		return
	mouse_filter = MOUSE_FILTER_IGNORE
	process_mode = PROCESS_MODE_ALWAYS


func _ready() -> void:
	set_process_unhandled_input(toggle_action != &"" and not Engine.is_editor_hint())
	set_process(false)
	_watch_style()
	if Engine.is_editor_hint():
		preview()
		return
	_show()


func _notification(what: int) -> void:
	# Moved into a dock or out of one: the Inspector shows or hides the corner.
	if what == NOTIFICATION_PARENTED and Engine.is_editor_hint():
		notify_property_list_changed()
	if what == NOTIFICATION_VISIBILITY_CHANGED and is_node_ready() and not Engine.is_editor_hint():
		if is_visible_in_tree():
			_show()
		else:
			set_process(false)


func _unhandled_input(event: InputEvent) -> void:
	if InputMap.has_action(toggle_action) and event.is_action_pressed(toggle_action):
		visible = not visible


func _process(_delta: float) -> void:
	var now := Time.get_ticks_usec()
	if source == Source.ENGINE:
		if _frame_usec_at > 0:
			_longest_frame_usec = maxi(_longest_frame_usec, now - _frame_usec_at)
		_frame_usec_at = now
	if now >= _next_refresh_usec:
		refresh()


func _draw() -> void:
	if _look == null:
		return
	# Draws in pixels of the screen from a whole pixel: the text stays sharp at any scale of the canvas. The editor's
	# view may be zoomed, and its pixels are not the game's.
	var snap := Vector2.ZERO
	if not Engine.is_editor_hint():
		var origin := _get_screen_transform().origin
		_drawn_fraction = origin - origin.floor()
		snap = (origin.round() - origin) / _scale
	draw_set_transform(snap, 0.0, Vector2.ONE / _scale)
	var corner := _get_content_corner()
	if _look.background != null:
		draw_style_box(_look.background, Rect2(corner, _content))
	var top := corner.y + _look.padding
	for view in _views:
		view.draw(self, Vector2(corner.x + _look.padding, top), _look)
		top += view.size.y + _look.gap


func _get_minimum_size() -> Vector2:
	return _content / _scale


## Shows the layout with the samples of its values in place of data, as the editor shows it: each value as wide as
## its sample, bars half full, a wave in graphs, rows of samples in tables, numbered lines in logs. The next refresh
## shows the data again.
func preview() -> void:
	_rebuild()
	for view in _views:
		view.preview(_look)
	_measure_content()
	queue_redraw()


## Where the contents are drawn in the panel's rectangle, in its own units: on the side the panel grows from, in a
## rectangle larger than the contents.
func get_content_rect() -> Rect2:
	return Rect2(_get_content_corner() / _scale, _content / _scale)


## Reads the data now and draws what has changed; the next refresh comes [member refresh_seconds] later. A panel lays
## itself out again here when the scale of the screen has changed. In the editor it reads nothing.
func refresh() -> void:
	if Engine.is_editor_hint():
		return
	_next_refresh_usec = Time.get_ticks_usec() + roundi(refresh_seconds * 1_000_000.0)
	if _look == null or not is_equal_approx(_get_scale(), _scale):
		_rebuild()
	var data: Variant = _read_data()
	# The results of the methods that the widgets' paths call, once each in this refresh.
	var calls := {}
	var found := CellView.SAME
	for index in _views.size():
		found |= _views[index].update(DebugPanelCell.read(data, _view_parts[index], calls), _look)
	if found & CellView.GREW:
		_measure_content()
	var origin := _get_screen_transform().origin
	if found != CellView.SAME or not (origin - origin.floor()).is_equal_approx(_drawn_fraction):
		queue_redraw()


## Gives the panel its data, for [constant CODE]: any value the cells' paths read, usually a dictionary. It shows at
## the next refresh, or at once after [method refresh].
func set_data(data: Variant) -> void:
	_data = data


## The paths of the layout's values that find nothing in the data now, each after the path of its widget: such a value
## shows [constant DebugPanelCell.UNKNOWN_TEXT]. The columns of a table are read in its first row; a table without
## rows is not checked. The data is read as a refresh reads it. For checks of a layout against its data.
func get_missing_paths() -> PackedStringArray:
	var missing := PackedStringArray()
	if layout == null:
		return missing
	var data: Variant = _read_data()
	var calls := {}
	for widget in layout.widgets:
		if widget == null:
			continue
		var part: Variant = DebugPanelCell.read(data, widget.path.split("/", false), calls)
		if part == null:
			missing.append(widget.path)
			continue
		var cells: Array[DebugPanelCell] = []
		if widget is DebugPanelSection:
			for row in (widget as DebugPanelSection).rows:
				if row != null:
					cells.append_array(row.cells)
		elif widget is DebugPanelChips:
			cells.append_array((widget as DebugPanelChips).chips)
		elif widget is DebugPanelGraph:
			cells.append((widget as DebugPanelGraph).value)
		elif widget is DebugPanelTable:
			if typeof(part) < TYPE_ARRAY or part.size() == 0:
				continue
			part = part[0]
			for column in (widget as DebugPanelTable).columns:
				if column != null:
					cells.append(column.cell)
		for cell in cells:
			if cell != null and DebugPanelCell.read(part, cell.path.split("/", false), calls) == null:
				missing.append(cell.path if widget.path.is_empty() else "%s %s" % [widget.path, cell.path])
	return missing


## What the panel reads from the engine for [constant ENGINE]; the frame rate and time are over the frames since the
## last call of this panel.
func get_engine_facts() -> Dictionary:
	var frames := Engine.get_process_frames()
	var usec := Time.get_ticks_usec()
	var frame_ms := -1.0
	if frames > _frames_at and _usec_at > 0:
		frame_ms = (usec - _usec_at) / 1000.0 / (frames - _frames_at)
	elif Engine.get_frames_per_second() > 0.0:
		# No frame since the last call: the engine's count of the last second.
		frame_ms = 1000.0 / Engine.get_frames_per_second()
	_frames_at = frames
	_usec_at = usec
	var longest := _longest_frame_usec / 1000.0 if _longest_frame_usec > 0 else frame_ms
	_longest_frame_usec = 0
	return {
		"fps": 1000.0 / frame_ms if frame_ms > 0.0 else -1.0,
		"frame_ms": frame_ms,
		"frame_ms_max": longest,
		"process_ms": Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0,
		"physics_ms": Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0,
		"draw_calls": int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)),
		"primitives": int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)),
		"objects_drawn": int(Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME)),
		"objects": int(Performance.get_monitor(Performance.OBJECT_COUNT)),
		"nodes": int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)),
		"orphan_nodes": int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)),
		"memory_mib": Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0,
		"video_mib": Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0,
	}


func _get_configuration_warnings() -> PackedStringArray:
	var warnings := PackedStringArray()
	if layout == null:
		warnings.append("Assign a Layout: what the panel shows.")
	else:
		warnings.append_array(_get_layout_problems())
	if source == Source.NODE:
		if source_node == null:
			warnings.append("Assign a Source Node, or choose another Source.")
		elif source_method != &"" and not source_node.has_method(source_method):
			warnings.append("The Source Node has no method %s." % source_method)
	if toggle_action != &"" and not ProjectSettings.has_setting("input/" + toggle_action):
		warnings.append("The Toggle Action %s is not in the Input Map." % toggle_action)
	return warnings


func _validate_property(property: Dictionary) -> void:
	if property.name in [&"source_node", &"source_method"] and source != Source.NODE:
		property.usage &= ~PROPERTY_USAGE_EDITOR
	if property.name == &"dock_corner" and not (get_parent() != null and get_parent().is_in_group(DOCK_GROUP)):
		property.usage &= ~PROPERTY_USAGE_EDITOR


# Formats of the layout's values that the % operator cannot use.
func _get_layout_problems() -> PackedStringArray:
	var problems := PackedStringArray()
	for widget in layout.widgets:
		var values: Array[DebugPanelValue] = []
		if widget is DebugPanelChips:
			values.assign((widget as DebugPanelChips).chips)
		elif widget is DebugPanelGraph:
			values.append((widget as DebugPanelGraph).value)
		elif widget is DebugPanelTable:
			for column in (widget as DebugPanelTable).columns:
				if column != null and column.cell is DebugPanelValue:
					values.append(column.cell)
		elif widget is DebugPanelSection:
			for row in (widget as DebugPanelSection).rows:
				if row != null:
					for cell in row.cells:
						if cell is DebugPanelValue:
							values.append(cell)
		for value in values:
			if value != null and DebugPanelValue.get_format_kind(value.format).is_empty():
				problems.append("The value of \"%s\" has a format the %% operator cannot use: \"%s\"."
						% [value.path, value.format])
	return problems


# Shown again: laid out anew from the samples, so that it no longer keeps what it widened for, and filled at once.
func _show() -> void:
	_frames_at = Engine.get_process_frames()
	_usec_at = Time.get_ticks_usec()
	_frame_usec_at = 0
	_longest_frame_usec = 0
	_look = null
	if is_visible_in_tree():
		set_process(true)
		refresh()


# Lays the panel out anew: at once if it is shown, else when it is shown again; in the editor, its preview.
func _relayout() -> void:
	if not is_node_ready():
		return
	if Engine.is_editor_hint():
		preview()
		return
	_look = null
	if is_visible_in_tree():
		refresh()


func _watch_style() -> void:
	var watched := _get_style()
	if watched == _watched_style:
		return
	if _watched_style != null:
		_watched_style.changed.disconnect(_relayout)
	_watched_style = watched
	_watched_style.changed.connect(_relayout)


func _get_style() -> DebugPanelStyle:
	if style != null:
		return style
	if _shared_style == null:
		if ResourceLoader.exists(DebugPanelStyle.DEFAULT_PATH):
			_shared_style = load(DebugPanelStyle.DEFAULT_PATH) as DebugPanelStyle
		if _shared_style == null:
			push_warning("DebugPanel %s: no style at %s; the panel uses one of its own." % [name,
					DebugPanelStyle.DEFAULT_PATH])
			_shared_style = DebugPanelStyle.new()
	return _shared_style


# Makes the views of the layout and lays them out for the style and the scale of the screen now.
func _rebuild() -> void:
	_scale = _get_scale()
	_look = Look.new(_get_style())
	if Engine.is_editor_hint():
		_look.oversampling = 0.0
	_views.clear()
	_view_parts.clear()
	if layout != null:
		for widget in layout.widgets:
			if widget != null:
				_views.append(_make_view(widget))
				_view_parts.append(widget.path.split("/", false))
	for view in _views:
		view.measure(_look)
	if source == Source.NODE and source_node != null and source_method != &"" \
			and not source_node.has_method(source_method) and not _missing_method_reported:
		_missing_method_reported = true
		push_warning("DebugPanel %s: the source node %s has no method %s." % [name, source_node.name, source_method])
	_measure_content()
	queue_redraw()


# What shows [param widget] on this panel.
func _make_view(widget: DebugPanelWidget) -> WidgetView:
	if widget is DebugPanelSection:
		return SectionView.new(widget)
	if widget is DebugPanelChips:
		return ChipsView.new(widget)
	if widget is DebugPanelGraph:
		return GraphView.new(widget)
	if widget is DebugPanelTable:
		return TableView.new(widget)
	if widget is DebugPanelLog:
		return LogView.new(widget)
	return WidgetView.new()


func _measure_content() -> void:
	var content := Vector2.ZERO
	for view in _views:
		content.x = maxf(content.x, view.size.x)
		content.y += view.size.y
	if not _views.is_empty():
		content.y += _look.gap * (_views.size() - 1)
		content += Vector2.ONE * 2.0 * _look.padding
	_content = content.ceil()
	update_minimum_size()


func _read_data() -> Variant:
	match source:
		Source.ENGINE:
			return get_engine_facts()
		Source.CODE:
			return _data
	if not is_instance_valid(source_node):
		return null
	if source_method == &"":
		return source_node
	return source_node.call(source_method) if source_node.has_method(source_method) else null


# The screen pixels of one pixel of the panel's canvas; in the editor, those of the project's base window.
func _get_scale() -> float:
	if Engine.is_editor_hint():
		return maxf(float(ProjectSettings.get_setting("display/window/stretch/scale", 1.0)), 0.001)
	return maxf(absf(_get_screen_transform().get_scale().y), 0.001)


# Where the contents start in the panel's rectangle, in pixels of the screen: a rectangle larger than the contents,
# as a scene may keep one, holds them on the side the panel grows from.
func _get_content_corner() -> Vector2:
	var room := (size * _scale - _content).max(Vector2.ZERO)
	return Vector2(_get_grow_share(grow_horizontal) * room.x, _get_grow_share(grow_vertical) * room.y).round()


# How much of the spare room lies before the contents for [param direction].
static func _get_grow_share(direction: GrowDirection) -> float:
	match direction:
		GROW_DIRECTION_BEGIN:
			return 1.0
		GROW_DIRECTION_BOTH:
			return 0.5
	return 0.0


# From the panel's canvas to pixels of the screen; the identity outside the tree.
func _get_screen_transform() -> Transform2D:
	if not is_inside_tree():
		return Transform2D.IDENTITY
	return get_viewport().get_final_transform() * get_global_transform_with_canvas()
