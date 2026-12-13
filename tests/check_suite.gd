extends RefCounted
## The base of a check suite for [code]tests/run_checks.gd[/code]: the main scene nodes, waiting for ticks, mouse
## and keyboard events, verifying expectations and simple statistics over measurements.
##
## A suite is a [code]tests/*_checks.gd[/code] file that extends this script: it lists its checks in [method _checks]
## in the order they run. A check is a function without parameters (or with parameters bound with
## [method Callable.bind]): it puts the character where needed ([method _teleport]), acts, prints measurements and
## verifies them with [method _expect]. Whatever a check has changed (node properties, settings), it restores
## itself: the suites run one after another on the same main scene, and when only some of the suites run, on a
## fresh one.
##
## Do not use as types, here or in the suites, the classes that access the Settings autoload (the settings window
## controls): the check scripts are compiled before the autoload names appear, and such a class will not compile.
## The settings node itself is [code]_tree.root.get_node(^"Settings")[/code].

## Where the checks' own ground lies ([method _strip]): far from every level, so that what a level puts where never
## stands in the way of the checks that need open ground.
const STRIP_ORIGIN := Vector3(0, 0, 300)
## The size of the checks' own ground: from west to east and from north to south.
const STRIP_SIZE := Vector2(120, 50)

## The duration of one physics tick at the project's configured physics rate.
static var DT := 1.0 / Engine.physics_ticks_per_second

static var _fixture_directory := "res://.godot/check-fixtures/%d-%d" % [
	OS.get_process_id(), Time.get_ticks_usec(),
]


## A path for a generated fixture. Each test process has its own directory inside the checkout's cache.
static func fixture_path(file_name: String) -> String:
	var error := DirAccess.make_dir_recursive_absolute(_fixture_directory)
	if error != OK:
		push_error("Cannot create check fixture directory %s: %s" % [_fixture_directory, error_string(error)])
	return _fixture_directory.path_join(file_name)


## The executable and prefix arguments for a child Godot process. An empty result means an invalid override.
static func godot_command() -> PackedStringArray:
	var override := OS.get_environment("ISO_ORBIT_TEST_GODOT_COMMAND")
	if override.is_empty():
		return PackedStringArray([OS.get_executable_path()])
	var command: Variant = JSON.parse_string(override)
	if not command is Array or command.is_empty() or not command[0] is String or command[0].is_empty():
		return PackedStringArray()
	for argument: Variant in command:
		if not argument is String:
			return PackedStringArray()
	return PackedStringArray(command)


## How many expectations passed.
var passed := 0
## How many expectations failed.
var failures := 0

var _tree: SceneTree
var _main: Node3D
var _hero: PlayableHero
var _levels: LevelHost
var _player: GroundCharacter
var _mover: NavigationMover
var _rig: OrbitCameraRig
var _camera: Camera3D
var _marker: Node3D
var _input: PointClickMoveInput
var _actions: CharacterActionInput
# The character has reached the destination (NavigationMover.arrived): for _run_until_arrived().
var _arrived := false
# The running check has printed what the network did ([method _print_network]).
var _network_printed := false
# The checks' own ground while the suite uses it ([method _strip]).
var _strip_stand: NavigationRegion3D


## Take the nodes of the main scene [param main], which is already in the tree [param tree].
func setup(tree: SceneTree, main: Node3D) -> void:
	_tree = tree
	_main = main
	_hero = main.get_node("Hero")
	_levels = main.get_node("Levels")
	_player = _hero.character
	_mover = _hero.mover
	_rig = _hero.camera_rig
	_camera = _hero.camera
	_marker = _hero.click_marker
	_input = _hero.input
	_actions = _hero.actions


## Run the suite's checks in order.
func run_checks() -> void:
	_mover.arrived.connect(_on_arrived)
	for check: Callable in _checks():
		_network_printed = false
		await check.call()
		# A check that slows or stops time sets it back itself, but a crashed one cannot: the next check runs at
		# full speed.
		Engine.time_scale = 1.0
	_mover.arrived.disconnect(_on_arrived)
	if _strip_stand != null:
		# The next suite finds the character on the level, not over the ground that goes.
		if _player.global_position.distance_to(STRIP_ORIGIN) < STRIP_SIZE.length():
			await _teleport(Vector3.ZERO)
		_strip_stand.queue_free()
		_strip_stand = null
		await _tree.physics_frame


