# Settings

[← Documentation index](index.md)

Press F10 to open **Settings** (pauses single-player games and empty hosts); press Esc or F10 to close it. Changes
apply immediately (except dragging **Interface scale** with the mouse, which applies on release) and save to
`user://settings.cfg` on close and on exit. Click **Reset all** to restore defaults. Within a session, the window
reopens on the last active tab and restores every page's scroll offset.

Defaults are defined in `DEFAULTS` inside `gdscript/settings/game_settings.gd`, and `gdscript/demo/settings_applier.gd`
maps gameplay keys to demo node properties (script defaults on standalone components may differ, noted below).
Scene-authored property values act as defaults whenever no saved override exists and when clicking **Reset all**. Set
`SettingsApplier.use_saved_settings` to `false` to keep authored hero properties untouched while engine and rendering
settings still apply; level lighting uses a separate `DemoImageSettings.use_saved_settings` flag. See
[UI: Settings](systems/ui.md#settings) for implementation details.

For a standalone hero without the demo menu, use [Configurations](configurations.md) to edit **Inspector** properties
directly. Labels below show default bindings; the running menu substitutes live keys from **Input Map**.

## Controls

| Setting | Key | Default | Applied to |
|---|---|---|---|
| **Held LMB**: Straight to the cursor / To the point along a path | `gameplay/hold_mode` | Straight to the cursor | `PointClickMoveInput.hold_mode` |
| **RMB + WASD**: Off / Sidestep / Turn | `gameplay/camera_keys_mode` | Turn | `PointClickMoveInput.keys_with_camera` (script default: `SIDESTEP`); Off also hides its line of the controls hint |
| **LMB + RMB + A/D**: Off / Sidestep / Diagonal | `gameplay/camera_steer_keys_mode` | Diagonal | `PointClickMoveInput.keys_with_camera_steer` (script default: `SIDESTEP`); Off also hides its line of the controls hint |
| **Backing up (S) slower by** 0…80% (Sidestep only) | `gameplay/backward_slowdown` | 30% | `LocomotionSettings.backward_speed_multiplier = 1 − value / 100` |
| **Hide the cursor while running with LMB held** | `gameplay/hide_cursor_on_hold` | On | `PointClickMoveInput.hide_cursor_while_held` |
| **RMB while running with LMB only turns the camera** | `gameplay/look_around` | On | `PointClickMoveInput.look_around_while_held`; Off also hides its line of the controls hint |
| **Interaction**: Mouse and key / Mouse only / Key only | `gameplay/interaction_mode` | Mouse and key | `InteractablePointer.enabled`, `ClickToInteract.enabled`, and `ActionPrompt.enabled` |
| **Highlight nearby object for E** | `gameplay/highlight_nearby` | On | `Main.set_highlight_nearby()` (locked while **Interaction** is set to **Mouse only**) |

## Camera

| Setting | Key | Default | Applied to |
|---|---|---|---|
| **Camera profile**: Standard / Closer to the hero / Far view / Smooth tilt | `camera/framing` | Standard | `OrbitCameraRig.framing`: the profile from `gdscript/player/framing/` (Standard clears it, leaving the rig's own pitch and distance settings) |
| **Camera pan** | `camera/pan` | On | `OrbitCameraRig.pan_enabled` |
| **Return to hero** (When the hero moves / On release) | `camera/pan_return` | When the hero moves | `OrbitCameraRig.pan_return` |
| **Camera pan speed** (10–300%) | `camera/pan_speed` | 100% | `OrbitCameraRig.pan_speed` |
| **Invert camera pan** | `camera/pan_inverted` | Off | `OrbitCameraRig.pan_inverted` |
| **Hold LMB** | `camera/pan_require_button` | Off | `OrbitCameraRig.pan_require_button` |
| **RMB tilts the camera up and down** | `camera/mouse_pitch` | Off | `OrbitCameraRig.mouse_pitch` |
| **Turn the camera to follow the run** | `camera/follow` | Off | `OrbitCameraRig.follow_movement` |
| **Turn in** 0…10 s ("instant" at 0) | `camera/follow_time` | 1.1 s | `OrbitCameraRig.follow_time` (script default: 1.5 s) |
| **Except a run toward the camera** | `camera/follow_except_toward` | On | `OrbitCameraRig.follow_toward_camera_angle` (Off sets `0`, allowing yaw follow behind toward-camera runs) |
| **Angle** 5…60° | `camera/follow_except_toward_angle` | 30° | `OrbitCameraRig.follow_toward_camera_angle = value` while the exception is on |
| **Align the camera tilt on the run** | `camera/align_pitch` | Off | `OrbitCameraRig.follow_pitch` |
| **Tilt down** 8…80° | `camera/align_pitch_angle` | 22° | `OrbitCameraRig.follow_pitch_angle = -deg_to_rad(value)` (script default: −40°) |
| **Align the tilt in** 0…10 s ("instant" at 0) | `camera/align_pitch_time` | 1.1 s | `OrbitCameraRig.follow_pitch_time` (script default: 1.5 s) |
| **Align the camera height on the run** | `camera/align_height` | Off | `OrbitCameraRig.follow_zoom` |
| **Height** 0…100% | `camera/align_height_level` | 55% | `OrbitCameraRig.follow_zoom_level = value / 100` (0% nearest/lowest, 100% farthest/highest) |
| **Align the height in** 0…10 s ("instant" at 0) | `camera/align_height_time` | 1.5 s | `OrbitCameraRig.follow_zoom_time` |
| **The cursor keeps its aim while the camera turns** | `camera/keep_aim` | On | `PointClickMoveInput.keep_aim_on_camera_turn` |
| **The camera stops at obstacles behind it** | `camera/keep_out_of_geometry` | On | `CameraArm.keep_out_of_geometry` |
| **Move in when the character is hidden** | `camera/pull_in_on_occlusion` | Off | `CameraArm.pull_in_on_occlusion` |

Turning off **Camera pan** immediately centres the view and disables the other pan controls. Turning it back on
restores access to the saved preferences. See [Pan the camera](systems/camera.md#pan-the-camera).

**Camera profile** lists every [framing profile](systems/camera.md#framing-profiles) in `gdscript/player/framing/`
under its resource name (or its file name without one), so a `.tres` file added there shows up in the list. The setting
stores the file name; a saved profile that is gone falls back to the default. The default is Standard, or the profile
from that folder assigned to `CameraRig.framing` in the hero scene.

## Character

| Setting | Key | Default | Applied to |
|---|---|---|---|
| **Hero look**: 1–10 | `character/look` | 8 · Necromancer | `CharacterAppearance.set_look()` |
| **Float above the ground** | `character/hover` | Off | `CharacterHover.enabled` on `Hero/Character/Visual/Hover` (script default: `true`; disabled in `player.tscn`); floating suppresses footsteps and applies `player_floating_fall.tres` |
| **Don't fall off ledges** | `gameplay/ledge_guard` | On | `LedgeGuard.enabled` |
| **Jump (Space)** | `character/jump` | On | `GroundCharacter.can_jump`; Off also hides its line of the controls hint |
| **Jump height** 0.5…1.5 m | `character/jump_height` | 1.0 m | `GroundCharacter.jump_height` |
| **Sprint (Shift)** | `character/sprint` | On | `GroundCharacter.can_sprint`; Off also hides its line of the controls hint |
| **Shift**: Hold / Press: on, again: off | `character/sprint_mode` | Hold | `CharacterActionInput.sprint_mode` |
| **Speed bonus** +10…+100% | `character/sprint_bonus` | +50% | `LocomotionSettings.sprint_speed_multiplier = 1 + value / 100` |
| **Sprint fatigue** | `character/fatigue` | On | `GroundCharacter.sprint_tires` |
| **Stamina lasts** 3…10 s | `character/sprint_duration` | 5.0 s | `GroundCharacter.sprint_duration` |

Note that **Don't fall off ledges** stores its preference under `gameplay/ledge_guard` even though its toggle appears
on the **Character** tab.

## Interface

| Setting | Key | Default | Applied to |
|---|---|---|---|
| **Language** (installed UI translations) | `interface/language` | English | `TranslationServer.set_locale()` |
| **Interface scale** 50…100% | `interface/ui_scale` | 75% | Root window `content_scale_factor` |
| **Cursor scale** 50…200% | `interface/cursor_scale` | 100% | `CursorController.cursor_scale = value / 100` (100% uses each `CursorStyle.base_size`, 48 px by default) |
| **FPS counter** | `interface/fps_counter` | On | `DebugPanels/Dock/FpsCounter` visibility |
| **Controls hint and speed** | `interface/help` | On | `DebugPanels/Dock/Controls` visibility (a `DebugPanel` with `DemoControlsHint.get_hint()`) |
| **Character path line** | `interface/path_line` | Off | `Hero/PathView` visibility |
| **Character state and events** | `interface/character_state` | Off | `DebugPanels/Dock/CharacterState` visibility (a `DebugPanel` with `GroundCharacter.get_debug_facts()` and `get_debug_log()`) |
| **Objects: click areas and reach** | `interface/interactables_debug` | Off | `DebugPanels/Dock/InteractablesState` (a `DebugPanel` with `InteractablePointer.get_debug_facts()` and `ClickToInteract.get_debug_facts()`) and the hero's `InteractableDebugView` visibility |
| **Debug panel size**: Tiny / Small / Normal / Large | `interface/debug_panel_size` | Normal | `DebugPanelStyle.size` of the shared `default_style.tres`: every debug panel of the demo (14, 15, 19 or 24 px of the screen) |

**Interface scale** scales all 2D HUD overlays, prompts, loading screen, and windows without touching the 3D viewport
(100% is authored size); the debug panels keep their own size (**Debug panel size**). Dragging the slider applies on
mouse release so the slider does not shift under the cursor; keyboard and mouse wheel adjustments apply immediately.

A second saved flag, `interface/language_chosen`, records whether an interface language has already been chosen on
first launch (or changed manually under **Interface → Language**). **Reset all** resets `interface/language` to English
while preserving `interface/language_chosen`, so the first-run language prompt does not reappear.

## Display

| Setting | Key | Default | Applied to |
|---|---|---|---|
| **Fullscreen** | `display/fullscreen` | Off | `DisplayServer.window_set_mode()` |
| **FPS limit**: 24, 30, 60, 120, 240, Unlimited | `display/max_fps` | Unlimited | `Engine.max_fps` |
| **Vertical sync (V-Sync)** | `display/vsync` | Off | `DisplayServer.window_set_vsync_mode()` |
| **Physics interpolation (character and camera)** | `display/physics_interpolation` | On | `SceneTree.physics_interpolation` |
| **Silhouette outline behind obstacles** | `display/silhouette_outline` | On | `OccludedSilhouette.outline_enabled` |

**Fullscreen** is disabled when running embedded inside the editor's **Game** tab or its floating window (**Make Game
Workspace Floating on Next Play**), because the editor owns that window. To test fullscreen from the editor, disable
**Embed Game on Next Play** in the **Game** tab's options menu so the game opens in a standalone window.

When V-Sync is enabled, any FPS limit at or above the monitor's refresh rate is skipped so the engine cap does not
fight V-Sync and drop frames below refresh rate.

With physics interpolation disabled, the character and camera step visibly at 60 Hz
(`get_global_transform_interpolated()` returns the last tick's position). On monitors above 60 Hz this appears choppy,
visible wobble during turns because the camera updates every frame while the body steps only every physics tick.

## Graphics

Defaults match the project's initial rendering settings. Changes apply live while the game stays paused behind the
transparent window.

| Setting | Key | Default | Applied to |
|---|---|---|---|
| **Geometry antialiasing (MSAA)**: Off, 2×, 4×, 8× | `graphics/msaa` | 4× | Root `Viewport.msaa_3d` |
| **Screen-space antialiasing**: Off, FXAA, SMAA | `graphics/screen_aa` | Off | Root `Viewport.screen_space_aa` |
| **Temporal antialiasing (TAA)** | `graphics/taa` | Off | Root `Viewport.use_taa` (locked under FSR 2.2) |
| **3D render scale** 50…200% | `graphics/render_scale` | 100% | Root `Viewport.scaling_3d_scale = value / 100` |
| **Resolution scaling**: Bilinear, FSR 1.0, FSR 2.2 | `graphics/upscaler` | Bilinear | Root `Viewport.scaling_3d_mode` |
| **FSR sharpness** 0…100% | `graphics/sharpness` | 90% | Root `Viewport.fsr_sharpness = 2 − value / 50` (locked under Bilinear) |
| **Mesh LOD threshold** 0…8 px ("Full detail" at 0) | `graphics/mesh_lod` | 1 px | Root `Viewport.mesh_lod_threshold` |
| **Enable sun shadows** | `graphics/shadows` | On | Level sun `DirectionalLight3D.shadow_enabled` |
| **Shadow map resolution**: 512…8192 | `graphics/shadow_size` | 4096 | `RenderingServer.directional_shadow_atlas_set_size()` |
| **Shadow filtering**: Hard…Ultra | `graphics/shadow_filter` | Ultra | `RenderingServer.directional_soft_shadow_filter_set_quality()` |
| **Shadow distance** 10…150 m | `graphics/shadow_distance` | 70 m | Level sun `DirectionalLight3D.directional_shadow_max_distance` |
| **Blend shadow cascades** | `graphics/shadow_blend_splits` | Off | Level sun `DirectionalLight3D.directional_shadow_blend_splits` |
| **Shadow fade start** 0…100% | `graphics/shadow_fade_start` | 80% | Level sun `DirectionalLight3D.directional_shadow_fade_start = value / 100` |
| **SSAO quality**: Very low…Ultra | `graphics/ssao_quality` | Medium | `RenderingServer.environment_set_ssao_quality()` |
| **SSAO intensity** 0…4 | `graphics/ssao_intensity` | 2.00 | Level `Environment.ssao_intensity` |
| **Screen-space reflections (SSR)** | `graphics/ssr` | Off | Level `Environment.ssr_enabled` |
| **Screen-space indirect lighting (SSIL)** | `graphics/ssil` | Off | Level `Environment.ssil_enabled` |
| **Reduce gradient banding** | `graphics/debanding` | Off | Root `Viewport.use_debanding` |
| **Enable volumetric fog** | `graphics/volumetric_fog` | Off | Level `Environment.volumetric_fog_enabled` |
| **Volumetric fog density** 0…0.2 | `graphics/volumetric_fog_density` | 0.050 | Level `Environment.volumetric_fog_density` |

Because FSR 2.2 includes temporal antialiasing, **TAA** locks while FSR 2.2 is selected and restores its prior state
when switching back. Render scale above 100% uses Bilinear supersampling (raising scale above 100% switches FSR to
Bilinear, and selecting FSR caps scale at 100%); **FSR sharpness** unlocks only under FSR. Shadow controls lock when
sun shadows are off, SSAO quality/intensity lock when **Ambient occlusion (SSAO)** is off on **Image**, and volumetric
fog density locks when volumetric fog is off. Effects unsupported by the active renderer (Mobile or Compatibility) are
locked with an explanatory note while preserving saved values for Forward+.

**Shadow distance** also shifts cascade split boundaries; **Blend shadow cascades** softens split seams at extra GPU
cost and with slightly less shadow detail. **Shadow fade start** controls fade-out near maximum shadow distance (80%
fades over the last 20% of the range, lower values lengthen the fade, and 100% cuts off sharply). Both follow the
active level's sun across transitions, keep saved choices on travel, and reset to authored level values.

## Image

**Lighting preset** switches between **Classic (1.3.0)** and **Current** (default, using authored 2.0.0 lighting).
**Classic (1.3.0)** restores the 1.3.0 sky, ambient light, fog, and tone mapping with sun brightness 1.1. Changing
preset restores that preset's image adjustments; manual tweaks afterward persist across restarts and level changes
independently of **Graphics** settings.

Each level's `WorldLighting` root (`shared/world/lighting/world_lighting.gd`) identifies its `WorldEnvironment` and
`Sun`. `DemoImageSettings` (`gdscript/demo/image_settings_applier.gd`) clones a private copy of the environment (sky
and color correction included) before applying user settings so shared `.tres` presets stay untouched. Set
`DemoImageSettings.use_saved_settings = false` to preserve authored lighting.

| Setting | Key | Default (both demo levels) | Applied to |
|---|---|---|---|
| **Lighting preset**: Classic (1.3.0), Current | `image/lighting_preset` | Current | Lighting base (`0` = Classic, `1` = Current) |
| **Exposure** 0.05…3 | `image/exposure` | 0.95 | `Environment.tonemap_exposure` |
| **Contrast** 0.5…2 | `image/contrast` | 0.99 | `Environment.adjustment_contrast` |
| **Saturation** 0…3 | `image/saturation` | 1.35 | `Environment.adjustment_saturation` |
| **Glow** | `image/glow` | On | `Environment.glow_enabled` |
| **Glow intensity** 0…1 | `image/glow_intensity` | 0.15 | `Environment.glow_intensity` (locked while Glow is off) |
| **Ambient occlusion (SSAO)** | `image/ssao` | On | `Environment.ssao_enabled` |
| **Sun brightness** 0…5 | `image/sun_energy` | 1.50 | Level sun `DirectionalLight3D.light_energy` |
| **Light in shadows** 0…3 | `image/ambient_energy` | 0.80 | `Environment.ambient_light_energy` |
| **Enable fog** | `image/fog` | On | `Environment.fog_enabled` |
| **Fog density** 0…0.04 | `image/fog_density` | 0.0040 | `Environment.fog_density` (locked while fog is off) |

**Graphics** and **Image** hide the modal backdrop dimming so visual changes can be judged directly. The table shows
**Current**'s values. **Reset all** selects **Current** and restores authored level and project rendering values.
**Contrast** and **Saturation** also work on **Classic (1.3.0)**: non-neutral values turn on its color adjustment, and
neutral values restore its original processing. Out-of-range values edited manually in `user://settings.cfg` are
clamped to valid limits, and unknown choices fall back to defaults.

## Sound

| Setting | Key | Default | Applied to |
|---|---|---|---|
| **Volume** 0…100% ("off" at 0) | `sound/volume` | 100% | `Master` audio bus volume (`0` mutes the bus) |
| **Footsteps** | `sound/footsteps` | On | `CharacterSounds.footsteps_enabled` |
| **Jump and landing** | `sound/jump` | On | `CharacterSounds.jump_enabled` |
| **Sprint start and sprinting** | `sound/sprint` | Off | `CharacterSounds.sprint_enabled` (script default: `true`) |

## Network

Shown only when the optional network demo and `network` addon are present in the project (the tab hides itself
automatically otherwise).

| Setting | Key | Default | Applied to |
|---|---|---|---|
| **Encrypt network connections (DTLS)** | `network/dtls_enabled` | Off | `DemoNetTls` server and client `ENetTransport` encryption |

Turning **Encrypt network connections (DTLS)** on creates a local self-signed certificate (`user://net_dtls.key` and
`user://net_dtls.crt`) if none exists yet. **Set up encryption** / **Recreate certificate** creates or regenerates the
certificate on demand and reports any file or permission error directly on the tab. Changes apply to the next network
connection or server start.

A second saved flag, `network/dtls_prompted`, records whether the launcher's first-run encryption prompt has been
answered; **Reset all** preserves `network/dtls_prompted` so a declined prompt never reappears.

## Updates

| Setting | Key | Default | Applied to |
|---|---|---|---|
| **Enable automatic checking** | `updates/automatic_check` | Off | Checks for a newer stable release at startup and when toggled on |

Displays `application/config/version` and lets **Check for a new version** query GitHub Releases and the Godot Asset
Store. If a newer stable release exists, the tab displays it with its release date, a button that opens its download
page (the Store's when the Store has a newer version, otherwise GitHub's), and a tab badge. No telemetry is sent, and
automatic checks do not run inside the editor. `UiRoot/UpdateChecker` (`gdscript/updates/update_checker.gd`) persists
across window opens so in-flight checks finish in the background.

## Dependent settings

Options that have no effect while a parent option is off are dimmed and locked automatically: backward slowdown without
**Sidestep**, **Highlight nearby object for E** under **Mouse only**, jump height without **Jump**, sprint sub-options
without **Sprint**, stamina duration without **Sprint fatigue**, camera follow times and pitch/height targets without
their toggles, and footsteps audio while floating.

---

*This page matches Iso & Orbit 2.0.0.*
