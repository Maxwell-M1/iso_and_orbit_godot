extends "res://tests/check_suite.gd"
## Checks for addons/iso_orbit/cursors: CursorStyle baking (WebP, AtlasTexture, size clamping, proportional hotspots),
## platform DPI resolution (Windows/Linux vs macOS logical points), CursorController static zero-process mode,
## multi-frame animation ticking (loop, non-loop, shape switch reset, headless override), configuration warnings, and
## the demo CursorController wiring in main.tscn.

const STYLE_HAND := preload("res://shared/ui/cursors/cursor_hand.tres")
const STYLE_GEAR := preload("res://shared/ui/cursors/cursor_gear.tres")
const STYLE_TALK := preload("res://shared/ui/cursors/cursor_talk.tres")
# A controller whose display scale a check sets.
const SCALED_CONTROLLER := "extends CursorController\nvar fake_scale := 1.0\n" \
		+ "func get_effective_dpi_scale() -> float:\n\treturn fake_scale\n"


# The headless display always reports an arrow. Observe the control picked by the same cursor refresh instead.
class CursorRefreshProbe extends Control:
	var under_mouse := false

	func _has_point(_point: Vector2) -> bool:
		return under_mouse


func _checks() -> Array[Callable]:
	return [
		_check_style_baking_and_atlas,
		_check_dpi_resolution,
		_check_dpi_change_followed,
		_check_cursor_pixels_exact,
		_check_static_and_animated_controller,
		_check_fixed_cursor,
		_check_configuration_warnings,
		_check_demo_controller_wired,
		_check_window_reentry,
		_check_no_script_cycles,
		_check_controller_survives_reparent,
	]


func _check_fixed_cursor() -> void:
	print("\n== cursors: pinned frames, rebaking and teardown")
	var controller := CursorController.new()
	var style := _make_animated_style(3, 10.0, true)
	style.hotspot = Vector2(3, 11)
	controller.scale_with_dpi = false
	controller.bindings = [_make_binding(Input.CURSOR_DRAG, style)]
	_tree.root.add_child(controller)
	var point := Vector2(252, 163)
	var mode := Input.mouse_mode
	controller.pin_cursor(Input.CURSOR_DRAG, point)
	var pointer := controller._pointer
	var shape := controller.get_active_cursor_shape()
	controller.step_animation(0.0, shape)
	controller.step_animation(0.11, shape)
	var baked := controller.get_baked_cursor(Input.CURSOR_DRAG)
	_expect(shape == Input.CURSOR_DRAG and pointer.texture == baked.frames[1]
			and pointer.position == point and pointer.offset == -style.hotspot and Input.mouse_mode == mode,
			"pinning uses the active animation and hotspot without taking mouse capture")
	controller.cursor_scale = 1.5
	baked = controller.get_baked_cursor(Input.CURSOR_DRAG)
	_expect(pointer.texture == baked.frames[0] and pointer.offset == -Vector2(baked.hotspot)
			and pointer.position == point, "rebaking changes the frame and hotspot together")
	controller.pin_cursor(Input.CURSOR_HELP, point)
	_expect(pointer.texture == null, "a missing binding removes the old image")
	controller.pin_cursor(Input.CURSOR_DRAG, point)
	controller.enabled = false
	_expect(pointer.texture == null and not controller.is_processing(), "disabling clears a fixed pointer")
	controller.enabled = true
	controller.pin_cursor(Input.CURSOR_DRAG, point)
	_tree.root.remove_child(controller)
	_expect(pointer.texture == null, "leaving the tree drops the pinned frame")
	controller.free()


