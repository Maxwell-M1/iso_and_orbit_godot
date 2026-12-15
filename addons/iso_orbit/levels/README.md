# Levels

[← Documentation index (demo repository)](../../../docs/en/index.md)

**English** · [Español](README.es.md) · [日本語](README.ja.md) · [Português (Brasil)](README.pt_BR.md) · [Русский](README.ru.md) · [Türkçe](README.tr.md) · [简体中文](README.zh_CN.md)

Persistent level transitions behind a loading screen while the player's character, camera, and UI stay alive: a level
host that loads the next level asynchronously, swaps scenes, and reports each phase via signals; portals with
optional confirmation; collision-aware spawn points; multi-world server level hosting; and a loading screen featuring a
blurred capture of the last frame, level title, monotonic progress bar, and tips.

Part of Iso & Orbit. Tested on Godot 4.7.2 and 4.8. MIT license (see `LICENSE`).

## Contents

| File | Class | Responsibility |
|---|---|---|
| `level_host.gd` | `LevelHost` (`Node3D`) | Owns the active level; `change_level(path, spawn_name, title, held)` loads asynchronously, swaps scenes, and emits lifecycle signals; held changes pause at `level_built` until `release_change()`, and `cancel_change()` aborts at any stage; forwards portal overlaps (including portals added dynamically) as `portal_entered` and `portal_exited` |
| `level_set.gd` | `LevelSet` (`Node`) | Hosts multiple levels simultaneously, each in an isolated physics/navigation world (`SubViewport`), for servers whose players occupy different levels: background loading, removal, lifecycle signals, pre-positioned transfers (`move_into()`), and node-to-level lookup |
| `level_portal.gd` | `LevelPortal` (`Area3D`) | Level exit trigger: detects travellers, travels via `travel()` or immediately when `auto_travel` is `true`, displays `title` on an optional sign, and exposes `has_body()` and `is_traveller()` |
| `spawn_point.gd` | `SpawnPoint` (`Marker3D`) | Named arrival point facing along the marker's −Z axis; `find_free_place()` and `find_free_place_around()` place multiple characters `spacing` apart outside overlapping bodies and monitoring areas (`keep_out_of_areas`) |
| `loading_screen.gd`, `loading_screen.tscn`, `loading_background.gdshader`, `loading_screen_theme.tres` | `LoadingScreen` (`CanvasLayer`) | Transition overlay: blurred, darkened, slowly zooming snapshot of the last frame, level title, non-regressing progress bar, and tips; blocks gameplay input while visible except for controls registered via `let_input_through()` |

Standalone—requires no other addon. `LevelHost` has no dependency on characters, cameras, or UI; your main scene
connects them through its signals.

## Setup

1. Copy this folder to `res://addons/iso_orbit/levels/`.
2. In your persistent main scene, add a `Node3D` with `level_host.gd` and instance the starting level as its child. The
   host uses `initial_level` if assigned in the **Inspector**, or its first `Node3D` child otherwise. If the host has
   other `Node3D` children (such as markers or lights), assign `initial_level` explicitly to avoid a warning. Place the
   character, camera, and UI alongside `LevelHost`, never inside a level scene.
3. Instance `loading_screen.tscn` in the main scene and assign it to `LevelHost.loading_screen` in the **Inspector** (or
   leave it empty to switch levels without a loading screen).
4. In each level scene, add a `Marker3D` with `spawn_point.gd` on the ground and set `spawn_name` to `default`, plus
   additional named spawn points for portal arrivals.
5. For each portal, add an `Area3D` with `level_portal.gd` and a `CollisionShape3D`. Ensure its `collision_mask`
   includes the character's collision layer, and set `target_level` (scene file path), `target_spawn`, and `title` in
   the **Inspector**. Add the character's body to the `player` group (or change `traveller_group` to match).
