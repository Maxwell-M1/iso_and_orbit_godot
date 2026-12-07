extends "res://tests/check_suite.gd"
## The character and its drive ([CharacterDrive]): a drive of one's own leads the character, the character tells it
## when it sprints and takes its running speeds for the blends; the ready drive over a mover warns about a missing or
## misplaced mover; a scene saved before 2.0 that still sets the character's mover is told once what to change.

const PLAYER := "res://gdscript/player/player.tscn"
## A flat stretch of the meadow away from the routes of the other checks.
const PLACE := Vector3(-24, 0, 34)
## A scene as Iso & Orbit 1.3 saved it: the character's mover set, no drive.
const OLD_SCENE := """[gd_scene format=3]

[ext_resource type="Script" path="res://addons/iso_orbit/ground_character/ground_character.gd" id="1_character"]
[ext_resource type="Script" path="res://addons/iso_orbit/click_to_move/navigation_mover.gd" id="2_mover"]

[node name="OldHero" type="CharacterBody3D" node_paths=PackedStringArray("mover")]
script = ExtResource("1_character")
mover = NodePath("NavigationMover")

[node name="NavigationMover" type="Node" parent="."]
script = ExtResource("2_mover")
"""


## A drive of the check's own: it runs straight along [member direction] at [member speed], twice as fast while the
## character sprints, and keeps what it was told.
class StraightDrive extends CharacterDrive:
	var direction := Vector3.RIGHT
	var speed := 2.0
	var moving := true
	var sprinting := false
	var resets := 0

	func compute_velocity(_delta: float) -> Vector3:
		return direction * speed * (2.0 if sprinting else 1.0) if moving else Vector3.ZERO

	func get_facing() -> Vector3:
		return direction

	func is_moving() -> bool:
		return moving

	func set_sprinting(sprint: bool) -> void:
		sprinting = sprint

	func get_run_speed() -> float:
		return speed

	func get_sprint_speed() -> float:
		return speed * 2.0

	func stop() -> void:
		moving = false

	func reset(facing: Vector3) -> void:
		moving = false
		resets += 1
		if not facing.is_zero_approx():
			direction = facing.normalized()

	func get_commands() -> Dictionary:
		return {}

	func apply_command(_command: StringName, _first: Vector3, _second: Vector3) -> void:
		pass

	func create_state() -> CharacterDriveState:
		return StraightDriveState.new()

	func capture_state(into: CharacterDriveState) -> void:
		(into as StraightDriveState).moving = moving
		(into as StraightDriveState).direction = direction

	func restore_state(from: CharacterDriveState) -> void:
		moving = (from as StraightDriveState).moving
		direction = (from as StraightDriveState).direction

	func notify_replayed(_before: CharacterDriveState) -> void:
		pass

	func set_replaying(replaying: bool) -> void:
		set_block_signals(replaying)


## The state of [StraightDrive]: whether it leads the character, and where.
class StraightDriveState extends CharacterDriveState:
	var moving := true
	var direction := Vector3.RIGHT

	func copy_from(other: CharacterDriveState) -> void:
		_copy_from_drive(other)

	func write(buffer: StreamPeerBuffer, part: CharacterState.Part) -> void:
		if part != CharacterState.Part.VISIBLE:
			buffer.put_u8(1 if moving else 0)
			buffer.put_float(direction.x)
			buffer.put_float(direction.z)

	func read(buffer: StreamPeerBuffer, part: CharacterState.Part) -> bool:
		if part == CharacterState.Part.VISIBLE:
			return true
		if buffer.get_available_bytes() < 9:
			return false
		var new_moving := buffer.get_u8() != 0
		var new_direction := Vector3(buffer.get_float(), 0.0, buffer.get_float())
		if not new_direction.is_finite():
			return false
		moving = new_moving
		direction = new_direction
		return true

	func differs_from(other: CharacterDriveState) -> StringName:
		return _differs_from_drive(other)

	func to_dictionary() -> Dictionary:
		return {moving = moving, direction = direction}

	func _copy_from_drive(other: StraightDriveState) -> void:
		moving = other.moving
		direction = other.direction

	func _differs_from_drive(other: StraightDriveState) -> StringName:
		return &"" if moving == other.moving else &"moving"


func _checks() -> Array[Callable]:
	return [_check_state_script_lifetimes, _check_own_drive, _check_mover_drive_warnings, _check_old_scene]


## Independently compiled drive states release their script resources once no consumer holds them.
func _check_state_script_lifetimes() -> void:
	var mover := _watch_state_script(
			"res://addons/iso_orbit/adapter_click_to_move_to_ground_character/navigation_mover_drive_state.gd")
	var straight := _watch_state_script(get_script().resource_path, &"StraightDriveState")
	_expect(mover != null and mover.get_ref() == null, "the mover drive state script has no owning reference cycle")
	_expect(straight != null and straight.get_ref() == null,
			"a custom drive state script has no owning reference cycle")


