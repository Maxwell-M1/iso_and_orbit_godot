# Interactables Changelog

## 2.0.0

- Added `Interactable` (`Area3D`): click/hover volume with configurable physics layer, priority tie-breaking,
  unified `can_interact()` range and group validation, `pick_nearby()` priority/distance/hysteresis/facing
  selector over any targets' positions and priorities, `get_closest_navigation_point()`, `approach_point` and
  navigation fallback, optional proximity tracking (`actor_entered_range`,
  `actor_exited_range`), and non-destructive `material_overlay` highlights supporting independent named sources
  (`set_hovered()`, `set_highlight_source()`). The Inspector reverts its collision layer, mask, and monitoring to the
  click layer, no mask, and no monitoring.
- Added `InteractablePointer`: camera raycast hover controller with wall occlusion checking, priority sorting,
  UI/cursor-mode suppression, cursor shape restoration, frame-throttled updates on mouse, camera, or target motion,
  a fresh pick after a pause or a return to the tree, `hovered_changed(null)` for a freed hovered object, and
  `get_debug_facts()` for a debug panel.
- Added `InteractableDebugView`: optional 3D overlay of click volumes, approach points, and ranges, drawn a little
  toward the camera (`lift_toward_camera`) so that lines on the ground do not flicker as the view moves, and under
  other see-through things so that they never cover the text of a sign. It marks an approach spot only for an
  object that has one (`approach_point` or `proximity_area`).
- `Interactable`, `InteractablePointer`, and `InteractableDebugView` keep working when a game moves them to another
  parent.

See the [migration guide from 1.3.0](../../../docs/en/migration-2.0.md) in the demo repository.
