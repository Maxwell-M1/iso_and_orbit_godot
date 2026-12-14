extends "res://tests/check_suite.gd"
## Camera arm: it rests against what is behind the camera and returns smoothly; it comes closer than a fence that
## hides the character only when this is enabled, or when the camera would cut into the fence; a thin pole and bodies
## in the camera_ignore group do not get in the arm's way; up close the character is semi-transparent; the settings
## reach the arm. The checks place the obstacles themselves, on open ground; one more checks walls on the level.

## Where the character stands; the camera looks north, that is, it hangs to the south, over open ground.
const SPOT := Vector3(-8, 0, 0)

var _arm: CameraArm


func setup(tree: SceneTree, main: Node3D) -> void:
	super(tree, main)
	_arm = _hero.camera_arm


func _checks() -> Array[Callable]:
	return [
		_check_length_in_inspector,
		_check_open_ground,
		_check_keep_out,
		_check_wall_at_camera,
		_check_occlusion,
		_check_fence_clearance,
		_check_ignored_groups,
		_check_fade,
		_check_panned_arm,
		_check_level_walls,
		_check_arm_settings,
	]


func _check_length_in_inspector() -> void:
	var parent := Node3D.new()
	var independent := CameraArm.new()
	parent.add_child(independent)
	_expect(_length_read_only(_arm) and not _length_read_only(independent),
			"only the rig controls the length of its arm, a standalone arm stays editable")
	parent.free()


static func _length_read_only(arm: CameraArm) -> bool:
	for property: Dictionary in arm.get_property_list():
		if property.name == "length":
			return (property.usage & PROPERTY_USAGE_READ_ONLY) != 0
	return false


func _check_open_ground() -> void:
	print("\n== camera arm on open ground")
	await _stand()
	print("arm length %.2f, wanted %.2f, camera at %.2f" % [_arm.get_current_length(), _arm.length, _camera.position.z])
	_expect(absf(_arm.get_current_length() - _arm.length) < 0.001
			and absf(_camera.position.z - _arm.get_current_length()) < 0.001,
			"nothing around: the arm keeps the length the rig asks for")


