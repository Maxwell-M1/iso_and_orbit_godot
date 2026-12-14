# Levels changelog

## 2.0.0

- Added `LevelSet` for games that keep several levels loaded. Each level has its own 3D world.
- Added `LevelHost.pause_game`, `portals_change_level` and `portal_travel_requested` so the game can decide
  when to pause or travel. If you override `change_level()`, accept the optional fourth argument `held` and
  forward it to the base method. Calls with three arguments still work.
- Added `SpawnPoint.find()` and a search for free ground around a marker or another character. Players arriving
  in the same physics tick reserve separate places. The search respects `spacing` and `keep_out_of_areas`.
- Added `LevelPortal.has_body()` and `is_traveller()` to check who can use a portal.
- Unloading a 3D world now releases the collision shapes reserved by its spawn points.

See the [migration guide from 1.3.0](../../../docs/en/migration-2.0.md) in the demo repository.
