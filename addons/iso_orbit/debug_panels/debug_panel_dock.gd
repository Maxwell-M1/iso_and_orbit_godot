@tool
class_name DebugPanelDock
extends Container
## One place for the debug panels of a game: it stands the [DebugPanel]s among its children in the corners of its
## rectangle, so that no panel covers another. Each panel names its corner ([member DebugPanel.dock_corner]).
## [br][br]
## The panels of a corner stand in columns from the corner in the order of the children: down from a top corner, up
## from a bottom one. The top and the bottom corner of one side share their columns. Each panel goes into the first
## column, counted from the side, with height left for it, the panels of the top corner first; when no column has,
## it starts a new one, further from the side. A panel taller than the dock has a column of its own. A hidden panel
## takes no place, and the others close up. When the room runs out, no panel leaves the dock: a column that would
## cross its far edge stands at that edge, over the columns before it, and a panel taller than the dock starts at its
## top. The two sides do not share space: many wide columns on both sides may meet in the middle.
## [br][br]
## Stretch the dock over the screen (the Full Rect anchors preset) on a [CanvasLayer] above the game. It lets the mouse
## through and keeps the panels' places while the game is paused. Other controls among its children are not placed.

## The space between the panels and the edges of the dock, in pixels of its canvas.
@export_range(0, 200, 1, "or_greater", "suffix:px") var margin := 12.0:
	set(value):
		margin = value
		queue_sort()
## The space between two panels of a column, and between two columns.
@export_range(0, 100, 1, "or_greater", "suffix:px") var gap := 8.0:
	set(value):
		gap = value
		queue_sort()


# The group lets a panel know it stands in a dock without naming this class. In the editor the mouse filter is left
# as it is: the editor would save the game's value into every scene with a dock.
func _init() -> void:
	add_to_group(DebugPanel.DOCK_GROUP)
	if not Engine.is_editor_hint():
		mouse_filter = MOUSE_FILTER_IGNORE


func _ready() -> void:
	if Engine.is_editor_hint():
		child_entered_tree.connect(_on_children_changed)
		child_exiting_tree.connect(_on_children_changed)


func _notification(what: int) -> void:
	if what == NOTIFICATION_SORT_CHILDREN:
		_place_panels()


# The dock places its panels by their corners: the size flags of a container mean nothing here.
func _get_allowed_size_flags_horizontal() -> PackedInt32Array:
	return PackedInt32Array()


func _get_allowed_size_flags_vertical() -> PackedInt32Array:
	return PackedInt32Array()


func _get_configuration_warnings() -> PackedStringArray:
	var warnings := PackedStringArray()
	for child in get_children():
		if child is Control and not child is DebugPanel:
			warnings.append("%s is not a DebugPanel: the dock does not place it." % child.name)
	return warnings


func _on_children_changed(_child: Node) -> void:
	update_configuration_warnings()


func _place_panels() -> void:
	var area := Rect2(Vector2.ONE * margin, size - Vector2.ONE * 2.0 * margin)
	for right: bool in [false, true]:
		var top_corner: Corner = CORNER_TOP_RIGHT if right else CORNER_TOP_LEFT
		var bottom_corner: Corner = CORNER_BOTTOM_RIGHT if right else CORNER_BOTTOM_LEFT
		var columns := _make_columns(_get_panels(top_corner), _get_panels(bottom_corner), area.size.y)
		var tops: Array = columns[0]
		var bottoms: Array = columns[1]
		var x := area.end.x if right else area.position.x
		for column in tops.size():
			var width := 0.0
			for panel: Control in tops[column] + bottoms[column]:
				width = maxf(width, panel.get_combined_minimum_size().x)
			if right:
				x -= width
			# Out of room: the column stands at the far edge of the dock rather than past it.
			var left := maxf(x, area.position.x) if right else minf(x, maxf(area.end.x - width, area.position.x))
			var top := area.position.y
			for panel: Control in tops[column]:
				var panel_size := panel.get_combined_minimum_size()
				fit_child_in_rect(panel, Rect2(Vector2(left + width - panel_size.x if right else left, top), panel_size))
				top += panel_size.y + gap
			var bottom := area.end.y
			for panel: Control in bottoms[column]:
				var panel_size := panel.get_combined_minimum_size()
				bottom -= panel_size.y
				var panel_x := left + width - panel_size.x if right else left
				fit_child_in_rect(panel, Rect2(Vector2(panel_x, maxf(bottom, area.position.y)), panel_size))
				bottom -= gap
			x = x - gap if right else x + width + gap


# The shown panels of [param corner], in the order of the children.
func _get_panels(corner: Corner) -> Array[Control]:
	var panels: Array[Control] = []
	for child in get_children():
		var panel := child as DebugPanel
		if panel != null and panel.visible and panel.dock_corner == corner:
			panels.append(panel)
	return panels


# The columns of one side, from the side inward: [the panels of each column from the top, from the bottom]. The panels
# from the top come first, then those from the bottom; each goes into the first column with [param height] left for it,
# or starts a new column.
func _make_columns(from_top: Array[Control], from_bottom: Array[Control], height: float) -> Array:
	var tops: Array = []
	var bottoms: Array = []
	# The height taken in each column from the top and from the bottom, the gaps between the panels included.
	var top_used := PackedFloat32Array()
	var bottom_used := PackedFloat32Array()
	for at_bottom: bool in [false, true]:
		for panel: Control in from_bottom if at_bottom else from_top:
			var panel_height := panel.get_combined_minimum_size().y
			var column := 0
			while column < tops.size() and not _is_empty(tops[column], bottoms[column]) \
					and _get_taken(top_used[column], bottom_used[column]) + gap + panel_height > height:
				column += 1
			if column == tops.size():
				tops.append([])
				bottoms.append([])
				top_used.append(-gap)
				bottom_used.append(-gap)
			if at_bottom:
				bottoms[column].append(panel)
				bottom_used[column] += gap + panel_height
			else:
				tops[column].append(panel)
				top_used[column] += gap + panel_height
	return [tops, bottoms]


static func _is_empty(top: Array, bottom: Array) -> bool:
	return top.is_empty() and bottom.is_empty()


# The height a column takes with panels from the top and from the bottom, with a gap between the two stacks.
func _get_taken(top: float, bottom: float) -> float:
	return maxf(top, 0.0) + maxf(bottom, 0.0) + (gap if top > 0.0 and bottom > 0.0 else 0.0)
