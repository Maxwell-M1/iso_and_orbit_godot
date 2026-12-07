# Ground Character Changelog

## 2.0.0

- Added `GroundSurface` and `GroundCharacter.get_ground_surface(point, above, below)`, `get_ground_normal()` and
  `get_ground_angle()`. A character in `SimulationMode.REPLICA` reports them for the ground under its shown state.
- Added `LedgeGuard.is_constraining()` and the `constraining_changed` signal. After a restored state and replayed
  ticks the guard tells only a change against what it told last (`notify_restored()`, `set_replaying()`,
  `notify_replayed()`, called by `GroundCharacter`); `restore_state()` brings no ledge signal.
- `CharacterMonitor.character` can be changed during play; the monitor follows the new character.
- Fixed: a `CharacterMonitor` under its character with no character set connected its signals twice.
