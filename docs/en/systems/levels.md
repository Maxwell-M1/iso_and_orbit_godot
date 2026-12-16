# Levels

[← Documentation index](../index.md)

How levels are managed and swapped: `LevelHost` and `LoadingScreen`, `LevelPortal` and `SpawnPoint`, `LevelSet` for
multi-level servers, `PlayableHero`, and the demo's three levels. The reusable package is `addons/iso_orbit/levels/`;
`PlayableHero`, `ActionPrompt`, and the game shell (`gdscript/main.tscn`) are demo files assembled from the addons.

## The shell

`gdscript/main.tscn` is the persistent scene that stays loaded across level changes. The active level sits under
`LevelHost`, while the hero and UI remain siblings of `LevelHost` so levels swap around them.

| Node | Class | Responsibility |
|---|---|---|
| `Levels` | `LevelHost` | Holds the active level and performs transitions (`initial_level` names the start level) |
| `Levels/World` | — | Start level (`shared/world/levels/world/world.tscn`), instanced in the editor |
| `Hero` | `PlayableHero` | Player character with input, camera, click marker, and path preview |
| `Hud/ActionPrompt` | `ActionPrompt` | Shared action prompt for teleport pads and usable objects |
| `Hud/Subtitles` | `SubtitleDisplay` | Timed character speech captions |
| `LoadingScreen` | `LoadingScreen` | Full-screen transition overlay shown while levels load |

`gdscript/main.gd` wires them together:

| Signal | Shell action |
|---|---|
| `LevelHost.portal_entered(portal)` | Shows the action prompt for `portal` (unless `auto_travel` is `true`). When overlapping multiple offers, selects by highest `priority` then closest horizontal distance |
| `LevelHost.portal_exited(portal)` | Hides that prompt; if the hero still stands inside another portal or `Interactable`, restores its prompt |
| `ActionPrompt.confirmed(source)` | Verifies the hero can still interact with `source`, then calls `portal.travel()` or activates `Interactable` |
| `LevelHost.level_change_started` | Hides the action prompt, subtitles, and HUD; disables hero controls |
| `LevelHost.level_loaded(level, spawn)` | Restores previously discovered `PointOfInterest` states, connects level character speech to `SubtitleDisplay`, places the hero at `spawn` with the camera behind it, and restores HUD visibility behind the loading screen |
| `LevelHost.level_change_finished` | Re-enables hero controls |
| `LevelHost.level_change_failed` | Restores the HUD, re-enables hero controls, and restores any active portal prompt on the unchanged level |

At startup, the shell places the hero at the start level's `default` spawn point while preserving the camera's initial
`OrbitCameraRig.start_yaw`; arriving through a portal aligns the camera behind the spawn point's −Z facing. Discovered
places are tracked per session by level path and node path: reloading a level marks them via
`PointOfInterest.mark_discovered()` so they are not announced twice (a save system can store the same list).

The `Hero` instance persists across level changes, keeping its stamina, selected look, and floating state.
Teleportation clears active movement and resets camera tracking; saved preferences remain in the `Settings` autoload.

Portals and proximity-tracked `Interactable` nodes (`addons/iso_orbit/interactables/`) share one active prompt in the
shell. When multiple offers overlap, the shell chooses the highest `priority` first and the closest horizontal distance
second (with hysteresis and a slight facing tie-break), updating live as the hero moves and optionally highlighting the
chosen object. A single E press or LMB click on the prompt confirms only the active offer. A level change hides the
prompt, a successful transition clears the list, and a failed transition restores any valid prompt on the current level.

## A level change

When the player stands on a teleport pad and presses E or LMB clicks the action prompt:

1. `portal.travel()` requests the transition. `LevelHost` validates the target scene path, queues a threaded load, and
   returns immediately. The transition starts deferred (outside the physics callback, where nodes cannot leave the
   tree) by emitting `level_change_started`.
2. Unless already paused or `pause_game` is `false`, the host pauses the scene tree (releasing camera cursor capture
   and restoring any hidden cursor).
