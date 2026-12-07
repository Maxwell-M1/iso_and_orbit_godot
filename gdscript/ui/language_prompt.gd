@tool
class_name LanguagePrompt
extends CanvasLayer
## First-run interface language selector that can be dropped into any scene.
##
## With [member auto_show] enabled (the default), the prompt opens automatically when
## [constant GameSettings.LANGUAGE_CHOSEN] is still false. Scenes that gate their own startup sequence
## (such as [DemoBoot] or [DemoNetLauncher]) can disable [member auto_show], call [method prompt_if_needed], and wait
## for [signal completed].

## Emitted once the player chooses a language and the setting has been applied.
signal completed(locale: String)

## Whether this scene asks for an interface language on first launch.
@export var enabled := true
## Automatically open on [method _ready] when a language has not been chosen yet.
## Turn off when the host scene gates its own startup sequence via [method prompt_if_needed].
@export var auto_show := true
## Pause the scene tree while the prompt is open, restoring the previous pause state on close.
@export var pause_tree := true
## Remember the choice: mark [constant GameSettings.LANGUAGE_CHOSEN] in [GameSettings] and save the settings. Off: the
## chosen language is still applied, but it is not marked as chosen and the settings are not saved, so the prompt
## opens again at the next start.
@export var remember_choice := true
## Pre-focus the language matching the operating system locale (Windows, macOS, Linux).
@export var highlight_system_locale := true

@export_group("Nodes")
## Full-screen overlay container shown while the prompt is open.
@export var backdrop: Control:
	set(value):
		backdrop = value
		update_configuration_warnings()
## Vertical container populated with one button per available language.
@export var languages_container: VBoxContainer:
	set(value):
		languages_container = value
		update_configuration_warnings()

var _open := false
var _paused_by_prompt := false
var _focus_before: Control


func _init() -> void:
	if not Engine.is_editor_hint():
		process_mode = Node.PROCESS_MODE_ALWAYS


func _ready() -> void:
	if Engine.is_editor_hint():
		return
	if backdrop != null:
		backdrop.visible = false
	if auto_show:
		prompt_if_needed()


func _exit_tree() -> void:
	if Engine.is_editor_hint():
		return
	if _paused_by_prompt:
		_paused_by_prompt = false
		var tree := get_tree() if is_inside_tree() else null
		if tree != null:
			tree.paused = false


func _input(event: InputEvent) -> void:
	if Engine.is_editor_hint() or not _open:
		return
	if (InputMap.has_action(&"toggle_settings") and event.is_action_pressed(&"toggle_settings")) \
			or (InputMap.has_action(&"ui_cancel") and event.is_action_pressed(&"ui_cancel")):
		var viewport := get_viewport()
		if viewport != null:
			viewport.set_input_as_handled()


## Whether the player still needs to choose a language ([constant GameSettings.LANGUAGE_CHOSEN] is false).
static func needs_choice() -> bool:
	var settings := _get_settings()
	return not bool(settings.get_value(GameSettings.LANGUAGE_CHOSEN)) if settings != null else true


## Maps the OS locale (or [param raw_locale]) onto one of [param available] across Windows, macOS and Linux.
static func detect_system_locale(available: PackedStringArray, fallback := "en", raw_locale := "") -> String:
	var raw := (raw_locale if not raw_locale.is_empty() else OS.get_locale()).strip_edges()
	var normalized := raw.split(".")[0].split("@")[0].replace("-", "_")
	var lower := normalized.to_lower()
	var default_locale := fallback
	if not fallback in available and not available.is_empty():
		default_locale = available[0]
	if lower.is_empty() or lower == "c" or lower == "posix":
		return default_locale
	for locale: String in available:
		if locale.to_lower() == lower:
			return locale
	if lower.begins_with("zh_hans") or lower == "zh":
		for locale: String in available:
			if locale.to_lower() == "zh_cn":
				return locale
	var base := lower.split("_")[0]
	for locale: String in available:
		if locale.to_lower() == base:
			return locale
	for locale: String in available:
		if locale.to_lower().begins_with(base + "_"):
			return locale
	return default_locale


