@tool
class_name NavigationMover
extends Node
## Leads the character to a destination along a navigation path: goes around obstacles, accelerates smoothly and
## stops exactly at the point.
##
## The component is added as a child of the character ([Node3D], usually [CharacterBody3D]). It does not move the
## body itself: every physics tick the owner calls [method compute_velocity] and applies the horizontal velocity.
## This way gravity, jumps and [method CharacterBody3D.move_and_slide] stay in one place, in the body.
##
## Two modes:
## - [method move_to]: to a point along a navigation path, stopping exactly at the point;
## - [method steer]: in a given direction directly, without pathfinding, until [method stop] or [method move_to] is
##   called. The character then gets around obstacles by the body sliding along them.
##
## The path comes from [NavigationServer3D] for the character's world map. Path points are passed by distances in the
## horizontal plane: the baked navigation mesh hovers above the ground (with Recast, by about two
## [member NavigationMesh.cell_height]), and a 3D comparison with the character's feet would be off by that height.
## If the world has no navigation, the character runs to the point directly.
## Leaving the tree releases the navigation-map subscription. On return the destination remains, and its path is
## rebuilt against the current world.
##
## For network play and replays, every command comes out of [signal command_given], [method apply_command] gives it
## again, and [method capture_state] with [method restore_state] save and bring back everything the mover changes from
## tick to tick ([MoverState]).

## A command came: [method move_to], [method steer], [method stop], [method halt] or [method face], by its name and its
## vectors; a command with fewer vectors ([constant COMMANDS]) gives [constant Vector3.ZERO] for the rest. For
## example [method steer] gives [code]&"steer", direction, facing[/code]. [method apply_command] gives it again. A
## network peer records the commands of a player's character to send them to the server and to replay them after a
## correction. Not for [method reset], which is no command: it comes with putting the character elsewhere.
signal command_given(command: StringName, first: Vector3, second: Vector3)
## A new destination is accepted.
signal destination_changed(point: Vector3)
## The path is rebuilt (a new point, the map changed, the character was knocked off the path).
signal path_changed
## The character reached the destination and stopped.
signal arrived
## The destination was abandoned before it was reached: the character was steered in a direction ([method steer]) or
## stopped.
signal destination_cancelled

## The commands of [signal command_given] by their names, with how many vectors each carries.
const COMMANDS := {&"move_to": 1, &"steer": 2, &"stop": 0, &"halt": 0, &"face": 1}

# Horizontal deviation below which an intermediate path point is treated as collinear with the surrounding straight
# segment (engine clip points added along polygon edges for height follow the XZ line to ~1e-5 m).
const _COLLINEAR_TOLERANCE := 0.005

# Limits for projecting a ground point vertically onto the hovering navmesh while staying on the same walkable surface
# (allows slopes up to ~48 deg while rejecting separate floors above or below a ledge).
const _VERTICAL_SNAP_MIN_REACH := 0.75
const _VERTICAL_SNAP_CELL_FACTOR := 4.0
const _VERTICAL_SNAP_MAX_SLOPE := 1.2
const _VERTICAL_SNAP_DISTANCE_RATIO := 1.5
const _VERTICAL_SNAP_EPSILON := 0.001

## Acceleration, braking and turning. If not set, the default settings are used. A resource assigned during play takes
## effect at once.
@export var settings: LocomotionSettings:
	set(value):
		settings = value
		if _motion != null:
			if settings == null:
				settings = LocomotionSettings.new()
			_motion.settings = settings

## Find the path on the navigation mesh. If disabled, or there is no mesh, run to the point directly.
@export var use_navigation := true

## Navigation layers the path may be built on.
@export_flags_3d_navigation var navigation_layers := 1

## A path point counts as passed when the character is closer than this. The larger it is, the earlier the character
## cuts toward the next one.
@export_range(0.05, 2.0, 0.01, "suffix:m") var waypoint_radius := 0.4

