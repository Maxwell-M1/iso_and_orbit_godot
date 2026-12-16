<!-- translation of addons/iso_orbit/network/README.md @ 07c093217320 -->
# Juego en red

[← Índice de documentación (repositorio de la demo)](../../../docs/es/index.md)

> Esta es una traducción del [original en inglés](README.md).
> Si hay diferencias, la versión en inglés es la correcta.

Multijugador con autoridad en el servidor para Godot. El servidor acepta jugadores en cualquier momento; un jugador
cuya conexión se corta dispone de un periodo de gracia configurable (60 s por defecto) para volver a la misma ranura
sobre la misma conexión o una nueva —incluso tras un cierre inesperado del cliente—, mientras los jugadores que salen o
agotan el tiempo nunca alteran el resto de la sesión.

El transporte corre sobre ENet (UDP) o sobre una red loopback en el mismo proceso (in-process loopback) para pruebas
automatizadas y para un cliente anfitrión local. En el servidor, `session.world` posee todos los objetos en red (tipos,
espacios/niveles, propiedad y ciclos de vida). Cada cliente recibe réplicas de red de los objetos visibles, renderizadas
ligeramente por detrás del servidor para lograr un movimiento fluido pese a la variación de paquetes, sigue a su
jugador entre niveles, transmite tramas de entrada por tick para los objetos controlados y envía órdenes fiables
ejecutadas una sola vez en el servidor.

Parte de Iso & Orbit. Probado en Godot 4.7.2 y 4.8. Licencia MIT (consulta `LICENSE`).

## Contenido

| Archivo | Clase | Responsabilidad |
|---|---|---|
| `session/net_session.gd` | `NetSession` (`Node`) | Extremo de sesión: servidor (`start_server()`, `open()`, `stop()`) o cliente (`start_client()`, `start_return()`, `leave()`); incorporación, pérdida de conexión, reconexión, fases fijas por tick, propiedad de la pausa (`request_pause()`), órdenes (`register_command()`, `send_command()`) y validación de elecciones del jugador (`choice_rule`) |
| `session/player_slot.gd` | `PlayerSlot` (`RefCounted`) | Registro de jugador en el servidor: ID de ranura, nombre único, indicador local, estado (`ACTIVE`, `LOST`, `LEFT`), motivo de salida y época |
| `session/net_session_settings.gd` | `NetSessionSettings` (`Resource`) | Límite de jugadores, tiempos de espera de conexión y retorno, presupuestos, retardo de interpolación y ajuste de la cola de entrada |
| `session/net_return_file.gd` | `NetReturnFile` (`RefCounted`) | Token de sesión persistido que permite volver a la misma ranura tras un cierre inesperado |
| `session/net_packets.gd`, `session/net_stream.gd` | `NetPackets`, `NetStream` (`RefCounted`) | Serialización de paquetes con comprobación de límites, códigos de desconexión, números de secuencia y acuses de recibo |
| `session/net_clock.gd` | `NetClock` (`RefCounted`) | Estimación de ida y vuelta, tick estimado del servidor y tick de presentación del cliente para interpolación de réplicas |
| `transport/net_transport.gd`, `transport/net_host.gd`, `transport/net_host_event.gd` | `NetTransport`, `NetHost`, `NetHostEvent` | Abstracción de transporte: anfitriones, pares, paquetes no fiables de hasta 1200 bytes y desconexiones con código |
| `transport/enet_transport.gd`, `transport/enet_host.gd` | `ENetTransport`, `ENetHost` | Transporte UDP respaldado por `ENetConnection` de Godot, con compresión por codificador de rango (`compression`, activada por defecto) y cifrado DTLS opcional (`tls_options`, `tls_hostname`) |
| `transport/loopback_network.gd`, `transport/loopback_transport.gd`, `transport/loopback_host.gd` | `LoopbackNetwork`, `LoopbackTransport`, `LoopbackHost` | Red loopback en el mismo proceso (in-process loopback) determinista con saludo tipo ENet, latencia, variación, pérdida/duplicación de paquetes, ráfagas de pérdida, cortes unidireccionales/bidireccionales y cambios de dirección repetibles por semilla |
| `world/net_world.gd` | `NetWorld` (`Node`) | Registro autoritativo de objetos (`session.world`): IDs, propietarios, espacios, épocas, solicitudes diferidas del servidor (`spawn()`, `despawn()`, `set_owner_slot()`, `set_controlled()`, `set_carrier()`, `move_to_space()`, `add_space()`, `remove_space()`, `mark_teleported()`, `mark_dirty()`, `emit_event()`, `emit_space_event()`), señales de ciclo de vida; réplicas en cliente, seguimiento de niveles (`describe_space()`, `release_space()`) y adopción del héroe (`adopt()`, `release()`) |
| `world/net_space.gd` | `NetSpace` (`RefCounted`) | Nivel registrado o espacio global: IDs de objetos del nivel, hash de la lista de objetos de la escena y estado de activación |
| `world/net_kinds.gd`, `world/net_kind.gd` | `NetKinds`, `NetKind` (`Resource`) | Catálogo de tipos de objetos generables en tiempo de ejecución (escena más `NetSchema`) |
| `world/net_schema_registry.gd` | `NetSchemaRegistry` (`Resource`) | Asocia objetos precolocados en el nivel con entradas `NetSchema` por escena o script |
| `world/net_operation.gd` | `NetOperation` (`RefCounted`) | Operación de servidor de varios ticks vinculada a un jugador y un objeto, autocancelada si cualquiera desaparece o cambia de época |
| `replication/net_schema.gd`, `replication/net_property.gd` | `NetSchema`, `NetProperty` (`Resource`) | Lista de propiedades replicadas, modos de interpolación, nodos `server_only`, reglas de visibilidad y nombres de retrollamadas de ciclo de vida |
| `replication/net_state_codec.gd` | `NetStateCodec` (`Resource`) | Códec de estado binario personalizado para objetos complejos (como personajes): lectura, codificación, decodificación, mezcla, aplicación y control de simulación por par |
| `prediction/net_input_source.gd` | `NetInputSource` (`Resource`) | Registra la entrada del jugador por tick en el cliente y la entrega al objeto autoritativo en el servidor |
| `prediction/net_predictor.gd` | `NetPredictor` (`RefCounted`) | Motor de predicción en cliente gestionado por `NetWorld`: guarda historial de entrada/estado, compara con estados del servidor, repite ante desajustes y desliza correcciones visuales |
| `replication/net_codec.gd`, `replication/net_layout.gd`, `replication/net_reader.gd` | `NetCodec`, `NetLayout`, `NetReader` (`RefCounted`) | Codificación de red con comprobación de límites, cuantización de precisión, interpolación y diseños de objeto por audiencia |
| `replication/net_server_stream.gd`, `replication/net_slot_view.gd` | `NetServerStream`, `NetSlotView` (`RefCounted`) | Flujo de replicación del servidor: visibilidad por jugador, seguimiento de acuses y retransmisión |
| `replication/net_client_stream.gd`, `replication/net_copy.gd` | `NetClientStream`, `NetCopy` (`RefCounted`) | Flujo de replicación del cliente: búferes de estado de réplicas, eventos e interpolación en el tick de presentación |
| `replication/net_entries.gd`, `replication/net_event.gd` | `NetEntries`, `NetEvent` (`RefCounted`) | Entradas de paquete de flujo y eventos puntuales de objeto o espacio |
| `ui/net_connection_overlay.tscn`, `ui/net_connection_overlay.gd` | `NetConnectionOverlay` (`CanvasLayer`) | Panel de estado de conexión listo para usar: aviso de conexión, cuenta atrás de pérdida de conexión con **Salir** y motivo de desconexión con **Aceptar** |

Independiente: no requiere ningún otro addon.

## Configuración

1. Copia esta carpeta en `res://addons/iso_orbit/network/`.
2. En el servidor (dedicado o partida alojada), añade un nodo `NetSession` al árbol de escenas e inícialo:

   ```gdscript
   var transports: Array[NetTransport] = [ENetTransport.new(7000)]
   session.start_server(transports)
   ```

   `NetSession` debe estar dentro del árbol de escenas porque se ejecuta en ticks de física. Conecta `slot_joined`,
   `slot_lost`, `slot_returned` y `slot_left` para generar personajes de jugadores, gestionar desconexiones y limpiar
   jugadores que salen; `slots_changed` se emite tras cada transición (y en clientes cuando se actualiza la lista de
   jugadores). Llama a `open(transport)` para añadir otro transporte en ejecución (por ejemplo, abrir una sesión local
   individual a clientes de LAN) y a `stop()` para detener el servidor y notificar de inmediato a todos los clientes
   conectados.
3. En cada cliente, añade un nodo `NetSession` y conéctate:

   ```gdscript
   session.start_client(ENetTransport.new(), "192.168.1.20", 7000, "Wanderer")
   ```

   Instancia `ui/net_connection_overlay.tscn`, asigna su `session` y vuelve a tu menú cuando la sesión termine:

   ```gdscript
   overlay.session = session
   overlay.finished.connect(func(_reason: NetSession.CloseReason) -> void:
       get_tree().change_scene_to_file(MENU))
   ```

   Los juegos que construyen su propia interfaz de conexión conectan en su lugar `state_changed` y `closed(reason)`:
   `CONNECTED` ejecuta el juego normal; `LOST` y `RECONNECTING` indican conexión perdida con `get_return_time_left()` y
   un botón que llama a `leave()`; `closed` finaliza la sesión del cliente.
