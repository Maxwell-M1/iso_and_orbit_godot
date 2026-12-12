extends "res://tests/check_suite.gd"
## Running on open ground and along routes: acceleration and a stop exactly at the point, a new click while braking,
## a reversal at full speed, going around obstacles (a trap, a door in a wall, a maze, a ramp, an unreachable point),
## the ledge guard and a fall from the platform.


func _checks() -> Array[Callable]:
	return [
		_check_start_and_stop,
		_check_reclick_while_braking,
		_check_turn_while_braking,
		_check_reverse_at_full_speed,
		_check_route.bind("around the curved wall", Vector3(12, 0, -6), Vector3(12, 0, -21), 20.0),
		_check_route.bind("out of the fern court and around the wall", Vector3(12, 0, -17), Vector3(12, 0, -21), 20.0),
		_check_route.bind("into the court past the nest", Vector3(15, 0, -10), Vector3(13, 0, -17.6), 10.0),
		_check_route.bind("through the door", Vector3.ZERO, Vector3(-1.5, 0, 14), 20.0),
		_check_route.bind("into the maze", Vector3.ZERO, Vector3(-16, 0, 20), 30.0),
		_check_route.bind("up the ramp", Vector3(10, 0, 18), Vector3(26, 1.6, 18), 20.0),
		_check_route.bind("unreachable crate top", Vector3.ZERO, Vector3(18, 1.2, -2), 20.0, false),
		_check_route.bind("down the ramp, ledge guard on", Vector3(25, 1.6, 18), Vector3(10, 0, 18), 20.0),
		# From the side the ramp is a wall up to 1.6 m high: the path must go around to its front, not climb its side.
		_check_route.bind("from beside the ramp (north) onto the platform",
				Vector3(19, 0, 15.7), Vector3(27, 1.6, 17), 10.0),
		_check_route.bind("from beside the ramp (south) onto the platform",
				Vector3(19, 0, 20.3), Vector3(27, 1.6, 17), 10.0),
		_check_ledge_guard,
		_check_retained_mover,
		_check_collinear_waypoints,
		_check_tilted_navmesh_projection,
		_check_distance_left,
	]


## A retained mover releases global navigation callbacks and rebuilds its active route after returning.
func _check_retained_mover() -> void:
	var view := SubViewport.new()
	view.own_world_3d = true
	_tree.root.add_child(view)
	var body := Node3D.new()
	var mover := NavigationMover.new()
	body.add_child(mover)
	view.add_child(body)
	mover.use_navigation = false
	var destination := Vector3(5, 0, 0)
	mover.move_to(destination)
	mover.compute_velocity(DT)
	mover.use_navigation = true
	var rebuilt := [0]
	mover.path_changed.connect(func() -> void: rebuilt[0] += 1)
	view.remove_child(body)
	_expect(not NavigationServer3D.map_changed.is_connected(mover._on_navigation_map_changed),
			"a retained mover releases its global map subscription while outside the tree")
	var map := view.find_world_3d().navigation_map
	var changed := [0]
	var on_change := func(changed_map: RID) -> void:
		if changed_map == map:
			changed[0] += 1
	NavigationServer3D.map_changed.connect(on_change)
	var before := _error_count()
	var region := NavigationRegion3D.new()
	var mesh := NavigationMesh.new()
	mesh.cell_height = ProjectSettings.get_setting("navigation/3d/default_cell_height")
	mesh.cell_size = ProjectSettings.get_setting("navigation/3d/default_cell_size")
	mesh.vertices = PackedVector3Array([Vector3.ZERO, Vector3.RIGHT, Vector3.FORWARD])
	mesh.add_polygon(PackedInt32Array([0, 1, 2]))
	region.navigation_mesh = mesh
	view.add_child(region)
	var deadline := Time.get_ticks_msec() + 2000
	while changed[0] == 0 and Time.get_ticks_msec() < deadline:
		OS.delay_usec(1000)
		await _tree.process_frame
	_expect(changed[0] > 0 and _error_count() == before,
			"a real navigation-map change cannot query the world of a detached mover")
	NavigationServer3D.map_changed.disconnect(on_change)
	view.add_child(body)
	_expect(NavigationServer3D.map_changed.is_connected(mover._on_navigation_map_changed)
			and mover.has_destination() and mover.get_destination() == destination,
			"a returned mover subscribes again and keeps its destination")
	var state := MoverState.new()
	mover.capture_state(state)
	var needs_rebuild := state.path_dirty
	var velocity := mover.compute_velocity(DT)
	_expect(needs_rebuild and rebuilt[0] == 1 and velocity.is_finite(),
			"a returned mover rebuilds its path against the current navigation map")
	view.queue_free()
	await _ticks(2)


