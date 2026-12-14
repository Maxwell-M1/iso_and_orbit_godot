# Levels to Network Changelog

## 2.0.0

- Added `NetLevels`. On the server it registers levels as network spaces and moves players to free places at
  their destination. On each client it tells `LevelHost` which level to show.
- Concurrent requests for the same level share one load. Keep the `NetLevelLoad` handle until you no longer
  need the level, then call `release()`.
- Added a missing-session warning in the Inspector and a level-binding warning when the adapter enters the tree.

See the [migration guide from 1.3.0](../../../docs/en/migration-2.0.md) in the demo repository.
