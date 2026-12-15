# Documentation

**English** · [Español](../es/index.md) · [日本語](../ja/index.md) · [Português (Brasil)](../pt_BR/index.md) · [Русский](../ru/index.md) · [Türkçe](../tr/index.md) · [简体中文](../zh_CN/index.md)

Iso & Orbit provides a click-to-move character controller and an orbit camera for isometric and top-down RPGs. It
includes a three-level demo for single-player and network play. The framework has been tested on Godot 4.7.2 and 4.8.
Start with the [README](../../README.md) for an overview.

The English documentation is maintained first and serves as the reference for translations, which may lag behind it.

## First working integration

1. [Run the demo](getting-started.md) to try the default controls and demo levels.
2. [Transfer the demo's hero](integration.md#taking-the-demos-hero-into-your-project) into a minimal test level in your
   project. Complete the file copy, **Input Map**, and navigation mesh steps before customizing the character.
3. [Choose a configuration](configurations.md): manual orbit, path-guided mouse movement, or camera-follow exploration.
4. Use the [Locomotion](systems/locomotion.md), [Input](systems/input.md), and [Camera](systems/camera.md) references
   to tune individual properties, and [Characters](systems/characters.md) to replace the model or wire visual effects.

## Documentation menu

Choose a topic below. Standalone addon setup guides follow the system references.

### Start

- [Getting started](getting-started.md): requirements, opening and running the demo (single-player and network), and
  running the test suite.
- [Controls](controls.md): full mouse and keyboard reference, LMB click vs. hold, RMB + WASD modes, camera controls,
  and action prompts.
- [Settings](settings.md): every option in the in-game **Settings (F10)** window, its saved key, its default, and the
  node property it controls.
- [Configurations](configurations.md): how script defaults, scene overrides, and saved settings interact, exact node
  paths, and three ready-made setups.
- [Editing scenes in the editor](editor_authoring.md): node references, configuration warnings, editor camera preview,
  resizable solid props, patrol routes, and editor-side checks.

### Code

- [Migrating from 1.3.0 to 2.0.0](migration-2.0.md): adding `NavigationMoverDrive`, updating copied scenes and code,
  and adopting new 2.0.0 APIs.
- [Architecture](architecture.md): scene hierarchy, data flow across one physics tick, package boundaries, and design
  rationale.
- [Using it in your project](integration.md): addon dependency table, standalone camera, ready-made body, full hero
  transfer, custom bodies, and NPCs.
- [Project setup](project-setup.md): physics layers, **Input Map** actions, node groups, autoloads, and **Project
  Settings** expected by the components.

### Systems

- [Locomotion](systems/locomotion.md): `LocomotionSettings`, `GroundMotion`, `NavigationMover`, `PatrolController`,
  `CharacterDrive`, `GroundCharacter`, state signals and queries (including ground surfaces and `CharacterMonitor`),
  stairs, slopes, jump, `FallSettings`, stamina, `LedgeGuard`, and replays/network replicas.
- [Camera](systems/camera.md): `OrbitCameraRig` (RMB orbit, mouse wheel zoom curve, automatic follow) and `CameraArm`
  (collision, occlusion pull-in, close-range fade).
- [Input](systems/input.md): `PointClickMoveInput` (LMB click/hold, RMB look-around, RMB + WASD, cursor handling) and
  `CharacterActionInput`.
- [Characters](systems/characters.md): standalone models and equipment, ten hero looks (`CharacterAppearance`),
  `HandSway`, `CharacterHover`, and `OccludedSilhouette`.
- [Audio](systems/audio.md): `CharacterSounds` and synthesized audio assets.
- [UI](systems/ui.md): `UiRoot` window stack, the settings window, HUD widgets, theme variations, and translations.
- [World and navigation](systems/world-and-navigation.md): demo levels, places and NPCs, surface materials and baked
  textures, the mountain, and baking the navigation mesh.
- [Levels](systems/levels.md): game shell, `LevelHost`, `LoadingScreen`, `LevelPortal`, `SpawnPoint`, `PlayableHero`,
  and Lonely Isle.

### Addon setup guides

- [Click-to-move components](../../addons/iso_orbit/click_to_move/README.md)
- [Ground character](../../addons/iso_orbit/ground_character/README.md)
- [Click to move → ground character](../../addons/iso_orbit/adapter_click_to_move_to_ground_character/README.md)
- [Interactables](../../addons/iso_orbit/interactables/README.md)
- [Click to move → interactables](../../addons/iso_orbit/adapter_click_to_move_to_interactables/README.md)
- [Cursors](../../addons/iso_orbit/cursors/README.md)
- [Network play](../../addons/iso_orbit/network/README.md)
- [Ground character → network](../../addons/iso_orbit/adapter_ground_character_to_network/README.md)
- [Levels → network](../../addons/iso_orbit/adapter_levels_to_network/README.md)
- [Orbit camera](../../addons/iso_orbit/orbit_camera/README.md)
- [Occluded silhouette](../../addons/iso_orbit/occluded_silhouette/README.md)
- [Points of interest](../../addons/iso_orbit/points_of_interest/README.md)
- [UI screens](../../addons/iso_orbit/ui_screens/README.md)
- [Debug panels](../../addons/iso_orbit/debug_panels/README.md)
- [Level transitions](../../addons/iso_orbit/levels/README.md)

### Maintenance

- [Tests](testing.md): running the headless test suite, coverage by suite, and writing new checks.
- [Known issues](known-issues.md): current limitations, engine quirks, and workarounds.
- [Glossary](glossary.md): canonical terms used across the code and documentation.
- [Roadmap](roadmap.md): planned future work.

---

*This page matches Iso & Orbit 2.0.0.*
