extends "res://tests/check_suite.gd"
## Image controls: authored appearance, private environment copies, immediate changes while paused, dependent rows,
## tab and scroll restoration, reset, persistence, bounded preferences and level changes.

const PRESET := "res://shared/world/lighting/world_environment_vibrant.tres"
const ISLAND := "res://shared/world/levels/island/island.tscn"
const MEADOW := "res://shared/world/levels/world/world.tscn"
const PREFERENCES := "res://.godot/image_settings_checks.cfg"
const CLASSIC := preload("res://shared/world/lighting/world_environment_classic.tres")


func _checks() -> Array[Callable]:
	return [_check_defaults, _check_lighting_presets, _check_live_controls, _check_reopen_and_reset,
		_check_preferences, _check_travel]


func _world() -> WorldLighting:
	return _levels.get_current_level() as WorldLighting


func _image_values(environment: Environment) -> Array:
	return [environment.tonemap_exposure, environment.adjustment_contrast, environment.adjustment_saturation,
		environment.glow_enabled, environment.glow_intensity, environment.ssao_enabled,
		environment.ambient_light_energy, environment.fog_enabled, environment.fog_density]


func _same_image_values(left: Array, right: Array) -> bool:
	if left.size() != right.size():
		return false
	for index in left.size():
		if left[index] is float or right[index] is float:
			if not is_equal_approx(float(left[index]), float(right[index])):
				return false
		elif left[index] != right[index]:
			return false
	return true


func _check_defaults() -> void:
	print("\n== image defaults: preserve the authored picture without sharing mutable presets")
	var world := _world()
	var source := load(PRESET) as Environment
	var active := world.world_environment.environment
	_expect(active != source and active.sky != source.sky, "the runtime environment and sky are private copies")
	var correction := active.adjustment_color_correction as GradientTexture1D
	var source_correction := source.adjustment_color_correction as GradientTexture1D
	_expect(correction != null and correction != source_correction
			and correction.gradient != source_correction.gradient,
			"external color correction and its gradient are private copies too")
	_expect(_same_image_values(_image_values(active), _image_values(source)) and is_equal_approx(world.sun.light_energy, 1.5),
			"the default image and sunlight match the authored level")
	_expect(active.tonemap_mode == source.tonemap_mode and is_equal_approx(active.tonemap_white, source.tonemap_white)
			and is_equal_approx(active.glow_strength, source.glow_strength)
			and active.fog_light_color.is_equal_approx(source.fog_light_color)
			and active.ambient_light_color.is_equal_approx(source.ambient_light_color)
			and (active.sky.sky_material as ProceduralSkyMaterial).sky_top_color.is_equal_approx(
				(source.sky.sky_material as ProceduralSkyMaterial).sky_top_color),
			"tone mapping, highlight response, sky and authored light colors stay intact")


func _open_image() -> Control:
	_send_key(KEY_F10)
	await _frames(3)
	var screen: Control = _main.get_node("UiRoot").get_top_screen()
	if screen == null:
		return null
	var tabs := screen.get_node("Center/Window/Layout/Tabs") as TabContainer
	tabs.current_tab = tabs.get_tab_idx_from_control(screen.find_child("Image"))
	tabs.get_tab_bar().grab_focus()
	await _frames(3)
	return screen


## Native defaults plus the authored values of the 1.3.0 Environment, independent of the shipped preset resource.
func _classic_reference() -> Environment:
	var reference := Environment.new()
	var sky := Sky.new()
	var material := ProceduralSkyMaterial.new()
	material.sky_top_color = Color(0.3, 0.5, 0.8)
	material.sky_horizon_color = Color(0.74, 0.8, 0.84)
	material.ground_bottom_color = Color(0.26, 0.32, 0.22)
	material.ground_horizon_color = Color(0.74, 0.8, 0.84)
	sky.sky_material = material
	reference.sky = sky
	reference.background_mode = Environment.BG_SKY
	reference.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	reference.tonemap_mode = Environment.TONE_MAPPER_AGX
	reference.ssao_enabled = true
	reference.fog_enabled = true
	reference.fog_light_color = Color(0.7, 0.77, 0.85)
	reference.fog_density = 0.004
	reference.fog_sky_affect = 0.0
	return reference


## Compare stored native values recursively, including sky and color correction, without requiring shared identities.
func _same_resource_values(left: Resource, right: Resource) -> bool:
	if left.get_class() != right.get_class():
		return false
	for property: Dictionary in left.get_property_list():
		if (not (property.usage & PROPERTY_USAGE_STORAGE)
				or property.name in ["resource_path", "resource_scene_unique_id"]):
			continue
		var first: Variant = left.get(property.name)
		var second: Variant = right.get(property.name)
		if first is Resource and second is Resource:
			if not _same_resource_values(first, second):
				return false
		elif first is float and second is float:
			if not is_equal_approx(first, second):
				return false
		elif first != second:
			return false
	return true


