extends "res://tests/check_suite.gd"
## Regression checks for authored settings, scene contracts, the start level and whole props.

const PROP := preload("res://tests/static_prop_fixture.tscn")
const FramingPanel := preload("res://addons/iso_orbit/orbit_camera/editor/framing_panel.gd")


func _checks() -> Array[Callable]:
	return [_check_contracts, _check_initial_level, _check_settings_path, _check_scene_settings,
		_check_follow_exception, _check_settings_sharing, _check_prop_editing, _check_prop_additions,
		_check_prop_markers, _check_animated_prop, _check_prop_areas, _check_camera_defaults, _check_camera_preview_scale,
		_check_framing_editor]


## The framing editor of the orbit camera: the panel shows the rig's pitch and distance and how far ahead its camera
## sees the ground. Dragging a point of a profile's curve moves it along the path, never past its neighbors, and up
## and down (an end point only up and down) and gives it smooth tangents, while the other points keep theirs; a double
## click adds a point, a right click removes one (two stay); every change reports the points before and after, which
## undo puts back. The slider shows the camera in the editor at its height, and the panel leaving gives the start back.
func _check_framing_editor() -> void:
	var rig := OrbitCameraRig.new()
	var view := Camera3D.new()
	view.fov = 45.0
	rig.add_child(view)
	rig.camera = view
	rig.process_mode = Node.PROCESS_MODE_DISABLED
	rig.framing = OrbitCameraFraming.new()
	_tree.root.add_child(rig)
	var panel := FramingPanel.new()
	panel.setup(rig, null, 1.0)
	_tree.root.add_child(panel)
	panel.size = Vector2(420.0, panel.get_combined_minimum_size().y)
	await _frames(2)

	var pose := panel.get_pose(0.5)
	var down := deg_to_rad(38.5)
	var height := rig.focus_height + 12.5 * sin(down)
	var ahead := height / tan(down - deg_to_rad(22.5)) - 12.5 * cos(down)
	print("the panel at zoom 0.5: pitch %.2f deg, distance %.2f m, ground in view up to %.2f m ahead (%.2f expected)"
			% [rad_to_deg(pose.pitch), pose.distance, pose.ahead, ahead])
	_expect(absf(rad_to_deg(pose.pitch) + 38.5) < 0.01 and absf(pose.distance - 12.5) < 0.001
			and absf(pose.ahead - ahead) < 0.001 and is_inf(panel.get_pose(0.2).ahead),
			"the panel shows the rig's pitch and distance and how far ahead its camera sees the ground")

	var graph := panel._pitch_graph
	var curve := rig.framing.pitch_curve
	var edits: Array = []
	graph.curve_edited.connect(func(edited: Curve, before: Array, after: Array) -> void:
		edits.append([edited, before, after]))
	var original: Array = curve.get(&"_data")
	_drag(graph, graph._point_position(2), Vector2(graph._x_of(0.6), graph._y_of(-45.0)))
	var moved := curve.get_point_position(2)
	var smooth := is_equal_approx(curve.get_point_left_tangent(2), curve.get_point_right_tangent(2))
	var others_kept := (curve.get_point_right_tangent(1) == 0.0 and is_equal_approx(curve.get_point_left_tangent(3),
			-33.0))
	var reported: bool = (edits.size() == 1 and edits[0][0] == curve and edits[0][1] == original
			and edits[0][2] == curve.get(&"_data"))
	_drag(graph, graph._point_position(2), Vector2(graph._x_of(0.1), graph._y_of(-45.0)))
	var held_off := curve.get_point_position(2).x
	_drag(graph, graph._point_position(3), Vector2(graph._x_of(0.8), graph._y_of(-60.0)))
	var end_point := curve.get_point_position(3)
	print(("dragged: the bend to %s with tangents %.1f/%.1f, past its neighbor at 0.2 held at %.3f; the top end to %s")
			% [moved, curve.get_point_left_tangent(1), curve.get_point_right_tangent(1), held_off, end_point])
	_expect(moved.is_equal_approx(Vector2(0.6, -45.0)) and smooth and others_kept,
			"a dragged point moves along the path and up and down and gets smooth tangents; the others keep theirs")
	_expect(is_equal_approx(held_off, 0.21), "a dragged point never passes its neighbor")
	_expect(end_point.is_equal_approx(Vector2(1.0, -60.0)), "an end point moves only up and down")
	_expect(reported, "a drag reports the points before and after it, once")

	_click(graph, Vector2(graph._x_of(0.9), graph._y_of(-50.0)), MOUSE_BUTTON_LEFT, true)
	var added := curve.point_count == 5 and curve.get_point_position(4).is_equal_approx(Vector2(1.0, -60.0))
	for index in 4:
		_click(graph, graph._point_position(1), MOUSE_BUTTON_RIGHT, false)
	print("a double click: %d points; right clicks on four points: %d points left" % [5 if added else -1,
		curve.point_count])
	_expect(added, "a double click adds a point at its place on the path")
	_expect(curve.point_count == 2, "a right click removes a point, and two stay at least")
	curve.set(&"_data", edits[0][1])
	_expect(curve.get(&"_data") == original, "the points reported before the first change bring the curve back")

	panel._path.value = 0.8
	rig._preview_in_editor()
	var previewed := view.position.z
	var previewed_pitch := rad_to_deg(rig.global_rotation.x)
	panel.free()
	rig._preview_in_editor()
	var started := view.position.z
	print("the slider at 0.8 from the top: the camera %.2f m away at %.1f deg; the panel gone: %.2f m" % [previewed,
		previewed_pitch, started])
	_expect(is_equal_approx(previewed, rig.get_zoom_distance(0.2))
			and is_equal_approx(previewed_pitch, rad_to_deg(rig.get_zoom_pitch(0.2))),
			"the slider shows the camera in the editor at its height on the path")
	_expect(is_equal_approx(started, rig.get_zoom_distance(rig.start_zoom)),
			"without the panel the editor shows the camera where the game starts it")
	rig.free()


