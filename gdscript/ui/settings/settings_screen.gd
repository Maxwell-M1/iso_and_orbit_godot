class_name DemoSettingsScreen
extends UiScreen
## The settings window (F10): controls, camera, character, interface, display, graphics, image, sound,
## optional network settings and updates.
##
## Each control is bound to its setting by itself ([SettingCheckButton], [SettingOptionButton], [SettingSlider],
## [SettingLanguageButton]), so the window only shows the dependencies between them and the hints. A new setting is a
## new control in the scene with a key from [GameSettings]; the window code does not need to change.
##
## The tab pages are [ScrollContainer]s: a long tab scrolls (following the keyboard focus too), and the window does
## not grow. The window height is the [member Control.custom_minimum_size] of the [TabContainer].
## The header reads the shared demo and addon release version from [code]application/config/version[/code].

## Settings that decide whether other controls of the window can be changed (see [method _update_dependent_rows]).
const _DEPENDENCY_KEYS: Array[StringName] = [
	GameSettings.CAMERA_KEYS_MODE, GameSettings.INTERACTION_MODE, GameSettings.JUMP, GameSettings.SPRINT,
	GameSettings.FATIGUE, GameSettings.CAMERA_PAN, GameSettings.CAMERA_PAN_REQUIRE_BUTTON,
	GameSettings.CAMERA_FOLLOW, GameSettings.CAMERA_FOLLOW_EXCEPT_TOWARD,
	GameSettings.CAMERA_ALIGN_PITCH, GameSettings.CAMERA_ALIGN_HEIGHT, GameSettings.CHARACTER_HOVER,
	GameSettings.IMAGE_GLOW, GameSettings.IMAGE_FOG, GameSettings.IMAGE_SSAO,
	GameSettings.GRAPHICS_UPSCALER, GameSettings.GRAPHICS_SHADOWS, GameSettings.GRAPHICS_VOLUMETRIC_FOG,
]

@onready var _pan_return_row: Control = %PanReturnRow
@onready var _pan_return: OptionButton = %PanReturn
@onready var _pan_speed_row: Control = %PanSpeedRow
@onready var _pan_speed: SettingSlider = %PanSpeed
@onready var _pan_inverted: CheckButton = %PanInverted
@onready var _pan_require_button: CheckButton = %PanRequireButton
@onready var _pan_hint: Label = %PanHint
@onready var _pan_button_hint: Label = %PanButtonHint
@onready var _follow_time_row: Control = %FollowTimeRow
@onready var _follow_time: SettingSlider = %FollowTime
@onready var _follow_except_toward: CheckButton = %FollowExceptToward
@onready var _follow_except_toward_row: Control = %FollowExceptTowardRow
@onready var _follow_except_toward_angle: SettingSlider = %FollowExceptTowardAngle
@onready var _align_pitch_row: Control = %AlignPitchRow
@onready var _align_pitch_angle: SettingSlider = %AlignPitchAngle
@onready var _align_pitch_time_row: Control = %AlignPitchTimeRow
@onready var _align_pitch_time: SettingSlider = %AlignPitchTime
@onready var _align_height_row: Control = %AlignHeightRow
@onready var _align_height_level: SettingSlider = %AlignHeightLevel
@onready var _align_height_time_row: Control = %AlignHeightTimeRow
@onready var _align_height_time: SettingSlider = %AlignHeightTime
@onready var _backward_slowdown_row: Control = %BackwardSlowdownRow
@onready var _backward_slowdown: SettingSlider = %BackwardSlowdown
@onready var _highlight_nearby: CheckButton = %HighlightNearby
@onready var _jump_height_row: Control = %JumpHeightRow
@onready var _jump_height: SettingSlider = %JumpHeight
@onready var _sprint_mode_row: Control = %SprintModeRow
@onready var _sprint_mode: OptionButton = %SprintMode
@onready var _sprint_bonus_row: Control = %SprintBonusRow
@onready var _sprint_bonus: SettingSlider = %SprintBonus
@onready var _fatigue: CheckButton = %Fatigue
@onready var _sprint_duration_row: Control = %SprintDurationRow
@onready var _sprint_duration: SettingSlider = %SprintDuration
@onready var _sound_footsteps: CheckButton = %SoundFootsteps
@onready var _vsync_hint: Label = %VsyncHint
@onready var _fullscreen: CheckButton = %Fullscreen
@onready var _version: Label = %Version
@onready var _updates: UpdatesPage = %Updates
@onready var _glow_intensity_row: Control = %GlowIntensityRow
@onready var _glow_intensity: SettingSlider = %GlowIntensity
@onready var _fog_density_row: Control = %FogDensityRow
@onready var _fog_density: SettingSlider = %FogDensity
@onready var _tabs: TabContainer = $Center/Window/Layout/Tabs
@onready var _dim: ColorRect = $Dim
@onready var _unsupported_renderer: Label = %UnsupportedRenderer
# Each entry contains the bound control and its optional row, so dependencies dim the whole row consistently.
@onready var _render_controls := {
	GameSettings.GRAPHICS_SCREEN_AA: [%ScreenAa, %ScreenAaRow],
	GameSettings.GRAPHICS_TAA: [%TemporalAa, null],
	GameSettings.GRAPHICS_UPSCALER: [%Upscaler, %UpscalerRow],
	GameSettings.GRAPHICS_SHARPNESS: [%FsrSharpness, %FsrSharpnessRow],
	GameSettings.GRAPHICS_SHADOW_SIZE: [%ShadowSize, %ShadowSizeRow],
	GameSettings.GRAPHICS_SHADOW_FILTER: [%ShadowFilter, %ShadowFilterRow],
	GameSettings.GRAPHICS_SHADOW_DISTANCE: [%ShadowDistance, %ShadowDistanceRow],
	GameSettings.GRAPHICS_SHADOW_BLEND_SPLITS: [%ShadowBlendSplits, null],
	GameSettings.GRAPHICS_SHADOW_FADE_START: [%ShadowFadeStart, %ShadowFadeStartRow],
	GameSettings.IMAGE_SSAO: [%Ssao, null],
	GameSettings.GRAPHICS_SSAO_QUALITY: [%SsaoQuality, %SsaoQualityRow],
	GameSettings.GRAPHICS_SSAO_INTENSITY: [%SsaoIntensity, %SsaoIntensityRow],
	GameSettings.GRAPHICS_SSR: [%ScreenReflections, null],
	GameSettings.GRAPHICS_SSIL: [%IndirectLight, null],
	GameSettings.GRAPHICS_DEBANDING: [%Debanding, null],
	GameSettings.GRAPHICS_VOLUMETRIC_FOG: [%VolumetricFog, null],
	GameSettings.GRAPHICS_VOLUMETRIC_FOG_DENSITY: [%VolumetricDensity, %VolumetricDensityRow],
}

