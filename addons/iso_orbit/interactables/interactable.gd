@tool
class_name Interactable
extends Area3D
## A hoverable and usable 3D world object placed as a child of a prop, portal, or character.
##
## Its own [CollisionShape3D] children define the clickable hover volume on a dedicated physics layer
## ([constant DEFAULT_CLICK_LAYER] by default), independent of solid movement colliders. Interaction eligibility
## (enabled state, world match, [member user_group], and distance or [member proximity_area]) lives in one place:
## [method can_interact] and [method get_refusal_reason]. Games and network servers call the same check instead of
## duplicating range formulas.
##
## The component never reads input and never performs game mutations by itself: it validates actors, manages
## non-destructive hover highlights via [member GeometryInstance3D.material_overlay], optionally tracks actors entering
## and leaving interaction range ([member track_proximity]), and emits [signal interacted] when invoked.

## Hover state changed while playing.
signal hover_changed(hovered: bool)
## [param actor] passed [method can_interact] and activated this interactable.
signal interacted(actor: Node3D)
## [param actor] was refused with [param reason] (one of the [code]REASON_*[/code] constants).
signal interaction_refused(actor: Node3D, reason: StringName)
## With [member track_proximity] on: [param actor] entered valid interaction range.
signal actor_entered_range(actor: Node3D)
## With [member track_proximity] on: [param actor] left valid interaction range or this node became disabled.
signal actor_exited_range(actor: Node3D)

## Group joined at runtime so pointers, debug views, and games can discover live interactables in a level.
const GROUP := &"interactables"
## Default physics layer bit for clickable interactable volumes (layer 5).
const DEFAULT_CLICK_LAYER := 16
## Highlight source tag used by [method set_hovered].
const HIGHLIGHT_HOVER := &"hover"
## Default horizontal distance advantage (m) a challenger needs to replace the current nearby target at equal priority.
const NEARBY_HYSTERESIS := 0.12
## Tie-break distance weight (m) favoring the candidate closest to the actor's facing direction near equal distances.
const NEARBY_FACING_WEIGHT := 0.08
## Refusal reasons emitted by [signal interaction_refused] and returned by [method get_refusal_reason].
const REASON_DISABLED := &"disabled"
const REASON_INVALID_ACTOR := &"invalid_actor"
const REASON_WRONG_GROUP := &"wrong_group"
const REASON_OUT_OF_RANGE := &"out_of_range"
const REASON_UNREACHABLE := &"unreachable"

const _SHAPE_QUERY_MAX_HITS := 32
const _POINT_PROBE_HEIGHT := 0.5
const _APPROACH_MARGIN := 0.4
const _APPROACH_RANGE_RATIO := 0.75
# On a highlighted mesh: the interactables that highlight it, oldest first, as [instance id, material], and the
# overlay the mesh had before them. Interactables may share meshes (one highlight target): the mesh shows the newest
# one's material and gets its own back when the last one lets go, whatever order they let go in.
const _HOLDERS_META := &"_interactable_highlights"
const _OWN_OVERLAY_META := &"_interactable_own_overlay"
# The values that _init gives the area, offered by the Inspector's revert button.
const _REVERT_VALUES := {&"collision_layer": DEFAULT_CLICK_LAYER, &"collision_mask": 0, &"monitoring": false}

## Whether this object can currently be hovered or interacted with. Turning it off clears active hover and proximity.
@export var enabled := true:
	set(value):
		if enabled == value:
			return
		enabled = value
		if not Engine.is_editor_hint():
			if not enabled:
				_clear_all_highlights()
				_clear_actors_in_range()
			elif is_inside_tree():
				_refresh_proximity_now()
## Action label offered by the game's HUD prompt (translated by the game's UI).
@export var prompt_text := ""
## Cursor shape shown while hovered. Games may bind custom textures to shapes via
## [method Input.set_custom_mouse_cursor]. When multiple interactables overlap under the cursor, higher
## [member Area3D.priority] wins before closer distance.
@export var cursor_shape: Input.CursorShape = Input.CURSOR_POINTING_HAND

