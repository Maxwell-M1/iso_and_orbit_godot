extends "res://tests/check_suite.gd"
## The demo's offline things: one offered action for a lever or a portal, a brazier lit by the lever, and a boat
## that sails at its speed and wraps its route. All interaction checks go through the real game's prompt.

const ISLAND := "res://shared/world/levels/island/island.tscn"
const MEADOW := "res://shared/world/levels/world/world.tscn"
const LEVER := preload("res://shared/world/levels/world/brazier/brazier_lever.tscn")
const BRAZIER := preload("res://shared/world/levels/world/brazier/start_brazier.tscn")


func _checks() -> Array[Callable]:
	return [_check_prop_solids, _check_lever_base, _check_lever_navigation, _check_brazier_interior,
		_check_reversible_ignition, _check_resized_lever, _check_prop_routes,
		_check_lever, _check_offer_order, _check_freed_zone, _check_boat]


## Reversing the lever retraces the same flame, ember and light curves from the current playhead.
func _check_reversible_ignition() -> void:
	var brazier := BRAZIER.instantiate() as DemoBrazier
	brazier.lit = true
	_tree.root.add_child(brazier)
	var player := brazier.ignition_player
	player.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	var duration := player.current_animation_length
	var full_energy := brazier.light.light_energy
	_expect(brazier.flames.visible and full_energy > 0.0 and not player.is_playing(),
			"a brazier loaded already lit starts at full strength")
	brazier.lit = false
	player.advance(0.0)
	player.advance(duration * 0.65)
	var dim := _fire_appearance(brazier)
	_expect(dim.x > 0.0 and dim.x < full_energy and dim.y > 0.0 and dim.y < 1.0 and dim.z > 0.0 and dim.z < 1.0,
			"the light, flame and embers fade through intermediate values")
	brazier.lit = true
	player.advance(0.0)
	_expect(_fire_appearance(brazier).is_equal_approx(dim), "relighting a dying fire preserves its appearance")
	player.advance(duration * 0.2)
	var brighter := _fire_appearance(brazier)
	_expect(brighter.x > dim.x and brighter.y > dim.y and brighter.z > dim.z, "all three effects brighten together")
	brazier.lit = false
	player.advance(0.0)
	_expect(_fire_appearance(brazier).is_equal_approx(brighter), "extinguishing a rising fire preserves its appearance")
	player.advance(duration * 0.2)
	_expect(_fire_appearance(brazier).is_equal_approx(dim), "reversing retraces the same appearance")
	player.advance(duration)
	brazier.lit = true
	brazier.lit = false
	player.advance(0.0)
	player.advance(duration)
	_expect(not brazier.flames.visible and not brazier.embers.visible and not brazier.light.visible
			and is_zero_approx(brazier.light.light_energy), "two pulls in one frame leave a cold brazier dark")
	brazier.free()


func _fire_appearance(brazier: DemoBrazier) -> Vector3:
	var flames := brazier.flames as GeometryInstance3D
	var embers := brazier.embers as GeometryInstance3D
	return Vector3(brazier.light.light_energy, 1.0 - flames.transparency, 1.0 - embers.transparency)


