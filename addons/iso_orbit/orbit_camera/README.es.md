<!-- translation of addons/iso_orbit/orbit_camera/README.md @ 3211620634eb -->
# Cámara orbital

[← Índice de documentación (repositorio de la demo)](../../../docs/es/index.md)

[English](README.md) · **Español** · [日本語](README.ja.md) · [Português (Brasil)](README.pt_BR.md) · [Русский](README.ru.md) · [Türkçe](README.tr.md) · [简体中文](README.zh_CN.md)

> Esta es una traducción del [original en inglés](README.md).
> Si hay diferencias, la versión en inglés es la correcta.

Una cámara orbital para juegos isométricos y cenitales. Sigue a cualquier objetivo `Node3D`, orbita con Clic der. +
ratón y hace zoom con la rueda del ratón siguiendo una curva enlazada de distancia e inclinación vertical (pitch), o las
curvas de un perfil de encuadre moldeado en el **Inspector** (Inspector). Admite seguimiento automático independiente
del giro horizontal, alineación de pitch y alineación de zoom al correr, además de colisión con obstáculos,
acercamiento opcional por oclusión y desvanecimiento del objetivo a corta distancia.

Parte de Iso & Orbit. Probado en Godot 4.7.2 y 4.8. Licencia MIT (consulta `LICENSE`).
Independiente: no requiere ningún otro addon.

| Script | Clase | Responsabilidad |
|---|---|---|
| `orbit_camera_rig.gd` | `OrbitCameraRig` (`Node3D`) | Seguimiento del objetivo, órbita con Clic der. (`rotating_changed`), zoom con la rueda del ratón y seguimiento automático opcional |
| `camera_arm.gd` | `CameraArm` (`Node3D`) | Colocación de cámara, evasión de geometría, acercamiento opcional por oclusión y desvanecimiento cercano (`get_fade()`) |
| `orbit_camera_framing.gd` | `OrbitCameraFraming` (`Resource`) | Perfil de encuadre: curvas de pitch y distancia a lo largo del zoom para `OrbitCameraRig.framing` |
| `editor/`, `plugin.cfg` | — | Plugin del editor **Iso & Orbit – Camera** (Iso & Orbit – Cámara): el editor de encuadre en el **Inspector** (Inspector) del rig |

## Configuración

1. Copia esta carpeta en `res://addons/iso_orbit/orbit_camera/`.
2. Abre **Project → Project Settings → Input Map** (Proyecto → Configuración del Proyecto → Mapa de Entrada) y añade
   `camera_rotate` (Clic der.), `camera_zoom_in` (rueda del ratón arriba) y `camera_zoom_out` (rueda del ratón abajo).
   Los nombres de acción son propiedades exportadas; las acciones ausentes registran un error al iniciar y permanecen
   inactivas.
3. Añade el subárbol de cámara junto a tu objetivo en movimiento (no como su hijo), asigna `CameraRig.target` en el
   **Inspector** (Inspector) y mantén el rig, el brazo, la cámara y sus ancestros con **Transform → Scale** `(1, 1, 1)`:

   ```text
   Scene
   ├── Character (objetivo en movimiento)
   └── CameraRig (Node3D + orbit_camera_rig.gd; target = ../Character)
       └── CameraArm (Node3D + camera_arm.gd)
           └── Camera3D (Current = On)
   ```

   El rig y el brazo detectan automáticamente sus primeros hijos directos `CameraArm` y `Camera3D` (o asigna
   `arm`/`camera` explícitamente). Deja la transformación local de `Camera3D` en identidad porque `CameraArm` la
   controla en tiempo de ejecución; en el editor, el rig previsualiza su encuadre inicial (`start_zoom`, `start_yaw`)
   sin escribir transformaciones de vista previa en la escena guardada. Activa **Current** en **Inspector** (Inspector)
   → **Camera3D** (el encuadre de la demo usa 45° de FOV y 300 m de plano lejano).
4. Coloca la geometría sólida del mundo en la capa de física 1 (`CameraArm.collision_mask` usa por defecto las capas 1
   y 3, `0b101`, donde la capa 3 aloja bloqueadores exclusivos de cámara como techos). Deja a los personajes fuera de
   esta máscara, o añade `camera_ignore` a los cuerpos o raíces de objetos que quieras ignorar. Opcionalmente asigna
   `CameraArm.fade_target` para desvanecer la raíz de un modelo de cerca (reasignar `fade_target` en ejecución limpia
   automáticamente la transparencia del objetivo anterior; `get_fade()` devuelve el valor actual de desvanecimiento
   incluso sin `fade_target`).
5. Si `target` se mueve en ticks de física, abre **Project → Project Settings → General → Physics → Common → Physics
   Interpolation** (Proyecto → Configuración del Proyecto → General → Físicas → Común → Interpolación de Física)
   (activa primero **Advanced Settings** (Ajustes Avanzados) en la esquina superior derecha) y actívalo. El rig sigue
   `target.get_global_transform_interpolated()` en `_process()` y desactiva su propia interpolación de física (heredada
   por brazo y cámara).
