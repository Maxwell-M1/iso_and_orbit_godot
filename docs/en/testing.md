# Tests

[← Documentation index](index.md)

The test suite runs the demo headless with real input events and real physics, comparing measured results against
expected tolerances.

```bash
godot --headless --fixed-fps 60 --path . --script res://tests/run_checks.gd
```

Replace `godot` with your Godot 4.7.2 or 4.8 executable. On Windows, use the `_console.exe` build: the regular one
detaches from the terminal, so you see no output and get no exit code. On a fresh clone, import the project once
first—either in the editor or via `godot --headless --path . --import`.

You can invoke the executable by full path without adding it to `PATH` (in PowerShell, prefix a quoted path with `&`):

```powershell
& 'C:\path\to\Godot_console.exe' --headless --fixed-fps 60 --path . --script res://tests/run_checks.gd
```

To run only specific suites (for example, while editing camera or input code), pass name substrings after `--`:

```bash
godot --headless --fixed-fps 60 --path . --script res://tests/run_checks.gd -- camera input
```

The runner exits with code `1` if any check fails or any unexpected engine/script error or warning occurs, printing
pass/fail counts per suite at the end.

## Addon packages

A full run starts with the package checks; run only them with
`godot --headless --path . --script res://tests/run_checks.gd -- package`. The dependency graph checks every
`module.json` (ID, kind, version, dependencies: no cycles, no unused entries, an adapter depends on exactly the two
standalone addons in its name) against typed references and literal `res://` and `uid://` paths in the addon files.
Then each addon is copied into a fresh project with only its declared dependencies and imported, and every `.gd`,
`.tscn`, and `.tres` file in it must load (non-abstract scripts and scenes must be instantiable); the two addons of
each adapter are also loaded together without that adapter. The demo itself is checked without its network part: a
copy of the project without the `network` addon, the addons that need it, `gdscript/network/`, and the network checks
is imported, every `.gd`, `.tscn`, and `.tres` file in it must load, the boot scene must start the game without the
network, and the settings window must hide its **Network** tab. Negative controls confirm that the checks detect
undeclared references, missing resources, and a reference to the network addon left in the demo. The isolated
projects and their logs are written under `.godot/package-checks/`; a passing run removes them.

The package and level-loading checks start child Godot processes with the executable that runs the checks. To run them
through another launcher, set `ISO_ORBIT_TEST_GODOT_COMMAND` for the test process to a JSON array of the executable
followed by its prefix arguments; the runner appends the Godot arguments. The launcher must pass through Godot's exit
code and keep its output and log file.

Generated scenes and configuration fixtures go to a directory of their own per test process under
`.godot/check-fixtures/`.

## Suites

Suites run in the order declared in `tests/run_checks.gd`, sharing one main scene. Run targeted filters while
iterating, and run the full suite before integrating cross-system changes.

