extends "res://tests/check_suite.gd"
## Rendering preferences: native viewport and level values, incompatible modes, disabled dependencies,
## persisted choices, malformed files, reset and travel. Checks never write the player's preferences.

const PREFERENCES := "res://.godot/graphics_settings_checks.cfg"
const PRESET := "res://shared/world/lighting/world_environment_vibrant.tres"


func _checks() -> Array[Callable]:
	return [_check_defaults, _check_controls, _check_reopen_and_reset, _check_preferences, _check_travel]


func _settings() -> GameSettings:
	return _tree.root.get_node(^"Settings")


func _world() -> WorldLighting:
	return _levels.get_current_level() as WorldLighting


func _check_defaults() -> void:
	print("\n== graphics startup preserves the authored picture and native rendering defaults")
	var viewport := _tree.root
	var source := load(PRESET) as Environment
	var environment := _world().world_environment.environment
	_expect(viewport.msaa_3d == ProjectSettings.get_setting("rendering/anti_aliasing/quality/msaa_3d")
			and viewport.screen_space_aa == Viewport.SCREEN_SPACE_AA_DISABLED and not viewport.use_taa,
			"startup retains 4x MSAA without adding screen-space or temporal antialiasing")
	_expect(is_equal_approx(viewport.scaling_3d_scale, 1.0)
			and viewport.scaling_3d_mode == Viewport.SCALING_3D_MODE_BILINEAR
			and is_equal_approx(viewport.fsr_sharpness, 0.2) and is_equal_approx(viewport.mesh_lod_threshold, 1.0)
			and not viewport.use_debanding, "startup retains native resolution, LOD and gradient rendering")
	_expect(not environment.ssr_enabled and not environment.ssil_enabled and not environment.volumetric_fog_enabled
			and is_equal_approx(environment.ssao_intensity, source.ssao_intensity)
			and _world().sun.shadow_enabled and is_equal_approx(_world().sun.directional_shadow_max_distance, 70.0),
			"new effects start disabled while authored occlusion and sun shadows stay intact")
	_expect(not _world().sun.directional_shadow_blend_splits
			and is_equal_approx(_world().sun.directional_shadow_fade_start, 0.8),
			"shadow transitions retain the level's authored blending and fade defaults")


func _open_graphics() -> Control:
	_send_key(KEY_F10)
	await _frames(3)
	var screen: Control = _main.get_node("UiRoot").get_top_screen()
	if screen != null:
		var tabs := screen.get_node("Center/Window/Layout/Tabs") as TabContainer
		tabs.current_tab = tabs.get_tab_idx_from_control(screen.find_child("Rendering"))
		tabs.get_tab_bar().grab_focus()
		await _frames(3)
	return screen


static func _choose(screen: Control, name: String, id: int) -> void:
	var option := screen.find_child(name) as OptionButton
	var index := option.get_item_index(id)
	option.select(index)
	option.item_selected.emit(index)