## Closer than this to the end of the path, the character counts as arrived and stops at once. Braking itself brings
## it to the point (it does not overshoot the point within a tick), so the threshold is small: a large one would cut
## off the end of braking with a jerk.
@export_range(0.001, 0.5, 0.001, "suffix:m") var arrive_distance := 0.005

## If the new point is closer than this to the current one, the path is not recomputed. Holding the mouse button
## sends a point every tick, and small cursor shifts must not force a new path search.
@export_range(0.0, 1.0, 0.01, "suffix:m") var retarget_tolerance := 0.1

## If the character is carried farther than this from the path (pushed, moved), the path is rebuilt.
@export_range(0.5, 20.0, 0.1, "suffix:m") var max_path_deviation := 2.0

## Sprint: the speed limit is [member LocomotionSettings.sprint_speed_multiplier] times higher.
## The owner decides (for example, by a key and stamina); the component only runs faster.
var sprinting := false

var _motion: GroundMotion
var _body: Node3D
var _destination := Vector3.ZERO
var _has_destination := false
var _steer_direction := Vector3.ZERO
# Where to face when running sideways (from steer()); ZERO means along the movement. It persists after a stop too.
var _facing := Vector3.ZERO
# Set only through _set_path(): the aim below belongs to it.
var _path := PackedVector3Array()
var _path_index := 0
var _path_dirty := false
# The end of the straight run from _path_index (_get_aim_index()), found for the waypoint _aim_from of this _path;
# -1 when not found yet.
var _aim_from := -1
var _aim_index := 0


func _enter_tree() -> void:
	if Engine.is_editor_hint():
		return
	_body = get_parent() as Node3D
	NavigationServer3D.map_changed.connect(_on_navigation_map_changed)
	if _has_destination:
		_path_dirty = true


func _exit_tree() -> void:
	if NavigationServer3D.map_changed.is_connected(_on_navigation_map_changed):
		NavigationServer3D.map_changed.disconnect(_on_navigation_map_changed)


func _ready() -> void:
	if Engine.is_editor_hint():
		return
	assert(_body != null, "NavigationMover must be a child of a Node3D (usually CharacterBody3D).")
	if settings == null:
		settings = LocomotionSettings.new()
	_motion = GroundMotion.new(settings)
	_motion.face(-_body.global_basis.z)


## Run to [param point] in global coordinates. Can be called at any time, including every tick: the current speed is
## kept, and the character keeps accelerating or turns toward the new point.
func move_to(point: Vector3) -> void:
	command_given.emit(&"move_to", point, Vector3.ZERO)
	_steer_direction = Vector3.ZERO
	_facing = Vector3.ZERO
	if _has_destination and point.distance_to(_destination) < retarget_tolerance:
		return
	_destination = point
	_has_destination = true
	# The path itself is searched for on the next tick: several calls within a tick cost a single search.
	_path_dirty = true
	destination_changed.emit(point)


## Run toward [param direction] (its horizontal part is used) directly, without pathfinding.
## The character runs until [method stop], [method halt] or [method move_to] is called; the direction can change
## every tick. The speed is kept, as when the point changes.
## With [param facing], the character faces there while moving along [param direction], for example sideways. It then
## keeps facing there after [method stop] too, until it is moved again without this parameter.
func steer(direction: Vector3, facing := Vector3.ZERO) -> void:
	command_given.emit(&"steer", direction, facing)
	var flat := _flat(direction)
	if flat.is_zero_approx():
		return
	_cancel_destination()
	_steer_direction = flat.normalized()
	var flat_facing := _flat(facing)
	_facing = Vector3.ZERO if flat_facing.is_zero_approx() else flat_facing.normalized()


## Stop smoothly where the character is now.
func stop() -> void:
	command_given.emit(&"stop", Vector3.ZERO, Vector3.ZERO)
	_stop()


## Stop instantly, for example when the character is stunned.
func halt() -> void:
	command_given.emit(&"halt", Vector3.ZERO, Vector3.ZERO)
	_halt()


## Turn the character to [param direction] (its horizontal part) at once, without running: where it faces
## ([method get_facing]) and where it last ran ([method get_heading]). For a character that stands; a run under way
## turns back to where it goes.
func face(direction: Vector3) -> void:
	command_given.emit(&"face", direction, Vector3.ZERO)
	_face(direction)