## Drags with the left button in [param control] from [param from] to [param to].
func _drag(control: Control, from: Vector2, to: Vector2) -> void:
	_click(control, from, MOUSE_BUTTON_LEFT, false, true)
	var motion := InputEventMouseMotion.new()
	motion.position = to
	motion.button_mask = MOUSE_BUTTON_MASK_LEFT
	control._gui_input(motion)
	var release := InputEventMouseButton.new()
	release.button_index = MOUSE_BUTTON_LEFT
	release.position = to
	control._gui_input(release)


## A press of [param button] in [param control] at [param at]: a double click if [param double]; released at once
## unless [param held].
func _click(control: Control, at: Vector2, button: MouseButton, double: bool, held := false) -> void:
	var press := InputEventMouseButton.new()
	press.button_index = button
	press.position = at
	press.pressed = true
	press.double_click = double
	control._gui_input(press)
	if held:
		return
	var release := press.duplicate() as InputEventMouseButton
	release.pressed = false
	release.double_click = false
	control._gui_input(release)


## Editing an arm's points changes neither another arm nor the default of a future arm.
func _check_camera_defaults() -> void:
	var first := CameraArm.new()
	var second := CameraArm.new()
	var original := first.occlusion_points.duplicate()
	first.occlusion_points[0] = Vector3(19, 23, 29)
	var third := CameraArm.new()
	_expect(first.occlusion_points[0] == Vector3(19, 23, 29) and second.occlusion_points == original
			and third.occlusion_points == original, "each arm owns its points, including arms made after an edit")
	# Restore the shared default as well if a broken implementation shared the edited array.
	first.occlusion_points[0] = original[0]
	var packed := PackedScene.new()
	var error := packed.pack(second)
	var state := packed.get_state()
	var saved_points := false
	for index in state.get_node_property_count(0):
		if state.get_node_property_name(0, index) == &"occlusion_points":
			saved_points = true
	_expect(error == OK and not saved_points, "unchanged arm points are recognized as a default when packing a scene")
	for arm in [first, second, third]:
		arm.free()


