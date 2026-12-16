<!-- translation of addons/iso_orbit/ground_character/README.md @ bc3de5e039e8 -->
# Personaje terrestre

[← Índice de documentación (repositorio de la demo)](../../../docs/es/index.md)

[English](README.md) · **Español** · [日本語](README.ja.md) · [Português (Brasil)](README.pt_BR.md) · [Русский](README.ru.md) · [Türkçe](README.tr.md) · [简体中文](README.zh_CN.md)

> Esta es una traducción del [original en inglés](README.md).
> Si hay diferencias, la versión en inglés es la correcta.

Un cuerpo de personaje 3D listo para usar (`GroundCharacter`) con gravedad, salto independiente de la frecuencia de
ticks (margen tras dejar un borde (coyote time) y búfer de salto), gravedad y velocidad terminal de caída
personalizables, esprint con resistencia, subida y bajada de escaleras y protección opcional en bordes. El movimiento
horizontal proviene de una fuente de movimiento `CharacterDrive` conectable (usa
`adapter_click_to_move_to_ground_character` para `NavigationMover` o escribe tu propia fuente de movimiento). Expone
señales y consultas para animaciones, VFX, audio e interfaz —incluidas consultas de superficie, normal y
pendiente del suelo, `CharacterSounds`, `CharacterMonitor`, `HandSway`, `CharacterHover` y `CharacterAppearance`.

Parte de Iso & Orbit. Probado en Godot 4.7.2 y 4.8. Licencia MIT (consulta `LICENSE`).

## Contenido

| Archivo | Clase | Responsabilidad |
|---|---|---|
| `ground_character.gd` | `GroundCharacter` (`CharacterBody3D`) | Gravedad, salto, esprint, escaleras, `move_and_slide()`, giro visual, señales y consultas de estado/animación (`get_ground_surface()`, `get_ground_normal()`, `get_ground_angle()`), `teleport()`, avance externo de ticks (`simulation_mode`, `simulate()`), órdenes, instantáneas y reproducción `REPLICA` (`show_state()`) |
| `ground_surface.gd` | `GroundSurface` (`RefCounted`) | Impacto en suelo pisable (`position`, `height`, `normal`, `collider`, `get_slope_angle()`) |
| `character_drive.gd` | `CharacterDrive` (`Node`, abstracta) | Suministra velocidad horizontal por tick, orientación, velocidades de carrera/esprint, órdenes y estado de repetición |
| `character_state.gd` | `CharacterState` (`RefCounted`) | Instantánea completa de tick serializable en cortes `FULL`, `OWNER` y `VISIBLE` |
| `character_drive_state.gd` | `CharacterDriveState` (`RefCounted`, abstracta) | Clase base de estado específica de la fuente de movimiento |
| `character_tick_component.gd`, `character_component_state.gd` | `CharacterTickComponent`, `CharacterComponentState` (`RefCounted`, abstracta) | Estado de componente sincronizado por tick guardado dentro de `CharacterState` (usado por `CharacterHover`) |
| `stamina_state.gd` | `StaminaState` (`RefCounted`) | Instantánea serializable de `Stamina` |
| `fall_settings.gd` | `FallSettings` (`Resource`) | Multiplicador de gravedad descendente, velocidad máxima de caída y tiempo de frenado |
| `ledge_guard.gd` | `LedgeGuard` (`Node`) | Detiene o desliza el movimiento horizontal en bordes de precipicios; expone `constraining_changed`, `is_constraining()` y `reset()`. Tras `GroundCharacter.restore_state()` no llega ninguna señal y `is_constraining()` es `false` hasta que la protección vuelve a ejecutarse; los ticks repetidos solo informan de un cambio respecto a lo último que se notificó a los oyentes (`notify_restored()`, `set_replaying()`, `notify_replayed()`, llamados por `GroundCharacter`) |
| `stamina.gd` | `Stamina` (`Node`) | Reserva de resistencia de esprint desacoplada |
| `character_action_input.gd` | `CharacterActionInput` (`Node`) | Enlaza las acciones de Shift y Space (Espacio) en **Input Map** (Mapa de Entrada) a `sprint_requested` y `jump()` |
| `character_sounds.gd` | `CharacterSounds` (`Node3D`) | Audio espacial 3D controlado por las señales del personaje |
| `hand_sway.gd` | `HandSway` (`Node`) | Oscilación de zancada e inercia por resorte para objetos sostenidos |
| `character_hover.gd` | `CharacterHover` (`Node3D`) | Flotado visual sobre el suelo, planeo suave sobre escaleras, balanceo, inclinación, supresión de pasos y sobrescritura de caída opcional |
| `damped_spring.gd` | `DampedSpring` (`RefCounted`) | Resorte amortiguado escalar con subpasos |
| `character_monitor.gd` | `CharacterMonitor` (`Label`) | Panel de texto en vivo para consultas de estado e historial de eventos; sin `character` asignado observa a su personaje padre. `character` puede cambiar durante el juego, y se admiten réplicas de red |
| `character_appearance.gd` | `CharacterAppearance` (`Node`) | Intercambiador de modelo en tiempo de ejecución |
| `stamina_bar.gd`, `stamina_bar.tscn` | `StaminaBar` (`ProgressBar`) | Barra del HUD controlada por las señales de `Stamina` |