var _default_dim_color: Color

# Pages not visited after reopening still need their saved positions once their scroll ranges are laid out.
var _pending_scroll_positions: Dictionary = {}


func _ready() -> void:
	_default_dim_color = _dim.color
	var version: String = ProjectSettings.get_setting("application/config/version", "")
	_version.text = "v%s" % version if not version.is_empty() else ""
	Settings.changed.connect(_on_setting_changed)
	_update_dependent_rows()
	# Inside the editor (the Game tab or its floating window) the window belongs to the editor, and the game cannot
	# change its mode.
	_set_enabled(_fullscreen, not Engine.is_embedded_in_editor())
	# The code composes the V-Sync hint from a translation and the monitor's refresh rate.
	_vsync_hint.auto_translate_mode = AUTO_TRANSLATE_MODE_DISABLED
	_update_vsync_hint()
	_tabs.tab_changed.connect(_on_tab_changed)
	_update_image_preview()


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		_update_vsync_hint()


func _screen_closed() -> void:
	Settings.save()


## The UI root supplies its checker to the Updates tab each time this window opens.
func setup_updates(checker: UpdateChecker) -> void:
	_updates.setup(checker)


## Selects the visible tab whose node name is [param tab_name], if present.
func select_tab(tab_name: StringName) -> void:
	for index in _tabs.get_tab_count():
		if _tabs.get_tab_control(index).name == tab_name and not _tabs.is_tab_hidden(index):
			_tabs.current_tab = index
			_update_image_preview()
			return


## The selected page and each page's scroll positions, for the UI root to keep between window instances.
func get_view_state() -> Dictionary:
	var positions := _pending_scroll_positions.duplicate()
	for index in _tabs.get_tab_count():
		var page := _tabs.get_tab_control(index) as ScrollContainer
		if page != null and not positions.has(page.name):
			positions[page.name] = Vector2i(page.scroll_horizontal, page.scroll_vertical)
	return {"tab": _tabs.get_current_tab_control().name, "scroll_positions": positions}


