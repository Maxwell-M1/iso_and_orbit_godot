class_name CharacterState
extends RefCounted
## Everything a [GroundCharacter] changes from tick to tick ([method GroundCharacter.capture_state]): the body, the jump
## and fall timers, the step rhythm, the model's turn, the state, the sprint and its request, how many jumps, landings,
## stairs and teleports there have been, and the states of its drive ([member drive]), its stamina ([member stamina])
## and the components of its tick ([member components]), with the local activation order of fall sources
## ([member fall_source_order]). A network peer or a replay keeps one per tick and brings it
## back ([method GroundCharacter.restore_state]); a copy of the character shows one
## ([method GroundCharacter.show_state]).
##
## As bytes ([method write], [method read]) a state goes in one of three parts ([enum Part]): all of it, what the server
## tells the player who drives the character, or what every other game shows of it. Make one with
## [method GroundCharacter.create_state], so that it has the right kind of drive state.

## Which part of the state [method write] and [method read] carry.
enum Part {
	## Everything: what a replay brings back on the same peer, the drive's local data (a path) too.
	FULL,
	## What the server tells the player who drives the character, keeping the drive's local data and the local ids
	## of fall sources from the player's history.
	OWNER,
	## What a copy of the character shows: where it is, how fast it goes, where the model faces, the floor contact and
	## the fall speed, the sprint, the state, and the counts of jumps, landings, stairs and teleports.
	VISIBLE,
}

# The size of the body's part and of the visible part, bytes.
const _BODY_SIZE := 134
const _VISIBLE_SIZE := 51

var position := Vector3.ZERO
## The body's velocity. In a visible state: the horizontal velocity as the body moved, and the body's vertical one.
var velocity := Vector3.ZERO
var on_floor := true
## A [enum GroundCharacter.State].
var state := 0
var turn_rate := 0.0
var model_yaw := 0.0
var visual_yaw := 0.0
## The horizontal velocity the body moved with ([method GroundCharacter.get_move_velocity]).
var move_velocity := Vector3.ZERO
var driven_velocity := Vector3.ZERO
var acceleration := Vector3.ZERO
var coyote_left := 0.0
var jump_buffer_left := 0.0
var was_on_floor := true
var jumping := false
var air_time := 0.0
var fall_speed := 0.0
var to_next_step := 0.0
var step_segment := 0.0
var phase_from := 0.0
var phase_to := 1.0
var sprint_requested := false
var sprinting := false
var jumps := 0
var landings := 0
var landing_speed := 0.0
var stairs := 0
var stair_height := 0.0
var teleports := 0
## The state of the character's drive; [code]null[/code] in a state made for a copy.
var drive: CharacterDriveState
## The state of the character's stamina; [code]null[/code] for a character without one.
var stamina: StaminaState
## The states of the components of the character's tick ([method GroundCharacter.add_tick_component]), in their order.
var components: Array[CharacterComponentState] = []
## The local instance ids of active fall sources ([method GroundCharacter.set_fall_override]), oldest first. They
## keep no source alive and belong only to a replay of this character on this peer. The whole state carries them;
## the owner's part keeps its local history.
var fall_source_order := PackedInt64Array()


## Takes the values of [param other], a state of the same character.
func copy_from(other: CharacterState) -> void:
	_copy_visible(other)
	turn_rate = other.turn_rate
	visual_yaw = other.visual_yaw
	driven_velocity = other.driven_velocity
	acceleration = other.acceleration
	coyote_left = other.coyote_left
	jump_buffer_left = other.jump_buffer_left
	was_on_floor = other.was_on_floor
	jumping = other.jumping
	air_time = other.air_time
	to_next_step = other.to_next_step
	step_segment = other.step_segment
	phase_from = other.phase_from
	phase_to = other.phase_to
	sprint_requested = other.sprint_requested
	fall_source_order = other.fall_source_order.duplicate()
	if drive != null and other.drive != null:
		drive.copy_from(other.drive)
	if stamina != null and other.stamina != null:
		stamina.copy_from(other.stamina)
	# The states of the components as the other has them: of the same kinds, in the same order.
	var same := components.size() == other.components.size()
	for index in mini(components.size(), other.components.size()):
		same = same and components[index].get_script() == other.components[index].get_script()
	if not same:
		components.clear()
		for component in other.components:
			components.append(component.get_script().new())
	for index in components.size():
		components[index].copy_from(other.components[index])