## The suite's checks in the order they run. Every suite overrides this.
func _checks() -> Array[Callable]:
	return []


func _on_arrived() -> void:
	_arrived = true


## A route by click from [param from] to [param to]: whether the character arrived within [param max_time] seconds
## without getting stuck; with [param reachable], also exactly at the point and on the right floor (toward an
## unreachable point, the character goes to the nearest reachable one).
func _check_route(title: String, from: Vector3, to: Vector3, max_time: float, reachable := true) -> void:
	print("\n== route: %s" % title)
	await _teleport(from)
	var run := await _run_until_arrived(to, max_time)
	var straight := Vector2(to.x - from.x, to.z - from.z).length()
	print("arrived %s in %.2f s, walked %.2f m (straight %.2f m), end %s, error %.3f m, stuck ticks %d" % [
		run.arrived, run.time, run.walked, straight, _player.global_position.snapped(Vector3.ONE * 0.01), run.error,
		run.stuck])
	_expect(run.arrived, "%s: arrived" % title)
	if reachable:
		_expect(run.error < 0.05, "%s: at the target" % title)
		_expect(absf(_player.global_position.y - to.y) < 0.1, "%s: on the right floor" % title)
	_expect(run.stuck < 6, "%s: not stuck" % title)


func _teleport(position: Vector3) -> void:
	_player.teleport(position)
	for i in 3:
		await _tree.physics_frame


## A point on the checks' own ground: [param along] meters east of its middle, [param across] meters south of its
## middle line (north when negative), [param height] meters up. The ground is a flat floor with its navigation mesh,
## built when a check first asks for a point on it, with the navigation settings of the current level; it goes when
## the suite's checks are over.
func _strip(along: float, across := 0.0, height := 0.0) -> Vector3:
	if _strip_stand == null:
		_build_strip()
	return STRIP_ORIGIN + Vector3(along, height, across)


func _build_strip() -> void:
	# Nothing of a level may stand there: the checks would measure it instead of the character.
	var probe := BoxShape3D.new()
	probe.size = Vector3(STRIP_SIZE.x, 4.0, STRIP_SIZE.y)
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = probe
	query.transform = Transform3D(Basis(), STRIP_ORIGIN + Vector3(0, 2.1, 0))
	query.exclude = [_player.get_rid()]
	for hit: Dictionary in _main.get_world_3d().direct_space_state.intersect_shape(query, 4):
		push_error("The checks' own ground at %s is not clear: %s stands there." % [STRIP_ORIGIN,
			(hit.collider as Node).get_path()])
	var settings := NavigationMesh.new()
	var level := _levels.get_current_level()
	var regions: Array[Node] = []
	if level != null:
		regions = level.find_children("*", "NavigationRegion3D", true, false)
	if not regions.is_empty() and (regions[0] as NavigationRegion3D).navigation_mesh != null:
		settings = (regions[0] as NavigationRegion3D).navigation_mesh.duplicate() as NavigationMesh
		settings.clear()
	settings.geometry_source_geometry_mode = NavigationMesh.SOURCE_GEOMETRY_ROOT_NODE_CHILDREN
	settings.geometry_parsed_geometry_type = NavigationMesh.PARSED_GEOMETRY_STATIC_COLLIDERS
	var box := BoxShape3D.new()
	box.size = Vector3(STRIP_SIZE.x, 1.0, STRIP_SIZE.y)
	var shape := CollisionShape3D.new()
	shape.shape = box
	shape.position.y = -0.5
	var ground := StaticBody3D.new()
	ground.add_child(shape)
	_strip_stand = NavigationRegion3D.new()
	_strip_stand.name = "ChecksStrip"
	_strip_stand.navigation_mesh = settings
	_strip_stand.position = STRIP_ORIGIN
	_strip_stand.add_child(ground)
	_tree.root.add_child(_strip_stand)
	_strip_stand.bake_navigation_mesh(false)


