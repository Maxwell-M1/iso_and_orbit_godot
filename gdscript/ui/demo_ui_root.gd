@tool
class_name DemoUiRoot
extends UiRoot
## Supplies the demo settings window with the persistent update checker, applies its opt-in setting and remembers
## the window's selected tab and scroll positions while the game runs.

@export var update_checker: UpdateChecker:
	set(value):
		update_checker = value
		update_configuration_warnings()

var _settings_view_state: Dictionary = {}


func _ready() -> void:
	if Engine.is_editor_hint():
		return
	super._ready()
	assert(update_checker != null, "DemoUiRoot: assign the UpdateChecker node.")
	screen_opened.connect(_on_screen_opened)
	screen_closed.connect(_on_screen_closed)
	Settings.changed.connect(_on_setting_changed)
	if Settings.get_value(GameSettings.AUTO_UPDATE_CHECK):
		update_checker.check_for_updates()


func _on_screen_opened(screen: UiScreen) -> void:
	if Engine.is_editor_hint():
		return
	if screen is DemoSettingsScreen:
		var window := screen as DemoSettingsScreen
		window.setup_updates(update_checker)
		window.restore_view_state(_settings_view_state)


func _on_screen_closed(screen: UiScreen) -> void:
	if Engine.is_editor_hint():
		return
	if screen is DemoSettingsScreen:
		_settings_view_state = (screen as DemoSettingsScreen).get_view_state()


func _on_setting_changed(key: StringName, value: Variant) -> void:
	if Engine.is_editor_hint():
		return
	if key == GameSettings.AUTO_UPDATE_CHECK and value:
		update_checker.check_for_updates()


func _get_configuration_warnings() -> PackedStringArray:
	var warnings := super._get_configuration_warnings()
	if update_checker == null:
		warnings.append("Assign the demo's UpdateChecker node.")
	return warnings
