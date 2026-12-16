@tool
class_name CursorController
extends Node
## Registers DPI-aware static and animated custom hardware cursors onto [enum Input.CursorShape] slots.
##
## Add one [CursorController] to a gameplay or UI scene and populate [member bindings] with [CursorBinding] entries
## mapping each desired [enum Input.CursorShape] to a [CursorStyle]. Static styles (1 frame) are baked and applied
## once; multi-frame styles tick in [method _process] only while their [enum Input.CursorShape] is active and call
## [method Input.set_custom_mouse_cursor] only when the frame index changes. Cursors follow the display scale
## ([member scale_with_dpi]); on Windows, which does not tell about a change of it, the controller checks it
## every [constant DPI_CHECK_INTERVAL] seconds.
##
## Decoupled from all gameplay systems: any node or UI control activates a custom cursor simply by setting its standard
## [enum Input.CursorShape] (for example via [method Input.set_default_cursor_shape] or
## [member Control.mouse_default_cursor_shape]). When the game captures the mouse, [method pin_cursor] can show
## the same style at a viewport position until [method unpin_cursor].

## Group joined at runtime by live controllers so teardown only clears shapes when no other controller owns them.
const GROUP := &"iso_orbit_cursor_controllers"
const MIN_USER_SCALE := 0.5
## How often, in seconds, the controller checks the display scale on Windows: a window moved to a screen with
## another scale, or a scale changed in the system settings, rebakes the cursors.
const DPI_CHECK_INTERVAL := 0.5
const MAX_USER_SCALE := 2.5

## Whether custom cursor bindings are active. Turning this off restores all bound shapes to system defaults.
@export var enabled := true:
	set(value):
		if enabled == value:
			return
		enabled = value
		if not Engine.is_editor_hint() and is_inside_tree():
			if enabled:
				rebuild_cursors()
			else:
				_restore_registered_shapes()
				set_process(false)
## Typed list of [enum Input.CursorShape] to [CursorStyle] bindings managed by this controller.
@export var bindings: Array[CursorBinding] = []:
	set(value):
		_disconnect_bindings()
		bindings = value
		if is_inside_tree():
			_connect_bindings()
		update_configuration_warnings()
		if not Engine.is_editor_hint() and is_inside_tree():
			rebuild_cursors()
## User cursor size multiplier (1.0 uses each style's [member CursorStyle.base_size]).
@export_range(0.5, 2.5, 0.05, "suffix:x") var cursor_scale := 1.0:
	set(value):
		var clamped := clampf(value, MIN_USER_SCALE, MAX_USER_SCALE)
		if is_equal_approx(cursor_scale, clamped):
			return
		cursor_scale = clamped
		if not Engine.is_editor_hint() and is_inside_tree() and enabled:
			rebuild_cursors()
## Scale cursors with the display scale of the window's screen ([method resolve_dpi_scale]). macOS sizes custom
## cursors in points and scales them itself, so no extra factor is applied there.
@export var scale_with_dpi := true:
	set(value):
		if scale_with_dpi == value:
			return
		scale_with_dpi = value
		if not Engine.is_editor_hint() and is_inside_tree() and enabled:
			rebuild_cursors()

## Optional override for the active cursor shape (negative reads [method Input.get_current_cursor_shape]).
## Useful in headless environments where the display server always reports [constant Input.CURSOR_ARROW].
var active_shape_override: int = -1

var _baked := {}
var _registered_shapes: Array[Input.CursorShape] = []
var _anim_shape: int = -1
var _anim_elapsed := 0.0
var _anim_frame: int = -1
var _applied_frame_count := 0
var _animated := false
var _pinned_shape := -1
var _pointer: Sprite2D
# The display scale the cursors were baked at, and the time since the last check of it.
var _baked_dpi_scale := 1.0
var _dpi_check_elapsed := 0.0


# Bindings and cursors on every entry, as _exit_tree lets go of them on every exit: a controller moved to another
# parent keeps working.
func _enter_tree() -> void:
	_connect_bindings()
	if Engine.is_editor_hint():
		update_configuration_warnings()
		return
	add_to_group(GROUP)
	if enabled:
		rebuild_cursors()


