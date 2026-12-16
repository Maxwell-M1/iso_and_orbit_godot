<!-- translation of docs/en/systems/ui.md @ b5ec18443736 -->
# Interfaz

[← Índice de documentación](../index.md)

> Esta es una traducción del [original en inglés](../../en/systems/ui.md).
> Si hay diferencias, la versión en inglés es la correcta.

Pila de ventanas pausable (`UiRoot` / `UiScreen`), sistema y ventana de configuración de la demo, elementos del HUD,
variaciones de tema y localización dinámica con sustitución en vivo de nombres de teclas.

## Ventanas: UiRoot y UiScreen

`UiRoot` (`CanvasLayer`, `addons/iso_orbit/ui_screens/ui_root.gd`; instanciado en la demo como
`gdscript/ui/ui_root.tscn`) gestiona ventanas superpuestas como una pila:

- `open(scene)` apila una ventana, `close_top()` cierra la superior y `toggle(scene)` cierra esa ventana (más las que
  estén encima) si está abierta o la abre si no. Esc (`ui_cancel`) cierra la ventana superior; F10 (`toggle_settings`)
  alterna `settings_screen`.
- Mientras haya una ventana abierta y `pause_game` sea `true`, `UiRoot` pausa el árbol de escenas y muestra el cursor
  del ratón. Solo pausa un juego en marcha y solo libera una pausa que creó él mismo: si otra cosa ya había pausado el
  juego al abrir la ventana, ese propietario conserva el control de la pausa (consulta
  [Un cambio de nivel](levels.md#un-cambio-de-nivel)). `UiRoot` se ejecuta en `PROCESS_MODE_ALWAYS` y sus ventanas lo
  heredan. Cuando `pause_game` es `false` (por ejemplo, en multijugador), el juego sigue corriendo detrás de las
  ventanas abiertas mientras la escena principal desactiva los controles del personaje en `screen_opened` /
  `screen_closed`. Con esas mismas señales, el juego del anfitrión y el juego de un jugador solicitan una pausa a la
  sesión de servidor de su propio proceso (`NetSession.request_pause()`); solo se mantiene mientras no haya en el juego
  ningún jugador de otro ordenador.
- El foco de teclado pasa a `initial_focus` de la ventana en el fotograma siguiente a abrirla (una vez terminado el
  diseño, para que un `ScrollContainer` desplace con precisión). Un manejador de `screen_opened` puede mover el foco a
  otro punto dentro de la ventana. Al cerrar la ventana se restaura el foco al `Control` enfocado previamente si sigue
  siendo válido y visible; uno liberado no impide que la ventana se cierre ni que el juego se reanude.
- Retirar `UiRoot` del árbol libera la pausa que posee y cancela el foco pendiente; volver a entrar con ventanas
  abiertas recupera la pausa y reprograma el foco (incluso en el mismo fotograma). Una pausa iniciada en otra parte
  se queda con su propietario, y cerrar una ventana libera la pausa propia de la raíz aunque `pause_game` haya cambiado
  entretanto.
- Señales: `screen_opened(screen)`, `screen_closed(screen)`. Consultas: `has_open_screens()`, `get_top_screen()`.

Cada escena de ventana usa una raíz que extiende `UiScreen` (`Control` a pantalla completa). Las ventanas nunca se
liberan directamente: llaman a `request_close()`, emitiendo `close_requested` para que `UiRoot` las cierre, mantenga la
pila coherente y restaure foco y pausa. Sobrescribe `_screen_opened()` y `_screen_closed()` para reaccionar al ciclo de
vida. Si `_screen_opened()` llama a `request_close()`, `open()` devuelve `null` sin emitir un `screen_opened` obsoleto.

**Añadir una ventana:** Crea una escena con raíz `UiScreen` organizada con contenedores y estilizada por el tema, y
ábrela con `UiRoot.open(scene)`.

## Configuración

### GameSettings

El autoload `Settings` (`gdscript/settings/game_settings.gd`, `class_name GameSettings`) almacena y aplica los ajustes:

- Las claves son constantes `StringName` (como `GameSettings.LEDGE_GUARD = &"gameplay/ledge_guard"`) para usarlas
  en bloques `match`. El prefijo anterior a `/` es el nombre de sección en `ConfigFile`.
- `DEFAULTS` asigna a cada clave su valor por defecto y su tipo esperado; los valores editados a mano con tipo
  incorrecto en `user://settings.cfg` vuelven al valor por defecto.
- API pública: `get_value(key)`, `set_value(key, value)`, `reset_to_defaults()`, `set_scene_defaults(values)` y señal
  `changed(key, value)`. `set_scene_defaults()` permite que los valores definidos en la escena actúen como valores por
  defecto cuando no existe sobrescritura guardada, y **Restablecer todo** vuelve a ellos.
- Los valores se cargan de forma diferida al primer acceso (y a más tardar en `Settings._ready()`, antes que los nodos
  de escena) desde `path` (`user://settings.cfg`) y se guardan al cerrar la ventana de configuración y al salir de la
  aplicación. Establecer `persistent = false` desactiva las escrituras en disco (usado en pruebas automatizadas para no
  tocar las preferencias del jugador).
- Las claves listadas en `_OBSOLETE_KEYS` se eliminan automáticamente al cargar.
- Los ajustes del motor y renderizado se aplican directamente en `_apply_to_engine()` (pantalla completa, límite de
  FPS, V-Sync, interpolación de física, escala de interfaz, idioma, volumen maestro y los ajustes `graphics/*` del
  viewport raíz y del servidor de renderizado, cuyos valores por defecto son los valores con los que arrancan el
  proyecto y el viewport). Las propiedades de escena las aplican `gdscript/demo/settings_applier.gd` (héroe/cámara/HUD)
  y `gdscript/demo/image_settings_applier.gd` (`DemoImageSettings`: los ajustes `image/*` y la parte de los ajustes
  gráficos que corresponde al nivel, como las sombras del sol y los efectos de entorno, aplicados al nivel actual).
- Los valores numéricos cargados o editados en la interfaz se acotan a `GRAPHICS_RANGES` / `IMAGE_RANGES`, y las
  opciones enumeradas inválidas vuelven a su valor por defecto mediante `GRAPHICS_CHOICES`.

**Añadir un ajuste:**

1. Añade una constante de clave y su entrada por defecto a `DEFAULTS` en `gdscript/settings/game_settings.gd`.
2. Añade un control vinculado en `gdscript/ui/settings/settings_screen.tscn` (el script de la ventana no requiere
   cambios).
3. Aplica la clave en `gdscript/demo/settings_applier.gd` (y registra su valor inicial de escena en
   `_capture_scene_defaults()`), o gestiónala en `GameSettings._apply_to_engine()` para preferencias del motor.
4. Añade sus cadenas de interfaz a `l10n/ui/*.po` (consulta [Traducciones](#traducciones)).

### La ventana de configuración

Las primeras pestañas de `gdscript/ui/settings/settings_screen.tscn` son **Controles**, **Cámara**, **Personaje** e
**Interfaz**. Les siguen **Pantalla**, **Gráficos**, **Imagen** y **Sonido**. La pestaña **Red** solo aparece si
está presente el módulo de red. **Actualizaciones** siempre queda en el extremo derecho. Consulta la lista completa
de opciones en [Configuración](../settings.md).

`SettingGroup` enmarca los controles relacionados y utiliza la primera fila como encabezado. El marco aprovecha los
márgenes de la página y el espacio entre las filas.

- Los scripts de control autovinculados sincronizan en ambos sentidos con `GameSettings`:
  - `SettingCheckButton`: casilla booleana.
  - `SettingOptionButton`: enumerado entero mapeado por el ID de elemento de **Inspector** (Inspector) de cada opción
    (permitiendo reordenar elementos).
  - `SettingSlider`: rango numérico con `value_label` formateado (`value_format`), `zero_text` opcional (como "al
    instante") y `apply_on_release` para deslizadores que redimensionan el diseño. Sus límites y su paso son sus
    propiedades de `Range`.
  - `SettingLanguageButton`: selector de idioma de interfaz poblado desde las traducciones cargadas.
  - `SettingFramingButton`: selector de perfil de cámara poblado desde los recursos `OrbitCameraFraming` de
    `GameSettings.CAMERA_FRAMING_FOLDER` (`gdscript/player/framing/`).
- Los controles dependientes se atenúan y desactivan automáticamente cuando su función padre está desactivada
  (`_update_dependent_rows()`, `_update_render_controls()` y `GameSettings.supports_render_setting()`): retroceso más
  lento sin **Lateral**, altura del salto sin salto, subopciones de esprint sin esprint, duración de resistencia sin
  fatiga, tiempos de seguimiento y objetivos de pitch/altura de cámara sin sus interruptores, pasos al flotar,
  subopciones de **Resplandor**/niebla/sombras/SSAO/niebla volumétrica al desactivarse, TAA bajo FSR 2.2, nitidez de
  FSR bajo **Bilineal** y efectos no admitidos por el renderizador.
- `DemoUiRoot` conserva la pestaña activa y el desplazamiento de cada pestaña entre aperturas (`get_view_state()` /
  `restore_view_state()`), enfocando la primera fila visible sin saltar la posición de desplazamiento. **Gráficos** e
  **Imagen** ocultan el fondo oscuro para apreciar los cambios visuales en vivo.
- Cada página vive dentro de un `ScrollContainer` (`TabContainer` `custom_minimum_size.y = 440`) para que las pestañas
  largas (**Cámara**, **Personaje**) se desplacen en pantalla al 100% de escala.
- **Restablecer todo** llama a `reset_to_defaults()`. Cerrar la ventana escribe `user://settings.cfg`.
- La cadena de ayuda de V-Sync inserta dinámicamente la frecuencia de refresco del monitor.

### Escala de la interfaz

**Configuración (F10) → Interfaz → Escala de la interfaz** ajusta el `content_scale_factor` de la ventana raíz.
Combinado con `display/window/stretch/mode = "canvas_items"`, escala toda la interfaz 2D sin tocar el
renderizado 3D (`100%` es el tamaño original, `50%` es la mitad). Arrastrar el deslizador con el ratón se aplica al
soltar (`apply_on_release`) para que el deslizador nunca se desplace bajo el puntero; los cambios con teclado y rueda
del ratón se aplican al instante.

## HUD

| Nodo en `gdscript/main.tscn` | Script | Qué muestra |
|---|---|---|
| `Hud` | — (`CanvasLayer`) | La interfaz sobre el juego, en filas fijas en la parte inferior: de abajo arriba, la barra de resistencia, el aviso de acción y los subtítulos. Cada fila conserva su sitio tanto si las demás se muestran como si no, así que nada se mueve cuando el aviso de acción aparece o desaparece |
| `DebugPanels/Dock` | `DebugPanelDock` (`Container`) | Los paneles de depuración de la demo, separados en las esquinas de la pantalla: `Controls` (la ayuda de controles, arriba a la izquierda), `FpsCounter` (fotogramas por segundo y tiempo de fotograma, arriba a la derecha, se actualiza incluso en pausa), `CharacterState` (`GroundCharacter.get_debug_facts()` y `get_debug_log()`) e `InteractablesState` debajo, ambos ocultos por defecto; un juego en red añade sus paneles abajo a la derecha. Está en una capa propia bajo `Hud` (`layer = 0`), para que los paneles sigan en pantalla mientras `Hud` se oculta durante un cambio de nivel. El área de los paneles termina por encima de la fila de los subtítulos, y un subtítulo de más de una línea se dibuja sobre los paneles |
| `Hud/DiscoveryToast` | `DiscoveryToast` (`Label`) | Muestra "Lugar descubierto: …" durante `show_time` (3.5 s) al entrar por primera vez en un `PointOfInterest`. Descubre lugares mediante el grupo `points_of_interest` (incluidos niveles cargados dinámicamente cuando `watch_added_places` es `true`), acotado a su propio mundo 3D (`own_world_only = true` mantiene en silencio los niveles de servidor co-alojados); llama manualmente a `show_discovery(title)` si hace falta |
| `Hud/StaminaBar` | `StaminaBar` (`ProgressBar`) | Aparece cuando la resistencia baja del máximo, cambia a la variación de tema `StaminaBarExhausted` mientras está agotada y se desvanece en 0.6 s tras recargarse |
| `Hud/Subtitles` | `SubtitleDisplay` (`PanelContainer`, `gdscript/ui/subtitle_display.gd`) | Línea de diálogo temporizada abajo al centro (`display_time = 5 s`) con nombre del hablante traducido (`%s: %s`), en una fila fija sobre el aviso de acción; una línea más larga crece hacia arriba desde el mismo borde inferior. `main.gd` conecta las señales `speech_requested` de los personajes del nivel a `show_line()` y limpia al cambiar de nivel |
| `Hud/ActionPrompt` | `ActionPrompt` (`Control`, `gdscript/ui/action_prompt.gd`) | Único aviso de acción activo sobre la barra de resistencia, mostrando la insignia de tecla de `interact` y la etiqueta traducida (como "Teletransporte: <lugar>" o "Accionar la palanca"). Pulsar E (incluso con modificadores mantenidos) o hacer Clic izq. confirma solo esa fuente (`confirmed(source)`). Nunca toma el foco de teclado para que Space (Espacio) siga saltando |

`LoadingScreen` (`gdscript/main.tscn`, de `addons/iso_orbit/levels/`) es independiente de `Hud` y cubre todo el
viewport durante las transiciones de nivel (consulta [La pantalla de carga](levels.md#la-pantalla-de-carga)). `Hud` se
oculta brevemente mientras `LoadingScreen` captura su fotograma de fondo y luego reaparece detrás de ella.

`Controls` muestra los datos de `ControlsHint` (`DemoControlsHint`, `gdscript/demo/controls_hint.gd`): una línea
traducida por cada control de sus `lines` (recursos `DemoHintLine`), con las teclas asignadas en ese momento (consulta
[Nombres de teclas en textos](#nombres-de-teclas-en-textos)), y debajo la velocidad real
(`GroundCharacter.get_move_speed()`), con la distancia restante de ruta desde `NavigationMover.get_distance_left()`
durante carreras de clic para moverse. `settings_applier.gd` apaga las líneas de funciones desactivadas
(`set_line_shown()`); una línea apagada deja un hueco vacío, así que el panel conserva su tamaño.

Alterna la ayuda de controles, el contador de FPS, la línea de ruta y el monitor de estado del personaje en
**Configuración (F10) → Interfaz**.

## Tema

`shared/ui/ui_theme.tres` (`gui/theme/custom`) estiliza todas las ventanas de la demo y elementos del HUD mediante
`theme_type_variation`: `WindowPanel`, `WindowLayout`, `TabPage`, `SettingsList`, `HintLabel`, `FpsCounter`,
`DiscoveryToast`, `StaminaBar`, `StaminaBarExhausted`, `KeyBadge`, `TravelButton`, `SubtitlePanel` y `SubtitleText`.
`LoadingScreen` incluye su propio `loading_screen_theme.tres` autocontenido dentro de `addons/iso_orbit/levels/` para
verse coherente en cualquier proyecto.

## Traducciones

Las escenas y scripts están redactados en inglés. Las traducciones son archivos `.po` de gettext en
`l10n/ui/<locale>.po`, registrados en **Project → Project Settings → Localization → Translations** (Proyecto →
Configuración del Proyecto → Localización → Traducciones) (`internationalization/locale/translations`). Cambiar
**Configuración (F10) → Interfaz → Idioma** (`interface/language`, inglés por defecto) llama a
`TranslationServer.set_locale()` y actualiza la interfaz al instante sin reiniciar.

Cómo se traducen las cadenas:

- **Textos definidos en escenas:** Traducidos automáticamente por Godot (`Label`, `Button`, `CheckButton`, elementos de
  `OptionButton`, descripciones emergentes, títulos de pestaña, letreros `Label3D` de NPCs/portales y títulos de
  `LoadingScreen` mediante `auto_translate_mode`).
- **Textos compuestos por script:** Usan `tr()` (avisos de descubrimiento, avisos de acción como `"Teleport to %s"`,
  unidades formateadas de deslizadores, ayudas de V-Sync y las líneas de la ayuda de controles) y se reconstruyen en
  `NOTIFICATION_TRANSLATION_CHANGED` con `auto_translate_mode = AUTO_TRANSLATE_MODE_DISABLED` para que Godot no traduzca
  dos veces cadenas compuestas.
- **Nombres de idiomas:** Se mantienen en su escritura nativa (`"English"`, `"Русский"`, etc.) mediante
  `GameSettings.LOCALE_NAMES` (con alias `SettingLanguageButton.NATIVE_NAMES`).

`LanguagePrompt` (`CanvasLayer`, `gdscript/ui/language_prompt.tscn`, `gdscript/ui/language_prompt.gd`) es un selector
reutilizable de idioma para el primer inicio que puede instanciarse en cualquier escena. Con `enabled` y `auto_show`
activados (predeterminado, como en `gdscript/main.tscn`), se abre en `_ready()` cuando `interface/language_chosen` es
`false`, enfoca de antemano la configuración regional del sistema operativo con `LanguagePrompt.detect_system_locale()`,
pausa el árbol mientras `pause_tree` sea `true` y guarda la elección cuando `remember_choice` sea `true`. Las escenas
que controlan su propio arranque (`gdscript/boot.tscn`, `gdscript/network/net_launcher.tscn`) desactivan `auto_show` y
`pause_tree`, llaman a `prompt_if_needed()` y esperan a `completed(locale)` antes de continuar (así el lanzador abre su
primer diálogo de DTLS ya traducido).

**Añadir un nuevo idioma:**

1. Copia `l10n/ui/ru.po` a `l10n/ui/<locale>.po`, actualiza las cabeceras `Language` y `Plural-Forms` y traduce cada
   `msgstr` (por ejemplo, en Poedit).
2. Registra el archivo `.po` en **Project → Project Settings → Localization → Translations** (Proyecto → Configuración
   del Proyecto → Localización → Traducciones).
3. Añade el nombre nativo visible a `LOCALE_NAMES` en `gdscript/settings/game_settings.gd`.
4. Ejecuta `tests/localization_checks.gd` para detectar cadenas faltantes, entradas obsoletas o marcadores `{action}`
   rotos.

**Añadir una nueva cadena de interfaz:** Redáctala en inglés (usando marcadores `{action}` para nombres de entrada),
añade entradas `msgid` / `msgstr` correspondientes en cada `l10n/ui/*.po` y —si la cadena solo existe dentro de una
llamada `tr()` en código— regístrala en `SCRIPT_STRINGS` en `tests/localization_checks.gd`.

### Nombres de teclas en textos

Las plantillas nunca fijan teclas físicas en duro; incrustan nombres de acciones de **Input Map** (Mapa de Entrada)
entre llaves para que las etiquetas sigan siendo exactas tras reasignar teclas. Por ejemplo, `{sprint} — run faster` se
muestra como "Shift — correr más rápido", o "Ctrl — correr más rápido" si `sprint` se asigna a Ctrl. `InputNames`
(`addons/iso_orbit/ui_screens/`) formatea tres formas de marcador:

- `{action}`: Primera tecla o botón de ratón asignado a `action`, mostrado según la distribución de teclado activa del
  jugador (W en QWERTY/ruso, Z en AZERTY) con modificadores (`Ctrl+S`), o nombres cortos de ratón ("Clic izq.",
  "Clic der.", "Clic central", "Rueda arriba"). Las asignaciones físicas limitadas a un modificador izquierdo/derecho
  incluyen el lado (Ctrl+Shift derecho); las asignaciones lógicas no. Una tecla que escribe un signo muestra el signo
  ("[", ";"), y una tecla del teclado numérico muestra "Num" con su signo o nombre ("Num +", "Num Enter"). Una acción
  asignada solo a un mando nombra el control por su posición ("Bottom action", "Left stick up").
- `{a/b}`: Une varias acciones con `/` (`{move_left/move_right}` → `"A/D"`). Las acciones emparejadas de rueda arriba y
  rueda abajo sin modificadores se combinan en "Rueda".
- `{a+b+c+d}`: Concatena nombres de una sola letra (`{move_forward+move_left+move_back+move_right}` → `"WASD"`); en
  caso contrario los une con `/`.
- Una acción sin eventos se muestra como "Sin asignar". Una acción desconocida queda como un `{token}` sin procesar para
  que los errores tipográficos sean visibles, y lo mismo ocurre con un marcador que mezcla `/` y `+`.

Los nombres de ratón (`InputNames.get_mouse_names()`), los nombres de mando (`InputNames.get_gamepad_names()`), los
nombres de teclas del motor como `"Space"`, `"Unbound"`, `"Left %s"`, `"Right %s"` y `"Num %s"` se localizan mediante
`l10n/ui/*.po` en el contexto de mensajes `input` (`InputNames.CONTEXT`, una línea `msgctxt "input"` antes del `msgid`),
de modo que una tecla que se llama como un texto de la interfaz (Home, Back) nunca se traduce como ese texto. La demo
traduce los nombres que muestra (por ejemplo `"ЛКМ"`, `"Пробел"`, `"Правый Shift"` en ruso); las etiquetas de tecla
estándar se mantienen uniformes entre idiomas. Toda traducción debe conservar intactos todos los marcadores `{action}`
(`tests/localization_checks.gd` lo verifica).

Dónde se resuelven los marcadores:

- **Nodo `ActionTexts`:** Recorre los descendientes de su padre (o `root`), guarda en caché las plantillas de los
  controles cuyo texto, descripción emergente o elementos de opción contienen marcadores (en el texto original o en su
  traducción) y establece esos textos traducidos tal como los traduce el propio control (`atr()`), con los nombres de
  teclas ya puestos. Los reformatea al iniciar, al cambiar de idioma y cuando el jugador cambia la distribución de
  teclado (usado en `settings_screen.tscn`). El control conserva su propia traducción, así que `tr()` en su script sigue
  funcionando; si un texto terminado coincide por casualidad con otro mensaje de la traducción, una advertencia nombra
  el control. Los controles sin marcadores quedan intactos; el contenido editable de `LineEdit` y `TextEdit` sigue
  perteneciendo al usuario mientras sus descripciones emergentes y textos de marcador de posición se actualizan. Pon los
  controles cuyo texto escribe un script en el grupo `ActionTexts.IGNORE_GROUP` (`action_texts_ignore`, descendientes
  incluidos) y dales formato en ese script. Tras editar `InputMap` en tiempo de ejecución, llama a
  `get_tree().call_group(ActionTexts.GROUP, &"refresh")` (funciona también en pausa).
- **Código directo:** Llama a `InputNames.format(tr(text))` para cadenas completas o a
  `InputNames.of_action(&"interact")` para una sola insignia (`ActionPrompt` se une a `ActionTexts.GROUP` para que las
  actualizaciones refresquen su insignia). `DemoControlsHint` da formato a sus líneas de esta manera cada vez que su
  panel las lee, así que una reasignación se ve en la siguiente lectura.
- **Consejos de `LoadingScreen`:** `gdscript/main.gd` establece `LoadingScreen.tip_format = InputNames.format` y
  registra `LoadingScreen` en `ActionTexts.GROUP` (`LoadingScreen.refresh()` actualiza el consejo activo sin reiniciar
  su temporizador). Como `levels` no depende de `ui_screens`, un `tip_format` vacío muestra los consejos traducidos tal
  cual.

Los cambios realizados en **Project → Project Settings → Input Map** (Proyecto → Configuración del Proyecto → Mapa de
Entrada) antes de iniciar surten efecto automáticamente; los realizados en `InputMap` en tiempo de ejecución se
actualizan de inmediato tras llamar al refresco de `ActionTexts.GROUP`.

---

*Esta página corresponde a Iso & Orbit 2.0.1.*