@export_group("Interaction")
## Group required for an actor to interact. Empty allows any [Node3D] in the same world.
@export var user_group := &"player":
	set(value):
		user_group = value
		update_configuration_warnings()
		if is_inside_tree() and not Engine.is_editor_hint():
			_refresh_proximity_now()
## Maximum horizontal distance from the interaction anchor when [member proximity_area] is unset.
@export_range(0.1, 20.0, 0.05, "or_greater", "suffix:m") var interaction_range := 2.0:
	set(value):
		interaction_range = value
		update_configuration_warnings()
## Maximum vertical offset from the interaction anchor when [member proximity_area] is unset.
@export_range(0.1, 10.0, 0.05, "or_greater", "suffix:m") var vertical_range := 2.5:
	set(value):
		vertical_range = value
		update_configuration_warnings()
## Optional [Area3D] that defines "in range" instead of [member interaction_range] (for example, a portal trigger).
@export var proximity_area: Area3D:
	set(value):
		if proximity_area == value:
			return
		_disconnect_proximity_area()
		proximity_area = value
		update_configuration_warnings()
		if is_inside_tree() and not Engine.is_editor_hint():
			_update_proximity_tracking()
## Optional marker where a navigating actor should walk when clicked from afar. Must lie within
## [member interaction_range] or [member proximity_area]. Does not move the interaction range anchor.
@export var approach_point: Marker3D:
	set(value):
		approach_point = value
		update_configuration_warnings()
## Whether an approaching controller should turn the actor toward this object on interaction.
@export var face_on_interact := true
## Emit [signal actor_entered_range] and [signal actor_exited_range] for nearby actors of [member user_group],
## supporting keyboard prompt workflows alongside distant clicks.
@export var track_proximity := false:
	set(value):
		if track_proximity == value:
			return
		track_proximity = value
		update_configuration_warnings()
		if is_inside_tree() and not Engine.is_editor_hint():
			_update_proximity_tracking()

@export_group("Highlight")
## Apply a highlight overlay to meshes under [member highlight_target] (or the parent [Node3D]) when hovered or
## highlighted by another source (see [method set_highlight_source]).
@export var highlight_enabled := true:
	set(value):
		if highlight_enabled == value:
			return
		highlight_enabled = value
		update_configuration_warnings()
		if not Engine.is_editor_hint():
			_sync_highlight()
## Root node whose [MeshInstance3D] descendants receive the hover overlay. When unset, defaults to the parent [Node3D].
@export var highlight_target: Node3D:
	set(value):
		highlight_target = value
		update_configuration_warnings()
## Optional material assigned to [member GeometryInstance3D.material_overlay] while highlighted.
## When unset, uses the active source's fallback (such as [member InteractablePointer.default_highlight_material]).
@export var highlight_material: Material:
	set(value):
		if highlight_material == value:
			return
		highlight_material = value
		if not Engine.is_editor_hint() and is_inside_tree():
			_sync_highlight()

var _hovered := false
var _highlight_sources := {}
var _applied_material: Material
# The meshes this interactable highlights now.
var _held_meshes: Array[MeshInstance3D] = []
var _actors_in_range: Array[Node3D] = []
var _connected_proximity: Area3D


func _init() -> void:
	# A clickable, passive area. The scene keeps these values; the Inspector reverts to them
	# (_property_get_revert), so a revert never takes the node off its click layer.
	collision_layer = DEFAULT_CLICK_LAYER
	collision_mask = 0
	monitoring = false
	monitorable = true


func _enter_tree() -> void:
	if Engine.is_editor_hint():
		update_configuration_warnings()
		return
	add_to_group(GROUP)
	# Connected on every entry, as _exit_tree disconnects on every exit: an object moved to another parent keeps
	# tracking.
	_update_proximity_tracking()


func _property_can_revert(property: StringName) -> bool:
	return _REVERT_VALUES.has(property)