func _ready() -> void:
	if Engine.is_editor_hint():
		set_process(false)
		update_configuration_warnings()
		return
	# READY turns _process on; only animated cursors and the check of the display scale need it.
	_update_processing()


func _exit_tree() -> void:
	_disconnect_bindings()
	if Engine.is_editor_hint():
		return
	unpin_cursor()
	var owned_elsewhere := {}
	var tree := get_tree()
	if tree != null:
		for other in tree.get_nodes_in_group(GROUP):
			if other != self and other.is_inside_tree() and other.has_method(&"get_registered_shapes"):
				for shape: Input.CursorShape in other.call(&"get_registered_shapes"):
					owned_elsewhere[shape] = true
	for shape in _registered_shapes:
		if not owned_elsewhere.has(shape):
			Input.set_custom_mouse_cursor(null, shape)
	_baked.clear()
	_registered_shapes.clear()
	_reset_animation_state()


func _notification(what: int) -> void:
	if Engine.is_editor_hint() or not enabled or not is_inside_tree():
		return
	if what == NOTIFICATION_WM_DPI_CHANGE:
		rebuild_cursors()
	elif what == NOTIFICATION_WM_MOUSE_ENTER and not _registered_shapes.is_empty():
		# Godot sets the arrow after this notification. The first motion may be handled before the GUI sees it.
		# Let the window resolve the current control or default shape once the reset has finished.
		get_window().update_mouse_cursor_state.call_deferred()


func _process(delta: float) -> void:
	if Engine.is_editor_hint() or not enabled:
		return
	if _checks_dpi():
		_dpi_check_elapsed += delta
		if _dpi_check_elapsed >= DPI_CHECK_INTERVAL:
			_dpi_check_elapsed = 0.0
			if not is_equal_approx(get_effective_dpi_scale(), _baked_dpi_scale):
				rebuild_cursors()
				return
	if _animated:
		step_animation(delta, get_active_cursor_shape())


## The display scale applied to cursor sizes on [param platform_name] ([method OS.get_name] when empty), taken from
## [param screen_scale], or, when it is not positive, from the screen of the main window:
## - Windows: the screen's DPI over 96, the scale the system uses (150% gives 1.5);
## - macOS: 1, because the system sizes custom cursors in points and scales them itself;
## - elsewhere: [method DisplayServer.screen_get_scale], which Wayland, Android and the web report and X11 gives as 1.
static func resolve_dpi_scale(use_dpi := true, platform_name := "", screen_scale := -1.0) -> float:
	if not use_dpi:
		return 1.0
	var resolved_platform := platform_name if not platform_name.is_empty() else OS.get_name()
	if resolved_platform == "macOS":
		return 1.0
	var resolved_scale := screen_scale
	if resolved_scale <= 0.0:
		resolved_scale = DisplayServer.screen_get_dpi() / 96.0 if resolved_platform == "Windows" \
				else DisplayServer.screen_get_scale()
	return resolved_scale if resolved_scale > 0.0 else 1.0


## Effective DPI multiplier currently used by this controller.
func get_effective_dpi_scale() -> float:
	return resolve_dpi_scale(scale_with_dpi)


## Animation follows the pinned shape during capture, otherwise the override or current hardware cursor.
func get_active_cursor_shape() -> Input.CursorShape:
	if _pinned_shape >= 0:
		return _pinned_shape as Input.CursorShape
	if active_shape_override >= 0:
		return active_shape_override as Input.CursorShape
	return Input.get_current_cursor_shape()


## Viewport positions where the whole cursor fits, measured at its hotspot. Empty for an unbound shape.
func get_cursor_bounds(shape: Input.CursorShape) -> Rect2:
	if not _baked.has(shape):
		return Rect2()
	var entry: Dictionary = _baked[shape]
	var scale := _pointer.scale if _pinned_shape == shape else _pointer_scale()
	var area := get_viewport().get_visible_rect()
	return Rect2(area.position + Vector2(entry.hotspot) * scale, area.size - Vector2(entry.size) * scale)