## Previewing under scaled and rotated parents preserves local scale, including edits and top-level rigs.
func _check_camera_preview_scale() -> void:
	for scenario: Array in [[Vector3.ONE * 2.0, Vector3.ZERO, false],
			[Vector3(2, 3, 4), Vector3(0.3, -0.5, 0.2), false],
			[Vector3.ONE * 2.0, Vector3(0.3, -0.5, 0.2), true]]:
		var fixture := Node3D.new()
		fixture.transform.basis = Basis.from_euler(scenario[1]) * Basis.from_scale(scenario[0])
		_tree.root.add_child(fixture)
		var rig := OrbitCameraRig.new()
		rig.camera = Camera3D.new()
		rig.add_child(rig.camera)
		rig.process_mode = Node.PROCESS_MODE_DISABLED
		rig.top_level = scenario[2]
		fixture.add_child(rig)
		var authored_scale := Vector3(1.5, 0.5, 2.0)
		var authored := Transform3D(Basis.from_euler(Vector3(0.1, 0.2, 0.3))
				* Basis.from_scale(authored_scale), Vector3(2, 1, 3))
		rig.transform = authored
		for index in 30:
			rig._preview_in_editor()
			if not rig.scale.is_equal_approx(authored_scale):
				break
		_expect(rig.scale.is_equal_approx(authored_scale), "repeated preview preserves local scale under its parent")
		rig._restore_authored_state()
		_expect(rig.transform.is_equal_approx(authored), "restoring the authored transform keeps its original scale")
		rig.scale = Vector3.ONE * 1.25
		for index in 30:
			rig._preview_in_editor()
			if not rig.scale.is_equal_approx(Vector3.ONE * 1.25):
				break
		rig._restore_authored_state()
		_expect(rig.scale.is_equal_approx(Vector3.ONE * 1.25), "a hand-edited scale survives preview and restoration")
		fixture.free()


func _check_contracts() -> void:
	print("\n== missing scene requirements produce configuration warnings")
	var mover := NavigationMover.new()
	_expect(not mover._get_configuration_warnings().is_empty(), "an orphan mover warns about its required parent")
	var body := Node3D.new()
	body.add_child(mover)
	_expect(mover._get_configuration_warnings().is_empty(), "a valid mover hierarchy clears the warning")
	var path_view := NavigationPathView.new()
	_expect(path_view._get_configuration_warnings().size() == 1, "an empty path view asks for its mover")
	path_view.mover = mover
	_expect(path_view._get_configuration_warnings().is_empty(), "a path view with its mover has no warning")
	path_view.process_mode = Node.PROCESS_MODE_DISABLED
	_tree.root.add_child(path_view)
	var line := path_view.get_child(0, true) as MeshInstance3D if path_view.get_child_count(true) == 1 else null
	_expect(path_view.get_child_count() == 0 and line != null and line.mesh != null and line.top_level,
			"a path view in the game draws with one internal line of its own")
	var copy := path_view.duplicate() as NavigationPathView
	_tree.root.add_child(copy)
	_expect(copy.mover == mover and copy.get_child_count(true) == 1, "a copied path view gets one line, not two")
	copy.free()
	path_view.free()
	var old_type := MeshInstance3D.new()
	old_type.set_script(NavigationPathView)
	old_type.set(&"mover", mover)
	_expect(" ".join(old_type._get_configuration_warnings()).contains("Node3D"),
			"a path view left on a MeshInstance3D asks for the Node3D type")
	old_type.free()
	body.free()
	var hero_view := _hero.path_view
	_expect(hero_view.get_class() == "Node3D" and hero_view.get_child_count() == 0
			and hero_view.get_child_count(true) == 1, "the hero's path view is a Node3D with only its internal line")


