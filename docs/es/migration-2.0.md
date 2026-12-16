<!-- translation of docs/en/migration-2.0.md @ 73131a1f5b45 -->
# Migración de 1.3.0 a 2.0.0

[← Índice de documentación](index.md)

> Esta es una traducción del [original en inglés](../en/migration-2.0.md). Si hay diferencias, la versión en inglés es
> la correcta.

Esta guía cubre la actualización desde el código publicado de 1.3.0 (`d6cacf6`). Dos cambios del framework requieren
cambiar código: el enlace entre `GroundCharacter` y `NavigationMover` (`GroundCharacter` ahora recibe un
`CharacterDrive`, y un adaptador independiente lo conecta con `NavigationMover`) y, solo en una subclase de GDScript
que sobrescribe `LevelHost.change_level()`, el nuevo cuarto argumento del método (paso 6). Los valores predeterminados
de movimiento y las acciones de **Input Map** (Mapa de Entrada) existentes no cambian.

Todas las rutas siguientes son relativas a la raíz de tu proyecto (junto a `project.godot`); `res://` hace referencia a
esa misma raíz en Godot. Conserva tus propias escenas y recursos `.tres` ajustados al actualizar las carpetas de addons,
haz los cambios de escena en el editor de Godot y guarda cada escena tras reasignar las referencias.

## 1. Actualizar las carpetas de paquetes

Para la configuración de personaje con movimiento por clic, actualiza las dos primeras carpetas de addons y añade el
nuevo adaptador:

```text
addons/iso_orbit/click_to_move/
addons/iso_orbit/ground_character/
addons/iso_orbit/adapter_click_to_move_to_ground_character/
```

Copia cada carpeta completa —incluidos los archivos `.gd.uid`, recursos, `LICENSE` y `module.json` (que registra el ID
del paquete, el tipo, la versión y las dependencias explícitas; consulta ahí la versión de cada paquete)—. El adaptador
declara los dos paquetes que une, y `ground_character` ya no depende de `click_to_move`.

