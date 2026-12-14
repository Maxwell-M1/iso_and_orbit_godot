<!-- translation of docs/en/architecture.md @ 0b0e441a349c -->
# Arquitectura

[← Índice de documentación](index.md)

> Esta es una traducción del [original en inglés](../en/architecture.md). Si hay diferencias, la versión en inglés es la
> correcta.

La escena persistente de la demo es `gdscript/main.tscn`, que alberga el nivel activo, el héroe jugable y la interfaz.
La escena principal del proyecto (`gdscript/boot.tscn`) ejecuta ese juego mediante una sesión local de un jugador cuando
están presentes `gdscript/network/` y el addon `network`, y recurre directamente a `gdscript/main.tscn` en caso
contrario. Cada responsabilidad reside en su propio nodo que lee propiedades exportadas, expone métodos y señales
tipados y se enlaza con sus vecinos mediante referencias del **Inspector** (Inspector) y conexiones de señales. Solo
unas pocas búsquedas configurables usan grupos o nombres: `DiscoveryToast` y `main.gd` descubren nodos `PointOfInterest`
por grupo, `LevelHost` descubre nodos `LevelPortal` y `SpawnPoint` por grupo, `PointOfInterest` y `LevelPortal` filtran
por el grupo `player` (`player_group`, `traveller_group`), `CharacterAppearance` localiza modelos y manos por nombres
exportados, y `CharacterSounds` recurre a su padre cuando `character` está vacío.

## La escena principal

```
Main (Node3D, main.gd)          contenedor del juego que conecta niveles, héroe e interfaz
├── Levels                      LevelHost: nivel activo intercambiado tras LoadingScreen (initial_level = World)
│   └── World                   shared/world/levels/world/world.tscn: WorldLighting, malla de navegación, lugares, PNJ, plataforma
├── Hero                        gdscript/player/playable_hero.tscn: PlayableHero
│   ├── Character               gdscript/player/player.tscn: GroundCharacter (grupo "player")
│   │   ├── CollisionShape3D    cápsula (radio 0,35 m, altura 1,8 m)
│   │   ├── Visual              rotado hacia la orientación de movimiento
│   │   │   └── Hover           CharacterHover: modo flotante visual (desactivado por defecto)
│   │   │       └── Model       aspecto activo del héroe; RightHand sostiene el báculo
│   │   ├── Silhouette          OccludedSilhouette: silueta detrás de obstáculos
│   │   ├── Appearance          CharacterAppearance: intercambiador en ejecución de Visual/Hover/Model
│   │   ├── RightHandSway       HandSway: balanceo de zancada e inercia en RightHand
│   │   ├── NavigationMover     rutas y matemática de velocidad horizontal
│   │   ├── Drive               NavigationMoverDrive: adaptador CharacterDrive sobre NavigationMover
│   │   ├── LedgeGuard          protección contra caídas y deslizamiento por bordes
│   │   ├── Stamina             reserva de recurso para esprint
│   │   └── Sounds              CharacterSounds + cinco nodos AudioStreamPlayer3D
│   ├── PlayerInput             PointClickMoveInput: Clic izq., Clic der. y Clic der. + WASD → Character/NavigationMover
│   ├── PlayerActionInput       CharacterActionInput: Shift y Space → Character
│   ├── CameraRig               OrbitCameraRig: sigue a Character, órbita con Clic der., zoom con rueda del ratón, desplazamiento
│   │   └── CameraArm           CameraArm: colisión con obstáculos, acercamiento opcional, desvanecimiento de cerca
│   │       └── Camera3D
│   ├── ClickMarker             anillo en el suelo alineado a la pendiente en el destino marcado con clic
│   └── PathView                NavigationPathView: línea de ruta de depuración opcional (oculta por defecto)
├── Hud                         DiscoveryToast, StaminaBar, ActionPrompt, Subtitles
├── DebugPanels                 DebugPanelDock: Controls (la ayuda de controles y la velocidad), FpsCounter, CharacterState,
│                               InteractablesState, los paneles de un juego en red; sigue en pantalla mientras
│                               cambia el nivel
├── ControlsHint                DemoControlsHint: las líneas de la ayuda de controles y la línea de velocidad
├── SettingsApplier             autoload Settings → propiedades de héroe/cámara/HUD (solo demo)
├── UiRoot                      DemoUiRoot (un UiRoot): pila de ventanas con pausa; ventana Configuración en F10
│   └── UpdateChecker           comprobador opcional de versiones (solo demo)
├── LoadingScreen               LoadingScreen: superposición de transición a pantalla completa
└── ImageSettings               DemoImageSettings: ajustes de imagen → iluminación del nivel activo (solo demo)
```

