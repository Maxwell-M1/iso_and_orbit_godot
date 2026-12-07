@tool
class_name LedgeGuard
extends Node
## Keeps the character from walking off a cliff: at the edge it stops, and if it runs at the edge at an angle, it
## slides along it, just as along a wall. Small steps (lower than [member max_drop]) can be stepped off.
##
## The component is added as a child of a [CharacterBody3D]. The body calls [method constrain] every tick before
## [method CharacterBody3D.move_and_slide]; in the air, or when disabled, the component does not change the velocity.
##
## Whether the guard holds the character back now is reported by [method is_constraining] and
## [signal constraining_changed]. A [GroundCharacter] keeps that report right when its state is brought back and ticks
## are replayed ([method notify_restored], [method set_replaying], [method notify_replayed]): listeners hear only a
## change against what they heard last.
##
## The ground is checked with rays cast down at the point the body reaches within the tick and on a circle of radius
## [member edge_margin] around it. If there is no ground there, the movement is turned along the edge until ground is
## found, and is shortened by the cosine of the turn, as when sliding along a wall. Running straight into the edge
## means stopping.
##
## Ground is what the body can stand on: not steeper than [member CharacterBody3D.floor_max_angle] (with the margin
## [constant GroundCharacter.FLOOR_ANGLE_MARGIN], as the engine's own floor check). A mistake in the setup is printed
## as a warning when the component enters the tree ([method get_setup_warnings]).

## [member max_drop] changed: in the editor the [GroundCharacter] checks its warning that compares it with the height
## of a step again.
signal max_drop_changed
## The guard started ([param constraining] = [code]true[/code]) or stopped holding the character back from a cliff edge
## or sliding it along one.
signal constraining_changed(constraining: bool)

## Guard the edge. A disabled component changes nothing.
@export var enabled := true:
	set(value):
		enabled = value
		if not enabled:
			_set_constraining(false)

## The height drop from which an edge counts as a cliff. A lower one is a step, which can be stepped off.
@export_range(0.05, 10.0, 0.05, "suffix:m") var max_drop := 0.5:
	set(value):
		max_drop = value
		max_drop_changed.emit()

## The character's center does not come closer to the edge than this. A larger value makes it stop farther from the
## edge.
@export_range(0.0, 1.0, 0.01, "suffix:m") var edge_margin := 0.15

## How many rays on the [member edge_margin] circle check the ground. More rays make the margin on slanted edges more
## accurate.
@export_range(3, 16) var margin_probes := 6

## The height above the feet to cast the ray from: this way it also finds ground slightly above the feet (a ramp, a
## step up).
@export_range(0.0, 2.0, 0.01, "suffix:m") var probe_height := 0.5

## What counts as ground. 0 (the default) takes the body's [member CollisionObject3D.collision_mask]: the guard counts
## as ground exactly what the body stands on.
@export_flags_3d_physics var floor_mask := 0:
	set(value):
		floor_mask = value
		update_configuration_warnings()

## How many times to refine the slide angle, twice as finely each time (6 gives a precision of about 1.4°).
@export_range(1, 12) var slide_iterations := 6

var _body: CharacterBody3D
var _query := PhysicsRayQueryParameters3D.new()
# The guard held the character back in its last tick; meaningful only while _known.
var _constraining := false
# The guard has run since a state was brought back (notify_restored()): before that its result is not known.
var _known := true
# What constraining_changed told last.
var _reported := false


func _ready() -> void:
	if Engine.is_editor_hint():
		return
	_body = get_parent() as CharacterBody3D
	assert(_body != null, "LedgeGuard must be a child of a CharacterBody3D.")
	_query.exclude = [_body.get_rid()]
	for warning in get_setup_warnings():
		push_warning("%s: %s" % [name, warning])


## Problems in how the guard is set up, one line each; empty if there are none.
func get_setup_warnings() -> PackedStringArray:
	var warnings := PackedStringArray()
	var body := get_parent() as CharacterBody3D
	if body == null:
		warnings.append("LedgeGuard must be a child of a CharacterBody3D.")
	elif floor_mask & ~body.collision_mask != 0:
		warnings.append("floor_mask has layers the body does not collide with: the guard counts as ground something "
				+ "the body falls through. 0 takes the body's mask.")
	return warnings


## The guard held the character back from a cliff edge or slid it along one in its last tick. After a state was brought
## back ([method notify_restored]) it is [code]false[/code] until the guard runs again.
func is_constraining() -> bool:
	return _known and _constraining


## Forget an active ledge constraint, with [signal constraining_changed] if it was told: for example when jumping off
## the edge or teleporting.
func reset() -> void:
	_set_constraining(false)


