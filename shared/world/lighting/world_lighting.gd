@tool
@icon("res://icon.svg")
class_name WorldLighting
extends Node3D
## The authored lighting of a playable level. The game can apply image preferences through these references;
## the level itself stays independent of the settings service and the interface.

## The level's sky, ambient light, fog and post-processing preset.
@export var world_environment: WorldEnvironment:
	set(value):
		world_environment = value
		update_configuration_warnings()

## The sun controlled by image preferences. Optional for a level without sunlight.
@export var sun: DirectionalLight3D:
	set(value):
		sun = value
		update_configuration_warnings()


func _get_configuration_warnings() -> PackedStringArray:
	var warnings := PackedStringArray()
	if world_environment == null or world_environment.environment == null:
		warnings.append("Assign the level's WorldEnvironment with an Environment preset.")
	elif not is_ancestor_of(world_environment):
		warnings.append("World Environment must belong to this level.")
	if sun != null and not is_ancestor_of(sun):
		warnings.append("Sun must belong to this level.")
	return warnings