`player.tscn` contiene únicamente el cuerpo del personaje y los componentes de presentación; los nodos de entrada del
jugador viven en `playable_hero.tscn` para que la IA, las cinemáticas o las capas de red puedan dirigir la misma escena
de personaje. `Hero` se sitúa al lado de `Levels` y no dentro de ningún nivel, así que un cambio de nivel lo deja en su
sitio (consulta [Niveles](systems/levels.md)).

## Flujo de datos

```
Clic izq., Clic der., WASD ──► PointClickMoveInput ──move_to(point)────► NavigationMover ──► GroundMotion
                                                   ──steer(direction)──► (ruta o             (aceleración, frenado,
                                                   ──stop()────────────►  dirección)          giro: matemática pura)
                                                                               ▲
                              compute_velocity(delta) vía NavigationMoverDrive │
Shift, Space ───────────────► CharacterActionInput ──sprint_requested──► GroundCharacter ──► LedgeGuard.constrain()
                                                   ──jump()────────────►  (CharacterBody3D)  ──► move_and_slide()
                                                                                   │
        señales: state_changed, stepped, jumped, left_floor, touched_floor, landed, sprint_changed, stair_taken,
                 teleported (además de LedgeGuard.constraining_changed)
                                                                                   ▼
                                   CharacterSounds, HandSway, CharacterHover, CharacterMonitor, HUD, animaciones

Clic central o C + Clic izq., Clic der., rueda del ratón ──► OrbitCameraRig ──► CameraArm ──► Camera3D
                               (sigue la transformación interpolada del objetivo, órbita, zoom, seguimiento opcional)

LevelPortal ──traveller_entered──► LevelHost ──portal_entered──► main.gd ──► ActionPrompt
     ▲                                  │                                       │ E o Clic izq.
     └───────────── travel() ───────────┼─────────── main.gd ◄── confirmed ─────┘
                                        ▼
    change_level(): pausa, LoadingScreen, carga en hilo, cambio ──level_loaded──► main.gd ──► PlayableHero.place_at()
```

La entrada nunca toca el cuerpo directamente: envía órdenes a `NavigationMover`. El controlador de desplazamiento nunca
mueve el cuerpo: devuelve velocidad horizontal a través de `CharacterDrive`. `GroundCharacter` solo conoce su
`CharacterDrive` (no `NavigationMover`), y `OrbitCameraRig` y `PointClickMoveInput` no tienen dependencia directa entre
sí.

`OrbitCameraRig` controla la captura del ratón y el desplazamiento. Al empezar el gesto, `PlayableHero` recibe
`pan_gesture_changed`, cancela el clic pendiente, quita el resaltado y pide a `CursorController` que muestre el
cursor donde se pulsó. La escena principal define `cursor_controller_path` y usa `pan_changed` para actualizar el
botón de centrado. Ambos módulos funcionan por separado.

## Un tick de física

1. `PatrolController` se ejecuta primero (`process_physics_priority = -2`) para que las órdenes de patrulla de los PNJ
   se apliquen en el mismo tick.
2. `CharacterActionInput` se ejecuta a continuación (`process_physics_priority = -1`), enviando `sprint_requested` y
   `jump()` a `GroundCharacter` sin un tick adicional de retraso.
