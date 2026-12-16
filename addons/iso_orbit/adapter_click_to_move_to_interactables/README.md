# Click to Move → Interactables

[← Documentation index (demo repository)](../../../docs/en/index.md)

Adapter connecting `PointClickMoveInput` and `NavigationMover` (`addons/iso_orbit/click_to_move/`) to
`InteractablePointer` and `Interactable` (`addons/iso_orbit/interactables/`). Neither standalone addon depends on the
other: `ClickToInteract` installs a lightweight `PointClickMoveInput.click_filter`, walks the character to a clicked
`Interactable`'s approach position, re-targets moving objects, and delegates activation on arrival.

Part of Iso & Orbit. Tested on Godot 4.7.2 and 4.8. MIT license (see `LICENSE`).

## Contents

| File | Class | Responsibility |
|---|---|---|
| `click_to_interact.gd` | `ClickToInteract` (`Node`) | Intercepts LMB presses over interactables without placing a ground marker or starting hold steering; activates immediately if already in range (or already at an authored `approach_point`), checks navigation reachability before moving, tracks moving targets, cancels on competing movement or target loss, and calls `interact_action` or `Interactable.interact()` on arrival |

Requires `addons/iso_orbit/click_to_move/` and `addons/iso_orbit/interactables/`.

## Setup

1. Copy this folder alongside `click_to_move` and `interactables` into `res://addons/iso_orbit/`.
2. In your player scene, add `InteractablePointer` and `ClickToInteract`, and assign `pointer`, `move_input`, and
   `mover` in the **Inspector**:

   ```
   Hero
   ├── Character            (contains NavigationMover)
   ├── PlayerInput          PointClickMoveInput
   ├── InteractablePointer  InteractablePointer (camera = Camera3D)
   └── ClickToInteract      ClickToInteract (pointer, move_input, mover)
   ```

3. Optionally connect `approach_started` to `OrbitCameraRig.end_follow_wait()` and `ClickMarker.fade_out()`.
4. In single-player games, leave `interact_action` empty to call `Interactable.interact(actor)` directly upon arrival.
   In networked games, assign `interact_action` so activations forward to your server command policy instead of mutating
   network replicas locally.
5. If `move_input` already has a `click_filter` of the game, `ClickToInteract` keeps it and warns: clicks on
   interactables then walk there as clicks on the ground do.

The adapter connects to its nodes whenever it enters the tree and lets go of them when it leaves it, so a game may
move it to another parent. `get_debug_facts()` tells which object the actor is walking to, for a debug panel.

## Checks and scope

In the demo repository, run `tests/run_checks.gd -- interactables` and `tests/run_checks.gd -- net_demo_objects`
(command in `docs/en/testing.md`).

`ClickToInteract` never performs game-specific actions itself and sends ordinary `NavigationMover.move_to()` / `stop()`
/ `face()` commands, so client-side prediction and server replication continue to work without custom network movement
code.

---

*This page matches Iso & Orbit 2.0.1.*