func _property_get_revert(property: StringName) -> Variant:
	return _REVERT_VALUES.get(property)


func _ready() -> void:
	if Engine.is_editor_hint():
		set_physics_process(false)
		update_configuration_warnings()
		return
	# READY turns _physics_process on; only polling the range without a proximity area needs it.
	set_physics_process(track_proximity and proximity_area == null)


func _exit_tree() -> void:
	if Engine.is_editor_hint():
		return
	_disconnect_proximity_area()
	_clear_all_highlights()
	_clear_actors_in_range()


func _notification(what: int) -> void:
	if Engine.is_editor_hint() and what == NOTIFICATION_CHILD_ORDER_CHANGED:
		update_configuration_warnings()


func _physics_process(_delta: float) -> void:
	if Engine.is_editor_hint() or not track_proximity or proximity_area != null:
		return
	_poll_proximity()


## Whether this interactable is currently hovered by a pointer.
func is_hovered() -> bool:
	return _hovered


## Whether a highlight overlay is currently active (from pointer hover or any external source).
func is_highlighted() -> bool:
	return _applied_material != null


## Sets the hover state and updates the [constant HIGHLIGHT_HOVER] highlight source. Does nothing in the editor.
func set_hovered(hovered: bool, fallback_material: Material = null) -> void:
	if Engine.is_editor_hint():
		return
	var desired := hovered and enabled
	if desired == _hovered:
		return
	_hovered = desired
	set_highlight_source(HIGHLIGHT_HOVER, _hovered, fallback_material)
	hover_changed.emit(_hovered)


## Adds or removes a named highlight [param source] (for example [code]&"prompt"[/code] for nearby key interaction).
## The overlay stays active as long as at least one source remains active, so pointer hover and proximity highlights
## never cancel each other. Does nothing in the editor.
func set_highlight_source(source: StringName, active: bool, fallback_material: Material = null) -> void:
	if Engine.is_editor_hint() or source == &"":
		return
	if active and enabled:
		_highlight_sources[source] = fallback_material
	else:
		_highlight_sources.erase(source)
	_sync_highlight()


## Returns the refusal reason if [param actor] cannot currently interact, or an empty [StringName] when allowed.
## This is the single source of truth shared by prompts, distant clicks, and authoritative servers.
func get_refusal_reason(actor: Node3D) -> StringName:
	if not enabled:
		return REASON_DISABLED
	if not is_instance_valid(actor) or not actor.is_inside_tree() or not is_inside_tree():
		return REASON_INVALID_ACTOR
	if actor.get_world_3d() != get_world_3d():
		return REASON_INVALID_ACTOR
	if user_group != &"" and not actor.is_in_group(user_group):
		return REASON_WRONG_GROUP
	if not is_in_range(actor):
		return REASON_OUT_OF_RANGE
	return &""


## Whether [param actor] may interact with this object right now.
func can_interact(actor: Node3D) -> bool:
	return get_refusal_reason(actor) == &""


## Validates [param actor] with [method get_refusal_reason] and emits [signal interacted] or
## [signal interaction_refused]. Returns whether the interaction succeeded.
func interact(actor: Node3D) -> bool:
	var reason := get_refusal_reason(actor)
	if reason != &"":
		interaction_refused.emit(actor, reason)
		return false
	interacted.emit(actor)
	return true


## Emits [signal interaction_refused] with an externally determined [param reason]
## (such as [constant REASON_UNREACHABLE]).
func refuse(actor: Node3D, reason: StringName) -> void:
	interaction_refused.emit(actor, reason)


## Whether [param actor] is currently within the authored interaction range or [member proximity_area].
func is_in_range(actor: Node3D) -> bool:
	if not is_instance_valid(actor) or not actor.is_inside_tree() or not is_inside_tree():
		return false
	if actor.get_world_3d() != get_world_3d():
		return false
	if proximity_area != null:
		return _area_contains_actor(proximity_area, actor)
	return is_point_in_range(actor.global_position)