func _check_initial_level() -> void:
	print("\n== the start level: Initial Level, or else the first 3D child")
	var host := LevelHost.new()
	var marker := Marker3D.new()
	var level := Node3D.new()
	host.add_child(marker)
	host.add_child(level)
	host.initial_level = level
	_tree.root.add_child(host)
	_expect(host.get_current_level() == level, "a helper placed before the level cannot become the initial level")
	host.free()
	host = LevelHost.new()
	level = Node3D.new()
	host.add_child(level)
	_tree.root.add_child(host)
	_expect(host.get_current_level() == level, "without Initial Level the host's only 3D child is the start level")
	host.free()
	host = LevelHost.new()
	level = Node3D.new()
	host.add_child(level)
	_expect(host._get_configuration_warnings().is_empty(), "a host with one 3D child needs no Initial Level")
	host.add_child(Marker3D.new())
	_expect(not host._get_configuration_warnings().is_empty(),
		"with several 3D children the host asks for Initial Level")
	host.initial_level = level
	_expect(host._get_configuration_warnings().is_empty(), "assigning the direct child clears the warning")
	host.free()


func _check_settings_path() -> void:
	print("\n== exported settings path is applied before the file is read")
	var config := ConfigFile.new()
	config.set_value("character", "jump_height", 1.75)
	var fixture := fixture_path("editor-settings.cfg")
	_expect(config.save(fixture) == OK, "the isolated settings fixture is writable")
	var settings := GameSettings.new()
	settings.path = fixture
	var packed := PackedScene.new()
	packed.pack(settings)
	var restored := packed.instantiate() as GameSettings
	restored.persistent = false
	_expect(restored.get_value(GameSettings.JUMP_HEIGHT) == 1.75,
		"a deserialized settings node reads its exported path, without reading user preferences first")
	restored.set_scene_defaults({GameSettings.JUMP_HEIGHT: 2.0})
	_expect(restored.get_value(GameSettings.JUMP_HEIGHT) == 1.75,
		"stored preferences take precedence over authored defaults")
	settings.persistent = false
	settings.free()
	restored.free()


func _check_scene_settings() -> void:
	print("\n== scene-only settings keep authored gameplay values")
	var hero := (load("res://gdscript/player/playable_hero.tscn") as PackedScene).instantiate() as PlayableHero
	hero.character.jump_height = 1.7
	_tree.root.add_child(hero)
	var applier: Node = load("res://gdscript/demo/settings_applier.gd").new()
	applier.hero = hero
	applier.use_saved_settings = false
	_tree.root.add_child(applier)
	var settings: GameSettings = _tree.root.get_node("Settings")
	var previous: float = settings.get_value(GameSettings.JUMP_HEIGHT)
	settings.set_value(GameSettings.JUMP_HEIGHT, 2.0)
	_expect(is_equal_approx(hero.character.jump_height, 1.7),
		"Use Saved Settings off preserves scene values even when user preferences change")
	var captured: Dictionary = applier._capture_scene_defaults()
	_expect(is_equal_approx(captured[GameSettings.JUMP_HEIGHT], 1.7), "authored values supply effective defaults")
	settings.set_value(GameSettings.JUMP_HEIGHT, previous)
	applier.free()
	hero.free()


