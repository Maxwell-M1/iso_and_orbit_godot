class_name NavigationMoverDriveState
extends CharacterDriveState
## The state of a [NavigationMoverDrive]: the state of its mover ([MoverState]). The whole state carries the path; the
## part for the player who drives the character leaves it out, and that player's game keeps its own path while it leads
## to the same destination. Copies need nothing of it.

## The mover's state.
var mover_state := MoverState.new()


func copy_from(other: CharacterDriveState) -> void:
	mover_state.copy_from(_mover_state_of(other))


func write(buffer: StreamPeerBuffer, part: CharacterState.Part) -> void:
	if part != CharacterState.Part.VISIBLE:
		mover_state.write(buffer, part == CharacterState.Part.FULL)


func read(buffer: StreamPeerBuffer, part: CharacterState.Part) -> bool:
	return part == CharacterState.Part.VISIBLE or mover_state.read(buffer, part == CharacterState.Part.FULL)


func differs_from(other: CharacterDriveState) -> StringName:
	return mover_state.differs_from(_mover_state_of(other))


func to_dictionary() -> Dictionary:
	return mover_state.to_dictionary()


func _mover_state_of(other: NavigationMoverDriveState) -> MoverState:
	return other.mover_state
