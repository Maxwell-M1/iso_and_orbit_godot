<!-- translation of docs/en/systems/input.md @ 6d5656ee1f15 -->
# Entrada

[← Índice de documentación](../index.md)

> Esta es una traducción del [original en inglés](../../en/systems/input.md).
> Si hay diferencias, la versión en inglés es la correcta.

Dos nodos traducen la entrada del jugador en órdenes de movimiento y acción. Ninguno mueve el cuerpo por sí mismo.

- `PointClickMoveInput`: Clic izq., Clic der. y Clic der. + WASD → `NavigationMover.move_to()`, `steer()` y `stop()`.
- `CharacterActionInput`: Shift y Space (Espacio) → `GroundCharacter.sprint_requested` y `jump()`.

Ambos viven en la escena del héroe jugable (`gdscript/player/playable_hero.tscn`), no en `player.tscn`, de modo que una
IA puede controlar esa misma escena de personaje. Para el resumen orientado al jugador, consulta
[Controles](../controls.md). Para copiar el héroe montado a otro proyecto, sigue
[Transferir el héroe de la demo](../integration.md#transferir-el-héroe-de-la-demo-a-tu-proyecto); para combinaciones
predefinidas, consulta [Configuraciones](../configurations.md).

## PointClickMoveInput

| Entrada | Orden |
|---|---|
| Clic izq. en el suelo | `move_to(point)`: lanza un rayo de física desde la cámara contra `ground_mask` |
| Mantener Clic izq. | `steer()` hacia el cursor, o `move_to()` hacia el punto del suelo bajo él, según `hold_mode` |
| Mantener Clic der. y luego Clic izq. (o ambos dentro de `hold_delay`) | `steer()` en la dirección frontal de la cámara; A y D desvían en diagonal hacia adelante (`keys_with_camera_steer`) |
| Mantener Clic izq. y luego Clic der. | Ninguna orden nueva: mantener Clic izq. conserva la dirección sobre su mira mientras Clic der. orbita la cámara (`look_around_while_held`) |
| Clic der. + WASD | `steer()` respecto a la cámara en modo `SIDESTEP` o `TURN` (`keys_with_camera`); `stop()` al soltar |

La prioridad de órdenes en cada tick de física se resuelve en un único lugar (`_physics_process()`): mantener Clic izq.
tiene prioridad; en caso contrario, Clic der. + WASD controla al personaje. Como resultado, soltar Clic izq. mientras
Clic der. y W siguen pulsados no detiene al personaje: Clic der. + W toma el relevo de inmediato.

A la inversa, soltar Clic der. durante una carrera con Clic izq. + Clic der. conserva el rumbo frontal de la cámara
(`keep_camera_course`). El cursor retoma el control cuando el ratón se mueve más de 8 px tras `cursor_takeover_delay`
(0.2 s, evitando que tome el control accidentalmente mientras la mano termina de orbitar), partiendo de un punto de mira
4 m por delante del personaje en su rumbo. Hasta entonces, soltar Clic izq. frena suavemente siguiendo ese rumbo, así
que soltar Clic izq. y Clic der. en cualquier orden detiene al personaje sin girar de golpe hacia una posición anterior
del cursor. Cuando `keep_camera_course` es `false`, el cursor retoma el control al instante al soltar Clic der. desde su
posición en pantalla previa a la órbita, lo que puede girar bruscamente al personaje.

### Mirar alrededor durante la carrera

Pulsar Clic der. mientras mantener Clic izq. ya está dirigiendo hacia el cursor solo orbita la cámara
(`look_around_while_held` es `true` por defecto): el jugador quiere mirar alrededor, no ceder el movimiento a la cámara.
Cuando está desactivado, pulsar Clic der. gira al personaje de inmediato hacia la dirección frontal de la cámara; con el
seguimiento automático de la cámara desactivado, rara vez es hacia donde el jugador quiere correr. El orden de pulsación
se captura en el instante en que se pulsa Clic der.:

- **Durante la dirección con cursor (Clic izq. mantenido más allá de `hold_delay`):** Modo mirar alrededor: Clic der.
  solo orbita la cámara.
- **Antes de que Clic izq. se convierta en pulsación mantenida (dentro de `hold_delay`, 0.2 s) o si se pulsó Clic der.
  primero:** Carrera dirigida por la cámara en su dirección frontal.
- **Durante una pulsación de Clic izq. que aún conserva el rumbo de cámara tras soltar Clic der.
  (`keep_camera_course`):** Reanuda la carrera dirigida por la cámara. Una vez movido el ratón y recuperado el control
  del cursor, la siguiente pulsación de Clic der. entra en modo mirar alrededor.

Este comportamiento supone que `camera_steer_action` orbita la cámara mediante `OrbitCameraRig.rotate_action` (ambas
usan `camera_rotate` por defecto), de modo que mover el ratón durante Clic der. no desplaza la mira del cursor. Si usas
otra acción o una cámara que no orbita con `camera_steer_action`, establece `look_around_while_held` en `false`.
Mientras miras alrededor, WASD no tienen efecto porque mantener Clic izq. sigue al mando.

Al mirar alrededor, la dirección no sigue el movimiento directo del ratón: rastrea el punto de mira en el suelo respecto
a los pies del personaje (el mismo mecanismo usado por `keep_aim_on_camera_turn`). En modo `STEER`, el personaje corre
hacia ese punto del suelo mientras el ratón orbita la cámara. Al soltar Clic der., el cursor oculto vuelve a ese lugar y
el movimiento del ratón vuelve a dirigir. Si una órbita amplia saca el punto de mira de la pantalla, el componente lo
acerca a lo largo del mismo rumbo para evitar un giro brusco en el borde de la ventana.

En modo `FOLLOW_POINT`, el destino permanece fijo respecto a los pies del personaje mientras miras alrededor y después,
hasta que el ratón se mueve (más de 8 px tras `cursor_takeover_delay`, igual que `keep_camera_course`), de modo que el
personaje conserva su rumbo en lugar de llegar antes de tiempo. Relanzar el rayo desde un nuevo ángulo de cámara sobre
la misma zona del suelo podría golpear una rampa o plataforma intermedia. Si la pulsación mantenida ya había alcanzado
los pies, no hay desplazamiento que conservar y el personaje permanece quieto. Al soltar Clic der., el cursor apunta al
punto conservado desde el nuevo ángulo, salvo que un obstáculo lo oculte ahora.

Si se suelta Clic izq. mientras Clic der. sigue orbitando la cámara, el cursor oculto reaparece sobre su punto de mira
conservado en cuanto se suelta Clic der., no donde el rig de cámara lo restauró desde antes de la órbita.

Cuando `keep_aim_on_camera_turn` es `false`, el cursor permanece fijo en pantalla y orbitar gira la carrera con la
cámara (una órbita de 90° gira la carrera 90°), igual que el seguimiento automático de cámara. Para cambiar de mirar
alrededor a carrera dirigida por la cámara sin detenerte, suelta y vuelve a pulsar Clic izq. manteniendo Clic der.
pulsado. Cuando `look_around_while_held` es `false`, mantener tanto Clic izq. como Clic der. dirige en la dirección de
la cámara sin importar el orden de pulsación.

### Clic o mantener

Una pulsación de Clic izq. (`move_action`) se convierte en pulsación mantenida tras `hold_delay` (0.2 s). Hasta que
vence ese tiempo, el personaje conserva su estado actual (quieto o continuando su movimiento actual) y no aparecen ni el
marcador de clic ni una ruta nueva.

- **Soltado antes de `hold_delay` (clic):** El personaje corre por una ruta de navegación hasta el punto del suelo
  muestreado en el instante en que se pulsó Clic izq., aunque el cursor se haya movido después. Se emite
  `destination_picked(point)`, mostrando el marcador de clic hasta que el personaje llega o hasta que mantener Clic izq.
  o las teclas de movimiento cancelan la ruta.
- **Mantenido más allá de `hold_delay` (mantener):** Se emite `hold_started` y el personaje sigue al cursor de
  inmediato, sin girar primero hacia el punto de pulsación. Muestrear una ruta al pulsar haría que el personaje
  empezase a girar alrededor de obstáculos cercanos, lo que puede apuntar en dirección contraria al cursor.

Como la detección de clic espera a que se suelte Clic izq., un clic arranca unos 0.1 s más tarde que al pulsar. Durante
`hold_delay`, el cursor permanece donde lo llevó el ratón y el seguimiento automático de cámara continúa sin
interrupciones. Cuando la pulsación pasa a ser mantenida, la dirección comienza desde la posición actual del cursor.
`hold_pending_changed(true)` informa de esta ventana de espera y `hold_pending_changed(false)` la cierra; la escena
del héroe jugable no se conecta a esta señal. No conectes `hold_pending_changed` a
`OrbitCameraRig.set_follow_paused()` (como hacían versiones anteriores a 1.3.0): cada clic pausaría y reiniciaría un
giro activo del seguimiento de cámara.

Si Clic der. (`camera_steer_action`) ya está mantenido al pulsar Clic izq., se omite la detección de clic y el personaje
se dirige de inmediato en la dirección frontal de la cámara.

### Modos de pulsación mantenida

`hold_mode` (**Configuración (F10) → Controles → Clic izq. mantenido**):

- `STEER` (por defecto): Dirige directamente hacia el cursor sin búsqueda de rutas. El personaje se desliza junto a los
  obstáculos y sube rampas hacia el cursor. Dentro de `steer_dead_zone` (0.5 m alrededor del personaje), la dirección
  queda bloqueada para evitar temblores por pequeños movimientos del cursor. Al soltar Clic izq., frena suavemente hasta
  detenerse.
- `FOLLOW_POINT`: Sigue una ruta de navegación hasta el punto del suelo bajo el cursor. La ruta se reconstruye a medida
  que el cursor se mueve, por lo que cerca de cambios de altura (como una rampa o el borde de una plataforma) el
  recorrido puede alternar entre rutas distintas. Al soltar Clic izq., el personaje termina de correr hasta el último
  punto muestreado y emite `destination_picked(point)`. Cuando `stop_on_release` es `true`, soltar Clic izq. frena en el
  sitio en su lugar; un Clic izq. breve sigue corriendo hasta su punto elegido. Si no se encuentra ruta, el controlador
  de desplazamiento recurre al movimiento recto, y una ruta parcial puede detenerse antes del punto solicitado (consulta
  [Locomoción](locomotion.md#navigationmover)).

### Teclas con Clic der.

Las teclas de movimiento (WASD por defecto) solo están activas mientras se mantiene Clic der. (`camera_steer_action`),
cuando la cámara orbita con el ratón y el cursor está capturado. Sin Clic der., WASD no tienen efecto. Selecciona `OFF`,
`SIDESTEP` o `TURN` por separado para Clic der. solo (`keys_with_camera`) y para Clic izq. + Clic der. juntos
(`keys_with_camera_steer`) en **Inspector → Keys** (Inspector).

| Entrada | `SIDESTEP` | `TURN` |
|---|---|---|
| Clic der. + W | Hacia adelante siguiendo la vista de la cámara | Hacia adelante siguiendo la vista de la cámara |
| Clic der. + A / D | Lateral, mirando hacia el frente de la cámara | Gira a izquierda / derecha y avanza allí |
| Clic der. + S | Hacia atrás, mirando hacia el frente de la cámara (más lento) | Da la vuelta y corre hacia la cámara |
| Dos teclas (W + A, S + D, etc.) | En diagonal, mirando hacia el frente de la cámara | En diagonal, mirando en la dirección de avance |
| Clic izq. + Clic der. + A / D | En diagonal hacia adelante, mirando hacia el frente de la cámara | En diagonal hacia adelante, mirando en la dirección de avance |

Ambas propiedades usan `SIDESTEP` por defecto en el script; la demo y `playable_hero.tscn` sobrescriben ambas a `TURN`.
Establecer `keys_with_camera_steer` en `OFF` desactiva A y D durante el movimiento con Clic izq. + Clic der., aunque
Clic izq. + Clic der. siguen dirigiendo según la vista de la cámara. Desactivar también la dirección con Clic izq. +
Clic der. requiere vaciar `camera_steer_action`, lo que también desactiva mirar alrededor y el movimiento Clic der. +
WASD.

El movimiento diagonal usa la velocidad máxima de carrera. El movimiento hacia atrás es más lento: `NavigationMover`
escala la velocidad según cuánto se opone la dirección de movimiento al vector de orientación (consulta
[Locomoción](locomotion.md#navigationmover)). En modo `SIDESTEP`, `PointClickMoveInput` pasa la dirección frontal de la
cámara como argumento `facing` de `steer(direction, facing)`. Tras detenerse, el personaje mantiene esa orientación
hasta que un Clic izq. o mantener Clic izq. lo gira hacia la nueva dirección de carrera.

Soltar las teclas de movimiento o Clic der. frena al personaje suavemente. Mantener Clic der. solo (sin teclas de
movimiento) no cancela una ruta de clic para moverse, así que puedes orbitar la cámara mientras corres hacia un punto
elegido con clic. Pulsar cualquier tecla de movimiento con Clic der. cancela esa ruta y desvanece el marcador de clic.
Las teclas de movimiento leen las acciones `move_forward`, `move_back`, `move_left` y `move_right` de **Project →
Project Settings → Input Map** (Proyecto → Configuración del Proyecto → Mapa de Entrada), asignadas por posición física
de tecla (consulta [Preparación del proyecto](../project-setup.md#acciones-de-entrada)).

### Comportamiento del cursor al mantener Clic izq.

**Cursor oculto (`hide_cursor_while_held`, activado por defecto).** Un clic corto deja el cursor visible. Al superar
`hold_delay`, el cursor se oculta y al soltar el botón vuelve a la posición de mira. En macOS, `MOUSE_MODE_CAPTURED`
mantiene el puntero del sistema en el centro de la ventana y el movimiento relativo del ratón dirige al personaje.
En otras plataformas se usa `MOUSE_MODE_CONFINED_HIDDEN`. Al soltar el botón derecho tras girar la cámara con el
izquierdo aún pulsado, se retoma el control con el cursor oculto. Al pausar, el cursor reaparece de inmediato.
Si la ventana o la aplicación pierde el foco, también se cancela la pulsación. `is_cursor_hidden()` indica si
el componente mantiene oculto el cursor.

**Cursor visible en macOS.** Con `hide_cursor_while_held` desactivado, la demo dibuja el cursor del juego en la mira y
mantiene capturado el puntero del sistema. Así el Dock y los bordes de la ventana no cambian el cursor, incluso en
pantalla completa. La mira se detiene donde aún cabe la flecha entera. Al soltar el botón izquierdo, el puntero del
sistema vuelve a la mira. Si el componente no dispone de un sistema para dibujar el cursor, el puntero queda libre.

**Seguimiento de la mira (`keep_aim_on_camera_turn`, `true` por defecto):** Mientras se mantiene Clic izq., la dirección
de avance proviene de la posición del cursor en pantalla. Si la cámara gira mientras el cursor queda quieto en pantalla,
otro punto del suelo pasa bajo el cursor, haciendo que el personaje y la cámara se persigan en círculos. Una vez que la
pulsación de Clic izq. se convierte en mantenida, esta opción desplaza el punto de mira con el mundo para que el
personaje mantenga un rumbo estable mientras la cámara rota (tanto en seguimiento automático como al mirar alrededor con
Clic der.). Mover el ratón sigue dirigiendo normalmente. Durante `hold_delay`, antes de que empiece la pulsación
mantenida, el cursor queda intacto.

Cuando `keep_aim_on_camera_turn` es `false`, la dirección actúa como un volante: mantener el cursor a la derecha curva
al personaje a la derecha hasta que el cursor queda justo delante. En plataformas que no permiten recolocar el cursor
(como Wayland), el rumbo de carrera se conserva igualmente mientras el cursor visible permanece en su sitio.

El ajuste del cursor se ejecuta en `_process()` después de que la cámara se haya actualizado para el fotograma
renderizado (`process_priority = 1` frente a `0` en el rig de cámara). `PointClickMoveInput` lee `Camera3D`
directamente y no depende de `OrbitCameraRig`.

### Propiedades

| Grupo | Propiedad | Por defecto | Significado |
|---|---|---|---|
| | `mover` | — | `NavigationMover` al que dar órdenes (obligatorio) |
| | `camera` | — | `Camera3D` para rayos y direcciones de vista; si está vacía, usa la cámara actual del viewport |
| | `move_action` | `move_to_cursor` | Acción del Clic izq. y mantener Clic izq. |
| | `hold_mode` | `STEER` | Comportamiento mientras se mantiene Clic izq. (`STEER` o `FOLLOW_POINT`) |
| | `keep_aim_on_camera_turn` | `true` | Mantiene la mira sobre el mismo punto del suelo mientras la cámara rota |
| | `hide_cursor_while_held` | `true` | Oculta el cursor durante una pulsación mantenida de Clic izq. |
| | `camera_steer_action` | `camera_rotate` | Acción combinada con Clic izq. para carrera dirigida por cámara, mirar alrededor y Clic der. + WASD. Vaciarla desactiva las tres |
| | `look_around_while_held` | `true` | Pulsar Clic der. durante la dirección con cursor solo orbita la cámara conservando el rumbo; `false` dirige según la vista de la cámara en cualquier orden |
| | `keep_camera_course` | `true` | Al soltar Clic der. durante Clic izq. + Clic der., mantiene el rumbo de cámara hasta mover el ratón y luego retoma la dirección delante del personaje; `false` cede el control al instante desde la posición anterior del cursor |
| | `cursor_takeover_delay` | 0.2 s | Tiempo mínimo tras soltar Clic der. antes de que el movimiento del ratón retome una carrera de `keep_camera_course` |
| | `ground_mask` | capa 1 | Capas de física alcanzadas por los rayos del Clic izq. Excluye la capa de personajes (capa 2) y los límites invisibles (capa 4) |
| | `hold_delay` | 0.2 s | Duración antes de que una pulsación de Clic izq. pase a ser mantenida |
| | `steer_dead_zone` | 0.5 m | `STEER`: radio alrededor del personaje dentro del cual la dirección queda bloqueada |
| | `stop_on_release` | `false` | `FOLLOW_POINT`: frena de inmediato al soltar Clic izq. en lugar de terminar la ruta hasta el último punto |
| | `ray_length` | 1000 m | Longitud máxima del rayo desde la cámara |
| **Keys** | `keys_with_camera` | `SIDESTEP` (`TURN` en la demo) | Modo de Clic der. + WASD (`OFF`, `SIDESTEP` o `TURN`) |
| **Keys** | `keys_with_camera_steer` | `SIDESTEP` (`TURN` en la demo) | Modo de Clic izq. + Clic der. + A/D (`OFF`, `SIDESTEP` o `TURN`) |
| **Keys** | `move_forward_action` … `move_right_action` | `move_forward` … `move_right` | Acciones de teclas de movimiento en **Input Map** (Mapa de Entrada) |

`ground_mask` filtra los colisionadores físicos para los rayos del Clic izq., mientras que
`NavigationMover.navigation_layers` filtra las regiones de navegación transitables: son máscaras independientes.
Excluye siempre los personajes y los límites invisibles de `ground_mask` para que los clics caigan en el suelo y no
sobre volúmenes de bloqueo.

La tabla lista los valores por defecto del script e indica las sobrescrituras `TURN` de la demo. En la demo,
`SettingsApplier` aplica al iniciar los valores guardados de `user://settings.cfg` a `hold_mode`,
`hide_cursor_while_held`, ambos modos de teclas, `look_around_while_held` y `keep_aim_on_camera_turn`. Una copia
independiente de `playable_hero.tscn` sin `SettingsApplier` usa los valores definidos en su escena.

### Señales, consultas y cancelación

| Miembro | Tipo | Significado |
|---|---|---|
| `destination_picked(point)` | Señal | Se emite cuando un Clic izq. selecciona un punto del suelo, o al soltar Clic izq. en modo `FOLLOW_POINT` (cuando `stop_on_release` es `false`) |
| `hold_started` | Señal | Se emite cuando una pulsación de Clic izq. supera `hold_delay` (o comienza de inmediato con Clic der. mantenido) |
| `hold_ended` | Señal | Se emite cuando termina una pulsación mantenida: al soltar Clic izq., mediante `cancel()` o cuando llega una nueva pulsación de Clic izq. antes de que se viera la liberación (una liberación y una pulsación entre dos ticks de física). Cada `hold_started` recibe su `hold_ended` |
| `hold_pending_changed(pending)` | Señal | Se emite con `true` al pulsar Clic izq. y esperar `hold_delay`, y con `false` al resolverse como clic, pulsación mantenida o cancelación |
| `run_requested` | Señal | Se emite cuando la entrada del jugador inicia una nueva orden de movimiento: un clic a un punto nuevo, una pulsación mantenida nueva o Clic der. + WASD iniciando el movimiento desde reposo. No se emite por un clic en el destino actual ni cuando Clic der. + WASD toma el relevo de una pulsación mantenida recién soltada. En `playable_hero.tscn` se conecta a `CameraRig.end_follow_wait()` (consulta [Cámara](camera.md#modo-de-seguimiento)) |
| `hold_steer_changed(steer)` | Señal | Se emite cuando cambia lo que guía la carrera mantenida (`get_hold_steer()`): una pulsación mantenida empieza o termina, se pulsa o se suelta Clic der. durante ella, o el cursor toma el rumbo de la cámara. Llega después de `hold_started` y después de `hold_ended` |
| `is_holding()` | Consulta | Devuelve `true` mientras hay una pulsación mantenida de Clic izq. activa (entre `hold_started` y `hold_ended`) |
| `get_hold_steer()` | Consulta | Qué guía ahora la carrera mantenida (`HoldSteer`): `NONE` (sin pulsación mantenida, también mientras la pulsación espera `hold_delay`), `CURSOR` (la carrera sigue al cursor), `CAMERA` (Clic der. mantenido primero o pulsado antes de que la pulsación pase a mantenida, o durante ella con `look_around_while_held` desactivado; tras soltar Clic der., hasta que el ratón toma el rumbo de la cámara), `LOOK_AROUND` (Clic der. pulsado durante una carrera tras el cursor solo gira la cámara). La propia carrera se guía por la misma respuesta |
| `is_cursor_hidden()` | Consulta | Devuelve `true` mientras este componente oculta actualmente el cursor |
| `click_filter` | Propiedad | `Callable(screen_position: Vector2) -> bool` opcional al que se llama al pulsar Clic izq. antes que a nada más; si devuelve `true`, se queda con la pulsación (sin marcador en el suelo ni pulsación mantenida). `ClickToInteract` lo asigna para seleccionar objetos interactuables |

Llamar a `cancel()` restablece cualquier pulsación o mantenimiento activo gestionado por `PointClickMoveInput`:

- Una pulsación pendiente de Clic izq. dentro de `hold_delay` se descarta y no emite `destination_picked(point)` al
  soltar.
- La dirección activa por mantener Clic izq. (incluido `FOLLOW_POINT`, sin continuar hasta el último punto) y la
  dirección con Clic der. + WASD frenan suavemente hasta detenerse, emitiendo `hold_ended` si había una pulsación
  mantenida activa.
- Si el componente ocultó el cursor, este reaparece en la última posición de mira.
- Un Clic izq. que siga mantenido se ignora hasta que se vuelva a pulsar; las teclas Clic der. + WASD se leen en cada
  tick de física y se reanudan en cuanto los controles siguen habilitados.
- Una ruta de clic para moverse ya en curso pertenece a `NavigationMover` y continúa hasta que se llama a
  `NavigationMover.stop()` o `NavigationMover.halt()`. `PlayableHero` llama a `cancel()` automáticamente antes de
  teletransportarse y cuando `controls_enabled` se establece en `false`.

Al iniciar, `PointClickMoveInput` comprueba que cada acción configurada exista en **Input Map** (Mapa de Entrada) y
registra un error una sola vez por cada acción ausente. Después omite las acciones ausentes para no repetir errores; si
solo faltan algunas teclas de movimiento, las demás siguen funcionando. `CharacterActionInput` y `OrbitCameraRig`
siguen la misma regla.

## CharacterActionInput

| Propiedad | Por defecto | Significado |
|---|---|---|
| `character` | — | `GroundCharacter` al que dar órdenes |
| `sprint_action` | `sprint` | Shift |
| `jump_action` | `jump` | Space |
| `sprint_mode` | `HOLD` | `HOLD`: esprintar mientras se mantiene Shift. `TOGGLE`: pulsar una vez para activar el esprint y otra para desactivarlo; también se desactiva automáticamente al agotarse la resistencia y permanece desactivado tras recuperarse |

`CharacterActionInput` solo reenvía solicitudes; `GroundCharacter` decide si la resistencia permite esprintar y si está
permitido saltar. Se ejecuta con una prioridad de física anterior a `GroundCharacter` (`process_physics_priority = -1`),
así que pulsaciones y liberaciones llegan al cuerpo sin un tick adicional de latencia. `is_sprint_toggled()` devuelve
el estado actual de `TOGGLE`.

### Shift no se queda atascado

En modo `HOLD`, el estado del esprint se lee en cada tick de física, por lo que soltar Shift suele detener el esprint
de inmediato. En ocasiones, el evento de liberación de tecla se pierde en la pestaña **Game** (Juego) incrustada del
editor o lo intercepta el sistema operativo. Cuando todas las teclas asignadas a `sprint_action` son modificadores
(Shift, Ctrl, Alt o Meta), `CharacterActionInput` contrasta las banderas de modificadores en los eventos posteriores de
ratón y teclado para limpiar cualquier estado de esprint atascado. Las asignaciones actuales se consultan de forma
dinámica, por lo que las reasignaciones en tiempo de ejecución quedan cubiertas; las teclas de esprint no
modificadoras dependen de la consulta estándar de la acción.

---

*Esta página corresponde a Iso & Orbit 2.0.1.*
