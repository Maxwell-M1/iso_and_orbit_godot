@tool
extends EditorPlugin
## The editor part of the debug panels: a preview of a [DebugPanelLayout] at the top of its Inspector, and the previews
## of the [DebugPanel]s drawn again after every edit, undo and redo. A layout's rows and cells are resources of their
## own, edited in inspectors of their own: an edit of one of them reaches no panel by itself, and the Inspector does
## not report it either, so the previews follow the history of edits.

const LayoutInspectorPlugin := preload("layout_inspector_plugin.gd")

var _inspector_plugin: EditorInspectorPlugin


func _enter_tree() -> void:
	_inspector_plugin = LayoutInspectorPlugin.new()
	add_inspector_plugin(_inspector_plugin)
	# A new edit changes the history; an undo or a redo changes its version.
	get_undo_redo().history_changed.connect(_on_edited)
	get_undo_redo().version_changed.connect(_on_edited)


func _exit_tree() -> void:
	get_undo_redo().history_changed.disconnect(_on_edited)
	get_undo_redo().version_changed.disconnect(_on_edited)
	remove_inspector_plugin(_inspector_plugin)
	_inspector_plugin = null


# Any edit may change a layout or a style that a panel shows: every preview is drawn again, which takes no time.
func _on_edited() -> void:
	get_tree().call_group(DebugPanel.PREVIEW_GROUP, &"preview")