3. `LoadingScreen` captures the next rendered frame (after the HUD hides), blurs and darkens it, fades in over 0.35 s,
   gently zooms it in by 6%, shows the destination title and a control tip, and begins filling the progress bar.
4. `ResourceLoader.load_threaded_request()` loads the level in the background (progress 0–85%), then instantiates it
   (90%) and emits `level_built(level)`. A held transition (`held = true`) pauses here until `release_change()`.
5. `level_leaving(old_level)` fires, the old level disconnects its portals and leaves the tree to be freed, the new
   level enters the tree, its portals connect, and `level_loaded(new_level, spawn)` fires so the shell places the hero.
   If something unpaused the game during loading, the host re-pauses for the swap.
6. Still paused, the host waits up to `navigation_timeout` (real time) until every `NavigationRegion3D` in the new
   level registers with `NavigationServer3D` (95%). Because the navigation server syncs while paused, paths are ready
   on the first active frame.
7. The host releases its pause and renders `warmup_frames` frames behind the loading screen so shaders compile and the
   hero settles on the ground.
8. Once `min_loading_time` has elapsed since start, the bar reaches 100%, the loading screen fades out, and
   `level_change_finished(level)` fires.

`LevelHost` advances this state machine on `SceneTree.process_frame` without coroutines, so pausing the tree never
stalls its own transition steps.

`LevelHost` properties:

| Property | Default | Meaning |
|---|---|---|
| `initial_level` | — (`World` in the demo) | Child level active at startup (first `Node3D` child if unset; shows a configuration warning in the **Scene** dock if unset with multiple 3D children) |
| `loading_screen` | — (`LoadingScreen` in the demo) | Optional `LoadingScreen` overlay; if empty, swaps occur visibly |
| `min_loading_time` | 0.6 s | Minimum real-time duration the loading screen stays visible (prevents jarring flashes on fast loads) |
| `warmup_frames` | `3` | Frames rendered behind the loading screen after unpausing to let shaders compile and physics settle |
| `navigation_timeout` | 2 s | Maximum real-time wait for all new navigation regions to sync (`0` skips waiting) |
| `pause_game` | `true` | Pause the tree during transitions; set `false` for multiplayer clients that must keep ticking |
| `portals_change_level` | `true` | Automatically call `change_level()` when a portal emits `travel_requested`; set `false` to handle `portal_travel_requested` in game code |

`LevelHost` signals and methods:

