<!-- translation of addons/iso_orbit/occluded_silhouette/README.md @ cc6f1f0f9696 -->
# Silueta ocluida

[← Índice de documentación (repositorio de la demo)](../../../docs/es/index.md)

[English](README.md) · **Español** · [日本語](README.ja.md) · [Português (Brasil)](README.pt_BR.md) · [Русский](README.ru.md) · [Türkçe](README.tr.md) · [简体中文](README.zh_CN.md)

> Esta es una traducción del [original en inglés](README.md).
> Si hay diferencias, la versión en inglés es la correcta.

Renderiza un personaje detrás de geometría oclusora como una silueta plana del cuerpo, con el equipamiento sostenido
contorneado encima y un borde brillante alrededor de toda la figura. Los píxeles no ocluidos quedan intactos y los
materiales base del modelo nunca se modifican, de modo que reutilizar el mismo modelo en otro lugar no muestra silueta.

Parte de Iso & Orbit. Probado en Godot 4.7.2 y 4.8. Licencia MIT (consulta `LICENSE`).
Independiente: no requiere ningún otro addon.

## Contenido

| Archivo | Responsabilidad |
|---|---|
| `occluded_silhouette.gd` | `OccludedSilhouette` (`Node`): aplica cadenas de pasadas mediante `material_overlay` a cada malla bajo `target`, incluidas las mallas añadidas después |
| `silhouette_mask.gdshader`, `.tres` | Máscara de esténcil con prueba de profundidad que marca los píxeles visibles del personaje |
| `silhouette_body.gdshader`, `.tres` | Relleno plano de silueta del cuerpo |
| `silhouette_gear.gdshader`, `.tres` | Relleno más claro para el equipamiento sostenido bajo `gear_nodes` |
| `silhouette_outline.gdshader`, `.tres` | Borde exterior inflado a lo largo de las normales de vértice |
| `silhouette_common.gdshaderinc` | Funciones compartidas de linealización de profundidad y esténcil |

## Configuración

1. Copia esta carpeta en `res://addons/iso_orbit/occluded_silhouette/` (los materiales incluidos referencian los
   shaders por esta ruta).
2. Añade un `Node` con `occluded_silhouette.gd` a tu personaje. En el **Inspector** (Inspector), establece `target` en
   la raíz del modelo (la demo usa `Character/Visual`) y asigna `silhouette_mask.tres`, `silhouette_body.tres`,
   `silhouette_gear.tres` y `silhouette_outline.tres` a `mask`, `body_fill`, `gear_fill` y `outline`.
3. Las mallas bajo los nodos listados en `gear_nodes` (`RightHand`, `LeftHand` por defecto) reciben la cadena de
   equipamiento; todas las demás reciben el relleno de cuerpo. Actualiza `gear_nodes` si tu modelo usa otros nombres de
   nodos de mano.

Personaliza colores con `color` en los materiales de pasada, el grosor del borde con `width` en
`silhouette_outline.tres` y alterna el borde en ejecución con `outline_enabled`. La oclusión requiere geometría al
menos 30 cm delante del fragmento (`min_gap` en `silhouette_body`, `silhouette_gear` y `silhouette_outline`; cambia los
tres juntos antes de `_ready()` porque las cadenas de pasadas se construyen al entrar en la escena).

`OccludedSilhouette` toma control de `material_overlay` en las mallas bajo `target` (incluidos modelos intercambiados
añadidos mediante `SceneTree.node_added`), sustituyendo cualquier superposición previa. Usa el búfer de esténcil
experimental de Godot 4.5+; verificado en el renderizador Forward+.

## Ejemplo y pruebas

Con un modelo bajo `Visual` y armas bajo `RightHand`/`LeftHand`, asigna `target = Visual` para obtener rellenos
diferenciados de cuerpo y equipamiento. Establece `outline_enabled = false` en ejecución para conservar los rellenos
planos sin el borde exterior.

En el repositorio de la demo, ejecuta `tests/run_checks.gd -- hero_look` (comando en `docs/es/testing.md`) para
comprobar el cambio de aspecto y la integración de ajustes; inspecciona además la silueta renderizada en una ventana
Forward+ real, ya que las ejecuciones headless no verifican la salida del esténcil.

## Documentación

En el repositorio de la demo: `docs/es/systems/characters.md` y `docs/es/integration.md`.

---

*Esta página corresponde a Iso & Orbit 2.0.0.*
