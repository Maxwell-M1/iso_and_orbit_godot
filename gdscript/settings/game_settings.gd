class_name GameSettings
extends Node
## Game settings. The instance is the [code]Settings[/code] autoload; the keys are constants of this class
## ([code]GameSettings.LEDGE_GUARD[/code]), so they can be used in [code]match[/code].
##
## Values are stored in [member path] (a [ConfigFile]; the section and the key are the parts of the name before and
## after "/"). The class itself applies the engine settings (full screen, FPS, V-Sync, physics interpolation, UI scale,
## language, volume); the scene applies the settings of scene nodes: it reads [method get_value] and listens to
## [signal changed]. This way the game components know nothing about settings.
##
## A new setting: a constant with the key, a default value in [constant DEFAULTS] and, if the engine applies it,
## a branch in [method _apply_to_engine].

## A setting value has changed (through [method set_value] or [method reset_to_defaults]).
signal changed(key: StringName, value: Variant)

## On the "Character" tab, but the key stays the same: this way an already saved choice is not lost.
const LEDGE_GUARD := &"gameplay/ledge_guard"
const HOLD_MODE := &"gameplay/hold_mode"
const HIDE_CURSOR_ON_HOLD := &"gameplay/hide_cursor_on_hold"
## RMB + WASD: off, sidestep or turn (PointClickMoveInput.KeysMode).
const CAMERA_KEYS_MODE := &"gameplay/camera_keys_mode"
## LMB + RMB + A/D: off, sidestep or diagonal (PointClickMoveInput.KeysMode).
const CAMERA_STEER_KEYS_MODE := &"gameplay/camera_steer_keys_mode"
## RMB pressed during a run with LMB held only turns the camera (PointClickMoveInput.look_around_while_held).
const LOOK_AROUND := &"gameplay/look_around"
## How world objects are activated: both mouse click and key prompt (0), mouse click only (1), or key prompt only (2).
enum InteractionMode {
	BOTH = 0,
	MOUSE_ONLY = 1,
	KEY_ONLY = 2,
}

