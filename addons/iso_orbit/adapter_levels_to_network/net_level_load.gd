class_name NetLevelLoad
extends RefCounted
## One request of the server's game for a level of a [NetLevels] ([method NetLevels.load_level]): the level loads once
## for all who ask for it, and each request hears that it is in play ([signal ready]) or cannot be
## ([signal failed]), once, in an apply phase of the session's world. While any request holds the level, it stays; once
## every request has let it go ([method release]) before anything moved into it, the level that the adapter added for
## them goes away. Once nothing more comes of a request (it is ready, failed or let go, or its session ended without
## signals), it lets go of what is connected to its signals, so a listener may hold the request.

## The level is in play: [param space] is its space.
signal ready(space: NetSpace)
## The level cannot come: the load failed ([param error]), or the session ended ([constant ERR_UNAVAILABLE]).
signal failed(error: Error)

## Where the request is.
enum State {
	## The level loads or its objects are not in play yet.
	LOADING,
	## The level is in play ([member space]).
	READY,
	## The level cannot come ([member error]).
	FAILED,
	## Let go ([method release]).
	RELEASED,
}

## The level's scene file ([method LevelSet.file_of]).
var path := ""
## The level's space once it is ready; null before.
var space: NetSpace
## Where the request is.
var state := State.LOADING
## Why it failed.
var error := OK

var _levels: NetLevels
# The operation whose end, in an apply phase, ends the request: finished once the level is in play, cancelled otherwise.
var _operation: NetOperation


## Lets the level go: once no request holds it and nothing has moved into it, the level the adapter added goes away.
## Nothing comes of this request any more.
func release() -> void:
	if state == State.RELEASED:
		return
	state = State.RELEASED
	if _operation != null:
		_operation.cancel()
	_let_go_listeners()
	if is_instance_valid(_levels):
		_levels._release(self)


## Whether the request is held and its level in play.
func is_ready() -> bool:
	return state == State.READY


func _on_finished() -> void:
	if state != State.LOADING:
		return
	state = State.READY
	ready.emit(space)
	_let_go_listeners()


func _on_cancelled(reason: StringName) -> void:
	if state != State.LOADING:
		return
	state = State.FAILED
	if error == OK:
		error = ERR_UNAVAILABLE if reason == NetOperation.SESSION_ENDED else ERR_CANT_OPEN
	space = null
	failed.emit(error)
	_let_go_listeners()


# Nothing comes of the request any more: the listeners are let go, so that one that holds the request (as a bound
# argument or in a lambda) does not keep both alive.
func _let_go_listeners() -> void:
	for heard: Signal in [ready, failed]:
		for connection: Dictionary in heard.get_connections():
			heard.disconnect(connection.callable)
