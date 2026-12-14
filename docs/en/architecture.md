# Architecture

[← Documentation index](index.md)

The demo's persistent scene is `gdscript/main.tscn`, holding the active level, playable hero, and UI. The project's
main scene (`gdscript/boot.tscn`) runs that game over a local single-player session when `gdscript/network/` and the
`network` addon are present, and falls back directly to `gdscript/main.tscn` otherwise. Every responsibility lives in
its own node reading exported properties, exposing typed methods and signals, and wiring to neighbors via **Inspector**
references and signal connections. Only a few configurable lookups use groups or names: `DiscoveryToast` and `main.gd`
discover `PointOfInterest` nodes by group, `LevelHost` discovers `LevelPortal` and `SpawnPoint` nodes by group,
`PointOfInterest` and `LevelPortal` filter on group `player` (`player_group`, `traveller_group`), `CharacterAppearance`
locates models/hands by exported names, and `CharacterSounds` falls back to its parent when `character` is empty.

## The main scene

```
Main (Node3D, main.gd)          game shell connecting levels, hero, and UI
├── Levels                      LevelHost: active level swapped behind LoadingScreen (initial_level = World)
│   └── World                   shared/world/levels/world/world.tscn: WorldLighting, navigation mesh, places, NPCs, pad
├── Hero                        gdscript/player/playable_hero.tscn: PlayableHero
│   ├── Character               gdscript/player/player.tscn: GroundCharacter (group "player")
│   │   ├── CollisionShape3D    capsule (radius 0.35 m, height 1.8 m)
│   │   ├── Visual              rotated toward movement facing
│   │   │   └── Hover           CharacterHover: visual floating mode (off by default)
│   │   │       └── Model       active hero look; RightHand holds the staff
│   │   ├── Silhouette          OccludedSilhouette: silhouette behind obstacles
│   │   ├── Appearance          CharacterAppearance: runtime Visual/Hover/Model swapper
│   │   ├── RightHandSway       HandSway: stride swing and inertia on RightHand
│   │   ├── NavigationMover     paths and horizontal velocity math
│   │   ├── Drive               NavigationMoverDrive: CharacterDrive adapter over NavigationMover
│   │   ├── LedgeGuard          drop protection and edge sliding
│   │   ├── Stamina             sprint resource pool
│   │   └── Sounds              CharacterSounds + five AudioStreamPlayer3D nodes
│   ├── PlayerInput             PointClickMoveInput: LMB, RMB, and RMB + WASD → Character/NavigationMover
│   ├── PlayerActionInput       CharacterActionInput: Shift and Space → Character
│   ├── CameraRig               OrbitCameraRig: follows Character, RMB orbit, mouse wheel zoom, pan
│   │   └── CameraArm           CameraArm: obstacle collision, optional pull-in, close-range fade
│   │       └── Camera3D
│   ├── ClickMarker             slope-aligned ground ring at clicked destination
│   └── PathView                NavigationPathView: optional debug path line (hidden by default)
├── Hud                         DiscoveryToast, StaminaBar, ActionPrompt, Subtitles
├── DebugPanels                 DebugPanelDock: Controls (the controls hint and speed), FpsCounter, CharacterState,
│                               InteractablesState, a network game's panels; stays on screen while the level
│                               changes
├── ControlsHint                DemoControlsHint: the lines of the controls hint and the speed line
├── SettingsApplier             Settings autoload → hero/camera/HUD properties (demo only)
├── UiRoot                      DemoUiRoot (a UiRoot): window stack with pause; Settings window on F10
│   └── UpdateChecker           opt-in release checker (demo only)
├── LoadingScreen               LoadingScreen: full-screen transition overlay
└── ImageSettings               DemoImageSettings: image settings → active level lighting (demo only)
```

`player.tscn` contains only the character body and presentation components; player input nodes live in
`playable_hero.tscn` so AI, cutscenes, or network layers can drive the same character scene. `Hero` sits beside
`Levels` rather than inside any level, so a level change leaves it in place (see [Levels](systems/levels.md)).

## Data flow

