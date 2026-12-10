<!-- translation of docs/en/systems/locomotion.md @ cbaab8d32e76 -->
# Locomoción

[← Índice de documentación](../index.md)

> Esta es una traducción del [original en inglés](../../en/systems/locomotion.md).
> Si hay diferencias, la versión en inglés es la correcta.

Cómo corre, se detiene, gira, esprinta, salta, sube escaleras, evita caídas, patrulla rutas y funciona bajo
repeticiones o multijugador un personaje. Para transferir el héroe montado a tu proyecto, empieza por
[Transferir el héroe de la demo](../integration.md#transferir-el-héroe-de-la-demo-a-tu-proyecto); para configuraciones
predefinidas de movimiento y cámara, consulta [Configuraciones](../configurations.md). Cinco clases reparten el trabajo
entre tres addons: búsqueda de rutas y matemáticas de movimiento en `click_to_move`, el cuerpo físico en
`ground_character` y el puente entre ambos en `adapter_click_to_move_to_ground_character`.

| Clase | Tipo | Responsabilidad |
|---|---|---|
| `LocomotionSettings` | `Resource` | Velocidad base, aceleración, frenado, velocidad de giro, multiplicadores de esprint y retroceso |
| `GroundMotion` | `RefCounted` | Matemáticas puras: dirección deseada y distancia restante → velocidad horizontal |
| `NavigationMover` | `Node` (hijo del cuerpo) | Rutas de navegación y órdenes de movimiento; devuelve la velocidad horizontal sin mover el cuerpo |
| `NavigationMoverDrive` | `Node` (hijo del cuerpo) | Adaptador `CharacterDrive` sobre `NavigationMover`: reenvía velocidad, orientación, esprint y órdenes al cuerpo |
| `GroundCharacter` | `CharacterBody3D` | Gravedad, salto, esprint, escaleras, `move_and_slide()`, giro del modelo e informe de estado; consulta su `CharacterDrive` |

Dos componentes opcionales se acoplan a `GroundCharacter`: `Stamina` (recurso de esprint) y `LedgeGuard` (protección
contra caídas). Un recurso `FallSettings` configura la gravedad descendente y la velocidad terminal de caída.
`CharacterMonitor` muestra en texto el estado en vivo del personaje y sus eventos recientes. `CharacterHover` hace
flotar el modelo visual sobre el suelo (consulta
[CharacterHover: flotar sobre el suelo](characters.md#characterhover-flotar-sobre-el-suelo)).

## Cómo se siente correr

- **Aceleración y frenado constantes:** La velocidad cambia linealmente según `acceleration_time` y `stop_time`.
- **Paradas exactas sin pasarse:** Cerca de un destino, la velocidad se limita a `√(2 · braking · distance_left)`, de
  modo que el personaje empieza a frenar en el punto exacto necesario para detenerse sobre el objetivo.
- **Sin reinicio de velocidad al cambiar de objetivo:** Hacer clic en un nuevo destino mientras frena conserva la
  velocidad actual y acelera suavemente a partir de ella.
- **Velocidad de giro acotada:** Mientras corre, el rumbo gira a `turn_speed` mientras `turn_slowdown` recorta la
  velocidad hasta que el rumbo alcanza la dirección deseada, creando arcos cerrados en lugar de derrapes amplios.
- **Giro instantáneo desde reposo:** Por debajo de `pivot_speed`, el personaje gira al instante para que arrancar en
  cualquier dirección no tenga retraso ni arco.
- **Frenado de emergencia:** Si se coloca un nuevo destino justo delante de un personaje corriendo, el frenado puede
  aumentar hasta `max_braking_multiplier`× para detenerse a tiempo.

## LocomotionSettings

La tabla lista los valores por defecto del script, que coinciden con `gdscript/player/player_locomotion.tres`. Mantener
separado el recurso del héroe permite que la configuración de la demo ajuste la velocidad de esprint y retroceso del
jugador sin afectar a otros personajes.

| Propiedad | Por defecto | Significado |
|---|---|---|
| `max_speed` | 5.5 m/s | Velocidad base de carrera |
| `acceleration_time` | 0.18 s | Tiempo desde parado hasta `max_speed` |
| `stop_time` | 0.22 s | Tiempo desde `max_speed` hasta reposo; la distancia de frenado es `max_speed × stop_time / 2` (~0.61 m) |
| `turn_speed` | 720°/s | Velocidad de giro del rumbo. Mantén `OrbitCameraRig.sharp_turn_speed` en la mitad o menos (consulta [Modo de seguimiento](camera.md#modo-de-seguimiento)) |
| `turn_slowdown` | `0.75` | Reducción de velocidad al girar: `0` mantiene la velocidad máxima (arco amplio), `1` frena hasta cero en giros de 90° o más |
| `pivot_speed` | 1 m/s | Velocidad por debajo de la cual el personaje gira al instante |
| `max_braking_multiplier` | `3` | Factor máximo de frenado extra para detenerse en un objetivo cercano por delante |
| `sprint_speed_multiplier` | `1.5` | Multiplicador de velocidad base al esprintar (8.25 m/s por defecto); las tasas de aceleración y frenado no cambian |
| `backward_speed_multiplier` | `0.7` | Factor de velocidad al moverse directamente hacia atrás (mirando en sentido opuesto al avance) |

Como esprintar solo eleva el límite de velocidad, frenar desde un esprint completo cubre más distancia (~1.36 m a
8.25 m/s frente a ~0.61 m a 5.5 m/s). Hacer clic muy cerca por delante puede activar `max_braking_multiplier` para
detenerse antes.

En la demo, `SettingsApplier` actualiza `sprint_speed_multiplier` y `backward_speed_multiplier` desde los ajustes
guardados. Para ajustar valores en vivo al ejecutar la demo desde el editor, abre el panel **Scene** (Escena), cambia a
la pestaña **Remote** (Remoto), selecciona `Hero/Character/NavigationMover` y edita `settings` en **Inspector**
(Inspector). `NavigationMover` lee los campos del recurso en cada tick de física, pero los cambios en **Remote**
(Remoto) no se guardan: copia los valores afinados de vuelta a tu archivo `.tres`. Para dar a cada personaje un ajuste
independiente en tiempo de ejecución, asigna un archivo `.tres` separado o pulsa **Make Unique** (Hacer Único) en
**Inspector** (Inspector). Reasignar `mover.settings` en ejecución surte efecto en el siguiente tick; un único recurso
`.tres` también puede compartirse entre todos los NPCs del mismo tipo.

## NavigationMover

Debe ser hijo directo del cuerpo móvil (cualquier `Node3D`, habitualmente un `CharacterBody3D`). Admite dos modos de
movimiento:

- `move_to(point)`: sigue una ruta de `NavigationServer3D` alrededor de obstáculos y se detiene con precisión al final
  de la ruta. Si la ruta resulta vacía (incluidos mundos sin una `NavigationMesh` procesada), el controlador de
  desplazamiento recurre a un movimiento recto directo hacia `point`.
- `steer(direction, facing = Vector3.ZERO)`: corre directamente en una dirección horizontal global sin búsqueda de
  rutas hasta que se llame a `stop()`, `halt()` o `move_to()`; el deslizamiento contra obstáculos depende de las
  colisiones físicas. Pasar un `facing` distinto de cero hace que el personaje mire en esa dirección mientras se mueve
  (desplazamiento lateral o retroceso). Esa orientación persiste tras `stop()` y se borra con `move_to()`, `steer()`
  sin `facing`, `halt()` o `face()`.

El cuerpo llama a `compute_velocity(delta)` una vez por tick de física antes de `move_and_slide()`. `stop()` frena
suavemente, `halt()` detiene al instante (por ejemplo, al quedar aturdido) y `face(direction)` gira de inmediato el
rumbo y la orientación de un personaje quieto (un `GroundCharacter` rota luego su modelo a `visual_turn_speed`; solo
`GroundCharacter.teleport(position, facing)` alinea también el modelo al instante). `reset(facing)` realiza una parada
inmediata y restablece la orientación como parte de `GroundCharacter.teleport()`.

Un cuerpo puede salir y volver a entrar en el árbol de escenas con su `NavigationMover`: mientras está desconectado, el
controlador de desplazamiento libera su suscripción global al mapa de navegación conservando su destino y, al reentrar,
vuelve a suscribirse y reconstruye la ruta contra el mapa de navegación del mundo actual en el siguiente tick de
velocidad.

Cada orden de movimiento (`move_to()`, `steer()`, `stop()`, `halt()`, `face()`) emite
`command_given(command, first, second)` con su nombre y hasta dos vectores (`steer` lleva dirección y orientación;
`move_to` y `face` llevan un vector; `stop` y `halt` no llevan ninguno; los vectores sin uso son `Vector3.ZERO` y
`COMMANDS` lista las aridades). `apply_command(command, first, second)` repite una orden (`reset()` no es una orden).
`capture_state(into)` y `restore_state(from)` capturan y restauran el estado completo del tick —incluida la ruta
activa— mediante `MoverState` (consulta [Control externo y repeticiones](#control-externo-y-repeticiones)).

| Propiedad | Por defecto | Significado |
|---|---|---|
| `settings` | — | `LocomotionSettings`; crea una instancia por defecto en `_ready()` si está vacío |
| `use_navigation` | `true` | Consulta rutas de navegación; en `false` (o sin malla de navegación), se mueve en línea recta al punto |
| `navigation_layers` | `1` | Capas de navegación permitidas en las consultas de ruta |
| `waypoint_radius` | 0.4 m | Distancia a la que un punto intermedio se da por superado (un valor mayor recorta curvas antes) |
| `arrive_distance` | 0.005 m | Distancia de ajuste final al extremo de la ruta (muy pequeña porque el frenado lleva al personaje justo al punto) |
| `retarget_tolerance` | 0.1 m | Destinos nuevos más cercanos que esto al objetivo actual omiten reconstruir la ruta (clave al mantener en `FOLLOW_POINT`) |
| `max_path_deviation` | 2 m | Distancia fuera de ruta antes de reconstruir el recorrido |
| `sprinting` | `false` | Activa `sprint_speed_multiplier`. Propiedad del cuerpo: al usar `GroundCharacter` con `NavigationMoverDrive`, establece `GroundCharacter.sprint_requested` en su lugar |

Señales: `destination_changed(point)`, `path_changed`, `arrived`, `destination_cancelled` y
`command_given(command, first, second)`.

`arrived` se emite cuando el personaje alcanza el final de su ruta. Como una ruta de navegación puede terminar en el
punto alcanzable más cercano y no en las coordenadas solicitadas, compara posiciones si importan las coordenadas
exactas. El movimiento recto alternativo solo evita obstáculos mediante deslizamiento por colisión.

| Consulta | Devuelve |
|---|---|
| `is_moving()` | `true` mientras tiene una orden activa hacia un destino o una dirección de avance (refleja intención, no velocidad: `true` al iniciar antes de acelerar, `false` al frenar tras `stop()`) |
| `is_steering()` | `true` mientras se mueve mediante `steer()` en lugar de `move_to()` |
| `has_destination()`, `get_destination()` | Si hay un destino de `move_to()` activo (hasta llegar o cancelarse); ese punto global de destino |
| `get_distance_left()` | Distancia horizontal restante a lo largo de la ruta actual hasta `get_destination()`, en m (`0` sin destino activo). Justo después de `move_to()`, antes de que el siguiente tick busque la nueva ruta, la distancia en línea recta al nuevo destino |
| `get_speed()` | Velocidad horizontal ordenada actual, en m/s |
| `get_heading()` | Dirección horizontal unitaria de desplazamiento (si está quieto, la última dirección de avance) |
| `get_facing()` | Vector horizontal de orientación deseado: `get_heading()` o el `facing` explícito de `steer()` |
| `get_body()` | `Node3D` padre controlado por este controlador de desplazamiento |
| `get_remaining_path()` | Puntos restantes de la ruta desde el siguiente punto intermedio, a la altura de la malla de navegación (vacío durante movimiento directo) |

**Comparaciones horizontales de puntos intermedios:** Las mallas de navegación Recast flotan aproximadamente dos
alturas de celda (~0.05 m aquí) sobre el suelo físico. Comparar distancias 3D contra la posición de los pies
introduciría un desfase constante, motivo por el que `NavigationMover` avanza los puntos en el plano XZ directamente en
lugar de usar `NavigationAgent3D`.

**Escalado de velocidad en retroceso:** Cuando `steer()` recibe un `facing` explícito, la velocidad se reduce
suavemente cuanto más se opone el avance a `facing`: retroceder en línea recta aplica todo `backward_speed_multiplier`,
retroceder en diagonal aplica una reducción parcial (S + D en `SIDESTEP` es un 21% más lento) y el desplazamiento
lateral puro no tiene penalización (consulta [Entrada](input.md)).

## PatrolController: recorrer una ruta

`PatrolController` conduce a un personaje autónomo a lo largo de una ruta `Path3D` del nivel dando órdenes a su
`NavigationMover` (el script del propio cuerpo sigue ejecutando el movimiento físico). A lo largo de la ruta, el
controlador dirige suavemente hacia un punto adelantado sin búsqueda de rutas, así que traza la curva por espacio
transitable; la navegación lleva al personaje desde su posición inicial hasta el primer punto y de regreso al final de
cada ciclo. El caballero y el explorador de la isla en la demo lo utilizan (consulta
[Lugares y NPCs](world-and-navigation.md#lugares-y-npcs)).

Traza la ruta con un nodo `Path3D` en el nivel (fuera del personaje). El personaje sigue la curva exacta mostrada en el
editor (igual que `PathFollow3D`), controlada por las posiciones de puntos, los manejadores Bézier y **Bake Interval**
de la curva (0.2 m por defecto): tramos rectos con manejadores vacíos y un **Bake Interval** corto, esquinas
redondeadas al extender manejadores. Al iniciar una patrulla (`restart()` o activar `enabled`), se muestrean puntos
cada `sample_spacing` sobre la curva procesada. El personaje dirige hacia el punto situado `look_ahead` por delante en
la línea, suavizando curvas y deteniéndose con precisión en el último punto. Con `return_to_start` activado, vuelve con
navegación a su punto de inicio, espera `cycle_wait` y repite (`repeat`); sin `return_to_start`, espera en el último
punto y camina hacia el primero. Para mantener al personaje sobre la curva trazada todo el tiempo, colócalo en el primer
punto y activa **Closed** en `Curve3D`. Los cambios en la curva se leen en el siguiente inicio de patrulla. Los scripts
también pueden suministrar puntos directamente con `set_route_points()`; sin ruta, el personaje permanece quieto.

Otro personaje directamente delante detiene la patrulla: la detección comprueba un pasillo frontal en forma de linterna
que se extiende hasta `blocking_distance` delante del colisionador del cuerpo y se ensancha `blocking_angle` a cada
lado (los personajes al costado o detrás no bloquean). La patrulla espera sin saltarse su punto y reanuda cuando el
camino queda libre. Si permanece bloqueada de forma continua durante `blocked_delay`, se emite
`blocked_long_enough(blocker)` una vez por parada (el caballero de la demo pronuncia una línea de subtítulo). Para
detectar personajes que bloquean, la máscara de colisión del cuerpo patrullero debe incluir su capa de física (capa 2
en la demo).

| Propiedad | Por defecto | Significado |
|---|---|---|
| `character`, `mover` | — (cuerpo padre y su primer hijo `NavigationMover`) | `CharacterBody3D` que patrulla y su hijo directo `NavigationMover` |
| `route` | — | Curva `Path3D` del nivel a seguir |
| `sample_spacing` | 0.25 m | Separación máxima entre puntos muestreados a lo largo de la ruta |
| `look_ahead` | 0.75 m | Distancia de mira por delante en la ruta (valores mayores redondean más suavemente las curvas) |
| `enabled` | `true` | `false` detiene en el sitio; reactivarlo inicia una patrulla nueva desde la posición actual |
| `repeat`, `return_to_start` | `true`, `true` | Repite ciclos continuamente; vuelve a la posición inicial tras el último punto |
| `cycle_wait` | 10 s | Pausa entre ciclos completados, en tiempo de juego |
| `waypoint_wait` | 0 s | Duración de la pausa en cada punto de control original del `Path3D` |
| `blocked_delay` | 6 s | Tiempo continuo bloqueado antes de emitir `blocked_long_enough(blocker)` |
| `blocking_distance` | 1 m | Alcance de detección frontal delante del cuerpo |
| `blocking_angle` | 25° | Semiángulo que ensancha a cada lado el pasillo frontal |

Con `NavigationMover.use_navigation` activado, una patrulla espera en `State.WAITING_FOR_NAVIGATION` hasta que el mapa
de navegación esté listo. `stop()` detiene al personaje de inmediato y desactiva `enabled`.

Señales: `state_changed(state, previous)` (cuando `PatrolController.State` cambia entre `IDLE`,
`WAITING_FOR_NAVIGATION`, `MOVING`, `BLOCKED` y `WAITING`), `cycle_completed` (tras cada vuelta) y
`blocked_long_enough(blocker)` (una vez por parada tras `blocked_delay`). Consultas: `get_state()`, `get_blocker()`
(el `CharacterBody3D` que bloquea actualmente la patrulla, o `null` fuera de `State.BLOCKED`), `get_waypoint_index()`,
`get_completed_cycles()` y `get_blocked_time()`.

`PatrolActor` de la demo (`gdscript/npc/patrol_actor.tscn`) envuelve este controlador con un modelo intercambiable, una
etiqueta superior y una reacción de mirar a quien bloquea (girando suavemente hacia `get_blocker()` en
`state_changed`): instáncialo en un nivel y asigna **Route** en **Inspector** (Inspector) (consulta
[Patrullas](../editor_authoring.md#patrullas)).

## CharacterDrive: qué guía al personaje

`GroundCharacter` no tiene ninguna dependencia directa de `NavigationMover`. En cada tick de física solicita a su
`drive` (una fuente de movimiento `CharacterDrive`) la velocidad horizontal y la orientación, y luego gestiona por sí
mismo gravedad, salto, esprint, escaleras, sujeción a bordes y `move_and_slide()`. Una fuente de movimiento nunca mueve
el cuerpo, permitiendo que `ground_character` funcione sin `click_to_move` o con cualquier controlador personalizado.

La fuente de movimiento integrada es `NavigationMoverDrive`
(`addons/iso_orbit/adapter_click_to_move_to_ground_character/`): colócala bajo `GroundCharacter` junto a
`NavigationMover` y apunta su propiedad `mover` a ese controlador de desplazamiento. La entrada del jugador y la IA
siguen dando órdenes directamente a `NavigationMover`. `NavigationMoverDrive` reenvía velocidad, orientación y órdenes
a `GroundCharacter`, sincroniza `mover.sprinting` y proporciona las velocidades de carrera y esprint para las mezclas
de animación. Los enlaces `mover` ausentes o mal situados muestran una advertencia de configuración en el panel
**Scene** (Escena).

Una fuente de movimiento personalizada (como un vehículo, un raíl o una dirección de IA propia) extiende
`CharacterDrive` e implementa:

| Método | Contrato esperado por `GroundCharacter` |
|---|---|
| `compute_velocity(delta)` | Llamado una vez por tick de física antes del movimiento: devuelve la velocidad horizontal deseada (m/s) |
| `get_facing()` | Dirección deseada de orientación del modelo (vector horizontal unitario) |
| `is_moving()` | Si el personaje tiene una orden activa de movimiento (el esprint solo se activa cuando es `true`) |
| `set_sprinting(sprinting)` | Aplica la decisión de esprint del personaje (decidida por `GroundCharacter` según solicitud, `can_sprint` y resistencia) |
| `get_run_speed()`, `get_sprint_speed()` | Velocidades de referencia de carrera y esprint (m/s) que corresponden a `1` y `2` en `get_locomotion_blend()` |
| `stop()` | Detención suave en el sitio (por ejemplo, cuando la entrada de red se detiene) |
| `reset(facing)` | Parada inmediata y reinicio de rumbo y orientación (parte de `teleport()`, no emitido como orden) |
| `get_commands()`, `apply_command(command, first, second)` | Mapa de aridad de órdenes (0, 1 o 2 vectores por orden) coherente con `command_given`; repite una orden |
| `create_state()`, `capture_state(into)`, `restore_state(from)`, `notify_replayed(before)` | Captura y conciliación de señales mediante un `CharacterDriveState` propio (consulta [Control externo y repeticiones](#control-externo-y-repeticiones)) |
| `set_replaying(replaying)` | Suprime señales intermedias en la fuente de movimiento y sus componentes subyacentes durante la repetición de reversión |

Consulta `tests/drive_checks.gd` para ver un ejemplo mínimo de `CharacterDrive` personalizado con estado completo de
instantánea.

## GroundCharacter

Es el único nodo que mueve el cuerpo del personaje. En cada tick de física actualiza el estado de esprint, lee la
velocidad horizontal de `drive`, aplica salto y gravedad (o `FallSettings`), deja que `LedgeGuard` restrinja la
velocidad horizontal, ejecuta `move_and_slide()` subiendo escalones antes y bajándolos después, actualiza la rotación
visual hacia `drive.get_facing()` y emite las señales de estado.

En el **Inspector** (Inspector), las propiedades se agrupan tras las referencias principales en **Ground**, **Jump and
fall**, **Sprint** y **Steps**:

| Grupo | Propiedad | Por defecto | Significado |
|---|---|---|---|
| | `drive` | — | `CharacterDrive` obligatorio (normalmente `NavigationMoverDrive` junto a `NavigationMover`). Las escenas anteriores a 2.0 que referencian la propiedad eliminada `mover` registran un error en ejecución y muestran una advertencia en el editor |
| | `visual` | — | Contenedor del modelo que rota respecto al cuerpo hacia `drive.get_facing()` (el frente es −Z) |
| | `visual_turn_speed` | 1080°/s | Velocidad de giro visual |
| | `simulation_mode` | `AUTOMATIC` | Quién avanza los ticks: `AUTOMATIC`, `MANUAL` (`simulate()`) o `REPLICA` (`show_state()`). Consulta [Control externo y repeticiones](#control-externo-y-repeticiones) |
| **Ground** | `max_step_height` | 0.3 m | Altura máxima de escalón que se sube sin saltar y se baja sin despegar del suelo (`0` desactiva escalones) |
| **Ground** | `ledge_guard` | — | Hijo `LedgeGuard` opcional; sin él, el personaje puede caminar fuera de cualquier caída |
| **Jump and fall** | `can_jump` | `true` | Permite saltar; en `false`, `jump()` no hace nada |
| **Jump and fall** | `jump_height` | 1 m | Altura máxima de los pies sobre el despegue |
| **Jump and fall** | `coyote_time` | 0.1 s | Margen tras dejar un borde (coyote time) para poder saltar todavía |
| **Jump and fall** | `jump_buffer_time` | 0.12 s | Búfer de salto para encolar un salto pulsado justo antes de aterrizar |
| **Jump and fall** | `gravity_scale` | `3` | Multiplicador de gravedad en el ascenso del salto, y en el descenso salvo que `fall` lo sobrescriba (evita caídas flotantes a velocidades de RPG: una caída de 1.6 m dura 0.33 s en lugar de 0.57 s) |
| **Jump and fall** | `fall` | — | `FallSettings` opcional que modela la aceleración descendente y velocidad máxima (consulta [La caída](#la-caída)) |
| **Jump and fall** | `landing_min_speed` | 2.5 m/s | Velocidad descendente mínima para emitir `landed` (contactos más lentos solo emiten `touched_floor`) |
| **Sprint** | `can_sprint` | `true` | Permite esprintar; desactivarlo en pleno esprint frena suavemente a la velocidad de carrera |
| **Sprint** | `stamina` | — | `Stamina` opcional; sin él, el esprint nunca se agota |
| **Sprint** | `sprint_tires` | `true` | Si esprintar consume resistencia |
| **Sprint** | `sprint_duration` | 5 s | Segundos que dura una barra completa de resistencia (gasta `max_value / sprint_duration` por segundo) |
| **Steps** | `steps_enabled` | `true` | Activa las señales `stepped` y el seguimiento del ciclo de marcha (desactívalo en personajes sin piernas) |
| **Steps** | `stride_length` | 1.5 m | Distancia sobre el suelo entre pasos consecutivos |
| **Steps** | `first_step_distance` | 0.3 m | Distancia sobre el suelo desde parado hasta el primer paso |

La pendiente máxima transitable es `CharacterBody3D.floor_max_angle` (**Inspector → CharacterBody3D → Floor → Max
Angle** en **Inspector** (Inspector), 45° por defecto). Las superficies más empinadas actúan como paredes para el
movimiento, las escaleras y `LedgeGuard`. `up_direction` debe mantenerse en `Vector3.UP` (+Y).

Al cambiar el tamaño de la cápsula o las escaleras del nivel, ajusta estos cuatro valores juntos: mantén
`max_step_height` al menos igual a la altura de tus escalones, `LedgeGuard.max_drop` al menos igual a
`max_step_height`, **Agents → Max Climb** de `NavigationMesh` ajustado a la altura transitable de escalón (y vuelve a
procesarla) y `floor_snap_length` menor que `max_step_height` si quieres eventos `stair_taken` al bajar escalones. La
demo usa una cápsula de 1.8 m × 0.35 m de radio, `max_step_height` de 0.3 m, `LedgeGuard.max_drop` de 0.5 m y una
`NavigationMesh` con **Max Climb** de 0.3 m y **Cell Height** de 0.025 m (consulta
[Capas de física y navegación](world-and-navigation.md#capas-de-física-y-navegación)).

El cuerpo puede comenzar rotado en un nivel (por ejemplo, un NPC colocado en el editor o un `PlayableHero` rotado):
`GroundCharacter` solo rota `visual` respecto al cuerpo y toma su rumbo inicial del eje −Z del cuerpo. Más adelante,
`teleport(position, facing)` o `NavigationMover.face()` actualizan la orientación.

Los componentes auxiliares pueden suprimir pasos temporalmente sin mutar `steps_enabled` mediante
`set_steps_suppressed(self, true)` y liberar la supresión con `false` (usado por `CharacterHover` mientras flota). Los
pasos solo se cuentan cuando `steps_enabled` es `true` y ningún componente mantiene una supresión
(`is_counting_steps()`). Los componentes liberados de memoria sueltan su supresión automáticamente antes del siguiente
tick. Las sobrescrituras de caída siguen el mismo modelo de propiedad (consulta [La caída](#la-caída)).

Los errores de configuración imprimen advertencias al entrar al árbol y pueden leerse con `get_setup_warnings()`:
`ledge_guard` que no es hijo del cuerpo, `LedgeGuard.max_drop < max_step_height`,
`floor_snap_length >= max_step_height`, `can_jump` activado con `jump_height` o `gravity_scale` en cero,
`fall.max_speed < landing_min_speed`, o `up_direction` distinto de +Y. La falta de `drive` o un `NavigationMoverDrive`
mal configurado muestran también una advertencia en vivo en el panel **Scene** (Escena).

Establece `sprint_requested = true` para solicitar esprint y llama a `jump()` para saltar (`CharacterActionInput` lo
hace por el jugador; una IA puede usar la misma API).

`teleport(position, facing)` traslada al personaje de forma instantánea (por ejemplo, a un punto de aparición o a otro
nivel): reinicia su fuente de movimiento (`CharacterDrive.reset()`; para un `NavigationMoverDrive`,
`NavigationMover.reset()`), reinicia `LedgeGuard`, pone a cero la velocidad,
la aceleración y la velocidad de giro, reinicia la interpolación de física (ajustando también `CharacterHover`), borra
los saltos en búfer y gira de inmediato tanto al personaje como a `visual` si se indica `facing`. La resistencia y el
estado de contacto con el suelo se conservan, por lo que las posiciones de destino deben quedar sobre el suelo. Por
último se emite `teleported` para que cámaras y estelas salten al nuevo lugar. Un teletransporte no se emite mediante
`command_given`: en un juego en red, por ejemplo, el servidor coloca a los personajes donde corresponde y los juegos de
los jugadores lo siguen.

Como el servidor de física de Godot actualiza las posiciones de los cuerpos cinemáticos en el siguiente paso de física,
las consultas físicas ven un cuerpo teletransportado en su posición previa hasta ese paso. Coloca los personajes recién
creados en su posición de destino antes de añadirlos al árbol de escenas en lugar de teletransportarlos después de
entrar. Varios personajes teletransportados en un mismo fotograma tampoco se ven entre sí en las consultas físicas
hasta ese paso.

`GroundCharacter.teleport()` no altera la entrada del jugador ni el estado de la cámara. Para el héroe jugable, llama a
`PlayableHero.teleport()` o `PlayableHero.place_at()` (consulta [El héroe jugable](levels.md#el-héroe-jugable)), que
también cancelan la entrada activa del ratón y ajustan la cámara al instante. Si llamas directamente a
`GroundCharacter.teleport()`, llama primero a `PointClickMoveInput.cancel()` y conecta `teleported` a
`OrbitCameraRig.snap()`.

Mientras `Engine.time_scale` es `0`, los ticks de física continúan con `delta = 0` y el personaje se congela: posición,
`get_move_velocity()`, estado, fase de marcha, `CharacterHover` y `HandSway` conservan sus valores mientras la
aceleración y la velocidad de giro informan `0`. Cuando el tiempo se reanuda, todo continúa desde los mismos valores. La
entrada que llega mientras está congelado sigue alcanzando al personaje (las solicitudes de esprint y saltos en el suelo
se activan); pon `PlayableHero.controls_enabled = false` si se debe bloquear la entrada en pausa.

### Qué informa el personaje

Animaciones, efectos visuales, audio e interfaz no necesitan deducir el estado del personaje a partir de su velocidad
en bruto. Los eventos discretos llegan como señales; los valores continuos se leen con métodos de consulta en cada
fotograma o tick de física.

| Señal | Cuándo se emite |
|---|---|
| `state_changed(state, previous)` | `get_state()` cambió. Se emite al final del tick de física, tras todas las demás señales de ese tick |
| `stepped(sprinting)` | Un pie tocó el suelo (`get_step_foot()` indica cuál): una vez cada `stride_length` recorridos en el suelo, con el primer paso en `first_step_distance` desde reposo. Los pasos siguen distancia y no tiempo: unos 3.7 pasos/s al correr, 5.5 pasos/s al esprintar y ninguno al chocar contra una pared o en el aire |
| `jumped` | El personaje se impulsó desde el suelo; `left_floor` se emite más tarde en el mismo tick |
| `left_floor` | El personaje quedó en el aire tras un salto o al salir de un borde. Bajar un escalón dentro de `max_step_height` no la emite |
| `touched_floor(fall_speed)` | El personaje volvió al suelo tras cualquier intervalo en el aire (una por cada `left_floor`); `fall_speed` es la velocidad descendente al contacto, en m/s |
| `landed(impact_speed)` | Un evento `touched_floor` a `landing_min_speed` o más: un aterrizaje fuerte y no un pequeño toque |
| `sprint_changed(sprinting)` | El esprint comenzó (`true`) o terminó (`false`) |
| `stair_taken(height)` | El personaje pisó un escalón: `height` es la diferencia entre pisos en metros (positiva al subir, negativa al bajar; ±0.2 m en la demo), emitida al final del tick antes de `state_changed`. Los escalones lo bastante bajos para que la base de la cápsula ruede sobre ellos (`radius × (1 − cos floor_max_angle)`, 0.1 m aquí) o para que `floor_snap_length` los baje no la emiten |
| `teleported` | Se emite al final de `teleport()` para que seguidores (cámaras, estelas) salten a la nueva posición en vez de interpolar por todo el mapa |
| `command_given(command, first, second)` | Se emitió una orden: `jump()`, o una orden de la fuente de movimiento (`CharacterDrive.command_given`, que reenvía órdenes de `NavigationMover` a través de `NavigationMoverDrive`), con su nombre y hasta dos vectores (consulta [Control externo y repeticiones](#control-externo-y-repeticiones)) |

| Estado (`GroundCharacter.State`) | Significado |
|---|---|
| `IDLE` | En el suelo moviéndose por debajo de `IDLE_SPEED` (0.1 m/s), incluso empujando contra una pared |
| `RUNNING` | En el suelo, moviéndose a `IDLE_SPEED` o más, sin esprintar |
| `SPRINTING` | En el suelo y esprintando |
| `JUMPING` | En el aire tras un salto mientras sube, hasta el punto más alto |
| `FALLING` | En el aire y bajando, ya sea tras la cúspide de un salto o al caer de un borde |

| Consulta | Devuelve |
|---|---|
| `get_state()` | Valor actual de `GroundCharacter.State` |
| `get_move_velocity()`, `get_move_speed()` | Velocidad y rapidez horizontal reales (m/s) recorridas por el cuerpo. A diferencia de `CharacterBody3D.get_real_velocity()`, incluye la subida de escalones y conserva su último valor cuando `Engine.time_scale` es `0` |
| `get_locomotion_blend()` | Mezcla de animación 1D normalizada: `0` quieto (bajo `IDLE_SPEED`), `1` a velocidad base de carrera, `2` a velocidad plena de esprint, sin importar las velocidades configuradas |
| `get_local_movement()` | Mezcla de animación 2D en el plano horizontal local del modelo: `x` derecha (negativo izquierda), `y` adelante (negativo atrás), con longitud igual a `get_locomotion_blend()`. Ejemplos: carrera `(0, 1)`, esprint `(0, 2)`, paso lateral derecho `(1, 0)`, izquierdo `(−1, 0)`, diagonal adelante-izquierda `(−0.71, 0.71)`, retroceso `(0, −0.7)` |
| `get_local_acceleration()` | Aceleración horizontal, frenado e inercia de giro (m/s²) en los mismos ejes locales (`y > 0` acelerando, `y < 0` frenando, `x < 0` girando a la izquierda). Calculada desde la velocidad comandada, de modo que los escalones no generan picos ni las paredes la contaminan |
| `get_turn_rate()` | Velocidad angular de giro del modelo (rad/s): positiva girando a la izquierda, negativa a la derecha |
| `get_air_time()` | Segundos pasados en el aire; `0` estando en el suelo |
| `get_step_phase()` | Conteo acumulado de pasos como número decimal: los enteros ocurren en cada paso; la parte fraccionaria crece linealmente con la distancia entre pasos |
| `get_gait_cycle()` | Ciclo de marcha de dos pasos en `[0, 1)`: `0` al apoyar el pie izquierdo, `0.5` al apoyar el pie derecho |
| `get_step_foot()` | Pie del paso más reciente: `Foot.LEFT` o `Foot.RIGHT` (alterna, incluso entre paradas) |
| `is_sprinting()`, `is_exhausted()`, `get_jump_speed()` | Si el esprint está activo; si la resistencia está agotada; la velocidad vertical de despegue de un salto (m/s) |
| `is_on_ground()` | Estado de contacto con el suelo del último tick de física, o la bandera replicada en una réplica de red (`SimulationMode.REPLICA`). Prefiere esto sobre `is_on_floor()` en visuales, audio e interfaz para que funcionen también en réplicas |
| `get_ground_normal()`, `get_ground_angle()` | Normal de la superficie (`Vector3.ZERO` en el aire) y ángulo de pendiente en radianes (`0` en suelo plano o en el aire) bajo los pies. Funciona tanto en personajes simulados como en réplicas de red |
| `get_ground_height(point, above, below)` | Altura (m) sobre `up_direction` del suelo pisable bajo `point`, usando un rayo desde `above` m arriba de `point` hasta `below` m abajo contra la máscara de colisión del cuerpo. Devuelve `NAN` si no golpea suelo pisable o si el rayo empieza dentro de geometría |
| `get_ground_surface(point, above, below)` | El mismo lanzamiento de rayo que `get_ground_height()`, devolviendo un `GroundSurface` (`position`, `height`, `normal`, `collider`, `get_slope_angle()`) o `null` |
| `is_counting_steps()` | `true` cuando `steps_enabled` es `true` y ningún componente suprime pasos actualmente |
| `get_fall_settings()` | `FallSettings` activo: la sobrescritura de mayor prioridad (la más reciente en empate), si no `fall`, o `null` para `gravity_scale` sin tope |

Qué API usar para tareas habituales:

- **Mezclas de animación de locomoción:** Pasa `get_locomotion_blend()` a un `BlendSpace1D` (puntos en `0`, `1`, `2`),
  o `get_local_movement()` a un `BlendSpace2D` si admites desplazamientos laterales y retroceso.
- **VFX y audio guiados por velocidad:** Usa `get_move_velocity()` en lugar de `CharacterBody3D.get_real_velocity()`.
  `get_real_velocity()` cae en cada subida de escalón (donde `GroundCharacter` reposiciona el cuerpo fuera de
  `move_and_slide()`) y devuelve `NAN` (`0 / 0`) cuando `Engine.time_scale` es `0`.
- **Inercia secundaria** (objetos en la mano, modelos inclinados, capas): Lee `get_local_acceleration()`.
- **Inclinación en giro y giro en el sitio:** Lee `get_turn_rate()`. Como es una velocidad angular y no un ángulo,
  cambia de tick a tick durante un giro y vuelve a `0` al completar la orientación: suavízala antes de mover una pose.
- **Caída corta frente a caída completa:** Lee `get_air_time()` para omitir animaciones de caída en bordillos breves o
  escalar la intensidad del aterrizaje según la duración de la caída.
- **`touched_floor` frente a `landed`:** Sal siempre de los estados de animación en el aire con `touched_floor`
  (garantizado para cada `left_floor`); reserva `landed` para impactos fuertes como audio de aterrizaje, sacudida de
  cámara o agachado de amortiguación.
- **Huellas, polvo y audio por pie:** Comprueba `get_step_foot()` dentro de un manejador de `stepped`.
- **Materiales de pisada, alineación en pendientes e IK de pies:** Usa `get_ground_normal()`, `get_ground_angle()` o
  `get_ground_surface()` (que además devuelve el `collider` golpeado y funciona igual en réplicas de red).
- **Audio de escaleras o acentos al subir escalones:** Conéctate a `stair_taken(height)`. No la uses para suavizar la
  subida: el cuerpo ya está sobre el escalón cuando se emite la señal.

Cuando los pasos están desactivados o suprimidos (`is_counting_steps()` devuelve `false`), `stepped` no se emite y
`get_step_phase()`, `get_gait_cycle()` y `get_step_foot()` permanecen congelados en sus últimos valores; las
animaciones de piernas no deben seguirlos en ese estado. Correr, saltar y subir escaleras siguen funcionando igual.

`HandSway` mueve el bastón a partir de `get_step_phase()`; las animaciones esqueléticas pueden seguir el mismo patrón.
La forma estándar de controlar un `AnimationTree` consiste en actualizar los parámetros de mezcla desde las consultas
en cada fotograma y disparar transiciones de estado desde las señales:

```gdscript
@export var character: GroundCharacter
@export var tree: AnimationTree


func _ready() -> void:
	character.state_changed.connect(_on_state_changed)
	character.landed.connect(func(_speed: float) -> void:
		tree.set("parameters/land/request", AnimationNodeOneShot.ONE_SHOT_REQUEST_FIRE))


func _process(_delta: float) -> void:
	# Un BlendSpace1D con reposo en 0, carrera en 1 y esprint en 2; para paso lateral, un BlendSpace2D y get_local_movement().
	tree.set("parameters/ground/blend_position", character.get_locomotion_blend())


func _on_state_changed(state: GroundCharacter.State, _previous: GroundCharacter.State) -> void:
	var in_air := state == GroundCharacter.State.JUMPING or state == GroundCharacter.State.FALLING
	var playback: AnimationNodeStateMachinePlayback = tree.get("parameters/playback")
	playback.travel("air" if in_air else "ground")
```

Para evitar el deslizamiento de pies, conduce el ciclo de carrera por distancia en lugar de tiempo transcurrido: sitúa
la animación en `get_gait_cycle()` multiplicado por la duración del clip (mediante un nodo `TimeSeek` en
`AnimationTree` o un `AnimationPlayer` pausado actualizado con `seek()`). Crea el bucle de forma que el pie izquierdo
apoye en el tiempo `0`.

### CharacterMonitor: el estado en texto

Un `Label` que muestra en vivo las consultas y señales recientes de un `GroundCharacter` para ajustar animaciones o
depurar. Como solo lee las señales y consultas públicas anteriores (incluido `get_ground_angle()` para que las lecturas
de pendiente funcionen en réplicas de red), su script también sirve como ejemplo real de integración. Reasignar
`character` en ejecución desconecta el personaje anterior, limpia el registro de eventos y se conecta al nuevo. La demo
muestra en su lugar el mismo estado con un panel de depuración (`DebugPanels/Dock/CharacterState`, alimentado por
`get_debug_facts()` y `get_debug_log()`), que se activa en **Configuración (F10) → Interfaz → Estado del personaje y
eventos**; la demo en red lo dirige al jugador observado cuando Tab los recorre.

```
Corriendo
Velocidad 5.5 m/s · mezcla 1.00
Adelante +1.00 · derecha +0.00
Giro +0°/s
En el suelo · pendiente 0°
Paso 38 · pie izquierdo · ciclo 0.03
Resistencia 100%

11.83 s  Saltando → Cayendo
12.08 s  tocó el suelo a 7.8 m/s
12.08 s  aterrizaje a 7.8 m/s
12.08 s  Cayendo → Corriendo
12.35 s  paso, pie derecho
12.62 s  paso, pie izquierdo
```

Línea a línea:

1. Estado actual de `get_state()`.
2. Velocidad horizontal real (`get_move_speed()`) y mezcla 1D (`get_locomotion_blend()`).
3. Movimiento local (`get_local_movement()`): adelante `+1.00` es carrera plena, `−0.70` retroceso; derecha `−1.00` es
   paso lateral a la izquierda.
4. Velocidad de giro del modelo (`get_turn_rate()`) en grados por segundo (positivo a la izquierda); vuelve a `0` al
   alinearse.
5. Estado sobre el suelo con ángulo de pendiente (`get_ground_angle()`), o tiempo en el aire y velocidad vertical.
6. Conteo de pasos, último pie (`get_step_foot()`) y ciclo de marcha (`get_gait_cycle()`), o "Sin pasos" si están
   suprimidos.
7. Porcentaje de resistencia, más "agotado" mientras el esprint está bloqueado.

Debajo de las líneas de estado aparecen los eventos más recientes, del más antiguo al más nuevo, con marcas de tiempo
transcurrido. Mientras es visible, la etiqueta reconstruye su texto en cada fotograma; mientras está oculta, omite el
formateo pero sigue acumulando eventos (e imprimiéndolos si `log_events` es `true`).

| Propiedad | Por defecto | Significado |
|---|---|---|
| `character` | — | `GroundCharacter` a supervisar (por defecto el padre si está vacío; seguro de reasignar en ejecución) |
| `history_size` | `6` | Número de eventos recientes mostrados bajo las líneas de estado (`0` oculta el registro) |
| `log_events` | `false` | Imprime también cada evento en **Output** (Salida) con marca de tiempo y nombre del personaje |
| `include_steps` | `true` | Incluye los eventos frecuentes `stepped` y `stair_taken` |

Métodos: `get_text_now()`, `get_state_lines()`, `get_event_lines()`, `get_state_name(state, translated)`. Las cadenas
en pantalla pasan por `tr()` para localizarse; los registros en **Output** (Salida) permanecen en inglés.

### Escaleras y pendientes

**Las pendientes** se gestionan de forma nativa con `move_and_slide()`: el cuerpo sube superficies hasta
`floor_max_angle` y se detiene contra paredes más empinadas. Con `floor_constant_speed` activado (como en la demo), la
velocidad de carrera se mantiene constante en rampas.

**Escaleras:** Una cápsula rueda de forma natural solo sobre bordillos de hasta `radius × (1 − cos floor_max_angle)`
(0.1 m para una cápsula de 0.35 m). Los escalones más altos hasta `max_step_height` se gestionan de forma explícita:

- **Subir escalón:** Cuando el movimiento horizontal (sondeado 5 cm por delante) encuentra una pared demasiado empinada
  para caminar, `GroundCharacter` prueba un escalón: eleva hasta `max_step_height` (limitado por cualquier techo),
  desplaza hacia adelante el movimiento del tick y encaja hacia abajo sobre una superficie transitable. Un rayo
  verifica que la altura de aterrizaje sea como máximo `max_step_height` sobre los pies, rechazando un bloque de 0.4 m
  o una pendiente pronunciada. El cuerpo sube al escalón antes de que `move_and_slide()` lo asiente.
- **Bajar escalón:** Si estaba en el suelo antes del tick y quedó en el aire después sin haber saltado, una
  comprobación hacia abajo encaja el cuerpo sobre suelo pisable dentro de `max_step_height`, evitando `left_floor` y
  entrar en caída.
- Cada escalón gestionado emite `stair_taken(height)` con la diferencia entre pisos (+0.2 m al subir, −0.2 m al bajar
  en las escaleras de la demo).
- Como la base redondeada de la cápsula toca el borde del escalón con un ángulo no transitable justo antes de
  superarlo, la subida sondea hacia adelante en incrementos de 2 cm, colocando el cuerpo unos centímetros más allá de
  la distancia nominal del tick.

Cada escalón tarda aproximadamente un tick de física en superar el borde, bajando brevemente `get_move_speed()` a ~70%
(`HandSway` no se ve afectado porque lee `get_local_acceleration()`). Para escaleras largas, un colisionador invisible
en rampa ofrece el movimiento más suave.

Físicamente, el cuerpo sube de inmediato (~0.1 m en el tick de contacto y el resto en los dos o tres ticks siguientes
en un escalón de 0.2 m). La interpolación de física reparte esto entre fotogramas, dejando un breve salto vertical en
pantalla; `CharacterHover` desliza el modelo suavemente sobre las escaleras, y `OrbitCameraRig.height_follow_time`
(0.15 s en la demo; consulta [Propiedades de cámara](camera.md#propiedades)) suaviza el movimiento vertical de la
cámara.

Mantén la malla de navegación alineada con las alturas transitables de escalón: en la demo, **Agents → Max Climb** es
0.3 m, igual que `max_step_height` (consulta
[Capas de física y navegación](world-and-navigation.md#capas-de-física-y-navegación)).

### El salto

La velocidad de despegue es `v = √(2·g·h)`. En el tick de despegue (incluidos saltos con margen tras dejar un borde
(coyote time)), el cuerpo recibe `v − g·dt/2` sin aplicar gravedad adicional en ese tick, situando cada tick posterior
sobre la parábola exacta y haciendo que la altura máxima sea independiente de la frecuencia de ticks de
física (un simple `v` se pasaría en `v·dt/2`, alcanzando 1.064 m en lugar de 1 m a 60 Hz). En la demo, un salto de 1 m
dura 0.52 s con `gravity_scale = 3`.

En el aire, la dirección horizontal continúa normalmente. `LedgeGuard` nunca bloquea saltos: saltar desde un borde se
trata como una acción intencional.

### La caída

El movimiento descendente tras la cúspide de un salto o al salir de un borde sigue un recurso `FallSettings`: ya sea
`GroundCharacter.fall` o una sobrescritura activa de un componente. El ascenso del salto siempre usa `gravity_scale`,
de modo que `jump_height` permanece constante sean cuales sean los ajustes de caída. Sin `FallSettings`, la gravedad se
escala uniformemente por `gravity_scale` sin límite de velocidad. Con `FallSettings`, la gravedad horizontal de áreas
sigue aplicándose con normalidad y la gravedad ascendente (como una corriente hacia arriba) no se modifica.

| Propiedad | Por defecto | Significado |
|---|---|---|
| `gravity_scale` | `0` | Multiplicador de gravedad descendente (valores bajos descienden más despacio que el ascenso del salto). `0` hereda el `gravity_scale` del personaje |
| `max_speed` | 0 m/s | Velocidad terminal descendente (`0` elimina el límite) |
| `braking_time` | 0.3 s | Tiempo para disipar el 95% del exceso de velocidad descendente por encima de `max_speed` al ser lanzado hacia abajo o activarse a mitad de caída (`0` recorta de inmediato) |

Los componentes sobrescriben `fall` temporalmente con `set_fall_override(self, settings, priority)` y lo liberan
pasando `null`. Entre varias sobrescrituras gana la de mayor prioridad (`0` por defecto), desempatando a favor de la
fuente registrada más recientemente (actualizar los ajustes o la prioridad de una fuente conserva su orden de
registro). La propia propiedad `fall` del personaje nunca se modifica y regresa automáticamente al liberarse las
sobrescrituras (o cuando se libera un objeto fuente). `get_fall_settings()` devuelve el `FallSettings` activo.
`CharacterHover` registra su sobrescritura `fall` con prioridad `0` en cada ascenso (consulta
[CharacterHover: La caída](characters.md#la-caída)), de modo que un hechizo registrado con prioridad `1` siempre tiene
precedencia.

`touched_floor` y `landed` informan la velocidad descendente al impacto. Cuando `max_speed < landing_min_speed`, los
saltos normales solo emiten `touched_floor` (`landed` solo se emite si el personaje toca el suelo antes de frenar por
debajo de `landing_min_speed`). Configurar `fall.max_speed < landing_min_speed` en el propio personaje registra una
advertencia de configuración, mientras que `CharacterHover` lo usa intencionadamente en la demo para aterrizajes suaves
al flotar. Un `max_speed` igual a `landing_min_speed` activa `landed`.

El héroe de la demo deja `fall` vacío; su `CharacterHover` asigna `gdscript/player/player_floating_fall.tres`
(`gravity_scale = 0.5`, `max_speed = 2 m/s`), alargando un salto de 1 m hasta 0.95 s en el aire con un aterrizaje suave
a 2 m/s en vez de 0.52 s y 7.8 m/s. Los cuerpos personalizados pueden llamar directamente a
`FallSettings.get_next_speed(speed, acceleration, delta)` y `get_gravity_scale(own)`.

## Esprint y resistencia

Mientras `sprint_requested` es `true` y el personaje tiene una orden activa de movimiento (por clic, pulsación
mantenida, Clic izq. + Clic der. o Clic der. + WASD), la velocidad se multiplica por `sprint_speed_multiplier` y
`Stamina` se consume. Estar quieto con Shift mantenido no gasta resistencia. Cuando la resistencia llega a `0`, el
personaje queda agotado y baja a velocidad base hasta que la resistencia se recupera hasta `recover_ratio`, momento en
el que el esprint se reanuda automáticamente si Shift sigue mantenido.

`Stamina` está desacoplado de `GroundCharacter`:

| Propiedad | Por defecto | Significado |
|---|---|---|
| `max_value` | `100` | Reserva total de resistencia |
| `recovery_rate` | 12.5 / s | Se recarga de vacía a llena en 8 s |
| `recovery_delay` | 1 s | Pausa tras el gasto antes de empezar la recuperación |
| `recover_ratio` | `0.3` | Umbral de recuperación para salir del agotamiento (1 s de pausa + 2.4 s de recuperación) |

Métodos: `spend(amount)`, `can_spend()`, `get_ratio()`, `is_exhausted()`, `refill()`. Señales: `changed(ratio)`,
`exhausted_changed(exhausted)` (consumidas por `StaminaBar` en el HUD).

Por defecto, `Stamina` se recupera en su propio `_physics_process()` (`recovers_by_itself = true`). Un
`GroundCharacter` en `SimulationMode.MANUAL` desactiva esa bandera y llama a `Stamina.advance(delta)` al final de
`simulate()`, garantizando que los ticks de reversión recuperen resistencia de forma determinista.
`capture_state(into)`, `restore_state(from)` y `notify_replayed(before)` capturan y concilian la resistencia mediante
`StaminaState`.

## LedgeGuard

Impide que un personaje sobre el suelo camine hacia caídas más profundas que `max_drop`. `GroundCharacter` llama a
`constrain(velocity, delta)` antes de `move_and_slide()`. Si el movimiento horizontal del tick dejase al personaje
sobre una caída, `LedgeGuard` rota la velocidad hacia la dirección segura más cercana a lo largo del borde y la escala
por el coseno del ángulo de giro (igual que el deslizamiento contra paredes). Correr de frente contra un precipicio
detiene al personaje.

| Propiedad | Por defecto | Significado |
|---|---|---|
| `enabled` | `true` | Activa la protección en bordes (desactivarla limpia al instante cualquier restricción activa) |
| `max_drop` | 0.5 m | Se bloquean caídas más profundas que esto; pueden cruzarse desniveles menores (solo los desniveles dentro de `GroundCharacter.max_step_height` se bajan sin caer) |
| `edge_margin` | 0.15 m | Margen horizontal mínimo mantenido entre el centro del personaje y el borde |
| `margin_probes` | `6` | Rayos de sondeo distribuidos uniformemente alrededor del círculo de `edge_margin` |
| `probe_height` | 0.5 m | Altura de inicio del rayo sobre los pies para detectar rampas ascendentes o escalones |
| `floor_mask` | `0` | Capas de física contadas como suelo (`0` hereda la `collision_mask` del cuerpo) |
| `slide_iterations` | `6` | Pasos de bisección que afinan el ángulo de deslizamiento (`6` ofrece una precisión de ~1.4°) |

Señales y métodos en `LedgeGuard`:

- `constraining_changed(constraining)`: se emite cuando la protección empieza (`true`) o deja (`false`) de bloquear o
  deslizar al personaje por un borde; útil para animaciones de equilibrio, efectos de borde o avisos en el HUD.
- `is_constraining()`: devuelve `true` si la protección bloqueó o desvió el movimiento horizontal en su último tick.
- `reset()`: borra una restricción activa, con `constraining_changed(false)` si se había notificado `true` (llamado
  automáticamente por `GroundCharacter` al despegar en salto, en `teleport()` y en `show_state()` en una réplica de
  red).
- `notify_restored()`, `set_replaying(replaying)`, `notify_replayed()`: los llama `GroundCharacter` alrededor de las
  restauraciones de estado y las repeticiones. Tras `restore_state()`, la protección olvida su último resultado sin
  señal, ya que no ha ocurrido nada, e `is_constraining()` devuelve `false` hasta que la protección vuelve a ejecutarse.
  Durante una repetición la señal se retiene; después, y en el siguiente tick tras una restauración, solo llega si el
  resultado difiere de lo último que se notificó a los oyentes.

El coste de rayos es de 7 rayos por tick en terreno abierto y hasta 98 en el borde de un precipicio; cero en el aire.
Las superficies pisables no pueden superar `floor_max_angle + GroundCharacter.FLOOR_ANGLE_MARGIN`. Activar bits en
`floor_mask` ausentes en la `collision_mask` del cuerpo dispara una advertencia de configuración porque la protección
trataría superficies no sólidas como suelo seguro.

## Control externo y repeticiones

Un controlador externo —como un grabador de repeticiones de entrada o una capa de red con predicción en cliente— puede
avanzar un `GroundCharacter` un tick de física cada vez y rebobinarlo a una instantánea anterior.
`GroundCharacter.simulation_mode` selecciona quién avanza el tick de física:

| Modo (`GroundCharacter.SimulationMode`) | Quién avanza el tick | Uso habitual |
|---|---|---|
| `AUTOMATIC` | `GroundCharacter._physics_process()` | Juegos de un jugador; NPCs del lado del servidor |
| `MANUAL` | Controlador externo mediante `simulate(delta)` (una vez por tick, o varias veces en un tick durante una repetición de reversión) | Repeticiones de entrada grabadas; personajes de jugador predichos en cliente y servidor |
| `REPLICA` | Controlador externo que muestra instantáneas recibidas mediante `show_state(state, delta, snap)` | Réplicas de red de personajes simulados en otro par |

- **Órdenes.** Toda orden del personaje se emite mediante `command_given(command, first, second)` con su nombre y hasta
  dos argumentos `Vector3`: `jump()`, más las órdenes de la fuente de movimiento activa (`move_to()`, `steer()`,
  `stop()`, `halt()` y `face()` al usar `NavigationMoverDrive`). `get_commands()` devuelve las órdenes admitidas y sus
  aridades de vectores, y `apply_command(command, first, second)` repite una. Registrar las órdenes de cada tick junto
  con `sprint_requested` basta para reproducir la simulación. `jump()` se emite incluso cuando `can_jump` es `false`:
  las órdenes registran la intención del jugador y `GroundCharacter` decide si ejecutarla. `teleport()` y
  `CharacterDrive.reset()` son reinicios de estado, no órdenes.
- **Instantáneas de estado.** Llama a `create_state()` una vez por ranura para reservar un `CharacterState`
  reutilizable adaptado a la fuente de movimiento y a `Stamina` del personaje. `capture_state(into)` copia todos los
  datos mutables del tick en `into`: transformación del cuerpo, velocidad, contacto con el suelo, temporizadores de
  salto y caída, fase de paso, giro visual, `State`, `sprint_requested`, esprint activo, contadores acumulados (saltos,
  aterrizajes, escalones, teletransportes), estado de la fuente de movimiento (`MoverState` incluida la ruta para
  `NavigationMoverDrive`), `StaminaState` y estados de componentes de tick (como el progreso de ascenso de
  `CharacterHover`). `restore_state(from)` restaura todo ello sin mover el cuerpo ni emitir señales. También restaura
  el orden relativo de activación de las sobrescrituras de caída vivas tras volver a registrarse los componentes de
  tick, para que las de igual prioridad se resuelvan igual; las activadas después de la instantánea siguen siendo más
  recientes y las liberadas no se resucitan. Un `MoverState` marcado con `path_dirty` reconstruye su ruta en el
  siguiente tick.
- **Serialización binaria.** `CharacterState.write(buffer, part)` y `read(buffer, part)` serializan instantáneas a
  través de un `StreamPeerBuffer` en tres cortes (`CharacterState.Part`):
  - `FULL`: instantánea local completa con la ruta de navegación y los IDs de instancia de las sobrescrituras de caída
    activas (guardados como IDs sin retener referencias a objetos), pensada para repeticiones locales de reversión.
  - `OWNER`: corrección autoritativa del servidor enviada al jugador propietario, conservando los datos locales de la
    fuente de movimiento y los IDs de instancia de sobrescrituras de caída del cliente (y reutilizando la ruta existente
    del cliente mientras el destino coincida). Los cortes de red nunca envían ni comparan IDs de instancia remotos.
  - `VISIBLE`: instantánea mínima de presentación consumida por una réplica de red.

  `read()` rechaza búferes truncados, flotantes no finitos y rutas de más de 1024 puntos devolviendo `false`; como una
  lectura fallida deja el destino parcialmente escrito, lee en un `CharacterState` auxiliar.
  `differs_from(other, position_tolerance)` comprueba si hace falta conciliación de predicción comparando posición,
  velocidad, contacto con el suelo, estado, esprint, contadores de salto y teletransporte, destino y resistencia. Por
  rendimiento, `MoverState.path` comparte referencia de arreglo con `NavigationMover`: asigna siempre un arreglo nuevo
  en vez de mutar `path` en el sitio.
- **Componentes de tick.** Cualquier componente auxiliar que influya en un tick de física —como `CharacterHover`
  aplicando una sobrescritura de caída y suprimiendo pasos— registra un `CharacterTickComponent` mediante
  `add_tick_component(component)` (por ejemplo, en `_ready()`). `GroundCharacter` avanza los componentes registrados al
  final de cada llamada a `simulate()` y `show_state()`, les reenvía `teleport()` (permitiendo que `CharacterHover`
  omita su animación de ascenso), difiere sus señales durante repeticiones y guarda el `CharacterComponentState` de
  cada componente en `CharacterState.components`. Tras una repetición de reversión, un teletransporte emite solo
  `teleported`, porque la instantánea restaurada ya incluye los efectos del componente. Las instantáneas creadas antes
  de registrar un componente reciben su espacio en el siguiente `capture_state()`. Sin componentes de tick, los ticks
  de reversión leerían el estado posterior a la reversión (por ejemplo, una sobrescritura alternada durante la ventana
  de corrección dispararía errores de predicción en cascada).
- **Conciliación de señales tras repetir.** Envuelve los ticks de reversión entre `set_replaying(true)` y
  `set_replaying(false)` para que `GroundCharacter`, su fuente de movimiento, `NavigationMover`, `Stamina`,
  `LedgeGuard` y los componentes de tick supriman señales intermedias. Después llama a `notify_replayed(before)` con la
  instantánea capturada antes de la reversión para emitir las diferencias netas de estado: esprint, cambios de destino,
  llegada o cancelación, actualizaciones de ruta, resistencia, restricción de borde y `state_changed`. El contacto con
  el suelo se concilia por pares: en el suelo antes y en el aire después emite `jumped` (si subió el contador de
  saltos) más `left_floor`; en el aire antes y en el suelo después emite `touched_floor` más `landed` (si subió el
  contador de aterrizajes), manteniendo cada `left_floor` emparejado con `touched_floor`. Los pasos no se reemiten
  porque ya se emitieron en los ticks originales. Si aumentó el contador de teletransportes, se reinicia la
  interpolación de física y se emite `teleported`.
- **Réplicas de red (`REPLICA`).** Una instantánea `VISIBLE` transporta todo lo que necesita una réplica remota:
  posición, velocidad horizontal y vertical real, orientación del modelo, estado en el suelo, velocidad de caída,
  esprint, `State` y contadores de saltos, aterrizajes (con la última velocidad de impacto), escalones (con la última
  altura) y teletransportes. Llama a `show_state(state, delta, snap)` en cada tick de física para conducir un personaje
  `REPLICA`. `CharacterState.interpolate(older, newer, weight)` mezcla dos instantáneas `VISIBLE` (manteniendo `older`
  al cruzar un teletransporte), y `extrapolate(from, seconds)` proyecta brevemente sobre el suelo. La réplica emite las
  mismas señales de presentación que un personaje simulado —esprint, salto, contacto con el suelo, aterrizaje, escalón,
  pasos por distancia, giro del modelo y `state_changed`— y admite las mismas consultas (velocidad, mezclas, movimiento
  y aceleración locales, fase de pasos y normal/pendiente del suelo). Como los eventos discretos usan contadores
  monótonos, no se pierde ninguno si se salta un tick individual del servidor. Pasar `snap = true` o recibir un
  contador de teletransportes mayor ajusta la réplica al instante, reinicia la interpolación de física y ajusta
  `CharacterHover`.
- **Reglas de suelo y resistencia.** Los componentes visuales y de depuración (`CharacterHover`, `HandSway`,
  `CharacterMonitor`) consultan `is_on_ground()` y `get_ground_angle()` en lugar de `is_on_floor()`, porque un cuerpo
  `REPLICA` se posiciona directamente en vez de llamar a `move_and_slide()`. En modo `MANUAL`, `GroundCharacter`
  desactiva el bucle de física propio de `Stamina` y llama a `Stamina.advance(delta)` al final de `simulate()`,
  garantizando que los ticks de reversión recuperen resistencia de forma determinista.

La simulación es determinista: dados el mismo `CharacterState` inicial, las mismas órdenes y `sprint_requested`,
`simulate()` produce ticks idénticos. En `tests/replay_checks.gd`, un héroe controlado desde fuera coincide con un
héroe `AUTOMATIC` durante 220 ticks con escaleras, esprint y saltos; rebobinar y repetir reproduce cada instantánea y
ruta posterior con un margen menor a 0.1 mm. La serialización va y vuelve sin pérdidas en todos los campos, conserva la
ruta del cliente propietario en actualizaciones `OWNER`, rechaza búferes corruptos y conduce una `REPLICA` con saltos,
aterrizajes, escalones, esprints, estados y teletransportes idénticos (con recuentos de pasos que difieren en 1 como
máximo).

## Comportamiento medido

Las suites de escena en modo headless (`tests/movement_checks.gd`, `tests/character_actions_checks.gd` y
`tests/character_state_checks.gd`) verifican el héroe incluido a 60 ticks de física por segundo:

- Con la velocidad por defecto de 5.5 m/s y aceleración de 0.18 s, el héroe alcanza el 95% de velocidad en 0.18 s y
  frena desde el 95% en ~0.20 s. Cambiar de objetivo mientras frena conserva la velocidad, y hacer clic detrás gira en
  un arco suave.
- Esprintar alcanza 8.25 m/s; la resistencia se agota, se recupera más allá de `recover_ratio` y retoma el esprint
  mientras Shift sigue mantenido.
- Un salto de 1 m alcanza una cúspide de 1.000 m con ~0.52 s en el aire; tanto el búfer de salto como el margen tras
  dejar un borde (coyote time) se activan de forma fiable.
- Las escaleras de 0.2 m de la demo se suben y bajan sin despegar del suelo, emitiendo `stair_taken` en cada escalón.
  Un bloque de 0.4 m y una pendiente de 50° bloquean el avance. `LedgeGuard` detiene carreras directas hacia el borde de
  la plataforma y desliza carreras en ángulo a lo largo del borde mientras informa con `constraining_changed`.
- Con la gravedad de caída de 0.5 y velocidad terminal de 2 m/s de `CharacterHover`, la cúspide sigue en 1 m mientras
  el contacto con el suelo baja a 2 m/s (por debajo del umbral `landing_min_speed` de 2.5 m/s). Vuelve a verificar
  siempre que cambies dimensiones de cápsula, colisionadores, ajustes de malla de navegación o recursos de ajuste.

---

*Esta página corresponde a Iso & Orbit 2.0.0.*