## How much slower, in percent, the character walks backward.
const BACKWARD_SLOWDOWN := &"gameplay/backward_slowdown"
## World interaction input mode ([enum InteractionMode]).
const INTERACTION_MODE := &"gameplay/interaction_mode"
## Highlight the nearby object offered for key interaction when key interaction is active.
const HIGHLIGHT_NEARBY := &"gameplay/highlight_nearby"
const JUMP := &"character/jump"
const JUMP_HEIGHT := &"character/jump_height"
const SPRINT := &"character/sprint"
const SPRINT_MODE := &"character/sprint_mode"
## How much faster, in percent, the sprint is than normal running.
const SPRINT_BONUS := &"character/sprint_bonus"
const FATIGUE := &"character/fatigue"
## How many seconds of sprinting a full stamina reserve lasts.
const SPRINT_DURATION := &"character/sprint_duration"
## Hero look: the number of the variant in the lineup of variants, starting from 1 (the player's CharacterAppearance).
const CHARACTER_LOOK := &"character/look"
## The hero floats above the ground (the player's CharacterHover); while floating, it has no steps.
const CHARACTER_HOVER := &"character/hover"
## RMB pitches the camera with vertical mouse movement (OrbitCameraRig.mouse_pitch).
const CAMERA_MOUSE_PITCH := &"camera/mouse_pitch"
## Allow the player to move the camera away from the hero (OrbitCameraRig.pan_enabled).
const CAMERA_PAN := &"camera/pan"
## Move the camera opposite to the mouse (OrbitCameraRig.pan_inverted).
const CAMERA_PAN_INVERTED := &"camera/pan_inverted"
## Require a mouse button alongside the pan key (OrbitCameraRig.pan_require_button).
const CAMERA_PAN_REQUIRE_BUTTON := &"camera/pan_require_button"
## When to centre the camera on the hero after a drag (OrbitCameraRig.PanReturn).
const CAMERA_PAN_RETURN := &"camera/pan_return"
## Distance per mouse movement as a percentage of the default (OrbitCameraRig.pan_speed).
const CAMERA_PAN_SPEED := &"camera/pan_speed"
const CAMERA_PAN_SPEED_RANGE := Vector2(10.0, 300.0)
const CAMERA_FOLLOW := &"camera/follow"
## In how many seconds the camera turns behind the run (OrbitCameraRig.follow_time).
const CAMERA_FOLLOW_TIME := &"camera/follow_time"
## A run toward the camera does not turn it (OrbitCameraRig.follow_toward_camera_angle); off, the camera turns behind
## any run, also one straight at it.
const CAMERA_FOLLOW_EXCEPT_TOWARD := &"camera/follow_except_toward"
## Within how many degrees of straight at the camera a run does not turn it.
const CAMERA_FOLLOW_EXCEPT_TOWARD_ANGLE := &"camera/follow_except_toward_angle"
const CAMERA_ALIGN_PITCH := &"camera/align_pitch"
## How far the camera looks down, in degrees: 0 is horizontal, 90 is straight from above.
const CAMERA_ALIGN_PITCH_ANGLE := &"camera/align_pitch_angle"
## In how many seconds the camera brings its pitch to that angle (OrbitCameraRig.follow_pitch_time).
const CAMERA_ALIGN_PITCH_TIME := &"camera/align_pitch_time"
## The camera brings its height (the zoom) to the set level on the run (OrbitCameraRig.follow_zoom).
const CAMERA_ALIGN_HEIGHT := &"camera/align_height"
## That height in percent of the wheel's range: 0 is the camera lowered all the way, 100 raised all the way.
const CAMERA_ALIGN_HEIGHT_LEVEL := &"camera/align_height_level"
## In how many seconds the camera reaches that height (OrbitCameraRig.follow_zoom_time).
const CAMERA_ALIGN_HEIGHT_TIME := &"camera/align_height_time"
const CAMERA_KEEP_AIM := &"camera/keep_aim"
## The camera stops against what is behind it instead of going inside (CameraArm.keep_out_of_geometry).
const CAMERA_KEEP_OUT := &"camera/keep_out_of_geometry"
## The camera moves closer if an obstacle hides the character (CameraArm.pull_in_on_occlusion).
const CAMERA_PULL_IN := &"camera/pull_in_on_occlusion"
## The framing profile of the camera (OrbitCameraRig.framing): the file name of a profile in
## [constant CAMERA_FRAMING_FOLDER]; empty, the camera's own settings. A name whose file is gone gives way to the
## default.
const CAMERA_FRAMING := &"camera/framing"
## The folder of the framing profiles the settings window offers: every profile file in it is on the list.
const CAMERA_FRAMING_FOLDER := "res://gdscript/player/framing/"
## The window takes the whole screen. Inside the editor (the Game tab or its floating window) the window mode does not
## change.
const FULLSCREEN := &"display/fullscreen"
const MAX_FPS := &"display/max_fps"
const VSYNC := &"display/vsync"
const PHYSICS_INTERPOLATION := &"display/physics_interpolation"
## The outline of the character's silhouette behind obstacles (OccludedSilhouette.outline_enabled).
const SILHOUETTE_OUTLINE := &"display/silhouette_outline"
## Runtime rendering preferences; startup values come from the viewport and the project's rendering settings.
const GRAPHICS_MSAA := &"graphics/msaa"
const GRAPHICS_SCREEN_AA := &"graphics/screen_aa"
const GRAPHICS_TAA := &"graphics/taa"
const GRAPHICS_RENDER_SCALE := &"graphics/render_scale"
const GRAPHICS_UPSCALER := &"graphics/upscaler"
## Increasing this percentage increases sharpness (Godot's fsr_sharpness has the opposite direction).
const GRAPHICS_SHARPNESS := &"graphics/sharpness"
const GRAPHICS_MESH_LOD := &"graphics/mesh_lod"
const GRAPHICS_SHADOWS := &"graphics/shadows"
const GRAPHICS_SHADOW_SIZE := &"graphics/shadow_size"
const GRAPHICS_SHADOW_FILTER := &"graphics/shadow_filter"
const GRAPHICS_SHADOW_DISTANCE := &"graphics/shadow_distance"
## Blend the transitions between the sun's shadow cascades.
const GRAPHICS_SHADOW_BLEND_SPLITS := &"graphics/shadow_blend_splits"
## The percentage of the shadow distance at which the sun's shadows start fading.
const GRAPHICS_SHADOW_FADE_START := &"graphics/shadow_fade_start"
const GRAPHICS_SSAO_QUALITY := &"graphics/ssao_quality"
const GRAPHICS_SSAO_INTENSITY := &"graphics/ssao_intensity"
const GRAPHICS_SSR := &"graphics/ssr"
const GRAPHICS_SSIL := &"graphics/ssil"
const GRAPHICS_DEBANDING := &"graphics/debanding"
const GRAPHICS_VOLUMETRIC_FOG := &"graphics/volumetric_fog"
const GRAPHICS_VOLUMETRIC_FOG_DENSITY := &"graphics/volumetric_fog_density"

