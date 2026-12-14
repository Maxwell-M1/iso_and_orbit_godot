<!-- translation of docs/en/systems/camera.md @ 4016d30d4947 -->
# Cámara

[← Índice de documentación](../index.md)

> Esta es una traducción del [original en inglés](../../en/systems/camera.md).
> Si hay diferencias, la versión en inglés es la correcta.

`OrbitCameraRig` sigue a cualquier objetivo `Node3D`, orbita a su alrededor con Clic der. + ratón y ajusta distancia e
inclinación vertical (pitch) de forma conjunta con la rueda del ratón. Su hijo `CameraArm` coloca `Camera3D` sobre +Z
local, se acorta para mantener la cámara fuera de la geometría cercana y, opcionalmente, desvanece el objetivo a corta
distancia. El seguimiento automático del giro horizontal (yaw), la alineación de pitch y la alineación del zoom
mientras corre el objetivo son tres opciones independientes.

```text
PlayableHero (raíz estacionaria en la escena del héroe jugable)
├── Character (objetivo en movimiento)
└── CameraRig (OrbitCameraRig; target = ../Character)
    └── CameraArm (CameraArm)
        └── Camera3D (current = true)
```

Coloca `OrbitCameraRig` como hermano del objetivo en movimiento, no como su hijo: el rig controla su propia posición y
rotación globales. Mantén el rig, el brazo, la cámara y todos sus ancestros con **Transform → Scale** `(1, 1, 1)` para
que las longitudes del brazo y los radios de colisión sean precisos. En cada fotograma renderizado (`_process()`), el
rig lee `target.get_global_transform_interpolated()` y desactiva su propia interpolación de física en `_ready()` (los
hijos heredan este modo por defecto). Activa **Project → Project Settings → General → Physics → Common → Physics
Interpolation** (Proyecto → Configuración del Proyecto → General → Físicas → Común → Interpolación de Física), dentro
de **Advanced Settings** (Ajustes Avanzados), siempre que el objetivo se mueva en ticks de física; de lo contrario, el
objetivo avanzará a saltos visibles en cada tick de física. `height_follow_time` añade un suavizado vertical opcional
sobre la interpolación (útil en escaleras).

