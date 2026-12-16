# Iso & Orbit - Camera and Character Controller Template

**English** · [Español](README.es.md) · [日本語](README.ja.md) · [Português (Brasil)](README.pt_BR.md) · [Русский](README.ru.md) · [Türkçe](README.tr.md) · [简体中文](README.zh_CN.md)

Version 2.0.1 · Godot 4.7 (tested on 4.7.2 and 4.8) · GDScript · MIT

A click-to-move character controller and orbit camera framework for isometric and top-down RPGs. LMB click the ground
and the hero paths around obstacles to that point; hold LMB and the hero follows the cursor. The camera orbits with
RMB, zooms with the mouse wheel, and stays clear of walls.

**New to the project?** [Run the demo](docs/en/getting-started.md),
[transfer the demo's hero](docs/en/integration.md#taking-the-demos-hero-into-your-project), then
[choose a movement and camera configuration](docs/en/configurations.md).

**Updating a 1.3.0 game?** Follow the [2.0.0 migration guide](docs/en/migration-2.0.md) to wire `NavigationMoverDrive`
and update copied scenes and code.

![Click to move, hold to steer, orbit and zoom the camera, discover a place](docs/images/demo.gif)

No third-party assets: character models are built from primitives by a script, surface patterns are shader-generated
and baked into seamless textures, and audio effects are synthesized. The default view uses a perspective `Camera3D`
with a 45° field of view. All reusable packages are plain GDScript (`class_name`) components with no editor plugin to
enable.

**Mouse wheel zoom.** Use the curve editor in the Godot Inspector to set the camera’s distance and pitch
at each zoom level. Drag the slider to preview how much ground stays visible ahead of the character.

![Editing the zoom curves and previewing camera movement with the slider](docs/images/wheel-zoom.gif)

## Getting started

1. Install Godot 4.7.2 or 4.8 (standard or .NET build). Jolt Physics is built into the engine and the renderer is
   Forward+.
2. Clone the repository, open the Project Manager, click **Import**, pick `project.godot`, and open the project. Wait
   for the initial import to complete (`.godot/` is not tracked in git).
3. Press F5 to run the demo (`res://gdscript/boot.tscn`, which runs single-player locally and falls back to
   `res://gdscript/main.tscn` if networking is absent).

The active controls hint appears in the top-left corner. To hide it, open **Settings (F10) → Interface** and turn off
**Controls hint and speed**. Interface language is selected on the same tab.

## Controls

| Input | Action |
|---|---|
| LMB click on the ground | Run along a navigation path to that point |
| LMB click on an interactable | Hover highlights it and switches the cursor; LMB click walks up and activates it |
| Hold LMB | Steer continuously after the cursor |
| Hold LMB, then RMB | Look around on the run while the hero keeps its course |
| Hold RMB, then LMB | Run in the camera's forward direction; A and D veer diagonally forward |
| RMB + mouse | Orbit the camera around the hero |
| MMB or C | [Pan the camera](docs/en/systems/camera.md#pan-the-camera). The cursor stays where you started. With **Hold LMB** on, use C + LMB or MMB. |
| RMB + WASD | Move relative to the camera |
| Mouse wheel | Zoom: scroll up to lower and approach, scroll down to raise and pull back |
| Shift | Sprint while held (or toggle on press, configurable in **Settings**) |
| Space | Jump |
| E | Confirm the active action prompt (teleport pad, nearby lever, or patrolling NPC) |
| Tab | In a network game, watch the next player on your level or return to your hero. |
| F10 | Open or close **Settings** (pauses single-player; Esc also closes it) |

Full input modes and combinations: [Controls](docs/en/controls.md).

## Features

**Movement**

- LMB click to path around obstacles along a `NavigationMesh`; a slope-aligned click marker marks the destination.
- Hold LMB to follow the cursor: direct steering by default (sliding along obstacles), or continuous navigation-path
  following.
- A 0.2 s `hold_delay` separates LMB clicks from LMB holds so starting a hold never detours the hero toward the initial
  press point.
- Hold RMB then LMB (or both within 0.2 s) to run where the camera looks; hold LMB then RMB to look around while
  keeping course; use RMB + WASD to move relative to the camera in **Sidestep** or **Turn** mode.
- Constant acceleration and braking, exact stops without overshoot, bounded turn rate, and instant pivoting from rest.
- Sprint with `Stamina`, jump with coyote time and input buffering (tick-rate-independent height), and configurable
  `FallSettings` (gravity scale, terminal speed, braking time).
- `LedgeGuard`: stops the character at drops deeper than `max_drop` or slides angled runs along the edge, with live
  constraint state and signal.
- Steps up and down stairs up to 0.3 m without leaving the ground, and climbs slopes up to 45°.
- Optional floating mode (`CharacterHover`): lifts the model above the ground, glides smoothly over stairs, sways and
  leans with motion, suppresses footsteps, and applies slower fall settings.
- `PatrolController`: walks a level `Path3D` route, waits between cycles, pauses and exposes any blocking character, and
  emits state-change and prolonged-block signals.
- Deterministic external simulation (`MANUAL`), state capture/restore/replay with deferred signals, and `REPLICA`
  snapshot playback for replays or multiplayer.

**Camera**

- Orbit with RMB, zoom with the mouse wheel. Distance and pitch follow a linked curve that levels out smoothly up close
  so the ground ahead stays visible. Framing profiles replace it with curves of your own, shaped in an **Inspector**
  editor that moves the editor's camera along its path and shows how much ground ahead stays in view.
- Optional automatic follow for yaw, pitch, and zoom—each on an independent spring with frame-rate-independent timing
  and guards against toward-camera runs and sharp turnarounds.
- While the camera rotates during an LMB hold, the hidden cursor tracks the same ground point
  (`keep_aim_on_camera_turn`) so the hero holds a straight course instead of running in circles.
- `CameraArm`: stops against walls, mountains, and roofs behind the camera, optionally pulls in when occluded, and fades
  the character up close (`get_fade()`). `OrbitCameraRig` reports when a mouse orbit starts and ends
  (`rotating_changed`).
- `OccludedSilhouette`: renders the hero behind obstacles as a single flat silhouette with outlined equipment and a rim.

**Levels**

- `LevelHost` swaps levels behind a blurred `LoadingScreen` (title, progress bar, control tips) while `PlayableHero`
  and UI remain outside the level.
- `LevelPortal` supports both confirmation prompts (the demo's "E Teleport to …" pads) and instant transitions.
- `PlayableHero` packages character, input, camera rig, arm, camera, click marker, and path preview into one reusable
  scene with `place_at()` and `teleport()` helpers.

**In the editor**

- Components validate their setup and show live configuration warnings in the **Scene** dock for missing node links,
  invalid parents, or missing **Input Map** actions.
- Editor previews visualize the camera start view, patrol model and label, portal sign title, and `StaticProp`
  dimensions without writing preview state into `.tscn` files.

**Also included**

- In-game **Settings (F10)** window (Controls, Camera, Character, Interface, Display, Graphics, Image, Sound,
  optional Network, and Updates) saved to `user://settings.cfg`, with live interface language switching.
- Character observability for animations, VFX, audio, and UI: state signals, step/foot/gait queries, local
  movement and acceleration vectors, turn rate, ground surface/normal/slope queries (`GroundSurface`), and
  `get_debug_facts()` for a debug panel (**Settings (F10) → Interface → Character state and events**).
- Debug panels laid out in `.tres` resources and previewed in the **Inspector**: the frame rate, the character's
  state, the interactables, the controls hint and the network, kept apart in the corners of the screen and sized in
  pixels of the screen (**Settings (F10) → Interface → Debug panel size**).
- Three demo levels connected by `LevelPortal` transitions (demonstrating navigation, stairs and slopes, patrol routes,
  points of interest, click-to-interact and proximity-prioritized objects, DPI-aware custom cursors, occluded
  silhouettes, and selectable hero looks), plus an up-to-8-player network demo (`gdscript/network/net_launcher.tscn`).
- Headless test suite covering movement, input, actions, state observability, stairs/slopes, camera and arm, looks,
  settings/l10n, debug panels, levels, patrols, interactables, custom cursors, props, replays, and networking, plus
  editor-side checks.

**Not included:** gamepad support, an in-game key-rebinding menu, or skeletal character animations. Input bindings are
edited in **Project → Project Settings → Input Map**; the UI reads current bindings dynamically. Character models are
static primitive assemblies.

## How it fits together

```
mouse, WASD ──► PointClickMoveInput ──move_to(point)────► NavigationMover ──► GroundMotion
                                    ──steer(direction)──► (path or            (acceleration, braking,
                                                           direction)          turning: plain math)
                                                               │ velocity through NavigationMoverDrive
                                                               ▼
Shift, Space ──► CharacterActionInput ──────────────────► GroundCharacter
                                                          (CharacterBody3D: gravity, jump, sprint,
                                                           move_and_slide, turning the model)

mouse ──► OrbitCameraRig ──► CameraArm ──► Camera3D
```

- **Only `GroundCharacter` moves the body.** Movement drives return horizontal velocity and never call
  `move_and_slide()`, keeping gravity, jumps, ledge clamping, and future knockback in one place.
- **`GroundMotion` is pure math with no scene nodes**, so it can be tested in isolation.
- **The character knows nothing about player input.** Input nodes live in `playable_hero.tscn`, not `player.tscn`. For
  an NPC, instance `player.tscn` without `Silhouette` and `Appearance` and drive `NavigationMover.move_to()` from AI.
- **The hero lives outside the levels.** In `gdscript/main.tscn`, `Hero` is a sibling of `LevelHost` so levels swap
  around it.
- **Addons never read `Settings`.** Each node reads its own exported properties; only the demo's
  `settings_applier.gd`, `image_settings_applier.gd`, `demo_ui_root.gd`, and the settings window use the `Settings`
  autoload.

Details: [Architecture](docs/en/architecture.md).

## Using it in your project

Copy any of the 11 standalone packages from `addons/iso_orbit/` into the same path in your project. They work
individually and can share a project. The 4 adapters are optional. For each adapter you use, copy both packages
listed in `dependencies` in its `module.json`. For example, to drive a character by clicking the ground, install
`click_to_move`, `ground_character` and `adapter_click_to_move_to_ground_character`.

| Addon | What it provides |
|---|---|
| `orbit_camera` | `OrbitCameraRig` and `CameraArm`; works with any `Node3D` target |
| `click_to_move` | `NavigationMover`, `GroundMotion`, `LocomotionSettings`, `PointClickMoveInput`, `ClickMarker`, `NavigationPathView`, and `PatrolController` |
| `ground_character` | `GroundCharacter`, `CharacterDrive`, `GroundSurface`, `FallSettings`, `LedgeGuard`, `Stamina`, `CharacterActionInput`, `CharacterSounds`, `HandSway`, `CharacterHover`, `CharacterAppearance`, `CharacterMonitor`, and `StaminaBar` |
| `occluded_silhouette` | Flat silhouette + equipment outline + rim shader overlay behind obstacles |
| `points_of_interest` | `PointOfInterest` areas and `DiscoveryToast` notifications |
| `interactables` | `Interactable`, `InteractablePointer`, and `InteractableDebugView`: hover highlights, wall occlusion, unified range/proximity checks, and priority selection |
| `cursors` | `CursorStyle`, `CursorBinding`, and `CursorController`: DPI-aware static and animated hardware mouse cursors bound to `Input.CursorShape` |
| `ui_screens` | `UiRoot` pauseable window stack, `FpsCounter`, `InputNames`, and `ActionTexts` |
| `debug_panels` | `DebugPanel`, its layout resources, `DebugPanelStyle`, and `DebugPanelDock`: debug panels over the game laid out in `.tres` files, with a preview in the **Inspector** |
| `levels` | `LevelHost`, `LevelSet`, `LevelPortal`, `SpawnPoint`, and `LoadingScreen` |
| `network` | Authoritative server-client networking (`ENetTransport`, `LoopbackNetwork`, prediction, reconnection, world/space schemas, connection overlay) |
| `adapter_click_to_move_to_ground_character` | `NavigationMoverDrive`: connects `click_to_move` to `ground_character` |
| `adapter_click_to_move_to_interactables` | `ClickToInteract`: connects `click_to_move` to `interactables` for distant click-to-interact |
| `adapter_ground_character_to_network` | `GroundCharacterNetCodec` and `GroundCharacterNetInput`: connects `ground_character` to `network` |
| `adapter_levels_to_network` | `NetLevels` and `NetLevelLoad`: connects `levels` to `network` |

For the fastest working integration, follow
[Transfer the demo's hero](docs/en/integration.md#taking-the-demos-hero-into-your-project) with its minimal test level
and verification checklist. The hero works without the demo's settings window or level system.

For a custom body or AI, call `NavigationMover.move_to(point)` or `steer(direction)` and apply `compute_velocity(delta)`
once per physics tick; see [Your own body](docs/en/integration.md#your-own-body).

See [Configurations](docs/en/configurations.md) to compare presets and [Project setup](docs/en/project-setup.md) for
required actions, physics layers, and optional demo dependencies.

## Documentation

- **Start:** [Getting started](docs/en/getting-started.md) · [Controls](docs/en/controls.md) ·
  [Configurations](docs/en/configurations.md) · [Settings](docs/en/settings.md)
- **Code:** [Architecture](docs/en/architecture.md) · [Using it in your project](docs/en/integration.md) ·
  [Project setup](docs/en/project-setup.md) · [Migrating to 2.0.0](docs/en/migration-2.0.md)
- **Systems:** [Locomotion](docs/en/systems/locomotion.md) · [Camera](docs/en/systems/camera.md) ·
  [Input](docs/en/systems/input.md) · [Characters](docs/en/systems/characters.md) ·
  [Audio](docs/en/systems/audio.md) · [UI](docs/en/systems/ui.md) ·
  [World and navigation](docs/en/systems/world-and-navigation.md) · [Levels](docs/en/systems/levels.md)
- **Maintenance:** [Tests](docs/en/testing.md) · [Known issues](docs/en/known-issues.md) ·
  [Glossary](docs/en/glossary.md) · [Roadmap](docs/en/roadmap.md)

## Repository layout

| Folder | Contents |
|---|---|
| `addons/iso_orbit/` | Standalone reusable addons and explicit `adapter_*` packages |
| `gdscript/` | Demo application assembling the addons: `boot.tscn`, `main.tscn`, `playable_hero.tscn`, settings, HUD, NPCs, interactive props, and network demo |
| `shared/` | Shared demo content for GDScript and a future C# example: levels (`shared/world/levels/`), props (`shared/world/props/`), characters, equipment, shaders, textures, audio, and UI theme (see [shared/README.md](shared/README.md)). It also holds `WorldLighting`, the `ShaderIncludes` autoload, and three prop scripts; the levels place demo characters from `gdscript/npc/` and objects from `gdscript/things/` |
| `l10n/` | Interface translations (gettext `.po`) |
| `tests/` | Headless verification suites |
| `docs/` | Multi-language documentation |

## Tests

```bash
godot --headless --fixed-fps 60 --path . --script res://tests/run_checks.gd
```

Replace `godot` with your Godot 4.7.2 or 4.8 executable (on Windows, use the `_console.exe` build for stdout and exit
codes). To run specific suites, pass name filters after `--`, such as `-- camera input`. Exits with code `1` on any
failure. Details: [Tests](docs/en/testing.md).

## Roadmap

- A C# example in `csharp/` sharing the levels under `shared/world/levels/`.
- Rigged skeletal animations driven by `GroundCharacter` signals and queries in an `AnimationTree`.

## License

MIT — see [LICENSE](LICENSE). Exception: `icon.svg`, the Godot logo by Andrea Calabró, licensed under CC BY 4.0.

---

*This page matches Iso & Orbit 2.0.1.*
