<!-- translation of addons/iso_orbit/click_to_move/README.md @ b0fefae9af9f -->
# Movimiento por clic

[← Índice de documentación (repositorio de la demo)](../../../docs/es/index.md)

[English](README.md) · **Español** · [日本語](README.ja.md) · [Português (Brasil)](README.pt_BR.md) · [Русский](README.ru.md) · [Türkçe](README.tr.md) · [简体中文](README.zh_CN.md)

> Esta es una traducción del [original en inglés](README.md).
> Si hay diferencias, la versión en inglés es la correcta.

Locomoción por clic para juegos isométricos y cenitales: haz Clic izq. en el suelo para seguir una ruta de navegación y
detenerte en su extremo alcanzable sin pasarte; mantén Clic izq. para seguir el cursor. Ofrece aceleración y frenado
constantes, velocidad de giro acotada, giro instantáneo desde reposo, movimiento Clic der. + WASD respecto a la cámara y
mirar alrededor con Clic der. mientras se mantiene Clic izq. sin perder el rumbo.

Parte de Iso & Orbit. Probado en Godot 4.7.2 y 4.8. Licencia MIT (consulta `LICENSE`).

## Contenido

| Archivo | Clase | Responsabilidad |
|---|---|---|
| `locomotion_settings.gd` | `LocomotionSettings` (`Resource`) | Velocidad base, aceleración, frenado, velocidad de giro, multiplicadores de esprint y retroceso |
| `ground_motion.gd` | `GroundMotion` (`RefCounted`) | Cinemática sin nodos: dirección deseada y distancia restante → velocidad horizontal |
| `navigation_mover.gd` | `NavigationMover` (`Node`) | `move_to()`, `steer()`, `stop()`, `halt()`, `face()`, `get_distance_left()`; devuelve la velocidad sin mover el cuerpo. Emite `command_given` y admite `apply_command()`, `capture_state()` y `restore_state()` para repeticiones o red |
| `mover_state.gd` | `MoverState` (`RefCounted`) | Instantánea mutable por tick del controlador de desplazamiento, incluida la ruta; serialización binaria con o sin la ruta |
| `point_click_move_input.gd` | `PointClickMoveInput` (`Node`) | Clic izq., Clic der. y Clic der. + WASD → órdenes del controlador de desplazamiento; emite `hold_started`, `hold_ended` (cada `hold_started` recibe su `hold_ended`), `hold_steer_changed`, `destination_picked`, `run_requested`; expone `is_holding()`, `get_hold_steer()` (qué guía una pulsación mantenida: el cursor, la cámara o mirar alrededor) y `cancel()`; `click_filter` permite que otro nodo tome primero una pulsación de Clic izq. |
| `click_marker.gd`, `click_marker.tscn` | `ClickMarker` (`Node3D`) | Anillo marcador en el destino del suelo (`show_at(point, normal = Vector3.UP)` admite alineación con la pendiente) |
| `navigation_path_view.gd` | `NavigationPathView` (`Node3D`) | Línea de depuración opcional que visualiza la ruta de navegación restante |
| `patrol_controller.gd` | `PatrolController` (`Node`) | Conduce un personaje por un `Path3D` del nivel con `waypoint_wait`, `cycle_wait` y detección frontal de bloqueadores (`state_changed`, `get_blocker()`, `blocked_long_enough`) |

Independiente: no requiere ningún otro addon. Para un cuerpo listo para usar con gravedad, salto, escaleras, esprint y
protección en bordes, añade `addons/iso_orbit/ground_character/` y
`addons/iso_orbit/adapter_click_to_move_to_ground_character/` (`NavigationMoverDrive`).

## Configuración

1. Copia esta carpeta en `res://addons/iso_orbit/click_to_move/`.
2. Procesa una `NavigationMesh` para tu nivel: selecciona `NavigationRegion3D` en el panel **Scene** (Escena), ajusta
   **Agents → Radius** y **Max Climb** a tu personaje y haz clic en **Bake NavigationMesh** (Procesar NavigationMesh)
   en la barra de herramientas del visor 3D. Sin malla o con una ruta vacía, el controlador de desplazamiento recurre
   al movimiento en línea recta; una ruta parcial se detiene en el punto alcanzable más cercano. Tu cuerpo sigue
   necesitando su propio colisionador físico y geometría de suelo.
