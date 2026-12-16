<!-- translation of addons/iso_orbit/points_of_interest/README.md @ fabbc34fd5c5 -->
# Puntos de interés

[← Índice de documentación (repositorio de la demo)](../../../docs/es/index.md)

[English](README.md) · **Español** · [日本語](README.ja.md) · [Português (Brasil)](README.pt_BR.md) · [Русский](README.ru.md) · [Türkçe](README.tr.md) · [简体中文](README.zh_CN.md)

> Esta es una traducción del [original en inglés](README.md).
> Si hay diferencias, la versión en inglés es la correcta.

Áreas de descubrimiento de lugares (`PointOfInterest`) que anuncian la primera entrada y un aviso de HUD
autoconectable (`DiscoveryToast`) que muestra "Lugar descubierto: …".

Parte de Iso & Orbit. Probado en Godot 4.7.2 y 4.8. Licencia MIT (consulta `LICENSE`).
Independiente: no requiere ningún otro addon.

## Contenido

| Archivo | Clase | Responsabilidad |
|---|---|---|
| `point_of_interest.gd` | `PointOfInterest` (`Area3D`) | Emite `discovered(title)` una sola vez cuando entra un cuerpo en `player_group` (`player`); se une al grupo `points_of_interest`; expone `is_discovered()` y `mark_discovered()` (marca como descubierto sin emitir, para recargas o guardados) |
| `discovery_toast.gd`, `discovery_toast.tscn` | `DiscoveryToast` (`Label`) | Muestra "Lugar descubierto: …" durante `show_time` segundos al descubrir, observando lugares añadidos dinámicamente (`watch_added_places = true`) y limitándose a su propio mundo 3D (`own_world_only = true`) |

## Configuración

1. Copia esta carpeta en `res://addons/iso_orbit/points_of_interest/`.
2. Añade el cuerpo de tu jugador al grupo `player` (o personaliza `PointOfInterest.player_group` en el **Inspector**
   (Inspector)).
3. Para cada punto de referencia, añade un `Area3D` con `point_of_interest.gd` y un `CollisionShape3D`, establece
   `title` e incluye la capa de física del jugador en `collision_mask`.
4. Instancia `discovery_toast.tscn` en tu HUD. Se conecta automáticamente a todos los nodos `points_of_interest` al
   iniciar y al cargar niveles (`watch_added_places = true`) sin cableado manual. `own_world_only = true` mantiene en
   silencio los mundos de servidor co-alojados; ponlo en `false` solo si tu HUD se renderiza en un `World3D` distinto
   al de sus lugares.

El estado de descubrimiento vive en cada instancia de `PointOfInterest`: liberar y recargar un nivel lo reinicia salvo
que tu juego registre los IDs descubiertos (como hace `gdscript/main.gd` por nivel) y llame a `mark_discovered()` al
recargar. El texto del aviso y los títulos de los lugares se localizan automáticamente mediante `TranslationServer`, con
estilo de la variación de tema `DiscoveryToast`.

## Ejemplo y pruebas

Llama a `place.mark_discovered()` tras instanciar un nivel para restaurar silenciosamente descubrimientos guardados;
conecta `place.discovered` para persistir nuevos descubrimientos (por ejemplo, por ruta de escena del nivel y ruta de
nodo).

En el repositorio de la demo, ejecuta `tests/run_checks.gd -- world_checks level_checks localization` (comando en
`docs/es/testing.md`), verificando detección, aislamiento multimundo, localización y persistencia entre cambios de
nivel.

La detección necesita tanto el grupo del cuerpo como una máscara de física que coincida. Guardar los descubrimientos y
las reglas de descubrimiento por jugador en un juego en red corresponde a tu juego.

## Documentación

En el repositorio de la demo: `docs/es/systems/world-and-navigation.md`, `docs/es/systems/ui.md` y
`docs/es/systems/levels.md`.

---

*Esta página corresponde a Iso & Orbit 2.0.1.*
