class_name SpawnPoint
extends Marker3D
## Where a character appears on a level: at the start of the game or on arrival through a [LevelPortal]. The character
## stands where the marker is and faces along its −Z, the forward direction of a node (the blue axis of the gizmo points
## the other way). [LevelHost] finds the point by [member spawn_name] among the points of the level.
##
## Put the marker on the ground: the character's feet go there. Keep it out of portal areas and places: a character that
## appears inside a portal would be asked at once whether to travel back.
##
## Several characters that appear at one point, the players of a network game, each get a free place there
## ([method find_free_place]): the point itself, then beside it and in rows behind it, [member spacing] apart, and none
## inside an area that would notice the character ([member keep_out_of_areas]). The same search works around any point,
## beside another character for example ([method find_free_place_around]).

## The group that contains all spawn points.
const GROUP := &"spawn_points"
# The places at the point, nearest first ([method find_free_place]): across the point (x, to the right) and behind it
# (y), in spacings.
const _SPOTS: Array[Vector2] = [
	Vector2(0, 0), Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1), Vector2(1, 1), Vector2(-1, 1), Vector2(2, 0),
	Vector2(-2, 0), Vector2(0, 2), Vector2(2, 1), Vector2(-2, 1), Vector2(1, 2), Vector2(-1, 2), Vector2(2, 2),
	Vector2(-2, 2), Vector2(3, 0), Vector2(-3, 0), Vector2(0, 3), Vector2(3, 1), Vector2(-3, 1), Vector2(1, 3),
	Vector2(-1, 3), Vector2(3, 2), Vector2(-3, 2), Vector2(2, 3), Vector2(-2, 3), Vector2(3, 3), Vector2(-3, 3),
]
# How far above and below a place the ground is looked for, m.
const _GROUND_PROBE := 0.5
# How high above the ground a place is tried, so that the ground itself is not in the way, m.
const _GROUND_CLEARANCE := 0.05
# Spawn points in the same World3D must see each other's pending placements until physics sees the moved bodies.
const _RESERVATIONS := &"_iso_orbit_spawn_reservations"

## The name portals and [method LevelHost.change_level] ask for. Every level needs a "default" one: there the game
## starts, and a character arrives there when the name asked for is not on the level.
@export var spawn_name := &"default"

## How far apart the places at the point are ([method find_free_place]): characters stand side by side across it, then
## in rows behind it.
@export_range(0.5, 5.0, 0.1, "suffix:m") var spacing := 1.5

## A place inside an area that sees the character, one whose [member CollisionObject3D.collision_mask] takes the
## character's layer, is not free: a portal, a use zone, a place to discover. A character that appeared in a portal
## would be asked at once whether to travel back. Off: areas are not looked at.
@export var keep_out_of_areas := true


func _init() -> void:
	add_to_group(GROUP)


## The spawn point named [param point_name] on [param level], or its "default" one if there is none by that name;
## [code]null[/code] if there is neither.
static func find(level: Node, point_name := &"default") -> SpawnPoint:
	if level == null or not level.is_inside_tree():
		return null
	var fallback: SpawnPoint = null
	for node in level.get_tree().get_nodes_in_group(GROUP):
		var point := node as SpawnPoint
		if point == null or not level.is_ancestor_of(point):
			continue
		if point.spawn_name == point_name:
			return point
		if point.spawn_name == &"default":
			fallback = point
	return fallback


## Where a character that appears here faces: −Z of the marker, horizontally.
func get_facing() -> Vector3:
	var forward := -global_basis.z
	return Vector3(forward.x, 0.0, forward.z).normalized()


## The nearest free place for [param body] at this point, in the point's world; the body need not be in the tree yet.
## The places are [member spacing] apart: the point itself, then beside it, right and left in turn, then in rows behind
## it. A place is free when the body's own shapes there touch nothing the body collides with (another character, a
## wall, a prop), the [param ignored] bodies aside, there is ground under it that is no character, and, with
## [member keep_out_of_areas], no area there would notice the body; a place given to another body since the last
## physics step is not free either. With no free place it is the point itself, and a warning says so.
func find_free_place(body: CollisionObject3D, ignored: Array[RID] = []) -> Vector3:
	return find_free_place_with_basis(body, body.global_basis if body.is_inside_tree() else body.basis, ignored)


## Finds and reserves a free place as [method find_free_place] does, using [param body_basis] as the body's future
## global basis, including its scale. This does not change the body or put it into the point's world.
func find_free_place_with_basis(body: CollisionObject3D, body_basis: Basis, ignored: Array[RID] = []) -> Vector3:
	var found := find_free_place_around(self, global_transform, body, body_basis, ignored, spacing, keep_out_of_areas)
	if is_nan(found.y):
		push_warning("SpawnPoint: no free place for %s at %s." % [body.name, name])
		return global_position
	return found