func _check_controls() -> void:
	print("\n== graphics controls reach native rendering while the game is paused")
	var screen := await _open_graphics()
	_expect(screen != null and _tree.paused and is_zero_approx((screen.get_node("Dim") as ColorRect).color.a),
			"the Graphics tab previews the unchanged scene brightness while pausing gameplay")
	if screen == null:
		return
	var viewport := _tree.root
	var source := load(PRESET) as Environment
	var environment := _world().world_environment.environment
	var ui_scale := viewport.content_scale_factor
	_choose(screen, "Msaa", 1)
	_expect(viewport.msaa_3d == Viewport.MSAA_2X, "MSAA changes the actual viewport")
	if GameSettings.supports_render_setting(GameSettings.GRAPHICS_SCREEN_AA):
		_choose(screen, "ScreenAa", 2)
		_expect(viewport.screen_space_aa == Viewport.SCREEN_SPACE_AA_SMAA, "screen-space AA selects native SMAA")
	if GameSettings.supports_render_setting(GameSettings.GRAPHICS_TAA):
		(screen.find_child("TemporalAa") as CheckButton).button_pressed = true
		_expect(viewport.use_taa, "TAA applies immediately")
	(screen.find_child("RenderScale") as HSlider).value = 75.0
	_expect(is_equal_approx(viewport.scaling_3d_scale, 0.75) and viewport.content_scale_factor == ui_scale,
			"render resolution changes without resizing the interface")
	if GameSettings.supports_render_setting(GameSettings.GRAPHICS_UPSCALER):
		_choose(screen, "Upscaler", 2)
		_expect(viewport.scaling_3d_mode == Viewport.SCALING_3D_MODE_FSR2 and not viewport.use_taa
				and (screen.find_child("TemporalAa") as CheckButton).disabled,
				"FSR2 disables separate TAA in the renderer and in the menu")
		(screen.find_child("FsrSharpness") as HSlider).value = 25.0
		_expect(is_equal_approx(viewport.fsr_sharpness, 1.5), "the sharpness slider increases sharpness in the expected direction")
		(screen.find_child("RenderScale") as HSlider).value = 125.0
		_expect(viewport.scaling_3d_mode == Viewport.SCALING_3D_MODE_BILINEAR
				and is_equal_approx(viewport.scaling_3d_scale, 1.25) and viewport.use_taa
				and not (screen.find_child("TemporalAa") as CheckButton).disabled
				and not (screen.find_child("FsrSharpness") as HSlider).editable,
				"supersampling leaves FSR, restores the saved TAA preference and locks FSR sharpness")
		_choose(screen, "Upscaler", 1)
		_expect(viewport.scaling_3d_mode == Viewport.SCALING_3D_MODE_FSR
				and is_equal_approx(viewport.scaling_3d_scale, 1.0)
				and is_equal_approx((screen.find_child("RenderScale") as HSlider).value, 100.0),
				"choosing FSR after supersampling returns the renderer and its slider to 100 percent")
	(screen.find_child("MeshLod") as HSlider).value = 3.0
	_expect(is_equal_approx(viewport.mesh_lod_threshold, 3.0), "LOD changes the actual viewport threshold")
	(screen.find_child("SunShadows") as CheckButton).button_pressed = false
	_expect(not _world().sun.shadow_enabled and (screen.find_child("ShadowSize") as OptionButton).disabled
			and (screen.find_child("ShadowFilter") as OptionButton).disabled
			and not (screen.find_child("ShadowDistance") as HSlider).editable
			and (screen.find_child("ShadowBlendSplits") as CheckButton).disabled
			and not (screen.find_child("ShadowFadeStart") as HSlider).editable,
			"turning sun shadows off disables their dependent settings")
	(screen.find_child("SunShadows") as CheckButton).button_pressed = true
	_choose(screen, "ShadowSize", 1024)
	_choose(screen, "ShadowFilter", 0)
	(screen.find_child("ShadowDistance") as HSlider).value = 55.0
	_expect(_world().sun.shadow_enabled and is_equal_approx(_world().sun.directional_shadow_max_distance, 55.0),
			"sun shadows resume with the chosen distance")
	var blend := screen.find_child("ShadowBlendSplits") as CheckButton
	var fade := screen.find_child("ShadowFadeStart") as HSlider
	blend.button_pressed = true
	fade.value = 50.0
	_expect(not blend.disabled and fade.editable and _world().sun.directional_shadow_blend_splits
			and is_zero_approx(fade.min_value) and is_equal_approx(fade.max_value, 100.0)
			and is_equal_approx(_world().sun.directional_shadow_fade_start, 0.5)
			and (screen.find_child("ShadowFadeStartValue") as Label).text == "50%",
			"shadow transition controls apply blending and convert the displayed percentage to the native ratio")
	fade.value = 0.0
	var starts_at_camera := is_zero_approx(_world().sun.directional_shadow_fade_start)
	fade.value = 100.0
	_expect(starts_at_camera and is_equal_approx(_world().sun.directional_shadow_fade_start, 1.0),
			"the fade slider reaches both native endpoints without changing its percentage range")
	fade.value = 50.0
	var shadows := blend.get_parent()
	var effects := screen.find_child("EffectsTitle").get_parent()
	var blend_hint := screen.find_child("ShadowBlendHint") as Label
	var fade_hint := screen.find_child("ShadowFadeHint") as Label
	_expect(shadows is SettingGroup and effects is SettingGroup
			and effects.get_parent() == shadows.get_parent() and effects.get_index() == shadows.get_index() + 1
			and shadows.get_children().slice(-5) == [screen.find_child("ShadowHint"), blend, blend_hint,
					fade.get_parent(), fade_hint]
			and not blend_hint.text.is_empty() and not fade_hint.text.is_empty(),
			"both transition controls and their hints follow shadow distance before the screen-space effects")
	if GameSettings.supports_render_setting(GameSettings.IMAGE_SSAO):
		(screen.find_child("Ssao") as CheckButton).button_pressed = false
		_expect((screen.find_child("SsaoQuality") as OptionButton).disabled
				and not (screen.find_child("SsaoIntensity") as HSlider).editable,
				"SSAO off locks its quality and intensity across tabs")
		(screen.find_child("Ssao") as CheckButton).button_pressed = true
		_choose(screen, "SsaoQuality", 3)
		(screen.find_child("SsaoIntensity") as HSlider).value = 1.4
		_expect(is_equal_approx(environment.ssao_intensity, 1.4), "occlusion intensity changes the private environment")
	for entry: Array in [["ScreenReflections", GameSettings.GRAPHICS_SSR, "ssr_enabled"],
			["IndirectLight", GameSettings.GRAPHICS_SSIL, "ssil_enabled"],
			["VolumetricFog", GameSettings.GRAPHICS_VOLUMETRIC_FOG, "volumetric_fog_enabled"]]:
		if GameSettings.supports_render_setting(entry[1]):
			(screen.find_child(entry[0]) as CheckButton).button_pressed = true
			_expect(environment.get(entry[2]), entry[0] + " enables the actual environment effect")
	if GameSettings.supports_render_setting(GameSettings.GRAPHICS_VOLUMETRIC_FOG):
		(screen.find_child("VolumetricDensity") as HSlider).value = 0.015
		_expect(is_equal_approx(environment.volumetric_fog_density, 0.015) and environment.fog_enabled,
				"volumetric density changes independently from the regular fog")
		(screen.find_child("VolumetricFog") as CheckButton).button_pressed = false
		_expect(not (screen.find_child("VolumetricDensity") as HSlider).editable
				and is_equal_approx(environment.volumetric_fog_density, 0.015),
				"disabling volumetric fog locks its density without losing the value")
	if GameSettings.supports_render_setting(GameSettings.GRAPHICS_DEBANDING):
		(screen.find_child("Debanding") as CheckButton).button_pressed = true
		_expect(viewport.use_debanding, "gradient banding reduction reaches the viewport")
	_expect(not source.ssr_enabled and not source.ssil_enabled and not source.volumetric_fog_enabled
			and is_equal_approx(source.ssao_intensity, 2.0), "new effects never mutate the shared authored environment")