## Preset selection changes the whole lighting base, resets image adjustments and keeps independent quality choices.
func _check_lighting_presets() -> void:
	print("\n== complete lighting presets, manual adjustments and level travel")
	var settings: GameSettings = _tree.root.get_node(^"Settings")
	var source := load(PRESET) as Environment
	var kept_current := source.duplicate(true) as Environment
	var reference := _classic_reference()
	_expect(_same_resource_values(CLASSIC, reference),
			"the classic resource reproduces every stored 1.3.0 lighting value")
	var screen := await _open_image()
	var preset := screen.find_child("LightingPreset") as OptionButton
	_expect(settings.get_value(GameSettings.IMAGE_LIGHTING_PRESET) == 1 and preset.item_count == 2
			and preset.get_item_id(0) == 0 and preset.get_item_id(1) == 1 and preset.selected == 1
			and preset.get_parent().get_index() == 0
			and not (screen.find_child("LightingPresetHint") as Label).text.is_empty(),
			"the lighting list starts with classic, selects current by default and precedes the image adjustments")
	var redirected := [false]
	var redirect_key := [GameSettings.IMAGE_EXPOSURE]
	var redirect := func(key: StringName, _value: Variant) -> void:
		if key == redirect_key[0] and settings.get_value(GameSettings.IMAGE_LIGHTING_PRESET) == 0:
			if not redirected[0]:
				redirected[0] = true
				settings.set_value(GameSettings.IMAGE_LIGHTING_PRESET, 1)
	var apply_change: Callable
	var bound_changes: Array[Callable] = []
	for connection: Dictionary in settings.changed.get_connections():
		var consumer: Object = connection.callable.get_object()
		var script: Script = consumer.get_script() if consumer is Node else null
		if script != null and script.resource_path == "res://gdscript/demo/image_settings_applier.gd":
			apply_change = connection.callable
		elif script != null and script.resource_path in [
			"res://gdscript/ui/settings/setting_slider.gd",
			"res://gdscript/ui/settings/setting_check_button.gd",
			"res://gdscript/ui/settings/setting_option_button.gd",
		]:
			bound_changes.append(connection.callable)
	for variant in 4:
		redirect_key[0] = GameSettings.IMAGE_EXPOSURE if variant < 2 else GameSettings.IMAGE_GLOW
		var redirect_first := variant % 2 == 1
		redirected[0] = false
		settings.set_value(GameSettings.IMAGE_EXPOSURE, 1.7)
		settings.set_value(GameSettings.IMAGE_GLOW, false)
		if redirect_first:
			settings.changed.disconnect(apply_change)
			for change: Callable in bound_changes:
				settings.changed.disconnect(change)
		settings.changed.connect(redirect)
		if redirect_first:
			settings.changed.connect(apply_change)
			for change: Callable in bound_changes:
				settings.changed.connect(change)
		preset.select(0)
		preset.item_selected.emit(0)
		settings.changed.disconnect(redirect)
		_expect(redirected[0] and settings.get_value(GameSettings.IMAGE_LIGHTING_PRESET) == 1
				and _same_resource_values(_world().world_environment.environment, source)
				and is_equal_approx((screen.find_child("Exposure") as HSlider).value, 0.95)
				and preset.selected == 1 and (screen.find_child("Glow") as CheckButton).button_pressed,
				"a newer preset supersedes earlier callbacks in either subscription order, including its controls")
		settings.reset_to_defaults()
		_expect(_same_resource_values(_world().world_environment.environment, source)
				and is_equal_approx(_world().sun.light_energy, 1.5),
				"superseded preset callbacks cannot leave old defaults behind for the next reset")
	var reselected := [false]
	var reselect := func(key: StringName, value: Variant) -> void:
		if key == GameSettings.IMAGE_LIGHTING_PRESET and value == 0 and not reselected[0]:
			reselected[0] = true
			settings.set_value(GameSettings.IMAGE_LIGHTING_PRESET, 1)
			settings.set_value(GameSettings.IMAGE_LIGHTING_PRESET, 0)
			settings.set_value(GameSettings.IMAGE_EXPOSURE, 1.25)
	settings.changed.disconnect(apply_change)
	settings.changed.connect(reselect)
	settings.changed.connect(apply_change)
	preset.select(0)
	preset.item_selected.emit(0)
	settings.changed.disconnect(reselect)
	_expect(reselected[0] and settings.get_value(GameSettings.IMAGE_LIGHTING_PRESET) == 0
			and is_equal_approx(_world().world_environment.environment.tonemap_exposure, 1.25)
			and is_equal_approx((screen.find_child("Exposure") as HSlider).value, 1.25),
			"a stale preset event cannot erase later manual changes after switching away and back")
	settings.reset_to_defaults()
	settings.set_value(GameSettings.IMAGE_EXPOSURE, 1.7)
	settings.set_value(GameSettings.IMAGE_CONTRAST, 1.2)
	settings.set_value(GameSettings.GRAPHICS_SHADOW_DISTANCE, 85.0)
	settings.set_value(GameSettings.GRAPHICS_SHADOW_BLEND_SPLITS, true)
	preset.select(0)
	preset.item_selected.emit(0)
	var active := _world().world_environment.environment
	_expect(_same_resource_values(active, CLASSIC) and is_equal_approx(_world().sun.light_energy, 1.1)
			and _world().sun.light_color.is_equal_approx(Color(1.0, 0.95, 0.86)),
			"choosing classic replaces the full environment and sun, clearing earlier image adjustments")
	_expect(active != CLASSIC and active.sky != CLASSIC.sky
			and active.sky.sky_material != CLASSIC.sky.sky_material,
			"the classic environment, sky and sky material are private copies")
	_expect(is_equal_approx((screen.find_child("Exposure") as HSlider).value, 1.0)
			and is_equal_approx((screen.find_child("Contrast") as HSlider).value, 1.0)
			and not (screen.find_child("Glow") as CheckButton).button_pressed,
			"the image controls show the classic values immediately")
	_expect(is_equal_approx(_world().sun.directional_shadow_max_distance, 85.0)
			and _world().sun.directional_shadow_blend_splits,
			"choosing lighting preserves independent shadow quality choices")
	(screen.find_child("Contrast") as HSlider).value = 1.25
	_expect(active.adjustment_enabled and is_equal_approx(active.adjustment_contrast, 1.25),
			"manual contrast works even when the classic base has color adjustments disabled")
	(screen.find_child("Contrast") as HSlider).value = 1.0
	_expect(not active.adjustment_enabled, "neutral classic adjustments restore its unmodified color processing")
	(screen.find_child("Saturation") as HSlider).value = 1.5
	_expect(active.adjustment_enabled and is_equal_approx(active.adjustment_saturation, 1.5),
			"manual saturation also enables color processing on the classic base")
	(screen.find_child("Saturation") as HSlider).value = 1.0
	_expect(not active.adjustment_enabled, "returning saturation to neutral keeps classic color processing unchanged")
	_send_key(KEY_ESCAPE)
	await _frames(3)
	settings.set_value(GameSettings.IMAGE_LIGHTING_PRESET, 1)
	settings.set_value(GameSettings.IMAGE_EXPOSURE, 1.7)
	_world().tree_exited.connect(func(): settings.set_value(GameSettings.IMAGE_LIGHTING_PRESET, 0), CONNECT_ONE_SHOT)
	for path: String in [ISLAND, MEADOW]:
		var exposure := 1.0 if path == ISLAND else 1.15
		if path == MEADOW:
			settings.set_value(GameSettings.IMAGE_EXPOSURE, exposure)
		_levels.change_level(path)
		var started := Time.get_ticks_msec()
		while _levels.is_changing() and Time.get_ticks_msec() - started < 30000:
			await _tree.process_frame
		active = _world().world_environment.environment
		_expect(_world().scene_file_path == path and active.tonemap_mode == CLASSIC.tonemap_mode
				and active.ambient_light_source == CLASSIC.ambient_light_source
				and is_equal_approx(active.tonemap_exposure, exposure)
				and is_equal_approx(_world().sun.light_energy, 1.1)
				and settings.get_value(GameSettings.IMAGE_LIGHTING_PRESET) == 0,
				"preset selection during level exit and later manual adjustments reach " + path.get_file())
	settings.set_value(GameSettings.IMAGE_LIGHTING_PRESET, 1)
	_expect(_same_resource_values(_world().world_environment.environment, source)
			and is_equal_approx(_world().sun.light_energy, 1.5),
			"choosing current restores the complete authored lighting")
	settings.reset_to_defaults()
	_expect(settings.get_value(GameSettings.IMAGE_LIGHTING_PRESET) == 1
			and is_equal_approx(_world().sun.directional_shadow_max_distance, 70.0)
			and not _world().sun.directional_shadow_blend_splits,
			"reset returns to current lighting and retains the original shadow defaults after preset switches")
	_expect(_same_resource_values(CLASSIC, reference) and _same_resource_values(source, kept_current),
			"preset selection, manual changes and travel never alter either shared lighting resource")