## The lever blocks the whole width of its base up to its post, so approaching from any side cannot step up or jitter.
func _check_lever_base() -> void:
	var view := SubViewport.new()
	view.own_world_3d = true
	_tree.root.add_child(view)
	var floor := StaticBody3D.new()
	var floor_shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(8, 0.2, 8)
	floor_shape.shape = box
	floor.position.y = -0.1
	floor.add_child(floor_shape)
	view.add_child(floor)
	var lever := LEVER.instantiate() as DemoLever
	view.add_child(lever)
	var shapes := lever.find_children("*", "CollisionShape3D", true, false).filter(
		func(node: Node) -> bool: return node.get_parent() == lever)
	var solid := shapes[0] as CollisionShape3D if not shapes.is_empty() else null
	var stone := lever.get_node("Mechanism/DressedStone") as MeshInstance3D
	var frame := lever.get_node("Mechanism/ForgedFrame") as MeshInstance3D
	var frame_top := (frame.transform * frame.get_aabb()).end.y
	var bounds := solid.transform * solid.shape.get_debug_mesh().get_aabb() if solid != null else AABB()
	var diameter := maxf(stone.get_aabb().size.x, stone.get_aabb().size.z)
	print("lever body bounds %s, stone diameter %.3f, frame top %.3f" % [bounds, diameter, frame_top])
	_expect(shapes.size() == 1 and solid.shape is CylinderShape3D
			and is_equal_approx(bounds.size.x, diameter)
			and is_zero_approx(bounds.position.y) and is_equal_approx(bounds.end.y, frame_top),
			"the lever owns one full-height cylinder as wide as its lower stone base")
	var body := load("res://gdscript/player/player.tscn").instantiate() as GroundCharacter
	body.position = Vector3(0, 0, 1.8)
	view.add_child(body)
	var mover := body.get_node("NavigationMover") as NavigationMover
	for side in 8:
		var direction := Vector3(sin(side * TAU / 8.0), 0, cos(side * TAU / 8.0))
		mover.stop()
		body.teleport(direction * 1.8)
		await _ticks(3)
		mover.steer(-direction)
		var contacted := false
		var highest := 0.0
		var nearest := INF
		var settled_min := INF
		var settled_max := 0.0
		for tick in ceili(1.5 * Engine.physics_ticks_per_second):
			await _tree.physics_frame
			highest = maxf(highest, body.position.y)
			var distance := Vector2(body.position.x, body.position.z).length()
			nearest = minf(nearest, distance)
			if tick >= Engine.physics_ticks_per_second:
				settled_min = minf(settled_min, distance)
				settled_max = maxf(settled_max, distance)
			for index in body.get_slide_collision_count():
				contacted = contacted or body.get_slide_collision(index).get_collider() == lever
		print("lever side %d: height %.5f, nearest %.5f, settled range %.5f, contact %s" % [
			side, highest, nearest, settled_max - settled_min, contacted])
		_expect(contacted and highest < 0.03 and nearest >= 0.82 and nearest < 1.0
				and settled_max - settled_min < 0.02,
				"approach %d stops on the ground outside the lever's platform without oscillating" % side)
	view.free()
	await _frames(2)


## Paths around the lever leave room for the character beside its full-width solid body.
func _check_lever_navigation() -> void:
	var lever := _levels.get_current_level().get_node("Things/Lever") as DemoLever
	var center := lever.global_position
	var map := lever.get_world_3d().navigation_map
	var solid := lever.get_node("SolidCollision") as CollisionShape3D
	var capsule := (_player.get_node("CollisionShape3D") as CollisionShape3D).shape as CapsuleShape3D
	var clearance := (solid.shape as CylinderShape3D).radius + capsule.radius
	var all_clear := true
	for side in 8:
		var direction := Vector3(sin(side * TAU / 8.0), 0, cos(side * TAU / 8.0))
		var points := NavigationServer3D.map_get_path(map, center + direction * 3.0, center - direction * 3.0, true)
		var distance := INF
		for index in range(1, points.size()):
			var first := points[index - 1]
			var second := points[index]
			first.y = center.y
			second.y = center.y
			distance = minf(distance, center.distance_to(
				Geometry3D.get_closest_point_to_segment(center, first, second)))
		print("lever path %d: points %d, clearance %.5f" % [side, points.size(), distance])
		all_clear = all_clear and points.size() >= 2 and distance >= clearance
	_expect(all_clear, "paths from every side leave room for the character outside the lever's full-width body")