func _check_window_reentry() -> void:
	print("\n== cursors: re-entering the game window")
	var controller := _main.get_node("CursorController") as CursorController
	var overlay := CanvasLayer.new()
	overlay.layer = 100
	_tree.root.add_child(overlay)
	var probe := CursorRefreshProbe.new()
	probe.mouse_default_cursor_shape = Control.CURSOR_HELP
	overlay.add_child(probe)
	probe.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	await _frames(2)
	var applications := controller.get_applied_frame_count()
	controller.notification(Node.NOTIFICATION_WM_MOUSE_EXIT)
	probe.under_mouse = true
	await _frames(2)
	_expect(_tree.root.gui_get_hovered_control() != probe, "leaving the window does not refresh the cursor")
	probe.under_mouse = false
	# Window resets the arrow after notifying the nodes. Only a later refresh can see this new target.
	controller.notification(Node.NOTIFICATION_WM_MOUSE_ENTER)
	probe.under_mouse = true
	await _frames(2)
	_expect(_tree.root.gui_get_hovered_control() == probe,
			"re-entry resolves the cursor target after the window reset, without a mouse motion")
	_expect(controller.get_applied_frame_count() == applications, "re-entry does not reinstall cursor images")
	overlay.free()


## The scripts of the cursors package refer to one another without a cycle, their own class names included: in Godot
## 4.7 a cycle among scripts that load early leaks at exit.
func _check_no_script_cycles() -> void:
	print("\n== cursors: no cycles among the package scripts")
	var finder: GDScript = load("res://tests/debug_panels_checks.gd")
	var cycle: PackedStringArray = finder.find_cycle(finder.script_references("res://addons/iso_orbit/cursors/"))
	_expect(cycle.is_empty(), "no cycle among the scripts of the cursors package: %s" % " → ".join(cycle))


## The demo's CursorController keeps working when a game moves it to another parent: it keeps listening to its bindings
## and its cursors stay registered.
func _check_controller_survives_reparent() -> void:
	print("\n== cursors: a controller moved to another parent keeps working")
	var controller := _main.get_node(^"CursorController") as CursorController
	var shapes := controller.get_registered_shapes()
	var lost := _nodes_losing_connections(["res://addons/iso_orbit/cursors/"])
	await _frames(1)
	_expect(lost.is_empty(), "the controller keeps its signal connections: %s" % "; ".join(lost))
	_expect(not shapes.is_empty() and controller.get_registered_shapes() == shapes,
			"its cursors stay registered: %s, then %s" % [shapes, controller.get_registered_shapes()])


## The demo's cursor images are imported lossless: a cursor baked at the size of its image has the image's pixels
## exactly (in an exported game too, which has only the imported texture). A VRAM-compressed frame gets a warning.
func _check_cursor_pixels_exact() -> void:
	print("\n== cursors: a cursor keeps the pixels of its image")
	var differing := PackedStringArray()
	var demo := _main.get_node("CursorController") as CursorController
	for binding in demo.bindings:
		var style := binding.style
		var source_path := style.frames[0].resource_path
		var source := Image.load_from_file(ProjectSettings.globalize_path(source_path))
		source.convert(Image.FORMAT_RGBA8)
		var native_scale := float(maxi(source.get_width(), source.get_height())) / float(style.base_size)
		var baked: Image = (style.bake(native_scale).frames[0] as ImageTexture).get_image()
		if baked.get_size() != source.get_size():
			differing.append("%s (size %s)" % [source_path.get_file(), baked.get_size()])
			continue
		var worst := _worst_difference(source, baked)
		if worst > 1.5 / 255.0:
			differing.append("%s (off by %.0f/255)" % [source_path.get_file(), worst * 255.0])
	_expect(differing.is_empty(), "cursors baked at their image size keep its pixels: %s" % ", ".join(differing))
	# The comparison notices compression: a VRAM-compressed copy of the same image differs.
	var hand := Image.load_from_file(ProjectSettings.globalize_path(STYLE_HAND.frames[0].resource_path))
	hand.convert(Image.FORMAT_RGBA8)
	var lossy := hand.duplicate() as Image
	lossy.compress(Image.COMPRESS_S3TC)
	var lossy_style := CursorStyle.new()
	lossy_style.base_size = maxi(hand.get_width(), hand.get_height())
	lossy_style.frames = [ImageTexture.create_from_image(lossy)]
	var lossy_worst := _worst_difference(hand, (lossy_style.bake(1.0).frames[0] as ImageTexture).get_image())
	_expect(lossy_worst > 1.5 / 255.0, "a compressed copy is off by %.0f/255" % (lossy_worst * 255.0))
	var compressed := Image.create(64, 64, false, Image.FORMAT_RGBA8)
	compressed.fill(Color.WHITE)
	compressed.compress(Image.COMPRESS_S3TC)
	var style := CursorStyle.new()
	style.frames = [ImageTexture.create_from_image(compressed)]
	var controller := CursorController.new()
	controller.bindings = [_make_binding(Input.CURSOR_ARROW, style)]
	var warned := "\n".join(controller._get_configuration_warnings()).contains("VRAM-compressed")
	controller.free()
	_expect(compressed.is_compressed() and warned, "a VRAM-compressed frame gets a warning")


