# Locomotion

[← Documentation index](../index.md)

How a character runs, stops, turns, sprints, jumps, climbs stairs, avoids drops, patrols routes, and runs under replays
or multiplayer. To transfer the assembled hero into your project, start with
[Transfer the demo's hero](../integration.md#taking-the-demos-hero-into-your-project); for preset movement and camera
setups, see [Configurations](../configurations.md). Five classes divide the work across three addons: pathfinding and
motion math in `click_to_move`, the physical body in `ground_character`, and the bridge between them in
`adapter_click_to_move_to_ground_character`.

| Class | Kind | Responsibility |
|---|---|---|
| `LocomotionSettings` | `Resource` | Base speed, acceleration, braking, turn rate, sprint and backward multipliers |
| `GroundMotion` | `RefCounted` | Pure math: desired direction and remaining distance → horizontal velocity |
| `NavigationMover` | `Node` (child of body) | Navigation paths and movement commands; returns horizontal velocity without moving the body |
| `NavigationMoverDrive` | `Node` (child of body) | `CharacterDrive` adapter over `NavigationMover`: forwards velocity, facing, sprint, and commands to the body |
| `GroundCharacter` | `CharacterBody3D` | Gravity, jump, sprint, stairs, `move_and_slide()`, model turning, and state reporting; queries its `CharacterDrive` |

Two optional components attach to `GroundCharacter`: `Stamina` (sprint resource) and `LedgeGuard` (drop prevention). A
`FallSettings` resource configures downward gravity and terminal fall speed. `CharacterMonitor` renders live character
state and recent events as text. `CharacterHover` floats the visual model above the ground (see
[CharacterHover: floating above the ground](characters.md#characterhover-floating-above-the-ground)).

## How running feels

- **Constant acceleration and braking:** Speed changes linearly according to `acceleration_time` and `stop_time`.
- **Exact stops without overshoot:** Near a destination, speed is capped at `√(2 · braking · distance_left)`, so the
  character begins braking at the exact point needed to stop on target.
- **No speed reset on retargeting:** Clicking a new destination while braking preserves current speed and accelerates
  smoothly from it.
- **Bounded turn rate:** While running, heading rotates at `turn_speed` while `turn_slowdown` trims speed until the
  heading catches up, creating tight arcs rather than wide drifts.
- **Instant pivot from rest:** Below `pivot_speed`, the character turns immediately so starting in any direction has no
  lag or arc.
- **Emergency braking:** If a new destination is placed right in front of a running character, braking can increase up
  to `max_braking_multiplier`× to stop in time.

## LocomotionSettings

The table lists script defaults, which match `gdscript/player/player_locomotion.tres`. Keeping the hero's resource
separate lets the demo's settings adjust player sprint and backward speed without affecting other characters.

| Property | Default | Meaning |
|---|---|---|
| `max_speed` | 5.5 m/s | Base running speed |
| `acceleration_time` | 0.18 s | Time from standstill to `max_speed` |
| `stop_time` | 0.22 s | Time from `max_speed` to rest; braking distance is `max_speed × stop_time / 2` (~0.61 m) |
| `turn_speed` | 720°/s | Heading turn rate. Keep `OrbitCameraRig.sharp_turn_speed` at half of this or lower (see [Follow mode](camera.md#follow-mode)) |
| `turn_slowdown` | `0.75` | Speed reduction while turning: `0` keeps full speed (wide arc), `1` brakes to zero for turns of 90° or more |
| `pivot_speed` | 1 m/s | Speed below which the character pivots instantly |
| `max_braking_multiplier` | `3` | Maximum extra braking factor for stopping at a close target ahead |
| `sprint_speed_multiplier` | `1.5` | Base speed multiplier while sprinting (8.25 m/s default); acceleration and braking rates stay unchanged |
| `backward_speed_multiplier` | `0.7` | Speed factor when moving directly backward (facing opposite to motion) |

Because sprinting raises only the speed cap, stopping from a full sprint covers more ground (~1.36 m at 8.25 m/s vs.
~0.61 m at 5.5 m/s). Clicking very close ahead can engage `max_braking_multiplier` to stop sooner.

In the demo, `SettingsApplier` updates `sprint_speed_multiplier` and `backward_speed_multiplier` from saved settings.
To tune values live while running the demo in the editor, open the **Scene** dock, switch to the **Remote** tab, select
`Hero/Character/NavigationMover`, and edit `settings` in the **Inspector**. `NavigationMover` reads resource fields
every physics tick, but **Remote** edits are not saved—copy tuned values back into your `.tres` file. To give each
character independent runtime tuning, assign a separate `.tres` file or click **Make Unique** in the **Inspector**.
Reassigning `mover.settings` at runtime takes effect on the next tick; one `.tres` resource can also be shared by all
NPCs of the same type.

## NavigationMover

Must be a direct child of the moving body (any `Node3D`, typically a `CharacterBody3D`). Supports two movement modes:

- `move_to(point)`: follows a `NavigationServer3D` path around obstacles and stops precisely at path end. If the path
  result is empty (including worlds without a baked `NavigationMesh`), the mover falls back to direct straight-line
  movement toward `point`.
- `steer(direction, facing = Vector3.ZERO)`: runs directly in a world horizontal direction without pathfinding until
  `stop()`, `halt()`, or `move_to()` is called; obstacle sliding relies on physics collisions. Passing a non-zero
  `facing` makes the character face that direction while moving (sidestepping or backing up). That facing persists
  after `stop()` and is cleared by `move_to()`, `steer()` without `facing`, `halt()`, or `face()`.

The body calls `compute_velocity(delta)` once per physics tick before `move_and_slide()`. `stop()` brakes smoothly,
`halt()` stops immediately (for example, on stun), and `face(direction)` turns a standing character's heading and
facing immediately (a `GroundCharacter` then rotates its model at `visual_turn_speed`; only
`GroundCharacter.teleport(position, facing)` snaps the model immediately too). `reset(facing)` performs an immediate
stop and facing reset as part of `GroundCharacter.teleport()`.

A body may leave and re-enter the scene tree with its `NavigationMover`: while detached, the mover releases its global
navigation map subscription while retaining its destination, then re-subscribes on re-entry and rebuilds the path
against the current world's navigation map on the next velocity tick.

Every movement command (`move_to()`, `steer()`, `stop()`, `halt()`, `face()`) emits
`command_given(command, first, second)` with its name and up to two vectors (`steer` carries direction and facing;
`move_to` and `face` carry one vector; `stop` and `halt` carry none; unused vectors are `Vector3.ZERO`, and `COMMANDS`
lists the arities). `apply_command(command, first, second)` replays a command (`reset()` is not a command).
`capture_state(into)` and `restore_state(from)` snapshot and restore full tick state—including the active path—through
`MoverState` (see [Driving from outside and replays](#driving-from-outside-and-replays)).

| Property | Default | Meaning |
|---|---|---|
| `settings` | — | `LocomotionSettings`; creates a default instance in `_ready()` if unset |
| `use_navigation` | `true` | Query navigation paths; when `false` (or without a navigation mesh), moves straight to the point |
| `navigation_layers` | `1` | Navigation layers allowed for path queries |
| `waypoint_radius` | 0.4 m | Distance within which an intermediate waypoint counts as passed (larger cuts corners earlier) |
| `arrive_distance` | 0.005 m | Snap-to-stop distance at path end (tiny because braking brings the character right onto the point) |
| `retarget_tolerance` | 0.1 m | New destinations closer than this to the current target skip rebuilding the path (important for `FOLLOW_POINT` holds) |
| `max_path_deviation` | 2 m | Distance off-path before rebuilding the route |
| `sprinting` | `false` | Enables `sprint_speed_multiplier`. Owned by the body: when using `GroundCharacter` with `NavigationMoverDrive`, set `GroundCharacter.sprint_requested` instead |

Signals: `destination_changed(point)`, `path_changed`, `arrived`, `destination_cancelled`, and
`command_given(command, first, second)`.

`arrived` fires when the character reaches the end of its path. Because a navigation path may terminate at the closest
reachable point rather than the requested coordinates, compare positions if exact coordinates matter. Direct fallback
movement avoids obstacles only through collision sliding.

| Query | Returns |
|---|---|
| `is_moving()` | `true` while actively commanded toward a destination or steering direction (reflects intent, not speed: `true` at start before acceleration, `false` while braking after `stop()`) |
| `is_steering()` | `true` while moving via `steer()` rather than `move_to()` |
| `has_destination()`, `get_destination()` | Whether a `move_to()` target is active (until arrival or cancellation); that global target point |
| `get_distance_left()` | Remaining horizontal distance along the current path to `get_destination()`, m (`0` when there is no active destination). Right after `move_to()`, before the next tick searches the new path, the straight distance to the new destination |
| `get_speed()` | Current commanded horizontal speed, m/s |
| `get_heading()` | Unit horizontal travel direction (when standing, the last travel direction) |
| `get_facing()` | Desired horizontal facing vector: `get_heading()` or the explicit `facing` from `steer()` |
| `get_body()` | Parent `Node3D` driven by this mover |
| `get_remaining_path()` | Remaining path points starting from the next waypoint, at navigation mesh height (empty during direct movement) |

**Horizontal waypoint comparisons:** Recast navigation meshes float roughly two cell heights (~0.05 m here) above the
physical floor. Comparing 3D distances against foot position would introduce a constant offset, which is why
`NavigationMover` advances waypoints in the XZ plane directly rather than using `NavigationAgent3D`.

**Backward speed scaling:** When `steer()` receives an explicit `facing`, speed scales down smoothly as travel opposes
`facing`: straight backward applies full `backward_speed_multiplier`, diagonal backward applies a partial reduction
(S + D in `SIDESTEP` is 21% slower), and pure sideways has no penalty (see [Input](input.md)).

## PatrolController: walking a route

`PatrolController` drives an autonomous character along a level `Path3D` route by commanding its `NavigationMover` (the
body's own script still performs physics movement). Along the route, the controller steers smoothly toward a look-ahead
point without pathfinding, so author the curve through walkable space; navigation pathfinding leads the character from
its starting spot onto the first waypoint and back at the end of a cycle. The demo's knight and island ranger use it
(see [Places and NPCs](world-and-navigation.md#places-and-npcs)).

Draw the route with a `Path3D` node in the level (outside the character). The character follows the exact curve
displayed in the editor (matching `PathFollow3D`), controlled by point positions, Bézier handles, and the curve's
**Bake Interval** (default 0.2 m): straight segments with empty handles and a short **Bake Interval**, rounded corners
when pulling handles out. When a patrol starts (`restart()` or enabling `enabled`), waypoints are sampled every
`sample_spacing` along the baked curve. The character steers toward the point `look_ahead` ahead along the line,
smoothing bends and stopping accurately at the last point. With `return_to_start` enabled, it paths back to its start
position, waits `cycle_wait`, and repeats (`repeat`); without `return_to_start`, it waits at the last point and then
walks to the first. To keep the character on the drawn curve the whole time, place it at the first point and enable
**Closed** on the `Curve3D`. Curve edits are read on the next patrol start. Scripts can also supply points directly via
`set_route_points()`; without a route, the character stands idle.

Another character directly ahead stops the patrol: detection checks a forward flashlight-shaped corridor extending up
to `blocking_distance` in front of the body's collider and widening by `blocking_angle` to each side (characters beside
or behind do not block). The patrol waits without skipping its waypoint and resumes once the way clears. If blocked
continuously for `blocked_delay`, `blocked_long_enough(blocker)` fires once per stop (the demo's knight speaks a
subtitle line). To detect blocking characters, the patrolling body's collision mask must include their physics layer
(layer 2 in the demo).

| Property | Default | Meaning |
|---|---|---|
| `character`, `mover` | — (parent body and its first `NavigationMover` child) | Patrolling `CharacterBody3D` and its direct `NavigationMover` child |
| `route` | — | Level `Path3D` curve to follow |
| `sample_spacing` | 0.25 m | Maximum spacing between sampled points along the route |
| `look_ahead` | 0.75 m | Aim distance ahead along the route (larger values round corners more gently) |
| `enabled` | `true` | `false` stops in place; re-enabling starts a fresh patrol from the current position |
| `repeat`, `return_to_start` | `true`, `true` | Loop cycles continuously; return to the starting position after the last point |
| `cycle_wait` | 10 s | Pause between completed cycles, in game time |
| `waypoint_wait` | 0 s | Pause duration at each original `Path3D` control point |
| `blocked_delay` | 6 s | Continuous blocked duration before emitting `blocked_long_enough(blocker)` |
| `blocking_distance` | 1 m | Forward detection range in front of the body |
| `blocking_angle` | 25° | Half-angle widening to each side of the forward corridor |

With `NavigationMover.use_navigation` enabled, a patrol waits in `State.WAITING_FOR_NAVIGATION` until the navigation
map is ready. `stop()` halts the character immediately and disables `enabled`.

Signals: `state_changed(state, previous)` (when `PatrolController.State` changes among `IDLE`,
`WAITING_FOR_NAVIGATION`, `MOVING`, `BLOCKED`, and `WAITING`), `cycle_completed` (after each round), and
`blocked_long_enough(blocker)` (once per stop after `blocked_delay`). Queries: `get_state()`, `get_blocker()` (the
`CharacterBody3D` currently blocking the patrol, or `null` when not in `State.BLOCKED`), `get_waypoint_index()`,
`get_completed_cycles()`, and `get_blocked_time()`.

The demo's `PatrolActor` (`gdscript/npc/patrol_actor.tscn`) wraps this controller with a switchable model, overhead
label, and look-at-blocker reaction (turning smoothly toward `get_blocker()` on `state_changed`): instance it in a level
and assign **Route** in the **Inspector** (see [Patrols](../editor_authoring.md#patrols)).

## CharacterDrive: what leads the character

`GroundCharacter` has no direct dependency on `NavigationMover`. Each physics tick, it asks its `drive` (a
`CharacterDrive`) for horizontal velocity and facing, then handles gravity, jumping, sprinting, stairs, ledge clamping,
and `move_and_slide()` itself. A drive never moves the body, allowing `ground_character` to run without `click_to_move`
or with any custom controller.

The built-in drive is `NavigationMoverDrive` (`addons/iso_orbit/adapter_click_to_move_to_ground_character/`): place it
under `GroundCharacter` alongside `NavigationMover` and point its `mover` property to that mover. Player input and AI
continue commanding `NavigationMover` directly. `NavigationMoverDrive` forwards velocity, facing, and commands to
`GroundCharacter`, synchronizes `mover.sprinting`, and supplies run/sprint speed caps for animation blends. Missing or
misplaced `mover` links display a configuration warning in the **Scene** dock.

A custom drive (such as a vehicle, rail, or bespoke AI steering) extends `CharacterDrive` and implements:

| Method | Contract expected by `GroundCharacter` |
|---|---|
| `compute_velocity(delta)` | Called once per physics tick before motion: returns desired horizontal velocity (m/s) |
| `get_facing()` | Desired model facing direction (unit horizontal vector) |
| `is_moving()` | Whether the character is actively commanded to move (sprinting engages only when `true`) |
| `set_sprinting(sprinting)` | Apply the character's sprint decision (decided by `GroundCharacter` from request, `can_sprint`, and stamina) |
| `get_run_speed()`, `get_sprint_speed()` | Reference run and sprint speeds (m/s) mapping to `1` and `2` in `get_locomotion_blend()` |
| `stop()` | Smooth stop in place (for example, when network input stalls) |
| `reset(facing)` | Immediate stop and heading/facing reset (part of `teleport()`, not emitted as a command) |
| `get_commands()`, `apply_command(command, first, second)` | Command arity map (0, 1, or 2 vectors per command) matching `command_given`; replay a command |
| `create_state()`, `capture_state(into)`, `restore_state(from)`, `notify_replayed(before)` | Snapshot and signal reconciliation through a custom `CharacterDriveState` (see [Driving from outside and replays](#driving-from-outside-and-replays)) |
| `set_replaying(replaying)` | Suppress intermediate signals on the drive and its underlying components during rollback replay |

See `tests/drive_checks.gd` for a minimal custom `CharacterDrive` example with full snapshot state.

## GroundCharacter

The single node that moves the character body. Each physics tick it updates sprint state, reads horizontal velocity
from `drive`, applies jump and gravity (or `FallSettings`), lets `LedgeGuard` constrain horizontal velocity, executes
`move_and_slide()` with stair step-up before and step-down after, updates visual rotation toward `drive.get_facing()`,
and emits state signals.

In the **Inspector**, properties are organized into top-level references followed by groups **Ground**, **Jump and
fall**, **Sprint**, and **Steps**:

| Group | Property | Default | Meaning |
|---|---|---|---|
| | `drive` | — | Required `CharacterDrive` (usually `NavigationMoverDrive` beside `NavigationMover`). Pre-2.0 scenes referencing the removed `mover` property log a runtime error and show an editor warning |
| | `visual` | — | Model container rotated relative to the body toward `drive.get_facing()` (front is −Z) |
| | `visual_turn_speed` | 1080°/s | Visual turning speed |
| | `simulation_mode` | `AUTOMATIC` | Who advances ticks: `AUTOMATIC`, `MANUAL` (`simulate()`), or `REPLICA` (`show_state()`). See [Driving from outside and replays](#driving-from-outside-and-replays) |
| **Ground** | `max_step_height` | 0.3 m | Maximum step climbed without jumping and descended without leaving the ground (`0` disables stepping) |
| **Ground** | `ledge_guard` | — | Optional `LedgeGuard` child; without it, the character can walk off any drop |
| **Jump and fall** | `can_jump` | `true` | Allows jumping; when `false`, `jump()` does nothing |
| **Jump and fall** | `jump_height` | 1 m | Apex foot height above takeoff |
| **Jump and fall** | `coyote_time` | 0.1 s | Grace period for jumping after stepping off an edge |
| **Jump and fall** | `jump_buffer_time` | 0.12 s | Grace period for queuing a jump pressed just before landing |
| **Jump and fall** | `gravity_scale` | `3` | Gravity multiplier on jump ascent, and on descent unless overridden by `fall` (prevents floaty falls at RPG running speeds: a 1.6 m drop takes 0.33 s instead of 0.57 s) |
| **Jump and fall** | `fall` | — | Optional `FallSettings` shaping downward acceleration and max speed (see [The fall](#the-fall)) |
| **Jump and fall** | `landing_min_speed` | 2.5 m/s | Minimum downward speed to emit `landed` (slower contacts emit `touched_floor` only) |
| **Sprint** | `can_sprint` | `true` | Allows sprinting; turning it off mid-sprint brakes smoothly back to run speed |
| **Sprint** | `stamina` | — | Optional `Stamina`; without it, sprinting never exhausts |
| **Sprint** | `sprint_tires` | `true` | Whether sprinting consumes stamina |
| **Sprint** | `sprint_duration` | 5 s | Seconds a full stamina bar lasts (spends `max_value / sprint_duration` per second) |
| **Steps** | `steps_enabled` | `true` | Enables `stepped` signals and gait cycle tracking (turn off for legless characters) |
| **Steps** | `stride_length` | 1.5 m | Ground distance between consecutive footsteps |
| **Steps** | `first_step_distance` | 0.3 m | Ground distance from rest to the first footstep |

The maximum walkable slope is `CharacterBody3D.floor_max_angle` (**Inspector → CharacterBody3D → Floor → Max Angle**,
45° by default). Steeper surfaces act as walls for movement, stairs, and `LedgeGuard` alike. `up_direction` must remain
`Vector3.UP` (+Y).

When resizing the capsule or changing level stairs, tune these four settings together: keep `max_step_height` at least
as tall as your stairs, `LedgeGuard.max_drop` at least as high as `max_step_height`, `NavigationMesh` **Agents → Max
Climb** matched to traversable stair height (then rebake), and `floor_snap_length` shorter than `max_step_height` if
you want `stair_taken` events when stepping down. The demo uses a 1.8 m × 0.35 m radius capsule, 0.3 m
`max_step_height`, 0.5 m `LedgeGuard.max_drop`, and a `NavigationMesh` with 0.3 m **Max Climb** and 0.025 m **Cell
Height** (see [Physics layers and navigation](world-and-navigation.md#physics-layers-and-navigation)).

The body may start rotated in a level (for example, an NPC placed in the editor or a rotated `PlayableHero`):
`GroundCharacter` rotates only `visual` relative to the body and takes its initial heading from the body's −Z axis.
Later, `teleport(position, facing)` or `NavigationMover.face()` updates facing.

Auxiliary components can temporarily suppress footsteps without mutating `steps_enabled` via
`set_steps_suppressed(self, true)` and release suppression with `false` (used by `CharacterHover` while floating).
Steps count only when `steps_enabled` is `true` and no component holds a suppression (`is_counting_steps()`). Freed
components release their suppression automatically by the next tick. Fall overrides follow the same ownership model
(see [The fall](#the-fall)).

Setup mistakes print warnings on tree entry and are available from `get_setup_warnings()`: `ledge_guard` not a child of
the body, `LedgeGuard.max_drop < max_step_height`, `floor_snap_length >= max_step_height`, `can_jump` enabled with zero
`jump_height` or `gravity_scale`, `fall.max_speed < landing_min_speed`, or non-+Y `up_direction`. Missing `drive` or
misconfigured `NavigationMoverDrive` also shows a live configuration warning in the **Scene** dock.

Set `sprint_requested = true` to request sprinting and call `jump()` to jump (`CharacterActionInput` does this for the
player; AI can call the same API).

`teleport(position, facing)` relocates the character instantaneously (such as to a spawn point or another level): it
resets its drive (`CharacterDrive.reset()`; for a `NavigationMoverDrive`, `NavigationMover.reset()`), resets
`LedgeGuard`, zeroes velocity/acceleration/turn rate, resets physics interpolation (snapping `CharacterHover` too),
clears buffered jumps, and turns both character and `visual` immediately if `facing` is given. Stamina and grounded
state are preserved, so target positions should sit on the ground. Finally, `teleported` fires so cameras and trails
snap to the new place. A teleport is not emitted through `command_given`: in a network game, for example, the server
puts characters where they belong and the players' games follow it.

Because Godot's physics server updates kinematic body positions on the next physics step, physics queries find a
teleported body at its prior position until that step. Place newly spawned characters at their target position before
adding them to the scene tree instead of teleporting after entry. Several characters teleported in one frame do not
see one another in physics queries until that step either.

`GroundCharacter.teleport()` does not alter player input or camera state. For the player hero, call
`PlayableHero.teleport()` or `PlayableHero.place_at()` (see [The playable hero](levels.md#the-playable-hero)), which
also cancel active mouse input and snap the camera. When calling `GroundCharacter.teleport()` directly, call
`PointClickMoveInput.cancel()` first and connect `teleported` to `OrbitCameraRig.snap()`.

While `Engine.time_scale` is `0`, physics ticks continue with `delta = 0`, and the character freezes: position,
`get_move_velocity()`, state, gait phase, `CharacterHover`, and `HandSway` hold their values while acceleration and turn
rate report `0`. When time resumes, everything continues from the same values. Input arriving while frozen still
reaches the character (sprint requests and ground jumps fire); set `PlayableHero.controls_enabled = false` if input
should be blocked while paused.

### What the character reports

Animations, VFX, audio, and UI do not need to infer character state from raw velocity. Discrete events arrive as
signals; continuous values are read through query methods each frame or physics tick.

| Signal | When it fires |
|---|---|
| `state_changed(state, previous)` | `get_state()` changed. Emitted at the end of the physics tick, after all other signals of that tick |
| `stepped(sprinting)` | A foot touched the ground (`get_step_foot()` tells which): once every `stride_length` traveled on the ground, with the first step at `first_step_distance` from rest. Steps track distance rather than time: about 3.7 steps/s while running, 5.5 steps/s while sprinting, and none while blocked by a wall or airborne |
| `jumped` | The character pushed off the ground; `left_floor` fires later in the same tick |
| `left_floor` | The character became airborne after a jump or walking off an edge. Stepping down a stair within `max_step_height` does not fire it |
| `touched_floor(fall_speed)` | The character returned to the ground after any airborne interval (one per `left_floor`); `fall_speed` is the downward speed at contact, m/s |
| `landed(impact_speed)` | A `touched_floor` event at `landing_min_speed` or faster: a hard landing rather than a small bump |
| `sprint_changed(sprinting)` | Sprinting started (`true`) or stopped (`false`) |
| `stair_taken(height)` | The character stepped onto a stair: `height` is the floor-to-floor change in meters (positive up, negative down; ±0.2 m in the demo), emitted at tick end before `state_changed`. Steps low enough for the capsule bottom to roll over (`radius × (1 − cos floor_max_angle)`, 0.1 m here) or for `floor_snap_length` to step down do not emit it |
| `teleported` | Emitted at the end of `teleport()` so followers (cameras, trails) snap to the new position instead of interpolating across the map |
| `command_given(command, first, second)` | A command was issued: `jump()`, or a drive command (`CharacterDrive.command_given`, forwarding `NavigationMover` commands through `NavigationMoverDrive`), carrying its name and up to two vectors (see [Driving from outside and replays](#driving-from-outside-and-replays)) |

| State (`GroundCharacter.State`) | Meaning |
|---|---|
| `IDLE` | On the ground and moving slower than `IDLE_SPEED` (0.1 m/s), including when pushing into a wall |
| `RUNNING` | On the ground, moving at or above `IDLE_SPEED`, not sprinting |
| `SPRINTING` | On the ground and sprinting |
| `JUMPING` | Airborne after a jump while moving upward, up to the apex |
| `FALLING` | Airborne and moving downward, either after a jump apex or off an edge |

| Query | Returns |
|---|---|
| `get_state()` | Current `GroundCharacter.State` value |
| `get_move_velocity()`, `get_move_speed()` | Actual horizontal velocity and speed (m/s) covered by the body. Unlike `CharacterBody3D.get_real_velocity()`, includes stair-up movement and preserves its last value when `Engine.time_scale` is `0` |
| `get_locomotion_blend()` | Normalized 1D animation blend: `0` standing (below `IDLE_SPEED`), `1` at base run speed, `2` at full sprint speed, regardless of tuned speed values |
| `get_local_movement()` | 2D animation blend in the model's local horizontal plane: `x` right (negative left), `y` forward (negative backward), vector length equals `get_locomotion_blend()`. Examples: run `(0, 1)`, sprint `(0, 2)`, sidestep right `(1, 0)`, sidestep left `(−1, 0)`, forward-left `(−0.71, 0.71)`, backing up `(0, −0.7)` |
| `get_local_acceleration()` | Horizontal acceleration, braking, and turning inertia (m/s²) in the same local axes (`y > 0` accelerating, `y < 0` braking, `x < 0` turning left). Computed from the driven velocity, so stair steps do not spike it and wall collisions do not pollute it |
| `get_turn_rate()` | Model angular turn speed (rad/s): positive turning left, negative turning right |
| `get_air_time()` | Seconds spent airborne; `0` while on the ground |
| `get_step_phase()` | Cumulative step count as a float: whole numbers occur on each step; the fractional part grows linearly with distance between steps |
| `get_gait_cycle()` | Two-step locomotion cycle in `[0, 1)`: `0` when the left foot touches down, `0.5` when the right foot touches down |
| `get_step_foot()` | Foot of the most recent step: `Foot.LEFT` or `Foot.RIGHT` (alternates, including across stops) |
| `is_sprinting()`, `is_exhausted()`, `get_jump_speed()` | Whether sprinting is active; whether stamina is exhausted; the upward take-off speed of a jump (m/s) |
| `is_on_ground()` | Grounded state from the last physics tick, or the replicated ground flag on a network replica (`SimulationMode.REPLICA`). Prefer this over `is_on_floor()` in visuals, audio, and UI so they work on replicas too |
| `get_ground_normal()`, `get_ground_angle()` | Surface normal (`Vector3.ZERO` when airborne) and slope angle in radians (`0` on level ground or airborne) beneath the feet. Works on both simulated characters and network replicas |
| `get_ground_height(point, above, below)` | Height (m) along `up_direction` of standable ground under `point`, using one ray from `above` m above `point` to `below` m below it against the body's collision mask. Returns `NAN` if no standable ground is hit or the ray starts inside geometry |
| `get_ground_surface(point, above, below)` | Same raycast as `get_ground_height()`, returning a `GroundSurface` (`position`, `height`, `normal`, `collider`, `get_slope_angle()`) or `null` |
| `is_counting_steps()` | `true` when `steps_enabled` is `true` and no component currently suppresses steps |
| `get_fall_settings()` | Active `FallSettings`: highest-priority override (most recent on tie), else `fall`, or `null` for uncapped `gravity_scale` |

Which API to use for common tasks:

- **Locomotion animation blends:** Pass `get_locomotion_blend()` to a `BlendSpace1D` (points at `0`, `1`, `2`), or
  `get_local_movement()` to a `BlendSpace2D` when supporting sidesteps and backing up.
- **Speed-driven VFX and audio:** Use `get_move_velocity()` instead of `CharacterBody3D.get_real_velocity()`.
  `get_real_velocity()` dips on every step-up (where `GroundCharacter` repositions the body outside `move_and_slide()`)
  and becomes `NAN` (`0 / 0`) when `Engine.time_scale` is `0`.
- **Secondary inertia** (held items, leaning models, capes): Read `get_local_acceleration()`.
- **Turn lean and turn-in-place:** Read `get_turn_rate()`. Because it is an angular velocity rather than an angle, it
  changes from tick to tick during a turn and drops to `0` once facing catches up—smooth it before driving a pose.
- **Short drop vs. full fall:** Read `get_air_time()` to skip fall animations during brief ledges or scale landing
  intensity with fall duration.
- **`touched_floor` vs. `landed`:** Always exit airborne animation states on `touched_floor` (guaranteed for every
  `left_floor`); reserve `landed` for heavy impacts such as landing audio, camera shake, or crouch recovery.
- **Footprints, dust, and per-foot audio:** Check `get_step_foot()` inside a `stepped` handler.
- **Footstep materials, slope alignment, and foot IK:** Use `get_ground_normal()`, `get_ground_angle()`, or
  `get_ground_surface()` (which also returns the hit `collider` and works identically on network replicas).
- **Stair audio or step-up accents:** Connect to `stair_taken(height)`. Do not use it to smooth the climb—the body is
  already on the stair when the signal fires.

When steps are disabled or suppressed (`is_counting_steps()` returns `false`), `stepped` does not fire and
`get_step_phase()`, `get_gait_cycle()`, and `get_step_foot()` stay frozen at their last values; leg animations should
not track them in that state. Running, jumping, and stair climbing continue unchanged.

`HandSway` drives staff motion from `get_step_phase()`; skeletal animations can follow the same pattern. The standard
way to drive an `AnimationTree` is to update blend parameters from queries every frame and trigger state transitions
from signals:

```gdscript
@export var character: GroundCharacter
@export var tree: AnimationTree


func _ready() -> void:
	character.state_changed.connect(_on_state_changed)
	character.landed.connect(func(_speed: float) -> void:
		tree.set("parameters/land/request", AnimationNodeOneShot.ONE_SHOT_REQUEST_FIRE))


func _process(_delta: float) -> void:
	# A BlendSpace1D with idle at 0, run at 1 and sprint at 2; for sidesteps, a BlendSpace2D and get_local_movement().
	tree.set("parameters/ground/blend_position", character.get_locomotion_blend())


func _on_state_changed(state: GroundCharacter.State, _previous: GroundCharacter.State) -> void:
	var in_air := state == GroundCharacter.State.JUMPING or state == GroundCharacter.State.FALLING
	var playback: AnimationNodeStateMachinePlayback = tree.get("parameters/playback")
	playback.travel("air" if in_air else "ground")
```

To prevent foot sliding, drive the run cycle by distance instead of elapsed time: seek the animation to
`get_gait_cycle()` multiplied by clip length (via a `TimeSeek` node in `AnimationTree`, or a paused `AnimationPlayer`
updated with `seek()`). Author the loop so the left foot plants at time `0`.

### CharacterMonitor: the state as text

A `Label` that displays a `GroundCharacter`'s live queries and recent signals for animation tuning or debugging.
Because it reads only the public signals and queries above (including `get_ground_angle()` so slope readouts work on
network replicas), its script also serves as a working integration example. Reassigning `character` at runtime
disconnects the previous character, clears the event log, and connects to the new one. The demo shows the same state
with a debug panel instead (`DebugPanels/Dock/CharacterState`, fed by `get_debug_facts()` and `get_debug_log()`),
toggled via **Settings (F10) → Interface → Character state and events**; the network demo points it at the watched
player when Tab cycles them.

```
Running
Speed 5.5 m/s · blend 1.00
Forward +1.00 · right +0.00
Turning +0°/s
On the ground · slope 0°
Step 38 · left foot · cycle 0.03
Stamina 100%

11.83 s  Jumping → Falling
12.08 s  touched the ground at 7.8 m/s
12.08 s  landing at 7.8 m/s
12.08 s  Falling → Running
12.35 s  step, right foot
12.62 s  step, left foot
```

Line by line:

1. Current state from `get_state()`.
2. Actual horizontal speed (`get_move_speed()`) and 1D blend (`get_locomotion_blend()`).
3. Local movement (`get_local_movement()`): forward `+1.00` is a full run, `−0.70` backing up; right `−1.00` is a left
   sidestep.
4. Model turn rate (`get_turn_rate()`) in degrees per second (positive left); drops back to `0` once aligned.
5. Grounded status with slope angle (`get_ground_angle()`), or airborne time and vertical speed.
6. Step count, last foot (`get_step_foot()`), and gait cycle (`get_gait_cycle()`), or "No steps" when suppressed.
7. Stamina percentage, plus "exhausted" while sprint is locked out.

Below the state lines, the latest events appear oldest-first with elapsed timestamps. While visible, the label rebuilds
its text every frame; while hidden, it skips text formatting but continues buffering events (and printing them when
`log_events` is `true`).

| Property | Default | Meaning |
|---|---|---|
| `character` | — | `GroundCharacter` to monitor (defaults to parent if unset; safe to reassign at runtime) |
| `history_size` | `6` | Number of recent events displayed below state lines (`0` hides the log) |
| `log_events` | `false` | Also print every event to **Output** with timestamp and character name |
| `include_steps` | `true` | Include high-frequency `stepped` and `stair_taken` events |

Methods: `get_text_now()`, `get_state_lines()`, `get_event_lines()`, `get_state_name(state, translated)`. On-screen
strings pass through `tr()` for localization; **Output** logs remain in English.

### Stairs and slopes

**Slopes** are handled natively by `move_and_slide()`: the body climbs surfaces up to `floor_max_angle` and stops
against steeper walls. With `floor_constant_speed` enabled (as in the demo), running speed stays constant on ramps.

**Stairs:** A capsule naturally rolls onto ledges only up to `radius × (1 − cos floor_max_angle)` (0.1 m for a 0.35 m
capsule). Higher steps up to `max_step_height` are handled explicitly:

- **Step up:** When horizontal movement (probed 5 cm ahead) meets a wall too steep to walk, `GroundCharacter` tests a
  step: lifts up to `max_step_height` (clamped by any ceiling), shifts forward by the tick's motion, and snaps down
  onto a walkable surface. A ray verifies that the landing height is at most `max_step_height` above the feet, so a
  0.4 m block or steep slope is rejected. The body moves onto the stair before `move_and_slide()` settles it.
- **Step down:** If grounded before the tick and airborne after it without jumping, a downward check snaps the body
  onto standable ground within `max_step_height`, avoiding `left_floor` and falling.
- Each handled step emits `stair_taken(height)` with the floor-to-floor difference (+0.2 m up, −0.2 m down on the demo's
  stairs).
- Because a round capsule bottom contacts a stair edge at an unwalkable angle slightly before clearing it, step-up
  probes forward in 2 cm increments, placing the body a few centimeters past the nominal tick distance.

Each stair takes roughly one physics tick to clear the edge, briefly dipping `get_move_speed()` to ~70% (`HandSway` is
unaffected because it reads `get_local_acceleration()`). For long staircases, an invisible ramp collider gives the
smoothest motion.

Physically, the body steps up immediately (~0.1 m on the contact tick and the rest over the next two or three ticks on
a 0.2 m stair). Physics interpolation spreads this over frames, leaving a brief vertical step on screen;
`CharacterHover` glides the model smoothly over stairs, and `OrbitCameraRig.height_follow_time` (0.15 s in the demo;
see [Camera properties](camera.md#properties)) smooths vertical camera movement.

Keep the navigation mesh aligned with walkable step heights: in the demo, **Agents → Max Climb** is 0.3 m, matching
`max_step_height` (see [Physics layers and navigation](world-and-navigation.md#physics-layers-and-navigation)).

### The jump

Take-off speed is `v = √(2·g·h)`. On the take-off tick (including coyote-time jumps), the body receives `v − g·dt/2`
with no additional gravity applied during that tick, placing every subsequent tick on the exact parabola and
making apex height independent of physics tick rate (plain `v` would overshoot by `v·dt/2`, reaching 1.064 m instead of
1 m at 60 Hz). In the demo, a 1 m jump lasts 0.52 s at `gravity_scale = 3`.

While airborne, horizontal steering continues normally. `LedgeGuard` never blocks jumps—jumping off an edge is treated
as intentional.

### The fall

Downward motion after a jump apex or off a ledge follows a `FallSettings` resource—either `GroundCharacter.fall` or an
active component override. Jump ascent always uses `gravity_scale`, so `jump_height` stays constant regardless of fall
settings. Without `FallSettings`, gravity scales uniformly by `gravity_scale` with no speed limit. With `FallSettings`,
horizontal area gravity still applies normally, and upward gravity (such as an updraft) is left unmodified.

| Property | Default | Meaning |
|---|---|---|
| `gravity_scale` | `0` | Downward gravity multiplier (lower values descend more slowly than jump ascent). `0` inherits the character's `gravity_scale` |
| `max_speed` | 0 m/s | Terminal downward speed (`0` removes the cap) |
| `braking_time` | 0.3 s | Time to shed 95% of excess downward speed above `max_speed` when thrown downward or activated mid-fall (`0` clamps immediately) |

Components override `fall` temporarily via `set_fall_override(self, settings, priority)` and release it by passing
`null`. Among multiple overrides, highest priority wins (`0` default), breaking ties in favor of the most recently
registered source (updating a source's settings or priority keeps its registration order). The character's own `fall`
property is never modified and returns automatically once overrides release (or when a source object is freed).
`get_fall_settings()` returns the currently active `FallSettings`. `CharacterHover` registers its `fall` override at
priority `0` on each rise (see [CharacterHover: The fall](characters.md#the-fall)), so a gameplay spell registered at
priority `1` always takes precedence.

`touched_floor` and `landed` report downward speed at impact. When `max_speed < landing_min_speed`, normal jumps emit
only `touched_floor` (`landed` fires only if the character hits the ground before braking below `landing_min_speed`).
Setting `fall.max_speed < landing_min_speed` on the character itself logs a setup warning, whereas `CharacterHover`
uses it intentionally in the demo for soft floating touchdowns. A `max_speed` equal to `landing_min_speed` triggers
`landed`.

The demo's hero leaves `fall` unset; its `CharacterHover` assigns `gdscript/player/player_floating_fall.tres`
(`gravity_scale = 0.5`, `max_speed = 2 m/s`), extending a 1 m jump to 0.95 s airtime with a soft 2 m/s touchdown instead
of 0.52 s and 7.8 m/s. Custom bodies can call `FallSettings.get_next_speed(speed, acceleration, delta)` and
`get_gravity_scale(own)` directly.

## Sprint and stamina

While `sprint_requested` is `true` and the character is actively commanded to move (via click, hold, LMB + RMB, or
RMB + WASD), speed multiplies by `sprint_speed_multiplier` and `Stamina` drains. Standing still with Shift held spends
no stamina. When stamina hits `0`, the character becomes exhausted and drops to base speed until stamina recovers to
`recover_ratio`, at which point sprinting resumes automatically if Shift is still held.

`Stamina` is decoupled from `GroundCharacter`:

| Property | Default | Meaning |
|---|---|---|
| `max_value` | `100` | Full stamina pool |
| `recovery_rate` | 12.5 / s | Refills from empty to full in 8 s |
| `recovery_delay` | 1 s | Delay after spending before recovery starts |
| `recover_ratio` | `0.3` | Recovery threshold to clear exhaustion (1 s delay + 2.4 s recovery) |

Methods: `spend(amount)`, `can_spend()`, `get_ratio()`, `is_exhausted()`, `refill()`. Signals: `changed(ratio)`,
`exhausted_changed(exhausted)` (consumed by `StaminaBar` in the HUD).

By default, `Stamina` recovers inside its own `_physics_process()` (`recovers_by_itself = true`). A `GroundCharacter`
in `SimulationMode.MANUAL` disables that flag and calls `Stamina.advance(delta)` at the end of `simulate()`, ensuring
rollback ticks recover stamina deterministically. `capture_state(into)`, `restore_state(from)`, and
`notify_replayed(before)` snapshot and reconcile stamina via `StaminaState`.

## LedgeGuard

Prevents a grounded character from walking off drops deeper than `max_drop`. `GroundCharacter` calls
`constrain(velocity, delta)` before `move_and_slide()`. If the tick's horizontal motion would leave the character over
a drop, `LedgeGuard` rotates the velocity toward the nearest safe direction along the edge and scales it by the cosine
of the turn angle (matching wall sliding). Running straight at a cliff stops the character.

| Property | Default | Meaning |
|---|---|---|
| `enabled` | `true` | Enable ledge protection (disabling immediately clears any active constraint) |
| `max_drop` | 0.5 m | Drops deeper than this are blocked; shallower drops may be crossed (only drops within `GroundCharacter.max_step_height` step down without falling) |
| `edge_margin` | 0.15 m | Minimum horizontal clearance kept between character center and edge |
| `margin_probes` | `6` | Probe rays spaced evenly around the `edge_margin` circle |
| `probe_height` | 0.5 m | Ray start height above feet to detect upward ramps or steps |
| `floor_mask` | `0` | Physics layers counted as ground (`0` inherits the body's `collision_mask`) |
| `slide_iterations` | `6` | Bisection steps refining the slide angle (`6` yields ~1.4° precision) |

Signals and methods on `LedgeGuard`:

- `constraining_changed(constraining)`: emitted when the guard begins (`true`) or stops (`false`) blocking or sliding
  the character along a ledge—useful for teeter/balance animations, edge-brace effects, or HUD warnings.
- `is_constraining()`: returns `true` if the guard blocked or slid horizontal motion in its last tick.
- `reset()`: clears an active constraint, with `constraining_changed(false)` if `true` was reported (called
  automatically by `GroundCharacter` on jump takeoff, `teleport()`, and `show_state()` on a network replica).
- `notify_restored()`, `set_replaying(replaying)`, `notify_replayed()`: called by `GroundCharacter` around state
  restores and replays. After `restore_state()` the guard forgets its last result without a signal, since nothing
  happened, and `is_constraining()` returns `false` until the guard runs again. During a replay the signal is held
  back; afterwards, and on the next tick after a restore, it comes only if the result differs from what listeners heard
  last.

Raycast cost is 7 rays per tick on open ground and up to 98 at a cliff edge; zero while airborne. Standable surfaces
must be no steeper than `floor_max_angle + GroundCharacter.FLOOR_ANGLE_MARGIN`. Setting bits in `floor_mask` that are
absent from the body's `collision_mask` triggers a setup warning because the guard would treat non-solid surfaces as
safe ground.

## Driving from outside and replays

An external controller—such as an input replay recorder or a client-side prediction network layer—can advance a
`GroundCharacter` one physics tick at a time and rewind it to an earlier snapshot. `GroundCharacter.simulation_mode`
selects who drives the physics tick:

| Mode (`GroundCharacter.SimulationMode`) | Who advances the tick | Typical use |
|---|---|---|
| `AUTOMATIC` | `GroundCharacter._physics_process()` | Single-player games; server-side NPCs |
| `MANUAL` | External caller via `simulate(delta)` (once per tick, or multiple times in one tick during rollback replay) | Recorded input replays; predicted player characters on both client and server |
| `REPLICA` | External caller displays received snapshots via `show_state(state, delta, snap)` | Network replicas of characters simulated on another peer |

- **Commands.** Every character command is emitted through `command_given(command, first, second)` with its name and up
  to two `Vector3` arguments: `jump()`, plus the active drive's commands (`move_to()`, `steer()`, `stop()`, `halt()`,
  and `face()` when using `NavigationMoverDrive`). `get_commands()` returns the supported commands and their vector
  arities, and `apply_command(command, first, second)` replays one. Recording each tick's commands alongside
  `sprint_requested` is enough to reproduce the simulation. `jump()` is emitted even when `can_jump` is `false`:
  commands record player intent, and `GroundCharacter` decides whether to execute it. `teleport()` and
  `CharacterDrive.reset()` are state resets, not commands.
- **State snapshots.** Call `create_state()` once per slot to allocate a reusable `CharacterState` matched to the
  character's drive and `Stamina`. `capture_state(into)` copies all tick-mutable data into `into`: body transform,
  velocity, floor contact, jump and fall timers, step phase, visual yaw, `State`, `sprint_requested`, active sprint,
  cumulative counters (jumps, landings, stairs, teleports), drive state (`MoverState` including path for
  `NavigationMoverDrive`), `StaminaState`, and tick component states (such as `CharacterHover`'s rise progress).
  `restore_state(from)` restores all of these without moving the body or emitting signals. It also restores the
  relative activation order of live fall overrides after tick components re-register, so equal-priority overrides
  resolve identically; overrides activated after the snapshot stay newer, and freed overrides are not resurrected. A
  `MoverState` marked `path_dirty` rebuilds its path on the next tick.
- **Binary serialization.** `CharacterState.write(buffer, part)` and `read(buffer, part)` serialize snapshots through a
  `StreamPeerBuffer` in three slices (`CharacterState.Part`):
  - `FULL`: complete local snapshot including the navigation path and live fall-override instance IDs (stored as IDs
    without retaining object references), intended for local rollback replays.
  - `OWNER`: authoritative server correction sent to the owning player, preserving the client's local drive data and
    fall-override instance IDs (and reusing the client's existing path while the destination matches). Network slices
    never send or compare remote instance IDs.
  - `VISIBLE`: minimal presentation snapshot consumed by a network replica.

  `read()` rejects truncated buffers, non-finite floats, and paths longer than 1024 points by returning `false`;
  because a failed read leaves the target partially written, read into a scratch `CharacterState`.
  `differs_from(other, position_tolerance)` checks whether prediction reconciliation is needed by comparing position,
  velocity, floor contact, state, sprint, jump and teleport counters, destination, and stamina. For performance,
  `MoverState.path` shares its array reference with `NavigationMover`—always assign a new array rather than mutating
  `path` in place.
- **Tick components.** Any auxiliary component that influences a physics tick—such as `CharacterHover` applying a fall
  override and suppressing steps—registers a `CharacterTickComponent` via `add_tick_component(component)` (for example,
  in `_ready()`). `GroundCharacter` steps registered components at the end of every `simulate()` and `show_state()`
  call, forwards `teleport()` to them (allowing `CharacterHover` to skip its rise animation), defers their signals
  during replay, and stores each component's `CharacterComponentState` in `CharacterState.components`. After a
  rollback replay, a teleport emits only `teleported`, because the restored snapshot already includes component effects.
  Snapshots allocated before a component was registered receive its slot on the next `capture_state()`. Without tick
  components, rollback ticks would read the component's post-rollback state (for instance, an override toggled during
  the correction window would trigger cascading mispredictions).
- **Signal reconciliation after replay.** Wrap rollback ticks between `set_replaying(true)` and `set_replaying(false)`
  so `GroundCharacter`, its drive, `NavigationMover`, `Stamina`, `LedgeGuard`, and tick components suppress
  intermediate signals. Then call `notify_replayed(before)` with the snapshot captured before the rollback to emit net
  state differences: sprint, destination changes, arrival or cancellation, path updates, stamina, ledge constraint, and
  `state_changed`. Ground contact is reconciled as a pair—grounded before and airborne after emits `jumped` (if the
  jump counter increased) plus `left_floor`; airborne before and grounded after emits `touched_floor` plus `landed` (if
  the landing counter increased)—keeping every `left_floor` paired with `touched_floor`. Steps are not re-emitted
  because they already fired on the original ticks. If the teleport counter increased, physics interpolation resets and
  `teleported` fires.
- **Network replicas (`REPLICA`).** A `VISIBLE` snapshot carries everything a remote replica needs: position, actual
  horizontal and vertical velocity, model facing, grounded state, fall speed, sprint, `State`, and counters for jumps,
  landings (with last impact speed), stairs (with last height), and teleports. Call `show_state(state, delta, snap)`
  every physics tick to drive a `REPLICA` character. `CharacterState.interpolate(older, newer, weight)` blends two
  `VISIBLE` snapshots (holding `older` across a teleport), and `extrapolate(from, seconds)` projects briefly along the
  ground. The replica emits the same presentation signals as a simulated character—sprint, jump, floor contact,
  landing, stair, distance-based footsteps, model turning, and `state_changed`—and supports the same queries (speed,
  blends, local movement and acceleration, step phase, and ground normal/slope). Because discrete events use monotonic
  counters, none are missed if an individual server tick is skipped. Passing `snap = true` or receiving an increased
  teleport counter snaps the replica, resets physics interpolation, and snaps `CharacterHover`.
- **Ground and stamina rules.** Visual and debug components (`CharacterHover`, `HandSway`, `CharacterMonitor`) query
  `is_on_ground()` and `get_ground_angle()` rather than `is_on_floor()`, because a `REPLICA` body is positioned directly
  instead of calling `move_and_slide()`. In `MANUAL` mode, `GroundCharacter` disables `Stamina`'s own physics loop and
  calls `Stamina.advance(delta)` at the end of `simulate()`, ensuring rollback ticks recover stamina deterministically.

Simulation is deterministic: given the same starting `CharacterState`, commands, and `sprint_requested`, `simulate()`
produces identical ticks. In `tests/replay_checks.gd`, an externally driven hero matches an `AUTOMATIC` hero over 220
ticks with stairs, sprinting, and jumping; rolling back and replaying reproduces every subsequent snapshot and path
within 0.1 mm. Serialization round-trips all fields, preserves the owning client's path on `OWNER` updates, rejects
corrupted buffers, and drives a `REPLICA` with identical jumps, landings, stairs, sprints, states, and teleports (with
footstep counts differing by at most 1).

## Measured behavior

The headless scene suites (`tests/movement_checks.gd`, `tests/character_actions_checks.gd`, and
`tests/character_state_checks.gd`) verify the shipped hero at 60 physics ticks per second:

- At default 5.5 m/s speed and 0.18 s acceleration, the hero reaches 95% speed in 0.18 s and brakes from 95% in ~0.20 s.
  Retargeting while braking preserves speed, and clicking behind turns through a smooth arc.
- Sprinting reaches 8.25 m/s; stamina exhausts, recovers past `recover_ratio`, and resumes sprinting while Shift stays
  held.
- A 1 m jump reaches 1.000 m apex with ~0.52 s airtime; both jump buffering and coyote time trigger reliably.
- The demo's 0.2 m stairs are climbed and descended without leaving the ground, emitting `stair_taken` for every step.
  A 0.4 m block and a 50° slope block forward movement. `LedgeGuard` stops direct runs off the platform edge and slides
  angled runs along it while reporting `constraining_changed`.
- With `CharacterHover`'s 0.5 fall gravity and 2 m/s terminal speed, apex stays 1 m while touchdown slows to 2 m/s
  (below the 2.5 m/s `landing_min_speed` threshold). Re-verify whenever you change capsule dimensions, colliders,
  navigation mesh settings, or tuning resources.

---

*This page matches Iso & Orbit 2.0.0.*
