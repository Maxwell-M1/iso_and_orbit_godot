@tool
class_name DemoBoat
extends Node3D
## A visual boat on a closed route. Its progress is measured along the route in meters; its bobbing follows that
## progress too, so showing the same progress gives the same pose. Without a route it stays where it was placed.

## The closed route on the water, assigned by the level.
@export var route: Path3D
## The distance sailed per second.
@export_range(0.0, 20.0, 0.1, "or_greater", "suffix:m/s") var speed := 2.0
## The model that bobs locally while the boat follows its route.
@export var visual: Node3D:
	set(value):
		visual = value
		update_configuration_warnings()
## The child that advances the boat in physics ticks, stopped when another controller supplies its progress.
@export var sailing: Node:
	set(value):
		sailing = value
		update_configuration_warnings()
## Meters along the route, wrapped at its length.
@export_range(0.0, 200.0, 0.01, "or_greater", "suffix:m") var progress := 0.0:
	set(value):
		var length := get_route_length()
		progress = fposmod(value, length) if length > 0.0 else value
		if is_node_ready() and not Engine.is_editor_hint():
			_show_progress()


func _ready() -> void:
	if Engine.is_editor_hint():
		return
	_show_progress()


## The route's length in meters, or zero without a usable route.
func get_route_length() -> float:
	return route.curve.get_baked_length() if route != null and route.curve != null else 0.0


## Sail for [param delta] seconds at [member speed].
func advance(delta: float) -> void:
	progress += speed * delta


func _show_progress() -> void:
	var length := get_route_length()
	if length <= 0.0 or not route.is_inside_tree():
		return
	var offset := fposmod(progress, length)
	var point := route.to_global(route.curve.sample_baked(offset, true))
	var ahead := route.to_global(route.curve.sample_baked(fposmod(offset + 0.05, length), true))
	global_position = point
	if point.distance_squared_to(ahead) > 0.000001:
		look_at(ahead)
	if visual != null:
		var phase := TAU * offset / length
		visual.position.y = sin(phase * 6.0) * 0.08
		visual.rotation.z = cos(phase * 4.0) * deg_to_rad(2.0)


func _get_configuration_warnings() -> PackedStringArray:
	var warnings := PackedStringArray()
	if visual == null:
		warnings.append("Assign Visual in the Inspector.")
	if sailing == null:
		warnings.append("Assign Sailing in the Inspector.")
	return warnings