3. `GroundCharacter.simulate(delta)` (llamado desde `_physics_process()` en modo `AUTOMATIC`):
   1. Evalúa la elegibilidad del esprint (solicitado, permitido, en movimiento, no agotado) y consume `Stamina`.
   2. Llama a `drive.compute_velocity(delta)` (`NavigationMoverDrive` → `NavigationMover`) para obtener la velocidad
      horizontal X/Z.
   3. Ejecuta cualquier salto en búfer si está en el suelo o dentro del margen tras dejar un borde (coyote time).
   4. Aplica gravedad en el aire (`gravity_scale` al subir; `get_fall_settings()` activo al descender).
   5. Ejecuta `LedgeGuard.constrain()` salvo que esté saltando y calcula `get_local_acceleration()` a partir de la
      velocidad dirigida.
   6. Ejecuta `move_and_slide()` con subida de escalón antes y bajada después (`max_step_height`).
   7. Emite `left_floor`, `touched_floor`, `landed`, `stair_taken` y `stepped`, rota `Visual` hacia `drive.get_facing()`
      y emite `state_changed` si el estado cambió.
   8. Avanza las entradas `CharacterTickComponent` registradas (incluida la elevación/asentamiento de `CharacterHover`)
      para que las repeticiones de rollback sigan siendo deterministas.
4. `HandSway` y `CharacterHover` se ejecutan después del cuerpo (`process_physics_priority = 1`), actualizando
   desplazamientos visuales y resortes a partir del nuevo estado del cuerpo.

En `SimulationMode.MANUAL`, una repetición externa o un predictor de red llama directamente a `simulate(delta)` (una vez
por tick o varias veces en un mismo tick durante un rollback). En `SimulationMode.REPLICA`, código externo alimenta
instantáneas mediante `show_state()`.

`PointClickMoveInput._physics_process()` resuelve la prioridad de órdenes en un único lugar (mantener Clic izq. activo
primero; en caso contrario Clic der. + WASD) y emite `move_to()`, `steer()` o `stop()` a `NavigationMover`.

En cada fotograma renderizado (`_process()`), `OrbitCameraRig` (`process_priority = 0`) se sitúa en la transformación
interpolada del objetivo y actualiza `CameraArm`, seguido por `PointClickMoveInput` (`process_priority = 1`), que ajusta
el punto de mira del cursor oculto una vez asentada la cámara.

## Componentes

Los paquetes reutilizables viven en `addons/iso_orbit/`, una carpeta independiente por addon; cada script usa la forma
snake_case de su `class_name` (por ejemplo, `OrbitCameraRig` → `addons/iso_orbit/orbit_camera/orbit_camera_rig.gd`).

