# Orbit Camera

[← Documentation index (demo repository)](../../../docs/en/index.md)

**English** · [Español](README.es.md) · [日本語](README.ja.md) · [Português (Brasil)](README.pt_BR.md) · [Русский](README.ru.md) · [Türkçe](README.tr.md) · [简体中文](README.zh_CN.md)

An orbit camera for isometric and top-down games. Follows any `Node3D` target, orbits with RMB + mouse, and zooms with
the mouse wheel along a linked distance/pitch curve, or along the curves of a framing profile shaped in the
**Inspector**. Supports independent automatic yaw follow, pitch alignment, and zoom alignment while running, plus
obstacle collision, optional occlusion pull-in, and close-range target fading.

Part of Iso & Orbit. Tested on Godot 4.7.2 and 4.8. MIT license (see `LICENSE`).
Standalone—requires no other addon.

| Script | Class | Responsibility |
|---|---|---|
| `orbit_camera_rig.gd` | `OrbitCameraRig` (`Node3D`) | Target tracking, RMB orbit (`rotating_changed`), mouse wheel zoom, and optional automatic follow |
| `camera_arm.gd` | `CameraArm` (`Node3D`) | Camera placement, geometry avoidance, optional occlusion pull-in, and close-range fade (`get_fade()`) |
| `orbit_camera_framing.gd` | `OrbitCameraFraming` (`Resource`) | Framing profile: pitch and distance curves over the zoom for `OrbitCameraRig.framing` |
| `editor/`, `plugin.cfg` | — | Editor plugin **Iso & Orbit – Camera**: the framing editor in the rig's **Inspector** |

## Setup

1. Copy this folder to `res://addons/iso_orbit/orbit_camera/`.
2. Open **Project → Project Settings → Input Map** and add `camera_rotate` (RMB), `camera_zoom_in` (mouse wheel up),
   and `camera_zoom_out` (mouse wheel down). Action names are exported properties; missing actions log one error at
   startup and stay inactive.
3. Add the camera subtree beside your moving target (not as its child), assign `CameraRig.target` in the **Inspector**,
   and keep the rig, arm, camera, and ancestors at **Transform → Scale** `(1, 1, 1)`:

   ```text
   Scene
   ├── Character (moving target)
   └── CameraRig (Node3D + orbit_camera_rig.gd; target = ../Character)
       └── CameraArm (Node3D + camera_arm.gd)
           └── Camera3D (Current = On)
   ```

   The rig and arm auto-detect their first direct `CameraArm` and `Camera3D` children (or assign `arm`/`camera`
   explicitly). Leave `Camera3D`'s local transform at identity because `CameraArm` controls it at runtime; in the
   editor the rig previews its startup framing (`start_zoom`, `start_yaw`) without writing preview transforms to the
   saved scene. Enable **Inspector → Camera3D → Current** (demo framing uses 45° FOV and 300 m far plane).
4. Place solid world geometry on physics layer 1 (`CameraArm.collision_mask` defaults to layers 1 and 3, `0b101`, where
   layer 3 holds camera-only blockers such as roofs). Keep characters off this mask, or add `camera_ignore` to bodies
   or prop roots you want ignored. Optionally assign `CameraArm.fade_target` to fade a model root up close (reassigning
   `fade_target` at runtime cleans up transparency on the previous target automatically; `get_fade()` returns the
   current fade value even without `fade_target`).
5. If `target` moves in physics ticks, open **Project → Project Settings → General → Physics → Common → Physics
   Interpolation** (enable **Advanced Settings** in the top-right corner first) and turn it on. The rig tracks
   `target.get_global_transform_interpolated()` in `_process()` and disables its own physics interpolation (inherited
   by arm and camera).
