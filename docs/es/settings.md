<!-- translation of docs/en/settings.md @ 7a802a99561d -->
# Configuración

[← Índice de documentación](index.md)

> Esta es una traducción del [original en inglés](../en/settings.md). Si hay diferencias, la versión en inglés es la
> correcta.

Pulsa F10 para abrir **Configuración** (pausa partidas de un jugador y hosts vacíos); pulsa Esc o F10 para cerrarla.
Los cambios se aplican de inmediato (salvo al arrastrar **Escala de la interfaz** con el ratón, que se aplica al soltar)
y se guardan en `user://settings.cfg` al cerrar y al salir. Haz clic en **Restablecer todo** para recuperar los valores
predeterminados. Dentro de una sesión, la ventana se vuelve a abrir en la última pestaña activa y restaura el
desplazamiento de cada página.

Los valores predeterminados están definidos en `DEFAULTS` dentro de `gdscript/settings/game_settings.gd`, y
`gdscript/demo/settings_applier.gd` asigna las claves de jugabilidad a las propiedades de nodos de la demo (los valores
predeterminados de script en componentes independientes pueden diferir y se indican abajo). Los valores de propiedad
editados en escena actúan como predeterminados cuando no existe una anulación guardada y al hacer clic en **Restablecer
todo**. Establece `SettingsApplier.use_saved_settings` en `false` para mantener intactas las propiedades editadas del
héroe mientras siguen aplicándose los ajustes de motor y renderizado; la iluminación de niveles usa un indicador
independiente `DemoImageSettings.use_saved_settings`. Consulta [Interfaz: Configuración](systems/ui.md#configuración)
para los detalles de implementación.

Para un héroe independiente sin el menú de la demo, usa [Configuraciones](configurations.md) para editar propiedades en
el **Inspector** (Inspector) directamente. Las etiquetas siguientes muestran las asignaciones predeterminadas; el menú
en ejecución sustituye las teclas en vivo desde **Input Map** (Mapa de Entrada).

## Controles

| Ajuste | Clave | Predeterminado | Se aplica a |
|---|---|---|---|
| **Clic izq. mantenido**: Directo al cursor / Al punto por una ruta | `gameplay/hold_mode` | Directo al cursor | `PointClickMoveInput.hold_mode` |
| **Clic der. + WASD**: Desactivado / Lateral / Giro | `gameplay/camera_keys_mode` | Giro | `PointClickMoveInput.keys_with_camera` (en script: `SIDESTEP`); Desactivado también oculta su línea en la ayuda de controles |
| **Clic izq. + Clic der. + A/D**: Desactivado / Lateral / Diagonal | `gameplay/camera_steer_keys_mode` | Diagonal | `PointClickMoveInput.keys_with_camera_steer` (en script: `SIDESTEP`); Desactivado también oculta su línea en la ayuda de controles |
| **Retroceso (S) más lento en** 0…80% (solo Lateral) | `gameplay/backward_slowdown` | 30% | `LocomotionSettings.backward_speed_multiplier = 1 − value / 100` |
| **Ocultar cursor al correr con Clic izq. mantenido** | `gameplay/hide_cursor_on_hold` | Activado | `PointClickMoveInput.hide_cursor_while_held` |
| **Clic der. al correr con Clic izq. solo gira la cámara** | `gameplay/look_around` | Activado | `PointClickMoveInput.look_around_while_held`; Desactivado también oculta su línea en la ayuda de controles |
| **Interacción**: Ratón y tecla / Solo ratón / Solo tecla | `gameplay/interaction_mode` | Ratón y tecla | `InteractablePointer.enabled`, `ClickToInteract.enabled` y `ActionPrompt.enabled` |
| **Resaltar objeto cercano para E** | `gameplay/highlight_nearby` | Activado | `Main.set_highlight_nearby()` (bloqueado mientras **Interacción** está en **Solo ratón**) |

## Cámara

| Ajuste | Clave | Predeterminado | Se aplica a |
|---|---|---|---|
| **Perfil de cámara**: Estándar / Más cerca del héroe / Vista lejana / Inclinación suave | `camera/framing` | Estándar | `OrbitCameraRig.framing`: el perfil de `gdscript/player/framing/` (Estándar lo vacía y deja los ajustes propios de inclinación y distancia del rig) |
| **Desplazamiento de la cámara** | `camera/pan` | Activado | `OrbitCameraRig.pan_enabled` |
| **Volver al héroe** (Cuando se mueva el héroe / Al soltar) | `camera/pan_return` | Cuando se mueva el héroe | `OrbitCameraRig.pan_return` |
| **Velocidad de desplazamiento de la cámara** (10–300%) | `camera/pan_speed` | 100% | `OrbitCameraRig.pan_speed` |
| **Invertir el desplazamiento de la cámara** | `camera/pan_inverted` | Desactivado | `OrbitCameraRig.pan_inverted` |
| **Mantener pulsado Clic izq.** | `camera/pan_require_button` | Desactivado | `OrbitCameraRig.pan_require_button` |
| **Clic der. inclina la cámara arriba/abajo** | `camera/mouse_pitch` | Desactivado | `OrbitCameraRig.mouse_pitch` |
| **Girar la cámara siguiendo la carrera** | `camera/follow` | Desactivado | `OrbitCameraRig.follow_movement` |
| **Girar en** 0…10 s ("al instante" en 0) | `camera/follow_time` | 1,1 s | `OrbitCameraRig.follow_time` (en script: 1,5 s) |
| **Excepto al correr hacia la cámara** | `camera/follow_except_toward` | Activado | `OrbitCameraRig.follow_toward_camera_angle` (Desactivado fija `0`, permitiendo seguimiento de guiñada tras carreras hacia la cámara) |
| **Ángulo** 5…60° | `camera/follow_except_toward_angle` | 30° | `OrbitCameraRig.follow_toward_camera_angle = value` mientras la excepción está activada |
| **Alinear inclinación de cámara al correr** | `camera/align_pitch` | Desactivado | `OrbitCameraRig.follow_pitch` |
| **Inclinación hacia abajo** 8…80° | `camera/align_pitch_angle` | 22° | `OrbitCameraRig.follow_pitch_angle = -deg_to_rad(value)` (en script: −40°) |
| **Alinear la inclinación en** 0…10 s ("al instante" en 0) | `camera/align_pitch_time` | 1,1 s | `OrbitCameraRig.follow_pitch_time` (en script: 1,5 s) |
| **Alinear altura de cámara al correr** | `camera/align_height` | Desactivado | `OrbitCameraRig.follow_zoom` |
| **Altura** 0…100% | `camera/align_height_level` | 55% | `OrbitCameraRig.follow_zoom_level = value / 100` (0% más cerca/bajo, 100% más lejos/alto) |
| **Alinear la altura en** 0…10 s ("al instante" en 0) | `camera/align_height_time` | 1,5 s | `OrbitCameraRig.follow_zoom_time` |
| **El cursor mantiene la mira al girar la cámara** | `camera/keep_aim` | Activado | `PointClickMoveInput.keep_aim_on_camera_turn` |
| **La cámara se detiene en obstáculos detrás** | `camera/keep_out_of_geometry` | Activado | `CameraArm.keep_out_of_geometry` |
| **Acercarse si el personaje queda oculto** | `camera/pull_in_on_occlusion` | Desactivado | `CameraArm.pull_in_on_occlusion` |

Si desactivas **Desplazamiento de la cámara**, la vista vuelve de inmediato al héroe. Los demás ajustes de
desplazamiento quedan guardados y vuelven a estar disponibles al activar la opción. Consulta [más detalles sobre el
desplazamiento](systems/camera.md#desplazar-la-cámara).

**Perfil de cámara** muestra cada [perfil de encuadre](systems/camera.md#perfiles-de-encuadre) de
`gdscript/player/framing/` con su nombre de recurso (o con su nombre de archivo si no lo tiene), de modo que un archivo
`.tres` añadido ahí aparece en la lista. El ajuste guarda el nombre del archivo; si un perfil guardado ya no existe, se
vuelve al valor predeterminado. El predeterminado es Estándar, o el perfil de esa carpeta asignado a
`CameraRig.framing` en la escena del héroe.

## Personaje

| Ajuste | Clave | Predeterminado | Se aplica a |
|---|---|---|---|
| **Aspecto del héroe**: 1–10 | `character/look` | 8 · Nigromante | `CharacterAppearance.set_look()` |
| **Flotar sobre el suelo** | `character/hover` | Desactivado | `CharacterHover.enabled` en `Hero/Character/Visual/Hover` (en script: `true`; desactivado en `player.tscn`); flotar suprime los pasos y aplica `player_floating_fall.tres` |
| **No caer por los bordes** | `gameplay/ledge_guard` | Activado | `LedgeGuard.enabled` |
| **Salto (Space (Espacio))** | `character/jump` | Activado | `GroundCharacter.can_jump`; Desactivado también oculta su línea en la ayuda de controles |
| **Altura del salto** 0,5…1,5 m | `character/jump_height` | 1,0 m | `GroundCharacter.jump_height` |
| **Sprint (Shift)** | `character/sprint` | Activado | `GroundCharacter.can_sprint`; Desactivado también oculta su línea en la ayuda de controles |
| **Shift**: Mantener / Presionar para alternar | `character/sprint_mode` | Mantener | `CharacterActionInput.sprint_mode` |
| **Velocidad extra** +10…+100% | `character/sprint_bonus` | +50% | `LocomotionSettings.sprint_speed_multiplier = 1 + value / 100` |
| **Fatiga del sprint** | `character/fatigue` | Activado | `GroundCharacter.sprint_tires` |
| **La resistencia dura** 3…10 s | `character/sprint_duration` | 5,0 s | `GroundCharacter.sprint_duration` |

Ten en cuenta que **No caer por los bordes** guarda su preferencia bajo `gameplay/ledge_guard` aunque su interruptor
aparezca en la pestaña **Personaje**.

## Interfaz

| Ajuste | Clave | Predeterminado | Se aplica a |
|---|---|---|---|
| **Idioma** (traducciones de interfaz instaladas) | `interface/language` | English | `TranslationServer.set_locale()` |
| **Escala de la interfaz** 50…100% | `interface/ui_scale` | 75% | `content_scale_factor` de la ventana raíz |
| **Escala del cursor** 50…200% | `interface/cursor_scale` | 100% | `CursorController.cursor_scale = value / 100` (100% usa el `CursorStyle.base_size` de cada estilo, 48 px por defecto) |
| **Contador de FPS** | `interface/fps_counter` | Activado | Visibilidad de `DebugPanels/Dock/FpsCounter` |
| **Ayuda de controles y velocidad** | `interface/help` | Activado | Visibilidad de `DebugPanels/Dock/Controls` (un `DebugPanel` con `DemoControlsHint.get_hint()`) |
| **Línea de ruta del personaje** | `interface/path_line` | Desactivado | Visibilidad de `Hero/PathView` |
| **Estado del personaje y eventos** | `interface/character_state` | Desactivado | Visibilidad de `DebugPanels/Dock/CharacterState` (un `DebugPanel` con `GroundCharacter.get_debug_facts()` y `get_debug_log()`) |
| **Objetos: zonas de clic y alcance** | `interface/interactables_debug` | Desactivado | Visibilidad de `DebugPanels/Dock/InteractablesState` (un `DebugPanel` con `InteractablePointer.get_debug_facts()` y `ClickToInteract.get_debug_facts()`) y del `InteractableDebugView` del héroe |
| **Tamaño de los paneles de depuración**: Diminuto / Pequeño / Normal / Grande | `interface/debug_panel_size` | Normal | `DebugPanelStyle.size` del `default_style.tres` compartido: todos los paneles de depuración de la demo (14, 15, 19 o 24 px de la pantalla) |

**Escala de la interfaz** escala todas las superposiciones 2D del HUD, los avisos, la pantalla de carga y las ventanas
sin tocar el viewport 3D (100% es el tamaño editado); los paneles de depuración mantienen su propio tamaño (**Tamaño de
los paneles de depuración**). Arrastrar el control deslizante se aplica al soltar el ratón para que no se desplace
bajo el cursor; los ajustes con teclado y rueda del ratón se aplican de inmediato.

Un segundo indicador guardado, `interface/language_chosen`, registra si ya se ha elegido un idioma de interfaz en el
primer inicio (o se ha cambiado manualmente en **Interfaz → Idioma**). **Restablecer todo** restablece
`interface/language` al inglés pero conserva `interface/language_chosen`, para que el selector inicial de idioma no
vuelva a aparecer.

## Pantalla

| Ajuste | Clave | Predeterminado | Se aplica a |
|---|---|---|---|
| **Pantalla completa** | `display/fullscreen` | Desactivado | `DisplayServer.window_set_mode()` |
| **Límite de FPS**: 24, 30, 60, 120, 240, Sin límite | `display/max_fps` | Sin límite | `Engine.max_fps` |
| **Sincronización vertical (V-Sync)** | `display/vsync` | Desactivado | `DisplayServer.window_set_vsync_mode()` |
| **Interpolación de física (personaje y cámara)** | `display/physics_interpolation` | Activado | `SceneTree.physics_interpolation` |
| **Contorno de silueta tras obstáculos** | `display/silhouette_outline` | Activado | `OccludedSilhouette.outline_enabled` |

**Pantalla completa** se desactiva cuando el juego corre incrustado dentro de la pestaña **Game** (Juego) del editor o
en su ventana flotante (**Make Game Workspace Floating on Next Play**), porque el editor es dueño de esa ventana. Para
probar la pantalla completa desde el editor, desactiva **Embed Game on Next Play** (Incrustar Juego en la Próxima
Reproducción) en el menú de opciones de la pestaña **Game** (Juego) para que el juego se abra en una ventana
independiente.

Cuando V-Sync está activado, cualquier límite de FPS igual o superior a la frecuencia de actualización del monitor se
omite para que el tope del motor no compita con V-Sync y haga caer los fotogramas por debajo de dicha frecuencia.

Con la interpolación de física desactivada, el personaje y la cámara avanzan visiblemente a 60 Hz
(`get_global_transform_interpolated()` devuelve la posición del último tick). En monitores de más de 60 Hz esto se ve
entrecortado y genera oscilación visible al girar, porque la cámara se actualiza en cada fotograma mientras el cuerpo
solo avanza en cada tick de física.

## Gráficos

Los valores predeterminados coinciden con los ajustes de renderizado iniciales del proyecto. Los cambios se aplican en
vivo mientras el juego permanece en pausa detrás de la ventana transparente.

| Ajuste | Clave | Predeterminado | Se aplica a |
|---|---|---|---|
| **Suavizado de geometría (MSAA)**: Desactivado, 2×, 4×, 8× | `graphics/msaa` | 4× | `Viewport.msaa_3d` raíz |
| **Suavizado en pantalla**: Desactivado, FXAA, SMAA | `graphics/screen_aa` | Desactivado | `Viewport.screen_space_aa` raíz |
| **Suavizado temporal (TAA)** | `graphics/taa` | Desactivado | `Viewport.use_taa` raíz (bloqueado con FSR 2.2) |
| **Escala de renderizado 3D** 50…200% | `graphics/render_scale` | 100% | `Viewport.scaling_3d_scale = value / 100` raíz |
| **Escalado de resolución**: Bilineal, FSR 1.0, FSR 2.2 | `graphics/upscaler` | Bilineal | `Viewport.scaling_3d_mode` raíz |
| **Nitidez de FSR** 0…100% | `graphics/sharpness` | 90% | `Viewport.fsr_sharpness = 2 − value / 50` raíz (bloqueado con Bilineal) |
| **Umbral LOD de mallas** 0…8 px ("Máximo detalle" en 0) | `graphics/mesh_lod` | 1 px | `Viewport.mesh_lod_threshold` raíz |
| **Activar sombras del sol** | `graphics/shadows` | Activado | `DirectionalLight3D.shadow_enabled` del sol del nivel |
| **Resolución del mapa de sombras**: 512…8192 | `graphics/shadow_size` | 4096 | `RenderingServer.directional_shadow_atlas_set_size()` |
| **Filtrado de sombras**: Duras…Ultra | `graphics/shadow_filter` | Ultra | `RenderingServer.directional_soft_shadow_filter_set_quality()` |
| **Distancia de sombras** 10…150 m | `graphics/shadow_distance` | 70 m | `DirectionalLight3D.directional_shadow_max_distance` del sol del nivel |
| **Mezclar cascadas de sombras** | `graphics/shadow_blend_splits` | Desactivado | `DirectionalLight3D.directional_shadow_blend_splits` del sol del nivel |
| **Inicio del desvanecimiento de sombras** 0…100% | `graphics/shadow_fade_start` | 80% | `DirectionalLight3D.directional_shadow_fade_start = value / 100` del sol del nivel |
| **Calidad de SSAO**: Muy baja…Ultra | `graphics/ssao_quality` | Media | `RenderingServer.environment_set_ssao_quality()` |
| **Intensidad de SSAO** 0…4 | `graphics/ssao_intensity` | 2,00 | `Environment.ssao_intensity` del nivel |
| **Reflejos en pantalla (SSR)** | `graphics/ssr` | Desactivado | `Environment.ssr_enabled` del nivel |
| **Iluminación indirecta en pantalla (SSIL)** | `graphics/ssil` | Desactivado | `Environment.ssil_enabled` del nivel |
| **Reducir bandas en degradados** | `graphics/debanding` | Desactivado | `Viewport.use_debanding` raíz |
| **Activar niebla volumétrica** | `graphics/volumetric_fog` | Desactivado | `Environment.volumetric_fog_enabled` del nivel |
| **Densidad de niebla volumétrica** 0…0,2 | `graphics/volumetric_fog_density` | 0,050 | `Environment.volumetric_fog_density` del nivel |

Como FSR 2.2 incluye suavizado temporal, **TAA** se bloquea mientras FSR 2.2 está seleccionado y restaura su estado
anterior al cambiar de nuevo. Una escala de renderizado superior al 100% usa supermuestreo Bilineal (subir la escala por
encima del 100% cambia FSR a Bilineal, y seleccionar FSR limita la escala al 100%); **Nitidez de FSR** solo se
desbloquea con FSR. Los controles de sombra se bloquean cuando las sombras del sol están desactivadas, la calidad e
intensidad de SSAO se bloquean cuando **Oclusión ambiental (SSAO)** está desactivada en **Imagen**, y la densidad de
niebla volumétrica se bloquea cuando la niebla volumétrica está desactivada. Los efectos no compatibles con el
renderizador activo (Mobile o Compatibility) quedan bloqueados con una nota explicativa mientras conservan sus valores
guardados para Forward+.

**Distancia de sombras** también desplaza los límites de división de las cascadas; **Mezclar cascadas de sombras**
suaviza las costuras entre divisiones con un coste adicional de GPU y algo menos de detalle en las sombras. **Inicio
del desvanecimiento de sombras** controla el desvanecimiento cerca de la distancia máxima de sombra (80% se desvanece
durante el último 20% del alcance, los valores menores alargan el desvanecimiento y 100% corta de golpe). Ambos siguen
al sol del nivel activo entre transiciones, conservan las opciones guardadas al viajar y se restablecen a los valores
editados del nivel.

## Imagen

**Preajuste de iluminación** alterna entre **Clásico (1.3.0)** y **Actual** (predeterminado, con la iluminación editada
de 2.0.0). **Clásico (1.3.0)** restaura el cielo, la luz ambiental, la niebla y el mapeo de tonos de 1.3.0 con brillo
del sol en 1,1. Cambiar de preajuste restablece los ajustes de imagen de ese preajuste; los cambios manuales posteriores
persisten entre reinicios y cambios de nivel con independencia de los ajustes de **Gráficos**.

La raíz `WorldLighting` de cada nivel (`shared/world/lighting/world_lighting.gd`) identifica su `WorldEnvironment` y su
`Sun`. `DemoImageSettings` (`gdscript/demo/image_settings_applier.gd`) clona una copia privada del entorno (incluidos
el cielo y la corrección de color) antes de aplicar los ajustes del usuario para que los preajustes `.tres` compartidos
permanezcan intactos. Establece `DemoImageSettings.use_saved_settings = false` para conservar la iluminación editada.

| Ajuste | Clave | Predeterminado (ambos niveles de demo) | Se aplica a |
|---|---|---|---|
| **Preajuste de iluminación**: Clásico (1.3.0), Actual | `image/lighting_preset` | Actual | Base de iluminación (`0` = Clásico, `1` = Actual) |
| **Exposición** 0,05…3 | `image/exposure` | 0,95 | `Environment.tonemap_exposure` |
| **Contraste** 0,5…2 | `image/contrast` | 0,99 | `Environment.adjustment_contrast` |
| **Saturación** 0…3 | `image/saturation` | 1,35 | `Environment.adjustment_saturation` |
| **Resplandor** | `image/glow` | Activado | `Environment.glow_enabled` |
| **Intensidad del resplandor** 0…1 | `image/glow_intensity` | 0,15 | `Environment.glow_intensity` (bloqueado mientras Resplandor está desactivado) |
| **Oclusión ambiental (SSAO)** | `image/ssao` | Activado | `Environment.ssao_enabled` |
| **Brillo del sol** 0…5 | `image/sun_energy` | 1,50 | `DirectionalLight3D.light_energy` del sol del nivel |
| **Luz en las sombras** 0…3 | `image/ambient_energy` | 0,80 | `Environment.ambient_light_energy` |
| **Activar niebla** | `image/fog` | Activado | `Environment.fog_enabled` |
| **Densidad de la niebla** 0…0,04 | `image/fog_density` | 0,0040 | `Environment.fog_density` (bloqueado mientras la niebla está desactivada) |

**Gráficos** e **Imagen** ocultan el oscurecimiento del fondo modal para que los cambios visuales se evalúen
directamente. La tabla muestra los valores de **Actual**. **Restablecer todo** selecciona **Actual** y restaura los
valores editados de nivel y de renderizado del proyecto. **Contraste** y **Saturación** también funcionan con
**Clásico (1.3.0)**: los valores no neutros activan su ajuste de color, y los valores neutros restauran su procesado
original. Los valores fuera de rango editados manualmente en `user://settings.cfg` se acotan a límites válidos, y las
opciones desconocidas vuelven a los valores predeterminados.

## Sonido

| Ajuste | Clave | Predeterminado | Se aplica a |
|---|---|---|---|
| **Volumen** 0…100% ("apagado" en 0) | `sound/volume` | 100% | Volumen del bus de audio `Master` (`0` silencia el bus) |
| **Pasos** | `sound/footsteps` | Activado | `CharacterSounds.footsteps_enabled` |
| **Salto y aterrizaje** | `sound/jump` | Activado | `CharacterSounds.jump_enabled` |
| **Arranque y sprint** | `sound/sprint` | Desactivado | `CharacterSounds.sprint_enabled` (en script: `true`) |

## Red

Se muestra únicamente cuando la demo en red opcional y el addon `network` están presentes en el proyecto (en caso
contrario, la pestaña se oculta automáticamente).

| Ajuste | Clave | Predeterminado | Se aplica a |
|---|---|---|---|
| **Cifrar conexiones de red (DTLS)** | `network/dtls_enabled` | Desactivado | Cifrado `ENetTransport` de servidor y cliente en `DemoNetTls` |

Al activar **Cifrar conexiones de red (DTLS)** se crea un certificado autofirmado local (`user://net_dtls.key` y
`user://net_dtls.crt`) si aún no existe. **Configurar cifrado** / **Recrear certificado** crea o regenera el
certificado bajo demanda e informa cualquier error de archivo o de permisos directamente en la pestaña. Los cambios se
aplican en la próxima conexión de red o al iniciar el servidor.

Un segundo indicador guardado, `network/dtls_prompted`, registra si ya se respondió al aviso de cifrado del primer
inicio del lanzador; **Restablecer todo** conserva `network/dtls_prompted` para que un aviso rechazado nunca vuelva
a aparecer.

## Actualizaciones

| Ajuste | Clave | Predeterminado | Se aplica a |
|---|---|---|---|
| **Activar la comprobación automática** | `updates/automatic_check` | Desactivado | Comprueba si hay una versión estable más nueva al iniciar y al activar la opción |

Muestra `application/config/version` y permite que **Buscar una nueva versión** consulte GitHub Releases y la Godot
Asset Store. Si existe una versión estable más nueva, la pestaña la muestra con su fecha de publicación, un botón que
abre su página de descarga (la de la Store cuando la Store tiene una versión más nueva; si no, la de GitHub) y un
distintivo en la pestaña. No se envía telemetría y las comprobaciones automáticas no se ejecutan
dentro del editor. `UiRoot/UpdateChecker` (`gdscript/updates/update_checker.gd`) persiste entre aperturas de la ventana
para que las comprobaciones en curso terminen en segundo plano.

## Ajustes dependientes

Las opciones que no tienen efecto mientras una opción padre está desactivada se atenúan y bloquean automáticamente: la
ralentización al retroceder sin **Lateral**, **Resaltar objeto cercano para E** en **Solo ratón**, la altura de salto
sin **Salto**, las subopciones de esprint sin **Sprint**, la duración de la resistencia sin **Fatiga del sprint**, los
tiempos de seguimiento de cámara y los objetivos de inclinación/altura sin sus interruptores, y el audio de pasos al
flotar.

---

*Esta página corresponde a Iso & Orbit 2.0.1.*
