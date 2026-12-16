# Audio

[← Documentation index](../index.md)

`GroundCharacter` emits signals for discrete locomotion events (`stepped(sprinting)`, `jumped`, `landed(impact_speed)`,
and `sprint_changed(sprinting)`; see [What the character reports](locomotion.md#what-the-character-reports)). Audio,
VFX, and animations connect to those signals while `GroundCharacter` stays decoupled from them. When steps are disabled
or suppressed (`steps_enabled` is `false` or `CharacterHover` is floating), no footsteps play regardless of
`footsteps_enabled`. A floating hero descending at 2 m/s touches down below `landing_min_speed` (2.5 m/s), emitting
`touched_floor` without `landed` and therefore playing no landing thud.

## CharacterSounds

`CharacterSounds` (`Hero/Character/Sounds`) is a `Node3D` child of `GroundCharacter` containing `AudioStreamPlayer3D`
children, so sounds emit spatially from the character and work identically for NPCs and network replicas. Removing
`CharacterSounds` leaves character physics and gameplay unchanged—just silent.

| Sound | Child node | Behavior |
|---|---|---|
| Footsteps | `Footsteps` | `AudioStreamRandomizer` cycling four variants with ±8% pitch and volume randomization (up to 3 simultaneous voices). While sprinting, raises pitch (`sprint_step_pitch = 1.08`) and volume (`+2 dB`); cadence accelerates naturally because steps follow distance |
| Jump | `Jump` | Foot push-off and cloth whoosh |
| Landing | `Land` | Impact thud scaled by fall speed: full volume at `land_full_speed` (10 m/s), floored at `min_land_volume` (`0.3` / 30%) |
| Sprint start | `SprintStart` | Push-off and rising air rush when sprinting begins |
| Sprinting | `SprintLoop` | 2 s loop of quick breathing and air, faded in and out over `sprint_loop_fade` (0.25 s) |

| Property | Default | Meaning |
|---|---|---|
| `character` | parent | Source `GroundCharacter` whose signals trigger playback |
| `footsteps`, `jump`, `land`, `sprint_start`, `sprint_loop` | — | `AudioStreamPlayer3D` child references |
| `footsteps_enabled`, `jump_enabled`, `sprint_enabled` | `true` (`sprint_enabled = false` in `player.tscn`) | Per-category sound toggles (`jump_enabled` covers jump and landing; `sprint_enabled` covers start and loop) |
| `sprint_step_pitch`, `sprint_step_volume_db` | `1.08`, `+2 dB` | Pitch scale and volume offset for footsteps while sprinting |
| `land_full_speed`, `min_land_volume` | 10 m/s, `0.3` | Speed reaching full landing volume and minimum landing volume fraction |
| `sprint_loop_fade` | 0.25 s | Fade-in and fade-out duration for `SprintLoop` |

Base player volumes are configured on the `AudioStreamPlayer3D` nodes in `gdscript/player/player.tscn` and can be
adjusted live in the editor via **Scene → Remote**. `Land` is the one exception—its volume is calculated before each
landing from `impact_speed`, `land_full_speed`, and `min_land_volume`. In the demo, sound groups and master volume live
under **Settings (F10) → Sound**; `sprint_enabled` defaults to `false` both in `player.tscn` and in saved defaults.
Master volume controls the `Master` audio bus as a linear amplitude percentage (50% = −6 dB; 0% mutes the bus).

## The sounds themselves

The `.wav` assets in `shared/audio/character/` were synthesized procedurally (falling-pitch sine thuds, band-pass
filtered noise crunches and air). `SprintLoop` embeds a `smpl` loop chunk with a crossfaded seam so Godot's default
**Detect From WAV** import loop mode plays without clicking.

To replace them with recorded audio, drop `.wav` or `.ogg` files with matching names into `shared/audio/character/` (or
reassign streams on the `AudioStreamPlayer3D` nodes in `player.tscn`).

---

*This page matches Iso & Orbit 2.0.1.*
