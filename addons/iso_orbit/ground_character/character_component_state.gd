@abstract
class_name CharacterComponentState
extends RefCounted
## The state of a component of a [GroundCharacter]'s tick ([CharacterTickComponent]): everything the component changes
## from tick to tick. Each component has a state of its own kind ([method CharacterTickComponent.create_state]), which
## writes and reads its own fields; the character keeps it in its [CharacterState]. A state of a kind is made without
## arguments: [method CharacterState.copy_from] makes one of the kind of the state it copies.


## Takes the values of [param other], a state of the same component.
@abstract func copy_from(other: CharacterComponentState) -> void


## Writes the state into [param buffer], in the whole state or in the part for the player who drives the character
## ([enum CharacterState.Part]); the visible part carries no component of the tick.
@abstract func write(buffer: StreamPeerBuffer, part: CharacterState.Part) -> void


## Reads a state of [method write] with the same [param part]; [code]false[/code], with the state unchanged, if the data
## is damaged.
@abstract func read(buffer: StreamPeerBuffer, part: CharacterState.Part) -> bool


## What this state differs in from [param other] enough to correct a prediction, as a short name; empty if nothing.
@abstract func differs_from(other: CharacterComponentState) -> StringName


## The state as a dictionary, for checks and diagnostics.
@abstract func to_dictionary() -> Dictionary
