# Migrating from 1.3.0 to 2.0.0

[← Documentation index](index.md)

This guide covers upgrading from the released 1.3.0 code (`d6cacf6`). Two framework changes need code changes: the link
between `GroundCharacter` and `NavigationMover` (`GroundCharacter` now takes a `CharacterDrive`, and a separate adapter
connects it to `NavigationMover`), and, only in a GDScript subclass that overrides `LevelHost.change_level()`, the
method's new fourth argument (step 6). Existing movement defaults and **Input Map** actions are unchanged.

All paths below are relative to your project root (alongside `project.godot`); `res://` refers to that same root in
Godot. Preserve your own scenes and tuned `.tres` resources when updating addon folders, make scene changes in the
Godot editor, and save each scene after reassigning references.

## 1. Update the package folders

For the click-to-move character setup, update the first two addon folders and add the new adapter:

```text
addons/iso_orbit/click_to_move/
addons/iso_orbit/ground_character/
addons/iso_orbit/adapter_click_to_move_to_ground_character/
```

Copy each folder whole—including `.gd.uid` files, resources, `LICENSE`, and `module.json` (which records package ID,
kind, version, and explicit dependencies; check each package's version there). The adapter declares both packages it
joins, and `ground_character` no longer depends on `click_to_move`.

If you use only `NavigationMover` with your own body controller, update `click_to_move` alone (all existing movement
methods keep their signatures). If your character already uses custom steering code, you can implement `CharacterDrive`
directly without taking `click_to_move` or the adapter (see
[CharacterDrive](systems/locomotion.md#characterdrive-what-leads-the-character)).

## 2. Connect each existing GroundCharacter through a drive

`NavigationMover` stays a direct child of the body so it can read body position and navigation map. Add `Drive` as a
sibling child under the same body:

Before (1.3.0):

```text
Character (CharacterBody3D, ground_character.gd)
├── CollisionShape3D
├── Visual
└── NavigationMover (Node, navigation_mover.gd)

Character.mover = NavigationMover
```

After (2.0.0):

```text
Character (CharacterBody3D, ground_character.gd)
├── CollisionShape3D
├── Visual
├── NavigationMover (Node, navigation_mover.gd)
└── Drive (Node, navigation_mover_drive.gd)

Drive.mover = NavigationMover
Character.drive = Drive
```

1. Open the base scene defining the character (not an unrelated scene containing an instance of it).
2. In the **Scene** dock, add a child `Node` named `Drive` under `Character` and attach
   `addons/iso_orbit/adapter_click_to_move_to_ground_character/navigation_mover_drive.gd`.
3. Select `Drive` and assign **Inspector → Mover** to the existing `NavigationMover` child.
4. Select `Character` and assign **Inspector → Drive** to `Drive`.
5. Save the scene, then open any inherited scenes or instances and clear local overrides still assigning the old
   `mover` property (keep existing `NavigationMover.settings` resources).
6. Confirm there are no configuration warnings in the **Scene** dock on `Character` or `Drive`, then run the scene and
   confirm there is no legacy-mover error in **Debugger** / **Output**.

The supplied `gdscript/player/player.tscn` and `gdscript/npc/patrol_actor.tscn` already include this wiring; updating
them is enough if you have no independent copies or overrides of them. Apply the same change to your own character
scenes, NPCs, and code-instantiated characters.

The old `GroundCharacter.mover` property remains only to detect unmigrated scenes: it emits one runtime migration error
and shows an editor configuration warning without wiring the mover. Complete the drive setup above instead.

## 3. Update code that reaches through character.mover

Hold a direct reference to `NavigationMover` whenever code invokes navigation methods or edits `LocomotionSettings`.

Before:

```gdscript
character.mover.move_to(destination)
character.mover.settings.max_speed = 6.0
var run_speed := character.mover.settings.max_speed
```

After (with `NavigationMoverDrive`):

```gdscript
var mover := (character.drive as NavigationMoverDrive).mover
mover.move_to(destination)
mover.settings.max_speed = 6.0
var run_speed := character.get_run_speed()
```

`get_run_speed()` returns the drive's base running speed (excluding sprint multiplier); read
`character.get_move_speed()` for actual horizontal speed. Generic stop/reset code can call `CharacterDrive` directly;
paths and `LocomotionSettings` belong to `NavigationMover`.

On `PlayableHero`, use its exported `mover` property:

```gdscript
hero.mover.move_to(destination)
hero.mover.stop()
```

`gdscript/player/playable_hero.tscn` assigns `mover` to `Character/NavigationMover`; set this reference in any custom
copies of the hero scene. `PointClickMoveInput`, `PatrolController`, `NavigationPathView`, and `ClickMarker` continue
working with `NavigationMover` directly, and `CharacterActionInput` continues targeting `GroundCharacter`.

`GroundCharacter` still owns sprint decisions: read `character.is_sprinting()` instead of querying `mover` through the
removed property. Custom drives receive sprint updates via `set_sprinting()` and report base speed via
`get_run_speed()`.

## 4. Check scene connections and copied demo files

In `gdscript/player/playable_hero.tscn`, `PlayableHero._ready()` now wires three marker signals in code:
`PlayerInput.destination_picked` (querying `character.get_ground_surface()` so `ClickMarker.show_at(point, normal)`
aligns with slopes), `NavigationMover.arrived`, and `NavigationMover.destination_cancelled` (keeping mover connections
safe across scene saves). If your custom hero script already wires those handlers, keep only one connection per signal.
`PlayerInput.hold_started → ClickMarker.fade_out` and `PlayerInput.run_requested → CameraRig.end_follow_wait` remain in
the scene.

`NavigationPathView` now extends `Node3D` instead of `MeshInstance3D` and draws its line with an internal child, so the
**Inspector** shows only its own settings, **Mover** and **Color**. A path view saved with 1.3.0 is still a
`MeshInstance3D` node and shows two warnings: a missing mesh and a request for the `Node3D` type. Right-click the node
in the **Scene** dock, choose **Change Type...**, and pick `Node3D`; the script, **Mover**, **Color**, and references
to the node are kept. The demo's `playable_hero.tscn` is already converted.

The demo's travel prompt was generalized into `ActionPrompt`:

| 1.3.0 demo | 2.0.0 demo |
|---|---|
| `gdscript/ui/travel_prompt.gd`, `.tscn` | `gdscript/ui/action_prompt.gd`, `.tscn` |
| `TravelPrompt` | `ActionPrompt` |
| `Main.travel_prompt`, `Hud/TravelPrompt` | `Main.action_prompt`, `Hud/ActionPrompt` |
| `show_for(portal)` | `show_for(source, text, arguments)`; for a portal: `show_for(portal, "Teleport to %s", [portal.title])` |
| `text_format` exported on the prompt | Passed as `text` to `show_for()`, with format placeholders in `arguments` |
| `get_portal() -> LevelPortal` | `get_offer() -> Node` (portal-only callers can cast `get_offer() as LevelPortal`) |
| `confirmed(portal)` | `confirmed(source)`; the game shell dispatches portal travel or `Interactable` interaction |

The script UID was preserved across the rename. Update copied scene paths, class names, exported references, and call
sites together (games using their own prompt need no change). The demo keeps the scripts of its lever, brazier,
and sailboat in `gdscript/things/`; the lever and brazier prefabs are in `shared/world/levels/world/brazier/`.

`application/run/main_scene` is now `gdscript/boot.tscn`, which launches single-player over a local session when the
network addon is present and falls back to `gdscript/main.tscn` otherwise. Projects built on `main.tscn` keep their own
main scene.

`PlayableHero.teleport()` keeps identical parameter order and defaults (first parameter renamed to `place`), so
positional calls `teleport(point, facing, turn_camera)` and `place_at(marker, turn_camera)` work as before.

The 1.3.0 `shared/world/world_environment.tres` preset was replaced by
`shared/world/lighting/world_environment_vibrant.tres`. If a copied level still references the old path, keep your own
environment resource or assign the updated preset in the **Inspector**; the reusable camera and movement packages are
not affected. Copying the updated demo levels also brings their new authored lighting, so keep your own environment
resource if you want your game's previous look. The demo's **Settings (F10) → Image** tab uses each level's
`WorldLighting` root (see [Settings: Image](settings.md#image)).

If you copied demo levels or props, note that `shared/` was reorganized (rules in
[shared/README.md](../../shared/README.md)): `shared/world/world.tscn` is now `shared/world/levels/world/world.tscn`,
the island moved from `shared/world/island/` to `shared/world/levels/island/`, the mountain into
`shared/world/levels/world/mountain/`, all world shaders and includes into `shared/world/shaders/`, and environment
presets into `shared/world/lighting/`. Materials used by one level or prop moved next to it, while those shared by
several stay in `shared/world/materials/`; props moved into subfolders of `shared/world/props/` (for example
`house/house.tscn`, `trees/`, `stones/`). Re-copy the folders whole, or move your own files in the **FileSystem** dock
so Godot rewrites their references. A game that loads these levels in the background also needs the `ShaderIncludes`
autoload (`res://shared/world/shaders/shader_includes.gd`), which keeps the world's shader includes loaded; without it
Godot 4.7 reports leaks at exit (see [Known issues](known-issues.md#project-files)). The network demo adds the
**Input Map** action `watch_player` (Tab): `DemoNetClient` hands the camera to the next player on the level and back.
It also adds `toggle_net_debug` (F3), which shows and hides its debug panel (`DemoNetDebugPanel`). Add them only if you
copy the network demo (see [Project setup](project-setup.md#input-actions)).

The demo settings window now preserves active tab and scroll positions via `get_view_state()` /
`restore_view_state(state)` and binds updates via `setup_updates(checker)`. Copy its scene and script together if you
use the demo settings UI. `GameSettings` adds image, graphics, and opt-in update preferences plus
`supports_render_setting(key)`; existing keys retain their meaning, and addons remain independent of `Settings`.

## 5. Account for the two timing changes

- **Deferred initial window focus:** `UiRoot.open()` emits `screen_opened` immediately after adding the screen, then
  assigns `initial_focus` on the next frame once layout completes (honoring any focus set inside a `screen_opened`
  handler). Code asserting automatic focus right after `open()` should wait one frame or focus explicitly in the
  handler.
- **Tick-coupled `CharacterHover` rise:** `CharacterHover` now advances its rise/settle progress inside
  `GroundCharacter`'s simulation tick while visual springs continue running after the body. `snap()` and
  `GroundCharacter.teleport()` still finish a rise immediately; `reset_physics_interpolation()` or direct > 1 m moves
  now reset only visual glide and springs while preserving an active rise. Use the character's teleport for an actual
  teleport, and `hover.snap()` to skip the rise without moving the character.

`OrbitCameraRig`'s editor preview preserves authored scale without rounding drift, and `CameraArm.occlusion_points`
uses a shared default constant—neither requires retuning.

## 6. Update overrides of `LevelHost.change_level()`

Calls with three arguments keep working. If a GDScript subclass overrides the method, add the optional fourth argument
`held` to the override and forward it to the base method, so `adapter_levels_to_network` can finish loading a network
level before the host shows it:

```gdscript
func change_level(path: String, spawn_name := &"default", title := "", held := false) -> Error:
	return super(path, spawn_name, title, held)
```

## New APIs, with no 1.3.0 equivalent to migrate

All APIs below are additions; existing single-player games do not need to adopt replays or networking.

| Area | Additions in 2.0.0 |
|---|---|
| Character drive | `CharacterDrive`, `CharacterDriveState`, `NavigationMoverDrive`, `NavigationMoverDriveState`, `GroundCharacter.get_run_speed()` |
| Character simulation | `simulation_mode` (`AUTOMATIC` default, `MANUAL`, `REPLICA`), `simulate()`, `show_state()`, `is_on_ground()` |
| Ground surface queries | `GroundSurface`, `GroundCharacter.get_ground_surface()`, `get_ground_normal()`, `get_ground_angle()` (replica-safe) |
| Ledge guard observability | `LedgeGuard.constraining_changed`, `is_constraining()`, `reset()`; for replays `notify_restored()`, `set_replaying()`, `notify_replayed()` (called by `GroundCharacter`) |
| Character commands & snapshots | `command_given`, `apply_command()`, `get_commands()`, `CharacterState`, `create_state()`, `capture_state()`, `restore_state()`, `notify_replayed()`, `set_replaying()`, `is_replaying()` |
| Tick components | `CharacterTickComponent`, `CharacterComponentState`, `add_tick_component()`, `remove_tick_component()` (used by `CharacterHover`) |
| Mover & patrol observability | `NavigationMover.get_distance_left()`, `command_given`, `COMMANDS`, `reset()`, `apply_command()`, `MoverState`, `capture_state()`, `restore_state()`, `notify_replayed()`; `PatrolController.state_changed`, `get_blocker()` |
| Input & click marker | `PointClickMoveInput.hold_ended`, `is_holding()`, `HoldSteer`, `get_hold_steer()`, `hold_steer_changed`; `ClickMarker.show_at(point, normal = Vector3.UP)` |
| Camera panning | Existing rigs keep panning off. Enable `pan_enabled` to use it. Set `pan_require_button` to require a mouse button with the modifier. The direct binding still works. Call `recenter()` to return to the target. |
| Camera observability | `OrbitCameraRig.rotating_changed`, `end_rotation()` (releases an orbit when a window opens over a game that keeps running, as in network play); `CameraArm.get_fade()` (and automatic fade cleanup on `fade_target` change) |
| Stamina & monitor | `StaminaState`, `recovers_by_itself`, `advance()`, `capture_state()`, `restore_state()`, `notify_replayed()`; `CharacterMonitor` runtime `character` switching and replica slope readout |
| Appearance | `CharacterAppearance.look` property (`get_look()`/`set_look()`); `get_model()` returns `null` when `slot` is unset |
| Levels & spawn points | `LevelSet`; `LevelHost.pause_game`, `portals_change_level`, `portal_travel_requested`; `LevelPortal.has_body()`, `is_traveller()`; `SpawnPoint.spacing`, `keep_out_of_areas`, `find(level, point_name)`, `find_free_place(body, ignored)`, `find_free_place_with_basis()`, `find_free_place_around()` |
| Points of interest | `DiscoveryToast.own_world_only` |

`GroundCharacter` keeps the ledge guard's report consistent across restored states and replays: a restored state
brings no `constraining_changed` signal, `is_constraining()` returns `false` until the guard runs again, and listeners
hear only a change against what they heard last.

`DiscoveryToast.own_world_only` defaults to `true` so co-hosted server worlds do not trigger client banners; disable it
if your HUD viewport lives in a different `World3D` than your `PointOfInterest` nodes.

Assigning `GroundCharacter.stamina` configures `Stamina.recovers_by_itself` automatically (`true` in `AUTOMATIC` mode,
`false` in `MANUAL` mode where `simulate()` calls `Stamina.advance()`). Do not call both recovery paths in one tick.

For animations, VFX, audio, or UI that must also support network replicas (`REPLICA`), query
`GroundCharacter.is_on_ground()`, `get_ground_normal()`, and `get_ground_angle()` instead of `CharacterBody3D`'s local
`is_on_floor()`/`get_floor_normal()`/`get_floor_angle()`.

Snapshots use typed objects and `StreamPeerBuffer` (new in 2.0.0); review
[Driving from outside and replays](systems/locomotion.md#driving-from-outside-and-replays) before authoring custom
drives or tick components.

## Verify the migrated game

1. Re-import updated addon folders and verify all classes and resources load without errors.
2. Run your character scene with zero legacy-mover errors or configuration warnings in **Scene** / **Debugger**; test
   LMB click pathing, LMB hold steering, stopping, sprint, jump, stairs, and teleport.
3. Verify every NPC and independently copied character scene, not only the main hero.
4. Check `ClickMarker` alignment, arrival fade, and cancellation, plus keyboard focus when opening/closing windows.
5. If you use copied demo UI or levels, verify `ActionPrompt` paths, environment resources, and `WorldLighting`.
6. If a subclass of `LevelHost` overrides `change_level()`, check that it forwards `held` to the base method (step 6).
7. See [Tests](testing.md) for running the demo's headless regression suites.

---

*This page matches Iso & Orbit 2.0.0.*
