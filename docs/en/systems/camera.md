# Camera

[← Documentation index](../index.md)

`OrbitCameraRig` follows any `Node3D` target, orbits around it with RMB + mouse, and adjusts distance and pitch
together with the mouse wheel. Its child `CameraArm` places `Camera3D` along local +Z, shortens to keep the camera out
of nearby geometry, and optionally fades the target up close. Automatic yaw follow, pitch alignment, and zoom alignment
while the target runs are three independent options.

```text
PlayableHero (stationary root in the playable hero scene)
├── Character (moving target)
└── CameraRig (OrbitCameraRig; target = ../Character)
    └── CameraArm (CameraArm)
        └── Camera3D (current = true)
```

Place `OrbitCameraRig` as a sibling of the moving target, not as its child: the rig drives its own global position and
rotation. Keep the rig, arm, camera, and all their ancestors at **Transform → Scale** `(1, 1, 1)` so arm lengths and
collision radii stay accurate. Each rendered frame (`_process()`), the rig reads
`target.get_global_transform_interpolated()` and disables its own physics interpolation in `_ready()` (children inherit
this mode by default). Enable **Project → Project Settings → General → Physics → Common → Physics Interpolation**
(under **Advanced Settings**) whenever the target moves in physics ticks; otherwise the target visibly steps once per
physics tick. `height_follow_time` adds optional vertical smoothing on top of interpolation (useful on stairs).

