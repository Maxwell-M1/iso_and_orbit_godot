@tool
class_name ClickToInteract
extends Node
## Connects [InteractablePointer] and [Interactable] to [PointClickMoveInput] and [NavigationMover]: clicking a
## distant interactable walks the actor along the navigation mesh and activates it on arrival, while clicking ground
## behaves as usual.
##
## Intercepts presses of [member PointClickMoveInput.move_action] via [member PointClickMoveInput.click_filter] so
## clicking or holding LMB on an interactable neither places a ground marker nor starts hold steering. If the actor is
## already within [method Interactable.can_interact], activation happens immediately without moving; if the navigation
## path cannot reach interaction range, the interactable refuses with [constant Interactable.REASON_UNREACHABLE] without
## running into walls.
##
## Execution is pluggable via [member interact_action] ([code]Callable(interactable, actor)[/code]): single-player games
## leave it empty to call [method Interactable.interact] directly, while networked games route activations through their
## server command policy.

## The actor began navigating toward [param interactable].
signal approach_started(interactable: Interactable)
## A pending approach toward [param interactable] was cancelled before arrival.
signal approach_cancelled(interactable: Interactable)
## Interaction or navigation toward [param interactable] was refused with [param reason].
signal approach_failed(interactable: Interactable, reason: StringName)
## The actor reached [param interactable] and triggered interaction (through [member interact_action] or directly).
signal interaction_triggered(interactable: Interactable, actor: Node3D)

## Whether distant click-to-interact handling is active. Turning it off cancels any pending approach.
@export var enabled := true:
	set(value):
		if enabled == value:
			return
		enabled = value
		if not Engine.is_editor_hint() and not enabled:
			cancel()

@export_group("Nodes")
## Pointer that picks the [Interactable] under the cursor.
@export var pointer: InteractablePointer:
	set(value):
		_unwire()
		pointer = value
		_wire()
		update_configuration_warnings()
## Click-to-move input whose [member PointClickMoveInput.click_filter] intercepts clicks on interactables.
@export var move_input: PointClickMoveInput:
	set(value):
		_unwire()
		move_input = value
		_wire()
		update_configuration_warnings()
## Navigation mover leading the actor toward the interactable's approach position.
@export var mover: NavigationMover:
	set(value):
		_unwire()
		mover = value
		_wire()
		update_configuration_warnings()
## Optional actor passed to [method Interactable.can_interact] and [method Interactable.interact].
## Defaults to [method NavigationMover.get_body] when unset.
@export var actor: Node3D

@export_group("Approach")
## Re-issue [method NavigationMover.move_to] when a moving target's approach position shifts by at least this distance.
@export_range(0.05, 5.0, 0.05, "suffix:m") var retarget_distance := 0.35
## Horizontal radius around an authored [member Interactable.approach_point] considered already positioned there.
@export_range(0.1, 2.0, 0.05, "suffix:m") var approach_point_tolerance := 0.45
## Verify before walking that the navigation path reaches within the target's interaction range.
@export var check_navigation_reachability := true

## Optional game-level activation callback ([code]Callable(interactable: Interactable, actor: Node3D)[/code]).
## When unset, calls [method Interactable.interact] directly.
var interact_action: Callable
## Optional extra suppression predicate ([code]Callable() -> bool[/code]) merged with hold and cursor-hidden checks.
var suppress_check: Callable

var _target: Interactable
var _last_approach_point := Vector3.ZERO
var _issuing_move := false
var _installed_pointer_suppress := false
var _installed_click_filter := false


func _enter_tree() -> void:
	_wire()


func _ready() -> void:
	if Engine.is_editor_hint():
		set_physics_process(false)
		update_configuration_warnings()


func _exit_tree() -> void:
	_unwire()