## Whether a world [param point] (typically a standing feet position on the navigation mesh) lies within range.
func is_point_in_range(point: Vector3) -> bool:
	if not is_inside_tree() or not point.is_finite():
		return false
	if proximity_area != null:
		return _area_contains_point(proximity_area, point)
	var anchor := get_range_anchor()
	var horizontal := Vector2(point.x - anchor.x, point.z - anchor.z).length()
	return horizontal <= interaction_range and absf(point.y - anchor.y) <= vertical_range


## World-space reference point used for distance checks and nearby priority tie-breaking.
## Uses [member proximity_area] when assigned; otherwise stays at this node's [member Node3D.global_position].
func get_range_anchor() -> Vector3:
	if proximity_area != null and proximity_area.is_inside_tree():
		return proximity_area.global_position
	return global_position


## Chooses which of several nearby targets an actor at [param actor_position] acts on (for example with a key) and
## returns its index in [param anchors], or -1 when there is none. [param anchors] holds where each target is (an
## [Interactable]'s [method get_range_anchor], or the position of any other target the game offers), and
## [param priorities] each target's priority ([member Area3D.priority] for an [Interactable]).
##
## A higher priority wins first. Among the highest, the smallest horizontal distance wins, biased slightly by
## [param actor_forward] ([constant NEARBY_FACING_WEIGHT]), so targets at the same distance follow the way the actor
## faces. The target at index [param current], the one chosen before, keeps its place unless a challenger is closer by
## more than [param hysteresis], so the choice does not flicker at a boundary. Exact ties keep [param current] or prefer
## the later index. Returns -1 when the two arrays differ in size.
static func pick_nearby(anchors: PackedVector3Array, priorities: PackedInt32Array, actor_position: Vector3,
		actor_forward := Vector3.ZERO, current := -1, hysteresis := NEARBY_HYSTERESIS) -> int:
	if anchors.is_empty() or priorities.size() != anchors.size():
		return -1
	var flat_forward := Vector2(actor_forward.x, actor_forward.z)
	flat_forward = flat_forward.normalized() if flat_forward.length_squared() > 0.0001 else Vector2.ZERO
	var top_priority := priorities[0]
	for priority in priorities:
		top_priority = maxi(top_priority, priority)
	var best := -1
	var best_score := INF
	var current_score := INF
	for index in anchors.size():
		if priorities[index] != top_priority:
			continue
		var score := _nearby_score(anchors[index], actor_position, flat_forward)
		if index == current:
			current_score = score
		if best == -1 or score < best_score - 0.001:
			best = index
			best_score = score
		elif absf(score - best_score) <= 0.001:
			best = index
			best_score = minf(best_score, score)
	if current >= 0 and current < anchors.size() and priorities[current] == top_priority and best != current \
			and best_score + maxf(hysteresis, 0.0) >= current_score:
		return current
	return best


static func _nearby_score(anchor: Vector3, actor_position: Vector3, flat_forward: Vector2) -> float:
	var offset := Vector2(anchor.x - actor_position.x, anchor.z - actor_position.z)
	var distance := offset.length()
	if flat_forward == Vector2.ZERO or distance < 0.001:
		return distance
	var alignment := (offset / distance).dot(flat_forward)
	return distance - alignment * NEARBY_FACING_WEIGHT