func _check_live_controls() -> void:
	print("\n== image controls reach the active environment and sun while F10 pauses the world")
	var source := load(PRESET) as Environment
	var original := _image_values(source)
	var screen := await _open_image()
	_expect(screen != null and _tree.paused, "the Image tab is usable while the world is paused")
	if screen == null:
		return
	_expect(is_zero_approx((screen.get_node("Dim") as ColorRect).color.a),
			"image tuning shows the scene without the menu's dark overlay")
	var active := _world().world_environment.environment
	for item: Array in [["Exposure", 0.8, "tonemap_exposure"], ["Contrast", 1.2, "adjustment_contrast"],
			["Saturation", 1.8, "adjustment_saturation"], ["GlowIntensity", 0.3, "glow_intensity"],
			["LightInShadows", 1.2, "ambient_light_energy"], ["FogDensity", 0.01, "fog_density"]]:
		(screen.find_child(item[0]) as HSlider).value = item[1]
		_expect(is_equal_approx(float(active.get(item[2])), item[1]), item[0] + " changes the rendered environment immediately")
	(screen.find_child("SunBrightness") as HSlider).value = 1.05
	_expect(is_equal_approx(_world().sun.light_energy, 1.05), "sun brightness changes the current level's sun")
	(screen.find_child("Ssao") as CheckButton).button_pressed = false
	_expect(not active.ssao_enabled, "the ambient occlusion switch reaches the renderer")
	(screen.find_child("Glow") as CheckButton).button_pressed = false
	_expect(not active.glow_enabled and not (screen.find_child("GlowIntensity") as HSlider).editable
			and is_equal_approx((screen.find_child("GlowIntensityRow") as Control).modulate.a, 0.5),
			"disabling Glow also locks and dims its intensity row")
	(screen.find_child("Glow") as CheckButton).button_pressed = true
	_expect(active.glow_enabled and (screen.find_child("GlowIntensity") as HSlider).editable,
			"enabling Glow restores its control")
	(screen.find_child("FogEnabled") as CheckButton).button_pressed = false
	_expect(not active.fog_enabled and not (screen.find_child("FogDensity") as HSlider).editable,
			"disabling fog locks its density without losing the value")
	(screen.find_child("FogEnabled") as CheckButton).button_pressed = true
	_expect(active.fog_enabled and (screen.find_child("FogDensity") as HSlider).editable
			and is_equal_approx(active.fog_density, 0.01), "enabling fog keeps its density")
	_expect(_same_image_values(_image_values(source), original), "editing the image never changes the shared preset")