const GRAPHICS_RANGES := {
	GRAPHICS_RENDER_SCALE: Vector2(50.0, 200.0),
	GRAPHICS_SHARPNESS: Vector2(0.0, 100.0),
	GRAPHICS_MESH_LOD: Vector2(0.0, 8.0),
	GRAPHICS_SHADOW_DISTANCE: Vector2(10.0, 150.0),
	GRAPHICS_SHADOW_FADE_START: Vector2(0.0, 100.0),
	GRAPHICS_SSAO_INTENSITY: Vector2(0.0, 4.0),
	GRAPHICS_VOLUMETRIC_FOG_DENSITY: Vector2(0.0, 0.2),
}
const GRAPHICS_CHOICES := {
	GRAPHICS_MSAA: [0, 1, 2, 3],
	GRAPHICS_SCREEN_AA: [0, 1, 2],
	GRAPHICS_UPSCALER: [0, 1, 2],
	GRAPHICS_SHADOW_SIZE: [512, 1024, 2048, 4096, 8192],
	GRAPHICS_SHADOW_FILTER: [0, 1, 2, 3, 4, 5],
	GRAPHICS_SSAO_QUALITY: [0, 1, 2, 3, 4],
}
const _GRAPHICS_VIEWPORT_PROPERTIES := {
	GRAPHICS_MSAA: &"msaa_3d",
	GRAPHICS_SCREEN_AA: &"screen_space_aa",
	GRAPHICS_TAA: &"use_taa",
	GRAPHICS_UPSCALER: &"scaling_3d_mode",
	GRAPHICS_MESH_LOD: &"mesh_lod_threshold",
	GRAPHICS_DEBANDING: &"use_debanding",
}
const _GRAPHICS_PROJECT_PROPERTIES := {
	GRAPHICS_SHADOW_SIZE: "rendering/lights_and_shadows/directional_shadow/size",
	GRAPHICS_SHADOW_FILTER: "rendering/lights_and_shadows/directional_shadow/soft_shadow_filter_quality",
	GRAPHICS_SSAO_QUALITY: "rendering/environment/ssao/quality",
}

## The lighting base, including sky and tone mapping; switching it restores its image adjustment values.
const IMAGE_LIGHTING_PRESET := &"image/lighting_preset"
## Image controls apply to the active level and the selected lighting base.
const IMAGE_EXPOSURE := &"image/exposure"
const IMAGE_CONTRAST := &"image/contrast"
const IMAGE_SATURATION := &"image/saturation"
const IMAGE_GLOW := &"image/glow"
const IMAGE_GLOW_INTENSITY := &"image/glow_intensity"
const IMAGE_SSAO := &"image/ssao"
const IMAGE_SUN_ENERGY := &"image/sun_energy"
const IMAGE_AMBIENT_ENERGY := &"image/ambient_energy"
const IMAGE_FOG := &"image/fog"
const IMAGE_FOG_DENSITY := &"image/fog_density"

## Bounds for image values read from preferences or supplied by a control. Non-finite values use the scene default.
const IMAGE_RANGES := {
	IMAGE_EXPOSURE: Vector2(0.05, 3.0),
	IMAGE_CONTRAST: Vector2(0.5, 2.0),
	IMAGE_SATURATION: Vector2(0.0, 3.0),
	IMAGE_GLOW_INTENSITY: Vector2(0.0, 1.0),
	IMAGE_SUN_ENERGY: Vector2(0.0, 5.0),
	IMAGE_AMBIENT_ENERGY: Vector2(0.0, 3.0),
	IMAGE_FOG_DENSITY: Vector2(0.0, 0.04),
}

