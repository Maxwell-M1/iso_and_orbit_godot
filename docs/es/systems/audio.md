<!-- translation of docs/en/systems/audio.md @ 059f0bc70ebd -->
# Audio

[← Índice de documentación](../index.md)

> Esta es una traducción del [original en inglés](../../en/systems/audio.md).
> Si hay diferencias, la versión en inglés es la correcta.

`GroundCharacter` emite señales para los eventos discretos de locomoción (`stepped(sprinting)`, `jumped`,
`landed(impact_speed)` y `sprint_changed(sprinting)`; consulta
[Qué informa el personaje](locomotion.md#qué-informa-el-personaje)). El audio, los VFX y las animaciones se conectan a
esas señales mientras `GroundCharacter` permanece desacoplado de ellos. Cuando los pasos están desactivados o
suprimidos (`steps_enabled` es `false` o `CharacterHover` está flotando), no suena ningún paso sin importar
`footsteps_enabled`. Un héroe flotante que desciende a 2 m/s toca el suelo por debajo de `landing_min_speed` (2.5 m/s),
emitiendo `touched_floor` sin `landed` y por tanto sin reproducir golpe de aterrizaje.

## CharacterSounds

`CharacterSounds` (`Hero/Character/Sounds`) es un hijo `Node3D` de `GroundCharacter` con hijos `AudioStreamPlayer3D`,
por lo que los sonidos se emiten espacialmente desde el personaje y funcionan igual para NPCs y réplicas de red. Quitar
`CharacterSounds` deja la física y la jugabilidad del personaje intactas, solo en silencio.

| Sonido | Nodo hijo | Comportamiento |
|---|---|---|
| Pasos | `Footsteps` | `AudioStreamRandomizer` alternando cuatro variantes con variación aleatoria de ±8% en tono y volumen (hasta 3 voces simultáneas). Al esprintar sube el tono (`sprint_step_pitch = 1.08`) y el volumen (`+2 dB`); la cadencia se acelera de forma natural porque los pasos siguen la distancia |
| Salto | `Jump` | Impulso del pie y roce de tela |
| Aterrizaje | `Land` | Golpe de impacto escalado según la velocidad de caída: volumen completo en `land_full_speed` (10 m/s), con mínimo en `min_land_volume` (`0.3` / 30%) |
| Arranque del esprint | `SprintStart` | Impulso inicial y ráfaga ascendente de aire al empezar a esprintar |
| Esprintando | `SprintLoop` | Bucle de 2 s de respiración rápida y aire, con entrada y salida graduales durante `sprint_loop_fade` (0.25 s) |

| Propiedad | Por defecto | Significado |
|---|---|---|
| `character` | padre | `GroundCharacter` de origen cuyas señales disparan la reproducción |
| `footsteps`, `jump`, `land`, `sprint_start`, `sprint_loop` | — | Referencias a los hijos `AudioStreamPlayer3D` |
| `footsteps_enabled`, `jump_enabled`, `sprint_enabled` | `true` (`sprint_enabled = false` en `player.tscn`) | Interruptores de sonido por categoría (`jump_enabled` cubre salto y aterrizaje; `sprint_enabled` cubre arranque y bucle) |
| `sprint_step_pitch`, `sprint_step_volume_db` | `1.08`, `+2 dB` | Escala de tono y desplazamiento de volumen de las pisadas al esprintar |
| `land_full_speed`, `min_land_volume` | 10 m/s, `0.3` | Velocidad que alcanza el volumen completo de aterrizaje y fracción mínima de volumen de aterrizaje |
| `sprint_loop_fade` | 0.25 s | Duración de fundido de entrada y salida de `SprintLoop` |

Los volúmenes base del jugador se configuran en los nodos `AudioStreamPlayer3D` de `gdscript/player/player.tscn` y
pueden ajustarse en vivo desde el editor mediante **Scene → Remote** (Escena → Remoto). `Land` es la única excepción:
su volumen se calcula antes de cada aterrizaje a partir de `impact_speed`, `land_full_speed` y `min_land_volume`. En la
demo, los grupos de sonido y el volumen maestro viven en **Configuración (F10) → Sonido**; `sprint_enabled` es `false`
por defecto tanto en `player.tscn` como en los ajustes guardados. El volumen maestro controla el bus de audio `Master`
como porcentaje lineal de amplitud (50% = −6 dB; 0% silencia el bus).

## Los sonidos en sí

Los recursos `.wav` de `shared/audio/character/` se sintetizaron de forma procedimental (golpes senoidales con tono
descendente, crujidos y aire con ruido filtrado paso banda). `SprintLoop` incrusta un bloque de bucle `smpl` con costura
con fundido cruzado para que el modo de bucle de importación por defecto **Detect From WAV** de Godot se reproduzca
sin chasquidos.

Para sustituirlos por audio grabado, coloca archivos `.wav` u `.ogg` con los mismos nombres en
`shared/audio/character/` (o reasigna las pistas en los nodos `AudioStreamPlayer3D` de `player.tscn`).

---

*Esta página corresponde a Iso & Orbit 2.0.0.*
