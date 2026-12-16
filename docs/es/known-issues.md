<!-- translation of docs/en/known-issues.md @ 5339a8efc4d1 -->
# Problemas conocidos

[← Índice de documentación](index.md)

> Esta es una traducción del [original en inglés](../en/known-issues.md). Si hay diferencias, la versión en inglés es la
> correcta.

Limitaciones conocidas del proyecto y peculiaridades del motor Godot, con soluciones prácticas.

## Limitaciones

- **Solo ratón y teclado:** la entrada con mando no es compatible.
- **Sin menú de reasignación de teclas en partida:** edita las asignaciones en **Project → Project Settings → Input
  Map** (Proyecto → Configuración del Proyecto → Mapa de Entrada) o mediante `InputMap` en código. La interfaz actualiza
  los nombres de teclas automáticamente, pero no se incluye pantalla de reasignación, detección de conflictos ni archivo
  de guardado de asignaciones (consulta
  [Nombres de teclas en los textos](systems/ui.md#nombres-de-teclas-en-textos)).
- **Sin animaciones esqueléticas:** los modelos de personaje incluidos son primitivas estáticas con balanceo procedural
  del báculo (`HandSway`). `GroundCharacter` expone todas las señales y consultas que necesita un `AnimationTree`:
  estado, mezclas de locomoción, movimiento y aceleración locales, ciclo de marcha y superficies del suelo (consulta
  [Qué informa el personaje](systems/locomotion.md#qué-informa-el-personaje)).
- **Rodadura del borde de la cápsula en escaleras:** como la base redondeada de una cápsula toca los bordes de los
  escalones en ángulos pronunciados, la velocidad horizontal cae a ~70% durante aproximadamente un tick por escalón y la
  subida de escalón sitúa el cuerpo unos centímetros pasado el borde. Usa un colisionador de rampa invisible para tramos
  largos de escaleras (consulta [Escaleras y pendientes](systems/locomotion.md#escaleras-y-pendientes)).
- **Flotar es solo visual:** `CharacterHover` eleva el modelo sin elevar la cápsula de colisión, así que los techos
  bajos pueden recortar el modelo, `OrbitCameraRig.focus_height` y `CameraArm.occlusion_points` siguen a la altura del
  cuerpo y el cuerpo sigue cayendo sobre huecos.
- **El eje vertical debe ser +Y:** `GroundCharacter` y sus auxiliares requieren `up_direction = Vector3.UP`.
- **Sin evasión dinámica entre personajes en movimiento:** `NavigationMover` no usa evasión RVO. Los personajes en
  movimiento en la capa de física 2 colisionan y se bloquean entre sí, y `PatrolController` pausa hasta despejar el
  camino. Los PNJ estáticos de puntos de interés están en la capa 1 y se hornean en la malla de navegación.
- **Las mallas de navegación están prehorneadas:** mover obstáculos en tiempo de ejecución no actualiza las rutas;
  vuelve a hornear en el editor tras modificar la geometría del nivel (consulta
  [Volver a hornear la malla de navegación](systems/world-and-navigation.md#reprocesar-la-malla-de-navegación)).
- **Motor y renderizador probados:** la demo completa está verificada en Godot 4.7.2 y 4.8, Jolt Physics y Forward+. Las
  suites principales de locomoción, personaje, repeticiones y fuentes de movimiento también pasan en GodotPhysics3D
  (consulta [Frecuencias de física y suites opcionales](testing.md#frecuencias-de-física-y-suites-opcionales)).
  `OccludedSilhouette` requiere soporte de búfer stencil.

## Entrada

- **El Clic izq. se ejecuta al soltar:** como `PointClickMoveInput` espera hasta `hold_delay` (0,2 s) para
  distinguir un clic de mantener el botón, un clic se dispara ~0,1 s tras pulsar y no al pulsar. Esto evita que mantener
  Clic izq. gire primero hacia una ruta al punto pulsado (consulta [Clic o mantener](systems/input.md#clic-o-mantener)).
- **Restricciones al reposicionar el cursor en algunas plataformas:** `keep_aim_on_camera_turn` mueve el puntero del
  sistema operativo mediante `Viewport.warp_mouse()`. En servidores gráficos que prohíben mover el cursor (como
  Wayland), el rumbo de carrera se sigue preservando mientras el cursor visible permanece fijo en pantalla.
- **Cambio de ruta en modo mantenido `FOLLOW_POINT`:** reconstruir la ruta continuamente cerca de rampas o plataformas
  elevadas puede saltar entre caminos; usa el modo predeterminado `STEER` si necesitas control directo en cambios de
  altura.
- **Soltar teclas modificadoras dentro de la pestaña incrustada Game (Juego):** cambiar el foco desde la pestaña
  incrustada **Game** (Juego) de Godot hacia el editor puede tragarse eventos de soltar tecla. `CharacterActionInput`
  limpia los esprints atascados por teclas modificadoras en el siguiente evento de ratón o teclado. Si se activan las
  Teclas especiales (Sticky Keys) de Windows (cinco pulsaciones de Shift), desactívalas en la configuración de Windows
  (consulta [Shift no se queda atascado](systems/input.md#shift-no-se-queda-atascado)).

## Cámara

- **Colisionadores adyacentes detrás de un obstáculo:** los shape casts de Jolt no informan de colisionadores ya
  solapados al inicio del lanzamiento. Cuando otro colisionador está justo detrás del obstáculo que contiene a la cámara
  (como una valla ante un acantilado), `CameraArm` comprueba por separado el volumen inicial y busca más cerca del
  objetivo (consulta
  [Detección de obstáculos de la
  cámara](systems/camera.md#cómo-distingue-el-brazo-entre-espacio-detrás-de-un-obstáculo-y-estar-dentro-de-un-cuerpo)).
- **Movimiento escalonado sin interpolación de física:** la interpolación de física está activada por defecto.
  Desactivarla (**Configuración (F10) → Pantalla → Interpolación de física (personaje y cámara)**) hace avanzar las
  posiciones del personaje y la cámara a 60 Hz, viéndose irregular en monitores de más de 60 Hz y provocando oscilación
  al girar durante el seguimiento automático de cámara.

## Pruebas

- **Agotamiento de la cola de trabajos de Jolt con `--fixed-fps`:** Jolt libera un trabajo de física solo cuando el
  grupo de hilos de trabajo completa su tarea (límite del grupo: 2048 trabajos). Con `--fixed-fps` en modo headless, los
  fotogramas se ejecutan uno tras otro más rápido de lo que despierta el grupo de hilos, imprimiendo *"Jolt Physics job
  system exceeded the maximum number of jobs"* y haciendo fallar a los ejecutores de pruebas que cuentan advertencias.
  `tests/run_checks.gd` lo evita sincronizando una tarea en cola del grupo de hilos por fotograma de física en
  `_physics_process()`; un ejecutor o una herramienta propia que avance la física de este modo necesita la misma
  espera. Los juegos en tiempo real no se ven afectados.

## Renderizado

- **Búfer stencil experimental:** `OccludedSilhouette` lee el búfer stencil en pasadas transparentes (experimental en
  Godot 4.5+); revisa primero este addon si futuras versiones de Godot cambian la sintaxis de shaders de stencil.
- **Proyección Y invertida en shaders en Godot 4.7:** bajo D3D12 y Vulkan, `PROJECTION_MATRIX[1][1]` es negativo en los
  shaders. El shader de borde de silueta usa `abs()` para que la conversión de fracción de pantalla a metros nunca se
  vuelva negativa y oculte el contorno.

## Archivos del proyecto

- **Las rotaciones redondeadas disparan advertencias de "non-uniform scale":** guardar valores de base `Transform3D` en
  `.tscn` con solo 4 dígitos provoca deriva de longitud de eje > `1e-5`. Serializa siempre los valores de `Transform3D`
  con precisión completa (9 dígitos significativos).
- **`shared/` aún mantiene unos pocos acoplamientos de GDScript:** las escenas de nivel, `teleport_pad.tscn` y
  `brazier_lever.tscn` adjuntan `point_of_interest.gd`, `spawn_point.gd`, `level_portal.gd` e `interactable.gd`; los
  niveles de demo colocan patrullas de `gdscript/npc/` y el bote de `gdscript/things/`; los prefabricados de la palanca
  y del brasero adjuntan `lever.gd` y `brazier.gd` de `gdscript/things/`; y `shared/world/` contiene `WorldLighting`,
  `shader_includes.gd` y cuatro scripts de objetos sólidos (`static_prop.gd`, `flicker.gd`, `hover_spin.gd`,
  `interact_zone_ring.gd`). Una versión en C# necesitará componentes equivalentes en C# o marcadores independientes del
  lenguaje.
- **Fugas de reproducción de audio al salir de inmediato en modo headless:** con `--fixed-fps`, el tiempo simulado del
  juego supera a la reproducción de audio en tiempo real, por lo que salir justo tras los pasos puede informar objetos
  `AudioStreamPlayback` fugados. Libera la escena y espera brevemente antes de cerrar (`tests/run_checks.gd` espera
  0,1 s).
- **Fuga de includes de shader en hilos al salir (Godot 4.7):** cargar un nivel en segundo plano mediante
  `LevelHost.change_level()` o `LevelSet.add_level()` cuando un include `.gdshaderinc` nunca se ha cargado en el hilo
  principal fuga un `RefCounted` por include al salir
  ([godotengine/godot#120661](https://github.com/godotengine/godot/issues/120661)). Mantén todos los includes de shader
  precargados al inicio (como hace `shared/world/shaders/shader_includes.gd` mediante **Project → Project Settings →
  Globals → Autoload** (Proyecto → Configuración del Proyecto → Globales → Autoload); registra del mismo modo los
  includes de tu propio juego). `tests/level_load_leak_checks.gd` carga cada nivel de la demo en un proceso de Godot
  aparte y falla ante cualquier fuga al salir, así que detecta un include que falte en esa lista.

---

*Esta página corresponde a Iso & Orbit 2.0.1.*
