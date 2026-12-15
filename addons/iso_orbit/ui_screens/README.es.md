<!-- translation of addons/iso_orbit/ui_screens/README.md @ c5bf76534752 -->
# Ventanas de interfaz

[← Índice de documentación (repositorio de la demo)](../../../docs/es/index.md)

[English](README.md) · **Español** · [日本語](README.ja.md) · [Português (Brasil)](README.pt_BR.md) · [Русский](README.ru.md) · [Türkçe](README.tr.md) · [简体中文](README.zh_CN.md)

> Esta es una traducción del [original en inglés](README.md).
> Si hay diferencias, la versión en inglés es la correcta.

Ventanas modales en pila sobre el juego: abre ventanas unas sobre otras, cierra la ventana superior con Esc, pausa
automáticamente el juego y muestra el cursor del ratón mientras haya una ventana abierta, mueve el foco de teclado a la
ventana activa y lo restaura al cerrarla. Incluye un contador de FPS seguro en pausa y formateo localizado de nombres
de teclas y botones del ratón para texto en pantalla.

Parte de Iso & Orbit. Probado en Godot 4.7.2 y 4.8. Licencia MIT (consulta `LICENSE`).

## Contenido

| Archivo | Clase | Responsabilidad |
|---|---|---|
| `ui_root.gd` | `UiRoot` (`CanvasLayer`) | Pila de ventanas (`open()`, `close_top()`, `toggle()`), propiedad de la pausa, visibilidad del cursor y enrutado del foco |
| `ui_screen.gd` | `UiScreen` (`Control`) | Clase base para pantallas modales: `initial_focus` y la señal `close_requested` |
| `fps_counter.gd`, `fps_counter.tscn` | `FpsCounter` (`Label`) | Lectura de fotogramas por segundo segura en pausa |
| `input_names.gd` | `InputNames` (`RefCounted`, estática) | Resuelve la tecla o botón de ratón asignado a una acción (`of_action()`, `of_event()`) según la distribución de teclado y el idioma activos; `format()` sustituye marcadores de acción como `{sprint}` en el texto |
| `action_texts.gd` | `ActionTexts` (`Node`) | Expande marcadores `{action}` en controles bajo su padre, actualizándolos automáticamente al cambiar de idioma y con `refresh()` |

Independiente: no requiere ningún otro addon.

## Configuración

1. Copia esta carpeta en `res://addons/iso_orbit/ui_screens/`.
2. Añade un `CanvasLayer` con `ui_root.gd` a tu escena principal. Sigue procesándose mientras el árbol de escenas está
   pausado.
3. Construye cada ventana modal como una escena cuya raíz extienda `UiScreen`. Una pantalla nunca se libera
   directamente: llama a `request_close()` y deja que `UiRoot` la cierre.
4. Abre pantallas con `UiRoot.open(scene)`. Para asignar una tecla de apertura/cierre (como F10), asigna
   `settings_screen` en el **Inspector** (Inspector) y define la acción `toggle_settings` en **Project → Project
   Settings → Input Map** (Proyecto → Configuración del Proyecto → Mapa de Entrada) (o establece `settings_action` en
   una acción existente). Si falta la acción, `UiRoot` registra una advertencia al iniciar y el atajo no hace nada.
   Cerrar la ventana superior usa la acción integrada `ui_cancel` de Godot (Esc).
5. Opcional: instancia `fps_counter.tscn` en tu HUD.
6. Opcional: escribe ayudas de controles en etiquetas y descripciones emergentes usando marcadores `{action}` (por
   ejemplo, `{jump} — jump`) y añade un nodo `ActionTexts` bajo el contenedor que aloja esos controles. Cuando el
   jugador reasigne controles, llama a `get_tree().call_group(ActionTexts.GROUP, &"refresh")`. Los controles
   personalizados que componen sus propias cadenas formateadas pueden implementar `refresh()` y unirse a
   `ActionTexts.GROUP`; los controles cuyo texto escribe un script van en `ActionTexts.IGNORE_GROUP`. Para localizar
   los nombres de teclas, incluye entradas de traducción en el contexto de mensajes `InputNames.CONTEXT`
   (`msgctxt "input"`) para `InputNames.get_mouse_names()`, `InputNames.get_gamepad_names()`, nombres de teclas del
   motor como `"Space"`, `InputNames.UNBOUND`, `InputNames.LEFT_KEY`, `InputNames.RIGHT_KEY` e
   `InputNames.KEYPAD_KEY` (las tres últimas conservan `%s` para el nombre de la tecla).

### Propiedad de la pausa y ciclo de vida

`UiRoot` solo pausa un juego en marcha y solo libera la pausa que creó. Si el juego ya estaba pausado al abrir una
ventana (por ejemplo, durante una transición de nivel), el propietario original de la pausa mantiene el control; si ese
propietario despausa, la partida se reanuda detrás de la ventana.

Cuando `UiRoot` sale del árbol de escenas, libera su pausa propia y cancela el foco pendiente; al volver a entrar al
árbol restaura ambos para las ventanas abiertas que conserve. Las pausas de propietarios externos se preservan, y una
reentrada en el mismo fotograma reemplaza de forma segura la restauración de foco encolada.

Para juegos en red, establece `pause_game` en `false` para que el mundo siga avanzando detrás de las ventanas abiertas,
y desactiva tú mismo los controles locales del juego en respuesta a `screen_opened` y `screen_closed`.

El estilo visual proviene del tema del proyecto; `FpsCounter` usa la variación de tipo de tema `FpsCounter`.

## Ejemplo, pruebas y alcance

Para cualquier `PackedScene` cuya raíz extienda `UiScreen`, llama a `ui_root.open(menu_scene)` para apilarla y a
`ui_root.close_top()` para cerrarla. Conecta el botón de cierre de la pantalla a `request_close()` y asigna
`initial_focus` en el **Inspector** (Inspector) al control que debe recibir el foco primero. El foco automático se
ejecuta en el fotograma siguiente tras el diseño; si un manejador de `screen_opened` ya enfocó un control dentro de la
pantalla, `UiRoot` conserva ese foco.

Un gancho de `screen_opened` o `_ready()` puede llamar a `request_close()` de inmediato: el `open()` cancelado
devuelve `null` sin emitir una señal `screen_opened` obsoleta. Al refrescar o cambiar de idioma, `ActionTexts`
actualiza las descripciones emergentes con acciones en controles editables sin sobrescribir el texto introducido por el
usuario, conservando las traducciones en etiquetas estáticas y marcadores de posición.

En el repositorio de la demo, ejecuta `tests/run_checks.gd -- settings_window localization input` usando el comando en
`docs/es/testing.md`. Estas suites verifican el apilado de ventanas, la propiedad de la pausa, el foco de teclado, los
nombres localizados de acciones y el consumo de entrada de la interfaz.

Este addon gestiona únicamente el ciclo de vida de ventanas y el formateo de nombres de entrada. No persiste ajustes ni
los vincula a sistemas del juego. Cuando `pause_game` es `false`, tu juego es responsable de bloquear la entrada de
juego mientras haya ventanas modales abiertas.

## Documentación

En el repositorio de la demo: `docs/es/systems/ui.md`, y `docs/es/systems/levels.md` para coordinar ventanas con
transiciones de nivel.

---

*Esta página corresponde a Iso & Orbit 2.0.0.*
