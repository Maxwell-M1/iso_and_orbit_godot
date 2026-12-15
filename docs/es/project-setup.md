<!-- translation of docs/en/project-setup.md @ 83a1f5fee103 -->
# Preparación del proyecto

[← Índice de documentación](index.md)

> Esta es una traducción del [original en inglés](../en/project-setup.md). Si hay diferencias, la versión en inglés es
> la correcta.

Todo lo que los componentes del framework esperan de `project.godot` y de tu escena. Al llevar addons independientes a
otro proyecto, copia solo los elementos de configuración que usen los addons que elijas.

Si estás transfiriendo el héroe ensamblado, sigue primero
[Transferir el héroe de la demo](integration.md#transferir-el-héroe-de-la-demo-a-tu-proyecto). Requiere las acciones de
**Input Map** (Mapa de Entrada) para movimiento, cámara, esprint y salto, ajustes de navegación coherentes y capas de
física alineadas. Los autoloads, el tema de interfaz, las traducciones, los ajustes de pantalla y el sistema de niveles
de la demo son totalmente opcionales.

## Capas de física

Se pueden configurar nombres de capa opcionales en **Project → Project Settings → General → Layer Names → 3D Physics**
(Proyecto → Configuración del Proyecto → General → Nombres de las Capas → Física 3D) (solo los números de capa afectan
a las colisiones en tiempo de ejecución):

| Capa | Nombre | Qué hay en ella | Quién la lee |
|---|---|---|---|
| 1 | `world` | Suelo, paredes, objetos sólidos, la montaña y PNJ estáticos del nivel | Raycast del Clic izq. (`PointClickMoveInput.ground_mask`), cuerpos del jugador y patrullas, `LedgeGuard` (cuyo `floor_mask = 0` hereda la máscara del cuerpo), `CameraArm.collision_mask` y el horneado de la malla de navegación |
| 2 | `characters` | Cuerpo del jugador y personajes en patrulla (`collision_layer = 2`) | Áreas `PointOfInterest` y `LevelPortal` (`collision_mask = 2`); cuerpos del jugador y patrullas (para bloquearse entre sí e indirectamente `LedgeGuard` a través de la máscara del cuerpo); ignorada por `CameraArm` |
| 3 | `camera` | Bloqueadores exclusivos de cámara como `RoofCameraBlocker` en `shared/world/props/house/house.tscn` | Solo `CameraArm.collision_mask` |
| 4 | `bounds` | Muros invisibles de límite de nivel como `Edge` en Isla Solitaria | Cuerpos del jugador y patrullas (`collision_mask` = capas 1, 2 y 4), `LedgeGuard` y el horneado de la malla de navegación donde se active explícitamente (Isla Solitaria) |
| 5 | `interactables` | Volúmenes `Area3D` clicables de `Interactable` (`collision_layer = 16`, `collision_mask = 0`) | Solo `InteractablePointer.interactable_mask` |

`CameraArm.collision_mask` usa por defecto las capas 1 y 3 (`0b101`), así que los personajes de la capa 2 nunca empujan
la cámara. Un cuerpo en la capa 3 detiene la cámara mientras permanece invisible para el Clic izq., el horneado de
navegación y los personajes (útil para mantener la cámara fuera de los tejados sin hacerlos transitables). La capa 4
funciona al revés: bloquea personajes mientras el Clic izq. y `CameraArm` la atraviesan, de modo que hacer clic en
el suelo o el agua detrás de un límite invisible nunca impacta contra el muro límite.

La capa de navegación 1 se llama `ground` (**General → Layer Names → 3D Navigation** (General → Nombres de las Capas →
Navegación 3D)), y `NavigationMover.navigation_layers` apunta a ella por defecto. Las capas de física y las de
navegación son independientes: la capa de física de un colisionador rige los raycasts y las colisiones de cuerpos,
mientras que las capas de navegación de un `NavigationRegion3D` rigen por qué regiones puede trazar rutas
`NavigationMover`. En código, las máscaras son campos de bits: las capas 1, 2 y 4 equivalen a `1 | 2 | 8 = 11`, y las
capas 1 y 3 equivalen a `1 | 4 = 5`. En el **Inspector** (Inspector), marca directamente las casillas numeradas.

## Acciones de entrada

Añade estas acciones en **Project → Project Settings → Input Map** (Proyecto → Configuración del Proyecto → Mapa de
Entrada), usando eventos de tecla física para las teclas de letras:

| Acción | Predeterminado | Usada por |
|---|---|---|
| `move_to_cursor` | Clic izq. | `PointClickMoveInput.move_action` |
| `camera_rotate` | Clic der. | `OrbitCameraRig.rotate_action`, `PointClickMoveInput.camera_steer_action` |
| `camera_zoom_in` | Rueda del ratón arriba | `OrbitCameraRig.zoom_in_action` |
| `camera_zoom_out` | Rueda del ratón abajo | `OrbitCameraRig.zoom_out_action` |
| `move_forward`, `move_back`, `move_left`, `move_right` | W, S, A, D | `PointClickMoveInput` (activas mientras se mantiene Clic der.) |
| `sprint` | Shift | `CharacterActionInput.sprint_action` |
| `jump` | Space (Espacio) | `CharacterActionInput.jump_action` |
| `toggle_settings` | F10 | `UiRoot.settings_action` |
| `interact` | E | `ActionPrompt.action`: confirma el aviso de acción activo (plataforma de teletransporte u objeto utilizable en la demo) |
| `ui_cancel` | Esc (integrada) | `UiRoot`: cierra la ventana superior |
| `watch_player` | Tab | Demo en red `DemoNetClient`: alterna la cámara por otros jugadores del nivel y vuelve al propio |
| `toggle_net_debug` | F3 | Demo en red `DemoNetDebugPanel`: muestra y oculta el panel de depuración de red |
| `camera_pan` | Clic central | `OrbitCameraRig.pan_action` |
| `camera_pan_modifier` | C (tecla física) | `OrbitCameraRig.pan_modifier_action` |
| `camera_pan_drag` | Clic izq. | `OrbitCameraRig.pan_drag_action` |

La demo asigna las tres acciones de desplazamiento para que puedas cambiar los controles. Con `pan_enabled` activo, la
tecla C solo necesita `camera_pan_drag` si activas `pan_require_button`.

El héroe jugable independiente requiere las siete primeras filas (diez acciones). `toggle_settings`, `interact` y
`ui_cancel` pertenecen a la interfaz opcional y al contenedor interactivo de la demo, y `watch_player` y
`toggle_net_debug` pertenecen a la demo en red. También puedes copiar las entradas necesarias de la sección `[input]`
de este repositorio en tu propio `project.godot`; nunca sobrescribas todo el archivo de tu proyecto.

Las teclas de letras se enlazan por posición física de tecla para que WASD permanezcan en el mismo bloque físico en
todas las distribuciones de teclado. Cada componente expone sus nombres de acción como propiedades exportadas, así que
puedes enlazar tus propios nombres de acción en su lugar. Si falta una acción configurada en **Input Map** (Mapa de
Entrada), el componente (así como `UiRoot` y `ActionPrompt`) registra un único error al iniciar y omite la lectura de
esa acción después: su asignación no hace nada sin inundar de errores, y el resto de teclas de movimiento existentes
siguen funcionando.

El HUD, la ventana de configuración y los consejos de carga derivan dinámicamente las etiquetas de teclas desde estas
acciones. Si modificas `InputMap` en tiempo de ejecución, llama a `get_tree().call_group(ActionTexts.GROUP, &"refresh")`
para actualizar esas etiquetas. La demo no incluye un menú de reasignación de teclas en partida (consulta
[Nombres de teclas en los textos](systems/ui.md#nombres-de-teclas-en-textos)).

## Grupos

| Grupo | Significado |
|---|---|
| `player` | Cuerpo del personaje del jugador. `PointOfInterest` (`player_group`), `LevelPortal` (`traveller_group`) e `Interactable` (`user_group`) filtran por él. Asignado a `Character` en `gdscript/player/playable_hero.tscn` |
| `camera_ignore` | Cuerpos ignorados por `CameraArm` (`CameraArm.ignored_groups`). Se aplica recursivamente a todos los descendientes, así que basta asignarlo una vez en la raíz de un objeto sólido o nodo carpeta de nivel (no usado por la demo) |
| `points_of_interest` | Añadido automáticamente por cada `PointOfInterest`; `DiscoveryToast` y el contenedor de la demo descubren lugares a través de él |
| `level_portals`, `spawn_points` | Añadidos automáticamente por cada `LevelPortal` y `SpawnPoint`; `LevelHost` descubre los portales y puntos de aparición del nivel a través de ellos |
| `interactables` | Añadido automáticamente por cada `Interactable`; `InteractablePointer`, `InteractableDebugView` y el contenedor de la demo descubren los interactuables activos del nivel actual a través de él |

## Autoloads

Configurados en **Project → Project Settings → Globals → Autoload** (Proyecto → Configuración del Proyecto → Globales →
Autoload):

- `Settings` → `res://gdscript/settings/game_settings.gd`: usado por la ventana de configuración de la demo y sus
  controles (`gdscript/ui/settings/`), `DemoUiRoot` (`gdscript/ui/demo_ui_root.gd`, para la comprobación opcional de
  actualizaciones) y los aplicadores de ajustes e imagen (`gdscript/demo/settings_applier.gd`,
  `image_settings_applier.gd`). El `UiRoot` del addon, el comprobador de actualizaciones, los demás addons reutilizables
  y el héroe jugable independiente funcionan sin él (consulta [Configuración](settings.md)).
- `ShaderIncludes` → `res://shared/world/shaders/shader_includes.gd` (sin `class_name` global): mantiene cargados al
  inicio los archivos include de shaders del mundo para que la carga de niveles en segundo plano nunca dispare la fuga
  del cargador de includes en hilos de Godot 4.7 (consulta
  [Problemas conocidos](known-issues.md#archivos-del-proyecto)). Nada lo referencia en código; los proyectos propios con
  niveles en segundo plano pueden precargar sus propios archivos `.gdshaderinc` de la misma manera.

## Otros ajustes del proyecto

Configurados en **Project → Project Settings → General** (Proyecto → Configuración del Proyecto → General) (activa
**Advanced Settings** (Ajustes Avanzados) en la esquina superior derecha del diálogo para ver
`physics/common/physics_interpolation`):

| Ajuste | Valor | Notas |
|---|---|---|
| `application/run/main_scene` | `res://gdscript/boot.tscn` | Lanzador de la demo: inicia un jugador en sesión local y recurre a `res://gdscript/main.tscn` si falta el módulo de red |
| `physics/3d/physics_engine` | `Jolt Physics` | Integrado en Godot. Todas las pruebas, incluidas las de `CameraArm`, pasaron con Jolt en Godot 4.7.2 y 4.8. |
| `physics/common/physics_interpolation` | `true` (**Advanced Settings** (Ajustes Avanzados)) | Suaviza los cuerpos físicos entre ticks a los FPS de pantalla; conmutable en tiempo de ejecución desde **Configuración (F10) → Pantalla** |
| `navigation/3d/default_cell_height` | `0.025` | Debe coincidir con **Cells → Cell Height** de cada `NavigationMesh` para escaleras; consulta [Mundo y navegación](systems/world-and-navigation.md) |
| `display/window/stretch/mode` | `canvas_items` | La escala de interfaz ajusta el 2D mediante `content_scale_factor` sin escalar el viewport 3D |
| `display/window/stretch/aspect` | `expand` | Compatible con cualquier relación de aspecto de ventana |
| `gui/theme/custom` | `res://shared/ui/ui_theme.tres` | Tema para ventanas y widgets de HUD de la demo |
| `internationalization/locale/translations` | `res://l10n/ui/*.po` | Traducciones de interfaz; consulta [Interfaz de usuario](systems/ui.md) |
| `rendering/rendering_device/driver.windows` | `d3d12` | Backend Direct3D 12 en Windows |
| `rendering/lights_and_shadows/directional_shadow/soft_shadow_filter_quality` | `5` (`Ultra`) | Sombras suaves; el sol en `shared/world/levels/world/world.tscn` también usa `shadow_blur = 1.25` y una distancia de 70 m |
| `rendering/anti_aliasing/quality/msaa_3d` | `2` (`4×`) | Suavizado multimuestra |

La física se ejecuta a los 60 ticks por segundo predeterminados (`physics/common/physics_ticks_per_second`).

## Datos guardados

Los ajustes de la demo se guardan en `user://settings.cfg` dentro de la carpeta de datos del usuario del proyecto
(ábrela desde el editor mediante **Project → Open User Data Folder** (Proyecto → Abrir Carpeta de Datos del Usuario)).
Borra el archivo para restablecer los valores predeterminados o haz clic en **Restablecer todo** en **Configuración
(F10)**.

---

*Esta página corresponde a Iso & Orbit 2.0.0.*