func _check_reopen_and_reset() -> void:
	print("\n== graphics tab memory and reset")
	var screen: Control = _main.get_node("UiRoot").get_top_screen()
	var page := screen.find_child("Rendering") as ScrollContainer
	page.scroll_vertical = 340
	await _frames(3)
	var position := page.scroll_vertical
	_send_key(KEY_ESCAPE)
	await _frames(3)
	_send_key(KEY_F10)
	await _frames(5)
	screen = _main.get_node("UiRoot").get_top_screen()
	var tabs := screen.get_node("Center/Window/Layout/Tabs") as TabContainer
	page = tabs.get_current_tab_control() as ScrollContainer
	_expect(page.name == &"Rendering" and absi(page.scroll_vertical - position) <= 1,
			"Graphics selection and its own scroll survive reopening")
	(screen.find_child("Reset") as Button).pressed.emit()
	await _frames(2)
	var viewport := _tree.root
	_expect(viewport.msaa_3d == Viewport.MSAA_4X and viewport.screen_space_aa == Viewport.SCREEN_SPACE_AA_DISABLED
			and not viewport.use_taa and is_equal_approx(viewport.scaling_3d_scale, 1.0)
			and viewport.scaling_3d_mode == Viewport.SCALING_3D_MODE_BILINEAR and not viewport.use_debanding,
			"Reset restores the original viewport rendering")
	_expect(not _world().world_environment.environment.ssr_enabled
			and not _world().world_environment.environment.ssil_enabled
			and not _world().world_environment.environment.volumetric_fog_enabled
			and is_equal_approx(_world().world_environment.environment.ssao_intensity, 2.0)
			and _world().sun.shadow_enabled and is_equal_approx(_world().sun.directional_shadow_max_distance, 70.0),
			"Reset restores the authored effects and shadows")
	_expect(not _world().sun.directional_shadow_blend_splits
			and is_equal_approx(_world().sun.directional_shadow_fade_start, 0.8)
			and not (screen.find_child("ShadowBlendSplits") as CheckButton).button_pressed
			and is_equal_approx((screen.find_child("ShadowFadeStart") as HSlider).value, 80.0),
			"Reset restores the authored shadow transitions in the sun and both controls")
	_expect(not (screen.find_child("ShadowSize") as OptionButton).disabled
			and not (screen.find_child("FsrSharpness") as HSlider).editable
			and not (screen.find_child("VolumetricDensity") as HSlider).editable,
			"reset refreshes dependent controls")
	_send_key(KEY_ESCAPE)
	await _frames(3)