## World position an actor should navigate to before interacting. Uses [member approach_point] when assigned;
## otherwise picks a nearby reachable navigation point on the side facing [param from_position].
func get_approach_position(from_position := Vector3(INF, INF, INF), navigation_layers := 1) -> Vector3:
	if approach_point != null and approach_point.is_inside_tree():
		return approach_point.global_position
	var anchor := proximity_area.global_position if proximity_area != null and proximity_area.is_inside_tree() \
			else global_position
	var probe := anchor
	if proximity_area == null and from_position.is_finite():
		var away := Vector3(from_position.x - anchor.x, 0.0, from_position.z - anchor.z)
		var horizontal_distance := away.length()
		if horizontal_distance > 0.001:
			var stand_radius := minf(_get_click_horizontal_radius() + _APPROACH_MARGIN,
					interaction_range * _APPROACH_RANGE_RATIO)
			if stand_radius > 0.05 and horizontal_distance > stand_radius:
				probe = anchor + away / horizontal_distance * stand_radius
	if is_inside_tree():
		var map := get_world_3d().navigation_map
		if NavigationServer3D.map_get_iteration_id(map) != 0:
			var snapped := get_closest_navigation_point(map, probe, navigation_layers)
			if snapped.is_finite() and is_point_in_range(snapped):
				return snapped
			if probe != anchor:
				var snapped_anchor := get_closest_navigation_point(map, anchor, navigation_layers)
				if snapped_anchor.is_finite() and is_point_in_range(snapped_anchor):
					return snapped_anchor
	return probe


## The node whose [MeshInstance3D] descendants are highlighted while hovered.
func get_highlight_root() -> Node3D:
	if highlight_target != null:
		return highlight_target
	return get_parent() as Node3D


## The RIDs of this area and of the bodies of its own object (its parent, the [method get_highlight_root] and the
## parent's other bodies), so that a check for walls between the camera and the object does not stop at the
## object itself.
func get_own_collider_rids() -> Array[RID]:
	var rids: Array[RID] = [get_rid()]
	var owner_node := get_parent()
	if owner_node is CollisionObject3D:
		rids.append((owner_node as CollisionObject3D).get_rid())
	var root_node := get_highlight_root()
	if root_node != null and root_node != owner_node and root_node is CollisionObject3D:
		rids.append((root_node as CollisionObject3D).get_rid())
	if owner_node != null:
		for child in owner_node.get_children():
			if child is PhysicsBody3D:
				var child_rid := (child as PhysicsBody3D).get_rid()
				if not child_rid in rids:
					rids.append(child_rid)
	return rids


## Currently tracked nearby actors (requires [member track_proximity]).
func get_actors_in_range() -> Array[Node3D]:
	var alive: Array[Node3D] = []
	for actor in _actors_in_range:
		if is_instance_valid(actor):
			alive.append(actor)
	return alive


func _sync_highlight() -> void:
	if not enabled or not highlight_enabled or _highlight_sources.is_empty():
		_restore_highlight()
		return
	var desired_material := _resolve_highlight_material()
	if desired_material == null:
		_restore_highlight()
		return
	if _applied_material == desired_material and not _held_meshes.is_empty():
		return
	_apply_highlight(desired_material)


func _resolve_highlight_material() -> Material:
	if highlight_material != null:
		return highlight_material
	var hover_fallback: Variant = _highlight_sources.get(HIGHLIGHT_HOVER)
	if hover_fallback is Material:
		return hover_fallback as Material
	for candidate: Variant in _highlight_sources.values():
		if candidate is Material:
			return candidate as Material
	return null


func _clear_all_highlights() -> void:
	_highlight_sources.clear()
	_restore_highlight()
	if _hovered:
		_hovered = false
		hover_changed.emit(false)


func _apply_highlight(material: Material) -> void:
	_restore_highlight()
	if not highlight_enabled or material == null:
		return
	var root_node := get_highlight_root()
	if root_node == null:
		return
	_applied_material = material
	# Collect meshes fresh on each activation so dynamically swapped or spawned models are highlighted too.
	_collect_and_apply_meshes(root_node, material)


func _collect_and_apply_meshes(node: Node, material: Material) -> void:
	if node is MeshInstance3D:
		var mesh_instance := node as MeshInstance3D
		if mesh_instance.mesh != null:
			var holders: Array = mesh_instance.get_meta(_HOLDERS_META, [])
			if holders.is_empty():
				mesh_instance.set_meta(_OWN_OVERLAY_META, mesh_instance.material_overlay)
			holders.append([get_instance_id(), material])
			mesh_instance.set_meta(_HOLDERS_META, holders)
			mesh_instance.material_overlay = material
			_held_meshes.append(mesh_instance)
	for child in node.get_children():
		# Another interactable inside the object highlights its own meshes.
		if child != self and child.is_in_group(GROUP):
			continue
		_collect_and_apply_meshes(child, material)


