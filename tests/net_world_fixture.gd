extends Node3D
## A networked object of the world checks: it notes the notifications it hears and what it saw when it became ready,
## and calls a hook from inside each spawn and despawn notification.

## The notifications of every such object, in order: [instance id, what, value]: "spawned" with the role,
## "despawning" with the reason, "changed" with the property's path, "role" with the role, "event" with
## [name, args].
static var journal := []
## Called as [code]hook.call(object, what)[/code] from inside each notification, [code]what[/code] being
## [code]&"spawned"[/code] or [code]&"despawning"[/code]; empty for none.
static var hook := Callable()

@export var on := false
@export var count := 0
## What [member on] was and where the object was when it became ready.
var on_at_ready := false
var position_at_ready := Vector3.INF


func _ready() -> void:
	on_at_ready = on
	position_at_ready = global_position


func net_spawned(role: int) -> void:
	journal.append([get_instance_id(), &"spawned", role])
	if hook.is_valid():
		hook.call(self, &"spawned")


func net_despawning(reason: StringName) -> void:
	journal.append([get_instance_id(), &"despawning", reason])
	if hook.is_valid():
		hook.call(self, &"despawning")


func net_changed(property_path: NodePath) -> void:
	journal.append([get_instance_id(), &"changed", property_path])


func net_role(role: int) -> void:
	journal.append([get_instance_id(), &"role", role])


func net_event(event_name: StringName, args: Array) -> void:
	journal.append([get_instance_id(), &"event", [event_name, args]])
