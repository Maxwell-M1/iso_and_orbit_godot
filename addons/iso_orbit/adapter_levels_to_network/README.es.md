<!-- translation of addons/iso_orbit/adapter_levels_to_network/README.md @ 58e76b16fcfb -->
# Niveles → Red

[← Índice de documentación (repositorio de la demo)](../../../docs/es/index.md)

> Esta es una traducción del [original en inglés](README.md).
> Si hay diferencias, la versión en inglés es la correcta.

Adaptador que conecta `levels` (`addons/iso_orbit/levels/`) con `network` (`addons/iso_orbit/network/`). Ningún addon
depende del otro: `network` gestiona espacios replicados e indica a los clientes qué espacio seguir, mientras `levels`
carga e intercambia escenas de nivel. Este adaptador los enlaza: en el servidor, cada nivel de un `LevelSet` pasa a ser
un `NetSpace` cargado una sola vez para todos los sistemas solicitantes, con viajes conscientes de puntos de aparición
entre niveles; en cada cliente, `LevelHost` sigue automáticamente el nivel activo del jugador.

El adaptador aporta únicamente mecanismos: la política del juego (quién viaja, viaje en grupo frente a individual,
elección del punto de llegada y cuándo descargar niveles vacíos) permanece en el código de tu juego. Cópialo para
multijugador multinivel; omítelo en proyectos de un solo jugador.

Parte de Iso & Orbit. Probado en Godot 4.7.2 y 4.8. Licencia MIT (consulta `LICENSE`).

## Contenido

| Archivo | Clase | Responsabilidad |
|---|---|---|
| `net_levels.gd` | `NetLevels` (`Node`) | Servidor: registra niveles de `LevelSet` como espacios de red, deduplica cargas simultáneas y ejecuta viajes a puntos de aparición. Cliente: conduce `LevelHost` para seguir el espacio actual del jugador |
| `net_level_load.gd` | `NetLevelLoad` (`RefCounted`) | Manejador de carga del servidor devuelto por `load_level()`: emite `ready(space)` o `failed(error)` una sola vez y mantiene el nivel cargado hasta llamar a `release()` |

Requiere `addons/iso_orbit/levels/` y `addons/iso_orbit/network/`. El **Inspector** (Inspector) muestra una
advertencia mientras `session` no está asignado. `level_set` y `level_host` solo se comprueban cuando el nodo entra en
el árbol, de modo que el código del juego puede asignarlos antes de añadir el nodo; si no se asigna ninguno de los dos,
el adaptador registra una advertencia.

## Configuración

1. Copia esta carpeta junto a `levels` y `network` dentro de `res://addons/iso_orbit/`.
2. En el servidor, coloca un nodo `NetLevels` junto a tu `NetSession` y `LevelSet`:

   ```gdscript
   var net_levels := NetLevels.new()
   net_levels.session = session
   net_levels.level_set = $Levels      # un LevelSet
   add_child(net_levels)
   ```

   Los niveles que ya estén en `LevelSet` al arrancar el servidor (incluido `initial_level`) se registran
   automáticamente como espacios. Los niveles añadidos después pasan a ser espacios en `LevelSet.level_made`, antes de
   entrar en su mundo aislado. No llames a `world.add_space()` manualmente para ellos.
3. En cada cliente, asigna `level_host` en lugar de `level_set`:

   ```gdscript
   net_levels.session = session
   net_levels.level_host = $LevelHost
   ```

   Registra tu panel de estado de conexión en `NetLevels` para que los clics del ratón y el foco de teclado atraviesen
   `LoadingScreen` mientras se carga un nivel. Con `NetConnectionOverlay`, registra su panel y establece un mensaje de
   cierre en `following_failed` (que cierra la sesión del cliente justo después):

   ```gdscript
   net_levels.register_overlay(overlay.panel)
   net_levels.following_failed.connect(func(_reason: StringName) -> void:
       overlay.set_close_message("The level could not be loaded"))
   ```

### API de servidor