4. Para admitir recuperación tras cierres inesperados, comprueba al iniciar si existe un archivo de retorno:

   ```gdscript
   var file := NetReturnFile.read(settings.return_file)
   if file != null and file.can_return():
       session.start_return(ENetTransport.new(), file)
   ```

Servidor y clientes deben coincidir en la frecuencia de ticks de física, `kinds`, `schemas` y `game_hash` (un valor
numérico que cubra cualquier otro dato que deba coincidir, como la versión del juego); las discrepancias se rechazan
con `VERSION`.

En el repositorio de la demo, `gdscript/network/` ensambla toda la pila: `demo_net_game.gd` configura ambos roles desde
un único sitio, `net_server.tscn` ejecuta un servidor, `net_client.tscn` ejecuta un cliente con el panel de conexión,
insignias de jugador desconectado y retorno tras cierre inesperado, y `net_launcher.tscn` los lanza.

## Conexión, pérdida de conexión y reconexión

Un cliente que se conecta envía paquetes de saludo hasta que el servidor responde. El servidor asigna una ranura con un
nombre visible único: los duplicados reciben el sufijo libre más bajo desde 2 (`"Wanderer 2"`), la comparación no
distingue mayúsculas ni minúsculas, se eliminan caracteres de control y marcas bidireccionales y los nombres se limitan
a 24 caracteres. Los servidores llenos rechazan a los recién llegados con `FULL`, mientras los jugadores que regresan
reclaman su ranura reservada.

Una vez aceptado, ambos extremos intercambian un paquete por tick de física. El jugador entra en partida en cuanto cada
lado recibe el primer paquete de tick del otro: el servidor emite `slot_joined` con el primer paquete del cliente, y el
cliente entra en `CONNECTED` con el primer paquete del servidor (hasta entonces la ranura permanece oculta en la tabla
de jugadores). Si un intento inicial no se admite en 4 s, el cliente inicia un intento nuevo hasta agotar los 10 s de
`connect_timeout`; todos los intentos de una misma ejecución comparten el mismo token aleatorio de cliente para que el
servidor reconozca reintentos y conserve la misma ranura y nombre. Si el cliente se rinde (`CONNECT_FAILED`), el
servidor descarta en silencio la ranura sin confirmar 4 s después de su último saludo.

Con los ajustes por defecto:

| Evento | Estado del cliente | Servidor y demás jugadores |
|---|---|---|
| Sin paquetes del servidor ni acuses nuevos durante 2 s (detecta enlaces unidireccionales) | `LOST` (conexión mostrada como caída) | — |
| Sin paquetes del cliente durante 3 s | — | La ranura pasa a `LOST` (`slot_lost`); los demás jugadores continúan sin interrupción |
| Se reanudan paquetes en la conexión original | `CONNECTED` | La ranura vuelve a `ACTIVE` (`slot_returned`, la época se incrementa) |
| La conexión original sigue muda 3 s tras la pérdida | `RECONNECTING`: prueba una conexión nueva cada vez (4 s cada una) con el token de ranura; admite cambios de IP/puerto del cliente | La ranura migra a la nueva conexión (`slot_returned`); la conexión anterior se cierra |
| Pasan 60 s sin intercambio de paquetes en ambos sentidos (en el cliente: sin paquetes del servidor o sin acuses nuevos) | `CLOSED` (`TIMEOUT`) | Ranura eliminada (`slot_left`, `TIMEOUT`) |
| El cliente se cierra ante un paquete que no puede leer | `CLOSED` (`PROTOCOL_ERROR`); se borra el archivo de retorno | Ranura eliminada al instante (`slot_left`, `PROTOCOL_ERROR`) |
| El jugador llama a `leave()` | `CLOSED` (`LEFT`) al instante | Ranura eliminada (`slot_left`, `LEFT`) al desconectar; durante una reconexión, el saludo de la nueva conexión nombra la ejecución que sale, así que la ranura se elimina al instante incluso antes de que el servidor haya respondido |
| El servidor llama a `stop()` | `CLOSED` (`SERVER_STOPPED`) al desconectar | — |

Todos los plazos cuentan en ticks de física sin pausar, así que pausar una sesión individual o anfitriona nunca dispara
tiempos de espera. La única excepción es una conexión desconocida que nunca envía saludo, la cual se descarta tras
`attempt_timeout` incluso en pausa para que extraños no ocupen el grupo de pares. Una salida normal borra el archivo de
retorno; un cierre inesperado lo deja intacto para que reiniciar dentro de `return_window` reconecte a la misma ranura
y nombre mediante `start_return()` (reconstruyendo desde cero el estado del mundo del cliente). Una segunda ejecución
en el mismo equipo detecta el archivo de retorno activo y se une como jugador nuevo; un retorno desde otra ejecución
(que se distingue por su token de cliente aleatorio) a una ranura actualmente activa se rechaza con `SLOT_BUSY`. Una vez
que otra ejecución se ha quedado con la ranura, la ejecución anterior también se rechaza con `SLOT_BUSY` si se reconecta
con el mundo que tenía (una partida que se congeló y despertó después de que el jugador la reiniciara): la ranura sigue
a la ejecución más reciente. Un retorno que nunca llega al servidor (`CONNECT_FAILED`) conserva el archivo de retorno,
así que el jugador puede volver a intentarlo mientras dure `return_window`.

`get_return_time_left()` reserva el último tiempo de ida y vuelta medido: el servidor cuenta desde el último paquete que
recibió, algo que el cliente no puede ver, así que la cuenta atrás del cliente nunca sobreestima el periodo de gracia
restante del servidor (llega a `0` ese margen antes de que el servidor se rinda). El cliente cuenta desde el último
momento en que la conexión funcionó en ambos sentidos: los paquetes del servidor que siguen llegando mientras el
servidor no acusa nada nuevo del cliente (un enlace unidireccional) no dan más tiempo.

## Propiedad de la pausa

En multijugador, `NetSession` es propietaria de la pausa del árbol de escenas. Solicita pausas mediante
`request_pause(source, on)` en la sesión del servidor en lugar de mutar `SceneTree.paused` directamente, y desactiva la
pausa independiente en otros addons (`LevelHost.pause_game = false` y `UiRoot.pause_game = false`).

El servidor pausa el árbol siempre que al menos una fuente pida pausa y no haya ningún jugador remoto (de otro proceso)
conectado, perdido o conectándose —como en una sesión local individual o un anfitrión al que aún no se ha unido nadie.
En cuanto hay cualquier jugador remoto presente, las solicitudes de pausa quedan en cola y cualquier pausa externa se
elimina con una advertencia para que un jugador nunca congele al servidor. Cuando sale el último jugador remoto, las
solicitudes de pausa en cola vuelven a aplicarse. Sin jugadores remotos presentes, las pausas externas no creadas por
la sesión se dejan intactas.

Las fuentes de solicitud liberadas de memoria se sueltan automáticamente. El árbol se pausa y reanuda solo
entre ticks de física (nunca a mitad de un tick) y siempre se despausa al detenerse el servidor. Llamar a
`request_pause()` en un cliente remoto no hace nada (y registra una advertencia en compilaciones de depuración).
Mientras está pausado, las sesiones siguen bombeando y respondiendo tráfico de red para mantener vivas las conexiones,
pero se suspenden los ticks de sesión, el muestreo de RTT y las fases de aplicación, presentación y entrada.

## Panel de estado de conexión

`NetConnectionOverlay` es un `CanvasLayer` en la capa 30 con un panel superior. Con `session` asignado, muestra:

| Estado de sesión | Visualización del panel |
|---|---|
| `CONNECTING` | "Conectando con el servidor…" y **Salir** (aborta al instante); pon `show_while_connecting` en `false` si tu juego muestra su propia pantalla de conexión |
| `CONNECTED` | Oculto |
| `LOST`, `RECONNECTING` | "Conexión perdida", segundos enteros restantes (`get_return_time_left()`) y **Salir** (desconecta al instante) |
| Cerrada con `LEFT` o `STOPPED` del servidor | Oculto; emite `finished(reason)` al instante |
| Cerrada por cualquier otro motivo | Mensaje del motivo (por ejemplo, "No se pudo volver a la partida" para `TIMEOUT`, "El servidor está lleno" para `FULL`) y **Aceptar**, que emite `finished(reason)` |

Como el juego continúa durante `LOST`/`RECONNECTING`, el panel no toma el foco de teclado al mostrar **Salir**: pulsar
Space (Espacio) o Enter jugando nunca desconecta accidentalmente al jugador. El jugador debe hacer Clic izq. en
**Salir** (o mover el foco explícitamente hasta él); el botón final **Aceptar** sí toma el foco de inmediato.
`finished` se emite una vez por cierre salvo que el juego reinicie la sesión antes de pulsar **Aceptar**, y los
manejadores pueden reiniciar la sesión directamente desde `finished`.

