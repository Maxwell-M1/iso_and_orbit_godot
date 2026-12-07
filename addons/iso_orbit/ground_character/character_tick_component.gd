@abstract
class_name CharacterTickComponent
extends RefCounted
## A component of a [GroundCharacter]'s tick: what a component that the tick reads gives the character, so that the
## tick runs it too. A floating model ([CharacterHover]) puts a fall in place and stops the steps while it floats, and
## its rise takes time; the tick reads both, so the rise belongs to the tick. Then it runs wherever the tick runs: in a
## replay of ticks after a correction, in a copy of a character simulated elsewhere, on a server that applies several
## frames of a player in one physics tick; and its state is kept and brought back with the character's.
##
## The component, a node of its own kind, makes an object of a class that extends this one and adds it to its character
## ([method GroundCharacter.add_tick_component]) while it is in the tree. The character advances it at the end of every
## tick ([method advance]), puts it in place when the character is teleported ([method teleport]), holds its signals
## back while ticks are replayed ([method set_replaying]) and keeps its state ([method create_state],
## [method capture_state], [method restore_state], [method notify_replayed]).


## One tick of the component of [param delta] seconds, at the end of the character's tick
## ([method GroundCharacter.simulate], [method GroundCharacter.show_state]).
@abstract func advance(delta: float) -> void


## The character has been teleported ([method GroundCharacter.teleport]), or its copy shows a teleport
## ([method GroundCharacter.show_state]): the component puts itself in place at once, as the teleport puts the
## character. After a replay this does not come again: the state brought back already holds it, and
## [method GroundCharacter.notify_replayed] only reports the teleport ([signal GroundCharacter.teleported]).
@abstract func teleport() -> void


## A new state of this component's kind, for [method capture_state].
@abstract func create_state() -> CharacterComponentState


## Puts everything the component changes from tick to tick into [param into], a state of [method create_state].
@abstract func capture_state(into: CharacterComponentState) -> void


## Brings back a state of [method capture_state]. No signals come: nothing has happened, the component is only put
## back.
@abstract func restore_state(from: CharacterComponentState) -> void


## After [method restore_state] and ticks replayed while [method set_replaying] held the signals back: reports what
## differs from [param before], a state of [method capture_state] taken before the replay, as the signals would have.
@abstract func notify_replayed(before: CharacterComponentState) -> void


## While ticks are replayed ([param replaying]): the component holds its signals back
## ([method Object.set_block_signals]), as [method GroundCharacter.set_replaying] asks.
@abstract func set_replaying(replaying: bool) -> void
