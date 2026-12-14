# Click to Move to Ground Character Changelog

## 2.0.0

- Added `NavigationMoverDrive` to connect `NavigationMover` to `GroundCharacter`. When upgrading from 1.3.0, add
  the drive beside the mover, assign the mover to `NavigationMoverDrive.mover` and set `GroundCharacter.drive`
  to the new node.
- Added `NavigationMoverDriveState` for replay and prediction. Full snapshots include the navigation path.
  Prediction snapshots for the owning client omit it.

See the [migration guide from 1.3.0](../../../docs/en/migration-2.0.md) in the demo repository.