## A cliff behind the camera: its front face is at 0.6 of the arm length, so the camera would be inside it.
func _check_keep_out() -> void:
	print("\n== camera arm keeps out of a cliff behind the camera")
	await _stand()
	var full := _arm.length
	var face := _arm_point(full * 0.6).z
	var cliff := await _add_box(Vector3(SPOT.x, 10.0, face + 4.0), Vector3(30, 20, 8))
	await _frames(2)
	var expected := _length_to_plane(face - _arm.probe_radius)
	var instant := _arm.get_current_length()
	print("cliff face at z %.2f: arm %.2f -> %.2f (expected %.2f), camera z %.2f" % [face, full, instant, expected,
		_camera.global_position.z])
	_expect(absf(instant - expected) < 0.03, "the arm shortens at once: the camera rests against the cliff")
	_expect(_camera.global_position.z <= face - _arm.probe_radius + 0.02, "the camera is not inside the cliff")

	# The character walks up to the cliff: the camera moves even closer to the character but does not go into the cliff.
	await _teleport(SPOT + Vector3(0, 0, 1.5))
	await _frames(5)
	var closer := _arm.get_current_length()
	print("player 1.5 m closer to the cliff: arm %.2f, camera z %.2f" % [closer, _camera.global_position.z])
	_expect(closer < instant - 1.0 and _camera.global_position.z <= face - _arm.probe_radius + 0.02,
			"the player walks to the cliff: the camera slides closer and stays out")
	await _teleport(SPOT)
	_arm.snap()
	await _frames(5)

	_free(cliff)
	await _ticks(1)
	var lengths := PackedFloat32Array()
	for i in 150:
		await _tree.process_frame
		lengths.append(_arm.get_current_length())
	var held := lengths[int(_arm.return_delay / DT) - 3]
	var largest_step := 0.0
	for i in range(1, lengths.size()):
		largest_step = maxf(largest_step, lengths[i] - lengths[i - 1])
	print("cliff gone: arm %.2f until the return delay, then (every 15th frame) %s; largest step %.3f m" % [
		held, _fmt(_every(lengths, 15)), largest_step])
	_expect(absf(held - instant) < 0.01, "the arm waits for the return delay before it lengthens")
	_expect(absf(lengths[-1] - full) < 0.01, "then it returns to the full length")
	_expect(largest_step < 0.1 * (full - instant), "the return is smooth")

	_arm.keep_out_of_geometry = false
	cliff = await _add_box(Vector3(SPOT.x, 10.0, face + 4.0), Vector3(30, 20, 8))
	await _frames(5)
	print("keep out off: arm %.2f" % _arm.get_current_length())
	_expect(absf(_arm.get_current_length() - full) < 0.001, "keep out off: the camera goes into the cliff")
	_arm.keep_out_of_geometry = true
	_free(cliff)
	await _settle_arm()

	# A fence with a cliff right behind it: there is no room between them, so the camera stops in front of the fence.
	var fence_face := _arm_point(full * 0.35).z
	var fence := await _add_box(Vector3(SPOT.x, 4.0, fence_face + 0.15), Vector3(12, 8, 0.3))
	cliff = await _add_box(Vector3(SPOT.x, 10.0, fence_face + 0.3 + 6.0), Vector3(30, 20, 12))
	await _frames(3)
	var before_fence := _length_to_plane(fence_face - _arm.probe_radius)
	print("cliff right behind a fence at z %.2f: arm %.2f (expected %.2f)" % [fence_face, _arm.get_current_length(),
		before_fence])
	_expect(absf(_arm.get_current_length() - before_fence) < 0.03,
			"no room between a fence and a cliff behind it: the camera stops in front of the fence")
	_free(fence)
	_free(cliff)
	await _settle_arm()

	# The "camera" layer (3) is for the camera only: a body on it stops the camera, while the character layer (2)
	# does not.
	cliff = await _add_box(Vector3(SPOT.x, 10.0, face + 4.0), Vector3(30, 20, 8), null, &"", 0b100)
	await _frames(3)
	var camera_layer := _arm.get_current_length()
	_free(cliff)
	await _settle_arm()
	cliff = await _add_box(Vector3(SPOT.x, 10.0, face + 4.0), Vector3(30, 20, 8), null, &"", 0b10)
	var character_layer := await _shortest_length(10)
	_free(cliff)
	print("cliff on the camera layer: arm %.2f; on the characters layer: shortest %.2f" % [camera_layer,
		character_layer])
	_expect(absf(camera_layer - expected) < 0.03, "a body on the camera layer stops the camera")
	_expect(absf(character_layer - full) < 0.001, "a body on the characters layer does not")
	await _frames(3)


## A fence right at the camera's back: behind it the camera would cut into it, so the camera comes in front of it. A
## fence where the camera stands while it waits to go back (the arm has turned): the camera does not wait inside it.
func _check_wall_at_camera() -> void:
	print("\n== camera arm and a fence right at the camera")
	await _stand()
	var full := _arm.length
	var end := _arm_point(full).z
	# The fence face toward the camera is 0.1 m from it, closer than the camera sphere radius.
	var fence := await _add_box(Vector3(SPOT.x, 10.0, end - 0.25), Vector3(12, 20, 0.3))
	await _frames(3)
	var in_front := _length_to_plane(end - 0.4 - _arm.probe_radius)
	print("fence 0.1 m in front of the camera: arm %.2f of %.2f (expected %.2f)" % [_arm.get_current_length(), full,
		in_front])
	_expect(absf(_arm.get_current_length() - in_front) < 0.03,
			"a fence right at the camera: the camera comes in front of it, not into it")
	_free(fence)
	await _settle_arm()

	# The camera rests against a cliff; the cliff goes, and while the camera waits to go back, a fence appears where
	# it stands.
	var cliff := await _add_box(Vector3(SPOT.x, 10.0, _arm_point(full * 0.6).z + 4.0), Vector3(30, 20, 8))
	await _frames(3)
	var resting := _camera.global_position.z
	_free(cliff)
	await _ticks(1)
	fence = await _add_box(Vector3(SPOT.x, 10.0, resting), Vector3(12, 20, 0.6))
	var lengths := PackedFloat32Array()
	for i in 3:
		await _tree.process_frame
		lengths.append(_arm.get_current_length())
	print("cliff replaced by a fence at the camera (z %.2f): arm %s of %.2f" % [resting, _fmt(lengths), full])
	_expect(absf(lengths[-1] - full) < 0.01,
			"a fence where the camera waits: the camera goes behind it at once, without waiting inside it")
	_free(fence)
	await _settle_arm()