## Whether the first-run language prompt is currently visible.
func is_open() -> bool:
	return _open


## Opens the prompt, unless it is open already, when [member enabled] and [method needs_choice] hold. Returns
## [code]true[/code] if the prompt is open after the call, [code]false[/code] if it is not needed or its nodes are
## missing.
func prompt_if_needed() -> bool:
	if not enabled or not needs_choice() or not _has_nodes():
		return false
	if not _open:
		show_prompt()
	return true


## Opens the prompt immediately regardless of [member enabled] or [constant GameSettings.LANGUAGE_CHOSEN].
func show_prompt() -> void:
	if not _has_nodes():
		return
	_build_buttons()
	var viewport := get_viewport() if is_inside_tree() else null
	_focus_before = viewport.gui_get_focus_owner() if viewport != null else null
	if viewport != null:
		viewport.gui_release_focus()
	_open = true
	backdrop.visible = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var tree := get_tree() if is_inside_tree() else null
	if pause_tree and tree != null and not tree.paused:
		tree.paused = true
		_paused_by_prompt = true
	var locales := GameSettings.get_locales()
	var settings := _get_settings()
	var current_locale: String = str(settings.get_value(GameSettings.LANGUAGE)) \
			if settings != null else TranslationServer.get_locale()
	var preferred := detect_system_locale(locales, current_locale) if highlight_system_locale else current_locale
	_focus_locale(preferred)


## Applies [param locale], persists settings when [member remember_choice], closes the prompt and emits
## [signal completed].
func choose(locale: String) -> void:
	if not _open:
		return
	var settings := _get_settings()
	if settings != null:
		if remember_choice:
			settings.set_value(GameSettings.LANGUAGE_CHOSEN, true)
		settings.set_value(GameSettings.LANGUAGE, locale)
		if remember_choice:
			settings.save()
	else:
		TranslationServer.set_locale(locale)
	_open = false
	if backdrop != null:
		backdrop.visible = false
	if _paused_by_prompt:
		_paused_by_prompt = false
		var tree := get_tree() if is_inside_tree() else null
		if tree != null:
			tree.paused = false
	if is_instance_valid(_focus_before) and _focus_before.is_visible_in_tree():
		_focus_before.grab_focus()
	_focus_before = null
	completed.emit(locale)


## Returns the language buttons generated in [member languages_container].
func get_language_buttons() -> Array[Button]:
	var buttons: Array[Button] = []
	if languages_container == null:
		return buttons
	for child: Node in languages_container.get_children():
		if child is Button and not child.is_queued_for_deletion():
			buttons.append(child as Button)
	return buttons


func _build_buttons() -> void:
	for child: Node in languages_container.get_children():
		languages_container.remove_child(child)
		child.queue_free()
	for locale: String in GameSettings.get_locales():
		var button := Button.new()
		button.auto_translate_mode = AUTO_TRANSLATE_MODE_DISABLED
		button.text = GameSettings.get_native_locale_name(locale)
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.set_meta(&"locale", locale)
		button.pressed.connect(choose.bind(locale))
		languages_container.add_child(button)


func _focus_locale(target_locale: String) -> void:
	var target: Button
	var buttons := get_language_buttons()
	for button: Button in buttons:
		if button.get_meta(&"locale", "") == target_locale:
			target = button
			break
	if target == null and not buttons.is_empty():
		target = buttons[0]
	if target != null and target.is_inside_tree():
		target.grab_focus()
		target.grab_focus.call_deferred()


func _has_nodes() -> bool:
	return backdrop != null and languages_container != null


static func _get_settings() -> GameSettings:
	var loop := Engine.get_main_loop() as SceneTree
	if loop == null or loop.root == null:
		return null
	return loop.root.get_node_or_null(^"Settings") as GameSettings


func _get_configuration_warnings() -> PackedStringArray:
	var warnings := PackedStringArray()
	if not _has_nodes():
		warnings.append("Assign Backdrop and Languages Container in the Inspector.")
	return warnings