## Each mechanism owns movable, independently resizable solid geometry without requiring a level collider.
func _check_prop_solids() -> void:
	for prefab: PackedScene in [LEVER, BRAZIER]:
		var prop := prefab.instantiate() as StaticProp
		var other := prefab.instantiate() as StaticProp
		var natural := prop.get_natural_size()
		var collision := prop.get_node("SolidCollision" if prop is DemoLever else "BowlCollision") as CollisionShape3D
		var authored_height := collision.shape.get_debug_mesh().get_aabb().size.y
		prop.dimensions.x = -1.0
		_expect("negative" in " ".join(prop._get_configuration_warnings()),
			"%s preserves the inherited solid-prop configuration warnings" % prop.name)
		prop.dimensions = natural * Vector3(2, 0.5, 1.5)
		prop.position = Vector3(-60, 20, -60)
		other.position = Vector3(-65, 20, -60)
		_tree.root.add_child(prop)
		_tree.root.add_child(other)
		await _ticks(3)
		var low_height := 0.4 if prop is DemoLever else 0.15
		var high_height := 0.7 if prop is DemoLever else 0.85
		_expect(_solid_hit(prop.global_position, low_height * 0.5) == prop
				and _solid_hit(prop.global_position, high_height * 0.5) == prop,
			"%s owns solid collision for both its base and upper structure" % prop.name)
		var visual := prop.get_node("Mechanism" if prop is DemoLever else "Model") as Node3D
		_expect(visual.basis.get_scale().is_equal_approx(Vector3(2, 0.5, 1.5))
				and is_equal_approx(collision.shape.get_debug_mesh().get_aabb().size.y,
					authored_height * 0.5),
			"%s applies dimensions set before readiness to both the mesh and the solid shape" % prop.name)
		_expect(other.get_natural_size().is_equal_approx(natural) and other.dimensions == Vector3.ZERO
				and _solid_hit(other.global_position, low_height) == other,
			"%s resizing leaves another prefab instance at its authored size" % prop.name)
		var before := prop.global_position
		prop.position.x += 8.0
		await _ticks(3)
		_expect(_solid_hit(prop.global_position, low_height * 0.5) == prop
				and _solid_hit(before, low_height * 0.5) == null,
			"moving %s by its root moves its real physics obstacle and releases the old place" % prop.name)
		var materials := []
		for mesh: MeshInstance3D in prop.find_children("*", "MeshInstance3D", true, false):
			materials.append(mesh.material_override)
		prop.surface_material = StandardMaterial3D.new()
		prop.surface_material = null
		var restored := []
		for mesh: MeshInstance3D in prop.find_children("*", "MeshInstance3D", true, false):
			restored.append(mesh.material_override)
		_expect(restored == materials, "%s restores all authored materials after clearing an override" % prop.name)
		prop.free()
		other.free()


## The cold bowl has an upward-facing floor above the stand and a closed, visible upper edge.
func _check_brazier_interior() -> void:
	var brazier := BRAZIER.instantiate() as DemoBrazier
	brazier.position = Vector3(-60, 20, -60)
	_tree.root.add_child(brazier)
	var hearth := brazier.get_node("Model/Hearthstones") as MeshInstance3D
	var top := (hearth.transform * hearth.get_aabb()).end.y
	var floor_height := _upper_surface(brazier, Vector3(0, 3, 0))
	var rim_height := _upper_surface(brazier, Vector3(0.75, 3, 0))
	_expect(floor_height > top + 0.01 and floor_height < 1.0,
		"the unlit bowl has a visible inward-facing floor rather than exposing the hearth below it")
	_expect(rim_height > 0.95 and not brazier.flames.visible and not brazier.light.visible,
		"the cold bowl has a visible upper rim while its flames and light remain off")
	brazier.free()


func _upper_surface(prop: Node3D, origin: Vector3) -> float:
	var highest := -INF
	for mesh: MeshInstance3D in prop.find_children("*", "MeshInstance3D", true, false):
		if not mesh.is_visible_in_tree():
			continue
		var local: Transform3D = prop.global_transform.affine_inverse() * mesh.global_transform
		for surface in mesh.mesh.get_surface_count():
			var arrays := mesh.mesh.surface_get_arrays(surface)
			var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
			var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
			for index in range(0, indices.size(), 3):
				var first := indices[index]
				var second := indices[index + 1]
				var third := indices[index + 2]
				var normal := local.basis * (normals[first] + normals[second] + normals[third])
				if normal.y <= 0.0:
					continue
				var hit: Variant = Geometry3D.ray_intersects_triangle(origin, Vector3.DOWN,
					local * vertices[first], local * vertices[second], local * vertices[third])
				if hit is Vector3:
					highest = maxf(highest, hit.y)
	return highest


func _solid_hit(origin: Vector3, height: float) -> Object:
	var query := PhysicsRayQueryParameters3D.create(origin + Vector3(-3, height, 0),
		origin + Vector3(3, height, 0), 1)
	var hit := _player.get_world_3d().direct_space_state.intersect_ray(query)
	return hit.get("collider")