| Addon | Clase | Responsabilidad |
|---|---|---|
| `orbit_camera` | `OrbitCameraRig` (`Node3D`) | Sigue cualquier objetivo `Node3D`, órbita con Clic der. (`rotating_changed`), zoom con rueda del ratón, seguimiento suave opcional, desplazamiento (`pan_gesture_changed`) |
| | `CameraArm` (`Node3D`) | Posiciona `Camera3D`, evita atravesar geometría, acercamiento opcional por oclusión, desvanecimiento de cerca (`get_fade()`) |
| `click_to_move` | `LocomotionSettings` (`Resource`) | Velocidad, aceleración, frenado, velocidad de giro, multiplicadores de esprint/retroceso (compartible entre personajes) |
| | `GroundMotion` (`RefCounted`) | Cinemática sin nodos: dirección y distancia restante → velocidad horizontal |
| | `NavigationMover` (`Node`) | Búsqueda de rutas (`move_to()`, `get_distance_left()`), dirección directa (`steer()`), frenado (`stop()`/`halt()`); nunca mueve el cuerpo |
| | `MoverState` (`RefCounted`) | Instantánea mutable por tick del controlador de desplazamiento, incluida la ruta, para repeticiones y red |
| | `PointClickMoveInput` (`Node`) | Clic izq., Clic der. y Clic der. + WASD → órdenes del controlador de desplazamiento; ocultación de cursor, seguimiento de mira, `hold_started`/`hold_ended`/`is_holding()`, `get_hold_steer()`/`hold_steer_changed` |
| | `ClickMarker` (`Node3D`) | Anillo en el suelo (`click_marker.tscn`) compatible con alineación a la pendiente (`show_at(point, normal)`) |
| | `NavigationPathView` (`Node3D`) | Renderiza la ruta de navegación restante del controlador de desplazamiento |
| | `PatrolController` (`Node`) | Dirige a un personaje por una ruta `Path3D` del nivel, informando `state_changed`, `get_blocker()`, `cycle_completed` y `blocked_long_enough` |
| `ground_character` | `GroundCharacter` (`CharacterBody3D`) | Gravedad, salto, esprint, escaleras, `move_and_slide()`, giro visual, señales/consultas de estado, consultas de superficie/normal/ángulo del suelo |
| | `GroundSurface` (`RefCounted`) | Impacto de rayo en suelo transitable (`position`, `height`, `normal`, `collider`, `get_slope_angle()`) |
| | `CharacterDrive` (`Node`, abstracta) | Contrato que suministra velocidad horizontal, orientación y órdenes a `GroundCharacter` |
| | `CharacterState`, `CharacterDriveState`, `StaminaState` (`RefCounted`) | Instantáneas serializables para repetición de rollback y replicación en red |
| | `CharacterTickComponent`, `CharacterComponentState` | Estado auxiliar sincronizado por tick (usado por `CharacterHover`) |
| | `FallSettings` (`Resource`) | Escala de gravedad descendente, velocidad terminal y tiempo de frenado (compartible entre personajes) |
| | `LedgeGuard` (`Node`) | Prevención de caídas y deslizamiento por bordes con `constraining_changed`, `is_constraining()` y `reset()` |
| | `Stamina` (`Node`) | Reserva de resistencia desacoplada con retardo de recuperación y umbral de agotamiento |
| | `CharacterActionInput` (`Node`) | Shift y Space (Espacio) → `GroundCharacter.sprint_requested` y `jump()` |
| | `CharacterSounds` (`Node3D`) | Audio 3D espacial impulsado por señales de `GroundCharacter` |
| | `HandSway` (`Node`) | Balanceo de zancada e inercia de resorte para objetos en mano |
| | `CharacterHover` (`Node3D`) | Flotación visual sobre el suelo, deslizamiento suave por escaleras, balanceo, inclinación del modelo, supresión de pasos y anulación opcional de caída |
| | `DampedSpring` (`RefCounted`) | Resorte amortiguado con subpasos compartido por `HandSway` y `CharacterHover` |
| | `CharacterMonitor` (`Label`) | Superposición de texto en vivo con consultas del personaje e historial de eventos (admite cambio de `character` en ejecución y réplicas de red) |
| | `CharacterAppearance` (`Node`) | Intercambia escenas de modelo de personaje en tiempo de ejecución |
| | `StaminaBar` (`ProgressBar`) | Barra de resistencia del HUD (`stamina_bar.tscn`) |
| `occluded_silhouette` | `OccludedSilhouette` (`Node`) | Silueta plana basada en stencil, contorno de equipo y superposición de borde tras obstáculos |
| `points_of_interest` | `PointOfInterest` (`Area3D`) | Zona de descubrimiento que emite `discovered(title)` la primera vez que entra el jugador |
| | `DiscoveryToast` (`Label`) | Aviso temporizado "Lugar descubierto: …" (`discovery_toast.tscn`) |
| `interactables` | `Interactable` (`Area3D`) | Volumen clicable al pasar el cursor en su propia capa, `can_interact()` / `get_refusal_reason()` unificados, `pick_nearby()`, `approach_point`, `track_proximity` opcional y resaltado no destructivo con `material_overlay` |
| | `InteractablePointer` (`Node`) | Raycasts de cámara limitados por fotogramas, orden por `priority`, oclusión por muros (`occluder_mask`), supresión por interfaz/cursor, restauración de forma de cursor y `get_debug_facts()` |
| | `InteractableDebugView` (`Node3D`) | Superposición 3D opcional de volúmenes de clic, puntos de acercamiento y alcances cuando `visible` es `true` |
| `cursors` | `CursorStyle`, `CursorBinding` (`Resource`) | Definiciones reutilizables de cursores por hardware estáticos/animados (`frames`, `fps`, `hotspot`, `base_size`, `loop`) y enlaces tipados de formas |
| | `CursorController` (`Node`) | Horneado de cursores por hardware adaptado al DPI (16–256 px), actualización en vivo de `cursor_scale` y avance de animación de la forma activa, cursor fijo (`pin_cursor()`) |
| `ui_screens` | `UiRoot` (`CanvasLayer`) | Pila de ventanas que gestiona Esc/F10, propiedad de pausa, visibilidad del cursor y foco |
| | `UiScreen` (`Control`) | Clase base de ventana (`initial_focus`, `close_requested`) |
| | `FpsCounter` (`Label`) | Indicador de FPS en vivo (`fps_counter.tscn`) |
| | `InputNames` (`RefCounted`) | Formatea tokens `{action}` a partir de las asignaciones activas de **Input Map** (Mapa de Entrada) |
| | `ActionTexts` (`Node`) | Rellena y actualiza tokens de teclas en controles de interfaz al iniciar y al cambiar de idioma |
| `debug_panels` | `DebugPanel` (`Control`) | Lee un nodo, el motor o `set_data()` cada `refresh_seconds` y dibuja su diseño, manteniendo su tamaño mientras cambian los valores |
| | `DebugPanelLayout` y sus widgets (`Resource`) | Secciones de filas, recuadros de color, barras, gráficas, tablas y registros; la ruta `path` de cada celda en los datos |
| | `DebugPanelStyle` (`Resource`) | Tamaños de texto en píxeles de la pantalla, fuente y colores; `default_style.tres`, compartido por todos los paneles |
| | `DebugPanelDock` (`Container`) | Coloca los paneles en sus esquinas sin que se tapen unos a otros |
| `levels` | `LevelHost` (`Node3D`) | Transiciones de nivel en hilo tras `LoadingScreen` con sincronización de navegación y calentamiento |
| | `LevelSet` (`Node`) | Contenedor de servidor multinivel que aísla cada nivel en su propio mundo 3D en `SubViewport` |
| | `LevelPortal` (`Area3D`) | Activador de viaje que admite avisos de confirmación o `auto_travel` instantáneo |
| | `SpawnPoint` (`Marker3D`) | Marcador de llegada con nombre y colocación multijugador sin colisiones (`find_free_place()`) |
| | `LoadingScreen` (`CanvasLayer`) | Fondo desenfocado, título del destino, barra de progreso y consejos de control localizados (`loading_screen.tscn`) |
| `network` | `NetSession`, `PlayerSlot`, `NetSessionSettings`, `NetReturnFile`, `NetConnectionOverlay` | Ciclo de vida de sesión cliente/servidor autoritativa, reconexión, plazos, coordinación de pausa y aviso de conexión |
| | `NetTransport`, `NetHost`, `ENetTransport`, `LoopbackNetwork` | Abstracción de transporte de paquetes: UDP real con ENet o red loopback en el mismo proceso (in-process loopback) determinista con inyección de fallos |
| | `NetWorld`, `NetSpace`, `NetOperation` | Registro de objetos en red, espacios, propiedad, mutaciones en fase de aplicación y trabajo asíncrono cancelable |
| | `NetKinds`, `NetSchemaRegistry`, `NetSchema`, `NetProperty`, `NetStateCodec`, `NetInputSource` | Catálogo de instanciación dinámica, esquemas de escena, replicación de propiedades, códecs personalizados y flujos de entrada por tick |
| | `NetServerStream`, `NetClientStream`, `NetClock`, `NetPredictor` | Transmisión de instantáneas, gestión de interés/presupuesto, interpolación/extrapolación y predicción en cliente |
| `adapter_click_to_move_to_ground_character` | `NavigationMoverDrive` (`Node`) | Conecta `NavigationMover` con `GroundCharacter` |
| `adapter_click_to_move_to_interactables` | `ClickToInteract` (`Node`) | Intercepta los Clic izq. en objetos interactuables (`PointClickMoveInput.click_filter`), camina mediante `NavigationMover` e invoca `interact_action` o `Interactable.interact()` al llegar |
| `adapter_ground_character_to_network` | `GroundCharacterNetCodec`, `GroundCharacterNetInput` (`Resource`) | Replica `GroundCharacter` a réplicas de red y transmite/predice la entrada del propietario |
| `adapter_levels_to_network` | `NetLevels` (`Node`), `NetLevelLoad` (`RefCounted`) | Conecta `LevelSet` del servidor y `LevelHost` del cliente con `NetSession` |