func _check_preferences() -> void:
	print("\n== graphics preferences survive fresh instances and reject invalid saved choices")
	var writer := GameSettings.new()
	writer.path = PREFERENCES
	writer.reset_to_defaults()
	var chosen := {
		GameSettings.GRAPHICS_MSAA: 3, GameSettings.GRAPHICS_SCREEN_AA: 2, GameSettings.GRAPHICS_TAA: true,
		GameSettings.GRAPHICS_RENDER_SCALE: 75.0, GameSettings.GRAPHICS_UPSCALER: 2,
		GameSettings.GRAPHICS_SHARPNESS: 40.0, GameSettings.GRAPHICS_MESH_LOD: 0.0,
		GameSettings.GRAPHICS_SHADOWS: false, GameSettings.GRAPHICS_SHADOW_SIZE: 2048,
		GameSettings.GRAPHICS_SHADOW_FILTER: 3, GameSettings.GRAPHICS_SHADOW_DISTANCE: 90.0,
		GameSettings.GRAPHICS_SHADOW_BLEND_SPLITS: true, GameSettings.GRAPHICS_SHADOW_FADE_START: 65.0,
		GameSettings.GRAPHICS_SSAO_QUALITY: 4, GameSettings.GRAPHICS_SSAO_INTENSITY: 1.4,
		GameSettings.GRAPHICS_SSR: true, GameSettings.GRAPHICS_SSIL: true, GameSettings.GRAPHICS_DEBANDING: true,
		GameSettings.GRAPHICS_VOLUMETRIC_FOG: true, GameSettings.GRAPHICS_VOLUMETRIC_FOG_DENSITY: 0.02,
	}
	for key: StringName in chosen:
		writer.set_value(key, chosen[key])
	writer.save()
	var reader := GameSettings.new()
	reader.path = PREFERENCES
	reader.persistent = false
	var restored := true
	for key: StringName in chosen:
		restored = restored and reader.get_value(key) == chosen[key]
	_expect(restored, "a fresh instance restores all 20 graphics preferences")
	writer.free()
	reader.free()
	var malformed := ConfigFile.new()
	malformed.set_value("graphics", "msaa", 99)
	malformed.set_value("graphics", "screen_aa", -5)
	malformed.set_value("graphics", "shadow_size", 1000000)
	malformed.set_value("graphics", "render_scale", 300.0)
	malformed.set_value("graphics", "upscaler", 2)
	malformed.set_value("graphics", "sharpness", NAN)
	malformed.set_value("graphics", "shadow_distance", -100.0)
	malformed.set_value("graphics", "shadow_blend_splits", "invalid")
	malformed.set_value("graphics", "shadow_fade_start", 200.0)
	malformed.set_value("graphics", "volumetric_fog_density", 500.0)
	malformed.save(PREFERENCES)
	reader = GameSettings.new()
	reader.path = PREFERENCES
	reader.persistent = false
	_expect(reader.get_value(GameSettings.GRAPHICS_MSAA) == 2 and reader.get_value(GameSettings.GRAPHICS_SCREEN_AA) == 0
			and reader.get_value(GameSettings.GRAPHICS_SHADOW_SIZE) == 4096,
			"invalid enum and shadow-map values fall back to valid defaults")
	_expect(is_equal_approx(reader.get_value(GameSettings.GRAPHICS_RENDER_SCALE), 200.0)
			and reader.get_value(GameSettings.GRAPHICS_UPSCALER) == 0
			and is_equal_approx(reader.get_value(GameSettings.GRAPHICS_SHARPNESS), 90.0)
			and is_equal_approx(reader.get_value(GameSettings.GRAPHICS_SHADOW_DISTANCE), 10.0)
			and is_equal_approx(reader.get_value(GameSettings.GRAPHICS_VOLUMETRIC_FOG_DENSITY), 0.2),
			"malformed numeric preferences are bounded and incompatible saved modes are normalized")
	_expect(not reader.get_value(GameSettings.GRAPHICS_SHADOW_BLEND_SPLITS)
			and is_equal_approx(reader.get_value(GameSettings.GRAPHICS_SHADOW_FADE_START), 100.0),
			"invalid shadow blending uses its default and the fade percentage cannot exceed 100")
	reader.free()
	for entry: Array in [[-10.0, 0.0], [NAN, 80.0]]:
		malformed.set_value("graphics", "shadow_fade_start", entry[0])
		malformed.save(PREFERENCES)
		reader = GameSettings.new()
		reader.path = PREFERENCES
		reader.persistent = false
		_expect(is_equal_approx(reader.get_value(GameSettings.GRAPHICS_SHADOW_FADE_START), entry[1]),
				"negative and non-finite shadow fade preferences use safe percentages")
		reader.free()


