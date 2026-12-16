extends "res://tests/check_suite.gd"
## Camera: the follow (smooth, without going past the run, still for a run toward the camera, also after a turnaround
## on the run, not swung by the passing directions of a sharp turn, the same at any frame rate, within the speed limit,
## steady on the stairs, not fooled by a teleport) and its pauses (while RMB is held, after that until the stop or a new
## run, also after looking around on a run, and set_follow_paused), clicks that do not interrupt it, the cursor left in
## place while a press may still be a click and keeping its aim in a hold while the camera turns, rotation and zoom with
## the mouse (RMB pitch only with the setting), framing profiles, aligning the pitch and the height on the run, gliding
## up the stairs, the follow and its wait while time stands still, a turned hero.


func _checks() -> Array[Callable]:
	return [
		_check_no_script_cycles,
		_check_pan_key,
		_check_pan_cursor,
		_check_pan_modifier,
		_check_pan_wheel,
		_check_camera_pan,
		_check_disabled_pan,
		_check_pan_limits,
		_check_pan_height,
		_check_pan_mountain,
		_check_camera_follow,
		_check_camera_follow_toward,
		_check_camera_follow_reversal,
		_check_camera_follow_sharp_turn,
		_check_follow_after_stop,
		_check_follow_frame_rates,
		_check_follow_slow_without_smoothing,
		_check_sharp_turn_setup,
		_check_camera_follow_stairs,
		_check_camera_follow_pauses,
		_check_follow_through_clicks,
		_check_press_leaves_cursor,
		_check_camera_waits_after_rotate,
		_check_look_around_waits,
		_check_camera,
		_check_framing_profile,
		_check_camera_pitch_follow,
		_check_camera_zoom_follow,
		_check_height_follow,
		_check_follow_time_stopped,
		_check_wait_time_stopped,
		_check_turned_hero,
		_check_rotating_signal,
	]


func _check_no_script_cycles() -> void:
	var finder: GDScript = load("res://tests/debug_panels_checks.gd")
	var cycle: PackedStringArray = finder.find_cycle(finder.script_references("res://addons/iso_orbit/orbit_camera/"))
	_expect(cycle.is_empty(), "no cycle among camera scripts loaded at startup: %s" % " → ".join(cycle))


func _pan_modifier(pressed: bool) -> void:
	var event := InputMap.action_get_events(_rig.pan_modifier_action)[0].duplicate() as InputEventKey
	event.pressed = pressed
	Input.parse_input_event(event)


func _check_pan_key() -> void:
	print("\n== camera pan: hold C without a mouse button")
	await _teleport(Vector3.ZERO)
	_rig.snap()
	await _settle_camera()
	var point := _tree.root.get_visible_rect().size * Vector2(0.35, 0.57)
	_expect(not _rig.pan_require_button, "the demo starts with the keyboard gesture alone")
	var motion := Vector2(70, -24)
	_send_motion(point, Vector2.ZERO)
	await _frames(2)
	var anchor := _tree.root.get_mouse_position()
	_pan_modifier(true)
	_send_motion(point + motion, motion)
	await _ticks(2)
	var offset := _rig.get_pan_offset()
	_expect(_rig.is_panning() and not _rig.is_pan_ready() and _pan_cursor_at(anchor)
			and offset.rotated(_camera.global_rotation.y).is_equal_approx(motion * 0.025),
			"C alone pins the cursor and uses the first motion at normal pan speed")
	_send_button(MOUSE_BUTTON_LEFT, true, point)
	_send_button(MOUSE_BUTTON_LEFT, false, point)
	await _ticks(2)
	_expect(_rig.is_panning() and not _input.is_holding() and not _mover.is_moving(),
			"a left click during key pan neither ends the gesture nor commands movement")
	_pan_modifier(false)
	await _ticks(2)
	_expect(not _rig.is_panning() and not _pan_cursor_at(anchor) and _rig.can_recenter()
			and _rig.get_pan_offset().is_equal_approx(offset), "releasing C leaves the view in place")
	_rig.snap()
	_send_button(MOUSE_BUTTON_RIGHT, true, point)
	_pan_modifier(true)
	await _frames(2)
	_expect(_rig.is_rotating() and not _rig.is_panning(), "C cannot steal an active rotation")
	_send_button(MOUSE_BUTTON_RIGHT, false, point)
	await _frames(2)
	_expect(_rig.is_panning(), "holding C starts panning after rotation without another press")
	_hero.controls_enabled = false
	await _frames(2)
	_expect(not _rig.is_panning(), "the menu releases the pointer while C is held")
	_hero.controls_enabled = true
	await _frames(2)
	_expect(_rig.is_panning(), "closing the menu restores key pan")
	_pan_modifier(false)
	var field := LineEdit.new()
	_tree.root.add_child(field)
	field.grab_focus()
	_pan_modifier(true)
	await _frames(2)
	_expect(field.has_focus() and not _rig.is_panning(), "typing C does not capture the pointer")
	field.release_focus()
	await _frames(2)
	_expect(_rig.is_panning(), "releasing keyboard focus restores key pan")
	_rig.pan_require_button = true
	_expect(_rig.is_pan_ready() and not _rig.is_panning(), "requiring a button frees the pointer immediately")
	_rig.pan_require_button = false
	await _frames(2)
	_expect(_rig.is_panning(), "switching back uses the key that is already held")
	_pan_modifier(false)
	field.free()
	await _frames(2)
	_rig.snap()
	_rig.pan_return = OrbitCameraRig.PanReturn.ON_RELEASE
	_pan_modifier(true)
	_send_motion(point + motion, motion)
	await _ticks(2)
	_pan_modifier(false)
	await _ticks(35)
	_expect(not _rig.is_panning() and _rig.get_pan_offset().is_zero_approx(),
			"release mode returns to the hero when the key is released without a button")
	_rig.pan_return = OrbitCameraRig.PanReturn.ON_MOVEMENT
	var rig := OrbitCameraRig.new()
	rig.add_child(Camera3D.new())
	rig.pan_enabled = true
	rig.pan_action = &""
	rig.pan_drag_action = &""
	_expect(rig.pan_require_button and not rig._get_configuration_warnings().is_empty(),
			"standalone rigs still require the drag binding by default")
	rig.pan_require_button = false
	_expect(rig._get_configuration_warnings().is_empty() and rig.pan_drag_action not in rig._input_actions(),
			"a key-only rig needs no mouse binding for panning")
	rig.free()


func _check_pan_modifier() -> void:
	print("\n== camera pan: modifier across rotation, pauses and keyboard focus")
	_rig.pan_require_button = true
	await _teleport(Vector3.ZERO)
	_rig.snap()
	var bindings := InputMap.action_get_events(_rig.pan_modifier_action)
	_expect(bindings.size() == 1 and bindings[0] is InputEventKey and bindings[0].keycode == KEY_NONE
			and bindings[0].physical_keycode == KEY_C, "the demo binds the physical C key only")
	var point := _tree.root.get_visible_rect().size * 0.5
	var changes: Array[Vector2i] = []
	var record := func() -> void:
		changes.append(Vector2i(int(_rig.is_panning()), int(_rig.is_pan_ready())))
	_rig.pan_gesture_changed.connect(record)
	_pan_modifier(true)
	await _frames(2)
	_send_button(MOUSE_BUTTON_RIGHT, true, point)
	await _frames(2)
	_expect(_rig.is_rotating() and not _rig.is_pan_ready(), "RMB suspends the ready gesture")
	_send_button(MOUSE_BUTTON_RIGHT, false, point)
	await _frames(3)
	_expect(_rig.is_pan_ready() and changes == [Vector2i.DOWN, Vector2i.ZERO, Vector2i.DOWN]
			and _hero.interactable_pointer.is_suppressed(), "holding C restores the ready cursor once after rotation")
	changes.clear()
	_tree.paused = true
	var paused_ready := _rig.is_pan_ready()
	_tree.paused = false
	await _frames(2)
	_expect(not paused_ready and _rig.is_pan_ready() and changes == [Vector2i.ZERO, Vector2i.DOWN],
			"a local pause hides the ready cursor until the game resumes")
	_send_button(MOUSE_BUTTON_LEFT, true, point)
	_send_motion(point, Vector2(80, 0))
	await _ticks(3)
	_expect(_rig.is_panning() and _pan_cursor_at(point) and _rig.get_pan_offset().length() > 1.0
			and not _input.is_holding(), "C and LMB still drag after rotation without commanding a run")
	_send_button(MOUSE_BUTTON_LEFT, false, point)
	_pan_modifier(false)
	await _ticks(3)
	_expect(not _mover.is_moving(), "the release after rotation does not send the hero to the ground")
	_rig.pan_gesture_changed.disconnect(record)
	_rig.snap()
	_send_button(MOUSE_BUTTON_RIGHT, true, point)
	_pan_modifier(true)
	await _frames(2)
	_send_button(MOUSE_BUTTON_RIGHT, false, point)
	await _frames(2)
	_expect(_rig.is_pan_ready(), "C pressed during rotation is ready on RMB release")
	_hero.controls_enabled = false
	_expect(not _rig.is_pan_ready(), "a menu suspends readiness even with C held")
	_hero.controls_enabled = true
	await _frames(2)
	_expect(_rig.is_pan_ready(), "holding C through a menu restores readiness")
	_pan_modifier(false)
	await _frames(2)
	_hero.controls_enabled = false
	_pan_modifier(true)
	await _frames(2)
	_hero.controls_enabled = true
	await _frames(2)
	_expect(_rig.is_pan_ready(), "C pressed while controls were paused is ready on resume")
	var field := LineEdit.new()
	_tree.root.add_child(field)
	field.grab_focus()
	await _frames(2)
	_expect(not _rig.is_pan_ready() and not _hero.interactable_pointer.is_suppressed(),
			"keyboard focus releases the ready cursor while C is held")
	_pan_modifier(false)
	_pan_modifier(true)
	await _frames(2)
	_expect(field.has_focus() and not _rig.is_pan_ready(), "typing C in a text field does not arm a drag")
	field.release_focus()
	await _frames(2)
	_expect(_rig.is_pan_ready(), "releasing keyboard focus restores the held modifier")
	_send_button(MOUSE_BUTTON_LEFT, true, point)
	await _frames(2)
	var grabbed := _rig.is_panning()
	field.grab_focus()
	await _frames(2)
	_expect(grabbed and not _rig.is_panning() and not _pan_cursor_at(point),
			"taking keyboard focus ends the modified drag without a key event")
	_send_button(MOUSE_BUTTON_LEFT, false, point)
	_pan_modifier(false)
	field.free()
	await _frames(2)
	_rig.snap()
	_rig.pan_require_button = false


func _check_pan_wheel() -> void:
	print("\n== camera pan: zoom during all gestures")
	var point := _tree.root.get_visible_rect().size * 0.5
	var sharpness := _rig.zoom_sharpness
	var zoom := _rig.get_zoom()
	_rig.zoom_sharpness = 0.0
	await _zoom_to(0.5)
	var commands := [0]
	var count := func() -> void: commands[0] += 1
	_input.run_requested.connect(count)
	for button: MouseButton in [MOUSE_BUTTON_MIDDLE, MOUSE_BUTTON_LEFT, MOUSE_BUTTON_NONE]:
		_rig.pan_require_button = button == MOUSE_BUTTON_LEFT
		if button != MOUSE_BUTTON_MIDDLE:
			_pan_modifier(true)
		if button != MOUSE_BUTTON_NONE:
			_send_button(button, true, point)
		await _frames(2)
		commands[0] = 0
		Input.action_press(_input.move_forward_action)
		_send_button(MOUSE_BUTTON_RIGHT, true, point)
		await _ticks(4)
		_expect(_rig.is_panning() and not _rig.is_rotating(), "RMB cannot interrupt pan with button %d" % button)
		_expect(commands[0] == 0 and not _mover.is_moving(),
				"RMB and movement keys cannot start a run during pan with button %d" % button)
		_send_button(MOUSE_BUTTON_RIGHT, false, point)
		Input.action_release(_input.move_forward_action)
		await _frames(2)
		for wheel: MouseButton in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
			var step := -_rig.zoom_step if wheel == MOUSE_BUTTON_WHEEL_UP else _rig.zoom_step
			var before := _rig.get_zoom()
			_send_button(wheel, true, point)
			_send_button(wheel, false, point)
			await _frames(2)
			_expect(_rig.is_panning() and is_equal_approx(_rig.get_zoom(), before + step),
					"wheel %d during pan with button %d changes zoom from %.2f by %.2f, got %.2f" % [
							wheel, button, before, step, _rig.get_zoom()])
		if button != MOUSE_BUTTON_NONE:
			_send_button(button, false, point)
		if button != MOUSE_BUTTON_MIDDLE:
			_pan_modifier(false)
		await _frames(2)
	_input.run_requested.disconnect(count)
	_rig.zoom_sharpness = sharpness
	await _zoom_to(zoom)


# Inspect the displayed image, including its hotspot. The headless driver has no native pointer.
func _pan_cursor_at(point: Vector2) -> bool:
	var cursors := _main.get_node("CursorController") as CursorController
	var style := cursors.get_baked_cursor(Input.CURSOR_CAN_DROP)
	for layer in cursors.get_children(true):
		if layer is CanvasLayer and layer.visible:
			for sprite in layer.get_children(true):
				if sprite is Sprite2D and sprite.is_visible_in_tree() and sprite.texture == style.frames[0]:
					var hotspot: Vector2 = sprite.get_rect().position + Vector2(style.hotspot)
					var screen := _tree.root.get_screen_transform()
					var drawn: Transform2D = screen * sprite.get_global_transform_with_canvas()
					var scale := DisplayServer.screen_get_max_scale() if OS.has_feature("macos") else 1.0
					return (drawn * hotspot).distance_to(screen * point) <= 1.0 \
							and drawn.get_scale().is_equal_approx(Vector2.ONE * scale)
	return false