## CursorStyle bakes WebP and AtlasTexture frames with proportional hotspots and clamps sides to 16..256 px.
func _check_style_baking_and_atlas() -> void:
	print("\n== cursors: style baking, clamping, and AtlasTexture slicing")
	var baked_100 := STYLE_HAND.bake(1.0)
	var baked_150 := STYLE_GEAR.bake(1.5)
	var baked_200 := STYLE_TALK.bake(2.0)
	var baked_tiny := STYLE_HAND.bake(0.1)
	var baked_huge := STYLE_HAND.bake(10.0)
	var tex_100: ImageTexture = baked_100.frames[0]
	var tex_150: ImageTexture = baked_150.frames[0]
	var tex_200: ImageTexture = baked_200.frames[0]
	var tex_tiny: ImageTexture = baked_tiny.frames[0]
	var tex_huge: ImageTexture = baked_huge.frames[0]
	_expect(tex_100.get_size() == Vector2(48, 48) and baked_100.hotspot == Vector2(2, 2)
			and not bool(baked_100.animated),
			"100% scale bakes 48x48 static cursor with proportional hotspot")
	_expect(tex_150.get_size() == Vector2(72, 72) and baked_150.hotspot == Vector2(3, 3),
			"150% scale bakes 72x72 cursor")
	_expect(tex_200.get_size() == Vector2(96, 96) and baked_200.hotspot == Vector2(5, 3),
			"200% scale bakes 96x96 cursor with proportional non-square hotspot")
	_expect(tex_tiny.get_size() == Vector2(CursorStyle.MIN_CURSOR_SIZE, CursorStyle.MIN_CURSOR_SIZE)
			and tex_huge.get_size() == Vector2(CursorStyle.MAX_CURSOR_SIZE, CursorStyle.MAX_CURSOR_SIZE),
			"extreme scales clamp hardware cursor dimensions strictly to 16..256 px")

	# Two-cell horizontal sprite sheet via AtlasTexture: left red, right blue.
	var sheet_image := Image.create(64, 32, false, Image.FORMAT_RGBA8)
	sheet_image.fill_rect(Rect2i(0, 0, 32, 32), Color(1.0, 0.0, 0.0, 1.0))
	sheet_image.fill_rect(Rect2i(32, 0, 32, 32), Color(0.0, 0.0, 1.0, 1.0))
	var sheet_texture := ImageTexture.create_from_image(sheet_image)
	var atlas_a := AtlasTexture.new()
	atlas_a.atlas = sheet_texture
	atlas_a.region = Rect2(0, 0, 32, 32)
	var atlas_b := AtlasTexture.new()
	atlas_b.atlas = sheet_texture
	atlas_b.region = Rect2(32, 0, 32, 32)

	var atlas_style := CursorStyle.new()
	atlas_style.base_size = 32
	atlas_style.fps = 8.0
	atlas_style.frames = [atlas_a, atlas_b]
	var baked_atlas := atlas_style.bake(1.0)
	var frame_a := (baked_atlas.frames[0] as ImageTexture).get_image().get_pixel(16, 16)
	var frame_b := (baked_atlas.frames[1] as ImageTexture).get_image().get_pixel(16, 16)
	_expect(bool(baked_atlas.animated) and (baked_atlas.frames as Array).size() == 2
			and frame_a.r > 0.9 and frame_a.b < 0.1 and frame_b.b > 0.9 and frame_b.r < 0.1,
			"AtlasTexture frames crop their distinct regions into an animated cursor")