## A tall fence halfway between the camera and the character, with enough room for the camera behind the fence; then
## a fence right at the character, a thin pole and a pole right next to the arm.
func _check_occlusion() -> void:
	print("\n== camera arm and a fence that hides the player")
	await _stand()
	var full := _arm.length
	var near_face := _arm_point(full * 0.5).z
	var fence := await _add_box(Vector3(SPOT.x, 5.0, near_face + 0.15), Vector3(12, 10, 0.3))
	await _frames(30)
	print("pull in off: arm %.2f of %.2f" % [_arm.get_current_length(), full])
	_expect(absf(_arm.get_current_length() - full) < 0.001,
			"by default the camera stays behind the fence: there is room for it there")

	_arm.pull_in_on_occlusion = true
	var lengths := PackedFloat32Array()
	for i in 90:
		await _tree.process_frame
		lengths.append(_arm.get_current_length())
	var waiting := lengths[int(_arm.occlusion_delay / DT) - 3]
	var largest_step := 0.0
	for i in range(1, lengths.size()):
		largest_step = maxf(largest_step, lengths[i - 1] - lengths[i])
	var expected := _length_to_plane(near_face - _arm.probe_radius)
	print(("pull in on: arm %.2f before the occlusion delay, %.2f after 1.5 s (expected %.2f), largest step %.2f m; " +
			"camera z %.2f, fence at %.2f") % [waiting, lengths[-1], expected, largest_step, _camera.global_position.z,
			near_face])
	_expect(absf(waiting - full) < 0.001, "a short occlusion does not move the camera")
	_expect(absf(lengths[-1] - expected) < 0.03, "with pull in on the camera comes in front of the fence")
	_expect(largest_step < 0.3 * (full - expected), "it comes there smoothly, not in one jump")
	_free(fence)
	await _settle_arm()
	print("fence gone: arm %.2f" % _arm.get_current_length())
	_expect(absf(_arm.get_current_length() - full) < 0.01, "the fence is gone: the camera goes back")

	# A fence right at the character: the room in front of it is less than min_pull_in_length, so the camera does not
	# jump to the character's back.
	fence = await _add_box(Vector3(SPOT.x, 5.0, _arm_point(1.2).z + 0.15), Vector3(12, 10, 0.3))
	var at_fence := await _shortest_length(60)
	print("fence 1.2 m from the player: shortest arm %.2f of %.2f, pulled in %s" % [at_fence, full,
		_arm.is_pulled_in_by_occlusion()])
	_expect(absf(at_fence - full) < 0.001 and not _arm.is_pulled_in_by_occlusion(),
			"a fence right at the player: the camera does not jump to the player's back")
	_free(fence)
	await _settle_arm()

	var pole := await _add_box(Vector3(SPOT.x, 5.0, near_face + 0.125), Vector3(0.25, 10, 0.25))
	var at_pole := await _shortest_length(40)
	print("thin pole: shortest arm %.2f, pulled in %s" % [at_pole, _arm.is_pulled_in_by_occlusion()])
	_expect(absf(at_pole - full) < 0.001 and not _arm.is_pulled_in_by_occlusion(),
			"a thin pole hides only part of the player: the camera stays")
	_free(pole)
	_arm.pull_in_on_occlusion = false
	await _settle_arm()

	# A column right next to the arm: the ray misses it, but the camera sphere would touch it. It is not behind the
	# camera, so the keep out does not react.
	var column := await _add_box(Vector3(SPOT.x + 0.3, 5.0, near_face), Vector3(0.3, 10, 0.3))
	var grazed := await _shortest_length(30)
	print("column 0.15 m beside the arm: shortest arm %.2f of %.2f" % [grazed, full])
	_expect(absf(grazed - full) < 0.001, "the arm passes close by a column: the camera stays where it is")
	_free(column)
	await _frames(3)


