@tool
class_name NavigationMoverDrive
extends CharacterDrive
## Leads a [GroundCharacter] by a [NavigationMover]: the character's drive ([member GroundCharacter.drive]) is this
## node, and the mover keeps its own job and API, paths and all. Put it under the character next to the mover and give
## it the mover; the player's input ([PointClickMoveInput]) and an AI ([PatrolController]) go on commanding the mover
## itself.
##
## The character asks this node for the velocity of each tick and where to face, tells it when it sprints (the mover
## then runs [member LocomotionSettings.sprint_speed_multiplier] times faster), and takes the running speeds of the
## mover's settings for its animation blends. The mover's commands come out of the character too
## ([signal GroundCharacter.command_given]), so a network peer records and replays them.

## The mover that leads the character: a child of the character, as this node is.
@export var mover: NavigationMover:
	set(value):
		mover = value
		update_configuration_warnings()


func _ready() -> void:
	if Engine.is_editor_hint():
		return
	assert(mover != null, "NavigationMoverDrive needs the mover property set.")
	mover.command_given.connect(command_given.emit)


func compute_velocity(delta: float) -> Vector3:
	return mover.compute_velocity(delta)


func get_facing() -> Vector3:
	return mover.get_facing()


func is_moving() -> bool:
	return mover.is_moving()


func set_sprinting(sprinting: bool) -> void:
	mover.sprinting = sprinting


## [member LocomotionSettings.max_speed] of the mover's settings; 0 before the mover has its settings.
func get_run_speed() -> float:
	return mover.settings.max_speed if mover.settings != null else 0.0


## The run speed times [member LocomotionSettings.sprint_speed_multiplier].
func get_sprint_speed() -> float:
	return mover.settings.max_speed * mover.settings.sprint_speed_multiplier if mover.settings != null else 0.0


## [method NavigationMover.stop]: a smooth stop where the character is.
func stop() -> void:
	mover.stop()


## Resets the mover at once: [method NavigationMover.reset].
func reset(facing: Vector3) -> void:
	mover.reset(facing)


## The mover's commands: [constant NavigationMover.COMMANDS].
func get_commands() -> Dictionary:
	return NavigationMover.COMMANDS


func apply_command(command: StringName, first: Vector3, second: Vector3) -> void:
	mover.apply_command(command, first, second)


## A [NavigationMoverDriveState]: the mover's state.
func create_state() -> CharacterDriveState:
	return NavigationMoverDriveState.new()


## [method NavigationMover.capture_state]: the destination or the direction, the facing, the path, the speed and the
## heading.
func capture_state(into: CharacterDriveState) -> void:
	mover.capture_state((into as NavigationMoverDriveState).mover_state)


func restore_state(from: CharacterDriveState) -> void:
	mover.restore_state((from as NavigationMoverDriveState).mover_state)


func notify_replayed(before: CharacterDriveState) -> void:
	mover.notify_replayed((before as NavigationMoverDriveState).mover_state)


## Holds back the signals of this node and of the mover.
func set_replaying(replaying: bool) -> void:
	set_block_signals(replaying)
	mover.set_block_signals(replaying)


func _get_configuration_warnings() -> PackedStringArray:
	var warnings := PackedStringArray()
	if mover == null:
		warnings.append("Assign Mover in the Inspector: the NavigationMover that leads the character.")
	elif mover.get_parent() != get_parent():
		warnings.append("Put the mover and this drive under the same character: the mover leads its parent.")
	return warnings
