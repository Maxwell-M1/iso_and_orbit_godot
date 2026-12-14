extends "res://tests/check_suite.gd"
## The settings window (F10): pause, keyboard focus, the released cursor, every tab reaches the nodes, dependent
## controls turn pale, reset to the default values, Esc.


## A window can discover that it is no longer needed during its ordinary opening hook.
class ClosingScreen extends UiScreen:
	func _screen_opened() -> void:
		request_close()


## The same cancellation remains valid after a synchronous departure and return of the root.
class ReenteredClosingScreen extends ClosingScreen:
	func _screen_opened() -> void:
		var ui := get_parent()
		var branch := ui.get_parent()
		branch.remove_child(ui)
		branch.add_child(ui)
		super._screen_opened()


func _checks() -> Array[Callable]:
	return [
		_check_settings_window,
		_check_ui_root_departure,
		_check_ui_saved_focus,
		_check_ui_opening_cancelled,
	]


## Closing from an opening hook cannot announce a stale window or leave the input gate disabled.
func _check_ui_opening_cancelled() -> void:
	print("\n== synchronous window cancellation")
	var ordinary := UiScreen.new()
	var ordinary_scene := PackedScene.new()
	ordinary_scene.pack(ordinary)
	ordinary.free()
	for screen_script: GDScript in [ClosingScreen, ReenteredClosingScreen]:
		var template: UiScreen = screen_script.new()
		var scene := PackedScene.new()
		scene.pack(template)
		template.free()
		var ui := UiRoot.new()
		ui.pause_game = false
		_tree.root.add_child(ui)
		var events: Array[StringName] = []
		var enabled: Array[bool] = [true]
		ui.screen_opened.connect(func(screen: UiScreen) -> void:
			enabled[0] = false
			events.append(&"opened" if screen.is_inside_tree() else &"stale_opened"))
		ui.screen_closed.connect(func(_screen: UiScreen) -> void:
			enabled[0] = true
			events.append(&"closed"))
		var errors := _error_count()
		var cancelled := ui.open(scene)
		await _frames(2)
		_expect(cancelled == null and events == [&"closed"] and enabled[0] and not ui.has_open_screens(),
				"an opening hook that requests closure emits no obsolete opened event, including after re-entry")
		var next := ui.open(ordinary_scene)
		_expect(next != null and next.is_inside_tree() and not enabled[0],
				"the same root still opens the next window and applies its input gate")
		ui.close_top()
		await _frames(2)
		_expect(events == [&"closed", &"opened", &"closed"] and enabled[0] and not _tree.paused
				and _error_count() == errors, "the next closure restores input without a stale focus callback or error")
		ui.free()


## A closing modal restores a live prior focus and still closes completely when that control has been freed.
func _check_ui_saved_focus() -> void:
	var template := UiScreen.new()
	var scene := PackedScene.new()
	scene.pack(template)
	template.free()
	for free_focus: bool in [false, true]:
		var ui := UiRoot.new()
		_tree.root.add_child(ui)
		var old_focus := Button.new()
		_tree.root.add_child(old_focus)
		old_focus.grab_focus()
		_expect(old_focus.has_focus(), "the underlying control has focus before opening the modal")
		var closed := [0]
		ui.screen_closed.connect(func(_screen: UiScreen) -> void: closed[0] += 1)
		var screen := ui.open(scene)
		if free_focus:
			old_focus.free()
		var errors := _error_count()
		ui.close_top()
		_expect(not ui.has_open_screens() and not screen.is_inside_tree() and closed[0] == 1 and not _tree.paused,
			"closing removes the modal, emits its closure and resumes the game even after its prior focus is freed")
		_expect(_error_count() == errors and (free_focus or old_focus.has_focus()),
			"focus restoration accepts a live control and safely ignores a freed one without an error")
		ui.free()
		if not free_focus:
			old_focus.free()
	await _frames(2)


## Leaving a UI root releases its own pause and pending focus, while retained windows resume on entry.
func _check_ui_root_departure() -> void:
	print("\n== UI pause and focus ownership on departure")
	var template := UiScreen.new()
	var button := Button.new()
	button.name = "InitialFocus"
	button.focus_mode = Control.FOCUS_ALL
	button.size = Vector2(120, 30)
	template.add_child(button)
	button.owner = template
	template.initial_focus = button
	var scene := PackedScene.new()
	scene.pack(template)
	template.free()
	var ui := UiRoot.new()
	_tree.root.add_child(ui)
	ui.open(scene)
	_expect(_tree.paused, "an ordinary UI root owns the pause it starts")
	await _frames(2)
	ui.free()
	_expect(not _tree.paused, "freeing the UI root releases its owned pause")
	_tree.paused = false
	for variant in 3:
		ui = UiRoot.new()
		_tree.root.add_child(ui)
		var errors := _error_count()
		if variant == 1:
			_tree.process_frame.connect(func() -> void: _tree.root.remove_child(ui), CONNECT_ONE_SHOT)
		var screen := ui.open(scene)
		if variant != 1:
			_tree.root.remove_child(ui)
		if variant == 2:
			_expect(not _tree.paused, "same-frame departure releases the owned pause immediately")
			_tree.root.add_child(ui)
			await _frames(2)
			_expect(_error_count() == errors, "same-frame re-entry replaces the old focus subscription without errors")
			_expect(_tree.paused and screen.initial_focus.has_focus(),
					"same-frame re-entry gives the active retained screen its pause and focus")
			ui.close_top()
			_expect(not _tree.paused, "same-frame retention does not lose ownership of the renewed pause")
			ui.free()
			continue
		await _frames(2)
		_expect(not _tree.paused, "a retained UI root releases its pause while it is outside the tree")
		_expect(_error_count() == errors, "a departed UI root never takes focus through an absent viewport")
		_tree.root.add_child(ui)
		await _frames(2)
		_expect(_tree.paused and screen.initial_focus.has_focus(),
				"a returning UI root reacquires its pause and gives its retained window initial focus")
		ui.close_top()
		_expect(not _tree.paused, "closing the retained window releases the renewed pause")
		ui.free()
	_tree.paused = true
	ui = UiRoot.new()
	_tree.root.add_child(ui)
	ui.open(scene)
	_tree.root.remove_child(ui)
	_expect(_tree.paused, "departure preserves a pause that another owner started")
	_tree.root.add_child(ui)
	ui.close_top()
	_expect(_tree.paused, "closing after re-entry still preserves another owner's pause")
	ui.free()
	_tree.paused = false
	ui = UiRoot.new()
	ui.pause_game = false
	_tree.root.add_child(ui)
	ui.open(scene)
	_expect(not _tree.paused, "a UI root with pausing disabled never acquires the pause")
	ui.free()
	_expect(not _tree.paused, "freeing a nonpausing UI root leaves the game running")
	ui = UiRoot.new()
	_tree.root.add_child(ui)
	ui.open(scene)
	ui.pause_game = false
	ui.close_top()
	_expect(not _tree.paused, "closing releases an owned pause even after the pause policy changes")
	ui.free()
	_tree.paused = false
	await _frames(2)


