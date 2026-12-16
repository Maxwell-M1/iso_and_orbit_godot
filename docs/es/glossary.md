<!-- translation of docs/en/glossary.md @ bcb22f4629d4 -->
# Glosario

[← Índice de documentación](index.md)

> Esta es una traducción del [original en inglés](../en/glossary.md). Si hay diferencias, la versión en inglés es la
> correcta.

Términos tal como se usan en esta documentación y en el código. Los botones del ratón se abrevian en todo momento como
en la interfaz del juego: **Clic izq.** (botón izquierdo del ratón) y **Clic der.** (botón derecho del ratón).

| Término | Significado |
|---|---|
| **Acercamiento** | Modo opcional de `CameraArm` (`pull_in_on_occlusion`) que mueve la cámara por delante de los obstáculos que tapan al objetivo |
| **Adaptador** | Un addon llamado `adapter_<one>_to_<other>` que conecta dos addons independientes transformando la salida de uno en la entrada del otro, de modo que ninguno dependa del otro. Por ejemplo, `adapter_click_to_move_to_ground_character` permite que un `NavigationMover` dirija a un `GroundCharacter` |
| **Advertencia de configuración** | Icono de aviso junto a un nodo en el panel **Scene** (Escena) cuando la configuración está incompleta o no es válida (como una referencia de nodo faltante, un padre incorrecto o una acción faltante en **Input Map** (Mapa de Entrada)). Los componentes vuelven a comprobar automáticamente y borran la advertencia en cuanto se corrige |
| **Agotado** | Estado tras llegar `Stamina` a `0`: el esprint permanece bloqueado hasta que la resistencia se recupera hasta `recover_ratio` (30% por defecto) |
| **Ajustes de caída** | `FallSettings`: escala de gravedad descendente, velocidad máxima de caída y tiempo de frenado aplicados tras el ápice de un salto o al dejar un borde. El ascenso del salto no se ve afectado |
| **Altura de escalón** | Altura máxima de escalón que se sube y se baja sin saltar ni despegar del suelo: 0,3 m (`GroundCharacter.max_step_height`) |
| **Aspecto** | Consulta **Aspecto del héroe** |
| **Aspecto del héroe** | Uno de los diez modelos seleccionables del personaje del jugador, conmutados por índice basado en 1 mediante `CharacterAppearance` |
| **Aviso de acción** | `ActionPrompt`: la indicación de tecla y etiqueta traducida en la parte inferior de la pantalla para el área u objeto utilizable junto al que está el héroe (como "Teletransporte: …" en una plataforma o "Accionar la palanca" junto a una palanca); cuando varios se superponen, el de mayor prioridad y, entre iguales, el más cercano. Pulsar E (`interact`) o hacer Clic izq. en el aviso confirma solo esa acción; salir de él muestra el siguiente |
| **Brazo** | `CameraArm`: nodo hijo de `OrbitCameraRig` que posiciona `Camera3D` a lo largo de +Z local, se acorta para evitar geometría cercana y opcionalmente desvanece al objetivo de cerca |
| **Búfer de salto** | Ventana de margen antes de aterrizar durante la cual una pulsación de `jump()` queda en cola y se dispara al tocar el suelo (0,12 s por defecto) |
| **Calentamiento** | Fotogramas adicionales renderizados detrás de `LoadingScreen` tras cargar un nivel para que se compilen los shaders y se estabilice la física (`LevelHost.warmup_frames`, 3 por defecto) |
| **Ciclo de marcha** | Ciclo de caminar/correr de dos pasos normalizado en `[0, 1)` (`GroundCharacter.get_gait_cycle()`), impulsado por distancia recorrida sobre el suelo en lugar de tiempo |
| **Clic** | Pulsación de Clic izq. soltada antes de que expire `hold_delay`. El personaje corre por una ruta de navegación hasta el punto del suelo muestreado al pulsar |
| **Clic der.** | Botón derecho del ratón |
| **Clic izq.** | Botón izquierdo del ratón |
| **Conjunto de niveles** | `LevelSet`: varios niveles cargados simultáneamente, cada uno dentro de su propio mundo 3D en `SubViewport`, usado por un servidor de red cuando los jugadores ocupan niveles distintos |
| **Contenedor (shell)** | Escena persistente de nivel superior del juego (`gdscript/main.tscn` con `main.gd`) que alberga `LevelHost`, `PlayableHero`, `UiRoot` y `LoadingScreen` |
| **Controlador de desplazamiento** | `NavigationMover`: convierte órdenes (`move_to`, `steer`, `stop`, `halt`, `face`) en velocidad horizontal en cada tick de física sin mover el cuerpo por sí mismo |
| **Cuerpo solo de cámara** | Cuerpo físico en la capa 3 (`camera`): bloquea `CameraArm` sin afectar al Clic izq., al horneado de la malla de navegación ni al movimiento del personaje |
| **Dimensiones** | `StaticProp.dimensions`: tamaño de un objeto sólido en metros a lo largo de sus ejes locales, redimensionando malla y colisión juntas. `0` en un eje conserva el tamaño original de sus partes hijas |
| **Dirección directa** | Movimiento directo en una dirección sin búsqueda de rutas (`NavigationMover.steer()`), usado por defecto al mantener Clic izq. |
| **Esprint (sprint)** | Correr más rápido (×1,5 por defecto) mientras se mantiene o alterna Shift, consumiendo `Stamina` |
| **Estado del personaje** | Estado de locomoción de alto nivel (`GroundCharacter.State`): `IDLE`, `RUNNING`, `SPRINTING`, `JUMPING` o `FALLING` (leído con `get_state()`, notificado mediante `state_changed`) |
| **Flotación** | Modo visual flotante (`CharacterHover`): eleva el modelo sobre el suelo y se desliza sobre escaleras mientras el cuerpo de colisión camina con normalidad. Por defecto suprime pasos y aplica ajustes de caída más lentos |
| **Fuente de movimiento** | `CharacterDrive` (`GroundCharacter.drive`, en inglés drive): el componente que proporciona la velocidad horizontal y la orientación en cada tick de física. `NavigationMoverDrive` es la fuente de movimiento integrada que envuelve a `NavigationMover` |
| **Giro brusco** | Cambio de dirección más rápido que `OrbitCameraRig.sharp_turn_speed` (360°/s por defecto), como dar media vuelta: el seguimiento automático de cámara ignora los ángulos intermedios y retoma la nueva dirección |
| **Giro en el sitio** | Cambio de dirección instantáneo desde parado cuando la velocidad está por debajo de `LocomotionSettings.pivot_speed` (1 m/s por defecto) |
| **Guiñada (yaw)** | Rotación horizontal de la cámara alrededor del eje vertical del mundo (+Y) |
| **Héroe jugable** | `PlayableHero` (`gdscript/player/playable_hero.tscn`): prefab completo de héroe controlado por el jugador que combina `Character`, nodos de entrada, `OrbitCameraRig`, `CameraArm`, `Camera3D`, `ClickMarker` y `NavigationPathView` |
| **Host de niveles** | `LevelHost`: nodo que gestiona el nivel activo e intercambia niveles tras una pantalla de carga mientras el héroe jugable y la interfaz permanecen fuera del nivel |
| **Inclinación vertical (pitch)** | Ángulo vertical de vista de la cámara. Se almacena como radianes negativos en código (mirando hacia abajo) y se muestra como grados positivos de "Inclinación hacia abajo" en la ventana de configuración de la demo |
| **Interpolación de física** | Renderizado suave de los cuerpos físicos entre ticks de física a la frecuencia de fotogramas de la pantalla (`physics/common/physics_interpolation`) |
| **Lateral** | Modo de teclas Clic der. + WASD (`KeysMode.SIDESTEP`): el personaje mantiene su orientación hacia el frente de la cámara al moverse de lado o hacia atrás |
| **Límites** | Capa de física 4 (`bounds`): muros invisibles en los bordes del nivel. Los personajes colisionan con ellos, mientras que los raycasts del Clic izq. y `CameraArm` los atraviesan |
| **Lugar** | `PointOfInterest`: área de activación que muestra una notificación de descubrimiento ("Lugar descubierto: …") la primera vez que el jugador entra en ella |
| **Malla de navegación** | `NavigationMesh` transitable horneada a partir de los colisionadores del nivel en la capa de física 1 (más la capa 4 de límites cuando esté configurada) y almacenada en cada escena de nivel |
| **Mantener** | Pulsación de Clic izq. mantenida más tiempo que `hold_delay`, haciendo que el personaje siga al cursor (o la vista de la cámara cuando se combina con Clic der.) |
| **Mantener la mira** | Mover el cursor oculto junto con el mundo mientras se mantiene Clic izq. y la cámara gira, manteniendo la mira sobre el mismo punto del suelo (`keep_aim_on_camera_turn`) |
| **Marcador** | `ClickMarker`: anillo mostrado en el suelo en un destino marcado con clic, alineado opcionalmente con la normal de la superficie |
| **Margen tras dejar un borde (coyote time)** | Ventana de margen tras salir caminando de un borde durante la cual `jump()` sigue funcionando (0,1 s por defecto) |
| **Mezcla** | `GroundCharacter.get_locomotion_blend()`: velocidad normalizada para mezcla de animaciones 1D: `0` quieto, `1` corriendo, `2` en sprint |
| **Mirar alrededor** | Pulsar Clic der. cuando una pulsación mantenida con Clic izq. ya está dirigiendo hacia el cursor: Clic der. orbita la cámara mientras el personaje conserva el rumbo (`look_around_while_held`). Pulsar Clic der. primero (o ambos dentro de `hold_delay`) dirige según la vista de la cámara en su lugar |
| **Modo de giro** | Modo de teclas Clic der. + WASD (`KeysMode.TURN`): el personaje gira para mirar en su dirección de movimiento |
| **Modo de simulación** | `GroundCharacter.SimulationMode` que elige quién avanza el tick de física: el propio personaje (`AUTOMATIC`), un llamador externo mediante `simulate()` (`MANUAL`) o reproducción de instantáneas para una réplica de red (`REPLICA`) |
| **Nivel inicial** | Nivel inicial colocado bajo `LevelHost` y nombrado en `initial_level`: `shared/world/levels/world/world.tscn` (llamado Valle Verde en la demo) |
| **Objeto sólido** | Objeto sólido de nivel con una raíz `StaticProp`: se mueve desde su raíz y se redimensiona de forma uniforme mediante `dimensions` |
| **Orden** | Intención discreta enviada a un personaje por la entrada del jugador, la IA o un script: `jump()`, además de las órdenes de la fuente de movimiento activa (`move_to`, `steer`, `stop`, `halt`, `face`). Se emite mediante `GroundCharacter.command_given` con un nombre y hasta dos vectores, y se reproduce mediante `apply_command()` |
| **Orientación** | Dirección hacia la que mira el modelo del personaje, independiente de la dirección de movimiento al desplazarse de lado o retroceder (`NavigationMover.get_facing()`) |
| **Pantalla de carga** | `LoadingScreen`: superposición a pantalla completa mostrada durante transiciones de nivel, con el último fotograma desenfocado, título del destino, barra de progreso y consejos de control |
| **Patrulla** | Personaje autónomo que sigue una ruta `Path3D`, espera entre ciclos y se detiene cuando se le bloquea el paso (`PatrolController`) |
| **Portal** | `LevelPortal`: área que lleva a otro nivel; las plataformas de teletransporte de la demo son portales |
| **Protección de bordes** | `LedgeGuard`: detiene a un personaje ante caídas más profundas que `max_drop` (0,5 m por defecto) o desliza el movimiento en ángulo a lo largo del borde |
| **Punto de aparición** | `SpawnPoint`: marcador de llegada con nombre en un nivel; todos los niveles proporcionan un punto de aparición `default` |
| **Radio de agente** | Margen horizontal que mantiene la malla de navegación horneada alrededor de los obstáculos: 0,5 m (más ancho que la cápsula de colisión de 0,35 m del personaje) para que las rutas se mantengan despejadas en las esquinas |
| **Repetición** | Volver a ejecutar órdenes grabadas desde una instantánea `CharacterState` restaurada dentro de un único tick de física con señales diferidas (`restore_state()`, `set_replaying()`, `notify_replayed()`) |
| **Réplica de red** | Personaje en modo `GroundCharacter.SimulationMode.REPLICA` dirigido por instantáneas externas (`show_state()`) en lugar de física local, como un jugador remoto o un PNJ simulado en servidor en un cliente. Informa las mismas señales y consultas de presentación que un personaje simulado |
| **Resistencia** | Recurso de esprint (`Stamina`): se consume al esprintar y se recupera tras `recovery_delay` |
| **Retardo de pulsación mantenida** | Umbral que distingue un Clic izq. de mantener Clic izq.: 0,2 s (`PointClickMoveInput.hold_delay`) |
| **Rumbo** | Dirección horizontal de desplazamiento (`NavigationMover.get_heading()`) |
| **Ruta** | Curva `Path3D` en un nivel seguida por `PatrolController` |
| **Seguimiento** | Alineación automática de la cámara mientras el objetivo corre (`follow_movement`, `follow_pitch`, `follow_zoom`), cada una en su propio resorte suave. Puede esperar tras una órbita manual con Clic der. hasta que el objetivo se detenga o inicie una nueva orden de movimiento (`follow_wait_after_rotate`) |
| **Silueta** | Contorno plano dibujado donde los obstáculos tapan al personaje (`OccludedSilhouette`) |
| **Subtítulos** | Diálogo temporizado de personajes mostrado con el nombre del hablante en la parte inferior de la pantalla (`SubtitleDisplay`) |
| **Superficie del suelo** | `GroundSurface`: impacto de suelo transitable devuelto por `GroundCharacter.get_ground_surface()`, que contiene `position`, `height`, `normal`, `collider` en espacio de mundo y `get_slope_angle()` |
| **Teletransporte** | Reubicación instantánea sin desenfoque de movimiento, picos de aceleración ni arrastre de cámara (`GroundCharacter.teleport()`, `PlayableHero.teleport()`) |
| **Tick** | Un paso de física (`_physics_process`); 60 ticks por segundo por defecto (`physics/common/physics_ticks_per_second`) |
| **Viajero** | Cuerpo con permiso para activar un `LevelPortal`: cualquier nodo en `traveller_group` (`player` por defecto, comprobado mediante `LevelPortal.is_traveller()`) |
| **Vista previa en el editor** | Configuración de tiempo de ejecución visualizada directamente en el editor de Godot: vista inicial de la cámara, modelo y nombre de patrulla, título del letrero de portal y tamaño de `StaticProp`. Las vistas previas nunca se guardan en los archivos `.tscn` |
| **Zoom** | Valor normalizado de `0` (más cerca) a `1` (más lejos) que controla conjuntamente la longitud del brazo de cámara y el pitch base |

---

*Esta página corresponde a Iso & Orbit 2.0.1.*
