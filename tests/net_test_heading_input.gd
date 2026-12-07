extends "res://tests/net_test_input.gd"
## The input of the seeded checks' heroes: a frame holds 1 and the heading its player gave, one of [constant HEADINGS],
## and the hero walks that way at [constant SPEED] in each tick it runs. The player's game gives the heading as the
## node's meta [code]heading[/code], as a game sets the input its player holds.

const HEADINGS: Array[Vector3] = [Vector3.ZERO, Vector3.RIGHT, Vector3.LEFT, Vector3.FORWARD, Vector3.BACK]
## How fast a hero walks, m/s.
const SPEED := 2.0


## The heading the player holds while a correction runs the frames again.
class Held:
	extends RefCounted
	var heading := 0


func start_recording(_node: Node) -> RefCounted:
	return Held.new()


func write_frame(node: Node, _recording: RefCounted, buffer: StreamPeerBuffer) -> void:
	buffer.put_u8(1)
	buffer.put_u8(node.get_meta(&"heading", 0))


func apply_frame(node: Node, reader: NetReader) -> bool:
	var first := reader.u8()
	var heading := reader.u8()
	if reader.failed or first != 1 or heading >= HEADINGS.size() or not reader.is_done():
		return false
	node.set_meta(&"heading", heading)
	applied += 1
	return true


func hold_live(node: Node, recording: RefCounted) -> void:
	(recording as Held).heading = node.get_meta(&"heading", 0)


func give_again(node: Node, recording: RefCounted) -> void:
	node.set_meta(&"heading", (recording as Held).heading)


func neutral(node: Node) -> void:
	node.set_meta(&"heading", 0)


func run_tick(node: Node, delta: float) -> void:
	(node as Node3D).position += HEADINGS[node.get_meta(&"heading", 0)] * SPEED * delta