Cuando el código del juego cierra una sesión de cliente por un motivo propio, llama antes a `set_close_message(text)`
para que el panel muestre ese mensaje y espere a **Aceptar** sin importar el motivo de cierre. Por ejemplo, con
`adapter_levels_to_network`:

```gdscript
net_levels.following_failed.connect(func(_reason: StringName) -> void:
    overlay.set_close_message("The level could not be loaded"))
```

`NetConnectionOverlay` hereda el tema del proyecto (o un tema propio asignado a su panel). Todas las etiquetas son
propiedades exportadas traducidas mediante el sistema de localización de Godot (los catálogos de traducción de la demo
las incluyen). El panel sigue funcionando mientras el árbol está pausado. Para aceptar clics mientras una pantalla de
carga está activa, registra su panel en la pantalla de carga (por ejemplo,
`net_levels.register_overlay(overlay.panel)`).

Cómo ven otros jugadores a un jugador desconectado depende del código de tu juego. En el servidor, los objetos
controlados reciben entrada neutra para que el personaje se detenga en el sitio. En el repositorio de la demo,
`gdscript/network/demo_lost_badges.gd` (`DemoLostBadges`) lee `session.get_slots()` para mostrar una insignia de estado
sobre los objetos de cada jugador perdido (configurada con su escena exportada `badge`; déjala vacía para
desactivarla).

## Objetos en red en el servidor

Un objeto en red es un nodo ordinario de Godot emparejado con un `NetSchema` que define sus propiedades replicadas, sus
nodos hijos exclusivos de servidor, su alcance de visibilidad y sus retrollamadas de ciclo de vida. Elementos como
palancas, puertas o cofres no requieren código repetitivo de red. Los objetos precolocados en el nivel coinciden con un
esquema de `session.schemas` (por escena, script o script base); los generados en ejecución provienen de
`session.kinds`:

```gdscript
var lever := NetSchema.of([^":on"])
lever.spawned_method = &"net_spawned"           # net_spawned(role): el objeto entró en juego
lever.despawning_method = &"net_despawning"     # net_despawning(reason): llamada final antes de salir
session.schemas = NetSchemaRegistry.new().add_script(Lever, lever)
session.kinds = NetKinds.new().add(&"crate", preload("res://things/crate.tscn"), NetSchema.of([^":opened"]))
```

`NetSession` valida ambos catálogos al arrancar: escenas o esquemas faltantes, propiedades duplicadas o rutas de
propiedad inválidas abortan el arranque con `ERR_INVALID_DATA` e informan cada error.

### Espacios

Cada nivel se registra como un `NetSpace` antes de entrar en el árbol de escenas:

```gdscript
var space := session.world.add_space(level)
add_child(level)
```

Los objetos del nivel reciben IDs deterministas en orden del árbol de escenas, y el espacio calcula un hash de su lista
de objetos que los clientes verifican contra su propia copia de la escena del nivel. Los objetos se activan en la
primera fase de aplicación después de que el nivel esté listo en el árbol (`space_activated`). Llamar a
`remove_space(space)` los retira del juego (invocando la retrollamada de desaparición de cada objeto con
`SPACE_REMOVED` y emitiendo luego `space_removed`) dejando la liberación de nodos al propietario del nivel. Liberar un
nivel sin llamar a `remove_space()` desmonta su espacio con una sola advertencia.

Como los clientes instancian cada nivel desde su archivo `.tscn`, `add_space()` instancia brevemente una copia fuera
del árbol de la escena para muestrear su estado base y la libera de inmediato. Cualquier edición del servidor aplicada
antes o después de `add_space()` (como cargar un estado guardado del mundo) se replica automáticamente, mientras los
objetos sin cambios del nivel consumen cero ancho de banda. Los niveles construidos por código sin archivo de escena
replican el estado completo de todos sus objetos.

Los objetos sin ubicación física en un nivel (como objetos de inventario o estado de misiones) viven en
`world.global_space`, que persiste toda la sesión y se pausa con el árbol. Reglas de visibilidad:

| `visibility` | Espacio permitido | Visible para |
|---|---|---|
| `SPACE` (por defecto) | Espacio de nivel | Jugadores que siguen actualmente ese nivel (el nivel donde apareció o se trasladó por última vez uno de sus objetos controlados) |
| `OWNER` | Espacio global | Solo el jugador propietario |
| `ALL` | Espacio global | Todos los jugadores |

`spawn()` y `move_to_space()` rechazan combinaciones que infrinjan esta tabla; los objetos precolocados en un nivel
deben usar `SPACE`.

### Solicitudes y notificaciones

El código de juego del servidor envía solicitudes a `NetWorld`, que las valida de inmediato y las ejecuta durante la
siguiente fase de aplicación. Cada tick de física ejecuta dos fases de aplicación: justo tras recibir el tráfico
entrante de red, y al final del tick justo antes de enviar los paquetes salientes.

| Solicitud | Efecto inmediato | Efecto en fase de aplicación |
|---|---|---|
| `spawn(kind, space, at, params, owner)` | Instancia el nodo fuera del árbol y asigna su ID (`get_id()`, `find_pending()`) | Aplica `params` antes de `_ready()`, añade el nodo en la transformación `at`, luego llama a `spawned_method` y emite `object_spawned` (todos los nodos de un lote entran en el árbol antes de disparar ninguna retrollamada) |
| `despawn(node, reason)` | Retira el nodo de `find()` de inmediato | Llama a `despawning_method`, emite `object_despawning` y libera el nodo (los objetos en red anidados siguen en orden). Los objetos pendientes sin aparecer se liberan en silencio |
| `set_owner_slot(node, slot)` | — | Cambia el propietario, incrementa la época, quita el control, reenvía estado según audiencia y emite `owner_changed` |
| `set_controlled(node, on)` | — | Otorga o revoca el control de entrada del jugador para la ranura propietaria (un jugador puede controlar varios objetos; la ranura de servidor `0` no controla ninguno) |
| `set_in_transit(node, on)` | — | Marca un objeto controlado en tránsito: aplica entrada neutra una vez (`NetInputSource.neutral()`), avanza sin entrada, descarta tramas del cliente y ejecuta órdenes de inmediato. El cliente deja de generar tramas y renderiza el estado del servidor hasta desactivarlo, y después vuelve a predecir (`is_in_transit()` en ambos lados). Cualquier otro significado de la bandera queda a cargo del juego. Cambiar de propietario borra la bandera |
| `move_to_space(node, space, at)` | — | Traslada el objeto mediante `placement` del espacio destino, incrementa la época, traslada con él los objetos en red anidados y emite `space_changed`. Los objetos precolocados en nivel no pueden cambiar de espacio (`ERR_INVALID_PARAMETER`) |

Las retrollamadas y manejadores de señales pueden emitir nuevas solicitudes, detener la sesión o liberar nodos
libremente: `NetWorld` nunca ejecuta retrollamadas en medio de una mutación y procesa las solicitudes siguientes en la
próxima ronda de la misma fase de aplicación (hasta `MAX_ROUNDS = 16` rondas por fase; las rondas excedentes se
difieren a la siguiente fase con un error).

Mutaciones del árbol en el servidor distintas de `despawn()`:

| Acción en el servidor | Resultado |
|---|---|
| `queue_free()` | Se trata como `despawn()` con motivo `FREED` (las retrollamadas se disparan antes de borrar) |
| `free()` | Elimina el registro al instante sin retrollamadas y registra una advertencia (liberar un nivel entero registra una advertencia) |
| Retirar del árbol | El objeto sigue registrado como desconectado (`is_detached()`) hasta volver a añadirse a su espacio |
| Emparentar fuera de cualquier espacio | Se trata como desconectado, con una advertencia |
| Reemparentar manualmente en otro espacio | Los objetos generados en ejecución migran con advertencia y época incrementada; los precolocados quedan desconectados con advertencia hasta volver a su propio nivel |
| Reemparentar bajo otro nodo dentro del mismo espacio | Válido; los clientes ven el objeto con su transformación respecto a la raíz del espacio |
| Detener la sesión | Llama a `despawning_method` con `SESSION_ENDED` en cada objeto y luego libera los generados en ejecución dejando intactos los precolocados del nivel. Quitar del árbol una `NetSession` activa la detiene sin retrollamadas; si la quita un manejador de una de sus señales en mitad de un tick (un cambio de escena en `slot_left`), se salta el resto de ese tick, como tras un `stop()` desde una señal, y se detiene al terminar la fase en curso |

Cuando un jugador sale, sus objetos siguen perteneciendo a su ranura hasta que tu manejador de `slot_left` decida qué
hacer:

```gdscript
func _on_slot_left(slot: PlayerSlot) -> void:
	for node in session.world.get_owned(slot.id):   # incluye generaciones pendientes
		session.world.despawn(node, &"left")
```

### Operaciones prolongadas

`start_operation(slot_id, node, timeout)` supervisa flujos del servidor de varios ticks como cargar un nivel de destino
antes de viajar. Se resuelve en una fase de aplicación con exactamente una señal: `finished` (tras `complete()` si
siguen cumpliéndose todas las precondiciones) o `cancelled(reason)`:

- `SLOT_LEFT`: el jugador salió;
- `DESPAWNED`: el objeto salió del juego;
- `EPOCH_CHANGED`: el objeto cambió de propietario o espacio;
- `TIMEOUT`: venció el tiempo de espera;
- `cancel()` explícito; o
- `SESSION_ENDED`: la sesión se detuvo.

Los flujos prolongados nunca tienen que volver a comprobar manualmente si el jugador y el objeto siguen existiendo.

## Réplicas de red en clientes

Cada cliente mantiene réplicas de red de todo lo que su jugador puede ver: objetos `ALL` y `OWNER` propiedad del
jugador en el espacio global, más los objetos del nivel que el jugador sigue actualmente (donde apareció o se trasladó
por última vez uno de sus objetos controlados; si el héroe del jugador muere, el cliente permanece en ese nivel hasta
que se retire el nivel). Las réplicas de tipos generados en ejecución se instancian desde la escena del tipo eliminando
los nodos `server_only`; las réplicas de objetos precolocados son los nodos dentro de la copia local de escena de ese
nivel en el cliente.

Toda réplica recibe su estado inicial del servidor antes de ejecutarse `_ready()`, de modo que los nodos `Area3D` nunca
disparan falsos solapamientos en el origen del mundo. Las réplicas se renderizan `interpolation_delay` (0.1 s por
defecto) por detrás del tick estimado del servidor (`session.get_display_tick()`). Sobre un transporte loopback en
memoria (el cliente anfitrión local), las réplicas llevan solo un tick de retraso porque los paquetes nunca llegan
tarde y un retardo mayor desincronizaría el contacto con el héroe del anfitrión.

El `NetWorld` del cliente rechaza como errores las solicitudes mutadoras de servidor, mientras las consultas de lectura
funcionan igual en las réplicas: `find()`, `get_id()`, `get_owner_slot()`, `get_epoch()`, `get_space()`, `get_role()`,
`same_space()`, `get_spaces()` y `get_controlled()` (para la ranura del jugador local). `session.get_slots()` expone la
tabla replicada de jugadores junto con `slots_changed`.

### Seguir el nivel del jugador

El código de juego del cliente carga las escenas de nivel mientras `NetWorld` dicta qué espacio seguir y cuándo se
completa su estado inicial:

```gdscript
var world := session.world
world.space_announced.connect(func(space: NetSpace) -> void:
	var level: Node = load(space.key).instantiate()   # space.key coincide con la clave pasada a add_space()
	world.describe_space(space, level))               # mantener fuera del árbol de escenas hasta sincronizar
world.space_synced.connect(func(space: NetSpace) -> void: levels.add_child(space.root))
world.space_removed.connect(func(space: NetSpace) -> void:
	if is_instance_valid(space.root) and not space.root.is_queued_for_deletion():
		space.root.queue_free())
```

| Evento | Comportamiento del cliente |
|---|---|
| Un objeto controlado aparece o se traslada a un nivel | Emite `space_announced(space)`; el juego instancia la escena del nivel y llama a `describe_space()` |
| `describe_space(space, root)` | Valida el hash de objetos del nivel contra el servidor (`ERR_INVALID_DATA` en discrepancia), elimina los nodos `server_only` e indica al servidor que transmita objetos modificados del nivel, desapariciones y objetos generados en ejecución |
| Finaliza la sincronización inicial | Las réplicas del nivel anterior reciben `despawning_method` con `SPACE_LEFT` y salen; emite `space_synced(space)` para que el juego añada `space.root` al árbol, activando sus objetos (`space_activated`). Los objetos que pasaron directamente del nivel anterior al nuevo se transfieren sin desaparecer |
| Se anuncia un nivel más reciente durante la carga | Descarta el espacio en carga (`space_removed`); gana el anuncio más reciente |
| El servidor retira el nivel | Las réplicas reciben `SPACE_REMOVED` y luego se emite `space_removed` |

Llama a `release_space(space)` para abandonar un espacio antes de completar la sincronización inicial.

En el servidor, `slot_space_synced(slot, space)` se emite una vez por cada `describe_space()` cuando el cliente acusa
recibo del estado inicial completo de ese espacio (`is_space_synced(slot_id, space)` consulta el mismo estado). Para
proyectos que usan `LevelSet` y `LevelHost`, `addons/iso_orbit/adapter_levels_to_network/` automatiza todo este ciclo
de vida incluidos los viajes.

### Cómo muestran el estado las réplicas

Cada `NetProperty` de un esquema elige cómo interpolan las réplicas entre dos instantáneas del servidor:

| `display` | Tipos admitidos | Interpolación de réplica |
|---|---|---|
| `HOLD` (por defecto) | Cualquier tipo admitido | Último valor en o antes del tick de presentación (para cambios poco frecuentes) |
| `SNAP` | Cualquier tipo admitido | Último valor en o antes del tick de presentación (para cambios discretos frecuentes) |
| `LINEAR` | `float`, vectores, `Color` | Interpolación lineal; un `float` con `period` envuelve por el camino más corto (para progreso cíclico) |
| `ANGLE` | `float` (radianes) | Interpolación angular por el arco más corto |
| `BASIS` | `Basis`, `Quaternion` | Interpolación esférica/por arco de rotación |
| `TRANSFORM` | `Transform3D` | Rotación por arco con interpolación lineal de posición y escala |

Tipos Variant admitidos: `bool`, `int`, `float`, `String`, `StringName`, `Vector2`, `Vector2i`, `Vector3`, `Vector3i`,
`Vector4`, `Color`, `Quaternion`, `Basis`, `Transform3D` y `PackedByteArray` (deducido del valor de la propiedad en el
nodo).

- `audience` controla los destinatarios: `ALL`, `OWNER`, `OTHERS` (todos excepto el propietario) o `SPAWN` (enviado una
  sola vez al aparecer para propiedades visuales inmutables). Cambiar de propietario reenvía la vista a cada jugador
  afectado.
- `precision` cuantiza flotantes a pasos fijos (por ejemplo, `0.001` para milímetros; `0` envía flotantes completos de
  32 bits).
- `notify` invoca `NetSchema.changed_method` siempre que la propiedad cambia en el tick de presentación.
- El estado codificado por objeto y por jugador no puede superar 1000 bytes (incluidos `params` al aparecer o registrar
  un nivel); un crecimiento posterior sobre 1000 bytes registra un aviso una vez y omite ese objeto sin atascar otros.

```gdscript
var schema := NetSchema.of([^":position", ^":quaternion", ^":health"])
schema.properties[0].display = NetProperty.Display.LINEAR
schema.properties[0].precision = 0.001
schema.properties[1].display = NetProperty.Display.BASIS
schema.properties[2].notify = true             # llama a net_changed(^":health") en las réplicas
schema.changed_method = &"net_changed"
```

Las propiedades de colocación en raíz (`position`, `rotation`, `quaternion`, `basis`, `scale`, `transform`) se replican
respecto a la raíz del espacio (que está en el origen en todos los pares), de modo que reemparentar dentro del espacio
del servidor mantiene alineados a los clientes. `mark_teleported(node)` y `move_to_space()` ajustan las réplicas al
instante en lugar de interpolar a través del salto, y las pausas en actualizaciones nunca hacen derivar las réplicas
durante el intervalo inactivo.

Las réplicas siguen una regla de escritor único: si el código del cliente sobrescribe localmente una propiedad `HOLD` o
`SNAP`, el flujo restaura el valor autoritativo en un máximo de 15 ticks y registra una advertencia. Liberar
manualmente una réplica en un cliente registra una advertencia y hace que el servidor la recree mientras siga visible.

### Estado gestionado por códec