## DPI resolution applies the display scale on Windows and Linux and keeps 1.0 for the points of macOS; without a
## given scale, Windows reads the DPI of the window's screen.
func _check_dpi_resolution() -> void:
	print("\n== cursors: platform DPI resolution")
	var win_scale := CursorController.resolve_dpi_scale(true, "Windows", 1.5)
	var linux_scale := CursorController.resolve_dpi_scale(true, "Linux", 2.0)
	var mac_scale := CursorController.resolve_dpi_scale(true, "macOS", 2.0)
	var disabled_scale := CursorController.resolve_dpi_scale(false, "Windows", 2.0)
	var screen_scale := CursorController.resolve_dpi_scale(true, "Windows")
	_expect(is_equal_approx(win_scale, 1.5) and is_equal_approx(linux_scale, 2.0)
			and is_equal_approx(mac_scale, 1.0) and is_equal_approx(disabled_scale, 1.0),
			"Windows and Linux use display scale while macOS Retina stays 1.0 (logical points)")
	_expect(is_equal_approx(screen_scale, DisplayServer.screen_get_dpi() / 96.0),
			"on Windows the scale of the screen is its DPI over 96: %.2f" % screen_scale)


## On Windows a controller that follows the display scale checks it twice a second and rebakes its cursors when it has
## changed (the system does not tell about it); one that does not follow it does no work per frame.
func _check_dpi_change_followed() -> void:
	print("\n== cursors: a change of the display scale")
	if OS.get_name() != "Windows":
		print("  not on Windows: the system tells about a change of the scale there")
		return
	var script := GDScript.new()
	script.source_code = SCALED_CONTROLLER
	script.reload()
	var controller: CursorController = script.new()
	controller.bindings = [_make_binding(Input.CURSOR_POINTING_HAND, STYLE_HAND)]
	_tree.root.add_child(controller)
	await _frames(1)
	var checking := controller.is_processing()
	var before: Vector2i = controller.get_baked_cursor(Input.CURSOR_POINTING_HAND).size
	controller.set(&"fake_scale", 1.5)
	await _frames(roundi(CursorController.DPI_CHECK_INTERVAL * 60.0) + 6)
	var after: Vector2i = controller.get_baked_cursor(Input.CURSOR_POINTING_HAND).size
	controller.scale_with_dpi = false
	await _frames(1)
	var idle := not controller.is_processing()
	controller.free()
	_expect(checking and before == Vector2i(48, 48) and after == Vector2i(72, 72),
			"a scale changed from 1 to 1.5 rebakes the cursor from %s to %s" % [before, after])
	_expect(idle, "a static cursor that does not follow the scale does no work per frame")