Leave `Camera3D`'s local transform at identity because `CameraArm` controls its local position and rotation at runtime.
In `gdscript/player/playable_hero.tscn`, `Camera3D` has **Inspector → Camera3D → Current** enabled, a 45° FOV, and a
300 m far plane. If another camera becomes current later, re-enable **Current** on this camera when the hero should own
the view. See [The camera alone](../integration.md#the-camera-alone) for standalone setup and
[Project setup](../project-setup.md) for **Input Map** actions and physics layers.

In the Godot editor, the rig previews its startup view: positioned `focus_height` above `target`, rotated to
`start_yaw`, and pitched/distanced according to `start_zoom`, with `CameraArm` showing `Camera3D` at that length.
Because the rig's transform, `Camera3D`'s transform, and the arm's `length` (under a rig) are runtime-driven, editor
changes snap back, `CameraArm.length` is read-only under a rig, and saving preserves the scene's original values. A rig
without a `target` keeps whatever editor position you assign it (see
[The camera in the editor](../editor_authoring.md#the-camera-in-the-editor)).

## Which values are active?

The **Properties** tables below show script defaults. `gdscript/player/playable_hero.tscn` overrides several of them,
and the demo's `SettingsApplier` applies saved values from `user://settings.cfg` on startup (set
`SettingsApplier.use_saved_settings` to `false` to keep the scene's authored values). A standalone copy of
`playable_hero.tscn` works without the demo's settings window or `Settings` autoload and uses its scene values.

| Setting | Script default | Playable hero scene / fresh demo |
|---|---:|---:|
| Yaw, pitch, and zoom follow on a run | all off | all off |
| `follow_time` | 1.5 s | 1.1 s |
| `follow_pitch_angle`, `follow_pitch_time` | −40°, 1.5 s | −22°, 1.1 s |
| `follow_zoom_level`, `follow_zoom_time` | 0.55, 1.5 s | 0.55, 1.5 s |
| `follow_wait_after_rotate` | `false` | `true` |
| `height_follow_time` | 0 s | 0.15 s |

Follow times and targets take effect only when their matching follow switches are enabled. `height_follow_time` smooths
vertical tracking at all times, including during manual RMB orbit. In the demo, `SettingsApplier` converts the settings
window's positive **Tilt down** degrees into negative `follow_pitch_angle` radians and its 0–100% **Height** slider
into the rig's `0`–`1` zoom range.

Distances and speeds use Godot world units (1 unit = 1 m in the demo). Angles and angular speeds marked
`radians_as_degrees` display as degrees in the **Inspector**, but GDScript reads and writes radians: assign
`deg_to_rad(-22.0)` to `follow_pitch_angle` and `deg_to_rad(360.0)` to `sharp_turn_speed`. The serialized
`-0.383972...` in `playable_hero.tscn` is −22°.

## Pan the camera

Hold MMB or C and move the mouse to look around. The mouse wheel still zooms during a drag.
The camera follows the mouse. At 100% **Camera pan speed**, 100 pixels move the focus 2.5 m at any zoom or pitch.
Use **Settings (F10) → Camera → Invert camera pan** to reverse the direction. Turning off **Camera pan** centres
the view immediately and lets C + LMB act as an ordinary click.

Turn on **Hold LMB** to use C + LMB. In this mode C shows the ready cursor until you press LMB. If you keep C held
through an RMB orbit or a menu, the selected gesture resumes afterwards. A focused UI control takes the key for
itself. During a pan the rig captures the mouse, so the window edge does not stop the camera. The pointer stays where
you started and resumes there on release.

By default the view stays where you leave it. Click a destination in that view to send the hero there.
As the hero moves, the camera returns smoothly. Use **Center on hero** to return without moving, or set
**Return to hero** to **On release** to return as soon as the drag ends.

The demo enables `pan_enabled` on the hero. The addon defaults to off.
Set `pan_radius` for a circle around the target (16 m by default). To limit the
focus to the level, keep `pan_limit_to_bounds` on and assign an upright box or cylinder to `pan_bounds`. The demo
marks the ground shape with the `camera_pan_bounds` group.

With a `CameraArm`, the rig follows the highest blocking surface under the new focus, including roofs and cliffs.
`get_surface_height()` casts down from 100 m above the sample point to 100 m below it, using the arm's
`collision_mask` and `ignored_groups`. On a miss it returns `NAN` and the rig keeps the previous surface height.
Height follows the same `height_follow_time` as the hero, with zero for an immediate change. Within the last metre
the focus blends back to the hero's height. A rig with just a `Camera3D` keeps the target height throughout the pan.

`pan_inverted` reverses dragging. `pan_return` selects `ON_MOVEMENT` or `ON_RELEASE`. `pan_return_time` sets the
duration (0.45 s by default). A new drag interrupts the return at the current position. Show a shortcut while
`can_recenter()` is true and connect it to `recenter()`.

## Orbit, pitch, and zoom

Hold `camera_rotate` (RMB by default) and move the mouse to orbit. Releasing the button or pausing restores the
pointer at the press position. Losing focus frees the mouse without moving it in another window. When `mouse_pitch`
is `false`, vertical mouse motion is ignored
and pitch follows the mouse wheel zoom curve. Enable `mouse_pitch` to adjust pitch with vertical mouse movement;
`invert_pitch` reverses that axis. Scrolling the mouse wheel up lowers and zooms in the camera; scrolling down raises
and zooms it out. Trackpads or high-resolution wheels can step by a fraction of `zoom_step`.

Zoom is normalized from `0` (nearest) to `1` (farthest), stepping by `zoom_step` (`0.1` by default). Without a
[framing profile](#framing-profiles), arm length interpolates linearly between `near_distance` (5 m) and
`far_distance` (20 m), while base pitch follows a two-segment curve that flattens rapidly up close:

| Zoom | Distance | Base pitch |
|---:|---:|---:|
| `0` | 5 m | −22° |
| `0.2` (`flatten_end_zoom`) | 8 m | −22° |
| `0.5` (`flatten_start_zoom`) | 12.5 m | −38.5° |
| `0.55` (`start_zoom`) | 13.25 m | −40.15° |
| `1` | 20 m | −55° |

Between zoom `0.2` and `0.5`, pitch flattens quickly as the camera lowers so you can see farther ahead; below `0.2`,
only distance changes. Mouse pitch and follow pitch add an offset to this curve, clamped to `[min_pitch, max_pitch]`
(−80° to −8°). Disabling `mouse_pitch` clears its offset unless `follow_pitch` is actively holding a pitch target.
`rotation_sharpness` and `zoom_sharpness` smooth manual mouse and mouse wheel input (`0` applies input immediately).

### Framing profiles

An `OrbitCameraFraming` resource holds two `Curve` resources over the zoom: `pitch_curve` (degrees; negative looks
down, −90° looks straight down) and `distance_curve` (meters from the aim point to the camera). Assign it to the rig's
`framing` property, and each curve replaces the rig's own settings for its part: `pitch_curve` replaces `near_pitch`,
`far_pitch`, `flatten_start_zoom`, and `flatten_end_zoom`, and `distance_curve` replaces `near_distance` and
`far_distance`. An empty curve leaves its part to those settings, and clearing `framing` (also while playing) brings
the rig's own curve back. `min_pitch`, `max_pitch`, mouse pitch, and follow keep working on top of a profile.

A curve's whole domain spans the zoom from `0` (lowest) to `1` (highest), whatever its **Min Domain** and
**Max Domain** are. A new profile starts with the curves of the rig's script defaults, so it frames the camera exactly
like a rig without a profile until you reshape it. A profile is a resource file: several rigs can share it, and a game
can swap profiles while playing (the demo's **Camera profile** setting does, see [Settings](../settings.md#camera)).
From code, `OrbitCameraFraming.make_pitch_curve(near_pitch, far_pitch, flatten_start_zoom, flatten_end_zoom)` (angles
in degrees) and `make_distance_curve(near_distance, far_distance)` build curves that match given rig settings.

### The framing editor

The package's editor plugin, **Iso & Orbit – Camera**, adds a framing editor above **Framing** in the rig's
**Inspector**. Enable it under **Project → Project Settings → Plugins** (the demo has it on); games need the plugin
only for this editor, not for profiles. Its graphs run along the camera's path from the top (left, zoom `1`) down
(right, zoom `0`), as scrolling the mouse wheel up moves the camera:

- **Path from the top** moves the camera along that path in the editor's 3D viewport, so you see the real pitch and
  view at every height. Nothing of this preview is saved, and the game still starts at `start_zoom`. The side view
  right under the slider draws the camera, its frame down to the ground, and its whole path.
- **Pitch** and **Distance to the aim point** show the profile's curves, with the rig's own settings
  dashed for comparison. The pitch graph shades the pitch beyond `min_pitch` and `max_pitch` and marks the pitch at
  which the horizon enters the top of the frame (half the camera's vertical field of view).
- **Ground in view ahead** shows how far ahead of the target the top edge of the frame meets the ground
  (shaded where it rises over the horizon).

Drag a point to move it (end points move only up and down, others stay between their neighbors); LMB double-click an
empty spot to add a point; RMB click a point to remove it (at least two stay). Each edit is one **Undo** step (Ctrl+Z)
and is written to the profile's `.tres` file when you save the scene. Without a profile, the panel shows the rig's own
settings: to make one, click the empty **Framing** field, choose **New OrbitCameraFraming**, and store it in a file
with **Save As...** from the same field's menu.

To see what the camera sees while you move the slider, turn on **Cinematic Preview** in the **Perspective** menu at
the top left of the 3D viewport. Judge a profile next to objects of known size, in one of two places:

- **The framing stand** `gdscript/player/framing_stand/framing_stand.tscn`: the hero on grass with a 1 m grid (a
  thicker line every 10 m), the demo's characters, barrels, tents, a well, houses, and trees from 3 m to 100 m ahead,
  and signs with the distance. Its `Hero` already has **Editable Children** on: select `Hero/CameraRig`. A profile
  assigned there changes neither the hero scene nor the demo's default profile.
- **A real level**: open `gdscript/main.tscn`, right-click `Hero` in the **Scene** dock, choose
  **Editable Children**, and select `Hero/CameraRig`. Turn **Editable Children** off again before you save the scene,
  so that `main.tscn` stays as it was.

## Follow mode

Enable any combination of `follow_movement`, `follow_pitch`, and `follow_zoom` to automatically turn behind horizontal
movement, approach a target pitch, and approach a target zoom while running. The rig computes horizontal displacement
per physics tick directly from `target`'s transform, so no character velocity property is required. Follow does not
engage below `follow_min_speed` and ramps smoothly to full strength at twice that speed. Stopping resets the tracked
heading for the next run.

Each follow axis runs on its own smooth spring. Its time property is the approximate time to cover 95% of a change from
rest during a full-speed run (assuming `follow_max_turn_speed` does not cap it); `0` requests an immediate change. When
the target stops or follow pauses, any active spring coasts smoothly to a stop at `rotation_sharpness` /
`zoom_sharpness` instead of snapping off. Follow drives the rig directly, so manual input smoothing adds no extra lag.

| Property | Script default | Effect |
|---|---:|---|
| `follow_movement`, `follow_time` | `false`, 1.5 s | Automatically yaw behind horizontal movement; approximate time to settle |
| `follow_max_turn_speed` | 0°/s | Maximum automatic yaw speed; `0` disables the cap (including for instant turns) |
| `follow_toward_camera_angle` | 30° | Ignores runs within this angle of straight toward the camera, ramping to full strength by twice the angle (`0` disables the guard) |
| `sharp_turn_speed` | 360°/s | Ignores intermediate headings during faster turns or reversals, then resumes on the new direction (`0` disables the guard) |
| `teleport_speed` | 50 m/s | Horizontal speed between physics ticks above this threshold is treated as a teleport rather than a run |
| `follow_pitch`, `follow_pitch_angle`, `follow_pitch_time` | `false`, −40°, 1.5 s | Approach this downward pitch angle independently of yaw |
| `follow_zoom`, `follow_zoom_level`, `follow_zoom_time` | `false`, 0.55, 1.5 s | Approach this `0`–`1` zoom level independently of yaw and pitch |
| `follow_min_speed` | 1 m/s | Minimum horizontal speed to engage follow; full strength at twice this speed |
| `follow_wait_after_rotate` | `false` | Hold the manually orbited view after RMB release until speed drops below `follow_min_speed` or `end_follow_wait()` is called |

Both `follow_toward_camera_angle` and `sharp_turn_speed` affect **yaw follow only**; pitch and zoom alignment continue
during toward-camera runs and reversals, while an existing yaw swing coasts smoothly to rest. With the hero's default
720°/s `LocomotionSettings.turn_speed`, `sharp_turn_speed` = 360°/s filters abrupt turnarounds while allowing smooth
arcs. Whenever you change character turn speed, keep `sharp_turn_speed` at half of `turn_speed` or lower;
`PlayableHero` warns at startup if a positive threshold reaches `turn_speed`. Setting `follow_toward_camera_angle` to
`0` lets the camera swing behind a run straight toward it.

When both `follow_pitch` and `follow_zoom` are enabled, zoom drives arm distance while pitch follow compensates for the
zoom curve so the view settles independently at `follow_pitch_angle` and `follow_zoom_level`. Manual RMB orbit and
mouse wheel zoom remain active during a run, and enabled follow axes gently return afterward. `height_follow_time` is
independent of zoom: it smooths tracking of the target's **world Y coordinate** (especially on stairs), where `0`
tracks exactly and `0.15 s` (the hero scene's default) covers 95% of a vertical step in about that time.

### When follow pauses

All three follow motions pause while RMB is held. With `follow_wait_after_rotate` enabled, finishing an RMB orbit
lasting at least 0.2 s or moving at least 2 px preserves your chosen camera angle for the remainder of the current run
(including if focus is lost or the game pauses before RMB is released; a shorter tap does not trigger a wait). The wait
ends when the target slows below `follow_min_speed`, `end_follow_wait()` is called, `snap()` is called, `target`
changes, or a tick exceeds `teleport_speed`. Because a new run can start before the previous one stops, connect
`PointClickMoveInput.run_requested` to `OrbitCameraRig.end_follow_wait()` when enabling `follow_wait_after_rotate`;
without that signal, a continuously moving target could keep the camera waiting indefinitely.

LMB clicks do not interrupt camera follow. During `hold_delay` (0.2 s), yaw, pitch, and height follow continue normally,
and a click to a new destination simply updates the followed heading. Do not connect
`PointClickMoveInput.hold_pending_changed` to `set_follow_paused()` (as versions before 1.3.0 did): every click would
halt and restart active camera turns. In `playable_hero.tscn`, `run_requested` ends the post-orbit wait on a new LMB
click, LMB hold, or RMB + WASD run, while RMB look-around during an existing LMB hold does not count as a new run when
RMB is released. `PointClickMoveInput.keep_aim_on_camera_turn` keeps the hidden cursor pinned to its ground aim point
while the camera turns so movement never chases the camera.

When `Engine.time_scale` is `0`, follow springs freeze their state and resume from it when time advances. After a
manual position change or short teleport below `teleport_speed`, call `snap()` to place the rig and arm immediately
and reset motion history.

## Properties

| Group | Property | Script default | Meaning |
|---|---|---:|---|
| **Target** | `target` | — | `Node3D` to follow |
| **Target** | `arm`, `camera` | — | First matching direct child if unset; assign `camera` only when omitting `CameraArm` |
| **Input** | `rotate_action`, `zoom_in_action`, `zoom_out_action` | `camera_rotate`, `camera_zoom_in`, `camera_zoom_out` | **Input Map** actions; missing actions log one error at startup |
| **Input** | `mouse_sensitivity`, `mouse_pitch`, `invert_pitch`, `zoom_step` | 0.25°/px, `false`, `false`, `0.1` | RMB orbit sensitivity, vertical mouse pitch toggle, pitch inversion, mouse wheel step |
| **Framing** | `focus_height` | 1.2 m | Aim point height above `target` origin |
| **Framing** | `framing` | — | Optional `OrbitCameraFraming` profile; its curves replace the pitch and distance settings below |
| **Framing** | `near_distance`, `far_distance` | 5 m, 20 m | Arm lengths at zoom `0` and `1` |
| **Framing** | `near_pitch`, `far_pitch` | −22°, −55° | Base pitches at zoom `0` and `1` |
| **Framing** | `flatten_start_zoom`, `flatten_end_zoom` | `0.5`, `0.2` | Zoom interval where pitch flattens rapidly |
| **Framing** | `min_pitch`, `max_pitch` | −80°, −8° | Final pitch limits including mouse and follow offsets |
| **Framing** | `start_zoom`, `start_yaw` | `0.55`, 45° | Initial zoom and world-axis yaw (`look_along()` can change yaw later) |
| **Smoothing** | `rotation_sharpness`, `zoom_sharpness` | `30`, `10` | Input smoothing rates (`0` is immediate) |
| **Smoothing** | `height_follow_time` | 0 s | Vertical tracking time to ~95% (`0` tracks world Y exactly) |

Signals and methods on `OrbitCameraRig`:

- `rotating_changed(rotating)`: emitted when RMB mouse orbit begins (`true`) or ends (`false`), including via
  `end_rotation()`, pause, or focus loss.
- `look_along(direction)`: points the camera immediately along the horizontal component of a **world-space** direction
  and stops any active yaw follow.
- `snap()`: applies target position, yaw, pitch, zoom, and `CameraArm` collision immediately; call after teleporting.
- `set_follow_paused(paused)`: pauses automatic follow until resumed (for example, during a dialogue); active follow
  coasts to a stop and restarts afterward, so avoid calling it on brief events such as clicks.
- `end_follow_wait()`: clears a post-orbit wait so follow resumes on a new movement command.
- `end_rotation()`: cancels an active RMB orbit as if RMB were released and restores the cursor. Pause calls this
  automatically; overlay windows opening over a live multiplayer session call it explicitly.
- `get_turn_speed_warning(target_turn_speed)`: takes a target's turn speed in radians per second and returns a warning
  text when the guard is on and `sharp_turn_speed` is not below that speed (the target's turns would no longer count as
  sharp); otherwise an empty string.
  `PlayableHero` reports it as a setup warning.
- `get_zoom_pitch(zoom)` and `get_zoom_distance(zoom)`: the base pitch (radians) and the distance (meters) that the
  mouse wheel gives at a zoom from `0` to `1`, from `framing` or the rig's settings, before mouse pitch, follow, and
  the pitch limits.
- `set_editor_preview_zoom(zoom)`: in the editor only, shows the rig at that zoom instead of `start_zoom` (a negative
  value returns to `start_zoom`); the framing editor's **Path from the top** slider uses it.
- Queries: `get_zoom()`, `is_rotating()`, `is_follow_paused()`, `is_follow_waiting()`, `is_target_turning_sharply()`.

The rig requires a `CameraArm` or `Camera3D` child (or explicit `arm`/`camera` reference) and asserts in debug builds
if neither exists. Because it writes global rotation, `start_yaw`, `look_along()`, and yaw follow always operate in
world axes even if a stationary parent root (such as `PlayableHero`) is rotated.

## Obstacles, occlusion, and fade

By default, `CameraArm` enables `keep_out_of_geometry`: a probe sphere of radius `probe_radius` at the desired camera
position must fit outside masked physics bodies. If a wall, slope, or roof would overlap that sphere, the arm shortens
immediately. A thin obstacle between target and camera (such as a fence) does not shorten the arm as long as space
behind it is clear. To pull the camera in front of obstacles that hide the target, enable `pull_in_on_occlusion`: after
`occlusion_delay`, the arm pulls forward (down to at least `min_pull_in_length`), waits `return_delay` once clear, and
extends smoothly back (jumping across any obstacle lying along the return path rather than clipping through it).

### How the arm tells room behind an obstacle from being inside a body

The arm first tests whether the camera sphere fits at the desired end point, allowing the camera to stay behind a fence
when the end point itself is free. If the desired end touches or lies inside a collider, the arm searches closer to the
target for a free position. Because Jolt shape casts ignore colliders already overlapped at cast start, `CameraArm`
tests the starting volume separately and restarts the search closer to the target when two colliders sit close
together (such as a fence immediately in front of a cliff).

Both the sphere probe and visibility rays use `collision_mask` (`0b101`, layers 1 and 3 by default). In the demo,
layer 1 holds world geometry and layer 3 holds camera-only blockers such as `RoofCameraBlocker`; characters (layer 2)
and invisible bounds (layer 4) never push the arm. Bodies in `ignored_groups` (`camera_ignore` by default) or beneath
any node in that group are skipped—add `camera_ignore` to a prop root to exclude every instance. Remember that layer
numbers (not names) determine runtime masking. Disabling `keep_out_of_geometry` disables wall protection behind the
camera regardless of `pull_in_on_occlusion`.

The five default `occlusion_points` sample chest, head, knees, and sides relative to the **arm's origin**
(+X camera-right, +Y up, +Z horizontally toward the camera). During a pan these samples move with the focus.
`pull_in_on_occlusion` keeps that point in view. The hero can remain behind an obstacle off to the side.
`occlusion_share = 0.75` requires at least four of the five points to be blocked. Adjust `focus_height` and
`occlusion_points` for taller or floating models (`CharacterHover` lifts the hero model by 0.35 m by default).

The rig sets `target_offset` in world axes from the arm's origin to the tracked point on the hero. The arm measures
fade by the distance from the camera to that point. With zero offset this equals the arm length.
`fade_target` is optional. The arm fades its `GeometryInstance3D` descendants below `fade_start_length` and reaches
`fade_transparency` at `fade_end_length`. The demo assigns `Character/Visual`.
Reassigning `fade_target` at runtime restores transparency to `0` on the previous target
and applies the current fade to the new target automatically. `get_fade()` returns the current fade factor (`0` to
`fade_transparency`) even when `fade_target` is unset, so custom shaders or 3D overlays (such as the network demo's
lost-connection badge) can match the character's fade. Close-range fade is independent of the optional
`OccludedSilhouette` addon.

| Property | Script default | Meaning |
|---|---:|---|
| `length`, `camera` | 10 m, — | Desired arm length (driven by `OrbitCameraRig` when child of a rig) and direct `Camera3D` child if unset |
| `keep_out_of_geometry`, `probe_radius` | `true`, 0.3 m | Keep camera probe sphere outside masked geometry |
| `collision_mask`, `ignored_groups` | layers 1 + 3, `camera_ignore` | Physics layers and excluded node groups for collision and occlusion |
| `pull_in_on_occlusion`, `min_pull_in_length`, `pull_in_sharpness` | `false`, 2.5 m, `10` | Occlusion pull-in toggle, minimum pull-in length, and inward approach sharpness (`0` is immediate) |
| `occlusion_points`, `occlusion_share`, `occlusion_delay` | 5 points, `0.75`, 0.25 s | Visibility sample offsets, blocked fraction threshold, and delay before pull-in |
| `return_delay`, `return_sharpness` | 0.3 s, `4` | Delay and smoothness when extending back after occlusion clears (`0` is immediate after delay) |
| `fade_target`, `fade_start_length`, `fade_end_length`, `fade_transparency` | —, 1.5 m, 0.7 m, `0.75` | Optional close-range target fade; reaches full `fade_transparency` at `fade_end_length` |
| `debug_draw` | `false` | Draws desired/current arm lengths, probe sphere, and visibility rays (best viewed from another camera) |

Methods and queries on `CameraArm`: `snap()` recomputes collision and repositions the camera without return delays;
`get_current_length()` returns actual arm length after obstacles; `is_pulled_in_by_occlusion()` reports whether target
occlusion is currently pulling the arm inward; `get_fade()` returns the current close-range fade transparency (`0` to
`fade_transparency`).

Automated coverage lives in `tests/camera_checks.gd` and `tests/camera_arm_checks.gd`, exercising follow timing,
toward-camera and sharp-turn guards, post-orbit wait, `rotating_changed`, pitch/zoom alignment, framing profiles,
vertical stair smoothing, obstacle avoidance, pull-in, ignored groups, `get_fade()`, and runtime `fade_target`
switching. `tests/editor_authoring_checks.gd` covers the framing editor.

---

*This page matches Iso & Orbit 2.0.1.*