# Connects to the nodes while this node is in the tree of a running game. It runs on every entry, as _unwire runs on
# every exit, so a node moved to another parent keeps working; a node set while in the tree is wired at once.
func _wire() -> void:
	if Engine.is_editor_hint() or not is_inside_tree():
		return
	if move_input != null:
		if not move_input.click_filter.is_valid():
			move_input.click_filter = _handle_click_press
			_installed_click_filter = true
		elif move_input.click_filter != _handle_click_press:
			push_warning("ClickToInteract: Move Input already has a click filter, so clicks on interactables "
					+ "walk there as clicks on the ground do.")
		if not move_input.hold_started.is_connected(_on_external_movement):
			move_input.hold_started.connect(_on_external_movement)
		if not move_input.destination_picked.is_connected(_on_destination_picked):
			move_input.destination_picked.connect(_on_destination_picked)
	if mover != null:
		if not mover.arrived.is_connected(_on_mover_arrived):
			mover.arrived.connect(_on_mover_arrived)
		if not mover.destination_cancelled.is_connected(_on_external_movement):
			mover.destination_cancelled.connect(_on_external_movement)
		if not mover.destination_changed.is_connected(_on_mover_destination_changed):
			mover.destination_changed.connect(_on_mover_destination_changed)
	if pointer != null and not pointer.suppress_check.is_valid():
		pointer.suppress_check = is_pointer_suppressed
		_installed_pointer_suppress = true


# Cancels the approach and lets go of the nodes: what _wire connected and set, and nothing else.
func _unwire() -> void:
	if Engine.is_editor_hint() or not is_inside_tree():
		return
	cancel()
	if is_instance_valid(move_input):
		if _installed_click_filter and move_input.click_filter == _handle_click_press:
			move_input.click_filter = Callable()
		if move_input.hold_started.is_connected(_on_external_movement):
			move_input.hold_started.disconnect(_on_external_movement)
		if move_input.destination_picked.is_connected(_on_destination_picked):
			move_input.destination_picked.disconnect(_on_destination_picked)
	if is_instance_valid(mover):
		if mover.arrived.is_connected(_on_mover_arrived):
			mover.arrived.disconnect(_on_mover_arrived)
		if mover.destination_cancelled.is_connected(_on_external_movement):
			mover.destination_cancelled.disconnect(_on_external_movement)
		if mover.destination_changed.is_connected(_on_mover_destination_changed):
			mover.destination_changed.disconnect(_on_mover_destination_changed)
	if _installed_pointer_suppress and is_instance_valid(pointer) and pointer.suppress_check == is_pointer_suppressed:
		pointer.suppress_check = Callable()
	_installed_pointer_suppress = false
	_installed_click_filter = false


func _physics_process(_delta: float) -> void:
	if Engine.is_editor_hint() or _target == null:
		return
	if not is_instance_valid(_target) or not _target.is_inside_tree() or not _target.enabled:
		cancel()
		return
	var current_actor := get_actor()
	if not is_instance_valid(current_actor) or not current_actor.is_inside_tree() \
			or current_actor.get_world_3d() != _target.get_world_3d():
		cancel()
		return
	# Without an explicit approach_point or proximity_area, complete as soon as the actor enters range (useful for
	# moving targets). With an authored approach_point or proximity_area (such as an activation pad or portal),
	# let NavigationMover finish walking onto the spot before interacting.
	if not is_instance_valid(_target.approach_point) and not is_instance_valid(_target.proximity_area) \
			and _target.can_interact(current_actor):
		_complete_approach(_target, current_actor)
		return
	var updated := _target.get_approach_position(current_actor.global_position, mover.navigation_layers)
	if updated.distance_to(_last_approach_point) >= retarget_distance:
		_last_approach_point = updated
		_issue_move_to(updated)


## The pending [Interactable] currently being approached, or [code]null[/code].
func get_pending_target() -> Interactable:
	return _target if is_instance_valid(_target) else null