## Runs to [param target] until it arrives or the time runs out. Returns the measurements.
func _run_until_arrived(target: Vector3, max_time: float, issue_command := true) -> Dictionary:
	_arrived = false
	if issue_command:
		_mover.move_to(target)
	var speeds := PackedFloat32Array()
	var distances := PackedFloat32Array()
	var walked := 0.0
	var stuck := 0
	var previous := _player.global_position
	var time := 0.0
	while not _arrived and time < max_time:
		await _tree.physics_frame
		time += DT
		var position := _player.global_position
		var step := _flat_distance(previous, position)
		walked += step
		if _mover.get_speed() > 1.0 and step < _mover.get_speed() * DT * 0.2:
			stuck += 1
		previous = position
		speeds.append(_mover.get_speed())
		distances.append(_flat_distance(position, _mover.get_destination()))
	# A few more ticks: the character must not move on.
	for i in 10:
		await _tree.physics_frame
	var backtrack := 0.0
	for i in range(1, distances.size()):
		if distances[i] < 1.0:
			backtrack = maxf(backtrack, distances[i] - distances[i - 1])
	return {
		arrived = _arrived,
		time = time,
		speeds = speeds,
		walked = walked,
		stuck = stuck,
		backtrack = backtrack,
		error = _flat_distance(_player.global_position, target),
	}


func _settle_camera() -> void:
	for i in 60:
		await _tree.process_frame


func _ticks(count: int) -> void:
	for i in count:
		await _tree.physics_frame


func _frames(count: int) -> void:
	for i in count:
		await _tree.process_frame


## How many engine and script errors have come so far ([code]tests/run_checks.gd[/code] counts them, except the
## expected ones).
func _error_count() -> int:
	return _tree.call(&"get_error_count")


## Adds to [param found] the 3D nodes of the main scene whose transform is not finite (INF or NaN): their paths from
## the scene as keys.
func _find_non_finite(found: Dictionary) -> void:
	for node: Node in _main.find_children("*", "Node3D", true, false):
		if not (node as Node3D).transform.is_finite():
			found[str(_main.get_path_to(node))] = true


## Waits for physics ticks until [param condition] becomes true, but no more than [param max_ticks].
func _wait_until(condition: Callable, max_ticks: int) -> void:
	for i in max_ticks:
		if condition.call():
			return
		await _tree.physics_frame


## A jump in place at [param at]: the vertical speed after every tick in the air, from the take-off to the landing.
func _record_jump(at: Vector3) -> PackedFloat32Array:
	await _teleport(at)
	_player.jump()
	var speeds := PackedFloat32Array()
	for i in 600:
		await _tree.physics_frame
		if not _player.is_on_floor():
			speeds.append(_player.velocity.y)
		elif not speeds.is_empty():
			break
	return speeds


## Waits until the character stops (no more than [param max_ticks]). Returns the time in seconds or −1.
func _ticks_until_stopped(max_ticks: int) -> float:
	for i in max_ticks:
		if not _mover.is_moving() and _mover.get_speed() == 0.0:
			return i * DT
		await _tree.physics_frame
	return -1.0


## Press and release a key. [param shift] is whether Shift is held meanwhile (this is how the event carries
## modifiers).
func _send_key(keycode: Key, shift := false) -> void:
	for pressed: bool in [true, false]:
		var event := InputEventKey.new()
		event.keycode = keycode
		event.physical_keycode = keycode
		event.pressed = pressed
		event.shift_pressed = shift
		Input.parse_input_event(event)


## [param position] is in viewport coordinates. The engine receives events in window coordinates, and the headless
## window is 64 × 64 with a base size of 1152 × 648, so convert back through the final transform of the root.
func _send_button(button: MouseButton, pressed: bool, position: Vector2) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = button
	event.pressed = pressed
	event.position = _tree.root.get_final_transform() * position
	event.global_position = event.position
	event.factor = 1.0
	Input.parse_input_event(event)


func _send_motion(position: Vector2, relative: Vector2) -> void:
	var event := InputEventMouseMotion.new()
	event.position = _tree.root.get_final_transform() * position
	event.global_position = event.position
	event.relative = relative
	event.screen_relative = relative
	Input.parse_input_event(event)


## Where the character model faces, horizontally.
func _visual_forward() -> Vector3:
	var look := -_player.visual.global_basis.z
	return Vector3(look.x, 0.0, look.z).normalized()


func _camera_forward() -> Vector3:
	return -_camera.global_basis.z


## The horizontal angle between directions, in degrees.
static func _flat_angle(a: Vector3, b: Vector3) -> float:
	return rad_to_deg(absf(Vector2(a.x, a.z).angle_to(Vector2(b.x, b.z))))


func _expect(condition: bool, what: String) -> void:
	if condition:
		passed += 1
		print("  ok: ", what)
	else:
		failures += 1
		print("  FAIL: ", what)
		# What the network did, at the check's first failure while it has sessions.
		if not _network_printed:
			_network_printed = _print_network()