func _restore_highlight() -> void:
	for mesh_instance in _held_meshes:
		if is_instance_valid(mesh_instance):
			_let_go_of(mesh_instance)
	_held_meshes.clear()
	_applied_material = null


# Takes this interactable out of the mesh's holders. The mesh then shows the newest holder left, or its own overlay
# when none is left; an overlay that another system put on the mesh meanwhile stays.
func _let_go_of(mesh_instance: MeshInstance3D) -> void:
	var holders: Array = mesh_instance.get_meta(_HOLDERS_META, [])
	var mine := holders.find_custom(func(holder: Array) -> bool: return holder[0] == get_instance_id())
	if mine == -1:
		return
	var shown: Material = holders[-1][1]
	var replaced := mesh_instance.material_overlay != shown
	holders.remove_at(mine)
	if holders.is_empty():
		if not replaced:
			mesh_instance.material_overlay = mesh_instance.get_meta(_OWN_OVERLAY_META)
		mesh_instance.remove_meta(_HOLDERS_META)
		mesh_instance.remove_meta(_OWN_OVERLAY_META)
		return
	mesh_instance.set_meta(_HOLDERS_META, holders)
	if not replaced:
		mesh_instance.material_overlay = holders[-1][1]


func _update_proximity_tracking() -> void:
	_disconnect_proximity_area()
	if not track_proximity:
		set_physics_process(false)
		_clear_actors_in_range()
		return
	if proximity_area != null:
		set_physics_process(false)
		_connected_proximity = proximity_area
		if not _connected_proximity.body_entered.is_connected(_on_proximity_body_entered):
			_connected_proximity.body_entered.connect(_on_proximity_body_entered)
		if not _connected_proximity.body_exited.is_connected(_on_proximity_body_exited):
			_connected_proximity.body_exited.connect(_on_proximity_body_exited)
		_refresh_proximity_now()
	else:
		set_physics_process(true)
		_poll_proximity()


func _disconnect_proximity_area() -> void:
	if is_instance_valid(_connected_proximity):
		if _connected_proximity.body_entered.is_connected(_on_proximity_body_entered):
			_connected_proximity.body_entered.disconnect(_on_proximity_body_entered)
		if _connected_proximity.body_exited.is_connected(_on_proximity_body_exited):
			_connected_proximity.body_exited.disconnect(_on_proximity_body_exited)
	_connected_proximity = null


func _refresh_proximity_now() -> void:
	if not track_proximity or not is_inside_tree():
		return
	if proximity_area != null:
		var present: Array[Node3D] = []
		if enabled and proximity_area.is_inside_tree():
			for body in proximity_area.get_overlapping_bodies():
				var actor := body as Node3D
				if actor != null and can_interact(actor):
					present.append(actor)
		_sync_actors_in_range(present)
	else:
		_poll_proximity()


func _poll_proximity() -> void:
	if not enabled or not is_inside_tree():
		_clear_actors_in_range()
		return
	var present: Array[Node3D] = []
	if user_group != &"":
		for candidate in get_tree().get_nodes_in_group(user_group):
			var actor := candidate as Node3D
			if actor != null and can_interact(actor):
				present.append(actor)
	_sync_actors_in_range(present)


func _sync_actors_in_range(present: Array[Node3D]) -> void:
	for index in range(_actors_in_range.size() - 1, -1, -1):
		var tracked := _actors_in_range[index]
		if not is_instance_valid(tracked) or not tracked in present:
			_actors_in_range.remove_at(index)
			if is_instance_valid(tracked):
				actor_exited_range.emit(tracked)
	for actor in present:
		if not actor in _actors_in_range:
			_actors_in_range.append(actor)
			actor_entered_range.emit(actor)