func _check_pan_cursor() -> void:
	print("\n== camera pan: fixed cursor and interrupted capture")
	_rig.pan_require_button = true
	await _teleport(Vector3.ZERO)
	_rig.snap()
	await _settle_camera()
	var point := _tree.root.get_visible_rect().size * Vector2(0.34, 0.62)
	_pan_modifier(true)
	await _ticks(1)
	_expect(_rig.is_pan_ready() and not _pan_cursor_at(point), "C alone leaves the pointer free")
	_send_button(MOUSE_BUTTON_LEFT, true, point)
	_send_motion(point + Vector2(185, 43), Vector2(185, 43))
	await _ticks(2)
	_expect(_pan_cursor_at(point) and _rig.get_pan_offset().length() > 1.0,
			"C and LMB keep the cursor hotspot at the press while the camera moves")
	_send_button(MOUSE_BUTTON_LEFT, false, point)
	await _ticks(1)
	_expect(_rig.is_pan_ready() and not _pan_cursor_at(point), "LMB release restores the movable ready cursor")
	_pan_modifier(false)
	await _ticks(1)
	_rig.pan_require_button = false
	var cursors := _main.get_node("CursorController") as CursorController
	cursors.pin_cursor(Input.CURSOR_HELP, point)
	_rig.recenter()
	_expect(cursors.get_active_cursor_shape() == Input.CURSOR_HELP, "recentering leaves other cursors alone")
	cursors.unpin_cursor()
	var second := _tree.root.get_visible_rect().size - point
	_send_button(MOUSE_BUTTON_MIDDLE, true, second)
	_send_motion(point, Vector2(-140, -40))
	await _ticks(2)
	_expect(_pan_cursor_at(second), "MMB uses its own press position")
	_rig.snap()
	_expect(not _rig.is_panning() and not _pan_cursor_at(second), "teleport releases the captured cursor")
	_send_button(MOUSE_BUTTON_MIDDLE, false, second)
	await _ticks(1)
	for interruption in [Node.NOTIFICATION_WM_WINDOW_FOCUS_OUT, Node.NOTIFICATION_PAUSED]:
		_send_button(MOUSE_BUTTON_MIDDLE, true, point)
		await _ticks(1)
		var grabbed := _pan_cursor_at(point)
		_rig.notification(interruption)
		_expect(grabbed and not _rig.is_panning() and not _pan_cursor_at(point),
				"interruption %d releases the image and the gesture" % interruption)
		_send_button(MOUSE_BUTTON_MIDDLE, false, point)
		await _ticks(1)


func _check_camera_pan() -> void:
	print("\n== camera pan: gestures, click ownership, return and cancellation")
	await _teleport(Vector3.ZERO)
	_rig.snap()
	await _settle_camera()
	var center := _tree.root.get_visible_rect().size * 0.5
	var button := _main.get_node("Hud/Recenter") as Button
	var move := Vector2(65, 32)
	var motion := _tree.root.get_final_transform().basis_xform(move)
	var start := _player.global_position
	_expect(_rig.pan_enabled and _rig.pan_bounds.shape is BoxShape3D and not button.visible,
			"the world uses its ground box and starts centred")
	_send_button(MOUSE_BUTTON_MIDDLE, true, center)
	_send_motion(center + move, motion)
	await _ticks(3)
	var offset := _rig.get_pan_offset()
	var screen_axes := offset.rotated(_camera.global_rotation.y)
	_expect(_rig.is_panning() and screen_axes.is_equal_approx(motion * 0.025)
			and not button.visible and _hero.interactable_pointer.is_suppressed(),
			"MMB moves the camera with the mouse on both axes, suppressing object clicks")
	_send_button(MOUSE_BUTTON_MIDDLE, false, center + move)
	await _ticks(35)
	_expect(not _rig.is_panning() and _rig.get_pan_offset().is_equal_approx(offset) and button.visible,
			"the offset stays put after release until movement")
	button.pressed.emit()
	await _ticks(7)
	_expect(not button.visible and _rig.get_pan_offset().length() < offset.length()
			and not _rig.get_pan_offset().is_zero_approx(), "the shortcut returns smoothly")
	_rig.pan_require_button = true
	_pan_modifier(true)
	await _ticks(1)
	_expect(_rig.is_pan_ready(), "C shows the ready cursor")
	_send_button(MOUSE_BUTTON_LEFT, true, center)
	await _ticks(3)
	var interrupted := _rig.get_pan_offset()
	await _ticks(25)
	_expect(_rig.is_panning() and interrupted.length() > 0.0 and _rig.get_pan_offset().is_equal_approx(interrupted)
			and not _input.is_holding(), "C and LMB grab mid-return without starting a held run")
	_send_motion(center + move, motion)
	await _ticks(2)
	_pan_modifier(false)
	await _ticks(1)
	_send_button(MOUSE_BUTTON_LEFT, false, center + move)
	await _ticks(3)
	_expect(not _rig.is_panning() and not _rig.is_pan_ready() and not _mover.is_moving()
			and _player.global_position.distance_to(start) < 0.01 and button.visible,
			"releasing C first ends the drag without moving the hero")
	var point := Vector3(3, 0, 3)
	var screen := _camera.unproject_position(point)
	_send_button(MOUSE_BUTTON_LEFT, true, screen)
	await _ticks(2)
	_send_button(MOUSE_BUTTON_LEFT, false, screen)
	await _ticks(6)
	_expect(_mover.get_destination().distance_to(point) < 0.05 and not button.visible,
			"click after pan picks the ground before movement recentres the view")
	await _ticks(35)
	_expect(_rig.get_pan_offset() == Vector2.ZERO, "the camera returns all the way on movement")
	await _teleport(Vector3.ZERO)
	_rig.snap()
	_rig.pan_return = OrbitCameraRig.PanReturn.ON_RELEASE
	_rig.pan_inverted = true
	_send_button(MOUSE_BUTTON_MIDDLE, true, center)
	_send_motion(center + move, motion)
	await _ticks(2)
	var inverted := _rig.get_pan_offset()
	_send_button(MOUSE_BUTTON_MIDDLE, false, center + move)
	await _ticks(6)
	_expect(inverted.dot(offset) < 0.0 and not button.visible and _rig.get_pan_offset().length() < inverted.length()
			and not _rig.get_pan_offset().is_zero_approx(), "inversion and immediate smooth return without a shortcut")
	await _ticks(35)
	_expect(_rig.get_pan_offset() == Vector2.ZERO, "release mode settles exactly at the hero")
	_rig.pan_inverted = false
	_rig.pan_return = OrbitCameraRig.PanReturn.ON_MOVEMENT
	_send_button(MOUSE_BUTTON_MIDDLE, true, center)
	_send_motion(center + move, motion)
	await _ticks(2)
	_rig.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	_expect(not _rig.is_panning(), "losing focus ends an unfinished drag")
	_send_button(MOUSE_BUTTON_MIDDLE, false, center)
	_rig.pan_enabled = false
	_send_button(MOUSE_BUTTON_MIDDLE, true, center)
	_send_motion(center + move, motion)
	await _ticks(2)
	_expect(not _rig.is_panning() and not button.visible and _rig.get_pan_offset() == Vector2.ZERO,
			"disabling pan clears the offset and ignores pan input")
	_send_button(MOUSE_BUTTON_MIDDLE, false, center)
	_rig.pan_enabled = true
	_rig.pan_return = OrbitCameraRig.PanReturn.ON_RELEASE
	_rig.pan_return_time = 0.0
	_pan_modifier(true)
	_send_button(MOUSE_BUTTON_LEFT, true, center)
	_send_motion(center + move, motion)
	await _ticks(2)
	_expect(_rig.get_pan_offset().is_equal_approx(offset), "the two gestures drag by the same amount")
	_send_button(MOUSE_BUTTON_LEFT, false, center + move)
	await _ticks(2)
	_expect(_rig.is_pan_ready() and not _rig.is_panning() and _rig.get_pan_offset() == Vector2.ZERO,
			"releasing LMB first leaves C ready and zero return time centres immediately")
	_pan_modifier(false)
	await _ticks(2)
	_rig.pan_return_time = 0.45
	_rig.pan_return = OrbitCameraRig.PanReturn.ON_MOVEMENT
	var original_mode := _input.process_mode
	_input.process_mode = Node.PROCESS_MODE_ALWAYS
	_send_button(MOUSE_BUTTON_MIDDLE, true, center)
	_send_motion(center + move, motion)
	await _ticks(2)
	_hero.controls_enabled = false
	_send_button(MOUSE_BUTTON_MIDDLE, false, center)
	await _ticks(1)
	_expect(not _rig.is_panning() and not _rig.is_pan_ready(), "an unpaused menu releases the pan gesture")
	_expect(_input.process_mode == Node.PROCESS_MODE_DISABLED, "the menu keeps movement disabled after a drag")
	_hero.controls_enabled = true
	_expect(_input.process_mode == Node.PROCESS_MODE_ALWAYS, "leaving the menu restores the mode from before the drag")
	_input.process_mode = original_mode
	_rig.snap()
	_expect(_rig.get_pan_offset() == Vector2.ZERO and not button.visible, "teleport clears the offset and the button")
	var original_zoom := _rig.get_zoom()
	var original_direction := -_rig.global_basis.z
	_rig.look_along(Vector3.RIGHT)
	_rig.pan_speed = 200.0
	for zoom: float in [0.0, 1.0]:
		await _zoom_to(zoom)
		var at := center * (0.6 if zoom == 0.0 else 1.4)
		_send_button(MOUSE_BUTTON_MIDDLE, true, at)
		_send_motion(at + move, motion)
		await _ticks(2)
		_send_button(MOUSE_BUTTON_MIDDLE, false, at + move)
		await _ticks(2)
		var expected := Vector2(-motion.y, motion.x) * 0.05
		_expect(is_equal_approx(_rig.get_zoom(), zoom) and _rig.get_pan_offset().is_equal_approx(expected),
				"double pan speed follows the turned view at zoom %s regardless of cursor position" % zoom)
	_rig.pan_speed = 100.0
	_rig.pan_require_button = false
	_rig.look_along(original_direction)
	await _zoom_to(original_zoom)


func _check_disabled_pan() -> void:
	print("\n== camera pan: disabled in the demo settings")
	var settings: GameSettings = _tree.root.get_node(^"Settings")
	var key := GameSettings.CAMERA_PAN
	settings.set_value(GameSettings.CAMERA_PAN_REQUIRE_BUTTON, true)
	await _teleport(Vector3.ZERO)
	_rig.snap()
	var point := _tree.root.get_visible_rect().size * 0.5
	var button := _main.get_node("Hud/Recenter") as Button
	_send_button(MOUSE_BUTTON_MIDDLE, true, point)
	_send_motion(point, Vector2(85, 0))
	_send_button(MOUSE_BUTTON_MIDDLE, false, point)
	_pan_modifier(true)
	await _frames(2)
	_expect(button.visible and _rig.is_pan_ready(), "the held view offers both the shortcut and another drag")
	settings.set_value(key, false)
	_expect(not button.visible and not _rig.is_pan_ready() and _rig.get_pan_offset() == Vector2.ZERO,
			"disabling pan removes the offset, shortcut and ready cursor immediately")
	_send_button(MOUSE_BUTTON_MIDDLE, true, point)
	_send_motion(point, Vector2(85, 0))
	await _frames(2)
	_expect(not _rig.is_panning() and _rig.get_pan_offset() == Vector2.ZERO, "MMB has no effect with pan off")
	_send_button(MOUSE_BUTTON_MIDDLE, false, point)
	var goal := Vector3(3, 0, 3)
	var screen := _camera.unproject_position(goal)
	_send_button(MOUSE_BUTTON_LEFT, true, screen)
	await _frames(2)
	_send_button(MOUSE_BUTTON_LEFT, false, screen)
	await _ticks(6)
	_expect(_mover.is_moving() and _mover.get_destination().distance_to(goal) < 0.05 and not button.visible,
			"C and LMB issue an ordinary movement command with pan off")
	_pan_modifier(false)
	await _frames(2)
	settings.set_value(key, true)
	settings.set_value(GameSettings.CAMERA_PAN_REQUIRE_BUTTON, false)
	await _teleport(Vector3.ZERO)
	_rig.snap()


func _check_pan_limits() -> void:
	print("\n== camera pan: radius and level footprints")
	var pan := preload("res://addons/iso_orbit/orbit_camera/ground_pan.gd").new()
	pan.move(Vector2(0, -100), -PI / 2.0, 100.0)
	_expect(pan.offset.is_equal_approx(Vector2(2.5, 0)), "mouse up moves forward after turning to face east")
	pan.clear()
	for sample in 10:
		pan.move(Vector2(10, 0), -PI / 2.0, 200.0)
	_expect(pan.offset.is_equal_approx(Vector2(0, 5)), "mouse right follows yaw and twice the speed doubles travel")
	pan.offset = Vector2(30, 40)
	pan.limit(Vector3.ZERO, 5.0, null)
	_expect(pan.offset.is_equal_approx(Vector2(3, 4)), "diagonal drag stays on the same circle as the axes")
	pan.offset = Vector2(8, 7)
	pan.limit(Vector3(39, 0, 38), 16.0, _rig.pan_bounds)
	_expect(pan.offset.is_equal_approx(Vector2(1, 2)), "the edge of the valley limits the focus")
	var shape := CollisionShape3D.new()
	shape.shape = CylinderShape3D.new()
	(shape.shape as CylinderShape3D).radius = 15.0
	var body := StaticBody3D.new()
	body.add_child(shape)
	body.position = Vector3(70, 0, 0)
	_tree.root.add_child(body)
	pan.offset = Vector2(9, 12)
	pan.limit(body.position + Vector3(6, 0, 8), 16.0, shape)
	_expect(pan.offset.is_equal_approx(Vector2(3, 4)), "a round level limits the focus relative to its own centre")
	body.free()


func _pan_box(center: Vector3, size: Vector3, layer := 1) -> StaticBody3D:
	var box := BoxShape3D.new()
	box.size = size
	var shape := CollisionShape3D.new()
	shape.shape = box
	var body := StaticBody3D.new()
	body.collision_layer = layer
	body.position = center
	body.add_child(shape)
	_tree.root.add_child(body)
	return body


