@tool
extends VBoxContainer
## The framing editor in the Inspector of an [OrbitCameraRig]. Over the path of the camera from the top down (the zoom
## from 1 to 0) it shows the pitch and the distance, how far ahead the camera sees the ground, and a side view. The
## points of the curves of the rig's framing profile are dragged on the graphs; every change is one step of the
## editor's undo and is saved with the profile. The slider moves the camera along the path in the editor's 3D view;
## the game still starts at start_zoom.

const FramingGraph := preload("framing_graph.gd")
const FramingPose := preload("framing_pose.gd")
const FramingSideView := preload("framing_side_view.gd")

const PITCH_COLOR := Color("#378add")
const DISTANCE_COLOR := Color("#f47230")
const GROUND_COLOR := Color("#1d9e75")
# The field of view of a Camera3D by default, for a rig whose camera is not found.
const _DEFAULT_FOV := 75.0

var _rig: OrbitCameraRig
var _undo_redo: EditorUndoRedoManager
var _interface_scale := 1.0
var _zoom := 0.5
var _view: Camera3D
var _vertical_fov := deg_to_rad(_DEFAULT_FOV)
# The pitch of the rig's own settings, as a curve, for comparison with a profile's.
var _own_pitch: Curve
# What the panel was last built from: the rig's settings, its profile and curves, its camera.
var _state: Array = []
var _watched: Array[Curve] = []
var _path: HSlider
var _path_value: Label
var _readout: Label
var _notice: Label
var _pitch_graph: FramingGraph
var _distance_graph: FramingGraph
var _ahead_graph: FramingGraph
var _side_view: FramingSideView


## Shows the framing of [param rig]. [param undo_redo] records the edits (none: they are made without undo).
func setup(rig: OrbitCameraRig, undo_redo: EditorUndoRedoManager, interface_scale: float) -> void:
	_rig = rig
	_undo_redo = undo_redo
	_interface_scale = interface_scale
	_zoom = rig.start_zoom
	_build()
	_update()


## The zoom the panel shows, from 0 (the camera lowered) to 1 (raised).
func get_zoom() -> float:
	return _zoom


## The pose of the camera of the rig at [param zoom].
func get_pose(zoom: float) -> FramingPose:
	return _make_pose(_rig.get_zoom_pitch(zoom), _rig.get_zoom_distance(zoom))


func _notification(what: int) -> void:
	if what == NOTIFICATION_EXIT_TREE and is_instance_valid(_rig):
		# The editor shows the camera where the game starts it again.
		_rig.set_editor_preview_zoom(-1.0)
		_watch([])


func _process(_delta: float) -> void:
	if is_instance_valid(_rig):
		_update()


func _build() -> void:
	add_theme_constant_override(&"separation", roundi(6.0 * _interface_scale))
	# The name and the value above the slider: on one line with them the slider has no room left in a narrow
	# Inspector.
	var row := HBoxContainer.new()
	var path_label := Label.new()
	path_label.text = "Path from the top"
	path_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(path_label)
	_path_value = Label.new()
	row.add_child(_path_value)
	add_child(row)
	_path = HSlider.new()
	_path.min_value = 0.0
	_path.max_value = 1.0
	_path.step = 0.01
	_path.tooltip_text = "Moves the camera along its path, from the top down, in the 3D view of the editor."
	_path.set_value_no_signal(1.0 - _zoom)
	_path.value_changed.connect(_on_path_changed)
	add_child(_path)
	# Right under the slider: the panel is taller than the Inspector, and the slider and the camera it moves stay in
	# view together.
	_side_view = FramingSideView.new()
	_side_view.custom_minimum_size.y = 170.0 * _interface_scale
	_side_view.pose_at = get_pose
	_side_view.sight_color = PITCH_COLOR
	_side_view.ground_color = GROUND_COLOR
	_side_view.interface_scale = _interface_scale
	add_child(_side_view)
	_readout = Label.new()
	_readout.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(_readout)
	_notice = Label.new()
	_notice.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_notice.modulate = Color(1.0, 0.8, 0.4)
	add_child(_notice)
	_pitch_graph = _add_graph("Pitch", "°", PITCH_COLOR, 0.1)
	_pitch_graph.custom_minimum_size.y = 200.0 * _interface_scale
	_pitch_graph.value_min = -90.0
	_pitch_graph.value_max = 0.0
	_pitch_graph.ticks = PackedFloat64Array([0.0, -30.0, -60.0, -90.0])
	_pitch_graph.sample = _pitch_at
	_distance_graph = _add_graph("Distance to the aim point", " m", DISTANCE_COLOR, 0.1)
	_distance_graph.sample = _rig.get_zoom_distance
	_ahead_graph = _add_graph("Ground in view ahead", " m", GROUND_COLOR, 0.1)
	_ahead_graph.value_max = 60.0
	_ahead_graph.ticks = PackedFloat64Array([0.0, 20.0, 40.0, 60.0])
	_ahead_graph.sample = _ahead_at
	_ahead_graph.unbounded_label = "over the horizon"
	var hint := Label.new()
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint.modulate = Color(1.0, 1.0, 1.0, 0.7)
	hint.text = ("Drag the points of a curve; a double click adds a point, a right click removes one. Dashed: the " +
			"rig's own settings.")
	add_child(hint)


