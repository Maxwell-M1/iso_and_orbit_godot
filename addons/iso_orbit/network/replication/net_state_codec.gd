@abstract
class_name NetStateCodec
extends Resource
## The network state of an object too complex for a list of properties ([member NetSchema.properties]), such as a
## character: one value, the codec's state, that the codec reads from the object, writes for a player, reads back,
## blends between two states of the server and shows on a copy. A schema names its codec ([member NetSchema.codec]);
## its properties, if it has any, go next to the state, with the same version. An adapter gives the codec of its kind
## of object; the network calls it, the game does not.
##
## A state is any value the codec chooses: an object, an array. The network keeps what [method capture] and
## [method read] give and passes it back, and never changes one; the methods that make a state make a new one. The place
## in a state is relative to a frame the network names: the root of the object's space, which stays at the origin on
## every peer, or the root of its carrier ([method NetWorld.set_carrier]).
##
## The codec also tells the object how the network runs it here ([method run_as]): by itself, or as a copy of the
## server's object.
##
## A codec that predicts ([method predicts]) lets the owner's game run its player's object at once by the player's
## input, before the server answers ([constant NetWorld.Role.PREDICTED]): the network keeps the state after each frame
## ([method capture]), compares it with the server's state after the same frame ([method mismatch]), and on a difference
## puts the object into the server's state ([method restore]) and runs the frames since then again
## ([method begin_replay], [method end_replay]). What the player sees glides from where it was to where the object is
## now ([method shift_shown], [member correction_time]).

## How the network runs an object on this peer ([method run_as]).
enum Run {
	## The object runs by itself: an object of the server that no player controls.
	ITSELF,
	## The object is a copy that shows the server's states ([method show_copy]).
	COPY,
	## The network runs the object's tick by its player's input ([method NetInputSource.run_tick]): the server's object
	## that a player controls, and the object in its player's game while the game predicts it. It must not run its tick
	## by itself.
	INPUT,
}

## A difference ([method mismatch]): the server has put the object elsewhere, such as by a teleport. The owner's game
## shows it there at once, without gliding.
const PLACED := &"placed"

## How often the server reads the state for a new one: every tick (1), every so many ticks, spread over the objects,
## or only when the game marks the object with [method NetWorld.mark_dirty] (0). The server also reads it when the
## object comes into play, moves, changes owner or carrier.
@export_range(0, 600, 1, "or_greater") var poll_ticks := 1

@export_group("Prediction")
## How long what the player sees glides after a correction from where it was shown to where the object is now: it
## covers 95 % of the way in this time. 0: it jumps.
@export_range(0.0, 1.0, 0.01, "suffix:s") var correction_time := 0.15
## A correction that moves the object farther than this is not smoothed: the object is shown where it is at once.
@export_range(0.1, 50.0, 0.1, "suffix:m") var snap_distance := 3.0

# The bytes of two states, compared by differs().
var _first := StreamPeerBuffer.new()
var _second := StreamPeerBuffer.new()


## The state of [param node] now. Its place is [code]frame * node.transform[/code]: [param frame] is where the node's
## parent is relative to the frame of the state. The node may be outside the tree: in a level's scene file, or a copy
## not inserted yet. Null if the node has no such state.
@abstract func capture(node: Node, frame: Transform3D) -> Variant


## Writes [param state] for one player: the object's owner ([param owner_view]) or another one.
@abstract func write(buffer: StreamPeerBuffer, state: Variant, owner_view: bool) -> void


## A state written by [method write] with the same [param owner_view], from [param reader]: what the player does not
## get is left out of it. If the bytes cannot be read, it calls [method NetReader.fail] and returns null.
@abstract func read(reader: NetReader, owner_view: bool) -> Variant


## A new state between [param from] and [param to] at [param weight], from 0 to 1, as a copy shows the object between
## two states of the server.
@abstract func interpolate(from: Variant, to: Variant, weight: float) -> Variant


## A new state: [param state] with its place moved by [param by], that is [code]by * place[/code].
@abstract func transformed(state: Variant, by: Transform3D) -> Variant


## Puts the copy [param node], which is not in the tree yet, where [param state] places it relative to [param frame],
## as [method capture] reads it. The rest of the state comes when the copy has entered the tree ([method show_copy]).
@abstract func place_copy(node: Node, state: Variant, frame: Transform3D) -> void


## Shows [param state] on the copy [param node], which is in the tree, its place relative to [param frame]: at most
## once in a physics tick, and in every tick if [method shows_every_tick]. [param snap]: the copy shows its first state
## here, or the server put the object elsewhere: it jumps there, without smoothing between ticks.
@abstract func show_copy(node: Node, state: Variant, frame: Transform3D, snap: bool) -> void


