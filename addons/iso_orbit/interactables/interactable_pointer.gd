@tool
class_name InteractablePointer
extends Node
## Tracks the [Interactable] under the mouse cursor, applies local hover highlights, and updates the cursor shape.
##
## Raycasts run at most once per rendered frame—only when the mouse moves, the camera moves, an interactable moves, or
## suppression state changes. Multiple overlapping interactables along the ray are sorted by
## [member Area3D.priority] first and distance from the camera second. Optional wall occlusion ([member occluder_mask])
## rejects targets hidden behind solid world geometry without self-occluding on the target's own collider.
##
## Hover and cursor feedback pause automatically while the cursor is hidden or captured, while hovering a blocking UI
## control ([method Viewport.gui_get_hovered_control]), while disabled, or when [member suppress_check] returns
## [code]true[/code]. The node never modifies [member Input.mouse_mode].

## The hovered interactable changed ([code]null[/code] when hovering empty space or suppressed).
signal hovered_changed(interactable: Interactable, previous: Interactable)

const _OCCLUSION_PULLBACK := 0.03
const _MIN_OCCLUSION_DISTANCE := 0.05
const _MOTION_EPSILON_SQ := 0.000001
# Engine InputEvent::DEVICE_ID_INTERNAL (-2): synthetic motion emitted by Input.set_default_cursor_shape().
const _INTERNAL_DEVICE_ID := -2

## Whether pointer hover tracking is active. Turning it off clears any active highlight and restores the cursor shape.
@export var enabled := true:
	set(value):
		if enabled == value:
			return
		enabled = value
		if not Engine.is_editor_hint():
			if not enabled:
				clear_hover()
			else:
				_dirty = true
## Camera used to project screen coordinates into 3D rays. Falls back to the viewport's current 3D camera when unset.
@export var camera: Camera3D

@export_group("Raycast")
## Physics layer mask scanned for [Interactable] areas.
@export_flags_3d_physics var interactable_mask := Interactable.DEFAULT_CLICK_LAYER:
	set(value):
		interactable_mask = value
		update_configuration_warnings()
		if not Engine.is_editor_hint():
			_dirty = true
## Solid physics layer mask that blocks hovering and clicking through walls and terrain.
## Set to 0 to allow clicks through walls.
@export_flags_3d_physics var occluder_mask := 1:
	set(value):
		occluder_mask = value
		if not Engine.is_editor_hint():
			_dirty = true
## Maximum ray length from the camera.
@export_range(1.0, 5000.0, 1.0, "suffix:m") var ray_length := 200.0
## Maximum overlapping [Interactable] hits inspected along one ray to resolve [member Interactable.priority].
@export_range(1, 16, 1) var max_overlap_hits := 8

@export_group("Feedback")
## Fallback highlight overlay material used when a hovered [Interactable] leaves
## [member Interactable.highlight_material] unset.
@export var default_highlight_material: Material
## Change the default cursor shape while hovering an interactable and restore [member default_cursor_shape] otherwise.
@export var change_cursor := true:
	set(value):
		if change_cursor == value:
			return
		change_cursor = value
		if not Engine.is_editor_hint() and not change_cursor:
			_restore_cursor_shape()
## Cursor shape restored whenever nothing is hovered, hover is suppressed, or the game pauses or loses focus.
@export var default_cursor_shape: Input.CursorShape = Input.CURSOR_ARROW

## Optional suppression predicate ([code]Callable() -> bool[/code]). Returning [code]true[/code] clears hover and pauses
## raycasts (for example during camera rotation, LMB hold steering, level transitions, or open menus).
var suppress_check: Callable

var _hovered: Interactable
# The instance id of the hovered interactable, 0 for none: it tells that one was hovered after it is freed, when
# _hovered already compares equal to null.
var _hovered_id := 0
var _dirty := true
var _was_suppressed := false
var _last_mouse := Vector2(INF, INF)
var _last_camera_transform := Transform3D()
var _has_camera_transform := false
var _tracked_positions := {}
var _tracked_enabled := {}
var _tracked_priorities := {}
var _cursor_applied := false
var _applied_cursor_shape: Input.CursorShape = Input.CURSOR_ARROW
var _raycast_count := 0


func _ready() -> void:
	if Engine.is_editor_hint():
		set_process(false)
		set_process_input(false)
		update_configuration_warnings()
		return
	_dirty = true


func _input(event: InputEvent) -> void:
	if Engine.is_editor_hint():
		return
	# Input.set_default_cursor_shape() emits an internal synthetic motion event; ignore it to avoid redundant raycasts.
	if event is InputEventMouseMotion and event.device != _INTERNAL_DEVICE_ID:
		_dirty = true