## The character's state has been brought back ([method GroundCharacter.restore_state]): the guard forgets the result of
## its last tick without a signal, since nothing has happened. When it runs again, or after replayed ticks
## ([method notify_replayed]), a result that differs from what [signal constraining_changed] told last is told.
func notify_restored() -> void:
	_known = false
	_constraining = false


## While ticks are replayed ([param replaying]): the guard holds [signal constraining_changed] back
## ([method Object.set_block_signals]), as [method GroundCharacter.set_replaying] asks.
func set_replaying(replaying: bool) -> void:
	set_block_signals(replaying)


## After ticks replayed while [method set_replaying] held the signal back: tells the result of the last replayed tick
## if it differs from what [signal constraining_changed] told last. With no tick run since a state was brought back,
## nothing comes: the next tick tells it.
func notify_replayed() -> void:
	_report()


## The velocity corrected near a cliff: the horizontal part changes, the vertical part stays as is.
func constrain(velocity: Vector3, delta: float) -> Vector3:
	if delta <= 0.0:
		return velocity
	if not enabled or not _body.is_on_floor():
		_set_constraining(false)
		return velocity
	var move := Vector3(velocity.x, 0.0, velocity.z) * delta
	var length := move.length()
	if length < 0.0001:
		_set_constraining(false)
		return velocity
	var feet := _body.global_position
	if _is_safe(feet + move, edge_margin):
		_set_constraining(false)
		return velocity
	# If the character is already closer to the edge than the margin (it spawned or landed there), do not require the
	# margin: otherwise it would have nowhere to step, even away from the edge.
	var margin := edge_margin if _is_safe(feet, edge_margin) else 0.0
	if margin == 0.0 and _is_safe(feet + move, 0.0):
		_set_constraining(false)
		return velocity
	var direction := move / length

	# Turn the movement along the edge both ways and take the smaller turn. The closer to a right angle, the shorter
	# the step (cos), and a right angle means standing still: sliding along a wall behaves the same way.
	var best_angle := PI / 2.0
	var best_side := 0.0
	for side: float in [-1.0, 1.0]:
		var angle := _find_slide_angle(feet, direction, length, side, margin)
		if angle < best_angle:
			best_angle = angle
			best_side = side
	_set_constraining(true)
	if best_side == 0.0:
		return Vector3(0.0, velocity.y, 0.0)
	var slide := direction.rotated(Vector3.UP, best_side * best_angle) * cos(best_angle) * (length / delta)
	return Vector3(slide.x, velocity.y, slide.z)


func _set_constraining(active: bool) -> void:
	_constraining = active
	_known = true
	_report()


## Tells a known result that differs from what [signal constraining_changed] told last; while the signal is held back,
## the change waits for [method notify_replayed] or the next tick.
func _report() -> void:
	if not _known or _constraining == _reported or is_blocking_signals():
		return
	_reported = _constraining
	constraining_changed.emit(_constraining)


## The smallest turn of the movement toward [param side] at which there is still ground underfoot.
## On a straight edge, the overshoot past the edge only decreases as the angle grows, so the angle is found by
## bisection.
func _find_slide_angle(feet: Vector3, direction: Vector3, length: float, side: float, margin: float) -> float:
	var low := 0.0
	var high := PI / 2.0
	for i in slide_iterations:
		var angle := (low + high) / 2.0
		if _is_safe(feet + direction.rotated(Vector3.UP, side * angle) * length * cos(angle), margin):
			high = angle
		else:
			low = angle
	return high


## Whether there is ground at [param point] and on a circle of radius [param margin] around it.
func _is_safe(point: Vector3, margin: float) -> bool:
	if not _has_floor(point):
		return false
	if margin <= 0.0:
		return true
	for i in margin_probes:
		if not _has_floor(point + Vector3.FORWARD.rotated(Vector3.UP, TAU * i / margin_probes) * margin):
			return false
	return true


## Whether there is ground under [param point] no more than [member max_drop] below the feet.
func _has_floor(point: Vector3) -> bool:
	var feet := _body.global_position.y
	_query.from = Vector3(point.x, feet + probe_height, point.z)
	_query.to = Vector3(point.x, feet - max_drop, point.z)
	_query.collision_mask = floor_mask if floor_mask != 0 else _body.collision_mask
	var hit := _body.get_world_3d().direct_space_state.intersect_ray(_query)
	if hit.is_empty():
		return false
	# A steep slope is not ground: the character cannot stand on it.
	var steepness := (hit.normal as Vector3).angle_to(_body.up_direction)
	return steepness <= _body.floor_max_angle + GroundCharacter.FLOOR_ANGLE_MARGIN


func _get_configuration_warnings() -> PackedStringArray:
	return get_setup_warnings()
