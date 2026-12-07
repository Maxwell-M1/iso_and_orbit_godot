<!-- translation of docs/en/configurations.md @ 0a81aa8112c7 -->
# Configuración del héroe jugable

[← Índice de documentación](index.md)

> Esta es una traducción del [original en inglés](../en/configurations.md). Si hay diferencias, la versión en inglés es
> la correcta.

Parte de `gdscript/player/playable_hero.tscn` después de completar
[Transferir el héroe de la demo](integration.md#transferir-el-héroe-de-la-demo-a-tu-proyecto). Los tres preajustes
siguientes mantienen intactas las dimensiones de cápsula proporcionadas, el recurso `LocomotionSettings` y las máscaras
de colisión de cámara, cambiando únicamente cómo dirige el jugador al héroe y controla la cámara.

| Configuración | Ideal para | Principal compromiso |
|---|---|---|
| [Valor predeterminado: órbita manual](#valor-predeterminado-órbita-manual) | Encuadre estable con búsqueda de rutas por Clic izq. y dirección directa al mantener Clic izq. | El jugador rota la cámara manualmente con Clic der. |
| [Movimiento con ratón guiado por rutas](#movimiento-con-ratón-guiado-por-rutas) | Navegar alrededor de obstáculos horneados mientras se mantiene Clic izq. | Las rutas pueden alternar entre caminos cerca de rampas y salientes |
| [Exploración con seguimiento de cámara](#exploración-con-seguimiento-de-cámara) | Recorridos largos donde la cámara debe alinearse suavemente detrás de la carrera | La cámara rota automáticamente al cambiar la dirección de viaje |

## Dónde cambiar un ajuste

Los valores provienen de tres capas; confirma cuál estás editando:

| Origen | Cuándo se aplica | Ejemplo |
|---|---|---|
| Valores predeterminados del script | Un nodo recién creado sin anulaciones en la escena | `PointClickMoveInput.keys_with_camera` tiene por defecto `SIDESTEP` |
| Escena guardada o recurso `.tres` | Una instancia de `playable_hero.tscn` / `player_locomotion.tres` | `playable_hero.tscn` establece `TURN` y `follow_time = 1.1 s` |
| Configuración de la demo (`SettingsApplier`) | Al iniciar y al editar en **Configuración (F10)** dentro de la demo | `user://settings.cfg` puede activar el seguimiento de cámara aunque esté desactivado en la escena |

En la demo, haz clic en **Configuración (F10) → Restablecer todo** antes de comparar preajustes. Los cambios del menú se
guardan en `user://settings.cfg`; las ediciones en vivo bajo **Scene → Remote** (Escena → Remoto) son temporales. Para
un héroe independiente, edita tu escena copiada o crea una escena heredada por variante (haz clic derecho sobre una
instancia en el panel **Scene** (Escena) y activa **Editable Children** (Hijos Editables) al editar nodos anidados).
Omite `SettingsApplier` salvo que quieras que los ajustes guardados de la demo sobrescriban las propiedades de la
escena.

Las rutas de nodos siguientes son relativas a la raíz `PlayableHero`:

| Qué ajustar | Nodo o recurso |
|---|---|
| Clic/mantener Clic izq., Clic der. + WASD, cursor | `PlayerInput` (`PointClickMoveInput`) |
| Modo de tecla de esprint y entrada de salto | `PlayerActionInput` (`CharacterActionInput`) |
| Velocidad, aceleración, frenado, velocidad de giro | `Character/NavigationMover` → `settings` (`player_locomotion.tres`) |
| Puente del controlador de desplazamiento al personaje | `Character/Drive` (`NavigationMoverDrive`, `mover = Character/NavigationMover`) |
| Salto, gravedad, escaleras, consumo de resistencia | `Character` (`GroundCharacter`) |
| Protección de bordes / recuperación de resistencia | `Character/LedgeGuard` / `Character/Stamina` |
| Órbita con Clic der., seguimiento, pitch y zoom | `CameraRig` (`OrbitCameraRig`) |
| Colisión de cámara, acercamiento y desvanecimiento | `CameraRig/CameraArm` (`CameraArm`) |
| Modo visual flotante | `Character/Visual/Hover` (`CharacterHover`) |

Las propiedades angulares de `OrbitCameraRig` y `LocomotionSettings.turn_speed` se muestran en **grados en el
Inspector** (Inspector), mientras que GDScript asigna **radianes** (`deg_to_rad(30.0)`). `Camera3D.fov` usa grados tanto
en el Inspector como en código. La inclinación vertical (pitch) hacia abajo es negativa en código, mientras que
**Configuración (F10) → Cámara → Inclinación hacia abajo** muestra grados positivos, y **Altura** muestra 0–100% (`55%`
corresponde a `follow_zoom_level = 0.55`, no a metros).

## Valor predeterminado: órbita manual

Coincide con `playable_hero.tscn` sin modificar y con la demo tras **Restablecer todo**. Hacer Clic izq. traza rutas
alrededor de obstáculos, mantener Clic izq. dirige directamente y Clic der. + WASD mueve según la cámara. La cámara
sigue la posición del cuerpo sin rotar automáticamente.

| Parte | Valores clave |
|---|---|
| `LocomotionSettings` | `max_speed = 5.5`, `sprint_speed_multiplier = 1.5`, `acceleration_time = 0.18`, `stop_time = 0.22`, `turn_speed = 720°/s` |
| `GroundCharacter` | `jump_height = 1.0`, `gravity_scale = 3.0`, `max_step_height = 0.3`, `sprint_tires = true`, `sprint_duration = 5.0` |
| `PointClickMoveInput` | `hold_mode = STEER`, `hold_delay = 0.2`, ambos modos de teclas `TURN`, `look_around_while_held = true`, `keep_aim_on_camera_turn = true` |
| `OrbitCameraRig` | `follow_movement = false`, `follow_pitch = false`, `follow_zoom = false`, `mouse_pitch = false`, `height_follow_time = 0.15 s` |
| Encuadre inicial | `start_yaw = 45°`, `start_zoom = 0.55`, `Camera3D.fov = 45°` |
| `CameraArm` | `keep_out_of_geometry = true`, `pull_in_on_occlusion = false`, `collision_mask` = capas 1 y 3 |

Mantén `LedgeGuard.enabled = true` y `CameraArm.fade_target = Character/Visual`. `OccludedSilhouette` dibuja al héroe a
través de paredes, mientras que `CameraArm` mantiene la cámara fuera de la geometría: cumplen funciones distintas.

**Verificación:** haz Clic izq. más allá de una pared con una ruta alrededor, mantén Clic izq. hacia la pared y después
mantén Clic der. durante una pulsación mantenida con Clic izq. para mirar alrededor. El clic debe rodear la pared,
mantener Clic izq. debe deslizarse o detenerse contra la colisión y mirar alrededor debe mantener el rumbo. Prueba un
escalón de 0,2 m y un salto con Space (Espacio) antes de cambiar valores de locomoción.

## Movimiento con ratón guiado por rutas

Parte del preajuste predeterminado y actualiza estas propiedades en `PlayerInput`:

| Propiedad | Valor | Efecto |
|---|---|---|
| `hold_mode` | `FOLLOW_POINT` | Mantener Clic izq. actualiza un destino de navegación en lugar de dirigir directamente |
| `stop_on_release` | `true` | Soltar Clic izq. frena en el sitio en lugar de terminar la ruta |
| `keys_with_camera` | `OFF` | Desactiva Clic der. + WASD |
| `keys_with_camera_steer` | `OFF` | Desactiva la dirección diagonal con A / D durante Clic izq. + Clic der. |

Deja desactivados los tres interruptores de seguimiento de cámara para que el ángulo siga siendo manual. No se necesitan
cambios en `LocomotionSettings`.

Un Clic izq. breve sigue terminando la carrera hasta el punto clicado. `stop_on_release` se aplica **solo a
pulsaciones mantenidas** y se ajusta en el **Inspector** (Inspector) o en código (no está expuesto en el menú de
configuración de la demo). Establecer ambos modos de teclas en `OFF` **no** desactiva la carrera dirigida por cámara con
Clic izq. + Clic der. (que sigue avanzando en línea recta sin búsqueda de rutas).

Elige este preajuste cuando tus niveles tengan mallas horneadas sin huecos y raycasts de suelo sin ambigüedades. Cerca
de rampas o plataformas superpuestas, los raycasts pueden cambiar de elevación y reconstruir rutas; prefiere `STEER` si
buscas control manual directo ahí. Recuerda que una ruta vacía recurre al movimiento recto; inspecciona la malla
horneada si el héroe camina contra una pared.

**Verificación:** mantén Clic izq. al otro lado de una pared, desliza el cursor hacia otro punto alcanzable y suelta a
mitad de camino: el héroe debe rodear la pared, reorientar su destino y frenar al soltar. Después haz un Clic izq. breve
y verifica que corre hasta llegar al marcador.

## Exploración con seguimiento de cámara

Parte de los ajustes predeterminados de entrada `STEER` y `TURN` y activa estas propiedades en `CameraRig`:

| Propiedad | Valor | Motivo |
|---|---|---|
| `follow_movement` | `true` | Alinea suavemente la guiñada de cámara detrás de las carreras por Clic izq. y las dirigidas con el cursor |
| `follow_time` | `1.1 s` | Tiempo de estabilización ajustado para la escena del héroe |
| `follow_toward_camera_angle` | `30°` | Ignora carreras casi rectas hacia la cámara |
| `sharp_turn_speed` | `360°/s` | La mitad de `LocomotionSettings.turn_speed` (720°/s), filtrando giros bruscos de vuelta |
| `follow_wait_after_rotate` | `true` | Mantiene una vista orbitada manualmente hasta que el héroe se detiene o recibe una nueva orden de movimiento |
| `follow_pitch` / `follow_pitch_angle` / `follow_pitch_time` | `true` / `−22°` / `1.1 s` | Nivela el pitch a un ángulo hacia delante al correr |
| `follow_zoom` / `follow_zoom_level` / `follow_zoom_time` | `true` / `0.55` / `1.5 s` | Vuelve suavemente al zoom predeterminado al correr |

Los seguimientos de guiñada, pitch y zoom son independientes: deja `follow_zoom` desactivado si el zoom con la rueda del
ratón debe conservarse, y deja `follow_pitch` desactivado si la rueda del ratón debe seguir controlando el pitch por sí
sola.

En la demo, activa **Girar la cámara siguiendo la carrera**, **Alinear inclinación de cámara al correr** y **Alinear
altura de cámara al correr** en **Configuración (F10) → Cámara** (sus objetivos predeterminados coinciden con la tabla).

La órbita manual con Clic der. siempre tiene prioridad sobre el seguimiento, y las carreras con Clic der. + WASD nunca
tienen seguimiento porque Clic der. está pulsado. Mantén conectado `PlayerInput.run_requested` a
`CameraRig.end_follow_wait` y `PlayerInput.keep_aim_on_camera_turn = true` para que la espera tras orbitar termine con
nuevas órdenes de Clic izq. y la rotación de cámara nunca curve la dirección con cursor.

**Verificación:** corre cruzando la pantalla, gira 90° y luego invierte la marcha recto hacia la cámara: el giro de 90°
debe alinear suavemente la cámara detrás de ti mientras que la inversión no debe dar un latigazo. Orbita manualmente con
Clic der. a mitad de carrera y suelta: la vista elegida debe mantenerse hasta parar o emitir una nueva orden con
Clic izq. Repite junto a una pared para verificar `CameraArm`.

Equivalente en código para un héroe independiente (ejecutado en `_ready()` de tu escena de juego):

```gdscript
extends Node3D

@onready var hero: PlayableHero = $Hero


func _ready() -> void:
    hero.place_at($Spawn, false)
    var rig := hero.camera_rig
    rig.follow_movement = true
    rig.follow_time = 1.1
    rig.follow_toward_camera_angle = deg_to_rad(30.0)
    rig.sharp_turn_speed = deg_to_rad(360.0)
    rig.follow_wait_after_rotate = true
    rig.follow_pitch = true
    rig.follow_pitch_angle = deg_to_rad(-22.0)
    rig.follow_pitch_time = 1.1
    rig.follow_zoom = true
    rig.follow_zoom_level = 0.55
    rig.follow_zoom_time = 1.5
```

En la demo completa, cambia las preferencias mediante **Configuración (F10)** o `Settings.set_value()` para que los
ajustes guardados se mantengan sincronizados.

## Opcional: un héroe flotante

Cualquiera de los preajustes anteriores se combina con el modo flotante: activa `Character/Visual/Hover.enabled = true`
en el **Inspector** (Inspector) o marca **Configuración (F10) → Personaje → Flotar sobre el suelo** en la demo. Mantén
`height = 0.35 m`, `glide_time = 0.3 s` y `player_floating_fall.tres` (`gravity_scale = 0.5`, `max_speed = 2 m/s`).

El modo flotante mueve solo el modelo visual: el cuerpo de colisión sigue subiendo escaleras, cayendo por desniveles y
respetando `LedgeGuard`. Los saltos alcanzan el mismo ápice y descienden suavemente a 2 m/s (por debajo de
`landing_min_speed = 2.5 m/s`), suprimiendo los pasos y el audio de aterrizaje. Comprueba el margen libre del techo
porque el modelo elevado sobresale por encima de la cápsula. Detalles: [Personajes](systems/characters.md) y
[Locomoción](systems/locomotion.md).

## Ajustar sin romper la configuración

- **Haz únicos los recursos compartidos antes de editar por personaje:** en el **Inspector** (Inspector), haz clic en
  **Make Unique** (Hacer Único) sobre `NavigationMover.settings` y guárdalo en una nueva ruta `.tres` antes de editar un
  personaje; editar un recurso compartido afecta a todos los controladores de desplazamiento que lo usan, mientras que
  sustituir `mover.settings` afecta de inmediato solo a ese controlador.
- **Ten en cuenta la distancia de frenado al esprintar:** `acceleration_time` y `stop_time` se aplican a la velocidad
  base. Como esprintar mantiene la misma tasa de frenado, un esprint de 1,5× tarda 1,5× más en detenerse (~0,33 s y
  ~1,36 m a 8,25 m/s frente a ~0,22 s y ~0,61 m a 5,5 m/s).
- **Mantén `sharp_turn_speed` acoplado a `turn_speed`:** mantén `OrbitCameraRig.sharp_turn_speed` en la mitad de
  `LocomotionSettings.turn_speed` o menos siempre que ajustes la velocidad de giro.
- **Mantén alineados el cuerpo, la protección y la navegación:** redimensionar la cápsula o cambiar `max_step_height` /
  `floor_max_angle` requiere revisar `LedgeGuard.max_drop` y las propiedades **Agents** de `NavigationMesh`, y volver a
  hornear después.
- **Cambia una variable cada vez:** usa **Configuración (F10) → Interfaz → Línea de ruta del personaje** y **Estado del
  personaje y eventos** (además de **Debug → Visible Navigation** (Depurar → Navegación Visible) en el editor) para
  aislar problemas de rutas, colisión, entrada y cámara.

Referencias completas: [Entrada](systems/input.md), [Locomoción](systems/locomotion.md) y [Cámara](systems/camera.md).

---

*Esta página corresponde a Iso & Orbit 2.0.0.*
