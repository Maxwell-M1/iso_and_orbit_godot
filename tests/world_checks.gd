extends "res://tests/check_suite.gd"
## World: the mountain with a trail and "Windswept Peak", places (camp, hamlet, ruins) discovered with a message, places
## added during the game, a place of another world announced only by a caption that listens to every world, characters
## standing at the places and not letting anyone through, a line of hero mage
## options with a free walkway along it; paths climb exactly the stairs the character steps onto.


func _checks() -> Array[Callable]:
	return [
		_check_mountain,
		_check_places,
		_check_places_added_later,
		_check_places_in_another_world,
		_check_hamlet_collisions,
		_check_route.bind("around the well at the hamlet", Vector3(-24.5, 0, 20), Vector3(-30.5, 0, 20), 15.0),
		_check_characters_at_places,
		_check_mage_options,
		_check_navigation_climb,
		_check_portal_floor,
		_check_perimeter_joins,
		_check_tower_approach,
	]


func _check_hamlet_collisions() -> void:
	print("\n== hamlet: jumping at the well and orbiting the house")
	var hamlet := _levels.get_current_level().get_node("NavigationRegion3D/Hamlet")
	var well := hamlet.get_node("Well1") as Node3D
	await _teleport(well.global_position + Vector3.BACK * 2.1)
	_player.jump()
	_mover.steer(Vector3.FORWARD)
	var closest := INF
	var peak := 0.0
	for tick in 65:
		await _tree.physics_frame
		closest = minf(closest, _flat_distance(_player.global_position, well.global_position))
		peak = maxf(peak, _player.global_position.y - well.global_position.y)
	_mover.stop()
	_expect(peak > 0.9 and closest < 1.9, "the hero jumps above the rim and reaches the well")
	_expect(closest >= 1.0, "a jump cannot carry the hero through the well canopy")
	await _teleport(Vector3.ZERO)

	var house := hamlet.get_node("House1") as Node3D
	var arm := CameraArm.new()
	arm.camera = Camera3D.new()
	arm.add_child(arm.camera)
	house.add_child(arm)
	# Walk into the doorway and both jambs. Even at contact the camera needs
	# room between the hero and the trim when looking out from the porch.
	for x: float in [-3.15, -1.27, 0.05, 0.8, 1.55, 3.15]:
		await _teleport(house.to_global(Vector3(x, 0, 3.9)))
		_mover.steer(-house.global_basis.z)
		for tick in 35:
			await _tree.physics_frame
		_mover.stop()
		var feet := house.to_local(_player.global_position)
		_expect(feet.z > 3.0 and feet.z < 3.7, "the hero stops clear of the porch at x=%s" % x)
		arm.position = feet + Vector3.UP * 1.2
		arm.length = 2.0
		for yaw in [-45, 0, 45]:
			arm.rotation_degrees = Vector3(-15, yaw + 180, 0)
			arm.snap()
			var eye := house.to_local(arm.camera.global_position)
			_expect(eye.z > 2.8 or absf(eye.x) > 3.25,
				"the camera clears the facade at x=%s, yaw=%s" % [x, yaw])
	await _teleport(Vector3.ZERO)
	for side: Vector3 in [Vector3.FORWARD, Vector3.BACK, Vector3.LEFT, Vector3.RIGHT]:
		arm.position = side * 5.5 + Vector3.UP * 1.2
		var goal := Vector3.UP * 3.5
		arm.look_at(house.to_global(arm.position * 2.0 - goal))
		arm.length = arm.position.distance_to(goal)
		arm.snap()
		var offset := house.to_local(arm.camera.global_position).dot(side)
		_expect(offset > 2.0, "the camera stays outside the roof from %s" % side)
		var above := Vector3.UP * 5.8
		arm.look_at(house.to_global(arm.position * 2.0 - above))
		arm.length = arm.position.distance_to(above)
		arm.snap()
		_expect(arm.camera.global_position.distance_to(house.to_global(above)) < 0.01,
			"the camera can still look over the ridge from %s" % side)
	arm.free()