## Stop at once, forget where the character ran and faced, and turn it to [param facing] if it is given: as
## [method halt] and [method face] do. Call this when placing the character elsewhere. It does not emit
## [signal command_given].
func reset(facing := Vector3.ZERO) -> void:
	_halt()
	_face(facing)


## Gives a command of [signal command_given] again: calls the method it names with its vectors.
func apply_command(command: StringName, first := Vector3.ZERO, second := Vector3.ZERO) -> void:
	match command:
		&"move_to":
			move_to(first)
		&"steer":
			steer(first, second)
		&"stop":
			stop()
		&"halt":
			halt()
		&"face":
			face(first)
		_:
			push_error("NavigationMover: unknown command %s." % command)


## Horizontal velocity for this tick. Call once per physics tick, before [method CharacterBody3D.move_and_slide].
func compute_velocity(delta: float) -> Vector3:
	_motion.speed_scale = (settings.sprint_speed_multiplier if sprinting else 1.0) * _get_backward_scale()
	if is_steering():
		return _motion.step(_steer_direction, INF, delta)
	if not _has_destination:
		# No target: brake with the normal deceleration and keep the direction.
		return _motion.step(Vector3.ZERO, INF, delta)

	var position := _body.global_position
	if _path_dirty or _is_off_path(position):
		_rebuild_path(position)
	_advance_waypoints(position)

	var aim_index := _get_aim_index()
	var aim_point := _destination if _path.is_empty() else _path[aim_index]
	var distance_left := _get_distance_left(position, aim_point, aim_index)
	if distance_left <= arrive_distance:
		_arrive()
		return Vector3.ZERO

	var direction := _flat(aim_point - position).normalized()
	if direction == Vector3.ZERO:
		# The next path point is right above or below us: keep running the way we were running.
		direction = _motion.heading
	return _motion.step(direction, distance_left, delta)


func has_destination() -> bool:
	return _has_destination


## The character is being led: to a point or in a direction. Whether it is standing or still braking does not matter.
func is_moving() -> bool:
	return _has_destination or is_steering()


## The character runs in the direction given by [method steer], not to a point.
func is_steering() -> bool:
	return _steer_direction != Vector3.ZERO


func get_destination() -> Vector3:
	return _destination


## Remaining horizontal distance along the current path to [method get_destination], m; 0 when there is no destination.
func get_distance_left() -> float:
	if not _has_destination or _body == null:
		return 0.0
	var position := _body.global_position
	# A path not searched yet (a new destination before the next tick) is the old one: measure straight instead.
	if not use_navigation or _path_dirty or _path.is_empty():
		return _flat_distance(position, _destination)
	var index := clampi(_path_index, 0, _path.size() - 1)
	return _get_distance_left(position, _path[index], index)


## Running speed, m/s.
func get_speed() -> float:
	return _motion.speed


## Where the run is directed: a unit horizontal vector. When the character stands, where it last ran.
func get_heading() -> Vector3:
	return _motion.heading


## Where the character should face: along the run ([method get_heading]) or where [method steer] told it to
## (running sideways).
func get_facing() -> Vector3:
	return _facing if _facing != Vector3.ZERO else _motion.heading


## The character this component leads.
func get_body() -> Node3D:
	return _body


## The remaining path points (at the navigation mesh height), starting from the next one. Empty when running directly.
func get_remaining_path() -> PackedVector3Array:
	return _path.slice(_path_index)


## Puts everything the mover changes from tick to tick into [param into]: the destination or the direction it is led
## in, where the character faces, the path and how far along it is, the speed and the heading. [method restore_state]
## brings it back, so that a network peer can replay ticks from an earlier one. The sprint is not in it: the owner of
## the body sets [member sprinting] itself.
func capture_state(into: MoverState) -> void:
	into.destination = _destination
	into.has_destination = _has_destination
	into.steer_direction = _steer_direction
	into.facing = _facing
	into.path = _path
	into.path_index = _path_index
	into.path_dirty = _path_dirty
	into.speed = _motion.speed
	into.heading = _motion.heading


