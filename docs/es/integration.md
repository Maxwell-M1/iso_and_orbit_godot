<!-- translation of docs/en/integration.md @ f84c5c1ef50c -->
# Uso en tu proyecto

[← Índice de documentación](index.md)

> Esta es una traducción del [original en inglés](../en/integration.md). Si hay diferencias, la versión en inglés es la
> correcta.

Empieza por el héroe jugable ensamblado si quieres llevar el movimiento y la cámara de la demo a otro proyecto. Toma
addons individuales si ya tienes un controlador de personaje o solo necesitas la cámara. Todos los paquetes son clases
GDScript simples (`class_name`): no hay ningún plugin del editor que activar ni se requiere el autoload `Settings`.

| Objetivo | Empieza aquí |
|---|---|
| Héroe completo con entrada y cámara | [Transferir el héroe de la demo](#transferir-el-héroe-de-la-demo-a-tu-proyecto) y después [elegir una configuración](configurations.md) |
| Cámara orbital para un personaje existente | [Solo la cámara](#solo-la-cámara) |
| Movimiento del proyecto con tu propio modelo de personaje | [Movimiento por clic con el cuerpo listo para usar](#movimiento-por-clic-con-el-cuerpo-listo-para-usar) y después [usar tu propio modelo](systems/characters.md#usar-tu-propio-modelo-con-el-héroe-jugable) |
| Movimiento por navegación para un controlador propio o IA | [Tu propio cuerpo](#tu-propio-cuerpo) y [Dar órdenes al controlador de desplazamiento](#dar-órdenes-al-controlador-de-desplazamiento) |

Las rutas de archivo siguientes son relativas a la raíz del proyecto (junto a `project.godot`); `res://` hace referencia
a esa misma raíz dentro de Godot. Conserva las rutas de carpeta proporcionadas durante tu primera integración funcional.

## Los addons

| Addon | Clases | Requisitos |
|---|---|---|
| `orbit_camera` | `OrbitCameraRig`, `CameraArm` | Acciones de **Input Map** (Mapa de Entrada) `camera_rotate`, `camera_zoom_in`, `camera_zoom_out`; capas de física para `CameraArm` |
| `click_to_move` | `LocomotionSettings`, `GroundMotion`, `NavigationMover`, `MoverState`, `PointClickMoveInput`, `ClickMarker`, `NavigationPathView`, `PatrolController` | Un `NavigationRegion3D` horneado en el nivel (sin él, el controlador de desplazamiento recurre a movimiento en línea recta). Para entrada del jugador: cualquier `Camera3D` y las acciones `move_to_cursor`, `camera_rotate`, `move_forward`, `move_back`, `move_left`, `move_right` |
| `ground_character` | `GroundCharacter`, `CharacterDrive`, `GroundSurface`, `CharacterState`, `CharacterDriveState`, `CharacterTickComponent`, `CharacterComponentState`, `FallSettings`, `LedgeGuard`, `Stamina`, `StaminaState`, `CharacterActionInput`, `CharacterSounds`, `HandSway`, `CharacterHover`, `DampedSpring`, `CharacterAppearance`, `CharacterMonitor`, `StaminaBar` | Un `CharacterDrive` (`NavigationMoverDrive` del adaptador inferior o una fuente de movimiento propia). Para teclas: acciones `sprint` y `jump`. Para audio: tus propios archivos o `shared/audio/character/`. Para `HandSway` y `CharacterAppearance`: modelos orientados hacia −Z con un punto de agarre de mano |
| `occluded_silhouette` | `OccludedSilhouette` (con shaders y materiales) | Ninguno: funciona en cualquier modelo 3D |
| `points_of_interest` | `PointOfInterest`, `DiscoveryToast` | Cuerpo del jugador en el grupo `player` en una capa de física visible por las áreas |
| `interactables` | `Interactable`, `InteractablePointer`, `InteractableDebugView` | Capa de física dedicada (capa 5 por defecto) para volúmenes `Interactable` clicables y una `Camera3D` activa |
| `cursors` | `CursorStyle`, `CursorBinding`, `CursorController` | Solo el motor. Enlaza recursos `CursorStyle` a ranuras `Input.CursorShape` en `CursorController` |
| `ui_screens` | `UiRoot`, `UiScreen`, `FpsCounter`, `InputNames`, `ActionTexts` | Acción integrada `ui_cancel`; `toggle_settings` si se abre una ventana con tecla. El formateo de teclas lee **Input Map** (Mapa de Entrada) |
| `debug_panels` | `DebugPanel`, `DebugPanelLayout` y sus widgets, `DebugPanelStyle`, `DebugPanelDock` | Solo el motor. Un origen para cada panel: un nodo, el motor o `set_data()`; el plugin del editor solo para las vistas previas en el editor |
| `levels` | `LevelHost`, `LevelSet`, `LevelPortal`, `SpawnPoint`, `LoadingScreen` | Solo el motor. Cuerpo viajero en el grupo `player` en una capa de física visible por los portales |
| `network` | `NetSession`, `PlayerSlot`, `NetSessionSettings`, `NetReturnFile`, `NetTransport`, `ENetTransport`, `LoopbackNetwork`, `NetWorld`, `NetSpace`, `NetKinds`, `NetSchemaRegistry`, `NetSchema`, `NetProperty`, `NetStateCodec`, `NetInputSource`, `NetPredictor`, `NetOperation`, `NetEvent`, `NetConnectionOverlay` | Solo el motor. `NetSession` debe estar en el árbol de escenas (se ejecuta en ticks de física); servidor y clientes deben compartir frecuencia de ticks de física, tipos, esquemas y órdenes. Los clientes cargan y describen (`describe_space()`) los niveles anunciados por el mundo |
| `adapter_click_to_move_to_ground_character` | `NavigationMoverDrive`, `NavigationMoverDriveState` | `click_to_move` + `ground_character`: conecta `NavigationMover` con `GroundCharacter` |
| `adapter_click_to_move_to_interactables` | `ClickToInteract` | `click_to_move` + `interactables`: lleva al actor por navegación hasta los interactuables pulsados y los activa al llegar |
| `adapter_ground_character_to_network` | `GroundCharacterNetCodec`, `GroundCharacterNetInput` | `ground_character` + `network`: replica el estado de `GroundCharacter` a réplicas de red y transmite/predice la entrada del jugador |
| `adapter_levels_to_network` | `NetLevels`, `NetLevelLoad` | `levels` + `network`: expone los niveles de `LevelSet` del servidor como espacios del mundo y sincroniza las transiciones de `LevelHost` del cliente (las reglas de viaje del juego permanecen en el código del juego, p. ej. `gdscript/network/demo_travel_policy.gd`) |

Cada carpeta de addon incluye su propio `README.md`, `module.json` y `LICENSE`. Los addons independientes nunca dependen
unos de otros: solo los paquetes `adapter_<one>_to_<other>` dependen de los dos addons que figuran en su nombre. Copia
cada carpeta de addon completa: las clases internas se referencian por tipo y los archivos no usados no tienen coste.
Mantén las carpetas bajo `res://addons/iso_orbit/<addon>/` porque las escenas y materiales incluidos referencian
recursos hermanos por ruta; para reubicar un addon más adelante, muévelo desde el panel **FileSystem** (Sistema de
Archivos) para que Godot reescriba las rutas internas.

Los widgets del HUD (`StaminaBar`, `DiscoveryToast`, `FpsCounter`) buscan entradas `theme_type_variation` coincidentes
en `shared/ui/ui_theme.tres` y recurren al tema predeterminado de Godot sin él.

Los archivos específicos de la demo viven fuera de `addons/` porque ensamblan la demo:
`gdscript/settings/game_settings.gd`, `gdscript/ui/settings/` (consulta [Configuración](#configuración)),
`gdscript/ui/ui_root.tscn`, `gdscript/player/playable_hero.tscn` (consulta [El héroe jugable](#el-héroe-jugable)),
`gdscript/ui/action_prompt.tscn`, `gdscript/main.gd` y `gdscript/demo/settings_applier.gd`.

Los objetos interactivos de ejemplo son la palanca y el brasero (scripts en `gdscript/things/`, prefabs en
`shared/world/levels/world/brazier/`), los PNJ en patrulla (`gdscript/npc/`) y el bote (`gdscript/things/boat.tscn`).
Cada objeto interactivo adjunta un `Interactable` reutilizable (`addons/iso_orbit/interactables/`) que valida la
elegibilidad y emite `interacted(actor)` al confirmarse; el contenedor elige el portal o `Interactable` cercano más
próximo con mayor prioridad (con histéresis y desempate por orientación) y lo pasa a
`ActionPrompt.show_for(source, text, arguments)`, que vuelve a traducirse al cambiar de idioma y emite
`confirmed(source)` al pulsar E o hacer Clic izq. Cópialos como referencia: ningún addon depende de ellos.

## Solo la cámara

Funciona con cualquier objetivo `Node3D` y solo requiere `addons/iso_orbit/orbit_camera/`.

1. Añade un `Node3D` con `orbit_camera_rig.gd` como hermano del objetivo (no como hijo suyo).
2. Añade un `Node3D` hijo con `camera_arm.gd`, y añade una `Camera3D` hija bajo el brazo.
3. En el **Inspector** (Inspector), asigna `target` del soporte al cuerpo en movimiento y `arm` al nodo del brazo.
   Activa **Inspector → Camera3D → Current** en la cámara. Opcionalmente asigna `fade_target` del brazo a la raíz del
   modelo que debe desvanecerse de cerca (o déjalo vacío).
4. Añade las acciones de **Input Map** (Mapa de Entrada) y las capas de física de cámara desde
   [Preparación del proyecto](project-setup.md).

Mantén el soporte, el brazo, la cámara y todos sus ancestros con **Transform → Scale** en `(1, 1, 1)`, y deja la
transformación local de `Camera3D` en la identidad (`CameraArm` la dirige en tiempo de ejecución). Ajusta el encuadre
con las propiedades del soporte en lugar de escalar nodos.

Puedes omitir `CameraArm` y colocar `Camera3D` directamente bajo `OrbitCameraRig` si no necesitas colisión con
obstáculos. Como el soporte se ejecuta en `_process()` usando `target.get_global_transform_interpolated()`, activa
**Project → Project Settings → General → Physics → Common → Physics Interpolation** (Proyecto → Configuración del
Proyecto → General → Físicas → Común → Interpolación de Física) (bajo **Advanced Settings** (Ajustes Avanzados)) siempre
que el objetivo se mueva en ticks de física. Detalles: [Cámara](systems/camera.md).

## Movimiento por clic con el cuerpo listo para usar

Copia `addons/iso_orbit/click_to_move/`, `addons/iso_orbit/ground_character/` y
`addons/iso_orbit/adapter_click_to_move_to_ground_character/`.

1. Hornea un `NavigationMesh` para tu nivel: selecciona `NavigationRegion3D` en el panel **Scene** (Escena) y haz clic
   en **Bake NavigationMesh** (Procesar NavigationMesh) en la **barra de herramientas del viewport 3D**, ajustando el
   radio y la altura de escalada del agente a tu personaje (consulta
   [Capas de física y navegación](systems/world-and-navigation.md#capas-de-física-y-navegación)).
2. Crea un `CharacterBody3D` con `ground_character.gd`, un `CollisionShape3D`, un nodo `Visual` que aloje tu modelo
   orientado hacia −Z y estos hijos: `NavigationMover` (`Node` con `navigation_mover.gd`), `Drive` (`Node` con
   `navigation_mover_drive.gd`, con su propiedad `mover` apuntando a `NavigationMover`) y opcionalmente `LedgeGuard` y
   `Stamina`. Asigna `drive`, `visual`, `ledge_guard` y `stamina` en `GroundCharacter` desde el **Inspector**
   (Inspector).
3. Asigna un recurso `LocomotionSettings` a `NavigationMover.settings`, o déjalo vacío para usar los valores
   predeterminados del script.
4. Añade un `Node` con `point_click_move_input.gd` en cualquier lugar de la escena y asigna sus propiedades `mover` y
   `camera`.
5. Opcionalmente añade un `Node` con `character_action_input.gd` y asigna su propiedad `character` para esprintar y
   saltar.

`gdscript/player/player.tscn` ofrece exactamente este ensamblaje más `CharacterSounds`, `HandSway`, `CharacterHover`
(desactivado por defecto, con `player_floating_fall.tres`), `CharacterAppearance` y `OccludedSilhouette`. Instánciala y
elimina las partes que no necesites. Los errores de configuración registran advertencias al iniciar, y un `drive` o
`Drive.mover` vacío muestra una advertencia de configuración en vivo en el panel **Scene** (Escena).

## El héroe jugable

`gdscript/player/playable_hero.tscn` empaqueta el héroe completo controlado por el jugador: `Character` (`player.tscn`,
en el grupo `player`), `PointClickMoveInput`, `CharacterActionInput`, `OrbitCameraRig` + `CameraArm` + `Camera3D`,
`ClickMarker` y `NavigationPathView`, preconectados con enlaces de escena y script. Instáncialo una vez en tu escena
principal como hermano de tus niveles (nunca dentro de un nivel). Su script (`playable_hero.gd`) solo usa clases de los
addons:

- `place_at(marker, turn_camera = true)` y `teleport(place, facing = Vector3.ZERO, turn_camera = true)` cancelan la
  entrada activa del ratón, reubican al personaje sin sacudidas (`GroundCharacter.teleport()`), opcionalmente alinean la
  guiñada de la cámara y la ajustan al instante. Pasar `turn_camera = false` conserva la guiñada actual de la cámara
  (como al iniciar la demo).
- Establecer `controls_enabled = false` cancela la entrada activa del ratón y desactiva movimiento, esprint y salto,
  dejando activa la órbita de cámara y permitiendo que termine cualquier ruta por clic en curso (llama a
  `hero.mover.stop()` para frenar o a `hero.mover.halt()` para detener de inmediato). La pausa del árbol de escenas es
  independiente.
- Referencias tipadas a nodos: `character`, `mover`, `input`, `actions`, `camera_rig`, `camera_arm`, `camera`,
  `click_marker`, `path_view`, además de `sounds`, `appearance`, `hover` y `silhouette`.

Para usar tu propio modelo, duplica `playable_hero.tscn` y sustituye `Character`, o ensambla los nodos manualmente. La
única conexión de señal necesaria para el seguimiento de cámara es `PointClickMoveInput.run_requested` →
`OrbitCameraRig.end_follow_wait` (para que la espera tras orbitar termine con una nueva orden de movimiento). El resto
de conexiones muestran, alinean a la pendiente y ocultan `ClickMarker` (las conexiones originadas dentro de la escena
instanciada `Character` se hacen en `playable_hero.gd` para que guardar la escena del héroe nunca las pierda; consulta
[Conexiones hechas en la escena](architecture.md#conexiones-hechas-en-la-escena)). No conectes `hold_pending_changed` a
`set_follow_paused()` (como hacían versiones anteriores a 1.3.0). Mantén `CameraRig.sharp_turn_speed` en la mitad de
`LocomotionSettings.turn_speed` o menos (`PlayableHero` advierte al iniciar cuando no es menor que `turn_speed`).

## Transferir el héroe de la demo a tu proyecto

Usa Godot 4.7.2 o 4.8 con Jolt Physics y el renderizador Forward+ para coincidir con la configuración probada de la
demo. Verifica primero el héroe transferido en un nivel de prueba mínimo y luego sustituye tus propios modelos,
niveles y ajustes.

1. **Copia las carpetas requeridas en sus rutas originales.** Copia estas carpetas en la raíz de tu proyecto (junto a
   `project.godot`) sin renombrarlas:
   - `addons/iso_orbit/click_to_move/`, `addons/iso_orbit/ground_character/`,
     `addons/iso_orbit/adapter_click_to_move_to_ground_character/`, `addons/iso_orbit/orbit_camera/` y
     `addons/iso_orbit/occluded_silhouette/`;
   - `gdscript/player/`: la escena del héroe jugable, la escena del personaje, el script del héroe y los recursos de
     ajustes del personaje;
   - `shared/characters/`: los diez modelos de héroe, sus báculos y libros y todos los materiales de personaje
     (`materials/` y `materials/looks/`, autocontenidos y sin dependencias externas de materiales);
   - `shared/audio/character/`: sonidos de pasos, salto, aterrizaje y esprint.

   Incluye los archivos hermanos `.uid` e `.import` para que las escenas resuelvan scripts, materiales y audio tanto por
   UID como por ruta. No copies `.godot/`: tu editor regenera su caché automáticamente. Si más adelante prefieres otra
   estructura de carpetas, copia primero los archivos en sus rutas originales, abre el proyecto y muévelos desde el
   panel **FileSystem** (Sistema de Archivos) para que Godot actualice las referencias internas.

2. **Configura los ajustes del proyecto.** Abre **Project → Project Settings** (Proyecto → Configuración del Proyecto) y
   configura estos apartados (consulta [Preparación del proyecto](project-setup.md) para ver todas las asignaciones de
   acciones y capas):
   - Pestaña **Input Map** (Mapa de Entrada): añade `move_to_cursor`,
     `camera_pan`, `camera_pan_modifier`, `camera_pan_drag`, `camera_rotate`, `camera_zoom_in`,
     `camera_zoom_out`, `move_forward`, `move_back`, `move_left`, `move_right`, `sprint` y `jump` (usa eventos de tecla
     física para WASD). Cualquier acción faltante registra un error al iniciar y deja esa asignación inactiva.
   - **General → Navigation → 3D → Default Cell Height** (General → Navegación → 3D → Altura de Celda Predeterminada)
     (`navigation/3d/default_cell_height`): ponlo en `0.025` para coincidir con la altura de celda de la malla de
     navegación del paso 4. El mapa de navegación y cada `NavigationMesh` asignado a él deben usar el mismo tamaño y
     altura de celda.
   - **General → Physics → Common → Physics Interpolation** (General → Físicas → Común → Interpolación de Física)
     (`physics/common/physics_interpolation`): activa **Advanced Settings** (Ajustes Avanzados) en la esquina superior
     derecha del diálogo y marca esta opción para que la cámara siga suavemente la posición interpolada del personaje.
   - **General → Physics → 3D → Physics Engine** (General → Físicas → 3D → Motor de Física)
     (`physics/3d/physics_engine`): selecciona `Jolt Physics` (el backend probado; cambiar esta opción reinicia el
     editor).
   - **Capas de física** (opcionalmente nómbralas en **General → Layer Names → 3D Physics** (General → Nombres de las
     Capas → Física 3D)): lo que importa son los números de capa, no los nombres. `Character` está en la capa 2 y
     colisiona con las capas 1, 2 y 4; los raycasts del Clic izq. leen la capa 1; `CameraArm` colisiona con las capas
     1 y 3. Coloca suelos y muros del nivel en la capa 1, o ajusta esas máscaras en tu copia de `playable_hero.tscn`.

3. **Construye un nivel de prueba bajo `NavigationRegion3D`.** Crea una nueva escena 3D (raíz `Node3D` llamada `Game`),
   añade un hijo `NavigationRegion3D` y coloca estos hijos bajo `NavigationRegion3D`:
   - `Ground`: un `StaticBody3D` con capa de colisión 1 (**Inspector → CollisionObject3D → Collision → Layer**), un
     `CollisionShape3D` con un `BoxShape3D` de 20 × 1 × 20 m y un `MeshInstance3D` con un `BoxMesh` coincidente,
     colocado en `(0, -0.5, 0)` para que la superficie transitable quede en Y = 0.
   - `Obstacle`: un `StaticBody3D` en la capa de colisión 1 con un `BoxShape3D` y un `BoxMesh` coincidentes de
     2 × 2 × 2 m, colocado en `(0, 1, -4)` para bloquear la línea recta desde `(0, 0, 4)` hasta `(0, 0, -8)`.
   - Escalón de prueba opcional: un `StaticBody3D` en la capa 1 con una caja de 3 × 0,2 × 3 m en `(5, 0.1, 0)`.

   Añade un `DirectionalLight3D` a `Game`. Un `MeshInstance3D` por sí solo no tiene colisión física.

4. **Crea y hornea la malla de navegación.** Selecciona `NavigationRegion3D` en el panel **Scene** (Escena). En
   **Inspector → NavigationRegion3D → Navigation Mesh**, elige **New NavigationMesh**, haz clic en el nuevo recurso para
   desplegarlo y establece estas propiedades:

   | Grupo del Inspector → propiedad | Valor del nivel de prueba | Motivo |
   |---|---|---|
   | **Geometry → Parsed Geometry Type** | `Static Colliders` | Hornea la misma geometría de colisión que bloquea al cuerpo |
   | **Geometry → Collision Mask** | Capa 1 | Incluye suelo y obstáculo, excluye al héroe en la capa 2 |
   | **Agents → Radius** | `0.5 m` | Margen alrededor de la cápsula de radio 0,35 m del héroe |
   | **Agents → Height** | `1.8 m` | Al menos la altura completa de la cápsula; compruébalo frente a tu techo más bajo |
   | **Agents → Max Climb** | `0.3 m` | Coincide con `GroundCharacter.max_step_height` |
   | **Agents → Max Slope** | `40°` | Queda por debajo del límite `floor_max_angle` de 45° del cuerpo |
   | **Cells → Cell Height** / **Cell Size** | `0.025 m` / `0.25 m` | Coincide con `default_cell_height` para resolución fina de escalones |
   | **Filters → Walkable Low Height Spans** | **Activado** (`true`) | Excluye áreas de suelo con menos altura libre que **Agents → Height** |

   Verifica que `Ground` y `Obstacle` sean hijos de `NavigationRegion3D`, luego haz clic en **Bake NavigationMesh**
   (Procesar NavigationMesh) en la **barra de herramientas del viewport 3D** (arriba del editor 3D mientras
   `NavigationRegion3D` está seleccionado) y guarda la escena. Los niveles prehorneados de la demo usan una altura de
   agente de 1,75 m con **Walkable Low Height Spans** desactivado; para niveles nuevos con techos, usa la altura
   completa de 1,8 m y mantén el filtro activado. Las mallas de navegación solo planifican rutas y no sustituyen a las
   colisiones físicas: sin una ruta válida, `NavigationMover` recurre al movimiento en línea recta y no puede rodear
   muros (consulta [Capas de física y navegación](systems/world-and-navigation.md#capas-de-física-y-navegación)).

5. **Instancia el héroe y añade un marcador de aparición.** En el panel **Scene** (Escena), instancia
   `gdscript/player/playable_hero.tscn` como hermano de `NavigationRegion3D` y llámalo `Hero`. Añade un `Marker3D`
   llamado `Spawn` en `(0, 0, 4)`. Mantén **Transform → Scale** de `Hero` en `(1, 1, 1)` y confirma que
   `Hero/CameraRig/CameraArm/Camera3D` tiene activado **Inspector → Camera3D → Current**. Tu árbol mínimo de escena debe
   verse así:

   ```text
   Game (Node3D)
   ├── NavigationRegion3D
   │   ├── Ground (StaticBody3D con CollisionShape3D y MeshInstance3D)
   │   └── Obstacle (StaticBody3D con CollisionShape3D y MeshInstance3D)
   ├── Hero (instancia de playable_hero.tscn)
   ├── Spawn (Marker3D)
   └── DirectionalLight3D
   ```

   Asigna este script a `Game` y ejecuta la escena:

   ```gdscript
   extends Node3D

   @onready var hero: PlayableHero = $Hero


   func _ready() -> void:
       hero.place_at($Spawn, false)
   ```

   Pasar `false` conserva la guiñada inicial de 45° de la cámara; omítelo (o pasa `true`) para alinear la cámara detrás
   de la dirección −Z de `Spawn`. Mueve o teletransporta siempre al personaje mediante `PlayableHero.place_at()` o
   `PlayableHero.teleport()`. El nodo raíz `Hero` es un contenedor estacionario y no sigue al cuerpo; lee la posición en
   el mundo del jugador en `hero.character.global_position`.

6. **Verifica cada control antes de personalizar.** Haz Clic izq. en el suelo cerca de `(0, 0, -8)` detrás del
   obstáculo: el héroe debe rodearlo y detenerse en el punto marcado (baja la rueda del ratón para alejar el zoom si
   hace falta). Mantén Clic izq.: el héroe debe dirigirse directamente hacia el cursor y frenar al soltar. Prueba la
   órbita con Clic der., el zoom con la rueda del ratón, Clic der. + WASD, Shift y Space (Espacio). Con el
   `LocomotionSettings` suministrado, la velocidad base es 5,5 m/s, la velocidad de esprint es 8,25 m/s, la altura de
   salto es 1 m y el escalón opcional de 0,2 m se sube sin saltar. Revisa los paneles **Debugger** (Depurador)
   y **Output** (Salida) para comprobar que no faltan acciones ni recursos ni hay advertencias de configuración.

Sin el sistema de configuración de la demo, la escena del héroe copiada usa sus valores editados predeterminados: `TURN`
para ambos modos de teclas con Clic der., seguimiento de cámara y alineación de pitch/altura desactivados, flotación
desactivada, sonidos de esprint desactivados y aspecto 8 (Nigromante). Consulta [Configuraciones](configurations.md)
para rutas exactas de nodos, capas predeterminadas y preajustes de control listos para usar.

### Solución de problemas de la transferencia

| Síntoma | Comprueba primero |
|---|---|
| Falta una clase global o un recurso | Verifica que las cinco carpetas de addons y las carpetas de recursos se copiaron en sus rutas originales, y espera a que Godot termine de importar |
| El héroe cae a través del suelo | Confirma que el `StaticBody3D` del suelo tiene un `CollisionShape3D` en la capa de física 1; un `MeshInstance3D` por sí solo es solo visual |
| Clic izq. no hace nada | Comprueba `move_to_cursor` en **Input Map** (Mapa de Entrada), **Camera3D → Current**, `PlayerInput.camera` y `PointClickMoveInput.ground_mask`; comprueba que ningún `Control` visible intercepta la entrada del ratón |
| El héroe camina contra una pared en lugar de rodearla | Confirma que los colisionadores son hijos de `NavigationRegion3D`, verifica las capas de navegación de la región y de `NavigationMover`, e inspecciona la malla horneada en el viewport 3D |
| La ruta cruza un escalón que el héroe no puede subir | Iguala **Agents → Max Climb** a `GroundCharacter.max_step_height`, usa un **Cells → Cell Height** fino, vuelve a hornear y prueba con la geometría de colisión real |
| Los cambios de escena desaparecen al iniciar | Un `SettingsApplier` copiado puede sobrescribir propiedades desde `user://settings.cfg`: desactiva `use_saved_settings` o quita `SettingsApplier`, que el héroe independiente no necesita |
| La cámara gira inesperadamente tras editar el movimiento | Compara `LocomotionSettings.turn_speed` con `OrbitCameraRig.sharp_turn_speed` (mantén `sharp_turn_speed` en la mitad de `turn_speed` o menos); consulta [Ajustar sin romper la configuración](configurations.md#ajustar-sin-romper-la-configuración) |

Notas:

- Los addons y `playable_hero.gd` registran tipos globales `class_name` (`GroundCharacter`, `NavigationMover`,
  `OrbitCameraRig`, `PlayableHero` y las clases listadas en [Los addons](#los-addons)). Si tu proyecto ya define una
  clase con el mismo nombre, renombra una de las dos.
- Al cambiar `LocomotionSettings.turn_speed`, mantén `CameraRig.sharp_turn_speed` en la mitad de `turn_speed` o menos;
  de lo contrario, un giro de vuelta hacia la cámara puede clasificarse erróneamente como un giro lateral.
  `PlayableHero` registra una advertencia al iniciar si `sharp_turn_speed` no es estrictamente menor que `turn_speed`.
- No se requieren ni el autoload `Settings` ni la ventana de configuración. El HUD (`StaminaBar`, `DiscoveryToast`) no
  forma parte de `playable_hero.tscn`: la demo lo añade en `gdscript/main.tscn` (consulta la nota sobre temas en
  [Los addons](#los-addons)).
- Todos los modelos de personaje y archivos de audio tienen la licencia MIT del proyecto, junto con el código.

## Niveles

Copia `addons/iso_orbit/levels/`. Coloca un `LevelHost` en tu escena principal con tu nivel inicial como hijo suyo
(asigna `initial_level` si el host tiene varios hijos 3D), tu héroe jugable como hermano suyo y `loading_screen.tscn`.
Conecta las señales de `LevelHost` en tu script principal: desactiva controles en `level_change_started`, coloca al
héroe en `spawn` en `level_loaded(level, spawn)`, restaura los controles en `level_change_finished` y
`level_change_failed` (en caso de fallo permanece el nivel anterior y `level_change_finished` no se emite) y muestra u
oculta tu aviso de acción en `portal_entered` / `portal_exited` (`gdscript/main.gd` implementa este patrón). Cada nivel
requiere un `SpawnPoint` con `spawn_name = &"default"`; los portales son áreas `LevelPortal` que apuntan a rutas de
escenas de nivel destino.

Con tu propio cargador de niveles, toma solo `PlayableHero` y llama a `place_at()` en cuanto cargue un nivel (o llama a
`GroundCharacter.teleport()` con un héroe propio). Detalles: [Niveles](systems/levels.md).

## Tu propio cuerpo

Para mantener tu propio controlador de personaje, copia solo `addons/iso_orbit/click_to_move/`. El contrato es mínimo:

- Coloca `NavigationMover` como hijo directo de tu cuerpo (`Node3D` o `CharacterBody3D`); lee automáticamente la
  posición del cuerpo y el mapa de navegación del mundo 3D.
- Llama a `mover.compute_velocity(delta)` una vez por tick de física antes de `move_and_slide()` y aplica sus
  componentes X y Z; `NavigationMover` nunca mueve el cuerpo por sí mismo.
- Mantén la velocidad vertical (gravedad, saltos, empujes) en el script de tu propio cuerpo.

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

Añade tu propio `CollisionShape3D`, suelo, cámara y un hijo `Visual` orientado a lo largo de −Z (orienta −Z según
`mover.get_facing()` en espacio de mundo para mirar hacia el movimiento; `GroundCharacter` gestiona padres rotados y
giro visual suave automáticamente si prefieres no escribirlo tú mismo).

`LedgeGuard` es opcional (`addons/iso_orbit/ground_character/`): añádelo como hijo de tu cuerpo y llama a
`velocity = ledge_guard.constrain(velocity, delta)` antes de `move_and_slide()`. Para esprintar, pon
`mover.sprinting = true` para elevar el límite de velocidad según `LocomotionSettings.sprint_speed_multiplier`. Salto,
resistencia, escaleras, señales de estado y suavizado visual permanecen bajo tu control.

## Dar órdenes al controlador de desplazamiento

La entrada del jugador, la IA, las cinemáticas o las capas de red pueden dirigir `NavigationMover` mediante los mismos
métodos:

| Llamada | Efecto |
|---|---|
| `move_to(point)` | Sigue una ruta de navegación hasta un punto global (un punto inalcanzable puede terminar en el punto alcanzable más cercano; una ruta vacía recurre al movimiento en línea recta). Los objetivos dentro de `retarget_tolerance` (0,1 m) del destino actual evitan reconstruir la ruta |
| `steer(direction, facing = Vector3.ZERO)` | Avanza directamente en una dirección horizontal sin búsqueda de rutas hasta que llegue otra orden; pasar `facing` orienta la vista en esa dirección al moverse (desplazamiento lateral/retroceso) |
| `stop()` | Frena suavemente hasta detenerse |
| `halt()` | Detiene la velocidad horizontal de inmediato (por ejemplo, al quedar aturdido) |
| `face(direction)` | Gira de inmediato el rumbo y la orientación de un personaje parado (por ejemplo, al aparecer) |

Para reubicar todo el personaje sin picos de velocidad, llama a `GroundCharacter.teleport(position, facing)`: reinicia
de inmediato su fuente de movimiento (`CharacterDrive.reset()`, que para un `NavigationMoverDrive` es
`NavigationMover.reset()`), gira el cuerpo y el modelo y ajusta la interpolación. Cada orden de movimiento emite
`NavigationMover.command_given(command, first, second)` y se puede reproducir mediante `apply_command()` (consulta
[Control externo y repeticiones](systems/locomotion.md#control-externo-y-repeticiones)).

Señales: `destination_changed(point)`, `path_changed`, `arrived`, `destination_cancelled` (abandonado por `steer()` o
`stop()`), `command_given(command, first, second)`. Consultas: `is_moving()`, `is_steering()`, `has_destination()`,
`get_destination()`, `get_distance_left()`, `get_speed()`, `get_heading()`, `get_facing()`, `get_remaining_path()`.
Detalles: [Locomoción](systems/locomotion.md).

## Un PNJ

Instancia `gdscript/player/player.tscn` (o la escena de tu propio cuerpo con `NavigationMover` y
`NavigationMoverDrive`), elimina los nodos exclusivos del jugador `Silhouette` y `Appearance` y omite todos los nodos de
entrada: llama a `NavigationMover.move_to()` desde la IA (o adjunta `PatrolController`) y conéctate a `arrived`. Coloca
cualquier modelo de personaje de la demo bajo `Visual/Hover` como `Model`. Rotar el PNJ en el editor define su
orientación inicial; en tiempo de ejecución usa `GroundCharacter.teleport()` o `NavigationMover.face()`. Ten en cuenta
que los PNJ estáticos de los puntos de interés de la demo son objetos sólidos `StaticBody3D` y no personajes móviles
(consulta [Lugares y PNJ](systems/world-and-navigation.md#lugares-y-npcs)).

## Configuración

Los componentes del framework nunca leen `Settings`: cada uno lee sus propias propiedades exportadas. Expón opciones en
tu propio menú escribiendo propiedades cuando cambie un ajuste (`gdscript/demo/settings_applier.gd` muestra un único
`match` que asigna claves a propiedades de nodos). Para reutilizar también el sistema de configuración de la demo, copia
`gdscript/settings/game_settings.gd`, regístralo como autoload `Settings` en **Project → Project Settings → Globals →
Autoload** (Proyecto → Configuración del Proyecto → Globales → Autoload), sustituye sus claves y `DEFAULTS`, y reutiliza
los controles enlazados de `gdscript/ui/settings/` (consulta [Interfaz: Configuración](systems/ui.md#configuración)).

---

*Esta página corresponde a Iso & Orbit 2.0.1.*
