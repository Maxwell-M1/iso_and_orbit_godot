extends "res://tests/net_test_codec.gd"
## The codec of the seeded checks' heroes, which their players' games predict: the hero walks by its player's frames
## ([code]net_test_heading_input.gd[/code]), and a correction puts back its place and its count. Two states differ when
## the owner's player would get other bytes.


func predicts() -> bool:
	return true


func restore(node: Node, server: Variant, _kept: Variant, frame: Transform3D) -> bool:
	(node as Node3D).transform = frame.affine_inverse() * (server[0] as Transform3D)
	if server[2] != null:
		node.set(&"count", server[2])
	return true


func place_of(state: Variant) -> Vector3:
	return (state[0] as Transform3D).origin
