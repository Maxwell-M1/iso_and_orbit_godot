@tool
class_name CursorBinding
extends Resource
## Maps one [enum Input.CursorShape] slot to a reusable [CursorStyle] inside [CursorController].

## Hardware cursor shape slot overridden with [member style].
@export var shape: Input.CursorShape = Input.CURSOR_POINTING_HAND:
	set(value):
		if shape == value:
			return
		shape = value
		emit_changed()
## Static or animated cursor style registered for [member shape].
@export var style: CursorStyle:
	set(value):
		if style == value:
			return
		if style != null and style.changed.is_connected(_on_style_changed):
			style.changed.disconnect(_on_style_changed)
		style = value
		if style != null and not style.changed.is_connected(_on_style_changed):
			style.changed.connect(_on_style_changed)
		emit_changed()


func _on_style_changed() -> void:
	emit_changed()