## Resizing the lever preserves its interaction reach and the handle's own animation coordinate system.
func _check_resized_lever() -> void:
	var lever := LEVER.instantiate() as DemoLever
	lever.position = Vector3(-60, 20, -60)
	var natural := lever.get_natural_size()
	_tree.root.add_child(lever)
	var zone_pose := lever.interactable.transform
	var reach := lever.interactable.get_node("ClickShape") as CollisionShape3D
	var area_shape := reach.shape
	lever.dimensions = natural * Vector3(2, 1.5, 0.75)
	lever.pull()
	await _ticks(ceili(0.1 * Engine.physics_ticks_per_second))
	lever.dimensions = natural * Vector3(1.5, 2, 0.5)
	await _ticks(ceili(0.35 * Engine.physics_ticks_per_second))
	var anchor := lever.handle.get_parent() as Node3D
	_expect(absf(lever.handle.rotation.z - deg_to_rad(35)) < 0.01
			and lever.handle.scale.is_equal_approx(Vector3.ONE) and lever.handle.position.is_zero_approx()
			and is_equal_approx(anchor.global_position.y - lever.global_position.y, 1.36),
		"a lever resized during its swing keeps the handle's local scale and its resized pivot height")
	lever.pull()
	await _ticks(ceili(0.35 * Engine.physics_ticks_per_second))
	_expect(absf(lever.handle.rotation.z - deg_to_rad(-35)) < 0.01
			and lever.handle.scale.is_equal_approx(Vector3.ONE),
		"the resized handle returns to its off angle without changing the model's size")
	_expect(lever.interactable.transform.is_equal_approx(zone_pose) and reach.shape == area_shape
			and is_equal_approx(lever.interactable.interaction_range, 2.0),
		"resizing and using the lever preserve its authored interactable transform, click shape, and two-metre range")
	lever.free()


## Manual movement contacts a prop without penetrating it; clicking routes around it to the far side.
## A capsule inset by 1 cm distinguishes penetration from ordinary surface contact.
func _check_prop_routes() -> void:
	var body_shape := _player.get_node("CollisionShape3D") as CollisionShape3D
	var capsule := body_shape.shape.duplicate() as CapsuleShape3D
	capsule.radius -= 0.01
	capsule.height -= 0.02
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = capsule
	query.collision_mask = 1
	query.exclude = [_player.get_rid()]
	for prop: StaticProp in [_levels.get_current_level().get_node("Things/Lever"),
			_levels.get_current_level().get_node("Things/Brazier")]:
		var center := prop.global_position
		await _teleport(center + Vector3(0, 0, 1.8))
		_mover.steer(Vector3.FORWARD)
		var contacted := false
		var penetrated := false
		for tick in Engine.physics_ticks_per_second:
			await _tree.physics_frame
			for collision_index in _player.get_slide_collision_count():
				contacted = contacted or _player.get_slide_collision(collision_index).get_collider() == prop
			query.transform = body_shape.global_transform
			for hit: Dictionary in _player.get_world_3d().direct_space_state.intersect_shape(query):
				penetrated = penetrated or hit.collider == prop
		_expect(contacted and not penetrated,
			"manual movement cannot walk through %s" % prop.name)
		_mover.stop()
		# The lever's northwest diagonal ends in the clearance around the brazier, so the lever is walked around from
		# east to west and along the other diagonal.
		var offsets: Array[Vector3] = [Vector3(1.5, 0, 1.5)]
		if prop is DemoLever:
			offsets = [Vector3.RIGHT * 2.0, Vector3(1.5, 0, -1.5)]
		for offset in offsets:
			await _teleport(center + offset)
			var route := await _run_until_arrived(center - offset, 8.0)
			_expect(route.arrived and route.error < 0.05 and route.stuck < 6,
				"the authored navigation route walks around %s from %s and reaches its far side" % [prop.name, offset])
	await _teleport(Vector3.ZERO)


## An interactable freed in the frame it was added leaves no stale deferred call or offered action.
func _check_freed_zone() -> void:
	var errors: int = _tree.call(&"get_error_count")
	var zone := Interactable.new()
	zone.track_proximity = true
	_levels.get_current_level().add_child(zone)
	zone.free()
	await _frames(2)
	_expect(_tree.call(&"get_error_count") == errors, "an interactable freed before deferred wiring causes no error")