Independiente: no requiere ningún otro addon; asigna a `GroundCharacter.drive` cualquier nodo que implemente
`CharacterDrive`. Para navegación por clic, combínalo con `addons/iso_orbit/click_to_move/` y
`addons/iso_orbit/adapter_click_to_move_to_ground_character/` (`NavigationMoverDrive`); consulta las [instrucciones de
movimiento por clic](../../../docs/es/integration.md#movimiento-por-clic-con-el-cuerpo-listo-para-usar).

## Configuración

1. Copia esta carpeta en `res://addons/iso_orbit/ground_character/` (más `click_to_move/` y
   `adapter_click_to_move_to_ground_character/` si usas movimiento por navegación).
2. Ensambla la jerarquía del personaje:

   ```
   Player               CharacterBody3D con ground_character.gd
   ├── CollisionShape3D
   ├── Visual           Node3D con un modelo mirando hacia −Z
   ├── NavigationMover  de click_to_move
   ├── Drive            NavigationMoverDrive de adapter_click_to_move_to_ground_character
   ├── LedgeGuard       opcional
   └── Stamina          opcional
   ```

   En el **Inspector** (Inspector), asigna `NavigationMover` a `Drive.mover`, y asigna `drive`, `visual`, `ledge_guard`
   y `stamina` en `Player`. La demo activa `floor_constant_speed` (el personaje conserva su velocidad en rampas) y
   coloca los personajes en la capa de física 2 colisionando con las capas 1, 2 y 4 (el nivel, otros personajes, muros
   invisibles). `get_ground_height()` y, con `floor_mask` en su valor por defecto `0`, `LedgeGuard` buscan con la
   máscara de colisión del cuerpo, así que otros personajes cuentan como suelo pisable; establece
   `LedgeGuard.floor_mask` en las capas 1 y 4 para excluirlos. La protección nunca cuenta como suelo una superficie más
   empinada que `floor_max_angle` del cuerpo. Iguala **Agents → Max Climb** de `NavigationMesh` a `max_step_height`
   (0.3 m) y prueba la ruta horneada con el colisionador real, mantén `LedgeGuard.max_drop >= max_step_height` y mantén
   `floor_snap_length < max_step_height` si quieres `stair_taken` al bajar escalones. El cuerpo puede estar girado en
   el nivel: el personaje gira solo `Visual`, relativo al cuerpo, empieza mirando a lo largo de −Z del cuerpo, y
   `teleport(position, facing)` lo gira después.
3. Para esprint y salto por teclado, añade un `Node` con `character_action_input.gd`, asigna `character` y añade
   `sprint` (Shift) y `jump` (Space) en **Project → Project Settings → Input Map** (Proyecto → Configuración del
   Proyecto → Mapa de Entrada) (las acciones ausentes registran un error al iniciar y permanecen inactivas).
4. Auxiliares opcionales: `CharacterSounds` con hijos `AudioStreamPlayer3D`, `HandSway` enlazado a `character` y un
   nodo de mano, `CharacterAppearance` con `slot` y `models`, y `CharacterMonitor` dentro de un `CanvasLayer`.
5. Para flotado visual, inserta un `Node3D` con `character_hover.gd` entre `Visual` y `Model` (`Visual/Hover/Model`) y
   apunta `CharacterAppearance.slot` a `Hover`. Flotar mueve solo el modelo visual, suprime los pasos por defecto y
   aplica opcionalmente un `FallSettings` más lento.
6. Opcionalmente asigna un recurso `FallSettings` a `GroundCharacter.fall` para personalizar la gravedad y velocidad
   base de caída.

Los errores de configuración imprimen advertencias al iniciar (y la falta de `drive` muestra una advertencia en vivo en
el panel **Scene** (Escena)). El `gdscript/player/player.tscn` de la demo tiene una cápsula de 1.8 m,
`floor_constant_speed` activado, una protección de bordes, resistencia y un flotado que empieza desactivado con un
`FallSettings` de flotación más lento; el `settings_applier.gd` de la demo aplica la configuración guardada sobre
algunos de estos valores al iniciar y en cada cambio. Consulta `docs/es/integration.md` para copiar el héroe montado y
`docs/es/systems/characters.md` para sustituir modelos.

La IA puede controlar el mismo cuerpo directamente mediante `NavigationMover.move_to()`, `GroundCharacter.jump()` y
`sprint_requested`.

Para repeticiones o red, pon `simulation_mode = SimulationMode.MANUAL` y avanza los ticks con `simulate(delta)`; usa
`create_state()`, `capture_state()`, `restore_state()`, `command_given` y `apply_command()` para reversiones
deterministas (incluido el estado de `LedgeGuard` seguro para repeticiones). Un estado restaurado también recupera el
orden relativo en que se establecieron las sobrescrituras de caída activas (`set_fall_override()`), de modo que las de
igual prioridad conservan su orden; ese orden solo va en los bytes `FULL`, una corrección del propietario conserva el
orden propio del par que la recibe, y una instantánea ni mantiene viva una fuente ni recupera una liberada o
eliminada. Pon `simulation_mode = SimulationMode.REPLICA` y llama a `show_state()` para réplicas de red: informan de
pasos, saltos y aterrizajes igual que un personaje simulado, y los componentes visuales y de audio consultan
`is_on_ground()`, `get_ground_normal()` y `get_ground_angle()` para comportarse igual en réplicas.

Una orden fija lo que el personaje pretende hacer (saltar en cuanto pueda, un destino, una dirección, una orientación,
una parada), así que una orden dada dos veces en un tick lleva al personaje igual que una dada una sola vez. Un par de
red que corrige el personaje de su jugador depende de esto: restaura un estado anterior, repite los ticks desde
entonces y vuelve a dar encima las órdenes del tick actual. Las fuentes de movimiento personalizadas y las
implementaciones personalizadas de `CharacterTickComponent` deben mantener dos invariantes: todo campo mutado por tick
pertenece al estado, y volver a aplicar la misma orden dentro de un tick es idempotente.

En `GodotPhysics3D`, la gravedad de un cuerpo vale cero hasta su primer paso de física después de entrar en su
espacio; Jolt Physics la conoce enseguida. Un cuerpo avanzado externamente antes de ese paso, como el personaje de un
jugador que un par de red empieza a predecir en el fotograma en que entra en el árbol, usa hasta entonces la gravedad
propia del espacio, la misma que le da Jolt Physics; las gravedades de área se aplican desde su primer paso.
Esto sortea un comportamiento de Godot 4.7.2 y se vuelve a comprobar con cada actualización del motor.

## Ejemplo y pruebas

Con `Player`, `NavigationMover` y `NavigationMoverDrive` conectados:

```gdscript
mover.move_to(Vector3(0, 0, -8))
character.sprint_requested = true
character.jump()
```

En el repositorio de la demo, ejecuta `tests/run_checks.gd -- movement character_actions character_state replay drive`
(comando en `docs/es/testing.md`). Estas suites verifican locomoción, salto/resistencia, superficies y normales del
suelo, señales de restricción y seguridad en repeticiones de `LedgeGuard`, cambio de `CharacterMonitor` en ejecución,
escaleras, teletransportes, `CharacterDrive`, repeticiones deterministas, órdenes dadas dos veces y un cuerpo recién
llegado al mundo que ejecuta su primer tick de inmediato, tanto en Jolt Physics como en `GodotPhysics3D`.

`GroundCharacter` requiere `up_direction = Vector3.UP` y un `drive` asignado antes de entrar al árbol. La navegación y
la entrada son paquetes aparte; los sonidos y las escenas de modelos pertenecen al juego. Los pares que intercambian
instantáneas `CharacterState` deben registrar los componentes de tick en el mismo orden.

## Documentación

En el repositorio de la demo: `docs/es/integration.md`, `docs/es/systems/locomotion.md`, `docs/es/systems/input.md`
(`CharacterActionInput`), `docs/es/systems/audio.md`, `docs/es/systems/characters.md` y `docs/es/systems/levels.md`.

---

*Esta página corresponde a Iso & Orbit 2.0.1.*