func _check_pan_height() -> void:
	print("\n== camera pan over a raised surface")
	const FRAME := 1.0 / 60.0
	const NORTH := Vector2(0, -12)
	var box := _pan_box(_strip(0, -8, 3), Vector3(4, 6, 10))
	var roof := _pan_box(_strip(0, -8, 7.5), Vector3(4, 1, 10), 4)
	roof.add_to_group(&"camera_ignore")
	await _ticks(2)
	var rig := _hand_driven_rig()
	rig.pan_enabled = true
	rig.look_along(Vector3.FORWARD)
	# The target stands slightly above the floor, as on a step. A jump back to its height would show at the end.
	rig.target.global_position = _strip(0, 0, 0.25)
	rig.snap()
	var start := rig.global_position.y
	rig._pan.offset = NORTH
	rig._process(FRAME)
	_expect(is_equal_approx(rig.global_position.y, start) and rig.get_pan_offset() == NORTH,
			"without an arm the focus stays at the target height even over the box")
	rig.snap()
	var arm := CameraArm.new()
	rig.remove_child(rig.camera)
	arm.add_child(rig.camera)
	rig.add_child(arm)
	rig.arm = arm
	rig.height_follow_time = 12.0 * FRAME
	rig.pan_return = OrbitCameraRig.PanReturn.ON_RELEASE
	rig.pan_return_time = 1.0
	var drag := InputEventAction.new()
	drag.action = rig.pan_action
	drag.pressed = true
	rig._unhandled_input(drag)
	var motion := InputEventMouseMotion.new()
	motion.screen_relative = Vector2(0, -480)
	rig._input(motion)
	var heights := PackedFloat32Array()
	for frame in 60:
		rig._process(FRAME)
		heights.append(rig.global_position.y)
	var top := 6.0 + rig.focus_height
	_expect(rig.is_panning() and rig.get_pan_offset().is_equal_approx(NORTH)
			and heights[0] > start and heights[0] < top, "the first frame over the edge starts a gradual rise")
	_expect(absf(heights[11] - lerpf(start, top, 0.95)) < 0.01 and absf(heights[-1] - top) < 0.001
			and _max(heights) <= top + 0.001, "the focus rises 95% in height_follow_time and stops above the box")
	drag.pressed = false
	rig._input(drag)
	var last := heights[-1]
	var largest := 0.0
	for frame in 60:
		rig._process(FRAME)
		if frame >= 57:
			largest = maxf(largest, absf(rig.global_position.y - last))
		last = rig.global_position.y
	_expect(rig.get_pan_offset() == Vector2.ZERO and is_equal_approx(last, start) and largest < 0.01,
			"on release the focus returns to the target with less than 1 cm per frame at the end")
	rig.height_follow_time = 0.0
	rig._pan.offset = Vector2(0, -0.25)
	rig._process(FRAME)
	var near_height := lerpf(start, rig.focus_height, smoothstep(0.0, 1.0, 0.25))
	_expect(absf(rig.global_position.y - near_height) < 0.001, "the last metre blends the floor with the step")
	arm.ignored_groups.clear()
	rig._pan.offset = NORTH
	rig._process(FRAME)
	_expect(absf(rig.global_position.y - rig.focus_height - 8.0) < 0.001,
			"with zero follow time a previously ignored roof raises the focus in one frame")
	arm.collision_mask = 1
	rig._process(FRAME)
	_expect(absf(rig.global_position.y - top) < 0.001, "the arm mask excludes the roof and exposes the box")
	arm.collision_mask = 0
	rig.target.position.y += 0.5
	rig._process(FRAME)
	_expect(absf(rig.global_position.y - top) < 0.001, "a missed ray keeps the last height as the target rises")
	rig.pan_enabled = false
	rig.pan_enabled = true
	rig._pan.offset = NORTH
	rig._process(FRAME)
	_expect(is_equal_approx(rig.global_position.y, start + 0.5), "a fresh pan over empty space starts at the target")
	arm.collision_mask = 1
	rig._process(FRAME)
	rig.snap()
	_expect(rig.get_pan_offset() == Vector2.ZERO and is_equal_approx(rig.global_position.y, start + 0.5),
			"snap clears both the horizontal offset and the height immediately")
	arm.collision_mask = 0
	rig._pan.offset = NORTH
	rig._process(FRAME)
	_expect(is_equal_approx(rig.global_position.y, start + 0.5), "the next pan after snap forgets the box height")
	rig.target.queue_free()
	rig.queue_free()
	roof.queue_free()
	box.queue_free()


func _check_pan_mountain() -> void:
	print("\n== camera pan up the mountain")
	var direction := -_rig.global_basis.z
	await _teleport(Vector3(24, 0, -12))
	_rig.look_along(Vector3.FORWARD)
	_rig.snap()
	_rig._pan.offset = Vector2(0, -12)
	await _settle_camera()
	var at := Vector3(24, 0, -24)
	var ray := PhysicsRayQueryParameters3D.create(at + Vector3.UP * 60.0, at + Vector3.DOWN * 60.0, 1)
	var hit := _main.get_world_3d().direct_space_state.intersect_ray(ray)
	var ground := NAN if hit.is_empty() else (hit.position as Vector3).y
	var focus := _rig.global_position
	print("mountain ground %.2f m, focus %.2f m" % [ground, focus.y])
	_expect(_flat_distance(focus, at) < 0.05 and ground > 5.0 and focus.y >= ground + _rig.focus_height - 0.05,
			"12 m north of the hero the focus clears the mountain slope by the configured height")
	await _teleport(Vector3.ZERO)
	_rig.look_along(direction)
	_rig.snap()


## The follow turn: off, the camera does not turn by itself; at 0 it turns at once; at the demo's time it turns 95% in
## about that time, smoothly: it speeds up and slows down without jerks and never goes past the run; standing, it does
## not drift; at 10 s it turns very slowly.
func _check_camera_follow() -> void:
	print("\n== camera follows the run: off, instant, default, very slow")
	var default_time := _rig.follow_time
	var off := await _watch_camera_on_run(false, default_time, 2.0)
	print("off: camera angle to the run %.1f -> %.1f deg" % [off[0], off[-1]])
	_expect(absf(off[-1] - off[0]) < 0.5, "off by default: the camera does not turn by itself")

	var instant := await _watch_camera_on_run(true, 0.0, 1.0)
	var instant_at := _first_time_at_most(instant, 4.5)
	print("follow_time 0: angle (every 3rd tick) %s; 95%% of the turn in %.2f s" % [
		_fmt(_every(instant.slice(0, 30), 3)), instant_at])
	_expect(instant_at > 0.0 and instant_at <= 0.3, "follow_time 0 turns behind the run at once")

	var normal := await _watch_camera_on_run(true, default_time, 3.0)
	var normal_at := _first_time_at_most(normal, 4.5)
	var motion := _turn_motion(normal)
	print(("follow_time %.1f: angle (every 15th tick) %s; 95%% of the turn in %.2f s; turning up to %.0f deg/s, the " +
			"turn speed changing by up to %.0f deg/s^2; back up to %.3f deg") % [default_time, _fmt(_every(normal, 15)),
		normal_at, motion.fastest, motion.sharpest, motion.back])
	_expect(absf(normal_at - default_time) <= 0.3, "follow_time %.1f turns 95%% in about that time" % default_time)
	_expect(motion.sharpest < 2000.0 and motion.back < 0.05,
			"the turn speeds up and slows down smoothly and never goes past the run")
	for i in 600:
		await _tree.physics_frame
		if _mover.get_speed() == 0.0:
			break
	for i in 10:
		await _tree.physics_frame
	var standing := _camera_angle_to(Vector3.RIGHT)
	for i in 60:
		await _tree.physics_frame
	var standing_drift := absf(_camera_angle_to(Vector3.RIGHT) - standing)
	print("standing after the run: camera drift %.3f deg in 1 s" % standing_drift)
	_expect(standing_drift < 0.05, "does not turn while the player stands")

	var slow := await _watch_camera_on_run(true, 10.0, 2.0)
	print("follow_time 10: angle after 1 s %.1f deg, after 2 s %.1f deg" % [slow[59], slow[-1]])
	_expect(slow[-1] > 60.0 and slow[-1] < 85.0, "follow_time 10 turns very slowly")
	_rig.follow_movement = false
	_rig.follow_time = default_time


## How the camera turned, from its angle to the run on every tick ([param angles], degrees): the fastest turn, deg/s,
## the sharpest change of the turn speed, deg/s², and the most it turned back, degrees (going past the run and back).
func _turn_motion(angles: PackedFloat32Array) -> Dictionary:
	var fastest := 0.0
	var sharpest := 0.0
	var back := 0.0
	var rate := 0.0
	for i in range(1, angles.size()):
		var new_rate := (angles[i - 1] - angles[i]) / DT
		fastest = maxf(fastest, new_rate)
		back = maxf(back, angles[i] - angles[i - 1])
		if i >= 2:
			sharpest = maxf(sharpest, absf(new_rate - rate) / DT)
		rate = new_rate
	return {fastest = fastest, sharpest = sharpest, back = back}


## A run toward the camera: straight at it, or within follow_toward_camera_angle of straight, it does not turn the
## camera; farther off it turns it behind the run; with the angle 0 even a run straight at it does. With
## follow_max_turn_speed the camera never turns faster, also when the turn is instant. A teleport is not a run: the
## camera does not turn toward the jump.
func _check_camera_follow_toward() -> void:
	print("\n== the follow toward the camera, the speed limit, a teleport")
	var angle := _rig.follow_toward_camera_angle
	var straight := await _turn_toward_camera(0.0, 1.0)
	var inside := await _turn_toward_camera(rad_to_deg(angle) * 0.6, 1.0)
	var outside := await _turn_toward_camera(rad_to_deg(angle) * 2.0, 1.5)
	_rig.follow_toward_camera_angle = 0.0
	var any_run := await _turn_toward_camera(0.0, 1.0)
	_rig.follow_toward_camera_angle = angle

	var default_time := _rig.follow_time
	_rig.follow_max_turn_speed = deg_to_rad(60.0)
	var limited := await _watch_camera_on_run(true, 0.3, 3.0)
	var limited_motion := _turn_motion(limited)
	var instant_limited := await _watch_camera_on_run(true, 0.0, 3.0)
	var instant_motion := _turn_motion(instant_limited)
	_rig.follow_max_turn_speed = 0.0
	_rig.follow_time = default_time

	# A teleport 20 m to the north while the follow is on, without snap().
	_rig.follow_movement = true
	var view := _camera_forward()
	await _teleport(_player.global_position + Vector3(0, 0, -20))
	for i in 30:
		await _tree.physics_frame
	var teleport_turn := _flat_angle(view, _camera_forward())
	_rig.follow_movement = false
	print(("follow_toward_camera_angle %.0f deg: a run straight at the camera turned it %.1f deg in 1 s, %.0f deg off " +
			"straight %.1f deg, %.0f deg off %.1f deg in 1.5 s; with 0, straight at it %.1f deg in 1 s") % [
		rad_to_deg(angle), straight, rad_to_deg(angle) * 0.6, inside, rad_to_deg(angle) * 2.0, outside, any_run])
	print(("follow_max_turn_speed 60 deg/s: follow_time 0.3 up to %.1f deg/s, 95%% in %.2f s; instant up to %.1f " +
			"deg/s, 95%% in %.2f s; a teleport of 20 m turned the camera %.2f deg") % [limited_motion.fastest,
		_first_time_at_most(limited, 4.5), instant_motion.fastest, _first_time_at_most(instant_limited, 4.5),
		teleport_turn])
	_expect(straight < 1.0 and inside < 1.0 and outside > 60.0 and any_run > 120.0,
			"a run toward the camera within the angle does not turn it, a run farther off does, and 0 follows every run")
	_expect(limited_motion.fastest <= 60.5 and _first_time_at_most(limited, 4.5) > 1.3
			and instant_motion.fastest <= 60.5 and _first_time_at_most(instant_limited, 4.5) > 1.3,
			"follow_max_turn_speed: the camera never turns faster, also when the turn is instant")
	_expect(teleport_turn < 0.5, "a teleport is not a run: the camera does not turn toward the jump")


## A turnaround on the run toward the camera does not turn it. The character runs away from the camera at full speed
## and turns straight back: by steering (as the keys or an AI do), by a click behind it, and with the left button held,
## the cursor jerked from ahead of it to below it, toward the camera, as a player does. The turn sweeps through the
## sides at full speed: without sharp turns (sharp_turn_speed 0) the camera takes the sweep for a run to the side and
## turns, by about 27° at the demo's follow time, so that a small move of the mouse then swings it round (at 30 FPS,
## or with a shorter follow time, it swung right round by itself); with them it stays, at the demo's follow time and at
## 0, 0.5 and 2.5 s. After the turnaround a run 20° off straight at the camera keeps it still, and one 45° off turns it
## behind the run.
func _check_camera_follow_reversal() -> void:
	print("\n== a turnaround on the run toward the camera")
	var default_time := _rig.follow_time
	var default_sharp := _rig.sharp_turn_speed
	var turns := PackedStringArray()
	var worst := 0.0
	for follow_time: float in [default_time, 0.0, 0.5, 2.5]:
		_rig.follow_time = follow_time
		for way: String in ["steer", "click"]:
			var turned: float = (await _turn_back_at_camera(way)).turned
			worst = maxf(worst, turned)
			turns.append("%s at %.1f s %.2f" % [way, follow_time, turned])
	_rig.follow_time = default_time
	var held := await _turn_back_at_camera("hold")
	_rig.sharp_turn_speed = 0.0
	var unguarded := await _turn_back_at_camera("steer")
	_rig.sharp_turn_speed = default_sharp
	var inside := await _turn_back_at_camera("steer", 20.0)
	var outside := await _turn_back_at_camera("steer", 45.0)
	print(("the camera turned at most (deg): %s; with the left button held and the cursor jerked back %.2f, the run " +
			"%.1f deg off straight at the camera") % [", ".join(turns), held.turned, held.off_straight])
	print(("sharp_turn_speed 0: the turnaround turned the camera %.1f deg; after the turnaround a run 20 deg off " +
			"straight turned it %.1f deg in 2 s, 45 deg off %.1f deg") % [unguarded.turned, inside.after,
		outside.after])
	_expect(worst < 0.5 and held.turned < 0.5 and held.off_straight < 5.0,
			"a turnaround toward the camera does not turn it, at any follow time, also with the left button held")
	_expect(unguarded.turned > 10.0, "sharp_turn_speed 0: the turnaround turns the camera, as without sharp turns")
	_expect(inside.after < 1.0 and outside.after > 90.0,
			"after a turnaround a run within the angle keeps the camera still, a run farther off turns it")


