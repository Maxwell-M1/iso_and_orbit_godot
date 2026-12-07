extends NetStateCodec
## A codec of the world checks' objects ([code]net_world_fixture.gd[/code]): their place, [code]on[/code] for the
## players other than the owner, [code]count[/code] for the owner alone. A state is [code][place, on, count][/code];
## what a player does not get is null.

## Every copy this codec has shown in the tree, by instance id, with how many times it jumped there.
static var snaps := {}


func capture(node: Node, frame: Transform3D) -> Variant:
	var spatial := node as Node3D
	if spatial == null or not &"count" in node:
		return null
	return [frame * spatial.transform, node.get(&"on"), node.get(&"count")]


func write(buffer: StreamPeerBuffer, state: Variant, owner_view: bool) -> void:
	NetCodec.write(buffer, TYPE_TRANSFORM3D, state[0], 0.0)
	if owner_view:
		NetCodec.write(buffer, TYPE_INT, state[2], 0.0)
	else:
		NetCodec.write(buffer, TYPE_BOOL, state[1], 0.0)


func read(reader: NetReader, owner_view: bool) -> Variant:
	var place: Variant = NetCodec.read(reader, TYPE_TRANSFORM3D, 0.0)
	var count: Variant = NetCodec.read(reader, TYPE_INT, 0.0) if owner_view else null
	var on: Variant = null if owner_view else NetCodec.read(reader, TYPE_BOOL, 0.0)
	if reader.failed:
		return null
	return [place, on, count]


func interpolate(from: Variant, to: Variant, weight: float) -> Variant:
	var state: Array = from.duplicate()
	state[0] = (from[0] as Transform3D).interpolate_with(to[0], weight)
	return state


func transformed(state: Variant, by: Transform3D) -> Variant:
	var moved: Array = state.duplicate()
	moved[0] = by * (state[0] as Transform3D)
	return moved


func place_copy(node: Node, state: Variant, frame: Transform3D) -> void:
	(node as Node3D).transform = frame.affine_inverse() * (state[0] as Transform3D)


func show_copy(node: Node, state: Variant, frame: Transform3D, snap: bool) -> void:
	(node as Node3D).transform = frame.affine_inverse() * (state[0] as Transform3D)
	if state[1] != null:
		node.set(&"on", state[1])
	if state[2] != null:
		node.set(&"count", state[2])
	if snap:
		snaps[node.get_instance_id()] = snaps.get(node.get_instance_id(), 0) + 1