```
LMB, RMB, WASD ──► PointClickMoveInput ──move_to(point)────► NavigationMover ──► GroundMotion
                                       ──steer(direction)──► (path or            (acceleration, braking,
                                       ──stop()────────────►  direction)          turning: pure math)
                                                                   ▲
                                                                   │ compute_velocity(delta) via NavigationMoverDrive
Shift, Space ───► CharacterActionInput ──sprint_requested──► GroundCharacter ──► LedgeGuard.constrain()
                                       ──jump()────────────►  (CharacterBody3D)  ──► move_and_slide()
                                                                       │
        signals: state_changed, stepped, jumped, left_floor, touched_floor, landed, sprint_changed, stair_taken,
                 teleported (plus LedgeGuard.constraining_changed)
                                                                       ▼
                       CharacterSounds, HandSway, CharacterHover, CharacterMonitor, HUD, animations

MMB or C + LMB, RMB, mouse wheel ────► OrbitCameraRig ──► CameraArm ──► Camera3D
                     (tracks target interpolated transform, orbit, zoom, optional follow)

LevelPortal ──traveller_entered──► LevelHost ──portal_entered──► main.gd ──► ActionPrompt
     ▲                                  │                                       │ E or LMB click
     └───────────── travel() ───────────┼─────────── main.gd ◄── confirmed ─────┘
                                        ▼
    change_level(): pause, LoadingScreen, threaded load, swap ──level_loaded──► main.gd ──► PlayableHero.place_at()
```

Input never touches the body directly—it sends commands to `NavigationMover`. The mover never moves the body—it returns
horizontal velocity through `CharacterDrive`. `GroundCharacter` knows only its `CharacterDrive` (not `NavigationMover`),
and `OrbitCameraRig` and `PointClickMoveInput` have no direct dependency on each other.

`OrbitCameraRig` owns mouse capture and the pan offset. On `pan_gesture_changed`, `PlayableHero` cancels pending
clicks as the drag starts, clears hover and asks `CursorController` to display the pointer at the press position.
The game shell sets `cursor_controller_path` and handles `pan_changed` for the recenter button. Both addons work
independently.

## One physics tick

1. `PatrolController` runs first (`process_physics_priority = -2`) so NPC patrol commands apply in the same tick.
2. `CharacterActionInput` runs next (`process_physics_priority = -1`), forwarding `sprint_requested` and `jump()` to
   `GroundCharacter` without an extra tick of delay.
3. `GroundCharacter.simulate(delta)` (called from `_physics_process()` in `AUTOMATIC` mode):
   1. Evaluates sprint eligibility (requested, allowed, moving, not exhausted) and drains `Stamina`.
   2. Calls `drive.compute_velocity(delta)` (`NavigationMoverDrive` → `NavigationMover`) for horizontal X/Z velocity.
   3. Executes any buffered jump if grounded or within coyote time.
   4. Applies gravity while airborne (`gravity_scale` ascending; active `get_fall_settings()` descending).
   5. Runs `LedgeGuard.constrain()` unless jumping and computes `get_local_acceleration()` from driven velocity.
   6. Executes `move_and_slide()` with stair step-up before and step-down after (`max_step_height`).
   7. Emits `left_floor`, `touched_floor`, `landed`, `stair_taken`, and `stepped`, rotates `Visual` toward
      `drive.get_facing()`, and emits `state_changed` if state changed.
   8. Advances registered `CharacterTickComponent` entries (including `CharacterHover` rise/settle) so rollback replays
      stay deterministic.
4. `HandSway` and `CharacterHover` run after the body (`process_physics_priority = 1`), updating visual offsets and
   springs from the body's new state.

In `SimulationMode.MANUAL`, an external replay or network predictor calls `simulate(delta)` directly (once per tick, or
multiple times in one tick during rollback). In `SimulationMode.REPLICA`, external code feeds snapshots via
`show_state()`.

`PointClickMoveInput._physics_process()` resolves command priority in one place (active LMB hold first, else
RMB + WASD) and issues `move_to()`, `steer()`, or `stop()` to `NavigationMover`.

Every rendered frame (`_process()`), `OrbitCameraRig` (`process_priority = 0`) places itself at the target's
interpolated transform and updates `CameraArm`, followed by `PointClickMoveInput` (`process_priority = 1`) adjusting
the hidden cursor aim point after the camera settles.

## Components

Reusable packages live in `addons/iso_orbit/`, one standalone folder per addon; each script uses the snake_case form of
its `class_name` (for example, `OrbitCameraRig` → `addons/iso_orbit/orbit_camera/orbit_camera_rig.gd`).