## On the checks' own ground the character runs east for 1.2 s, the camera behind it, then turns straight back
## west, toward the camera: [param way] is "steer", "click" (a point 12 m behind it) or "hold" (the left button held
## with the cursor 4 m ahead, jerked in 5 frames to 1.5 m behind the character, toward the camera). With
## [param off_straight] above 0, 1.5 s after the turnaround it runs that many degrees off straight at the camera, to the
## north, for 2 s. Returns how far the camera turned at most in the 1.5 s after the turnaround and how far it turned in
## those 2 s, and how far off straight at the camera the run was 1.5 s after the turnaround (degrees).
func _turn_back_at_camera(way: String, off_straight := 0.0) -> Dictionary:
	_rig.follow_movement = false
	await _teleport(_strip(-8))
	_rig.look_along(Vector3.RIGHT)
	await _settle_camera()
	_rig.follow_movement = true
	var screen := _camera.unproject_position(_player.global_position + Vector3.RIGHT * 4.0)
	if way == "click":
		_mover.move_to(_strip(12))
	elif way == "hold":
		_send_motion(screen, Vector2.ZERO)
		_send_button(MOUSE_BUTTON_LEFT, true, screen)
	for i in 72:
		if way == "steer":
			_mover.steer(Vector3.RIGHT)
		await _tree.physics_frame
	var yaw := _rig.global_rotation.y
	if way == "click":
		_mover.move_to(_player.global_position + Vector3.LEFT * 12.0)
	elif way == "hold":
		var window := _tree.root.get_visible_rect().size - Vector2.ONE
		var back := _camera.unproject_position(_player.global_position + Vector3.LEFT * 1.5).clamp(Vector2.ZERO, window)
		var step := (back - screen) / 5.0
		for i in 5:
			screen += step
			_send_motion(screen, step)
			await _tree.process_frame
	var turned := 0.0
	for i in 90:
		if way == "steer":
			_mover.steer(Vector3.LEFT)
		await _tree.physics_frame
		turned = maxf(turned, absf(rad_to_deg(angle_difference(yaw, _rig.global_rotation.y))))
	var off := _flat_angle(-_camera_forward(), _player.velocity)
	var after := 0.0
	if off_straight > 0.0:
		var course := Vector3.LEFT.rotated(Vector3.UP, -deg_to_rad(off_straight))
		var before := _rig.global_rotation.y
		for i in 120:
			_mover.steer(course)
			await _tree.physics_frame
		after = absf(rad_to_deg(angle_difference(before, _rig.global_rotation.y)))
	if way == "hold":
		_send_button(MOUSE_BUTTON_LEFT, false, screen)
	_mover.stop()
	_rig.follow_movement = false
	await _ticks_until_stopped(120)
	return {turned = turned, off_straight = off, after = after}


## A sharp turn on the run: on the checks' own ground the character runs east, the camera behind it, and turns
## north (90°, at the 720°/s of its locomotion). While it turns, the rig takes the run for a sharp turn, and the camera
## does not turn toward the passing directions; then it turns behind the new run, starting smoothly and without going
## past it. A curve at 90°/s is no sharp turn: the camera follows it all the way.
func _check_camera_follow_sharp_turn() -> void:
	print("\n== a sharp turn on the run, and a curve")
	_rig.follow_movement = false
	await _teleport(_strip(-8))
	_rig.look_along(Vector3.RIGHT)
	await _settle_camera()
	_rig.follow_movement = true
	for i in 60:
		_mover.steer(Vector3.RIGHT)
		await _tree.physics_frame
	var yaw := _rig.global_rotation.y
	var sharp_ticks := 0
	var while_sharp := 0.0
	var angles := PackedFloat32Array()
	for i in 150:
		_mover.steer(Vector3.FORWARD)
		await _tree.physics_frame
		if _rig.is_target_turning_sharply():
			sharp_ticks += 1
			while_sharp = maxf(while_sharp, absf(rad_to_deg(angle_difference(yaw, _rig.global_rotation.y))))
		angles.append(_camera_angle_to(Vector3.FORWARD))
	var motion := _turn_motion(angles)
	_mover.stop()
	_rig.follow_movement = false
	await _ticks_until_stopped(120)

	await _teleport(_strip(-8, -4))
	_rig.look_along(Vector3.RIGHT)
	await _settle_camera()
	_rig.follow_movement = true
	var direction := Vector3.RIGHT
	var curve_sharp := 0
	var curve_from := _rig.global_rotation.y
	for i in 150:
		if i >= 30:
			direction = direction.rotated(Vector3.UP, deg_to_rad(90.0) * DT)
		_mover.steer(direction)
		await _tree.physics_frame
		if _rig.is_target_turning_sharply():
			curve_sharp += 1
	var curve_turn := absf(rad_to_deg(angle_difference(curve_from, _rig.global_rotation.y)))
	_mover.stop()
	_rig.follow_movement = false
	await _ticks_until_stopped(120)
	print(("a 90 deg turn: sharp for %.2f s, meanwhile the camera turned %.2f deg; then 95%% behind the new run in " +
			"%.2f s, %.2f deg off after 2.5 s, its turn speed changing by up to %.0f deg/s^2, back up to %.3f deg; a " +
			"curve at 90 deg/s: sharp for %.2f s, the camera turned %.0f deg of 180") % [sharp_ticks * DT, while_sharp,
		_first_time_at_most(angles, 4.5), angles[-1], motion.sharpest, motion.back, curve_sharp * DT, curve_turn])
	_expect(sharp_ticks >= 5 and sharp_ticks <= 20 and while_sharp < 0.5,
			"a sharp turn: while it lasts, the camera does not turn toward the passing directions")
	_expect(angles[-1] < 1.0 and motion.sharpest < 2000.0 and motion.back < 0.05,
			"after a sharp turn the camera turns behind the new run smoothly, without going past it")
	_expect(curve_sharp == 0 and curve_turn > 100.0, "a curve is no sharp turn: the camera follows it")


## A run after a stop: the hero runs north and stops, the camera is turned east meanwhile (look_along, as an orbit with
## the right button turns it), and 0.1 s later the hero runs off east, along the camera. The direction from before the
## stop is over and does not pull the camera back, at the demo's follow time and instant (kept, it flicked the instant
## camera 90° north for a few frames). A sharp turn cut short by a stop is over while the hero stands.
func _check_follow_after_stop() -> void:
	print("\n== a run after a stop, along a camera turned meanwhile")
	var default_time := _rig.follow_time
	var turns := PackedStringArray()
	var worst := 0.0
	for follow_time: float in [default_time, 0.0]:
		_rig.follow_time = follow_time
		_rig.follow_movement = false
		await _teleport(_strip(-8, -4))
		_rig.look_along(Vector3.FORWARD)
		await _settle_camera()
		_rig.follow_movement = true
		for i in 60:
			_mover.steer(Vector3.FORWARD)
			await _tree.physics_frame
		_mover.stop()
		await _ticks_until_stopped(60)
		await _ticks(6)
		_rig.look_along(Vector3.RIGHT)
		# The rig turns its node in the frame.
		await _frames(2)
		var yaw := _rig.global_rotation.y
		var most := 0.0
		for i in 60:
			_mover.steer(Vector3.RIGHT)
			await _tree.physics_frame
			most = maxf(most, absf(rad_to_deg(angle_difference(yaw, _rig.global_rotation.y))))
		worst = maxf(worst, most)
		turns.append("at %.1f s %.2f deg" % [follow_time, most])
		_mover.stop()
		await _ticks_until_stopped(120)
	_rig.follow_time = default_time

	# A 90 deg turn at full speed, halted in its middle.
	_rig.follow_movement = false
	await _teleport(_strip(-8))
	_rig.look_along(Vector3.RIGHT)
	await _settle_camera()
	_rig.follow_movement = true
	for i in 60:
		_mover.steer(Vector3.RIGHT)
		await _tree.physics_frame
	for i in 4:
		_mover.steer(Vector3.FORWARD)
		await _tree.physics_frame
	var sharp_midway := _rig.is_target_turning_sharply()
	_mover.halt()
	await _ticks(30)
	var sharp_standing := _rig.is_target_turning_sharply()
	_rig.follow_movement = false
	print(("going off along the camera after a stop, the camera turned at most %s; a sharp turn halted midway: " +
			"sharp %s, 0.5 s later standing %s") % [", ".join(turns), sharp_midway, sharp_standing])
	_expect(worst < 0.5, "after a stop the direction from before it does not pull the camera back, also instant")
	_expect(sharp_midway and not sharp_standing, "a sharp turn cut short by a stop is over while the hero stands")


## The follow at other frame rates and physics tick rates, on a rig of its own that the check drives by hand, tick by
## tick and frame by frame as the engine would: its target runs with the template's locomotion ([GroundMotion], turns
## at 720°/s) away from the camera and then straight back at it, or to the side. At 30, 60, 144 and 240 frames per
## second with 60 physics ticks, and at 30 and 120 ticks with 60 frames, with the follow time 1.1 s and 0: the
## turnaround does not turn the camera, and after a 90° turn the camera is behind the run at all rates alike (with the
## spring computed in long steps at a low frame rate, 1 s after the turn it was 7.6° off the run at 30 FPS and 13.3° at
## 240 FPS).
func _check_follow_frame_rates() -> void:
	print("\n== the follow at other frame rates and physics tick rates")
	var rig := _hand_driven_rig()
	var back_worst := 0.0
	var side_worst := 0.0
	var side_at_one := PackedFloat32Array()
	var rows := PackedStringArray()
	for rates: Vector2i in [Vector2i(30, 60), Vector2i(60, 60), Vector2i(144, 60), Vector2i(240, 60), Vector2i(60, 30),
			Vector2i(60, 120)]:
		for follow_time: float in [1.1, 0.0]:
			rig.follow_time = follow_time
			var back := _drive_rig(rig, rates.x, rates.y, Vector3.LEFT)
			var side := _drive_rig(rig, rates.x, rates.y, Vector3.FORWARD)
			back_worst = maxf(back_worst, back.most)
			side_worst = maxf(side_worst, side.at_end)
			if follow_time > 0.0:
				side_at_one.append(side.at_one)
			rows.append("%d fps/%d tps, %.1f s: back %.2f, side %.1f -> %.2f" % [rates.x, rates.y, follow_time,
				back.most, side.at_one, side.at_end])
	rig.target.queue_free()
	rig.queue_free()
	var spread := _max(side_at_one) - _min(side_at_one)
	print("the camera turned (deg) on a turnaround / its angle to the run 1 s and 2.5 s after a 90 deg turn:\n  %s" % [
		"\n  ".join(rows)])
	print("at 1.1 s, 1 s after the 90 deg turn the camera is %.1f..%.1f deg off the run" % [_min(side_at_one),
		_max(side_at_one)])
	_expect(back_worst < 0.5, "a turnaround toward the camera does not turn it at any frame or physics rate")
	_expect(side_worst < 1.0 and spread < 2.5, "after a 90 deg turn the camera is behind the run at all rates alike")


## A slow walk, between follow_min_speed and twice that (1.5 m/s), is followed with part of the strength, also when
## the mouse turns the camera without smoothing (rotation_sharpness 0, a brake that stops a move at once): the time
## constants of the damping blend, and the camera comes round about as with the default smoothing. With the rates
## blended it stood almost still, 80° of 90° left after 3 s. On a rig driven by hand at 60 frames a second.
func _check_follow_slow_without_smoothing() -> void:
	print("\n== a slow walk followed without the smoothing of the mouse")
	var rig := _hand_driven_rig()
	rig.follow_time = 1.1
	var left := PackedFloat32Array()
	for sharpness: float in [rig.rotation_sharpness, 0.0]:
		rig.rotation_sharpness = sharpness
		rig.target.position = Vector3.ZERO
		rig.look_along(Vector3.FORWARD)
		rig.snap()
		for i in 180:
			rig.target.position += Vector3.RIGHT * 1.5 * DT
			rig._physics_process(DT)
			rig._process(DT)
		left.append(_flat_angle(-rig.global_basis.z, Vector3.RIGHT))
	rig.target.queue_free()
	rig.queue_free()
	print("walking at 1.5 m/s, 3 s after the start the camera is %.1f deg off the walk with the smoothing, %.1f without"
			% [left[0], left[1]])
	_expect(left[1] < 30.0 and absf(left[1] - left[0]) < 10.0,
			"a slow walk is followed without the smoothing of the mouse about as with it")


## A rig of its own for the checks that drive it by hand ([method _drive_rig]): a [Camera3D] child, a plain [Node3D]
## target, the follow turn on, and neither of them processes by itself.
func _hand_driven_rig() -> OrbitCameraRig:
	var target := Node3D.new()
	target.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var rig := OrbitCameraRig.new()
	rig.add_child(Camera3D.new())
	rig.target = target
	rig.follow_movement = true
	# The checks call its _physics_process() and _process() themselves.
	rig.process_mode = Node.PROCESS_MODE_DISABLED
	_main.add_child(target)
	_main.add_child(rig)
	return rig


## Drives [param rig] by hand at [param fps] frames and [param tps] physics ticks per second: its target runs east for
## 1.2 s, the camera looking along, then toward [param then] for 2.5 s. Returns how far the camera turned at most in
## the 1.5 s after the turn began, and its angle to the new run 1 s and 2.5 s after it (degrees).
func _drive_rig(rig: OrbitCameraRig, fps: int, tps: int, then: Vector3) -> Dictionary:
	var target := rig.target
	target.position = Vector3.ZERO
	rig.look_along(Vector3.RIGHT)
	rig.snap()
	var motion := GroundMotion.new(LocomotionSettings.new())
	motion.face(Vector3.RIGHT)
	var tick := 1.0 / tps
	var frame := 1.0 / fps
	var time := 0.0
	var ticks := 0
	var yaw_at_turn := NAN
	var most := 0.0
	var at_one := NAN
	while time < 3.7 - frame / 2.0:
		time += frame
		while (ticks + 1) * tick <= time + 0.000001:
			ticks += 1
			var course := Vector3.RIGHT if ticks * tick <= 1.2 + 0.000001 else then
			target.position += motion.step(course, INF, tick) * tick
			rig._physics_process(tick)
		rig._process(frame)
		if ticks * tick > 1.2 + 0.000001:
			if is_nan(yaw_at_turn):
				yaw_at_turn = rig.global_rotation.y
			if time <= 2.7:
				most = maxf(most, absf(rad_to_deg(angle_difference(yaw_at_turn, rig.global_rotation.y))))
			if is_nan(at_one) and time >= 2.2:
				at_one = _flat_angle(-rig.global_basis.z, then)
	return {most = most, at_one = at_one, at_end = _flat_angle(-rig.global_basis.z, then)}


## The playable hero warns when the camera's sharp_turn_speed is not below the character's turn speed: the character's
## turns would no longer be reliably sharp, and a turnaround toward the camera would turn it. The demo has no warning,
## and 0 (no sharp turns) is a choice, not a mistake. The warning concerns a run toward the camera, so the check keeps
## the exception for it on.
func _check_sharp_turn_setup() -> void:
	print("\n== sharp turns: the warning of the playable hero")
	var default_sharp := _rig.sharp_turn_speed
	var default_angle := _rig.follow_toward_camera_angle
	_rig.follow_toward_camera_angle = deg_to_rad(30.0)
	var demo := _hero.get_setup_warnings()
	_rig.sharp_turn_speed = _mover.settings.turn_speed
	var too_fast := _hero.get_setup_warnings()
	var direct := _rig.get_turn_speed_warning(_mover.settings.turn_speed)
	_rig.sharp_turn_speed = 0.0
	var off := _hero.get_setup_warnings()
	_rig.sharp_turn_speed = default_sharp
	_rig.follow_toward_camera_angle = default_angle
	print("warnings: the demo %s; sharp_turn_speed at the character's turn speed %s; 0 %s" % [demo, too_fast, off])
	_expect(demo.is_empty() and too_fast.size() == 1 and off.is_empty(),
			"the hero warns when the camera's sharp turns cannot catch the character's turns")
	_expect(not direct.is_empty() and too_fast.has(direct), "the camera provides the same warning to any caller")


