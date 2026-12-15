# Ground Character

[← Documentation index (demo repository)](../../../docs/en/index.md)

**English** · [Español](README.es.md) · [日本語](README.ja.md) · [Português (Brasil)](README.pt_BR.md) · [Русский](README.ru.md) · [Türkçe](README.tr.md) · [简体中文](README.zh_CN.md)

A ready-made 3D character body (`GroundCharacter`) with gravity, tick-rate-independent jumping (coyote time and jump
buffering), customizable fall gravity/terminal speed, sprinting with stamina, stair climbing and descent, and optional
ledge protection. Horizontal movement comes from a pluggable `CharacterDrive` (use
`adapter_click_to_move_to_ground_character` for `NavigationMover`, or write your own drive). Exposes signals and
queries for animations, VFX, audio, and UI—including ground surface/normal/slope queries, `CharacterSounds`,
`CharacterMonitor`, `HandSway`, `CharacterHover`, and `CharacterAppearance`.

Part of Iso & Orbit. Tested on Godot 4.7.2 and 4.8. MIT license (see `LICENSE`).

## Contents

| File | Class | Responsibility |
|---|---|---|
| `ground_character.gd` | `GroundCharacter` (`CharacterBody3D`) | Gravity, jump, sprint, stairs, `move_and_slide()`, visual turning, state/animation signals and queries (`get_ground_surface()`, `get_ground_normal()`, `get_ground_angle()`), `teleport()`, external ticking (`simulation_mode`, `simulate()`), commands, snapshots, and `REPLICA` playback (`show_state()`) |
| `ground_surface.gd` | `GroundSurface` (`RefCounted`) | Standable ground hit (`position`, `height`, `normal`, `collider`, `get_slope_angle()`) |
| `character_drive.gd` | `CharacterDrive` (`Node`, abstract) | Supplies per-tick horizontal velocity, facing, run/sprint speeds, commands, and replay state |
| `character_state.gd` | `CharacterState` (`RefCounted`) | Full tick snapshot serializable in `FULL`, `OWNER`, and `VISIBLE` slices |
| `character_drive_state.gd` | `CharacterDriveState` (`RefCounted`, abstract) | Drive-specific state base class |
| `character_tick_component.gd`, `character_component_state.gd` | `CharacterTickComponent`, `CharacterComponentState` (`RefCounted`, abstract) | Tick-synchronized component state carried inside `CharacterState` (used by `CharacterHover`) |
| `stamina_state.gd` | `StaminaState` (`RefCounted`) | Serializable `Stamina` snapshot |
| `fall_settings.gd` | `FallSettings` (`Resource`) | Downward gravity scale, maximum fall speed, and braking time |
| `ledge_guard.gd` | `LedgeGuard` (`Node`) | Stops or slides horizontal motion at cliff edges; exposes `constraining_changed`, `is_constraining()`, and `reset()`. After `GroundCharacter.restore_state()` no signal comes and `is_constraining()` is `false` until the guard runs again; replayed ticks report only a change against what listeners heard last (`notify_restored()`, `set_replaying()`, `notify_replayed()`, called by `GroundCharacter`) |
| `stamina.gd` | `Stamina` (`Node`) | Decoupled sprint stamina pool |
| `character_action_input.gd` | `CharacterActionInput` (`Node`) | Maps Shift and Space **Input Map** actions to `sprint_requested` and `jump()` |
| `character_sounds.gd` | `CharacterSounds` (`Node3D`) | Spatial 3D audio driven by character signals |
| `hand_sway.gd` | `HandSway` (`Node`) | Stride swing and spring inertia for held items |
| `character_hover.gd` | `CharacterHover` (`Node3D`) | Visual floating above ground, smooth stair glide, bob, lean, step suppression, and optional fall override |
| `damped_spring.gd` | `DampedSpring` (`RefCounted`) | Sub-stepped scalar damped spring |
| `character_monitor.gd` | `CharacterMonitor` (`Label`) | Live text panel for state queries and event history; with `character` unset it watches its parent character. `character` can change during play, and network replicas are supported |
| `character_appearance.gd` | `CharacterAppearance` (`Node`) | Runtime model swapper |
| `stamina_bar.gd`, `stamina_bar.tscn` | `StaminaBar` (`ProgressBar`) | HUD bar driven by `Stamina` signals |