| Addon | Class | Responsibility |
|---|---|---|
| `orbit_camera` | `OrbitCameraRig` (`Node3D`) | Tracks any `Node3D` target, RMB orbit (`rotating_changed`), mouse wheel zoom, optional smooth follow, pan (`pan_gesture_changed`) |
| | `CameraArm` (`Node3D`) | Places `Camera3D`, prevents geometry penetration, optional occlusion pull-in, close-range fade (`get_fade()`) |
| `click_to_move` | `LocomotionSettings` (`Resource`) | Speed, acceleration, braking, turn rate, sprint/backward multipliers (shareable across characters) |
| | `GroundMotion` (`RefCounted`) | Node-free kinematics: direction and remaining distance → horizontal velocity |
| | `NavigationMover` (`Node`) | Pathfinding (`move_to()`, `get_distance_left()`), direct steering (`steer()`), braking (`stop()`/`halt()`); never moves the body |
| | `MoverState` (`RefCounted`) | Tick-mutable mover snapshot including path for replays and networking |
| | `PointClickMoveInput` (`Node`) | LMB, RMB, and RMB + WASD → mover commands; cursor hiding, aim tracking, `hold_started`/`hold_ended`/`is_holding()`, `get_hold_steer()`/`hold_steer_changed` |
| | `ClickMarker` (`Node3D`) | Ground ring (`click_marker.tscn`) supporting slope alignment (`show_at(point, normal)`) |
| | `NavigationPathView` (`Node3D`) | Renders the mover's remaining navigation path |
| | `PatrolController` (`Node`) | Drives a character along a level `Path3D`, reporting `state_changed`, `get_blocker()`, `cycle_completed`, and `blocked_long_enough` |
| `ground_character` | `GroundCharacter` (`CharacterBody3D`) | Gravity, jump, sprint, stairs, `move_and_slide()`, visual turning, state signals/queries, ground surface/normal/angle queries |
| | `GroundSurface` (`RefCounted`) | Standable ground ray hit (`position`, `height`, `normal`, `collider`, `get_slope_angle()`) |
| | `CharacterDrive` (`Node`, abstract) | Contract supplying horizontal velocity, facing, and commands to `GroundCharacter` |
| | `CharacterState`, `CharacterDriveState`, `StaminaState` (`RefCounted`) | Serializable snapshots for rollback replay and network replication |
| | `CharacterTickComponent`, `CharacterComponentState` | Auxiliary tick-synchronized state (used by `CharacterHover`) |
| | `FallSettings` (`Resource`) | Downward gravity scale, terminal speed, and braking time (shareable across characters) |
| | `LedgeGuard` (`Node`) | Drop prevention and edge sliding with `constraining_changed`, `is_constraining()`, and `reset()` |
| | `Stamina` (`Node`) | Decoupled stamina pool with recovery delay and exhaustion threshold |
| | `CharacterActionInput` (`Node`) | Shift and Space → `GroundCharacter.sprint_requested` and `jump()` |
| | `CharacterSounds` (`Node3D`) | Spatial 3D audio driven by `GroundCharacter` signals |
| | `HandSway` (`Node`) | Stride swing and spring inertia for held items |
| | `CharacterHover` (`Node3D`) | Visual floating above ground, smooth stair glide, bob, lean, step suppression, and optional fall override |
| | `DampedSpring` (`RefCounted`) | Sub-stepped damped spring shared by `HandSway` and `CharacterHover` |
| | `CharacterMonitor` (`Label`) | Live text overlay of character queries and event history (supports runtime `character` switching and network replicas) |
| | `CharacterAppearance` (`Node`) | Swaps character model scenes at runtime |
| | `StaminaBar` (`ProgressBar`) | HUD stamina bar (`stamina_bar.tscn`) |
| `occluded_silhouette` | `OccludedSilhouette` (`Node`) | Stencil-based flat silhouette, equipment outline, and rim overlay behind obstacles |
| `points_of_interest` | `PointOfInterest` (`Area3D`) | Discovery zone emitting `discovered(title)` on first player entry |
| | `DiscoveryToast` (`Label`) | Timed "Discovered: …" banner (`discovery_toast.tscn`) |
| `interactables` | `Interactable` (`Area3D`) | Clickable hover volume on its own layer, unified `can_interact()` / `get_refusal_reason()`, `pick_nearby()`, `approach_point`, optional `track_proximity`, and non-destructive `material_overlay` highlights |
| | `InteractablePointer` (`Node`) | Frame-throttled camera raycasts, `priority` ordering, wall occlusion (`occluder_mask`), UI/cursor suppression, cursor-shape restoration, and `get_debug_facts()` |
| | `InteractableDebugView` (`Node3D`) | Optional 3D overlay of click volumes, approach points, and ranges when `visible` is `true` |
| `cursors` | `CursorStyle`, `CursorBinding` (`Resource`) | Reusable static/animated hardware cursor definitions (`frames`, `fps`, `hotspot`, `base_size`, `loop`) and typed shape bindings |
| | `CursorController` (`Node`) | DPI-aware hardware cursor baking (16–256 px), live `cursor_scale` updates, and active-shape animation ticking, fixed pointer (`pin_cursor()`) |
| `ui_screens` | `UiRoot` (`CanvasLayer`) | Window stack managing Esc/F10, pause ownership, cursor visibility, and focus |
| | `UiScreen` (`Control`) | Base window class (`initial_focus`, `close_requested`) |
| | `FpsCounter` (`Label`) | Live FPS display (`fps_counter.tscn`) |
| | `InputNames` (`RefCounted`) | Formats `{action}` tokens from live **Input Map** bindings |
| | `ActionTexts` (`Node`) | Populates and refreshes key tokens across UI controls on startup and locale changes |
| `debug_panels` | `DebugPanel` (`Control`) | Reads a node, the engine or `set_data()` every `refresh_seconds` and draws its layout, keeping its size while values change |
| | `DebugPanelLayout` and its widgets (`Resource`) | Sections of rows, chips, bars, graphs, tables and logs; each cell's `path` into the data |
| | `DebugPanelStyle` (`Resource`) | Text sizes in pixels of the screen, font and colors; `default_style.tres` shared by all panels |
| | `DebugPanelDock` (`Container`) | Stands the panels in their corners without covering one another |
| `levels` | `LevelHost` (`Node3D`) | Threaded level transitions behind `LoadingScreen` with navigation sync and warm-up |
| | `LevelSet` (`Node`) | Multi-level server container isolating each level in its own `SubViewport` 3D world |
| | `LevelPortal` (`Area3D`) | Travel trigger supporting confirmation prompts or instant `auto_travel` |
| | `SpawnPoint` (`Marker3D`) | Named arrival marker with collision-free multi-player placement (`find_free_place()`) |
| | `LoadingScreen` (`CanvasLayer`) | Blurred backdrop, destination title, progress bar, and localized control tips (`loading_screen.tscn`) |
| `network` | `NetSession`, `PlayerSlot`, `NetSessionSettings`, `NetReturnFile`, `NetConnectionOverlay` | Authoritative server/client session lifecycle, reconnection, deadlines, pause coordination, and connection banner |
| | `NetTransport`, `NetHost`, `ENetTransport`, `LoopbackNetwork` | Packet transport abstraction: real ENet UDP or in-process deterministic fault-injecting loopback |
| | `NetWorld`, `NetSpace`, `NetOperation` | Networked object registry, spaces, ownership, apply-phase mutations, and cancellable async work |
| | `NetKinds`, `NetSchemaRegistry`, `NetSchema`, `NetProperty`, `NetStateCodec`, `NetInputSource` | Dynamic spawn catalog, scene schemas, property replication, custom codecs, and per-tick input streams |
| | `NetServerStream`, `NetClientStream`, `NetClock`, `NetPredictor` | Snapshot streaming, interest/budget management, interpolation/extrapolation, and client-side prediction |
| `adapter_click_to_move_to_ground_character` | `NavigationMoverDrive` (`Node`) | Bridges `NavigationMover` to `GroundCharacter` |
| `adapter_click_to_move_to_interactables` | `ClickToInteract` (`Node`) | Intercepts LMB clicks on interactables (`PointClickMoveInput.click_filter`), walks via `NavigationMover`, and invokes `interact_action` or `Interactable.interact()` on arrival |
| `adapter_ground_character_to_network` | `GroundCharacterNetCodec`, `GroundCharacterNetInput` (`Resource`) | Replicates `GroundCharacter` to network replicas and streams/predicts owner input |
| `adapter_levels_to_network` | `NetLevels` (`Node`), `NetLevelLoad` (`RefCounted`) | Bridges server `LevelSet` and client `LevelHost` to `NetSession` |

