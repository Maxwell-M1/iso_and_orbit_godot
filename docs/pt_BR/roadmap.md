<!-- translation of docs/en/roadmap.md @ 60fd2e2db6ee -->
# Roteiro

> Esta é uma tradução do [original em inglês](../en/roadmap.md).
> Onde houver diferenças, a versão em inglês é a correta.

[← Índice da documentação](index.md)

Trabalhos planejados, sem ordem específica. Nada listado abaixo está implementado ainda.

- **Conteúdo de `shared/` livre de scripts.** As cenas de nível atualmente anexam componentes GDScript
  (`point_of_interest.gd`, `spawn_point.gd`, `level_portal.gd`), personagens em patrulha da demo em `gdscript/npc/` e
  objetos interativos em `gdscript/things/`; `WorldLighting` (`shared/world/lighting/world_lighting.gd`),
  `shader_includes.gd` (`shared/world/shaders/`) e quatro scripts de objetos (`shared/world/props/`) também vivem em
  `shared/world/`. Isso precisa de uma forma que uma demo em C# também possa usar (veja
  [Problemas conhecidos](known-issues.md#arquivos-do-projeto)).
- **Exemplo em C#** em `csharp/`, oferecendo os mesmos componentes e a mesma estrutura de jogo sobre os níveis em
  `shared/world/levels/`. Os nomes de classe globais em C# precisam diferir dos nomes em GDScript porque `class_name`
  em GDScript e `[GlobalClass]` em C# compartilham o mesmo namespace global.
- **Animações esqueléticas.** Um modelo de personagem com esqueleto e uma `AnimationTree` guiada por sinais e consultas
  de `GroundCharacter`: `get_locomotion_blend()` ou `get_local_movement()` para misturas de parado/corrida/corrida
  rápida (sprint), `get_gait_cycle()` para manter os passos sincronizados à distância percorrida no chão,
  `get_ground_surface()`/`get_ground_normal()` para alinhamento a encostas e IK de pés, e sinais de estado e chão para
  pulos e aterrissagens.

---

*Esta página corresponde ao Iso & Orbit 2.0.0.*
