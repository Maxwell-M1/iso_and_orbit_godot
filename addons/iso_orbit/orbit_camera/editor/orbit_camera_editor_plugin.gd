@tool
extends EditorPlugin
## The editor part of the orbit camera: the framing editor in the Inspector of an [OrbitCameraRig].

const FramingInspectorPlugin := preload("framing_inspector_plugin.gd")

var _inspector_plugin: EditorInspectorPlugin


func _enter_tree() -> void:
	_inspector_plugin = FramingInspectorPlugin.new(get_undo_redo())
	add_inspector_plugin(_inspector_plugin)


func _exit_tree() -> void:
	remove_inspector_plugin(_inspector_plugin)
	_inspector_plugin = null
