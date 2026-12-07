@tool
class_name DemoBoatSailing
extends Node
## Advances an assigned boat in physics ticks. Stopping this node leaves the boat's presentation available.

## The boat to sail.
@export var boat: DemoBoat:
	set(value):
		boat = value
		update_configuration_warnings()


func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint() or boat == null:
		return
	boat.advance(delta)


func _get_configuration_warnings() -> PackedStringArray:
	return PackedStringArray(["Assign Boat in the Inspector."]) if boat == null else PackedStringArray()