## Writes the part [param part] of the state into [param buffer].
func write(buffer: StreamPeerBuffer, part: Part) -> void:
	if part == Part.VISIBLE:
		_put_vector(buffer, position)
		_put_vector(buffer, Vector3(move_velocity.x, velocity.y, move_velocity.z))
		buffer.put_float(model_yaw)
		buffer.put_float(fall_speed)
		buffer.put_u8(1 if on_floor else 0)
		buffer.put_u8(1 if sprinting else 0)
		buffer.put_u8(state)
		buffer.put_u16(jumps & 0xffff)
		buffer.put_u16(landings & 0xffff)
		buffer.put_float(landing_speed)
		buffer.put_u16(stairs & 0xffff)
		buffer.put_float(stair_height)
		buffer.put_u16(teleports & 0xffff)
		return
	_put_vector(buffer, position)
	_put_vector(buffer, velocity)
	_put_vector(buffer, move_velocity)
	_put_vector(buffer, driven_velocity)
	_put_vector(buffer, acceleration)
	buffer.put_u8(1 if on_floor else 0)
	buffer.put_u8(1 if was_on_floor else 0)
	buffer.put_u8(1 if jumping else 0)
	buffer.put_u8(1 if sprint_requested else 0)
	buffer.put_u8(1 if sprinting else 0)
	buffer.put_u8(state)
	buffer.put_float(turn_rate)
	buffer.put_float(model_yaw)
	buffer.put_float(visual_yaw)
	buffer.put_float(coyote_left)
	buffer.put_float(jump_buffer_left)
	buffer.put_float(air_time)
	buffer.put_float(fall_speed)
	buffer.put_float(to_next_step)
	buffer.put_float(step_segment)
	buffer.put_float(phase_from)
	buffer.put_float(phase_to)
	buffer.put_float(landing_speed)
	buffer.put_float(stair_height)
	buffer.put_u32(jumps & 0xffffffff)
	buffer.put_u32(landings & 0xffffffff)
	buffer.put_u32(stairs & 0xffffffff)
	buffer.put_u32(teleports & 0xffffffff)
	buffer.put_u8(1 if drive != null else 0)
	if drive != null:
		drive.write(buffer, part)
	buffer.put_u8(1 if stamina != null else 0)
	if stamina != null:
		stamina.write(buffer)
	buffer.put_u8(components.size())
	for component in components:
		component.write(buffer, part)
	if part == Part.FULL:
		buffer.put_u32(fall_source_order.size())
		for source_id in fall_source_order:
			buffer.put_64(source_id)


## Reads the part [param part] of a state of [method write]. The visible part leaves the rest as it is; the owner's part
## keeps the drive's local data when it still fits ([method CharacterDriveState.read]) and the local fall source
## order. [code]false[/code] if
## [param buffer] ends too early, holds a number that is not finite, or a drive, a stamina or components this state has
## no place for, or the full state's source order is truncated or repeats an id: then the state is left half read,
## so read into a state that can be dropped.
func read(buffer: StreamPeerBuffer, part: Part) -> bool:
	if part == Part.VISIBLE:
		if buffer.get_available_bytes() < _VISIBLE_SIZE:
			return false
		position = _get_vector(buffer)
		velocity = _get_vector(buffer)
		move_velocity = Vector3(velocity.x, 0.0, velocity.z)
		model_yaw = buffer.get_float()
		fall_speed = buffer.get_float()
		on_floor = buffer.get_u8() != 0
		sprinting = buffer.get_u8() != 0
		state = buffer.get_u8()
		jumps = buffer.get_u16()
		landings = buffer.get_u16()
		landing_speed = buffer.get_float()
		stairs = buffer.get_u16()
		stair_height = buffer.get_float()
		teleports = buffer.get_u16()
		return position.is_finite() and velocity.is_finite() and is_finite(model_yaw) and is_finite(fall_speed) \
				and is_finite(landing_speed) and is_finite(stair_height)
	if not _read_body(buffer):
		return false
	if buffer.get_available_bytes() < 1 or (buffer.get_u8() != 0) != (drive != null):
		return false
	if drive != null and not drive.read(buffer, part):
		return false
	if buffer.get_available_bytes() < 1 or (buffer.get_u8() != 0) != (stamina != null):
		return false
	if stamina != null and not stamina.read(buffer):
		return false
	if buffer.get_available_bytes() < 1 or buffer.get_u8() != components.size():
		return false
	for component in components:
		if not component.read(buffer, part):
			return false
	if part == Part.FULL:
		if buffer.get_available_bytes() < 4:
			return false
		var count := buffer.get_u32()
		if count > buffer.get_available_bytes() / 8:
			return false
		var order := PackedInt64Array()
		var seen := {}
		for index in count:
			var source_id := buffer.get_64()
			if source_id == 0 or seen.has(source_id):
				return false
			seen[source_id] = true
			order.append(source_id)
		fall_source_order = order
	return true