## A nearby use lights the brazier, another puts it out, and a use from afar does nothing.
func _check_lever() -> void:
	print("\n== the lever and brazier without a network")
	var lever := _levels.get_current_level().get_node("Things/Lever") as DemoLever
	var brazier := lever.brazier
	var prompt := _main.get_node("Hud/ActionPrompt") as ActionPrompt
	lever.on = false
	brazier.lit = false
	await _teleport(lever.global_position + Vector3(-1, 0, 0))
	_expect(prompt.get_offer() == lever.interactable and prompt.visible, "the nearby lever offers its action")
	_send_key(KEY_E, true)
	await _ticks(ceili(0.35 * Engine.physics_ticks_per_second))
	_expect(lever.on and brazier.lit and brazier.flames.visible and brazier.light.visible,
			"E with a modifier pulls the lever and lights both the flames and the light")
	_expect(absf(lever.handle.rotation.z - deg_to_rad(35)) < 0.01, "the handle finishes its swing to the on position")
	_send_key(KEY_E)
	await _ticks(2)
	_expect(not lever.on and not brazier.lit, "a second use immediately switches the lever and brazier off")
	var fade_time := brazier.ignition_player.get_animation(DemoBrazier.IGNITE).length
	await _ticks(ceili(fade_time * Engine.physics_ticks_per_second) + 1)
	_expect(not brazier.flames.visible and not brazier.light.visible,
			"the extinguished brazier finishes fading its flames and light")
	await _teleport(lever.global_position + Vector3(-4, 0, 0))
	_send_key(KEY_E)
	await _ticks(2)
	_expect(not prompt.visible and not lever.on and not lever.interactable.interact(_player),
			"outside interaction range there is no offer and neither input nor a direct interact acts")
	var pulls := [0]
	var heard := func(_on: bool) -> void: pulls[0] += 1
	lever.pulled.connect(heard)
	lever.on = true
	_expect(lever.on and not brazier.lit and pulls[0] == 0, "setting a lever state emits no pull and changes no fire")
	lever.on = false
	lever.pulled.disconnect(heard)
	await _teleport(lever.global_position + Vector3(-1, 0, 0))
	_player.remove_from_group(lever.interactable.user_group)
	var allowed := lever.interactable.interact(_player)
	_player.add_to_group(lever.interactable.user_group)
	_expect(not allowed and not lever.on, "a body outside the interactable's user group cannot use it")


## A pad's travel asked for, not made (as a server may refuse it), leaves the dissolved hero waiting; called off, it
## brings the hero back. Overlapping areas share one offer: the closer or higher-priority area wins, and leaving or
## freeing it restores the previous one.
func _check_offer_order() -> void:
	print("\n== a lever beside a portal shares one action")
	var level := _levels.get_current_level()
	var lever := level.get_node("Things/Lever") as DemoLever
	var prompt := _main.get_node("Hud/ActionPrompt") as ActionPrompt
	var changes_level := _levels.portals_change_level
	_levels.portals_change_level = false
	var portal := LevelPortal.new()
	portal.title = "Lonely Isle"
	portal.target_level = ISLAND
	portal.collision_layer = 0
	portal.collision_mask = 2
	portal.position = lever.position + Vector3(0, 0, 1)
	var shape := CollisionShape3D.new()
	var sphere := SphereShape3D.new()
	sphere.radius = 0.6
	shape.shape = sphere
	portal.add_child(shape)
	level.get_node("Things").add_child(portal)
	var travels := [0]
	var heard := func(_portal: LevelPortal) -> void: travels[0] += 1
	_levels.portal_travel_requested.connect(heard)
	await _teleport(lever.global_position + Vector3(-1.5, 0, 0))
	await _teleport(portal.global_position)
	var portal_offered := prompt.get_offer() == portal
	_send_key(KEY_E)
	await _wait_until(func() -> bool: return travels[0] > 0, ceili(2.0 * Engine.physics_ticks_per_second))
	await _ticks(2)
	var waits: bool = _main.call(&"is_hero_leaving") and not _player.visual.visible and not _hero.controls_enabled
	_main.call(&"cancel_hero_leaving")
	await _ticks(2)
	_expect(portal_offered and travels[0] == 1 and not lever.on and waits,
			"one press confirms only the closer portal inside the lever's area: the hero dissolves and waits for it")
	_expect(not _main.call(&"is_hero_leaving") and _player.visual.visible and _hero.controls_enabled,
			"a travel that does not happen brings the hero back with the controls")
	await _teleport(lever.global_position + Vector3(-1.5, 0, 0))
	_send_key(KEY_E)
	await _ticks(2)
	_expect(prompt.get_offer() == lever.interactable and lever.on and travels[0] == 1,
			"leaving the portal restores the lever's offer, and one press only pulls it")
	await _teleport(portal.global_position)
	var added := LEVER.instantiate() as DemoLever
	added.position = portal.position + Vector3(1.0, 0, 0)
	level.get_node("Things").add_child(added)
	added.interactable.priority = 1
	await _ticks(5)
	_send_key(KEY_E)
	await _ticks(2)
	_expect(prompt.get_offer() == added.interactable and added.on and travels[0] == 1,
			"a higher-priority interactable added around the hero becomes the top offer and consumes one press")
	var button := prompt.get_node("%Button") as Button
	var point := button.get_global_rect().get_center()
	_send_button(MOUSE_BUTTON_LEFT, true, point)
	_send_button(MOUSE_BUTTON_LEFT, false, point)
	await _ticks(2)
	_expect(not added.on and travels[0] == 1, "a click confirms only the currently offered lever")
	added.queue_free()
	await _frames(2)
	_expect(prompt.get_offer() == portal, "removing the top use area restores the portal's offer")
	portal.queue_free()
	await _frames(2)
	_levels.portal_travel_requested.disconnect(heard)
	_levels.portals_change_level = changes_level
	lever.on = false
	lever.brazier.lit = false
	await _teleport(Vector3.ZERO)


