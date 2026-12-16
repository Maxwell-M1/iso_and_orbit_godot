<!-- translation of docs/en/testing.md @ 4b452591aca2 -->
# Pruebas

[← Índice de documentación](index.md)

> Esta es una traducción del [original en inglés](../en/testing.md). Si hay diferencias, la versión en inglés es la
> correcta.

La suite de pruebas ejecuta la demo en modo headless con eventos de entrada reales y física real, comparando los
resultados medidos con las tolerancias esperadas.

```bash
godot --headless --fixed-fps 60 --path . --script res://tests/run_checks.gd
```

Sustituye `godot` por tu ejecutable de Godot 4.7.2 o 4.8. En Windows, usa la compilación `_console.exe`: la normal se
separa de la terminal, así que no ves ninguna salida ni obtienes código de salida. En un clonado limpio, importa el
proyecto una vez primero, ya sea en el editor o mediante `godot --headless --path . --import`.

Puedes invocar el ejecutable por ruta completa sin añadirlo a `PATH` (en PowerShell, antepone `&` a la ruta entre
comillas):

```powershell
& 'C:\path\to\Godot_console.exe' --headless --fixed-fps 60 --path . --script res://tests/run_checks.gd
```

Para ejecutar solo suites concretas (por ejemplo, al editar código de cámara o entrada), pasa subcadenas de nombre
después de `--`:

```bash
godot --headless --fixed-fps 60 --path . --script res://tests/run_checks.gd -- camera input
```

El ejecutor sale con código `1` si falla cualquier comprobación o aparece algún error o advertencia inesperados del
motor o de scripts, e imprime al final el recuento de éxitos y fallos por suite.

## Paquetes de addons

Una ejecución completa empieza por las comprobaciones de paquetes; ejecuta solo esas con
`godot --headless --path . --script res://tests/run_checks.gd -- package`. El grafo de dependencias contrasta cada
`module.json` (ID, tipo, versión, dependencias: sin ciclos, sin entradas sin usar, y un adaptador depende exactamente de
los dos addons independientes de su nombre) con las referencias tipadas y las rutas literales `res://` y `uid://` de los
archivos del addon. Después, cada addon se copia en un proyecto nuevo solo con sus dependencias declaradas y se
importa, y todo archivo `.gd`, `.tscn` y `.tres` que contenga debe cargarse (los scripts no abstractos y las escenas
deben poder instanciarse); los dos addons de cada adaptador también se cargan juntos sin ese adaptador. La propia demo
se comprueba sin su parte de red: se importa una copia del proyecto sin el addon `network`, sin los addons que dependen
de él, sin `gdscript/network/` y sin las comprobaciones de red; todos los archivos `.gd`, `.tscn` y `.tres` deben
cargarse, la escena de arranque debe iniciar el juego sin red y la ventana de configuración debe ocultar su pestaña
**Red**. Unos controles negativos confirman que las comprobaciones detectan referencias no declaradas, recursos
faltantes y cualquier referencia al addon de red que quede en la demo. Los proyectos aislados y sus registros se
escriben en `.godot/package-checks/`; una ejecución exitosa los elimina.

Las comprobaciones de paquetes y de carga de niveles inician procesos hijos de Godot con el mismo ejecutable que ejecuta
las comprobaciones. Para ejecutarlas a través de otro lanzador, establece para el proceso de pruebas
`ISO_ORBIT_TEST_GODOT_COMMAND` con un arreglo JSON del ejecutable seguido de sus argumentos de prefijo; el ejecutor
añade los argumentos de Godot. El lanzador debe transmitir el código de salida de Godot y conservar su salida y su
archivo de registro.

Las escenas generadas y los archivos de configuración de prueba van a un directorio propio de cada proceso de prueba
dentro de `.godot/check-fixtures/`.

## Suites

Las suites se ejecutan en el orden declarado en `tests/run_checks.gd`, compartiendo una única escena principal. Usa
filtros concretos mientras iteras y ejecuta la suite completa antes de integrar cambios entre sistemas.