func _check_follow_exception() -> void:
	print("\n== enabling the camera exception agrees with the displayed angle")
	var settings: GameSettings = _tree.root.get_node("Settings")
	var keys := [GameSettings.CAMERA_FOLLOW_EXCEPT_TOWARD, GameSettings.CAMERA_FOLLOW_EXCEPT_TOWARD_ANGLE]
	var previous := {}
	for key: StringName in keys:
		previous[key] = settings.get_value(key)
	var hero := (load("res://gdscript/player/playable_hero.tscn") as PackedScene).instantiate() as PlayableHero
	hero.camera_rig.follow_movement = true
	hero.camera_rig.follow_toward_camera_angle = 0.0
	_tree.root.add_child(hero)
	var applier: Node = load("res://gdscript/demo/settings_applier.gd").new()
	applier.hero = hero
	applier.use_saved_settings = false
	_tree.root.add_child(applier)
	var defaults: Dictionary = applier._capture_scene_defaults()
	_expect(not defaults[keys[0]] and defaults[keys[1]] >= 5.0, "an authored disabled mode retains a usable angle")
	settings.set_value(keys[0], false)
	settings.set_value(keys[1], 0.0)
	var slider: Variant = load("res://gdscript/ui/settings/setting_slider.gd").new()
	slider.key = keys[1]
	slider.min_value = 5.0
	slider.max_value = 60.0
	_tree.root.add_child(slider)
	applier.use_saved_settings = true
	settings.changed.connect(applier._apply)
	settings.set_value(keys[0], true)
	_expect(slider.value >= 5.0
		and is_equal_approx(slider.value, rad_to_deg(hero.camera_rig.follow_toward_camera_angle))
		and is_equal_approx(slider.value, settings.get_value(keys[1])),
		"enabling also repairs a saved zero angle and synchronizes Settings, UI and the rig")
	slider.free()
	applier.free()
	hero.free()
	for key: StringName in keys:
		settings.set_value(key, previous[key])


func _check_settings_sharing() -> void:
	print("\n== movers share their settings resource and take a new one at once")
	var preset := LocomotionSettings.new()
	var holder := Node3D.new()
	var movers: Array[NavigationMover] = []
	for i in 2:
		var body := Node3D.new()
		var mover := NavigationMover.new()
		mover.settings = preset
		mover.use_navigation = false
		body.add_child(mover)
		holder.add_child(body)
		movers.append(mover)
	_tree.root.add_child(holder)
	_expect(movers[0].settings == preset and movers[1].settings == preset,
		"in the game a mover uses the resource assigned to it, not a copy")
	preset.max_speed = 2.0
	for mover: NavigationMover in movers:
		mover.steer(Vector3.RIGHT)
	for i in 120:
		for mover: NavigationMover in movers:
			mover.compute_velocity(DT)
	var limited := true
	for mover: NavigationMover in movers:
		limited = limited and mover.get_speed() > 1.9 and mover.get_speed() <= 2.001
	_expect(limited, "a change of a shared resource during play reaches every mover that uses it")
	var replacement := LocomotionSettings.new()
	replacement.max_speed = 1.25
	movers[0].settings = replacement
	for i in 120:
		movers[0].compute_velocity(DT)
	_expect(movers[0].get_speed() > 1.2 and movers[0].get_speed() <= 1.251 and movers[1].settings == preset,
		"a resource assigned during play takes effect at once, for that mover only")
	movers[1].settings = null
	_expect(movers[1].settings != null and movers[1].settings.max_speed == LocomotionSettings.new().max_speed,
		"no resource assigned during play: the mover runs on the default settings")
	holder.free()