func _check_settings_layout(screen: UiScreen) -> void:
	var tabs := screen.find_child("Tabs") as TabContainer
	var pages: Array[StringName] = []
	for index in tabs.get_tab_count():
		var page := tabs.get_tab_control(index)
		pages.append(page.name)
		var list := page.get_node("Page/List") as VBoxContainer
		var grouped := false
		var compact := true
		for child in list.get_children():
			if child is Label:
				continue
			grouped = child is SettingGroup and child.get_child_count() > 0
			if not grouped:
				break
			compact = compact and child.focus_mode == Control.FOCUS_NONE \
					and child.get_theme_constant(&"separation") == list.get_theme_constant(&"separation")
		_expect(grouped, "%s keeps every setting in a group" % page.name)
		_expect(compact, "%s groups share the list spacing and skip keyboard focus" % page.name)
	_expect(pages == [&"Gameplay", &"Camera", &"Character", &"Interface", &"Graphics", &"Rendering",
			&"Image", &"Sound", &"Network", &"Updates"], "related settings stay together with Updates last")
	_expect(tabs.get_tab_title(4) == "Display" and tabs.get_tab_title(5) == "Graphics",
			"the display and graphics captions still match their pages")
	var pan := screen.find_child("CameraPan")
	for pair: Array in [["MousePitch", "KeepAim"], ["AlignPitch", "AlignHeight"], ["KeepOut", "PullIn"]]:
		_expect(screen.find_child(pair[0]).get_parent() == screen.find_child(pair[1]).get_parent(),
				"%s and %s share a camera group" % pair)
	var group := pan.get_parent() as VBoxContainer
	_expect(group is SettingGroup and group.get_child(0) == pan
			and screen.find_child("PanRequireButton").get_parent() == group
			and screen.find_child("PanHint").get_parent() == group
			and screen.find_child("PanButtonHint").get_parent() == group
			and screen.find_child("MousePitch").get_parent() != group,
			"the pan switch heads its group with both hints and no unrelated controls")