Los addons independientes tienen cero dependencias entre addons; solo los paquetes `adapter_<one>_to_<other>` dependen
de los dos addons nombrados en su carpeta. Consulta [Uso en tu proyecto](integration.md) para ver los requisitos por
addon.

La demo bajo `gdscript/` ensambla estos paquetes:

| Archivo | Responsabilidad |
|---|---|
| `boot.tscn`, `boot.gd` | `DemoBoot` (escena principal): lanza un jugador sobre `network/net_host.tscn` local si está disponible, o `main.tscn` en caso contrario (sin dependencia estática de clases de red) |
| `main.tscn`, `main.gd` | Contenedor persistente del juego que conecta `LevelHost`, `PlayableHero`, `ActionPrompt`, `Interactable`, `CursorController`, `SubtitleDisplay` y `LoadingScreen`. `use_action` es el único lugar donde una activación se convierte en acción (vacío: el héroe llama a `Interactable.interact()` de inmediato), y `places_hero = false` deja la colocación del héroe a otra parte, como el servidor de red |
| `player/player.tscn`, `player_locomotion.tres` | Ensamblaje reutilizable del cuerpo de personaje y `LocomotionSettings` predeterminado |
| `player/playable_hero.tscn`, `.gd` | `PlayableHero`: personaje + entrada + cámara + marcador de clic alineado a pendiente + vista previa de ruta + `InteractablePointer` / `ClickToInteract` / `InteractableDebugView` |
| `ui/action_prompt.tscn`, `.gd` | `ActionPrompt`: aviso compartido para portales y objetos `Interactable` |
| `demo/hero_dissolve.tscn`, `.gd` | `DemoHeroDissolve`: el héroe que toma un portal se disuelve en luz empezando por los pies, entre chispas que ascienden, mediante parámetros de instancia del shader del personaje |
| `things/` | Los scripts de la palanca y el brasero (sus prefabs están en `shared/world/levels/world/brazier/`), la escena del velero y `DemoBoatSailing`, que hace avanzar el barco en ticks de física |
| `ui/subtitle_display.tscn`, `.gd` | `SubtitleDisplay`: subtítulos de diálogo de personajes en la parte inferior de la pantalla |
| `npc/patrol_actor.tscn`, `.gd`, `knight_patrol.tscn`, `island_patrol.tscn` | `PatrolActor`: PNJ en patrulla con vista previa de modelo/nombre y giro de cabeza/cuerpo hacia quien lo bloquea (`state_changed` + `get_blocker()`) |
| `network/demo_travel_policy.gd` | `DemoTravelPolicy`: las reglas de viaje de la demo sobre `NetLevels`: la orden del portal y el aviso solo al juego del jugador cuando un viaje deja a su personaje en su nivel (`STAYS_ON_LEVEL`: rechazado, anulado o dentro del mismo nivel), el viaje en solitario o en grupo (`travel_together`), dónde aparecen los recién llegados y cuándo se descarga un nivel sin jugadores |
| `network/demo_use_policy.gd` | `DemoUsePolicy`: un cliente pide al servidor activar un `Interactable` (a través de `use_action` de `main.gd`), y el servidor lo valida y activa con el personaje de ese jugador; el juego de un jugador nunca activa sus propios interactuables en réplicas de red |
| `network/demo_lost_badges.gd`, `lost_badge.tscn` | `DemoLostBadges`: en cada cliente, una insignia sobre cada objeto de un jugador cuya conexión ha perdido el servidor, leída de la tabla de jugadores; de cerca se desvanece con `CameraArm.get_fade()` |
| `network/demo_net_game.gd` | `DemoNetGame`: lo que comparten servidor y clientes: tipo de héroe con las elecciones del jugador, esquemas de palanca/brasero/bote/patrulla (incluido `look_offset` de patrulla), versión y opciones del lanzador |
| `network/net_launcher.tscn`, `.gd` | `DemoNetLauncher`: pantalla de inicio de la demo en red: prueba local, unirse, alojar, servidor en esta ventana y retorno tras un cierre inesperado |
| `network/net_host.tscn`, `.gd` | `DemoNetHost`: un servidor y el cliente de su jugador en un mismo proceso sobre un transporte en memoria; los demás se unen por ENet salvo en el juego de un jugador (`single`); el cliente pide la pausa a su servidor |
| `network/net_server.tscn`, `.gd` | `DemoNetServer`: servidor dedicado con los niveles, las políticas y las frases de las patrullas enviadas como eventos; se ejecuta sin ventana con `--headless` |
| `network/net_client.tscn`, `.gd` | `DemoNetClient`: un cliente: `main.tscn` sin su nivel integrado, más sesión, políticas, superposición de conexión, insignias, pilares de luz, línea de estado y observación por Tab (que sincroniza `CameraArm.fade_target` y `CharacterMonitor.character`); dentro de un anfitrión pide la pausa a su servidor (`pause_session`) |
| `network/travel_effect.tscn`, `.gd` | `DemoTravelEffect`: el pilar de luz donde aparece o desaparece un jugador |
| `demo/controls_hint.gd`, `hint_line.gd` | `DemoControlsHint`: la ayuda de controles y la velocidad + distancia restante de ruta como datos para un panel de depuración; `DemoHintLine`: una de sus líneas |
| `demo/settings_applier.gd`, `image_settings_applier.gd` | Código puente de la demo que asigna claves de `Settings` a propiedades de nodos (`SettingsApplier`) y a la iluminación del nivel (`DemoImageSettings`) |
| `settings/game_settings.gd`, `ui/ui_root.tscn`, `ui/settings/*` | Autoload `Settings`, `DemoUiRoot` (ventana de configuración, comprobación opcional de actualizaciones) y controles autoenlazados |