## A click on the slope can project sideways onto the nearest reachable part of the trail.
func _check_tower_approach() -> void:
	print("\n== the tower: a click on the steep shoulder leads to nearby walkable ground")
	await _teleport(Vector3(-10.65, 0, -16.05))
	var space := _player.get_world_3d().direct_space_state
	var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(
			Vector3(-12, 3, -21.5), Vector3(-12, -1, -21.5), 1))
	_expect(not hit.is_empty(), "the hillside is under the click")
	if hit.is_empty():
		return
	_mover.move_to(hit.position)
	await _tree.physics_frame
	var path := _mover.get_remaining_path()
	_expect(not path.is_empty() and _flat_distance(path[-1], hit.position) < 1.0,
			"the tower path ends within a metre of the hillside click")
	if not path.is_empty():
		var run := await _run_until_arrived(path[-1], 6.0, false)
		print("tower approach: ", run.time, " s, stopped ticks ", run.stuck, ", error ", run.error)
		_expect(run.arrived and run.error < 0.05 and run.stuck < 6, "arrival at the reachable end of the climb")
	await _teleport(Vector3.ZERO)


## Walk across the shared pad from the ground so that the rim, the centre and the step down are all exercised.
func _check_portal_floor() -> void:
	var pad := _levels.get_current_level().get_node("Travel/IslandPad") as LevelPortal
	var marble := pad.get_node("Model/Base/Marble") as MeshInstance3D
	var surface := (marble.global_transform * marble.get_aabb()).end.y
	for direction: Vector3 in [Vector3.FORWARD, Vector3.BACK]:
		await _teleport(pad.global_position - direction * 2.1)
		_mover.steer(direction)
		var on_pad := false
		var crossed := false
		var worst_gap := 0.0
		for tick in 150:
			await _tree.physics_frame
			var along := (_player.global_position - pad.global_position).dot(direction)
			if absf(along) < 1.2:
				worst_gap = maxf(worst_gap, absf(_player.global_position.y - surface))
				if absf(along) < 0.3 and pad.has_body(_player):
					on_pad = true
			if along > 1.95 and _player.is_on_floor():
				crossed = absf(_player.global_position.y - pad.global_position.y) < 0.01
				break
		_mover.stop()
		_expect(on_pad and worst_gap < 0.01, "the portal supports the traveller at the marble surface (gap %.3f m)" % worst_gap)
		_expect(crossed, "the traveller walks on and off the portal without jumping")
	await _teleport(Vector3.ZERO)