## Collinear intermediate points from 3D mesh projections do not pull the heading off a straight XZ path, while real
## corners and the full 3D point list remain intact.
func _check_collinear_waypoints() -> void:
	var view := SubViewport.new()
	view.own_world_3d = true
	_tree.root.add_child(view)
	var body := Node3D.new()
	var mover := NavigationMover.new()
	mover.use_navigation = false
	body.add_child(mover)
	view.add_child(body)

	var straight_state := MoverState.new()
	straight_state.has_destination = true
	straight_state.destination = Vector3(5.0, 0.0, 0.0)
	straight_state.path_dirty = false
	straight_state.path_index = 0
	straight_state.path = PackedVector3Array([
		Vector3(0.0, 0.1, 0.04),
		Vector3(0.5, 0.05, 0.04),
		Vector3(5.0, 0.05, 0.04),
	])
	body.global_position = Vector3.ZERO
	mover.restore_state(straight_state)
	mover.compute_velocity(DT)
	var collinear_angle := _flat_angle(Vector3.RIGHT, mover.get_heading())
	var remaining_on_straight := mover.get_remaining_path()
	_expect(collinear_angle < 1.0,
			"skips collinear intermediate waypoints when steering so lateral 3D projection shift does not jerk the heading")
	_expect(remaining_on_straight.size() == 2 and remaining_on_straight[0].is_equal_approx(Vector3(0.5, 0.05, 0.04)),
			"preserves 3D intermediate waypoints in get_remaining_path for slope visualization")

	var corner_state := MoverState.new()
	corner_state.has_destination = true
	corner_state.destination = Vector3(0.6, 0.0, 5.0)
	corner_state.path_dirty = false
	corner_state.path_index = 0
	corner_state.speed = 0.0
	corner_state.path = PackedVector3Array([
		Vector3(0.0, 0.05, 0.0),
		Vector3(0.6, 0.05, 0.0),
		Vector3(0.6, 0.05, 5.0),
	])
	body.global_position = Vector3.ZERO
	mover.restore_state(corner_state)
	mover.compute_velocity(DT)
	var corner_angle := _flat_angle(Vector3.RIGHT, mover.get_heading())
	_expect(corner_angle < 0.1, "does not cut a real corner when aiming along the path")

	mover.waypoint_radius = 0.05
	var passed_state := MoverState.new()
	passed_state.has_destination = true
	passed_state.destination = Vector3(5.0, 0.0, 0.0)
	passed_state.path_dirty = false
	passed_state.path_index = 1
	passed_state.speed = 0.0
	passed_state.path = PackedVector3Array([
		Vector3(0.0, 0.1, 0.08),
		Vector3(0.5, 0.05, 0.08),
		Vector3(5.0, 0.05, 0.08),
	])
	body.global_position = Vector3(0.6, 0.0, 0.0)
	mover.restore_state(passed_state)
	mover.compute_velocity(DT)
	var remaining_after_pass := mover.get_remaining_path()
	var passed_angle := _flat_angle(Vector3.RIGHT, mover.get_heading())
	_expect(remaining_after_pass.size() == 1 and remaining_after_pass[0].is_equal_approx(Vector3(5.0, 0.05, 0.08))
			and passed_angle < 2.0,
			"advances past a collinear waypoint already behind the character even with a small waypoint_radius")

	var duplicate_corner_state := MoverState.new()
	duplicate_corner_state.has_destination = true
	duplicate_corner_state.destination = Vector3(5.0, 0.0, 5.0)
	duplicate_corner_state.path_dirty = false
	duplicate_corner_state.path_index = 1
	duplicate_corner_state.speed = 0.0
	duplicate_corner_state.path = PackedVector3Array([
		Vector3(0.0, 0.05, 0.0),
		Vector3(5.0, 0.05, 0.0),
		Vector3(5.0, 0.05, 0.0),
		Vector3(5.0, 0.05, 5.0),
	])
	body.global_position = Vector3(6.0, 0.0, 0.2)
	mover.restore_state(duplicate_corner_state)
	mover.compute_velocity(DT)
	var remaining_at_corner := mover.get_remaining_path()
	_expect(not remaining_at_corner.is_empty() and remaining_at_corner[0].is_equal_approx(Vector3(5.0, 0.05, 0.0)),
			"does not skip a duplicated corner vertex when outside waypoint_radius")

	view.free()


