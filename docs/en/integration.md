# Using it in your project

[← Documentation index](index.md)

Start with the assembled playable hero if you want the demo's movement and camera in another project. Take individual
addons if you already have a character controller or need only the camera. All packages are plain GDScript classes
(`class_name`): no editor plugin needs to be enabled and no `Settings` autoload is required.

| Goal | Start here |
|---|---|
| Complete hero with input and camera | [Transfer the demo's hero](#taking-the-demos-hero-into-your-project), then [choose a configuration](configurations.md) |
| Orbit camera for an existing character | [The camera alone](#the-camera-alone) |
| Project movement with your own character model | [Click to move with the ready-made body](#click-to-move-with-the-ready-made-body), then [use your own model](systems/characters.md#use-your-own-model-with-the-playable-hero) |
| Navigation movement for a custom controller or AI | [Your own body](#your-own-body) and [Commanding the mover](#commanding-the-mover) |

File paths below are relative to the project root (next to `project.godot`); `res://` refers to that same root inside
Godot. Keep the supplied folder paths during your first working integration.

## The addons

| Addon | Classes | Requirements |
|---|---|---|
| `orbit_camera` | `OrbitCameraRig`, `CameraArm` | **Input Map** actions `camera_rotate`, `camera_zoom_in`, `camera_zoom_out`; physics layers for `CameraArm` |
| `click_to_move` | `LocomotionSettings`, `GroundMotion`, `NavigationMover`, `MoverState`, `PointClickMoveInput`, `ClickMarker`, `NavigationPathView`, `PatrolController` | A baked `NavigationRegion3D` in the level (without one, the mover falls back to straight-line movement). For player input: any `Camera3D` and actions `move_to_cursor`, `camera_rotate`, `move_forward`, `move_back`, `move_left`, `move_right` |
| `ground_character` | `GroundCharacter`, `CharacterDrive`, `GroundSurface`, `CharacterState`, `CharacterDriveState`, `CharacterTickComponent`, `CharacterComponentState`, `FallSettings`, `LedgeGuard`, `Stamina`, `StaminaState`, `CharacterActionInput`, `CharacterSounds`, `HandSway`, `CharacterHover`, `DampedSpring`, `CharacterAppearance`, `CharacterMonitor`, `StaminaBar` | A `CharacterDrive` (`NavigationMoverDrive` from the adapter below, or a custom drive). For keys: `sprint` and `jump` actions. For audio: your own files or `shared/audio/character/`. For `HandSway` and `CharacterAppearance`: models facing −Z with a hand socket |
| `occluded_silhouette` | `OccludedSilhouette` (with shaders and materials) | None—works on any 3D model |
| `points_of_interest` | `PointOfInterest`, `DiscoveryToast` | Player body in group `player` on a physics layer seen by the areas |
| `interactables` | `Interactable`, `InteractablePointer`, `InteractableDebugView` | Dedicated physics layer (layer 5 by default) for clickable `Interactable` volumes and an active `Camera3D` |
| `cursors` | `CursorStyle`, `CursorBinding`, `CursorController` | Engine only. Bind `CursorStyle` assets to `Input.CursorShape` slots in `CursorController` |
| `ui_screens` | `UiRoot`, `UiScreen`, `FpsCounter`, `InputNames`, `ActionTexts` | Built-in `ui_cancel`; `toggle_settings` if opening a window by key. Key formatting reads **Input Map** |
| `debug_panels` | `DebugPanel`, `DebugPanelLayout` and its widgets, `DebugPanelStyle`, `DebugPanelDock` | Engine only. A source for each panel: a node, the engine or `set_data()`; the editor plugin only for previews in the editor |
| `levels` | `LevelHost`, `LevelSet`, `LevelPortal`, `SpawnPoint`, `LoadingScreen` | Engine only. Traveller body in group `player` on a physics layer seen by portals |
| `network` | `NetSession`, `PlayerSlot`, `NetSessionSettings`, `NetReturnFile`, `NetTransport`, `ENetTransport`, `LoopbackNetwork`, `NetWorld`, `NetSpace`, `NetKinds`, `NetSchemaRegistry`, `NetSchema`, `NetProperty`, `NetStateCodec`, `NetInputSource`, `NetPredictor`, `NetOperation`, `NetEvent`, `NetConnectionOverlay` | Engine only. `NetSession` must sit in the scene tree (runs in physics ticks); server and clients must share physics tick rate, kinds, schemas, and commands. Clients load and describe (`describe_space()`) levels announced by the world |
| `adapter_click_to_move_to_ground_character` | `NavigationMoverDrive`, `NavigationMoverDriveState` | `click_to_move` + `ground_character`: connects `NavigationMover` to `GroundCharacter` |
| `adapter_click_to_move_to_interactables` | `ClickToInteract` | `click_to_move` + `interactables`: walks the actor along navigation to clicked interactables and activates them on arrival |
| `adapter_ground_character_to_network` | `GroundCharacterNetCodec`, `GroundCharacterNetInput` | `ground_character` + `network`: replicates `GroundCharacter` state to network replicas and streams/predicts player input |
| `adapter_levels_to_network` | `NetLevels`, `NetLevelLoad` | `levels` + `network`: exposes server `LevelSet` levels as world spaces and syncs client `LevelHost` transitions (game travel rules stay in game code, e.g. `gdscript/network/demo_travel_policy.gd`) |

Each addon folder includes its own `README.md`, `module.json`, and `LICENSE`. Standalone addons never depend on one
another—only `adapter_<one>_to_<other>` packages depend on the two addons in their name. Copy each addon folder whole:
classes inside reference each other by type, and unused files cost nothing. Keep folders under
`res://addons/iso_orbit/<addon>/` because bundled scenes and materials reference sibling assets by path; to relocate an
addon later, move it inside the **FileSystem** dock so Godot rewrites internal paths.

HUD widgets (`StaminaBar`, `DiscoveryToast`, `FpsCounter`) look up matching `theme_type_variation` entries from
`shared/ui/ui_theme.tres` and fall back to Godot's default theme without it.

Demo-specific files live outside `addons/` because they glue the demo together: `gdscript/settings/game_settings.gd`,
`gdscript/ui/settings/` (see [Settings](#settings)), `gdscript/ui/ui_root.tscn`, `gdscript/player/playable_hero.tscn`
(see [The playable hero](#the-playable-hero)), `gdscript/ui/action_prompt.tscn`, `gdscript/main.gd`, and
`gdscript/demo/settings_applier.gd`.

Example interactive objects are the lever and brazier (scripts in `gdscript/things/`, prefabs in
`shared/world/levels/world/brazier/`), the patrolling NPCs (`gdscript/npc/`), and the boat
(`gdscript/things/boat.tscn`). Each interactive object attaches a reusable `Interactable`
(`addons/iso_orbit/interactables/`) that validates eligibility and emits `interacted(actor)` once confirmed; the shell
picks the highest-priority, closest nearby portal or `Interactable` (with hysteresis and facing tie-breaking) and
passes it to `ActionPrompt.show_for(source, text, arguments)`, which re-translates on language changes and emits
`confirmed(source)` on E or an LMB click. Copy these as references—no addon depends on them.

## The camera alone

Works with any `Node3D` target and requires only `addons/iso_orbit/orbit_camera/`.

1. Add a `Node3D` with `orbit_camera_rig.gd` as a sibling of the target (not as its child).
2. Add a child `Node3D` with `camera_arm.gd`, and add a `Camera3D` child beneath the arm.
3. In the **Inspector**, assign the rig's `target` to the moving body and `arm` to the arm node. Enable **Inspector →
   Camera3D → Current** on the camera. Optionally assign the arm's `fade_target` to the model root that should fade up
   close (or leave it empty).
4. Add the camera **Input Map** actions and physics layers from [Project setup](project-setup.md).

Keep the rig, arm, camera, and all their ancestors at **Transform → Scale** `(1, 1, 1)`, and leave `Camera3D`'s local
transform at identity (`CameraArm` drives it at runtime). Adjust framing via rig properties rather than node scale.

You can omit `CameraArm` and place `Camera3D` directly under `OrbitCameraRig` if you do not need obstacle collision.
Because the rig runs in `_process()` using `target.get_global_transform_interpolated()`, enable **Project → Project
Settings → General → Physics → Common → Physics Interpolation** (under **Advanced Settings**) whenever the target moves
in physics ticks. Details: [Camera](systems/camera.md).

## Click to move with the ready-made body

Copy `addons/iso_orbit/click_to_move/`, `addons/iso_orbit/ground_character/`, and
`addons/iso_orbit/adapter_click_to_move_to_ground_character/`.

1. Bake a `NavigationMesh` for your level: select `NavigationRegion3D` in the **Scene** dock and click **Bake
   NavigationMesh** in the **3D viewport toolbar**, matching agent radius and climb to your character (see
   [Physics layers and navigation](systems/world-and-navigation.md#physics-layers-and-navigation)).
2. Create a `CharacterBody3D` with `ground_character.gd`, a `CollisionShape3D`, a `Visual` node holding your −Z-facing
   model, and these children: `NavigationMover` (`Node` with `navigation_mover.gd`), `Drive` (`Node` with
   `navigation_mover_drive.gd`, setting its `mover` property to `NavigationMover`), and optionally `LedgeGuard` and
   `Stamina`. Assign `drive`, `visual`, `ledge_guard`, and `stamina` on `GroundCharacter` in the **Inspector**.
3. Assign a `LocomotionSettings` resource to `NavigationMover.settings`, or leave it empty for script defaults.
4. Add a `Node` with `point_click_move_input.gd` anywhere in the scene and assign its `mover` and `camera` properties.
5. Optionally add a `Node` with `character_action_input.gd` and assign its `character` property for sprint and jump.

`gdscript/player/player.tscn` provides this exact assembly plus `CharacterSounds`, `HandSway`, `CharacterHover`
(disabled by default, with `player_floating_fall.tres`), `CharacterAppearance`, and `OccludedSilhouette`. Instance it
and remove any parts you do not need. Setup mistakes log startup warnings, and a missing `drive` or `Drive.mover` shows
a live configuration warning in the **Scene** dock.

## The playable hero

`gdscript/player/playable_hero.tscn` packages the complete player-controlled hero: `Character` (`player.tscn`, in group
`player`), `PointClickMoveInput`, `CharacterActionInput`, `OrbitCameraRig` + `CameraArm` + `Camera3D`, `ClickMarker`,
and `NavigationPathView`, pre-wired with scene and script connections. Instance it once in your main scene as a sibling
of your levels (never inside a level). Its script (`playable_hero.gd`) uses only addon classes:

- `place_at(marker, turn_camera = true)` and `teleport(place, facing = Vector3.ZERO, turn_camera = true)` cancel active
  mouse input, relocate the character without a jerk (`GroundCharacter.teleport()`), optionally align camera yaw, and
  snap the camera immediately. Passing `turn_camera = false` preserves current camera yaw (as at demo startup).
- Setting `controls_enabled = false` cancels active mouse input and disables movement, sprint, and jump input while
  leaving camera orbit active and allowing any existing click-to-move path to finish (call `hero.mover.stop()` to brake
  or `hero.mover.halt()` to stop immediately). Scene tree pausing is separate.
- Typed node references: `character`, `mover`, `input`, `actions`, `camera_rig`, `camera_arm`, `camera`,
  `click_marker`, `path_view`, plus `sounds`, `appearance`, `hover`, and `silhouette`.

To use your own model, duplicate `playable_hero.tscn` and swap `Character`, or assemble the nodes manually. The one
signal connection required for camera follow is `PointClickMoveInput.run_requested` → `OrbitCameraRig.end_follow_wait`
(so post-orbit wait ends on a new movement command). The remaining connections show, slope-align, and hide
`ClickMarker` (connections originating inside the instanced `Character` scene are wired in `playable_hero.gd` so saving
the hero scene never drops them; see [Connections made in the scene](architecture.md#connections-made-in-the-scene)).
Do not connect `hold_pending_changed` to `set_follow_paused()` (as versions before 1.3.0 did). Keep
`CameraRig.sharp_turn_speed` at half of `LocomotionSettings.turn_speed` or lower (`PlayableHero` warns at startup when
it is not below `turn_speed`).

## Taking the demo's hero into your project

Use Godot 4.7.2 or 4.8 with Jolt Physics and the Forward+ renderer to match the tested demo setup. Verify the
transferred hero in a minimal test level first, then swap in your own models, levels, and settings.

1. **Copy the required folders at their original paths.** Copy these folders into the root of your project (alongside
   `project.godot`) without renaming them:
   - `addons/iso_orbit/click_to_move/`, `addons/iso_orbit/ground_character/`,
     `addons/iso_orbit/adapter_click_to_move_to_ground_character/`, `addons/iso_orbit/orbit_camera/`, and
     `addons/iso_orbit/occluded_silhouette/`;
   - `gdscript/player/`: the playable hero scene, character scene, hero script, and character settings resources;
   - `shared/characters/`: the ten hero models, their staffs and books, and all character materials (`materials/` and
     `materials/looks/`, self-contained with no external material dependencies);
   - `shared/audio/character/`: footstep, jump, landing, and sprint sounds.

   Include the sibling `.uid` and `.import` files so scenes resolve scripts, materials, and audio by both UID and path.
   Do not copy `.godot/`: your editor regenerates its cache automatically. If you want a different folder layout later,
   copy the files to their original paths first, open the project, and move them in the **FileSystem** dock so Godot
   updates internal references.

2. **Configure Project Settings.** Open **Project → Project Settings** and configure the items below (see
   [Project setup](project-setup.md) for the complete action bindings and layer reference):
   - **Input Map** tab: add `move_to_cursor`, `camera_rotate`, `camera_pan`, `camera_pan_modifier`,
     `camera_pan_drag`, `camera_zoom_in`, `camera_zoom_out`, `move_forward`,
     `move_back`, `move_left`, `move_right`, `sprint`, and `jump` (use physical key events for WASD). Any missing
     action logs one error at startup and leaves that binding inactive.
   - **General → Navigation → 3D → Default Cell Height** (`navigation/3d/default_cell_height`): set to `0.025` to match
     the navigation mesh cell height in Step 4. The navigation map and every `NavigationMesh` assigned to it must use
     the same cell size and cell height.
   - **General → Physics → Common → Physics Interpolation** (`physics/common/physics_interpolation`): turn on **Advanced
     Settings** in the top-right corner of the dialog, then enable this option so the camera tracks the character's
     interpolated position smoothly.
   - **General → Physics → 3D → Physics Engine** (`physics/3d/physics_engine`): select `Jolt Physics` (the tested
     backend; changing this option restarts the editor).
   - **Physics layers** (optionally label them in **General → Layer Names → 3D Physics**): layer numbers—not names—are
     what matters. `Character` lives on layer 2 and collides with layers 1, 2, and 4; LMB click raycasts read layer 1;
     `CameraArm` collides with layers 1 and 3. Place level floors and walls on layer 1, or adjust those masks in your
     copy of `playable_hero.tscn`.

3. **Build a test level under `NavigationRegion3D`.** Create a new 3D scene (`Node3D` root named `Game`), add a
   `NavigationRegion3D` child, and place these children under `NavigationRegion3D`:
   - `Ground`: a `StaticBody3D` with collision layer 1 (**Inspector → CollisionObject3D → Collision → Layer**), a
     `CollisionShape3D` using a 20 × 1 × 20 m `BoxShape3D`, and a `MeshInstance3D` using a matching `BoxMesh`,
     positioned at `(0, -0.5, 0)` so the walkable top sits at Y = 0.
   - `Obstacle`: a `StaticBody3D` on collision layer 1 with a matching 2 × 2 × 2 m `BoxShape3D` and `BoxMesh`,
     positioned at `(0, 1, -4)` so it blocks the straight path from `(0, 0, 4)` to `(0, 0, -8)`.
   - Optional test step: a `StaticBody3D` on layer 1 with a 3 × 0.2 × 3 m box at `(5, 0.1, 0)`.

   Add a `DirectionalLight3D` to `Game`. A `MeshInstance3D` alone has no physics collision.

4. **Create and bake the navigation mesh.** Select `NavigationRegion3D` in the **Scene** dock. In **Inspector →
   NavigationRegion3D → Navigation Mesh**, choose **New NavigationMesh**, click the new resource to expand it, and set
   these properties:

   | Inspector group → property | Test-level value | Reason |
   |---|---|---|
   | **Geometry → Parsed Geometry Type** | `Static Colliders` | Bakes the same collision geometry that blocks the body |
   | **Geometry → Collision Mask** | Layer 1 | Includes floor and obstacle, excludes the hero on layer 2 |
   | **Agents → Radius** | `0.5 m` | Clearance around the hero's 0.35 m capsule radius |
   | **Agents → Height** | `1.8 m` | At least the full capsule height; verify against your lowest ceiling |
   | **Agents → Max Climb** | `0.3 m` | Matches `GroundCharacter.max_step_height` |
   | **Agents → Max Slope** | `40°` | Stays below the body's 45° `floor_max_angle` limit |
   | **Cells → Cell Height** / **Cell Size** | `0.025 m` / `0.25 m` | Matches `default_cell_height` for fine stair resolution |
   | **Filters → Walkable Low Height Spans** | **On** (`true`) | Excludes floor areas with less clearance than **Agents → Height** |

   Verify that `Ground` and `Obstacle` are children of `NavigationRegion3D`, then click **Bake NavigationMesh** in the
   **3D viewport toolbar** (at the top of the 3D editor while `NavigationRegion3D` is selected) and save the scene. The
   demo's pre-baked levels use 1.75 m agent height with **Walkable Low Height Spans** off; for new levels with
   ceilings, use the full 1.8 m height and keep the filter on. Navigation meshes only plan paths and do not replace
   physics collisions: without a valid path, `NavigationMover` falls back to straight-line movement and cannot route
   around walls (see [Physics layers and navigation](systems/world-and-navigation.md#physics-layers-and-navigation)).

5. **Instance the hero and add a spawn marker.** In the **Scene** dock, instance `gdscript/player/playable_hero.tscn`
   as a sibling of `NavigationRegion3D` and name it `Hero`. Add a `Marker3D` named `Spawn` at `(0, 0, 4)`. Keep
   `Hero`'s **Transform → Scale** at `(1, 1, 1)` and confirm that `Hero/CameraRig/CameraArm/Camera3D` has **Inspector →
   Camera3D → Current** enabled. Your minimal scene tree should look like this:

   ```text
   Game (Node3D)
   ├── NavigationRegion3D
   │   ├── Ground (StaticBody3D with CollisionShape3D and MeshInstance3D)
   │   └── Obstacle (StaticBody3D with CollisionShape3D and MeshInstance3D)
   ├── Hero (instance of playable_hero.tscn)
   ├── Spawn (Marker3D)
   └── DirectionalLight3D
   ```

   Attach this script to `Game` and run the scene:

   ```gdscript
   extends Node3D

   @onready var hero: PlayableHero = $Hero


   func _ready() -> void:
       hero.place_at($Spawn, false)
   ```

   Passing `false` keeps the camera's initial 45° yaw; omit it (or pass `true`) to align the camera behind `Spawn`'s
   −Z direction. Always move or teleport the character through `PlayableHero.place_at()` or `PlayableHero.teleport()`.
   The `Hero` root node is a stationary container and does not follow the body; read the player's world position from
   `hero.character.global_position`.

6. **Verify every control before customizing.** LMB click the ground near `(0, 0, -8)` behind the obstacle: the hero
   should path around it and stop at the clicked point (scroll the mouse wheel down to zoom out if needed). Hold LMB:
   the hero should steer directly toward the cursor and brake on release. Test RMB orbit, mouse wheel zoom,
   RMB + WASD, Shift, and Space. With the supplied `LocomotionSettings`, base speed is 5.5 m/s, sprint speed is
   8.25 m/s, jump height is 1 m, and the optional 0.2 m step is climbed without jumping. Check the **Debugger** and
   **Output** panels for missing actions, missing resources, or setup warnings.

Without the demo's settings system, the copied hero scene uses its authored defaults: `TURN` for both RMB key modes,
camera follow and pitch/height alignment off, floating off, sprint sounds off, and look 8 (Necromancer). See
[Configurations](configurations.md) for exact node paths, default layers, and ready-made control presets.

### Troubleshooting the transfer

| Symptom | Check first |
|---|---|
| Missing global class or resource | Verify all five addon folders and asset folders were copied to their original paths, and wait for Godot to finish importing |
| Hero falls through the floor | Confirm the floor `StaticBody3D` has a `CollisionShape3D` on physics layer 1; a `MeshInstance3D` alone is visual |
| LMB clicks do nothing | Check `move_to_cursor` in **Input Map**, **Camera3D → Current**, `PlayerInput.camera`, and `PointClickMoveInput.ground_mask`; check that no visible `Control` intercepts mouse input |
| Hero walks into a wall instead of around it | Confirm colliders are children of `NavigationRegion3D`, verify navigation layers on the region and `NavigationMover`, and inspect the baked mesh in the 3D viewport |
| Path crosses a step the hero cannot climb | Match **Agents → Max Climb** to `GroundCharacter.max_step_height`, use fine **Cells → Cell Height**, rebake, and test the real collision geometry |
| Scene edits disappear at startup | A copied `SettingsApplier` may overwrite properties from `user://settings.cfg`: disable `use_saved_settings` or remove `SettingsApplier`, which the standalone hero does not need |
| Camera turns unexpectedly after editing movement | Compare `LocomotionSettings.turn_speed` with `OrbitCameraRig.sharp_turn_speed` (keep `sharp_turn_speed` at half of `turn_speed` or lower); see [Tuning without breaking the setup](configurations.md#tuning-without-breaking-the-setup) |

Notes:

- The addons and `playable_hero.gd` register global `class_name` types (`GroundCharacter`, `NavigationMover`,
  `OrbitCameraRig`, `PlayableHero`, and the classes listed in [The addons](#the-addons)). If your project already
  defines a class with the same name, rename one of the two.
- When changing `LocomotionSettings.turn_speed`, keep `CameraRig.sharp_turn_speed` at half of `turn_speed` or lower;
  otherwise a turnaround toward the camera can be misclassified as a side turn. `PlayableHero` logs a startup warning
  if `sharp_turn_speed` is not strictly lower than `turn_speed`.
- Neither the `Settings` autoload nor the settings window is required. The HUD (`StaminaBar`, `DiscoveryToast`) is not
  part of `playable_hero.tscn`: the demo adds it in `gdscript/main.tscn` (see the theme note in
  [The addons](#the-addons)).
- All character models and audio files are licensed under the project's MIT license, alongside the code.

## Levels

Copy `addons/iso_orbit/levels/`. Place a `LevelHost` in your main scene with your start level as its child (set
`initial_level` if the host has multiple 3D children), your playable hero as its sibling, and `loading_screen.tscn`.
Connect `LevelHost` signals in your main script: disable controls on `level_change_started`, place the hero at `spawn`
on `level_loaded(level, spawn)`, restore controls on `level_change_finished` and `level_change_failed` (on failure the
previous level stays and `level_change_finished` does not fire), and show/hide your action prompt on `portal_entered` /
`portal_exited` (`gdscript/main.gd` implements this pattern). Every level requires a `SpawnPoint` with
`spawn_name = &"default"`; portals are `LevelPortal` areas pointing at target level scene paths.

With your own level loader, take only `PlayableHero` and call `place_at()` once a level loads (or call
`GroundCharacter.teleport()` with a custom hero). Details: [Levels](systems/levels.md).

## Your own body

To keep your own character controller, copy only `addons/iso_orbit/click_to_move/`. The contract is minimal:

- Place `NavigationMover` as a direct child of your body (`Node3D` or `CharacterBody3D`); it reads the body's position
  and 3D world navigation map automatically.
- Call `mover.compute_velocity(delta)` once per physics tick before `move_and_slide()` and apply its X and Z
  components; `NavigationMover` never moves the body itself.
- Keep vertical velocity (gravity, jumps, knockback) in your own body script.

```gdscript
extends CharacterBody3D

@onready var mover: NavigationMover = $NavigationMover


func _physics_process(delta: float) -> void:
	var planar := mover.compute_velocity(delta)
	velocity.x = planar.x
	velocity.z = planar.z
	if not is_on_floor():
		velocity += get_gravity() * delta
	move_and_slide()
```

Add your own `CollisionShape3D`, floor, camera, and a `Visual` child oriented along −Z (point −Z along
`mover.get_facing()` in world space to face movement; `GroundCharacter` handles rotated parents and smooth visual
turning automatically if you prefer not to write it yourself).

`LedgeGuard` is optional (`addons/iso_orbit/ground_character/`): add it as a child of your body and call
`velocity = ledge_guard.constrain(velocity, delta)` before `move_and_slide()`. To sprint, set `mover.sprinting = true`
to raise the speed cap by `LocomotionSettings.sprint_speed_multiplier`. Jump, stamina, stairs, state signals, and
visual smoothing remain under your control.

## Commanding the mover

Player input, AI, cutscenes, or network layers can drive `NavigationMover` through the same methods:

| Call | Effect |
|---|---|
| `move_to(point)` | Follow a navigation path to a global point (an unreachable point can end at the closest reachable spot; an empty path falls back to straight movement). Targets within `retarget_tolerance` (0.1 m) of the current destination skip rebuilding |
| `steer(direction, facing = Vector3.ZERO)` | Move directly along a horizontal direction without pathfinding until another command arrives; passing `facing` looks that way while moving (sidestepping/backing up) |
| `stop()` | Brake smoothly to a halt |
| `halt()` | Stop horizontal velocity immediately (for example, on stun) |
| `face(direction)` | Turn a standing character's heading and facing immediately (for example, at spawn) |

To relocate the entire character without velocity spikes, call `GroundCharacter.teleport(position, facing)`: it resets
its drive at once (`CharacterDrive.reset()`, which for a `NavigationMoverDrive` is `NavigationMover.reset()`), turns the
body and model, and snaps interpolation. Every movement command emits
`NavigationMover.command_given(command, first, second)` and can be replayed via `apply_command()` (see
[Driving from outside and replays](systems/locomotion.md#driving-from-outside-and-replays)).

Signals: `destination_changed(point)`, `path_changed`, `arrived`, `destination_cancelled` (abandoned for `steer()` or
`stop()`), `command_given(command, first, second)`. Queries: `is_moving()`, `is_steering()`, `has_destination()`,
`get_destination()`, `get_distance_left()`, `get_speed()`, `get_heading()`, `get_facing()`, `get_remaining_path()`.
Details: [Locomotion](systems/locomotion.md).

## An NPC

Instance `gdscript/player/player.tscn` (or your own body scene with `NavigationMover` and `NavigationMoverDrive`),
remove the player-only `Silhouette` and `Appearance` nodes, and omit all input nodes: call `NavigationMover.move_to()`
from AI (or attach `PatrolController`) and connect to `arrived`. Place any demo character model under `Visual/Hover` as
`Model`. Rotating the NPC in the editor sets its startup facing; at runtime use `GroundCharacter.teleport()` or
`NavigationMover.face()`. Note that stationary demo landmark NPCs are `StaticBody3D` props rather than moving
characters (see [Places and NPCs](systems/world-and-navigation.md#places-and-npcs)).

## Settings

Framework components never read `Settings`—each reads its own exported properties. Expose options in your own menu by
writing properties when a setting changes (`gdscript/demo/settings_applier.gd` shows a single `match` mapping keys to
node properties). To reuse the demo's settings system too, copy `gdscript/settings/game_settings.gd`, register it as
autoload `Settings` under **Project → Project Settings → Globals → Autoload**, replace its keys and `DEFAULTS`, and
reuse the bound controls from `gdscript/ui/settings/` (see [UI: Settings](systems/ui.md#settings)).

---

*This page matches Iso & Orbit 2.0.1.*
