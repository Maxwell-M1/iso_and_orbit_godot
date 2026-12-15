# Project setup

[← Documentation index](index.md)

Everything the framework components expect from `project.godot` and your scene. When moving standalone addons into
another project, copy only the setup items used by the addons you take.

If you are transferring the assembled hero, follow
[Transfer the demo's hero](integration.md#taking-the-demos-hero-into-your-project) first. It requires the movement,
camera, sprint, and jump **Input Map** actions, matching navigation settings, and aligned physics layers. The demo's
autoloads, UI theme, translations, display settings, and level system are all optional.

## Physics layers

Optional layer names can be configured under **Project → Project Settings → General → Layer Names → 3D Physics** (only
layer numbers affect runtime collisions):

| Layer | Name | What is on it | Who reads it |
|---|---|---|---|
| 1 | `world` | Ground, walls, props, the mountain, and stationary level NPCs | LMB click raycast (`PointClickMoveInput.ground_mask`), player and patrol bodies, `LedgeGuard` (whose `floor_mask = 0` inherits the body's mask), `CameraArm.collision_mask`, and navigation mesh baking |
| 2 | `characters` | Player body and patrolling characters (`collision_layer = 2`) | `PointOfInterest` and `LevelPortal` areas (`collision_mask = 2`); player and patrol bodies (so they block one another, and indirectly `LedgeGuard` via the body's mask); ignored by `CameraArm` |
| 3 | `camera` | Camera-only blockers such as `RoofCameraBlocker` in `shared/world/props/house/house.tscn` | `CameraArm.collision_mask` only |
| 4 | `bounds` | Invisible level boundary walls such as Lonely Isle's `Edge` | Player and patrol bodies (`collision_mask` = layers 1, 2, and 4), `LedgeGuard`, and navigation mesh baking where explicitly enabled (Lonely Isle) |
| 5 | `interactables` | Clickable `Interactable` `Area3D` volumes (`collision_layer = 16`, `collision_mask = 0`) | `InteractablePointer.interactable_mask` only |

`CameraArm.collision_mask` defaults to layers 1 and 3 (`0b101`), so characters on layer 2 never push the camera. A
body on layer 3 stops the camera while remaining invisible to LMB clicks, navigation baking, and characters (useful for
keeping the camera out of roofs without making roofs walkable). Layer 4 works in reverse: it blocks characters while
LMB clicks and `CameraArm` pass through it, so clicking ground or water behind an invisible boundary never hits the
boundary wall.

Navigation layer 1 is named `ground` (**General → Layer Names → 3D Navigation**), and
`NavigationMover.navigation_layers` defaults to it. Physics layers and navigation layers are independent: a collider's
physics layer governs raycasts and body collisions, whereas a `NavigationRegion3D`'s navigation layers govern which
regions `NavigationMover` can path through. In code, masks are bit fields: layers 1, 2, and 4 equal
`1 | 2 | 8 = 11`, and layers 1 and 3 equal `1 | 4 = 5`. In the **Inspector**, toggle the numbered checkboxes directly.

## Input actions

Add these actions under **Project → Project Settings → Input Map**, using physical key events for the letter keys:

| Action | Default | Used by |
|---|---|---|
| `move_to_cursor` | LMB | `PointClickMoveInput.move_action` |
| `camera_rotate` | RMB | `OrbitCameraRig.rotate_action`, `PointClickMoveInput.camera_steer_action` |
| `camera_zoom_in` | Mouse wheel up | `OrbitCameraRig.zoom_in_action` |
| `camera_zoom_out` | Mouse wheel down | `OrbitCameraRig.zoom_out_action` |
| `move_forward`, `move_back`, `move_left`, `move_right` | W, S, A, D | `PointClickMoveInput` (active while RMB is held) |
| `sprint` | Shift | `CharacterActionInput.sprint_action` |
| `jump` | Space | `CharacterActionInput.jump_action` |
| `toggle_settings` | F10 | `UiRoot.settings_action` |
| `interact` | E | `ActionPrompt.action`: confirms the active action prompt (teleport pad or usable object in the demo) |
| `ui_cancel` | Esc (built-in) | `UiRoot`: closes the top window |
| `watch_player` | Tab | Network demo `DemoNetClient`: cycles the camera across other players on the level and back |
| `toggle_net_debug` | F3 | Network demo `DemoNetDebugPanel`: shows and hides the network debug panel |
| `camera_pan` | MMB | `OrbitCameraRig.pan_action` |
| `camera_pan_modifier` | C (physical key) | `OrbitCameraRig.pan_modifier_action` |
| `camera_pan_drag` | LMB | `OrbitCameraRig.pan_drag_action` |

The demo binds all three pan actions so players can switch controls. With `pan_enabled` on, the modifier needs
`camera_pan_drag` only when `pan_require_button` is on.

The standalone playable hero requires the first seven rows (ten actions). `toggle_settings`, `interact`, and
`ui_cancel` belong to the optional demo UI and interaction shell, and `watch_player` and `toggle_net_debug` belong to
the network demo. You
can also copy the required entries from this repository's `[input]` section into your own `project.godot`—never
overwrite your entire project file.

Letter keys are bound by physical key position so WASD stay in the same physical cluster across keyboard layouts.
Every component exposes its action names as exported properties, so you can bind your own action names instead. If a
configured action is missing from **Input Map**, the component (as well as `UiRoot` and `ActionPrompt`) logs one error
at startup and skips reading that action afterward: its binding does nothing without spamming errors, and any other
existing movement keys keep working.

The HUD, settings window, and loading tips derive key labels dynamically from these actions. If you modify `InputMap`
at runtime, call `get_tree().call_group(ActionTexts.GROUP, &"refresh")` to update those labels. The demo does not
include an in-game key-rebinding menu (see [Key names in texts](systems/ui.md#key-names-in-texts)).

## Groups

| Group | Meaning |
|---|---|
| `player` | Player character body. `PointOfInterest` (`player_group`), `LevelPortal` (`traveller_group`), and `Interactable` (`user_group`) filter on it. Assigned to `Character` in `gdscript/player/playable_hero.tscn` |
| `camera_ignore` | Bodies ignored by `CameraArm` (`CameraArm.ignored_groups`). Applies recursively to all descendants, so set it once on a prop root or level folder node (unused by the demo) |
| `points_of_interest` | Added automatically by each `PointOfInterest`; `DiscoveryToast` and the demo shell discover places through it |
| `level_portals`, `spawn_points` | Added automatically by each `LevelPortal` and `SpawnPoint`; `LevelHost` discovers level portals and spawns through them |
| `interactables` | Added automatically by each `Interactable`; `InteractablePointer`, `InteractableDebugView`, and the demo shell discover live interactables on the active level through it |

## Autoloads

Configured under **Project → Project Settings → Globals → Autoload**:

- `Settings` → `res://gdscript/settings/game_settings.gd`: used by the demo settings window and its controls
  (`gdscript/ui/settings/`), `DemoUiRoot` (`gdscript/ui/demo_ui_root.gd`, for the opt-in update check), and the
  settings and image appliers (`gdscript/demo/settings_applier.gd`, `image_settings_applier.gd`). The addon's `UiRoot`,
  the update checker, the other reusable addons, and the standalone playable hero work without it (see
  [Settings](settings.md)).
- `ShaderIncludes` → `res://shared/world/shaders/shader_includes.gd` (no global `class_name`): keeps world shader
  include files loaded at startup so background level loading never triggers Godot 4.7's threaded include loader leak
  (see [Known issues](known-issues.md#project-files)). Nothing references it in code; custom projects with background
  levels can preload their own `.gdshaderinc` files the same way.

## Other project settings

Configured under **Project → Project Settings → General** (enable **Advanced Settings** in the top-right corner of the
dialog to view `physics/common/physics_interpolation`):

| Setting | Value | Notes |
|---|---|---|
| `application/run/main_scene` | `res://gdscript/boot.tscn` | Demo launcher: runs single-player over a local session, falling back to `res://gdscript/main.tscn` if networking is absent |
| `physics/3d/physics_engine` | `Jolt Physics` | Built into Godot. The full test suite, including the `CameraArm` tests, passed with Jolt on Godot 4.7.2 and 4.8. |
| `physics/common/physics_interpolation` | `true` (**Advanced Settings**) | Smooths physics bodies between ticks at display FPS; toggled at runtime via **Settings (F10) → Display** |
| `navigation/3d/default_cell_height` | `0.025` | Must match each `NavigationMesh`'s **Cells → Cell Height** for stairs; see [World and navigation](systems/world-and-navigation.md) |
| `display/window/stretch/mode` | `canvas_items` | Interface scale adjusts 2D via `content_scale_factor` without scaling the 3D viewport |
| `display/window/stretch/aspect` | `expand` | Supports any window aspect ratio |
| `gui/theme/custom` | `res://shared/ui/ui_theme.tres` | Theme for demo windows and HUD widgets |
| `internationalization/locale/translations` | `res://l10n/ui/*.po` | Interface translations; see [UI](systems/ui.md) |
| `rendering/rendering_device/driver.windows` | `d3d12` | Direct3D 12 backend on Windows |
| `rendering/lights_and_shadows/directional_shadow/soft_shadow_filter_quality` | `5` (`Ultra`) | Soft shadows; the sun in `shared/world/levels/world/world.tscn` also uses `shadow_blur = 1.25` and a 70 m distance |
| `rendering/anti_aliasing/quality/msaa_3d` | `2` (`4×`) | Multisample anti-aliasing |

Physics runs at the default 60 ticks per second (`physics/common/physics_ticks_per_second`).

## Saved data

Demo settings are saved to `user://settings.cfg` inside the project's user data folder (open it from the editor via
**Project → Open User Data Folder**). Delete the file to reset to defaults, or click **Reset all** in **Settings
(F10)**.

---

*This page matches Iso & Orbit 2.0.0.*
