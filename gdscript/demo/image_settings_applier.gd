@tool
@icon("res://icon.svg")
class_name DemoImageSettings
extends Node
## Applies the selected lighting base and image preferences to the current level. [WorldLighting] supplies the
## current base; the classic base reproduces the 1.3.0 lighting. Environments are private copies, so shared authored
## presets stay intact. Only setting changes and level loads update the picture.

const _CLASSIC_ENVIRONMENT := preload("res://shared/world/lighting/world_environment_classic.tres")
const _CLASSIC_SUN_ENERGY := 1.1
const _CLASSIC_SUN_COLOR := Color(1.0, 0.95, 0.86)

const _ENVIRONMENT_PROPERTIES := {
	GameSettings.IMAGE_EXPOSURE: &"tonemap_exposure",
	GameSettings.IMAGE_CONTRAST: &"adjustment_contrast",
	GameSettings.IMAGE_SATURATION: &"adjustment_saturation",
	GameSettings.IMAGE_GLOW: &"glow_enabled",
	GameSettings.IMAGE_GLOW_INTENSITY: &"glow_intensity",
	GameSettings.IMAGE_SSAO: &"ssao_enabled",
	GameSettings.IMAGE_AMBIENT_ENERGY: &"ambient_light_energy",
	GameSettings.IMAGE_FOG: &"fog_enabled",
	GameSettings.IMAGE_FOG_DENSITY: &"fog_density",
	GameSettings.GRAPHICS_SSAO_INTENSITY: &"ssao_intensity",
	GameSettings.GRAPHICS_SSR: &"ssr_enabled",
	GameSettings.GRAPHICS_SSIL: &"ssil_enabled",
	GameSettings.GRAPHICS_VOLUMETRIC_FOG: &"volumetric_fog_enabled",
	GameSettings.GRAPHICS_VOLUMETRIC_FOG_DENSITY: &"volumetric_fog_density",
}

## Off: keep authored lighting, without applying or capturing player image preferences. Read at startup.
@export var use_saved_settings := true:
	set(value):
		use_saved_settings = value
		update_configuration_warnings()

## The host of the levels whose image settings are controlled by the demo window.
@export var levels: LevelHost:
	set(value):
		levels = value
		update_configuration_warnings()

var _world: WorldLighting
var _environment: Environment
var _sun: DirectionalLight3D
var _authored_environment: Environment
var _base_environment: Environment
var _authored_sun_energy := 1.0
var _authored_sun_color := Color.WHITE
var _authored_shadow_values := {}
var _reset_image_values_pending := false
var _preset_revision := 0
var _applied_preset := -1


func _ready() -> void:
	if Engine.is_editor_hint():
		return
	if not use_saved_settings:
		return
	assert(levels != null, "DemoImageSettings: assign the LevelHost node.")
	_activate_world(levels.get_current_level() as WorldLighting)
	levels.level_loaded.connect(_on_level_loaded)
	Settings.changed.connect(_on_setting_changed)


func _on_level_loaded(level: Node3D, _spawn: Node3D) -> void:
	if Engine.is_editor_hint():
		return
	_activate_world(level as WorldLighting)


func _activate_world(world: WorldLighting) -> void:
	if is_instance_valid(_world) and world == _world:
		return
	_world = world
	_environment = null
	_sun = null
	_authored_environment = null
	_base_environment = null
	_authored_shadow_values = {}
	if world == null:
		return
	if world.world_environment != null:
		_authored_environment = world.world_environment.environment
	_sun = world.sun
	if _sun != null:
		_authored_sun_energy = _sun.light_energy
		_authored_sun_color = _sun.light_color
		_authored_shadow_values = {
			GameSettings.GRAPHICS_SHADOWS: _sun.shadow_enabled,
			GameSettings.GRAPHICS_SHADOW_DISTANCE: _sun.directional_shadow_max_distance,
			GameSettings.GRAPHICS_SHADOW_BLEND_SPLITS: _sun.directional_shadow_blend_splits,
			GameSettings.GRAPHICS_SHADOW_FADE_START: _sun.directional_shadow_fade_start * 100.0,
		}
	_apply_preset()


## Rebuild the private environment from its base; an explicit preset switch also restores its image adjustments.
func _apply_preset() -> void:
	_preset_revision += 1
	var revision := _preset_revision
	if not is_instance_valid(_world) or not _world.is_inside_tree():
		return
	var reset_values := _reset_image_values_pending
	_reset_image_values_pending = false
	_applied_preset = Settings.get_value(GameSettings.IMAGE_LIGHTING_PRESET)
	var classic := _applied_preset == 0
	_base_environment = _CLASSIC_ENVIRONMENT if classic else _authored_environment
	var defaults := {}
	_environment = null
	if _world.world_environment != null:
		if _base_environment != null:
			_environment = _base_environment.duplicate_deep(Resource.DEEP_DUPLICATE_ALL) as Environment
		_world.world_environment.environment = _environment
	if _environment != null:
		for key: StringName in _ENVIRONMENT_PROPERTIES:
			defaults[key] = _base_environment.get(_ENVIRONMENT_PROPERTIES[key])
	if is_instance_valid(_sun):
		_sun.light_color = _CLASSIC_SUN_COLOR if classic else _authored_sun_color
		defaults[GameSettings.IMAGE_SUN_ENERGY] = _CLASSIC_SUN_ENERGY if classic else _authored_sun_energy
		defaults.merge(_authored_shadow_values)
	Settings.set_scene_defaults(defaults)
	if revision != _preset_revision:
		return
	if reset_values:
		for key: StringName in defaults:
			if String(key).begins_with("image/"):
				Settings.set_value(key, defaults[key])
				if revision != _preset_revision:
					return
	for key: StringName in defaults:
		_apply(key, Settings.get_value(key))
		if revision != _preset_revision:
			return


func _on_setting_changed(key: StringName, _value: Variant) -> void:
	if Engine.is_editor_hint():
		return
	if key == GameSettings.IMAGE_LIGHTING_PRESET:
		if Settings.get_value(key) == _applied_preset and not _reset_image_values_pending:
			return
		_reset_image_values_pending = true
		_apply_preset()
		return
	_apply(key, Settings.get_value(key))


func _apply(key: StringName, value: Variant) -> void:
	if not GameSettings.supports_render_setting(key):
		return
	if _environment != null and _ENVIRONMENT_PROPERTIES.has(key):
		_environment.set(_ENVIRONMENT_PROPERTIES[key], value)
		if key in [GameSettings.IMAGE_CONTRAST, GameSettings.IMAGE_SATURATION]:
			_environment.adjustment_enabled = _base_environment.adjustment_enabled \
					or not is_equal_approx(_environment.adjustment_contrast, 1.0) \
					or not is_equal_approx(_environment.adjustment_saturation, 1.0)
	elif is_instance_valid(_sun):
		match key:
			GameSettings.IMAGE_SUN_ENERGY:
				_sun.light_energy = value
			GameSettings.GRAPHICS_SHADOWS:
				_sun.shadow_enabled = value
			GameSettings.GRAPHICS_SHADOW_DISTANCE:
				_sun.directional_shadow_max_distance = value
			GameSettings.GRAPHICS_SHADOW_BLEND_SPLITS:
				_sun.directional_shadow_blend_splits = value
			GameSettings.GRAPHICS_SHADOW_FADE_START:
				_sun.directional_shadow_fade_start = float(value) / 100.0


func _get_configuration_warnings() -> PackedStringArray:
	var warnings := PackedStringArray()
	if use_saved_settings and levels == null:
		warnings.append("Assign the demo's LevelHost node.")
	return warnings
