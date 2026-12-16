# Levels → Network

[← Documentation index (demo repository)](../../../docs/en/index.md)

Adapter connecting `levels` (`addons/iso_orbit/levels/`) to `network` (`addons/iso_orbit/network/`). Neither addon
depends on the other: `network` manages replicated spaces and tells clients which space to follow, while `levels` loads
and swaps level scenes. This adapter bridges them: on the server, each level in a `LevelSet` becomes a `NetSpace`
loaded once for all requesting systems, with spawn-aware travel between levels; on each client, `LevelHost` follows the
player's active level automatically.

The adapter provides mechanisms only—game policy (who travels, group vs. solo travel, arrival spawn choice, and when to
unload empty levels) stays in your game code. Copy it for multi-level multiplayer; omit it in single-player projects.

Part of Iso & Orbit. Tested on Godot 4.7.2 and 4.8. MIT license (see `LICENSE`).

## Contents

| File | Class | Responsibility |
|---|---|---|
| `net_levels.gd` | `NetLevels` (`Node`) | Server: registers `LevelSet` levels as network spaces, deduplicates concurrent level loads, and executes spawn-point travel. Client: drives `LevelHost` to follow the player's current space |
| `net_level_load.gd` | `NetLevelLoad` (`RefCounted`) | Server load handle returned by `load_level()`: emits `ready(space)` or `failed(error)` once and keeps the level loaded until `release()` is called |

Requires `addons/iso_orbit/levels/` and `addons/iso_orbit/network/`. The **Inspector** shows a warning while `session`
is unassigned. `level_set` and `level_host` are checked only when the node enters the tree, so game code can assign them
before adding the node; with neither assigned, the adapter logs a warning.

## Setup

1. Copy this folder alongside `levels` and `network` into `res://addons/iso_orbit/`.
2. On the server, place a `NetLevels` node alongside your `NetSession` and `LevelSet`:

   ```gdscript
   var net_levels := NetLevels.new()
   net_levels.session = session
   net_levels.level_set = $Levels      # a LevelSet
   add_child(net_levels)
   ```

   Levels already in `LevelSet` when the server starts (including `initial_level`) are registered as spaces
   automatically. Levels added later become spaces on `LevelSet.level_made`, before entering their isolated world. Do
   not call `world.add_space()` for them manually.
3. On each client, assign `level_host` instead of `level_set`:

   ```gdscript
   net_levels.session = session
   net_levels.level_host = $LevelHost
   ```

   Register your connection overlay with `NetLevels` so mouse clicks and keyboard focus pass through `LoadingScreen`
   while a level is loading. With `NetConnectionOverlay`, register its panel and set a close message on
   `following_failed` (which ends the client session immediately afterward):

   ```gdscript
   net_levels.register_overlay(overlay.panel)
   net_levels.following_failed.connect(func(_reason: StringName) -> void:
       overlay.set_close_message("The level could not be loaded"))
   ```

### Server API