func _notification(what: int) -> void:
	if Engine.is_editor_hint():
		return
	if what in [NOTIFICATION_PAUSED, NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_EXIT_TREE]:
		clear_hover()
	elif what in [NOTIFICATION_UNPAUSED, NOTIFICATION_APPLICATION_FOCUS_IN, NOTIFICATION_ENTER_TREE]:
		# The cursor may rest on an object already: pick again without waiting for a mouse motion.
		_dirty = true


func _process(_delta: float) -> void:
	if Engine.is_editor_hint():
		return
	if is_suppressed():
		_was_suppressed = true
		clear_hover()
		return
	if _was_suppressed:
		_was_suppressed = false
		_dirty = true
	var active_camera := get_active_camera()
	if active_camera == null or not active_camera.is_inside_tree():
		clear_hover()
		return
	var viewport := get_viewport()
	if viewport == null:
		clear_hover()
		return
	var mouse_position := viewport.get_mouse_position()
	if mouse_position != _last_mouse:
		_last_mouse = mouse_position
		_dirty = true
	var camera_transform := active_camera.global_transform
	if not _has_camera_transform or not camera_transform.is_equal_approx(_last_camera_transform):
		_last_camera_transform = camera_transform
		_has_camera_transform = true
		_dirty = true
	if _hovered_id != 0 and (not is_instance_valid(_hovered) or not _hovered.is_inside_tree() or not _hovered.enabled):
		_dirty = true
	if _did_interactables_change(active_camera.get_world_3d()):
		_dirty = true
	if not _dirty:
		return
	_dirty = false
	_set_hovered(pick_at(mouse_position))


## The currently hovered [Interactable], or [code]null[/code].
func get_hovered() -> Interactable:
	return _hovered if is_instance_valid(_hovered) else null


## Active 3D camera used for picking.
func get_active_camera() -> Camera3D:
	if is_instance_valid(camera):
		return camera
	var viewport := get_viewport()
	return viewport.get_camera_3d() if viewport != null else null


## Whether hover picking and feedback are currently suppressed (disabled, cursor hidden/captured, over UI, or custom).
func is_suppressed() -> bool:
	if not enabled or not is_inside_tree():
		return true
	if Input.mouse_mode != Input.MOUSE_MODE_VISIBLE:
		return true
	var viewport := get_viewport()
	if viewport == null or viewport.gui_get_hovered_control() != null:
		return true
	if suppress_check.is_valid() and bool(suppress_check.call()):
		return true
	return false


## Marks the hover ray stale so the next frame refreshes it.
func mark_dirty() -> void:
	_dirty = true


## Clears the current hover highlight and restores the cursor shape immediately.
func clear_hover() -> void:
	_set_hovered(null)
	_restore_cursor_shape()


## What the pointer sees now, as data for a debug panel or a test: [code]hovered[/code] (the name of the hovered
## object: the parent of the hovered [Interactable], or the interactable itself without a parent; empty for none),
## [code]priority[/code] and [code]range_m[/code] of the hovered one (-1 for none), [code]interactables[/code] (how
## many there are in the pointer's world), [code]raycasts[/code] ([method get_raycast_count]) and
## [code]suppressed[/code] ([method is_suppressed]). A new dictionary at each call; nothing is computed between calls.
func get_debug_facts() -> Dictionary:
	var hovered := get_hovered()
	var shown: Node = hovered.get_parent() if hovered != null and hovered.get_parent() != null else hovered
	var world := get_viewport().find_world_3d() if is_inside_tree() else null
	var count := 0
	if world != null:
		for node in get_tree().get_nodes_in_group(Interactable.GROUP):
			if node is Node3D and (node as Node3D).get_world_3d() == world:
				count += 1
	return {
		"hovered": String(shown.name) if shown != null else "",
		"priority": hovered.priority if hovered != null else -1,
		"range_m": hovered.interaction_range if hovered != null else -1.0,
		"interactables": count,
		"raycasts": _raycast_count,
		"suppressed": is_suppressed(),
	}


## Total number of hover/pick ray queries executed by this pointer (useful for diagnostics and tests).
func get_raycast_count() -> int:
	return _raycast_count


