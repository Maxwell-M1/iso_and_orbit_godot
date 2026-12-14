# Click to Move → Interactables Changelog

## 2.0.0

- Added `ClickToInteract`: intercepts clicks on hovered `Interactable` nodes through `PointClickMoveInput.click_filter`,
  routes a `NavigationMover` to the approach point (including moving targets), validates navigation reachability before
  starting, cancels cleanly on competing movement or target loss, and delegates activation to `interact_action` or
  `Interactable.interact()`. It keeps a `click_filter` the game set before it (with a warning), keeps working when
  moved to another parent, and reports `get_debug_facts()`.

See the [migration guide from 1.3.0](../../../docs/en/migration-2.0.md) in the demo repository.