| Llamada | Comportamiento |
|---|---|
| `load_level(path)` | Devuelve un `NetLevelLoad`. Añade el nivel a `LevelSet` si no está ya cargado o cargando; las llamadas simultáneas comparten una sola carga. Cada manejador emite `ready(space)` cuando los objetos del nivel están activos (también si ya estaba cargado) o `failed(error)` una sola vez, durante una fase de aplicación del mundo. Devuelve `null` con un error si la sesión no está sirviendo |
| `NetLevelLoad.release()` | Libera este manejador de carga. Cuando todos los manejadores liberan un nivel añadido por el adaptador antes de que entre ningún objeto, el adaptador descarga el nivel |
| `travel(node, path, spawn_name, timeout)` | Devuelve un `NetOperation` (consulta [Operaciones prolongadas](../network/README.es.md#operaciones-prolongadas)) para un objeto generado en ejecución. Marca el objeto en tránsito (`NetWorld.set_in_transit()`) y carga el nivel destino. Cuando está activo, termina en una fase de aplicación y traslada el objeto al punto libre más cercano en `spawn_name`, mirando en la dirección del marcador. El destino puede ser el nivel actual del objeto |
| `remove_level(level)` | Elimina primero el `NetSpace` del nivel (los objetos reciben `SPACE_REMOVED` en la siguiente fase de aplicación) y luego quita el nivel de `LevelSet`. Quitar un nivel directamente de `LevelSet` elimina su espacio de inmediato |
| `get_space(level)`, `get_level(space)` | Convierte entre la raíz de un nivel de `LevelSet` y su `NetSpace` |

Los objetos transferidos a un nivel (mediante `travel()` o `NetWorld.move_to_space()`) quedan emparentados directamente
bajo la raíz del nivel —igual que las réplicas de red en cliente— y nunca bajo `LevelSet.get_container()`, porque
`NetWorld` rastrea la pertenencia al espacio bajo el nodo raíz del espacio.

Un objeto controlado por un jugador permanece en tránsito tras llegar hasta que su cliente termina de sincronizar el
nivel destino (`NetWorld.slot_space_synced`), hasta un máximo de `arrival_timeout`. Mientras está en tránsito, el
servidor lo avanza sin entrada del jugador y el cliente renderiza el estado del servidor en lugar de predecir. Una
operación de viaje se cancela automáticamente si:

- el objeto cambia de propietario o espacio, desaparece o su jugador propietario abandona la partida;
- vence `timeout`;
- falla la carga del nivel destino;
- se llama a `cancel()`; o
- comienza un `travel()` más reciente para el mismo objeto.

Al cancelarse, se libera el manejador de carga y se desactiva la bandera de tránsito.

### Seguimiento de niveles en el cliente

Consulta la fase actual de transición del cliente mediante `get_following()`:

| Desencadenante | Comportamiento del cliente (estado de `get_following()`) |
|---|---|
| Uno de los objetos controlados por el jugador aparece o se traslada a un nivel | `LevelHost` inicia una carga retenida detrás de su pantalla de carga (`LOADING`) |
| Se instancia la nueva escena de nivel | Llama a `NetWorld.describe_space()` y el servidor empieza a transmitir objetos (`WAIT_SYNC`) |
| Finaliza la sincronización inicial del nivel | `LevelHost` libera el intercambio retenido (`SWAPPING`) y luego termina (`NONE`) |
| Se anuncia un nivel más reciente a mitad de transición | Cancela el cambio en curso y empieza a cargar el nivel más reciente |
| Falla la carga, los objetos del nivel difieren de los del servidor o la sincronización supera `sync_timeout` estando conectado | Emite `following_failed(reason)` (`load_failed`, `level_differs` o `sync_timeout`) y abandona la sesión |

Mientras hay una sesión activa, `NetLevels` establece `LevelHost.pause_game` y `LevelHost.portals_change_level` en
`false`, restaurando sus valores previos al detenerse la sesión. Iniciar un `LevelHost.change_level()` manual durante
una sesión se cancela con un error. Los portales emiten `LevelHost.portal_travel_requested` para que el código del
cliente se lo solicite al servidor (habitualmente mediante una orden de red).

Durante un cambio de nivel, la réplica de red del personaje del jugador sale del nivel anterior y aparece en el nuevo.
Si tu cliente mantiene un nodo de héroe persistente (con cámara y HUD acoplados) mediante `NetWorld.adopt()`, el héroe
queda aparcado durante la carga y se vuelve a acoplar automáticamente en el nivel destino.

| Ajuste | Por defecto | Propósito |
|---|---|---|
| `arrival_timeout` | `30.0` s | Servidor: tiempo máximo que un objeto controlado por jugador permanece en tránsito tras llegar a un nivel nuevo |
| `sync_timeout` | `15.0` s | Cliente: tiempo máximo conectado esperando a que un nivel descrito complete la sincronización inicial (los cortes no consumen este temporizador) |

## Política de viaje de la demo

En el repositorio de la demo, las reglas de viaje residen en código del juego y no en este addon:
`gdscript/network/demo_travel_policy.gd` (`DemoTravelPolicy`), colocado junto a `NetLevels` en servidor y clientes.
Cuando un jugador confirma un portal, el cliente envía una orden `travel` con la ruta del portal. El servidor verifica
que el portal pertenezca al nivel actual del personaje, permita a ese viajero y se solape actualmente con el personaje
antes de iniciar `travel()`.

| Ajuste de política | Por defecto | Comportamiento |
|---|---|---|
| `travel_together` | `true` | Cualquier viaje por portal lleva consigo a todos los jugadores en ese nivel, y los recién llegados aparecen en el nivel activo del grupo. En `false`, cada jugador viaja por su cuenta y los recién llegados aparecen en `LevelSet.initial_level` |
| `character_kind` | `&"hero"` | Tipo generado para cada recién llegado en un punto libre del marcador `default` del nivel de llegada; déjalo vacío para generar personajes desde tu propio código |
| `newcomers_near_host` | `true` | Hace aparecer a los recién llegados junto al personaje del anfitrión local en el nivel del anfitrión. Recurre al punto de aparición si no hay anfitrión activo (servidor dedicado), el anfitrión está en tránsito, todos viajan juntos o no existe un lugar libre cerca |
| `empty_level_delay` | `5.0` s | Tiempo de gracia antes de descargar un nivel cuando todos los jugadores salen de él. Nunca se descargan el nivel activo de llegada ni los niveles destino de viajes en curso |

Los juegos con reglas distintas escriben su propia política sobre las mismas llamadas de `NetLevels`.

## Pruebas y alcance

En el repositorio de la demo, ejecuta `tests/run_checks.gd -- net_levels net_travel` usando el comando en
`docs/es/testing.md`:

- `net_levels_checks.gd`: niveles como espacios, cargas compartidas, viaje a puntos de aparición y cancelación,
  seguimiento del cliente en cada fase, anuncios que reemplazan a otros, fallos, cortes, pausa en sesión local y clic
  en **Salir** en `NetConnectionOverlay` a través de `LoadingScreen`.
- `net_travel_checks.gd`: política de viaje de la demo (viaje individual y en grupo, recién llegados durante una carga,
  cambios de destino a mitad de carga, eliminación de nivel durante una carga, jugadores que desconectan, NPCs entrando
  en portales, viaje real sobre ENet en `127.0.0.1` e insignias de conexión perdida).
- `net_travel_random_checks.gd`: 30 escenarios de viaje con semilla bajo pérdida de paquetes, latencia y variación.

El servidor mantiene una copia de escena por cada nivel (`LevelSet` guarda una instancia por archivo de escena). Cada
cliente instancia su propia copia local de escena desde el mismo archivo, por lo que servidor y clientes deben incluir
escenas de nivel coincidentes. La carga en segundo plano sigue los límites documentados en
`addons/iso_orbit/levels/README.md`.

## Documentación

En el repositorio de la demo: `addons/iso_orbit/network/README.md`, `addons/iso_orbit/levels/README.md` y
`docs/es/systems/levels.md`.

---

*Esta página corresponde a Iso & Orbit 2.0.0.*