func _watch_state_script(path: String, inner := &"") -> WeakRef:
	var original: GDScript = load(path)
	var compiled := GDScript.new()
	# Keep type resolution at the original path without replacing the cached script resource.
	compiled.set_path_cache(path)
	compiled.source_code = original.source_code
	if compiled.reload() != OK:
		return null
	return weakref(compiled if inner.is_empty() else compiled.get(inner))


## A character led by a drive of its own runs where the drive says and faces there, sprints through it and blends by
## its speeds; a teleport resets the drive.
func _check_own_drive() -> void:
	print("\n== a character led by a drive of its own")
	var npc := (load(PLAYER) as PackedScene).instantiate() as GroundCharacter
	var drive := StraightDrive.new()
	npc.add_child(drive)
	npc.drive = drive
	npc.position = PLACE
	_levels.get_current_level().add_child(npc)
	await _ticks(60)
	var run_speed := npc.get_move_speed()
	var run_blend := npc.get_locomotion_blend()
	var facing := -npc.visual.global_basis.z
	npc.sprint_requested = true
	await _ticks(30)
	var sprint_speed := npc.get_move_speed()
	var sprinted := npc.is_sprinting() and drive.sprinting
	var sprint_blend := npc.get_locomotion_blend()
	drive.stop()
	await _ticks(5)
	var sprint_ended := not npc.is_sprinting() and not drive.sprinting
	npc.teleport(PLACE, Vector3.BACK)
	var reset := drive.resets == 1 and drive.direction.is_equal_approx(Vector3.BACK)
	npc.queue_free()
	await _ticks(2)
	print("run %.3f m/s, blend %.3f, facing %s; sprint %.3f m/s, blend %.3f, told %s; ended %s; reset %s" % [
			run_speed, run_blend, facing, sprint_speed, sprint_blend, sprinted, sprint_ended, reset])
	_expect(absf(run_speed - 2.0) < 0.001 and absf(run_blend - 1.0) < 0.001,
			"the character runs at the drive's velocity, and the blend calls that speed 1")
	_expect(_flat_angle(facing, Vector3.RIGHT) < deg_to_rad(1.0), "the model faces where the drive says")
	_expect(sprinted and absf(sprint_speed - 4.0) < 0.001 and absf(sprint_blend - 2.0) < 0.001,
			"the character tells the drive it sprints, the drive runs faster, and the blend calls that 2")
	_expect(sprint_ended, "once the drive leads it no more, the character stops sprinting and tells the drive so")
	_expect(reset, "a teleport resets the drive and turns it")


## The drive over a mover asks for its mover and for the mover's place beside it under the character.
func _check_mover_drive_warnings() -> void:
	print("\n== the drive over a mover warns about its mover")
	var body := Node3D.new()
	var drive := NavigationMoverDrive.new()
	body.add_child(drive)
	var missing := drive._get_configuration_warnings()
	var mover := NavigationMover.new()
	var elsewhere := Node3D.new()
	elsewhere.add_child(mover)
	drive.mover = mover
	var misplaced := drive._get_configuration_warnings()
	elsewhere.remove_child(mover)
	body.add_child(mover)
	var placed := drive._get_configuration_warnings()
	body.free()
	elsewhere.free()
	print("without a mover %s; elsewhere %s; beside %s" % [missing, misplaced, placed])
	_expect(missing.size() == 1 and "Assign Mover" in missing[0], "without a mover the drive asks for one")
	_expect(misplaced.size() == 1 and "same character" in misplaced[0], "a mover under another node is reported")
	_expect(placed.is_empty(), "a mover beside the drive under the same character is right")


## A scene saved by Iso & Orbit 1.3 sets the character's mover: loading it, the character says once what to change,
## the editor shows the same as a warning, and the old property holds nothing.
func _check_old_scene() -> void:
	print("\n== a scene from before 2.0 that still sets the character's mover")
	var path := fixture_path("drive-old-hero.tscn")
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string(OLD_SCENE)
	file.close()
	var errors := _error_count()
	_tree.call(&"expect_error", "replaced by drive")
	var scene := ResourceLoader.load(path, "", ResourceLoader.CACHE_MODE_IGNORE) as PackedScene
	var hero := scene.instantiate() as GroundCharacter
	var missing: Array = _tree.call(&"take_expected_errors")
	var warnings := hero._get_configuration_warnings()
	var held: Variant = hero.mover
	hero.free()
	print("the error came %s; more errors %d; warnings %s" % [missing.is_empty(), _error_count() - errors, warnings])
	_expect(missing.is_empty() and _error_count() == errors, "loading the old scene says once what to change")
	_expect(warnings.size() >= 1 and "replaced by drive" in warnings[0] and "migration-2.0" in warnings[0],
			"the editor shows the same as a warning, with the guide to follow")
	_expect(held == null, "the old property holds nothing")