## Casts a ray from the active camera through [param screen_position] and returns the winning non-occluded
## [Interactable], sorted by highest [member Area3D.priority] then nearest distance.
func pick_at(screen_position: Vector2) -> Interactable:
	if not enabled or interactable_mask == 0 or not is_inside_tree():
		return null
	var active_camera := get_active_camera()
	if active_camera == null or not active_camera.is_inside_tree():
		return null
	var world := active_camera.get_world_3d()
	if world == null:
		return null
	var space := world.direct_space_state
	if space == null:
		return null
	var origin := active_camera.project_ray_origin(screen_position)
	var direction := active_camera.project_ray_normal(screen_position)
	var endpoint := origin + direction * ray_length
	var query := PhysicsRayQueryParameters3D.create(origin, endpoint, interactable_mask)
	query.collide_with_areas = true
	query.collide_with_bodies = false
	query.hit_from_inside = true
	var excluded: Array[RID] = []
	var candidates: Array[Dictionary] = []
	for hit_index in max_overlap_hits:
		query.exclude = excluded
		_raycast_count += 1
		var hit := space.intersect_ray(query)
		if hit.is_empty():
			break
		var hit_rid: RID = hit.rid
		excluded.append(hit_rid)
		var interactable := hit.collider as Interactable
		if interactable != null and interactable.enabled:
			var hit_point: Vector3 = hit.position
			candidates.append({
				"node": interactable,
				"priority": interactable.priority,
				"distance_sq": origin.distance_squared_to(hit_point),
				"point": hit_point,
			})
	if candidates.is_empty():
		return null
	candidates.sort_custom(_compare_candidates)
	for candidate in candidates:
		var target := candidate.node as Interactable
		if occluder_mask == 0 or not _is_occluded(space, origin, direction, candidate.point as Vector3, target):
			return target
	return null


func _is_occluded(space: PhysicsDirectSpaceState3D, origin: Vector3, direction: Vector3, hit_point: Vector3,
		target: Interactable) -> bool:
	var distance := origin.distance_to(hit_point)
	if distance <= _MIN_OCCLUSION_DISTANCE:
		return false
	var check_end := origin + direction * maxf(0.0, distance - _OCCLUSION_PULLBACK)
	var query := PhysicsRayQueryParameters3D.create(origin, check_end, occluder_mask)
	query.collide_with_areas = false
	query.collide_with_bodies = true
	query.exclude = target.get_own_collider_rids()
	return not space.intersect_ray(query).is_empty()


func _set_hovered(next_target: Interactable) -> void:
	var previous := _hovered if is_instance_valid(_hovered) else null
	# A hovered interactable that was freed is no longer hovered, which listeners hear as a change to null.
	var freed := _hovered_id != 0 and previous == null
	if next_target == previous and not freed:
		if next_target != null:
			_apply_cursor_shape(next_target.cursor_shape)
		elif _cursor_applied:
			_restore_cursor_shape()
		return
	if previous != null:
		previous.set_hovered(false)
	_hovered = next_target
	_hovered_id = next_target.get_instance_id() if next_target != null else 0
	if _hovered != null:
		_hovered.set_hovered(true, default_highlight_material)
		_apply_cursor_shape(_hovered.cursor_shape)
	else:
		_restore_cursor_shape()
	hovered_changed.emit(_hovered, previous)


func _apply_cursor_shape(shape: Input.CursorShape) -> void:
	if not change_cursor:
		return
	if _cursor_applied and _applied_cursor_shape == shape:
		return
	_cursor_applied = true
	_applied_cursor_shape = shape
	Input.set_default_cursor_shape(shape)


func _restore_cursor_shape() -> void:
	if not _cursor_applied:
		return
	_cursor_applied = false
	_applied_cursor_shape = default_cursor_shape
	Input.set_default_cursor_shape(default_cursor_shape)


func _did_interactables_change(world: World3D) -> bool:
	if world == null:
		return false
	var changed := false
	var current_ids := {}
	for node in get_tree().get_nodes_in_group(Interactable.GROUP):
		var interactable := node as Interactable
		if interactable == null or not interactable.is_inside_tree() or interactable.get_world_3d() != world:
			continue
		var node_id := interactable.get_instance_id()
		var current_pos := interactable.global_position
		var current_enabled := interactable.enabled
		var current_priority := interactable.priority
		current_ids[node_id] = true
		if not _tracked_positions.has(node_id):
			_tracked_positions[node_id] = current_pos
			_tracked_enabled[node_id] = current_enabled
			_tracked_priorities[node_id] = current_priority
			changed = true
		else:
			if (_tracked_positions[node_id] as Vector3).distance_squared_to(current_pos) > _MOTION_EPSILON_SQ:
				_tracked_positions[node_id] = current_pos
				changed = true
			if bool(_tracked_enabled[node_id]) != current_enabled:
				_tracked_enabled[node_id] = current_enabled
				changed = true
			if int(_tracked_priorities[node_id]) != current_priority:
				_tracked_priorities[node_id] = current_priority
				changed = true
	if _tracked_positions.size() != current_ids.size():
		for tracked_id: int in _tracked_positions.keys():
			if not current_ids.has(tracked_id):
				_tracked_positions.erase(tracked_id)
				_tracked_enabled.erase(tracked_id)
				_tracked_priorities.erase(tracked_id)
				changed = true
	return changed


static func _compare_candidates(first: Dictionary, second: Dictionary) -> bool:
	if first.priority != second.priority:
		return first.priority > second.priority
	return first.distance_sq < second.distance_sq


func _get_configuration_warnings() -> PackedStringArray:
	var warnings := PackedStringArray()
	if interactable_mask == 0:
		warnings.append("Enable at least one physics layer on Interactable Mask.")
	return warnings