## The same fence at different fractions of the sweep, independent of the zoom left by an earlier check.
func _check_fence_clearance() -> void:
	print("\n== camera sphere clearance at a fence")
	var face := _strip(0.0, 2.0, 2.0)
	var fence := await _add_box(face + Vector3.BACK * 0.15, Vector3(6, 4, 0.3))
	var arm := CameraArm.new()
	arm.add_child(Camera3D.new())
	_main.add_child(arm)
	for pull_in in [false, true]:
		arm.pull_in_on_occlusion = pull_in
		var worst := 0.0
		for distance: float in [13.25, 14.0, 20.0, 65.0, 100.0]:
			arm.length = distance
			for shift: float in [-0.03, -0.025, 0.0, 0.025, 0.03]:
				var to_face := (6.9 if pull_in else arm.length - 0.4) + shift
				arm.global_position = face + Vector3.FORWARD * to_face
				arm.snap()
				var gap := face.z - arm.camera.global_position.z
				worst = maxf(worst, absf(gap - arm.probe_radius))
		print("pull in %s: largest clearance error %.5f m" % [pull_in, worst])
		_expect(worst < 0.01, "the camera stops one radius from the fence across zoom levels (pull in %s)" % pull_in)
	_free(arm)
	_free(fence)
	await _ticks(1)


## Bodies in the camera_ignore group (themselves or under a folder node in that group) do not get in the arm's way.
func _check_ignored_groups() -> void:
	print("\n== camera arm ignores bodies in camera_ignore")
	await _stand()
	var full := _arm.length
	var face := _arm_point(full * 0.6).z
	var cliff := await _add_box(Vector3(SPOT.x, 10.0, face + 4.0), Vector3(30, 20, 8), null, &"camera_ignore")
	var body_in_group := await _shortest_length(40)
	_free(cliff)
	var folder := Node3D.new()
	folder.add_to_group(&"camera_ignore")
	_main.add_child(folder)
	await _add_box(Vector3(SPOT.x, 10.0, face + 4.0), Vector3(30, 20, 8), folder)
	_arm.pull_in_on_occlusion = true
	await _add_box(Vector3(SPOT.x, 4.0, _arm_point(full * 0.35).z + 0.15), Vector3(12, 8, 0.3), folder)
	var under_folder := await _shortest_length(40)
	print(("shortest arm %.2f of %.2f with the cliff in the group; %.2f with a cliff and a fence (pull in on) " +
			"under a folder in the group") % [body_in_group, full, under_folder])
	_expect(absf(body_in_group - full) < 0.001, "a body in camera_ignore does not stop the camera")
	_expect(absf(under_folder - full) < 0.001, "bodies under a node in camera_ignore stop and hide nothing")
	_arm.pull_in_on_occlusion = false
	_free(folder)
	await _settle_arm()