## Draw a bound cursor with its hotspot at [param point] in viewport coordinates. Repeating this for the
## same shape only moves the sprite. The caller controls mouse capture. The sprite cannot intercept input.
func pin_cursor(shape: Input.CursorShape, point: Vector2) -> void:
	if _pinned_shape == shape:
		_pointer.position = point
		return
	if not _baked.has(shape):
		unpin_cursor()
		return
	if _pointer == null:
		var overlay := CanvasLayer.new()
		overlay.layer = 1024
		add_child(overlay, false, INTERNAL_MODE_BACK)
		_pointer = Sprite2D.new()
		_pointer.centered = false
		overlay.add_child(_pointer)
	if _pinned_shape < 0:
		get_viewport().size_changed.connect(_scale_pointer)
	_pinned_shape = shape
	_pointer.position = point
	_scale_pointer()
	var frame := _anim_frame if _anim_shape == shape else 0
	_draw_pointer(_baked[shape], frame)


## Remove the fixed image without changing the system pointer or its shape.
func unpin_cursor() -> void:
	if _pinned_shape < 0:
		return
	get_viewport().size_changed.disconnect(_scale_pointer)
	_pinned_shape = -1
	_pointer.texture = null


func _scale_pointer() -> void:
	_pointer.scale = _pointer_scale()


func _pointer_scale() -> Vector2:
	# AppKit sizes the native image and hotspot in points. Godot window coordinates use backing pixels.
	var pixels_per_point := DisplayServer.screen_get_max_scale() if OS.has_feature("macos") else 1.0
	return Vector2.ONE * pixels_per_point / get_viewport().get_screen_transform().get_scale()


func _draw_pointer(entry: Dictionary, frame: int) -> void:
	_pointer.offset = -Vector2(entry.hotspot)
	_pointer.texture = entry.frames[frame]


## Re-bakes all bound styles at the active scale and DPI, registers frame 0 for each shape, and resets animation state.
func rebuild_cursors() -> void:
	if Engine.is_editor_hint():
		return
	var previous_shapes := _registered_shapes.duplicate()
	_baked.clear()
	_registered_shapes.clear()
	_reset_animation_state()
	if not enabled:
		unpin_cursor()
		_clear_shapes(previous_shapes)
		_animated = false
		_update_processing()
		return
	_baked_dpi_scale = get_effective_dpi_scale()
	_dpi_check_elapsed = 0.0
	var effective_scale := maxf(cursor_scale, MIN_USER_SCALE) * _baked_dpi_scale
	for binding in bindings:
		if binding == null or binding.style == null:
			continue
		var baked := binding.style.bake(effective_scale)
		var baked_frames: Array = baked.frames
		if baked_frames.is_empty():
			continue
		var shape := binding.shape
		_baked[shape] = baked
		if not (shape in _registered_shapes):
			_registered_shapes.append(shape)
		_apply_frame(shape, baked, 0)
	for old_shape in previous_shapes:
		if not (old_shape in _registered_shapes):
			Input.set_custom_mouse_cursor(null, old_shape)
	if _pinned_shape >= 0 and not _baked.has(_pinned_shape):
		unpin_cursor()
	_animated = false
	for entry: Dictionary in _baked.values():
		if bool(entry.animated):
			_animated = true
			break
	_update_processing()


## Advances animation by [param delta] seconds for [param active_shape] and applies a frame only on index changes.
## Returns the active frame index, or [code]-1[/code] when [param active_shape] has no bound style.
func step_animation(delta: float, active_shape: Input.CursorShape) -> int:
	if not enabled or not _baked.has(active_shape):
		_reset_animation_state()
		return -1
	var entry: Dictionary = _baked[active_shape]
	if not bool(entry.animated):
		_reset_animation_state()
		return 0
	var shape_id := int(active_shape)
	if _anim_shape != shape_id:
		_anim_shape = shape_id
		_anim_elapsed = 0.0
		_anim_frame = 0
		_apply_frame(active_shape, entry, 0)
		return 0
	_anim_elapsed += maxf(delta, 0.0)
	var frame_count := (entry.frames as Array).size()
	var raw_index := int(floor(_anim_elapsed * float(entry.fps)))
	var next_frame := raw_index % frame_count if bool(entry.loop) else mini(raw_index, frame_count - 1)
	if next_frame != _anim_frame:
		_anim_frame = next_frame
		_apply_frame(active_shape, entry, next_frame)
	return _anim_frame