| Member | Meaning |
|---|---|
| `level_change_started(path)` | Transition started; the previous level is still active |
| `level_built(level)` | New level instantiated outside the tree; held transitions wait here until `release_change()` |
| `level_leaving(level)` | Previous level is leaving the tree and will be freed at frame end |
| `level_loaded(level, spawn)` | New level is in the tree; move the character to `spawn` while the loading screen still covers the view |
| `level_change_finished(level)` | Transition complete and loading screen faded out |
| `level_change_failed(path, error)` | Transition failed (`ERR_CANT_OPEN` on load error or `ERR_INVALID_DATA` if root is not a `Node3D`); current level stays active. Fires instead of `level_change_finished` |
| `level_change_cancelled(path)` | Transition cancelled via `cancel_change()`; old level stays before `level_leaving`, new level stays after. Fires instead of `level_change_finished` |
| `portal_entered(portal)`, `portal_exited(portal)` | A traveller entered or exited a portal in the active level |
| `portal_travel_requested(portal)` | A portal requested travel (handled automatically when `portals_change_level` is `true`) |
| `change_level(path, spawn_name = &"default", title = "", held = false)` | Validates `path` and starts a transition (`held = true` pauses at `level_built` until `release_change()`) |
| `release_change()` | Resumes a held transition: from `level_built` in the next frame, or without stopping there if it has not reached it yet (returns `ERR_DOES_NOT_EXIST` if none is held) |
| `cancel_change()` | Cancels an active transition at any step (returns `ERR_DOES_NOT_EXIST` if none is running) |
| `get_current_level()` | Active level node, or `null` before initialization |
| `is_changing()` | `true` from an accepted `change_level()` until finished, failed, or cancelled |
| `find_spawn_point(spawn_name = &"default", level = null)` | Finds a named spawn point (see [Spawn points](#spawn-points)) |

The initial level (`initial_level`) does not emit `level_loaded`; initialize it in `_ready()` with
`get_current_level()` and `find_spawn_point()`, as `gdscript/main.gd` does.

Requests made while `is_changing()` is `true` return `ERR_BUSY`. `change_level()` validates paths immediately,
returning `ERR_FILE_NOT_FOUND` for missing files or `ERR_INVALID_PARAMETER` for non-scene paths. Failed loads log an
error, release the host's pause, fade the screen out immediately without waiting for `min_loading_time`, collect the
failed loader entry so retries load fresh, and emit `level_change_failed`.

A held transition (`held = true`) pauses at `level_built` with the old level active behind the loading screen until
`release_change()` is called—used by a network client until the server has sent the level. Calling
`cancel_change()` aborts at any stage: before `level_leaving`, the built level is freed and the old level remains;
after `level_leaving`, the new level stays and remaining waits end immediately (cancellation requested mid-swap fires
right after `level_loaded`). The host releases its pause, begins fading out, and emits `level_change_cancelled` (a new
`change_level()` called inside that handler brings the screen back from its current fade, keeping its picture).

`LevelHost` only releases a pause it created itself. Avoid opening pause-owning menus (`UiRoot`) until
`level_change_finished` (in the demo, `LoadingScreen` blocks F10 while active). Removing `LevelHost` from the tree
mid-transition cancels the transition, disconnects any pending navigation wait, releases its pause, and closes the
loading screen it opened (even if the screen survives as a sibling, without affecting a newer screen owner). A custom
screen still receives its public `close()` while its overridden `open()` is waiting, and never twice. Re-adding a
retained host allows fresh requests, and requests queued before tree entry start upon entry (leaving again cancels
them). A cancelled background load stays owned until collected, and requesting the same file again reuses it. Freeing
`LevelHost` (including on quit) waits for any active threaded load to finish so Godot never leaks pending loader
resources at exit.

If an optional `LoadingScreen` leaves the tree or is freed mid-transition, `LevelHost` continues and finishes the
transition without it. `LoadingScreen` timing and `min_loading_time` run on real wall-clock time regardless of
`Engine.time_scale`. Note that `warmup_frames` hides common first-frame shader work, not all lazy asset stalls—profile
transitions with your actual level content and renderer.

## Portals

`LevelPortal` is an `Area3D` (pad, door, or map boundary). Give it a `CollisionShape3D` and a `collision_mask` that
sees the traveller's layer (layer 2, `characters`); the portal needs no collision layer of its own. `LevelHost` tracks
all portals in the active level, including portals added dynamically at runtime. Moving a portal to another level
transfers its subscriptions, and removing an occupied portal emits `portal_exited` so any active action prompt clears.
If a signal handler moves the portal during `travel_requested`, its former host skips automatic level switching.

| Property | Default | Meaning |
|---|---|---|
| `target_level` | — | Scene path (`res://` or `uid://`) of the destination level; stored as a path rather than a `PackedScene` so levels can link cyclically |
| `target_spawn` | `default` | Destination `SpawnPoint.spawn_name` |
| `title` | — | Destination display name shown in the action prompt, loading screen, and optional sign (translated where displayed) |
| `title_label` | — | Optional `Label3D` above the portal; populated automatically in-game and previewed in the editor without modifying saved scene text |
| `traveller_group` | `player` | Group allowed to use this portal (checked via `is_traveller(body)` locally and on network servers, so players' characters must belong to it) |
| `auto_travel` | `false` | Trigger travel immediately on entry without showing an action prompt |

Common configurations:

- **Confirmation pad (demo default):** `auto_travel = false`. Emits `traveller_entered`/`traveller_exited` (forwarded
  as `LevelHost.portal_entered`/`portal_exited`); the shell displays "E Teleport to <place>" (works even while holding
  Shift); on confirmation it dissolves the hero (`DemoHeroDissolve`, about a second, with the controls off) and then
  calls `portal.travel()`. A travel that does not take the hero to another level brings it back whole: the host
  refuses the change, or over the network the server sends `DemoTravelPolicy.STAYS_ON_LEVEL` (the travel is
  refused or called off, or it leads to a place on the same level). If no change starts within
  `travel_answer_wait` (20 s; the server's word can be lost with the connection), the hero comes back by itself; a
  change that fails or is called off gives back the interface, the controls and the offer.
- **Instant doorway / map edge:** `auto_travel = true`. Calls `travel()` immediately on entry without an action prompt.
- **No loading screen:** Leave `LevelHost.loading_screen` empty to swap levels directly after background loading.
- **Scripted transition:** Call `LevelHost.change_level(path, spawn_name, title)` directly from cutscenes or menus.

Both `travel()` and `auto_travel` emit `travel_requested(portal)`. `has_traveller()` reports whether any traveller is
inside the portal, and `has_body(body)` performs an immediate shape-overlap test against `body`'s current physics
position—avoiding the one-tick lag of `Area3D.get_overlapping_bodies()` so network servers can validate requests on the
arrival tick (returns `false` across different `LevelSet` 3D worlds, unmatched collision masks, or disabled monitoring).
`is_traveller(body)` checks membership in `traveller_group`. Every `LevelPortal` joins the `level_portals` group.

Place destination `SpawnPoint` nodes beside pads rather than inside their `Area3D` trigger shapes so arriving
characters do not immediately re-trigger a return prompt or `auto_travel` loop.

## Spawn points

`SpawnPoint` is a `Marker3D` with a `spawn_name` (`default` by default). Characters spawn at its origin facing along
its −Z forward axis (opposite the 3D gizmo's blue +Z arrow); `get_facing()` returns that horizontal unit vector. Place
each `SpawnPoint` flush with the floor so feet land on the ground. Every `SpawnPoint` joins the `spawn_points` group.

`LevelHost.find_spawn_point(name, level)` returns the matching `SpawnPoint` in `level` (or the current level if
omitted), falling back to `default` or `null` (during a level change, a missing point logs a warning and falls back to
root). Every level should define one `default` spawn point; note that lookup matches `spawn_name`, not node name (in
the demo, `Start` and `Arrival` both have `spawn_name = &"default"`). If multiple points share a `spawn_name`, the
first in scene tree order wins. `SpawnPoint.find(level, name)` performs the same search without a `LevelHost`.

When multiple characters spawn at one marker (such as multiplayer players), `find_free_place(body, ignored = [])`
returns the nearest unobstructed spot in a grid spaced `spacing` (1.5 m) apart—marker center first, then alternating
right/left, then rows behind. A candidate spot is valid when `body`'s enabled collision shapes touch no colliding world
geometry or characters (excluding `ignored`), solid non-character ground lies beneath it, and—when `keep_out_of_areas`
is `true`—no monitoring `Area3D` matching the body's layer overlaps it (avoiding spawning inside portals, proximity
areas, or discovery areas). Returned spots stay reserved until the next physics step so simultaneous spawns never stack
of each other (reservations are scoped per 3D world and respect `body`'s full collision shape transforms). The body need
not be in the tree yet. The search uses the body's world orientation (its own basis if it is not in the tree); if
placement rotates the body, call `find_free_place_with_basis(body, body_basis, ignored = [])` with its intended global
basis. If no spot is free, `find_free_place()` falls back to the marker origin and logs a warning.

To search around an arbitrary transform (for example, spawning a joining player beside the host), call
`SpawnPoint.find_free_place_around(near, origin, body, body_basis)` (optional `ignored = []`, `spacing = 1.5`,
`keep_out_of_areas = true`). It searches in the world of `near`, with rows across `origin`'s x axis and behind it along
its z axis, shares the same per-world reservations, and returns a `NAN` vector if no free spot exists.

## Several levels at once

A multiplayer server hosting players across different levels uses `LevelSet` (`addons/iso_orbit/levels/level_set.gd`),
placing each level inside a non-rendering `SubViewport` with `own_world_3d = true` so physics, navigation maps, and
lighting stay isolated per level.

| Member | Meaning |
|---|---|
| `initial_level` | Scene path loaded immediately when `LevelSet` enters the tree (optional) |
| `add_level(path)` | Loads a level asynchronously (`OK`, `ERR_ALREADY_EXISTS`, `ERR_BUSY`, `ERR_FILE_NOT_FOUND`, `ERR_INVALID_PARAMETER`) |
| `level_made(level)` | Instantiated before entering its world (including `initial_level`); network servers register space objects here before `_ready()` |
| `level_added(level)`, `level_add_failed(path, error)` | Level added to its world, or failed (`ERR_CANT_OPEN` / `ERR_INVALID_DATA`) |
| `remove_level(level)` | Unloads a level together with its isolated world |
| `level_leaving(level)` | Emitted just before `remove_level()` removes the level's nodes from the tree |
| `get_level(path)`, `get_levels()`, `is_loading(path)` | Look up loaded levels by path, list all loaded levels in insertion order, or check pending loads |
| `get_level_of(node)` | Returns the level owning `node`'s world, or `null` |
| `get_container(level)`, `move_into(node, level, at)` | Returns the sibling container for dynamic entities (such as players) in that world, and moves `node` there at global transform `at` before tree entry so physics never sees its prior world position |
| `find_spawn_point(level, name)` | Finds a named `SpawnPoint` on `level` |

Moved characters keep working in their new world because `NavigationMover` and physics queries always read their
current `World3D`. Move players out of a level before calling `remove_level()`. `LevelSet.file_of(path)` canonicalizes
`uid://` and relative paths to the underlying scene path. Freeing `LevelSet` waits for any active background load to
avoid loader leaks at exit.

In multiplayer, `adapter_levels_to_network` bridges `LevelSet` (server) and `LevelHost` (client) to `NetSession` (see
[adapter_levels_to_network README](../../../addons/iso_orbit/adapter_levels_to_network/README.md)).

## The loading screen

`LoadingScreen` is a `CanvasLayer` on layer 20 (above `UiRoot` windows) that runs while paused. While open, it blocks
game input—including LMB clicks and F10—except for explicitly permitted overlay controls.

`open(title)` and `close()` start asynchronously and return immediately. Two frames after `open()` (once the HUD has
hidden), `LoadingScreen` grabs the viewport texture, fades in, sets `is_covering()` to `true`, and emits `covered`.
`close()` catches the bar up, fades out, sets `is_open()` to `false`, and emits `gone`. The last `open()` or `close()`
call decides where the screen goes, from where it is: re-opening while fading out reuses the captured image, and
closing before capture exits immediately without capturing a frame. Leaving the tree ends the screen's operation.

| Property | Default | Meaning |
|---|---|---|
| `tips` | empty (6 tips in `gdscript/main.tscn`) | Translated strings shown in random order and formatted through `tip_format` |
| `tip_format` | empty (`InputNames.format` in `gdscript/main.gd`) | Optional `Callable` substituting `{action}` key tokens (see [Key names in texts](ui.md#key-names-in-texts)) |
| `tip_time` | 6 s | Display time per tip (with 0.25 s fade-out / 0.25 s fade-in between tips) |
| `fade_time` | 0.35 s | Screen fade-in and fade-out duration |
| `zoom` | `0.06` | Subtle background zoom fraction during loading |
| `zoom_time` | 12 s | Duration of the background zoom |

The captured frame is downscaled 8× and shaded by `loading_background.gdshader` (blur, darkening, vignette); in
headless or minimized runs with no frame, a solid dark background is shown. The progress bar advances monotonically.

Visual styling comes from `loading_screen_theme.tres` (`LoadingTitle`, `LoadingBar`, `LoadingTip` variations). To
customize layout, duplicate `loading_screen.tscn` while keeping `Root` (`Control`) and unique-named nodes `%Background`
(`TextureRect`), `%Title` (`Label`), `%Tip` (`Label`), and `%Bar` (`ProgressBar`). Subclasses may override `open()`,
`set_progress()`, and `close()` while honoring `is_covering()` and `is_open()`. Queries: `is_covering()` (the screen
covers the game and is not closing), `is_open()` (the screen is up, coming, or going), `get_shown_progress()` (`0`–`1`),
`get_tip()`, and `refresh()` (re-translates and re-formats the active tip without resetting its timer; the demo joins
`ActionTexts.GROUP`).

To keep critical overlays interactive during loading (such as a disconnect dialog), call `let_input_through(control)`:
mouse events over the control, and other events while focus is inside it, reach the UI; `stop_letting_through(control)`
ends this. Such events also reach `_input()` of nodes earlier in the tree (the demo disables the hero's controls during
a level change); whatever the UI leaves unhandled, the screen consumes in its shortcut and unhandled-input handlers.
Keep `LoadingScreen` after gameplay nodes in the scene tree (as in `main.tscn`) so that input does not fall through to
the level. A mouse button pressed on the control receives its release even outside it, so the control is never left
held.

## The playable hero

`gdscript/player/playable_hero.tscn` packages the complete player hero: `Character` (`player.tscn`, group `player`),
`PointClickMoveInput`, `CharacterActionInput`, `OrbitCameraRig` + `CameraArm` + `Camera3D`, `ClickMarker`, and
`NavigationPathView`, pre-wired with scene and script connections (`playable_hero.gd` also aligns `ClickMarker` to the
clicked ground slope via `GroundCharacter.get_ground_surface()` and `ClickMarker.show_at(point, normal)`). Because
input nodes live here rather than inside `player.tscn`, AI can drive `player.tscn` directly.

`PlayableHero` (`playable_hero.gd`) exposes typed node references (`character`, `mover`, `input`, `actions`,
`camera_rig`, `camera_arm`, `camera`, `click_marker`, `path_view`, plus `sounds`, `appearance`, `hover`, `silhouette`)
and three high-level controls:

| Member | Effect |
|---|---|
| `teleport(place, facing = Vector3.ZERO, turn_camera = true)` | Cancels active mouse input (`PointClickMoveInput.cancel()`), teleports `character` immediately (`GroundCharacter.teleport()`), aligns camera yaw to `facing` when `turn_camera` is `true`, snaps the camera, and resets follow history. Leaving `facing` at `Vector3.ZERO` preserves current character and camera facing |
| `place_at(marker, turn_camera = true)` | Calls `teleport()` to `marker.global_position` facing along `marker`'s −Z axis |
| `controls_enabled` | When `false`: cancels active mouse input, clears sprint request, and pauses input nodes while leaving camera orbit active (an existing click-to-move path continues unless you also call `mover.stop()` or `teleport()`). When `true`: restores input processing |

Never move the `PlayableHero` root node at runtime—`Character` moves inside it and the camera tracks `Character`.
`PlayableHero` works without `LevelHost`: call `place_at()` whenever your own level loader finishes.

## The demo's levels

**Green Vale** (`shared/world/levels/world/world.tscn`; see [World and navigation](world-and-navigation.md)) contains
under `Travel`: `Start` (`spawn_name = &"default"`) at origin facing north, `IslandPad` and `YardPad` beside the Ancient
Circle 12 m north of spawn, and `FromIsland` (`spawn_name = &"from_island"`) and `FromYard`
(`spawn_name = &"from_yard"`) beside those pads. Near spawn, `Things/Lever` toggles `Things/Brazier` (LMB click it from
afar, or stand nearby and press E; both prefabs live in `shared/world/levels/world/brazier/`). All three levels reuse
`shared/world/props/teleport_pad/teleport_pad.tscn` with per-instance target settings.

**Lonely Isle** (`shared/world/levels/island/island.tscn`) is a 30 m diameter island built from Green Vale's shared
props and shaders plus two island-local materials:

- `island_ground.tres`: valley grass shader with `roads` disabled (since dirt roads are authored in Green Vale world
  coordinates);
- `lake_water.tres`: 600 m horizon plane in lighter blue with stronger ripples;
- rocky shoreline and nine granite/quartz fieldstone boulders;
- invisible boundary ring (`Edge`, 24 boxes at 14.5 m radius) on physics layer 4 (`bounds`), blocking characters while
  letting LMB clicks and `CameraArm` pass through (included in the island's navigation bake on layers 1 and 4);
- Hermit's Camp in the north (tent, campfire, barrels, and a `PointOfInterest` under `Places`);
- `Arrival` (`spawn_name = &"default"`) in the south facing north, and `HomePad` returning to Green Vale's
  `from_island` spawn;
- its own embedded `NavigationMesh` (see
  [Rebaking the navigation mesh](world-and-navigation.md#rebaking-the-navigation-mesh)).

`Things/Boat` follows `Routes/BoatRoute` (a closed curve outside the island boundary) at 2 m/s, computing position and
bobbing purely from wrapped route distance in meters. The boat has no collision; disabling its `Sailing` child lets
external code (such as a network schema) drive its progress directly.

**Interaction Yard** (`shared/world/levels/interact_yard/interact_yard.tscn`), reached through Green Vale's `YardPad`
and returning via `HomePad` to `from_yard`, is a calibration yard with 8 stations demonstrating `Interactable`
configurations: equal-priority overlap, priority override, nested ranges, custom click `approach_point`, wall occlusion,
disabled and unreachable states, three-way overlap, and one-sided `proximity_area`.

All three levels share `shared/world/lighting/world_environment_vibrant.tres`, with per-level `Sun` nodes bound via
`WorldLighting` for the **Settings (F10) → Image** tab (see [Settings: Image](../settings.md#image)). The teleport pad
prefab has no collision so navigation meshes beneath it remain continuous.

## Adding a level

1. Create a scene with a `Node3D` root containing lighting, a `NavigationRegion3D` holding walkable floor and obstacle
   colliders on layer 1, and a `SpawnPoint` on the ground with `spawn_name = &"default"`. Place any invisible perimeter
   walls on physics layer 4 (`bounds`).
2. Select `NavigationRegion3D` in the **Scene** dock, assign a new unique `NavigationMesh`, and configure it to match
   your project settings (**Geometry → Parsed Geometry Type** = `Static Colliders`, **Geometry → Collision Mask** =
   layer 1 plus layer 4 if using bounds, **Cells → Cell Height** = `0.025 m`, **Cells → Cell Size** = `0.25 m`,
   **Agents → Radius** = `0.5 m`, **Agents → Height** = `1.8 m`, **Agents → Max Climb** = `0.3 m`, **Agents → Max
   Slope** = `40°`, **Filters → Walkable Low Height Spans** = **On**). Click **Bake NavigationMesh** in the **3D
   viewport toolbar** and save (if copying an existing demo `NavigationMesh`, click **Make Unique** first and verify
   height and filters). See [Physics layers and navigation](world-and-navigation.md#physics-layers-and-navigation).
3. Link the level with `teleport_pad.tscn` (or a custom `LevelPortal`) setting `target_level` and `target_spawn`, and
   place return spawn points outside each portal's trigger area.
4. Add every portal and `PointOfInterest` title to `l10n/ui/*.po`: `tests/localization_checks.gd` traverses all levels
   reachable through portals from the start level and flags missing translations (levels reached only via code-called
   `change_level()` are not traversed automatically).

---

*This page matches Iso & Orbit 2.0.1.*