func _check_pan_settings(screen: UiScreen, settings: GameSettings) -> void:
	var pan := screen.find_child("CameraPan") as CheckButton
	var inverted := screen.find_child("PanInverted") as CheckButton
	var require_button := screen.find_child("PanRequireButton") as CheckButton
	_expect(require_button != null, "the player can opt into holding the drag button with C")
	_expect(pan != null and inverted != null, "the camera tab offers pan and direction switches")
	if pan == null or inverted == null or require_button == null:
		return
	_expect(pan.key == GameSettings.CAMERA_PAN and inverted.key == GameSettings.CAMERA_PAN_INVERTED,
			"the two switches are bound to the pan and direction settings")
	var mode := screen.find_child("PanReturn") as OptionButton
	var speed := screen.find_child("PanSpeed") as HSlider
	var hint := screen.find_child("PanHint") as Label
	var button_hint := screen.find_child("PanButtonHint") as Label
	var drag := InputNames.of_action(_rig.pan_drag_action)
	_expect(require_button.key == GameSettings.CAMERA_PAN_REQUIRE_BUTTON and not require_button.button_pressed
			and not GameSettings.DEFAULTS[require_button.key] and not _rig.pan_require_button
			and require_button.text.contains(drag) and hint.visible and not button_hint.visible
			and hint.text.contains(InputNames.of_action(_rig.pan_modifier_action)) and not hint.text.contains(drag),
			"the default hint and controls show key pan without the drag button")
	_expect(pan.button_pressed and _rig.pan_enabled and not inverted.button_pressed and not _rig.pan_inverted
			and GameSettings.DEFAULTS[pan.key] and not GameSettings.DEFAULTS[inverted.key],
			"the demo starts with pan on and inversion off in the scene, preferences and controls")
	require_button.button_pressed = true
	_expect(_rig.pan_require_button and settings.get_value(require_button.key)
			and not hint.visible and button_hint.visible and button_hint.text.contains(drag),
			"requiring a button updates the gesture and shows the matching binding")
	inverted.button_pressed = true
	_expect(_rig.pan_inverted and settings.get_value(inverted.key), "inverting pan updates the camera and preference")
	pan.button_pressed = false
	_expect(not _rig.pan_enabled and not settings.get_value(pan.key) and mode.disabled and not speed.editable
			and inverted.disabled and require_button.disabled and button_hint.modulate.a < 1.0
			and hint.modulate.a < 1.0 and mode.get_parent().modulate.a < 1.0
			and speed.get_parent().modulate.a < 1.0, "turning pan off locks and dims all dependent rows and the hint")
	var saved := GameSettings.new()
	saved.path = fixture_path("camera-pan.cfg")
	saved.set_value(pan.key, settings.get_value(pan.key))
	saved.set_value(inverted.key, settings.get_value(inverted.key))
	saved.set_value(require_button.key, settings.get_value(require_button.key))
	saved.save()
	var restored := GameSettings.new()
	restored.path = saved.path
	_expect(not restored.get_value(pan.key) and restored.get_value(inverted.key)
			and restored.get_value(require_button.key), "all pan switches survive reloading a settings file")
	saved.free()
	restored.free()
	pan.button_pressed = true
	_expect(_rig.pan_enabled and not mode.disabled and speed.editable and not inverted.disabled and _rig.pan_inverted
			and not require_button.disabled and _rig.pan_require_button and button_hint.modulate.a == 1.0
			and mode.get_parent().modulate.a == 1.0 and speed.get_parent().modulate.a == 1.0
			and hint.modulate.a == 1.0, "turning pan back on keeps the direction and restores the controls")
	settings.set_value(pan.key, 0)
	settings.set_value(inverted.key, "true")
	settings.set_value(require_button.key, "true")
	_expect(_rig.pan_enabled and not _rig.pan_inverted and pan.button_pressed and not inverted.button_pressed
			and not _rig.pan_require_button and not require_button.button_pressed and hint.visible,
			"non-boolean pan preferences fall back to scene defaults")