## A cliff very close behind the camera: the arm is shorter than fade_end_length and the character is
## semi-transparent; with the cliff gone, the character is visible again.
func _check_fade() -> void:
	print("\n== camera arm fades the player when the camera is very close")
	await _stand()
	var face := _arm_point(0.9).z
	var cliff := await _add_box(Vector3(SPOT.x, 10.0, face + 10.0), Vector3(30, 20, 20))
	await _frames(3)
	var close_up := _arm.get_current_length()
	var fade_close := _arm.get_fade()
	var faded := _player_transparency()
	# Clearing fade_target while faded restores the previous target's meshes while get_fade() still reports the fade.
	var original_target := _arm.fade_target
	_arm.fade_target = null
	var restored_on_clear := _player_transparency()
	await _frames(2)
	var fade_without_target := _arm.get_fade()
	_arm.fade_target = original_target
	# Switching fade_target while faded makes the new target see-through at once and the old one opaque, and back.
	var other := Node3D.new()
	var other_mesh := MeshInstance3D.new()
	other_mesh.mesh = BoxMesh.new()
	other.add_child(other_mesh)
	_main.add_child(other)
	_arm.fade_target = other
	var switched_new := _transparency(other)
	var switched_old := _player_transparency()
	_arm.fade_target = original_target
	var returned_new := _transparency(other)
	var returned_old := _player_transparency()
	other.free()
	_free(cliff)
	await _settle_arm()
	var fade_back := _arm.get_fade()
	var back := _player_transparency()
	print(("arm %.2f: fade %.2f (without target %.2f), player transparency %.2f..%.2f (cleared %.2f..%.2f); "
			+ "cliff gone: arm %.2f, fade %.2f, transparency %.2f..%.2f") % [close_up, fade_close,
			fade_without_target, faded.x, faded.y, restored_on_clear.x, restored_on_clear.y,
			_arm.get_current_length(), fade_back, back.x, back.y])
	_expect(close_up < _arm.fade_end_length and absf(fade_close - _arm.fade_transparency) < 0.001
			and absf(faded.x - _arm.fade_transparency) < 0.001 and absf(faded.y - _arm.fade_transparency) < 0.001,
			"the camera at the player's back: the player is see-through and get_fade matches")
	_expect(restored_on_clear == Vector2.ZERO and absf(fade_without_target - _arm.fade_transparency) < 0.001,
			"clearing fade_target restores the old meshes to opaque while get_fade still reports proximity fade")
	var faded_value := Vector2.ONE * _arm.fade_transparency
	print("switched while faded: new %s, old %s; switched back: new %s, old %s" % [switched_new, switched_old,
			returned_new, returned_old])
	_expect(switched_new.is_equal_approx(faded_value) and switched_old == Vector2.ZERO
			and returned_new == Vector2.ZERO and returned_old.is_equal_approx(faded_value),
			"switching fade_target while faded fades the new target at once and makes the old one opaque")
	_expect(back == Vector2.ZERO and fade_back == 0.0, "the camera is back: the player is solid again and get_fade is 0")


