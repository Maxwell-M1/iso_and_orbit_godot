# Click to Move Changelog

## 2.0.0

- Added `NavigationMover.get_distance_left()`: the remaining distance along the path; right after `move_to()`, before
  the new path is searched, the straight distance to the new destination.
- Added `PatrolController.state_changed` and `get_blocker()`.
- Added `PointClickMoveInput.hold_ended` and `is_holding()`. Every `hold_started` gets its `hold_ended`, also when a
  release and a new press come between two physics ticks.
- Added `PointClickMoveInput.HoldSteer`, `get_hold_steer()` and `hold_steer_changed`: what steers a hold (the cursor,
  the camera or looking around), for feedback such as a controls hint. The run is steered by the same answer.
- `ClickMarker.show_at()` takes an optional ground normal, so the marker lies flat on a slope.
- Fixed steering and the path's end points on tilted navigation meshes.
- `NavigationMover` finds the end of a straight run of its path once per waypoint instead of every tick.
