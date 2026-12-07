# Roadmap

[← Documentation index](index.md)

Planned work, in no particular order. Nothing listed below is implemented yet.

- **Script-free `shared/` content.** Level scenes currently attach GDScript components (`point_of_interest.gd`,
  `spawn_point.gd`, `level_portal.gd`), demo patrolling characters from `gdscript/npc/`, and interactive objects from
  `gdscript/things/`; `WorldLighting` (`shared/world/lighting/world_lighting.gd`), `shader_includes.gd`
  (`shared/world/shaders/`), and three prop scripts (`shared/world/props/`) also live inside `shared/world/`. These
  need a form that a C# demo can use too (see [Known issues](known-issues.md#project-files)).
- **C# example** in `csharp/`, providing the same components and game shell over the levels in `shared/world/levels/`.
  Global class names in C# must differ from the GDScript names because GDScript `class_name` and C# `[GlobalClass]`
  share one global namespace.
- **Skeletal animations.** A rigged character model with an `AnimationTree` driven by `GroundCharacter` signals and
  queries: `get_locomotion_blend()` or `get_local_movement()` for idle/run/sprint blends, `get_gait_cycle()` to keep
  footsteps locked to ground distance, `get_ground_surface()`/`get_ground_normal()` for slope alignment and foot IK,
  and state/floor signals for jumps and landings.

---

*This page matches Iso & Orbit 2.0.0.*