6. Connect `LevelHost` signals in your main scene script:
   - `level_change_started`: hide elements that should not appear in the loading snapshot (such as action prompts or
     debug markers) and disable gameplay input;
   - `level_loaded(level, spawn)`: move the character to `spawn` (use `GroundCharacter.teleport()` to avoid
     interpolation smear) and orient the camera;
   - `level_change_finished`: restore gameplay input;
   - `level_change_failed(path, error)`: restore gameplay input and hidden UI; the current level remains active. On
     failure only this signal fires—never `level_change_finished`;
   - `level_change_cancelled(path)` (if you call `cancel_change()`): handle like failure;
   - `portal_entered(portal)` and `portal_exited(portal)`: show and hide your travel action prompt, calling
     `portal.travel()` on confirmation.

`LevelHost` does not emit signals for the initial level; initialize it in your main scene's `_ready()` using
`get_current_level()` and `find_spawn_point()`.

### Transitions, cancellation, and pause behavior

By default, portals wait for confirmation: your game shows an action prompt and calls `portal.travel()`. When
`auto_travel` is `true`, the portal triggers as soon as a valid traveller enters (useful for doorways or map borders).
Transitions begin deferred right after the request so portals can safely trigger from physics overlap callbacks.

During a standard transition, `LevelHost` pauses the scene tree for loading and scene swapping, waits while paused for
the navigation map to incorporate the new level, unpauses, and renders a few frames behind the loading screen so shaders
compile out of sight before the screen fades out. Key settings: `min_loading_time` (0.6 s minimum screen duration),
`warmup_frames` (3 frames rendered behind the screen), and `navigation_timeout` (2 s maximum wait for navigation map
readiness). Query active transitions with `is_changing()`.

`change_level()` returns `ERR_BUSY` if a transition or host tree departure is already in progress, or
`ERR_FILE_NOT_FOUND` / `ERR_INVALID_PARAMETER` for an invalid scene path. Asynchronous failures keep the current level,
emit `level_change_failed`, and allow subsequent requests to reload the scene fresh. `LevelHost` releases only the pause
it owns—open any pausing modal window only after `level_change_finished`. All screen animations and waits use real time,
independent of `Engine.time_scale`.

A request accepted while `LevelHost` is outside the scene tree waits until the host enters (or re-enters) the tree and
starts after initialization. Leaving the tree again cancels the queued resume, and freeing a waiting host collects its
pending load. After a request completes, a retained host is immediately ready for the next transition.

`LevelHost` advances its state machine on `SceneTree.process_frame` without coroutines. Two additional signals bracket
the scene swap: `level_built(level)` fires once the new level is instantiated (before entering the tree), and
`level_leaving(level)` fires immediately before the old level exits. Passing `held = true` to
`change_level(path, spawn_name, title, true)` pauses the transition at `level_built` until `release_change()` is called
(used in network play while waiting for the server to finish syncing the level). Calling `cancel_change()` aborts at any
stage and emits `level_change_cancelled(path)`: before `level_leaving`, the old level stays and the newly built one is
freed; after `level_leaving`, the new level stays and remaining waits end immediately; cancellation requested mid-swap
fires right after `level_loaded`. In every case, the owned pause ends, the loading screen closes, and a new transition
can start directly from the signal handler. When no transition (or no held transition) is active, `cancel_change()` and
`release_change()` return `ERR_DOES_NOT_EXIST`.

### Multi-world servers, spawn placement, and edge cases

For networked games, set `pause_game` to `false` so gameplay continues behind the loading screen for other players, and
set `portals_change_level` to `false` so portals emit `portal_travel_requested(portal)` instead of switching locally
(allowing the client to ask the server).

On a server, `LevelSet` hosts each level inside its own isolated world: `initial_level` enters immediately,
`add_level(path)` loads additional levels asynchronously (emitting `level_made` before the level enters its world so the
server can register it, then `level_added`), `remove_level()` removes a level and its contents after `level_leaving`,
and `move_into(node, level, at)` transfers a body into another level at transform `at` before entering the target world.
Levels are matched by canonical scene file regardless of path syntax (`LevelSet.file_of()` normalizes `uid://` and
`..` paths).