## Conexiones hechas en la escena

Las referencias de nodos son propiedades exportadas definidas en `main.tscn`, `playable_hero.tscn` y `player.tscn`.
Conexiones de señales en `PlayableHero`:

| Señal | Conectada a | Efecto |
|---|---|---|
| `PlayerInput.destination_picked(point)` | `PlayableHero._on_destination_picked` (en `playable_hero.gd`) | Consulta `character.get_ground_surface(point, 0.5, 1.0)` y llama a `ClickMarker.show_at(point, normal)` para que el anillo quede plano sobre pendientes |
| `PlayerInput.hold_started` | `ClickMarker.fade_out` (en `playable_hero.tscn`) | Desvanece el marcador de clic cuando mantener Clic izq. sustituye una ruta por clic |
| `Character/NavigationMover.arrived` | `ClickMarker.fade_out` (en `playable_hero.gd`) | Desvanece el marcador al llegar |
| `Character/NavigationMover.destination_cancelled` | `ClickMarker.fade_out` (en `playable_hero.gd`) | Desvanece el marcador cuando se cancela una ruta |
| `PlayerInput.run_requested` | `CameraRig.end_follow_wait` (en `playable_hero.tscn`) | Termina la espera de cámara tras orbitar cuando empieza una nueva orden de movimiento |

