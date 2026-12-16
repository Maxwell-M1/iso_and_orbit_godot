# Input

[← Documentation index](../index.md)

Two nodes translate player input into movement and action commands. Neither moves the body itself.

- `PointClickMoveInput`: LMB, RMB, and RMB + WASD → `NavigationMover.move_to()`, `steer()`, and `stop()`.
- `CharacterActionInput`: Shift and Space → `GroundCharacter.sprint_requested` and `jump()`.

Both live in the playable hero scene (`gdscript/player/playable_hero.tscn`), not in `player.tscn`, so the same
character scene can be driven by AI instead. For the player-facing overview, see [Controls](../controls.md). To copy
the assembled hero into another project, follow
[Transfer the demo's hero](../integration.md#taking-the-demos-hero-into-your-project); for preset combinations, see
[Configurations](../configurations.md).

## PointClickMoveInput

| Input | Command |
|---|---|
| LMB click on the ground | `move_to(point)`: casts a physics ray from the camera against `ground_mask` |
| Hold LMB | `steer()` toward the cursor, or `move_to()` the ground point under it, depending on `hold_mode` |
| Hold RMB, then LMB (or both within `hold_delay`) | `steer()` along the camera's forward direction; A and D veer diagonally forward (`keys_with_camera_steer`) |
| Hold LMB, then RMB | No new command: LMB hold keeps steering along its aim while RMB orbits the camera (`look_around_while_held`) |
| RMB + WASD | `steer()` relative to the camera in `SIDESTEP` or `TURN` mode (`keys_with_camera`); `stop()` on release |

Command priority for each physics tick is resolved in one place (`_physics_process()`): an active LMB hold takes
precedence, otherwise RMB + WASD drives the character. As a result, releasing LMB while RMB and W are still held does
not stop the character—RMB + W takes over immediately.

Conversely, releasing RMB during an LMB + RMB run preserves the camera's forward course (`keep_camera_course`). The
cursor takes over once the mouse moves more than 8 px after `cursor_takeover_delay` (0.2 s, preventing accidental
takeover while the hand finishes orbiting), starting from an aim point 4 m ahead of the character along its course.
Until then, releasing LMB brakes smoothly along that course, so releasing LMB and RMB in either order stops without
snapping toward an old cursor position. When `keep_camera_course` is `false`, the cursor takes over immediately
on RMB release from its pre-orbit screen position, which can turn the character sharply.

### Looking around on the run

Pressing RMB while an LMB hold is already steering toward the cursor only orbits the camera (`look_around_while_held`
is `true` by default): the player wants to look around, not hand movement over to the camera. When disabled, pressing
RMB turns the character immediately toward the camera's forward direction; with automatic camera follow off, that is
rarely where the player wants to run. Press order is captured at the instant RMB is pressed:

- **During cursor steering (LMB held past `hold_delay`):** Look-around mode—RMB only orbits the camera.
- **Before LMB becomes a hold (within `hold_delay`, 0.2 s) or RMB pressed first:** Camera-steered run along the camera's
  forward direction.
- **During an LMB hold still keeping the camera's course after RMB release (`keep_camera_course`):** Resumes
  camera-steered running. Once the mouse moves and cursor steering takes over, the next RMB press enters look-around
  mode instead.

This behavior assumes `camera_steer_action` orbits the camera via `OrbitCameraRig.rotate_action` (both default to
`camera_rotate`), so mouse movement during RMB does not move the cursor aim. If you use a different action or a camera
that does not orbit on `camera_steer_action`, set `look_around_while_held` to `false`. While looking around, WASD have
no effect because the LMB hold remains in control.

During look-around, steering does not follow raw mouse motion: it tracks the ground aim point relative to the
character's feet (the same mechanism used by `keep_aim_on_camera_turn`). In `STEER` mode, the character runs toward
that ground point while the mouse orbits the camera. When RMB is released, the hidden cursor returns to that spot and
mouse movement resumes steering. If a wide orbit moves the aim point off screen, the component pulls it closer along
the same heading to prevent a sudden turn at the window edge.

In `FOLLOW_POINT` mode, the destination stays fixed relative to the character's feet during look-around and afterward
until the mouse moves (more than 8 px after `cursor_takeover_delay`, matching `keep_camera_course`), so the character
keeps its heading instead of arriving early. Re-raycasting from a new camera angle over the same ground area could hit
an intervening ramp or platform instead. If the hold had already reached the feet, there is no offset to preserve and
the character stays put. After RMB release, the cursor aims at the preserved point from the new angle unless an
obstacle now hides it.

If LMB is released while RMB is still orbiting the camera, the hidden cursor reappears over its preserved aim point
once RMB is released—not where the camera rig restored it from before the orbit.

When `keep_aim_on_camera_turn` is `false`, the cursor stays fixed on screen and orbiting turns the run with the camera
(a 90° orbit turns the run 90°), just like automatic camera follow. To switch from look-around to camera-steered
running without stopping, release and press LMB again while keeping RMB held. When `look_around_while_held` is `false`,
holding both LMB and RMB steers along the camera view regardless of press order.

### Click or hold

An LMB press (`move_action`) becomes a hold after `hold_delay` (0.2 s). Until that delay expires, the character keeps
its current state (standing or continuing its current movement), and neither the click marker nor a new path appears.

- **Released before `hold_delay` (click):** The character runs along a navigation path to the ground point sampled at
  the moment LMB was pressed, even if the cursor moved afterward. `destination_picked(point)` fires, showing the click
  marker until the character arrives or a hold or movement keys cancel the path.
- **Held past `hold_delay` (hold):** `hold_started` fires and the character follows the cursor immediately, without
  first turning toward the press point. Sampling a path on press would start turning the character around nearby
  obstacles, which can point away from the cursor.

Because click detection waits for LMB release, a click starts about 0.1 s later than on press. During `hold_delay`, the
cursor stays where the mouse moved it and automatic camera follow continues uninterrupted. When the press becomes a
hold, steering starts from the current cursor position. `hold_pending_changed(true)` reports this waiting window and
`hold_pending_changed(false)` ends it; the playable hero scene does not connect to this signal. Do not connect
`hold_pending_changed` to `OrbitCameraRig.set_follow_paused()` (as versions before 1.3.0 did): every click would pause
and restart an active camera follow turn.

If RMB (`camera_steer_action`) is already held when LMB is pressed, click detection is skipped and the character
immediately steers in the camera's forward direction.

### Hold modes

`hold_mode` (**Settings (F10) → Controls → Held LMB**):

- `STEER` (default): Steers directly toward the cursor without pathfinding. The character slides along obstacles and
  runs up ramps toward the cursor. Inside `steer_dead_zone` (0.5 m around the character), the steering direction is
  locked to avoid jitter from small cursor movements. Releasing LMB brakes smoothly to a stop.
- `FOLLOW_POINT`: Follows a navigation path to the ground point under the cursor. The path rebuilds as the cursor
  moves, so near elevation changes (such as a ramp or platform edge) the route can switch between alternate paths.
  Releasing LMB lets the character finish running to the last sampled point and emits `destination_picked(point)`. When
  `stop_on_release` is `true`, releasing LMB brakes in place instead; short LMB clicks still run to their picked point.
  If no path is found, the mover falls back to straight movement, and a partial path can stop short of the requested
  point (see [Locomotion](locomotion.md#navigationmover)).

### Keys with RMB

The movement keys (WASD by default) are active only while RMB (`camera_steer_action`) is held, when the camera orbits
with the mouse and the cursor is captured. Without RMB, WASD have no effect. Select `OFF`, `SIDESTEP`, or `TURN`
separately for RMB alone (`keys_with_camera`) and for LMB + RMB together (`keys_with_camera_steer`) in **Inspector →
Keys**.

| Input | `SIDESTEP` | `TURN` |
|---|---|---|
| RMB + W | Forward along the camera view | Forward along the camera view |
| RMB + A / D | Sideways, facing camera forward | Turns left / right and moves there |
| RMB + S | Backward, facing camera forward (slower) | Turns around and runs toward the camera |
| Two keys (W + A, S + D, etc.) | Diagonally, facing camera forward | Diagonally, facing movement direction |
| LMB + RMB + A / D | Diagonally forward, facing camera forward | Diagonally forward, facing movement direction |

Both properties default to `SIDESTEP` in the script; the demo and `playable_hero.tscn` override both to `TURN`. Setting
`keys_with_camera_steer` to `OFF` disables A and D during LMB + RMB movement, while LMB + RMB still steers along the
camera view. Disabling LMB + RMB steering itself requires clearing `camera_steer_action`, which also disables
look-around and RMB + WASD movement.

Diagonal movement uses full running speed. Backward movement is slower: `NavigationMover` scales speed by how far the
movement direction opposes the facing vector (see [Locomotion](locomotion.md#navigationmover)). In `SIDESTEP` mode,
`PointClickMoveInput` passes the camera's forward direction as the `facing` argument of `steer(direction, facing)`.
After stopping, the character keeps that facing until an LMB click or hold turns it along the new run direction.

Releasing the movement keys or RMB brakes the character smoothly. Holding RMB alone (without movement keys) does not
cancel a click-to-move path, so you can orbit the camera while running to a clicked point. Pressing any movement key
with RMB cancels that path and fades the click marker. The movement keys read the `move_forward`, `move_back`,
`move_left`, and `move_right` actions from **Project → Project Settings → Input Map**, bound by physical key position
(see [Project setup](../project-setup.md#input-actions)).

### Cursor behavior during LMB hold

**Hidden cursor (`hide_cursor_while_held`, enabled by default).** A short click leaves the cursor visible. Once the
press exceeds `hold_delay`, the cursor disappears until release, when it returns to the aim position. On macOS,
`MOUSE_MODE_CAPTURED` keeps the system pointer at the window center and relative mouse motion steers the character.
Other platforms use `MOUSE_MODE_CONFINED_HIDDEN`. When you release RMB after rotating the camera with LMB still held,
steering resumes with the cursor hidden. Pausing shows the cursor immediately. Losing window or application focus
also cancels the press. `is_cursor_hidden()` reports whether this component currently hides the cursor.

**Visible cursor on macOS.** With `hide_cursor_while_held` off, the demo draws the game cursor at the aim while
the system pointer stays captured. This keeps the Dock and window borders from changing the pointer, including
in macOS full screen. The aim stops where the entire arrow still fits. Releasing LMB restores the native pointer
at the aim. A standalone component without a cursor renderer keeps the visible pointer free.

**Aim tracking (`keep_aim_on_camera_turn`, `true` by default):** While LMB is held, steering direction comes from the
cursor's screen position. If the camera turns while the cursor stays stationary on screen, a different ground spot
moves under the cursor, causing the character and camera to chase each other in circles. Once an LMB press becomes a
hold, this option moves the aim point with the world so the character holds a steady course while the camera rotates
(both during automatic follow and during RMB look-around). Moving the mouse still steers normally. During `hold_delay`,
before a hold starts, the cursor is left untouched.

When `keep_aim_on_camera_turn` is `false`, steering behaves like a steering wheel: holding the cursor to the right
curves the character right until the cursor sits straight ahead. On platforms that disallow cursor warping (such as
Wayland), the running heading is still preserved while the visible cursor remains in place.

Cursor adjustment runs in `_process()` after the camera has updated for the rendered frame (`process_priority = 1` vs.
the camera rig's `0`). `PointClickMoveInput` reads `Camera3D` directly and has no dependency on `OrbitCameraRig`.

### Properties

| Group | Property | Default | Meaning |
|---|---|---|---|
| | `mover` | — | `NavigationMover` to command (required) |
| | `camera` | — | `Camera3D` for raycasts and view directions; if empty, uses the viewport's current camera |
| | `move_action` | `move_to_cursor` | LMB click and hold action |
| | `hold_mode` | `STEER` | Behavior while LMB is held (`STEER` or `FOLLOW_POINT`) |
| | `keep_aim_on_camera_turn` | `true` | Keep aim over the same ground point while the camera rotates |
| | `hide_cursor_while_held` | `true` | Hide the cursor during an active LMB hold |
| | `camera_steer_action` | `camera_rotate` | Action paired with LMB for camera-steered running, look-around, and RMB + WASD. Clearing it disables all three |
| | `look_around_while_held` | `true` | Pressing RMB during cursor steering only orbits the camera while keeping course; `false` steers along the camera view in any order |
| | `keep_camera_course` | `true` | After releasing RMB during LMB + RMB, hold the camera course until the mouse moves, then resume steering ahead of the character; `false` hands over immediately from the prior cursor position |
| | `cursor_takeover_delay` | 0.2 s | Minimum time after RMB release before mouse motion takes over a `keep_camera_course` run |
| | `ground_mask` | layer 1 | Physics layers hit by LMB click raycasts. Exclude the characters layer (layer 2) and invisible bounds (layer 4) |
| | `hold_delay` | 0.2 s | Duration before an LMB press becomes a hold |
| | `steer_dead_zone` | 0.5 m | `STEER`: radius around the character inside which steering direction stays locked |
| | `stop_on_release` | `false` | `FOLLOW_POINT`: brake immediately on LMB release instead of finishing the path to the last point |
| | `ray_length` | 1000 m | Maximum camera raycast length |
| **Keys** | `keys_with_camera` | `SIDESTEP` (`TURN` in the demo) | RMB + WASD mode (`OFF`, `SIDESTEP`, or `TURN`) |
| **Keys** | `keys_with_camera_steer` | `SIDESTEP` (`TURN` in the demo) | LMB + RMB + A/D mode (`OFF`, `SIDESTEP`, or `TURN`) |
| **Keys** | `move_forward_action` … `move_right_action` | `move_forward` … `move_right` | Movement key **Input Map** actions |

`ground_mask` filters physical colliders for LMB raycasts, whereas `NavigationMover.navigation_layers` filters
walkable navigation regions—they are independent masks. Always exclude characters and invisible bounds from
`ground_mask` so clicks land on the ground instead of blocking volumes.

The table lists script defaults, noting the demo's `TURN` overrides. In the demo, `SettingsApplier` applies saved
`user://settings.cfg` values at startup to `hold_mode`, `hide_cursor_while_held`, both key modes,
`look_around_while_held`, and `keep_aim_on_camera_turn`. A standalone copy of `playable_hero.tscn` without
`SettingsApplier` uses its authored scene values.

### Signals, queries, and cancellation

| Member | Kind | Meaning |
|---|---|---|
| `destination_picked(point)` | Signal | Emitted when an LMB click selects a ground point, or on LMB release in `FOLLOW_POINT` mode (when `stop_on_release` is `false`) |
| `hold_started` | Signal | Emitted when an LMB press crosses `hold_delay` (or starts immediately with RMB held) |
| `hold_ended` | Signal | Emitted when an active hold ends: on LMB release, through `cancel()`, or when a new LMB press arrives before the release was seen (a release and a press between two physics ticks). Every `hold_started` gets its `hold_ended` |
| `hold_pending_changed(pending)` | Signal | Emitted with `true` when LMB is pressed and waiting on `hold_delay`, and with `false` when resolved as a click, a hold, or cancelled |
| `run_requested` | Signal | Emitted when player input starts a new movement command: a click to a new point, a new hold, or RMB + WASD starting movement from rest. Not emitted for a click on the current destination or when RMB + WASD takes over a released hold. In `playable_hero.tscn`, connected to `CameraRig.end_follow_wait()` (see [Camera](camera.md#follow-mode)) |
| `hold_steer_changed(steer)` | Signal | Emitted when what steers the held run changes (`get_hold_steer()`): a hold starts or ends, RMB is pressed or released during it, or the cursor takes over the camera's course. Comes after `hold_started` and after `hold_ended` |
| `is_holding()` | Query | Returns `true` while an LMB hold is active (between `hold_started` and `hold_ended`) |
| `get_hold_steer()` | Query | What steers the held run now (`HoldSteer`): `NONE` (no hold, also while the press waits on `hold_delay`), `CURSOR` (the run follows the cursor), `CAMERA` (RMB held first or pressed before the hold, or during it with `look_around_while_held` off; after an RMB release, until the mouse takes over the camera's course), `LOOK_AROUND` (RMB pressed during a run after the cursor only turns the camera). The run itself is steered by the same answer |
| `is_cursor_hidden()` | Query | Returns `true` while this component currently hides the cursor |
| `click_filter` | Property | Optional `Callable(screen_position: Vector2) -> bool` called on an LMB press before anything else; returning `true` takes the press (no ground marker, no hold). `ClickToInteract` sets it to pick interactables |

Calling `cancel()` resets any active press or hold handled by `PointClickMoveInput`:

- A pending LMB press inside `hold_delay` is discarded and does not emit `destination_picked(point)` on release.
- Active LMB hold steering (including `FOLLOW_POINT`, without running on to the last point) and RMB + WASD steering
  brake smoothly to a stop, emitting `hold_ended` if a hold was active.
- If the component hid the cursor, the cursor reappears at the last aim position.
- An LMB that remains held is ignored until pressed again; RMB + WASD keys are polled every physics tick and resume as
  soon as controls remain enabled.
- An already-running click-to-move path belongs to `NavigationMover` and continues until `NavigationMover.stop()` or
  `NavigationMover.halt()` is called. `PlayableHero` calls `cancel()` automatically before teleporting and when
  `controls_enabled` is set to `false`.

At startup, `PointClickMoveInput` checks that every configured action exists in **Input Map** and logs an error once
for each missing action. Missing actions are skipped afterward so no further errors occur; if only some movement keys
are missing, the remaining keys continue to work. `CharacterActionInput` and `OrbitCameraRig` follow the same rule.

## CharacterActionInput

| Property | Default | Meaning |
|---|---|---|
| `character` | — | `GroundCharacter` to command |
| `sprint_action` | `sprint` | Shift |
| `jump_action` | `jump` | Space |
| `sprint_mode` | `HOLD` | `HOLD`: sprint while Shift is held. `TOGGLE`: press once to enable sprint, again to disable; also turns off automatically on exhaustion and stays off after stamina recovers |

`CharacterActionInput` forwards requests only; `GroundCharacter` decides whether stamina allows sprinting and whether
jumping is permitted. It runs one physics priority earlier than `GroundCharacter` (`process_physics_priority = -1`), so
presses and releases reach the body without an extra tick of latency. `is_sprint_toggled()` returns the current
`TOGGLE` state.

### Shift does not stick

In `HOLD` mode, sprint state is read every physics tick, so releasing Shift normally ends sprinting immediately.
Occasionally, a key-release event is lost inside the editor's embedded **Game** tab or intercepted by the OS. When
every key bound to `sprint_action` is a modifier (Shift, Ctrl, Alt, or Meta), `CharacterActionInput` cross-checks
modifier flags on subsequent mouse and keyboard events to clear any stuck sprint state. Current bindings are queried
dynamically, so runtime rebinding is covered; non-modifier sprint keys rely on standard action polling.

---

*This page matches Iso & Orbit 2.0.0.*