`SpawnPoint.find_free_place(body)` finds the nearest unobstructed spot for an arriving character. Pending arrivals
reserve their enabled collision shapes until the next physics tick across all spawn points in the same world, preventing
simultaneous arrivals from overlapping larger bodies. For a body that will rotate upon arrival,
`find_free_place_with_basis(body, body_basis, ignored = [])` tests and reserves its future global basis (including
scale) without mutating the body; the standard query uses its current basis (attached world orientation including any
rotated parent, or local basis if not yet in the tree). When `keep_out_of_areas` is `true` (default), spots overlapping
monitoring areas whose mask matches the body's layer—such as portals, interaction zones, or discovery zones—are
rejected. `SpawnPoint.find_free_place_around(near, origin, body, body_basis)` runs the same search around any transform
in `near`'s world using shared reservations, returning `NAN` if no spot is free so the caller can decide how to handle
crowding.

`LevelPortal.has_body(body)` checks live shape overlap at the current transform, working even on the same frame a
character moves and immediately returning `false` once the body moves to another level. Portal subscriptions track the
active level: a reparented portal reports only to its new host, and an occupied portal leaving its level dismisses its
travel action prompt.

Freeing a `LevelHost` or `LevelSet` while a background load is active (including on exit) waits for the load to finish
so background threads do not leave errors at shutdown. When a host leaves the tree, it cancels its active transition,
releases its pause, disconnects unfinished navigation waits, and releases its loading screen and input capture.
Cancellation targets the screen instance that was actually opened, preserves newer screen operations, calls a custom
screen's public `close()` without waiting for an outdated `open()`, and avoids dispatching duplicate closes. If an
optional loading screen is freed mid-transition, the surviving host completes the transition without it.

### Loading screen customization

`LoadingScreen.open(title)` and `close()` start asynchronously and return immediately. `LevelHost` tracks progress via
`is_covering()` (signal `covered`) and `is_open()` (signal `gone`); custom subclasses overriding `open()` or `close()`
must preserve this contract. The screen captures the viewport two frames after `open()`. Opening it again while already
visible or fading out keeps the existing snapshot and fades back in smoothly from the current alpha.

For overlays that must stay interactive during loading (such as a lost-connection panel), call
`let_input_through(control)` so mouse events over `control` and non-mouse events while focus sits inside `control`
reach the UI (note that such events also pass through `_input()` on nodes earlier in the tree; anything the UI leaves
unhandled is consumed by the screen's shortcut and unhandled-input handlers). Call `stop_letting_through(control)` to
stop forwarding.

Visual styling lives in `loading_screen_theme.tres` (`LoadingTitle`, `LoadingBar`, and `LoadingTip` theme type
variations). Assign another theme to the screen root, or copy `loading_screen.tscn` to build your own layout—the script
expects a `Root` node and unique-named `Background`, `Title`, `Bar`, and `Tip` nodes. Add strings to `tips` to display
loading tips; each tip is translated and optionally passed through `tip_format` (for example, `InputNames.format` from
`ui_screens` turns `{sprint}` into the currently bound key).

## Example, checks, and scope

With `LevelHost` wired to your main scene, start a local transition with:

```gdscript
var error := host.change_level("res://levels/island.tscn", &"dock", "Island")
if error != OK:
	print("Level change did not start: ", error_string(error))
```

Handle `level_change_failed` for errors that occur asynchronously after `change_level()` returns `OK`.

In the demo repository, run `tests/run_checks.gd -- level_checks` using the command in `docs/en/testing.md`. This suite
verifies loading and failure paths, portals, spawn placement, isolated worlds, cancellation and tree re-entry, loading
screen ownership, and main-scene placement behavior.

Every level root must be a `Node3D`. `LevelHost` manages one active level at a time; `LevelSet` provides isolated worlds
but does not replicate objects or spawn players. `find_free_place()` searches a finite grid around the marker and logs a
warning if no spot fits, so leave enough open ground around spawn points for your expected player count. `LoadingScreen`
captures the viewport it lives in—place it in the player's visible viewport, never inside a server-only world.

> **Godot 4.7 note:** Background-loading a level that loads a shader include (or another resource) for the first time
> inside the loader thread leaks an object on exit (`godotengine/godot#120661`). Preload shared shader includes at
> startup in an autoload. The demo does this for its world shader includes, and `tests/run_checks.gd -- level_load_leak`
> verifies each level in a dedicated process for exit leaks.

## Documentation

In the demo repository: `docs/en/systems/levels.md` and `docs/en/integration.md`.

---

*This page matches Iso & Orbit 2.0.0.*
