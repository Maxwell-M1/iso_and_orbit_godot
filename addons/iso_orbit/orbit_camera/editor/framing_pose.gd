@tool
extends RefCounted
## Where the camera of an [OrbitCameraRig] is at one zoom, seen from the side in the vertical plane it looks along, and
## what its frame covers of the ground. Lengths are in meters from the target's origin; the ground is the horizontal
## plane through it.

## The pitch, in radians, within the rig's limits (negative looks down).
var pitch := 0.0
## The distance from the point the camera looks at.
var distance := 0.0
## The height of the camera above the ground.
var height := 0.0
## How far the camera is behind the target, horizontally.
var back := 0.0
## How far below the horizon the top edge of the frame looks, in radians; negative: above the horizon.
var top_angle := 0.0
## Where the top edge of the frame meets the ground ahead of the target; INF when it looks above the horizon.
var ahead := INF
## Where the bottom edge of the frame meets the ground: ahead of the target, or behind it when negative.
var near := 0.0


## Places a camera with the pitch [param camera_pitch] (radians) at [param camera_distance] from the point it looks at,
## [param focus_height] above the target, with the vertical field of view [param vertical_fov] (radians).
func place(camera_pitch: float, camera_distance: float, focus_height: float, vertical_fov: float) -> void:
	pitch = camera_pitch
	distance = camera_distance
	var down := -camera_pitch
	height = focus_height + camera_distance * sin(down)
	back = camera_distance * cos(down)
	top_angle = down - vertical_fov / 2.0
	ahead = height / tan(top_angle) - back if top_angle > 0.0001 else INF
	# Below the camera the bottom edge can point back past the vertical: its tangent is negative then.
	near = height / tan(down + vertical_fov / 2.0) - back