## The mountain in the northeast: center (27, 0, −28), the summit at 10 m, a spiral trail from (23, 0, −19.4). On the
## summit is the place "Windswept Peak" ([PointOfInterest]).
func _check_mountain() -> void:
	print("\n== the mountain: up the path to the summit, the summit is discovered once, no way up the slopes")
	var center := Vector3(27, 0, -28)
	var summit_spot := center + Vector3(cos(deg_to_rad(85.0)), 0, sin(deg_to_rad(85.0))) * 2.0 + Vector3.UP * 10.0
	var summit: PointOfInterest = _levels.get_current_level().get_node("NavigationRegion3D/Mountain/Shrine/Summit")
	var toast: Label = _main.get_node("Hud/DiscoveryToast")
	var discoveries := [0]
	var on_discovered := func(_title: String) -> void: discoveries[0] += 1
	summit.discovered.connect(on_discovered)

	await _teleport(Vector3(21, 0, -15))
	var climb := await _run_until_arrived(summit_spot, 30.0)
	await _frames(30)
	var toast_text := toast.text
	var toast_shown := toast.modulate.a > 0.9
	var first_count: int = discoveries[0]
	await _teleport(Vector3(21, 0, -15))
	await _teleport(summit_spot)
	await _ticks(10)
	print(("route up: arrived %s in %.1f s, walked %.1f m, end %s, stuck ticks %d; discovered %d, " +
			"again after leaving %d; toast \"%s\" shown %s") % [
		climb.arrived, climb.time, climb.walked, _player.global_position.snapped(Vector3.ONE * 0.01), climb.stuck,
		first_count, discoveries[0], toast_text, toast_shown])
	_expect(climb.arrived and climb.error < 0.05 and absf(_player.global_position.y - 10.0) < 0.1 and climb.stuck < 6,
			"a click on the summit leads up the spiral path, no stuck")
	_expect(climb.walked > 35.0, "the way up is the path around the mountain, not straight up the slope")
	_expect(first_count == 1 and discoveries[0] == 1 and toast_text == "Discovered: Windswept Peak" and toast_shown,
			"reaching the summit discovers it once and shows the message")
	summit.discovered.disconnect(on_discovered)

	# A steep slope without the trail: running straight at the mountain's center (between the start and the end of the
	# trail, angle 100°).
	var foot := center + Vector3(cos(deg_to_rad(100.0)), 0, sin(deg_to_rad(100.0))) * 14.0
	await _teleport(foot)
	_mover.steer(center - foot)
	var highest := 0.0
	for i in 180:
		await _tree.physics_frame
		highest = maxf(highest, _player.global_position.y)
	_mover.stop()
	# Off the trail sideways, outward (the middle of the climb, angle 280°): the ledge guard keeps the character on the
	# trail.
	var path_angle := deg_to_rad(115.0 + 165.0)
	var path_radius := lerpf(9.5, 7.0, 0.5)
	var on_path := center + Vector3(cos(path_angle), 0, sin(path_angle)) * path_radius
	var hit := _player.get_world_3d().direct_space_state.intersect_ray(
			PhysicsRayQueryParameters3D.create(on_path + Vector3.UP * 30.0, on_path + Vector3.DOWN * 5.0, 1))
	await _teleport(hit.position)
	var path_height: float = hit.position.y
	_mover.steer(Vector3(cos(path_angle), 0, sin(path_angle)))
	var lowest := path_height
	for i in 120:
		await _tree.physics_frame
		lowest = minf(lowest, _player.global_position.y)
	_mover.stop()
	# The guard turns an outward step along the edge, as at a wall: the character slides along the trail but does not
	# fall off it.
	var off_center := Vector2(_player.global_position.x - center.x, _player.global_position.z - center.z).length()
	print(("straight at the slope: highest %.2f m; off the path outwards at %.2f m: lowest %.2f m, " +
			"%.2f m from the axis (path edge %.2f)") % [
		highest, path_height, lowest, off_center, path_radius + 1.5])
	_expect(highest < 0.6, "the steep slope cannot be climbed")
	_expect(path_height > 4.0 and lowest > path_height - 1.0 and off_center < path_radius + 1.5,
			"the ledge guard keeps the character on the path")
	await _check_mountain_edge(center)
	await _check_summit_bend(center, summit_spot)
	await _check_trailhead(center)
	await _teleport(Vector3.ZERO)


## The low outer bank is walkable. Even a route from the west must join the spiral at its foot.
func _check_trailhead(center: Vector3) -> void:
	var trail := center + Vector3(-8.44, 2.9, -3.07)
	for foot: Vector3 in [Vector3(21, 0, -15), Vector3(11, 0, -22)]:
		for uphill: bool in [true, false]:
			await _teleport(foot if uphill else trail)
			_arrived = false
			_mover.move_to(trail if uphill else foot)
			var crossed := false
			var on_trail := true
			for tick in 480:
				await _tree.physics_frame
				var local := _player.global_position - center
				var radius := Vector2(local.x, local.z).length()
				if radius >= 10.5 and radius <= 11.0:
					crossed = true
					if local.x < -5.6 or local.z < 8.8 or local.y > 0.12:
						on_trail = false
				if _arrived:
					break
			_expect(_arrived and crossed and on_trail,
					"the %s route at %s uses the foot of the trail" % ["uphill" if uphill else "downhill", foot])
			_mover.stop()


