<!-- translation of addons/iso_orbit/cursors/README.md @ 5b0c29a78b47 -->
# Cursores

[← Índice de documentación (repositorio de la demo)](../../../docs/es/index.md)

[English](README.md) · **Español** · [日本語](README.ja.md) · [Português (Brasil)](README.pt_BR.md) · [Русский](README.ru.md) · [Türkçe](README.tr.md) · [简体中文](README.zh_CN.md)

> Esta es una traducción del [original en inglés](README.md).
> Si hay diferencias, la versión en inglés es la correcta.

Cursores de ratón por hardware, estáticos y animados, adaptados al DPI y vinculados a las ranuras integradas
`Input.CursorShape` de Godot: crea recursos reutilizables `CursorStyle` en el **Inspector** (Inspector), asigna las
formas en un `CursorController` y deja que cualquier nodo de juego o interfaz cambie el cursor mediante los métodos
estándar `Input.set_default_cursor_shape()` o `Control.mouse_default_cursor_shape`.

Parte de Iso & Orbit. Probado en Godot 4.7.2 y 4.8. Licencia MIT (consulta `LICENSE`).

## Contenido

| Archivo | Clase | Responsabilidad |
|---|---|---|
| `cursor_style.gd` | `CursorStyle` (`Resource`) | Definición de cursor estático (1 fotograma) o animado (varios fotogramas) con `frames`, `fps`, `hotspot`, `base_size`, `loop`, recorte de regiones `AtlasTexture` y horneado acotado entre 16 y 256 px a partir de los píxeles de la textura importada |
| `cursor_binding.gd` | `CursorBinding` (`Resource`) | Entrada tipada de `Input.CursorShape` a `CursorStyle` para editar en el **Inspector** (Inspector) |
| `cursor_controller.gd` | `CursorController` (`Node`) | Registra los cursores horneados en las ranuras `Input.CursorShape`, sigue la escala de la pantalla en la que está la ventana (macOS: puntos lógicos), reacciona a `cursor_scale` y a los cambios de escala de pantalla, advierte de fotogramas con compresión VRAM y avanza formas animadas solo mientras están activas |

Independiente: no requiere ningún otro addon. Desacoplado de `addons/iso_orbit/interactables/` y de todos los controles
de interfaz mediante las ranuras estándar `Input.CursorShape` (no hace falta adaptador).

## Configuración

1. Copia esta carpeta en `res://addons/iso_orbit/cursors/`.
2. Crea uno o más recursos `CursorStyle` (`.tres`):
   - Añade una `Texture2D` en `frames` para un cursor estático, o varios fotogramas (o recortes `AtlasTexture`) para un
     cursor animado.
   - Define `hotspot` en píxeles del primer fotograma original, `base_size` (48 px por defecto al 100% de escala y 1,0
     de DPI) y `fps` / `loop` para animaciones.
   - Importa las imágenes del cursor como **Lossless** sin mipmaps (panel **Import** (Importar): **Compress → Mode**
     Lossless, **Mipmaps → Generate** desactivado). Un cursor por hardware toma los píxeles de la textura tal cual, así
     que un fotograma con compresión VRAM pierde sus bordes nítidos; `CursorController` advierte de ello.
3. Añade un nodo `CursorController` a tu escena principal, agrega entradas `CursorBinding` en `bindings` y empareja
   cada ranura `Input.CursorShape` con su `CursorStyle`.
4. Opcionalmente conecta un deslizador de escala de usuario a `CursorController.cursor_scale` (0,5–2,5). Cualquier
   cambio reconstruye al instante la caché de fotogramas horneados.

Durante la captura del ratón, llama a `pin_cursor(shape, point)` para fijar el punto activo del cursor en una
posición del área de visualización. La imagen usa los mismos fotogramas y la misma escala que el cursor por
hardware. Llama a `unpin_cursor()` al soltar. El juego controla la captura del ratón.

## Rendimiento y notas por plataforma

- Los fotogramas se preescalan una sola vez en instancias de `ImageTexture` cuando `CursorController` se inicializa o
  cuando cambian `cursor_scale`, el DPI o un `CursorStyle` vinculado: no hay asignaciones por fotograma en `_process`.
- Cuando todos los estilos vinculados tienen un único fotograma, `_process` se desactiva, salvo en Windows, donde
  comprueba la escala de pantalla cada `DPI_CHECK_INTERVAL` (0,5 s).
- Un controlador registra sus cursores cada vez que entra en el árbol y los borra al salir, así que un juego puede
  moverlo a otro padre.
- Los estilos animados avanzan solo mientras su `Input.CursorShape` vinculado está activo
  (`Input.get_current_cursor_shape()`) y llaman a `Input.set_custom_mouse_cursor()` únicamente cuando cambia el índice
  de fotograma; cambiar de forma reinicia el temporizador de animación.
- Las imágenes de cursor por hardware usan píxeles físicos, así que `CursorController` multiplica su tamaño por la
  escala de pantalla (`resolve_dpi_scale()`). En Windows es el DPI de la pantalla de la ventana dividido entre 96 (150%
  da 1,5); Windows no notifica su cambio, así que el controlador lo comprueba dos veces por segundo y vuelve a hornear
  los cursores cuando una ventana pasa a una pantalla con otra escala. Wayland, Android y la web informan de una escala
  de pantalla; X11 no informa de ninguna, así que allí los cursores mantienen su tamaño. En macOS los cursores por
  hardware se dimensionan en puntos lógicos y el sistema los escala en pantallas Retina, por lo que no se aplica
  multiplicador extra. Los lados finales del cursor siempre quedan limitados a 16–256 px.

## Pruebas y alcance

En el repositorio de la demo, ejecuta `tests/run_checks.gd -- cursors` (comando en `docs/es/testing.md`).

Para pruebas headless donde `DisplayServer.cursor_get_shape()` siempre devuelve `CURSOR_ARROW`, pasa la forma activa a
`CursorController.step_animation(delta, shape)` o define `CursorController.active_shape_override`.

---

*Esta página corresponde a Iso & Orbit 2.0.1.*