func _check_prop_editing() -> void:
	print("\n== a prop's root moves and resizes both the model and collision")
	var prop := PROP.instantiate() as StaticProp
	var other := PROP.instantiate() as StaticProp
	_tree.root.add_child(prop)
	_tree.root.add_child(other)
	var mesh := prop.get_node("Body") as MeshInstance3D
	var shape := prop.get_node("CollisionShape3D") as CollisionShape3D
	var before_mesh := mesh.global_position
	var before_shape := shape.global_position
	prop.position += Vector3(2, 1, 3)
	_expect((mesh.global_position - before_mesh).is_equal_approx(Vector3(2, 1, 3))
		and (shape.global_position - before_shape).is_equal_approx(Vector3(2, 1, 3)),
		"moving the root moves its visible geometry and physical geometry together")
	_expect(other.dimensions == Vector3.ZERO and is_equal_approx(other.get_node("CollisionShape3D").shape.height, 0.9),
		"a prop of the size of its parts keeps Dimensions at 0: nothing computed is written into it")
	prop.dimensions = Vector3(0, 1.8, 0)
	var mesh_height: float = mesh.mesh.height * mesh.basis.y.length()
	_expect(is_equal_approx(mesh_height, 1.8) and is_equal_approx(shape.shape.height, 1.8)
		and is_equal_approx(shape.shape.radius, 0.4) and is_equal_approx(mesh.basis.x.length(), 1.0),
		"Dimensions changes the visible prop height and collider height together, 0 keeps the width of the parts")
	_expect(is_equal_approx(other.get_node("CollisionShape3D").shape.height, 0.9),
		"resizing an instance does not change a sibling's shape")
	var material := StandardMaterial3D.new()
	prop.surface_material = material
	prop.surface_material = null
	_expect(mesh.material_override == null, "clearing the surface override restores authored materials")
	_expect(prop._get_configuration_warnings().is_empty(), "a prop resized by Dimensions has no warning")
	prop.scale = Vector3.ONE * 2.0
	_expect("scale of its root" in " ".join(prop._get_configuration_warnings()), "a scaled root asks for Dimensions")
	prop.free()
	other.free()
	var capsule := CapsuleShape3D.new()
	var resized := StaticProp._resized_shape(capsule, Basis.IDENTITY.scaled(Vector3(1, 2, 1)))
	_expect(resized is ConvexPolygonShape3D,
		"non-uniform capsule resizing preserves stretched round ends in a convex shape")
	var rotation := Basis(Vector3.FORWARD, PI / 4.0)
	var box := StaticProp._resized_shape(BoxShape3D.new(),
		rotation.inverse() * Basis.IDENTITY.scaled(Vector3(1, 2, 1)) * rotation)
	_expect(box is ConvexPolygonShape3D, "a rotated box bakes its shear into collision geometry")
	# A figure: a capsule and a whole character model, a scene of many parts.
	var model_prop := StaticProp.new()
	var capsule_shape := CollisionShape3D.new()
	capsule_shape.shape = CapsuleShape3D.new()
	capsule_shape.position.y = 1.0
	model_prop.add_child(capsule_shape)
	var model := (load("res://shared/characters/models/mage.tscn") as PackedScene).instantiate() as Node3D
	model_prop.add_child(model)
	_tree.root.add_child(model_prop)
	var model_scale := model.global_basis.y.length()
	model_prop.dimensions.y = model_prop.get_natural_size().y * 2.0
	_expect(is_equal_approx(model.global_basis.y.length(), model_scale * 2.0),
		"resizing a compound model scales its whole authored branch")
	model_prop.free()


func _check_prop_additions() -> void:
	print("\n== newly authored parts participate in whole-object resizing")
	var prop := PROP.instantiate() as StaticProp
	_tree.root.add_child(prop)
	var added_mesh := MeshInstance3D.new()
	added_mesh.mesh = CylinderMesh.new()
	added_mesh.position.x = 4.0
	prop.add_child(added_mesh)
	var added_shape := CollisionShape3D.new()
	added_shape.shape = CylinderShape3D.new()
	added_shape.position.x = 4.0
	prop.add_child(added_shape)
	prop.dimensions = prop.get_natural_size() * 2.0
	var original := prop.get_node("Body") as MeshInstance3D
	_expect(original.scale.is_equal_approx(added_mesh.scale), "old and newly added visuals use the same resize ratio")
	_expect(is_equal_approx(added_shape.shape.get_debug_mesh().get_aabb().size.y,
			added_mesh.mesh.height * added_mesh.scale.y),
		"a newly added collider matches its resized visual")
	var material := StandardMaterial3D.new()
	prop.surface_material = material
	_expect(added_mesh.material_override == material, "Surface Material reaches newly added meshes")
	prop.free()


