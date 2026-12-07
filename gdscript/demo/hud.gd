@tool
extends CanvasLayer
## The controls hint and the character's speed (with remaining path distance when running to a clicked point). The
## settings (F10) decide what to show.

## The hero whose character and mover the HUD reads: the speed and, while running to a clicked point, the distance
## left. Optional: [member character] alone still shows speed.
@export var hero: PlayableHero:
	set(value):
		hero = value
		update_configuration_warnings()

@export var character: GroundCharacter:
	set(value):
		character = value
		update_configuration_warnings()

@onready var _speed_label: Label = %SpeedLabel
var _active_character: GroundCharacter
var _mover: NavigationMover


func _ready() -> void:
	if Engine.is_editor_hint():
		return
	# The text is composed of a translation and a number; it cannot be translated as a whole.
	_speed_label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_active_character = hero.character if hero != null and hero.character != null else character
	_mover = hero.mover if hero != null else null


func _process(_delta: float) -> void:
	if Engine.is_editor_hint() or _active_character == null:
		return
	if _speed_label.is_visible_in_tree():
		var speed := _active_character.get_move_speed()
		if _mover != null and _mover.has_destination():
			_speed_label.text = tr("Speed: %.1f m/s · %.1f m") % [speed, _mover.get_distance_left()]
		else:
			_speed_label.text = tr("Speed: %.1f m/s") % speed


func _get_configuration_warnings() -> PackedStringArray:
	var warnings := PackedStringArray()
	if character == null and (hero == null or hero.character == null):
		warnings.append("Assign Hero or Character in the Inspector.")
	return warnings
