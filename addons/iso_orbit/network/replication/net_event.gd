class_name NetEvent
extends RefCounted
## A one-off happening that the server tells its clients about: a sound, a line of speech, a flash. Of an object
## ([method NetWorld.emit_event]) or of a space ([method NetWorld.emit_space_event]). Copies hear it at the display
## tick of the tick it happened, at most once; one that comes later than its lifetime is dropped. Lasting results
## belong in state, not in events.

## Who of the players that see the object gets an event of it.
enum Audience {
	## All of them.
	ALL,
	## All but the object's owner, who has shown it already.
	EXCEPT_OWNER,
	## Only the object's owner.
	OWNER,
}

## The most bytes of an event's name.
const MAX_NAME_BYTES := 32
## The most arguments of an event and their most bytes together.
const MAX_ARGS := 16
const MAX_ARGS_BYTES := 256

## The number of the event in its session, from 1.
var id := 0
## The server tick it happened at.
var tick := 0
## How many ticks after [member tick] it is still worth showing.
var lifetime := 0
## The object it belongs to, 0 for an event of a space.
var object_id := 0
## The owner of the object when it happened.
var owner := 0
## Who gets an event of an object.
var audience := Audience.ALL
## Whether only its owner sees the object ([constant NetSchema.Visibility.OWNER]): nobody else gets the event, not even
## at its place.
var owner_only := false
## The space it happened in.
var space_id := 0
## Where it happened, if it has a place.
var has_place := false
var place := Vector3.ZERO
var name := &""
var args := []
## [member args] as they are sent.
var data := PackedByteArray()
