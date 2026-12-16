# Click to Move

[← Documentation index (demo repository)](../../../docs/en/index.md)

**English** · [Español](README.es.md) · [日本語](README.ja.md) · [Português (Brasil)](README.pt_BR.md) · [Русский](README.ru.md) · [Türkçe](README.tr.md) · [简体中文](README.zh_CN.md)

Click-to-move locomotion for isometric and top-down games: LMB click the ground to follow a navigation path and stop at
its reachable end without overshoot; hold LMB to follow the cursor. Provides constant acceleration and braking, bounded
turn rate, instant pivoting from rest, RMB + WASD camera-relative movement, and RMB look-around while holding LMB
without losing course.

Part of Iso & Orbit. Tested on Godot 4.7.2 and 4.8. MIT license (see `LICENSE`).

## Contents

| File | Class | Responsibility |
|---|---|---|
| `locomotion_settings.gd` | `LocomotionSettings` (`Resource`) | Base speed, acceleration, braking, turn rate, sprint and backward multipliers |
| `ground_motion.gd` | `GroundMotion` (`RefCounted`) | Node-free kinematics: desired direction and remaining distance → horizontal velocity |
| `navigation_mover.gd` | `NavigationMover` (`Node`) | `move_to()`, `steer()`, `stop()`, `halt()`, `face()`, `get_distance_left()`; returns velocity without moving the body. Emits `command_given` and supports `apply_command()`, `capture_state()`, and `restore_state()` for replays or networking |
| `mover_state.gd` | `MoverState` (`RefCounted`) | Tick-mutable mover snapshot, path included; binary serialization with or without the path |
| `point_click_move_input.gd` | `PointClickMoveInput` (`Node`) | LMB, RMB, and RMB + WASD → mover commands; emits `hold_started`, `hold_ended` (every `hold_started` gets its `hold_ended`), `hold_steer_changed`, `destination_picked`, `run_requested`; exposes `is_holding()`, `get_hold_steer()` (what steers a hold: the cursor, the camera or looking around) and `cancel()`; `click_filter` lets another node take an LMB press first |
| `click_marker.gd`, `click_marker.tscn` | `ClickMarker` (`Node3D`) | Ground destination ring (`show_at(point, normal = Vector3.UP)` supports slope alignment) |
| `navigation_path_view.gd` | `NavigationPathView` (`Node3D`) | Optional debug line visualizing the remaining navigation path |
| `patrol_controller.gd` | `PatrolController` (`Node`) | Walks a character along a level `Path3D` with `waypoint_wait`, `cycle_wait`, forward blocker detection (`state_changed`, `get_blocker()`, `blocked_long_enough`) |

Standalone—requires no other addon. For a ready-made body with gravity, jumping, stairs, sprinting, and ledge
protection, add `addons/iso_orbit/ground_character/` and `addons/iso_orbit/adapter_click_to_move_to_ground_character/`
(`NavigationMoverDrive`).

## Setup

1. Copy this folder to `res://addons/iso_orbit/click_to_move/`.
2. Bake a `NavigationMesh` for your level: select `NavigationRegion3D` in the **Scene** dock, match **Agents → Radius**
   and **Max Climb** to your character, and click **Bake NavigationMesh** in the **3D viewport toolbar**. Without a
   mesh or on an empty path, the mover falls back to straight-line movement; a partial path stops at the closest
   reachable point. Your body still needs its own physics collider and floor geometry.
3. Add `NavigationMover` as a direct child of your character body. Call `compute_velocity(delta)` once per physics tick
   before `move_and_slide()`:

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

   Assign a `LocomotionSettings` resource to `NavigationMover.settings` (or leave empty for script defaults). Click
   **Make Unique** in the **Inspector** when each character needs independent tuning; editing fields affects every
   character sharing that resource, while reassigning `mover.settings` applies immediately to one character.
4. For player controls, add a `Node` with `point_click_move_input.gd` anywhere in the scene and assign `mover` and
   `camera` in the **Inspector**. Under **Project → Project Settings → Input Map**, add `move_to_cursor` (LMB),
   `camera_rotate` (RMB), and `move_forward`, `move_back`, `move_left`, `move_right` (WASD, physical keys); missing
   actions log one error at startup and remain inactive. LMB raycasts use `ground_mask` (layer 1 by default)—keep
   characters and invisible bounds off that mask. With `addons/iso_orbit/orbit_camera/`, connect `run_requested` to
   `OrbitCameraRig.end_follow_wait()` (do not connect `hold_pending_changed` to `set_follow_paused()`).
   `look_around_while_held` assumes `camera_steer_action` matches `OrbitCameraRig.rotate_action` (`camera_rotate`).
5. For AI, command `NavigationMover` directly via `move_to(point)`, `steer(direction)`, and `stop()`, listening to
   `arrived` and querying `get_distance_left()`.
6. For patrols, add a `Node` with `patrol_controller.gd` under the body alongside `NavigationMover`, draw a `Path3D` in
   the level through walkable space, and assign it to `route`. Connect to `state_changed(state, previous)` and
   `blocked_long_enough(blocker)`, or poll `get_blocker()`. To detect blocking characters, include their physics layer
   in the patrolling body's `collision_mask`.

For the pre-assembled hero transfer guide, see `docs/en/integration.md`; for detailed input modes and cursor handling,
see `docs/en/systems/input.md`.

## Checks and scope

In the demo repository, run `tests/run_checks.gd -- movement input patrol drive` (command in `docs/en/testing.md`).
These suites verify path arrival, `get_distance_left()`, acceleration, LMB/RMB press order, `hold_ended`/`is_holding()`,
`get_hold_steer()`/`hold_steer_changed` for every kind of hold, slope-aligned `ClickMarker`, camera-relative steering,
patrol states/blockers, deferred patrol startup, detached mover rebuilds, and `NavigationMoverDrive`.

`NavigationMover` computes horizontal velocity only—collision and gravity belong to the body. It takes its navigation
map from its parent body's world. `ground_mask` (physics raycast layers) and `navigation_layers` (walkable regions) are
independent masks. On a partial path `arrived` means the reachable part ended, not that the requested point was
reached.

## Documentation

In the demo repository: `docs/en/integration.md`, `docs/en/systems/locomotion.md`, and `docs/en/systems/input.md`.

---

*This page matches Iso & Orbit 2.0.1.*