## The scale of the whole interface in percent: 100 is as designed in the scenes, 50 is half the size.
const UI_SCALE := &"interface/ui_scale"
## Size of custom cursors in percent (100 is the default 48 px base size at 1.0 DPI).
const CURSOR_SCALE := &"interface/cursor_scale"
const CURSOR_SCALE_RANGE := Vector2(50.0, 200.0)
const FPS_COUNTER := &"interface/fps_counter"
## The size of the debug panels' text ([enum DebugPanelStyle.Size]): the FPS counter and the network panels. It is set
## on the shared style ([constant DebugPanelStyle.DEFAULT_PATH]), in pixels of the screen whatever the UI scale.
const DEBUG_PANEL_SIZE := &"interface/debug_panel_size"
## Interface language: the language code ([code]en[/code], [code]ru[/code]) for [method TranslationServer.set_locale].
## English is the language of the scenes and scripts themselves; the others are translations from [code]l10n/ui/[/code].
const LANGUAGE := &"interface/language"
## Whether the player has already chosen an interface language on first launch (or changed it manually).
const LANGUAGE_CHOSEN := &"interface/language_chosen"
## Display names of the interface locales in the languages themselves.
const LOCALE_NAMES := {
	"en": "English",
	"es": "Español",
	"ja": "日本語",
	"pt_BR": "Português (Brasil)",
	"ru": "Русский",
	"tr": "Türkçe",
	"zh_CN": "简体中文",
}
## Overall sound volume in percent (the Master bus).
const SOUND_VOLUME := &"sound/volume"
const SOUND_FOOTSTEPS := &"sound/footsteps"
## Jump and landing.
const SOUND_JUMP := &"sound/jump"
## Sprint start and sprinting.
const SOUND_SPRINT := &"sound/sprint"
const HELP := &"interface/help"
const PATH_LINE := &"interface/path_line"
## The debug panel with what the character is doing and its latest events ([method GroundCharacter.get_debug_facts],
## [method GroundCharacter.get_debug_log]).
const CHARACTER_STATE := &"interface/character_state"
## The debug panel of the interactable objects ([method InteractablePointer.get_debug_facts],
## [method ClickToInteract.get_debug_facts]) and their click volumes, approach points and ranges in the world
## ([InteractableDebugView]).
const INTERACTABLES_DEBUG := &"interface/interactables_debug"
## Check GitHub and the Store at startup, and immediately when this option is enabled. Off until the player opts in.
const AUTO_UPDATE_CHECK := &"updates/automatic_check"
## Encrypt network demo ENet traffic with DTLS. Off until the player enables it on first launch or in Network settings.
const NETWORK_DTLS := &"network/dtls_enabled"
## Whether the network demo has already asked the player about setting up DTLS encryption on first launch.
const NETWORK_DTLS_PROMPTED := &"network/dtls_prompted"

