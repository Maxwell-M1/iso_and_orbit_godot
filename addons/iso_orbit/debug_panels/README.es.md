<!-- translation of addons/iso_orbit/debug_panels/README.md @ d726acc04c1d -->
# Paneles de depuración

[← Índice de documentación (repositorio de la demo)](../../../docs/es/index.md)

[English](README.md) · **Español** · [日本語](README.ja.md) · [Português (Brasil)](README.pt_BR.md) · [Русский](README.ru.md) · [Türkçe](README.tr.md) · [简体中文](README.zh_CN.md)

> Esta es una traducción del [original en inglés](README.md).
> Si hay diferencias, la versión en inglés es la correcta.

Paneles sobre el juego que muestran lo que informan un nodo, el motor o tu código, descritos en recursos: secciones de
filas, recuadros de color, barras, gráficas, tablas y las últimas líneas de un registro. Un diseño es un archivo
`.tres` que se edita en el **Inspector** (Inspector) con vista previa en vivo; cada valor indica dónde está en los
datos, así que el mismo diseño muestra cualquier origen de datos con la misma forma. Los paneles mantienen su tamaño
mientras cambian sus valores, no consumen nada entre una actualización y otra, y conservan el tamaño del texto en
pantalla sea cual sea la escala de la interfaz.

Parte de Iso & Orbit. Probado en Godot 4.7.2 y 4.8. Licencia MIT (consulta `LICENSE`).

## Contenido

| Archivo | Clase | Responsabilidad |
|---|---|---|
| `debug_panel.gd` | `DebugPanel` (`Control`) | Lee sus datos cada `refresh_seconds` desde un nodo (`source_node`, opcionalmente `source_method`), el motor o `set_data()`, y dibuja su `layout` con su `style`; `toggle_action`, `preview()`, `get_missing_paths()` |
| `debug_panel_layout.gd` | `DebugPanelLayout` (`Resource`) | Los widgets de un panel, de arriba abajo; cualquier número de paneles puede compartir el mismo diseño |
| `debug_panel_widget.gd` | `DebugPanelWidget` (`Resource`) | Base de los widgets; su `path` indica la parte de los datos que corresponde al widget |
| `debug_panel_section.gd`, `debug_panel_row.gd` | `DebugPanelSection`, `DebugPanelRow` (`Resource`) | Filas bajo un título, cada una con una etiqueta y celdas, alineadas en columnas |
| `debug_panel_cell.gd` | `DebugPanelCell` (`Resource`) | Base de las celdas: la ruta `path` en los datos, la evaluación `judge` (`HIGH_IS_BAD`, `LOW_IS_BAD`) con los umbrales `warn_at` y `bad_at`, `negative_unknown` |
| `debug_panel_value.gd` | `DebugPanelValue` (`Resource`) | Un valor como texto: `format`, `scale`, `unit`, un espacio de ancho fijo (`sample`, `clip`) y colores `colors` para textos exactos |
| `debug_panel_bar.gd` | `DebugPanelBar` (`Resource`) | Un número como una barra de longitud fija `length`, de `min_value` a `max_value` |
| `debug_panel_chips.gd` | `DebugPanelChips` (`Resource`) | Valores en recuadros de color, uno junto a otro, para estados y nombres |
| `debug_panel_graph.gd` | `DebugPanelGraph` (`Resource`) | Un número a lo largo de sus últimas `samples` actualizaciones, con sus límites de evaluación trazados de lado a lado |
| `debug_panel_table.gd`, `debug_panel_column.gd` | `DebugPanelTable`, `DebugPanelColumn` (`Resource`) | Una fila por cada elemento de un array, por ejemplo una por jugador, hasta `max_rows` |
| `debug_panel_log.gd` | `DebugPanelLog` (`Resource`) | Las últimas `lines` líneas de una lista de textos, la más reciente abajo, recortadas al ancho `length` |
| `debug_panel_style.gd`, `default_style.tres` | `DebugPanelStyle` (`Resource`) | Tamaño del texto (`size`: Tiny, Small, Medium, Large, en píxeles de la pantalla), fuente, tamaños finos y sin fondo, colores; el estilo compartido de todos los paneles sin estilo propio |
| `debug_panel_dock.gd` | `DebugPanelDock` (`Container`) | Coloca sus paneles en las esquinas que estos indican (`DebugPanel.dock_corner`) sin que se tapen unos a otros |
| `layouts/frame_time.tres` | — | Un diseño listo para usar: fotogramas por segundo y tiempo de fotograma, evaluados, para un panel cuyo `source` es el motor |
| `editor/` | — | El plugin del editor: una vista previa del diseño en la parte superior de su **Inspector** (Inspector), y las vistas previas de los paneles de la escena editada, que se redibujan tras cada edición, deshacer y rehacer |

Independiente: no requiere ningún otro addon. Un módulo expone su estado como datos (los paquetes de Iso & Orbit
ofrecen `get_debug_facts()` y `get_debug_log()`), y un panel lo lee mediante rutas: ningún módulo depende de este
paquete.

## Configuración

1. Copia esta carpeta en `res://addons/iso_orbit/debug_panels/`. Activa **Iso & Orbit – Debug panels** en
   **Project → Project Settings → Plugins** (Proyecto → Configuración del Proyecto → Plugins) para tener las vistas
   previas en el editor; en el juego los paneles funcionan sin el plugin.