func _check_panned_arm() -> void:
	print("\n== camera arm and player fade while panning")
	await _teleport(_strip(0))
	var bounds := _rig.pan_limit_to_bounds
	var pitch := _rig.min_pitch
	_rig.pan_limit_to_bounds = false
	_rig.min_pitch = deg_to_rad(-22.0)
	_rig.look_along(Vector3.FORWARD)
	_rig.snap()

	# One wall spans both the player and the focus 12 m to the east. The arm stays short at both positions.
	var face := _arm_point(0.9).z
	var cliff := await _add_box(Vector3(6, 10, face + 10.0), Vector3(24, 20, 20))
	_rig._pan.offset = Vector2(12, 0)
	await _frames(3)
	var short_arm := _arm.get_current_length()
	print("12 m east of the player, arm %.2f m, fade %.2f" % [short_arm, _arm.get_fade()])
	_expect(short_arm < _arm.fade_end_length and _camera.global_position.distance_to(_player.global_position) > 10.0
			and _arm.get_fade() == 0.0 and _player_transparency() == Vector2.ZERO,
			"a short arm far from the player leaves the player opaque")
	_rig.snap()
	_expect(absf(_arm.get_current_length() - short_arm) < 0.01 and _arm.get_fade() == _arm.fade_transparency
			and _player_transparency().is_equal_approx(Vector2.ONE * _arm.fade_transparency),
			"recentering with the same short arm immediately fades the player")

	# The focus is on a step. The camera is close to the player even though the arm is longer than the fade range.
	var step := await _add_box(_strip(0.75, -1.0, 0.1), Vector3(0.5, 0.2, 0.5))
	_rig._pan.offset = Vector2(0.75, -1.0)
	await _settle_camera()
	_arm.snap()
	var chest := _player.global_position + Vector3.UP * _rig.focus_height
	var distance := _camera.global_position.distance_to(chest)
	var expected := inverse_lerp(_arm.fade_start_length, _arm.fade_end_length, distance) * _arm.fade_transparency
	print("arm %.2f m, player %.2f m away, fade %.3f (expected %.3f)" % [
			_arm.get_current_length(), distance, _arm.get_fade(), expected])
	_expect(_arm.get_current_length() > _arm.fade_start_length and expected > 0.0 and expected < _arm.fade_transparency
			and absf(_arm.get_fade() - expected) < 0.001
			and _player_transparency().is_equal_approx(Vector2.ONE * _arm.get_fade()),
			"the fade follows the distance to the player's chest in all three axes")
	_free(step)
	_free(cliff)
	await _ticks(2)
	_rig.snap()

	# The narrow fence hides the raised focus from the camera. The line of sight to the player misses it.
	var platform := await _add_box(_strip(12, 0, 3), Vector3(3, 6, 3))
	_rig._pan.offset = Vector2(12, 0)
	await _settle_camera()
	var fence_face := _arm_point(_arm.length * 0.5).z
	var fence := await _add_box(Vector3(12, 10, fence_face + 0.15), Vector3(2, 20, 0.3))
	await _frames(3)
	var behind := _arm.get_current_length()
	_arm.pull_in_on_occlusion = true
	await _frames(90)
	var gap := fence_face - _camera.global_position.z
	print("raised focus %s, arm %.2f m to %.2f m, fence gap %.3f m" % [
			_arm.global_position, behind, _arm.get_current_length(), gap])
	_expect(absf(behind - _arm.length) < 0.01 and _arm.is_pulled_in_by_occlusion()
			and _arm.get_current_length() < behind and absf(gap - _arm.probe_radius) < 0.02,
			"the camera pulls in to keep the panned focus visible and stops one radius from the fence")
	_expect(_arm.global_position.distance_to(_strip(12, 0, 6.0 + _rig.focus_height)) < 0.01
			and _camera.global_position.y > 6.0 + _arm.probe_radius,
			"the focus and the camera sphere stay above the platform")
	_arm.pull_in_on_occlusion = false
	_free(fence)
	_free(platform)
	await _ticks(2)
	_rig.min_pitch = pitch
	_rig.pan_limit_to_bounds = bounds
	_rig.snap()


## On the level, where the camera used to stand right behind a wall and cut into it: hedges of the maze, the mountain
## slope and rock blades, a tent, a stone at the summit. The arm length and the pitch are fixed through the rig limits.
func _check_level_walls() -> void:
	print("\n== camera arm at walls on the level")
	var distances := [_rig.near_distance, _rig.far_distance]
	var pitches := [_rig.min_pitch, _rig.max_pitch]
	var query := PhysicsShapeQueryParameters3D.new()
	var sphere := SphereShape3D.new()
	sphere.radius = _arm.probe_radius * 0.5
	query.shape = sphere
	query.collision_mask = _arm.collision_mask
	query.exclude = [_player.get_rid()]
	var space := _main.get_world_3d().direct_space_state
	var cut := PackedStringArray()
	# The character position, the yaw of the camera (degrees, 0: the camera is to the south), the arm length and the
	# pitch (degrees).
	for spot: Array in [
		[Vector3(-18, 0, 16), 300.0, 5.0, -8.0],
		[Vector3(-14, 0, 20), 120.0, 5.0, -8.0],
		[Vector3(25, 0, -12), 170.0, 5.0, -22.0],
		[Vector3(12, 0, -29), 120.0, 8.0, -15.0],
		[Vector3(38, 1, -17), 180.0, 11.0, -15.0],
		[Vector3(32, 0, -9), 60.0, 5.0, -8.0],
		[Vector3(34, 7.76, -29), 260.0, 5.0, -22.0],
	]:
		await _teleport(spot[0])
		_rig.near_distance = spot[2]
		_rig.far_distance = spot[2]
		_rig.min_pitch = deg_to_rad(spot[3])
		_rig.max_pitch = deg_to_rad(spot[3])
		var yaw := deg_to_rad(spot[1] as float)
		_rig.look_along(Vector3(-sin(yaw), 0.0, -cos(yaw)))
		_rig.snap()
		for i in 10:
			await _tree.process_frame
			query.transform = Transform3D(Basis.IDENTITY, _camera.global_position)
			var touches := space.intersect_shape(query, 1)
			if not touches.is_empty():
				cut.append("%s at %s: %s" % [spot[0], spot[1], (touches[0].collider as Node).name])
				break
	_rig.near_distance = distances[0]
	_rig.far_distance = distances[1]
	_rig.min_pitch = pitches[0]
	_rig.max_pitch = pitches[1]
	await _stand()
	print("the camera cuts into a body: %s" % ("nowhere" if cut.is_empty() else ", ".join(cut)))
	_expect(cut.is_empty(), "at the maze hedges, the mountain, a tent and the summit stones the camera stays out of them")