## Default values; their type is the type of the setting.
const DEFAULTS := {
	LEDGE_GUARD: true,
	HOLD_MODE: 0,  # PointClickMoveInput.HoldMode.STEER
	HIDE_CURSOR_ON_HOLD: true,
	CAMERA_KEYS_MODE: 2,  # PointClickMoveInput.KeysMode.TURN
	CAMERA_STEER_KEYS_MODE: 2,  # PointClickMoveInput.KeysMode.TURN
	LOOK_AROUND: true,
	BACKWARD_SLOWDOWN: 30.0,  # LocomotionSettings.backward_speed_multiplier = 0.7
	INTERACTION_MODE: InteractionMode.BOTH,
	HIGHLIGHT_NEARBY: true,
	JUMP: true,
	JUMP_HEIGHT: 1.0,
	SPRINT: true,
	SPRINT_MODE: 0,  # CharacterActionInput.SprintMode.HOLD
	SPRINT_BONUS: 50.0,  # LocomotionSettings.sprint_speed_multiplier = 1.5
	FATIGUE: true,
	SPRINT_DURATION: 5.0,
	CHARACTER_LOOK: 8,  # necromancer
	CHARACTER_HOVER: false,
	CAMERA_MOUSE_PITCH: false,
	CAMERA_PAN: true,
	CAMERA_PAN_INVERTED: false,
	CAMERA_PAN_REQUIRE_BUTTON: false,
	CAMERA_PAN_RETURN: OrbitCameraRig.PanReturn.ON_MOVEMENT,
	CAMERA_PAN_SPEED: 100.0,
	CAMERA_FOLLOW: false,
	CAMERA_FOLLOW_TIME: 1.1,
	CAMERA_FOLLOW_EXCEPT_TOWARD: true,
	CAMERA_FOLLOW_EXCEPT_TOWARD_ANGLE: 30.0,
	CAMERA_ALIGN_PITCH: false,
	CAMERA_ALIGN_PITCH_ANGLE: 22.0,
	CAMERA_ALIGN_PITCH_TIME: 1.1,
	CAMERA_ALIGN_HEIGHT: false,
	CAMERA_ALIGN_HEIGHT_LEVEL: 55.0,
	CAMERA_ALIGN_HEIGHT_TIME: 1.5,
	CAMERA_KEEP_AIM: true,
	CAMERA_KEEP_OUT: true,
	CAMERA_PULL_IN: false,
	CAMERA_FRAMING: "",
	FULLSCREEN: false,
	MAX_FPS: 0,  # 0 means no limit
	VSYNC: false,
	PHYSICS_INTERPOLATION: true,  # as physics/common/physics_interpolation in project.godot
	SILHOUETTE_OUTLINE: true,
	GRAPHICS_MSAA: 2,
	GRAPHICS_SCREEN_AA: 0,
	GRAPHICS_TAA: false,
	GRAPHICS_RENDER_SCALE: 100.0,
	GRAPHICS_UPSCALER: 0,
	GRAPHICS_SHARPNESS: 90.0,
	GRAPHICS_MESH_LOD: 1.0,
	GRAPHICS_SHADOWS: true,
	GRAPHICS_SHADOW_SIZE: 4096,
	GRAPHICS_SHADOW_FILTER: 5,
	GRAPHICS_SHADOW_DISTANCE: 70.0,
	GRAPHICS_SHADOW_BLEND_SPLITS: false,
	GRAPHICS_SHADOW_FADE_START: 80.0,
	GRAPHICS_SSAO_QUALITY: 2,
	GRAPHICS_SSAO_INTENSITY: 2.0,
	GRAPHICS_SSR: false,
	GRAPHICS_SSIL: false,
	GRAPHICS_DEBANDING: false,
	GRAPHICS_VOLUMETRIC_FOG: false,
	GRAPHICS_VOLUMETRIC_FOG_DENSITY: 0.05,
	IMAGE_LIGHTING_PRESET: 1,
	IMAGE_EXPOSURE: 0.95,
	IMAGE_CONTRAST: 0.99,
	IMAGE_SATURATION: 1.35,
	IMAGE_GLOW: true,
	IMAGE_GLOW_INTENSITY: 0.15,
	IMAGE_SSAO: true,
	IMAGE_SUN_ENERGY: 1.5,
	IMAGE_AMBIENT_ENERGY: 0.8,
	IMAGE_FOG: true,
	IMAGE_FOG_DENSITY: 0.004,
	UI_SCALE: 75.0,
	CURSOR_SCALE: 100.0,
	FPS_COUNTER: true,
	DEBUG_PANEL_SIZE: DebugPanelStyle.Size.MEDIUM,
	LANGUAGE: "en",
	LANGUAGE_CHOSEN: false,
	SOUND_VOLUME: 100.0,
	SOUND_FOOTSTEPS: true,
	SOUND_JUMP: true,
	SOUND_SPRINT: false,
	HELP: true,
	PATH_LINE: false,
	CHARACTER_STATE: false,
	INTERACTABLES_DEBUG: false,
	AUTO_UPDATE_CHECK: false,
	NETWORK_DTLS: false,
	NETWORK_DTLS_PROMPTED: false,
}

## Keys preserved across [method reset_to_defaults] so one-time prompts do not reappear after resetting
## gameplay options.
const _KEEP_ON_RESET: Array[StringName] = [LANGUAGE_CHOSEN, NETWORK_DTLS_PROMPTED]

## Keys that no longer exist: they are removed from the file on load.
const _OBSOLETE_KEYS: Array[StringName] = [&"gameplay/camera_keys", &"gameplay/camera_strafe", &"gameplay/side_keys"]

## Where to store the settings.
@export var path := "user://settings.cfg"

## Whether to save changes to disk. Checks turn it off so as not to touch the player's settings.
var persistent := true

var _config := ConfigFile.new()
var _dirty := false
var _loaded_path := ""
# The values the scene was set up with, by key (set_scene_defaults).
var _scene_defaults := {}
# The shared style of the debug panels, held so that its size stays set while no panel is shown.
var _debug_panel_style: DebugPanelStyle


# The file is read at its first use, not in _init: a path set in the scene arrives after _init.
func _ensure_loaded() -> void:
	if _loaded_path == path:
		return
	_config = ConfigFile.new()
	_dirty = false
	_loaded_path = path
	var error := _config.load(path)
	if error != OK and error != ERR_FILE_NOT_FOUND:
		push_warning("Settings: can't read %s (%s), using defaults." % [path, error_string(error)])
	for key: StringName in _OBSOLETE_KEYS:
		if _config.has_section_key(_section(key), _name(key)):
			_config.erase_section_key(_section(key), _name(key))
			_dirty = true
	# Manually edited or older files may request FSR and supersampling together. Keep the requested resolution.
	var upscaler: Variant = _config.get_value("graphics", "upscaler", 0)
	var scale: Variant = _config.get_value("graphics", "render_scale", 100.0)
	if upscaler is int and upscaler in [1, 2] and (scale is float or scale is int) and scale > 100.0:
		_config.set_value("graphics", "upscaler", 0)
		_dirty = true