## Reads the body of a whole state or of the owner's part ([method write]) as a copy shows it: the values that the
## visible part gives ([method read] of [constant Part.VISIBLE]), the velocity as the body moved too, and the rest of
## the body. It needs no state made for the character: the states of the drive, the stamina and the components of the
## tick, which come after the body, stay in [param buffer]. A network peer shows what it got so before the character is
## ready to read the rest ([method GroundCharacter.create_state]). [code]false[/code] if [param buffer] ends too early
## or holds a number that is not finite.
func read_body(buffer: StreamPeerBuffer) -> bool:
	if not _read_body(buffer):
		return false
	velocity = Vector3(move_velocity.x, velocity.y, move_velocity.z)
	return true


func _read_body(buffer: StreamPeerBuffer) -> bool:
	if buffer.get_available_bytes() < _BODY_SIZE:
		return false
	position = _get_vector(buffer)
	velocity = _get_vector(buffer)
	move_velocity = _get_vector(buffer)
	driven_velocity = _get_vector(buffer)
	acceleration = _get_vector(buffer)
	on_floor = buffer.get_u8() != 0
	was_on_floor = buffer.get_u8() != 0
	jumping = buffer.get_u8() != 0
	sprint_requested = buffer.get_u8() != 0
	sprinting = buffer.get_u8() != 0
	state = buffer.get_u8()
	turn_rate = buffer.get_float()
	model_yaw = buffer.get_float()
	visual_yaw = buffer.get_float()
	coyote_left = buffer.get_float()
	jump_buffer_left = buffer.get_float()
	air_time = buffer.get_float()
	fall_speed = buffer.get_float()
	to_next_step = buffer.get_float()
	step_segment = buffer.get_float()
	phase_from = buffer.get_float()
	phase_to = buffer.get_float()
	landing_speed = buffer.get_float()
	stair_height = buffer.get_float()
	jumps = buffer.get_u32()
	landings = buffer.get_u32()
	stairs = buffer.get_u32()
	teleports = buffer.get_u32()
	if not (position.is_finite() and velocity.is_finite() and move_velocity.is_finite() and driven_velocity.is_finite()
			and acceleration.is_finite() and is_finite(turn_rate) and is_finite(model_yaw) and is_finite(visual_yaw)
			and is_finite(coyote_left) and is_finite(jump_buffer_left) and is_finite(air_time) and is_finite(fall_speed)
			and is_finite(to_next_step) and is_finite(step_segment) and is_finite(phase_from) and is_finite(phase_to)
			and is_finite(landing_speed) and is_finite(stair_height)):
		return false
	return true