Deja la transformación local de `Camera3D` en identidad porque `CameraArm` controla su posición y rotación locales en
tiempo de ejecución. En `gdscript/player/playable_hero.tscn`, `Camera3D` tiene activado **Current** en **Inspector**
(Inspector), un FOV de 45° y un plano lejano de 300 m. Si otra cámara pasa a ser actual más adelante, vuelve a activar
**Current** en esta cámara cuando el héroe deba controlar la vista. Consulta
[Solo la cámara](../integration.md#solo-la-cámara) para la configuración independiente y
[Preparación del proyecto](../project-setup.md) para las acciones de **Input Map** (Mapa de Entrada) y las capas de
física.

En el editor de Godot, el rig previsualiza su vista inicial: situado `focus_height` por encima de `target`, rotado a
`start_yaw` y con el pitch y la distancia correspondientes a `start_zoom`, mientras `CameraArm` muestra `Camera3D` a
esa longitud. Como la transformación del rig, la de `Camera3D` y `length` del brazo (bajo un rig) se controlan en
tiempo de ejecución, los cambios en el editor vuelven a su sitio, `CameraArm.length` es de solo lectura bajo un rig y
guardar conserva los valores originales de la escena. Un rig sin `target` conserva la posición que le asignes en el
editor (consulta [La cámara en el editor](../editor_authoring.md#la-cámara-en-el-editor)).

## Qué valores están activos

Las tablas de **Propiedades** siguientes muestran los valores por defecto del script.
`gdscript/player/playable_hero.tscn` sobrescribe varios de ellos, y `SettingsApplier` de la demo aplica al iniciar los
valores guardados en `user://settings.cfg` (establece `SettingsApplier.use_saved_settings` en `false` para conservar
los valores definidos en la escena). Una copia independiente de `playable_hero.tscn` funciona sin la ventana de
configuración de la demo ni el autoload `Settings` y usa los valores de su escena.

| Ajuste | Valor por defecto del script | Escena del héroe jugable / demo nueva |
|---|---:|---:|
| Seguimiento de giro, pitch y zoom al correr | todos desactivados | todos desactivados |
| `follow_time` | 1.5 s | 1.1 s |
| `follow_pitch_angle`, `follow_pitch_time` | −40°, 1.5 s | −22°, 1.1 s |
| `follow_zoom_level`, `follow_zoom_time` | 0.55, 1.5 s | 0.55, 1.5 s |
| `follow_wait_after_rotate` | `false` | `true` |
| `height_follow_time` | 0 s | 0.15 s |

Los tiempos y objetivos de seguimiento solo surten efecto cuando sus interruptores correspondientes están activados.
`height_follow_time` suaviza el seguimiento vertical en todo momento, incluso durante la órbita manual con Clic der. En
la demo, `SettingsApplier` convierte los grados positivos de **Inclinación hacia abajo** de la ventana de configuración
en radianes negativos de `follow_pitch_angle`, y su deslizador **Altura** de 0–100% en el rango de zoom `0`–`1` del rig.

Las distancias y velocidades usan unidades de mundo de Godot (1 unidad = 1 m en la demo). Los ángulos y velocidades
angulares marcados con `radians_as_degrees` se muestran en grados en el **Inspector** (Inspector), pero GDScript lee y
escribe radianes: asigna `deg_to_rad(-22.0)` a `follow_pitch_angle` y `deg_to_rad(360.0)` a `sharp_turn_speed`. El
valor serializado `-0.383972...` en `playable_hero.tscn` equivale a −22°.

## Desplazar la cámara

Para mirar a tu alrededor, mantén pulsado Clic central o la tecla C y mueve el ratón. Puedes seguir usando la
rueda del ratón para ajustar el zoom. La cámara se mueve en la dirección del ratón. Con
**Velocidad de desplazamiento de la cámara** al 100%, un movimiento de 100 píxeles desplaza el punto de enfoque
2,5 m con cualquier zoom o inclinación. Para cambiar el sentido, activa
**Configuración (F10) → Cámara → Invertir el desplazamiento de la cámara**. Si desactivas
**Desplazamiento de la cámara**, la vista vuelve al héroe de inmediato y C + Clic izq. funciona como un clic normal.

Activa **Mantener pulsado Clic izq.** para usar C + Clic izq. En este modo, al pulsar C, el cursor indica que puedes
iniciar el arrastre con Clic izq. Si mantienes C pulsada mientras giras la cámara con Clic der. o usas un menú, el
modo elegido se reanuda al terminar el giro o cerrar el menú. Si un control de la interfaz tiene el foco del teclado,
recibe la pulsación. Al desplazar la cámara, esta captura el ratón para que el borde de la ventana no limite el
movimiento. Al soltar la tecla o el botón, puedes seguir moviendo el puntero desde su posición inicial.

Por defecto, la cámara se queda donde la dejas. Haz clic en un destino visible para enviar al héroe allí. Cuando el
héroe se mueve, la cámara vuelve a él suavemente. Pulsa **Centrar en el héroe** para volver sin moverlo o elige
**Al soltar** en **Volver al héroe** para que la cámara vuelva en cuanto termine el arrastre.

En el complemento, el desplazamiento está desactivado por defecto. La demo activa `pan_enabled`. Define el radio del
círculo alrededor del objetivo con `pan_radius` (16 m por defecto). Para limitar el enfoque al nivel, deja
`pan_limit_to_bounds` activo y asigna una caja o un cilindro vertical a `pan_bounds`. En la demo, la forma de
colisión del suelo pertenece al grupo `camera_pan_bounds`.

Con `CameraArm`, el punto de enfoque sigue la superficie más alta que bloquea el brazo, incluidos tejados y
acantilados. El método `get_surface_height()` lanza un rayo vertical desde 100 m por encima del punto de muestreo
hasta 100 m por debajo y aplica `collision_mask` e `ignored_groups`. Si no encuentra ninguna superficie, devuelve
`NAN` y la cámara conserva la altura anterior. El ajuste de altura usa el mismo `height_follow_time` que el
seguimiento del héroe. Con cero, el cambio es inmediato. En el último metro, el punto de enfoque vuelve suavemente a
la altura del héroe. Si la cámara solo tiene un nodo `Camera3D` como hijo, mantiene la altura del objetivo durante
todo el desplazamiento.

`pan_inverted` invierte el arrastre. `pan_return` permite elegir `ON_MOVEMENT` u `ON_RELEASE`. `pan_return_time`
fija la duración (0,45 s por defecto). Un nuevo arrastre interrumpe el retorno en la posición actual. Muestra un
botón cuando `can_recenter()` sea verdadero y conéctalo a `recenter()`.

## Órbita, inclinación vertical (pitch) y zoom

Mantén `camera_rotate` (Clic der. por defecto) y mueve el ratón para orbitar. Al soltar el botón o pausar, el cursor
vuelve al punto inicial. Si la ventana pierde el foco, el juego suelta el ratón sin moverlo en otra ventana. Cuando
`mouse_pitch` es `false`, se ignora el
movimiento vertical del ratón y el pitch sigue la curva de zoom de la rueda del ratón. Activa `mouse_pitch` para ajustar
el pitch con el movimiento vertical del ratón; `invert_pitch` invierte ese eje. Girar la rueda del ratón hacia arriba
baja y acerca la cámara; girarla hacia abajo la sube y aleja. Los paneles táctiles o ruedas de alta resolución pueden
avanzar en fracciones de `zoom_step`.

El zoom se normaliza de `0` (más cerca) a `1` (más lejos), en pasos de `zoom_step` (`0.1` por defecto). Sin un
[perfil de encuadre](#perfiles-de-encuadre), la longitud del brazo interpola linealmente entre `near_distance` (5 m) y
`far_distance` (20 m), mientras el pitch base sigue una curva de dos tramos que se aplana rápidamente de cerca:

| Zoom | Distancia | Pitch base |
|---:|---:|---:|
| `0` | 5 m | −22° |
| `0.2` (`flatten_end_zoom`) | 8 m | −22° |
| `0.5` (`flatten_start_zoom`) | 12.5 m | −38.5° |
| `0.55` (`start_zoom`) | 13.25 m | −40.15° |
| `1` | 20 m | −55° |

Entre el zoom `0.2` y `0.5`, el pitch se aplana rápidamente al bajar la cámara para ver más lejos hacia adelante; por
debajo de `0.2`, solo cambia la distancia. El pitch con ratón y el seguimiento de pitch suman un desplazamiento a esta
curva, acotado a `[min_pitch, max_pitch]` (−80° a −8°). Desactivar `mouse_pitch` limpia su desplazamiento salvo que
`follow_pitch` esté manteniendo activamente un pitch objetivo. `rotation_sharpness` y `zoom_sharpness` suavizan la
entrada manual de ratón y de rueda del ratón (`0` aplica la entrada al instante).

### Perfiles de encuadre

Un recurso `OrbitCameraFraming` contiene dos recursos `Curve` a lo largo del zoom: `pitch_curve` (grados; los valores
negativos miran hacia abajo, −90° mira en vertical hacia abajo) y `distance_curve` (metros desde el punto de mira hasta
la cámara). Asígnalo a la propiedad `framing` del rig y cada curva sustituye los ajustes propios del rig para su parte:
`pitch_curve` sustituye `near_pitch`, `far_pitch`, `flatten_start_zoom` y `flatten_end_zoom`, y `distance_curve`
sustituye `near_distance` y `far_distance`. Una curva vacía deja su parte a esos ajustes, y vaciar `framing` (también
durante la partida) recupera la curva propia del rig. `min_pitch`, `max_pitch`, el pitch con ratón y el seguimiento
siguen funcionando sobre un perfil.

Todo el dominio de una curva abarca el zoom de `0` (lo más bajo) a `1` (lo más alto), sean cuales sean sus
**Min Domain** y **Max Domain**. Un perfil nuevo empieza con las curvas de los valores por defecto del script del rig,
así que encuadra la cámara exactamente igual que un rig sin perfil hasta que lo remodeles. Un perfil es un archivo de
recurso: varios rigs pueden compartirlo y un juego puede cambiar de perfil durante la partida (lo hace el ajuste
**Perfil de cámara** de la demo, consulta [Configuración](../settings.md#cámara)). Desde código,
`OrbitCameraFraming.make_pitch_curve(near_pitch, far_pitch, flatten_start_zoom, flatten_end_zoom)` (ángulos en grados)
y `make_distance_curve(near_distance, far_distance)` crean curvas que coinciden con unos ajustes dados del rig.

### El editor de encuadre

El plugin de editor del paquete, **Iso & Orbit – Camera** (Iso & Orbit – Cámara), añade un editor de encuadre encima de
**Framing** en el **Inspector** (Inspector) del rig. Actívalo en **Project → Project Settings → Plugins** (Proyecto →
Configuración del Proyecto → Plugins) (la demo lo tiene activado); los juegos solo necesitan el plugin para este
editor, no para los perfiles. Sus gráficas recorren la trayectoria de la cámara desde arriba (izquierda, zoom `1`) hacia
abajo (derecha, zoom `0`), igual que la mueve la rueda del ratón al girarla hacia arriba:

- **Path from the top** (trayectoria desde arriba) mueve la cámara por esa trayectoria en el viewport 3D del editor,
  para que veas el pitch y la vista reales a cada altura. Nada de esta vista previa se guarda, y el juego sigue
  empezando en `start_zoom`. La vista lateral justo debajo del deslizador dibuja la cámara, su encuadre hasta el suelo
  y toda su trayectoria.
- **Pitch** (inclinación vertical) y **Distance to the aim point** (distancia al punto de mira) muestran las curvas del
  perfil, con los ajustes propios del rig en línea discontinua para comparar. La gráfica de pitch sombrea el pitch más
  allá de `min_pitch` y `max_pitch` y marca el pitch con el que el horizonte entra por el borde superior del encuadre
  (la mitad del campo de visión vertical de la cámara).
- **Ground in view ahead** (suelo visible por delante) muestra a qué distancia por delante del objetivo el borde
  superior del encuadre toca el suelo (sombreado donde sube por encima del horizonte).

Arrastra un punto para moverlo (los puntos extremos solo se mueven arriba y abajo; los demás quedan entre sus vecinos);
haz doble Clic izq. en un hueco vacío para añadir un punto; haz Clic der. sobre un punto para quitarlo (siempre quedan
al menos dos). Cada edición es un paso de **Undo** (Deshacer, Ctrl+Z) y se escribe en el archivo `.tres` del perfil al
guardar la escena. Sin perfil, el panel muestra los ajustes propios del rig: para crear uno, haz clic en el campo vacío
**Framing**, elige **New OrbitCameraFraming** y guárdalo en un archivo con **Save As...** (Guardar Como...) desde el
menú del mismo campo.

Para ver lo que ve la cámara mientras mueves el deslizador, activa **Cinematic Preview** (Vista Previa Cinemática) en el
menú **Perspective** (Perspectiva), arriba a la izquierda del viewport 3D. Evalúa un perfil junto a objetos de tamaño
conocido, en uno de estos dos lugares:

- **El banco de pruebas de encuadre** `gdscript/player/framing_stand/framing_stand.tscn`: el héroe sobre hierba con una
  cuadrícula de 1 m (una línea más gruesa cada 10 m), los personajes de la demo, barriles, tiendas, un pozo, casas y
  árboles desde 3 m hasta 100 m por delante, y carteles con la distancia. Su `Hero` ya tiene activado
  **Editable Children** (Hijos Editables): selecciona `Hero/CameraRig`. Un perfil asignado ahí no cambia ni la escena
  del héroe ni el perfil predeterminado de la demo.
- **Un nivel real**: abre `gdscript/main.tscn`, haz clic derecho en `Hero` en el panel **Scene** (Escena), elige
  **Editable Children** (Hijos Editables) y selecciona `Hero/CameraRig`. Vuelve a desactivar **Editable Children**
  (Hijos Editables) antes de guardar la escena, para que `main.tscn` quede como estaba.

## Modo de seguimiento

Activa cualquier combinación de `follow_movement`, `follow_pitch` y `follow_zoom` para girar automáticamente detrás del
movimiento horizontal, acercarse a un pitch objetivo y acercarse a un zoom objetivo al correr. El rig calcula el
desplazamiento horizontal por tick de física directamente a partir de la transformación de `target`, de modo que no hace
falta ninguna propiedad de velocidad en el personaje. El seguimiento no se activa por debajo de `follow_min_speed` y
aumenta suavemente hasta su fuerza máxima al doble de esa velocidad. Detenerse reinicia el rumbo rastreado para la
siguiente carrera.

Cada eje de seguimiento usa su propio resorte suave. Su propiedad de tiempo es el plazo aproximado para cubrir el 95%
de un cambio desde reposo durante una carrera a velocidad máxima (suponiendo que `follow_max_turn_speed` no lo limite);
`0` solicita un cambio inmediato. Cuando el objetivo se detiene o el seguimiento se pausa, cualquier resorte activo se
desacelera suavemente hasta parar con `rotation_sharpness` / `zoom_sharpness` en lugar de cortarse en seco. El
seguimiento controla el rig directamente, por lo que el suavizado de entrada manual no añade retraso adicional.

| Propiedad | Valor por defecto del script | Efecto |
|---|---:|---|
| `follow_movement`, `follow_time` | `false`, 1.5 s | Gira automáticamente detrás del movimiento horizontal; tiempo aproximado de ajuste |
| `follow_max_turn_speed` | 0°/s | Velocidad máxima de giro horizontal automático; `0` desactiva el límite (también en giros instantáneos) |
| `follow_toward_camera_angle` | 30° | Ignora carreras dentro de este ángulo directo hacia la cámara, aumentando suavemente hasta fuerza plena al doble del ángulo (`0` desactiva la protección) |
| `sharp_turn_speed` | 360°/s | Ignora rumbos intermedios durante giros más rápidos o cambios bruscos de sentido y retoma en la nueva dirección (`0` desactiva la protección) |
| `teleport_speed` | 50 m/s | Una velocidad horizontal entre ticks de física por encima de este umbral se trata como teletransporte y no como carrera |
| `follow_pitch`, `follow_pitch_angle`, `follow_pitch_time` | `false`, −40°, 1.5 s | Acerca la cámara a este ángulo de pitch hacia abajo independientemente del giro horizontal |
| `follow_zoom`, `follow_zoom_level`, `follow_zoom_time` | `false`, 0.55, 1.5 s | Acerca al nivel de zoom `0`–`1` independientemente del giro horizontal y del pitch |
| `follow_min_speed` | 1 m/s | Velocidad horizontal mínima para activar el seguimiento; fuerza plena al doble de esta velocidad |
| `follow_wait_after_rotate` | `false` | Conserva la vista orbitada manualmente tras soltar Clic der. hasta que la velocidad cae por debajo de `follow_min_speed` o se llama a `end_follow_wait()` |

Tanto `follow_toward_camera_angle` como `sharp_turn_speed` afectan **solo al seguimiento del giro horizontal**; la
alineación de pitch y zoom continúa durante las carreras hacia la cámara y las inversiones, mientras cualquier giro
horizontal en curso se desacelera suavemente hasta detenerse. Con el valor por defecto de 720°/s de
`LocomotionSettings.turn_speed` del héroe, `sharp_turn_speed` = 360°/s filtra giros bruscos mientras permite arcos
suaves. Siempre que cambies la velocidad de giro del personaje, mantén `sharp_turn_speed` a la mitad de `turn_speed` o
menos; `PlayableHero` advierte al iniciar si un umbral positivo alcanza `turn_speed`. Poner
`follow_toward_camera_angle` en `0` permite que la cámara gire detrás de una carrera directa hacia ella.

Cuando `follow_pitch` y `follow_zoom` están activados a la vez, el zoom controla la distancia del brazo mientras el
seguimiento de pitch compensa la curva de zoom para que la vista se asiente de forma independiente en
`follow_pitch_angle` y `follow_zoom_level`. La órbita manual con Clic der. y el zoom con la rueda del ratón siguen
activos durante una carrera, y los ejes de seguimiento activados regresan suavemente después. `height_follow_time` es
independiente del zoom: suaviza el seguimiento de la **coordenada Y global** del objetivo (en especial en escaleras),
donde `0` sigue con exactitud y `0.15 s` (el valor por defecto de la escena del héroe) cubre el 95% de un escalón
vertical en aproximadamente ese tiempo.

### Cuándo se pausa el seguimiento

Los tres movimientos de seguimiento se pausan mientras se mantiene Clic der. Con `follow_wait_after_rotate` activado,
terminar una órbita con Clic der. que dure al menos 0.2 s o mueva al menos 2 px conserva el ángulo de cámara elegido
durante el resto de la carrera actual (incluso si se pierde el foco o el juego se pausa antes de soltar Clic der.; un
toque más corto no activa la espera). La espera termina cuando el objetivo baja de `follow_min_speed`, se llama a
`end_follow_wait()`, se llama a `snap()`, cambia `target` o un tick supera `teleport_speed`. Como una nueva carrera
puede empezar antes de que se detenga la anterior, conecta `PointClickMoveInput.run_requested` a
`OrbitCameraRig.end_follow_wait()` cuando actives `follow_wait_after_rotate`; sin esa señal, un objetivo en movimiento
continuo podría mantener la cámara esperando indefinidamente.

Un Clic izq. no interrumpe el seguimiento de cámara. Durante `hold_delay` (0.2 s), el seguimiento de giro, pitch y
altura continúa con normalidad, y un clic a un destino nuevo simplemente actualiza el rumbo seguido. No conectes
`PointClickMoveInput.hold_pending_changed` a `set_follow_paused()` (como hacían versiones anteriores a 1.3.0): cada clic
detendría y reiniciaría los giros activos de cámara. En `playable_hero.tscn`, `run_requested` finaliza la espera
posterior a la órbita ante un nuevo Clic izq., mantener Clic izq. o una carrera Clic der. + WASD, mientras que mirar
alrededor con Clic der. durante una pulsación mantenida de Clic izq. ya activa no cuenta como carrera nueva al soltar
Clic der. `PointClickMoveInput.keep_aim_on_camera_turn` mantiene el cursor oculto fijado a su punto de mira en el suelo
mientras la cámara gira para que el movimiento nunca persiga a la cámara.

Cuando `Engine.time_scale` es `0`, los resortes de seguimiento congelan su estado y se reanudan desde él al avanzar
el tiempo. Tras un cambio manual de posición o un teletransporte corto por debajo de `teleport_speed`, llama a `snap()`
para situar el rig y el brazo de inmediato y reiniciar el historial de movimiento.

## Propiedades

| Grupo | Propiedad | Valor por defecto del script | Significado |
|---|---|---:|---|
| **Target** | `target` | — | `Node3D` al que seguir |
| **Target** | `arm`, `camera` | — | Primer hijo directo coincidente si está vacío; asigna `camera` solo al omitir `CameraArm` |
| **Input** | `rotate_action`, `zoom_in_action`, `zoom_out_action` | `camera_rotate`, `camera_zoom_in`, `camera_zoom_out` | Acciones de **Input Map** (Mapa de Entrada); las acciones ausentes registran un error al iniciar |
| **Input** | `mouse_sensitivity`, `mouse_pitch`, `invert_pitch`, `zoom_step` | 0.25°/px, `false`, `false`, `0.1` | Sensibilidad de órbita con Clic der., opción de pitch vertical con ratón, inversión de pitch, paso de rueda del ratón |
| **Framing** | `focus_height` | 1.2 m | Altura del punto de mira sobre el origen de `target` |
| **Framing** | `framing` | — | Perfil `OrbitCameraFraming` opcional; sus curvas sustituyen los ajustes de pitch y distancia de abajo |
| **Framing** | `near_distance`, `far_distance` | 5 m, 20 m | Longitudes del brazo en zoom `0` y `1` |
| **Framing** | `near_pitch`, `far_pitch` | −22°, −55° | Valores de pitch base en zoom `0` y `1` |
| **Framing** | `flatten_start_zoom`, `flatten_end_zoom` | `0.5`, `0.2` | Intervalo de zoom donde el pitch se aplana rápidamente |
| **Framing** | `min_pitch`, `max_pitch` | −80°, −8° | Límites finales de pitch incluyendo desplazamientos de ratón y seguimiento |
| **Framing** | `start_zoom`, `start_yaw` | `0.55`, 45° | Zoom inicial y ángulo horizontal en ejes globales (`look_along()` puede cambiar el giro después) |
| **Smoothing** | `rotation_sharpness`, `zoom_sharpness` | `30`, `10` | Velocidades de suavizado de entrada (`0` es inmediato) |
| **Smoothing** | `height_follow_time` | 0 s | Tiempo de seguimiento vertical hasta ~95% (`0` sigue la Y global con exactitud) |

Señales y métodos en `OrbitCameraRig`:

- `rotating_changed(rotating)`: se emite cuando comienza (`true`) o termina (`false`) la órbita con ratón y Clic der.,
  incluyendo por `end_rotation()`, pausa o pérdida de foco.
- `look_along(direction)`: apunta la cámara de inmediato en la componente horizontal de una dirección en **espacio
  global** y detiene cualquier seguimiento horizontal activo.
- `snap()`: aplica al instante la posición del objetivo, giro horizontal, pitch, zoom y colisión de `CameraArm`;
  llámalo tras teletransportarse.
- `set_follow_paused(paused)`: pausa el seguimiento automático hasta reanudarlo (por ejemplo, durante un diálogo); el
  seguimiento activo se desacelera hasta detenerse y reinicia después, así que evita llamarlo en eventos breves como
  clics.
- `end_follow_wait()`: limpia una espera posterior a la órbita para que el seguimiento se reanude ante una nueva orden
  de movimiento.
- `end_rotation()`: cancela una órbita activa con Clic der. como si se soltara Clic der. y restaura el cursor. La pausa
  lo llama automáticamente; las ventanas superpuestas que se abren sobre una sesión multijugador activa lo llaman
  explícitamente.
- `get_turn_speed_warning(target_turn_speed)`: recibe la velocidad de giro de un objetivo en radianes por segundo y
  devuelve un texto de advertencia cuando la protección está activa y `sharp_turn_speed` no es menor que esa velocidad
  (los giros del objetivo ya no contarían como bruscos); si no, una cadena vacía. `PlayableHero` lo notifica como
  advertencia de configuración.
- `get_zoom_pitch(zoom)` y `get_zoom_distance(zoom)`: el pitch base (radianes) y la distancia (metros) que da la rueda
  del ratón en un zoom de `0` a `1`, a partir de `framing` o de los ajustes del rig, antes de aplicar el pitch con
  ratón, el seguimiento y los límites de pitch.
- `set_editor_preview_zoom(zoom)`: solo en el editor, muestra el rig en ese zoom en lugar de `start_zoom` (un valor
  negativo vuelve a `start_zoom`); lo usa el deslizador **Path from the top** del editor de encuadre.
- Consultas: `get_zoom()`, `is_rotating()`, `is_follow_paused()`, `is_follow_waiting()`,
  `is_target_turning_sharply()`.

El rig requiere un hijo `CameraArm` o `Camera3D` (o una referencia explícita a `arm`/`camera`) y lanza una aserción en
compilaciones de depuración si no existe ninguno. Como escribe la rotación global, `start_yaw`, `look_along()` y el
seguimiento horizontal operan siempre en ejes globales incluso si un padre raíz estacionario (como `PlayableHero`) está
rotado.

## Obstáculos, oclusión y desvanecimiento

Por defecto, `CameraArm` activa `keep_out_of_geometry`: una esfera de sondeo de radio `probe_radius` en la posición
deseada de la cámara debe caber fuera de los cuerpos físicos en la máscara. Si una pared, pendiente o techo se solapa
con esa esfera, el brazo se acorta de inmediato. Un obstáculo fino entre objetivo y cámara (como una valla) no acorta
el brazo mientras el espacio detrás esté libre. Para acercar la cámara delante de obstáculos que ocultan al objetivo,
activa `pull_in_on_occlusion`: tras `occlusion_delay`, el brazo se acerca (como mínimo hasta `min_pull_in_length`),
espera `return_delay` cuando vuelve a quedar libre y se extiende suavemente atrás (saltando cualquier obstáculo en la
ruta de retorno en lugar de atravesarlo).

### Cómo distingue el brazo entre espacio detrás de un obstáculo y estar dentro de un cuerpo

Primero el brazo comprueba si la esfera de la cámara cabe en el punto final deseado, permitiendo que la cámara quede
detrás de una valla cuando el extremo en sí está libre. Si el extremo deseado toca o queda dentro de un colisionador,
el brazo busca una posición libre más cerca del objetivo. Como los lanzamientos de forma de Jolt ignoran los
colisionadores ya solapados al inicio del lanzamiento, `CameraArm` comprueba por separado el volumen inicial y reinicia
la búsqueda más cerca del objetivo cuando dos colisionadores están pegados (como una valla justo delante de un
acantilado).

Tanto la esfera de sondeo como los rayos de visibilidad usan `collision_mask` (`0b101`, capas 1 y 3 por defecto). En la
demo, la capa 1 contiene geometría del mundo y la capa 3 contiene bloqueadores exclusivos de cámara como
`RoofCameraBlocker`; los personajes (capa 2) y los límites invisibles (capa 4) nunca empujan el brazo. Los cuerpos en
`ignored_groups` (`camera_ignore` por defecto) o debajo de cualquier nodo en ese grupo se omiten: añade `camera_ignore`
a la raíz de un objeto para excluir todas sus instancias. Recuerda que los números de capa (no sus nombres) determinan
la máscara en tiempo de ejecución. Desactivar `keep_out_of_geometry` desactiva la protección contra paredes detrás de
la cámara sin importar `pull_in_on_occlusion`.

Los cinco puntos predeterminados de `occlusion_points` corresponden al pecho, la cabeza, las rodillas y los
costados. Se miden desde el **origen del brazo**. El eje +X apunta a la derecha de la cámara, +Y hacia arriba y +Z
en horizontal hacia la cámara. Al desplazar la cámara, los puntos se mueven con el punto de enfoque. La opción
`pull_in_on_occlusion` mantiene visible ese punto. Si el héroe está a un lado, puede seguir oculto tras un
obstáculo. `occlusion_share = 0.75` exige que al menos cuatro de los cinco puntos estén bloqueados. Ajusta
`focus_height` y `occlusion_points` para modelos más altos o flotantes (`CharacterHover` eleva el modelo del héroe
0.35 m por defecto).

El nodo de la cámara guarda en `target_offset` el vector desde el origen del brazo hasta el punto de seguimiento del
héroe en los ejes globales. La transparencia depende de la distancia entre la cámara y ese punto. Si el
desplazamiento es cero, la distancia equivale a la longitud del brazo. El parámetro `fade_target` es opcional.
Cuando la distancia baja de `fade_start_length`, los descendientes de tipo `GeometryInstance3D` se vuelven más
transparentes hasta alcanzar `fade_transparency` en `fade_end_length`. La demo usa `Character/Visual`. Reasignar
`fade_target` en tiempo de ejecución restaura automáticamente la transparencia a `0` en el objetivo anterior y
aplica el desvanecimiento actual al nuevo. `get_fade()` devuelve el factor de desvanecimiento actual (de `0` a
`fade_transparency`) incluso con `fade_target` vacío, de modo que shaders personalizados o indicadores 3D (como la
insignia de desconexión de la demo en red) pueden igualar el desvanecimiento del personaje. El desvanecimiento a
corta distancia es independiente del addon opcional `OccludedSilhouette`.

| Propiedad | Valor por defecto del script | Significado |
|---|---:|---|
| `length`, `camera` | 10 m, — | Longitud deseada del brazo (controlada por `OrbitCameraRig` cuando es hijo de un rig) e hijo directo `Camera3D` si está vacío |
| `keep_out_of_geometry`, `probe_radius` | `true`, 0.3 m | Mantiene la esfera de sondeo de la cámara fuera de la geometría en máscara |
| `collision_mask`, `ignored_groups` | capas 1 + 3, `camera_ignore` | Capas de física y grupos de nodos excluidos para colisión y oclusión |
| `pull_in_on_occlusion`, `min_pull_in_length`, `pull_in_sharpness` | `false`, 2.5 m, `10` | Acercamiento por oclusión, longitud mínima al acercarse y rapidez de acercamiento (`0` es inmediato) |
| `occlusion_points`, `occlusion_share`, `occlusion_delay` | 5 puntos, `0.75`, 0.25 s | Desplazamientos de muestreo de visibilidad, fracción bloqueada requerida y espera antes de acercarse |
| `return_delay`, `return_sharpness` | 0.3 s, `4` | Espera y suavidad al volver a extenderse cuando cesa la oclusión (`0` es inmediato tras la espera) |
| `fade_target`, `fade_start_length`, `fade_end_length`, `fade_transparency` | —, 1.5 m, 0.7 m, `0.75` | Desvanecimiento opcional del objetivo de cerca; alcanza `fade_transparency` completo en `fade_end_length` |
| `debug_draw` | `false` | Dibuja las longitudes deseada/actual del brazo, la esfera de sondeo y los rayos de visibilidad (mejor visto desde otra cámara) |

Métodos y consultas en `CameraArm`: `snap()` recalcula la colisión y recoloca la cámara sin esperas de retorno;
`get_current_length()` devuelve la longitud real del brazo tras obstáculos; `is_pulled_in_by_occlusion()` indica si la
oclusión del objetivo está acercando actualmente el brazo; `get_fade()` devuelve la transparencia actual de
desvanecimiento cercano (de `0` a `fade_transparency`).

Las pruebas automatizadas viven en `tests/camera_checks.gd` y `tests/camera_arm_checks.gd`, comprobando tiempos de
seguimiento, protecciones hacia la cámara y giros bruscos, espera tras orbitar, `rotating_changed`, alineación de pitch
y zoom, perfiles de encuadre, suavizado vertical en escaleras, evasión de obstáculos, acercamiento por oclusión, grupos
ignorados, `get_fade()` y cambio en tiempo de ejecución de `fade_target`. `tests/editor_authoring_checks.gd` cubre el
editor de encuadre.

---

*Esta página corresponde a Iso & Orbit 2.0.0.*