3. Añade `NavigationMover` como hijo directo del cuerpo del personaje. Llama a `compute_velocity(delta)` una vez por
   tick de física antes de `move_and_slide()`:

   ```gdscript
   extends CharacterBody3D

   @onready var mover: NavigationMover = $NavigationMover


   func _physics_process(delta: float) -> void:
   	var planar := mover.compute_velocity(delta)
   	velocity.x = planar.x
   	velocity.z = planar.z
   	if not is_on_floor():
   		velocity += get_gravity() * delta
   	move_and_slide()
   ```

   Asigna un recurso `LocomotionSettings` a `NavigationMover.settings` (o déjalo vacío para usar los valores por
   defecto del script). Haz clic en **Make Unique** (Hacer Único) en el **Inspector** (Inspector) cuando cada personaje
   necesite ajustes independientes; editar campos afecta a todos los personajes que comparten ese recurso, mientras que
   reasignar `mover.settings` se aplica al instante a un solo personaje.
4. Para controles de jugador, añade un `Node` con `point_click_move_input.gd` en cualquier lugar de la escena y asigna
   `mover` y `camera` en el **Inspector** (Inspector). En **Project → Project Settings → Input Map** (Proyecto →
   Configuración del Proyecto → Mapa de Entrada), añade `move_to_cursor` (Clic izq.), `camera_rotate` (Clic der.) y
   `move_forward`, `move_back`, `move_left`, `move_right` (WASD, teclas físicas); las acciones ausentes registran un
   error al iniciar y permanecen inactivas. Los rayos del Clic izq. usan `ground_mask` (capa 1 por defecto): mantén
   fuera de esa máscara los personajes y los límites invisibles. Con `addons/iso_orbit/orbit_camera/`, conecta
   `run_requested` a `OrbitCameraRig.end_follow_wait()` (no conectes `hold_pending_changed` a `set_follow_paused()`).
   `look_around_while_held` asume que `camera_steer_action` coincide con `OrbitCameraRig.rotate_action`
   (`camera_rotate`).
5. Para IA, controla `NavigationMover` directamente mediante `move_to(point)`, `steer(direction)` y `stop()`,
   escuchando `arrived` y consultando `get_distance_left()`.
6. Para patrullas, añade un `Node` con `patrol_controller.gd` bajo el cuerpo junto a `NavigationMover`, traza un
   `Path3D` en el nivel por espacio transitable y asígnalo a `route`. Conéctate a `state_changed(state, previous)` y
   `blocked_long_enough(blocker)`, o consulta `get_blocker()`. Para detectar personajes que bloquean, incluye su capa
   de física en `collision_mask` del cuerpo patrullero.

Para la guía de transferencia del héroe premontado, consulta `docs/es/integration.md`; para detalles sobre los modos de
entrada y el manejo del cursor, consulta `docs/es/systems/input.md`.

## Pruebas y alcance

En el repositorio de la demo, ejecuta `tests/run_checks.gd -- movement input patrol drive` (comando en
`docs/es/testing.md`). Estas suites verifican llegada de ruta, `get_distance_left()`, aceleración, orden de pulsación
Clic izq./Clic der., `hold_ended`/`is_holding()`, `get_hold_steer()`/`hold_steer_changed` para cada tipo de pulsación
mantenida, `ClickMarker` alineado con la pendiente, dirección relativa a la cámara, estados y bloqueadores de patrulla,
inicio diferido de patrulla, reconstrucciones tras desconexión del controlador de desplazamiento y
`NavigationMoverDrive`.

`NavigationMover` calcula solo velocidad horizontal: colisión y gravedad pertenecen al cuerpo. Toma su mapa de
navegación del mundo de su cuerpo padre. `ground_mask` (capas de rayos físicos) y `navigation_layers` (regiones
transitables) son máscaras independientes. En una ruta parcial, `arrived` significa que terminó la parte alcanzable, no
que se alcanzó el punto pedido.

## Documentación

En el repositorio de la demo: `docs/es/integration.md`, `docs/es/systems/locomotion.md` y `docs/es/systems/input.md`.

---

*Esta página corresponde a Iso & Orbit 2.0.0.*
