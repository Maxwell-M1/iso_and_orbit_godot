class_name GroundSurface
extends RefCounted
## A point of standable ground found by [method GroundCharacter.get_ground_surface]: where the ray met it, its height
## along the character's up axis, its surface normal and the physics object hit.
##
## A local query result: not part of [CharacterState].

## The point where the ray met the surface, in world coordinates.
var position := Vector3.ZERO
## The height of [member position] along the character's [member CharacterBody3D.up_direction], m.
var height := NAN
## The unit surface normal pointing away from the ground.
var normal := Vector3.ZERO
## The physics object hit (for example a [StaticBody3D] or [AnimatableBody3D]), or [code]null[/code].
var collider: Object


## The slope of this surface from [param up], rad (0 for level ground).
func get_slope_angle(up := Vector3.UP) -> float:
	return normal.angle_to(up) if normal != Vector3.ZERO else 0.0
