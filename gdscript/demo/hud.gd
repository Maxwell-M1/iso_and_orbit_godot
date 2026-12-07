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
@onready var _subtitles: SubtitleDisplay = $Subtitles
@onready var _indicators: Array[Control] = [$StaminaBar, $ActionPrompt, $DiscoveryToast]
var _active_character: GroundCharacter
var _mover: NavigationMover
var _subtitle_margin: float
var _subtitle_height: float


func _ready() -> void:
	if Engine.is_editor_hint():
		return
	# The text is composed of a translation and a number; it cannot be translated as a whole.
	_speed_label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_subtitle_margin = -_subtitles.offset_bottom
	_subtitle_height = _subtitles.size.y
	for indicator in _indicators:
		indicator.item_rect_changed.connect(_place_subtitles, CONNECT_DEFERRED)
		indicator.visibility_changed.connect(_place_subtitles, CONNECT_DEFERRED)
	_subtitles.visibility_changed.connect(_place_subtitles, CONNECT_DEFERRED)
	_subtitles.minimum_size_changed.connect(_place_subtitles, CONNECT_DEFERRED)
	get_viewport().size_changed.connect(_place_subtitles, CONNECT_DEFERRED)
	_active_character = hero.character if hero != null and hero.character != null else character
	_mover = hero.mover if hero != null else null


## Keep the caption near the lower edge, moving it above each occupied row that it reaches.
func _place_subtitles() -> void:
	if not _subtitles.is_visible_in_tree():
		return
	var height := maxf(_subtitle_height, _subtitles.get_combined_minimum_size().y)
	var panel := _subtitles.get_rect()
	panel.size.y = height
	panel.position.y = _subtitles.get_parent_area_size().y - _subtitle_margin - height
	var occupied: Array[Rect2] = []
	for indicator in _indicators:
		if indicator.is_visible_in_tree():
			occupied.append(indicator.get_rect().grow(8.0))
	occupied.sort_custom(func(a: Rect2, b: Rect2) -> bool: return a.position.y > b.position.y)
	for rect in occupied:
		if panel.intersects(rect):
			panel.position.y = rect.position.y - height
	_subtitles.position.y = panel.position.y
	_subtitles.size.y = height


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