func _ready() -> void:
	_ensure_loaded()
	_capture_render_defaults()
	for key: StringName in DEFAULTS:
		_apply_to_engine(key, get_value(key))


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST or what == NOTIFICATION_EXIT_TREE:
		save()


func has_setting(key: StringName) -> bool:
	return DEFAULTS.has(key)


func get_value(key: StringName) -> Variant:
	assert(has_setting(key), "Unknown setting \"%s\"." % key)
	_ensure_loaded()
	var default: Variant = _scene_defaults.get(key, DEFAULTS[key])
	var value: Variant = _config.get_value(_section(key), _name(key), default)
	# The file may have been edited by hand: a value of the wrong type is replaced with the default value (an integer
	# where a float is expected is converted).
	if typeof(value) == typeof(default):
		return _bound_value(key, value)
	if typeof(default) == TYPE_FLOAT and typeof(value) == TYPE_INT:
		return _bound_value(key, float(value))
	return default


func set_value(key: StringName, value: Variant) -> void:
	assert(has_setting(key), "Unknown setting \"%s\"." % key)
	if typeof(DEFAULTS[key]) == TYPE_FLOAT:
		value = float(value)
	value = _bound_value(key, value)
	# Change the other preference first so neither intermediate render state asks FSR to supersample.
	if key == GRAPHICS_RENDER_SCALE and value > 100.0:
		set_value(GRAPHICS_UPSCALER, 0)
	elif key == GRAPHICS_UPSCALER and value != 0 and get_value(GRAPHICS_RENDER_SCALE) > 100.0:
		set_value(GRAPHICS_RENDER_SCALE, 100.0)
	if get_value(key) == value:
		return
	_config.set_value(_section(key), _name(key), value)
	_dirty = true
	_apply_to_engine(key, value)
	changed.emit(key, value)


func _bound_value(key: StringName, value: Variant) -> Variant:
	var default: Variant = _scene_defaults.get(key, DEFAULTS[key])
	if key == CAMERA_PAN or key == CAMERA_PAN_INVERTED or key == CAMERA_PAN_REQUIRE_BUTTON:
		return value if value is bool else default
	if key == INTERACTION_MODE:
		var valid_modes := [InteractionMode.BOTH, InteractionMode.MOUSE_ONLY, InteractionMode.KEY_ONLY]
		return value if value in valid_modes else default
	if key == CURSOR_SCALE or key == CAMERA_PAN_SPEED:
		var bounds := CURSOR_SCALE_RANGE if key == CURSOR_SCALE else CAMERA_PAN_SPEED_RANGE
		var scale_percent := float(value)
		return clampf(scale_percent, bounds.x, bounds.y) if is_finite(scale_percent) else default
	if key == IMAGE_LIGHTING_PRESET:
		return value if value in [0, 1] else default
	if key == CAMERA_FRAMING:
		# A profile removed from the folder since it was chosen gives way to the default.
		return value if value == "" or value in get_camera_framings() else default
	if key == CAMERA_PAN_RETURN:
		return value if value in OrbitCameraRig.PanReturn.values() else default
	if key == DEBUG_PANEL_SIZE:
		return value if value in DebugPanelStyle.Size.values() else default
	if GRAPHICS_CHOICES.has(key):
		return value if value in GRAPHICS_CHOICES[key] else default
	if not IMAGE_RANGES.has(key) and not GRAPHICS_RANGES.has(key):
		return value
	var limits: Vector2 = IMAGE_RANGES[key] if IMAGE_RANGES.has(key) else GRAPHICS_RANGES[key]
	var amount := float(value)
	if not is_finite(amount):
		return default
	return clampf(amount, limits.x, limits.y)


## The values the scene was set up with, by key: they take the place of [constant DEFAULTS] where the player has saved
## nothing, and [method reset_to_defaults] returns to them. The saved settings stay as they are; [signal changed] tells
## the controls the value now in effect.
##
## All defaults are installed before any change signal is emitted.
func set_scene_defaults(values: Dictionary) -> void:
	for key: StringName in values:
		assert(has_setting(key), "Unknown setting \"%s\"." % key)
		_scene_defaults[key] = values[key]
	for key: StringName in values:
		changed.emit(key, get_value(key))