## The rock bank inside the last bend is shallow enough to walk on. Click routes must cross
## from the trail onto the plateau at the level entrance, in either direction.
func _check_summit_bend(center: Vector3, summit: Vector3) -> void:
	var trail := center + Vector3(7.5, 8.4, 1.32)
	for uphill: bool in [true, false]:
		await _teleport(trail if uphill else summit)
		_arrived = false
		_mover.move_to(summit if uphill else trail)
		var crossed := false
		var on_entrance := true
		for tick in 480:
			await _tree.physics_frame
			var local := _player.global_position - center
			var radius := Vector2(local.x, local.z).length()
			if radius >= 4.8 and radius <= 5.4:
				crossed = true
				if local.x > 2.4 or local.y < 9.94:
					on_entrance = false
			if _arrived:
				break
		_expect(_arrived and crossed and on_entrance,
				"clicking %s follows the last bend clear of the rock bank" % ("uphill" if uphill else "downhill"))
		_mover.stop()


## The guard reads the floor normal. A gap or a flat lip on the outer slope can interrupt a slide even when
## the painted trail looks smooth. Probe both sides of the break in slope, skipping the level entrance.
func _check_mountain_edge(center: Vector3) -> void:
	var space := _player.get_world_3d().direct_space_state
	var bad_sections := PackedInt32Array()
	var unguarded := PackedInt32Array()
	var floor_limit := cos(_player.floor_max_angle)
	for degrees in range(32, 340):
		var angle := deg_to_rad(115.0 + degrees)
		var outward := Vector3(cos(angle), 0, sin(angle))
		var radius := lerpf(9.5, 7.0, degrees / 340.0)
		for offset: float in [-0.03, 0.03]:
			var at := center + outward * (radius + 1.5 + offset)
			var ray := PhysicsRayQueryParameters3D.create(at + Vector3.UP * 13.0, at + Vector3.DOWN, 1)
			var hit := space.intersect_ray(ray)
			if hit.is_empty() or (hit.normal.y >= floor_limit) != (offset < 0.0):
				bad_sections.append(degrees)
				break
		if degrees % 40 != 0:
			continue
		var start := center + outward * radius
		var floor_hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(
				start + Vector3.UP * 13.0, start + Vector3.DOWN, 1))
		if floor_hit.is_empty():
			unguarded.append(degrees)
			continue
		await _teleport(floor_hit.position)
		_mover.steer(outward)
		await _ticks(40)
		var end := _player.global_position - center
		if not _player.ledge_guard.is_constraining() or Vector2(end.x, end.z).length() > radius + 1.5:
			unguarded.append(degrees)
		_mover.stop()
	_expect(bad_sections.is_empty(), "the outer edge follows the spiral within 3 cm: %s" % [bad_sections])
	_expect(unguarded.is_empty(), "the guard stops outward runs around the spiral: %s" % [unguarded])


## The camp, the hamlet and the ruins are discovered when you get there, and they show their names.
func _check_places() -> void:
	print("\n== places of interest: discovered on arrival, the message shows the name")
	var toast: Label = _main.get_node("Hud/DiscoveryToast")
	var report := PackedStringArray()
	var ok := true
	for place: PointOfInterest in _tree.get_nodes_in_group(PointOfInterest.GROUP):
		if place.title == "Windswept Peak":
			continue
		var before := place.is_discovered()
		await _teleport(place.global_position)
		# The message appears over fade_time (0.6 s).
		await _frames(45)
		var message := toast.text
		report.append("%s: before %s, now %s, message \"%s\"" % [place.name, before, place.is_discovered(), message])
		ok = ok and not before and place.is_discovered() and message == "Discovered: " + place.title \
				and toast.modulate.a > 0.9
	print(", ".join(report))
	_expect(report.size() == 3 and ok,
			"the camp, the hamlet and the ruins are discovered on arrival and named in the message")
	await _teleport(Vector3.ZERO)


