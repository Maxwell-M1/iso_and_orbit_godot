@tool
extends RefCounted
## Horizontal offset and surface height for one OrbitCameraRig. All distances are in world space.

const _METRES_PER_PIXEL := 0.025
const _HEIGHT_BLEND_DISTANCE := 1.0

var offset := Vector2.ZERO:
	set(value):
		offset = value
		if value == Vector2.ZERO:
			_surface_height = NAN
var _surface_height := NAN
var _return_from := Vector2.ZERO
var _elapsed := 0.0


func is_held() -> bool:
	return offset != Vector2.ZERO and _return_from == Vector2.ZERO


func interrupt_return() -> void:
	_return_from = Vector2.ZERO


func clear() -> void:
	interrupt_return()
	offset = Vector2.ZERO


func start_return(duration: float) -> void:
	if duration <= 0.0:
		clear()
		return
	_elapsed = 0.0
	_return_from = offset


func advance(delta: float, duration: float) -> void:
	if _return_from == Vector2.ZERO:
		return
	_elapsed += delta
	if _elapsed >= duration:
		clear()
	else:
		offset = _return_from * (1.0 - smoothstep(0.0, duration, _elapsed))


func move(mouse_delta: Vector2, yaw: float, speed_percent: float) -> void:
	# Screen right and down map to world +X and +Z at zero yaw. Pitch and zoom do not affect travel.
	offset += mouse_delta.rotated(-yaw) * (_METRES_PER_PIXEL * speed_percent / 100.0)


## Start at the target height and hold the last height over gaps. Blend back to the target over the last metre
## so that a return to a target on a step ends smoothly.
func follow_surface(target_height: float, surface: float, weight: float) -> float:
	if is_nan(_surface_height):
		_surface_height = target_height
	if not is_nan(surface):
		_surface_height = lerpf(_surface_height, surface, weight)
	return lerpf(target_height, _surface_height, smoothstep(0.0, _HEIGHT_BLEND_DISTANCE, offset.length()))


func limit(focus: Vector3, radius: float, bounds: CollisionShape3D) -> void:
	offset = offset.limit_length(maxf(0.0, radius))
	if not is_instance_valid(bounds) or not bounds.is_inside_tree():
		return
	var point := bounds.to_local(focus + Vector3(offset.x, 0.0, offset.y))
	var shape := bounds.shape
	if shape is BoxShape3D:
		var half_size := (shape as BoxShape3D).size * 0.5
		point.x = clampf(point.x, -half_size.x, half_size.x)
		point.z = clampf(point.z, -half_size.z, half_size.z)
	elif shape is CylinderShape3D:
		var flat := Vector2(point.x, point.z).limit_length((shape as CylinderShape3D).radius)
		point.x = flat.x
		point.z = flat.y
	else:
		return
	var limited := bounds.to_global(point) - focus
	offset = Vector2(limited.x, limited.z).limit_length(offset.length())
