class_name MoverState
extends RefCounted
## Everything a [NavigationMover] changes from tick to tick: the destination or the direction it leads in, where the
## character faces, the path and how far along it is, the speed and the heading ([method NavigationMover.capture_state],
## [method NavigationMover.restore_state]). A network peer or a replay keeps one per tick, and sends it as bytes
## ([method write], [method read]).
##
## The sprint is not here: whoever owns the body decides it and sets [member NavigationMover.sprinting].

## The most path points [method read] takes: a longer path is a damaged or hostile packet.
const MAX_PATH_POINTS := 1024

var destination := Vector3.ZERO
var has_destination := false
var steer_direction := Vector3.ZERO
var facing := Vector3.ZERO
## The path is shared with the mover and the other states, not copied (a packed array is passed by reference): put a
## new array here, never change one in place.
var path := PackedVector3Array()
var path_index := 0
var path_dirty := false
var speed := 0.0
var heading := Vector3.FORWARD


func copy_from(other: MoverState) -> void:
	destination = other.destination
	has_destination = other.has_destination
	steer_direction = other.steer_direction
	facing = other.facing
	path = other.path
	path_index = other.path_index
	path_dirty = other.path_dirty
	speed = other.speed
	heading = other.heading


## Writes the state into [param buffer]. Without [param with_path] the path itself stays out: another peer keeps its
## own path, and only which point of it the character runs to goes.
func write(buffer: StreamPeerBuffer, with_path: bool) -> void:
	_put_vector(buffer, destination)
	buffer.put_u8(1 if has_destination else 0)
	_put_vector(buffer, steer_direction)
	_put_vector(buffer, facing)
	buffer.put_float(speed)
	_put_vector(buffer, heading)
	buffer.put_u16(path_index)
	buffer.put_u8(1 if path_dirty else 0)
	if with_path:
		buffer.put_u16(path.size())
		for point in path:
			_put_vector(buffer, point)


## Reads a state of [method write] with the same [param with_path]; [code]false[/code], with the state unchanged, if
## [param buffer] ends too early or holds what no mover has (a number that is not finite, a path too long). Without
## [param with_path] the path read before stays when it leads to the same destination; otherwise it is dropped, and
## the mover searches it anew.
func read(buffer: StreamPeerBuffer, with_path: bool) -> bool:
	if buffer.get_available_bytes() < 56:
		return false
	var new_destination := _get_vector(buffer)
	var new_has_destination := buffer.get_u8() != 0
	var new_steer := _get_vector(buffer)
	var new_facing := _get_vector(buffer)
	var new_speed := buffer.get_float()
	var new_heading := _get_vector(buffer)
	var new_index := buffer.get_u16()
	var new_dirty := buffer.get_u8() != 0
	if not (new_destination.is_finite() and new_steer.is_finite() and new_facing.is_finite() and is_finite(new_speed)
			and new_heading.is_finite()):
		return false
	var new_path := path
	if with_path:
		if buffer.get_available_bytes() < 2:
			return false
		var count := buffer.get_u16()
		if count > MAX_PATH_POINTS or buffer.get_available_bytes() < count * 12:
			return false
		new_path = PackedVector3Array()
		new_path.resize(count)
		for index in count:
			var point := _get_vector(buffer)
			if not point.is_finite():
				return false
			new_path[index] = point
	elif new_has_destination != has_destination or new_destination != destination:
		new_path = PackedVector3Array()
		new_dirty = new_has_destination
	# The point the character runs to must be on the path: on another path the index means nothing.
	if new_index >= maxi(new_path.size(), 1):
		new_index = 0
		new_dirty = new_has_destination
	destination = new_destination
	has_destination = new_has_destination
	steer_direction = new_steer
	facing = new_facing
	speed = new_speed
	heading = new_heading
	path = new_path
	path_index = new_index
	path_dirty = new_dirty
	return true


## What this state differs in from [param other] that changes where the character goes or faces: &"destination"
## for different destinations beyond 1 cm, or &"direction", &"facing" or &"heading" for direction vectors more than
## 0.001 apart; empty if nothing. Direction differences matter even while the character stands still.
func differs_from(other: MoverState) -> StringName:
	if has_destination != other.has_destination or (has_destination
			and destination.distance_to(other.destination) > 0.01):
		return &"destination"
	if steer_direction.distance_to(other.steer_direction) > 0.001:
		return &"direction"
	if facing.distance_to(other.facing) > 0.001:
		return &"facing"
	if heading.distance_to(other.heading) > 0.001:
		return &"heading"
	return &""


## The state as a dictionary, for checks and diagnostics.
func to_dictionary() -> Dictionary:
	return {destination = destination, has_destination = has_destination, steer_direction = steer_direction,
			facing = facing, path = path, path_index = path_index, path_dirty = path_dirty, speed = speed,
			heading = heading}


static func _put_vector(buffer: StreamPeerBuffer, vector: Vector3) -> void:
	buffer.put_float(vector.x)
	buffer.put_float(vector.y)
	buffer.put_float(vector.z)


static func _get_vector(buffer: StreamPeerBuffer) -> Vector3:
	return Vector3(buffer.get_float(), buffer.get_float(), buffer.get_float())
