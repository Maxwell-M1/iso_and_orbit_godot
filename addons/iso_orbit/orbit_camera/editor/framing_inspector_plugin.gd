@tool
extends EditorInspectorPlugin
## Puts the framing editor into the Inspector of an [OrbitCameraRig], above its framing property.

const FramingPanel := preload("framing_panel.gd")

var _undo_redo: EditorUndoRedoManager


func _init(undo_redo: EditorUndoRedoManager) -> void:
	_undo_redo = undo_redo


func _can_handle(object: Object) -> bool:
	return object is OrbitCameraRig


func _parse_property(object: Object, _type: Variant.Type, name: String, _hint_type: PropertyHint,
		_hint_string: String, _usage_flags: int, _wide: bool) -> bool:
	if name == "framing":
		var panel := FramingPanel.new()
		panel.setup(object as OrbitCameraRig, _undo_redo, EditorInterface.get_editor_scale())
		add_custom_control(panel)
	# The property's own editor stays: the profile is assigned there.
	return false