Standalone—requires no other addon: assign any node that implements `CharacterDrive` to `GroundCharacter.drive`. For
click-to-move navigation, pair it with `addons/iso_orbit/click_to_move/` and
`addons/iso_orbit/adapter_click_to_move_to_ground_character/` (`NavigationMoverDrive`); see the
[click-to-move instructions](../../../docs/en/integration.md#click-to-move-with-the-ready-made-body).

## Setup

1. Copy this folder to `res://addons/iso_orbit/ground_character/` (plus `click_to_move/` and
   `adapter_click_to_move_to_ground_character/` if using navigation movement).
2. Assemble the character hierarchy:

   ```
   Player               CharacterBody3D with ground_character.gd
   ├── CollisionShape3D
   ├── Visual           Node3D holding a −Z-facing model
   ├── NavigationMover  from click_to_move
   ├── Drive            NavigationMoverDrive from adapter_click_to_move_to_ground_character
   ├── LedgeGuard       optional
   └── Stamina          optional
   ```

   In the **Inspector**, assign `Drive.mover` to `NavigationMover` and `Player`'s `drive`, `visual`, `ledge_guard`, and
   `stamina`. The demo enables `floor_constant_speed` (the character keeps its speed on ramps) and places characters on
   physics layer 2 colliding with layers 1, 2, and 4 (the level, other characters, invisible walls).
   `get_ground_height()` and, with `floor_mask` at its default `0`, `LedgeGuard` search with the body's collision mask,
   so other characters count as standable ground; set `LedgeGuard.floor_mask` to layers 1 and 4 to leave them out. The
   guard never counts a surface steeper than the body's `floor_max_angle` as ground. Match `NavigationMesh`
   **Agents → Max Climb** to `max_step_height` (0.3 m) and test the baked route against the real collider, keep
   `LedgeGuard.max_drop >= max_step_height`, and keep `floor_snap_length < max_step_height` if you want `stair_taken`
   on step-downs. The body may stand rotated in the level: the character turns only `Visual`, relative to the body,
   starts facing along the body's −Z, and `teleport(position, facing)` turns it later.
3. For keyboard sprint and jump, add a `Node` with `character_action_input.gd`, assign `character`, and add `sprint`
   (Shift) and `jump` (Space) under **Project → Project Settings → Input Map** (missing actions log one error at
   startup and stay inactive).
4. Optional helpers: `CharacterSounds` with `AudioStreamPlayer3D` children, `HandSway` linked to `character` and a hand
   node, `CharacterAppearance` with `slot` and `models`, and `CharacterMonitor` inside a `CanvasLayer`.
5. For visual floating, insert a `Node3D` with `character_hover.gd` between `Visual` and `Model` (`Visual/Hover/Model`)
   and point `CharacterAppearance.slot` to `Hover`. Floating moves only the visual model, suppresses footsteps by
   default, and optionally applies slower `FallSettings`.
6. Optionally assign a `FallSettings` resource to `GroundCharacter.fall` to customize base falling gravity/speed.

Setup errors print warnings at startup (and missing `drive` shows a live warning in the **Scene** dock). The demo's
`gdscript/player/player.tscn` has a 1.8 m capsule, `floor_constant_speed` on, a ledge guard, stamina, and a hover that
starts disabled with a slower floating `FallSettings`; the demo's `settings_applier.gd` applies saved settings over some
of these values at startup and on every change. See `docs/en/integration.md` for copying the assembled hero and
`docs/en/systems/characters.md` for replacing models.

AI can command the same body directly via `NavigationMover.move_to()`, `GroundCharacter.jump()`, and
`sprint_requested`.

For replays or networking, set `simulation_mode = SimulationMode.MANUAL` and step ticks with `simulate(delta)`; use
`create_state()`, `capture_state()`, `restore_state()`, `command_given`, and `apply_command()` for deterministic
rollbacks (including replay-safe `LedgeGuard` state). A restored state also brings back the relative order in which
live fall overrides (`set_fall_override()`) were put in place, so equal-priority overrides keep their order; that order
goes only into `FULL` bytes, an owner's correction keeps the receiving peer's own order, and a snapshot neither keeps a
source alive nor brings back a freed or removed one. Set `simulation_mode = SimulationMode.REPLICA` and call
`show_state()` for network replicas: they report steps, jumps, and landings as a simulated character does, and visual
and audio components query `is_on_ground()`, `get_ground_normal()`, and `get_ground_angle()` so they behave identically
on replicas.

A command sets what the character means to do (jump as soon as it can, a destination, a direction, a facing, a stop),
so a command given twice in one tick leads the character as one given once. A network peer correcting its player's
character relies on this: it restores an earlier state, replays the ticks since then, and gives the current tick's
commands again on top. Custom drives and custom `CharacterTickComponent` implementations must keep two
invariants: every tick-mutated field belongs in state, and re-applying the same command within one tick is idempotent.

On `GodotPhysics3D`, a body's gravity reads zero until its first physics step after it enters its space; Jolt Physics
knows it at once. A body stepped externally before that step, such as a player's character that a network peer starts
predicting in the frame it enters the tree, uses the space's own gravity until then, which is what Jolt Physics gives
it; gravity areas apply from its first step. This works around Godot 4.7.2 and is rechecked with each engine update.

## Example and checks

With `Player`, `NavigationMover`, and `NavigationMoverDrive` wired:

```gdscript
mover.move_to(Vector3(0, 0, -8))
character.sprint_requested = true
character.jump()
```

In the demo repository, run `tests/run_checks.gd -- movement character_actions character_state replay drive` (command in
`docs/en/testing.md`). These suites verify locomotion, jump/stamina, ground surfaces and normals, `LedgeGuard`
constraint signals/replay safety, `CharacterMonitor` runtime switching, stairs, teleports, `CharacterDrive`,
deterministic replays, commands given twice, and a body new in the world that runs its first tick at once, on both
Jolt Physics and `GodotPhysics3D`.

`GroundCharacter` requires `up_direction = Vector3.UP` and an assigned `drive` before tree entry. Navigation and input
are separate packages; sounds and model scenes belong to the game. Peers exchanging `CharacterState` snapshots must
register tick components in the same order.

## Documentation

In the demo repository: `docs/en/integration.md`, `docs/en/systems/locomotion.md`, `docs/en/systems/input.md`
(`CharacterActionInput`), `docs/en/systems/audio.md`, `docs/en/systems/characters.md`, and `docs/en/systems/levels.md`.

---

*This page matches Iso & Orbit 2.0.0.*
