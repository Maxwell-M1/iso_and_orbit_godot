# Known issues

[← Documentation index](index.md)

Known project limitations and Godot engine quirks, with practical workarounds.

## Limitations

- **Mouse and keyboard only:** Gamepad input is not supported.
- **No in-game key-rebinding menu:** Edit bindings under **Project → Project Settings → Input Map** or via `InputMap`
  in code. The UI refreshes key names automatically, but no rebinding screen, conflict check, or binding save file is
  included (see [Key names in texts](systems/ui.md#key-names-in-texts)).
- **No skeletal animations:** Bundled character models are static primitives with procedural staff sway (`HandSway`).
  `GroundCharacter` exposes all signals and queries an `AnimationTree` needs—state, locomotion blends, local movement
  and acceleration, gait cycle, and ground surfaces (see
  [What the character reports](systems/locomotion.md#what-the-character-reports)).
- **Capsule edge rolling on stairs:** Because a capsule's rounded bottom contacts stair edges at steep angles,
  horizontal speed dips to ~70% for roughly one tick per stair and step-up places the body a few centimeters past the
  edge. Use an invisible ramp collider for long flights of stairs (see
  [Stairs and slopes](systems/locomotion.md#stairs-and-slopes)).
- **Floating is visual only:** `CharacterHover` raises the model without raising the collision capsule, so low ceilings
  can clip the model, `OrbitCameraRig.focus_height` and `CameraArm.occlusion_points` stay at body height, and the body
  still falls over gaps.
- **Up axis must be +Y:** `GroundCharacter` and its helpers require `up_direction = Vector3.UP`.
- **No dynamic avoidance between moving characters:** `NavigationMover` does not use RVO avoidance. Moving characters
  on physics layer 2 collide with and block each other, and `PatrolController` pauses until the path clears. Stationary
  landmark NPCs live on layer 1 and are baked into the navigation mesh.
- **Navigation meshes are pre-baked:** Runtime obstacle moves do not update paths; rebake in the editor after editing
  level geometry (see [Rebaking the navigation mesh](systems/world-and-navigation.md#rebaking-the-navigation-mesh)).
- **Tested engine and renderer:** Full demo verified on Godot 4.7.2 and 4.8, Jolt Physics, and Forward+. Core
  locomotion, character, replay, and drive suites also pass on GodotPhysics3D (see [Physics rates and optional
  suites](testing.md#physics-rates-and-optional-suites)). `OccludedSilhouette` requires stencil buffer support.

## Input

- **LMB clicks execute on release:** Because `PointClickMoveInput` waits up to `hold_delay` (0.2 s) to distinguish a
  click from a hold, a click triggers ~0.1 s after press rather than on press. This prevents holds from first turning
  onto a path toward the press point (see [Click or hold](systems/input.md#click-or-hold)).
- **Cursor warping restrictions on some platforms:** `keep_aim_on_camera_turn` moves the OS pointer via
  `Viewport.warp_mouse()`. On display servers that disallow cursor warping (such as Wayland), running heading is still
  preserved while the visible cursor stays fixed on screen.
- **Route switching in `FOLLOW_POINT` hold mode:** Continuous path rebuilding near ramps or elevated platforms can jump
  between routes; use the default `STEER` mode when you need direct control over elevation changes.
- **Modifier key release inside the embedded Game tab:** Shifting focus from Godot's embedded **Game** tab to the
  editor can swallow key-release events. `CharacterActionInput` clears stuck modifier-key sprints on the next mouse or
  keyboard event. If Windows Sticky Keys activates (five Shift presses), disable Sticky Keys in Windows settings (see
  [Shift does not stick](systems/input.md#shift-does-not-stick)).

## Camera

- **Adjacent colliders behind an obstacle:** Jolt shape casts do not report colliders already overlapped at cast start.
  When another collider sits right behind the obstacle containing the camera (such as a fence before a cliff),
  `CameraArm` tests the start volume separately and searches closer to the target (see
  [Camera obstacle detection](systems/camera.md#how-the-arm-tells-room-behind-an-obstacle-from-being-inside-a-body)).
- **Stepped motion without physics interpolation:** Physics interpolation is enabled by default. Turning it off
  (**Settings (F10) → Display → Physics interpolation**) steps character and camera positions at 60 Hz, looking uneven
  on > 60 Hz monitors and causing turn wobble during automatic camera follow.

## Tests

- **Jolt job queue exhaustion under `--fixed-fps`:** Jolt frees a physics job only after the worker thread pool
  completes its task (pool limit: 2048 jobs). Under headless `--fixed-fps`, frames execute back-to-back faster than the
  worker pool wakes up, printing *"Jolt Physics job system exceeded the maximum number of jobs"* and failing
  warning-counting test runners. `tests/run_checks.gd` avoids this by syncing one queued worker task per physics frame
  in `_physics_process()`; a runner or tool of your own that steps physics this way needs the same wait. Real-time
  games are unaffected.

## Rendering

- **Experimental stencil buffer:** `OccludedSilhouette` reads the stencil buffer in transparent passes (experimental in
  Godot 4.5+); check this addon first if future Godot releases change stencil shader syntax.
- **Inverted shader projection Y in Godot 4.7:** Under D3D12 and Vulkan, `PROJECTION_MATRIX[1][1]` is negative in
  shaders. The silhouette rim shader uses `abs()` so screen-fraction-to-meter conversion never turns negative and hides
  the outline.

## Project files

- **Rounded rotations trigger "non-uniform scale" warnings:** Saving `Transform3D` basis values in `.tscn` with only 4
  digits causes axis length drift > `1e-5`. Always serialize `Transform3D` values at full precision (9 significant
  digits).
- **`shared/` still holds a few GDScript couplings:** Level scenes, `teleport_pad.tscn`, and `brazier_lever.tscn`
  attach `point_of_interest.gd`, `spawn_point.gd`, `level_portal.gd`, and `interactable.gd`; demo levels place
  `gdscript/npc/` patrols and the boat from `gdscript/things/`; the lever and brazier prefabs attach `lever.gd` and
  `brazier.gd` from `gdscript/things/`; and `shared/world/` contains `WorldLighting`, `shader_includes.gd`, and four
  prop scripts (`static_prop.gd`, `flicker.gd`, `hover_spin.gd`, `interact_zone_ring.gd`). A C# port will need matching
  C# components or language-neutral markers.
- **Audio playback leaks on immediate headless exit:** Under `--fixed-fps`, simulated game time outruns real-time audio
  playback, so exiting immediately after footsteps can report leaked `AudioStreamPlayback` objects. Free the scene and
  wait briefly before quitting (`tests/run_checks.gd` waits 0.1 s).
- **Threaded shader include leak at exit (Godot 4.7):** Loading a level in the background via `LevelHost.change_level()`
  or `LevelSet.add_level()` when a `.gdshaderinc` include has never been loaded on the main thread leaks one
  `RefCounted` per include at exit ([godotengine/godot#120661](https://github.com/godotengine/godot/issues/120661)).
  Keep all shader includes preloaded at startup (as `shared/world/shaders/shader_includes.gd` does via **Project →
  Project Settings → Globals → Autoload**; list your own game's includes the same way).
  `tests/level_load_leak_checks.gd` loads each demo level in a separate Godot process and fails on any leak at exit, so
  it catches an include missing from that list.

---

*This page matches Iso & Orbit 2.0.0.*
