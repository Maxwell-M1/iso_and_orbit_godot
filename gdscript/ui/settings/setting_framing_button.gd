class_name SettingFramingButton
extends OptionButton
## A drop-down list of the camera's framing profiles, bound to the setting [constant GameSettings.CAMERA_FRAMING]: the
## camera's own settings first, then every profile of [constant GameSettings.CAMERA_FRAMING_FOLDER] under its name
## (its resource name, or its file name without one). The list is read when the window is built.

## The item for the camera's own settings, without a profile.
const OWN_SETTINGS := "Standard"


func _ready() -> void:
	add_item(OWN_SETTINGS)
	set_item_metadata(0, "")
	for file_name: String in GameSettings.get_camera_framings():
		var framing := GameSettings.load_camera_framing(file_name)
		if framing == null:
			push_warning("SettingFramingButton: %s is not a framing profile." % (
					GameSettings.CAMERA_FRAMING_FOLDER + file_name))
			continue
		add_item(framing.resource_name if not framing.resource_name.is_empty() else file_name.get_basename())
		set_item_metadata(item_count - 1, file_name)
	_show(Settings.get_value(GameSettings.CAMERA_FRAMING))
	item_selected.connect(_on_item_selected)
	Settings.changed.connect(_on_setting_changed)


func _show(file_name: String) -> void:
	for index in item_count:
		if get_item_metadata(index) == file_name:
			select(index)
			return
	select(0)


func _on_item_selected(index: int) -> void:
	Settings.set_value(GameSettings.CAMERA_FRAMING, get_item_metadata(index))


func _on_setting_changed(changed_key: StringName, value: Variant) -> void:
	if changed_key == GameSettings.CAMERA_FRAMING:
		_show(value)
