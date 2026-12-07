class_name NetOperation
extends RefCounted
## A long piece of work of the server, such as loading a level for a travel, that ends only in an apply phase of its
## [NetWorld] and only if what it was started for still holds: the player is still in the game, the object is still
## there and has not changed its epoch (owner, space). Otherwise it is cancelled. Made by
## [method NetWorld.start_operation].
##
## Exactly one of [signal finished] and [signal cancelled] comes, once, in an apply phase. Then the operation lets go of
## what is connected to them, so a listener may hold the operation; one still running when its session ends without
## signals lets go of them too.

## The work is done and what it was started for still holds.
signal finished
## The work will not be done, for [param reason]: one of the constants below.
signal cancelled(reason: StringName)

## Where the operation is.
enum State {
	RUNNING,
	FINISHED,
	CANCELLED,
}

## [method cancel] was called.
const CANCELLED_BY_CALL := &"cancelled"
## The player of [member slot_id] left the game.
const SLOT_LEFT := &"slot_left"
## The object left the play.
const DESPAWNED := &"despawned"
## The object changed its epoch: another owner, another space.
const EPOCH_CHANGED := &"epoch_changed"
## The deadline passed.
const TIMEOUT := &"timeout"
## The session ended.
const SESSION_ENDED := &"session_ended"

## The player it was started for, 0 for none.
var slot_id := 0
## The number of the object it was started for, 0 for none.
var object_id := 0
## The epoch of that object when it was started.
var object_epoch := 0
## The session tick by which it must finish, 0 for no deadline.
var deadline := 0
## Where the operation is.
var state := State.RUNNING
## Why it was cancelled.
var cancel_reason := &""

var _complete_asked := false
var _cancel_asked := false


## The work is done: the operation finishes in the next apply phase, unless what it was started for has changed.
func complete() -> void:
	if state == State.RUNNING:
		_complete_asked = true


## The operation is cancelled in the next apply phase.
func cancel() -> void:
	if state == State.RUNNING:
		_cancel_asked = true


## Whether the operation has neither finished nor been cancelled.
func is_running() -> bool:
	return state == State.RUNNING


# Nothing comes any more: the listeners are let go, so that one that holds the operation (as a bound argument or in a
# lambda) does not keep both alive.
func _let_go_listeners() -> void:
	for heard: Signal in [finished, cancelled]:
		for connection: Dictionary in heard.get_connections():
			heard.disconnect(connection.callable)
