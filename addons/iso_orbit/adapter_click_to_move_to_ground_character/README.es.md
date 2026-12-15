<!-- translation of addons/iso_orbit/adapter_click_to_move_to_ground_character/README.md @ 1d2894ac7b77 -->
# Movimiento por clic → Personaje terrestre

[← Índice de documentación (repositorio de la demo)](../../../docs/es/index.md)

> Esta es una traducción del [original en inglés](README.md).
> Si hay diferencias, la versión en inglés es la correcta.

Adaptador que conecta `NavigationMover` (`addons/iso_orbit/click_to_move/`) con `GroundCharacter`
(`addons/iso_orbit/ground_character/`). Ningún addon depende del otro: `GroundCharacter` consulta su fuente de
movimiento `CharacterDrive` (`GroundCharacter.drive`) en cada tick de física, y `NavigationMoverDrive` implementa esa
interfaz usando un `NavigationMover`. Copia este adaptador cuando los personajes se muevan mediante clic para moverse,
WASD respecto a la cámara o IA basada en navegación; omítelo si conduces `GroundCharacter` con una fuente de movimiento
`CharacterDrive` personalizada.

Parte de Iso & Orbit. Probado en Godot 4.7.2 y 4.8. Licencia MIT (consulta `LICENSE`).

## Contenido

| Archivo | Clase | Responsabilidad |
|---|---|---|
| `navigation_mover_drive.gd` | `NavigationMoverDrive` (`Node`) | Conecta `NavigationMover` con `GroundCharacter`: calcula la velocidad horizontal y la orientación en cada tick de física, reenvía órdenes al personaje, aplica multiplicadores de esprint, expone velocidades de locomoción para mezclas de animación y captura/restaura el estado de la fuente de movimiento para repeticiones |
| `navigation_mover_drive_state.gd` | `NavigationMoverDriveState` (`RefCounted`) | Instantánea tipada de fuente de movimiento que envuelve `MoverState`; el estado completo incluye la ruta de navegación, la instantánea de predicción del cliente propietario omite la ruta y las réplicas de red remotas no la necesitan |

Requiere `addons/iso_orbit/click_to_move/` y `addons/iso_orbit/ground_character/`.

## Configuración

1. Copia esta carpeta junto a `click_to_move` y `ground_character` dentro de `res://addons/iso_orbit/`.
2. En el panel **Scene** (Escena), bajo tu cuerpo `GroundCharacter` (junto a su `NavigationMover`), añade un `Node` con
   `navigation_mover_drive.gd`. En el **Inspector** (Inspector), asigna `NavigationMover` a la propiedad `mover` de la
   fuente de movimiento y establece la propiedad `drive` del personaje en el nodo adaptador:

   ```
   Player           CharacterBody3D con ground_character.gd; drive = Drive
   ├── NavigationMover
   └── Drive        navigation_mover_drive.gd; mover = NavigationMover
   ```

3. Da órdenes a `NavigationMover` como de costumbre: `PointClickMoveInput`, `PatrolController` o una IA personalizada
   llaman a `move_to()`, `steer()` y `stop()`. `GroundCharacter` sigue la velocidad del controlador de desplazamiento,
   esprinta cuando `sprint_requested` es `true` y rota su modelo hacia la dirección de orientación del controlador.

Si `mover` no está asignado o no comparte el mismo padre `GroundCharacter`, `NavigationMoverDrive` muestra una
advertencia de configuración en el panel **Scene** (Escena). Las escenas guardadas antes de Iso & Orbit 2.0 que aún
referencien la propiedad eliminada `GroundCharacter.mover` registran un mensaje único de migración al cargarse y
muestran la misma pista como advertencia de configuración.

## Pruebas y alcance

En el repositorio de la demo, ejecuta `tests/run_checks.gd -- drive replay` usando el comando en `docs/es/testing.md`.
Estas suites verifican el reenvío de órdenes, multiplicadores de velocidad y esprint, captura y restauración tipada de
estado y repetición determinista con `GroundCharacter`.

Tanto `NavigationMover` como `NavigationMoverDrive` deben ser hijos directos del mismo `GroundCharacter`. El adaptador
aporta únicamente velocidad horizontal y orientación; gravedad, salto, escaleras, protección en bordes y colisión del
cuerpo siguen siendo responsabilidad de `GroundCharacter`. Conserva tus ajustes de `NavigationMover` y referencias de
nodos existentes al migrar personajes anteriores a 2.0: consulta `docs/es/migration-2.0.md` para los pasos completos de
migración de escenas y código.

## Documentación

En el repositorio de la demo: `docs/es/systems/locomotion.md` y `docs/es/integration.md`.

---

*Esta página corresponde a Iso & Orbit 2.0.0.*
