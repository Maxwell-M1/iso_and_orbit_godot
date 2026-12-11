<!-- translation of docs/en/systems/levels.md @ 5d4d04d0212f -->
# Niveles

[← Índice de documentación](../index.md)

> Esta es una traducción del [original en inglés](../../en/systems/levels.md).
> Si hay diferencias, la versión en inglés es la correcta.

Cómo se gestionan e intercambian los niveles: `LevelHost` y `LoadingScreen`, `LevelPortal` y `SpawnPoint`, `LevelSet`
para servidores multinivel, `PlayableHero` y los tres niveles de la demo. El paquete reutilizable es
`addons/iso_orbit/levels/`; `PlayableHero`, `ActionPrompt` y la escena principal del juego (`gdscript/main.tscn`) son
archivos de la demo ensamblados a partir de los addons.

## La escena principal

`gdscript/main.tscn` es la escena persistente que permanece cargada entre cambios de nivel. El nivel activo vive bajo
`LevelHost`, mientras el héroe y la interfaz permanecen como hermanos de `LevelHost` para que los niveles se
intercambien a su alrededor.

| Nodo | Clase | Responsabilidad |
|---|---|---|
| `Levels` | `LevelHost` | Aloja el nivel activo y realiza las transiciones (`initial_level` nombra el nivel inicial) |
| `Levels/World` | — | Nivel inicial (`shared/world/levels/world/world.tscn`), instanciado en el editor |
| `Hero` | `PlayableHero` | Personaje del jugador con entrada, cámara, marcador de clic y vista previa de ruta |
| `Hud/ActionPrompt` | `ActionPrompt` | Aviso de acción compartido para plataformas de teletransporte y objetos usables |
| `Hud/Subtitles` | `SubtitleDisplay` | Subtítulos temporizados de diálogo de personajes |
| `LoadingScreen` | `LoadingScreen` | Pantalla superpuesta de transición mostrada mientras cargan los niveles |

`gdscript/main.gd` los conecta entre sí:

| Señal | Acción de la escena principal |
|---|---|
| `LevelHost.portal_entered(portal)` | Muestra el aviso de acción para `portal` (salvo que `auto_travel` sea `true`). Al solaparse varias ofertas, elige primero la de mayor `priority` y luego la de menor distancia horizontal |
| `LevelHost.portal_exited(portal)` | Oculta ese aviso; si el héroe sigue dentro de otro portal o `Interactable`, restaura su aviso |
| `ActionPrompt.confirmed(source)` | Verifica que el héroe aún pueda interactuar con `source` y llama a `portal.travel()` o activa `Interactable` |
| `LevelHost.level_change_started` | Oculta el aviso de acción, los subtítulos y el HUD; desactiva los controles del héroe |
| `LevelHost.level_loaded(level, spawn)` | Restaura los estados de `PointOfInterest` ya descubiertos, conecta los diálogos de personajes del nivel a `SubtitleDisplay`, coloca al héroe en `spawn` con la cámara detrás y restaura la visibilidad del HUD detrás de la pantalla de carga |
| `LevelHost.level_change_finished` | Reactiva los controles del héroe |
| `LevelHost.level_change_failed` | Restaura el HUD, reactiva los controles del héroe y restaura cualquier aviso de portal activo en el nivel sin cambios |

Al iniciar, la escena principal coloca al héroe en el punto de aparición `default` del nivel inicial conservando el
`OrbitCameraRig.start_yaw` inicial de la cámara; llegar mediante un portal alinea la cámara detrás de la orientación −Z
del punto de aparición. Los lugares descubiertos se registran por sesión según la ruta de nivel y la ruta de nodo:
volver a cargar un nivel los marca con `PointOfInterest.mark_discovered()` para no anunciarlos dos veces (un sistema de
guardado puede conservar la misma lista).

La instancia de `Hero` persiste entre cambios de nivel, conservando su resistencia, su aspecto elegido y su estado de
flotado. El teletransporte limpia el movimiento activo y reinicia el seguimiento de cámara; las preferencias guardadas
permanecen en el autoload `Settings`.