## The character in the west of the checks' own ground runs east; the camera looks west, turned by
## [param off_straight] degrees: 0 is straight at it. Returns how many degrees the camera turned in [param seconds].
func _turn_toward_camera(off_straight: float, seconds: float) -> float:
	_rig.follow_movement = false
	await _teleport(_strip(-30))
	_rig.look_along(Vector3.LEFT.rotated(Vector3.UP, deg_to_rad(off_straight)))
	await _settle_camera()
	_rig.follow_movement = true
	var view := _camera_forward()
	_mover.steer(Vector3.RIGHT)
	for i in roundi(seconds / DT):
		await _tree.physics_frame
	var turned := _flat_angle(view, _camera_forward())
	_mover.stop()
	_rig.follow_movement = false
	await _ticks_until_stopped(120)
	return turned


## Up the stairs east of the platform with the follow on, the camera looking along the run: the body is put onto every
## stair at once, and still the camera turns smoothly; the jerks of the direction on the stairs are no sharp turn (a
## sharp turn counts while the run itself goes straight: the mover's heading has not turned for 0.1 s).
func _check_camera_follow_stairs() -> void:
	print("\n== the follow up the stairs")
	await _teleport(Vector3(36, 0, 18))
	_rig.look_along(Vector3.LEFT)
	await _settle_camera()
	_rig.follow_movement = true
	_arrived = false
	_mover.move_to(Vector3(26, 1.6, 18))
	var yaws := PackedFloat32Array()
	var sharp := false
	var heading := _mover.get_heading()
	var straight_ticks := 0
	while not _arrived and yaws.size() < 300:
		await _tree.physics_frame
		yaws.append(rad_to_deg(_rig.rotation.y))
		var now := _mover.get_heading()
		straight_ticks = straight_ticks + 1 if now.angle_to(heading) < 0.001 else 0
		heading = now
		sharp = sharp or (_rig.is_target_turning_sharply() and straight_ticks >= 6)
	_rig.follow_movement = false
	var sharpest := 0.0
	for i in range(2, yaws.size()):
		var rate := angle_difference(deg_to_rad(yaws[i - 1]), deg_to_rad(yaws[i])) / DT
		var previous := angle_difference(deg_to_rad(yaws[i - 2]), deg_to_rad(yaws[i - 1])) / DT
		sharpest = maxf(sharpest, rad_to_deg(absf(rate - previous)) / DT)
	print("up the stairs: arrived %s; the camera's turn speed changing by up to %.0f deg/s^2; a sharp turn %s" % [
		_arrived, sharpest, sharp])
	_expect(_arrived and sharpest < 200.0 and not sharp, "up the stairs the camera turns smoothly, without sharp turns")


## The character stands at (-8, 0, 0) with the camera looking north, then runs east. Returns the angle between the
## camera's view and the run (degrees) on every tick.
func _watch_camera_on_run(follow: bool, follow_time: float, seconds: float) -> PackedFloat32Array:
	_rig.follow_movement = false
	await _teleport(Vector3(-8, 0, 0))
	_rig.look_along(Vector3.FORWARD)
	await _settle_camera()
	_rig.follow_movement = follow
	_rig.follow_time = follow_time
	_mover.move_to(Vector3(8, 0, 0))
	var angles := PackedFloat32Array()
	for i in roundi(seconds / DT):
		await _tree.physics_frame
		angles.append(_camera_angle_to(Vector3.RIGHT))
	return angles


func _check_camera_follow_pauses() -> void:
	print("\n== camera follow pauses: right button rotates the camera, left button steers by the cursor")
	var default_time := _rig.follow_time
	await _teleport(Vector3(-8, 0, 0))
	_rig.look_along(Vector3.FORWARD)
	await _settle_camera()
	_rig.follow_movement = true
	_rig.follow_time = 0.5
	_mover.move_to(Vector3(8, 0, 0))
	for i in 18:
		await _tree.physics_frame
	var center := _tree.root.get_visible_rect().size / 2.0
	_send_motion(center, Vector2.ZERO)
	var angles := PackedFloat32Array()
	for i in 2:
		angles.append(_camera_angle_to(Vector3.RIGHT))
		await _tree.physics_frame
	_send_button(MOUSE_BUTTON_RIGHT, true, center)
	# A turn under way brakes as fast as the smoothing of the mouse settles (rotation_sharpness): a few degrees.
	for i in 10:
		angles.append(_camera_angle_to(Vector3.RIGHT))
		await _tree.physics_frame
	var turning := (angles[0] - angles[1]) / DT
	var after_press := (angles[2] - angles[3]) / DT
	var stopped := absf(angles[-2] - angles[-1]) / DT
	var rotate_before := _camera_angle_to(Vector3.RIGHT)
	for i in 20:
		await _tree.physics_frame
	var rotate_during := _camera_angle_to(Vector3.RIGHT)
	_send_button(MOUSE_BUTTON_RIGHT, false, center)
	for i in 30:
		await _tree.physics_frame
	var waited := _rig.is_follow_waiting()
	var rotate_waiting := _camera_angle_to(Vector3.RIGHT)
	# A click on the ground ahead starts a new run, and the camera turns behind it again.
	var ahead := _camera.unproject_position(_player.global_position + Vector3(6, 0, 0))
	_send_motion(ahead, Vector2.ZERO)
	_send_button(MOUSE_BUTTON_LEFT, true, ahead)
	await _tree.physics_frame
	_send_button(MOUSE_BUTTON_LEFT, false, ahead)
	for i in 30:
		await _tree.physics_frame
	var rotate_after := _camera_angle_to(Vector3.RIGHT)
	print(("right button pressed while turning at %.0f deg/s: %.0f deg/s in the tick after the press, %.1f deg/s " +
			"0.15 s later; held: angle %.1f -> %.1f deg; 0.5 s after release, the run going on: %.1f deg, waiting %s; " +
			"0.5 s after a click ahead: %.1f deg") % [turning, after_press, stopped, rotate_before, rotate_during,
		rotate_waiting, waited, rotate_after])
	_expect(turning > 20.0 and after_press > 0.3 * turning and stopped < 0.05 * turning,
			"pressed mid-turn, the camera brakes quickly but does not stop dead")
	_expect(absf(rotate_during - rotate_before) < 0.3, "does not turn while the right button rotates the camera")
	_expect(waited and absf(rotate_waiting - rotate_during) < 0.3,
			"after the right button is released, the camera waits while the run goes on")
	_expect(rotate_during > 5.0 and rotate_after < 0.25 * rotate_during,
			"a click starts a new run, and the camera turns behind it again")
	for i in 600:
		await _tree.physics_frame
		if not _mover.has_destination():
			break

	# set_follow_paused(): while paused, the follow does not pull, and a turn under way brakes; resumed, it turns on.
	await _teleport(Vector3(-8, 0, 0))
	_rig.look_along(Vector3.FORWARD)
	await _settle_camera()
	_rig.follow_time = 1.1
	var side := Vector3.RIGHT
	_mover.move_to(Vector3(8, 0, 0))
	await _ticks(20)
	var before_pause := _camera_angle_to(side)
	_rig.set_follow_paused(true)
	await _ticks(15)
	var paused := _rig.is_follow_paused()
	var paused_at := _camera_angle_to(side)
	await _ticks(15)
	var paused_turn := absf(_camera_angle_to(side) - paused_at)
	_rig.set_follow_paused(false)
	await _ticks(30)
	var resumed_turn := paused_at - _camera_angle_to(side)
	print("paused mid-turn at %.1f deg off the run: %.2f deg in the next 0.25 s; resumed: %.1f deg in 0.5 s" % [
		before_pause, paused_turn, resumed_turn])
	_expect(paused and before_pause > 20.0 and paused_turn < 0.3,
			"set_follow_paused: while paused, the camera does not turn behind the run")
	_expect(not _rig.is_follow_paused() and resumed_turn > 5.0, "resumed, the camera turns behind the run again")
	for i in 600:
		await _tree.physics_frame
		if not _mover.has_destination():
			break

	var held := await _hold_and_watch(default_time, true, Vector2(150, 0))
	print(("hold, follow_time %.1f: click window camera turn %.2f deg; from the hold start camera turned %.1f deg, " +
			"left %.1f of %.1f deg behind the run; heading turned %.2f deg; mouse +150 px turned the run %.1f deg, " +
			"then drift %.2f deg") % [default_time, held.click_window_turn, held.camera_turn, held.camera_lag,
			held.initial_lag, held.heading_turn, held.nudge_turn, held.nudge_drift])
	_expect(not held.paused_on_press and held.click_window_turn < 0.3,
			"a press does not pause the follow, and the camera of the standing hero does not turn")
	_expect(not held.paused_while_held and held.camera_lag < 0.25 * held.initial_lag,
			"camera turns behind the run as soon as the hold starts")
	_expect(held.heading_turn < 1.0, "the cursor keeps the aim: the run goes straight while the camera turns")
	_expect(held.nudge_turn > 10.0 and held.nudge_drift < 1.0, "moving the mouse still steers, the new direction holds")

	var instant := await _hold_and_watch(0.0, true)
	print("hold, follow_time 0: heading turned %.2f deg, camera %.1f deg behind the run" % [
		instant.heading_turn, instant.camera_lag])
	_expect(instant.heading_turn < 1.0 and instant.camera_lag < 2.0,
			"follow_time 0: camera snaps behind, the run stays straight")

	var curling := await _hold_and_watch(default_time, false)
	print("hold, keep_aim_on_camera_turn off: heading turned %.1f deg in 1.25 s" % curling.heading_turn)
	_expect(curling.heading_turn > 45.0, "keep_aim_on_camera_turn off: the cursor stays and the run curls")
	_rig.follow_movement = false
	_rig.follow_time = default_time


## Holds LMB with the cursor to the right of and above the character (STEER mode), with the follow on.
## Measures how the camera and the run direction turned; with [param nudge], moves the mouse after that.
## With [param pitch] above zero, the camera also levels its pitch to that many degrees down.
## A headless window does not move the cursor, so the "system" cursor stays where the events put it.
func _hold_and_watch(follow_time: float, keep_aim: bool, nudge := Vector2.ZERO, pitch := 0.0) -> Dictionary:
	var input := _input
	input.hold_mode = PointClickMoveInput.HoldMode.STEER
	input.keep_aim_on_camera_turn = keep_aim
	_rig.follow_movement = false
	await _teleport(_strip(-4))
	_rig.look_along(Vector3.FORWARD)
	await _settle_camera()
	_rig.follow_movement = true
	_rig.follow_time = follow_time
	if pitch > 0.0:
		_rig.follow_pitch = true
		_rig.follow_pitch_angle = -deg_to_rad(pitch)
		_rig.follow_pitch_time = follow_time
	var size := _tree.root.get_visible_rect().size
	var screen := Vector2(size.x * 0.6, size.y * 0.45)
	_send_motion(screen, Vector2.ZERO)
	_send_button(MOUSE_BUTTON_LEFT, true, screen)
	var camera_at_press := _camera_forward()
	await _tree.physics_frame
	await _tree.physics_frame
	var paused_on_press := _rig.is_follow_paused()
	# Until hold_delay (12 ticks) has passed, this may still be a click.
	for i in 9:
		await _tree.physics_frame
	var click_window_turn := _flat_angle(camera_at_press, _camera_forward())
	for i in 5:
		await _tree.physics_frame
	var paused_while_held := _rig.is_follow_paused()
	var camera_at_hold := _camera_forward()
	var pitch_at_hold := _camera_pitch()
	var initial_lag := _flat_angle(camera_at_hold, _mover.get_heading())
	var heading_turn := await _heading_turn_over(75)
	var result := {
		paused_on_press = paused_on_press,
		click_window_turn = click_window_turn,
		paused_while_held = paused_while_held,
		initial_lag = initial_lag,
		camera_turn = _flat_angle(camera_at_hold, _camera_forward()),
		camera_lag = _flat_angle(_camera_forward(), _mover.get_heading()),
		heading_turn = heading_turn,
		pitch_at_hold = pitch_at_hold,
		pitch_after = _camera_pitch(),
	}
	if nudge != Vector2.ZERO:
		var heading_before := _mover.get_heading()
		_send_motion(screen + nudge, nudge)
		for i in 15:
			await _tree.physics_frame
		result.nudge_turn = _flat_angle(heading_before, _mover.get_heading())
		result.nudge_drift = await _heading_turn_over(30)
		screen += nudge
	_send_button(MOUSE_BUTTON_LEFT, false, screen)
	for i in 600:
		await _tree.physics_frame
		if _mover.get_speed() == 0.0:
			break
	_rig.follow_movement = false
	_rig.follow_pitch = false
	input.keep_aim_on_camera_turn = true
	return result


## How much the run direction turned over [param ticks] ticks (the sum of the turns, in degrees).
func _heading_turn_over(ticks: int) -> float:
	var turn := 0.0
	var previous := _mover.get_heading()
	for i in ticks:
		await _tree.physics_frame
		var heading := _mover.get_heading()
		turn += _flat_angle(previous, heading)
		previous = heading
	return turn


## Clicks while the camera follows the run do not interrupt it: the turn, the pitch and the height go on as without
## the clicks. The hero runs to a point to the side of the view with all three on, and the point is clicked again
## every 0.4 s; the same run without the clicks (the mover sent to the points the clicks picked, at the same ticks)
## moves the body the same, and the camera must move the same too. A follow paused while it was not clear whether a
## press was a click or a hold stopped the camera at every click, and it started over.
func _check_follow_through_clicks() -> void:
	print("\n== clicks do not interrupt the follow: the turn, the pitch and the height")
	var defaults := [_rig.follow_time, _rig.follow_pitch_angle, _rig.follow_pitch_time, _rig.follow_zoom_level,
		_rig.follow_zoom_time]
	var zoom_before := _rig.get_zoom()
	_rig.follow_time = 1.1
	_rig.follow_pitch_angle = -deg_to_rad(30.0)
	_rig.follow_pitch_time = 1.1
	_rig.follow_zoom_level = 0.3
	_rig.follow_zoom_time = 1.1
	var clicked := await _follow_with_clicks({})
	var direct := await _follow_with_clicks(clicked.picked)
	var apart := 0.0
	var yaw := 0.0
	var pitch := 0.0
	var zoom := 0.0
	for i in mini(clicked.yaw.size(), direct.yaw.size()):
		apart = maxf(apart, clicked.position[i].distance_to(direct.position[i]))
		yaw = maxf(yaw, absf(rad_to_deg(angle_difference(clicked.yaw[i], direct.yaw[i]))))
		pitch = maxf(pitch, absf(rad_to_deg(clicked.pitch[i] - direct.pitch[i])))
		zoom = maxf(zoom, absf(clicked.zoom[i] - direct.zoom[i]))
	var turned := absf(rad_to_deg(angle_difference(direct.yaw[0], direct.yaw[-1])))
	var pitched := absf(rad_to_deg(direct.pitch[-1] - direct.pitch[0]))
	var zoomed := absf(direct.zoom[-1] - direct.zoom[0])
	print(("%d clicks in 2 s, the bodies up to %.5f m apart; without the clicks the camera turned %.1f deg, pitched " +
			"%.1f deg and zoomed %.3f; with them it differs by up to %.3f deg, %.3f deg and %.4f") % [
			clicked.picked.size(), apart, turned, pitched, zoomed, yaw, pitch, zoom])
	_expect(apart < 0.0001 and turned > 45.0 and pitched > 3.0 and zoomed > 0.05,
			"the run goes the same with and without the clicks, and the camera turns, pitches and zooms on it")
	_expect(yaw < 0.05 and pitch < 0.05 and zoom < 0.0005,
			"clicks do not interrupt the follow: the turn, the pitch and the height go on as without them")
	_rig.follow_movement = false
	_rig.follow_pitch = false
	_rig.follow_zoom = false
	_rig.follow_time = defaults[0]
	_rig.follow_pitch_angle = defaults[1]
	_rig.follow_pitch_time = defaults[2]
	_rig.follow_zoom_level = defaults[3]
	_rig.follow_zoom_time = defaults[4]
	await _zoom_to(zoom_before)