## Vertical endpoint projection onto a hovering tilted navmesh avoids lateral XZ drift without crossing ledges or layers.
func _check_tilted_navmesh_projection() -> void:
	var tilted_view := SubViewport.new()
	tilted_view.own_world_3d = true
	_tree.root.add_child(tilted_view)
	var tilted_body := Node3D.new()
	var tilted_mover := NavigationMover.new()
	tilted_body.add_child(tilted_mover)
	tilted_view.add_child(tilted_body)

	var tilted_map := tilted_view.find_world_3d().navigation_map

	var tilted_region := NavigationRegion3D.new()
	var tilted_mesh := NavigationMesh.new()
	tilted_mesh.cell_height = ProjectSettings.get_setting("navigation/3d/default_cell_height")
	tilted_mesh.cell_size = ProjectSettings.get_setting("navigation/3d/default_cell_size")
	tilted_mesh.vertices = PackedVector3Array([
		Vector3(0.0, 0.05, -1.0),
		Vector3(1.0, 0.05, -1.0),
		Vector3(4.0, 0.05, -1.0),
		Vector3(4.0, 0.65, 1.0),
		Vector3(1.0, 0.65, 1.0),
		Vector3(0.0, 0.65, 1.0),
	])
	tilted_mesh.add_polygon(PackedInt32Array([0, 5, 4, 1]))
	tilted_mesh.add_polygon(PackedInt32Array([1, 4, 3, 2]))
	tilted_region.navigation_mesh = tilted_mesh
	tilted_view.add_child(tilted_region)

	var raw_path := PackedVector3Array()
	var deadline := Time.get_ticks_msec() + 2000
	while Time.get_ticks_msec() < deadline:
		if NavigationServer3D.map_get_iteration_id(tilted_map) > 0:
			raw_path = NavigationServer3D.map_get_path(
					tilted_map, Vector3(0.5, 0.0, 0.0), Vector3(3.5, 0.0, 0.0), true, 1)
			if raw_path.size() >= 2:
				break
		OS.delay_usec(1000)
		await _tree.process_frame

	tilted_body.global_position = Vector3(0.5, 0.0, 0.0)
	tilted_mover.use_navigation = true
	tilted_mover.move_to(Vector3(3.5, 0.0, 0.0))
	tilted_mover.compute_velocity(DT)
	var tilted_state := MoverState.new()
	tilted_mover.capture_state(tilted_state)
	_expect(raw_path.size() >= 2 and _flat_distance(raw_path[0], Vector3(0.5, 0.0, 0.0)) > 0.05 \
			and tilted_state.path.size() >= 2 and _flat_distance(tilted_state.path[0], Vector3(0.5, 0.0, 0.0)) < 0.005,
			"projects path start vertically onto a tilted navigation mesh without lateral shift")
	_expect(raw_path.size() >= 2 \
			and _flat_distance(raw_path[raw_path.size() - 1], Vector3(3.5, 0.0, 0.0)) > 0.05 \
			and tilted_state.path.size() >= 2 \
			and _flat_distance(tilted_state.path[tilted_state.path.size() - 1], Vector3(3.5, 0.0, 0.0)) < 0.005,
			"projects path end vertically onto a tilted navigation mesh without lateral shift")
	_expect(_flat_angle(Vector3.RIGHT, tilted_mover.get_heading()) < 0.5,
			"keeps straight heading on a tilted navigation mesh with intermediate polygon edges")

	tilted_view.queue_free()

	var layered_view := SubViewport.new()
	layered_view.own_world_3d = true
	_tree.root.add_child(layered_view)
	var layered_body := Node3D.new()
	var layered_mover := NavigationMover.new()
	layered_body.add_child(layered_mover)
	layered_view.add_child(layered_body)

	var layered_map := layered_view.find_world_3d().navigation_map

	var ground_region := NavigationRegion3D.new()
	var ground_mesh := NavigationMesh.new()
	ground_mesh.cell_height = ProjectSettings.get_setting("navigation/3d/default_cell_height")
	ground_mesh.cell_size = ProjectSettings.get_setting("navigation/3d/default_cell_size")
	ground_mesh.vertices = PackedVector3Array([
		Vector3(0.0, 0.05, -1.0),
		Vector3(4.0, 0.05, -1.0),
		Vector3(4.0, 0.05, 1.0),
		Vector3(0.0, 0.05, 1.0),
	])
	ground_mesh.add_polygon(PackedInt32Array([0, 3, 2, 1]))
	ground_region.navigation_mesh = ground_mesh
	layered_view.add_child(ground_region)

	var upper_region := NavigationRegion3D.new()
	var upper_mesh := NavigationMesh.new()
	upper_mesh.cell_height = ProjectSettings.get_setting("navigation/3d/default_cell_height")
	upper_mesh.cell_size = ProjectSettings.get_setting("navigation/3d/default_cell_size")
	upper_mesh.vertices = PackedVector3Array([
		Vector3(0.0, 0.60, -1.0),
		Vector3(1.5, 0.60, -1.0),
		Vector3(1.5, 0.60, 1.0),
		Vector3(0.0, 0.60, 1.0),
	])
	upper_mesh.add_polygon(PackedInt32Array([0, 3, 2, 1]))
	upper_region.navigation_mesh = upper_mesh
	layered_view.add_child(upper_region)

	var other_layer_region := NavigationRegion3D.new()
	other_layer_region.navigation_layers = 2
	var other_layer_mesh := NavigationMesh.new()
	other_layer_mesh.cell_height = ProjectSettings.get_setting("navigation/3d/default_cell_height")
	other_layer_mesh.cell_size = ProjectSettings.get_setting("navigation/3d/default_cell_size")
	other_layer_mesh.vertices = PackedVector3Array([
		Vector3(0.0, 0.15, -1.0),
		Vector3(4.0, 0.15, -1.0),
		Vector3(4.0, 0.35, 1.0),
		Vector3(0.0, 0.35, 1.0),
	])
	other_layer_mesh.add_polygon(PackedInt32Array([0, 3, 2, 1]))
	other_layer_region.navigation_mesh = other_layer_mesh
	layered_view.add_child(other_layer_region)

	var layered_deadline := Time.get_ticks_msec() + 2000
	while Time.get_ticks_msec() < layered_deadline:
		if NavigationServer3D.map_get_iteration_id(layered_map) > 0 \
				and not NavigationServer3D.map_get_path(
					layered_map, Vector3(0.5, 0.6, 0.0), Vector3(1.0, 0.6, 0.0), true, 1).is_empty() \
				and not NavigationServer3D.map_get_path(
					layered_map, Vector3(2.5, 0.05, 0.0), Vector3(3.5, 0.05, 0.0), true, 1).is_empty() \
				and not NavigationServer3D.map_get_path(
					layered_map, Vector3(2.5, 0.25, 0.0), Vector3(3.5, 0.25, 0.0), true, 2).is_empty():
			break
		OS.delay_usec(1000)
		await _tree.process_frame

	layered_mover.navigation_layers = 1
	layered_body.global_position = Vector3(1.75, 0.55, 0.0)
	layered_mover.move_to(Vector3(0.5, 0.55, 0.0))
	layered_mover.compute_velocity(DT)
	var ledge_state := MoverState.new()
	layered_mover.capture_state(ledge_state)
	_expect(not ledge_state.path.is_empty() and ledge_state.path[0].y > 0.5,
			"keeps a point just past an upper platform edge on the platform instead of dropping to the floor below")

	layered_body.global_position = Vector3(2.5, 0.0, 0.0)
	layered_mover.move_to(Vector3(3.5, 0.0, 0.0))
	layered_mover.compute_velocity(DT)
	var layer_state := MoverState.new()
	layered_mover.capture_state(layer_state)
	_expect(not layer_state.path.is_empty() and layer_state.path[0].y < 0.1,
			"ignores navigation regions outside navigation_layers during vertical projection")

	layered_view.queue_free()
	await _ticks(2)