| Suite | Cobertura principal |
|---|---|
| `movement_checks.gd` | Aceleración, frenado, reorientación de objetivo, giro, destinos alcanzables e inalcanzables, rutas con obstáculos, rampas, bordes y `NavigationMover.get_distance_left()` (justo después de `move_to()`, la distancia en línea recta al nuevo destino, nunca lo que queda de la ruta anterior) |
| `world_checks.gd` | Navegación del terreno de la demo, áreas `PointOfInterest` (incluido aislamiento multimundo con `own_world_only`), colisiones de PNJ de puntos de interés y fila de aspectos del héroe |
| `hero_look_checks.gd` | Cambio entre los diez aspectos del héroe, colocación del equipo, `OccludedSilhouette` y `HandSway` |
| `character_actions_checks.gd` | Esprint y fatiga, entrada `HOLD`/`TOGGLE`, reasignación y liberación de modificadores, búfer de salto, margen tras dejar un borde (coyote time), anulaciones de caída, señales del personaje y `CharacterSounds` |
| `character_state_checks.gd` | Advertencias de configuración, consultas de estado/animación, `GroundSurface` y `get_ground_normal()`/`get_ground_angle()`, `LedgeGuard.constraining_changed`/`is_constraining()`, escaleras/pendientes, teletransporte, `CharacterHover`, interpolación, `Engine.time_scale = 0` y `CharacterMonitor` (incluido cambio de `character` en ejecución) |
| `replay_checks.gd` | Simulación externa `MANUAL` determinista, grabación/reproducción de órdenes, captura/restauración de instantáneas con margen de 0,1 mm, reconciliación emparejada de contacto con el suelo, `LedgeGuard` tras un estado restaurado y ticks repetidos (sin señal al restaurar, y después solo un cambio respecto a lo último notificado), componentes de tick de `CharacterHover`, serialización binaria (`FULL`/`OWNER`/`VISIBLE`, rechazo de búfer corrupto), reproducción de instantáneas `REPLICA` (incluidas consultas de pendiente del suelo) y un `CharacterMonitor` bajo su personaje que se conecta una sola vez |
| `drive_checks.gd` | Implementación personalizada de `CharacterDrive`, escalado de esprint/mezcla, reinicio al teletransportar, limpieza sin fugas de estado de la fuente de movimiento, advertencias de `NavigationMoverDrive` y diagnóstico de migración de `GroundCharacter.mover` heredado |
| `input_checks.gd` | Clic izq. frente a mantener Clic izq., orden de pulsación de Clic izq./Clic der., modos `STEER` y `FOLLOW_POINT`, `hold_ended`/`is_holding()` (también cuando una liberación y una nueva pulsación llegan entre dos ticks), `get_hold_steer()`/`hold_steer_changed` para cada tipo de pulsación mantenida, modos de teclas Clic der. + WASD, captura/ocultación de cursor, `cancel()`, `ClickMarker` alineado a pendiente y acciones faltantes de **Input Map** (Mapa de Entrada) |
| `camera_checks.gd` | Órbita con Clic der. (`rotating_changed`), zoom con rueda del ratón, seguimiento a distintas frecuencias de fotogramas/ticks, protecciones ante giro brusco y carreras hacia la cámara, espera tras orbitar, Clic izq. sin interrumpir, alineación de pitch/zoom/altura, perfiles de encuadre (curvas que coinciden con los ajustes del rig, cualquier dominio de curva, retirada durante la partida, curvas vacías guardadas) y `snap()` |
| `camera_arm_checks.gd` | Distancia libre ante paredes/obstáculos, máscaras de colisión, `ignored_groups`, acercamiento opcional por oclusión, `get_fade()` y limpieza de transparencia en tiempo de ejecución al cambiar `fade_target` (cambiar `fade_target` estando desvanecido vuelve transparente al nuevo objetivo de inmediato y opaco al anterior) |
| `settings_window_checks.gd` | Ciclo de vida de pausa/foco, todas las pestañas de configuración, mapeo de propiedades de `SettingsApplier`, la lista de perfiles de cámara (incluido un perfil que ya no existe), bloqueo de controles dependientes, escala de interfaz, **Restablecer todo** y cerrar/guardar |
| `image_settings_checks.gd` | Preajustes Clásico (1.3.0) y Actual, clonado privado de entorno, ajustes manuales en pausa, controles bloqueados, memoria de pestaña/desplazamiento, restablecimiento, persistencia, valores mal formados y viajes de nivel |
| `graphics_settings_checks.gd` | Valores base de proyecto/viewport, todos los controles de viewport/RenderingServer/sol, bloqueos de FSR/TAA/supermuestreo, mezcla de cascadas de sombra e inicio de desvanecimiento, restablecimiento y viajes de nivel |
| `localization_checks.gd` | Cobertura de traducción en todos los archivos `.po`, tokens `{action}` preservados, cambio de idioma al vuelo, formateo de acciones reasignadas para las 12 acciones, descripciones/ventanas/consejos de carga abiertos y catálogos de interfaz de red |
| `debug_panels_checks.gd` | Rutas en los datos, formatos, unidades y colores de evaluación; espacios de ancho fijo que mantienen el tamaño del panel en cualquier idioma de la interfaz; lectura solo mientras se muestra y redibujado solo ante cambios; tamaños de texto en píxeles de la pantalla con cualquier escala de la interfaz y un único ajuste de tamaño para todos los paneles; los valores del motor; una acción de alternancia compartida; advertencias del diseño; gráficas, tablas y finales de registro; vistas previas de diseños; el dock; ningún ciclo entre los scripts del paquete |
| `updates_checks.gd` | Comparación Semver en simulaciones de GitHub y Godot Asset Store, gestión de errores, distintivo de la pestaña **Actualizaciones** y comprobación opcional al iniciar (sin conexión, sin llamadas de red) |
| `level_checks.gd` | Búsqueda de `SpawnPoint` y reservas multicuerpo `find_free_place()`, avisos de acción, la disolución del héroe antes de que una plataforma viaje y su regreso entero cuando el viaje falla o nadie lo responde, un cambio anulado que devuelve la interfaz, los controles y el aviso de acción, progreso y propiedad de pausa de `LoadingScreen`, intercambios en hilo, estado del héroe conservado, recuperación ante fallos, transiciones retenidas y canceladas, aislamiento multimundo de `LevelSet` y `let_input_through()` |
| `level_load_leak_checks.gd` | `tests/boot_probe.gd` inicia la demo en un proceso separado y sale cuando ya se puede mover al héroe. `tests/level_load_probe.gd` carga cada nivel por separado con `LevelSet` y `LevelHost`. Ambas pruebas detectan errores, advertencias y recursos que quedan en memoria al salir. [Problemas conocidos](known-issues.md#archivos-del-proyecto) |
| `things_checks.gd` | Palanca y brasero (E, modificadores, Clic izq., alcance, `user_group`, estado directo de réplica), sus cuerpos sólidos (movibles y redimensionables por instancia, bloquean el movimiento manual), aproximaciones a la palanca desde ocho lados que se detienen fuera de su base sin oscilar, rutas de navegación que dejan sitio a la cápsula, rutas editadas alrededor del brasero y alrededor de la palanca de este a oeste y por la otra diagonal, avisos de acción priorizados de palanca + portal y velero en bucle de Isla Solitaria, cuyos patrones se mueven con él |
| `cursors_checks.gd` | Horneado de `CursorStyle` (acotado a 16–256 px, recortes de `AtlasTexture`, los píxeles exactos de las imágenes de cursor sin pérdida, escalado del punto activo), escala de pantalla (el DPI de la pantalla en Windows, puntos lógicos de macOS) y su cambio, un controlador movido a otro padre, actualización estática/animada de `CursorController`, `fps`/`loop`, reinicio al cambiar de forma, gestión de formas duplicadas y advertencias de configuración |
| `interactables_checks.gd` | Elegibilidad y rechazos de `Interactable`, restauración no destructiva de `material_overlay`, descubrimiento dinámico de mallas, prioridad/oclusión/supresión/actualización con cursor inmóvil en `InteractablePointer`, activación inmediata/a distancia/en persecución, cancelaciones y alcanzabilidad en `ClickToInteract`, modos de interacción y resaltado cercano, el viaje por las plataformas al Patio de interacción y de vuelta, sus 8 estaciones de demostración, nodos movidos a otro padre, el ajuste del panel de depuración, `InteractableDebugView` en mundo vacío y 130 invariantes aleatorios con semilla |
| `patrol_checks.gd` | Patrullas del Caballero y el Explorador, muestreo **Bake Interval** de curva, esperas de punto de ruta/ciclo, detección de bloqueador frontal (`state_changed`, `get_blocker()`, `blocked_long_enough`), giro hacia el bloqueador de `PatrolActor`, las palabras del Caballero, que conservan su fila mientras el aviso para hablar con él aparece y desaparece, rutas suministradas por script y advertencias de enlace faltante |
| `editor_authoring_checks.gd` | `LocomotionSettings` compartidos/sustituidos, `SettingsApplier.use_saved_settings`, `initial_level`, advertencias de configuración, redimensionado/materiales/anclas animadas de `StaticProp` completo, conmutación del ángulo de seguimiento de cámara y el editor de encuadre (geometría de la vista, arrastre, añadir y quitar puntos, datos para deshacer, el deslizador de vista previa) |
| `resource_checks.gd` | Conformidad de `shared/` con [shared/README.es.md](../../shared/README.es.md): ningún recurso que nada use fuera de las pruebas, ningún material de malla tapado por una sobrescritura, modelos `.glb` sin imágenes, modelos importados sin cambios internos, materiales con nombre de los modelos del mundo vinculados a los archivos `.tres` correspondientes al importar, referencias (incluidos los ajustes de importación) solo en la dirección `levels/` → `props/` → `materials/` → `textures/` y `shaders/`, ninguna referencia de `shared/` a `gdscript/` salvo las citadas en [Problemas conocidos](known-issues.md#archivos-del-proyecto), texturas `.webp` de potencia de dos dentro de los límites de tamaño con compresión VRAM, mipmaps e importación correcta de mapas de normales, y como mucho 30 archivos `.tres` en `shared/world/materials/`; en todo el proyecto, las escenas y los recursos solo tienen claves de metadatos conocidas |

Las comprobaciones de regresión de estas suites también ejercitan áreas de interacción de prefabs independientes de
`dimensions` de `StaticProp`, desconexión inmediata de devoluciones de llamada de navegación al salir del host,
cancelaciones a mitad de transición y reutilización del host retenido, un host de niveles o un conjunto de niveles
liberado a mitad de carga que recupera la carga del cargador, transferencias de host de portales, reconstrucciones de
`NavigationMover` desconectado tras cambios de mapa, reservas de aparición rotadas/desplazadas (también para una base
futura explícita), orden de anulaciones de caída de igual prioridad entre repeticiones y serialización, objetos
interactuables retirados en el mismo fotograma en que se añadieron, y limpieza de pausa/foco de `UiRoot` fuera del
árbol.

Al probar configuraciones de entrada o cámara, empieza por `-- movement character_actions input camera settings_window`
(`camera` coincide tanto con `camera_checks` como con `camera_arm_checks`). Que pasen las pruebas de este repositorio no
verifica la transferencia en tu propio proyecto: ejecuta siempre también los
[pasos de verificación de la transferencia](integration.md#transferir-el-héroe-de-la-demo-a-tu-proyecto) en tu proyecto
destino.

## Frecuencias de física y suites opcionales

Las suites `movement`, `character_actions`, `character_state`, `replay` y `drive` también pasan con Jolt Physics a 25
ticks de física / 60 fotogramas por segundo y a 60 / 240, así como con `GodotPhysics3D` a 60 / 60. Todas las
comprobaciones derivan la duración de tick desde `Engine.physics_ticks_per_second` y esperan los desvanecimientos en
tiempo de juego.

Para probar una configuración de física alternativa, cierra primero el editor de Godot y crea un archivo temporal
`override.cfg` en la raíz del proyecto:

```ini
[physics]
common/physics_ticks_per_second=25
```

Ejecuta con `--fixed-fps 60 -- movement character_actions character_state replay drive` (para 60 / 240, usa `60` y
`--fixed-fps 240`; para `GodotPhysics3D`, añade `3d/physics_engine="GodotPhysics3D"` bajo `[physics]` con
`--fixed-fps 60`). Borra `override.cfg` antes de volver a abrir el editor para que no altere sus ajustes de inicio.

`replay`, `net_character`, `net_prediction`, `net_choice` y `net_command` también pasan tanto en Jolt como en
`GodotPhysics3D` a 60 / 60, 25 / 60, 60 / 240 y 60 / 20 (`--fixed-fps 20`, ejecutando 3 ticks por fotograma).

Las suites de paquetes opcionales se registran en `OPTIONAL_SUITES` dentro de `tests/run_checks.gd` y se ejecutan
automáticamente cuando sus archivos están presentes (omitir un addon opcional solo omite sus suites):

| Suite | Cobertura principal |
|---|---|
| `net_transport_checks.gd` | Latencia, pérdida de paquetes, fluctuación, duplicados, ráfagas y cortes en `LoopbackNetwork` (con semilla/repetibles), saludo en 3 vías, limpieza de semiabiertas, rechazo con cupo lleno, códigos de desconexión, reinicios silenciosos y límites de tamaño |
| `net_session_checks.gd` | Validación de paquetes, nombres únicos, unión/lleno/versión distinta/salida/parada, enlaces unidireccionales y carreras de reconexión en 20 semillas de red mala, la cuenta atrás sobre un enlace que sigue siendo unidireccional, un error de protocolo del cliente que termina su ranura al instante, una salida en el mismo tick en que una reconexión envía su saludo, una ejecución anterior del juego rechazada cuando otra más reciente ya tomó su ranura, retorno tras fallo mediante `NetReturnFile` (un retorno que nunca llega al servidor conserva el archivo), una sesión que su propia señal saca del árbol a mitad de tick, exactitud de tabla de jugadores, coordinación de pausa de host/un jugador, y datos y registro de depuración (tasas por segundo, pérdidas según números de paquete, totales, valores listos para JSON y el registro de 128 líneas) |
| `net_enet_checks.gd` | `ENetTransport` real en `127.0.0.1`: uniones, rechazos, réplicas de red, 40 objetos en movimiento, transporte portador/pasajero, replicación propietario frente a observador, flujos de entrada por tick, órdenes ordenadas y cifrado DTLS (validación, clientes verificados y sin verificar, carga útil máxima de 1200 bytes, rechazo por discrepancia y retorno tras fallo) |
| `net_world_checks.gd` | `NetWorld` del servidor: validación de catálogo y hash de esquemas, transformación/parámetros previos al árbol, apariciones por lotes, desapariciones anidadas, propietarios/épocas, notificaciones reentrantes, liberaciones manuales, ciclo de vida de espacios, visibilidad y finalización/cancelación de `NetOperation` |
| `net_world_random_checks.gd` | 50 escenarios aleatorios con semilla de 240 ticks que ejercitan uniones/pérdidas, mutaciones aleatorias, liberaciones manuales de nodos y reinicios del servidor verificando paridad árbol/registro y orden estricto de notificaciones de aparición/desaparición |
| `net_stream_checks.gd` | Todos los tipos de propiedades, cuantización, ajuste cíclico de ángulos/periodos, rechazo de corrupción, RTT/tick de visualización, deltas fiables, objetos efímeros, vistas que no guardan nada de los objetos desaparecidos, réplicas de red, interpolación/ajuste de teletransporte, sincronización delta de archivos de escena, traspasos de propietario, presupuestos de interés, portadores, códecs personalizados, adopción del héroe y resúmenes de identidad |
| `net_stream_random_checks.gd` | 50 escenarios aleatorios con semilla de 600 ticks y 4 clientes con latencia, fluctuación, pérdida, duplicados, cortes, caídas/reconexiones de cliente, presupuestos estrechos de ancho de banda y relojes de cliente adelantados, verificando paridad de réplicas, resúmenes de identidad, entrega de órdenes y predicción en cliente |
| `net_command_checks.gd` | Validación de tabla de órdenes compartida, ejecución ordenada sobre enlaces con pérdida, rechazos por época obsoleta/propiedad/inundación, puesta al día de red y limitación de entrada con reloj adelantado |
| `net_character_checks.gd` | `adapter_ground_character_to_network` entre mundos aislados de servidor/cliente: replicación de patrullas PNJ (pasos, saltos, aterrizajes, estados), replicación de movimiento del jugador + resistencia, bloqueos/tiempos de espera de entrada, fotogramas de entrada mal formados, límites de ráfaga y adopción/estacionamiento del héroe |
| `net_prediction_checks.gd` | Predicción del héroe en cliente sobre red loopback y ENet real: carreras sin correcciones con fluctuación/pérdida, corrección por obstáculo solo en servidor con suavizado visual, repeticiones de dirección/salto/elevación de flotación en mitad de corrección, ascensores móviles, cortes de paquetes, teletransportes silenciosos y traspaso de héroe quieto |
| `net_choice_checks.gd` | Preferencias de jugador replicadas (como `jump_height`, aspecto, flotación): validación del servidor, rechazos de política con repetición de rollback, conmutaciones en mitad de corrección, campos exclusivos del propietario, valores predeterminados del héroe adoptado y aislamiento de recursos compartidos |
| `net_levels_checks.gd` | `adapter_levels_to_network`: espacios `LevelSet`, cargas compartidas, viaje multijugador por portal con colocación en espacio libre, transiciones retenidas de `LevelHost` del cliente sin pausar, desconexiones por tiempo agotado/desajuste y paso de entrada de `NetConnectionOverlay` |
| `net_travel_checks.gd` | Viaje por portal individual y en grupo de `DemoTravelPolicy`, rechazos de portal no válido, `STAYS_ON_LEVEL` solo al juego del jugador (rechazo, dentro del nivel, un nivel que no puede cargarse), rutas `uid://`, limpieza de niveles vacíos, viaje de ida y vuelta por ENet e insignias de desconexión `DemoLostBadges` |
| `net_travel_random_checks.gd` | 30 escenarios aleatorios con semilla de viaje en red mala verificando paridad árbol/registro, retención de elementos exclusivos del propietario entre viajes y convergencia estable de nivel/réplica |
| `net_overlay_checks.gd` | Estados de `NetConnectionOverlay` (conectando, conectado, cuenta atrás de pérdida con reserva de RTT, motivos de fin), clics en el botón **Salir** en pausa (ignorando Space (Espacio)/Enter) y reinicio con **Aceptar** |
| `net_demo_objects_checks.gd` | `DemoNetGame` y `DemoUsePolicy`: comprobación de versión, sincronización de palanca/brasero validada por servidor (cercana y por clic del cliente a distancia), sincronización de mirada al bloqueador (`look_offset`) de réplicas de patrulla, réplica del velero en bucle y replicación de aspecto/opciones del héroe |
| `net_demo_checks.gd` | `DemoNetServer`, `DemoNetClient`, `DemoNetLauncher`, `DemoNetHost`, `DemoNetTls` y `DemoBoot` de extremo a extremo sobre ENet y transporte en memoria: unión de dos jugadores/pilares de luz, observación con Tab (sincronizando `CameraArm.fade_target`, `CharacterMonitor.character` y desvanecimiento de `DemoLostBadges`; los controles siguen desactivados durante la observación incluso cuando un viaje de plataforma rechazado devuelve al héroe; la cámara vuelve cuando el jugador observado se va al nivel que esta partida aún está cargando), viaje por palanca/portal (el héroe se disuelve primero, y un viaje que el servidor rechaza lo devuelve), superposición de desconexión/reconexión, DTLS opcional (aviso inicial, recuperación ante errores y conexión cifrada), pausa de host individual, el panel de depuración de red con F3 y respaldo de arranque sin red |

## Cómo se comportan las pruebas

- Las pruebas se ejecutan con los valores predeterminados y nunca sobrescriben `user://settings.cfg`. Las pruebas de
  configuración escriben sus propios archivos dentro de `.godot/`, y los archivos de prueba generados, como
  `drive-old-hero.tscn` de la comprobación de migración de la fuente de movimiento, van al directorio del proceso
  actual dentro de `.godot/check-fixtures/`.
- Los PNJ en patrulla permanecen en pausa en todas las suites salvo `patrol_checks.gd` para que nunca interfieran con
  rutas no relacionadas.
- Las pruebas de carrera, giros, saltos y evasión de obstáculos necesitan espacio libre. La primera vez que se
  llama a `_strip()`, `check_suite.gd` crea una superficie plana con su propia malla de navegación lejos del nivel.
  Así, la distribución de los objetos del nivel no altera las mediciones. Si un objeto del nivel ocupa esa zona, la
  prueba falla e indica su ruta. Al terminar el conjunto de pruebas, el script retira la superficie.
- Cada comprobación limpia sus mutaciones y restablece `Engine.time_scale = 1.0`, pasando tanto en ejecuciones completas
  como de forma independiente.
- Un gancho `OS.add_logger()` cuenta todos los errores y advertencias inesperados del motor o de scripts como fallos de
  prueba, salvo los acotados explícitamente con `expect_error()` / `take_expected_errors()`.
- Cuando falla una aserción, la suite imprime, una vez por comprobación, los datos de depuración
  (`NetSession.get_debug_facts()`, en JSON) y el registro del protocolo (`get_debug_log()`) de cada sesión de red en el
  árbol; las suites de red aleatorias los imprimen con su primer problema.
- Con `--fixed-fps`, `_physics_process()` vacía una tarea del grupo de hilos por tick para evitar advertencias de la
  cola de trabajos de Jolt (consulta [Problemas conocidos: Pruebas](known-issues.md#pruebas)).
- Un vigilante de tiempo real de 600 s hace fallar suites colgadas sin falsos positivos por el tiempo de juego acelerado
  de `--fixed-fps`.
- Antes de salir, el ejecutor libera la escena principal y espera 0,1 s para que el servidor de audio libere las
  reproducciones en tiempo real sin informar de objetos `AudioStreamPlayback` filtrados.
- Como las ventanas headless no pueden mover el cursor del sistema operativo ni cambiar `Input.mouse_mode`, las
  comprobaciones de ocultación del cursor consultan `PointClickMoveInput.is_cursor_hidden()`.
- Los límites se calculan a partir de los ajustes de los componentes cuando es posible, así que ajustar
  `LocomotionSettings` no rompe las pruebas por sí solo.

## Comprobaciones en el editor

El comportamiento `@tool` del editor no puede ejecutarse en modo headless; pruébalo dentro de Godot:

1. Abre `tests/editor_tool_checks.tscn` en el editor.
2. Selecciona la raíz de la escena en el panel **Scene** (Escena) y haz clic en **Run Checks** en el **Inspector**
   (Inspector).
3. Revisa **Status** y **Results** en el **Inspector** (Inspector) (ninguno se guarda en la escena), la línea de resumen
   en **Output** (Salida) o `.godot/editor_tool_checks/results.json`.

Estas comprobaciones verifican las actualizaciones en vivo de advertencias de configuración, vistas previas no
destructivas para `OrbitCameraRig`, `StaticProp`, `PatrolActor` y `LevelPortal`, actualizaciones de objetos sólidos
heredados, validación de **Input Map** (Mapa de Entrada) del proyecto dentro del editor y vistas previas de subclases
no `@tool` de `CameraArm`. Todas las escenas temporales viven dentro de `.godot/editor_tool_checks/` (se borran en cada
ejecución).

## Escribir una comprobación

Añade un método `_check_…` a una suite existente y regístralo en `_checks()`, o añade un nuevo
`tests/<topic>_checks.gd` que herede de `check_suite.gd` y regístralo en `SUITES` (o `OPTIONAL_SUITES` para addons
opcionales) dentro de `tests/run_checks.gd`. Auxiliares compartidos en `check_suite.gd`:

| Auxiliar | Propósito |
|---|---|
| `_teleport(position)` | Teletransporta al héroe, detiene el movimiento y lo estabiliza durante unos ticks |
| `_run_until_arrived(target, max_time)` | Ordena `move_to(target)` y registra duración, velocidades, distancia y ticks atascados |
| `_check_route(title, from, to, max_time)` | Verifica llegada a tiempo sin atascos y altura exacta del suelo en destinos alcanzables |
| `_ticks(count)`, `_frames(count)`, `_wait_until(condition, max_ticks)` | Espera determinista de física o fotogramas |
| `_send_key()`, `_send_button()`, `_send_motion()` | Inyecta eventos reales de entrada de Godot |
| `_expect(condition, what)` | Registra e imprime una aserción de éxito/fallo |
| `_error_count()` | Recuento actual de errores y advertencias inesperados del motor o de scripts |
| `_tree.call(&"expect_error", substring)`, `_tree.call(&"take_expected_errors")` | Métodos del ejecutor para permitir y verificar registros de errores esperados |
| `_tree.call(&"get_errors_since", count)` | Método del ejecutor que devuelve los mensajes de error inesperados registrados después de `count` |
| `_find_non_finite(found)` | Analiza nodos 3D de la escena principal en busca de transformaciones `INF`/`NAN` |
| `_same_values(a, b)` | Indica si dos arreglos contienen los mismos valores, uno a uno; a diferencia de `==` entre arreglos, un `NAN` nunca coincide con un `NAN` |
| `_median()`, `_min()`, `_max()`, `_first_time_at_most()` | Estadísticas de resumen sobre métricas muestreadas |

Nunca referencies clases que dependan del autoload `Settings` como tipos estáticos dentro de scripts de prueba: las
pruebas se compilan antes de que existan los autoloads globales. Obtén el nodo con `_tree.root.get_node(^"Settings")` y
usa acceso sin tipar.

---

*Esta página corresponde a Iso & Orbit 2.0.1.*