## A place added during the game, as with a level loaded later, is announced too; one marked as found beforehand
## (mark_discovered) stays silent. Without watch_added_places the caption is only for the places there at startup.
func _check_places_added_later() -> void:
	print("\n== places added during the game: announced; one marked as found stays silent; not watched when asked")
	var toast: DiscoveryToast = _main.get_node("Hud/DiscoveryToast")
	await _wait_until(func() -> bool: return toast.modulate.a == 0.0, 600)
	var level := _levels.get_current_level()
	var announced := _add_place(level, "Lookout", Vector3(-8, 0, 0))
	var known := _add_place(level, "Old Well", Vector3(-8, 0, 6))
	known.mark_discovered()
	var signals := [0]
	var on_discovered := func(_title: String) -> void: signals[0] += 1
	known.discovered.connect(on_discovered)
	await _teleport(known.global_position)
	await _frames(45)
	var silent: bool = signals[0] == 0 and toast.modulate.a == 0.0
	await _teleport(announced.global_position)
	await _frames(45)
	var message := toast.text
	var shown := announced.is_discovered() and toast.modulate.a > 0.9
	print("marked as found: signals %d, message shown %s; added later: discovered %s, message \"%s\"" % [
		signals[0], not silent, announced.is_discovered(), message])
	_expect(silent, "a place marked as found does not announce itself")
	_expect(shown and message == "Discovered: Lookout", "a place added during the game is announced")
	await _wait_until(func() -> bool: return toast.modulate.a == 0.0, 600)
	toast.watch_added_places = false
	var unwatched := _add_place(level, "Quiet Hill", Vector3(-8, 0, -6))
	await _teleport(unwatched.global_position)
	await _frames(45)
	var unwatched_shown := toast.modulate.a > 0.0
	toast.watch_added_places = true
	print("not watched: discovered %s, message shown %s" % [unwatched.is_discovered(), unwatched_shown])
	_expect(unwatched.is_discovered() and not unwatched_shown,
			"without watch_added_places a place added later is found, but not announced")
	await _teleport(Vector3.ZERO)
	announced.queue_free()
	known.queue_free()
	unwatched.queue_free()
	await _wait_until(func() -> bool: return toast.modulate.a == 0.0, 600)


## A place in another 3D world of the same tree, as a server's level beside a player's game in one process, is not
## announced by the caption over this world; a caption with own_world_only off announces it, as before.
func _check_places_in_another_world() -> void:
	print("\n== a place in another world: this world's caption stays silent; with own_world_only off it announces")
	var toast: DiscoveryToast = _main.get_node("Hud/DiscoveryToast")
	await _wait_until(func() -> bool: return toast.modulate.a == 0.0, 600)
	var every_world := DiscoveryToast.new()
	every_world.own_world_only = false
	_main.get_node("Hud").add_child(every_world)
	var view := SubViewport.new()
	view.own_world_3d = true
	view.size = Vector2i(8, 8)
	_main.add_child(view)
	var root := Node3D.new()
	view.add_child(root)
	var place := _add_place(root, "Far Shore", Vector3.ZERO)
	# Not a static body: with Jolt, areas do not see those by default.
	var visitor := CharacterBody3D.new()
	visitor.collision_layer = 2
	visitor.add_to_group(&"player")
	var shape := CollisionShape3D.new()
	shape.shape = SphereShape3D.new()
	visitor.add_child(shape)
	root.add_child(visitor)
	await _wait_until(func() -> bool: return place.is_discovered(), 30)
	await _frames(45)
	print("discovered %s; this world's caption \"%s\" %.2f; every world's \"%s\" %.2f" % [place.is_discovered(),
			toast.text, toast.modulate.a, every_world.text, every_world.modulate.a])
	_expect(place.is_discovered() and toast.modulate.a == 0.0,
			"the caption over this world does not announce a place of another world")
	_expect(every_world.text == "Discovered: Far Shore" and every_world.modulate.a > 0.9,
			"a caption with own_world_only off announces it")
	every_world.queue_free()
	view.queue_free()
	await _frames(2)


## A place of interest with a sphere of radius 1.5 m at [param at], added under [param level].
func _add_place(level: Node3D, title: String, at: Vector3) -> PointOfInterest:
	var place := PointOfInterest.new()
	place.title = title
	place.collision_layer = 0
	place.collision_mask = 2
	var shape := CollisionShape3D.new()
	var sphere := SphereShape3D.new()
	sphere.radius = 1.5
	shape.shape = sphere
	place.add_child(shape)
	place.position = level.to_local(at)
	level.add_child(place)
	return place