func _check_start_and_stop() -> void:
	print("\n== start and stop on open ground")
	await _teleport(Vector3.ZERO)
	var target := Vector3(8, 0, -2)
	var run := await _run_until_arrived(target, 10.0)
	var speeds: PackedFloat32Array = run.speeds
	var max_speed := _max(speeds)
	var reach_time := -1.0
	for i in speeds.size():
		if speeds[i] >= 0.95 * _mover.settings.max_speed:
			reach_time = (i + 1) * DT
			break
	print("speed profile, first 14 ticks: ", _fmt(speeds.slice(0, 14)))
	print("speed profile, last 16 ticks:  ", _fmt(speeds.slice(-16)))
	print("max speed %.2f, 95%% reached at %.3f s, arrival %.3f s, final error %.4f m, backtrack %.4f m" % [
		max_speed, reach_time, run.time, run.error, run.backtrack])
	# The limits come from the character settings: with constant acceleration, 95% of the speed is reached in 0.95 of
	# the acceleration time.
	var settings := _mover.settings
	_expect(run.arrived, "arrived")
	_expect(absf(reach_time - 0.95 * settings.acceleration_time) <= 2.0 * DT,
			"reaches full speed in acceleration_time (%.2f s)" % settings.acceleration_time)
	_expect(run.error < 0.05, "stops at the clicked point")
	_expect(run.backtrack < 0.002, "no overshoot")
	var stop_ticks := 0
	for i in range(speeds.size() - 1, -1, -1):
		if speeds[i] >= 0.95 * max_speed:
			break
		stop_ticks += 1
	print("braking from 95%% to stop: %.3f s" % (stop_ticks * DT))
	_expect(absf(stop_ticks * DT - 0.95 * settings.stop_time) <= 3.0 * DT,
			"stops in stop_time (%.2f s)" % settings.stop_time)