Standalone addons have zero inter-addon dependencies; only `adapter_<one>_to_<other>` packages depend on the two addons
named in their folder. See [Using it in your project](integration.md) for per-addon requirements.

The demo under `gdscript/` assembles these packages:

| File | Responsibility |
|---|---|
| `boot.tscn`, `boot.gd` | `DemoBoot` (main scene): launches single-player over local `network/net_host.tscn` if available, else `main.tscn` (no static dependency on network classes) |
| `main.tscn`, `main.gd` | Persistent game shell wiring `LevelHost`, `PlayableHero`, `ActionPrompt`, `Interactable`, `CursorController`, `SubtitleDisplay`, and `LoadingScreen`. `use_action` is the one place where an activation becomes an action (empty: the hero calls `Interactable.interact()` at once), and `places_hero = false` leaves hero placement to something else, such as the network server |
| `player/player.tscn`, `player_locomotion.tres` | Reusable character body assembly and default `LocomotionSettings` |
| `player/playable_hero.tscn`, `.gd` | `PlayableHero`: character + input + camera + slope-aligned click marker + path preview + `InteractablePointer` / `ClickToInteract` / `InteractableDebugView` |
| `ui/action_prompt.tscn`, `.gd` | `ActionPrompt`: shared prompt for portals and `Interactable` objects |
| `demo/hero_dissolve.tscn`, `.gd` | `DemoHeroDissolve`: the hero who takes a portal dissolves into light from the feet up, with rising sparks, through instance parameters of the character shader |
| `things/` | The lever and brazier scripts (their prefabs are in `shared/world/levels/world/brazier/`), the sailboat scene, and `DemoBoatSailing`, which advances the boat in physics ticks |
| `ui/subtitle_display.tscn`, `.gd` | `SubtitleDisplay`: bottom-screen character speech captions |
| `npc/patrol_actor.tscn`, `.gd`, `knight_patrol.tscn`, `island_patrol.tscn` | `PatrolActor`: patrolling NPC with model/name preview and look-at-blocker head/body turn (`state_changed` + `get_blocker()`) |
| `network/demo_travel_policy.gd` | `DemoTravelPolicy`: the demo's travel rules on `NetLevels`: the portal command and the word to the player's game alone when a travel leaves its character on its level (`STAYS_ON_LEVEL`: refused, called off, or within the level), solo or group travel (`travel_together`), where newcomers appear, and when a level without players is unloaded |
| `network/demo_use_policy.gd` | `DemoUsePolicy`: a client asks the server to activate an `Interactable` (through `main.gd`'s `use_action`), and the server validates and activates it with that player's character; a player's game never activates its own interactables on network replicas |
| `network/demo_lost_badges.gd`, `lost_badge.tscn` | `DemoLostBadges`: on each client, a badge over every object of a player whose connection the server has lost, read from the player table; it fades with `CameraArm.get_fade()` up close |
| `network/demo_net_game.gd` | `DemoNetGame`: what server and clients share: hero kind with the player's choices, lever/brazier/boat/patrol schemas (including patrol `look_offset`), version, and launcher options |
| `network/net_launcher.tscn`, `.gd` | `DemoNetLauncher`: network demo start screen: local test, join, host, server in this window, and return after a crash |
| `network/net_host.tscn`, `.gd` | `DemoNetHost`: a server and its player's client in one process over an in-memory transport; others join over ENet unless it is the single-player game (`single`); the client asks its server for the pause |
| `network/net_server.tscn`, `.gd` | `DemoNetServer`: dedicated server with the levels, the policies, and patrol speech sent as events; runs without a window with `--headless` |
| `network/net_client.tscn`, `.gd` | `DemoNetClient`: a client: `main.tscn` without its built-in level, plus session, policies, connection overlay, badges, light pillars, status line, and Tab spectating (syncing `CameraArm.fade_target` and `CharacterMonitor.character`); inside a host it asks its server for the pause (`pause_session`) |
| `network/travel_effect.tscn`, `.gd` | `DemoTravelEffect`: the light pillar where a player appears or vanishes |
| `demo/controls_hint.gd`, `hint_line.gd` | `DemoControlsHint`: the controls hint and the speed + remaining path distance as data for a debug panel; `DemoHintLine`: one line of it |
| `demo/settings_applier.gd`, `image_settings_applier.gd` | Demo glue mapping `Settings` keys to node properties (`SettingsApplier`) and level lighting (`DemoImageSettings`) |
| `settings/game_settings.gd`, `ui/ui_root.tscn`, `ui/settings/*` | `Settings` autoload, `DemoUiRoot` (settings window, opt-in update check), and self-binding controls |

## Connections made in the scene

Node references are exported properties set in `main.tscn`, `playable_hero.tscn`, and `player.tscn`. Signal connections
in `PlayableHero`:

| Signal | Connected to | Effect |
|---|---|---|
| `PlayerInput.destination_picked(point)` | `PlayableHero._on_destination_picked` (in `playable_hero.gd`) | Queries `character.get_ground_surface(point, 0.5, 1.0)` and calls `ClickMarker.show_at(point, normal)` so the ring lies flat on slopes |
| `PlayerInput.hold_started` | `ClickMarker.fade_out` (in `playable_hero.tscn`) | Fades the click marker when an LMB hold replaces a click path |
| `Character/NavigationMover.arrived` | `ClickMarker.fade_out` (in `playable_hero.gd`) | Fades the marker on arrival |
| `Character/NavigationMover.destination_cancelled` | `ClickMarker.fade_out` (in `playable_hero.gd`) | Fades the marker when a path is cancelled |
| `PlayerInput.run_requested` | `CameraRig.end_follow_wait` (in `playable_hero.tscn`) | Ends post-orbit camera wait when a new movement command starts |

Connections originating inside the instanced `player.tscn` (`NavigationMover`) are made in `playable_hero.gd` because
saving a scene in Godot does not retain editor-created connections sourced from inside a nested scene instance.
`main.gd` wires `LevelHost`, `Interactable`, `ActionPrompt`, and `SubtitleDisplay` in code (see
[The shell](systems/levels.md#the-shell)).

## Settings

`Settings` (`GameSettings`) stores preferences and emits `changed(key, value)`, applying engine/viewport/renderer
options directly. `gdscript/demo/settings_applier.gd` maps character, movement, input, camera, and HUD keys to scene
nodes, and `gdscript/demo/image_settings_applier.gd` (`DemoImageSettings`) applies lighting presets, image adjustments,
and the level-side graphics preferences (sun shadows, SSAO intensity, SSR, SSIL, volumetric fog) to the active level's
environment and sun. `DemoUiRoot` reads the opt-in update check, and the settings window controls bind to their keys.
Reusable addons never depend on `Settings` (see [Settings](settings.md)).

## Why it is built this way

- **Single body mover (`GroundCharacter`):** Drives return horizontal velocity without calling `move_and_slide()`, so
  gravity, jumps, ledge constraints, and knockback combine in one place.
- **Node-free kinematics (`GroundMotion`):** Pure math that is trivial to unit-test or port to C#.
- **Input-agnostic character:** Player controls live in `playable_hero.tscn`, letting AI, patrols, cutscenes, or
  network playback reuse `player.tscn` unchanged.
- **Hero outside levels:** `PlayableHero` is a sibling of `LevelHost`, preserving stamina, look, and camera state
  across level swaps with zero per-level duplication.
- **Deterministic simulation and network replicas:** External callers can advance `GroundCharacter` via `simulate()`,
  snapshot/restore/replay via `CharacterState`, or drive remote characters via `REPLICA` + `show_state()`.
- **Frame-rate-independent sibling camera:** `OrbitCameraRig` updates in `_process()` from the target's interpolated
  transform with sub-stepped springs, staying smooth at any display refresh rate.
- **Non-destructive editor previews:** `@tool` scripts validate setups and preview runtime state live in the editor
  without writing preview noise into saved `.tscn` files.
- **Decoupled settings:** Components read only exported properties, keeping every addon self-contained.
- **Container-driven UI:** Windows use Godot containers, theme variations, **Input Map** action tokens, proper focus
  restoration, and owned pause tracking.

## Folders

| Folder | Contents |
|---|---|
| `addons/iso_orbit/` | Standalone reusable addons and `adapter_*` packages |
| `gdscript/` | GDScript demo: boot/shell scenes, hero, patrols, interactive objects, settings, HUD, and network demo |
| `shared/` | Shared demo content meant for GDScript and a future C# demo: levels, props, characters, shaders, textures, audio, and UI theme (see [shared/README.md](../../shared/README.md)) |
| `l10n/` | Interface translations (`.po`) |
| `tests/` | Headless and in-editor verification suites (see [Tests](testing.md)) |
| `docs/` | Multi-language documentation |

Three temporary GDScript couplings remain inside `shared/` (level `PointOfInterest`/`SpawnPoint`/`LevelPortal` scripts,
demo patrols from `gdscript/npc/` and objects from `gdscript/things/` used by demo levels and prefabs, and
`WorldLighting`/`shader_includes.gd`/prop scripts); see [Known issues](known-issues.md#project-files).

---

*This page matches Iso & Orbit 2.0.0.*
