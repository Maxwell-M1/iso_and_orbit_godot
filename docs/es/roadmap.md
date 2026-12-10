<!-- translation of docs/en/roadmap.md @ 60fd2e2db6ee -->
# Hoja de ruta

[← Índice de documentación](index.md)

> Esta es una traducción del [original en inglés](../en/roadmap.md). Si hay diferencias, la versión en inglés es la
> correcta.

Trabajo planificado, sin ningún orden en particular. Nada de lo listado a continuación está implementado todavía.

- **Contenido de `shared/` sin scripts.** Las escenas de nivel actualmente adjuntan componentes GDScript
  (`point_of_interest.gd`, `spawn_point.gd`, `level_portal.gd`), personajes en patrulla de la demo desde `gdscript/npc/`
  y objetos interactivos desde `gdscript/things/`; `WorldLighting` (`shared/world/lighting/world_lighting.gd`),
  `shader_includes.gd` (`shared/world/shaders/`) y cuatro scripts de objetos sólidos (`shared/world/props/`) también
  viven dentro de `shared/world/`. Esto necesita una forma que una demo en C# también pueda usar (consulta
  [Problemas conocidos](known-issues.md#archivos-del-proyecto)).
- **Ejemplo en C#** en `csharp/`, con los mismos componentes y contenedor del juego sobre los niveles de
  `shared/world/levels/`. Los nombres de clase globales en C# deben diferir de los nombres de GDScript porque
  `class_name` en GDScript y `[GlobalClass]` en C# comparten un mismo espacio de nombres global.
- **Animaciones esqueléticas.** Un modelo de personaje con esqueleto (rig) y un `AnimationTree` impulsado por las
  señales y consultas de `GroundCharacter`: `get_locomotion_blend()` o `get_local_movement()` para mezclas de
  reposo/carrera/esprint, `get_gait_cycle()` para mantener los pasos sincronizados con la distancia recorrida sobre el
  suelo, `get_ground_surface()`/`get_ground_normal()` para alineación con pendientes e IK de pies, y señales de estado y
  suelo para saltos y aterrizajes.

---

*Esta página corresponde a Iso & Orbit 2.0.0.*