func _check_settings_window() -> void:
	var hint: DemoControlsHint = _main.get_node("ControlsHint")
	print("\n== settings window (F10)")
	var ui: UiRoot = _main.get_node("UiRoot")
	# Establish the first page at its top before testing the initial focus, independent of a remembered window view.
	var errors := _error_count()
	var previous := ui.open(ui.settings_screen)
	var initial_view := {"tab": &"Gameplay", "scroll_positions": {&"Gameplay": Vector2i.ZERO}}
	previous.call(&"restore_view_state", initial_view)
	previous.call(&"restore_view_state", initial_view)
	await _frames(3)
	_expect(_error_count() == errors, "restoring a window view again before layout keeps one pending focus callback")
	ui.close_top()
	await _frames(2)
	var parent := ui.get_parent()
	var index := ui.get_index()
	errors = _error_count()
	_tree.process_frame.connect(func() -> void: parent.remove_child(ui), CONNECT_ONE_SHOT)
	ui.open(ui.settings_screen)
	await _frames(3)
	_expect(not ui.is_inside_tree() and not _tree.paused and _error_count() == errors,
			"a remembered settings window never restores focus through a departed UI root")
	parent.add_child(ui)
	parent.move_child(ui, index)
	await _frames(2)
	ui.close_top()
	await _frames(2)
	var center := _tree.root.get_visible_rect().size / 2.0
	_send_motion(center, Vector2.ZERO)
	_send_button(MOUSE_BUTTON_RIGHT, true, center)
	await _frames(2)
	var rotating_before := _rig.is_rotating()
	_send_key(KEY_F10)
	await _frames(2)
	var screen := ui.get_top_screen()
	for frame in 4:
		if screen == null or _tree.root.gui_get_focus_owner() == screen.initial_focus:
			break
		await _frames(1)
	var opened := screen != null
	print("window open %s, paused %s, focus on %s; camera was rotating %s, now %s, mouse mode %d" % [
		opened, _tree.paused, _tree.root.gui_get_focus_owner(), rotating_before, _rig.is_rotating(), Input.mouse_mode])
	_expect(opened and _tree.paused, "F10 opens the settings window and pauses the game")
	if not opened:
		return
	_expect(_tree.root.gui_get_focus_owner() == screen.initial_focus, "keyboard focus is on the first setting")
	_check_settings_layout(screen)
	_expect(rotating_before and not _rig.is_rotating() and Input.mouse_mode == Input.MOUSE_MODE_VISIBLE,
			"opening the window ends camera rotation and frees the cursor")
	_send_button(MOUSE_BUTTON_RIGHT, false, center)

	(screen.find_child("LedgeGuard") as CheckButton).button_pressed = false
	# A headless window has no window mode to change, so only the setting is checked.
	var settings: GameSettings = _tree.root.get_node(^"Settings")
	var fullscreen := screen.find_child("Fullscreen") as CheckButton
	var fullscreen_available := not fullscreen.disabled
	fullscreen.button_pressed = true
	var max_fps := screen.find_child("MaxFps") as OptionButton
	max_fps.select(1)
	max_fps.item_selected.emit(1)
	var interpolation_default: bool = GameSettings.DEFAULTS[GameSettings.PHYSICS_INTERPOLATION]
	(screen.find_child("PhysicsInterpolation") as CheckButton).button_pressed = not interpolation_default
	(screen.find_child("FpsCounter") as CheckButton).button_pressed = false
	var panel_size := screen.find_child("DebugPanelSize") as OptionButton
	var tiny := panel_size.get_item_index(DebugPanelStyle.Size.TINY)
	panel_size.select(tiny)
	panel_size.item_selected.emit(tiny)
	var panel_style := load(DebugPanelStyle.DEFAULT_PATH) as DebugPanelStyle
	(screen.find_child("HideCursor") as CheckButton).button_pressed = false
	(screen.find_child("LookAround") as CheckButton).button_pressed = false
	var input := _input
	var pan_return := screen.find_child("PanReturn") as OptionButton
	var pan_speed := screen.find_child("PanSpeed") as HSlider
	var pan_speed_text := screen.find_child("PanSpeedValue") as Label
	_check_pan_settings(screen, settings)
	var turn_sensitivity := _rig.mouse_sensitivity
	_expect(pan_speed.value == 100.0 and pan_speed_text.text == "100%"
			and Vector2(pan_speed.min_value, pan_speed.max_value) == GameSettings.CAMERA_PAN_SPEED_RANGE,
			"the pan speed slider starts at 100% and matches the settings range")
	pan_speed.value = 175.0
	_expect(_rig.pan_speed == 175.0 and settings.get_value(GameSettings.CAMERA_PAN_SPEED) == 175.0
			and pan_speed_text.text == "175%" and _rig.mouse_sensitivity == turn_sensitivity,
			"pan speed changes independently of orbit sensitivity")
	_expect(pan_return.get_selected_id() == OrbitCameraRig.PanReturn.ON_MOVEMENT,
			"the camera stays offset until the hero moves by default")
	var on_release := pan_return.get_item_index(OrbitCameraRig.PanReturn.ON_RELEASE)
	pan_return.select(on_release)
	pan_return.item_selected.emit(on_release)
	_expect(_rig.pan_return == OrbitCameraRig.PanReturn.ON_RELEASE
			and settings.get_value(GameSettings.CAMERA_PAN_RETURN) == OrbitCameraRig.PanReturn.ON_RELEASE,
			"the camera return option changes the rig and the saved preference together")
	var follow_time := screen.find_child("FollowTime") as HSlider
	var follow_time_text := screen.find_child("FollowTimeValue") as Label
	var slider_locked := not follow_time.editable
	var pitch_angle := screen.find_child("AlignPitchAngle") as HSlider
	var pitch_time := screen.find_child("AlignPitchTime") as HSlider
	var pitch_slider_locked := not pitch_angle.editable and not pitch_time.editable
	(screen.find_child("AlignPitch") as CheckButton).button_pressed = true
	var pitch_unlocked := pitch_angle.editable and pitch_time.editable
	var turn_speed_still_locked := not follow_time.editable
	pitch_angle.value = 60.0
	pitch_time.value = 2.0
	var pitch_text := (screen.find_child("AlignPitchValue") as Label).text
	# A run toward the camera: its switch and its angle, locked while the camera does not follow the run.
	var toward := screen.find_child("FollowExceptToward") as CheckButton
	var toward_angle := screen.find_child("FollowExceptTowardAngle") as HSlider
	var toward_locked := toward.disabled and not toward_angle.editable
	(screen.find_child("CameraFollow") as CheckButton).button_pressed = true
	follow_time.value = 0.0
	var toward_unlocked := not toward.disabled and toward_angle.editable
	toward_angle.value = 45.0
	var toward_text := (screen.find_child("FollowExceptTowardValue") as Label).text
	var toward_set := rad_to_deg(_rig.follow_toward_camera_angle)
	toward.button_pressed = false
	var toward_off := rad_to_deg(_rig.follow_toward_camera_angle)
	var angle_locked_by_switch := not toward_angle.editable
	toward.button_pressed = true
	var toward_back := rad_to_deg(_rig.follow_toward_camera_angle)
	var fps_counter: Control = _main.get_node("DebugPanels/Dock/FpsCounter")
	print(("after the clicks: ledge guard %s, max_fps %d, interpolation %s, FPS counter %s, follow %s in %.1f s " +
			"(\"%s\"), slider locked while off %s") % [
		_player.ledge_guard.enabled, Engine.max_fps, _tree.physics_interpolation, fps_counter.visible,
		_rig.follow_movement, _rig.follow_time, follow_time_text.text, slider_locked])
	_expect(not _player.ledge_guard.enabled, "the ledge guard switch reaches the character")
	_expect(fullscreen_available and settings.get_value(GameSettings.FULLSCREEN),
			"the fullscreen switch is available outside the editor and changes its setting")
	_expect(Engine.max_fps == 30, "the FPS limit is applied")
	_expect(_tree.physics_interpolation != interpolation_default, "the physics interpolation switch reaches the engine")
	_expect(not fps_counter.visible, "the FPS counter hides")
	_expect(panel_style.size == DebugPanelStyle.Size.TINY, "the debug panel size reaches the panels' shared style")
	_expect(not input.hide_cursor_while_held, "the hide-cursor switch reaches the input")
	_expect(not input.look_around_while_held and not hint.is_line_shown(&"look"),
			"the look-around switch reaches the input, and its hint line hides")
	_expect(slider_locked and follow_time.editable and _rig.follow_movement and _rig.follow_time == 0.0
			and follow_time_text.text == "instant", "camera follow and its speed reach the camera")
	print(("a run toward the camera: locked while the follow is off %s, unlocked by it %s; %.0f deg (\"%s\") on " +
			"the camera, off %.0f deg (the angle locked %s), on again %.0f deg; slider %.0f..%.0f") % [toward_locked,
		toward_unlocked, toward_set, toward_text, toward_off, angle_locked_by_switch, toward_back,
		toward_angle.min_value, toward_angle.max_value])
	_expect(toward_locked and toward_unlocked and is_equal_approx(toward_set, 45.0) and toward_text == "45°"
			and toward_off == 0.0 and angle_locked_by_switch and is_equal_approx(toward_back, 45.0)
			and is_equal_approx(toward_angle.min_value, 5.0) and is_equal_approx(toward_angle.max_value, 60.0),
			"a run toward the camera: the switch and the angle (5-60 deg) reach the camera, off is 0 deg")
	print(("pitch: sliders locked while off %s, unlocked by it %s (the turn's speed still locked %s), follow_pitch %s " +
			"at %.1f deg (\"%s\") in %.1f s, slider %.0f..%.0f, camera limits %.1f..%.1f") % [
		pitch_slider_locked, pitch_unlocked, turn_speed_still_locked, _rig.follow_pitch,
		rad_to_deg(_rig.follow_pitch_angle), pitch_text, _rig.follow_pitch_time, pitch_angle.min_value,
		pitch_angle.max_value, -rad_to_deg(_rig.max_pitch), -rad_to_deg(_rig.min_pitch)])
	_expect(pitch_slider_locked and pitch_unlocked and turn_speed_still_locked and _rig.follow_pitch
			and is_equal_approx(_rig.follow_pitch_angle, deg_to_rad(-60.0)) and pitch_text == "60°"
			and is_equal_approx(_rig.follow_pitch_time, 2.0),
			"pitch alignment, its angle and its own speed reach the camera; the turn keeps its speed")
	_expect(is_equal_approx(pitch_angle.min_value, -rad_to_deg(_rig.max_pitch))
			and is_equal_approx(pitch_angle.max_value, -rad_to_deg(_rig.min_pitch)),
			"the pitch slider spans the camera limits")

	# The height: its level and its own speed, locked while it is off.
	var height_level := screen.find_child("AlignHeightLevel") as HSlider
	var height_time := screen.find_child("AlignHeightTime") as HSlider
	var height_locked := not height_level.editable and not height_time.editable
	(screen.find_child("AlignHeight") as CheckButton).button_pressed = true
	var height_unlocked := height_level.editable and height_time.editable
	height_level.value = 80.0
	height_time.value = 2.5
	var height_text := (screen.find_child("AlignHeightValue") as Label).text
	var height_time_text := (screen.find_child("AlignHeightTimeValue") as Label).text
	print("height: locked while off %s, unlocked by it %s, follow_zoom %s to %.2f (\"%s\") in %.1f s (\"%s\"), slider %.0f..%.0f" % [
		height_locked, height_unlocked, _rig.follow_zoom, _rig.follow_zoom_level, height_text, _rig.follow_zoom_time,
		height_time_text, height_level.min_value, height_level.max_value])
	_expect(height_locked and height_unlocked and _rig.follow_zoom and is_equal_approx(_rig.follow_zoom_level, 0.8)
			and height_text == "80%" and is_equal_approx(_rig.follow_zoom_time, 2.5) and height_time_text == "2.5 s"
			and is_equal_approx(height_level.min_value, 0.0) and is_equal_approx(height_level.max_value, 100.0),
			"height alignment, its level over the whole wheel range and its own speed reach the camera")

	var backward := screen.find_child("BackwardSlowdown") as HSlider
	backward.value = 50.0
	var backward_text := (screen.find_child("BackwardSlowdownValue") as Label).text
	print("backward slowdown 50%% (\"%s\"): backward_speed_multiplier %.2f" % [
		backward_text, _mover.settings.backward_speed_multiplier])
	_expect(is_equal_approx(_mover.settings.backward_speed_multiplier, 0.5) and backward_text == "50%",
			"the backward slowdown slider reaches the locomotion settings")
	var look := screen.find_child("Look") as OptionButton
	var appearance: CharacterAppearance = _player.get_node("Appearance")
	var look_default := look.get_selected_id()
	var expected_look: int = GameSettings.DEFAULTS[GameSettings.CHARACTER_LOOK]
	look.select(look.get_item_index(5))
	look.item_selected.emit(look.get_item_index(5))
	var look_applied := appearance.get_look()
	look.select(look.get_item_index(look_default))
	look.item_selected.emit(look.get_item_index(look_default))
	print("look list: %d items, selected %d by default; picking 5 gives the hero look %d, back to %d" % [
		look.item_count, look_default, look_applied, appearance.get_look()])
	_expect(look.item_count == 10 and look_default == expected_look and look_applied == 5
			and appearance.get_look() == expected_look,
			"the Character tab picks the hero look from the ten options")
	var camera_keys := screen.find_child("CameraKeys") as OptionButton
	var camera_steer_keys := screen.find_child("CameraSteerKeys") as OptionButton
	camera_keys.select(2)
	camera_keys.item_selected.emit(2)
	var turn_applied := input.keys_with_camera == PointClickMoveInput.KeysMode.TURN
	var backward_locked_by_turn := not backward.editable
	camera_keys.select(0)
	camera_keys.item_selected.emit(0)
	camera_steer_keys.select(2)
	camera_steer_keys.item_selected.emit(2)
	var steer_turn_applied := input.keys_with_camera_steer == PointClickMoveInput.KeysMode.TURN
	camera_steer_keys.select(0)
	camera_steer_keys.item_selected.emit(0)
	print(("controls tab: right button keys %s (hint %s), both buttons keys %s (hint %s); " +
			"backward slider locked by TURN %s") % [
		input.keys_with_camera, hint.is_line_shown(&"keys"), input.keys_with_camera_steer,
		hint.is_line_shown(&"strafe"),
		backward_locked_by_turn])
	_expect(turn_applied and steer_turn_applied and input.keys_with_camera == PointClickMoveInput.KeysMode.OFF
			and input.keys_with_camera_steer == PointClickMoveInput.KeysMode.OFF and not hint.is_line_shown(&"keys")
			and not hint.is_line_shown(&"strafe"), "both key lists reach the input, OFF hides their hints")
	_expect(backward_locked_by_turn and not backward.editable,
			"the backward slowdown works only for sidestepping with the right button")

	var sprint_bonus := screen.find_child("SprintBonus") as HSlider
	var actions := _actions
	var jump_height := screen.find_child("JumpHeight") as HSlider
	var sprint_mode := screen.find_child("SprintMode") as OptionButton
	var fatigue := screen.find_child("Fatigue") as CheckButton
	var duration := screen.find_child("SprintDuration") as HSlider
	jump_height.value = 1.5
	sprint_mode.select(1)
	sprint_mode.item_selected.emit(1)
	duration.value = 8.0
	fatigue.button_pressed = false
	var duration_locked := not duration.editable
	print(("character tab: jump_height %.1f, Shift mode %d, sprint_tires %s, sprint_duration %.1f, " +
			"duration slider locked without fatigue %s") % [
		_player.jump_height, actions.sprint_mode, _player.sprint_tires, _player.sprint_duration, duration_locked])
	_expect(is_equal_approx(_player.jump_height, 1.5) and actions.sprint_mode == CharacterActionInput.SprintMode.TOGGLE
			and not _player.sprint_tires and is_equal_approx(_player.sprint_duration, 8.0) and duration_locked,
			"jump height, Shift mode, fatigue and its duration reach the character; no fatigue locks the duration")
	var bonus_unlocked := sprint_bonus.editable
	(screen.find_child("Jump") as CheckButton).button_pressed = false
	(screen.find_child("Sprint") as CheckButton).button_pressed = false
	var bonus_locked := not sprint_bonus.editable and sprint_mode.disabled and fatigue.disabled \
			and not jump_height.editable
	sprint_bonus.value = 80.0
	var bonus_text := (screen.find_child("SprintBonusValue") as Label).text
	print(("character tab: can_jump %s, jump hint %s; can_sprint %s, sprint hint %s, bonus slider %s -> %s; " +
			"bonus 80%% (\"%s\") -> multiplier %.2f") % [
		_player.can_jump, hint.is_line_shown(&"jump"), _player.can_sprint, hint.is_line_shown(&"sprint"),
		"unlocked" if bonus_unlocked else "locked", "locked" if bonus_locked else "unlocked", bonus_text,
		_mover.settings.sprint_speed_multiplier])
	_expect(not _player.can_jump and not hint.is_line_shown(&"jump"),
			"the jump switch reaches the character, its hint hides")
	_expect(not _player.can_sprint and not hint.is_line_shown(&"sprint") and bonus_unlocked and bonus_locked,
			"the sprint switch reaches the character, its hint hides, its controls lock (and jump height without jump)")
	# The hint panel keeps its size: the switched-off lines leave empty places above the speed, which stays last.
	var hint_lines: PackedStringArray = hint.get_hint().lines
	var hint_panel := _main.get_node("DebugPanels/Dock/Controls") as DebugPanel
	var shown_count := hint.lines.filter(func(line: DemoHintLine) -> bool: return hint.is_line_shown(line.id)).size()
	var shown_texts := hint_lines.slice(0, shown_count)
	var empty_places := hint_lines.slice(shown_count, hint.lines.size())
	_expect(hint_lines.size() == hint.lines.size() + 1 and hint_lines[-1] == hint.get_speed_text()
			and shown_count < hint.lines.size() and not shown_texts.has("")
			and Array(empty_places).all(func(text: String) -> bool: return text.is_empty())
			and hint_panel.get_missing_paths().is_empty(),
			"the hint panel keeps its size: switched-off lines leave empty places, the speed stays last: %s"
			% hint_lines)
	_expect(is_equal_approx(_mover.settings.sprint_speed_multiplier, 1.8) and bonus_text == "+80%",
			"sprint bonus 80% makes the sprint 1.8 times faster")
	var hover_switch := screen.find_child("Hover") as CheckButton
	var footsteps := screen.find_child("SoundFootsteps") as CheckButton
	var hover: CharacterHover = _player.get_node("Visual/Hover")
	var walking := not hover.enabled and not footsteps.disabled
	hover_switch.button_pressed = true
	var floating := hover.enabled and footsteps.disabled
	hover_switch.button_pressed = false
	var walking_again := not hover.enabled and not footsteps.disabled
	print("character tab: walking %s, the floating switch on: floating with the footsteps sound locked %s, off: walking %s" % [
		walking, floating, walking_again])
	_expect(walking and floating and walking_again,
			"the floating switch reaches the hero; the footsteps sound switch locks while the hero floats")

	var master := AudioServer.get_bus_index(&"Master")
	var volume := screen.find_child("SoundVolume") as HSlider
	var volume_default := AudioServer.get_bus_volume_db(master)
	volume.value = 50.0
	var volume_half := AudioServer.get_bus_volume_db(master)
	volume.value = 0.0
	var muted := AudioServer.is_bus_mute(master)
	var volume_text := (screen.find_child("SoundVolumeValue") as Label).text
	print("volume: 100%% -> %.1f dB, 50%% -> %.1f dB, 0%% -> muted %s (\"%s\")" % [
		volume_default, volume_half, muted, volume_text])
	_expect(is_zero_approx(volume_default) and absf(volume_half - linear_to_db(0.5)) < 0.01 and muted
			and volume_text == "off",
			"the volume slider sets the Master bus: 50% is 6 dB down, 0 mutes")
	var sounds: CharacterSounds = _player.get_node("Sounds")
	# Each switch goes to the position opposite to its default value.
	var sound_switches := {
		SoundFootsteps = GameSettings.SOUND_FOOTSTEPS, SoundJump = GameSettings.SOUND_JUMP,
		SoundSprint = GameSettings.SOUND_SPRINT,
	}
	var flipped := []
	for name: String in sound_switches:
		var flip: bool = not GameSettings.DEFAULTS[sound_switches[name]]
		(screen.find_child(name) as CheckButton).button_pressed = flip
		flipped.append(flip)
	print("sound tab, every switch flipped from its default: footsteps %s, jump %s, sprint %s" % [
		sounds.footsteps_enabled, sounds.jump_enabled, sounds.sprint_enabled])
	_expect([sounds.footsteps_enabled, sounds.jump_enabled, sounds.sprint_enabled] == flipped,
			"the sound switches reach the character sounds")

	var ui_scale := screen.find_child("UiScale") as HSlider
	var ui_scale_text := screen.find_child("UiScaleValue") as Label
	var scale_default := _tree.root.content_scale_factor
	var expected_scale: float = GameSettings.DEFAULTS[GameSettings.UI_SCALE] / 100.0
	ui_scale.drag_started.emit()
	ui_scale.value = 80.0
	var scale_while_dragging := _tree.root.content_scale_factor
	var text_while_dragging := ui_scale_text.text
	ui_scale.drag_ended.emit(true)
	var scale_after_drag := _tree.root.content_scale_factor
	ui_scale.value = 100.0
	var scale_at_once := _tree.root.content_scale_factor
	print(("UI scale: default %.2f, while dragging to 80%% %.2f (\"%s\"), after release %.2f, " +
			"by keys to 100%% %.2f; slider %d..%d") % [
		scale_default, scale_while_dragging, text_while_dragging, scale_after_drag, scale_at_once, ui_scale.min_value,
		ui_scale.max_value])
	_expect(is_equal_approx(scale_default, expected_scale) and is_equal_approx(ui_scale.min_value, 50.0)
			and is_equal_approx(ui_scale.max_value, 100.0), "UI scale: 50-100%, the default of the settings at start")
	_expect(is_equal_approx(scale_while_dragging, expected_scale) and text_while_dragging == "80%"
			and is_equal_approx(scale_after_drag, 0.8),
			"UI scale changes when the dragged slider is released, the label at once")
	_expect(is_equal_approx(scale_at_once, 1.0), "UI scale changes at once from the keyboard")

	var cursor_controller := _main.get_node("CursorController") as CursorController
	var cursor_scale := screen.find_child("CursorScale") as HSlider
	var cursor_scale_text := screen.find_child("CursorScaleValue") as Label
	cursor_scale.value = 150.0
	_expect(is_equal_approx(cursor_scale.min_value, 50.0) and is_equal_approx(cursor_scale.max_value, 200.0)
			and is_equal_approx(cursor_scale.step, 10.0) and cursor_scale_text.text == "150%"
			and is_equal_approx(cursor_controller.cursor_scale, 1.5),
			"cursor scale slider (50-200%, step 10%) reaches CursorController")

	var interaction_mode := screen.find_child("InteractionMode") as OptionButton
	var highlight_nearby := screen.find_child("HighlightNearby") as CheckButton
	var action_prompt := _main.get_node("Hud/ActionPrompt") as ActionPrompt
	interaction_mode.select(interaction_mode.get_item_index(GameSettings.InteractionMode.MOUSE_ONLY))
	interaction_mode.item_selected.emit(interaction_mode.selected)
	var mouse_only_applied := (_hero.interactable_pointer.enabled and _hero.click_to_interact.enabled
			and not action_prompt.enabled and highlight_nearby.disabled)
	interaction_mode.select(interaction_mode.get_item_index(GameSettings.InteractionMode.KEY_ONLY))
	interaction_mode.item_selected.emit(interaction_mode.selected)
	highlight_nearby.button_pressed = false
	var key_only_applied := (not _hero.interactable_pointer.enabled and not _hero.click_to_interact.enabled
			and action_prompt.enabled and not highlight_nearby.disabled
			and not bool(_main.call(&"is_highlight_nearby_enabled")))
	_expect(interaction_mode.item_count == 3 and mouse_only_applied and key_only_applied,
			"interaction mode and nearby highlight toggle switch mouse, key, and highlight state cleanly")

	# The framing profiles: the camera's own settings first, then the profiles of the folder by file name.
	var framing := screen.find_child("Framing") as OptionButton
	var framing_items := PackedStringArray()
	for item in framing.item_count:
		framing_items.append(framing.get_item_text(item))
	var far_view := framing_items.find("Far view")
	framing.select(far_view)
	framing.item_selected.emit(far_view)
	var far_view_used := (_rig.framing != null
			and _rig.framing.resource_path == GameSettings.CAMERA_FRAMING_FOLDER + "far_view.tres")
	settings.set_value(GameSettings.CAMERA_FRAMING, "removed.tres")
	var removed_gives_way: bool = (_rig.framing == null and framing.selected == 0
			and settings.get_value(GameSettings.CAMERA_FRAMING) == "")
	framing.select(far_view)
	framing.item_selected.emit(far_view)
	print("camera profiles %s; \"Far view\" chosen: given to the camera %s; a profile whose file is gone: %s" % [
		framing_items, far_view_used, "the camera's own settings" if removed_gives_way else "kept"])
	_expect(framing_items == PackedStringArray(["Standard", "Closer to the hero", "Far view", "Smooth tilt"]),
			"the camera profiles: the camera's own settings, then the profiles of the folder")
	_expect(far_view_used, "a chosen profile frames the camera at once")
	_expect(removed_gives_way, "a profile whose file is gone gives the camera its own settings")

	(screen.find_child("Reset") as Button).pressed.emit()
	await _frames(1)
	var keys_default: int = GameSettings.DEFAULTS[GameSettings.CAMERA_KEYS_MODE]
	var steer_keys_default: int = GameSettings.DEFAULTS[GameSettings.CAMERA_STEER_KEYS_MODE]
	_expect(_player.ledge_guard.enabled and not settings.get_value(GameSettings.FULLSCREEN) and Engine.max_fps == 0
			and _tree.physics_interpolation == interpolation_default
			and fps_counter.visible and panel_style.size == DebugPanelStyle.Size.MEDIUM
			and not _rig.follow_movement and not _rig.follow_pitch and input.hide_cursor_while_held
			and input.look_around_while_held == GameSettings.DEFAULTS[GameSettings.LOOK_AROUND]
			and hint.is_line_shown(&"look") == GameSettings.DEFAULTS[GameSettings.LOOK_AROUND]
			and max_fps.get_selected_id() == 0 and not pitch_angle.editable and not pitch_time.editable
			and not follow_time.editable and toward.button_pressed and toward.disabled and not toward_angle.editable
			and is_equal_approx(rad_to_deg(_rig.follow_toward_camera_angle),
					GameSettings.DEFAULTS[GameSettings.CAMERA_FOLLOW_EXCEPT_TOWARD_ANGLE])
			and is_equal_approx(_rig.follow_pitch_time, GameSettings.DEFAULTS[GameSettings.CAMERA_ALIGN_PITCH_TIME])
			and not _rig.follow_zoom and not height_level.editable and not height_time.editable
			and is_equal_approx(_rig.follow_zoom_level, GameSettings.DEFAULTS[GameSettings.CAMERA_ALIGN_HEIGHT_LEVEL] / 100.0)
			and is_equal_approx(_rig.follow_zoom_time, GameSettings.DEFAULTS[GameSettings.CAMERA_ALIGN_HEIGHT_TIME])
			and _rig.framing == null and framing.selected == 0
			and is_equal_approx(_tree.root.content_scale_factor, expected_scale)
			and _player.can_jump and _player.can_sprint and hint.is_line_shown(&"jump")
			and hint.is_line_shown(&"sprint")
			and is_equal_approx(_mover.settings.sprint_speed_multiplier, 1.5) and sprint_bonus.editable
			and is_equal_approx(_player.jump_height, 1.0)
			and actions.sprint_mode == CharacterActionInput.SprintMode.HOLD
			and _player.sprint_tires and is_equal_approx(_player.sprint_duration, 5.0) and jump_height.editable
			and not sprint_mode.disabled and not fatigue.disabled and duration.editable
			and input.keys_with_camera == keys_default and hint.is_line_shown(&"keys") == (keys_default != 0)
			and input.keys_with_camera_steer == steer_keys_default
			and hint.is_line_shown(&"strafe") == (steer_keys_default != 0)
			and camera_keys.get_selected_id() == keys_default and camera_steer_keys.get_selected_id() == steer_keys_default
			and [sounds.footsteps_enabled, sounds.jump_enabled, sounds.sprint_enabled] == flipped.map(
				func(flip: bool) -> bool: return not flip)
			and not AudioServer.is_bus_mute(master) and is_zero_approx(AudioServer.get_bus_volume_db(master))
			and is_equal_approx(_mover.settings.backward_speed_multiplier, 0.7)
			and not hover.enabled and not footsteps.disabled
			and interaction_mode.get_selected_id() == GameSettings.InteractionMode.BOTH
			and pan_return.get_selected_id() == OrbitCameraRig.PanReturn.ON_MOVEMENT
			and _rig.pan_return == OrbitCameraRig.PanReturn.ON_MOVEMENT
			and _rig.pan_speed == 100.0 and pan_speed.value == 100.0 and pan_speed_text.text == "100%"
			and not highlight_nearby.disabled and highlight_nearby.button_pressed
			and bool(_main.call(&"is_highlight_nearby_enabled"))
			and _hero.interactable_pointer.enabled and _hero.click_to_interact.enabled and action_prompt.enabled
			and is_equal_approx(cursor_controller.cursor_scale, 1.0) and cursor_scale_text.text == "100%"
			and backward.editable == (keys_default == PointClickMoveInput.KeysMode.SIDESTEP),
			"reset brings back the defaults, controls follow")

	_send_key(KEY_ESCAPE)
	await _frames(2)
	print("after Esc: window open %s, paused %s" % [ui.has_open_screens(), _tree.paused])
	_expect(not ui.has_open_screens() and not _tree.paused, "Esc closes the window and resumes the game")
