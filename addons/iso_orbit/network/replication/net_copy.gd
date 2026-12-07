class_name NetCopy
extends RefCounted
## A client's copy of one networked object: the states the stream brought, what is shown now, and what waits for the
## display tick. Made and changed only by the [NetWorld].

## One state of the object on the server.
class State:
	var tick := 0
	var version := 0
	var jumps := 0
	var epoch := 0
	## The object it rides on ([method NetWorld.set_carrier]), 0 for none: the placing values are relative to it.
	var carrier := 0
	## In the order of the schema's properties; those the client does not get stay as in the state before.
	var values: Array = []


## Which life of the object this copy is: the server counts how often it came into this client's view.
var generation := 0
## The server tick when it came into view: the copy enters the tree when the display tick reaches it.
var appear_tick := 0
## The states by tick, oldest first; the oldest one is at or before the display tick.
var states: Array[State] = []
## The values last written to the object, the jump counter of the state they came from, and the carrier its place was
## last written relative to.
var shown: Array = []
var shown_jumps := -1
var shown_carrier := 0
## The physics frame ([method Engine.get_physics_frames]) the codec last showed a state on the copy in the tree
## ([method NetStateCodec.show_copy]); −1 before the first.
var codec_frame := -1
## A despawn waits for the display tick: its tick (−1 for none) and reason.
var despawn_tick := -1
var despawn_reason := &""
## Changes of owner, space and epoch that wait for the display tick: [tick, owner, space, epoch] each.
var changes: Array = []
## Events that wait for the display tick, by tick.
var events: Array[NetEvent] = []
## The role the copy last heard of ([enum NetWorld.Role]); −1 before it is in play.
var role := -1
## The input source's recording of the player's input ([method NetInputSource.start_recording]) while the player
## controls the copy; null otherwise.
var recording: RefCounted
## The prediction of the copy while the player controls it and its codec predicts ([method NetStateCodec.predicts]);
## null otherwise.
var predictor: NetPredictor
## While the player controls the copy, of each of its choices ([member NetLayout.choices]): the value the player wants,
## as the server reads it; the value last read from the copy; and the number of the command that carries a choice not
## answered yet (0 for none). Empty otherwise.
var desired: Array = []
var observed: Array = []
var choice_commands: Array[int] = []


## Adds [param event] in the order of ticks.
func add_event(event: NetEvent) -> void:
	var index := events.size()
	while index > 0 and events[index - 1].tick > event.tick:
		index -= 1
	events.insert(index, event)


## Adds a state that came; returns false if it is not newer than those there: of an older version, or of a tick not
## after the last state's. A state of the last version with a newer tick is that state sent again. If the object had
## not changed for a while (the version of [param state] is the next one and it comes later after the last state than
## the server reads the values that changed, [method NetLayout.read_gap] of [param layout]), the last state is put once
## more where the server last read them unchanged, so that the copy does not creep across the whole pause.
func add_state(state: State, layout: NetLayout) -> bool:
	if not states.is_empty():
		var last := states[-1]
		if state.version < last.version or state.tick <= last.tick:
			return false
		for index in state.values.size():
			if state.values[index] == null:
				state.values[index] = last.values[index]
		var gap := layout.read_gap(last.values, state.values) if state.version == last.version + 1 else 0
		if gap > 0 and state.tick - last.tick > gap:
			var held := State.new()
			held.tick = state.tick - gap
			held.version = last.version
			held.jumps = last.jumps
			held.epoch = last.epoch
			held.carrier = last.carrier
			held.values = last.values
			states.append(held)
	states.append(state)
	return true


## The two states around [param tick]: [before, after]; either may be null.
func around(tick: float) -> Array[State]:
	var before: State = null
	var after: State = null
	for state in states:
		if state.tick <= tick:
			before = state
		else:
			after = state
			break
	return [before, after]


## Forgets the states before the last one at or before [param tick].
func forget_before(tick: float) -> void:
	var keep := 0
	for index in states.size():
		if states[index].tick <= tick:
			keep = index
		else:
			break
	if keep > 0:
		states = states.slice(keep)
