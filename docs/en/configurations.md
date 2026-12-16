# Configuring the playable hero

[← Documentation index](index.md)

Start from `gdscript/player/playable_hero.tscn` after completing
[Transfer the demo's hero](integration.md#taking-the-demos-hero-into-your-project). The three presets below keep the
supplied capsule dimensions, `LocomotionSettings` resource, and camera collision masks intact while changing how the
player steers the hero and controls the camera.

| Setup | Best for | Main tradeoff |
|---|---|---|
| [Default: manual orbit](#default-manual-orbit) | Stable framing with both LMB click pathing and direct LMB hold steering | Player rotates the camera manually with RMB |
| [Path-guided mouse movement](#path-guided-mouse-movement) | Navigating around baked obstacles while holding LMB | Paths can switch between routes near ramps and overhangs |
| [Camera-follow exploration](#camera-follow-exploration) | Longer travel where the camera should ease behind the run | Camera rotates automatically as travel direction changes |

## Where to change a setting

Values come from three layers—confirm which one you are editing:

| Source | When it applies | Example |
|---|---|---|
| Script defaults | A newly created node with no scene override | `PointClickMoveInput.keys_with_camera` defaults to `SIDESTEP` |
| Saved scene or `.tres` resource | An instance of `playable_hero.tscn` / `player_locomotion.tres` | `playable_hero.tscn` sets `TURN` and `follow_time = 1.1 s` |
| Demo settings (`SettingsApplier`) | Startup and in-game **Settings (F10)** edits in the demo | `user://settings.cfg` can enable camera follow even when off in the scene |

In the demo, click **Settings (F10) → Reset all** before comparing presets. Menu changes persist to
`user://settings.cfg`; live edits made under **Scene → Remote** are temporary. For a standalone hero, edit your copied
scene or create an inherited scene per variant (right-click an instance in the **Scene** dock and enable **Editable
Children** when editing nested nodes). Omit `SettingsApplier` unless you want saved demo settings to override scene
properties.

Node paths below are relative to the `PlayableHero` root:

| What to tune | Node or resource |
|---|---|
| LMB click/hold, RMB + WASD, cursor | `PlayerInput` (`PointClickMoveInput`) |
| Sprint key mode and jump input | `PlayerActionInput` (`CharacterActionInput`) |
| Speed, acceleration, braking, turn rate | `Character/NavigationMover` → `settings` (`player_locomotion.tres`) |
| Bridge from mover to character | `Character/Drive` (`NavigationMoverDrive`, `mover = Character/NavigationMover`) |
| Jump, gravity, stairs, stamina usage | `Character` (`GroundCharacter`) |
| Ledge guard / stamina recovery | `Character/LedgeGuard` / `Character/Stamina` |
| RMB orbit, follow, pitch, and zoom | `CameraRig` (`OrbitCameraRig`) |
| Camera collision, pull-in, and fade | `CameraRig/CameraArm` (`CameraArm`) |
| Visual hover mode | `Character/Visual/Hover` (`CharacterHover`) |

`OrbitCameraRig` angle properties and `LocomotionSettings.turn_speed` display as **degrees in the Inspector**, while
GDScript assigns **radians** (`deg_to_rad(30.0)`). `Camera3D.fov` uses degrees in both the Inspector and code.
Downward camera pitch is negative in code, whereas **Settings (F10) → Camera → Tilt down** displays positive degrees,
and **Height** displays 0–100% (`55%` maps to `follow_zoom_level = 0.55`, not meters).

## Default: manual orbit

Matches the unmodified `playable_hero.tscn` and the demo after **Reset all**. LMB click paths around obstacles, holding
LMB steers directly, and RMB + WASD moves relative to the camera. The camera tracks the body's position without
rotating automatically.

| Part | Key values |
|---|---|
| `LocomotionSettings` | `max_speed = 5.5`, `sprint_speed_multiplier = 1.5`, `acceleration_time = 0.18`, `stop_time = 0.22`, `turn_speed = 720°/s` |
| `GroundCharacter` | `jump_height = 1.0`, `gravity_scale = 3.0`, `max_step_height = 0.3`, `sprint_tires = true`, `sprint_duration = 5.0` |
| `PointClickMoveInput` | `hold_mode = STEER`, `hold_delay = 0.2`, both key modes `TURN`, `look_around_while_held = true`, `keep_aim_on_camera_turn = true` |
| `OrbitCameraRig` | `follow_movement = false`, `follow_pitch = false`, `follow_zoom = false`, `mouse_pitch = false`, `height_follow_time = 0.15 s` |
| Initial framing | `start_yaw = 45°`, `start_zoom = 0.55`, `Camera3D.fov = 45°` |
| `CameraArm` | `keep_out_of_geometry = true`, `pull_in_on_occlusion = false`, `collision_mask` = layers 1 and 3 |

Keep `LedgeGuard.enabled = true` and `CameraArm.fade_target = Character/Visual`. `OccludedSilhouette` renders the hero
through walls, while `CameraArm` keeps the camera outside geometry—they serve separate roles.

**Verification:** LMB click beyond a wall with a route around it, hold LMB into the wall, then hold RMB during an LMB
hold to look around. Clicking should path around the wall, holding LMB should slide or stop against collision, and
looking around should hold course. Test a 0.2 m stair and a Space jump before changing locomotion values.

## Path-guided mouse movement

Start from the default preset and update these properties on `PlayerInput`:

| Property | Value | Effect |
|---|---|---|
| `hold_mode` | `FOLLOW_POINT` | Holding LMB updates a navigation destination instead of steering directly |
| `stop_on_release` | `true` | Releasing LMB brakes in place instead of finishing the path |
| `keys_with_camera` | `OFF` | Disables RMB + WASD |
| `keys_with_camera_steer` | `OFF` | Disables A / D diagonal steering during LMB + RMB |

Leave all three camera-follow switches off so camera angle remains manual. No `LocomotionSettings` changes are needed.

Short LMB clicks still finish running to their clicked point. `stop_on_release` applies to **holds only** and is set in
the **Inspector** or code (it is not exposed in the demo settings menu). Setting both key modes to `OFF` does **not**
disable LMB + RMB camera-steered running (which still moves straight without pathfinding).

Choose this preset when your levels have baked meshes without gaps and unambiguous floor raycasts. Near ramps or
overlapping platforms, raycasts can switch elevation and rebuild routes—prefer `STEER` if you want direct manual control
there.
Remember that an empty path falls back to straight movement; inspect the baked mesh if the hero walks into a wall.

**Verification:** Hold LMB on the far side of a wall, sweep the cursor to another reachable spot, and release midway:
the hero should route around the wall, retarget, and brake on release. Then make a short LMB click and verify it runs
all the way to the marker.

## Camera-follow exploration

Start from the default `STEER` and `TURN` input settings and enable these properties on `CameraRig`:

| Property | Value | Reason |
|---|---|---|
| `follow_movement` | `true` | Eases camera yaw behind LMB click and cursor-steered runs |
| `follow_time` | `1.1 s` | Tuned hero scene settling time |
| `follow_toward_camera_angle` | `30°` | Ignores runs almost straight toward the camera |
| `sharp_turn_speed` | `360°/s` | Half of `LocomotionSettings.turn_speed` (720°/s), filtering sudden reversals |
| `follow_wait_after_rotate` | `true` | Holds a manually orbited view until the hero stops or receives a new movement command |
| `follow_pitch` / `follow_pitch_angle` / `follow_pitch_time` | `true` / `−22°` / `1.1 s` | Levels pitch down to a forward-looking angle while running |
| `follow_zoom` / `follow_zoom_level` / `follow_zoom_time` | `true` / `0.55` / `1.5 s` | Returns smoothly to default zoom while running |

Yaw, pitch, and zoom follow are independent: leave `follow_zoom` off if mouse wheel zoom should stick, and leave
`follow_pitch` off if the mouse wheel should keep controlling pitch alone.

In the demo, enable **Turn the camera to follow the run**, **Align the camera tilt on the run**, and **Align the camera
height on the run** under **Settings (F10) → Camera** (their default targets match the table).

Manual RMB orbit always overrides follow, and RMB + WASD runs are never followed because RMB is held. Keep
`PlayerInput.run_requested` connected to `CameraRig.end_follow_wait` and `PlayerInput.keep_aim_on_camera_turn = true`
so post-orbit wait ends on new LMB commands and camera rotation never curves cursor steering.

**Verification:** Run across the screen, turn 90°, then reverse straight toward the camera: the 90° turn should ease
the camera behind you while the reversal should not whip it around. Orbit manually with RMB mid-run and release: your
chosen view should stay until stopping or issuing a new LMB command. Repeat beside a wall to verify `CameraArm`.

Code equivalent for a standalone hero (run in your game scene's `_ready()`):

```gdscript
extends Node3D

@onready var hero: PlayableHero = $Hero


func _ready() -> void:
    hero.place_at($Spawn, false)
    var rig := hero.camera_rig
    rig.follow_movement = true
    rig.follow_time = 1.1
    rig.follow_toward_camera_angle = deg_to_rad(30.0)
    rig.sharp_turn_speed = deg_to_rad(360.0)
    rig.follow_wait_after_rotate = true
    rig.follow_pitch = true
    rig.follow_pitch_angle = deg_to_rad(-22.0)
    rig.follow_pitch_time = 1.1
    rig.follow_zoom = true
    rig.follow_zoom_level = 0.55
    rig.follow_zoom_time = 1.5
```

In the full demo, change preferences via **Settings (F10)** or `Settings.set_value()` instead so saved settings stay in
sync.

## Optional: a floating hero

Any preset above combines with floating: enable `Character/Visual/Hover.enabled = true` in the **Inspector**, or toggle
**Settings (F10) → Character → Float above the ground** in the demo. Keep `height = 0.35 m`, `glide_time = 0.3 s`, and
`player_floating_fall.tres` (`gravity_scale = 0.5`, `max_speed = 2 m/s`).

Floating moves the visual model only—the collision body still climbs stairs, falls off drops, and respects
`LedgeGuard`. Jumps reach the same apex and descend gently at 2 m/s (below `landing_min_speed = 2.5 m/s`), suppressing
footsteps and landing audio. Check ceiling clearance because the raised model rises above the capsule. Details:
[Characters](systems/characters.md) and [Locomotion](systems/locomotion.md).

## Tuning without breaking the setup

- **Make shared resources unique before per-character edits:** In the **Inspector**, click **Make Unique** on
  `NavigationMover.settings` and save it under a new `.tres` path before editing one character; editing a shared
  resource affects every mover using it, whereas replacing `mover.settings` affects only that mover immediately.
- **Account for sprint stopping distance:** `acceleration_time` and `stop_time` apply at base speed. Because sprinting
  keeps the same braking rate, a 1.5× sprint takes 1.5× longer to stop (~0.33 s and ~1.36 m at 8.25 m/s vs. ~0.22 s and
  ~0.61 m at 5.5 m/s).
- **Keep `sharp_turn_speed` coupled to `turn_speed`:** Keep `OrbitCameraRig.sharp_turn_speed` at half of
  `LocomotionSettings.turn_speed` or lower whenever adjusting turn speed.
- **Keep body, guard, and navigation aligned:** Resizing the capsule or changing `max_step_height` / `floor_max_angle`
  requires reviewing `LedgeGuard.max_drop` and `NavigationMesh` **Agents** properties, then rebaking.
- **Change one variable at a time:** Use **Settings (F10) → Interface → Character path line** and **Character state and
  events** (plus **Debug → Visible Navigation** in the editor) to isolate routing, collision, input, and camera issues.

Full references: [Input](systems/input.md), [Locomotion](systems/locomotion.md), and [Camera](systems/camera.md).

---

*This page matches Iso & Orbit 2.0.1.*