func _check_prop_markers() -> void:
	print("\n== root markers follow the dimensions of a solid prop")
	var prop := PROP.instantiate() as StaticProp
	var socket := Marker3D.new()
	socket.position = Vector3(2, 1, -3)
	prop.add_child(socket)
	_tree.root.add_child(prop)
	var size := prop.get_natural_size()
	prop.dimensions = size * Vector3(2, 1, 0.5)
	_expect(socket.position.is_equal_approx(Vector3(4, 1, -1.5)), "a socket follows the end of a stretched part")
	var added := Marker3D.new()
	added.position = socket.position
	prop.add_child(added)
	prop.dimensions = Vector3.ZERO
	_expect(socket.position.is_equal_approx(Vector3(2, 1, -3)) and added.position.is_equal_approx(socket.position),
		"original and newly placed sockets return to the same authored position")
	prop.free()


## Interaction areas keep their own reach, including below a visual wrapper and when added after resizing.
func _check_prop_areas() -> void:
	var prop := StaticProp.new()
	prop.position = Vector3(-60, 0, -60)
	var assembly := Node3D.new()
	prop.add_child(assembly)
	var mesh := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(2, 3, 4)
	mesh.mesh = box
	assembly.add_child(mesh)
	var solid := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = box.size
	solid.shape = shape
	prop.add_child(solid)
	var area := Area3D.new()
	area.position = Vector3(10, 0, 0)
	area.collision_layer = 0
	area.collision_mask = 0
	var reach := CollisionShape3D.new()
	var sphere := SphereShape3D.new()
	sphere.radius = 20.0
	reach.shape = sphere
	area.add_child(reach)
	assembly.add_child(area)
	_expect(prop.get_natural_size().is_equal_approx(box.size),
		"a prop's authored bounds exclude even a large offset interaction area")
	_tree.root.add_child(prop)
	var area_pose := area.global_transform
	prop.dimensions = Vector3(4, 4.5, 2)
	_expect(prop.get_natural_size().is_equal_approx(box.size)
			and (mesh.get_aabb().size * mesh.global_basis.get_scale()).is_equal_approx(prop.dimensions),
		"an interaction area does not change the solid object's effective dimensions")
	_expect(area.global_transform.is_equal_approx(area_pose) and reach.shape == sphere
			and is_equal_approx(sphere.radius, 20.0),
		"resizing a wrapped visual preserves the area's transform, shape and world reach")
	var added := area.duplicate() as Area3D
	added.position.x = 15.0
	assembly.add_child(added)
	var added_pose := added.global_transform
	var added_shape: Shape3D = added.get_child(0).shape
	prop.dimensions = Vector3(6, 6, 3)
	_expect(added.global_transform.is_equal_approx(added_pose) and added.get_child(0).shape == added_shape
			and area.global_transform.is_equal_approx(area_pose) and reach.shape == sphere,
		"an area added after the first resize keeps its own authored reach on the next resize")
	solid.free()
	_expect("collision shapes" in " ".join(prop._get_configuration_warnings()),
		"an interaction area alone cannot satisfy the solid prop's collision requirement")
	prop.free()


func _check_animated_prop() -> void:
	print("\n== a resized mountain preserves the crystal's animation rest pose")
	var mountain := (load("res://shared/world/levels/world/mountain/mountain.tscn") as PackedScene).instantiate() as StaticProp
	mountain.dimensions.y = mountain.get_natural_size().y * 2.0
	_tree.root.add_child(mountain)
	var crystal := mountain.get_node("Shrine/CrystalAnchor/Crystal") as MeshInstance3D
	var before := crystal.global_position
	crystal._process(0.0)
	_expect(crystal.global_position.is_equal_approx(before) and is_equal_approx(before.y, 23.5),
		"the first animation frame keeps the preview's resized crystal height")
	await _frames(10)
	_expect(absf(crystal.global_position.y - before.y) <= 0.241,
		"subsequent animation frames bob around the resized rest pose")
	mountain.free()