Si solo usas `NavigationMover` con tu propio controlador de cuerpo, actualiza únicamente `click_to_move` (todos los
métodos de movimiento existentes mantienen sus firmas). Si tu personaje ya usa código propio de dirección, puedes
implementar `CharacterDrive` directamente sin incorporar `click_to_move` ni el adaptador (consulta
[CharacterDrive](systems/locomotion.md#characterdrive-qué-guía-al-personaje)).

## 2. Conectar cada GroundCharacter existente mediante una fuente de movimiento

`NavigationMover` sigue siendo hijo directo del cuerpo para poder leer su posición y el mapa de navegación. Añade
`Drive` como hijo hermano bajo el mismo cuerpo:

Antes (1.3.0):

```text
Character (CharacterBody3D, ground_character.gd)
├── CollisionShape3D
├── Visual
└── NavigationMover (Node, navigation_mover.gd)

Character.mover = NavigationMover
```

Después (2.0.0):

```text
Character (CharacterBody3D, ground_character.gd)
├── CollisionShape3D
├── Visual
├── NavigationMover (Node, navigation_mover.gd)
└── Drive (Node, navigation_mover_drive.gd)

Drive.mover = NavigationMover
Character.drive = Drive
```

1. Abre la escena base que define el personaje (no una escena distinta que contenga una instancia de ella).
2. En el panel **Scene** (Escena), añade un `Node` hijo llamado `Drive` bajo `Character` y adjúntale
   `addons/iso_orbit/adapter_click_to_move_to_ground_character/navigation_mover_drive.gd`.
3. Selecciona `Drive` y asigna **Inspector → Mover** al hijo `NavigationMover` existente.
4. Selecciona `Character` y asigna **Inspector → Drive** a `Drive`.
5. Guarda la escena y luego abre todas las escenas heredadas o instancias y limpia las anulaciones locales que aún
   asignen la antigua propiedad `mover` (conserva los recursos `NavigationMover.settings` existentes).
6. Confirma que no haya advertencias de configuración en el panel **Scene** (Escena) sobre `Character` ni `Drive`,
   ejecuta la escena y comprueba que no aparezca ningún error de mover heredado en **Debugger** (Depurador) / **Output**
   (Salida).

Los archivos suministrados `gdscript/player/player.tscn` y `gdscript/npc/patrol_actor.tscn` ya incluyen este enlace;
basta con actualizarlos si no tienes copias independientes ni anulaciones de ellos. Aplica el mismo cambio a tus propias
escenas de personajes, PNJ y personajes instanciados por código.

La antigua propiedad `GroundCharacter.mover` se conserva solo para detectar escenas sin migrar: emite un error de
migración en tiempo de ejecución y muestra una advertencia de configuración en el editor sin conectar el controlador de
desplazamiento. Completa en su lugar la configuración de la fuente de movimiento anterior.

## 3. Actualizar el código que accede a través de character.mover

Mantén una referencia directa a `NavigationMover` siempre que el código invoque métodos de navegación o edite
`LocomotionSettings`.

Antes:

```gdscript
character.mover.move_to(destination)
character.mover.settings.max_speed = 6.0
var run_speed := character.mover.settings.max_speed
```

Después (con `NavigationMoverDrive`):

```gdscript
var mover := (character.drive as NavigationMoverDrive).mover
mover.move_to(destination)
mover.settings.max_speed = 6.0
var run_speed := character.get_run_speed()
```

`get_run_speed()` devuelve la velocidad base de carrera de la fuente de movimiento (sin el multiplicador de esprint);
lee `character.get_move_speed()` para obtener la velocidad horizontal real. El código genérico de parada o reinicio
puede llamar directamente a `CharacterDrive`; las rutas y `LocomotionSettings` pertenecen a `NavigationMover`.

En `PlayableHero`, usa su propiedad exportada `mover`:

```gdscript
hero.mover.move_to(destination)
hero.mover.stop()
```

`gdscript/player/playable_hero.tscn` asigna `mover` a `Character/NavigationMover`; establece esta referencia en
cualquier copia personalizada de la escena del héroe. `PointClickMoveInput`, `PatrolController`, `NavigationPathView` y
`ClickMarker` siguen trabajando directamente con `NavigationMover`, y `CharacterActionInput` sigue apuntando a
`GroundCharacter`.

`GroundCharacter` sigue gestionando las decisiones de esprint: lee `character.is_sprinting()` en lugar de consultar
`mover` a través de la propiedad eliminada. Las fuentes de movimiento propias reciben actualizaciones de esprint
mediante `set_sprinting()` e informan de la velocidad base mediante `get_run_speed()`.

## 4. Revisar conexiones de escena y archivos copiados de la demo

En `gdscript/player/playable_hero.tscn`, `PlayableHero._ready()` conecta ahora tres señales del marcador por código:
`PlayerInput.destination_picked` (que consulta `character.get_ground_surface()` para que
`ClickMarker.show_at(point, normal)` se alinee con pendientes), `NavigationMover.arrived` y
`NavigationMover.destination_cancelled` (manteniendo las conexiones del controlador a salvo al guardar escenas). Si tu
script propio del héroe ya conecta esos manejadores, conserva solo una conexión por señal.
`PlayerInput.hold_started → ClickMarker.fade_out` y `PlayerInput.run_requested → CameraRig.end_follow_wait` permanecen
en la escena.

`NavigationPathView` ahora extiende `Node3D` en lugar de `MeshInstance3D` y dibuja su línea con un hijo interno, de modo
que el **Inspector** (Inspector) muestra solo sus propios ajustes, **Mover** y **Color**. Una vista de ruta guardada con
1.3.0 sigue siendo un nodo `MeshInstance3D` y muestra dos advertencias: falta una malla y se pide el tipo `Node3D`. Haz
clic derecho en el nodo en el panel **Scene** (Escena), elige **Change Type...** (Cambiar Tipo...) y selecciona
`Node3D`; se conservan el script, **Mover**, **Color** y las referencias al nodo. El `playable_hero.tscn` de la demo ya
está convertido.

El aviso de viaje de la demo se generalizó en `ActionPrompt`:

| Demo 1.3.0 | Demo 2.0.0 |
|---|---|
| `gdscript/ui/travel_prompt.gd`, `.tscn` | `gdscript/ui/action_prompt.gd`, `.tscn` |
| `TravelPrompt` | `ActionPrompt` |
| `Main.travel_prompt`, `Hud/TravelPrompt` | `Main.action_prompt`, `Hud/ActionPrompt` |
| `show_for(portal)` | `show_for(source, text, arguments)`; para un portal: `show_for(portal, "Teleport to %s", [portal.title])` |
| `text_format` exportado en el aviso | Se pasa como `text` a `show_for()`, con marcadores de formato en `arguments` |
| `get_portal() -> LevelPortal` | `get_offer() -> Node` (los llamadores exclusivos de portal pueden convertir `get_offer() as LevelPortal`) |
| `confirmed(portal)` | `confirmed(source)`; el contenedor del juego despacha viaje por portal o interacción `Interactable` |

El UID del script se preservó en el renombrado. Actualiza juntos las rutas de escena copiadas, nombres de clase,
referencias exportadas y puntos de llamada (los juegos que usan su propio aviso no necesitan cambios). La demo
guarda los scripts de su palanca, brasero y velero en `gdscript/things/`; los prefabricados de la palanca y del brasero
están en `shared/world/levels/world/brazier/`.

`application/run/main_scene` es ahora `gdscript/boot.tscn`, que inicia un jugador mediante una sesión local cuando el
addon de red está presente y recurre a `gdscript/main.tscn` en caso contrario. Los proyectos construidos sobre
`main.tscn` conservan su propia escena principal.

`PlayableHero.teleport()` conserva exactamente el mismo orden de parámetros y valores predeterminados (el primer
parámetro pasó a llamarse `place`), así que las llamadas posicionales `teleport(point, facing, turn_camera)` y
`place_at(marker, turn_camera)` funcionan como antes.

El preajuste `shared/world/world_environment.tres` de 1.3.0 fue sustituido por
`shared/world/lighting/world_environment_vibrant.tres`. Si un nivel copiado sigue referenciando la ruta anterior,
conserva tu propio recurso de entorno o asigna el preajuste actualizado en el **Inspector** (Inspector); los paquetes
reutilizables de cámara y movimiento no se ven afectados. Copiar los niveles actualizados de la demo también trae su
nueva iluminación editada, así que conserva tu propio recurso de entorno si quieres el aspecto anterior de tu juego. La
pestaña **Configuración (F10) → Imagen** de la demo usa la raíz `WorldLighting` de cada nivel (consulta
[Configuración: Imagen](settings.md#imagen)).

Si copiaste niveles u objetos sólidos de la demo, ten en cuenta que `shared/` se reorganizó (reglas en
[shared/README.es.md](../../shared/README.es.md)): `shared/world/world.tscn` es ahora
`shared/world/levels/world/world.tscn`, la isla pasó de `shared/world/island/` a `shared/world/levels/island/`, la
montaña a `shared/world/levels/world/mountain/`, todos los shaders e includes del mundo a `shared/world/shaders/` y los
preajustes de entorno a `shared/world/lighting/`. Los materiales que usa un solo nivel u objeto se movieron junto a él,
mientras que los compartidos por varios siguen en `shared/world/materials/`; los objetos sólidos pasaron a subcarpetas
de `shared/world/props/` (por ejemplo `house/house.tscn`, `trees/`, `stones/`). Vuelve a copiar las carpetas completas,
o mueve tus propios archivos en el panel **FileSystem** (Sistema de Archivos) para que Godot reescriba sus referencias.
Un juego que carga estos niveles en segundo plano también necesita el autoload `ShaderIncludes`
(`res://shared/world/shaders/shader_includes.gd`), que mantiene cargados los includes de shader del mundo; sin él,
Godot 4.7 informa de fugas al salir (consulta [Problemas conocidos](known-issues.md#archivos-del-proyecto)). La demo en
red añade la acción de **Input Map** (Mapa de Entrada) `watch_player` (Tab): `DemoNetClient` pasa la cámara al
siguiente jugador del nivel y de vuelta. También añade `toggle_net_debug` (F3), que muestra y oculta su panel de
depuración (`DemoNetDebugPanel`). Añádelas solo si copias la demo en red (consulta
[Preparación del proyecto](project-setup.md#acciones-de-entrada)).

La ventana de configuración de la demo ahora conserva la pestaña activa y las posiciones de desplazamiento mediante
`get_view_state()` / `restore_view_state(state)` y enlaza las actualizaciones mediante `setup_updates(checker)`. Copia
juntos su escena y su script si usas la interfaz de configuración de la demo. `GameSettings` añade preferencias de
imagen, gráficos y actualizaciones opcionales, además de `supports_render_setting(key)`; las claves existentes conservan
su significado y los addons siguen siendo independientes de `Settings`.

## 5. Tener en cuenta los dos cambios de temporización

- **Foco inicial de ventana diferido:** `UiRoot.open()` emite `screen_opened` justo tras añadir la pantalla y luego
  asigna `initial_focus` en el fotograma siguiente al terminar el diseño (respetando cualquier foco fijado en un
  manejador de `screen_opened`). El código que compruebe el foco automático justo tras `open()` debe esperar un
  fotograma o fijar el foco explícitamente en el manejador.
- **Elevación de `CharacterHover` acoplada al tick:** `CharacterHover` ahora avanza su progreso de subida/asentamiento
  dentro del tick de simulación de `GroundCharacter`, mientras los resortes visuales siguen ejecutándose después del
  cuerpo. `snap()` y `GroundCharacter.teleport()` siguen completando una elevación al instante;
  `reset_physics_interpolation()` o desplazamientos directos > 1 m ahora reinician solo el deslizamiento visual y los
  resortes, preservando una elevación activa. Usa el teletransporte del personaje para un teletransporte real, y
  `hover.snap()` para saltarte la elevación sin mover al personaje.

La vista previa en el editor de `OrbitCameraRig` conserva la escala editada sin deriva de redondeo, y
`CameraArm.occlusion_points` usa una constante predeterminada compartida; ninguno de los dos requiere reajustes.

## 6. Actualizar las sobrescrituras de `LevelHost.change_level()`

Las llamadas con tres argumentos siguen funcionando. Si una subclase de GDScript sobrescribe el método, añade a la
sobrescritura el cuarto argumento opcional `held` y reenvíalo al método base, para que `adapter_levels_to_network`
pueda terminar de cargar un nivel de red antes de que el anfitrión lo muestre:

```gdscript
func change_level(path: String, spawn_name := &"default", title := "", held := false) -> Error:
	return super(path, spawn_name, title, held)
```

## Nuevas API sin equivalente en 1.3.0 que migrar

Todas las API siguientes son añadidos; los juegos existentes de un jugador no necesitan adoptar repeticiones ni red.

| Área | Novedades en 2.0.0 |
|---|---|
| Fuente de movimiento | `CharacterDrive`, `CharacterDriveState`, `NavigationMoverDrive`, `NavigationMoverDriveState`, `GroundCharacter.get_run_speed()` |
| Simulación de personaje | `simulation_mode` (`AUTOMATIC` predeterminado, `MANUAL`, `REPLICA`), `simulate()`, `show_state()`, `is_on_ground()` |
| Consultas de superficie del suelo | `GroundSurface`, `GroundCharacter.get_ground_surface()`, `get_ground_normal()`, `get_ground_angle()` (seguras para réplicas) |
| Observabilidad de protección de bordes | `LedgeGuard.constraining_changed`, `is_constraining()`, `reset()`; para repeticiones `notify_restored()`, `set_replaying()`, `notify_replayed()` (llamados por `GroundCharacter`) |
| Órdenes e instantáneas de personaje | `command_given`, `apply_command()`, `get_commands()`, `CharacterState`, `create_state()`, `capture_state()`, `restore_state()`, `notify_replayed()`, `set_replaying()`, `is_replaying()` |
| Componentes de tick | `CharacterTickComponent`, `CharacterComponentState`, `add_tick_component()`, `remove_tick_component()` (usados por `CharacterHover`) |
| Observabilidad de controlador y patrulla | `NavigationMover.get_distance_left()`, `command_given`, `COMMANDS`, `reset()`, `apply_command()`, `MoverState`, `capture_state()`, `restore_state()`, `notify_replayed()`; `PatrolController.state_changed`, `get_blocker()` |
| Entrada y marcador de clic | `PointClickMoveInput.hold_ended`, `is_holding()`, `HoldSteer`, `get_hold_steer()`, `hold_steer_changed`; `ClickMarker.show_at(point, normal = Vector3.UP)` |
| Desplazamiento de la cámara | En las cámaras existentes, activa `pan_enabled` para permitir el desplazamiento. Activa `pan_require_button` para exigir un botón del ratón junto con la tecla modificadora. El control directo sigue funcionando. Llama a `recenter()` para volver al objetivo. |
| Observabilidad de cámara | `OrbitCameraRig.rotating_changed`, `end_rotation()` (suelta una órbita cuando se abre una ventana sobre un juego que sigue en marcha, como en el juego en red); `CameraArm.get_fade()` (y limpieza automática de desvanecimiento al cambiar `fade_target`) |
| Resistencia y monitor | `StaminaState`, `recovers_by_itself`, `advance()`, `capture_state()`, `restore_state()`, `notify_replayed()`; cambio en ejecución de `character` en `CharacterMonitor` y lectura de pendiente en réplicas |
| Aspecto | Propiedad `CharacterAppearance.look` (`get_look()`/`set_look()`); `get_model()` devuelve `null` cuando `slot` no está definido |
| Niveles y puntos de aparición | `LevelSet`; `LevelHost.pause_game`, `portals_change_level`, `portal_travel_requested`; `LevelPortal.has_body()`, `is_traveller()`; `SpawnPoint.spacing`, `keep_out_of_areas`, `find(level, point_name)`, `find_free_place(body, ignored)`, `find_free_place_with_basis()`, `find_free_place_around()` |
| Puntos de interés | `DiscoveryToast.own_world_only` |

`GroundCharacter` mantiene coherente el informe de la protección de bordes entre estados restaurados y repeticiones: un
estado restaurado no trae ninguna señal `constraining_changed`, `is_constraining()` devuelve `false` hasta que la
protección vuelve a ejecutarse, y los oyentes solo reciben un cambio respecto a lo último que se les notificó.

`DiscoveryToast.own_world_only` está en `true` por defecto para que los mundos de servidor coalojados no disparen
avisos en el cliente; desactívalo si tu viewport de HUD vive en un `World3D` distinto al de tus nodos
`PointOfInterest`.

Asignar `GroundCharacter.stamina` configura automáticamente `Stamina.recovers_by_itself` (`true` en modo `AUTOMATIC`,
`false` en modo `MANUAL` donde `simulate()` llama a `Stamina.advance()`). No llames a ambas rutas de recuperación en el
mismo tick.

Para animaciones, efectos visuales, audio o interfaz que también deban admitir réplicas de red (`REPLICA`), consulta
`GroundCharacter.is_on_ground()`, `get_ground_normal()` y `get_ground_angle()` en lugar de los métodos locales de
`CharacterBody3D` `is_on_floor()`/`get_floor_normal()`/`get_floor_angle()`.

Las instantáneas usan objetos tipados y `StreamPeerBuffer` (nuevo en 2.0.0); revisa
[Control externo y repeticiones](systems/locomotion.md#control-externo-y-repeticiones) antes de crear fuentes de
movimiento o componentes de tick propios.

## Verificar el juego migrado

1. Vuelve a importar las carpetas de addons actualizadas y verifica que todas las clases y recursos carguen sin errores.
2. Ejecuta tu escena de personaje sin errores de mover heredado ni advertencias de configuración en **Scene** (Escena)
   / **Debugger** (Depurador); prueba rutas por Clic izq., dirección al mantener Clic izq., frenado, esprint, salto,
   escaleras y teletransporte.
3. Verifica todos los PNJ y las escenas de personaje copiadas independientemente, no solo el héroe principal.
4. Comprueba la alineación de `ClickMarker`, su desvanecimiento al llegar y su cancelación, además del foco del teclado
   al abrir y cerrar ventanas.
5. Si usas interfaz o niveles copiados de la demo, verifica las rutas de `ActionPrompt`, los recursos de entorno y
   `WorldLighting`.
6. Si una subclase de `LevelHost` sobrescribe `change_level()`, comprueba que pasa `held` al método base (paso 6).
7. Consulta [Pruebas](testing.md) para ejecutar las suites headless de regresión de la demo.

---

*Esta página corresponde a Iso & Orbit 2.0.1.*
