# Ground Character to Network Changelog

## 2.0.0

- Added `GroundCharacterNetCodec` to replicate character state, predict movement on the owning client and
  reconcile it with the server. Remote characters use the same signals as local characters for animation and sound.
- Added `GroundCharacterNetInput` to capture movement, sprint and jump requests each physics tick and replay
  inputs after a correction. Assign both components to a player character's `NetSchema`.

See the [migration guide from 1.3.0](../../../docs/en/migration-2.0.md) in the demo repository.