Las conexiones originadas dentro de la escena instanciada `player.tscn` (`NavigationMover`) se hacen en
`playable_hero.gd` porque guardar una escena en Godot no conserva las conexiones creadas en el editor que salen desde el
interior de una instancia de escena anidada. `main.gd` conecta `LevelHost`, `Interactable`, `ActionPrompt` y
`SubtitleDisplay` en código (consulta [La escena principal](systems/levels.md#la-escena-principal)).

## Configuración

`Settings` (`GameSettings`) almacena las preferencias y emite `changed(key, value)`, aplicando directamente las opciones
de motor, viewport y renderizador. `gdscript/demo/settings_applier.gd` asigna claves de personaje, movimiento,
entrada, cámara y HUD a los nodos de la escena, y `gdscript/demo/image_settings_applier.gd` (`DemoImageSettings`)
aplica preajustes de iluminación, ajustes de imagen y las preferencias gráficas del lado del nivel (sombras del sol,
intensidad de SSAO, SSR, SSIL, niebla volumétrica) al entorno y al sol del nivel activo. `DemoUiRoot` lee la
comprobación opcional de actualizaciones, y los controles de la ventana de configuración se enlazan a sus claves. Los
addons reutilizables nunca dependen de `Settings` (consulta [Configuración](settings.md)).

## Por qué está diseñado así

- **Un único nodo mueve el cuerpo (`GroundCharacter`):** las fuentes de movimiento devuelven velocidad horizontal sin
  llamar a `move_and_slide()`, de modo que gravedad, saltos, restricciones de borde y empujes se combinan en un solo
  lugar.
- **Cinemática sin nodos (`GroundMotion`):** matemática pura muy fácil de probar de forma unitaria o portar a C#.
- **Personaje independiente de la entrada:** los controles del jugador viven en `playable_hero.tscn`, lo que permite que
  IA, patrullas, cinemáticas o reproducción en red reutilicen `player.tscn` sin cambios.
- **Héroe fuera de los niveles:** `PlayableHero` es hermano de `LevelHost`, preservando resistencia, aspecto y estado de
  cámara entre cambios de nivel sin duplicación por nivel.
- **Simulación determinista y réplicas de red:** llamadores externos pueden avanzar `GroundCharacter` con `simulate()`,
  capturar/restaurar/reproducir mediante `CharacterState` o dirigir personajes remotos con `REPLICA` + `show_state()`.
- **Cámara hermana independiente de los FPS:** `OrbitCameraRig` se actualiza en `_process()` desde la transformación
  interpolada del objetivo con resortes con subpasos, manteniéndose suave a cualquier frecuencia de pantalla.
- **Vistas previas del editor no destructivas:** los scripts `@tool` validan configuraciones y previsualizan estado de
  ejecución en vivo en el editor sin escribir ruido de vista previa en archivos `.tscn` guardados.
- **Configuración desacoplada:** los componentes solo leen propiedades exportadas, manteniendo cada addon autocontenido.
- **Interfaz basada en contenedores:** las ventanas usan contenedores de Godot, variantes de tema, tokens de acción de
  **Input Map** (Mapa de Entrada), restauración adecuada del foco y seguimiento propio de pausa.

## Carpetas

| Carpeta | Contenido |
|---|---|
| `addons/iso_orbit/` | Addons reutilizables independientes y paquetes `adapter_*` |
| `gdscript/` | Demo en GDScript: escenas de arranque/contenedor, héroe, patrullas, objetos interactivos, configuración, HUD y demo en red |
| `shared/` | Contenido compartido de la demo pensado para GDScript y una futura demo en C#: niveles, objetos sólidos, personajes, shaders, texturas, audio y tema de interfaz (consulta [shared/README.es.md](../../shared/README.es.md)) |
| `l10n/` | Traducciones de interfaz (`.po`) |
| `tests/` | Suites de verificación headless y en el editor (consulta [Pruebas](testing.md)) |
| `docs/` | Documentación multilingüe |

Quedan tres acoplamientos temporales de GDScript dentro de `shared/` (scripts `PointOfInterest`/`SpawnPoint`/
`LevelPortal` en niveles, patrullas de la demo de `gdscript/npc/` y objetos de `gdscript/things/` usados por los
niveles y prefabs de la demo, y `WorldLighting`/`shader_includes.gd`/scripts de objetos sólidos); consulta
[Problemas conocidos](known-issues.md#archivos-del-proyecto).

---

*Esta página corresponde a Iso & Orbit 2.0.0.*
