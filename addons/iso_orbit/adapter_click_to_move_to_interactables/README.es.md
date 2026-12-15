<!-- translation of addons/iso_orbit/adapter_click_to_move_to_interactables/README.md @ 14bd32b328dd -->
# Movimiento por clic → Objetos interactuables

[← Índice de documentación (repositorio de la demo)](../../../docs/es/index.md)

> Esta es una traducción del [original en inglés](README.md).
> Si hay diferencias, la versión en inglés es la correcta.

Adaptador que conecta `PointClickMoveInput` y `NavigationMover` (`addons/iso_orbit/click_to_move/`) con
`InteractablePointer` e `Interactable` (`addons/iso_orbit/interactables/`). Ninguno de los dos addons independientes
depende del otro: `ClickToInteract` instala un ligero `PointClickMoveInput.click_filter`, lleva al personaje al punto
de acercamiento del `Interactable` pulsado, reajusta el rumbo para objetos en movimiento y delega la activación al
llegar.

Parte de Iso & Orbit. Probado en Godot 4.7.2 y 4.8. Licencia MIT (consulta `LICENSE`).

## Contenido

| Archivo | Clase | Responsabilidad |
|---|---|---|
| `click_to_interact.gd` | `ClickToInteract` (`Node`) | Intercepta pulsaciones de Clic izq. sobre objetos interactuables sin colocar un marcador en el suelo ni iniciar la dirección mantenida; activa al instante si ya está dentro del alcance (o ya en un `approach_point` definido), comprueba la alcanzabilidad por navegación antes de moverse, sigue objetivos en movimiento, cancela ante movimiento competidor o pérdida del objetivo y llama a `interact_action` o `Interactable.interact()` al llegar |

Requiere `addons/iso_orbit/click_to_move/` y `addons/iso_orbit/interactables/`.

## Configuración

1. Copia esta carpeta junto con `click_to_move` e `interactables` en `res://addons/iso_orbit/`.
2. En la escena de tu jugador, añade `InteractablePointer` y `ClickToInteract`, y asigna `pointer`, `move_input` y
   `mover` en el **Inspector** (Inspector):

   ```
   Hero
   ├── Character            (contiene NavigationMover)
   ├── PlayerInput          PointClickMoveInput
   ├── InteractablePointer  InteractablePointer (camera = Camera3D)
   └── ClickToInteract      ClickToInteract (pointer, move_input, mover)
   ```

3. Opcionalmente conecta `approach_started` a `OrbitCameraRig.end_follow_wait()` y `ClickMarker.fade_out()`.
4. En juegos para un jugador, deja vacío `interact_action` para llamar directamente a `Interactable.interact(actor)` al
   llegar. En juegos en red, asigna `interact_action` para que las activaciones se reenvíen a tu política de órdenes
   del servidor en lugar de mutar localmente las réplicas de red.
5. Si `move_input` ya tiene un `click_filter` propio del juego, `ClickToInteract` lo conserva y emite una advertencia:
   entonces los clics sobre objetos interactuables solo llevan al personaje hasta ellos, como los clics en el suelo.

El adaptador se conecta a sus nodos cada vez que entra en el árbol y los suelta al salir de él, así que un juego puede
moverlo a otro padre. `get_debug_facts()` indica hacia qué objeto camina el personaje, para un panel de depuración.

## Pruebas y alcance

En el repositorio de la demo, ejecuta `tests/run_checks.gd -- interactables` y `tests/run_checks.gd -- net_demo_objects`
(comando en `docs/es/testing.md`).

`ClickToInteract` nunca realiza acciones específicas del juego y envía órdenes normales `NavigationMover.move_to()` /
`stop()` / `face()`, de modo que la predicción en el cliente y la replicación en el servidor siguen funcionando sin
código de movimiento en red adicional.

---

*Esta página corresponde a Iso & Orbit 2.0.0.*