## Brings back a state of [method capture_state]; with [member MoverState.path_dirty] the path is searched anew on
## the next tick. No signals come: nothing has happened, the mover is only put back.
func restore_state(from: MoverState) -> void:
	_destination = from.destination
	_has_destination = from.has_destination
	_steer_direction = from.steer_direction
	_facing = from.facing
	_set_path(from.path)
	_path_index = from.path_index
	_path_dirty = from.path_dirty
	_motion.speed = from.speed
	_motion.heading = from.heading


## After [method restore_state] and ticks replayed with the signals blocked ([method Object.set_block_signals]):
## reports what differs from [param before], a state of [method capture_state] taken before the replay, as the signals
## would have: a new destination, the end of the run ([signal arrived] at the end of the path from before, otherwise
## [signal destination_cancelled]) and a new path.
func notify_replayed(before: MoverState) -> void:
	if _has_destination and (not before.has_destination or before.destination != _destination):
		destination_changed.emit(_destination)
	elif before.has_destination and not _has_destination:
		var end: Vector3 = before.path[before.path.size() - 1] if not before.path.is_empty() else before.destination
		if _flat_distance(_body.global_position, end) <= waypoint_radius:
			arrived.emit()
		else:
			destination_cancelled.emit()
	if before.path != _path:
		path_changed.emit()


## Backward (facing against the movement) the character walks slower: fully backward,
## [member LocomotionSettings.backward_speed_multiplier] times the speed; diagonally backward, partially; sideways, as
## usual.
func _get_backward_scale() -> float:
	if _facing == Vector3.ZERO or not is_steering():
		return 1.0
	var backward := clampf(-_facing.dot(_steer_direction), 0.0, 1.0)
	return lerpf(1.0, settings.backward_speed_multiplier, backward)


func _stop() -> void:
	_cancel_destination()
	_steer_direction = Vector3.ZERO


func _halt() -> void:
	_stop()
	_facing = Vector3.ZERO
	_motion.halt()


func _face(direction: Vector3) -> void:
	var flat := _flat(direction)
	if flat.is_zero_approx():
		return
	_facing = Vector3.ZERO
	_motion.face(flat)


func _rebuild_path(position: Vector3) -> void:
	_path_dirty = false
	_path_index = 0
	# A new array, never a change in place: the states keep the old path without a copy ([member MoverState.path]).
	_set_path(PackedVector3Array())
	if use_navigation:
		var map := _body.get_world_3d().navigation_map
		if NavigationServer3D.map_get_iteration_id(map) == 0:
			# The map is not built yet (the first ticks after loading): run directly for now and try again.
			_path_dirty = true
		else:
			var start := _project_onto_navmesh(map, position)
			var target := _project_onto_navmesh(map, _destination)
			_set_path(NavigationServer3D.map_get_path(map, start, target, true, navigation_layers))
	path_changed.emit()