## Runs 15 m to the side of the view with the turn, the pitch and the height following, and clicks that point again
## every 0.4 s for 2 s; with [param replay] (tick -> point, as the clicks picked them) it sends the mover there instead.
## Every run starts from the same view. Returns the camera's yaw, pitch and zoom and the body's position after every
## tick, and the points the clicks picked.
func _follow_with_clicks(replay: Dictionary) -> Dictionary:
	_rig.follow_movement = false
	# Off, the pitch goes back to that of the zoom.
	_rig.follow_pitch = false
	_rig.follow_zoom = false
	_player.teleport(_strip(-5), Vector3.RIGHT)
	await _ticks(3)
	_rig.look_along(Vector3.FORWARD)
	await _zoom_to(0.55)
	await _settle_camera()
	_rig.follow_movement = true
	_rig.follow_pitch = true
	_rig.follow_zoom = true
	var target := _player.global_position + Vector3.RIGHT * 15.0
	var result := {yaw = PackedFloat32Array(), pitch = PackedFloat32Array(), zoom = PackedFloat32Array(),
		position = PackedVector3Array(), picked = {}}
	var now := [0]
	# The input sends the run after the body has moved in its tick; the replay sends it before the body moves in the
	# next one.
	var on_picked := func(point: Vector3) -> void: result.picked[now[0] + 1] = point
	_input.destination_picked.connect(on_picked)
	var screen := Vector2.ZERO
	for tick in 120:
		now[0] = tick
		if not replay.is_empty():
			if replay.has(tick):
				_mover.move_to(replay[tick])
		elif tick % 24 == 0:
			screen = _camera.unproject_position(target)
			_send_motion(screen, Vector2.ZERO)
			_send_button(MOUSE_BUTTON_LEFT, true, screen)
		elif tick % 24 == 6:
			_send_button(MOUSE_BUTTON_LEFT, false, screen)
		await _tree.physics_frame
		result.yaw.append(_rig.global_rotation.y)
		result.pitch.append(_rig.global_rotation.x)
		result.zoom.append(_rig.get_zoom())
		result.position.append(_player.global_position)
	_input.destination_picked.disconnect(on_picked)
	_mover.stop()
	await _ticks_until_stopped(120)
	return result


## Puts the camera at the zoom [param zoom] at once: a turn of the wheel of just that size, then snap().
func _zoom_to(zoom: float) -> void:
	_rig.snap()
	var change := zoom - _rig.get_zoom()
	if absf(change) > 0.00001:
		var position := _tree.root.get_final_transform() * (_tree.root.get_visible_rect().size / 2.0)
		for pressed: bool in [true, false]:
			var event := InputEventMouseButton.new()
			event.button_index = MOUSE_BUTTON_WHEEL_DOWN if change > 0.0 else MOUSE_BUTTON_WHEEL_UP
			event.pressed = pressed
			event.factor = absf(change) / _rig.zoom_step
			event.position = position
			event.global_position = position
			Input.parse_input_event(event)
		await _frames(2)
	_rig.snap()


## While a press may still be a click, the cursor stays where the mouse put it, also while the camera turns behind the
## run: a click does not move it under the player's hand, and a hold aims from where the cursor is when it starts. The
## hero runs to the side of the view with the follow on, and the button is pressed over the ground ahead and held. The
## turning camera carries the pressed spot across the screen meanwhile, and the hold runs toward the ground under the
## cursor where the hold starts, not toward the spot pressed.
func _check_press_leaves_cursor() -> void:
	print("\n== a press that may still be a click leaves the cursor in place while the camera turns")
	var default_time := _rig.follow_time
	_input.hold_mode = PointClickMoveInput.HoldMode.STEER
	_input.keep_aim_on_camera_turn = true
	_player.teleport(_strip(-5), Vector3.RIGHT)
	await _ticks(3)
	_rig.look_along(Vector3.FORWARD)
	await _settle_camera()
	_rig.follow_movement = true
	_rig.follow_time = 1.1
	_mover.move_to(_strip(10))
	await _ticks(18)
	var screen := _camera.unproject_position(_player.global_position + Vector3(3, 0, -3))
	_send_motion(screen, Vector2.ZERO)
	_send_button(MOUSE_BUTTON_LEFT, true, screen)
	# The press reaches the input in the next tick.
	await _tree.physics_frame
	var view_at_press := _camera_forward()
	var pressed_way := _flat(_ground_under(screen) - _player.global_position).normalized()
	await _wait_until(func() -> bool: return _mover.is_steering(), 30)
	var camera_turn := _flat_angle(view_at_press, _camera_forward())
	var hold_way := _flat(_ground_under(screen) - _player.global_position).normalized()
	await _ticks(20)
	var heading := _mover.get_heading()
	var off_hold := _flat_angle(heading, hold_way)
	var off_press := _flat_angle(heading, pressed_way)
	_send_button(MOUSE_BUTTON_LEFT, false, screen)
	await _ticks_until_stopped(120)
	_rig.follow_movement = false
	_rig.follow_time = default_time
	print(("while the press could still be a click the camera turned %.1f deg; the hold runs %.1f deg off the ground " +
			"under the cursor where it started, %.1f deg off the spot pressed") % [camera_turn, off_hold, off_press])
	_expect(camera_turn > 10.0, "the camera turns behind the run while a press may still be a click")
	_expect(off_hold < 4.0 and off_press > 8.0,
			"the cursor stayed in place: the hold runs toward the ground under it where it starts, not the spot pressed")


## The ground at the height of the character's feet under [param screen] position.
func _ground_under(screen: Vector2) -> Vector3:
	var hit: Variant = Plane(Vector3.UP, _player.global_position.y).intersects_ray(
			_camera.project_ray_origin(screen), _camera.project_ray_normal(screen))
	return hit if hit != null else _player.global_position


static func _flat(vector: Vector3) -> Vector3:
	return Vector3(vector.x, 0.0, vector.z)


## After the camera has been rotated with the right button, the follow waits. RMB + D walks to the camera's right with
## the turn and the tilt alignment on; RMB released a moment before D: while the character brakes, the camera neither
## turns nor tilts, and after the stop the wait is over. With follow_wait_after_rotate off, the camera swings behind
## the braking run and tilts. A tap of the button does not start the wait; turning the setting off, snap() and a
## teleport end it. A hold that goes on after RMB, steered by the mouse, is not a new run: the wait lasts until the stop.
func _check_camera_waits_after_rotate() -> void:
	print("\n== the follow waits after the camera has been rotated with the right button")
	var input := _input
	var keys_before := input.keys_with_camera
	var pitch_angle := _rig.follow_pitch_angle
	input.keys_with_camera = PointClickMoveInput.KeysMode.TURN
	_rig.follow_movement = true
	_rig.follow_pitch = true
	# Not the pitch of the wheel at the start (about 40°): the alignment has work to do.
	_rig.follow_pitch_angle = -deg_to_rad(20.0)
	var waiting := await _brake_after_rotate()
	_rig.follow_wait_after_rotate = false
	var resumed := await _brake_after_rotate()
	_rig.follow_wait_after_rotate = true

	# A run to the east; the teleport below jumps 3 m back along it, where the ground is clear.
	_mover.steer(Vector3.RIGHT)
	await _ticks(30)
	var after_tap := await _press_right(1)
	var after_press := await _press_right(15)
	_rig.follow_wait_after_rotate = false
	var off_ends := not _rig.is_follow_waiting()
	_rig.follow_wait_after_rotate = true
	await _press_right(15)
	_rig.snap()
	var snap_ends := not _rig.is_follow_waiting()
	await _press_right(15)
	_player.global_position += Vector3(-3, 0, 0)
	await _ticks(2)
	var teleport_ends := not _rig.is_follow_waiting()
	_mover.stop()
	await _ticks_until_stopped(60)

	# LMB + RMB, then RMB released and LMB held on, the mouse steering: the same run goes on.
	await _teleport(Vector3(-8, 0, 0))
	_rig.look_along(Vector3.RIGHT)
	await _settle_camera()
	var size := _tree.root.get_visible_rect().size
	var screen := Vector2(size.x * 0.5, size.y * 0.3)
	_send_motion(screen, Vector2.ZERO)
	_send_button(MOUSE_BUTTON_RIGHT, true, screen)
	await _tree.physics_frame
	_send_button(MOUSE_BUTTON_LEFT, true, screen)
	await _ticks(30)
	_send_button(MOUSE_BUTTON_RIGHT, false, screen)
	await _ticks(20)
	_send_motion(screen + Vector2(60, 0), Vector2(60, 0))
	await _ticks(30)
	var waits_on_hold := _rig.is_follow_waiting()
	_send_button(MOUSE_BUTTON_LEFT, false, screen + Vector2(60, 0))
	await _ticks_until_stopped(60)
	await _ticks(2)
	var ends_at_stop := not _rig.is_follow_waiting()
	input.keys_with_camera = keys_before
	_rig.follow_movement = false
	_rig.follow_pitch = false
	_rig.follow_pitch_angle = pitch_angle

	print(("RMB + D, RMB released 0.1 s before D: while braking the camera turned %.2f deg and tilted %.2f deg, " +
			"waiting %s, after the stop %s; with follow_wait_after_rotate off: turned %.1f deg, tilted %.1f deg. " +
			"Waiting after a tap %s, after 0.25 s %s; ended by turning the setting off %s, by snap() %s, by a teleport " +
			"%s. LMB held on after RMB, the mouse steering: waiting %s, over at the stop %s") % [waiting.turned,
		waiting.tilted, waiting.waited, waiting.waiting_after_stop, resumed.turned, resumed.tilted, after_tap,
		after_press, off_ends, snap_ends, teleport_ends, waits_on_hold, ends_at_stop])
	_expect(waiting.waited and waiting.turned < 0.3 and waiting.tilted < 0.3,
			"the camera neither turns nor tilts while the character brakes after the right button is released")
	_expect(not waiting.waiting_after_stop, "the wait is over when the character stops")
	_expect(not resumed.waited and resumed.turned > 10.0 and resumed.tilted > 2.0,
			"follow_wait_after_rotate off: the camera swings behind the braking run and tilts")
	_expect(not after_tap and after_press, "a tap of the right button does not start the wait, a press does")
	_expect(off_ends and snap_ends and teleport_ends, "turning the setting off, snap() and a teleport end the wait")
	_expect(waits_on_hold and ends_at_stop,
			"a hold that goes on after the right button is not a new run: the wait lasts until the stop")


## The follow turns the camera behind a run after the cursor. RMB pressed over that run looks around, and after it is
## released, LMB held on, the camera stays where it was left while the run keeps its course; a click ahead while the
## character still brakes starts a new run and brings the follow back.
func _check_look_around_waits() -> void:
	print("\n== looking around on a run after the cursor with the follow on: the camera waits after the right button")
	var default_time := _rig.follow_time
	_rig.follow_movement = true
	_rig.follow_time = 0.5
	await _teleport(Vector3(-8, 0, 0))
	_rig.look_along(Vector3.FORWARD)
	await _settle_camera()
	var screen := _camera.unproject_position(_player.global_position + Vector3(6, 0, 0))
	_send_motion(screen, Vector2.ZERO)
	_send_button(MOUSE_BUTTON_LEFT, true, screen)
	await _ticks(60)
	var behind := _camera_angle_to(Vector3.RIGHT)
	var heading := _mover.get_heading()
	_send_button(MOUSE_BUTTON_RIGHT, true, screen)
	await _ticks(2)
	# 240 px to the left at 0.25 °/px: the camera looks 60° to the left of the run.
	_send_motion(screen, Vector2(-240, 0))
	await _ticks(30)
	_send_button(MOUSE_BUTTON_RIGHT, false, screen)
	await _ticks(10)
	var left_at := _camera_angle_to(Vector3.RIGHT)
	await _ticks(60)
	var stays := _camera_angle_to(Vector3.RIGHT)
	var run_turn := _flat_angle(heading, _mover.get_heading())
	var waiting := _rig.is_follow_waiting()
	# A click ahead while the character still brakes: a new run, and the follow comes back without waiting for the stop.
	_send_button(MOUSE_BUTTON_LEFT, false, screen)
	await _ticks(2)
	var ahead := _camera.unproject_position(_player.global_position + _mover.get_heading() * 8.0)
	_send_motion(ahead, Vector2.ZERO)
	_send_button(MOUSE_BUTTON_LEFT, true, ahead)
	await _tree.physics_frame
	_send_button(MOUSE_BUTTON_LEFT, false, ahead)
	await _ticks(2)
	var speed_at_new_run := _mover.get_speed()
	var waiting_on_new_run := _rig.is_follow_waiting()
	await _ticks(60)
	var new_run_lag := _flat_angle(_camera_forward(), _mover.get_heading())
	await _ticks_until_stopped(180)
	_rig.follow_movement = false
	_rig.follow_time = default_time
	print(("the camera %.1f deg off the run before RMB; left %.1f deg off, 1 s later %.1f deg, waiting %s, the run " +
			"turned %.2f deg from before RMB; a click ahead at %.1f m/s: waiting %s, the camera %.1f deg off the run " +
			"1 s later") % [behind, left_at, stays, waiting, run_turn, speed_at_new_run, waiting_on_new_run,
		new_run_lag])
	_expect(behind < 5.0, "the follow turns the camera behind the run after the cursor")
	_expect(left_at > 50.0 and absf(stays - left_at) < 1.0 and waiting and run_turn < 2.0,
			"after looking around, the camera stays where it was left while the run keeps its course with LMB held")
	_expect(speed_at_new_run > _rig.follow_min_speed and not waiting_on_new_run and new_run_lag < 5.0,
			"a new run before the stop (a click ahead) brings the follow back")