## Restore after the window enters the tree. The tab bar holds the focus until the page has its scroll position back;
## then the first setting in view takes it, so that the focus does not move the page's scroll.
func restore_view_state(state: Dictionary) -> void:
	if state.is_empty():
		return
	_pending_scroll_positions = state.get("scroll_positions", {}).duplicate()
	var selected: StringName = state.get("tab", &"")
	for index in _tabs.get_tab_count():
		if _tabs.get_tab_control(index).name == selected:
			_tabs.current_tab = index
			break
	_tabs.get_tab_bar().grab_focus()
	_restore_current_scroll.call_deferred(true)


func _on_tab_changed(_tab: int) -> void:
	_update_image_preview()
	_restore_current_scroll.call_deferred()


## Image tuning shows the scene at its real brightness; the transparent blocker still keeps the window modal.
func _update_image_preview() -> void:
	_dim.color = _default_dim_color
	if _tabs.get_current_tab_control().name in [&"Image", &"Rendering"]:
		_dim.color.a = 0.0


func _restore_current_scroll(focus_in_view := false) -> void:
	if not is_inside_tree():
		return
	var page := _tabs.get_current_tab_control() as ScrollContainer
	if page == null:
		return
	if _pending_scroll_positions.has(page.name):
		var scroll_position: Vector2i = _pending_scroll_positions[page.name]
		page.set_deferred("scroll_horizontal", scroll_position.x)
		page.set_deferred("scroll_vertical", scroll_position.y)
		_pending_scroll_positions.erase(page.name)
	if focus_in_view:
		# The page is laid out at its restored scroll position by the next frame.
		var focus := _focus_first_in_view.bind(page)
		if not get_tree().process_frame.is_connected(focus):
			get_tree().process_frame.connect(focus, CONNECT_ONE_SHOT)


## The first setting wholly in view on [param page] takes the keyboard focus from the tab bar; with none in view, the
## tab bar keeps it. A focus the player has already moved stays where it is.
func _focus_first_in_view(page: ScrollContainer) -> void:
	if not is_inside_tree():
		return
	if _tabs.get_current_tab_control() != page or get_viewport().gui_get_focus_owner() != _tabs.get_tab_bar():
		return
	var view := page.get_global_rect()
	for control: Control in page.find_children("*", "Control", true, false):
		if (control.focus_mode == FOCUS_ALL and control.is_visible_in_tree()
				and view.encloses(control.get_global_rect())):
			control.grab_focus()
			return


func _on_reset_pressed() -> void:
	Settings.reset_to_defaults()


func _on_setting_changed(key: StringName, _value: Variant) -> void:
	if key in _DEPENDENCY_KEYS:
		_update_dependent_rows()
	elif key == GameSettings.VSYNC or key == GameSettings.MAX_FPS:
		_update_vsync_hint()


