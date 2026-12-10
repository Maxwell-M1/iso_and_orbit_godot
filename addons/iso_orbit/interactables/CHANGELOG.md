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
- Added `InteractableDebugView`: optional 3D overlay of click volumes, approach points, and ranges.
- `Interactable`, `InteractablePointer`, and `InteractableDebugView` keep working when a game moves them to another
  parent.