## Presses the right button for [param ticks] ticks without moving the mouse. Returns whether the follow waits after
## the release.
func _press_right(ticks: int) -> bool:
	var center := _tree.root.get_visible_rect().size / 2.0
	_send_button(MOUSE_BUTTON_RIGHT, true, center)
	await _ticks(ticks)
	_send_button(MOUSE_BUTTON_RIGHT, false, center)
	await _tree.physics_frame
	return _rig.is_follow_waiting()


## From (-8, 0, 0), the camera looking north: RMB + D walk to the east for 1 s, the mouse turning the camera a little at
## first; then RMB is released, and D 0.1 s later. Returns how far the camera turned and tilted from the release until
## the character has stood for 0.2 s (degrees), and whether the follow waited after the release and after the stop.
func _brake_after_rotate() -> Dictionary:
	await _teleport(Vector3(-8, 0, 0))
	_rig.look_along(Vector3.FORWARD)
	await _settle_camera()
	var center := _tree.root.get_visible_rect().size / 2.0
	_send_motion(center, Vector2.ZERO)
	_send_button(MOUSE_BUTTON_RIGHT, true, center)
	Input.action_press(&"move_right")
	for i in 20:
		_send_motion(center, Vector2(2, 0))
		await _tree.physics_frame
	# The mouse smoothing settles before the release: whatever the camera does after it is the follow's.
	await _ticks(40)
	var yaw := _rig.rotation.y
	var pitch := _rig.rotation.x
	_send_button(MOUSE_BUTTON_RIGHT, false, center)
	await _ticks(6)
	Input.action_release(&"move_right")
	var waited := _rig.is_follow_waiting()
	await _ticks_until_stopped(60)
	await _ticks(12)
	return {
		turned = rad_to_deg(absf(angle_difference(yaw, _rig.rotation.y))),
		tilted = rad_to_deg(absf(_rig.rotation.x - pitch)),
		waited = waited,
		waiting_after_stop = _rig.is_follow_waiting(),
	}


## The horizontal angle between the camera's view and [param direction], in degrees.
func _camera_angle_to(direction: Vector3) -> float:
	return _flat_angle(_camera_forward(), direction)


func _check_camera() -> void:
	print("\n== camera")
	await _settle_camera()
	var distance_before := _camera.position.z
	var pitch_before := _rig.rotation.x
	# One wheel click is 0.1 of zoom: from the start (0.55) down through the middle.
	var pitches := PackedFloat32Array([_camera_pitch()])
	for i in 3:
		_send_button(MOUSE_BUTTON_WHEEL_UP, true, Vector2(576, 400))
		_send_button(MOUSE_BUTTON_WHEEL_UP, false, Vector2(576, 400))
		await _settle_camera()
		pitches.append(_camera_pitch())
	var distance_after_zoom := _camera.position.z
	var pitch_after_zoom := _rig.rotation.x
	print("zoom: distance %.2f -> %.2f; looks down by click %s deg" % [distance_before, distance_after_zoom,
		_fmt(pitches)])
	_expect(distance_after_zoom < distance_before - 1.0, "wheel up lowers the camera closer")
	_expect(pitch_after_zoom > pitch_before, "lowered camera looks flatter")
	_expect(pitches[2] < 30.0 and pitches[3] < 25.0,
			"below the middle the camera levels out fast: two clicks down under 30 degrees, three under 25")

	var level := await _drag_camera(Vector2(100, -40))
	var settings: GameSettings = _tree.root.get_node(^"Settings")
	settings.set_value(GameSettings.CAMERA_MOUSE_PITCH, true)
	var tilted := await _drag_camera(Vector2(0, -40))
	settings.set_value(GameSettings.CAMERA_MOUSE_PITCH, false)
	await _settle_camera()
	var pitch_back := rad_to_deg(_rig.rotation.x - pitch_after_zoom)
	print(("drag by default: yaw %+.1f deg, pitch %+.1f deg; with mouse pitch on: pitch %+.1f deg; " +
			"after it is off again: %+.2f deg from the wheel pitch") % [level.x, level.y, tilted.y, pitch_back])
	_expect(absf(level.x + 25.0) < 0.5 and absf(level.y) < 0.01,
			"by default dragging right by 100 px turns the view by 25 degrees and up does not tilt it")
	_expect(absf(tilted.y - 10.0) < 0.5, "with mouse pitch on dragging up by 40 px lowers the camera by 10 degrees")
	_expect(absf(pitch_back) < 0.01, "turning mouse pitch off returns the camera to the pitch of the wheel")


## A framing profile: the curves a profile is made with frame exactly as the rig's own settings, the bend at
## flatten_start_zoom included; the curves set the pitch and the distance over the zoom, the whole domain of a curve
## spanning the zoom; an empty curve leaves its part to the settings, also after saving and loading; removing the
## profile while playing gives the settings back, and a new profile keeps the mouse pitch within the limits.
func _check_framing_profile() -> void:
	print("\n== framing profile")
	var worst_pitch := 0.0
	var worst_distance := 0.0
	# Near and far pitch, flatten_start_zoom and flatten_end_zoom: the demo's, others, a bend at the top, no bend.
	for settings: Array in [[-22.0, -55.0, 0.5, 0.2], [-30.0, -70.0, 0.6, 0.1], [-15.0, -60.0, 1.0, 0.0],
			[-25.0, -50.0, 0.3, 0.4]]:
		var plain := OrbitCameraRig.new()
		plain.near_pitch = deg_to_rad(settings[0])
		plain.far_pitch = deg_to_rad(settings[1])
		plain.flatten_start_zoom = settings[2]
		plain.flatten_end_zoom = settings[3]
		var profiled := OrbitCameraRig.new()
		profiled.framing = OrbitCameraFraming.new()
		profiled.framing.pitch_curve = OrbitCameraFraming.make_pitch_curve(settings[0], settings[1], settings[2],
				settings[3])
		for step in 1001:
			var zoom := step / 1000.0
			worst_pitch = maxf(worst_pitch,
					absf(rad_to_deg(profiled.get_zoom_pitch(zoom) - plain.get_zoom_pitch(zoom))))
			worst_distance = maxf(worst_distance,
					absf(profiled.get_zoom_distance(zoom) - plain.get_zoom_distance(zoom)))
		plain.free()
		profiled.free()
	print(("curves made from four sets of settings, against the settings: pitch off by up to %.6f deg, " +
			"distance by up to %.6f m") % [worst_pitch, worst_distance])
	_expect(worst_pitch < 0.001 and worst_distance < 0.0001,
			"the curves of a profile made from the settings frame exactly as the settings, also a new profile")

	var zoom_before := _rig.get_zoom()
	var profile := OrbitCameraFraming.new()
	var pitch_curve := Curve.new()
	pitch_curve.min_value = -90.0
	pitch_curve.max_value = 0.0
	pitch_curve.max_domain = 10.0
	# A straight line from -20 to -60 degrees over a domain of 10: -4 degrees per unit.
	pitch_curve.add_point(Vector2(0.0, -20.0), -4.0, -4.0)
	pitch_curve.add_point(Vector2(10.0, -60.0), -4.0, -4.0)
	profile.pitch_curve = pitch_curve
	profile.distance_curve = null
	_rig.framing = profile
	await _zoom_to(0.25)
	await _settle_camera()
	var curve_pitch := _camera_pitch()
	var settings_distance := _camera.position.z
	profile.distance_curve = OrbitCameraFraming.make_distance_curve(6.0, 26.0)
	await _settle_camera()
	var curve_distance := _camera.position.z
	_rig.framing = null
	await _settle_camera()
	var back_pitch := _camera_pitch()
	var back_distance := _camera.position.z
	var expected_back := -rad_to_deg(_rig.get_zoom_pitch(0.25))
	print(("at zoom 0.25 with a pitch curve over a domain of 10: pitch %.2f deg, distance without a distance curve " +
			"%.2f m, with one from 6 to 26 m %.2f m; the profile removed: pitch %.2f deg (the settings give %.2f), " +
			"distance %.2f m") % [curve_pitch, settings_distance, curve_distance, back_pitch, expected_back,
		back_distance])
	_expect(absf(curve_pitch - 30.0) < 0.05, "the pitch curve sets the pitch, its whole domain spanning the zoom")
	_expect(absf(settings_distance - lerpf(_rig.near_distance, _rig.far_distance, 0.25)) < 0.01,
			"without a distance curve the distance comes from the settings")
	_expect(absf(curve_distance - 11.0) < 0.01, "the distance curve sets the distance")
	_expect(absf(back_pitch - expected_back) < 0.05
			and absf(back_distance - lerpf(_rig.near_distance, _rig.far_distance, 0.25)) < 0.01,
			"removing the profile while playing gives the settings back")

	# The mouse pitch at the lower limit, then a profile that looks down steeper: the offset stays within the limits.
	_rig.mouse_pitch = true
	_rig._set_target_pitch_offset(-PI)
	var steep := OrbitCameraFraming.new()
	steep.pitch_curve = OrbitCameraFraming.make_pitch_curve(-70.0, -70.0, 0.5, 0.2)
	_rig.framing = steep
	var offset := rad_to_deg(_rig._target_pitch_offset)
	var lowest := rad_to_deg(_rig.min_pitch) + 70.0
	print("mouse pitch at the lower limit, then a profile at -70 deg: offset %.2f deg (the limit allows %.2f)" % [
		offset, lowest])
	_expect(absf(offset - lowest) < 0.01, "a new profile keeps the mouse pitch within the limits")
	_rig.framing = null
	_rig.mouse_pitch = false

	var emptied := OrbitCameraFraming.new()
	emptied.distance_curve = null
	var path := fixture_path("framing.tres")
	var saved := ResourceSaver.save(emptied, path) == OK
	var loaded := ResourceLoader.load(path, "", ResourceLoader.CACHE_MODE_IGNORE) as OrbitCameraFraming
	_expect(saved and loaded != null and loaded.distance_curve == null and loaded.pitch_curve != null
			and is_equal_approx(loaded.get_pitch(0.35), emptied.get_pitch(0.35)),
			"an emptied curve stays empty after saving and loading, the other one stays as it was")
	await _zoom_to(zoom_before)
	await _settle_camera()


## Drags the mouse with RMB held by [param motion] (in two events per frame) and waits until the camera settles.
## Returns how many degrees it turned (x) and lowered, looking flatter (y).
func _drag_camera(motion: Vector2) -> Vector2:
	var yaw_before := _rig.rotation.y
	var pitch_before := _rig.rotation.x
	_send_button(MOUSE_BUTTON_RIGHT, true, Vector2(576, 400))
	_send_motion(Vector2(576, 400), motion / 2.0)
	_send_motion(Vector2(576, 400), motion / 2.0)
	await _tree.physics_frame
	_send_button(MOUSE_BUTTON_RIGHT, false, Vector2(576, 400))
	await _settle_camera()
	return Vector2(rad_to_deg(angle_difference(yaw_before, _rig.rotation.y)),
			rad_to_deg(_rig.rotation.x - pitch_before))


## Runs after [method _check_camera]: the pitch set by the wheel levels out on the run, smoothly and without going
## past the angle.
func _check_camera_pitch_follow() -> void:
	print("\n== camera levels its pitch on the run")
	var default_time := _rig.follow_time
	var default_pitch_time := _rig.follow_pitch_time
	var run := await _watch_pitch_on_run(55.0, 0.5, 2.0)
	var past := _max(run.pitches) - 55.0
	print(("to 55 deg, follow_pitch_time 0.5, turning off: pitch (every 6th tick) %s; past the angle by %.3f deg; " +
			"camera angle to the run %.1f deg") % [_fmt(_every(run.pitches, 6)), past, run.yaw_angle])
	_expect(absf(run.pitches[-1] - 55.0) < 0.3 and past < 0.05,
			"levels the pitch set by the wheel to the chosen angle, without going past it")
	_expect(absf(run.yaw_angle - 90.0) < 0.5, "follow_movement off: levels the pitch only, does not turn")
	var limited := await _watch_pitch_on_run(89.0, 0.5, 2.0)
	var limit := -rad_to_deg(_rig.min_pitch)
	print("to 89 deg, starting from %.1f deg after the alignment was off: pitch -> %.1f deg (camera limit %.1f)" % [
		limited.pitches[0], limited.pitches[-1], limit])
	_expect(absf(limited.pitches[-1] - limit) < 0.3, "does not tilt past the camera limit")
	_expect(absf(limited.pitches[0] - run.pitches[0]) < 0.1,
			"turned off, the tilt alignment gives the camera back the pitch of the wheel")

	var held := await _hold_and_watch(default_time, true, Vector2.ZERO, 60.0)
	print(("hold, follow_time %.1f, pitch 60 deg: pitch %.1f -> %.1f deg in 1.25 s; camera %.1f deg behind the run; " +
			"heading turned %.2f deg") % [
		default_time, held.pitch_at_hold, held.pitch_after, held.camera_lag, held.heading_turn])
	_expect(absf(held.pitch_after - 60.0) < 0.25 * absf(held.pitch_at_hold - 60.0)
			and held.camera_lag < 0.25 * held.initial_lag,
			"on a left-button hold the camera turns behind the run and levels its pitch")
	_expect(held.heading_turn < 1.0, "the cursor keeps the aim while the pitch changes")
	_rig.follow_time = default_time
	_rig.follow_pitch_time = default_pitch_time


## The character stands at (-8, 0, 0) with the camera looking north, then runs east; the camera levels its pitch to
## [param angle] degrees down in [param pitch_time], with the follow off. Returns the camera pitch (degrees down) on
## every tick from the start of the run and the angle between the camera's view and the run at the end.
func _watch_pitch_on_run(angle: float, pitch_time: float, seconds: float) -> Dictionary:
	_rig.follow_pitch = false
	await _teleport(Vector3(-8, 0, 0))
	_rig.look_along(Vector3.FORWARD)
	await _settle_camera()
	_rig.follow_pitch = true
	_rig.follow_pitch_angle = -deg_to_rad(angle)
	_rig.follow_pitch_time = pitch_time
	var pitches := PackedFloat32Array([_camera_pitch()])
	_mover.move_to(Vector3(8, 0, 0))
	for i in roundi(seconds / DT):
		await _tree.physics_frame
		pitches.append(_camera_pitch())
	var yaw_angle := _camera_angle_to(Vector3.RIGHT)
	_rig.follow_pitch = false
	for i in 600:
		await _tree.physics_frame
		if not _mover.has_destination():
			break
	return {pitches = pitches, yaw_angle = yaw_angle}


