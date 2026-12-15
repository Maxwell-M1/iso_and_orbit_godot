<!-- translation of addons/iso_orbit/adapter_ground_character_to_network/README.md @ 38f330b7ddd5 -->
# Personaje terrestre → Red

[← Índice de documentación (repositorio de la demo)](../../../docs/es/index.md)

> Esta es una traducción del [original en inglés](README.md).
> Si hay diferencias, la versión en inglés es la correcta.

Adaptador que conecta `GroundCharacter` (`addons/iso_orbit/ground_character/`) con `network`
(`addons/iso_orbit/network/`). Ningún addon depende del otro: `network` solicita al `NetStateCodec` de cada esquema el
estado de replicación y a su `NetInputSource` la entrada del jugador, y este adaptador implementa ambos para
`GroundCharacter`. Cópialo para personajes multijugador; omítelo en proyectos de un solo jugador.

Parte de Iso & Orbit. Probado en Godot 4.7.2 y 4.8. Licencia MIT (consulta `LICENSE`).

## Contenido

| Archivo | Clase | Responsabilidad |
|---|---|---|
| `ground_character_net_codec.gd` | `GroundCharacterNetCodec` (`NetStateCodec`) | Codifica el estado público del personaje para réplicas de red y el estado completo de predicción para el cliente propietario; conduce réplicas remotas a través de las propias señales de `GroundCharacter` para que animaciones, pasos y efectos funcionen igual que en simulación local; cambia el modo de simulación por par y predice/concilia el personaje del jugador propietario |
| `ground_character_net_input.gd` | `GroundCharacterNetInput` (`NetInputSource`) | Captura la entrada de un tick del jugador (salto, destino, dirección de avance y solicitud de esprint), la envía al servidor para el avance autoritativo y la repite localmente tras correcciones de predicción |

Requiere `addons/iso_orbit/ground_character/` y `addons/iso_orbit/network/`.

## Configuración

1. Copia esta carpeta junto a `ground_character` y `network` dentro de `res://addons/iso_orbit/`.
2. Asigna el códec al `NetSchema` del personaje y añade la fuente de entrada para personajes controlados por jugadores:

   ```gdscript
   var hero := NetSchema.new()
   hero.codec = GroundCharacterNetCodec.new()
   hero.input = GroundCharacterNetInput.new()
   session.kinds = NetKinds.new().add(&"hero", preload("res://characters/hero.tscn"), hero)
   ```

   Si el nodo raíz en red está por encima de `GroundCharacter` (por ejemplo, un nodo actor envolvente), establece
   `character` tanto en el códec como en la fuente de entrada con el `NodePath` relativo hasta `GroundCharacter`. Lista
   los controladores de NPC (como `PatrolController` o una IA personalizada) en `NetSchema.server_only` para que las
   réplicas en cliente los eliminen antes de entrar en el árbol.
3. En el servidor, genera el héroe del jugador para su ranura y otórgale el control:

   ```gdscript
   var node := session.world.spawn(&"hero", space, at, {}, slot.id)
   session.world.set_controlled(node)
   ```

4. En el cliente, envía entradas igual que en partida individual: llama a `GroundCharacter.jump()`, a las órdenes de la
   fuente de movimiento (como `NavigationMover.move_to()`, `steer()` y `stop()` a través de
   `adapter_click_to_move_to_ground_character`) y establece `sprint_requested` desde los manejadores de entrada o un
   `_physics_process()` con prioridad inferior a `0`. `GroundCharacter.command_given` captura cada orden en la trama de
   entrada actual. Para conservar el nodo de héroe existente en tu escena (con su cámara e interfaz ya cableadas),
   adóptalo con `session.world.adopt(&"hero", $Hero)`.

### Modos de simulación por par

| Rol del personaje | `SimulationMode` | Controlado por |
|---|---|---|
| NPC en servidor (sin control de jugador) | `AUTOMATIC` | Su propia fuente de movimiento y controlador de IA |
| Personaje de jugador en servidor | `MANUAL` | Red: aplica cada trama de entrada del cliente y avanza un tick mediante `simulate()` |
| Personaje propio del cliente (`PREDICTED`) | `MANUAL` | Red: aplica la entrada local de inmediato cada tick y concilia frente a estados del servidor |
| Réplica de red en cliente (otros jugadores, NPCs o jugador local antes del primer estado, sobre un portador o con `predict` en `false`) | `REPLICA` | Estados del servidor interpolados y aplicados a través de las propias señales de `GroundCharacter` |