func reset_to_defaults() -> void:
	for key: StringName in DEFAULTS:
		if key in _KEEP_ON_RESET:
			continue
		set_value(key, _scene_defaults.get(key, DEFAULTS[key]))


## Write the changes to disk. The settings window calls it on closing; on exiting the game, it happens by itself.
func save() -> void:
	if not _dirty or not persistent:
		return
	var error := _config.save(path)
	if error != OK:
		push_warning("Settings: can't save %s (%s)." % [path, error_string(error)])
		return
	_dirty = false


func _apply_to_engine(key: StringName, value: Variant) -> void:
	if String(key).begins_with("graphics/"):
		_apply_render_setting(key, value)
		return
	match key:
		FULLSCREEN:
			_apply_fullscreen(value)
		MAX_FPS, VSYNC:
			_apply_frame_rate()
		PHYSICS_INTERPOLATION:
			get_tree().physics_interpolation = value
		UI_SCALE:
			# In the canvas_items stretch mode, this is the scale of all 2D over the game; the 3D view does not change.
			get_tree().root.content_scale_factor = value / 100.0
		SOUND_VOLUME:
			_apply_volume(value)
		LANGUAGE:
			TranslationServer.set_locale(value)
		DEBUG_PANEL_SIZE:
			if _debug_panel_style == null:
				_debug_panel_style = load(DebugPanelStyle.DEFAULT_PATH) as DebugPanelStyle
			if _debug_panel_style != null:
				_debug_panel_style.size = value


func _capture_render_defaults() -> void:
	var viewport := get_tree().root
	var defaults := {}
	for key: StringName in _GRAPHICS_VIEWPORT_PROPERTIES:
		defaults[key] = viewport.get(_GRAPHICS_VIEWPORT_PROPERTIES[key])
	defaults[GRAPHICS_RENDER_SCALE] = float(viewport.scaling_3d_scale) * 100.0
	defaults[GRAPHICS_SHARPNESS] = snappedf((2.0 - viewport.fsr_sharpness) * 50.0, 0.01)
	for key: StringName in _GRAPHICS_PROJECT_PROPERTIES:
		defaults[key] = ProjectSettings.get_setting(_GRAPHICS_PROJECT_PROPERTIES[key], DEFAULTS[key])
	set_scene_defaults(defaults)


## Whether the active renderer can apply this preference. Unsupported choices remain saved for later runs.
static func supports_render_setting(key: StringName) -> bool:
	var renderer := RenderingServer.get_current_rendering_method()
	if key in [GRAPHICS_TAA, GRAPHICS_UPSCALER, GRAPHICS_SHARPNESS, GRAPHICS_SSR, GRAPHICS_SSIL,
			GRAPHICS_SSAO_QUALITY, GRAPHICS_SSAO_INTENSITY, IMAGE_SSAO,
			GRAPHICS_VOLUMETRIC_FOG, GRAPHICS_VOLUMETRIC_FOG_DENSITY]:
		return renderer == "forward_plus"
	if key in [GRAPHICS_SCREEN_AA, GRAPHICS_DEBANDING]:
		return renderer != "gl_compatibility"
	return true


func _apply_render_setting(key: StringName, value: Variant) -> void:
	if not is_inside_tree():
		return
	var viewport := get_tree().root
	match key:
		GRAPHICS_RENDER_SCALE, GRAPHICS_UPSCALER, GRAPHICS_TAA:
			_apply_upscaling(viewport)
		GRAPHICS_SHARPNESS:
			viewport.fsr_sharpness = 2.0 - float(value) / 50.0
		GRAPHICS_SHADOW_SIZE:
			RenderingServer.directional_shadow_atlas_set_size(value,
					ProjectSettings.get_setting("rendering/lights_and_shadows/directional_shadow/16_bits", true))
		GRAPHICS_SHADOW_FILTER:
			if RenderingServer.get_current_rendering_method() != "gl_compatibility":
				RenderingServer.directional_soft_shadow_filter_set_quality(value)
		GRAPHICS_SSAO_QUALITY:
			if supports_render_setting(key):
				RenderingServer.environment_set_ssao_quality(value,
						ProjectSettings.get_setting("rendering/environment/ssao/half_size", true),
						ProjectSettings.get_setting("rendering/environment/ssao/adaptive_target", 0.5),
						ProjectSettings.get_setting("rendering/environment/ssao/blur_passes", 2),
						ProjectSettings.get_setting("rendering/environment/ssao/fadeout_from", 50.0),
						ProjectSettings.get_setting("rendering/environment/ssao/fadeout_to", 300.0))
		_:
			if _GRAPHICS_VIEWPORT_PROPERTIES.has(key) and supports_render_setting(key):
				viewport.set(_GRAPHICS_VIEWPORT_PROPERTIES[key], value)