Los portales y los nodos `Interactable` con seguimiento de proximidad (`addons/iso_orbit/interactables/`) comparten un
único aviso activo en la escena principal. Cuando varias ofertas se solapan, la escena principal elige primero la de
mayor `priority` y en segundo lugar la de menor distancia horizontal (con histéresis y un ligero desempate por
orientación), actualizándose en vivo al moverse el héroe y resaltando opcionalmente el objeto elegido. Una sola
pulsación de E o un Clic izq. en el aviso confirma únicamente la oferta activa. Un cambio de nivel oculta el aviso, una
transición exitosa vacía la lista y una transición fallida restaura cualquier aviso válido en el nivel actual.

## Un cambio de nivel

Cuando el jugador está sobre una plataforma de teletransporte y pulsa E o hace Clic izq. en el aviso de acción:

1. `portal.travel()` solicita la transición. `LevelHost` valida la ruta de escena destino, encola una carga en hilo en
   segundo plano y vuelve de inmediato. La transición comienza en diferido (fuera de la llamada de física, donde los
   nodos no pueden salir del árbol) emitiendo `level_change_started`.
2. Salvo que ya esté pausado o que `pause_game` sea `false`, el anfitrión pausa el árbol de escenas (liberando la
   captura del cursor de la cámara y restaurando cualquier cursor oculto).
3. `LoadingScreen` captura el siguiente fotograma renderizado (tras ocultarse el HUD), lo desenfoca y oscurece, aparece
   gradualmente en 0.35 s, lo acerca suavemente un 6%, muestra el título del destino y un consejo de control, y empieza
   a llenar la barra de progreso.
4. `ResourceLoader.load_threaded_request()` carga el nivel en segundo plano (progreso 0–85%), luego lo instancia (90%)
   y emite `level_built(level)`. Una transición retenida (`held = true`) se pausa aquí hasta llamar a
   `release_change()`.
5. Se emite `level_leaving(old_level)`, el nivel anterior desconecta sus portales y sale del árbol para liberarse, el
   nuevo nivel entra en el árbol, conecta sus portales y se emite `level_loaded(new_level, spawn)` para que la escena
   principal coloque al héroe. Si algo despausó el juego durante la carga, el anfitrión vuelve a pausar para el
   intercambio.
6. Aún pausado, el anfitrión espera hasta `navigation_timeout` (tiempo real) a que cada `NavigationRegion3D` del nivel
   nuevo se registre en `NavigationServer3D` (95%). Como el servidor de navegación sincroniza en pausa, las rutas están
   listas en el primer fotograma activo.
7. El anfitrión libera su pausa y renderiza `warmup_frames` fotogramas detrás de la pantalla de carga para que se
   compilen shaders y el héroe se asiente en el suelo.
8. Una vez transcurrido `min_loading_time` desde el inicio, la barra llega al 100%, la pantalla de carga se desvanece y
   se emite `level_change_finished(level)`.

`LevelHost` avanza esta máquina de estados sobre `SceneTree.process_frame` sin corrutinas, por lo que pausar el árbol
nunca atasca sus propios pasos de transición.

Propiedades de `LevelHost`:

| Propiedad | Por defecto | Significado |
|---|---|---|
| `initial_level` | — (`World` en la demo) | Nivel hijo activo al inicio (primer hijo `Node3D` si está vacío; muestra una advertencia de configuración en el panel **Scene** (Escena) si está vacío con varios hijos 3D) |
| `loading_screen` | — (`LoadingScreen` en la demo) | Pantalla superpuesta `LoadingScreen` opcional; si está vacía, los cambios ocurren a la vista |
| `min_loading_time` | 0.6 s | Duración mínima en tiempo real que la pantalla de carga permanece visible (evita parpadeos molestos en cargas rápidas) |
| `warmup_frames` | `3` | Fotogramas renderizados detrás de la pantalla de carga tras despausar para compilar shaders y asentar la física |
| `navigation_timeout` | 2 s | Espera máxima en tiempo real para que todas las regiones de navegación nuevas se sincronicen (`0` omite la espera) |
| `pause_game` | `true` | Pausa el árbol durante las transiciones; ponlo en `false` en clientes multijugador que deben seguir avanzando |
| `portals_change_level` | `true` | Llama automáticamente a `change_level()` cuando un portal emite `travel_requested`; ponlo en `false` para gestionar `portal_travel_requested` en el código del juego |

Señales y métodos de `LevelHost`:

| Miembro | Significado |
|---|---|
| `level_change_started(path)` | Transición iniciada; el nivel anterior sigue activo |
| `level_built(level)` | Nuevo nivel instanciado fuera del árbol; las transiciones retenidas esperan aquí hasta `release_change()` |
| `level_leaving(level)` | El nivel anterior está saliendo del árbol y se liberará al final del fotograma |
| `level_loaded(level, spawn)` | El nivel nuevo está en el árbol; mueve el personaje a `spawn` mientras la pantalla de carga aún cubre la vista |
| `level_change_finished(level)` | Transición completa y pantalla de carga desvanecida |
| `level_change_failed(path, error)` | Transición fallida (`ERR_CANT_OPEN` por error de carga o `ERR_INVALID_DATA` si la raíz no es un `Node3D`); el nivel actual sigue activo. Se emite en lugar de `level_change_finished` |
| `level_change_cancelled(path)` | Transición cancelada mediante `cancel_change()`; el nivel anterior permanece antes de `level_leaving`, el nuevo después. Se emite en lugar de `level_change_finished` |
| `portal_entered(portal)`, `portal_exited(portal)` | Un viajero entró o salió de un portal del nivel activo |
| `portal_travel_requested(portal)` | Un portal solicitó viaje (gestionado automáticamente cuando `portals_change_level` es `true`) |
| `change_level(path, spawn_name = &"default", title = "", held = false)` | Valida `path` e inicia una transición (`held = true` pausa en `level_built` hasta `release_change()`) |
| `release_change()` | Reanuda una transición retenida: desde `level_built` en el fotograma siguiente, o sin detenerse allí si aún no ha llegado (devuelve `ERR_DOES_NOT_EXIST` si no hay ninguna retenida) |
| `cancel_change()` | Cancela una transición activa en cualquier paso (devuelve `ERR_DOES_NOT_EXIST` si no hay ninguna en curso) |
| `get_current_level()` | Nodo del nivel activo, o `null` antes de la inicialización |
| `is_changing()` | `true` desde un `change_level()` aceptado hasta finalizar, fallar o cancelarse |
| `find_spawn_point(spawn_name = &"default", level = null)` | Busca un punto de aparición por nombre (consulta [Puntos de aparición](#puntos-de-aparición)) |

El nivel inicial (`initial_level`) no emite `level_loaded`; inicialízalo en `_ready()` con `get_current_level()` y
`find_spawn_point()`, como hace `gdscript/main.gd`.

Las solicitudes realizadas mientras `is_changing()` es `true` devuelven `ERR_BUSY`. `change_level()` valida las rutas
de inmediato, devolviendo `ERR_FILE_NOT_FOUND` para archivos inexistentes o `ERR_INVALID_PARAMETER` para rutas que no
son escenas. Las cargas fallidas registran un error, liberan la pausa del anfitrión, desvanecen la pantalla de inmediato
sin esperar `min_loading_time`, recogen la entrada fallida del cargador para que los reintentos carguen de cero y
emiten `level_change_failed`.

Una transición retenida (`held = true`) se pausa en `level_built` con el nivel anterior activo detrás de la pantalla de
carga hasta llamar a `release_change()` —usado por un cliente de red hasta que el servidor le ha enviado el nivel.
Llamar a `cancel_change()` aborta en cualquier fase: antes de `level_leaving`, el nivel construido se libera y queda el
anterior; después de `level_leaving`, queda el nivel nuevo y las esperas restantes terminan de inmediato (una
cancelación solicitada durante el intercambio se dispara justo tras `level_loaded`). El anfitrión libera su pausa,
empieza a desvanecer la pantalla y emite `level_change_cancelled` (un nuevo `change_level()` llamado dentro de ese
manejador recupera la pantalla desde su desvanecimiento actual, conservando su imagen).

`LevelHost` solo libera una pausa que creó él mismo. Evita abrir menús que gestionan pausa (`UiRoot`) hasta
`level_change_finished` (en la demo, `LoadingScreen` bloquea F10 mientras está activa). Retirar `LevelHost` del árbol a
mitad de transición cancela la transición, desconecta cualquier espera de navegación pendiente, libera su pausa y cierra
la pantalla de carga que abrió (incluso si la pantalla sobrevive como hermana, sin afectar a un propietario posterior).
Una pantalla personalizada sigue recibiendo su `close()` público mientras su `open()` sobrescrito está esperando, y
nunca dos veces. Volver a añadir un anfitrión retenido permite nuevas solicitudes, y las solicitudes encoladas antes de
entrar al árbol arrancan al entrar (salir de nuevo las cancela). Una carga en segundo plano cancelada sigue teniendo
dueño hasta que se recoge, y pedir de nuevo el mismo archivo la reutiliza. Liberar `LevelHost` (también al cerrar)
espera a que termine cualquier carga en hilo activa para que Godot nunca deje recursos pendientes filtrados al salir.

Si una `LoadingScreen` opcional sale del árbol o se libera a mitad de transición, `LevelHost` continúa y completa la
transición sin ella. La temporización de `LoadingScreen` y `min_loading_time` usan tiempo real de reloj sin depender de
`Engine.time_scale`. Ten en cuenta que `warmup_frames` oculta el trabajo habitual de shaders del primer fotograma, no
todos los tirones de carga diferida de recursos: perfila las transiciones con tu contenido y renderizador reales.

## Portales

`LevelPortal` es un `Area3D` (plataforma, puerta o borde de mapa). Dale un `CollisionShape3D` y una `collision_mask`
que vea la capa del viajero (capa 2, `characters`); el portal no necesita capa de colisión propia. `LevelHost` rastrea
todos los portales del nivel activo, incluidos los añadidos dinámicamente en tiempo de ejecución. Mover un portal a
otro nivel transfiere sus suscripciones, y quitar un portal ocupado emite `portal_exited` para limpiar cualquier aviso
de acción activo. Si un manejador de señal mueve el portal durante `travel_requested`, su anfitrión anterior omite el
cambio automático de nivel.

| Propiedad | Por defecto | Significado |
|---|---|---|
| `target_level` | — | Ruta de escena (`res://` o `uid://`) del nivel destino; se guarda como ruta en vez de `PackedScene` para permitir enlaces cíclicos entre niveles |
| `target_spawn` | `default` | `SpawnPoint.spawn_name` de destino |
| `title` | — | Nombre visible del destino mostrado en el aviso de acción, la pantalla de carga y el letrero opcional (traducido donde se muestra) |
| `title_label` | — | `Label3D` opcional sobre el portal; se rellena automáticamente en juego y se previsualiza en el editor sin modificar el texto guardado de la escena |
| `traveller_group` | `player` | Grupo autorizado para usar este portal (comprobado mediante `is_traveller(body)` en local y en servidores de red, así que los personajes de los jugadores deben pertenecer a él) |
| `auto_travel` | `false` | Dispara el viaje al instante al entrar sin mostrar aviso de acción |

Configuraciones habituales:

- **Plataforma con confirmación (por defecto en la demo):** `auto_travel = false`. Emite
  `traveller_entered`/`traveller_exited` (reenviadas como `LevelHost.portal_entered`/`portal_exited`); la escena
  principal muestra "E Teletransporte: <lugar>" (funciona incluso manteniendo Shift); al confirmar, disuelve al héroe
  (`DemoHeroDissolve`, alrededor de un segundo, con los controles desactivados) y después llama a `portal.travel()`.
  Un viaje que no lleva al héroe a otro nivel lo devuelve entero: el anfitrión rechaza el cambio o, en red, el
  servidor envía `DemoTravelPolicy.STAYS_ON_LEVEL` (el viaje se rechaza o se anula, o lleva a un lugar del mismo
  nivel). Si ningún cambio empieza dentro de `travel_answer_wait` (20 s; la respuesta del servidor puede perderse con la
  conexión), el héroe vuelve por sí solo; un cambio que falla o se anula devuelve la interfaz, los controles y el aviso
  de acción.
- **Puerta instantánea / borde de mapa:** `auto_travel = true`. Llama a `travel()` de inmediato al entrar sin aviso de
  acción.
- **Sin pantalla de carga:** Deja vacío `LevelHost.loading_screen` para cambiar de nivel directamente tras la carga en
  segundo plano.
- **Transición por script:** Llama directamente a `LevelHost.change_level(path, spawn_name, title)` desde cinemáticas o
  menús.

Tanto `travel()` como `auto_travel` emiten `travel_requested(portal)`. `has_traveller()` indica si algún viajero está
dentro del portal, y `has_body(body)` realiza una prueba inmediata de solapamiento de forma en la posición física
actual de `body` —evitando el retraso de un tick de `Area3D.get_overlapping_bodies()` para que los servidores de red
puedan validar solicitudes en el tick de llegada (devuelve `false` entre mundos 3D distintos de `LevelSet`, máscaras de
colisión incompatibles o monitorización desactivada). `is_traveller(body)` comprueba la pertenencia a
`traveller_group`. Todo `LevelPortal` se une al grupo `level_portals`.

Coloca los nodos `SpawnPoint` de destino junto a las plataformas en lugar de dentro de las formas activadoras de su
`Area3D`, para que los personajes recién llegados no disparen de inmediato un aviso de vuelta o un bucle de
`auto_travel`.

## Puntos de aparición

`SpawnPoint` es un `Marker3D` con un `spawn_name` (`default` por defecto). Los personajes aparecen en su origen mirando
a lo largo de su eje frontal −Z (opuesto a la flecha azul +Z del gizmo 3D); `get_facing()` devuelve ese vector unitario
horizontal. Coloca cada `SpawnPoint` a ras del suelo para que los pies apoyen en tierra. Todo `SpawnPoint` se une al
grupo `spawn_points`.

`LevelHost.find_spawn_point(name, level)` devuelve el `SpawnPoint` coincidente en `level` (o en el nivel actual si se
omite), recurriendo a `default` o `null` (durante un cambio de nivel, un punto ausente registra una advertencia y
recurre a la raíz). Cada nivel debe definir un punto de aparición `default`; ten en cuenta que la búsqueda compara
`spawn_name`, no el nombre del nodo (en la demo, `Start` y `Arrival` tienen ambos `spawn_name = &"default"`). Si varios
puntos comparten un `spawn_name`, gana el primero en orden del árbol de escenas. `SpawnPoint.find(level, name)` realiza
la misma búsqueda sin `LevelHost`.

Cuando varios personajes aparecen en un mismo marcador (como jugadores en multijugador),
`find_free_place(body, ignored = [])` devuelve el punto despejado más cercano en una cuadrícula espaciada `spacing` (1.5
m) —primero el centro del marcador, luego alternando derecha/izquierda y después filas detrás. Un punto candidato es
válido cuando las formas de colisión activas de `body` no tocan geometría ni personajes en colisión (excluyendo
`ignored`), hay suelo sólido no personaje debajo y —si `keep_out_of_areas` es `true`— ningún `Area3D` en monitorización
cuya máscara coincida con la capa del cuerpo se solapa con él (evitando aparecer dentro de portales, áreas de
proximidad o áreas de descubrimiento). Los puntos devueltos quedan reservados hasta el siguiente paso de física para
que apariciones simultáneas nunca se apilen una sobre otra (las reservas son por mundo 3D y respetan todas las
transformaciones de colisión de `body`). El cuerpo no necesita estar todavía en el árbol. La búsqueda usa la orientación
del cuerpo en el mundo (su propia base si no está en el árbol); si la colocación rota el cuerpo, llama a
`find_free_place_with_basis(body, body_basis, ignored = [])` con su base global prevista. Si no hay hueco libre,
`find_free_place()` recurre al origen del marcador y registra una advertencia.

Para buscar alrededor de una transformación arbitraria (por ejemplo, hacer aparecer a un jugador que se une junto al
anfitrión), llama a `SpawnPoint.find_free_place_around(near, origin, body, body_basis)` (opcionales `ignored = []`,
`spacing = 1.5`, `keep_out_of_areas = true`). Busca en el mundo de `near`, con filas a lo largo del eje x de
`origin` y detrás de él a lo largo de su eje z, comparte las mismas reservas por mundo y devuelve un vector `NAN` si no
existe ningún hueco libre.

## Varios niveles a la vez

Un servidor multijugador que aloja jugadores en distintos niveles usa `LevelSet`
(`addons/iso_orbit/levels/level_set.gd`), colocando cada nivel dentro de un `SubViewport` sin renderizado con
`own_world_3d = true` para que física, mapas de navegación e iluminación permanezcan aislados por nivel.

| Miembro | Significado |
|---|---|
| `initial_level` | Ruta de escena cargada de inmediato cuando `LevelSet` entra al árbol (opcional) |
| `add_level(path)` | Carga un nivel de forma asíncrona (`OK`, `ERR_ALREADY_EXISTS`, `ERR_BUSY`, `ERR_FILE_NOT_FOUND`, `ERR_INVALID_PARAMETER`) |
| `level_made(level)` | Instanciado antes de entrar en su mundo (incluido `initial_level`); los servidores de red registran aquí los objetos del espacio antes de `_ready()` |
| `level_added(level)`, `level_add_failed(path, error)` | Nivel añadido a su mundo, o fallido (`ERR_CANT_OPEN` / `ERR_INVALID_DATA`) |
| `remove_level(level)` | Descarga un nivel junto con su mundo aislado |
| `level_leaving(level)` | Emitida justo antes de que `remove_level()` retire los nodos del nivel del árbol |
| `get_level(path)`, `get_levels()`, `is_loading(path)` | Busca niveles cargados por ruta, lista todos los cargados en orden de inserción o consulta cargas pendientes |
| `get_level_of(node)` | Devuelve el nivel propietario del mundo de `node`, o `null` |
| `get_container(level)`, `move_into(node, level, at)` | Devuelve el contenedor hermano para entidades dinámicas (como jugadores) en ese mundo, y mueve `node` allí con transformación global `at` antes de entrar al árbol para que la física nunca vea su posición del mundo previo |
| `find_spawn_point(level, name)` | Busca un `SpawnPoint` por nombre en `level` |

Los personajes trasladados siguen funcionando en su nuevo mundo porque `NavigationMover` y las consultas físicas
siempre leen su `World3D` actual. Saca a los jugadores de un nivel antes de llamar a `remove_level()`.
`LevelSet.file_of(path)` convierte rutas `uid://` y relativas a la ruta canónica del archivo de escena. Liberar
`LevelSet` espera cualquier carga en segundo plano activa para evitar fugas del cargador al salir.

En multijugador, `adapter_levels_to_network` conecta `LevelSet` (servidor) y `LevelHost` (cliente) con `NetSession`
(consulta [README de adapter_levels_to_network](../../../addons/iso_orbit/adapter_levels_to_network/README.es.md)).

## La pantalla de carga

`LoadingScreen` es un `CanvasLayer` en la capa 20 (por encima de las ventanas de `UiRoot`) que se ejecuta en pausa.
Mientras está abierta, bloquea la entrada del juego —incluidos Clic izq. y F10— salvo para controles
superpuestos permitidos explícitamente.

`open(title)` y `close()` arrancan de forma asíncrona y vuelven de inmediato. Dos fotogramas tras `open()` (una vez
oculto el HUD), `LoadingScreen` captura la textura del viewport, aparece gradualmente, establece `is_covering()` en
`true` y emite `covered`. `close()` completa la barra, desvanece la pantalla, establece `is_open()` en `false` y emite
`gone`. La última llamada a `open()` o `close()` decide adónde va la pantalla, desde donde esté: volver a abrir mientras
se desvanece reutiliza la imagen capturada, y cerrar antes de la captura sale de inmediato sin capturar ningún
fotograma. Salir del árbol termina la operación de la pantalla.

| Propiedad | Por defecto | Significado |
|---|---|---|
| `tips` | vacío (6 consejos en `gdscript/main.tscn`) | Cadenas traducidas mostradas en orden aleatorio y formateadas mediante `tip_format` |
| `tip_format` | vacío (`InputNames.format` en `gdscript/main.gd`) | `Callable` opcional que sustituye marcadores de tecla `{action}` (consulta [Nombres de teclas en textos](ui.md#nombres-de-teclas-en-textos)) |
| `tip_time` | 6 s | Tiempo en pantalla de cada consejo (con 0.25 s de salida / 0.25 s de entrada entre consejos) |
| `fade_time` | 0.35 s | Duración de aparición y desvanecimiento de la pantalla |
| `zoom` | `0.06` | Fracción sutil de acercamiento del fondo durante la carga |
| `zoom_time` | 12 s | Duración del acercamiento del fondo |

El fotograma capturado se reduce 8× y se sombrea con `loading_background.gdshader` (desenfoque, oscurecimiento,
viñeteado); en ejecuciones headless o minimizadas sin fotograma, se muestra un fondo oscuro sólido. La barra de
progreso avanza de forma monótona.

El estilo visual viene de `loading_screen_theme.tres` (variaciones `LoadingTitle`, `LoadingBar`, `LoadingTip`). Para
personalizar la disposición, duplica `loading_screen.tscn` conservando `Root` (`Control`) y los nodos de nombre único
`%Background` (`TextureRect`), `%Title` (`Label`), `%Tip` (`Label`) y `%Bar` (`ProgressBar`). Las subclases pueden
sobrescribir `open()`, `set_progress()` y `close()` respetando `is_covering()` e `is_open()`. Consultas:
`is_covering()` (la pantalla cubre el juego y no se está cerrando), `is_open()` (la pantalla está arriba, llegando o
yéndose), `get_shown_progress()` (`0`–`1`), `get_tip()` y `refresh()` (vuelve a traducir y
formatear el consejo activo sin reiniciar su temporizador; la demo se une a `ActionTexts.GROUP`).

Para mantener interactivos paneles críticos durante la carga (como un diálogo de desconexión), llama a
`let_input_through(control)`: los eventos del ratón sobre el control, y los demás eventos mientras el foco está dentro
de él, llegan a la interfaz; `stop_letting_through(control)` lo termina. Esos eventos también llegan a `_input()` de los
nodos anteriores en el árbol (la demo desactiva los controles del héroe durante un cambio de nivel); lo que la interfaz
deja sin gestionar, la pantalla lo consume en sus manejadores de atajos y de entrada no gestionada. Mantén
`LoadingScreen` después de los nodos de juego en el árbol de escenas (como en `main.tscn`) para que esa entrada no caiga
al nivel. Un botón del ratón pulsado sobre el control recibe su liberación incluso fuera de él, así que el control
nunca se queda pulsado.

## El héroe jugable

`gdscript/player/playable_hero.tscn` empaqueta al héroe completo del jugador: `Character` (`player.tscn`, grupo
`player`), `PointClickMoveInput`, `CharacterActionInput`, `OrbitCameraRig` + `CameraArm` + `Camera3D`, `ClickMarker` y
`NavigationPathView`, preconectados por escena y script (`playable_hero.gd` también alinea `ClickMarker` a la pendiente
del suelo pulsado con `GroundCharacter.get_ground_surface()` y `ClickMarker.show_at(point, normal)`). Como los nodos de
entrada viven aquí y no dentro de `player.tscn`, la IA puede conducir `player.tscn` directamente.

`PlayableHero` (`playable_hero.gd`) expone referencias tipadas a nodos (`character`, `mover`, `input`, `actions`,
`camera_rig`, `camera_arm`, `camera`, `click_marker`, `path_view`, además de `sounds`, `appearance`, `hover`,
`silhouette`) y tres controles de alto nivel:

| Miembro | Efecto |
|---|---|
| `teleport(place, facing = Vector3.ZERO, turn_camera = true)` | Cancela la entrada activa del ratón (`PointClickMoveInput.cancel()`), teletransporta `character` de inmediato (`GroundCharacter.teleport()`), alinea el giro horizontal de cámara a `facing` cuando `turn_camera` es `true`, ajusta la cámara al instante y reinicia el historial de seguimiento. Dejar `facing` en `Vector3.ZERO` conserva la orientación actual del personaje y la cámara |
| `place_at(marker, turn_camera = true)` | Llama a `teleport()` hacia `marker.global_position` mirando a lo largo del eje −Z de `marker` |
| `controls_enabled` | En `false`: cancela la entrada activa del ratón, limpia la solicitud de esprint y pausa los nodos de entrada dejando activa la órbita de cámara (una ruta de clic para moverse ya activa continúa salvo que también llames a `mover.stop()` o `teleport()`). En `true`: restaura el procesamiento de entrada |

Nunca muevas el nodo raíz `PlayableHero` en ejecución: `Character` se mueve dentro de él y la cámara sigue a
`Character`. `PlayableHero` funciona sin `LevelHost`: llama a `place_at()` cuando termine tu propio cargador de
niveles.

## Los niveles de la demo

**Valle Verde** (`shared/world/levels/world/world.tscn`; consulta [Mundo y navegación](world-and-navigation.md))
contiene bajo `Travel`: `Start` (`spawn_name = &"default"`) en el origen mirando al norte, `IslandPad` y `YardPad`
junto al Círculo Antiguo 12 m al norte del origen, y `FromIsland` (`spawn_name = &"from_island"`) y `FromYard`
(`spawn_name = &"from_yard"`) junto a esas plataformas. Cerca del origen, `Things/Lever` alterna `Things/Brazier` (haz
Clic izq. desde lejos, o sitúate cerca y pulsa E; ambos prefabricados están en `shared/world/levels/world/brazier/`).
Los tres niveles reutilizan `shared/world/props/teleport_pad/teleport_pad.tscn` con ajustes de destino por instancia.

**Isla Solitaria** (`shared/world/levels/island/island.tscn`) es una isla de 30 m de diámetro construida con los
elementos y shaders compartidos de Valle Verde más dos materiales propios de la isla:

- `island_ground.tres`: shader de hierba del valle con `roads` desactivado (ya que los caminos de tierra están
  definidos en coordenadas del mundo de Valle Verde);
- `lake_water.tres`: plano de horizonte de 600 m en azul más claro con ondas más marcadas;
- costa rocosa y nueve rocas de granito y cuarzo;
- anillo de borde invisible (`Edge`, 24 cajas en radio de 14.5 m) en la capa de física 4 (`bounds`), que bloquea a los
  personajes pero deja pasar el Clic izq. y `CameraArm` (incluido en el procesado de navegación de la isla en capas 1
  y 4);
- Campamento del Ermitaño al norte (tienda, hoguera, barriles y un `PointOfInterest` bajo `Places`);
- `Arrival` (`spawn_name = &"default"`) al sur mirando al norte, y `HomePad` que devuelve al punto `from_island` de
  Valle Verde;
- su propia `NavigationMesh` incrustada (consulta
  [Reprocesar la malla de navegación](world-and-navigation.md#reprocesar-la-malla-de-navegación)).

`Things/Boat` sigue `Routes/BoatRoute` (una curva cerrada fuera del borde de la isla) a 2 m/s, calculando posición y
balanceo únicamente a partir de la distancia cíclica recorrida en metros. La barca no tiene colisión; desactivar su
hijo `Sailing` permite que código externo (como un esquema de red) controle directamente su avance.

**Patio de interacción** (`shared/world/levels/interact_yard/interact_yard.tscn`), al que se llega desde `YardPad` en
Valle Verde y del que se regresa mediante `HomePad` a `from_yard`, es un patio de calibración con 8 estaciones que
demuestran configuraciones de `Interactable`: solapamiento con la misma prioridad, anulación por prioridad, alcances
anidados, `approach_point` personalizado para clic, oclusión por muro, estados desactivado e inalcanzable, solapamiento
triple y `proximity_area` unilateral.

Los tres niveles comparten `shared/world/lighting/world_environment_vibrant.tres`, con nodos `Sun` propios enlazados
mediante `WorldLighting` para la pestaña **Configuración (F10) → Imagen** (consulta
[Configuración: Imagen](../settings.md#imagen)). El prefabricado de plataforma de teletransporte no tiene colisión para
que las mallas de navegación debajo sigan siendo continuas.

## Añadir un nivel

1. Crea una escena con raíz `Node3D` que contenga iluminación, un `NavigationRegion3D` con el suelo transitable y los
   colisionadores de obstáculos en la capa 1, y un `SpawnPoint` en el suelo con `spawn_name = &"default"`. Coloca
   cualquier muro perimetral invisible en la capa de física 4 (`bounds`).
2. Selecciona `NavigationRegion3D` en el panel **Scene** (Escena), asigna una `NavigationMesh` nueva y única y
   configúrala para coincidir con tu proyecto (**Geometry → Parsed Geometry Type** = `Static Colliders`, **Geometry →
   Collision Mask** = capa 1 más capa 4 si usas límites, **Cells → Cell Height** = `0.025 m`, **Cells → Cell Size** =
   `0.25 m`, **Agents → Radius** = `0.5 m`, **Agents → Height** = `1.8 m`, **Agents → Max Climb** = `0.3 m`, **Agents →
   Max Slope** = `40°`, **Filters → Walkable Low Height Spans** = **On** (Activado)). Haz clic en **Bake
   NavigationMesh** (Procesar NavigationMesh) en la barra de herramientas del visor 3D y guarda (si copias una
   `NavigationMesh` existente de la demo, haz clic primero en **Make Unique** (Hacer Único) y comprueba altura y
   filtros). Consulta [Capas de física y navegación](world-and-navigation.md#capas-de-física-y-navegación).
3. Enlaza el nivel con `teleport_pad.tscn` (o un `LevelPortal` personalizado) configurando `target_level` y
   `target_spawn`, y coloca los puntos de aparición de regreso fuera del área activadora de cada portal.
4. Añade cada título de portal y de `PointOfInterest` a `l10n/ui/*.po`: `tests/localization_checks.gd` recorre todos
   los niveles alcanzables mediante portales desde el nivel inicial y señala traducciones faltantes (los niveles a los
   que solo se accede llamando a `change_level()` desde código no se recorren automáticamente).

---

*Esta página corresponde a Iso & Orbit 2.0.0.*
