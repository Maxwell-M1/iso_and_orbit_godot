@tool
@abstract
class_name CharacterDrive
extends Node
## What leads a [GroundCharacter] on the ground: in each physics tick it gives the horizontal velocity and where the
## character faces. The character keeps gravity, jumps, the sprint, stairs and [method CharacterBody3D.move_and_slide]
## to itself, and asks its drive ([member GroundCharacter.drive]) only how to run; a drive never moves the body.
##
## Implement this class to drive the character along a path, on a rail, or from the commands of a player or AI.
##
## Commands and state, for network play and replays: every command that changes where the drive leads the character
## comes out of [signal command_given], and [method apply_command] gives it again; [method capture_state] and
## [method restore_state] save and bring back everything the drive changes from tick to tick, in a state of the drive's
## own kind ([method create_state]). A command sets where the drive means to lead the character (a destination, a
## direction, a facing, a stop), so one given twice in one tick leads it as one given once: a network peer gives the
## commands since the last frame again after a replay.

## A command came: its name and up to two vectors ([method get_commands] says how many it carries; the others are
## [constant Vector3.ZERO]). [method apply_command] gives it again. The character passes it on
## ([signal GroundCharacter.command_given]). [method reset] restores placement without a command. A drive may emit
## its stop command from [method stop]; a network peer records commands only while its player drives the character.
signal command_given(command: StringName, first: Vector3, second: Vector3)


## The horizontal velocity for this physics tick of [param delta] seconds, m/s. The character calls it once per tick,
## before it moves the body.
@abstract func compute_velocity(delta: float) -> Vector3


## Where the character should face: a unit horizontal vector. The character turns its model there.
@abstract func get_facing() -> Vector3


## The drive leads the character now: to a point or in a direction. The character sprints only while it is led.
@abstract func is_moving() -> bool


## The character sprints ([param sprinting]) or stops sprinting: the drive runs faster while it does. Whether it sprints
## is the character's decision (the request, [member GroundCharacter.can_sprint], the stamina); the drive only knows how
## much faster.
@abstract func set_sprinting(sprinting: bool) -> void


## The speed of a normal run, m/s: 1 in the character's blends ([method GroundCharacter.get_locomotion_blend]).
@abstract func get_run_speed() -> float


## The speed of a full sprint, m/s: 2 in the character's blends. If it is not higher than [method get_run_speed], the
## sprint adds no speed.
@abstract func get_sprint_speed() -> float


## Stop smoothly where the character is: what the drive was told to do does not go on. A network server calls it when
## a player sends nothing for a while.
@abstract func stop() -> void


## Stop at once, forget where the character ran and faced, and turn it to [param facing] if it is given: a part of
## putting the character elsewhere ([method GroundCharacter.teleport]), not a command.
@abstract func reset(facing: Vector3) -> void


## The commands of [signal command_given] by their names, with how many vectors each carries (0, 1 or 2). The same
## every time it is asked: a network peer makes the codes of the commands from it.
@abstract func get_commands() -> Dictionary


## Gives a command of [signal command_given] again.
@abstract func apply_command(command: StringName, first: Vector3, second: Vector3) -> void


## A new state of this drive's kind, for [method capture_state].
@abstract func create_state() -> CharacterDriveState


## Puts everything the drive changes from tick to tick into [param into], a state of [method create_state].
## [method restore_state] brings it back, so that a network peer can replay ticks from an earlier one.
@abstract func capture_state(into: CharacterDriveState) -> void


## Brings back a state of [method capture_state]. No signals come: nothing has happened, the drive is only put back.
@abstract func restore_state(from: CharacterDriveState) -> void


## After [method restore_state] and ticks replayed while [method set_replaying] held the signals back: reports what
## differs from [param before], a state of [method capture_state] taken before the replay, as the signals would have.
@abstract func notify_replayed(before: CharacterDriveState) -> void


## While ticks are replayed ([param replaying]): the drive and whatever it leads the character by hold their signals
## back ([method Object.set_block_signals]), as [method GroundCharacter.set_replaying] asks.
@abstract func set_replaying(replaying: bool) -> void