2. Crea un recurso `DebugPanelLayout` y añade widgets en `widgets`: una `DebugPanelSection` con filas de celdas
   `DebugPanelValue` y `DebugPanelBar`, `DebugPanelChips`, un `DebugPanelGraph`, una `DebugPanelTable` con columnas o
   un `DebugPanelLog`. Da a cada celda la ruta `path` de su valor y una muestra `sample` tan ancha como su valor más
   ancho. La vista previa en la parte superior del **Inspector** (Inspector) muestra el diseño con estas muestras
   mientras lo editas.
3. Añade un `DebugPanel` bajo un `CanvasLayer` y define su `layout` y de dónde vienen sus datos:
   - `source` `NODE`: `source_node`, y `source_method` para llamar a un método suyo que devuelva los datos (lo habitual
     es un diccionario); sin método, las celdas leen las propiedades del nodo.
   - `source` `ENGINE`: `fps`, `frame_ms`, `frame_ms_max`, `process_ms`, `physics_ms`, `draw_calls`, `primitives`,
     `objects_drawn`, `objects`, `nodes`, `orphan_nodes`, `memory_mib` y `video_mib` (`layouts/frame_time.tres` lee
     los dos primeros).
   - `source` `CODE`: llama a `set_data()` con cualquier valor que lean las rutas.
4. Coloca los paneles de un juego en un `DebugPanelDock` estirado sobre toda la pantalla (la preconfiguración de
   anclajes **Full Rect** (Completo)) en un `CanvasLayer` por encima del juego, y elige el `dock_corner` de cada
   panel. Un panel suelto puede, en cambio, anclarse a una esquina, con su dirección de crecimiento alejándose de ella.
5. Opcionalmente, asigna a los paneles una `toggle_action` del **Input Map** (Mapa de Entrada); varios paneles pueden
   compartir la misma.

## Rutas en los datos

Una ruta une con `/` claves de diccionarios, índices de arrays y propiedades de objetos, por ejemplo
`slots/0/round_trip_ms`; un índice negativo cuenta desde el final, y una parte que termina en `()` llama a ese método
sin argumentos. El `path` de un widget es donde empieza su propia parte de los datos, así que un panel que muestra un
nodo puede dar a una sección `get_debug_facts()` y a un registro `get_debug_log()`: cada método se llama una vez por
actualización, por muchos widgets que lo nombren. Un valor que no está en los datos se muestra como `?`
(`DebugPanelCell.UNKNOWN_TEXT`), igual que un número negativo en una celda con `negative_unknown`, como en datos que
dan -1 para "aún sin medir". `get_missing_paths()` enumera las rutas que ahora mismo no encuentran nada en los datos,
para comprobar un diseño frente a su origen.

## Tamaños, colores y el dock

- Los tamaños de texto son píxeles de la pantalla: ni la escala de la interfaz ni el tamaño de la ventana los cambian.
  El estilo compartido (`default_style.tres`) tiene un único `size` para todos los paneles sin estilo propio, así que
  una ventana de configuración los redimensiona todos a la vez: Tiny 14 px, Small 15 px, Medium 19 px (legible en un
  vídeo grabado), Large 24 px (`tiny_px` y los demás). Cada tamaño muestra texto normal sobre el fondo del panel;
  `thin_sizes` y `bare_sizes` vuelven un tamaño fino, o sin fondo, con una sombra bajo el texto en lugar del fondo.
- Sin `font`, el estilo toma la primera fuente monoespaciada que encuentra en el equipo (`SYSTEM_FONTS`), para que los
  dígitos no cambien de sitio. Un valor evaluado toma `good_color`, `warn_color` o `bad_color`; un texto exacto
  incluido en los `colors` del valor tiene prioridad.
- `DebugPanelDock` coloca los paneles de una esquina en columnas a partir de ella, hacia abajo desde una esquina
  superior y hacia arriba desde una inferior; las dos esquinas de un lado comparten sus columnas, y un panel va a la
  primera columna que tenga sitio para él. Los paneles ocultos no ocupan sitio. Cuando se acaba el espacio, ningún
  panel sale del dock: una columna que cruzaría su borde opuesto se coloca en ese borde, encima de las columnas
  anteriores. `margin` y `gap` fijan los espacios. El dock deja pasar el ratón.

## Rendimiento y comportamiento

- Un panel lee sus datos cada `refresh_seconds` (0,25 s por defecto, en tiempo real, también con el juego en pausa) y
  solo vuelve a dibujarse cuando ha cambiado un texto o un color. Un panel oculto no lee nada.
- Cada valor tiene un espacio de ancho fijo, así que el panel mantiene su tamaño mientras cambian sus valores; un
  valor más ancho que su espacio ensancha el panel hasta que este se oculta. Una tabla conserva la altura del mayor
  número de filas que ha mostrado, y un registro siempre mide `lines` líneas de alto.
- Las etiquetas, los títulos y los valores se muestran tal cual: el panel no traduce nada. Un origen que muestra texto
  traducido lo traduce él mismo.
- Un panel deja pasar el ratón, así que nunca le quita un clic al juego.

## Pruebas y alcance

En el repositorio de la demo, ejecuta `tests/run_checks.gd -- debug_panels` (comando en `docs/es/testing.md`). Así
muestra la demo la frecuencia de fotogramas, el estado del personaje, los objetos interactuables, la ayuda de
controles y, en un juego en red, los paneles del jugador y del servidor (`gdscript/demo/*_layout.tres`,
`gdscript/network/net_*_layout.tres`).

---

*Esta página corresponde a Iso & Orbit 2.0.0.*
