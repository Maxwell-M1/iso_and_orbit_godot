<!-- translation of README.md @ 5e6e5c48118b -->
# Iso & Orbit - Plantilla de cámara y controlador de personaje

[English](README.md) · **Español** · [日本語](README.ja.md) · [Português (Brasil)](README.pt_BR.md) · [Русский](README.ru.md) · [Türkçe](README.tr.md) · [简体中文](README.zh_CN.md)

> Esta es una traducción del [original en inglés](README.md). Si hay diferencias, la versión en inglés es la correcta.

Versión 2.0.0 · Godot 4.7 (probado en 4.7.2 y 4.8) · GDScript · MIT

Un framework de controlador de personaje con movimiento por clic y cámara orbital para RPG isométricos y cenitales. Haz
Clic izq. en el suelo y el héroe traza una ruta rodeando obstáculos hasta ese punto; mantén Clic izq. y el héroe sigue
al cursor. La cámara orbita con Clic der., hace zoom con la rueda del ratón y se mantiene despejada ante las paredes.

**¿Acabas de llegar al proyecto?** [Ejecuta la demo](docs/es/getting-started.md),
[transfiere el héroe de la demo](docs/es/integration.md#transferir-el-héroe-de-la-demo-a-tu-proyecto) y después
[elige una configuración de movimiento y cámara](docs/es/configurations.md).

**¿Actualizas un juego de 1.3.0?** Sigue la [guía de migración a 2.0.0](docs/es/migration-2.0.md) para conectar
`NavigationMoverDrive` y actualizar las escenas y el código copiados.

![Clic para moverse, mantener para dirigir, orbitar la cámara y hacer zoom, descubrir un lugar](docs/images/demo.gif)

Sin recursos de terceros: un script construye los modelos de personaje con primitivas, los patrones de superficie se
generan con shaders y se hornean en texturas sin costuras, y los efectos de audio se sintetizan. La vista
predeterminada usa una `Camera3D` en perspectiva con un campo de visión de 45°. Todos los paquetes reutilizables son
componentes simples en GDScript (`class_name`) sin ningún plugin del editor que activar.

**Zoom con la rueda del ratón.** En el editor de curvas del Inspector de Godot, ajusta la distancia y la
inclinación de la cámara para cada nivel de zoom. Mueve el deslizador para ver cuánto terreno queda a la
vista delante del personaje.

![Edición de las curvas de zoom y vista previa del movimiento de la cámara con el deslizador](docs/images/wheel-zoom.gif)

## Primeros pasos

1. Instala Godot 4.7.2 o 4.8 (compilación estándar o .NET). Jolt Physics viene integrado en el motor y el
   renderizador es Forward+.
2. Clona el repositorio, abre el Gestor de Proyectos, haz clic en **Import** (Importar), elige `project.godot` y abre el
   proyecto. Espera a que termine la importación inicial (`.godot/` no está en git).
3. Pulsa F5 para ejecutar la demo (`res://gdscript/boot.tscn`, que inicia un jugador en local y recurre a
   `res://gdscript/main.tscn` si falta el módulo de red).

La ayuda de controles activa aparece en la esquina superior izquierda. Para ocultarla, abre **Configuración (F10) →
Interfaz** y desactiva **Ayuda de controles y velocidad**. El idioma de la interfaz se elige en la misma pestaña.

## Controles

| Entrada | Acción |
|---|---|
| Clic izq. en el suelo | Correr por una ruta de navegación hasta ese punto |
| Clic izq. en un objeto interactuable | Al pasar el cursor se resalta y cambia el cursor; Clic izq. acerca al héroe y lo activa |
| Mantener Clic izq. | Dirigir continuamente tras el cursor |
| Mantener Clic izq. y luego Clic der. | Mirar alrededor al correr mientras el héroe mantiene el rumbo |
| Mantener Clic der. y luego Clic izq. | Correr en la dirección hacia la que mira la cámara; A y D desvían en diagonal hacia delante |
| Clic der. + ratón | Orbitar la cámara alrededor del héroe |
| Clic central o C | [Desplazar la cámara](docs/es/systems/camera.md#desplazar-la-cámara). El cursor permanece en su posición inicial. Si activas **Mantener pulsado Clic izq.**, usa C + Clic izq. o Clic central. |
| Clic der. + WASD | Moverse según la cámara |
| Rueda del ratón | Zoom: subir la rueda para bajar y acercar la cámara; bajarla para subir y alejarla |
| Shift | Esprintar mientras se mantiene pulsado (o alternar al pulsar, configurable en **Configuración**) |
| Space (Espacio) | Saltar |
| E | Confirmar el aviso de acción activo (plataforma de teletransporte, palanca cercana o PNJ de patrulla) |
| Tab | En red, pasa al siguiente jugador de tu nivel o vuelve a tu héroe. |
| F10 | Abrir o cerrar **Configuración** (pausa en un jugador; Esc también la cierra) |

Todos los modos de entrada y combinaciones: [Controles](docs/es/controls.md).

## Características

**Movimiento**

- Clic izq. para trazar una ruta rodeando obstáculos sobre un `NavigationMesh`; un marcador de clic alineado con la
  pendiente señala el destino.
- Mantener Clic izq. para seguir al cursor: dirección directa por defecto (deslizándose junto a obstáculos) o
  seguimiento continuo por ruta de navegación.
- Un `hold_delay` de 0,2 s separa un Clic izq. breve de mantener Clic izq. para que iniciar una pulsación mantenida
  nunca desvíe al héroe hacia el punto del clic inicial.
- Mantener Clic der. y luego Clic izq. (o ambos en 0,2 s) para correr hacia donde mira la cámara; mantener Clic izq. y
  luego Clic der. para mirar alrededor conservando el rumbo; usar Clic der. + WASD para moverse según la cámara en
  modo **Lateral** o **Giro**.
- Aceleración y frenado constantes, paradas exactas sin pasarse, velocidad de giro acotada y giro instantáneo desde
  parado.
- Esprint (sprint) con `Stamina`, salto con margen tras dejar un borde (coyote time) y búfer de salto (altura
  independiente de la frecuencia de ticks), y `FallSettings` configurables (escala de gravedad, velocidad terminal,
  tiempo de frenado).
- `LedgeGuard`: detiene al personaje ante caídas más profundas que `max_drop` o desliza las carreras en ángulo a lo
  largo del borde, con estado de restricción en tiempo real y señal.
- Sube y baja escalones de hasta 0,3 m sin despegar del suelo y sube pendientes de hasta 45°.
- Modo flotante opcional (`CharacterHover`): eleva el modelo sobre el suelo, se desliza suavemente por escaleras,
  oscila y se inclina con el movimiento, suprime los pasos y aplica ajustes de caída más lentos.
- `PatrolController`: recorre una ruta `Path3D` del nivel, espera entre ciclos, se detiene y expone cualquier personaje
  que le bloquee el paso, y emite señales de cambio de estado y bloqueo prolongado.
- Simulación externa determinista (`MANUAL`), captura/restauración/reproducción de estado con señales diferidas y
  reproducción de instantáneas `REPLICA` para repeticiones o multijugador.

**Cámara**

- Orbita con Clic der. y hace zoom con la rueda del ratón. La distancia y la inclinación vertical (pitch) siguen una
  curva enlazada que se nivela suavemente de cerca para mantener visible el suelo por delante. Los perfiles de encuadre
  la sustituyen por curvas propias, moldeadas en un editor del **Inspector** (Inspector) que mueve la cámara del editor
  a lo largo de su trayectoria y muestra cuánto suelo por delante queda a la vista.
- Seguimiento automático opcional para guiñada (yaw), pitch y zoom, cada uno con su propio resorte independiente con
  temporización independiente de los FPS y protecciones contra carreras hacia la cámara y giros bruscos.
- Mientras la cámara gira durante una pulsación mantenida con Clic izq., el cursor oculto sigue el mismo punto del suelo
  (`keep_aim_on_camera_turn`) para que el héroe mantenga un rumbo recto en vez de correr en círculos.
- `CameraArm`: se detiene ante paredes, montañas y techos detrás de la cámara, opcionalmente se acerca cuando hay
  oclusión y desvanece al personaje de cerca (`get_fade()`). `OrbitCameraRig` informa de cuándo empieza y termina una
  órbita con el ratón (`rotating_changed`).
- `OccludedSilhouette`: dibuja al héroe detrás de obstáculos como una única silueta plana con el equipo contorneado y un
  borde luminoso.

**Niveles**

- `LevelHost` intercambia niveles tras una pantalla `LoadingScreen` desenfocada (título, barra de progreso, consejos de
  control) mientras `PlayableHero` y la interfaz permanecen fuera del nivel.
- `LevelPortal` admite tanto avisos de confirmación (las plataformas "E Teletransporte: …" de la demo) como transiciones
  instantáneas.
- `PlayableHero` empaqueta personaje, entrada, soporte de cámara, brazo, cámara, marcador de clic y vista previa de ruta
  en una escena reutilizable con los auxiliares `place_at()` y `teleport()`.

**En el editor**

- Los componentes validan su configuración y muestran advertencias de configuración en vivo en el panel **Scene**
  (Escena) ante enlaces de nodos faltantes, padres no válidos o acciones faltantes en **Input Map** (Mapa de Entrada).
- Las vistas previas del editor muestran la vista inicial de la cámara, el modelo y la etiqueta de patrulla, el título
  del letrero de portal y las dimensiones de `StaticProp` sin escribir estado de vista previa en los archivos `.tscn`.

**También incluido**

- Ventana **Configuración (F10)** dentro del juego (Controles, Cámara, Personaje, Interfaz, Pantalla, Gráficos, Imagen,
  Sonido, la pestaña opcional Red y Actualizaciones) guardada en `user://settings.cfg`, con cambio de idioma de
  interfaz al vuelo.
- Observabilidad del personaje para animaciones, efectos visuales, audio e interfaz: señales de estado, consultas
  de paso/pie/marcha, vectores locales de movimiento y aceleración, velocidad de giro, consultas de
  superficie/normal/pendiente del suelo (`GroundSurface`) y `get_debug_facts()` para un panel de depuración
  (**Configuración (F10) → Interfaz → Estado del personaje y eventos**).
- Paneles de depuración descritos en recursos `.tres` y con vista previa en el **Inspector** (Inspector): la
  frecuencia de fotogramas, el estado del personaje, los objetos interactuables, la ayuda de controles y la red,
  separados en las esquinas de la pantalla y dimensionados en píxeles de la pantalla (**Configuración (F10) →
  Interfaz → Tamaño de los paneles de depuración**).
- Tres niveles de demo conectados mediante transiciones `LevelPortal` (demostrando navegación, escaleras y pendientes,
  rutas de patrulla, puntos de interés, objetos con interacción por clic y prioridad por proximidad, cursores
  personalizados adaptados al DPI, siluetas ocluidas y aspectos seleccionables del héroe), además de una demo en red de
  hasta 8 jugadores (`gdscript/network/net_launcher.tscn`).
- Conjunto de pruebas headless que cubre movimiento, entrada, acciones, observabilidad de estado, escaleras/pendientes,
  cámara y brazo, aspectos, configuración/l10n, paneles de depuración, niveles, patrullas, objetos interactuables,
  cursores personalizados, objetos sólidos, repeticiones y red, además de comprobaciones del lado del editor.

**No incluido:** compatibilidad con mando (gamepad), menú de reasignación de teclas en partida ni animaciones
esqueléticas de personajes. Las asignaciones de entrada se editan en **Project → Project Settings → Input Map**
(Proyecto → Configuración del Proyecto → Mapa de Entrada); la interfaz lee las asignaciones actuales dinámicamente. Los
modelos de personajes son ensamblajes estáticos de primitivas.

## Cómo encaja todo

```
ratón, WASD ──► PointClickMoveInput ──move_to(point)────► NavigationMover ──► GroundMotion
                                    ──steer(direction)──► (ruta o             (aceleración, frenado,
                                                           dirección)          giro: matemática pura)
                                                               │ velocidad vía NavigationMoverDrive
                                                               ▼
Shift, Space ──► CharacterActionInput ──────────────────► GroundCharacter
                                                          (CharacterBody3D: gravedad, salto, esprint,
                                                           move_and_slide, giro del modelo)

ratón ──► OrbitCameraRig ──► CameraArm ──► Camera3D
```

- **Solo `GroundCharacter` mueve el cuerpo.** Las fuentes de movimiento devuelven velocidad horizontal y nunca llaman a
  `move_and_slide()`, manteniendo la gravedad, los saltos, la sujeción en bordes y futuros empujes en un solo lugar.
- **`GroundMotion` es matemática pura sin nodos de escena**, así que puede probarse de forma aislada.
- **El personaje no sabe nada de la entrada del jugador.** Los nodos de entrada viven en `playable_hero.tscn`, no en
  `player.tscn`. Para un PNJ, instancia `player.tscn` sin `Silhouette` ni `Appearance` y dirige
  `NavigationMover.move_to()` desde la IA.
- **El héroe vive fuera de los niveles.** En `gdscript/main.tscn`, `Hero` es hermano de `LevelHost` para que los niveles
  se intercambien a su alrededor.
- **Los addons nunca leen `Settings`.** Cada nodo lee sus propias propiedades exportadas; solo
  `settings_applier.gd`, `image_settings_applier.gd`, `demo_ui_root.gd` y la ventana de configuración de la demo usan
  el autoload `Settings`.

Detalles: [Arquitectura](docs/es/architecture.md).

## Uso en tu proyecto

Copia los paquetes que necesites de `addons/iso_orbit/` a la misma ruta de tu proyecto. Los 11 paquetes
independientes pueden usarse por separado o juntos. Hay 4 adaptadores opcionales. Cada uno necesita los dos
paquetes indicados en `dependencies` en su archivo `module.json`. Para mover un personaje al hacer clic en el
suelo, instala `click_to_move`, `ground_character` y `adapter_click_to_move_to_ground_character`.

| Addon | Qué ofrece |
|---|---|
| `orbit_camera` | `OrbitCameraRig` y `CameraArm`; funciona con cualquier objetivo `Node3D` |
| `click_to_move` | `NavigationMover`, `GroundMotion`, `LocomotionSettings`, `PointClickMoveInput`, `ClickMarker`, `NavigationPathView` y `PatrolController` |
| `ground_character` | `GroundCharacter`, `CharacterDrive`, `GroundSurface`, `FallSettings`, `LedgeGuard`, `Stamina`, `CharacterActionInput`, `CharacterSounds`, `HandSway`, `CharacterHover`, `CharacterAppearance`, `CharacterMonitor` y `StaminaBar` |
| `occluded_silhouette` | Silueta plana + contorno de equipo + superposición de shader de borde tras obstáculos |
| `points_of_interest` | Áreas `PointOfInterest` y notificaciones `DiscoveryToast` |
| `interactables` | `Interactable`, `InteractablePointer` e `InteractableDebugView`: resaltado al pasar el cursor, oclusión por muros, comprobaciones unificadas de alcance/proximidad y selección por prioridad |
| `cursors` | `CursorStyle`, `CursorBinding` y `CursorController`: cursores de ratón por hardware, estáticos y animados, adaptados al DPI y vinculados a `Input.CursorShape` |
| `ui_screens` | Pila de ventanas pausables `UiRoot`, `FpsCounter`, `InputNames` y `ActionTexts` |
| `debug_panels` | `DebugPanel`, sus recursos de diseño, `DebugPanelStyle` y `DebugPanelDock`: paneles de depuración sobre el juego descritos en archivos `.tres`, con vista previa en el **Inspector** (Inspector) |
| `levels` | `LevelHost`, `LevelSet`, `LevelPortal`, `SpawnPoint` y `LoadingScreen` |
| `network` | Red cliente-servidor autoritativa (`ENetTransport`, `LoopbackNetwork`, predicción, reconexión, esquemas de mundo/espacio, superposición de conexión) |
| `adapter_click_to_move_to_ground_character` | `NavigationMoverDrive`: conecta `click_to_move` con `ground_character` |
| `adapter_click_to_move_to_interactables` | `ClickToInteract`: conecta `click_to_move` con `interactables` para interactuar por clic a distancia |
| `adapter_ground_character_to_network` | `GroundCharacterNetCodec` y `GroundCharacterNetInput`: conecta `ground_character` con `network` |
| `adapter_levels_to_network` | `NetLevels` y `NetLevelLoad`: conecta `levels` con `network` |

Para la integración funcional más rápida, sigue
[Transferir el héroe de la demo](docs/es/integration.md#transferir-el-héroe-de-la-demo-a-tu-proyecto) con su nivel de
prueba mínimo y su lista de verificación. El héroe funciona sin la ventana de configuración ni el sistema de niveles de
la demo.

Para un cuerpo propio o una IA, llama a `NavigationMover.move_to(point)` o `steer(direction)` y aplica
`compute_velocity(delta)` una vez por tick de física; consulta
[Tu propio cuerpo](docs/es/integration.md#tu-propio-cuerpo).

Consulta [Configuraciones](docs/es/configurations.md) para comparar preajustes y
[Preparación del proyecto](docs/es/project-setup.md) para acciones requeridas, capas de física y dependencias opcionales
de la demo.

## Documentación

- **Inicio:** [Primeros pasos](docs/es/getting-started.md) · [Controles](docs/es/controls.md) ·
  [Configuraciones](docs/es/configurations.md) · [Configuración](docs/es/settings.md)
- **Código:** [Arquitectura](docs/es/architecture.md) · [Uso en tu proyecto](docs/es/integration.md) ·
  [Preparación del proyecto](docs/es/project-setup.md) · [Migración a 2.0.0](docs/es/migration-2.0.md)
- **Sistemas:** [Locomoción](docs/es/systems/locomotion.md) · [Cámara](docs/es/systems/camera.md) ·
  [Entrada](docs/es/systems/input.md) · [Personajes](docs/es/systems/characters.md) ·
  [Audio](docs/es/systems/audio.md) · [Interfaz de usuario](docs/es/systems/ui.md) ·
  [Mundo y navegación](docs/es/systems/world-and-navigation.md) · [Niveles](docs/es/systems/levels.md)
- **Mantenimiento:** [Pruebas](docs/es/testing.md) · [Problemas conocidos](docs/es/known-issues.md) ·
  [Glosario](docs/es/glossary.md) · [Hoja de ruta](docs/es/roadmap.md)

## Estructura del repositorio

| Carpeta | Contenido |
|---|---|
| `addons/iso_orbit/` | Addons reutilizables independientes y paquetes explícitos `adapter_*` |
| `gdscript/` | Aplicación demo que ensambla los addons: `boot.tscn`, `main.tscn`, `playable_hero.tscn`, configuración, HUD, PNJ, objetos interactivos y demo en red |
| `shared/` | Contenido compartido de la demo para GDScript y un futuro ejemplo en C#: niveles (`shared/world/levels/`), objetos sólidos (`shared/world/props/`), personajes, equipo, shaders, texturas, audio y tema de interfaz (consulta [shared/README.es.md](shared/README.es.md)). También contiene `WorldLighting`, el autoload `ShaderIncludes` y tres scripts de objetos sólidos; los niveles colocan personajes de la demo de `gdscript/npc/` y objetos de `gdscript/things/` |
| `l10n/` | Traducciones de la interfaz (gettext `.po`) |
| `tests/` | Suites de verificación headless |
| `docs/` | Documentación multilingüe |

## Pruebas

```bash
godot --headless --fixed-fps 60 --path . --script res://tests/run_checks.gd
```

Sustituye `godot` por tu ejecutable de Godot 4.7.2 o 4.8 (en Windows, usa la compilación `_console.exe` para obtener
salida estándar y códigos de salida). Para ejecutar suites concretas, pasa filtros de nombre tras `--`, como
`-- camera input`. Sale con código `1` ante cualquier fallo. Detalles: [Pruebas](docs/es/testing.md).

## Hoja de ruta

- Un ejemplo en C# en `csharp/` que comparta los niveles de `shared/world/levels/`.
- Animaciones esqueléticas con esqueleto (rig) dirigidas por las señales y consultas de `GroundCharacter` en un
  `AnimationTree`.

## Licencia

MIT — consulta [LICENSE](LICENSE). Excepción: `icon.svg`, el logotipo de Godot de Andrea Calabró, con licencia CC BY
4.0.

---

*Esta página corresponde a Iso & Orbit 2.0.0.*