## What the adapter does now, as data for a debug panel or a test: [code]approaching[/code] (the name of the object
## whose interactable the actor walks to, the parent of the [Interactable] or the interactable itself without a
## parent; empty for none) and [code]enabled[/code]. A new dictionary at each call.
func get_debug_facts() -> Dictionary:
	var target := get_pending_target()
	var shown: Node = target.get_parent() if target != null and target.get_parent() != null else target
	return {"approaching": String(shown.name) if shown != null else "", "enabled": enabled}


## The actor node controlled by this adapter.
func get_actor() -> Node3D:
	if is_instance_valid(actor):
		return actor
	if is_instance_valid(mover):
		return mover.get_body()
	return null


## Suppression predicate for [member InteractablePointer.suppress_check]: suppresses hover while holding LMB,
## while the cursor is hidden by [PointClickMoveInput], while disabled, or when [member suppress_check] returns true.
func is_pointer_suppressed() -> bool:
	if not enabled:
		return true
	if is_instance_valid(move_input) and (move_input.is_holding() or move_input.is_cursor_hidden()):
		return true
	if suppress_check.is_valid() and bool(suppress_check.call()):
		return true
	return false


## Cancels any pending approach without stopping an unrelated movement already under way.
func cancel() -> void:
	var previous := _target
	_target = null
	if previous == null:
		return
	if is_instance_valid(previous) and previous.tree_exiting.is_connected(_on_target_exiting):
		previous.tree_exiting.disconnect(_on_target_exiting)
	approach_cancelled.emit(previous if is_instance_valid(previous) else null)


## Programmatically requests approaching and interacting with [param target]. Returns whether the click/request was
## handled (accepted, activated immediately, or explicitly refused).
func request_interact(target: Interactable) -> bool:
	if not enabled or not is_instance_valid(target) or not target.enabled or mover == null:
		return false
	var current_actor := get_actor()
	if not is_instance_valid(current_actor) or not current_actor.is_inside_tree():
		return false
	# Repeated click on the same pending target keeps the current path without restarting it.
	if target == _target and is_instance_valid(_target) and mover.has_destination():
		return true
	# Immediate activation: without an authored approach_point, any in-range position qualifies; with an authored
	# approach_point, walk there unless the actor is already standing on the marker.
	if target.can_interact(current_actor) and _is_at_approach_point(current_actor, target):
		if _target != null and _target != target:
			cancel()
		_complete_approach(target, current_actor)
		return true
	var reason := target.get_refusal_reason(current_actor)
	if reason != &"" and reason != Interactable.REASON_OUT_OF_RANGE:
		target.refuse(current_actor, reason)
		approach_failed.emit(target, reason)
		return true
	var destination := target.get_approach_position(current_actor.global_position, mover.navigation_layers)
	if check_navigation_reachability and mover.use_navigation and not _is_reachable(current_actor, target, destination):
		target.refuse(current_actor, Interactable.REASON_UNREACHABLE)
		approach_failed.emit(target, Interactable.REASON_UNREACHABLE)
		return true
	if _target != null:
		cancel()
	_target = target
	_last_approach_point = destination
	if not _target.tree_exiting.is_connected(_on_target_exiting):
		_target.tree_exiting.connect(_on_target_exiting)
	_issue_move_to(destination)
	approach_started.emit(target)
	return true


func _handle_click_press(screen_position: Vector2) -> bool:
	if not enabled or pointer == null or mover == null:
		return false
	if is_pointer_suppressed() or pointer.is_suppressed():
		return false
	var target := pointer.pick_at(screen_position)
	if target == null:
		return false
	return request_interact(target)


func _complete_approach(target: Interactable, current_actor: Node3D) -> void:
	if _target == target:
		if is_instance_valid(target) and target.tree_exiting.is_connected(_on_target_exiting):
			target.tree_exiting.disconnect(_on_target_exiting)
		_target = null
	if mover.is_moving():
		mover.stop()
	# NavigationMover.face() changes braking heading; only snap facing when the actor is standing (arrived or idle).
	if target.face_on_interact and mover.get_speed() < 0.1:
		var toward := target.global_position - current_actor.global_position
		toward.y = 0.0
		if toward.length_squared() > 0.0001:
			mover.face(toward)
	_execute_interaction(target, current_actor)


