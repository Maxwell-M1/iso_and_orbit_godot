# Characters

[← Documentation index](../index.md)

Character models are assembled from primitive meshes (capsules, cylinders, spheres, prisms) by a script and kept
separate from gameplay logic under `shared/characters/`. Any model can serve as the player hero or as a level NPC. To
copy the assembled playable hero into another project, follow
[Transfer the demo's hero](../integration.md#taking-the-demos-hero-into-your-project); for movement and camera presets,
see [Configurations](../configurations.md).

## Models and equipment

| Model (`shared/characters/models/`) | Appearance | Equipment |
|---|---|---|
| `knight.tscn` | Knight: plate armor, bucket helm with T-visor and red crest, red surcoat with cross, pauldrons | Sword, round shield with cross |
| `ranger.tscn` | Ranger: green hood with tail, pale eyes in shadow, quiver of arrows on the back | Bow |
| `mage.tscn` | Wizard: bell-shaped purple robe with gold trim, bent pointed hat, white beard | Glowing floating orb with rings, spellbook |
| `dwarf.tscn` | Dwarf: short and wide, red beard with bead, nose, horned helmet | Two-handed axe |
| `rogue.tscn` | Rogue: dark hood, yellow eyes, red mask, three-panel cloak, belt pouch | Two daggers (left in reverse grip) |

Conventions shared by the five standalone models above:

- The model faces −Z with its feet at local `(0, 0, 0)`.
- Hands are empty `Node3D` sockets named `RightHand` and `LeftHand`. Instance a weapon or item from `equipment/`
  (staff, sword, shield, bow, axe, dagger, book, orb) as a child of a hand node; the equipment scene's origin is the
  grip point. Swap weapons by replacing the hand node's child in the editor or at runtime; rotate the child to adjust
  weapon tilt.
- Shared equipment materials (steel, brass, leather, bone, glowing gems and eyes) live in
  `shared/characters/materials/`; look-specific shader materials live in `shared/characters/materials/looks/`. Body and
  clothing colors come from those shaders rather than shared world materials.

## Hero looks

The playable hero wears one of ten mage looks (look 8, Necromancer, by default), placed at
`Hero/Character/Visual/Hover/Model` so it rotates with `Visual` and floats with `Hover`. All ten looks fit the player's
collision capsule, provide `EyeRight` and `EyeLeft`, and carry a staff under `RightHand`.

| # | Look | Highlights |
|---|---|---|
| 1 | Storm Mage | Slate robe with lightning and glowing hem, storm clouds on shoulders, sparking hood crest and eyes, ball-lightning staff |
| 2 | Chronomancer | Turquoise and bronze robe, chest clock face, clock halo, floating gears, brass goggles with amber lenses, hourglass staff |
| 3 | Hooded Mystic | Deep hood and cloak; faceless except for two glowing amber eyes in shadow |
| 4 | Stargazer | Night-blue starry robe, moon hat, wide upward-gazing eyes, ringed-star staff |
| 5 | Pyromancer | Scarlet robe with flames along hem, shoulders, and crown, fiery eyes, fire staff |
| 6 | Cryomancer | White fur-trimmed robe, ice crown and shoulder crystals, bright blue eyes, crystal staff |
| 7 | Druid | Brown robe, leaf cape, branching antlers, amber slit-pupil eyes, gnarled seed staff |
| 8 | Necromancer | Black and violet tattered robe, fan collar, green lights in eye sockets, skull on shoulder and staff |
| 9 | Archmage | White and gold robes, beard, tall sapphire hat, sapphire eyes with monocle, rune waist ring |
| 10 | Battle Mage | Short robe, plate pauldrons, cloak, belt potions, hip book, golden eyes under stern brows, spear staff |

Models live in `shared/characters/models/mage_options/` and their staffs in `shared/characters/equipment/staff*.tscn`.
`RightHand` sits 0.52 m from the body axis so staffs clear the robes (0.55 m on the Archmage, 0.49 m on the Battle
Mage). Hero looks provide `RightHand` only; the Battle Mage's book attaches to `LeftHip`.

In the start level (`shared/world/levels/world/world.tscn`), all ten looks stand in a numbered row south of the south
wall (east of the gap), facing south with an unobstructed walkway in front.

## CharacterAppearance

Switches the hero model at runtime (**Settings (F10) → Character → Hero look**). `set_look(number)` frees the current
model, instances the new one under the same `model_name`, resets its physics interpolation (preventing a one-frame
slide from the world origin), and passes the new model's `RightHand` to `HandSway`. `OccludedSilhouette` detects new
meshes automatically.

| Property | Default | Meaning |
|---|---|---|
| `slot` | — | Container node holding the model (`Visual/Hover` on the player, beneath the `Visual` node rotated by `GroundCharacter`) |
| `model_name` | `Model` | Node name assigned to the instanced model inside `slot` |
| `models` | — | Array of selectable `PackedScene` models; look numbers are 1-based indices into this list |
| `hand_sway` | — | Optional `HandSway` retargeted to the new model's hand on switch |
| `hand_path` | `RightHand` | Relative path inside the model scene to the held-item hand node |

`get_look()` returns the active 1-based index (`0` if the current model is not in `models`), and `get_model()` returns
the active model node or `null`. Signal: `look_changed(model)`. The `look` property wraps `get_look()` and
`set_look()`, allowing save systems or network schemas to bind appearance via a property path.

### Use your own model with the playable hero

1. Open your copied `gdscript/player/player.tscn` (or replace the `Character` instance inside `playable_hero.tscn`
   while preserving node paths or reassigning `PlayableHero`'s exported links). Replace `Visual/Hover/Model` with your
   model scene and name its root `Model`. Place its feet at local `(0, 0, 0)` and orient its front along −Z inside the
   model scene itself, leaving `Visual` free for `GroundCharacter` to rotate. Resize the body's `CollisionShape3D` and
   rebake the navigation mesh if your character needs different clearance (see
   [Physics layers and navigation](world-and-navigation.md#physics-layers-and-navigation)).
2. To support switchable looks, populate `Appearance.models` in the **Inspector** (1-based look numbers) and give each
   model a hand node at `Appearance.hand_path` (`RightHand` by default). Without a held item, remove `RightHandSway`
   and clear `Appearance.hand_sway`. `CharacterAppearance.set_look()` retargets `HandSway` and `OccludedSilhouette`
   automatically.
3. For a single static model, remove `Appearance` and clear `PlayableHero.appearance` (plus `RightHandSway` if unused).
   If you keep `Appearance` inside the full demo, replace `Appearance.models` as well—otherwise `SettingsApplier` calls
   `set_look()` with the saved index at startup and switches back to a mage look.

Ensure your model fits the collision capsule and level ceilings. When `CharacterHover.enabled` is `true`, the visual
model rises above the body without raising its collider, so leave extra ceiling clearance or keep `Hover.enabled` off.
`Silhouette.target` and `CameraArm.fade_target` already point to `Visual`, so replacement models under `Visual` are
included automatically.

## HandSway: a staff in the hand, not glued to the side

`HandSway` (`RightHandSway` on the player) offsets and tilts the model's hand node relative to its rest transform:

- **Stride swing:** Driven by `GroundCharacter.get_step_phase()` in lockstep with footsteps. On each step, the hand
  reaches an alternating forward/backward extreme (±7 cm) and dips 2.5 cm; halfway between steps it passes center. Item
  tilt lags slightly (±7°). Amplitude scales with speed, grows 1.5× while sprinting, and fades smoothly to rest when
  stopped, airborne, or when steps are not counted (`is_counting_steps()` is `false`).
- **Forward run lean:** Tilts the item 6° forward at running speed.
- **Spring inertia:** A `DampedSpring` (1.8 Hz, damping 0.45) reads `GroundCharacter.get_local_acceleration()` so the
  item tip lags back on acceleration, pitches forward on braking, and swings outward in turns without stair jolt.
  Touching the ground (`touched_floor`, including soft landings) dips the hand proportionally to fall speed; jumping
  dips it slightly. Positive `tilt_per_acceleration` (0.45°) lags behind acceleration; negative leans into it.

`HandSway` runs in the physics tick after `GroundCharacter`, so physics interpolation smooths it identically to the
body. Step phase stays continuous across stops: resuming after a mid-step halt triggers the next step at
`first_step_distance` without a phase jump. Add extra `HandSway` nodes for a second hand or NPCs. Tuning properties sit
under **Inspector → Swing** and **Inspector → Inertia**. Because `HandSway` reads public `GroundCharacter` queries, it
works identically on network replicas (see
[Driving from outside and replays](locomotion.md#driving-from-outside-and-replays)).

## CharacterHover: floating above the ground

`CharacterHover` floats a `GroundCharacter`'s visual model `height` above the ground, gliding smoothly over stairs,
bobbing gently, leaning into motion and acceleration, and sagging on touchdown. Only the visual model moves—the
collision body still walks slopes, climbs stairs, jumps, obeys `LedgeGuard`, and drives the camera as usual. An
optional `FallSettings` resource overrides downward fall speed (used in the demo for a slow floating descent). Toggle
it in the demo via **Settings (F10) → Character → Float above the ground**.

Place `CharacterHover` between `Visual` and `Model`:

```
Player (GroundCharacter)   Hero/Character in the demo
└── Visual                 rotated by GroundCharacter toward movement facing
    └── Hover              CharacterHover: lifts, bobs, and leans itself
        └── Model          active look; CharacterAppearance.slot points to Visual/Hover
```

Because `GroundCharacter` writes only `Visual`'s rotation and `CharacterHover` writes only its own transform, the two
never fight. Models placed in `CharacterAppearance.slot` (`Visual/Hover`) are automatically picked up by
`OccludedSilhouette` and `CameraArm.fade_target`. Tilt is computed in `Visual`'s local axes, so rotating `Hover` for a
differently oriented model still leans accurately along travel.

### Steps

While floating, `CharacterHover` suppresses footsteps via `GroundCharacter.set_steps_suppressed(self, true)`—muting
`stepped`, footstep audio, and staff stride swing—and releases suppression once settled back on the ground. It never
mutates `steps_enabled`, so gameplay switches and multiple suppressing components coexist; leaving the tree
releases suppression and re-entering reapplies it. Enable `steps_while_floating` for creatures that push off the ground
rhythmically while hovering. Check `GroundCharacter.is_counting_steps()` to see whether steps are currently active.

### The fall

When `fall` (`FallSettings`; see [Locomotion: The fall](locomotion.md#the-fall)) is assigned, `CharacterHover`
registers a priority-`0` fall override (`GroundCharacter.set_fall_override(self, fall)`) from the start of the rise
until the model settles back down. Jump ascent is unchanged; downward acceleration slows and caps at `fall.max_speed`.
Enabling floating mid-fall brakes excess downward speed over `braking_time`; disabling floating keeps slow descent
until the model settles, then restores normal gravity. Leaving the scene tree releases the override, and leaving `fall`
empty preserves normal gravity. `CharacterHover` registers its override anew at the start of each rise, so it is then
the latest of the priority-`0` falls and wins ties among them; any gameplay override registered at priority `1` or
higher wins over it. Reassigning `fall` while floating updates the active override in place.

The demo assigns `gdscript/player/player_floating_fall.tres` (`gravity_scale = 0.5` vs. the body's `3`, `max_speed =
2 m/s`). From the apex of a 1 m jump, the floating hero descends in 0.68 s instead of 0.25 s and touches down at
2 m/s—below `landing_min_speed` (2.5 m/s), producing a soft `touched_floor` without `landed` or landing audio.

### How it follows the ground

On the ground, `CharacterHover` glides toward a look-ahead ground height with time constant `glide_time`. Because look-
ahead distance matches the smoothing lag, ramps show zero lag and staircases trace a smooth diagonal line without
dipping between steps (roughly half a step lower over each stair edge than static `height`).

Look-ahead probes step forward in ≤ 0.15 m increments up to 0.9 m ahead; each segment allows ground height to change by
at most `max_step_height` or the steepest walkable slope, and rays starting inside geometry fail, stopping the scan at
walls, fences, gaps, and guarded ledges. At ramp transitions, the glide rounds corners gently (~0.05 m dip at the
demo's 15° ramp bends).

While airborne and on the landing tick, the model tracks the body 1-to-1 so jump arcs and drops match physics exactly;
residual glide offset decays over `glide_time`.

Raycast budget: up to 7 rays per physics tick while floating and running, 1 while standing, and 0 while airborne or
disabled. `GroundCharacter.teleport()` snaps the hover immediately (finishing any in-progress rise) regardless of
physics interpolation; call `snap()` to do the same manually. `reset_physics_interpolation()` or a single-tick
horizontal jump over 1 m also snaps height while letting an active rise continue.

### The sway

Vertical bobbing runs on elapsed time (`bob_period = 2.4 s`, `bob_height = 4 cm` at rest) and blends smoothly with
speed: at base running speed it runs `run_bob_rate` (1.5×) faster at `run_bob_scale` (0.5×) amplitude for a calmer,
livelier float. Phase integrates continuously so speed changes never pop the model, and `random_bob_phase`
desynchronizes multiple hovering characters. Bobbing is clamped to `height` so the model never dips into the ground.

### Tilt and inertia

- **Movement lean:** Leans `run_lean` (8°) into horizontal travel at base running speed (forward, sideways, or
  backward), scaling up to `max_lean_scale` (1.5×) while sprinting.
- **Acceleration inertia:** Applies `tilt_per_acceleration` per 1 m/s² of `GroundCharacter.get_local_acceleration()`,
  clamped to `max_inertia_tilt` (15°). Uses the same sign convention as `HandSway`: positive lags behind acceleration,
  negative (default −0.25°) tilts into acceleration like a hovering craft.
- Both lean and inertia filter through `DampedSpring` (`spring_frequency = 1.5 Hz`, `spring_damping = 0.5`) pivoting
  around `tilt_pivot_height` (0.9 m above the feet, near the waist) so feet do not swing wide.
- **Touchdown and jump sag:** `touched_floor` pushes the model down by `landing_kick` per 1 m/s of fall speed, and
  `jumped` applies `jump_kick`, returning via spring. Sag is clamped to `max_drop` (0.15 m) and current hover height
  (the demo's `landing_kick = 0.2` dips ~2 cm on a 2 m/s touchdown).

### Turning it on and off

Enabling `enabled` raises the model smoothly to `height` over `rise_time` (0.5 s); disabling settles it back down over
the same duration and restores footsteps on ground contact. Bob, lean, and sag scale with rise progress. Setting
`enabled` before the first physics tick (in the scene or via startup settings) starts fully floated with no rise
animation.

`floating_changed(floating)` emits at the start of the rise (`true`) and once fully settled (`false`). `is_floating()`
reports the current state, and `get_hover_height()` returns the model's current vertical offset above the body's feet.

Rise/settle progression—and the step suppression and fall override it toggles—register as a `CharacterTickComponent`
(`GroundCharacter.add_tick_component()`; see
[Driving from outside and replays](locomotion.md#driving-from-outside-and-replays)), so they advance deterministically
in rollback replays and network replicas and serialize inside `CharacterState`. Visual glide, bob, and spring tilt run
in the physics tick after the body.

### Properties

| Group | Property | Default | Meaning |
|---|---|---|---|
| | `character` | — | Target `GroundCharacter` (nearest ancestor if unset) |
| | `enabled` | `true` (`false` in `player.tscn`) | Enable floating |
| | `height` | 0.35 m | Hover height of the model's feet above ground |
| | `rise_time` | 0.5 s | Rise and settle duration (`0` is instant) |
| | `steps_while_floating` | `false` | Keep counting steps while floating |
| | `fall` | — (`player_floating_fall.tres` in the demo) | Optional `FallSettings` override while floating |
| **Glide** | `glide_time` | 0.3 s | Time to cover 95% of a ground height change (`0` tracks every stair directly) |
| **Sway** | `bob_height` | 0.04 m | Vertical bob amplitude while standing |
| **Sway** | `bob_period` | 2.4 s | Full bob cycle duration while standing (minimum 0.5 s) |
| **Sway** | `run_bob_scale` | `0.5` | Bob amplitude scale at running speed |
| **Sway** | `run_bob_rate` | `1.5` | Bob frequency multiplier at running speed |
| **Sway** | `random_bob_phase` | `true` | Randomize initial bob phase |
| **Tilt** | `run_lean` | 8° | Lean angle into travel direction at running speed |
| **Tilt** | `max_lean_scale` | `1.5` | Maximum lean multiplier while sprinting |
| **Tilt** | `tilt_pivot_height` | 0.9 m | Pivot height above the feet for leaning |
| **Inertia** | `tilt_per_acceleration` | −0.25° per m/s² | Positive lags behind; negative tilts into acceleration |
| **Inertia** | `max_inertia_tilt` | 15° | Maximum acceleration-driven tilt |
| **Inertia** | `landing_kick` | `0.05` (`0.2` in the demo) | Downward impulse per 1 m/s fall speed on `touched_floor` |
| **Inertia** | `jump_kick` | 0.3 m/s | Downward impulse on jump take-off |
| **Inertia** | `max_drop` | 0.15 m | Maximum sag (also clamped by current hover height) |
| **Inertia** | `spring_frequency`, `spring_damping` | 1.5 Hz, `0.5` | `DampedSpring` tuning for tilt and sag |

### Things to know

- Because the model floats `height` higher than the body while `OrbitCameraRig.focus_height` and
  `CameraArm.occlusion_points` measure from the body origin, raise them if you configure a high hover.
- Low ceilings can intersect a floating model because the collision capsule does not rise with the visual.
- `CharacterHover` smooths stairs for the model only; use `OrbitCameraRig.height_follow_time` (0.15 s in the demo) to
  smooth the camera.
- If `fall.max_speed < GroundCharacter.landing_min_speed`, floating jumps emit `touched_floor` without `landed`. Raise
  `fall.max_speed` or lower `landing_min_speed` if you want landing sounds while floating.
- Up must be +Y (`Vector3.UP`), matching `GroundCharacter`.
- When `Engine.time_scale` is `0`, both `CharacterHover` and `HandSway` hold their poses (see
  [GroundCharacter](locomotion.md#groundcharacter)).
- Network replicas float identically to simulated characters because `CharacterHover` reads
  `GroundCharacter.is_on_ground()` and snaps on replica teleports; rollback replays advance rise progress in lockstep
  with physics ticks.
- Invalid setups print warnings at startup (hover not under `Visual`, missing model, duplicate hover on one character,
  or `CharacterAppearance.slot` not pointing to the hover).
- `DampedSpring` (shared by `CharacterHover` and `HandSway`) exposes `update(target, frequency, damping, delta)`,
  `value`, `speed`, `keep_within(limit)`, and `reset()`, sub-stepping stiff springs automatically for stability.

### Measured behavior

Verified in `tests/character_state_checks.gd` with demo defaults at 60 physics ticks per second (bob disabled for path
measurements):

- Standing: 0.31–0.39 m above feet (0.35 m height ± 4 cm bob).
- Stairs east of the platform: ≤ 0.031 m vertical change per tick (vs. body's 0.100 m up and 0.138 m down), monotonic
  along travel, maintaining ≥ 0.17 m clearance above steps.
- Along the ramp: 0.347–0.350 m above ground with zero lag; dips to ~0.30 m at bends.
- Jump without kicks: holds height within 0.6 mm in air and on landing; with kicks, sags 0.021 m at a 2 m/s touchdown.
- Slower fall: 1 m jump peaks at 1.000 m and touches down at 2.00 m/s without `landed`. Enabled mid-fall at 6.4 m/s,
  decelerates to 2.2 m/s in 0.3 s (≤ 0.67 m/s per tick); disabled mid-fall, holds 2 m/s for 30 settle ticks before
  resuming 29.4 m/s² gravity.
- At a guarded platform edge, against a 0.4 m block, and before a walled terrace: zero spurious dip or rise.
- Toggled mid-run: ≤ 0.018 m per tick; settles in 31 ticks (`rise_time = 0.5 s`) and restores footsteps. Saved on at
  startup, the hero floats from frame 1.

## OccludedSilhouette: one shape, the weapon outlined, a rim

When walls, mountains, houses, or trees hide the hero, `OccludedSilhouette` draws a flat light-blue silhouette with
held equipment outlined on top and a bright outer rim around the whole figure.

`OccludedSilhouette` (`Silhouette` on `player.tscn`) assigns `material_overlay` to every mesh under `target`—including
meshes added later via `SceneTree.node_added` (such as swapped looks or weapons)—without modifying the model's base
materials, so the same model placed elsewhere in a level has no silhouette. Body meshes and meshes under `gear_nodes`
(`RightHand`, `LeftHand`) receive distinct pass chains; update `gear_nodes` for custom socket names (unmatched nodes
default to the body chain). Any existing `material_overlay` on those meshes is replaced.

A stencil buffer ensures each screen pixel is shaded once: each pass draws only where the stencil value is lower than
its own and immediately writes its own value (`stencil_mode read, write, compare_greater, N`). Shaders and materials
live in `addons/iso_orbit/occluded_silhouette/`:

| Pass | `render_priority` | Stencil | Purpose |
|---|---|---|---|
| `silhouette_mask` | `1` | writes `4` | Invisible depth-tested pass marking visible character pixels so silhouette passes skip them |
| `silhouette_body` | `2` | `< 2` → `2` | Flat body fill merging overlapping body parts into one clean shape |
| `silhouette_gear` | `3` | `< 3` → `3` | Lighter fill for held equipment drawn over the body with its own outline |
| `silhouette_outline` | `4` | `< 1` → `1` | Outer rim inflated along vertex normals by 0.4% of screen height, drawn only outside the full silhouette |

Passes render only where an occluder sits at least 30 cm closer than the fragment (depth linearization lives in
`silhouette_common.gdshaderinc`). Because transparent objects sort by `render_priority` first, each pass executes
across all meshes before the next pass starts. To change the 30 cm clearance, edit `min_gap` on the body, gear, and
outline materials together before the scene starts (`OccludedSilhouette` builds its chains in `_ready()`).

`outline_enabled` (**Settings (F10) → Display → Silhouette outline behind obstacles**) toggles the final rim pass. Rim
thickness is `width` in `silhouette_outline.tres`; colors are `color` on each pass material.

Verified on the Forward+ renderer. In Godot 4.5+, stencil reads are experimental and require transparent passes. In
Godot 4.7 (D3D12 and Vulkan), shader projection Y is inverted (`PROJECTION_MATRIX[1][1] < 0`), so the outline shader
uses `abs()` when converting screen fraction to meters to prevent the rim from inverting and disappearing.

## Editing the models

Although originally generated from primitives by a script, the character `.tscn` files are standard Godot scenes and
can be edited directly in the editor.

---

*This page matches Iso & Orbit 2.0.1.*
