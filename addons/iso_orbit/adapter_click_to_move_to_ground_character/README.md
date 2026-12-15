# Click to Move → Ground Character

[← Documentation index (demo repository)](../../../docs/en/index.md)

Adapter connecting `NavigationMover` (`addons/iso_orbit/click_to_move/`) to `GroundCharacter`
(`addons/iso_orbit/ground_character/`). Neither addon depends on the other: `GroundCharacter` queries its
`CharacterDrive` (`GroundCharacter.drive`) each physics tick, and `NavigationMoverDrive` satisfies that interface using
a `NavigationMover`. Copy this adapter when characters move via click-to-move, camera-relative WASD, or navigation-based
AI; omit it if you drive `GroundCharacter` with a custom `CharacterDrive`.

Part of Iso & Orbit. Tested on Godot 4.7.2 and 4.8. MIT license (see `LICENSE`).

## Contents

| File | Class | Responsibility |
|---|---|---|
| `navigation_mover_drive.gd` | `NavigationMoverDrive` (`Node`) | Bridges `NavigationMover` to `GroundCharacter`: computes horizontal velocity and facing each physics tick, forwards commands to the character, applies sprint multipliers, exposes locomotion speeds for animation blends, and captures/restores drive state for replays |
| `navigation_mover_drive_state.gd` | `NavigationMoverDriveState` (`RefCounted`) | Typed drive snapshot wrapping `MoverState`; full state includes the navigation path, the owning client's prediction snapshot omits the path, and remote network replicas need none of it |

Requires `addons/iso_orbit/click_to_move/` and `addons/iso_orbit/ground_character/`.

## Setup

1. Copy this folder alongside `click_to_move` and `ground_character` into `res://addons/iso_orbit/`.
2. In the **Scene** dock, under your `GroundCharacter` body (alongside its `NavigationMover`), add a `Node` with
   `navigation_mover_drive.gd`. In the **Inspector**, assign the drive's `mover` property to `NavigationMover` and set
   the character's `drive` property to the drive node:

   ```
   Player           CharacterBody3D with ground_character.gd; drive = Drive
   ├── NavigationMover
   └── Drive        navigation_mover_drive.gd; mover = NavigationMover
   ```

3. Issue commands to `NavigationMover` as usual: `PointClickMoveInput`, `PatrolController`, or custom AI call
   `move_to()`, `steer()`, and `stop()`. `GroundCharacter` follows the mover's velocity, sprints when `sprint_requested`
   is `true`, and rotates its model toward the mover's facing direction.

If `mover` is unassigned or does not share the same parent `GroundCharacter`, `NavigationMoverDrive` displays a
configuration warning in the **Scene** dock. Scenes saved before Iso & Orbit 2.0 that still reference the removed
`GroundCharacter.mover` property log a one-time migration message on load and show the same hint as a configuration
warning.

## Checks and scope

In the demo repository, run `tests/run_checks.gd -- drive replay` using the command in `docs/en/testing.md`. These
suites verify command forwarding, speed and sprint multipliers, typed state capture/restoration, and deterministic
replay with `GroundCharacter`.

Both `NavigationMover` and `NavigationMoverDrive` must be direct children of the same `GroundCharacter`. The adapter
supplies horizontal velocity and facing only; gravity, jumping, stairs, ledge protection, and body collision remain
`GroundCharacter`'s responsibility. Keep your existing `NavigationMover` settings and node references when migrating
pre-2.0 characters—see `docs/en/migration-2.0.md` for full scene and code migration steps.

## Documentation

In the demo repository: `docs/en/systems/locomotion.md` and `docs/en/integration.md`.

---

*This page matches Iso & Orbit 2.0.0.*