func _execute_interaction(target: Interactable, current_actor: Node3D) -> void:
	if interact_action.is_valid():
		interact_action.call(target, current_actor)
	else:
		target.interact(current_actor)
	interaction_triggered.emit(target, current_actor)


func _issue_move_to(destination: Vector3) -> void:
	_issuing_move = true
	mover.move_to(destination)
	_issuing_move = false


func _is_reachable(current_actor: Node3D, target: Interactable, destination: Vector3) -> bool:
	var world := current_actor.get_world_3d()
	if world == null:
		return true
	var map := world.navigation_map
	if NavigationServer3D.map_get_iteration_id(map) == 0:
		return true
	var start := Interactable.get_closest_navigation_point(map, current_actor.global_position,
			mover.navigation_layers)
	if not start.is_finite():
		return false
	var goal := Interactable.get_closest_navigation_point(map, destination, mover.navigation_layers)
	if not goal.is_finite():
		return false
	var path := NavigationServer3D.map_get_path(map, start, goal, true, mover.navigation_layers)
	if path.is_empty():
		return false
	var path_end := path[path.size() - 1]
	if not target.is_point_in_range(path_end):
		return false
	if is_instance_valid(target.approach_point) and target.approach_point.is_inside_tree():
		var flat_gap := Vector2(path_end.x - destination.x, path_end.z - destination.z).length()
		var vertical_gap := absf(path_end.y - destination.y)
		if flat_gap > maxf(approach_point_tolerance, 0.6) or vertical_gap > 0.6:
			return false
	return true


func _is_at_approach_point(current_actor: Node3D, target: Interactable) -> bool:
	if not is_instance_valid(target.approach_point) or not target.approach_point.is_inside_tree():
		return true
	var marker := target.approach_point.global_position
	var actor_pos := current_actor.global_position
	var horizontal := Vector2(actor_pos.x - marker.x, actor_pos.z - marker.z).length()
	return horizontal <= approach_point_tolerance and absf(actor_pos.y - marker.y) <= target.vertical_range


func _on_mover_arrived() -> void:
	if _target == null:
		return
	var target := _target
	var current_actor := get_actor()
	if is_instance_valid(target) and target.is_inside_tree() and is_instance_valid(current_actor) \
			and target.can_interact(current_actor):
		_complete_approach(target, current_actor)
		return
	if is_instance_valid(target) and target.tree_exiting.is_connected(_on_target_exiting):
		target.tree_exiting.disconnect(_on_target_exiting)
	_target = null
	var reason := target.get_refusal_reason(current_actor) if is_instance_valid(target) \
			else Interactable.REASON_UNREACHABLE
	if reason == &"" or reason == Interactable.REASON_OUT_OF_RANGE:
		reason = Interactable.REASON_UNREACHABLE
	if is_instance_valid(target):
		target.refuse(current_actor, reason)
	approach_failed.emit(target if is_instance_valid(target) else null, reason)


func _on_mover_destination_changed(_point: Vector3) -> void:
	if not _issuing_move and _target != null:
		cancel()


func _on_destination_picked(_point: Vector3) -> void:
	if _target != null:
		cancel()


func _on_external_movement() -> void:
	if _target != null:
		cancel()


func _on_target_exiting() -> void:
	cancel()


func _get_configuration_warnings() -> PackedStringArray:
	var warnings := PackedStringArray()
	if pointer == null:
		warnings.append("Assign Pointer in the Inspector.")
	if move_input == null:
		warnings.append("Assign Move Input in the Inspector.")
	if mover == null:
		warnings.append("Assign Mover in the Inspector.")
	return warnings