func _project_onto_navmesh(map: RID, point: Vector3) -> Vector3:
	var reach := maxf(_VERTICAL_SNAP_MIN_REACH, NavigationServer3D.map_get_cell_height(map) * _VERTICAL_SNAP_CELL_FACTOR)
	var usable_regions: Array[RID] = []
	var has_vertical := false
	var vertical_hit := Vector3.ZERO
	var vertical_distance := INF
	for region: RID in NavigationServer3D.map_get_regions(map):
		if not NavigationServer3D.region_get_enabled(region):
			continue
		if (NavigationServer3D.region_get_navigation_layers(region) & navigation_layers) == 0:
			continue
		var bounds := NavigationServer3D.region_get_bounds(region)
		if bounds.size.x <= 0.0 and bounds.size.z <= 0.0:
			continue
		usable_regions.append(region)
		if point.x < bounds.position.x - _VERTICAL_SNAP_EPSILON or point.x > bounds.end.x + _VERTICAL_SNAP_EPSILON:
			continue
		if point.z < bounds.position.z - _VERTICAL_SNAP_EPSILON or point.z > bounds.end.z + _VERTICAL_SNAP_EPSILON:
			continue
		if bounds.end.y >= point.y - _VERTICAL_SNAP_EPSILON and bounds.position.y <= point.y + reach + _VERTICAL_SNAP_EPSILON:
			var up_hit := _hit_vertical_segment(region, point, point + Vector3.UP * reach)
			if up_hit.is_finite():
				var up_distance := absf(up_hit.y - point.y)
				if not has_vertical or up_distance < vertical_distance:
					has_vertical = true
					vertical_hit = up_hit
					vertical_distance = up_distance
		if bounds.position.y <= point.y + _VERTICAL_SNAP_EPSILON and bounds.end.y >= point.y - reach - _VERTICAL_SNAP_EPSILON:
			var down_hit := _hit_vertical_segment(region, point, point + Vector3.DOWN * reach)
			if down_hit.is_finite():
				var down_distance := absf(down_hit.y - point.y)
				if not has_vertical or down_distance < vertical_distance:
					has_vertical = true
					vertical_hit = down_hit
					vertical_distance = down_distance
	if not has_vertical or vertical_distance <= _VERTICAL_SNAP_EPSILON:
		return vertical_hit if has_vertical else point
	var closest_point := Vector3.ZERO
	var closest_distance_squared := INF
	for region: RID in usable_regions:
		var candidate := NavigationServer3D.region_get_closest_point(region, point)
		var candidate_distance_squared := candidate.distance_squared_to(point)
		if candidate_distance_squared < closest_distance_squared:
			closest_distance_squared = candidate_distance_squared
			closest_point = candidate
	if not is_finite(closest_distance_squared):
		return point
	var vertical_gap := absf(vertical_hit.y - closest_point.y)
	if vertical_gap > vertical_distance + _VERTICAL_SNAP_EPSILON:
		return point
	if vertical_gap > _flat_distance(closest_point, vertical_hit) * _VERTICAL_SNAP_MAX_SLOPE + _VERTICAL_SNAP_EPSILON:
		return point
	if vertical_distance > sqrt(closest_distance_squared) * _VERTICAL_SNAP_DISTANCE_RATIO + _VERTICAL_SNAP_EPSILON:
		return point
	return vertical_hit


static func _hit_vertical_segment(region: RID, point: Vector3, to: Vector3) -> Vector3:
	var hit := NavigationServer3D.region_get_closest_point_to_segment(region, point, to, true)
	if absf(hit.x - point.x) > _VERTICAL_SNAP_EPSILON or absf(hit.z - point.z) > _VERTICAL_SNAP_EPSILON:
		return Vector3(INF, INF, INF)
	if hit.y < minf(point.y, to.y) - _VERTICAL_SNAP_EPSILON or hit.y > maxf(point.y, to.y) + _VERTICAL_SNAP_EPSILON:
		return Vector3(INF, INF, INF)
	if hit == Vector3.ZERO and not NavigationServer3D.region_get_closest_point(region, Vector3.ZERO).is_equal_approx(Vector3.ZERO):
		return Vector3(INF, INF, INF)
	return hit


func _advance_waypoints(position: Vector3) -> void:
	while _path_index < _path.size() - 1:
		if _flat_distance(position, _path[_path_index]) <= waypoint_radius:
			_path_index += 1
			continue
		if _is_passed_collinear_waypoint(position, _path_index):
			_path_index += 1
			continue
		break


