# Ground Character Changelog

## 2.0.0

- `GroundCharacter` now takes a `CharacterDrive`. To keep using `NavigationMover`, install
  `adapter_click_to_move_to_ground_character`, assign the mover to `NavigationMoverDrive.mover` and assign
  the drive to `GroundCharacter.drive`. The old `mover` property only reports scenes that still need this change.
- Added manual simulation and replica display alongside automatic simulation. Use commands and
  `CharacterState` snapshots to record, restore and replay movement. Tick components can save their own state.
- Added stamina snapshots and manual recovery through `advance()`. A character can change its appearance
  through `CharacterAppearance.look`.
- Added `GroundSurface` and `GroundCharacter.get_ground_surface(point, above, below)`, `get_ground_normal()` and
  `get_ground_angle()`. A character in `SimulationMode.REPLICA` reports them for the ground under its shown state.
- Added `LedgeGuard.is_constraining()` and the `constraining_changed` signal. After a restored state and replayed
  ticks the guard tells only a change against what it told last (`notify_restored()`, `set_replaying()`,
  `notify_replayed()`, called by `GroundCharacter`); `restore_state()` brings no ledge signal.
- `CharacterMonitor.character` can be changed during play; the monitor follows the new character.
- Fixed: a `CharacterMonitor` under its character with no character set connected its signals twice.

See the [migration guide from 1.3.0](../../../docs/en/migration-2.0.md) in the demo repository.