func _check_travel() -> void:
	print("\n== graphics choices follow the current level")
	var settings := _settings()
	settings.set_value(GameSettings.GRAPHICS_SHADOWS, false)
	settings.set_value(GameSettings.GRAPHICS_SHADOW_DISTANCE, 85.0)
	settings.set_value(GameSettings.GRAPHICS_SHADOW_BLEND_SPLITS, true)
	settings.set_value(GameSettings.GRAPHICS_SHADOW_FADE_START, 60.0)
	settings.set_value(GameSettings.GRAPHICS_SSAO_INTENSITY, 1.25)
	settings.set_value(GameSettings.GRAPHICS_SSR, true)
	settings.set_value(GameSettings.GRAPHICS_SSIL, true)
	settings.set_value(GameSettings.GRAPHICS_VOLUMETRIC_FOG, true)
	settings.set_value(GameSettings.GRAPHICS_VOLUMETRIC_FOG_DENSITY, 0.012)
	settings.set_value(GameSettings.GRAPHICS_MSAA, 1)
	for path: String in ["res://shared/world/levels/island/island.tscn", "res://shared/world/levels/world/world.tscn"]:
		var error := _levels.change_level(path)
		var started := Time.get_ticks_msec()
		while _levels.is_changing() and Time.get_ticks_msec() - started < 30000:
			await _tree.process_frame
		var environment := _world().world_environment.environment
		var effects := true
		if GameSettings.supports_render_setting(GameSettings.GRAPHICS_SSR):
			effects = (environment.ssr_enabled and environment.ssil_enabled and environment.volumetric_fog_enabled
					and is_equal_approx(environment.volumetric_fog_density, 0.012)
					and is_equal_approx(environment.ssao_intensity, 1.25))
		_expect(error == OK and _world().scene_file_path == path and not _world().sun.shadow_enabled
				and is_equal_approx(_world().sun.directional_shadow_max_distance, 85.0) and effects
				and _tree.root.msaa_3d == Viewport.MSAA_2X,
				"native graphics and level effects survive travel to " + path.get_file())
		_expect(_world().sun.directional_shadow_blend_splits
				and is_equal_approx(_world().sun.directional_shadow_fade_start, 0.6),
				"shadow blending and fade follow the active sun on " + path.get_file())
	settings.reset_to_defaults()
	_expect(_world().sun.shadow_enabled and is_equal_approx(_world().sun.directional_shadow_max_distance, 70.0)
			and not _world().world_environment.environment.ssr_enabled
			and _tree.root.msaa_3d == Viewport.MSAA_4X, "reset after travel uses authored defaults")
	_expect(not _world().sun.directional_shadow_blend_splits
			and is_equal_approx(_world().sun.directional_shadow_fade_start, 0.8),
			"reset after travel restores authored cascade blending and fade")