func _check_reopen_and_reset() -> void:
	print("\n== the image tab, its scroll and values survive reopening; reset restores the scene")
	var screen: Control = _main.get_node("UiRoot").get_top_screen()
	var page := screen.find_child("Image") as ScrollContainer
	page.scroll_vertical = 90
	await _frames(3)
	var scroll := page.scroll_vertical
	_send_key(KEY_ESCAPE)
	await _frames(3)
	_send_key(KEY_F10)
	await _frames(4)
	screen = _main.get_node("UiRoot").get_top_screen()
	var tabs := screen.get_node("Center/Window/Layout/Tabs") as TabContainer
	page = screen.find_child("Image") as ScrollContainer
	_expect(tabs.get_current_tab_control() == page and scroll > 0 and page.scroll_vertical == scroll,
			"reopening keeps the Image tab and its scroll position")
	_expect(is_equal_approx((screen.find_child("Exposure") as HSlider).value, 0.8)
			and is_equal_approx((screen.find_child("FogDensity") as HSlider).value, 0.01),
			"reopened controls show the current image values")
	tabs.current_tab = 0
	_expect(is_equal_approx((screen.get_node("Dim") as ColorRect).color.a, 0.45),
			"other tabs retain the original dimmed backdrop")
	tabs.current_tab = tabs.get_tab_idx_from_control(page)
	(screen.find_child("Reset") as Button).pressed.emit()
	await _frames(2)
	_expect(_same_image_values(_image_values(_world().world_environment.environment), _image_values(load(PRESET)))
			and is_equal_approx(_world().sun.light_energy, 1.5), "Reset returns every image setting to the authored picture")
	_expect((screen.find_child("GlowIntensity") as HSlider).editable
			and (screen.find_child("FogDensity") as HSlider).editable,
			"Reset also restores the dependent controls")
	_send_key(KEY_ESCAPE)
	await _frames(3)