## How far down the camera looks, in degrees.
func _camera_pitch() -> float:
	return -rad_to_deg(_rig.rotation.x)


## The height on the run: standing, the camera keeps the height the wheel set; running, it reaches follow_zoom_level
## smoothly, 95% of the way in about follow_zoom_time, never past it. With the pitch aligned too, the pitch stays at
## its angle while the height changes. The wheel changes the height as usual, and on the run it comes back; 0 is
## instant.
func _check_camera_zoom_follow() -> void:
	print("\n== camera aligns its height on the run")
	var defaults := [_rig.follow_zoom_level, _rig.follow_zoom_time, _rig.follow_pitch_angle, _rig.follow_pitch_time]
	await _teleport(_strip(-30))
	_rig.look_along(Vector3.RIGHT)
	await _settle_camera()
	var start := _rig.get_zoom()
	_rig.follow_zoom = true
	_rig.follow_zoom_level = 0.9
	_rig.follow_zoom_time = 0.8
	await _ticks(60)
	var standing := absf(_rig.get_zoom() - start)
	var raised := await _zooms_on_run(2.0)
	var way := 0.9 - start
	var reached_at := -1.0
	for i in raised.size():
		if reached_at < 0.0 and absf(0.9 - raised[i]) <= 0.05 * absf(way):
			reached_at = (i + 1) * DT
	var moved_at := -1.0
	for i in raised.size():
		if moved_at < 0.0 and absf(raised[i] - start) > 0.001:
			moved_at = (i + 1) * DT
	# In its first 0.1 s the height covers only a little of the way: it starts smoothly (a pull straight to the level,
	# without the spring, would cover about a third of it).
	var first := absf(raised[mini(roundi(moved_at / DT) + 5, raised.size() - 1)] - start) / absf(way)

	# The pitch aligned too: it stays at 40° while the height goes down.
	_rig.follow_pitch = true
	_rig.follow_pitch_angle = -deg_to_rad(40.0)
	_rig.follow_pitch_time = 0.3
	await _zooms_on_run(1.0)
	_rig.follow_zoom_level = 0.3
	var pitches := PackedFloat32Array()
	var lowered := PackedFloat32Array()
	_mover.steer(Vector3.LEFT)
	for i in 120:
		await _tree.physics_frame
		pitches.append(_camera_pitch())
		lowered.append(_rig.get_zoom())
	_mover.stop()
	await _ticks_until_stopped(120)
	_rig.follow_pitch = false

	# The wheel while standing: two clicks down; on the run the height comes back.
	for i in 2:
		_send_button(MOUSE_BUTTON_WHEEL_UP, true, Vector2(576, 400))
		_send_button(MOUSE_BUTTON_WHEEL_UP, false, Vector2(576, 400))
	await _settle_camera()
	var wheeled := _rig.get_zoom()
	var back := await _zooms_on_run(2.0)
	# Instant.
	_rig.follow_zoom_time = 0.0
	_rig.follow_zoom_level = 0.6
	var instant := await _zooms_on_run(0.5)
	_rig.follow_zoom = false
	_rig.follow_zoom_level = defaults[0]
	_rig.follow_zoom_time = defaults[1]
	_rig.follow_pitch_angle = defaults[2]
	_rig.follow_pitch_time = defaults[3]
	await _teleport(Vector3.ZERO)

	print(("from %.2f, standing 1 s: changed by %.4f; on the run to 0.9 in follow_zoom_time 0.8: moved after %.2f s, " +
			"%.0f%% of the way in its first 0.1 s, 95%% in %.2f s from the start of the run, highest %.3f; with the " +
			"pitch at 40 deg, down to %.2f: pitch %.2f..%.2f deg; the wheel down to %.2f, after the run %.3f; " +
			"follow_zoom_time 0: %.3f after %d ticks") % [start, standing, moved_at, first * 100.0, reached_at,
		_max(raised), lowered[-1], _min(pitches), _max(pitches), wheeled, back[-1], instant[-1], instant.size()])
	_expect(standing < 0.001, "standing, the camera keeps the height the wheel set")
	_expect(absf(raised[-1] - 0.9) < 0.005 and _max(raised) <= 0.9001 and absf(reached_at - 0.8) < 0.35
			and first < 0.2,
			"on the run the height reaches the level smoothly, in about follow_zoom_time, never past it")
	_expect(absf(lowered[-1] - 0.3) < 0.01 and _max(pitches) - _min(pitches) < 0.2,
			"with the pitch aligned too, the pitch stays at its angle while the height changes")
	_expect(wheeled < 0.25 and absf(back[-1] - 0.3) < 0.01,
			"the wheel changes the height as usual, and on the run it comes back")
	_expect(absf(instant[-1] - 0.6) < 0.001, "follow_zoom_time 0: the height is reached at once")


## Runs east for [param seconds]: the zoom of the camera on every tick.
func _zooms_on_run(seconds: float) -> PackedFloat32Array:
	var zooms := PackedFloat32Array()
	_mover.steer(Vector3.RIGHT)
	for i in roundi(seconds / DT):
		await _tree.physics_frame
		zooms.append(_rig.get_zoom())
	_mover.stop()
	await _ticks_until_stopped(120)
	return zooms


## Up the staircase east of the platform: the character is put onto every stair at once, and with the demo's
## height_follow_time the camera rises along a smooth line: the change of its rise per frame is much smaller than
## without it, and on the platform it ends at the same height.
func _check_height_follow() -> void:
	print("\n== the camera glides up the stairs")
	var follow_time := _rig.height_follow_time
	var jerks := PackedFloat32Array()
	var ends := PackedFloat32Array()
	for time: float in [0.0, follow_time]:
		_rig.height_follow_time = time
		await _teleport(Vector3(36, 0, 18))
		_rig.snap()
		_arrived = false
		_mover.move_to(Vector3(26, 1.6, 18))
		var heights := PackedFloat32Array()
		while not _arrived and heights.size() < 300:
			await _tree.process_frame
			heights.append(_rig.global_position.y)
		await _settle_camera()
		var jerk := 0.0
		for i in range(2, heights.size()):
			jerk = maxf(jerk, absf(heights[i] - 2.0 * heights[i - 1] + heights[i - 2]))
		jerks.append(jerk)
		ends.append(_rig.global_position.y - _player.global_position.y)
	_rig.height_follow_time = follow_time
	await _teleport(Vector3.ZERO)
	print("height_follow_time 0: the rise per frame changes by up to %.3f m; %.2f s: by up to %.3f m; above the character at the end %.2f and %.2f m" % [
		jerks[0], follow_time, jerks[1], ends[0], ends[1]])
	_expect(follow_time > 0.0 and jerks[1] < 0.4 * jerks[0],
			"with the demo's height_follow_time the camera glides up the stairs")
	_expect(is_equal_approx(ends[0], _rig.focus_height) and is_equal_approx(ends[1], _rig.focus_height),
			"after the stairs the camera is at its height over the character")


## Time stands still (Engine.time_scale 0) while the camera follows a run with its turn, pitch and height: with the
## follow instant (times 0), and with the demo's times and no smoothing of the mouse and the wheel (sharpness 0). The
## camera stays where it is, no node of the scene gets a non-finite transform, and no errors come; when time goes on,
## the camera, turned away meanwhile, turns behind the run again.
func _check_follow_time_stopped() -> void:
	print("\n== time stands still while the camera follows the run")
	var defaults := [_rig.follow_movement, _rig.follow_pitch, _rig.follow_zoom, _rig.follow_time,
			_rig.follow_pitch_time, _rig.follow_zoom_time, _rig.follow_zoom_level, _rig.rotation_sharpness,
			_rig.zoom_sharpness]
	await _teleport(_strip(-30))
	await _settle_camera()
	_rig.follow_movement = true
	_rig.follow_pitch = true
	_rig.follow_zoom = true
	# The height stays where it is: the move is computed all the same.
	_rig.follow_zoom_level = _rig.get_zoom()
	var report := PackedStringArray()
	var still := true
	var clean := true
	var follows := true
	for instant: bool in [true, false]:
		_rig.follow_time = 0.0 if instant else defaults[3]
		_rig.follow_pitch_time = 0.0 if instant else defaults[4]
		_rig.follow_zoom_time = 0.0 if instant else defaults[5]
		_rig.rotation_sharpness = defaults[7] if instant else 0.0
		_rig.zoom_sharpness = defaults[8] if instant else 0.0
		await _teleport(_strip(-30))
		_mover.steer(Vector3.RIGHT)
		await _ticks(40)
		Engine.time_scale = 0.0
		var errors := _error_count()
		var broken := {}
		var before := []
		for i in 8:
			await _tree.physics_frame
			_find_non_finite(broken)
			if i == 1:
				# The frame in which the scale changed ran at full speed, and the first frame without time caught up
				# with its tick: from here on the camera stays.
				before = [_rig.global_transform, _camera.global_transform]
		var kept := _same_values([_rig.global_transform, _camera.global_transform], before)
		errors = _error_count() - errors
		# Turned away from the run: when time goes on, the follow turns the camera behind it again.
		_rig.look_along(Vector3.FORWARD)
		Engine.time_scale = 1.0
		await _ticks(90)
		var behind := _camera_angle_to(Vector3.RIGHT)
		_find_non_finite(broken)
		_mover.stop()
		await _ticks_until_stopped(60)
		report.append("%s: kept %s, non-finite %s, errors %d; then %.1f deg from behind the run" % [
			"instant" if instant else "no smoothing", kept, broken.keys(), errors, behind])
		still = still and kept
		clean = clean and broken.is_empty() and errors == 0
		follows = follows and behind < 15.0
	_rig.follow_movement = defaults[0]
	_rig.follow_pitch = defaults[1]
	_rig.follow_zoom = defaults[2]
	_rig.follow_time = defaults[3]
	_rig.follow_pitch_time = defaults[4]
	_rig.follow_zoom_time = defaults[5]
	_rig.follow_zoom_level = defaults[6]
	_rig.rotation_sharpness = defaults[7]
	_rig.zoom_sharpness = defaults[8]
	await _teleport(Vector3.ZERO)
	print("; ".join(report))
	_expect(still, "time stopped: the following camera stays where it is, also instant and without smoothing")
	_expect(clean, "no node gets a non-finite transform, and no errors come")
	_expect(follows, "when time goes on, the camera turns behind the run again")


## Time stands still (Engine.time_scale 0) while the follow waits after an orbit and the run goes on: when time goes on,
## the follow still waits and the camera stays where the mouse left it, until the stop, which ends the wait as always.
func _check_wait_time_stopped() -> void:
	print("\n== time stands still while the follow waits after an orbit")
	_rig.follow_movement = true
	await _teleport(_strip(-30))
	_rig.look_along(Vector3.FORWARD)
	await _settle_camera()
	# A run to the east with the camera looking north: without the wait the follow would turn the camera behind it.
	_mover.steer(Vector3.RIGHT)
	await _ticks(10)
	var waiting_before := await _press_right(15)
	var forward := _camera_forward()
	Engine.time_scale = 0.0
	for i in 8:
		await _tree.physics_frame
	Engine.time_scale = 1.0
	await _ticks(30)
	var waiting_after := _rig.is_follow_waiting()
	var turned := _flat_angle(_camera_forward(), forward)
	_mover.stop()
	await _ticks_until_stopped(60)
	await _ticks(2)
	var ends_at_stop := not _rig.is_follow_waiting()
	_rig.follow_movement = false
	await _teleport(Vector3.ZERO)
	print("waiting before %s, after time stood still %s, the camera turned %.1f deg meanwhile; over at the stop %s" % [
			waiting_before, waiting_after, turned, ends_at_stop])
	_expect(waiting_before and waiting_after and turned < 1.0,
			"after time stood still the follow still waits, and the camera stays where the mouse left it")
	_expect(ends_at_stop, "the stop ends the wait, as always")


## The hero's root turned (in the editor, or here by code by 120°): the camera turns in the world's axes, so a teleport
## that turns it looks along the given direction, and the model runs facing the run. Everything comes back after.
func _check_turned_hero() -> void:
	print("\n== the hero's root turned: the camera and the model keep the world's directions")
	_hero.rotation.y = deg_to_rad(120.0)
	_hero.teleport(_strip(-30), Vector3.RIGHT)
	await _ticks(2)
	var camera_off := _camera_angle_to(Vector3.RIGHT)
	var model_off := _flat_angle(_visual_forward(), Vector3.RIGHT)
	_mover.steer(Vector3.BACK)
	await _ticks(40)
	var run_off := _flat_angle(_visual_forward(), Vector3.BACK)
	var local := _player.get_local_movement()
	_mover.stop()
	await _ticks_until_stopped(60)
	_hero.rotation.y = 0.0
	await _teleport(Vector3.ZERO)
	print("camera %.1f deg and model %.1f deg from the facing; running: %.1f deg from the run, local movement %s" % [
			camera_off, model_off, run_off, local.snappedf(0.01)])
	_expect(camera_off < 1.0, "a teleport that turns the camera looks along the given direction")
	_expect(model_off < 1.0 and run_off < 3.0 and absf(local.x) < 0.05,
			"the model faces the given direction, then the run, which counts as running forward")


## OrbitCameraRig.rotating_changed emits on mouse press, release and end_rotation() without duplicates.
func _check_rotating_signal() -> void:
	print("\n== OrbitCameraRig rotating_changed")
	var events: Array[bool] = []
	var on_rotating := func(rotating: bool) -> void: events.append(rotating)
	_rig.rotating_changed.connect(on_rotating)
	var center := _tree.root.get_visible_rect().size / 2.0
	_send_button(MOUSE_BUTTON_RIGHT, true, center)
	await _ticks(2)
	var rotating_on := _rig.is_rotating()
	_send_button(MOUSE_BUTTON_RIGHT, false, center)
	await _ticks(2)
	var rotating_off := not _rig.is_rotating()
	_send_button(MOUSE_BUTTON_RIGHT, true, center)
	await _ticks(2)
	_rig.end_rotation()
	_rig.end_rotation()
	var after_end_rotation := not _rig.is_rotating()
	_send_button(MOUSE_BUTTON_RIGHT, false, center)
	await _ticks(2)
	_rig.rotating_changed.disconnect(on_rotating)
	print("events %s; end_rotation %s" % [events, after_end_rotation])
	_expect(events == [true, false, true, false] and rotating_on and rotating_off and after_end_rotation,
			"rotating_changed emits true/false on press, release and end_rotation without duplicates")
