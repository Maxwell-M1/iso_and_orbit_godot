@tool
extends EditorInspectorPlugin
## Puts a preview of a [DebugPanelLayout] at the top of its Inspector: a [DebugPanel] that shows the layout with the
## samples of its values in the shared style, scrolled sideways when it is wider than the Inspector.

## The tallest the preview gets before it scrolls, in pixels at the editor's scale of 1.
const MAX_HEIGHT := 400.0


func _can_handle(object: Object) -> bool:
	return object is DebugPanelLayout


func _parse_begin(object: Object) -> void:
	var frame := ScrollContainer.new()
	var panel := DebugPanel.new()
	# The wheel over the preview scrolls the Inspector.
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.layout = object as DebugPanelLayout
	var scale := EditorInterface.get_editor_scale()
	panel.minimum_size_changed.connect(func() -> void:
			frame.custom_minimum_size.y = minf(panel.get_combined_minimum_size().y + 12.0 * scale, MAX_HEIGHT * scale))
	frame.add_child(panel)
	add_custom_control(frame)