## The cursor shapes this controller has put its own cursors on.
func get_registered_shapes() -> Array[Input.CursorShape]:
	return _registered_shapes.duplicate()


## Cached baked entry for [param shape], or an empty dictionary when unbound.
func get_baked_cursor(shape: Input.CursorShape) -> Dictionary:
	return _baked.get(shape, {})


## Current animation frame index for the active animated shape, or [code]-1[/code] when inactive.
func get_current_frame_index() -> int:
	return _anim_frame


## Total number of frame applications issued to [method Input.set_custom_mouse_cursor] since creation.
func get_applied_frame_count() -> int:
	return _applied_frame_count


func _apply_frame(shape: Input.CursorShape, entry: Dictionary, frame_index: int) -> void:
	var baked_frames: Array = entry.frames
	if frame_index < 0 or frame_index >= baked_frames.size():
		return
	Input.set_custom_mouse_cursor(baked_frames[frame_index] as Texture2D, shape, entry.hotspot as Vector2)
	if _pinned_shape == shape:
		_draw_pointer(entry, frame_index)
	_applied_frame_count += 1


func _restore_registered_shapes() -> void:
	unpin_cursor()
	_clear_shapes(_registered_shapes)
	_registered_shapes.clear()
	_baked.clear()
	_reset_animation_state()


static func _clear_shapes(shapes: Array[Input.CursorShape]) -> void:
	for shape in shapes:
		Input.set_custom_mouse_cursor(null, shape)


# Processing runs only for an animated cursor or for the check of the display scale.
func _update_processing() -> void:
	set_process(enabled and (_animated or _checks_dpi()))


# Whether the display scale has to be checked here: on Windows, which does not tell about its change.
func _checks_dpi() -> bool:
	return scale_with_dpi and not _baked.is_empty() and OS.get_name() == "Windows"


func _reset_animation_state() -> void:
	_anim_shape = -1
	_anim_elapsed = 0.0
	_anim_frame = -1


func _connect_bindings() -> void:
	for binding in bindings:
		if binding != null and not binding.changed.is_connected(_on_binding_changed):
			binding.changed.connect(_on_binding_changed)


func _disconnect_bindings() -> void:
	for binding in bindings:
		if binding != null and binding.changed.is_connected(_on_binding_changed):
			binding.changed.disconnect(_on_binding_changed)


func _on_binding_changed() -> void:
	update_configuration_warnings()
	if not Engine.is_editor_hint() and is_inside_tree() and enabled:
		rebuild_cursors()


func _get_configuration_warnings() -> PackedStringArray:
	var warnings := PackedStringArray()
	if bindings.is_empty():
		warnings.append("Add at least one CursorBinding in the Inspector.")
		return warnings
	var seen_shapes := {}
	for index in bindings.size():
		var binding := bindings[index]
		if binding == null:
			warnings.append("Binding %d is empty." % index)
			continue
		if binding.style == null:
			warnings.append("Binding %d has no CursorStyle assigned." % index)
		elif binding.style.get_valid_frame_count() == 0:
			warnings.append("Binding %d references a CursorStyle with no valid frame textures." % index)
		elif binding.style.get_vram_compressed_frame_count() > 0:
			warnings.append(("Binding %d: its CursorStyle has VRAM-compressed frames; import cursor images as Lossless "
					+ "without mipmaps for crisp edges.") % index)
		if seen_shapes.has(binding.shape):
			warnings.append("Duplicate CursorBinding for cursor shape %d." % int(binding.shape))
		seen_shapes[binding.shape] = true
	return warnings