func _add_graph(title: String, unit: String, color: Color, step: float) -> FramingGraph:
	var graph := FramingGraph.new()
	graph.title = title
	graph.unit = unit
	graph.color = color
	graph.value_step = step
	graph.interface_scale = _interface_scale
	graph.custom_minimum_size.y = 170.0 * _interface_scale
	graph.mouse_filter = Control.MOUSE_FILTER_STOP
	graph.curve_edited.connect(_on_curve_edited)
	add_child(graph)
	return graph


## Rebuilds the graphs when what they show has changed: a setting of the rig, its profile or a curve of the profile
## (assigned or removed), its camera. Changes inside a curve come through the curve's own signal.
func _update() -> void:
	var framing := _rig.framing
	var pitch_curve: Curve = framing.pitch_curve if framing != null else null
	var distance_curve: Curve = framing.distance_curve if framing != null else null
	if not is_instance_valid(_view):
		_view = _find_camera()
	var state := [framing, pitch_curve, distance_curve, _rig.near_pitch, _rig.far_pitch, _rig.flatten_start_zoom,
		_rig.flatten_end_zoom, _rig.near_distance, _rig.far_distance, _rig.focus_height, _rig.min_pitch,
		_rig.max_pitch, _view, _view.fov if _view != null else 0.0, _view.keep_aspect if _view != null else 0]
	if state == _state:
		return
	_state = state
	_vertical_fov = _get_vertical_fov()
	_own_pitch = OrbitCameraFraming.make_pitch_curve(rad_to_deg(_rig.near_pitch), rad_to_deg(_rig.far_pitch),
			_rig.flatten_start_zoom, _rig.flatten_end_zoom)
	_watch([pitch_curve, distance_curve])
	_pitch_graph.curve = pitch_curve
	_pitch_graph.reference = _own_pitch_at if pitch_curve != null else Callable()
	_pitch_graph.bands = [[-90.0, rad_to_deg(_rig.min_pitch), "min_pitch"], [rad_to_deg(_rig.max_pitch), 0.0,
		"max_pitch"]]
	_pitch_graph.marks = [[-rad_to_deg(_vertical_fov) / 2.0, "horizon in the frame above"]]
	_distance_graph.curve = distance_curve
	_distance_graph.reference = _own_distance_at if distance_curve != null else Callable()
	var profiled := pitch_curve != null or distance_curve != null
	_ahead_graph.reference = _own_ahead_at if profiled else Callable()
	if framing == null:
		_notice.text = ("No framing profile: the rig's own settings shape the camera. Assign a profile to Framing " +
				"below to edit its curves here.")
	elif pitch_curve == null or distance_curve == null:
		_notice.text = "The profile has no %s curve: the rig's own settings give it." % (
				"pitch" if pitch_curve == null else "distance")
	else:
		_notice.text = ""
	_notice.visible = not _notice.text.is_empty()
	_refresh()


