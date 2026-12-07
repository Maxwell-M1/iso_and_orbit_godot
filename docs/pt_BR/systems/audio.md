<!-- translation of docs/en/systems/audio.md @ 059f0bc70ebd -->
# Áudio

[← Índice da documentação](../index.md)

> Esta é uma tradução do [original em inglês](../../en/systems/audio.md). Onde houver diferenças, a versão em inglês é a
> correta.

`GroundCharacter` emite sinais para eventos discretos de locomoção (`stepped(sprinting)`, `jumped`,
`landed(impact_speed)` e `sprint_changed(sprinting)`; veja
[O que o personagem informa](locomotion.md#o-que-o-personagem-informa)). Áudio, VFX e animações conectam-se a esses
sinais enquanto `GroundCharacter` permanece desacoplado deles. Quando os passos estão desativados ou suprimidos
(`steps_enabled` é `false` ou `CharacterHover` está flutuando), nenhum passo toca independentemente de
`footsteps_enabled`. Um herói flutuante descendo a 2 m/s toca o chão abaixo de `landing_min_speed` (2,5 m/s), emitindo
`touched_floor` sem `landed` e, portanto, sem tocar o som de impacto da aterrissagem.

## CharacterSounds

`CharacterSounds` (`Hero/Character/Sounds`) é um filho `Node3D` de `GroundCharacter` contendo filhos
`AudioStreamPlayer3D`, de modo que os sons são emitidos espacialmente a partir do personagem e funcionam da mesma forma
para NPCs e réplicas de rede. Remover `CharacterSounds` deixa a física e a jogabilidade do personagem inalteradas
— apenas em silêncio.

| Som | Nó filho | Comportamento |
|---|---|---|
| Passos | `Footsteps` | `AudioStreamRandomizer` alternando quatro variantes com variação aleatória de ±8% em tom e volume (até 3 vozes simultâneas). Na corrida rápida (sprint), eleva o tom (`sprint_step_pitch = 1.08`) e o volume (`+2 dB`); a cadência acelera naturalmente porque os passos seguem a distância |
| Pulo | `Jump` | Impulso do pé e farfalhar de tecido |
| Aterrissagem | `Land` | Impacto escalado pela velocidade de queda: volume total em `land_full_speed` (10 m/s), com piso em `min_land_volume` (`0.3` / 30%) |
| Início da corrida rápida | `SprintStart` | Impulso e rajada de ar ascendente ao iniciar a corrida rápida |
| Corrida rápida | `SprintLoop` | Laço de 2 s de respiração rápida e ar, com entrada e saída suaves ao longo de `sprint_loop_fade` (0,25 s) |

| Propriedade | Padrão | Significado |
|---|---|---|
| `character` | pai | `GroundCharacter` de origem cujos sinais disparam a reprodução |
| `footsteps`, `jump`, `land`, `sprint_start`, `sprint_loop` | — | Referências aos filhos `AudioStreamPlayer3D` |
| `footsteps_enabled`, `jump_enabled`, `sprint_enabled` | `true` (`sprint_enabled = false` em `player.tscn`) | Chaves de som por categoria (`jump_enabled` cobre pulo e aterrissagem; `sprint_enabled` cobre início e laço) |
| `sprint_step_pitch`, `sprint_step_volume_db` | `1.08`, `+2 dB` | Escala de tom e ganho de volume dos passos durante a corrida rápida |
| `land_full_speed`, `min_land_volume` | 10 m/s, `0.3` | Velocidade que atinge volume total de aterrissagem e fração mínima do volume de aterrissagem |
| `sprint_loop_fade` | 0,25 s | Duração da entrada e saída suave de `SprintLoop` |

Os volumes base dos reprodutores são configurados nos nós `AudioStreamPlayer3D` em `gdscript/player/player.tscn` e podem
ser ajustados ao vivo no editor via **Scene → Remote** (Cena → Remota). `Land` é a única exceção — seu volume é
calculado antes de cada aterrissagem a partir de `impact_speed`, `land_full_speed` e `min_land_volume`. Na demo, grupos
de som e volume principal ficam em **Configurações (F10) → Som**; `sprint_enabled` vem como `false` por padrão tanto em
`player.tscn` quanto nos padrões salvos. O volume principal controla o barramento de áudio `Master` como porcentagem
linear de amplitude (50% = −6 dB; 0% silencia o barramento).

## Os sons em si

Os arquivos `.wav` em `shared/audio/character/` foram sintetizados proceduralmente (batidas senoidais de tom
descendente, estalidos e ar com ruído filtrado por passa-faixa). `SprintLoop` incorpora um bloco de laço `smpl` com
emenda cruzada para que o modo padrão de importação **Detect From WAV** do Godot reproduza sem estalos.

Para substituí-los por áudio gravado, coloque arquivos `.wav` ou `.ogg` com os mesmos nomes em `shared/audio/character/`
(ou reatribua os streams nos nós `AudioStreamPlayer3D` em `player.tscn`).

---

*Esta página corresponde ao Iso & Orbit 2.0.0.*