6. Opcionalmente, activa el plugin **Iso & Orbit – Camera** en **Project → Project Settings → Plugins** (Proyecto →
   Configuración del Proyecto → Plugins) para tener el editor de encuadre encima de **Framing** en el **Inspector**
   (Inspector) del rig. Asigna ahí un nuevo `OrbitCameraFraming` y remodela sus curvas de pitch y distancia mientras un
   deslizador mueve la cámara del editor a lo largo de su trayectoria. Los perfiles funcionan en el juego sin el plugin.
   Para ver la propia vista, activa **Cinematic Preview** (Vista Previa Cinemática) en el menú **Perspective**
   (Perspectiva) del viewport 3D y ajusta el perfil en una escena donde el objetivo esté en un nivel real: haz clic
   derecho en la instancia que contiene el rig en el panel **Scene** (Escena), elige **Editable Children** (Hijos
   Editables) y selecciona su rig (desactívalo de nuevo antes de guardar). El repositorio de la demo tiene un banco de
   pruebas de encuadre con objetos de tamaño conocido desde 3 m hasta 100 m por delante (consulta
   [Cámara](../../../docs/es/systems/camera.md#el-editor-de-encuadre)).

Los valores por defecto del script configuran órbita manual (los tres interruptores de seguimiento desactivados). Para
los parámetros de seguimiento afinados del héroe de la demo, establece `follow_time = 1.1 s`,
`follow_pitch_angle = −22°`, `follow_pitch_time = 1.1 s`, `follow_zoom_level = 0.55`, `follow_zoom_time = 1.5 s`,
`follow_wait_after_rotate = true` y `height_follow_time = 0.15 s`, y luego activa `follow_movement`, `follow_pitch` y/o
`follow_zoom` según quieras. Los ángulos se muestran en grados en el **Inspector** (Inspector) y usan radianes
(`deg_to_rad()`) en GDScript.

Con `follow_wait_after_rotate = true`, el seguimiento automático se pausa tras una órbita manual con Clic der. hasta que
el objetivo reduce la velocidad o `end_follow_wait()` informa de una nueva orden de movimiento (`playable_hero.tscn`
conecta `PointClickMoveInput.run_requested` a `end_follow_wait()`; no conectes `hold_pending_changed` a
`set_follow_paused()`). Mantén `sharp_turn_speed` en la mitad de la velocidad de giro del personaje o menos (360°/s para
los 720°/s de la demo). `get_turn_speed_warning(target_turn_speed)` comprueba esto con la velocidad de giro del objetivo
en radianes por segundo: devuelve un texto de advertencia, o una cadena vacía cuando los ajustes son correctos.

Pausar termina cualquier órbita activa con Clic der. y libera el cursor; las ventanas superpuestas que se abren sobre un
juego sin pausar (como en multijugador) llaman a `end_rotation()`. Escucha `rotating_changed(rotating)` para reaccionar
cuando empieza o termina la órbita con ratón. Puedes omitir `CameraArm` y colocar `Camera3D` directamente bajo
`OrbitCameraRig` si no necesitas evasión de obstáculos ni desvanecimiento.

El desplazamiento está desactivado por defecto. Activa `pan_enabled` y asigna Clic central a `camera_pan`, la tecla
física C a `camera_pan_modifier` y Clic izq. a `camera_pan_drag`. Por defecto debes mantener pulsados C y Clic izq.
Para usar solo C, desactiva `pan_require_button` como en la demo. Clic central funciona en ambos modos. Si un menú
deja que el juego siga en marcha, activa `pan_input_paused` hasta que se cierre. El control de la interfaz que tenga
el foco del teclado tiene prioridad sobre el modificador.

Con `pan_speed` al 100%, mover el ratón 100 píxeles desplaza el punto de enfoque 2,5 m en la misma dirección con
cualquier zoom o inclinación. Activa `pan_inverted` para invertir el sentido. La rueda del ratón sigue controlando
el zoom durante el arrastre.

Al desplazarse, la cámara captura el ratón y lee su movimiento relativo. Cuando recibas `pan_gesture_changed`,
comprueba `is_panning()` y usa `get_pan_anchor()` para fijar el puntero en coordenadas del área de visualización.
`pan_changed` también indica cambios en `can_recenter()`.

Con `CameraArm`, el punto de enfoque sigue el terreno según `height_follow_time`. El método `get_surface_height(at)`
devuelve la altura de la superficie más alta que bloquea el brazo en un intervalo de 100 m por encima y por debajo
del punto. Aplica `collision_mask` e `ignored_groups`. Si no hay intersección, devuelve `NAN` y la cámara conserva
la última altura. Con un nodo `Camera3D` como hijo directo, el punto de enfoque se mantiene a la altura del
objetivo.

El nodo de la cámara asigna a `CameraArm.target_offset` el vector desde el origen del brazo hasta el punto de
seguimiento en los ejes globales. La transparencia del personaje depende de la distancia a ese punto. Sin
desplazamiento, la distancia equivale a la longitud del brazo. Durante el desplazamiento, `pull_in_on_occlusion`
mantiene visible el punto de enfoque aunque un obstáculo oculte al personaje.

## Pruebas y alcance

En el repositorio de la demo, ejecuta `tests/run_checks.gd -- camera_checks camera_arm editor_authoring` (comando en
`docs/es/testing.md`), cubriendo órbita, `rotating_changed`, seguimiento, zoom, perfiles de encuadre, colisión,
acercamiento por oclusión, `get_fade()`, limpieza de `fade_target` en ejecución, orden de entrada, vistas previas no
destructivas en el editor y el editor de encuadre.

`OrbitCameraRig` requiere un objetivo `Node3D` y ancestros sin escala; `CameraArm` consulta colisionadores físicos (las
mallas visuales sin formas de colisión no lo bloquean).

Para la curva completa de zoom, perfiles de encuadre, propiedades y detalles de oclusión, consulta
[Cámara](../../../docs/es/systems/camera.md); para transferir el héroe, consulta
[Integración](../../../docs/es/integration.md#transferir-el-héroe-de-la-demo-a-tu-proyecto) y
[Preparación del proyecto](../../../docs/es/project-setup.md).

---

*Esta página corresponde a Iso & Orbit 2.0.1.*