func _apply_upscaling(viewport: Viewport) -> void:
	var mode: int = get_value(GRAPHICS_UPSCALER) if supports_render_setting(GRAPHICS_UPSCALER) else 0
	# Disable TAA before FSR2 and leave a temporal mode before increasing the render resolution.
	viewport.use_taa = false
	viewport.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR
	viewport.scaling_3d_scale = float(get_value(GRAPHICS_RENDER_SCALE)) / 100.0
	viewport.scaling_3d_mode = mode as Viewport.Scaling3DMode
	if supports_render_setting(GRAPHICS_TAA):
		viewport.use_taa = get_value(GRAPHICS_TAA) and mode != Viewport.SCALING_3D_MODE_FSR2


## Only switches between full screen and a window: a window that is already maximized stays so at startup.
static func _apply_fullscreen(on: bool) -> void:
	var mode := DisplayServer.window_get_mode()
	var fullscreen := mode in [DisplayServer.WINDOW_MODE_FULLSCREEN, DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN]
	if on != fullscreen:
		DisplayServer.window_set_mode(
				DisplayServer.WINDOW_MODE_FULLSCREEN if on else DisplayServer.WINDOW_MODE_WINDOWED)


## With V-Sync, an FPS limit at the monitor's refresh rate or above only conflicts with V-Sync (240 on a 240 Hz monitor
## gave about 220 frames), so in that case V-Sync alone limits the frames.
func _apply_frame_rate() -> void:
	var vsync: bool = get_value(VSYNC)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if vsync else DisplayServer.VSYNC_DISABLED)
	var limit: int = get_value(MAX_FPS)
	var refresh := roundi(DisplayServer.screen_get_refresh_rate())
	if vsync and refresh > 0 and limit >= refresh:
		limit = 0
	Engine.max_fps = limit


## Volume of the Master bus: the percentage is a fraction of the amplitude (50% is 6 dB quieter); 0 mutes the bus
## completely.
static func _apply_volume(percent: float) -> void:
	var bus := AudioServer.get_bus_index(&"Master")
	AudioServer.set_bus_mute(bus, percent <= 0.0)
	if percent > 0.0:
		AudioServer.set_bus_volume_db(bus, linear_to_db(percent / 100.0))


static func _section(key: StringName) -> String:
	return String(key).get_slice("/", 0)


static func _name(key: StringName) -> String:
	return String(key).get_slice("/", 1)


## Interface language codes: the fallback scene language first, then loaded translations in alphabetical order.
static func get_locales() -> PackedStringArray:
	var source: String = ProjectSettings.get_setting("internationalization/locale/fallback", "en")
	var locales := PackedStringArray([source])
	var translated := TranslationServer.get_loaded_locales()
	translated.sort()
	for locale: String in translated:
		if not locale in locales:
			locales.append(locale)
	return locales


## The file names of the framing profiles in [constant CAMERA_FRAMING_FOLDER], in alphabetical order. The list is the
## folder's as the editor shows it, also in an exported game, where the files are stored under other names.
static func get_camera_framings() -> PackedStringArray:
	var names := PackedStringArray()
	for file_name: String in ResourceLoader.list_directory(CAMERA_FRAMING_FOLDER):
		if file_name.get_extension() in ["tres", "res"]:
			names.append(file_name)
	names.sort()
	return names


## The framing profile with the file name [param file_name] in [constant CAMERA_FRAMING_FOLDER]; [code]null[/code]
## for an empty name.
static func load_camera_framing(file_name: String) -> OrbitCameraFraming:
	if file_name.is_empty():
		return null
	return load(CAMERA_FRAMING_FOLDER + file_name) as OrbitCameraFraming


## The display name of [param locale] in that language itself.
static func get_native_locale_name(locale: String) -> String:
	return LOCALE_NAMES.get(locale, TranslationServer.get_locale_name(locale))