func _check_reclick_while_braking() -> void:
	print("\n== new click while braking, same direction")
	await _teleport(Vector3.ZERO)
	_arrived = false
	_mover.move_to(Vector3(8, 0, -2))
	await _wait_until_braking()
	var speed_at_click := _mover.get_speed()
	_mover.move_to(Vector3(16, 0, -4))
	var after := PackedFloat32Array()
	for i in 20:
		await _tree.physics_frame
		after.append(_mover.get_speed())
	print("speed at re-click %.2f, next ticks: %s" % [speed_at_click, _fmt(after)])
	_expect(speed_at_click > 0.5, "re-click happened while still moving")
	_expect(_min(after) >= speed_at_click - 0.01, "speed is kept and grows from the current value")
	var run := await _run_until_arrived(Vector3(16, 0, -4), 10.0, false)
	_expect(run.arrived and run.error < 0.05, "arrives at the second point")


func _check_turn_while_braking() -> void:
	print("\n== new click while braking, 90 degrees to the side")
	await _teleport(Vector3.ZERO)
	_mover.move_to(Vector3(8, 0, -2))
	await _wait_until_braking()
	var turn_start := _player.global_position
	_mover.move_to(turn_start + Vector3(-2, 0, -8).normalized() * 6.0)
	var speeds := PackedFloat32Array()
	for i in 30:
		await _tree.physics_frame
		speeds.append(_mover.get_speed())
	print("speeds after side click: ", _fmt(speeds))
	var run := await _run_until_arrived(turn_start + Vector3(-2, 0, -8).normalized() * 6.0, 10.0, false)
	_expect(run.arrived and run.error < 0.05, "arrives after the turn")


## Waits until the character accelerates to full speed and then, while braking, drops it by half.
func _wait_until_braking() -> void:
	var peaked := false
	for i in 600:
		await _tree.physics_frame
		if _mover.get_speed() >= 0.95 * _mover.settings.max_speed:
			peaked = true
		elif peaked and _mover.get_speed() < 0.5 * _mover.settings.max_speed:
			return


