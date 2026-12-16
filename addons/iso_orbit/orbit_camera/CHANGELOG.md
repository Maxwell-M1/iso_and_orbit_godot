# Orbit Camera Changelog

## 2.0.1

- Allow the controller to take over mouse capture when the player releases RMB while still holding LMB.
  This prevents the pointer from flashing at the center of the window on macOS.

## 2.0.0

- Fixed a script dependency cycle that kept camera resources in memory on exit in Godot 4.7.2.
  The Inspector still makes arm length read-only under a rig.
- Added `end_rotation()` to release mouse capture when a window opens while the game keeps running.
- Added optional camera panning with two gestures, adjustable speed, a radius around the target and a level boundary.
- Turn off `pan_require_button` to pan with the modifier alone. The direct pan binding works in both modes.
- Panning captures the mouse and restores it at the press position on release. `get_pan_anchor()` reports that
  position while the gesture is active.
- The camera follows the mouse at the same sensitivity at any zoom and pitch. Enable `pan_inverted` to reverse it.
- Added smooth recentering on movement, on release or through `recenter()`. A new drag interrupts the return.
- Existing rigs keep their controls until `pan_enabled` is turned on.
- Added framing profiles: an `OrbitCameraFraming` resource holds the pitch and the distance as curves over the zoom,
  and `OrbitCameraRig.framing` uses them in place of the rig's pitch and distance settings. Clearing it, also while
  playing, brings those settings back.
- Added `OrbitCameraRig.get_zoom_pitch()`, `get_zoom_distance()`, and `set_editor_preview_zoom()`.
- Added the editor plugin **Iso & Orbit – Camera**: a framing editor in the rig's **Inspector** with pitch, distance,
  and ground-in-view graphs along the camera's path from the top down, a side view, undoable point editing, and a
  slider that moves the editor's camera preview along the path.
- Added `OrbitCameraRig.get_turn_speed_warning(target_turn_speed)` for validating sharp-turn thresholds against a
  target's turn speed in radians per second.
- Added `OrbitCameraRig.rotating_changed`, emitted when the player starts or stops rotating the camera.
- Added `CameraArm.get_fade()`: the fade factor, also without a `fade_target`. Changing or clearing `fade_target`
  while faded makes the old target opaque and the new one see-through at once.

### Camera controls carried forward from 1.1.0 through 1.3.0

The rig orbits a target and zooms with the wheel. The arm shortens at obstacles, returns smoothly and can
fade the target at close range. Since 1.1.0, automatic following has separate times for turning, tilt and
height, a turn speed limit and a pause after manual rotation. A reversal or a teleport does not swing the
view. Clicking to move leaves following active. The editor previews the starting view without saving the
preview transforms into the scene.

See the [migration guide from 1.3.0](../../../docs/en/migration-2.0.md) in the demo repository.