6. Optionally, enable **Iso & Orbit – Camera** under **Project → Project Settings → Plugins** to get the framing
   editor above **Framing** in the rig's **Inspector**. Assign a new `OrbitCameraFraming` there and reshape its pitch
   and distance curves while a slider moves the editor's camera along its path. Profiles work in the game without the
   plugin. To see the view itself, turn on **Cinematic Preview** in the 3D viewport's **Perspective** menu, and tune
   the profile in a scene where the target stands in a real level: right-click the instance that holds the rig in
   the **Scene** dock, choose **Editable Children**, and select its rig (turn it off again before saving). The demo
   repository has a framing stand with objects of known size from 3 m to 100 m ahead (see
   [Camera](../../../docs/en/systems/camera.md#the-framing-editor)).

Script defaults configure manual orbit (all three follow switches off). For the demo hero's tuned follow parameters,
set `follow_time = 1.1 s`, `follow_pitch_angle = −22°`, `follow_pitch_time = 1.1 s`, `follow_zoom_level = 0.55`,
`follow_zoom_time = 1.5 s`, `follow_wait_after_rotate = true`, and `height_follow_time = 0.15 s`, then enable
`follow_movement`, `follow_pitch`, and/or `follow_zoom` as desired. Angles display in degrees in the **Inspector** and
use radians (`deg_to_rad()`) in GDScript.

With `follow_wait_after_rotate = true`, automatic follow pauses after a manual RMB orbit until the target slows down or
`end_follow_wait()` reports a new movement command (`playable_hero.tscn` connects `PointClickMoveInput.run_requested`
to `end_follow_wait()`; do not connect `hold_pending_changed` to `set_follow_paused()`). Keep `sharp_turn_speed` at
half of character turn speed or lower (360°/s for the demo's 720°/s). `get_turn_speed_warning(target_turn_speed)`
checks this against the target's turn speed in radians per second: it returns a warning text, or an empty string when
the settings are fine.

Pausing ends any active RMB orbit and frees the cursor; overlay windows opening over an unpaused game (such as
multiplayer) call `end_rotation()`. Listen to `rotating_changed(rotating)` to react when mouse orbit starts or ends.
You may omit `CameraArm` and parent `Camera3D` directly under `OrbitCameraRig` if obstacle avoidance and fade are not
needed.

Panning defaults to off. Enable `pan_enabled` and bind `camera_pan` to MMB, `camera_pan_modifier` to the physical C
key and `camera_pan_drag` to LMB. By default the modifier requires the drag button. Set `pan_require_button` to false
for C alone, as in the demo. MMB works either way. A menu that leaves the game running can set `pan_input_paused`
until it closes. A focused UI control has priority over the modifier.

At 100% `pan_speed`, moving the mouse 100 pixels moves the focus 2.5 m in the same direction at any zoom or pitch.
Set `pan_inverted` to reverse the direction. The mouse wheel still zooms during a drag.

While panning, the rig captures the mouse and reads relative motion. On `pan_gesture_changed`, check `is_panning()`
and use `get_pan_anchor()` for a fixed pointer in viewport coordinates. `pan_changed` also reports changes to
`can_recenter()`.

With a `CameraArm`, the focus follows the terrain using `height_follow_time`. The arm's
`get_surface_height(at)` returns the highest blocking surface within 100 m above or below the point, using
`collision_mask` and `ignored_groups`. A miss returns `NAN` and the rig keeps the last height. A direct
`Camera3D` child keeps the focus at target height.

The rig sets `CameraArm.target_offset` from the arm origin to the tracked point in world axes. The arm fades the
character by distance to that point. With zero offset the distance equals the arm length. During a pan,
`pull_in_on_occlusion` keeps the shifted focus visible even if an obstacle still hides the character.

## Checks and scope

In the demo repository, run `tests/run_checks.gd -- camera_checks camera_arm editor_authoring` (command in
`docs/en/testing.md`), covering orbit, `rotating_changed`, follow, zoom, framing profiles, collision, occlusion pull-in,
`get_fade()`, runtime `fade_target` cleanup, input ordering, non-destructive editor previews, and the framing editor.

`OrbitCameraRig` requires a `Node3D` target and unscaled ancestors; `CameraArm` queries physics colliders (visual
meshes without collision shapes do not block it).

For the full zoom curve, framing profiles, properties, and occlusion details, see
[Camera](../../../docs/en/systems/camera.md); for transferring the hero, see
[Integration](../../../docs/en/integration.md#taking-the-demos-hero-into-your-project) and
[Project setup](../../../docs/en/project-setup.md).

---

*This page matches Iso & Orbit 2.0.1.*