Las nuevas réplicas de red se posicionan antes de entrar en el árbol de escenas para no disparar áreas de solapamiento
en el origen del mundo. Si un cliente deja de enviar tramas de entrada, el servidor mantiene el personaje en su sitio
hasta que transcurre `input_idle_time` (0.5 s) y entonces detiene suavemente la fuente de movimiento y limpia la
solicitud de esprint.

### Predicción y conciliación

Cuando `predict` es `true` (por defecto), el cliente propietario avanza su propio personaje de inmediato: los saltos y
giros responden en el mismo tick de física que en partida individual. El cliente guarda el estado del personaje tras
cada trama de entrada y lo compara cuando llega el estado correspondiente del servidor:

| Comparación con el estado del servidor | Respuesta del cliente |
|---|---|
| Coincide, o el error de posición está por debajo de `correction_threshold` (0.01 m) | Ninguna corrección |
| El error de posición supera el umbral, o difieren velocidad, orientación, contacto con el suelo, estado u orden de la fuente de movimiento | Restaura el estado del servidor y repite de inmediato todas las tramas de entrada posteriores con señales suprimidas; el modelo visual desliza el 95 % del desfase visual en `correction_time` (0.15 s) |
| El servidor teletransportó el personaje o el error de posición supera `snap_distance` (3 m) | Ajusta al instante sin deslizar |

La conciliación repite las tramas de entrada exactas procesadas por el servidor (bandera de esprint y órdenes por
tick), seguidas del estado de esprint mantenido actualmente por el jugador y cualquier orden emitida desde la última
trama. Los sonidos de pasos, aterrizajes y saltos no se reemiten durante la repetición. Mientras se desplaza sobre un
portador (como un ascensor en movimiento), la predicción se pausa —el cliente renderiza el estado de pasajero del
servidor mientras sigue enviando entrada— y se reanuda desde el estado del servidor al bajarse.

| Ajuste del códec | Por defecto | Propósito |
|---|---|---|
| `predict` | `true` | Avanza localmente el personaje del jugador propietario al recibir entrada. En `false`, el cliente muestra el personaje del servidor retrasado por el tiempo de ida y vuelta más `interpolation_delay` y solo recibe resistencia. Servidor y clientes deben usar el mismo valor |
| `correction_threshold` | `0.01` m | Desajuste máximo permitido de posición antes de activar la conciliación |
| `correction_time` | `0.15` s | Duración para que el modelo visual deslice una corrección (`0` ajusta al instante) |
| `snap_distance` | `3.0` m | Umbral de error de posición por encima del cual la corrección ajusta al instante en lugar de deslizar |

La predicción depende de dos reglas de determinismo que cualquier `CharacterDrive` personalizado o componente de tick
debe respetar también (consulta `addons/iso_orbit/ground_character/README.md`): todo valor mutable por tick debe vivir
en la instantánea del personaje, y emitir la misma orden dos veces en un tick debe producir el mismo resultado que
emitirla una vez.

## Pruebas y alcance

En el repositorio de la demo, ejecuta `tests/run_checks.gd -- net_character net_prediction net_choice` usando el
comando en `docs/es/testing.md`. Estas suites ejecutan servidor y cliente en mundos aislados y cubren replicación de
NPCs patrulleros (incluidos intervalos de sondeo de 3 ticks), colocación al aparecer antes de entrar al árbol,
movimiento de jugador y resistencia guiados por entrada, rechazo de tramas inválidas o fuera de época, clientes
inactivos, ventanas de tramas y descarte por reloj rápido, adopción y aparcado de héroe, conciliación bajo latencia y
obstáculos exclusivos del servidor tanto sobre red loopback en el mismo proceso (in-process loopback) como sobre ENet
real, casos límite de repetición (dirección + salto en el mismo tick, flotado, tramas duplicadas, pausas, cortes,
teletransportes silenciosos, giros perdidos, ascensores portadores, traspaso de propiedad) y ajustes elegidos por el
jugador durante la conciliación. Todas las suites pasan en ambos motores de física y todas las frecuencias de ticks
listadas en `docs/es/testing.md`.

Cada trama de entrada transporta hasta 16 órdenes de un único tick de física (conservando las más recientes) con
vectores en espacio global. Los subestados de fuente de movimiento y componentes se replican solo al cliente
propietario para la predicción; las réplicas de red remotas de otros jugadores nunca los reciben.

## Documentación

En el repositorio de la demo: `addons/iso_orbit/network/README.md` y `docs/es/systems/characters.md`.

---

*Esta página corresponde a Iso & Orbit 2.0.0.*