## The boat runs on its real island route, at the configured speed, with a continuous wrap and repeatable bobbing, and
## the patterns of its materials move with it.
func _check_boat() -> void:
	print("\n== the boat sails around the island")
	_levels.change_level(ISLAND)
	await _finish_change()
	var boat := _levels.get_current_level().get_node("Things/Boat") as DemoBoat
	var length := boat.get_route_length()
	await _tree.physics_frame
	var before := boat.progress
	var ticks := Engine.physics_ticks_per_second
	await _ticks(ticks)
	var distance := fposmod(boat.progress - before, length)
	_expect(absf(distance - boat.speed) < 0.001, "the sailing node advances one second's distance in physics ticks")
	_expect(Vector2(boat.position.x, boat.position.z).length() > 18.8 and absf(boat.position.y + 0.55) < 0.01,
			"the boat stays on the water outside the island's walls")
	boat.sailing.set_physics_process(false)
	boat.progress = length - 0.05
	var last := boat.global_position
	boat.advance(0.1 / boat.speed)
	_expect(absf(boat.progress - 0.05) < 0.001 and last.distance_to(boat.global_position) < 0.11,
			"the progress wraps at the route's length without a jump across the water")
	boat.progress = 3.25
	var pose := boat.visual.transform
	var place := boat.global_transform
	await _ticks(ceili(ticks * 0.5))
	boat.progress = 6.5
	boat.progress = 3.25
	_expect(boat.visual.transform.is_equal_approx(pose) and boat.global_transform.is_equal_approx(place),
			"the same progress gives the same place and bobbing regardless of local time")
	# A pattern offset by the node's world position would slide over the moving boat.
	var sliding := PackedStringArray()
	for mesh: MeshInstance3D in boat.find_children("", "MeshInstance3D", true, false):
		var material := mesh.material_override as ShaderMaterial
		if material != null and material.shader.code.contains("NODE_POSITION_WORLD") \
				and material.get_shader_parameter(&"vary_by_position") != false:
			sliding.append(mesh.name)
	if not sliding.is_empty():
		print("  patterns tied to the world: ", ", ".join(sliding))
	_expect(sliding.is_empty(), "the patterns of the boat's materials move with the boat")
	boat.sailing.set_physics_process(true)
	_levels.change_level(MEADOW)
	await _finish_change()


func _finish_change() -> void:
	var deadline := Time.get_ticks_msec() + 20000
	while _levels.is_changing() and Time.get_ticks_msec() < deadline:
		await _tree.process_frame
