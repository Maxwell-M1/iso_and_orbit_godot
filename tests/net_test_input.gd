extends NetInputSource
## The input of the network checks' objects: a frame holds one byte, 1, and the object does nothing with it. It makes
## the server take the player's frames for the object, and the player's commands for it wait for their frames.


class Recording:
	extends RefCounted


## The frames applied, for the checks that count them.
var applied := 0


func start_recording(_node: Node) -> RefCounted:
	return Recording.new()


func stop_recording(_node: Node, _recording: RefCounted) -> void:
	pass


func write_frame(_node: Node, _recording: RefCounted, buffer: StreamPeerBuffer) -> void:
	buffer.put_u8(1)


func apply_frame(_node: Node, reader: NetReader) -> bool:
	var taken := reader.u8() == 1 and reader.is_done()
	if taken:
		applied += 1
	return taken


func give_again(_node: Node, _recording: RefCounted) -> void:
	pass


func neutral(_node: Node) -> void:
	pass


func run_tick(_node: Node, _delta: float) -> void:
	pass