| Suite | Main coverage |
|---|---|
| `movement_checks.gd` | Acceleration, braking, retargeting, turning, reachable/unreachable destinations, obstacle routes, ramps, ledges, and `NavigationMover.get_distance_left()` (right after `move_to()`, the straight distance to the new destination, never what is left of the old path) |
| `world_checks.gd` | Demo terrain navigation, `PointOfInterest` areas (including multi-world isolation via `own_world_only`), landmark NPC collisions, and hero look lineup |
| `hero_look_checks.gd` | Switching all ten hero looks, equipment placement, `OccludedSilhouette`, and `HandSway` |
| `character_actions_checks.gd` | Sprint and fatigue, `HOLD`/`TOGGLE` input, rebinding and modifier release, jump buffering, coyote time, fall overrides, character signals, and `CharacterSounds` |
| `character_state_checks.gd` | Setup warnings, state/animation queries, `GroundSurface` and `get_ground_normal()`/`get_ground_angle()`, `LedgeGuard.constraining_changed`/`is_constraining()`, stairs/slopes, teleportation, `CharacterHover`, interpolation, `Engine.time_scale = 0`, and `CharacterMonitor` (including runtime `character` switching) |
| `replay_checks.gd` | Deterministic external `MANUAL` simulation, command recording/replay, snapshot capture/restore within 0.1 mm, paired floor-contact reconciliation, `LedgeGuard` after a restored state and replayed ticks (no signal on restore, then only a change against what was last reported), `CharacterHover` tick components, binary serialization (`FULL`/`OWNER`/`VISIBLE`, corrupt buffer rejection), `REPLICA` snapshot playback (including ground slope queries), and a `CharacterMonitor` under its character connecting once |
| `drive_checks.gd` | Custom `CharacterDrive` implementation, sprint/blend scaling, teleport reset, leak-free drive state cleanup, `NavigationMoverDrive` warnings, and legacy `GroundCharacter.mover` migration diagnostics |
| `input_checks.gd` | LMB click vs. hold, LMB/RMB press ordering, `STEER` and `FOLLOW_POINT` modes, `hold_ended`/`is_holding()` (also when a release and a new press come between two ticks), `get_hold_steer()`/`hold_steer_changed` for every kind of hold, RMB + WASD key modes, cursor capture/hiding, `cancel()`, slope-aligned `ClickMarker`, and missing **Input Map** actions |
| `camera_checks.gd` | RMB orbit (`rotating_changed`), mouse wheel zoom, follow across frame/tick rates, sharp-turn and toward-camera guards, post-orbit wait, non-interrupting LMB clicks, pitch/zoom/height alignment, framing profiles (curves matching the rig's settings, any curve domain, removal while playing, saved empty curves), and `snap()` |
| `camera_arm_checks.gd` | Wall/obstacle clearance, collision masks, `ignored_groups`, optional occlusion pull-in, `get_fade()`, and runtime `fade_target` transparency cleanup (switching `fade_target` while faded makes the new target see-through at once and the old one opaque) |
| `settings_window_checks.gd` | Pause/focus lifecycle, every settings tab, `SettingsApplier` property mapping, the camera profile list (including a profile that is gone), dependent control locking, interface scale, **Reset all**, and close/save |
| `image_settings_checks.gd` | Classic (1.3.0) and Current presets, private environment cloning, manual tweaks while paused, locked controls, tab/scroll memory, reset, persistence, malformed values, and level travel |
| `graphics_settings_checks.gd` | Project/viewport baseline defaults, all viewport/RenderingServer/sun controls, FSR/TAA/supersampling locks, shadow cascade blending and fade start, reset, and level travel |
| `localization_checks.gd` | Translation coverage across all `.po` files, preserved `{action}` tokens, live locale switching, rebound action formatting for all 12 actions, open tooltips/windows/loading tips, and network UI catalogs |
| `debug_panels_checks.gd` | Paths into the data, formats, units and judged colors; fixed-width places that keep a panel's size in any interface language; reading only while shown and drawing only on change; text sizes in pixels of the screen at any interface scale and one size setting for all panels; the engine's values; a shared toggle action; layout warnings; graphs, tables and log tails; layout previews; the dock; no cycle among the package's scripts |
| `updates_checks.gd` | Semver comparison across GitHub and Godot Asset Store mocks, error handling, **Updates** tab badge, and opt-in startup check (offline, no network calls) |
| `level_checks.gd` | `SpawnPoint` search and multi-body `find_free_place()` reservations, action prompts, the hero who dissolves before a pad travels and comes back whole when the travel fails or nobody answers it, a change called off that gives back the interface, the controls and the offer, `LoadingScreen` progress and pause ownership, threaded swaps, preserved hero state, failure recovery, held and cancelled transitions, `LevelSet` multi-world isolation, and `let_input_through()` |
| `level_load_leak_checks.gd` | `tests/boot_probe.gd` starts the demo in a separate process and exits when the hero can move. `tests/level_load_probe.gd` loads each level separately through `LevelSet` and `LevelHost`. Both checks catch errors, warnings and resources left in memory at exit. [Known issues](known-issues.md#project-files) |
| `things_checks.gd` | Lever and brazier (E, modifiers, LMB click, reach, `user_group`, direct replica state), their solid bodies (movable and resizable per instance, blocking manual movement), approaches to the lever from eight sides that stop outside its base without oscillating, navigation paths that leave room for the capsule, authored routes around the brazier and around the lever from east to west and along the other diagonal, prioritized lever + portal action prompts, and Lonely Isle's looping sailboat, whose patterns move with it |
| `cursors_checks.gd` | `CursorStyle` baking (clamped 16–256 px, `AtlasTexture` crops, the exact pixels of lossless cursor images, hotspot scaling), display scale (the DPI of the screen on Windows, macOS logical points) and a change of it, a controller moved to another parent, `CursorController` static/animated ticking, `fps`/`loop`, shape-switch reset, duplicate-shape handling, and configuration warnings |
| `interactables_checks.gd` | `Interactable` eligibility/refusals, non-destructive `material_overlay` restoration, dynamic mesh discovery, `InteractablePointer` priority/occlusion/suppression/stationary-cursor refresh, `ClickToInteract` immediate/distant/chasing/cancellations/reachability, interaction modes and nearby highlight, travel through the pads to the Interaction Yard and back, all 8 of its showcase stations, nodes moved to another parent, the debug panel setting, empty-world `InteractableDebugView`, and 130 seeded randomized invariants |
| `patrol_checks.gd` | Knight and Ranger patrols, curve **Bake Interval** sampling, waypoint/cycle waits, forward blocker detection (`state_changed`, `get_blocker()`, `blocked_long_enough`), `PatrolActor` look-at-blocker turning, the knight's words that keep their row while the prompt to talk to him comes and goes, script-provided routes, and missing link warnings |
| `editor_authoring_checks.gd` | Shared/replaced `LocomotionSettings`, `SettingsApplier.use_saved_settings`, `initial_level`, setup warnings, `StaticProp` whole-prop resizing/materials/animated anchors, camera follow-angle toggle, and the framing editor (view geometry, dragging, adding and removing points, undo data, the preview slider) |
| `resource_checks.gd` | Conformance of `shared/` with [shared/README.md](../../shared/README.md): no asset that nothing outside the tests uses, no mesh material shadowed by an override, no images in `.glb` models, no edits inside imported models, named world model materials linked to matching `.tres` files at import, references (including model import settings) only in the direction `levels/` → `props/` → `materials/` → `textures/` and `shaders/`, no `shared/` reference to `gdscript/` except the ones named in [Known issues](known-issues.md#project-files), `.webp` power-of-two textures within size limits with VRAM compression, mipmaps, and correct normal-map import, and at most 30 `.tres` files in `shared/world/materials/`; across the whole project, scenes and resources hold only known metadata keys. |

Regression checks in these suites also exercise standalone prefab interaction areas independent of `StaticProp`
`dimensions`, navigation callbacks disconnected immediately on host exit, mid-transition cancellations and retained-host
reuse, a level host or level set freed mid-load taking the load back from the loader, portal host transfers, detached
`NavigationMover` rebuilds after map changes, rotated/offset spawn reservations (also for an explicit future basis),
equal-priority fall-override ordering across replays and serialization, interactables removed in the frame they were
added,
and off-tree `UiRoot` pause/focus cleanup.

When testing input/camera configurations, start with `-- movement character_actions input camera settings_window`
(`camera` matches both `camera_checks` and `camera_arm_checks`). Passing this repository's tests does not verify your
own project's transfer—always run the
[transfer verification steps](integration.md#taking-the-demos-hero-into-your-project) in your target project too.

## Physics rates and optional suites

The `movement`, `character_actions`, `character_state`, `replay`, and `drive` suites also pass with Jolt Physics at
25 physics ticks / 60 frames per second and 60 / 240, as well as with `GodotPhysics3D` at 60 / 60. All checks derive
tick durations from `Engine.physics_ticks_per_second` and wait fades in game time.

To test an alternate physics configuration, close the Godot editor first and create a temporary `override.cfg` in the
project root:

```ini
[physics]
common/physics_ticks_per_second=25
```

Run with `--fixed-fps 60 -- movement character_actions character_state replay drive` (for 60 / 240, use `60` and
`--fixed-fps 240`; for `GodotPhysics3D`, add `3d/physics_engine="GodotPhysics3D"` under `[physics]` with
`--fixed-fps 60`). Delete `override.cfg` before reopening the editor so it does not alter editor startup settings.

`replay`, `net_character`, `net_prediction`, `net_choice`, and `net_command` also pass on both Jolt and
`GodotPhysics3D` at 60 / 60, 25 / 60, 60 / 240, and 60 / 20 (`--fixed-fps 20`, running 3 ticks per frame).

Optional package suites are registered in `OPTIONAL_SUITES` inside `tests/run_checks.gd` and run automatically whenever
their files are present (omitting an optional addon skips only its suites):

| Suite | Main coverage |
|---|---|
| `net_transport_checks.gd` | `LoopbackNetwork` latency, packet loss, jitter, duplicates, bursts, outages (seeded/repeatable), 3-way handshake, half-open cleanup, full-pool rejection, disconnect codes, silent resets, and size caps |
| `net_session_checks.gd` | Packet validation, unique names, join/full/version mismatch/leave/stop, one-way link and reconnect races across 20 poor-network seeds, the countdown over a link that stays one way, a client's protocol error that ends its slot at once, a leave in the very tick a reconnection says hello, an earlier launch refused once a newer one took its slot, crash return via `NetReturnFile` (a return that never reaches the server keeps the file), a session taken out of the tree by its own signal mid-tick, player table accuracy, host/single-player pause coordination, and debug facts and log (per-second rates, losses from packet numbers, totals, JSON-ready values, the 128-line log) |
| `net_enet_checks.gd` | Real `ENetTransport` on `127.0.0.1`: joins, refusals, network replicas, 40 moving objects, carrier/passenger riding, owner-vs-observer replication, per-tick input streams, ordered commands, and DTLS encryption (validation, verified/unsafe clients, 1200-byte max payload, mismatch rejection, crash return) |
| `net_world_checks.gd` | Server `NetWorld`: catalog validation and schema hashing, pre-tree transform/params, batched spawns, nested despawns, owners/epochs, re-entrant notifications, manual frees, space lifecycle, visibility, and `NetOperation` completion/cancellation |
| `net_world_random_checks.gd` | 50 seeded 240-tick fuzz scenarios exercising joins/losses, random mutations, manual node frees, and server restarts while verifying tree/registry parity and strict spawn/despawn notification order |
| `net_stream_checks.gd` | All property types, quantization, angle/period wrapping, corruption rejection, RTT/display tick, reliable deltas, short-lived objects, views that keep nothing of objects that are gone, network replicas, interpolation/teleport snapping, scene-file delta sync, owner handovers, interest budgets, carriers, custom codecs, hero adoption, and identity digests |
| `net_stream_random_checks.gd` | 50 seeded 600-tick 4-client fuzz scenarios under latency, jitter, loss, duplicates, outages, client crashes/reconnects, tight bandwidth budgets, and fast client clocks, verifying replica parity, identity digests, command delivery, and client prediction |
| `net_command_checks.gd` | Shared command table validation, ordered execution over lossy links, stale-epoch/ownership/flood refusals, network catch-up, and fast-clock input throttling |
| `net_character_checks.gd` | `adapter_ground_character_to_network` across isolated server/client worlds: NPC patrol replication (steps, jumps, landings, states), player movement + stamina replication, input stalls/timeouts, malformed input frames, burst caps, and hero adoption/parking |
| `net_prediction_checks.gd` | Client-side hero prediction over loopback and real ENet: zero-correction runs under jitter/loss, server-only obstacle correction with visual smoothing, mid-correction steer/jump/hover-rise replays, moving lifts, packet outages, silent teleports, and standing-hero handover |
| `net_choice_checks.gd` | Replicated player preferences (such as `jump_height`, look, hover): server validation, policy rejections with rollback replay, mid-correction toggles, owner-only fields, adopted hero defaults, and shared-resource isolation |
| `net_levels_checks.gd` | `adapter_levels_to_network`: `LevelSet` spaces, shared loads, multi-player portal travel with free-spot placement, client `LevelHost` held transitions without pausing, timeout/mismatch disconnects, and `NetConnectionOverlay` input pass-through |
| `net_travel_checks.gd` | `DemoTravelPolicy` solo and group portal travel, invalid portal refusals, `STAYS_ON_LEVEL` to the player's game alone (refused, within the level, a level that cannot come), `uid://` paths, empty-level cleanup, ENet round-trip travel, and `DemoLostBadges` disconnect badges |
| `net_travel_random_checks.gd` | 30 seeded poor-network travel fuzz scenarios verifying tree/registry parity, owner-only item retention across travels, and settled level/replica convergence |
| `net_overlay_checks.gd` | `NetConnectionOverlay` states (connecting, connected, lost countdown with RTT reserve, finished reasons), **Leave** button clicks while paused (ignoring Space/Enter), and **OK** restart |
| `net_demo_objects_checks.gd` | `DemoNetGame` and `DemoUsePolicy`: version check, server-validated lever/brazier sync (nearby and distant client click-to-interact), patrol replica look-at-blocker (`look_offset`) sync, looping sailboat replica, and hero look/choice replication |
| `net_demo_checks.gd` | End-to-end `DemoNetServer`, `DemoNetClient`, `DemoNetLauncher`, `DemoNetHost`, `DemoNetTls`, and `DemoBoot` over ENet and memory transport: two-player join/light pillars, Tab spectating (syncing `CameraArm.fade_target`, `CharacterMonitor.character`, and `DemoLostBadges` fade; the controls stay off while watching even when a refused pad brings the hero back; the camera comes back when the watched player goes to the level this game is still loading), lever/portal travel (the hero dissolves first, and a travel the server refuses brings it back), disconnect/reconnect overlay, optional DTLS first-run prompt/error recovery/encrypted join, single-player host pause, the F3 network debug panel, and non-network boot fallback |

## How the tests behave

- Tests run with defaults and never overwrite `user://settings.cfg`. Settings tests write their own files inside
  `.godot/`, and generated fixtures such as the drive migration check's `drive-old-hero.tscn` go to the current
  process's directory under `.godot/check-fixtures/`.
- Patrolling NPCs stay paused in every suite except `patrol_checks.gd` so they never interfere with unrelated routes.
- Tests of running, turning, jumping and obstacle avoidance need clear ground. On the first call to `_strip()`,
  `check_suite.gd` builds a flat floor with its own navigation mesh far from the level. This keeps changes to the
  level layout from affecting measurements. If a level object occupies that space, the check fails and reports its
  path. The suite removes the floor when it finishes.
- Every check cleans up its mutations and resets `Engine.time_scale = 1.0`, passing both in full runs and standalone.
- An `OS.add_logger()` hook counts all unexpected engine/script errors and warnings as test failures unless explicitly
  bracketed with `expect_error()` / `take_expected_errors()`.
- When an assertion fails, the suite prints, once per check, the debug facts (`NetSession.get_debug_facts()`, as JSON)
  and the protocol log (`get_debug_log()`) of every network session in the tree; the random network suites print them
  with their first problem.
- Under `--fixed-fps`, `_physics_process()` drains one worker-pool task per tick to prevent Jolt job queue warnings
  (see [Known issues: Tests](known-issues.md#tests)).
- A 600 s wall-clock watchdog fails hung suites without false positives from accelerated `--fixed-fps` game time.
- Before exiting, the runner frees the main scene and waits 0.1 s so the audio server releases real-time playbacks
  without reporting leaked `AudioStreamPlayback` objects.
- Because headless windows cannot warp the OS cursor or change `Input.mouse_mode`, cursor-hiding checks query
  `PointClickMoveInput.is_cursor_hidden()`.
- Limits are computed from the components' settings where possible, so tuning `LocomotionSettings` does not break the
  tests by itself.

## Checks in the editor

Editor `@tool` behavior cannot run headless; test it inside Godot instead:

1. Open `tests/editor_tool_checks.tscn` in the editor.
2. Select the scene root in the **Scene** dock and click **Run Checks** in the **Inspector**.
3. Review **Status** and **Results** in the **Inspector** (neither is saved into the scene), the summary line in
   **Output**, or `.godot/editor_tool_checks/results.json`.

These checks verify live configuration warning updates, non-destructive previews for `OrbitCameraRig`, `StaticProp`,
`PatrolActor`, and `LevelPortal`, inherited prop updates, project **Input Map** validation inside the editor, and
non-`@tool` `CameraArm` subclass previews. All temporary scenes live inside `.godot/editor_tool_checks/` (cleared on
every run).

## Writing a check

Add a `_check_…` method to an existing suite and register it in `_checks()`, or add a new `tests/<topic>_checks.gd`
extending `check_suite.gd` and register it in `SUITES` (or `OPTIONAL_SUITES` for optional addons) inside
`tests/run_checks.gd`. Shared helpers in `check_suite.gd`:

| Helper | Purpose |
|---|---|
| `_teleport(position)` | Teleports the hero, stops motion, and settles for a few ticks |
| `_run_until_arrived(target, max_time)` | Commands `move_to(target)` and records duration, speeds, distance, and stuck ticks |
| `_check_route(title, from, to, max_time)` | Verifies timely arrival without stalling and exact floor height at reachable targets |
| `_ticks(count)`, `_frames(count)`, `_wait_until(condition, max_ticks)` | Deterministic physics/frame waiting |
| `_send_key()`, `_send_button()`, `_send_motion()` | Injects real Godot input events |
| `_expect(condition, what)` | Records and prints one pass/fail assertion |
| `_error_count()` | Current count of unexpected engine/script errors and warnings |
| `_tree.call(&"expect_error", substring)`, `_tree.call(&"take_expected_errors")` | Runner methods to whitelist and assert expected error logs |
| `_tree.call(&"get_errors_since", count)` | Runner method returning unexpected error messages logged after `count` |
| `_find_non_finite(found)` | Scans 3D nodes in the main scene for `INF`/`NAN` transforms |
| `_same_values(a, b)` | Whether two arrays hold the same values, one by one; unlike `==` between arrays, a `NAN` never matches a `NAN` |
| `_median()`, `_min()`, `_max()`, `_first_time_at_most()` | Summary statistics over sampled metrics |

Never reference classes that depend on the `Settings` autoload as static types inside test scripts—tests compile before
autoload globals exist. Fetch the node via `_tree.root.get_node(^"Settings")` and use untyped access instead.

---

*This page matches Iso & Orbit 2.0.1.*