Los objetos complejos cuyo estado no cabe en una lista de propiedades planas (como personajes) asignan un
`NetStateCodec` a `NetSchema.codec`. El códec lee el estado del objeto, codifica vistas de propietario y no propietario,
decodifica instantáneas, mezcla estados, los aplica a réplicas, sitúa réplicas nuevas antes de entrar al árbol y
controla cómo simula el objeto cada par. Cualquier propiedad adicional del esquema se replica junto al estado del códec
bajo la misma versión, compartiendo `poll_ticks`, `mark_dirty()`, portadores, presupuestos y reenvíos. Un códec con
predicción permite al cliente propietario avanzar su objeto de inmediato (consulta [Predicción](#predicción)).
`addons/iso_orbit/adapter_ground_character_to_network/` aporta el códec para `GroundCharacter`.

### Desplazarse sobre otro objeto

```gdscript
world.set_carrier(crate, cart)    # crate va sobre cart
world.set_carrier(crate, null)    # crate baja de cart
```

`set_carrier(node, carrier)` replica la transformación de `node` respecto a `carrier` para que los pasajeros
(ascensores, carros en movimiento) permanezcan pegados a la réplica de su portador en cada fotograma. El movimiento
físico real sigue en el código de tu juego (reemparentado, física o scripts). Ambos nodos deben ser instancias `Node3D`
en red en el mismo espacio de nivel, y las cadenas de portadores no pueden contener ciclos ni superar `MAX_CARRIERS` (4
eslabones); las llamadas inválidas se rechazan al instante.

Subir y bajar se mezclan en espacio global sin saltos. Los pasajeros bajan automáticamente si su portador desaparece o
sale del árbol, o si cualquiera de los dos cambia de espacio, permaneciendo en su posición global actual. En clientes,
un pasajero entra en juego solo después de que exista su portador; `get_carrier()` devuelve el portador activo en el
tick de presentación de la réplica. Mientras viaja sobre un portador, la predicción en cliente se suspende (rol
`CONTROLLED`) mientras la entrada sigue enviándose, y se reanuda desde el estado del servidor al bajar.

### Presupuestos y priorización

En cada tick, el servidor envía a cada cliente como máximo un paquete de 1200 bytes, limitado por `slot_budget`
(64000 B/s por jugador por defecto; `0` = ilimitado) y el `server_budget` opcional (subida total entre todos los
jugadores, repartida por turnos). Las cabeceras de paquete, acuses de recibo y actualizaciones de tabla de jugadores se
envían siempre primero. Las apariciones, desapariciones y eventos usan como máximo la mitad del presupuesto restante
mientras haya actualizaciones de estado en cola; el espacio restante va a los estados de objetos controlados por el
jugador, seguidos de otros objetos visibles ordenados por el tiempo de espera acumulado multiplicado por
`NetSchema.priority` (evitando inanición).

Por defecto, el servidor muestrea las propiedades de los objetos en cada tick. Establecer `poll_ticks = N` reparte las
lecturas cada `N` ticks; poner `poll_ticks = 0` lee solo cuando el código del juego llama a `world.mark_dirty(node)`.
Todas las propiedades se muestrean siempre al aparecer, cambiar de espacio, cambiar de propietario o cambiar de
portador. Cada estado modificado se codifica como máximo una vez por tick para su propietario y una vez para no
propietarios sin importar el número de observadores.

Cualquier valor interpolado (`LINEAR`, `ANGLE`, `BASIS`, `TRANSFORM` o estado de códec) muestreado cada `N` ticks
requiere un `interpolation_delay` mayor que `N` ticks más la latencia de red; de lo contrario las réplicas dan tirones
esperando la siguiente muestra. Los clientes registran una advertencia única por tipo u objeto de nivel cuyo periodo de
sondeo por sí solo alcance o supere `interpolation_delay`.

Los objetos sin cambios se retransmiten de forma oportunista cada 5–10 s cuando hay espacio libre en los paquetes. Si
el estado comparable de una réplica diverge del servidor (excluyendo propiedades solo de `SPAWN` o restringidas por
audiencia), el cliente lo corrige y registra una advertencia de deriva (tratada como fallo de prueba).

### Roles de réplica y notificaciones

`get_role()` informa del rol actual de una réplica: `CONTROLLED` (propiedad y bajo control del jugador local, mostrando
el estado del servidor), `PREDICTED` (predicha localmente; consulta [Predicción](#predicción)) u `OBSERVER` (todas las
demás réplicas). Las réplicas invocan las retrollamadas de ciclo de vida del esquema más tres ganchos exclusivos de
cliente:

| Retrollamada | Desencadenante |
|---|---|
| `spawned_method(role)` | La réplica entra en juego |
| `changed_method(path)` | Una propiedad con `notify = true` cambia en el tick de presentación |
| `role_method(role)` | El jugador local ganó/perdió el control, o la predicción comenzó/se detuvo |
| `event_method(name, args)` | Un evento de objeto llega en el tick de presentación |
| `despawning_method(reason)` | La réplica sale: motivos de servidor (`DESPAWNED`, `FREED`, `SPACE_REMOVED`), `OUT_OF_VIEW` (el jugador ya no ve el objeto), `DETACHED` (sacado del árbol en el servidor), `SPACE_LEFT` (el jugador pasó a otro nivel), `RELEASED` (la réplica devolvió un nodo adoptado) o `SESSION_ENDED` |

`NetWorld` también emite sus señales en clientes, incluidas `object_event`, `space_event`, `space_announced` y
`space_synced`.

### Eventos

Los eventos transportan efectos puntuales transitorios (sonidos, destellos, líneas de voz). El servidor los emite y los
clientes observadores los reciben en el tick de presentación antes de cualquier desaparición en ese mismo tick:

```gdscript
world.emit_event(lever, &"creak")                                         # todos los observadores de lever
world.emit_event(hero, &"hurt", [12], NetEvent.Audience.EXCEPT_OWNER)     # el propietario ya lo reprodujo localmente
world.emit_space_event(space, &"thunder", [], Vector3(10.0, 0.0, 4.0))    # todos en el espacio en esa posición
```

Los nombres de evento tienen un límite de 32 bytes y los argumentos de 256 bytes (usando tipos Variant admitidos). Cada
evento se entrega como máximo una vez dentro de su `lifetime` (1 s por defecto). Los eventos de objetos que aparecieron
y desaparecieron entre paquetes se degradan a eventos de espacio en la posición del objeto. Los eventos retransmitidos
bajo pérdida de paquetes pueden llegar fuera del orden de emisión: cualquier cambio persistente pertenece al estado
replicado y no a eventos.

## Entrada y órdenes del jugador

### Tramas de entrada

Los objetos marcados como controlados (`set_controlled()`) con una `NetInputSource` en `NetSchema.input` avanzan en el
servidor a partir de tramas de entrada por tick del cliente. Los clientes muestrean la entrada en una trama por tick
durante la fase de entrada con prioridad de física `0`: emite entradas desde manejadores de entrada o desde un
`_physics_process()` con prioridad inferior a `0` para que caigan en el tick actual. Cada paquete reenvía todas las
tramas sin acuse hasta 600 bytes y 1 s de historial (descartando las más antiguas primero; máximo 512 bytes por trama),
haciendo transparente la pérdida aislada de paquetes.

El servidor aplica una trama por tick en secuencia mientras el códec impide que el objeto avance de forma autónoma:

| Condición | Comportamiento del servidor |
|---|---|
| No hay trama disponible este tick | Mantiene el objeto en su sitio conservando el estado previo de entrada y acumula el tick para recuperarlo después, conservando avance 1:1 por tick |
| Sin tramas durante `input_idle_time` (0.5 s) | Llama una vez a `NetInputSource.neutral()` y avanza el objeto sin entrada |
| La cola supera `input_queue_frames` (3) con ticks acumulados | Consume dos tramas por tick hasta agotar los ticks acumulados, poniéndose al día tras picos de latencia sin descartar tramas |
| La cola supera `input_queue_frames` de forma continua durante 1 s | Detecta relojes rápidos del cliente, envíos adelantados o parones del servidor; descarta una trama sobrante por tick (contada en `PlayerSlot.dropped_frames`) durante ~2 s para que ningún cliente adelante al tiempo del servidor, disparando conciliación en el cliente |
| La cola supera 1 s de tramas | Descarta las tramas más antiguas |
| Trama de una época anterior (cambió propietario o espacio) | Se acusa recibo y se ignora |
| Trama para objeto no controlado o carga malformada | Se descarta y se cuenta en `PlayerSlot.dropped_frames`; mientras solo llegan tramas malformadas, el objeto espera como si no llegara ninguna trama |

### Predicción

Cuando el esquema de un objeto controlado proporciona tanto una `NetInputSource` como un `NetStateCodec` con predicción
(`predicts()` devuelve `true`, como `GroundCharacterNetCodec` con `predict = true`), el cliente propietario avanza su
objeto localmente al recibir entrada —logrando saltos y giros con latencia cero mientras mantiene la autoridad del
servidor (rol `PREDICTED`):

1. Antes de que llegue el primer estado del servidor acusando recibo de una trama del jugador, el objeto se renderiza
   como réplica del servidor (`CONTROLLED`). Al recibir ese estado, el cliente lo restaura, repite las tramas locales
   posteriores y avanza localmente cada trama nueva durante la fase de entrada.
2. El cliente conserva hasta 2 s de historial de pares (trama, estado tras tick). Cada paquete del servidor etiqueta la
   última trama aplicada y la versión de estado resultante; en cuanto llega ese estado, el códec lo compara con la
   instantánea guardada mediante `mismatch()`.
3. Si hay desajuste, el cliente llama a `restore()` con el estado del servidor y repite de inmediato cada trama
   posterior con sus elecciones registradas (`begin_replay()`, `end_replay()`), y luego reaplica las entradas en vivo
   emitidas desde la última trama mediante `NetInputSource.give_again()`. La salida visual desliza el 95 % del desfase
   visual en `correction_time` (0.15 s) mediante `shift_shown()`. Las correcciones que superan `snap_distance` (3 m) o
   marcadas `PLACED` por el códec se ajustan al instante.
4. Los estados de una época nueva reinician la predicción desde ese estado. Confirmar una trama más antigua que el
   búfer de historial de 2 s dispara una conciliación completa.

Como el servidor ejecuta tramas 1:1 con el cliente y aplica órdenes y elecciones entre los mismos límites de trama, la
latencia normal, la variación y la pérdida transitoria de paquetes producen cero correcciones. Las correcciones solo
ocurren cuando el estado del servidor diverge (obstáculos o impulsos exclusivos del servidor, teletransportes,
tramas perdidas definitivamente o tramas descartadas por reloj rápido). Viajar sobre un portador suspende la predicción
(consulta [Desplazarse sobre otro objeto](#desplazarse-sobre-otro-objeto)).

Los códecs con predicción personalizados implementan `predicts()`, `mismatch()`, `restore()`, `begin_replay()`,
`end_replay()`, `place_of()` y `shift_shown()`; las fuentes de entrada personalizadas implementan `hold_live()` y
`give_again()`. Los objetos simulados deben repetirse de forma determinista desde cualquier instantánea restaurada, y
repetir una orden dentro del mismo tick debe ser idempotente porque las entradas en vivo se reaplican tras la
repetición.

### Adoptar el héroe del jugador

Las escenas de cliente suelen preconstruir el héroe local con cámara, entrada y HUD ya conectados. Llamar a
`adopt(kind, node)` enlaza ese nodo existente con la réplica propiedad del jugador local de `kind` en lugar de generar
un duplicado:

```gdscript
session.world.adopt(&"hero", $Hero)    # solo cliente; el nodo debe estar en el árbol de escenas
```

Cuando llega la primera réplica propiedad del jugador de `kind`, toma posesión del nodo adoptado en el sitio y lo
teletransporta a la transformación del servidor. El nodo no debe contener rutas `server_only` (el mundo rechaza
eliminar nodos de una escena propiedad del juego) y `kind` debe existir en `session.kinds`. Siempre que no haya ninguna
réplica coincidente activa (antes de aparecer, tras desaparecer o durante la carga de un nivel), `NetWorld` aparca el
nodo —ocultándolo, pausando su procesamiento y desactivando colisiones— y lo vuelve a acoplar automáticamente al llegar
la siguiente réplica. Modificar un nodo aparcado dispara una advertencia y revierte el cambio. Llama a `release(kind)`
para desvincular el nodo (la réplica activa sale con `RELEASED`, una réplica estándar la sustituye y se restaura el
estado previo al aparcado del nodo). Llamar a `adopt()` en un servidor, en un nodo ya en red o dos veces para el mismo
tipo devuelve un error.

### Órdenes

Las órdenes son acciones puntuales fiables solicitadas por los clientes (accionar una palanca, confirmar un portal,
enviar un mensaje de chat). Tanto servidor como clientes registran tablas de órdenes idénticas antes de arrancar; los
manejadores solo se ejecutan en el servidor:

```gdscript
# Registrar en servidor y clientes; los manejadores del cliente nunca se invocan.
session.register_command(&"use", [TYPE_INT], _on_use, true)    # vinculado a la época del objeto
session.register_command(&"say", [TYPE_STRING], _on_say)

func _on_use(slot: PlayerSlot, object: Node, lever_id: int) -> void:
	...

# Enviar desde un cliente:
session.send_command(&"use", [lever_id], hero)    # dirigido al héroe controlado del jugador
session.send_command(&"say", ["Hello"])           # dirigido a la ranura del jugador
```

`send_command()` devuelve un ID de orden y retransmite de forma fiable (incluso a través de cortes temporales) hasta
que el servidor la ejecuta exactamente una vez o emite `command_refused`. Las órdenes de ranura y las órdenes para
objetos sin entrada se ejecutan en orden durante la primera fase de aplicación; las órdenes para objetos guiados por
entrada se ejecutan entre la trama de entrada registrada justo antes de `send_command()` y la trama siguiente para que
actúen sobre el estado exacto que vio el jugador (esperando mientras esperan las tramas de entrada, o ejecutándose de
inmediato si el objeto está inactivo). Las órdenes vinculadas a época se rechazan si el objeto destino cambió de
espacio o propietario entretanto; las órdenes no vinculadas a época se ejecutan igualmente.

| Código de rechazo | Causa |
|---|---|
| `OTHER_EPOCH` | Una orden vinculada a época llegó después de que el objeto cambiara de espacio o propietario |
| `OBJECT_GONE` | El objeto destino desapareció o está saliendo |
| `NOT_IN_PLAY` | El servidor retiró el objeto del árbol (también rechaza órdenes esperando tramas) |
| `NOT_CONTROLLED` | El jugador remitente no controla el objeto destino |
| `TOO_MANY` | Superado `commands_per_second` (30) más el margen de ráfaga equivalente |
| `INVALID` | Código de orden desconocido o tipo de argumento incompatible |
| `RESTARTED` | El cliente reconectó tras un cierre inesperado sin su estado previo del mundo (órdenes de trama encoladas antes del cierre) |
| `SLOT_LEFT` | El jugador abandonó la sesión |

Los argumentos están limitados a 255 bytes. Cada paquete lleva hasta 16 órdenes (400 bytes en total) y un cliente
encola hasta 256 órdenes sin acuse. `send_command()` devuelve `0` sin enviar si el objeto no está controlado o la cola
está llena, y registra un error ante llamadas inválidas (invocación en servidor, nombre desconocido, tipos de argumento
erróneos u orden vinculada a época sin objeto destino).

### Elecciones

Las propiedades configurables por el jugador en un objeto controlado (como la altura de salto) se marcan con
`choice = true` en su `NetProperty`:

```gdscript
var jump := NetProperty.of(^":jump_height")
jump.choice = true
schema.properties.append(jump)

# Gancho de validación en servidor (se ejecuta tras comprobar rango y finitud):
session.choice_rule = func(slot: PlayerSlot, node: Node, path: NodePath, value: Variant) -> bool:
	return path != ^":jump_height" or value <= 1.2
```

Los clientes mutan propiedades de elección directamente igual que en partida individual. Cada cambio se transmite
mediante `NetSession.CHOICE_COMMAND` (sujeto a `commands_per_second`) y se ejecuta entre las mismas tramas de entrada
en ambos pares, manteniendo alineadas predicción y repetición. El servidor acepta valores finitos dentro del
`@export_range` de la propiedad que superen `choice_rule`. Los valores rechazados, fuera de rango o que superen 255
bytes se revierten en el cliente y emiten `world.choice_refused(node, path, value)`. Mientras controla el objeto, el
cliente propietario muestra sus propios valores de elección (y un héroe adoptado envía automáticamente sus valores
locales iniciales); los demás clientes —y el propietario tras perder el control— muestran los valores del servidor. Las
propiedades de elección requieren un esquema guiado por entrada, no pueden apuntar a la colocación en raíz y deben
tener audiencia `ALL` u `OWNER`.

Cualquier `Resource` a lo largo de una ruta de elección (por ejemplo,
`^"NavigationMover:settings:sprint_speed_multiplier"`) se duplica automáticamente en el objeto del servidor —y los
recursos a lo largo de toda ruta de propiedad de esquema se duplican en las réplicas del cliente antes de entrar al
árbol (o en `adopt()`)— para que editar una instancia nunca mute un recurso compartido de escena.

## Ajustes

Los valores por defecto en `NetSessionSettings` coinciden tanto en el addon como en la demo:

| Ajuste | Por defecto | Descripción |
|---|---|---|
| `max_players` | `8` | Máximo de jugadores simultáneos, incluido un cliente anfitrión local |
| `lost_after` | `3.0` s | Servidor: tiempo de silencio antes de marcar una ranura como `LOST` (mantenlo mayor que los parones máximos del cliente, como cargas de nivel) |
| `client_lost_after` | `2.0` s | Cliente: silencio o falta de acuses de recibo antes de entrar en `LOST` |
| `reconnect_after` | `3.0` s | Cliente: tiempo de espera en la conexión original tras `LOST` antes de iniciar nuevos intentos de conexión |
| `return_window` | `60.0` s | Periodo de gracia para reclamar una ranura perdida (ambos lados cuentan ticks locales, así que un depurador pausado en servidor conserva la ranura más tiempo del que espera el cliente) |
| `attempt_timeout` | `4.0` s | Cliente: duración de un intento de unión o reconexión (y espera tras saludo); servidor: tiempo límite para conexiones mudas y ranuras sin confirmar |
| `connect_timeout` | `10.0` s | Cliente: presupuesto total de tiempo entre intentos para una conexión inicial |
| `hello_interval` | `0.25` s | Cliente: intervalo de reintento de paquetes de saludo hasta obtener respuesta |
| `busy_slot_window` | `1.0` s | Servidor: ventana de actividad reciente usada para rechazar ejecuciones duplicadas con `SLOT_BUSY` |
| `slot_budget` | `64000` B/s | Servidor: límite de ancho de banda saliente por jugador incluyendo cabeceras (`0` = ilimitado; ignorado para el cliente anfitrión local) |
| `server_budget` | `0` B/s | Servidor: límite total de subida entre todos los jugadores (`0` = ilimitado) |
| `return_file` | `user://net_return.cfg` | Cliente: ruta al archivo de token de recuperación tras cierre inesperado (vacía desactiva el retorno) |
| `peers_per_player` | `3` | Multiplicador del grupo de pares ENet por ranura de `max_players` en anfitriones a la escucha |
| `interpolation_delay` | `0.1` s | Cliente: retardo de renderizado de réplicas detrás del tiempo del servidor (mayor absorbe más variación/pérdida; menor reduce latencia; debe superar `poll_ticks` + latencia en propiedades interpoladas; forzado a 1 tick sobre loopback en memoria) |
| `input_queue_frames` | `3` | Servidor: profundidad objetivo del búfer de variación por objeto controlado antes de ponerse al día (mayor = más fluido con variación; menor = menor latencia) |
| `input_idle_time` | `0.5` s | Servidor: espera antes de aplicar entrada neutra cuando dejan de llegar tramas (`0` = inmediato) |
| `commands_per_second` | `30` | Servidor: límite de tasa de órdenes por jugador con un margen de ráfaga igual (el exceso se rechaza con `TOO_MANY`) |

`NetSession` registra advertencias al iniciar ante ajustes contradictorios —como un `return_window` menor que
`client_lost_after + reconnect_after`, o un presupuesto por debajo de `8000` B/s (apenas mayor que las cabeceras de
paquete)— y los clientes advierten una vez por tipo u objeto de nivel cuyo periodo de sondeo interpolado supera
`interpolation_delay`.

## Cifrado (DTLS)

Por defecto, ENet envía paquetes UDP en texto plano. En una red compartida (Wi-Fi pública, LAN o un router no
confiable), cualquiera que escuche el tráfico podría leer paquetes o capturar el token de ranura para recuperación tras
cierre inesperado de un jugador (`NetReturnFile`) y apoderarse de su ranura.

`ENetTransport` admite el protocolo **DTLS** integrado en Godot (Datagram Transport Layer Security, el equivalente UDP
de HTTPS) mediante dos propiedades opcionales:

- `tls_options: TLSOptions` — `null` por defecto (sin cifrado). Pasa `TLSOptions.server(key, certificate)` en un
  transporte de servidor a la escucha y `TLSOptions.client(trusted_chain)` (o `TLSOptions.client_unsafe()` durante
  pruebas locales) en un transporte de cliente.
- `tls_hostname: String` — nombre de host opcional del certificado que verifica un cliente validado. Si está vacío,
  el transporte usa la dirección del servidor pasada a `start_client()` (o guardada en `NetReturnFile`).

`ENetTransport.create_host()` valida el rol de `TLSOptions` (servidor frente a cliente) y comprueba que un servidor
tenga tanto clave privada como certificado antes de habilitar DTLS, devolviendo `null` con un mensaje claro en
`get_error()` si hay un error de configuración. Los transportes cifrados añaden `(DTLS)` en `describe()`. Ambos
extremos deben coincidir: un cliente en texto plano no puede unirse a un servidor DTLS (el saludo caduca con
`CONNECT_FAILED`) y `LoopbackNetwork` permanece sin cifrar en memoria.

### Qué protege DTLS

Dos configuraciones distintas de certificados ofrecen dos niveles de protección:

| Configuración | Protege contra escucha pasiva y robo de tokens | Protege contra suplantación activa de servidor (MITM) | Uso habitual |
|---|---|---|---|
| **Certificado autofirmado** (`TLSOptions.client_unsafe()`) | Sí: todos los paquetes UDP y tokens de ranura viajan cifrados por la red | No: el cliente no verifica la identidad del servidor frente a una autoridad de confianza | Juego local, partidas en LAN y la demo sin nombre de dominio |
| **Certificado verificado por CA** (`TLSOptions.client(ca_chain)`) | Sí: todos los paquetes UDP y tokens de ranura viajan cifrados por la red | Sí: el cliente verifica la cadena de certificados y el nombre de host del servidor | Servidores en producción con dominio y certificado de confianza |

### Integrar DTLS en tu juego

```gdscript
# Servidor: carga tu clave privada y la cadena de certificados X.509.
var key := CryptoKey.new()
key.load("res://certs/server.key")
var cert := X509Certificate.new()
cert.load("res://certs/server.crt")

var server_transport := ENetTransport.new(7777)
server_transport.tls_options = TLSOptions.server(key, cert)
session.start_server([server_transport])

# Cliente: verifica el certificado del servidor con tu cadena CA de confianza (o las CA del sistema si es null).
var ca := X509Certificate.new()
ca.load("res://certs/ca.crt")

var client_transport := ENetTransport.new()
client_transport.tls_options = TLSOptions.client(ca)
client_transport.tls_hostname = "game.example.com"
session.start_client(client_transport, "game.example.com", 7777, "Wanderer")
```

### Cómo configura el cifrado la demo

En el repositorio de la demo (`gdscript/network/demo_net_tls.gd`), el cifrado es opcional para que los jugadores nunca
tengan que configurar certificados manualmente:

- Al abrir por primera vez `gdscript/network/net_launcher.tscn`, un diálogo único pregunta si quieres configurar DTLS
  ahora. Elegir **No** guarda `network/dtls_prompted` en `user://settings.cfg` (se conserva incluso al pulsar
  **Restablecer todo**) y no vuelve a preguntar. El modo de un jugador (`gdscript/boot.tscn`) corre en memoria y nunca
  muestra este aviso.
- Elegir **Sí, configurar** genera una clave RSA local de 2048 bits y un certificado autofirmado usando la clase
  integrada `Crypto` de Godot, los guarda en `user://net_dtls.key` y `user://net_dtls.crt`, y activa
  `network/dtls_enabled`.
- Si falla la creación o el guardado del certificado (por ejemplo, bloqueado por un antivirus o permisos de carpeta),
  la demo nunca falla ni bloquea el juego: el cifrado queda desactivado, un mensaje de error indica ir a
  **Configuración (F10) → Red** para reintentarlo más tarde y el lanzador continúa con normalidad.
- Cuando `network/dtls_enabled` está activado, los servidores nunca pasan silenciosamente a texto plano si falta el
  archivo del certificado o no puede leerse; el lanzador advierte al jugador y ofrece **Abrir configuración de red**
  para recrear el certificado o desactivar el cifrado.
- Opciones de línea de comandos para servidores dedicados y pruebas: `--dtls` / `--no-dtls`, `--cert <path>`,
  `--key <path>`, `--ca <path>` (cambia el cliente de la demo a `TLSOptions.client()` verificado) y
  `--tls-hostname <name>`.

## Depuración

`NetSession.get_debug_facts()` devuelve lo que está haciendo la red de la sesión en este momento como valores simples
(números, cadenas, y arreglos y diccionarios de ellos, con claves de cadena), listos para `JSON.stringify()`. Las
pérdidas se calculan a partir de los propios números de paquete del flujo, y los bytes corresponden a los paquetes del
flujo sin las cabeceras del transporte, así que los datos se leen igual sobre ENet y sobre loopback. Mientras la sesión
no está en ejecución, solo están presentes `state` y `close_reason`.

| Clave | Lado | Significado |
|---|---|---|
| `role`, `state`, `tick`, `tick_rate`, `paused` | ambos | `"server"` o `"client"`, el estado de la sesión, su tick, los ticks de física por segundo y si el árbol está en pausa |
| `net_time_usec` | ambos | `mean`, `p99` y `max` en microsegundos del trabajo propio de la sesión por fotograma de física durante los últimos 5 s |
| `round_trip_ms` | ambos, por jugador en el servidor | Tiempo de ida y vuelta en milisegundos; −1 antes de la primera muestra |
| `loss_in_pct`, `loss_out_pct`, `late_in_pct` | ambos, por jugador en el servidor | Porcentaje de paquetes perdidos entre los últimos 32: de los que envió el otro lado y de los que envió este lado (según los acuses de recibo); −1 antes del primer paquete. El cliente solo usa los paquetes más recientes del servidor: uno que llega después de otro más nuevo no se pierde sino que llega tarde (`late_in_pct`, 0 en el servidor). El cliente no acusa recibo de él, así que en el servidor cuenta en `loss_out_pct` |
| `packets_out_s`, `bytes_out_s`, `packets_in_s`, `bytes_in_s` | ambos, por jugador en el servidor | Paquetes y bytes del flujo en el último segundo completo |
| `packets_out`, `bytes_out`, `packets_in`, `bytes_in` | ambos, por jugador en el servidor | Totales desde el inicio de la conexión |
| `spaces` | ambos | `id`, `key`, `state` y número de `objects` activos de cada espacio |
| `slots` | servidor | Una entrada por jugador: `id`, `name`, `state`, `epoch`, `local`, `connected`, `dropped_frames`, `commands_run`, `commands_refused`, las claves de flujo anteriores y las claves siguientes |
| `budget_use_pct` | servidor, por jugador | Porcentaje de `slot_budget` que ocuparon los paquetes del jugador en el último segundo; −1 sin presupuesto o para un jugador local |
| `seen`, `waiting`, `followed`, `frames_queued` | servidor, por jugador | Objetos en la vista del jugador, los que aún tienen datos por enviar, el nivel que sigue el jugador y los fotogramas de entrada en espera por número de objeto |
| `objects`, `digest` | servidor, por jugador | Lo que debería tener la partida del jugador: el número de objetos y un resumen de sus identidades |
| `joining`, `unknown_connections`, `objects` | servidor | Jugadores en proceso de entrada, conexiones que aún no se han identificado y todos los objetos de red |
| `slot`, `name`, `attempt` | cliente | Plaza del jugador, nombre e intento de conexión |
| `buffer_ticks`, `display_delay_ticks` | cliente | Cuánto se adelanta el estado más reciente del servidor respecto al tick de visualización (por debajo de cero, las réplicas esperan por él) y el retardo objetivo de visualización |
| `copies` | cliente | Réplicas por rol: `controlled`, `predicted` y `observer` |
| `objects`, `digest`, `followed` | cliente | Réplicas mantenidas, el resumen de sus identidades y el último nivel anunciado |
| `corrections`, `last_correction_m`, `last_correction_reason` | cliente | Correcciones de predicción, magnitud de la última en metros y qué difería |
| `set_back`, `resent_differ` | cliente | Réplicas modificadas fuera de la red y devueltas atrás, y estados reenviados que diferían de la réplica |
| `commands_sent`, `commands_waiting`, `frames_waiting` | cliente | Órdenes enviadas, las que aún no se han confirmado y los fotogramas de entrada aún sin confirmar |

Un resumen son los primeros 12 dígitos hexadecimales de un hash MD5 sobre el número, propietario, espacio y época de
cada objeto, ordenados por número: cuando el `digest` de un jugador en el servidor coincide con el del cliente, ambos
concuerdan en qué objetos tiene el jugador y a quién pertenecen. Un objeto de nivel que queda fuera de juego en el
servidor conserva su última identidad en el nivel del cliente, así que si su propietario o época cambian mientras está
fuera de juego, ambos resúmenes diferirán hasta que regrese.

`NetSession.get_debug_log()` devuelve los últimos 128 sucesos del protocolo de la sesión, del más antiguo al más
reciente, cada uno tras el tick de sesión en que ocurrió: estados de sesión e intentos, rechazos y desconexiones,
jugadores que entran, se pierden, regresan y salen, órdenes rechazadas, niveles anunciados, completados y eliminados,
correcciones de predicción y réplicas devueltas atrás. El registro se conserva entre inicios de la sesión.

En el repositorio de la demo, una comprobación fallida imprime los datos y el registro de cada sesión del árbol
(consulta [Pruebas](../../../docs/es/testing.md)), y la demo muestra los datos en un panel de depuración: **F3**
(`toggle_net_debug`) o `--net-debug` en la línea de comandos. La partida de un jugador muestra su conexión, réplicas,
predicciones y órdenes; un servidor, y la partida de un host, también listan los jugadores.

## Pruebas

En el repositorio de la demo, todas las suites de red son opcionales y se ejecutan automáticamente mediante
`tests/run_checks.gd` cuando este addon está presente:

- `tests/net_transport_checks.gd`: fallos de red loopback con semilla, pérdida de paquetes en el saludo y conexiones
  sin confirmar, grupos de pares llenos, códigos de desconexión y reinicios silenciosos.
- `tests/net_session_checks.gd`: conexión, deduplicación de nombres, rechazos, salida, parada, cortes unidireccionales
  y bidireccionales, servidores multitransporte, carreras de intentos de reconexión (20 semillas), vencimiento de
  tiempos límite, `SLOT_BUSY` (también para una ejecución anterior que despierta después de que otra más reciente tomara
  su ranura), recuperación tras cierre inesperado mediante `NetReturnFile` (un retorno fallido conserva el archivo),
  pérdida de paquetes en la conexión inicial, recuperación de servidor lleno con pares semiabiertos, la cuenta atrás
  sobre un enlace unidireccional, un error de protocolo del cliente, una salida en el mismo tick en que una reconexión
  envía su saludo, una sesión que su propia señal quita del árbol, sincronización de tabla de jugadores y propiedad de
  la pausa con y sin jugadores remotos.
- `tests/net_overlay_checks.gd`: estados del panel, cuenta atrás con reserva de RTT, clics en **Salir** en todos los
  estados (también en pausa) sin activación accidental de Space/Enter, motivos de cierre, mensajes de cierre
  personalizados y reinicio desde `finished`.
- `tests/net_enet_checks.gd`: transporte ENet real en el mismo proceso cubriendo ciclo de vida de réplicas, dos
  jugadores en un nivel, objetos móviles, pasajeros en portadores, filtrado por audiencia, tramas de entrada, órdenes y
  cifrado DTLS (validación de roles, clientes verificados y con certificado autofirmado, paquetes completos
  `NetHost.MAX_PAYLOAD` de 1200 bytes, rechazo por discrepancia entre texto plano y DTLS, y retorno tras cierre
  inesperado sobre DTLS).
- `tests/net_world_checks.gd` y `tests/net_world_random_checks.gd`: validación de catálogos, hashing, jerarquías de
  aparición/desaparición, propiedad/control, rondas de aplicación, `free()`/`queue_free()`, apagado en medio de
  retrollamadas, espacios, traslados, visibilidad, operaciones y 50 escenarios aleatorios con semilla de 240 ticks
  que verifican en cada tick la coherencia entre árbol y registro, que cada objeto recibe sus retrollamadas de aparición
  y de desaparición como mucho una vez y en ese orden, y cero nodos huérfanos.
- `tests/net_stream_checks.gd`, `tests/net_command_checks.gd` y `tests/net_stream_random_checks.gd`: cuantización, reloj
  y retardo de 1 tick en loopback, objetos efímeros, lápidas, vistas que olvidan los objetos desaparecidos, seguimiento
  de niveles y discrepancias de hash, transformaciones relativas al espacio, retorno tras cierre inesperado sin estado
  de mundo, eventos, presupuestos/prioridades, resincronizaciones en inactividad, portadores, `poll_ticks` y
  `mark_dirty()`, estado de códec, orden/rechazos de órdenes, descarte de tramas por reloj rápido y 50 escenarios
  aleatorios con semilla de 600 ticks y cuatro clientes bajo pérdida de paquetes, desorden, duplicación, cortes, cierres
  inesperados, relojes rápidos y presupuestos ajustados. Tras cada periodo tranquilo, las réplicas de cada cliente son
  exactamente los objetos que ve su jugador, con el propietario, el espacio, la época, el rol, el portador y los valores
  del servidor; ningún evento se muestra dos veces; y cada orden se ejecutó o se rechazó exactamente una vez.

## Límites

- ENet comprime los paquetes con su codificador de rango por defecto (`ENetTransport.compression`), lo que reduce
  alrededor de un tercio los bytes enviados por la red. Un servidor y sus jugadores deben usar el mismo modo: ENet
  envía un paquete comprimido solo cuando eso lo hace más pequeño, así que con modos distintos un jugador puede llegar
  a unirse y luego perder la conexión.
- El cifrado es opcional: cuando `ENetTransport.tls_options` es `null`, ENet envía paquetes y tokens de ranura en texto
  plano. Con DTLS habilitado mediante un certificado autofirmado (`TLSOptions.client_unsafe()`), el tráfico queda
  protegido contra escuchas en redes compartidas, mientras que evitar la suplantación activa del servidor (MITM)
  requiere un certificado de confianza y `TLSOptions.client()`.
- Servidor y clientes deben ejecutar la misma frecuencia de ticks de física porque los plazos y secuencias se cuentan
  en ticks.
- Los paquetes que llegan junto con la desconexión de un par se descartan (igual que en ENet); transmite los motivos de
  desconexión mediante `NetPackets.Code`.
- La predicción solo se aplica cuando el códec de un objeto controlado predice (`NetStateCodec.predicts()`) y no está
  viajando sobre un portador; de lo contrario muestra el estado del servidor (`CONTROLLED`), retrasado por el tiempo de
  ida y vuelta más `interpolation_delay`.
- El coste de CPU del flujo escala con las llamadas GDScript por objeto modificado en el servidor y por réplica móvil
  en el cliente. En una compilación release a 60 Hz en portátil, 4 jugadores con 1000 objetos en red (100 móviles,
  sondeados cada 2 ticks) consumieron ~4 ms/tick en el servidor y ~3.3 ms/tick por cliente. Cantidades mayores se
  benefician de un `poll_ticks` más alto o una `priority` más baja.
- Con el `slot_budget` por defecto de 64000 B/s y 60 ticks/s, un flujo de cliente transporta aproximadamente 45 estados
  de objetos móviles por tick (~22 bytes cada uno); cantidades mayores comparten el ancho de banda por rotación de
  prioridad.
- Cada cliente sigue un espacio de nivel a la vez.
- `add_space()` instancia en el servidor una copia temporal fuera del árbol de la escena del nivel para capturar los
  valores base (sin invocar `_ready()`).
- Los nodos en red anidados dentro de tipos generados en ejecución no se rastrean como objetos en red independientes;
  los nodos en red anidados dentro de objetos precolocados de un nivel sí se rastrean y se trasladan o desaparecen con
  su padre.
- Mientras el árbol está pausado, las fases de aplicación no se ejecutan: las solicitudes esperan al primer tick sin
  pausa y los plazos de operación (contados en ticks de sesión) se pausan en consecuencia.

---

*Esta página corresponde a Iso & Orbit 2.0.1.*