func _clear_actors_in_range() -> void:
	if _actors_in_range.is_empty():
		return
	var leaving := _actors_in_range.duplicate()
	_actors_in_range.clear()
	for actor in leaving:
		if is_instance_valid(actor):
			actor_exited_range.emit(actor)


func _on_proximity_body_entered(body: Node3D) -> void:
	if not track_proximity or not can_interact(body) or body in _actors_in_range:
		return
	_actors_in_range.append(body)
	actor_entered_range.emit(body)


func _on_proximity_body_exited(body: Node3D) -> void:
	if not body in _actors_in_range:
		return
	_actors_in_range.erase(body)
	actor_exited_range.emit(body)


func _get_click_horizontal_radius() -> float:
	var radius := 0.0
	for child in get_children():
		if not child is CollisionShape3D:
			continue
		var shape_node := child as CollisionShape3D
		if shape_node.disabled or shape_node.shape == null:
			continue
		var shape := shape_node.shape
		var local_offset := Vector2(shape_node.position.x, shape_node.position.z).length()
		var scale_xz := maxf(shape_node.basis.x.length(), shape_node.basis.z.length())
		if shape is SphereShape3D:
			radius = maxf(radius, local_offset + (shape as SphereShape3D).radius * scale_xz)
		elif shape is CylinderShape3D:
			radius = maxf(radius, local_offset + (shape as CylinderShape3D).radius * scale_xz)
		elif shape is CapsuleShape3D:
			radius = maxf(radius, local_offset + (shape as CapsuleShape3D).radius * scale_xz)
		elif shape is BoxShape3D:
			var half := (shape as BoxShape3D).size * 0.5
			radius = maxf(radius, local_offset + Vector2(half.x, half.z).length() * scale_xz)
	return radius


## The point of the navigation [param map] closest to [param point] among its enabled regions on
## [param navigation_layers], or [code]Vector3(INF, INF, INF)[/code] when no region qualifies. Unlike
## [method NavigationServer3D.map_get_closest_point] it can leave out regions by their layers.
static func get_closest_navigation_point(map: RID, point: Vector3, navigation_layers: int) -> Vector3:
	var best := Vector3(INF, INF, INF)
	var best_distance_sq := INF
	for region: RID in NavigationServer3D.map_get_regions(map):
		if not NavigationServer3D.region_get_enabled(region):
			continue
		if (NavigationServer3D.region_get_navigation_layers(region) & navigation_layers) == 0:
			continue
		var candidate := NavigationServer3D.region_get_closest_point(region, point)
		var distance_sq := candidate.distance_squared_to(point)
		if distance_sq < best_distance_sq:
			best_distance_sq = distance_sq
			best = candidate
	return best


static func _area_contains_actor(area: Area3D, actor: Node3D) -> bool:
	if not is_instance_valid(area) or not area.is_inside_tree() or area.get_world_3d() != actor.get_world_3d():
		return false
	var physics_body := actor as PhysicsBody3D
	if physics_body == null:
		return area.overlaps_body(actor)
	if not area.monitoring:
		return false
	var mask := area.collision_mask & physics_body.collision_layer
	if mask == 0:
		return false
	var query := PhysicsShapeQueryParameters3D.new()
	query.collision_mask = mask
	var body_rid := physics_body.get_rid()
	var server_at: Transform3D = PhysicsServer3D.body_get_state(body_rid, PhysicsServer3D.BODY_STATE_TRANSFORM)
	var shift := server_at * physics_body.global_transform.affine_inverse()
	var space := area.get_world_3d().direct_space_state
	for owner_id: int in area.get_shape_owners():
		if area.is_shape_owner_disabled(owner_id):
			continue
		query.transform = shift * area.global_transform * area.shape_owner_get_transform(owner_id)
		for shape_index: int in area.shape_owner_get_shape_count(owner_id):
			query.shape = area.shape_owner_get_shape(owner_id, shape_index)
			var excluded: Array[RID] = []
			while true:
				query.exclude = excluded
				var hits := space.intersect_shape(query, _SHAPE_QUERY_MAX_HITS)
				for hit: Dictionary in hits:
					if hit.rid == body_rid:
						return true
					excluded.append(hit.rid)
				if hits.size() < _SHAPE_QUERY_MAX_HITS:
					break
	return false