## Controls that make sense only with another setting: the backward slowdown with sidestepping on RMB (only there
## does S move the character backward), the jump height with jumping, everything about the sprint with the sprint,
## the stamina also with fatigue; the speed of the turn and the run toward the camera when the camera follows the run,
## the angle of that run also when it is excepted; the pitch and its speed when the camera aligns the pitch, the
## height and its speed when it aligns the height; the footstep sounds without floating (a floating hero has no
## steps).
func _update_dependent_rows() -> void:
	var camera_keys: int = Settings.get_value(GameSettings.CAMERA_KEYS_MODE)
	var interaction_mode: int = Settings.get_value(GameSettings.INTERACTION_MODE)
	var jump: bool = Settings.get_value(GameSettings.JUMP)
	var sprint: bool = Settings.get_value(GameSettings.SPRINT)
	var fatigue: bool = Settings.get_value(GameSettings.FATIGUE)
	var pan: bool = Settings.get_value(GameSettings.CAMERA_PAN)
	var follow: bool = Settings.get_value(GameSettings.CAMERA_FOLLOW)
	var except_toward: bool = Settings.get_value(GameSettings.CAMERA_FOLLOW_EXCEPT_TOWARD)
	var align_pitch: bool = Settings.get_value(GameSettings.CAMERA_ALIGN_PITCH)
	var align_height: bool = Settings.get_value(GameSettings.CAMERA_ALIGN_HEIGHT)
	var hover: bool = Settings.get_value(GameSettings.CHARACTER_HOVER)
	_set_enabled(_backward_slowdown, camera_keys == PointClickMoveInput.KeysMode.SIDESTEP, _backward_slowdown_row)
	_set_enabled(_highlight_nearby, interaction_mode != GameSettings.InteractionMode.MOUSE_ONLY)
	_set_enabled(_jump_height, jump, _jump_height_row)
	_set_enabled(_sprint_mode, sprint, _sprint_mode_row)
	_set_enabled(_sprint_bonus, sprint, _sprint_bonus_row)
	_set_enabled(_fatigue, sprint)
	_set_enabled(_sprint_duration, sprint and fatigue, _sprint_duration_row)
	_set_enabled(_pan_return, pan, _pan_return_row)
	_set_enabled(_pan_speed, pan, _pan_speed_row)
	_set_enabled(_pan_inverted, pan)
	_set_enabled(_pan_require_button, pan)
	_pan_button_hint.visible = Settings.get_value(GameSettings.CAMERA_PAN_REQUIRE_BUTTON)
	_pan_hint.visible = not _pan_button_hint.visible
	_pan_hint.modulate.a = 1.0 if pan else 0.5
	_pan_button_hint.modulate.a = _pan_hint.modulate.a
	_set_enabled(_follow_time, follow, _follow_time_row)
	_set_enabled(_follow_except_toward, follow)
	_set_enabled(_follow_except_toward_angle, follow and except_toward, _follow_except_toward_row)
	_set_enabled(_align_pitch_angle, align_pitch, _align_pitch_row)
	_set_enabled(_align_pitch_time, align_pitch, _align_pitch_time_row)
	_set_enabled(_align_height_level, align_height, _align_height_row)
	_set_enabled(_align_height_time, align_height, _align_height_time_row)
	_set_enabled(_sound_footsteps, not hover)
	_set_enabled(_glow_intensity, Settings.get_value(GameSettings.IMAGE_GLOW), _glow_intensity_row)
	_set_enabled(_fog_density, Settings.get_value(GameSettings.IMAGE_FOG), _fog_density_row)
	_update_render_controls()


func _update_render_controls() -> void:
	var upscaler: int = Settings.get_value(GameSettings.GRAPHICS_UPSCALER)
	var shadows: bool = Settings.get_value(GameSettings.GRAPHICS_SHADOWS)
	var ssao: bool = Settings.get_value(GameSettings.IMAGE_SSAO)
	var volumetric: bool = Settings.get_value(GameSettings.GRAPHICS_VOLUMETRIC_FOG)
	var unsupported := false
	for key: StringName in _render_controls:
		var supported := GameSettings.supports_render_setting(key)
		unsupported = unsupported or not supported
		var enabled := supported
		match key:
			GameSettings.GRAPHICS_TAA:
				enabled = enabled and upscaler != Viewport.SCALING_3D_MODE_FSR2
			GameSettings.GRAPHICS_SHARPNESS:
				enabled = enabled and upscaler != Viewport.SCALING_3D_MODE_BILINEAR
			GameSettings.GRAPHICS_SHADOW_SIZE, GameSettings.GRAPHICS_SHADOW_FILTER, \
					GameSettings.GRAPHICS_SHADOW_DISTANCE, GameSettings.GRAPHICS_SHADOW_BLEND_SPLITS, \
					GameSettings.GRAPHICS_SHADOW_FADE_START:
				enabled = enabled and shadows
			GameSettings.GRAPHICS_SSAO_QUALITY, GameSettings.GRAPHICS_SSAO_INTENSITY:
				enabled = enabled and ssao
			GameSettings.GRAPHICS_VOLUMETRIC_FOG_DENSITY:
				enabled = enabled and volumetric
		var controls: Array = _render_controls[key]
		_set_enabled(controls[0], enabled, controls[1])
	_unsupported_renderer.visible = unsupported


## A disabled control cannot be changed, and its row is paler (a button without a row looks disabled anyway).
static func _set_enabled(control: Control, enabled: bool, row: Control = null) -> void:
	if control is Slider:
		(control as Slider).editable = enabled
	elif control is BaseButton:
		(control as BaseButton).disabled = not enabled
	if row != null:
		row.modulate.a = 1.0 if enabled else 0.5


func _update_vsync_hint() -> void:
	var refresh := roundi(DisplayServer.screen_get_refresh_rate())
	var monitor := tr(" (%d Hz)") % refresh if refresh > 0 else ""
	_vsync_hint.text = tr("With V-Sync there are never more frames than the monitor's refresh rate%s, and an FPS "
			+ "limit above it has no effect. The smoothest limits are those that divide this rate evenly.") % monitor