func _check_reverse_at_full_speed() -> void:
	print("\n== click behind the player at full speed")
	await _teleport(Vector3(-6, 0, 0))
	_mover.move_to(Vector3(8, 0, 0))
	for i in 600:
		await _tree.physics_frame
		if _player.global_position.x > -1.0:
			break
	var turn_start := _player.global_position
	var back := Vector3(-8, 0, 0)
	_mover.move_to(back)
	var speeds := PackedFloat32Array()
	var max_forward := 0.0
	var max_side := 0.0
	var reversed_at := -1.0
	for i in roundi(1.0 / DT):
		await _tree.physics_frame
		speeds.append(_mover.get_speed())
		var offset := _player.global_position - turn_start
		max_forward = maxf(max_forward, offset.x)
		max_side = maxf(max_side, absf(offset.z))
		if reversed_at < 0.0 and _player.velocity.x < -0.9 * _mover.settings.max_speed:
			reversed_at = (i + 1) * DT
	print("speeds: ", _fmt(_every(speeds, 2)))
	print("carried forward %.2f m, side swing %.2f m, back at 90%% speed after %.2f s" % [
		max_forward, max_side, reversed_at])
	# The limits grow with the acceleration and stop times: the slower the braking, the farther it carries on.
	var settings := _mover.settings
	var arc_limit := settings.max_speed * settings.stop_time
	_expect(max_forward < arc_limit and max_side < arc_limit, "turns around in an arc under %.2f m" % arc_limit)
	_expect(reversed_at > 0.0 and reversed_at < settings.stop_time + settings.acceleration_time + 0.15,
			"runs back at speed quickly")
	var run := await _run_until_arrived(back, 10.0, false)
	_expect(run.arrived and run.error < 0.05, "arrives behind")


## The 8 × 8 m platform, 1.6 m high: x from 22 to 30, z from 14 to 22. Running north leads to the edge z = 14.
func _check_ledge_guard() -> void:
	print("\n== ledge guard on the 1.6 m platform")
	var guard: LedgeGuard = _player.ledge_guard
	guard.enabled = true

	await _teleport(Vector3(25, 1.6, 17))
	_mover.steer(Vector3.FORWARD)
	for i in 120:
		await _tree.physics_frame
	var stop := _player.global_position
	var stop_speed := _flat_speed(_player.get_real_velocity())
	print("straight at the edge: stopped at z %.3f (edge 14, margin %.2f), y %.3f, speed %.2f, on floor %s" % [
		stop.z, guard.edge_margin, stop.y, stop_speed, _player.is_on_floor()])
	_expect(stop.z >= 14.0 + 0.85 * guard.edge_margin and absf(stop.y - 1.6) < 0.02 and _player.is_on_floor(),
			"stops edge_margin before the edge, stays on top")
	_expect(stop_speed < 0.05, "does not creep over the edge")

	await _teleport(Vector3(23, 1.6, 17))
	_mover.steer(Vector3(1, 0, -1))
	var slide_speeds := PackedFloat32Array()
	var lowest := 1.6
	for i in 150:
		await _tree.physics_frame
		lowest = minf(lowest, _player.global_position.y)
		if _player.global_position.z < 14.3 and _player.global_position.x < 29.0:
			slide_speeds.append(_flat_speed(_player.get_real_velocity()))
	var corner := _player.global_position
	var wall_slide := _mover.settings.max_speed * cos(PI / 4.0)
	var slide := _median(slide_speeds)
	print(("45 degrees to the edge: slide speed %.2f m/s (wall slide %.2f), %d ticks along the edge, " +
			"lowest y %.3f, end %s") % [
		slide, wall_slide, slide_speeds.size(), lowest, corner.snapped(Vector3.ONE * 0.01)])
	_expect(absf(slide - wall_slide) < 0.4, "slides along the edge like along a wall")
	_expect(lowest > 1.58 and corner.x <= 30.0 and corner.z >= 14.0, "slides into the corner and stays on top")

	guard.enabled = false
	await _teleport(Vector3(25, 1.6, 17))
	_mover.steer(Vector3.FORWARD)
	var left_at := -1.0
	var landed_at := -1.0
	var time := 0.0
	while time < 3.0 and landed_at < 0.0:
		await _tree.physics_frame
		time += DT
		if left_at < 0.0 and _player.global_position.y < 1.59:
			left_at = time
		elif left_at > 0.0 and _player.is_on_floor() and _player.global_position.y < 0.05:
			landed_at = time
	var fall_time := landed_at - left_at
	var expected := sqrt(2.0 * 1.6 / (absf(_player.get_gravity().y) * _player.gravity_scale))
	print("guard off: fell 1.6 m in %.2f s (free fall with gravity_scale %.1f: %.2f s)" % [
		fall_time, _player.gravity_scale, expected])
	_expect(left_at > 0.0 and landed_at > 0.0, "guard off: runs off the edge and lands")
	_expect(absf(fall_time - expected) < 0.1, "falls fast (gravity_scale)")
	guard.enabled = true
	await _teleport(Vector3.ZERO)