## The nearest free place for [param body] around [param origin], in the 3D world of [param near], found and reserved
## as at a spawn point ([method find_free_place_with_basis]): [param origin] itself, then beside it along its x axis,
## right and left in turn, then in rows behind it along its z axis, [param spacing] apart; with
## [param keep_out_of_areas], none inside an area of that world that sees the body. Reservations are shared with the
## spawn points of the world. For a character that appears beside another, such as a newcomer beside the host of a
## network game. A vector of [constant @GDScript.NAN] when no place is free: the caller chooses where to go then.
static func find_free_place_around(near: Node3D, origin: Transform3D, body: CollisionObject3D, body_basis: Basis,
		ignored: Array[RID] = [], spacing := 1.5, keep_out_of_areas := true) -> Vector3:
	var world := near.get_world_3d()
	var frame := Engine.get_physics_frames()
	var reservations: Dictionary = world.get_meta(_RESERVATIONS, {})
	if reservations.get("frame", -1) != frame:
		reservations = {frame = frame, shapes = []}
		world.set_meta(_RESERVATIONS, reservations)
	var reserved: Array = reservations.shapes
	var shapes := _shapes_of(body)
	# An inactive, temporary space gives exact native shape queries without placing blockers in the game's world: the
	# places given in this step, and the areas that would notice the body.
	var pending := PhysicsServer3D.space_create()
	var obstacle := PhysicsServer3D.body_create()
	PhysicsServer3D.body_set_mode(obstacle, PhysicsServer3D.BODY_MODE_STATIC)
	PhysicsServer3D.body_set_collision_layer(obstacle, 1)
	var blockers := 0
	for entry: Array in reserved:
		PhysicsServer3D.body_add_shape(obstacle, (entry[0] as Shape3D).get_rid(), entry[1])
		blockers += 1
	if keep_out_of_areas:
		for area in _areas_seeing(near, world, body):
			for owner_id: int in area.get_shape_owners():
				if area.is_shape_owner_disabled(owner_id):
					continue
				for index in area.shape_owner_get_shape_count(owner_id):
					PhysicsServer3D.body_add_shape(obstacle, area.shape_owner_get_shape(owner_id, index).get_rid(),
							area.global_transform * area.shape_owner_get_transform(owner_id))
					blockers += 1
	if blockers > 0:
		PhysicsServer3D.body_set_space(obstacle, pending)
	var pending_space := PhysicsServer3D.space_get_direct_state(pending)
	var found := Vector3(NAN, NAN, NAN)
	var across := origin.basis.x.normalized()
	var behind := origin.basis.z.normalized()
	for spot: Vector2 in _SPOTS:
		var at := origin.origin + (across * spot.x + behind * spot.y) * spacing
		var ground := _free_ground(world.direct_space_state, body, at, ignored, shapes, body_basis)
		var place := Transform3D(body_basis, Vector3(at.x, ground, at.z))
		if not is_nan(ground) and _fits(pending_space, shapes, place, 1):
			found = place.origin
			for entry: Array in shapes:
				reserved.append([entry[0], place * entry[1]])
			break
	PhysicsServer3D.free_rid(obstacle)
	PhysicsServer3D.free_rid(pending)
	return found


## The monitoring areas in the world [param world] that would notice [param body] (their mask takes its layer), found
## under the viewport of [param near].
static func _areas_seeing(near: Node, world: World3D, body: CollisionObject3D) -> Array[Area3D]:
	var areas: Array[Area3D] = []
	for node in near.get_viewport().find_children("*", "Area3D", true, false):
		var area := node as Area3D
		if area.monitoring and area.collision_mask & body.collision_layer != 0 and area.get_world_3d() == world:
			areas.append(area)
	return areas


## The height of the ground under [param at] if [param body] fits there, touching nothing it collides with but the
## ground and the [param ignored] bodies; NAN if something is in the way or there is no ground to stand on.
static func _free_ground(space: PhysicsDirectSpaceState3D, body: CollisionObject3D, at: Vector3,
		ignored: Array[RID], shapes: Array, body_basis: Basis) -> float:
	var exclude: Array[RID] = ignored.duplicate()
	exclude.append(body.get_rid())
	var ray := PhysicsRayQueryParameters3D.create(at + Vector3.UP * _GROUND_PROBE,
			at + Vector3.DOWN * _GROUND_PROBE * 2.0, body.collision_mask, exclude)
	var ground := space.intersect_ray(ray)
	# Another character under the place is no ground: a body put there would stand on its head.
	if ground.is_empty() or ground.collider is CharacterBody3D:
		return NAN
	# A little above the ground, so that the ground itself is not in the way.
	var place := Transform3D(body_basis, Vector3(at.x, ground.position.y + _GROUND_CLEARANCE, at.z))
	return ground.position.y if _fits(space, shapes, place, body.collision_mask, exclude) else NAN


## The body's enabled shapes with their local transforms; references keep reserved shapes alive for this step.
static func _shapes_of(body: CollisionObject3D) -> Array:
	var shapes := []
	for owner_id: int in body.get_shape_owners():
		if body.is_shape_owner_disabled(owner_id):
			continue
		for index in body.shape_owner_get_shape_count(owner_id):
			shapes.append([body.shape_owner_get_shape(owner_id, index), body.shape_owner_get_transform(owner_id)])
	return shapes


## Whether [param shapes] at [param place] touch nothing selected by the query mask and exclusions.
static func _fits(space: PhysicsDirectSpaceState3D, shapes: Array, place: Transform3D, mask: int,
		ignored: Array[RID] = []) -> bool:
	var query := PhysicsShapeQueryParameters3D.new()
	query.collision_mask = mask
	query.exclude = ignored
	for entry: Array in shapes:
		query.transform = place * entry[1]
		query.shape = entry[0]
		if not space.intersect_shape(query, 1).is_empty():
			return false
	return true