## Shows the current zoom and the curves as they are now.
func _refresh() -> void:
	var highest := 0.0
	for step in 21:
		highest = maxf(highest, _rig.get_zoom_distance(step / 20.0))
		if _distance_graph.reference.is_valid():
			highest = maxf(highest, _own_distance_at(step / 20.0))
	_distance_graph.value_max = maxf(20.0, ceilf(highest / 10.0) * 10.0 + 10.0)
	var ticks := PackedFloat64Array()
	for value in range(0, int(_distance_graph.value_max) + 1, 10):
		ticks.append(value)
	_distance_graph.ticks = ticks
	_path_value.text = "%.2f (zoom %.2f)" % [1.0 - _zoom, _zoom]
	var pose := get_pose(_zoom)
	var ahead := "over the horizon" if is_inf(pose.ahead) else "%.1f m ahead" % pose.ahead
	var near := "%.1f m behind" % -pose.near if pose.near < 0.0 else "%.1f m ahead" % pose.near
	_readout.text = "Pitch %s°, distance %.1f m, camera %.1f m above the ground. Ground in view: from %s to %s." % [
		String.num(rad_to_deg(pose.pitch), 1).replace("-", "−"), pose.distance, pose.height, near, ahead]
	for graph: FramingGraph in [_pitch_graph, _distance_graph, _ahead_graph]:
		graph.zoom = _zoom
		graph.queue_redraw()
	_side_view.zoom = _zoom
	_side_view.focus_height = _rig.focus_height
	_side_view.queue_redraw()


func _watch(curves: Array) -> void:
	for curve: Curve in _watched:
		if is_instance_valid(curve) and curve.changed.is_connected(_refresh):
			curve.changed.disconnect(_refresh)
	_watched.clear()
	for curve: Curve in curves:
		if curve != null:
			curve.changed.connect(_refresh)
			_watched.append(curve)


func _on_path_changed(value: float) -> void:
	_zoom = 1.0 - value
	_rig.set_editor_preview_zoom(_zoom)
	_refresh()


func _on_curve_edited(curve: Curve, before: Array, after: Array) -> void:
	if _undo_redo == null:
		return
	# The curve already holds the new points: doing the step again sets the same, and it marks the profile as
	# changed, so that saving writes it.
	_undo_redo.create_action("Edit a framing curve", UndoRedo.MERGE_DISABLE, curve)
	_undo_redo.add_do_property(curve, &"_data", after)
	_undo_redo.add_undo_property(curve, &"_data", before)
	_undo_redo.commit_action()


func _find_camera() -> Camera3D:
	if _rig.camera != null:
		return _rig.camera
	var found := _rig.find_children("*", "Camera3D", true, false)
	return found[0] as Camera3D if not found.is_empty() else null


## The vertical field of view of the rig's camera, in radians; with the width kept, for a 16:9 view.
func _get_vertical_fov() -> float:
	if _view == null:
		return deg_to_rad(_DEFAULT_FOV)
	var fov := deg_to_rad(_view.fov)
	if _view.keep_aspect == Camera3D.KEEP_WIDTH:
		fov = 2.0 * atan(tan(fov / 2.0) * 9.0 / 16.0)
	return fov


func _make_pose(pitch: float, distance: float) -> FramingPose:
	var pose := FramingPose.new()
	pose.place(clampf(pitch, _rig.min_pitch, _rig.max_pitch), distance, _rig.focus_height, _vertical_fov)
	return pose


func _pitch_at(zoom: float) -> float:
	return rad_to_deg(_rig.get_zoom_pitch(zoom))


func _ahead_at(zoom: float) -> float:
	return get_pose(zoom).ahead


func _own_pitch_at(zoom: float) -> float:
	return _own_pitch.sample(zoom)


func _own_distance_at(zoom: float) -> float:
	return lerpf(_rig.near_distance, _rig.far_distance, zoom)


func _own_ahead_at(zoom: float) -> float:
	return _make_pose(deg_to_rad(_own_pitch.sample(zoom)), _own_distance_at(zoom)).ahead