## NavigationMover.get_distance_left(): 0 when idle or steering, tracks full cornered path length while navigating,
## decreases to 0 on arrival, and the demo HUD shows it next to speed while a destination is active.
func _check_distance_left() -> void:
	print("\n== NavigationMover.get_distance_left and HUD distance readout")
	await _teleport(Vector3(12, 0, -6))
	var idle_left := _mover.get_distance_left()
	_mover.steer(Vector3.RIGHT)
	await _ticks(5)
	var steer_left := _mover.get_distance_left()
	_mover.stop()
	await _ticks_until_stopped(60)
	await _teleport(Vector3(12, 0, -6))

	var target := Vector3(12, 0, -21)
	var straight := _flat_distance(_player.global_position, target)
	_mover.move_to(target)
	await _ticks(2)
	var start_left := _mover.get_distance_left()
	var remaining := _mover.get_remaining_path()
	var manual_path_length := 0.0
	if not remaining.is_empty():
		manual_path_length = _flat_distance(_player.global_position, remaining[0])
		for index in range(remaining.size() - 1):
			manual_path_length += _flat_distance(remaining[index], remaining[index + 1])
	await _frames(2)
	var hint := _main.get_node(^"ControlsHint") as DemoControlsHint
	var hud_while_moving := hint.get_speed_text()
	await _ticks(45)
	var mid_left := _mover.get_distance_left()
	# A new destination before the next tick: its path is not searched yet, so the distance is the straight one to it,
	# never what is left of the old path.
	var retarget := Vector3(20, 0, -6)
	_mover.move_to(retarget)
	var retarget_left := _mover.get_distance_left()
	var retarget_straight := _flat_distance(_player.global_position, retarget)
	_mover.move_to(target)
	var run := await _run_until_arrived(target, 20.0, false)
	await _frames(2)
	var end_left := _mover.get_distance_left()
	var hud_after := hint.get_speed_text()
	await _teleport(Vector3.ZERO)
	print(("idle %.2f, steering %.2f; detour start %.2f m (path %.2f m, straight %.2f m) -> mid %.2f m -> end %.2f m; "
			+ "HUD \"%s\" -> \"%s\"") % [idle_left, steer_left, start_left, manual_path_length, straight, mid_left,
			end_left, hud_while_moving, hud_after])
	_expect(idle_left == 0.0 and steer_left == 0.0, "get_distance_left is 0 when idle or steering")
	_expect(start_left > straight + 1.0 and absf(start_left - manual_path_length) < 0.05,
			"get_distance_left follows the full navigation path around obstacles")
	_expect(mid_left < start_left - 1.0 and run.arrived and end_left == 0.0,
			"get_distance_left decreases along the run and returns to 0 on arrival")
	print("retargeted before the next tick: %.2f m left, straight %.2f m" % [retarget_left, retarget_straight])
	_expect(absf(retarget_left - retarget_straight) < 0.001,
			"right after move_to() the distance is the straight one to the new destination, not the old path's")
	_expect(hud_while_moving.contains("·") and hud_while_moving.ends_with("m") and not hud_after.contains("·"),
			"the HUD shows remaining distance next to speed while navigating and hides it on arrival")