## Static controllers disable _process; animated controllers tick only while active, honor loop, and reset on switch.
func _check_static_and_animated_controller() -> void:
	print("\n== cursors: static zero-process mode and animated frame stepping")
	var static_controller := CursorController.new()
	static_controller.scale_with_dpi = false
	static_controller.bindings = [_make_binding(Input.CURSOR_POINTING_HAND, STYLE_HAND)]
	_tree.root.add_child(static_controller)
	await _frames(1)

	var static_idle := not static_controller.is_processing()
	var size_before: Vector2i = static_controller.get_baked_cursor(Input.CURSOR_POINTING_HAND).size
	static_controller.cursor_scale = 1.5
	var size_after: Vector2i = static_controller.get_baked_cursor(Input.CURSOR_POINTING_HAND).size
	static_controller.enabled = false
	var cleared_when_off := static_controller.get_baked_cursor(Input.CURSOR_POINTING_HAND).is_empty()
	static_controller.enabled = true
	var restored_baked := static_controller.get_baked_cursor(Input.CURSOR_POINTING_HAND)
	var restored_when_on: bool = not restored_baked.is_empty() and restored_baked.size == Vector2i(72, 72)
	_expect(static_idle and size_before == Vector2i(48, 48) and size_after == Vector2i(72, 72)
			and cleared_when_off and restored_when_on,
			"static CursorController disables _process, rebuilds on cursor_scale, and restores on enable toggle")
	static_controller.free()

	# Animated style: 3 frames at 10 fps (0.1 s per frame), loop = true.
	var anim_style := _make_animated_style(3, 10.0, true)
	var controller := CursorController.new()
	controller.scale_with_dpi = false
	controller.bindings = [_make_binding(Input.CURSOR_DRAG, anim_style)]
	_tree.root.add_child(controller)
	await _frames(1)

	var anim_processing := controller.is_processing()
	var swaps_initial := controller.get_applied_frame_count()
	# Inactive shape does not advance animation or apply frames.
	var inactive_frame := controller.step_animation(0.25, Input.CURSOR_ARROW)
	var swaps_after_inactive := controller.get_applied_frame_count()

	# Activating CURSOR_DRAG starts at frame 0; sub-frame delta must not swap redundantly.
	var f0 := controller.step_animation(0.016, Input.CURSOR_DRAG)
	var swaps_at_f0 := controller.get_applied_frame_count()
	var f0_still := controller.step_animation(0.05, Input.CURSOR_DRAG)
	var swaps_subframe := controller.get_applied_frame_count()
	var f1 := controller.step_animation(0.06, Input.CURSOR_DRAG)
	var f2 := controller.step_animation(0.10, Input.CURSOR_DRAG)
	var f_wrap := controller.step_animation(0.10, Input.CURSOR_DRAG)
	var swaps_after_loop := controller.get_applied_frame_count()

	# Switching away and back resets the animation timer to frame 0.
	controller.step_animation(0.12, Input.CURSOR_DRAG)
	var away_frame := controller.step_animation(0.05, Input.CURSOR_ARROW)
	var reset_frame := controller.step_animation(0.016, Input.CURSOR_DRAG)
	_expect(anim_processing and inactive_frame == -1 and swaps_after_inactive == swaps_initial,
			"animated controller ticks in _process and ignores inactive cursor shapes")
	_expect(f0 == 0 and f0_still == 0 and swaps_subframe == swaps_at_f0
			and f1 == 1 and f2 == 2 and f_wrap == 0 and swaps_after_loop == swaps_at_f0 + 3,
			"looping animated cursor advances on frame boundaries only with zero redundant swaps")
	_expect(away_frame == -1 and reset_frame == 0,
			"leaving and re-entering an animated cursor shape resets playback to frame 0")

	# Non-looping animation holds the final frame without wrapping or further swaps.
	anim_style.loop = false
	controller.step_animation(0.016, Input.CURSOR_DRAG)
	controller.step_animation(0.11, Input.CURSOR_DRAG)
	controller.step_animation(0.11, Input.CURSOR_DRAG)
	var swaps_at_end := controller.get_applied_frame_count()
	var held_frame := controller.step_animation(0.5, Input.CURSOR_DRAG)
	var swaps_after_hold := controller.get_applied_frame_count()
	_expect(held_frame == 2 and swaps_after_hold == swaps_at_end,
			"non-looping animated cursor stops on its last frame with no extra swaps")

	# Headless override lets _process drive animation end-to-end without OS cursor queries.
	anim_style.loop = true
	controller.active_shape_override = int(Input.CURSOR_DRAG)
	var swaps_before_override := controller.get_applied_frame_count()
	var first_override_frame := -1
	for frame in 30:
		await _frames(1)
		if first_override_frame == -1:
			first_override_frame = controller.get_current_frame_index()
	var override_frame := controller.get_current_frame_index()
	var swaps_after_override := controller.get_applied_frame_count()
	controller.active_shape_override = -1
	_expect(swaps_after_override > swaps_before_override and override_frame != first_override_frame,
			"active_shape_override drives _process animation in headless runs: frame %d, then %d"
			% [first_override_frame, override_frame])

	controller.free()
	await _frames(1)


