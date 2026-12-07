@abstract
class_name NetInputSource
extends Resource
## How a player's input for an object it controls ([method NetWorld.set_controlled]) goes to the server, such as a
## character's commands: the player's game records what the player gives the object and writes it into one frame a
## tick; the server gives each frame to its object and runs the object's tick. A schema names its source
## ([member NetSchema.input]); an adapter gives the source of its kind of object; the network calls it, the game does
## not.
##
## The object must not run its tick by itself while a player controls it: on the server the network runs it
## ([method run_tick]), once per frame. The schema's codec stops it ([method NetStateCodec.run_as] with
## [constant NetStateCodec.Run.INPUT]).
##
## A frame holds what the player gave in one tick. The server takes the frames of each object in their order, one a
## tick; when none has come, the object waits and catches up later, and after a while without frames
## ([member NetSessionSettings.input_idle_time]) what the input keeps going stops ([method neutral]) and the object
## runs without input. Vectors go in
## the world's axes: the root of a space stays at the origin on every peer.


## The player's game: from now on records the input given to [param node], which the player controls. Returns the
## recording, an object of the source's own kind that the network keeps and passes back.
@abstract func start_recording(node: Node) -> RefCounted


## The player's game: [param node] is no longer controlled, or leaves: [param recording] ends.
@abstract func stop_recording(node: Node, recording: RefCounted) -> void


## The player's game, once a tick: writes the input of [param recording] given since the last frame into
## [param buffer], and starts the next frame. At most [constant NetEntries.MAX_INPUT_BYTES] bytes.
@abstract func write_frame(node: Node, recording: RefCounted, buffer: StreamPeerBuffer) -> void


## The server, and the player's game while it runs frames again after a correction: gives [param node] the frame in
## [param reader], which holds that frame only. Reads and checks the whole frame before it gives anything: returns
## false, having given nothing, if it cannot be read or bytes are left over.
@abstract func apply_frame(node: Node, reader: NetReader) -> bool


## The player's game, before a correction puts [param node] back into an earlier state: keeps in [param recording] the
## input that the player holds now and the frames would overwrite, such as a held key. By default nothing.
func hold_live(_node: Node, _recording: RefCounted) -> void:
	pass


## The player's game, after a correction has put [param node] back and run the frames since then again: gives it again
## what [param recording] holds, the input given since the last frame and what [method hold_live] kept, without
## recording it twice. The object's commands must allow it: one given twice in a tick does what one given once does.
@abstract func give_again(node: Node, recording: RefCounted) -> void


## The server: no frame has come for a while: what the player's input keeps going stops, as if the player let go.
@abstract func neutral(node: Node) -> void


## One tick of [param node] of [param delta] seconds: on the server after its frame or without one, in the player's
## game after the frame is made or given again.
@abstract func run_tick(node: Node, delta: float) -> void


## What the server and its clients must have the same, as text: by default the source's script.
func describe() -> String:
	var script: Script = get_script()
	return script.resource_path if script != null else ""
