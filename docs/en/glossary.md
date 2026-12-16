# Glossary

[← Documentation index](index.md)

Terms as used across this documentation and codebase. Mouse buttons are abbreviated throughout as **LMB** (Left Mouse
Button) and **RMB** (Right Mouse Button).

| Term | Meaning |
|---|---|
| **Action prompt** | `ActionPrompt`: the key hint and translated label at the bottom of the screen for the usable area or object the hero stands by (such as "Teleport to …" on a pad or "Pull the lever" by a lever); when several overlap, the one with the highest priority, then the closest. Pressing E (`interact`) or clicking the prompt confirms only that action; leaving it shows the next one |
| **Adapter** | An addon named `adapter_<one>_to_<other>` that connects two standalone addons by turning one addon's output into the other's input, so neither depends on the other. For example, `adapter_click_to_move_to_ground_character` lets a `NavigationMover` drive a `GroundCharacter` |
| **Agent radius** | Horizontal margin kept by the baked navigation mesh around obstacles: 0.5 m (wider than the character's 0.35 m collision capsule) so paths stay clear of corners |
| **Arm** | `CameraArm`: child node of `OrbitCameraRig` that positions `Camera3D` along local +Z, shortens to avoid nearby geometry, and optionally fades the target up close |
| **Blend** | `GroundCharacter.get_locomotion_blend()`: normalized speed for 1D animation blending—`0` standing, `1` running, `2` sprinting |
| **Bounds** | Physics layer 4 (`bounds`): invisible level boundary walls. Characters collide with them, while LMB click raycasts and `CameraArm` pass through them |
| **Camera-only body** | A physics body on layer 3 (`camera`): blocks `CameraArm` without affecting LMB clicks, navigation mesh baking, or character movement |
| **Character state** | High-level locomotion state (`GroundCharacter.State`): `IDLE`, `RUNNING`, `SPRINTING`, `JUMPING`, or `FALLING` (read via `get_state()`, notified via `state_changed`) |
| **Click** | An LMB press released before `hold_delay` expires. The character runs along a navigation path to the ground point sampled on press |
| **Command** | A discrete intent sent to a character by player input, AI, or a script: `jump()`, plus the active drive's commands (`move_to`, `steer`, `stop`, `halt`, `face`). Emitted via `GroundCharacter.command_given` with a name and up to two vectors, and replayed via `apply_command()` |
| **Configuration warning** | A warning icon shown beside a node in the **Scene** dock when setup is incomplete or invalid (such as a missing node reference, wrong parent, or missing **Input Map** action). Components recheck automatically and clear the warning once fixed |
| **Coyote time** | Grace window after walking off an edge during which `jump()` still succeeds (0.1 s by default) |
| **Dimensions** | `StaticProp.dimensions`: solid prop size in meters along its local axes, resizing mesh and collision together. `0` on an axis preserves the original size of its child parts |
| **Drive** | `CharacterDrive` (`GroundCharacter.drive`): the component supplying horizontal velocity and facing each physics tick. `NavigationMoverDrive` is the built-in drive wrapping `NavigationMover` |
| **Editor preview** | Runtime setup visualized directly in the Godot editor: camera start view, patrol model and name, portal sign title, and `StaticProp` size. Previews are never saved into `.tscn` files |
| **Exhausted** | State after `Stamina` reaches `0`: sprinting stays blocked until stamina recovers to `recover_ratio` (30% by default) |
| **Facing** | Direction the character model looks, independent of movement direction when sidestepping or backing up (`NavigationMover.get_facing()`) |
| **Fall settings** | `FallSettings`: downward gravity scale, maximum fall speed, and braking time applied after a jump apex or off an edge. Jump ascent is unaffected |
| **Floating** | Visual hover mode (`CharacterHover`): lifts the model above the ground and glides over stairs while the collision body walks normally. By default suppresses footsteps and applies slower fall settings |
| **Follow** | Automatic camera alignment while the target runs (`follow_movement`, `follow_pitch`, `follow_zoom`), each on its own smooth spring. Can wait after manual RMB orbit until the target stops or starts a new movement command (`follow_wait_after_rotate`) |
| **Gait cycle** | Two-step walking/running cycle normalized to `[0, 1)` (`GroundCharacter.get_gait_cycle()`), driven by ground distance rather than time |
| **Ground surface** | `GroundSurface`: standable ground hit returned by `GroundCharacter.get_ground_surface()`, carrying world `position`, `height`, `normal`, `collider`, and `get_slope_angle()` |
| **Heading** | Horizontal direction of travel (`NavigationMover.get_heading()`) |
| **Hero look** | One of the ten selectable player character models switched by 1-based index through `CharacterAppearance` |
| **Hold** | An LMB press held longer than `hold_delay`, causing the character to follow the cursor (or the camera view when combined with RMB) |
| **Hold delay** | Threshold distinguishing an LMB click from an LMB hold: 0.2 s (`PointClickMoveInput.hold_delay`) |
| **Jump buffer** | Grace window before landing during which a `jump()` press is queued and fires on ground contact (0.12 s by default) |
| **Keeping the aim** | Moving the hidden cursor with the world while LMB is held and the camera rotates, keeping the aim over the same ground point (`keep_aim_on_camera_turn`) |
| **Ledge guard** | `LedgeGuard`: stops a character at drops deeper than `max_drop` (0.5 m by default) or slides angled movement along the edge |
| **Level host** | `LevelHost`: node managing the active level and swapping levels behind a loading screen while the playable hero and UI stay outside the level |
| **Level set** | `LevelSet`: multiple levels loaded simultaneously, each inside its own `SubViewport` 3D world, used by a network server when players occupy different levels |
| **LMB** | Left Mouse Button |
| **Loading screen** | `LoadingScreen`: full-screen overlay shown during level transitions, displaying a blurred last frame, destination title, progress bar, and control tips |
| **Look** | See **Hero look** |
| **Looking around** | Pressing RMB while an LMB hold is already steering toward the cursor: RMB orbits the camera while the character keeps its course (`look_around_while_held`). Pressing RMB first (or both within `hold_delay`) steers along the camera view instead |
| **Marker** | `ClickMarker`: ring shown on the ground at a clicked destination, optionally aligned to the surface normal |
| **Mover** | `NavigationMover`: converts commands (`move_to`, `steer`, `stop`, `halt`, `face`) into horizontal velocity each physics tick without moving the body itself |
| **Navigation mesh** | Walkable `NavigationMesh` baked from level colliders on physics layer 1 (plus layer 4 bounds where configured) and stored in each level scene |
| **Network replica** | A character in `GroundCharacter.SimulationMode.REPLICA` mode driven by external snapshots (`show_state()`) rather than local physics, such as a remote player or server-simulated NPC on a client. Reports the same presentation signals and queries as a simulated character |
| **Patrol** | Autonomous character following a `Path3D` route, waiting between cycles, and stopping when blocked (`PatrolController`) |
| **Physics interpolation** | Rendering physics bodies smoothly between physics ticks at the display frame rate (`physics/common/physics_interpolation`) |
| **Pitch** | Camera vertical look angle. Stored as negative radians in code (looking down) and displayed as positive "tilt down" degrees in the demo settings window |
| **Pivot** | Instant direction change from rest when speed is below `LocomotionSettings.pivot_speed` (1 m/s by default) |
| **Place** | `PointOfInterest`: trigger area that shows a discovery notification ("Discovered: …") the first time the player enters it |
| **Playable hero** | `PlayableHero` (`gdscript/player/playable_hero.tscn`): complete player-controlled hero prefab combining `Character`, input nodes, `OrbitCameraRig`, `CameraArm`, `Camera3D`, `ClickMarker`, and `NavigationPathView` |
| **Portal** | `LevelPortal`: area leading to another level; the demo's teleport pads are portals |
| **Prop** | Solid level object with a `StaticProp` root: moved by its root and resized uniformly via `dimensions` |
| **Pull-in** | Optional `CameraArm` mode (`pull_in_on_occlusion`) that moves the camera in front of obstacles blocking the target |
| **Replay** | Re-running recorded commands from a restored `CharacterState` snapshot within a single physics tick with signals deferred (`restore_state()`, `set_replaying()`, `notify_replayed()`) |
| **RMB** | Right Mouse Button |
| **Route** | `Path3D` curve in a level followed by `PatrolController` |
| **Sharp turn** | Direction change faster than `OrbitCameraRig.sharp_turn_speed` (360°/s by default), such as a reversal: automatic camera follow ignores intermediate angles and resumes on the new direction |
| **Shell** | Persistent top-level game scene (`gdscript/main.tscn` with `main.gd`) holding `LevelHost`, `PlayableHero`, `UiRoot`, and `LoadingScreen` |
| **Sidestep** | RMB + WASD key mode (`KeysMode.SIDESTEP`): the character stays facing the camera's forward direction while moving sideways or backward |
| **Silhouette** | Flat shaded outline drawn where obstacles occlude the character (`OccludedSilhouette`) |
| **Simulation mode** | `GroundCharacter.SimulationMode` selecting who advances the physics tick: the character itself (`AUTOMATIC`), an external caller via `simulate()` (`MANUAL`), or snapshot playback for a network replica (`REPLICA`) |
| **Spawn point** | `SpawnPoint`: named arrival marker in a level; every level provides a `default` spawn point |
| **Sprint** | Running faster (×1.5 by default) while Shift is held or toggled, spending `Stamina` |
| **Stair height** | Maximum step height climbed and descended without jumping or leaving the ground: 0.3 m (`GroundCharacter.max_step_height`) |
| **Stamina** | Sprint resource (`Stamina`): drains while sprinting and recovers after `recovery_delay` |
| **Start level** | Initial level placed under `LevelHost` and named in `initial_level`: `shared/world/levels/world/world.tscn` (named Green Vale in the demo) |
| **Steer** | Direct movement in a direction without pathfinding (`NavigationMover.steer()`), used by default while holding LMB |
| **Subtitles** | Timed character speech shown with speaker name at the bottom of the screen (`SubtitleDisplay`) |
| **Teleport** | Instant relocation without motion blur, acceleration spikes, or camera drag (`GroundCharacter.teleport()`, `PlayableHero.teleport()`) |
| **Tick** | One physics step (`_physics_process`); 60 ticks per second by default (`physics/common/physics_ticks_per_second`) |
| **Traveller** | A body permitted to trigger a `LevelPortal`: any node in `traveller_group` (`player` by default, checked via `LevelPortal.is_traveller()`) |
| **Turn mode** | RMB + WASD key mode (`KeysMode.TURN`): the character turns to face its movement direction |
| **Warm-up** | Extra frames rendered behind `LoadingScreen` after a level loads so shaders compile and physics settles (`LevelHost.warmup_frames`, 3 by default) |
| **Yaw** | Horizontal camera rotation around the vertical world axis (+Y) |
| **Zoom** | Normalized value from `0` (nearest) to `1` (farthest) controlling camera arm length and base pitch together |

---

*This page matches Iso & Orbit 2.0.1.*