## Characters stand at the points of interest: every place has someone, all of them on the ground (the wizard on the
## summit), each with a title and something in the hands; nobody can walk through a character.
func _check_characters_at_places() -> void:
	print("\n== characters at the places of interest: every place has someone, all stand on the ground")
	var characters: Node3D = _levels.get_current_level().get_node("NavigationRegion3D/Characters")
	var places := _tree.get_nodes_in_group(PointOfInterest.GROUP)
	var space := _player.get_world_3d().direct_space_state
	var visited := {}
	var report := PackedStringArray()
	var complete := characters.get_child_count() == 5
	for actor: Node3D in characters.get_children():
		var character := actor.character as PhysicsBody3D if actor is PatrolActor else actor as PhysicsBody3D
		var gear := 0
		for hand: Node in character.find_children("*Hand", "Node3D", true, false):
			gear += hand.get_child_count()
		var title: Label3D = character.get_node("Title")
		var place := _place_of(actor.global_position, places)
		var query := PhysicsRayQueryParameters3D.create(character.global_position + Vector3.UP * 3.0,
				character.global_position + Vector3.DOWN * 3.0, 1, [character.get_rid()])
		var ground: Dictionary = space.intersect_ray(query)
		var above_ground := character.global_position.y - (ground.position.y as float) if not ground.is_empty() else INF
		report.append("%s \"%s\" gear %d at \"%s\", %.2f m above ground" % [character.name, title.text, gear,
				place.title if place != null else "-", above_ground])
		complete = complete and gear >= 1 and not title.text.is_empty() and place != null and absf(above_ground) < 0.05
		if place != null:
			visited[place] = true
	print(", ".join(report))
	_expect(complete, "five characters with titles and gear, on the ground, with a home at a place of interest")
	_expect(places.size() == 4 and visited.size() == places.size(), "every place of interest has a character")
	var ranger: Node3D = characters.get_node("Ranger")
	await _teleport(ranger.global_position + Vector3(3, 0, 0))
	_mover.steer(Vector3.LEFT)
	await _ticks(90)
	_mover.stop()
	var gap := _flat_distance(_player.global_position, ranger.global_position)
	var body_radius := (_player.get_node("CollisionShape3D").shape as CapsuleShape3D).radius
	var ranger_radius := (ranger.get_node("CollisionShape3D").shape as CapsuleShape3D).radius
	print("ran straight at the ranger: stopped %.2f m from the centre" % gap)
	_expect(gap >= body_radius + ranger_radius - 0.03, "the character cannot walk through a standing character")


## The place whose area contains [param position], or null.
func _place_of(position: Vector3, places: Array[Node]) -> PointOfInterest:
	for place: PointOfInterest in places:
		var shape: CollisionShape3D = place.get_node("CollisionShape3D")
		if position.distance_to(shape.global_position) < (shape.shape as SphereShape3D).radius:
			return place
	return null


## The line of hero mage options: ten numbered models, each with a staff in the right hand and everything needed to
## become the player's look; one can walk along the line without bumping into anything.
func _check_mage_options() -> void:
	print("\n== mage options for the hero: ten numbered models, each fits the player, the walkway along them is free")
	var gallery: Node3D = _levels.get_current_level().get_node("NavigationRegion3D/MageOptions")
	var report := PackedStringArray()
	var complete := gallery.get_child_count() == 10
	var batched := true
	for i in gallery.get_child_count():
		var option: Node3D = gallery.get_child(i)
		var title: Label3D = option.get_node("Title")
		var model: Node3D = option.get_node("Model")
		var hand := model.get_node_or_null("RightHand") as Node3D
		var meshes := model.find_children("*", "GeometryInstance3D", true, false).size()
		var fits := (hand != null and hand.get_child_count() == 1 and model.has_node("Body")
				and model.has_node("EyeRight") and model.has_node("EyeLeft"))
		report.append("%s (%d meshes)" % [title.text, meshes])
		batched = _gallery_model_matches(model) and batched
		complete = complete and title.text.begins_with("%d · " % (i + 1)) and fits and meshes > 8
	print(", ".join(report))
	_expect(complete, "ten options numbered 1-10, each with Body, eyes and a staff in RightHand")
	_expect(batched, "each static mage keeps all opaque triangles in one surface per material and one shadow")
	var start := Vector3(0.5, 0, 12.6)
	await _teleport(start)
	_mover.steer(Vector3.RIGHT)
	var ticks := 0
	while _player.global_position.x < 21.0 and ticks < 300:
		await _tree.physics_frame
		ticks += 1
	_mover.stop()
	var drift := absf(_player.global_position.z - start.z)
	print("walked along the line to x %.2f in %.2f s, sideways drift %.3f m" % [
		_player.global_position.x, ticks * DT, drift])
	_expect(_player.global_position.x >= 21.0 and ticks * DT < 4.5 and drift < 0.05,
			"the walkway in front of the line is free: straight past all ten at full speed")
	await _teleport(Vector3.ZERO)


