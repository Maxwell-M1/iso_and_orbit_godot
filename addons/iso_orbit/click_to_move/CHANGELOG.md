# Click to Move Changelog

## 2.0.1

- On macOS, holding LMB now steers with relative mouse motion so the pointer stays inside the game.
  A game can draw the visible cursor at the aim. Losing focus cancels the hold.

## 2.0.0

- The package works independently of the character controller. For a `GroundCharacter`, use the new
  `NavigationMoverDrive` adapter. Keep the mover under the body and put the drive beside it.
- Added `NavigationMover.command_given`, `apply_command()` and `MoverState` for recording and replaying
  movement, including the path.
- Added `NavigationMover.get_distance_left()`: the remaining distance along the path; right after `move_to()`, before
  the new path is searched, the straight distance to the new destination.
- Added `PatrolController.state_changed` and `get_blocker()`.
- Added `PointClickMoveInput.hold_ended` and `is_holding()`. Every `hold_started` gets its `hold_ended`, also when a
  release and a new press come between two physics ticks.
- Added `PointClickMoveInput.HoldSteer`, `get_hold_steer()` and `hold_steer_changed`: what steers a hold (the cursor,
  the camera or looking around), for feedback such as a controls hint. The run is steered by the same answer.
- `ClickMarker.show_at()` takes an optional ground normal, so the marker lies flat on a slope.
- Fixed steering and the path's end points on tilted navigation meshes.
- `NavigationPathView` extends `Node3D` instead of `MeshInstance3D` and draws its line with an internal child. The
  Inspector shows only its own settings, and a set-up path view no longer gets a warning in the editor. A path view
  saved with 1.3.0 asks for the new type: use **Change Type...** in the Scene dock and pick `Node3D`.
- `NavigationMover` finds the end of a straight run of its path once per waypoint instead of every tick.
- Added `PointClickMoveInput.click_filter`: optional `Callable(screen_position: Vector2) -> bool` checked on
  `move_action` presses (when `camera_steer_action` is not held) so an adapter can consume presses over interactables
  without starting click-to-move or hold steering.

See the [migration guide from 1.3.0](../../../docs/en/migration-2.0.md) in the demo repository.