## What this state differs in from [param other] enough to correct a prediction, as a short name: &"position" (farther
## than [param position_tolerance], m), &"velocity" (more than 0.1 m/s), &"facing" (more than 0.001 radians),
## &"on_floor", &"state", &"sprinting", &"jumps", &"teleports", or what the states of the drive, the stamina or a
## component of the tick differ in; empty if nothing.
func differs_from(other: CharacterState, position_tolerance: float) -> StringName:
	if position.distance_to(other.position) > position_tolerance:
		return &"position"
	if velocity.distance_to(other.velocity) > 0.1:
		return &"velocity"
	if absf(angle_difference(model_yaw, other.model_yaw)) > 0.001:
		return &"facing"
	if on_floor != other.on_floor:
		return &"on_floor"
	if state != other.state:
		return &"state"
	if sprinting != other.sprinting:
		return &"sprinting"
	if jumps != other.jumps:
		return &"jumps"
	if teleports != other.teleports:
		return &"teleports"
	if drive != null and other.drive != null:
		var reason := drive.differs_from(other.drive)
		if not reason.is_empty():
			return reason
	if stamina != null and other.stamina != null:
		var reason := stamina.differs_from(other.stamina)
		if not reason.is_empty():
			return reason
	for index in mini(components.size(), other.components.size()):
		var reason := components[index].differs_from(other.components[index])
		if not reason.is_empty():
			return reason
	return &""


## Puts here what a copy shows between [param older] and [param newer], visible states, at [param weight] from 0 to 1:
## where it is, how fast it goes and where it faces lie between them; what is one or the other (on the ground, the
## state, the counts) stays the older's until the newer comes. Over a teleport the character does not travel: the older
## stays.
func interpolate(older: CharacterState, newer: CharacterState, weight: float) -> void:
	_copy_visible(older)
	if older.teleports != newer.teleports:
		return
	weight = clampf(weight, 0.0, 1.0)
	position = older.position.lerp(newer.position, weight)
	velocity = older.velocity.lerp(newer.velocity, weight)
	move_velocity = Vector3(velocity.x, 0.0, velocity.z)
	model_yaw = lerp_angle(older.model_yaw, newer.model_yaw, weight)


## Puts here what a copy shows [param seconds] after [param from], a visible state, when no newer state has come yet:
## a little ahead along the ground, at the horizontal velocity; not down, where the character might be shown in the
## ground.
func extrapolate(from: CharacterState, seconds: float) -> void:
	_copy_visible(from)
	position = from.position + Vector3(from.velocity.x, 0.0, from.velocity.z) * seconds


## The state as a dictionary, for checks and diagnostics.
func to_dictionary() -> Dictionary:
	var values := {
		position = position, velocity = velocity, on_floor = on_floor, state = state, turn_rate = turn_rate,
		model_yaw = model_yaw, visual_yaw = visual_yaw, move_velocity = move_velocity,
		driven_velocity = driven_velocity, acceleration = acceleration, coyote_left = coyote_left,
		jump_buffer_left = jump_buffer_left, was_on_floor = was_on_floor, jumping = jumping, air_time = air_time,
		fall_speed = fall_speed, to_next_step = to_next_step, step_segment = step_segment, phase_from = phase_from,
		phase_to = phase_to, sprint_requested = sprint_requested, sprinting = sprinting, jumps = jumps,
		landings = landings, landing_speed = landing_speed, stairs = stairs, stair_height = stair_height,
		teleports = teleports, fall_source_order = fall_source_order,
	}
	if drive != null:
		values.drive = drive.to_dictionary()
	if stamina != null:
		values.stamina = stamina.to_dictionary()
	for index in components.size():
		values["component_%d" % index] = components[index].to_dictionary()
	return values


func _copy_visible(other: CharacterState) -> void:
	position = other.position
	velocity = other.velocity
	move_velocity = other.move_velocity
	model_yaw = other.model_yaw
	fall_speed = other.fall_speed
	on_floor = other.on_floor
	sprinting = other.sprinting
	state = other.state
	jumps = other.jumps
	landings = other.landings
	landing_speed = other.landing_speed
	stairs = other.stairs
	stair_height = other.stair_height
	teleports = other.teleports


static func _put_vector(buffer: StreamPeerBuffer, vector: Vector3) -> void:
	buffer.put_float(vector.x)
	buffer.put_float(vector.y)
	buffer.put_float(vector.z)


static func _get_vector(buffer: StreamPeerBuffer) -> Vector3:
	return Vector3(buffer.get_float(), buffer.get_float(), buffer.get_float())
