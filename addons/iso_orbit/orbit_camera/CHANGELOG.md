# Orbit Camera Changelog

## 2.0.0

- Added `OrbitCameraRig.get_turn_speed_warning(target_turn_speed)` for validating sharp-turn thresholds against a
  target's turn speed in radians per second.
- Added `OrbitCameraRig.rotating_changed`, emitted when the player starts or stops rotating the camera.
- Added `CameraArm.get_fade()`: the fade factor, also without a `fade_target`. Changing or clearing `fade_target`
  while faded makes the old target opaque and the new one see-through at once.