func _area_contains_point(area: Area3D, point: Vector3) -> bool:
	if not is_instance_valid(area) or not area.is_inside_tree():
		return false
	var probe := point + Vector3.UP * _POINT_PROBE_HEIGHT
	var checked_shape := false
	for owner_id: int in area.get_shape_owners():
		if area.is_shape_owner_disabled(owner_id):
			continue
		var shape_world := area.global_transform * area.shape_owner_get_transform(owner_id)
		var local_feet := shape_world.affine_inverse() * point
		var local_probe := shape_world.affine_inverse() * probe
		for shape_index: int in area.shape_owner_get_shape_count(owner_id):
			var shape := area.shape_owner_get_shape(owner_id, shape_index)
			if shape == null:
				continue
			checked_shape = true
			if _shape_contains_local_point(shape, local_probe) or _shape_contains_local_point(shape, local_feet):
				return true
	if not checked_shape:
		var anchor := area.global_position
		return Vector2(point.x - anchor.x, point.z - anchor.z).length() <= interaction_range \
				and absf(point.y - anchor.y) <= vertical_range
	return false


static func _shape_contains_local_point(shape: Shape3D, local_point: Vector3) -> bool:
	if shape is SphereShape3D:
		return local_point.length() <= (shape as SphereShape3D).radius + 0.05
	if shape is CylinderShape3D:
		var cylinder := shape as CylinderShape3D
		return Vector2(local_point.x, local_point.z).length() <= cylinder.radius + 0.05 \
				and absf(local_point.y) <= cylinder.height * 0.5 + 0.1
	if shape is CapsuleShape3D:
		var capsule := shape as CapsuleShape3D
		var half_cyl := maxf(0.0, capsule.height * 0.5 - capsule.radius)
		var clamped_y := clampf(local_point.y, -half_cyl, half_cyl)
		return local_point.distance_to(Vector3(0.0, clamped_y, 0.0)) <= capsule.radius + 0.05
	if shape is BoxShape3D:
		var half := (shape as BoxShape3D).size * 0.5 + Vector3(0.05, 0.1, 0.05)
		return absf(local_point.x) <= half.x and absf(local_point.y) <= half.y and absf(local_point.z) <= half.z
	return false


func _has_click_shape() -> bool:
	for child in get_children():
		if child is CollisionShape3D and not (child as CollisionShape3D).disabled \
				and (child as CollisionShape3D).shape != null:
			return true
		if child is CollisionPolygon3D and not (child as CollisionPolygon3D).disabled:
			return true
	return false


func _get_configuration_warnings() -> PackedStringArray:
	var warnings := PackedStringArray()
	if not _has_click_shape():
		warnings.append("Add a CollisionShape3D child to define the clickable volume.")
	if collision_layer == 0:
		warnings.append("Enable a physics layer on Collision Layer so InteractablePointer can detect this node.")
	if highlight_enabled and get_highlight_root() == null:
		warnings.append("Assign Highlight Target or place Interactable under a Node3D.")
	if proximity_area == null and interaction_range <= 0.0:
		warnings.append("Set Interaction Range greater than zero or assign Proximity Area.")
	if track_proximity and proximity_area == null and user_group == &"":
		warnings.append("Set User Group or assign Proximity Area when Track Proximity is enabled.")
	if approach_point != null and is_inside_tree() and approach_point.is_inside_tree() \
			and not is_point_in_range(approach_point.global_position):
		warnings.append("Approach Point lies outside Interaction Range or Proximity Area.")
	return warnings