# A collinear intermediate point that the character has already passed along its straight segment (for example when a
# small waypoint_radius is smaller than a lateral 3D projection shift) must not stay behind the character.
func _is_passed_collinear_waypoint(position: Vector3, index: int) -> bool:
	if index <= 0 or index >= _path.size() - 1:
		return false
	var previous := _flat_2d(_path[index - 1])
	var current := _flat_2d(_path[index])
	var following := _flat_2d(_path[index + 1])
	var incoming := current - previous
	var outgoing := following - current
	var min_squared := _COLLINEAR_TOLERANCE * _COLLINEAR_TOLERANCE
	if incoming.length_squared() <= min_squared or outgoing.length_squared() <= min_squared:
		return false
	if incoming.dot(outgoing) <= 0.0:
		return false
	var segment := following - previous
	if segment.length_squared() <= min_squared:
		return false
	if Geometry2D.get_closest_point_to_segment(current, previous, following).distance_to(current) > _COLLINEAR_TOLERANCE:
		return false
	return (_flat_2d(position) - current).dot(segment) >= 0.0


# The only way to change _path: what was found along the old path is forgotten with it.
func _set_path(path: PackedVector3Array) -> void:
	_path = path
	_aim_from = -1


# The end of the current straight XZ run, found once per waypoint of the path: the search compares every point of the
# run with every candidate end, and the tick (and every replayed tick) only needs it again when the waypoint changes.
func _get_aim_index() -> int:
	if _aim_from != _path_index:
		_aim_index = _find_aim_index()
		_aim_from = _path_index
	return _aim_index


# Looks past collinear intermediate points (engine edge-clip points on polygon boundaries) to the end of the current
# straight XZ run. Keeps _path intact so 3D path visualization still follows slopes and stairs.
func _find_aim_index() -> int:
	if _path.is_empty() or _path_index <= 0 or _path_index >= _path.size() - 1:
		return _path_index
	var anchor := _flat_2d(_path[_path_index - 1])
	var first := _flat_2d(_path[_path_index])
	if anchor.distance_to(first) <= _COLLINEAR_TOLERANCE:
		return _path_index
	var aim_index := _path_index
	for candidate in range(_path_index + 1, _path.size()):
		var target := _flat_2d(_path[candidate])
		var straight := true
		for intermediate_index in range(_path_index, candidate):
			var point := _flat_2d(_path[intermediate_index])
			if Geometry2D.get_closest_point_to_segment(point, anchor, target).distance_to(point) > _COLLINEAR_TOLERANCE:
				straight = false
				break
		if not straight:
			break
		aim_index = candidate
	return aim_index


## How far to run to the end of the path: to the next point and then along the segments.
func _get_distance_left(position: Vector3, next_point: Vector3, from_index: int) -> float:
	var distance := _flat_distance(position, next_point)
	for segment_index in range(from_index, _path.size() - 1):
		distance += _flat_distance(_path[segment_index], _path[segment_index + 1])
	return distance


func _is_off_path(position: Vector3) -> bool:
	if _path_index == 0:
		return false
	var from := _flat(_path[_path_index - 1])
	var to := _flat(_path[_path_index])
	var flat_position := _flat(position)
	var closest := Geometry3D.get_closest_point_to_segment(flat_position, from, to)
	return flat_position.distance_to(closest) > max_path_deviation


func _arrive() -> void:
	_clear_destination()
	# The braking profile reaches zero speed exactly at the point; discard what is left over from the discrete step.
	_motion.halt()
	arrived.emit()


func _cancel_destination() -> void:
	if not _has_destination:
		return
	_clear_destination()
	destination_cancelled.emit()


func _clear_destination() -> void:
	_has_destination = false
	_path_dirty = false
	_set_path(PackedVector3Array())
	_path_index = 0


func _on_navigation_map_changed(map: RID) -> void:
	# The mesh was rebaked or a region was moved: the old path may go through new obstacles.
	if _has_destination and use_navigation and _body != null and _body.is_inside_tree() \
			and map == _body.get_world_3d().navigation_map:
		_path_dirty = true


static func _flat(vector: Vector3) -> Vector3:
	return Vector3(vector.x, 0.0, vector.z)


static func _flat_distance(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


static func _flat_2d(vector: Vector3) -> Vector2:
	return Vector2(vector.x, vector.z)


func _get_configuration_warnings() -> PackedStringArray:
	var warnings := PackedStringArray()
	if not get_parent() is Node3D:
		warnings.append("Place NavigationMover directly under the Node3D it moves.")
	return warnings
