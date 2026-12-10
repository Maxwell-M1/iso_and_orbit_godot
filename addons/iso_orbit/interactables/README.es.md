<!-- translation of addons/iso_orbit/interactables/README.md @ 55f4da49ac6f -->
# Objetos interactuables

[← Índice de documentación (repositorio de la demo)](../../../docs/es/index.md)

[English](README.md) · **Español** · [日本語](README.ja.md) · [Português (Brasil)](README.pt_BR.md) · [Русский](README.ru.md) · [Türkçe](README.tr.md) · [简体中文](README.zh_CN.md)

> Esta es una traducción del [original en inglés](README.md).
> Si hay diferencias, la versión en inglés es la correcta.

Objetos 3D del mundo con respuesta al pasar el cursor, resaltado no destructivo y validación unificada de alcance:
coloca un `Interactable` bajo cualquier objeto, portal o personaje, apunta un `InteractablePointer` a la cámara y deja
que tu juego o servidor de red decida cómo se ejecuta cada interacción.

Parte de Iso & Orbit para Godot 4.7. Licencia MIT (consulta `LICENSE`).

## Contenido

| Archivo | Clase | Responsabilidad |
|---|---|---|
| `interactable.gd` | `Interactable` (`Area3D`) | Volumen de clic y cursor en su propia capa de física, `can_interact()` y `get_refusal_reason()` unificados, selector por prioridad y distancia `pick_nearby()`, `approach_point` / respaldo al punto navegable más cercano, señales opcionales `track_proximity` (`actor_entered_range`, `actor_exited_range`) y resaltado no destructivo con `material_overlay` |
| `interactable_pointer.gd` | `InteractablePointer` (`Node`) | Trazado de rayos desde la cámara limitado por fotograma al mover el ratón, la cámara o los objetivos, desempate por `priority`, oclusión opcional por muros sólidos (`occluder_mask`), supresión sobre la interfaz y modos de cursor, y restauración automática de la forma del cursor |
| `interactable_debug_view.gd` | `InteractableDebugView` (`Node3D`) | Superposición 3D opcional de alambre y punto de acercamiento con lectura de estado cuando `visible` es `true` |

Independiente: no requiere ningún otro addon. Para que un `NavigationMover` camine automáticamente hasta un
`Interactable` al hacer clic desde lejos, añade `addons/iso_orbit/click_to_move/` y
`addons/iso_orbit/adapter_click_to_move_to_interactables/` (`ClickToInteract`).

## Configuración

1. Copia esta carpeta en `res://addons/iso_orbit/interactables/`.
2. Reserva una capa de física para objetos clicables en **Project → Project Settings → Layer Names → 3D Physics**
   (Proyecto → Configuración del Proyecto → Nombres de las Capas → Física 3D; capa 5 por defecto, bit de máscara `16`).
3. Añade un nodo `Interactable` como hijo de cualquier objeto 3D interactivo y agrega uno o más nodos `CollisionShape3D`
   ajustados al volumen clicable del objeto:

   ```
   Lever              StaticBody3D
   ├── Mechanism      Node3D (mallas visuales)
   ├── SolidCollision CollisionShape3D (capa 1)
   └── Interactable   Area3D (interactable.gd, capa 5, máscara 0)
       └── ClickShape CollisionShape3D
   ```

   Configura `prompt_text`, `cursor_shape`, `priority`, `user_group`, `interaction_range` (medido siempre desde el
   propio objeto) o `proximity_area` (un disparador `Area3D` propio, como una plataforma de portal o una zona en un solo
   lado), el `approach_point` opcional (`Marker3D` dentro del alcance adonde llevan los clics del ratón) y
   `highlight_target` / `highlight_material` en el **Inspector** (Inspector). Activa `track_proximity` si los actores
   cercanos también deben recibir un aviso de acción por teclado (`actor_entered_range` / `actor_exited_range`).
4. Añade un nodo `InteractablePointer` en tu escena de juego (por ejemplo, bajo la raíz del jugador), asigna `camera` y
   `default_highlight_material` en el **Inspector** (Inspector) y define `suppress_check` si el juego debe pausar la
   selección al rotar la cámara, mantener un arrastre de movimiento o cambiar de nivel.
5. Conecta `Interactable.interacted(actor)` al comportamiento de tu objeto. En multijugador autoritativo, no llames a
   `interact()` localmente en réplicas de red: envía al servidor la ruta relativa al nivel y deja que el servidor llame
   a `interactable.interact(server_character)` usando la misma comprobación `can_interact()`.

## Resaltado y cursores personalizados

- El resaltado asigna un `Material` a `GeometryInstance3D.material_overlay` en los nodos `MeshInstance3D` bajo
  `highlight_target` (o el `Node3D` padre) mientras está activo, omitiendo `Label3D`, `Sprite3D` y partículas. Las
  mallas se recopilan en cada activación para que los modelos instanciados o sustituidos dinámicamente funcionen sin
  cableado extra. Las fuentes de resaltado con nombre (`set_hovered()` y `set_highlight_source()`) son independientes,
  de modo que el cursor y los avisos cercanos por teclado no se cancelan entre sí; el material anterior de cada malla se
  restaura solo cuando todas las fuentes la liberan y aún conserva el material aplicado por `Interactable`.
- `InteractablePointer` cambia el cursor mediante `Input.set_default_cursor_shape()` y nunca modifica
  `Input.mouse_mode`. Los juegos con texturas propias pueden registrar imágenes escaladas por DPI en las ranuras
  `Input.CursorShape` al iniciar usando `Input.set_custom_mouse_cursor()`.

## Pruebas y alcance

En el repositorio de la demo, ejecuta `tests/run_checks.gd -- interactables` (comando en `docs/es/testing.md`).

`Interactable` nunca lee entrada ni modifica el estado del juego por sí solo. El resaltado es una respuesta visual
puramente local y no se replica por red.

---

*Esta página corresponde a Iso & Orbit 2.0.0.*