## Prints the debug facts and the protocol log of each network session in the tree: each node that has
## [code]get_debug_facts()[/code] and [code]get_debug_log()[/code]. Found by the methods, not by a class, so that the
## checks run without the network addon too. Returns whether there was one.
func _print_network() -> bool:
	if _tree == null:
		return false
	var printed := false
	for node in _tree.root.find_children("*", "", true, false):
		if node.has_method(&"get_debug_facts") and node.has_method(&"get_debug_log"):
			printed = true
			print("  network facts of %s: %s" % [node.get_path(), JSON.stringify(node.call(&"get_debug_facts"))])
			for line: String in node.call(&"get_debug_log"):
				print("    ", line)
	return printed


## Moves each node of the running game whose script lies in one of [param folders] to a new parent beside its own and
## back, as a game may move it, and returns a line for each node whose incoming signal connections differ afterwards.
## A node that connects in [code]_ready[/code] (which runs once) and disconnects in [code]_exit_tree[/code] (which runs
## on every exit) loses its connections on the way; one that connects in [code]_enter_tree[/code] keeps them.
func _nodes_losing_connections(folders: Array[String]) -> PackedStringArray:
	var nodes: Array[Node] = []
	var pending: Array[Node] = [_tree.root]
	while not pending.is_empty():
		var node: Node = pending.pop_back()
		pending.append_array(node.get_children())
		var script := node.get_script() as Script
		var inside := func(folder: String) -> bool: return script.resource_path.begins_with(folder)
		if script != null and folders.any(inside):
			nodes.append(node)
	var lost := PackedStringArray()
	for node in nodes:
		var before := _incoming_connections(node)
		var parent := node.get_parent()
		var index := node.get_index()
		var holder: Node = Node3D.new() if parent is Node3D else Node.new()
		parent.add_child(holder)
		node.reparent(holder)
		node.reparent(parent)
		parent.move_child(node, index)
		holder.free()
		var after := _incoming_connections(node)
		if before != after:
			lost.append("%s: %s, then %s" % [node.name, before, after])
	return lost


# The signal connections to the methods of [param node], one sorted line each.
static func _incoming_connections(node: Node) -> PackedStringArray:
	var lines := PackedStringArray()
	for connection: Dictionary in node.get_incoming_connections():
		var source: Signal = connection.signal
		lines.append("%d.%s → %s" % [source.get_object_id(), source.get_name(),
				(connection.callable as Callable).get_method()])
	lines.sort()
	return lines


## Whether [param a] and [param b] hold the same values, one by one. Unlike [code]==[/code] between arrays, it does not
## take a NaN for the same as a NaN.
static func _same_values(a: Array, b: Array) -> bool:
	if a.size() != b.size():
		return false
	for i in a.size():
		if a[i] != b[i]:
			return false
	return true


static func _flat_distance(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


static func _flat_speed(velocity: Vector3) -> float:
	return Vector2(velocity.x, velocity.z).length()


static func _median(values: PackedFloat32Array) -> float:
	if values.is_empty():
		return 0.0
	var sorted := values.duplicate()
	sorted.sort()
	return sorted[int(sorted.size() / 2.0)]


static func _max(values: PackedFloat32Array) -> float:
	var result := -INF
	for value: float in values:
		result = maxf(result, value)
	return result


static func _min(values: PackedFloat32Array) -> float:
	var result := INF
	for value: float in values:
		result = minf(result, value)
	return result


## The largest difference between two series, value by value; INF if their lengths differ.
static func _largest_difference(a: PackedFloat32Array, b: PackedFloat32Array) -> float:
	if a.size() != b.size():
		return INF
	var largest := 0.0
	for i in a.size():
		largest = maxf(largest, absf(a[i] - b[i]))
	return largest


## After how many seconds the value first dropped to [param limit]; -1 if it never did.
static func _first_time_at_most(values: PackedFloat32Array, limit: float) -> float:
	for i in values.size():
		if values[i] <= limit:
			return (i + 1) * DT
	return -1.0


static func _every(values: PackedFloat32Array, step: int) -> PackedFloat32Array:
	var result := PackedFloat32Array()
	for i in range(0, values.size(), step):
		result.append(values[i])
	return result


static func _fmt(values: PackedFloat32Array) -> String:
	var parts := PackedStringArray()
	for value: float in values:
		parts.append("%.2f" % value)
	return " ".join(parts)
