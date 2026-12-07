@abstract
class_name CharacterDriveState
extends RefCounted
## The state of a [CharacterDrive]: everything the drive changes from tick to tick
## ([method CharacterDrive.capture_state]). Each drive has a state of its own kind
## ([method CharacterDrive.create_state]), which writes and reads its own fields; the character keeps it in its
## [CharacterState].


## Takes the values of [param other], a state of the same drive.
@abstract func copy_from(other: CharacterDriveState) -> void


## Writes the part [param part] of the state into [param buffer] ([enum CharacterState.Part]).
@abstract func write(buffer: StreamPeerBuffer, part: CharacterState.Part) -> void


## Reads a state of [method write] with the same [param part]; [code]false[/code], with the state unchanged, if the data
## is damaged. A part without the drive's own local data (a path, for example) keeps that data when it still fits.
@abstract func read(buffer: StreamPeerBuffer, part: CharacterState.Part) -> bool


## What this state differs in from [param other] enough to correct a prediction, as a short name; empty if nothing.
@abstract func differs_from(other: CharacterDriveState) -> StringName


## The state as a dictionary, for checks and diagnostics.
@abstract func to_dictionary() -> Dictionary