## Configuration warnings flag empty bindings, missing styles, empty frames, and duplicate shapes.
func _check_configuration_warnings() -> void:
	print("\n== cursors: configuration warnings")
	var controller := CursorController.new()
	var empty_warnings := controller._get_configuration_warnings()
	var broken := CursorBinding.new()
	broken.shape = Input.CURSOR_CROSS
	var empty_style_binding := CursorBinding.new()
	empty_style_binding.shape = Input.CURSOR_CROSS
	empty_style_binding.style = CursorStyle.new()
	controller.bindings = [broken, empty_style_binding]
	var invalid_warnings := controller._get_configuration_warnings()
	controller.bindings = [_make_binding(Input.CURSOR_POINTING_HAND, STYLE_HAND)]
	var clean_warnings := controller._get_configuration_warnings()
	_expect(empty_warnings.size() == 1 and invalid_warnings.size() == 3 and clean_warnings.is_empty(),
			"CursorController reports empty, missing-style, empty-frame, and duplicate-shape warnings accurately")
	controller.free()

	# A later static binding overriding an animated binding on the same shape keeps _process disabled.
	var override_ctrl := CursorController.new()
	override_ctrl.scale_with_dpi = false
	override_ctrl.bindings = [
		_make_binding(Input.CURSOR_POINTING_HAND, _make_animated_style(3, 10.0, true)),
		_make_binding(Input.CURSOR_POINTING_HAND, STYLE_HAND),
	]
	_tree.root.add_child(override_ctrl)
	await _frames(1)
	_expect(not override_ctrl.is_processing(),
			"duplicate shape overwritten by a static style keeps CursorController _process disabled")
	override_ctrl.free()


## All hardware pointers share a native canvas and a display scale. Both pan states point at the gem.
func _check_demo_controller_wired() -> void:
	print("\n== cursors: demo CursorController in main.tscn")
	var controller := _main.get_node_or_null("CursorController") as CursorController
	_expect(controller != null, "main.tscn contains CursorController")
	if controller == null:
		return
	_expect(_hero.cursor_controller == controller, "gameplay and the interface use the same cursor controller")
	var expected_side := roundi(48.0 * controller.get_effective_dpi_scale())
	var shapes: Array[Input.CursorShape] = [
		Input.CURSOR_ARROW, Input.CURSOR_POINTING_HAND, Input.CURSOR_DRAG, Input.CURSOR_CROSS, Input.CURSOR_HELP,
		Input.CURSOR_MOVE, Input.CURSOR_CAN_DROP,
	]
	for binding in controller.bindings:
		var style := binding.style
		var centered := binding.shape in [Input.CURSOR_MOVE, Input.CURSOR_CAN_DROP]
		_expect(style.frames[0].get_size() == Vector2(64, 64) and style.base_size == 48
				and (not centered or style.hotspot == Vector2(32, 32)),
				"source size, display size and hotspot of %s" % style.resource_path)
	var all_baked := true
	for shape in shapes:
		var baked := controller.get_baked_cursor(shape)
		if baked.is_empty() or baked.size != Vector2i(expected_side, expected_side):
			all_baked = false
	_expect(all_baked and controller.is_processing() == (OS.get_name() == "Windows"),
			"demo CursorController registers all seven 48 px base cursor shapes; its static frames need processing "
			+ "only for the check of the display scale on Windows")


# The largest difference of a channel between [param expected] and [param got], images of one size. The import gives
# pixels under 20/255 alpha the colour of the nearest opaque one (fix_alpha_border): their colour is not seen, only
# their alpha is compared.
static func _worst_difference(expected: Image, got: Image) -> float:
	var worst := 0.0
	for y in expected.get_height():
		for x in expected.get_width():
			var want := expected.get_pixel(x, y)
			var have := got.get_pixel(x, y)
			var difference := absf(have.a - want.a)
			if want.a8 >= 20:
				difference = maxf(difference, maxf(absf(have.r - want.r), maxf(absf(have.g - want.g),
						absf(have.b - want.b))))
			worst = maxf(worst, difference)
	return worst


static func _make_binding(shape: Input.CursorShape, style: CursorStyle) -> CursorBinding:
	var binding := CursorBinding.new()
	binding.shape = shape
	binding.style = style
	return binding


static func _make_animated_style(frame_count: int, rate: float, looping: bool) -> CursorStyle:
	var style := CursorStyle.new()
	style.base_size = 32
	style.fps = rate
	style.loop = looping
	var textures: Array[Texture2D] = []
	for index in frame_count:
		var img := Image.create(32, 32, false, Image.FORMAT_RGBA8)
		img.fill(Color(float(index + 1) / float(frame_count), 0.5, 0.25, 1.0))
		textures.append(ImageTexture.create_from_image(img))
	style.frames = textures
	return style