## The opaque display keeps every triangle with its original material. Transparent staff glass stays separate.
func _gallery_model_matches(model: Node3D) -> bool:
	var original := {}
	var display := {}
	var shadow_indices := 0
	var shadow_surfaces := 0
	for part: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		for i in part.mesh.get_surface_count():
			var material := part.get_active_material(i) as ShaderMaterial
			var indices: PackedInt32Array = part.mesh.surface_get_arrays(i)[Mesh.ARRAY_INDEX]
			if part.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY:
				if part.is_visible_in_tree():
					shadow_indices += indices.size()
					shadow_surfaces += 1
				continue
			if not material or material.shader != preload("res://shared/characters/materials/character_lighting.tres"):
				if not part.is_visible_in_tree():
					return false
				continue
			if part.mesh is PrimitiveMesh:
				original[material] = original.get(material, 0) + indices.size()
			if part.is_visible_in_tree():
				if display.has(material) or part.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:
					return false
				display[material] = indices.size()
	var total := 0
	for count: int in original.values():
		total += count
	return original == display and total > 0 and shadow_surfaces == 1 and shadow_indices == total


## The navigation mesh lets paths climb the stairs the character steps onto, and no higher: its agent_max_climb is
## the character's max_step_height.
func _check_navigation_climb() -> void:
	print("\n== the navigation mesh climbs the character's stairs")
	var region: NavigationRegion3D = _levels.get_current_level().get_node("NavigationRegion3D")
	var climb := region.navigation_mesh.agent_max_climb
	print("agent_max_climb %.2f m, max_step_height %.2f m" % [climb, _player.max_step_height])
	_expect(is_equal_approx(climb, _player.max_step_height),
			"the navigation mesh's agent_max_climb equals the character's max_step_height")


## Every exit of the modular perimeter meets the next inlet, including the last corner.
## A transverse ray exactly on each join also catches submillimetre gaps between adjacent physics shapes.
func _check_perimeter_joins() -> void:
	var level := _levels.get_current_level()
	var fence: Node3D = level.get_node("NavigationRegion3D/Fence")
	var starts: Array[Transform3D] = []
	var ends: Array[Marker3D] = []
	var excluded: Array[RID] = []
	var broken := PackedStringArray()
	for body: PhysicsBody3D in level.find_children("*", "PhysicsBody3D", true, false):
		if not fence.is_ancestor_of(body):
			excluded.append(body.get_rid())
			continue
		var start := body.get_node_or_null("Start") as Marker3D
		var end := body.get_node_or_null("End") as Marker3D
		if start and end:
			starts.append(start.global_transform)
			ends.append(end)
		else:
			broken.append(str(fence.get_path_to(body)))
	var space := fence.get_world_3d().direct_space_state
	for end in ends:
		var at := end.global_position + Vector3.UP * 0.55
		var across := end.global_basis.z * 0.45
		var query := PhysicsRayQueryParameters3D.create(at + across, at - across, 1, excluded)
		var hit := space.intersect_ray(query)
		var aligned := starts.any(func(start: Transform3D) -> bool:
			return start.origin.distance_to(end.global_position) < 0.0002 and start.basis.x.dot(end.global_basis.x) > 0.9999)
		if not aligned or hit.is_empty() or not fence.is_ancestor_of(hit.collider):
			broken.append(str(fence.get_path_to(end)))
	_expect(not ends.is_empty() and broken.is_empty(), "the perimeter joins form a closed, solid loop: %s" % [broken])
