@tool
class_name UseZone
extends Area3D
## An area that offers an action to a body of [member user_group]. The game chooses which nearby offer to show and
## calls [method use] on confirmation; this area never reads input itself.

## A body allowed to use this area has entered it.
signal user_entered(body: Node3D)
## A body allowed to use this area has left it.
signal user_exited(body: Node3D)
## A body in this area has confirmed its action.
signal used

## The group by which the game finds the use areas of a level.
const GROUP := &"demo_use_zones"

## The offered text, translated by the game's prompt.
@export var text := ""
## The group of the bodies allowed to use this area.
@export var user_group := &"player"


func _enter_tree() -> void:
	if Engine.is_editor_hint():
		return
	add_to_group(GROUP)


func _ready() -> void:
	if Engine.is_editor_hint():
		return
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)


## Whether [param body] belongs to [member user_group] and stands in this area's world and shape now.
func has_user(body: Node3D) -> bool:
	return is_instance_valid(body) and body.is_inside_tree() and is_inside_tree() \
			and body.is_in_group(user_group) and body.get_world_3d() == get_world_3d() and overlaps_body(body)


## Confirm the action if [param body] can still use it; return whether it was used.
func use(body: Node3D) -> bool:
	if not has_user(body):
		return false
	used.emit()
	return true


func _on_body_entered(body: Node3D) -> void:
	if body.is_in_group(user_group):
		user_entered.emit(body)


func _on_body_exited(body: Node3D) -> void:
	if body.is_in_group(user_group):
		user_exited.emit(body)