## The network runs [param node] as [param run] from now on: the server's object as it is made, before it enters the
## tree; a copy as it is made or its level is described, before it enters the tree. For a client's borrowed node,
## [constant Run.ITSELF] gives its simulation back when the copy lets it go. By default nothing changes.
func run_as(_node: Node, _run: Run) -> void:
	pass


## The server: the global basis the object [param node] takes when the network puts it at a place with the basis
## [param at] ([method place]): what a search for a free place there tests, and what the space's placement gives it. By
## default [param at].
func placement_basis(_node: Node, at: Basis) -> Basis:
	return at


## The server: [param node], moved into another space ([method NetWorld.move_to_space]) and in the tree there, is put
## at [param at], the global transform asked for. A character arrives by its teleport, facing along −Z of [param at],
## its body upright as it is. By default nothing more: the space's placement has put it at [param at], with the basis
## of [method placement_basis].
func place(_node: Node, _at: Transform3D) -> void:
	pass


## Whether a copy is shown in every physics tick, also while its state stays the same: a copy that works out something
## from tick to tick, such as a character's acceleration or steps. By default a copy whose last state is shown rests.
func shows_every_tick() -> bool:
	return false


## Whether [param first] and [param second] differ as the stream sends them to a player: the object's owner
## ([param owner_view]) or another one. A client compares a state sent again with its own of the same version so; both
## may hold only that player's part. By default it compares their bytes.
func differs_for(first: Variant, second: Variant, owner_view: bool) -> bool:
	if first == null or second == null:
		return (first == null) != (second == null)
	_first.clear()
	_second.clear()
	write(_first, first, owner_view)
	write(_second, second, owner_view)
	return _first.data_array != _second.data_array


## Whether two states that [method capture] read differ for any player: the server sends a new state then.
func differs(first: Variant, second: Variant) -> bool:
	return differs_for(first, second, true) or differs_for(first, second, false)


## What the server and its clients must have the same, as text: by default the codec's script, its poll period and
## whether it predicts.
func describe() -> String:
	var script: Script = get_script()
	return "%s/%d/%s" % [script.resource_path if script != null else "", poll_ticks, predicts()]


## Whether the owner's game runs the object at once by its player's input ([constant NetWorld.Role.PREDICTED]); the
## schema needs an input source ([member NetSchema.input]) for it. By default it does not: the owner's game shows the
## server's object as a copy ([constant NetWorld.Role.CONTROLLED]). A codec that predicts implements the methods below.
func predicts() -> bool:
	return false


## The owner's game: what [param kept], the state [method capture] read here of [param node] after a frame, differs in
## from [param server], the server's state after the same frame as the owner's player gets it ([method read]), enough
## to correct the prediction: a short name, [constant PLACED] if the server has put the object elsewhere; empty if
## nothing. [param node] is ready in the tree. By default the two differ when the owner's player would get other bytes
## ([method differs_for]).
func mismatch(_node: Node, kept: Variant, server: Variant) -> StringName:
	return &"state" if differs_for(kept, server, true) else &""


## The owner's game: puts [param node], ready in the tree, into [param server], the server's state as the owner's
## player gets it, its place relative to [param frame]. What the server leaves out (what only this game knows of the
## object) comes from [param kept], the state this game kept after the same frame, or from the object if
## [param kept] is null. Returns false if the state cannot be put: nothing has changed then.
func restore(_node: Node, _server: Variant, _kept: Variant, _frame: Transform3D) -> bool:
	return false


## The owner's game: the object [param node] is put back into an earlier state ([method restore]) and its ticks run
## again until [method end_replay]: nothing it reports then is new. Returns what [method end_replay] needs, such as
## the object's state before.
func begin_replay(_node: Node) -> Variant:
	return null


## The owner's game: the replay [param replay] of [method begin_replay] ends. What it changed is reported, as the
## object would have reported it.
func end_replay(_node: Node, _replay: Variant) -> void:
	pass


## Where the object is in [param state], in the state's frame: the network glides what the player sees over the
## distance a correction moved the object.
func place_of(_state: Variant) -> Vector3:
	return Vector3.ZERO


## The owner's game: moves what the player sees of [param node] by [param by], in the world's axes, and not the object
## itself, such as a character's model: after a correction the network glides it back, a little each tick.
func shift_shown(_node: Node, _by: Vector3) -> void:
	pass