func _check_arm_settings() -> void:
	print("\n== camera arm settings")
	var settings: GameSettings = _tree.root.get_node(^"Settings")
	var defaults := [_arm.keep_out_of_geometry, _arm.pull_in_on_occlusion]
	settings.set_value(GameSettings.CAMERA_KEEP_OUT, false)
	settings.set_value(GameSettings.CAMERA_PULL_IN, true)
	var changed := [_arm.keep_out_of_geometry, _arm.pull_in_on_occlusion]
	settings.set_value(GameSettings.CAMERA_KEEP_OUT, true)
	settings.set_value(GameSettings.CAMERA_PULL_IN, false)
	print("keep out, pull in: default %s, after the settings %s" % [defaults, changed])
	_expect(defaults == [true, false], "by default the camera keeps out of what is behind it and does not pull in")
	_expect(changed == [false, true], "both settings reach the arm")


## The character stands at SPOT; the camera looks north and stands still.
func _stand() -> void:
	await _teleport(SPOT)
	_rig.look_along(Vector3.FORWARD)
	_rig.snap()
	await _settle_camera()


## The point on the arm at [param distance] from its start.
func _arm_point(distance: float) -> Vector3:
	return _arm.global_position + _arm.global_basis.z.normalized() * distance


## At what distance from its start the arm crosses the plane z = [param z].
func _length_to_plane(z: float) -> float:
	return (z - _arm.global_position.z) / _arm.global_basis.z.normalized().z


func _add_box(center: Vector3, size: Vector3, parent: Node = null, group := &"", layer := 1) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.collision_layer = layer
	if group != &"":
		body.add_to_group(group)
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	body.add_child(shape)
	# The position is set before the body is added to the tree: otherwise the body appears at the origin for a moment
	# and pushes the character out.
	body.position = center
	(_main if parent == null else parent).add_child(body)
	await _ticks(1)
	return body


func _free(node: Node) -> void:
	node.queue_free()


## The shortest arm length over [param frames] frames.
func _shortest_length(frames: int) -> float:
	var shortest := INF
	for i in frames:
		await _tree.process_frame
		shortest = minf(shortest, _arm.get_current_length())
	return shortest


## Waits until the arm returns after an obstacle (the delay and the smooth return).
func _settle_arm() -> void:
	await _frames(180)


## The lowest and the highest transparency of the player model's meshes.
func _player_transparency() -> Vector2:
	return _transparency(_player.visual)


## The lowest and the highest transparency of the meshes under [param root].
func _transparency(root: Node3D) -> Vector2:
	var result := Vector2(INF, -INF)
	for mesh: Node in root.find_children("*", "GeometryInstance3D", true, false):
		var transparency := (mesh as GeometryInstance3D).transparency
		result = Vector2(minf(result.x, transparency), maxf(result.y, transparency))
	return result