func _check_preferences() -> void:
	print("\n== image preferences persist and reject unusable numeric values")
	# Only a project-local probe file is used. These nodes never enter the tree or read player preferences.
	var config := ConfigFile.new()
	config.set_value("image", "sun_energy", 999.0)
	config.set_value("image", "fog_density", -1.0)
	config.set_value("image", "exposure", NAN)
	config.set_value("image", "lighting_preset", 99)
	config.save(PREFERENCES)
	var invalid := GameSettings.new()
	invalid.path = PREFERENCES
	invalid.persistent = false
	_expect(is_equal_approx(invalid.get_value(GameSettings.IMAGE_SUN_ENERGY), 5.0)
			and is_zero_approx(invalid.get_value(GameSettings.IMAGE_FOG_DENSITY))
			and is_equal_approx(invalid.get_value(GameSettings.IMAGE_EXPOSURE), 0.95),
			"hand-edited preferences are bounded and a non-finite exposure uses its default")
	_expect(invalid.get_value(GameSettings.IMAGE_LIGHTING_PRESET) == 1,
			"an invalid saved lighting preset falls back to current")
	invalid.free()
	config.clear()
	config.save(PREFERENCES)
	var writer := GameSettings.new()
	writer.path = PREFERENCES
	writer.set_value(GameSettings.IMAGE_LIGHTING_PRESET, 0)
	writer.set_value(GameSettings.IMAGE_EXPOSURE, 1.25)
	writer.set_value(GameSettings.IMAGE_CONTRAST, 1.1)
	writer.set_value(GameSettings.IMAGE_SATURATION, 1.6)
	writer.set_value(GameSettings.IMAGE_GLOW, false)
	writer.set_value(GameSettings.IMAGE_GLOW_INTENSITY, 0.27)
	writer.set_value(GameSettings.IMAGE_SSAO, false)
	writer.set_value(GameSettings.IMAGE_SUN_ENERGY, 0.75)
	writer.set_value(GameSettings.IMAGE_AMBIENT_ENERGY, 1.1)
	writer.set_value(GameSettings.IMAGE_FOG, false)
	writer.set_value(GameSettings.IMAGE_FOG_DENSITY, 0.008)
	writer.save()
	var reader := GameSettings.new()
	reader.path = PREFERENCES
	reader.persistent = false
	var restored := true
	for key: StringName in GameSettings.DEFAULTS:
		if String(key).begins_with("image/"):
			restored = restored and reader.get_value(key) == writer.get_value(key)
	_expect(restored, "a fresh settings instance restores all saved image controls")
	_expect(reader.get_value(GameSettings.IMAGE_LIGHTING_PRESET) == 0,
			"a fresh settings instance restores the selected classic lighting preset")
	reader.free()
	writer.free()


func _check_travel() -> void:
	print("\n== image choices follow level changes; authored defaults are captured afresh")
	var settings: GameSettings = _tree.root.get_node(^"Settings")
	settings.set_value(GameSettings.IMAGE_EXPOSURE, 1.15)
	settings.set_value(GameSettings.IMAGE_SUN_ENERGY, 0.65)
	settings.set_value(GameSettings.IMAGE_AMBIENT_ENERGY, 1.05)
	settings.set_value(GameSettings.IMAGE_FOG, false)
	var previous := _world().world_environment.environment
	for path: String in [ISLAND, MEADOW]:
		var error := _levels.change_level(path)
		# Background loading progresses in real time; headless physics ticks can run much faster.
		var started := Time.get_ticks_msec()
		while _levels.is_changing() and Time.get_ticks_msec() - started < 30000:
			await _tree.process_frame
		var world := _world()
		var active := world.world_environment.environment
		print("requested %s: %s, changing %s, current %s, exposure %.3f, sun %.3f, ambient %.3f, fog %s" % [
			path, error_string(error), _levels.is_changing(), world.scene_file_path, active.tonemap_exposure,
			world.sun.light_energy, active.ambient_light_energy, active.fog_enabled])
		_expect(error == OK and world.scene_file_path == path and active != previous
				and is_equal_approx(active.tonemap_exposure, 1.15) and is_equal_approx(world.sun.light_energy, 0.65)
				and is_equal_approx(active.ambient_light_energy, 1.05) and not active.fog_enabled,
				"saved image choices reach " + path.get_file())
		previous = active
	settings.reset_to_defaults()
	_expect(_same_image_values(_image_values(_world().world_environment.environment), _image_values(load(PRESET)))
			and is_equal_approx(_world().sun.light_energy, 1.5), "returning and resetting uses authored values, not earlier edits")
