@tool
class_name ActionPrompt
extends Control
## One offered action, with its key and translated text. The key of [member action] or a click confirms the source
## ([signal confirmed]); the game decides what that source does. The game goes on while the offer is visible.

## The player has confirmed the action offered by [param source].
signal confirmed(source: Node)

## The input action that confirms; its key is shown next to the offer.
@export var action := &"interact":
	set(value):
		action = value
		update_configuration_warnings()
## Whether the prompt is shown and accepts [member action]. Turning it off hides the prompt without forgetting the
## active offer, so turning it back on while still in range shows the offer immediately.
@export var enabled := true:
	set(value):
		if enabled == value:
			return
		enabled = value
		if Engine.is_editor_hint() or not is_node_ready():
			return
		if not enabled:
			hide()
		elif get_offer() != null:
			refresh()
			show()

var _source: Node
var _text := ""
var _arguments: Array[String] = []

@onready var _key: Label = %Key
@onready var _button: Button = %Button


func _ready() -> void:
	if Engine.is_editor_hint():
		return
	add_to_group(ActionTexts.GROUP)
	# The key is named by the keyboard, and the text is composed of two translations: neither is translated as a whole.
	_key.auto_translate_mode = AUTO_TRANSLATE_MODE_DISABLED
	_button.auto_translate_mode = AUTO_TRANSLATE_MODE_DISABLED
	_button.pressed.connect(_on_pressed)
	hide()
	if not InputMap.has_action(action):
		push_error("ActionPrompt: input action \"%s\" is missing in Project Settings > Input Map." % action)


func _shortcut_input(event: InputEvent) -> void:
	if Engine.is_editor_hint():
		return
	# Not a shortcut of the button: that one wants exactly the modifiers of the action, and the key must work with Shift
	# held too (the hero sprints onto the pad).
	# A missing action is reported once at the start and then not read: the engine would report it at every event.
	if enabled and is_visible_in_tree() and get_offer() != null and InputMap.has_action(action) \
			and event.is_action_pressed(action):
		get_viewport().set_input_as_handled()
		_on_pressed()


## Offer the action of [param source]. The [param text] template and every item of [param arguments] are translated
## separately, also when the language changes while the offer is visible.
func show_for(source: Node, text: String, arguments: Array[String] = []) -> void:
	_source = source
	_text = text
	_arguments = arguments.duplicate()
	refresh()
	if enabled:
		show()
	else:
		hide()


## Hide the offer if it belongs to [param source].
func hide_for(source: Node) -> void:
	if source == _source:
		dismiss()


## Hide the offer.
func dismiss() -> void:
	_source = null
	_text = ""
	_arguments.clear()
	hide()


## The source of the offered action, or [code]null[/code] when no live source is offered.
func get_offer() -> Node:
	return _source if is_instance_valid(_source) else null


func _notification(what: int) -> void:
	if Engine.is_editor_hint():
		return
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		refresh()


## Update the offered key and text after the bindings or language change.
func refresh() -> void:
	_key.text = InputNames.of_action(action)
	if get_offer() != null:
		_update_text()


func _on_pressed() -> void:
	if enabled and get_offer() != null:
		confirmed.emit(_source)


func _update_text() -> void:
	var arguments: Array[String] = []
	for argument: String in _arguments:
		arguments.append(tr(argument))
	_button.text = tr(_text) if arguments.is_empty() else tr(_text) % arguments


func _get_configuration_warnings() -> PackedStringArray:
	var warnings := PackedStringArray()
	# Project settings, not InputMap: in the editor InputMap holds only the editor's own actions.
	if action != &"" and not ProjectSettings.has_setting("input/" + action):
		warnings.append("Add input action '%s' in Project Settings > Input Map." % action)
	return warnings