| Call | Behavior |
|---|---|
| `load_level(path)` | Returns a `NetLevelLoad`. Adds the level to `LevelSet` if not already loaded or loading; concurrent callers share one load. Each handle emits `ready(space)` once the level's objects are active (including if already loaded) or `failed(error)` once, during a world apply phase. Returns `null` with an error if the session is not serving |
| `NetLevelLoad.release()` | Releases this load handle. When all handles release a level added by the adapter before any object moves into it, the adapter unloads the level |
| `travel(node, path, spawn_name, timeout)` | Returns a `NetOperation` (see [Long work](../network/README.md#long-work)) for a runtime-spawned object. Marks the object in transit (`NetWorld.set_in_transit()`) and loads the target level. Once active, finishes in an apply phase and moves the object to the nearest free spot at `spawn_name`, facing the marker's direction. The target may be the object's current level |
| `remove_level(level)` | Removes the level's `NetSpace` first (objects receive `SPACE_REMOVED` in the next apply phase), then removes the level from `LevelSet`. Removing a level from `LevelSet` directly drops its space immediately |
| `get_space(level)`, `get_level(space)` | Converts between a `LevelSet` level root and its `NetSpace` |

Objects transferred into a level (via `travel()` or `NetWorld.move_to_space()`) are parented under the level root
itself—matching client network replicas—never under `LevelSet.get_container()`, because `NetWorld` tracks space
membership under the space's root node.

A player-controlled object stays in transit after arrival until its client finishes syncing the destination level
(`NetWorld.slot_space_synced`), up to `arrival_timeout`. While in transit, the server steps it without player input and
the client renders the server's state instead of predicting. A travel operation cancels automatically if:

- the object changes owner or space, despawns, or its owning player leaves;
- `timeout` expires;
- the target level fails to load;
- `cancel()` is called; or
- a newer `travel()` starts for the same object.

On cancellation, the load handle is released and the in-transit flag clears.

### Client level following

Query the client's current transition stage via `get_following()`:

| Trigger | Client behavior (`get_following()` state) |
|---|---|
| One of the player's controlled objects spawns in or moves to a level | `LevelHost` starts a held load behind its loading screen (`LOADING`) |
| The new level scene is instantiated | Calls `NetWorld.describe_space()`, and the server begins streaming objects (`WAIT_SYNC`) |
| Initial sync for the level completes | `LevelHost` releases the held swap (`SWAPPING`), then finishes (`NONE`) |
| A newer level is announced mid-transition | Cancels the in-progress change and starts loading the newer level |
| Load fails, level objects differ from the server's, or sync exceeds `sync_timeout` while connected | Emits `following_failed(reason)` (`load_failed`, `level_differs`, or `sync_timeout`) and leaves the session |

While a session is active, `NetLevels` sets `LevelHost.pause_game` and `LevelHost.portals_change_level` to `false`,
restoring their previous values when the session stops. Starting a manual `LevelHost.change_level()` during a session is
cancelled with an error. Portals emit `LevelHost.portal_travel_requested` so client code can ask the server (typically
via a network command).

During a level swap, the network replica of the player's character leaves the old level and spawns in the new one. If
your client keeps a persistent hero node (with camera and HUD attached) via `NetWorld.adopt()`, the hero is parked while
loading and reattached automatically on the destination level.

| Setting | Default | Purpose |
|---|---|---|
| `arrival_timeout` | `30.0` s | Server: maximum time a player-controlled object remains in transit after arriving on a new level |
| `sync_timeout` | `15.0` s | Client: maximum connected time spent waiting for a described level to finish initial sync (outages do not consume this timer) |

## Demo travel policy

In the demo repository, travel rules live in game code rather than this addon: `gdscript/network/demo_travel_policy.gd`
(`DemoTravelPolicy`), placed alongside `NetLevels` on both server and clients. When a player confirms a portal, the
client sends a `travel` command carrying the portal's path. The server verifies that the portal belongs to the
character's current level, allows that traveller, and currently overlaps the character before initiating `travel()`.

| Policy setting | Default | Behavior |
|---|---|---|
| `travel_together` | `true` | Any portal travel brings every player on that level along, and newcomers spawn on the group's active level. When `false`, players travel independently and newcomers spawn on `LevelSet.initial_level` |
| `character_kind` | `&"hero"` | Kind spawned for each newcomer at a free spot on the arrival level's `default` spawn point; leave empty to spawn characters in your own code |
| `newcomers_near_host` | `true` | Spawns newcomers beside the local host's character on the host's level. Falls back to the spawn point if there is no active host (dedicated server), the host is in transit, everyone is travelling together, or no free spot exists nearby |
| `empty_level_delay` | `5.0` s | Grace period before unloading a level once all players leave it. The active arrival level and levels targeted by in-flight travels are never unloaded |

Games with different rules write their own policy on top of the same `NetLevels` calls.

## Checks and scope

In the demo repository, run `tests/run_checks.gd -- net_levels net_travel` using the command in `docs/en/testing.md`:

- `net_levels_checks.gd`: levels as spaces, shared loads, spawn-point travel and cancellation, client following across
  every stage, superseding announcements, failures, outages, local session pause, and clicking **Leave** on
  `NetConnectionOverlay` through `LoadingScreen`.
- `net_travel_checks.gd`: demo travel policy (solo and group travel, newcomers joining mid-load, target changes
  mid-load, level removal mid-load, disconnecting players, NPCs entering portals, real ENet travel on `127.0.0.1`, and
  lost-connection badges).
- `net_travel_random_checks.gd`: 30 seeded travel scenarios under packet loss, latency, and jitter.

The server keeps one scene copy of each level (`LevelSet` holds one instance per scene file). Each client instantiates
its own local scene copy from the same file, so server and clients must ship matching level scenes. Background loading
follows the limits documented in `addons/iso_orbit/levels/README.md`.

## Documentation

In the demo repository: `addons/iso_orbit/network/README.md`, `addons/iso_orbit/levels/README.md`, and
`docs/en/systems/levels.md`.

---

*This page matches Iso & Orbit 2.0.1.*
