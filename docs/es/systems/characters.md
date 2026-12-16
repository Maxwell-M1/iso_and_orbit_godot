<!-- translation of docs/en/systems/characters.md @ b166a9a58d2d -->
# Personajes

[← Índice de documentación](../index.md)

> Esta es una traducción del [original en inglés](../../en/systems/characters.md).
> Si hay diferencias, la versión en inglés es la correcta.

Los modelos de personajes se ensamblan a partir de mallas primitivas (cápsulas, cilindros, esferas, prismas) mediante
un script y se mantienen separados de la lógica de juego en `shared/characters/`. Cualquier modelo puede servir como
héroe del jugador o como NPC de un nivel. Para copiar el héroe jugable montado a otro proyecto, sigue
[Transferir el héroe de la demo](../integration.md#transferir-el-héroe-de-la-demo-a-tu-proyecto); para preajustes de
movimiento y cámara, consulta [Configuraciones](../configurations.md).

## Modelos y equipamiento

| Modelo (`shared/characters/models/`) | Apariencia | Equipamiento |
|---|---|---|
| `knight.tscn` | Caballero: armadura de placas, yelmo cilíndrico con visor en T y cresta roja, sobrevesta roja con cruz, hombreras | Espada, escudo redondo con cruz |
| `ranger.tscn` | Explorador: capucha verde con cola, ojos pálidos en sombra, carcaj de flechas a la espalda | Arco |
| `mage.tscn` | Mago: túnica púrpura acampanada con ribete dorado, sombrero puntiagudo doblado, barba blanca | Orbe flotante brillante con anillos, libro de hechizos |
| `dwarf.tscn` | Enano: bajo y ancho, barba roja con cuenta, nariz, casco con cuernos | Hacha a dos manos |
| `rogue.tscn` | Pícaro: capucha oscura, ojos amarillos, máscara roja, capa de tres paneles, bolsa en el cinturón | Dos dagas (la izquierda en agarre inverso) |

Convenciones compartidas por los cinco modelos independientes anteriores:

- El modelo mira hacia −Z con los pies en `(0, 0, 0)` local.
- Las manos son nodos `Node3D` vacíos llamados `RightHand` y `LeftHand`. Instancia un arma u objeto de `equipment/`
  (bastón, espada, escudo, arco, hacha, daga, libro, orbe) como hijo de un nodo de mano; el origen de la escena de
  equipamiento es el punto de agarre. Cambia armas sustituyendo el hijo del nodo de mano en el editor o en ejecución;
  rota el hijo para ajustar la inclinación del arma.
- Los materiales de equipamiento compartidos (acero, latón, cuero, hueso, gemas y ojos brillantes) viven en
  `shared/characters/materials/`; los materiales con shader específicos de cada aspecto viven en
  `shared/characters/materials/looks/`. Los colores del cuerpo y la ropa provienen de esos shaders y no de materiales
  compartidos del mundo.

## Aspectos del héroe

El héroe jugable viste uno de diez aspectos de mago (el aspecto 8, Nigromante, por defecto), situado en
`Hero/Character/Visual/Hover/Model` para rotar con `Visual` y flotar con `Hover`. Los diez aspectos caben en la cápsula
de colisión del jugador, proporcionan `EyeRight` y `EyeLeft`, y llevan un bastón bajo `RightHand`.

| # | Aspecto | Rasgos destacados |
|---|---|---|
| 1 | Mago de tormenta | Túnica pizarra con relámpagos y borde brillante, nubes tormentosas en hombros, cresta de capucha y ojos chispeantes, bastón de rayo esférico |
| 2 | Cronomante | Túnica turquesa y bronce, esfera de reloj en el pecho, halo de reloj, engranajes flotantes, gafas de latón con lentes ámbar, bastón de reloj de arena |
| 3 | Místico encapuchado | Capucha y capa profundas; sin rostro salvo dos ojos ámbar brillantes en la sombra |
| 4 | Astrólogo | Túnica estrellada azul noche, sombrero lunar, ojos grandes mirando hacia arriba, bastón de estrella anillada |
| 5 | Piromante | Túnica escarlata con llamas en borde, hombros y corona, ojos ígneos, bastón de fuego |
| 6 | Criomante | Túnica blanca con borde de piel, corona de hielo y cristales en los hombros, ojos azul brillante, bastón de cristal |
| 7 | Druida | Túnica marrón, capa de hojas, astas ramificadas, ojos ámbar de pupila rasgada, bastón nudoso con semilla |
| 8 | Nigromante | Túnica negra y violeta desgarrada, cuello en abanico, luces verdes en las cuencas oculares, calavera en el hombro y en el bastón |
| 9 | Archimago | Túnicas blancas y doradas, barba, sombrero alto zafiro, ojos zafiro con monóculo, anillo rúnico en la cintura |
| 10 | Mago de batalla | Túnica corta, hombreras de placas, capa, pociones en el cinturón, libro en la cadera, ojos dorados bajo cejas severas, bastón lanza |

Los modelos viven en `shared/characters/models/mage_options/` y sus bastones en
`shared/characters/equipment/staff*.tscn`. `RightHand` está a 0.52 m del eje del cuerpo para que los bastones libren
las túnicas (0.55 m en el Archimago, 0.49 m en el Mago de batalla). Los aspectos del héroe solo tienen `RightHand`; el
libro del Mago de batalla va acoplado a `LeftHip`.

En el nivel inicial (`shared/world/levels/world/world.tscn`), los diez aspectos se encuentran en una fila numerada al
sur del muro sur (al este del paso), mirando al sur con un pasillo despejado delante.

## CharacterAppearance

Cambia el modelo del héroe en tiempo de ejecución (**Configuración (F10) → Personaje → Aspecto del héroe**).
`set_look(number)` libera el modelo actual, instancia el nuevo con el mismo `model_name`, reinicia su interpolación de
física (evitando un deslizamiento de un fotograma desde el origen del mundo) y pasa el `RightHand` del nuevo modelo a
`HandSway`. `OccludedSilhouette` detecta las mallas nuevas automáticamente.

| Propiedad | Por defecto | Significado |
|---|---|---|
| `slot` | — | Nodo contenedor que aloja el modelo (`Visual/Hover` en el jugador, bajo el nodo `Visual` rotado por `GroundCharacter`) |
| `model_name` | `Model` | Nombre de nodo asignado al modelo instanciado dentro de `slot` |
| `models` | — | Arreglo de modelos `PackedScene` seleccionables; los números de aspecto son índices en base 1 de esta lista |
| `hand_sway` | — | `HandSway` opcional reorientado a la mano del nuevo modelo al cambiar |
| `hand_path` | `RightHand` | Ruta relativa dentro de la escena del modelo hacia el nodo de mano del objeto sostenido |

`get_look()` devuelve el índice activo en base 1 (`0` si el modelo actual no está en `models`), y `get_model()`
devuelve el nodo del modelo activo o `null`. Señal: `look_changed(model)`. La propiedad `look` envuelve `get_look()` y
`set_look()`, permitiendo que sistemas de guardado o esquemas de red vinculen la apariencia mediante una ruta de
propiedad.

### Usar tu propio modelo con el héroe jugable

1. Abre tu copia de `gdscript/player/player.tscn` (o sustituye la instancia `Character` dentro de `playable_hero.tscn`
   conservando las rutas de nodos o reasignando las referencias exportadas de `PlayableHero`). Sustituye
   `Visual/Hover/Model` por la escena de tu modelo y llama `Model` a su raíz. Coloca sus pies en `(0, 0, 0)` local y
   orienta su frente hacia −Z dentro de la propia escena del modelo, dejando libre `Visual` para que `GroundCharacter`
   lo rote. Redimensiona el `CollisionShape3D` del cuerpo y reprocesa la malla de navegación si tu personaje requiere
   otro margen (consulta [Capas de física y navegación](world-and-navigation.md#capas-de-física-y-navegación)).
2. Para admitir aspectos intercambiables, rellena `Appearance.models` en el **Inspector** (Inspector) (números de
   aspecto en base 1) y dota a cada modelo de un nodo de mano en `Appearance.hand_path` (`RightHand` por defecto). Sin
   objeto en mano, elimina `RightHandSway` y vacía `Appearance.hand_sway`. `CharacterAppearance.set_look()` reorienta
   `HandSway` y `OccludedSilhouette` automáticamente.
3. Para un único modelo estático, elimina `Appearance` y vacía `PlayableHero.appearance` (además de `RightHandSway` si
   no se usa). Si conservas `Appearance` dentro de la demo completa, sustituye también `Appearance.models`; de lo
   contrario, `SettingsApplier` llamará a `set_look()` con el índice guardado al iniciar y volverá a un aspecto de
   mago.

Asegúrate de que tu modelo quepa en la cápsula de colisión y bajo los techos del nivel. Cuando `CharacterHover.enabled`
es `true`, el modelo visual se eleva sobre el cuerpo sin elevar su colisionador, así que deja margen extra de techo o
mantén `Hover.enabled` desactivado. `Silhouette.target` y `CameraArm.fade_target` ya apuntan a `Visual`, por lo que los
modelos de reemplazo bajo `Visual` quedan incluidos automáticamente.

## HandSway: un bastón en la mano, no pegado al costado

`HandSway` (`RightHandSway` en el jugador) desplaza e inclina el nodo de mano del modelo respecto a su transformación
en reposo:

- **Oscilación de zancada:** Guiada por `GroundCharacter.get_step_phase()` en sincronía con las pisadas. En cada paso,
  la mano alcanza un extremo alterno adelante/atrás (±7 cm) y desciende 2.5 cm; a mitad entre pasos cruza el centro. La
  inclinación del objeto va ligeramente rezagada (±7°). La amplitud escala con la velocidad, crece 1.5× al esprintar y
  vuelve suavemente al reposo al detenerse, en el aire o cuando no se cuentan pasos (`is_counting_steps()` es `false`).
- **Inclinación hacia adelante al correr:** Inclina el objeto 6° hacia adelante a velocidad de carrera.
- **Inercia de resorte:** Un `DampedSpring` (1.8 Hz, amortiguación 0.45) lee `GroundCharacter.get_local_acceleration()`
  para que la punta del objeto se rezague al acelerar, se incline adelante al frenar y se abra hacia afuera en giros
  sin sacudidas de escaleras. Tocar el suelo (`touched_floor`, incluidos aterrizajes suaves) hunde la mano de forma
  proporcional a la velocidad de caída; saltar la hunde ligeramente. Un `tilt_per_acceleration` positivo (0.45°) se
  rezaga tras la aceleración; uno negativo se inclina hacia ella.

`HandSway` se ejecuta en el tick de física después de `GroundCharacter`, de modo que la interpolación de física lo
suaviza igual que al cuerpo. La fase de paso se mantiene continua entre paradas: reanudar tras parar a mitad de paso
dispara el siguiente paso en `first_step_distance` sin salto de fase. Añade nodos `HandSway` extra para una segunda
mano o para NPCs. Las propiedades de ajuste están en **Inspector** (Inspector) → **Swing** e **Inertia**. Como
`HandSway` lee consultas públicas de `GroundCharacter`, funciona igual en réplicas de red (consulta
[Control externo y repeticiones](locomotion.md#control-externo-y-repeticiones)).

## CharacterHover: flotar sobre el suelo

`CharacterHover` hace flotar el modelo visual de un `GroundCharacter` a `height` sobre el suelo, deslizándose con
suavidad sobre escaleras, oscilando suavemente, inclinándose hacia el movimiento y la aceleración, y hundiéndose al
tocar el suelo. Solo se mueve el modelo visual: el cuerpo de colisión sigue subiendo pendientes y escaleras, saltando,
obedeciendo a `LedgeGuard` y guiando la cámara como siempre. Un recurso `FallSettings` opcional sobrescribe la
velocidad descendente de caída (usado en la demo para un descenso flotante lento). Actívalo en la demo en
**Configuración (F10) → Personaje → Flotar sobre el suelo**.

Coloca `CharacterHover` entre `Visual` y `Model`:

```
Player (GroundCharacter)   Hero/Character en la demo
└── Visual                 rotado por GroundCharacter hacia la orientación del movimiento
    └── Hover              CharacterHover: se eleva, oscila y se inclina
        └── Model          aspecto activo; CharacterAppearance.slot apunta a Visual/Hover
```

Como `GroundCharacter` escribe solo la rotación de `Visual` y `CharacterHover` escribe solo su propia transformación,
ambos nunca compiten. Los modelos colocados en `CharacterAppearance.slot` (`Visual/Hover`) son recogidos
automáticamente por `OccludedSilhouette` y `CameraArm.fade_target`. La inclinación del modelo se calcula en los ejes
locales de `Visual`, así que rotar `Hover` para un modelo con otra orientación sigue inclinando con precisión a lo
largo del desplazamiento.

### Pasos

Mientras flota, `CharacterHover` suprime los pasos mediante `GroundCharacter.set_steps_suppressed(self, true)`
—silenciando `stepped`, el audio de pasos y la oscilación de zancada del bastón— y libera la supresión una vez
asentado de nuevo en el suelo. Nunca muta `steps_enabled`, por lo que interruptores de juego y varios componentes
supresores conviven; salir del árbol libera la supresión y volver a entrar la reaplica. Activa
`steps_while_floating` para criaturas que se impulsan rítmicamente del suelo al flotar. Consulta
`GroundCharacter.is_counting_steps()` para saber si los pasos están activos actualmente.

### La caída

Cuando `fall` (`FallSettings`; consulta [Locomoción: La caída](locomotion.md#la-caída)) está asignado, `CharacterHover`
registra una sobrescritura de caída de prioridad `0` (`GroundCharacter.set_fall_override(self, fall)`) desde el inicio
del ascenso hasta que el modelo se asienta abajo. El ascenso del salto no cambia; la aceleración descendente se frena y
se limita a `fall.max_speed`. Activar el flotado a mitad de caída frena el exceso de velocidad descendente en
`braking_time`; desactivarlo mantiene el descenso lento hasta que el modelo se asienta y luego restaura la gravedad
normal. Salir del árbol libera la sobrescritura, y dejar `fall` vacío conserva la gravedad normal. `CharacterHover`
vuelve a registrar su sobrescritura al inicio de cada ascenso, así que entonces es la más reciente de las caídas de
prioridad `0` y gana los empates entre ellas; cualquier sobrescritura de juego registrada con prioridad `1` o mayor
prevalece sobre ella. Reasignar `fall` mientras flota actualiza la sobrescritura activa en el sitio.

La demo asigna `gdscript/player/player_floating_fall.tres` (`gravity_scale = 0.5` frente a `3` del cuerpo, `max_speed =
2 m/s`). Desde la cúspide de un salto de 1 m, el héroe flotante desciende en 0.68 s en lugar de 0.25 s y toca el suelo
a 2 m/s —por debajo de `landing_min_speed` (2.5 m/s)—, produciendo un `touched_floor` suave sin `landed` ni audio de
aterrizaje.

### Cómo sigue el suelo

En el suelo, `CharacterHover` planea hacia una altura de suelo anticipada con constante de tiempo `glide_time`. Como la
distancia de anticipación iguala el retraso de suavizado, las rampas tienen retraso cero y las escaleras trazan una
diagonal suave sin hundirse entre peldaños (aproximadamente medio escalón más bajo sobre cada borde que `height`
estático).

Los sondeos anticipados avanzan en incrementos ≤ 0.15 m hasta 0.9 m por delante; cada tramo permite que la altura del
suelo varíe como máximo `max_step_height` o la pendiente transitable máxima, y los rayos que empiezan dentro de
geometría fallan, deteniendo el barrido en paredes, vallas, huecos y bordes protegidos. En las transiciones de rampa,
el planeo redondea suavemente las esquinas (~0.05 m de descenso en las curvas de rampa de 15° de la demo).

En el aire y en el tick de aterrizaje, el modelo sigue al cuerpo 1 a 1 para que arcos de salto y caídas coincidan
exactamente con la física; el desfase residual de planeo decae durante `glide_time`.

Presupuesto de rayos: hasta 7 rayos por tick de física al flotar y correr, 1 estando quieto y 0 en el aire o
desactivado. `GroundCharacter.teleport()` ajusta el flotado de inmediato (completando cualquier ascenso en curso) sin
importar la interpolación de física; llama a `snap()` para hacer lo mismo manualmente. `reset_physics_interpolation()`
o un salto horizontal de más de 1 m en un solo tick también ajustan la altura al instante dejando continuar un ascenso
activo.

### El balanceo

El balanceo vertical corre por tiempo transcurrido (`bob_period = 2.4 s`, `bob_height = 4 cm` en reposo) y se mezcla
suavemente con la velocidad: a velocidad base de carrera funciona `run_bob_rate` (1.5×) más rápido con amplitud
`run_bob_scale` (0.5×) para un flotado más sereno y ágil. La fase se integra de forma continua para que los cambios de
velocidad nunca produzcan saltos en el modelo, y `random_bob_phase` desincroniza varios personajes flotantes. El
balanceo se acota a `height` para que el modelo nunca se hunda en el suelo.

### Inclinación e inercia

- **Inclinación de movimiento:** Inclina `run_lean` (8°) en el sentido del avance horizontal a velocidad base de
  carrera (adelante, lateral o atrás), escalando hasta `max_lean_scale` (1.5×) al esprintar.
- **Inercia de aceleración:** Aplica `tilt_per_acceleration` por cada 1 m/s² de
  `GroundCharacter.get_local_acceleration()`, acotado a `max_inertia_tilt` (15°). Usa la misma convención de signo que
  `HandSway`: positivo se rezaga tras la aceleración; negativo (−0.25° por defecto) se inclina hacia la aceleración
  como una nave flotante.
- Tanto la inclinación del modelo como la inercia se filtran mediante `DampedSpring` (`spring_frequency = 1.5 Hz`,
  `spring_damping = 0.5`) pivotando sobre `tilt_pivot_height` (0.9 m sobre los pies, cerca de la cintura) para que los
  pies no oscilen demasiado.
- **Hundimiento al tocar el suelo y al saltar:** `touched_floor` empuja el modelo hacia abajo según `landing_kick` por
  cada 1 m/s de velocidad de caída, y `jumped` aplica `jump_kick`, volviendo por resorte. El hundimiento se acota a
  `max_drop` (0.15 m) y a la altura actual de flotado (el `landing_kick = 0.2` de la demo hunde ~2 cm en un toque a
  2 m/s).

### Activarlo y desactivarlo

Activar `enabled` eleva el modelo suavemente hasta `height` en `rise_time` (0.5 s); desactivarlo lo desciende en el
mismo tiempo y restaura los pasos al tocar el suelo. Balanceo, inclinación y hundimiento escalan con el progreso del
ascenso. Establecer `enabled` antes del primer tick de física (en la escena o mediante los ajustes iniciales) arranca
totalmente flotando sin animación de ascenso.

`floating_changed(floating)` se emite al inicio del ascenso (`true`) y una vez asentado por completo (`false`).
`is_floating()` informa del estado actual y `get_hover_height()` devuelve el desplazamiento vertical actual del modelo
sobre los pies del cuerpo.

El progreso de ascenso/descenso —y la supresión de pasos y sobrescritura de caída que alterna— se registran como un
`CharacterTickComponent` (`GroundCharacter.add_tick_component()`; consulta
[Control externo y repeticiones](locomotion.md#control-externo-y-repeticiones)), de modo que avanzan de forma
determinista en repeticiones de reversión y réplicas de red y se serializan dentro de `CharacterState`. El planeo
visual, el balanceo y la inclinación por resorte corren en el tick de física posterior al cuerpo.

### Propiedades

| Grupo | Propiedad | Por defecto | Significado |
|---|---|---|---|
| | `character` | — | `GroundCharacter` objetivo (ancestro más cercano si está vacío) |
| | `enabled` | `true` (`false` en `player.tscn`) | Activa el flotado |
| | `height` | 0.35 m | Altura de flotado de los pies del modelo sobre el suelo |
| | `rise_time` | 0.5 s | Duración del ascenso y descenso (`0` es instantáneo) |
| | `steps_while_floating` | `false` | Seguir contando pasos mientras flota |
| | `fall` | — (`player_floating_fall.tres` en la demo) | Sobrescritura `FallSettings` opcional mientras flota |
| **Glide** | `glide_time` | 0.3 s | Tiempo para cubrir el 95% de un cambio de altura del suelo (`0` sigue cada escalón directamente) |
| **Sway** | `bob_height` | 0.04 m | Amplitud del balanceo vertical estando quieto |
| **Sway** | `bob_period` | 2.4 s | Duración de un ciclo completo de balanceo estando quieto (mínimo 0.5 s) |
| **Sway** | `run_bob_scale` | `0.5` | Escala de amplitud del balanceo a velocidad de carrera |
| **Sway** | `run_bob_rate` | `1.5` | Multiplicador de frecuencia del balanceo a velocidad de carrera |
| **Sway** | `random_bob_phase` | `true` | Aleatoriza la fase inicial del balanceo |
| **Tilt** | `run_lean` | 8° | Ángulo de inclinación del modelo hacia el avance a velocidad de carrera |
| **Tilt** | `max_lean_scale` | `1.5` | Multiplicador máximo de inclinación al esprintar |
| **Tilt** | `tilt_pivot_height` | 0.9 m | Altura del pivote sobre los pies para la inclinación |
| **Inertia** | `tilt_per_acceleration` | −0.25° por m/s² | Positivo se rezaga; negativo se inclina hacia la aceleración |
| **Inertia** | `max_inertia_tilt` | 15° | Inclinación máxima debida a la aceleración |
| **Inertia** | `landing_kick` | `0.05` (`0.2` en la demo) | Impulso descendente por cada 1 m/s de caída en `touched_floor` |
| **Inertia** | `jump_kick` | 0.3 m/s | Impulso descendente al despegar un salto |
| **Inertia** | `max_drop` | 0.15 m | Hundimiento máximo (también acotado por la altura actual de flotado) |
| **Inertia** | `spring_frequency`, `spring_damping` | 1.5 Hz, `0.5` | Ajuste de `DampedSpring` para inclinación y hundimiento |

### Qué conviene saber

- Como el modelo flota `height` por encima del cuerpo mientras `OrbitCameraRig.focus_height` y
  `CameraArm.occlusion_points` miden desde el origen del cuerpo, súbelos si configuras un flotado alto.
- Los techos bajos pueden atravesar un modelo flotante porque la cápsula de colisión no sube con el visual.
- `CharacterHover` suaviza escaleras solo para el modelo; usa `OrbitCameraRig.height_follow_time` (0.15 s en la demo)
  para suavizar la cámara.
- Si `fall.max_speed < GroundCharacter.landing_min_speed`, los saltos flotando emiten `touched_floor` sin `landed`.
  Sube `fall.max_speed` o baja `landing_min_speed` si quieres sonidos de aterrizaje al flotar.
- Arriba debe ser +Y (`Vector3.UP`), igual que en `GroundCharacter`.
- Cuando `Engine.time_scale` es `0`, tanto `CharacterHover` como `HandSway` mantienen sus poses (consulta
  [GroundCharacter](locomotion.md#groundcharacter)).
- Las réplicas de red flotan igual que los personajes simulados porque `CharacterHover` lee
  `GroundCharacter.is_on_ground()` y se ajusta al instante en teletransportes de réplica; las repeticiones de reversión
  avanzan el progreso de ascenso al paso de los ticks de física.
- Las configuraciones inválidas imprimen advertencias al iniciar (flotado fuera de `Visual`, modelo ausente, flotado
  duplicado en un personaje o `CharacterAppearance.slot` sin apuntar al nodo flotante).
- `DampedSpring` (compartido por `CharacterHover` y `HandSway`) expone `update(target, frequency, damping, delta)`,
  `value`, `speed`, `keep_within(limit)` y `reset()`, subdividiendo automáticamente pasos en resortes rígidos para
  mantener estabilidad.

### Comportamiento medido

Verificado en `tests/character_state_checks.gd` con los valores por defecto de la demo a 60 ticks de física por segundo
(balanceo desactivado en las mediciones de trayectoria):

- Quieto: 0.31–0.39 m sobre los pies (0.35 m de altura ± 4 cm de balanceo).
- Escaleras al este de la plataforma: ≤ 0.031 m de cambio vertical por tick (frente a 0.100 m subiendo y 0.138 m
  bajando del cuerpo), monótono a lo largo del avance, manteniendo ≥ 0.17 m de margen sobre los peldaños.
- Por la rampa: 0.347–0.350 m sobre el suelo con retraso cero; desciende a ~0.30 m en las curvas.
- Salto sin impulsos: mantiene la altura dentro de 0.6 mm en el aire y al aterrizar; con impulsos, se hunde 0.021 m en
  un toque a 2 m/s.
- Caída más lenta: un salto de 1 m alcanza 1.000 m y toca el suelo a 2.00 m/s sin `landed`. Activado a mitad de caída a
  6.4 m/s, frena hasta 2.2 m/s en 0.3 s (≤ 0.67 m/s por tick); desactivado a mitad de caída, mantiene 2 m/s durante 30
  ticks de asentamiento antes de retomar la gravedad de 29.4 m/s².
- En un borde protegido de plataforma, frente a un bloque de 0.4 m y ante una terraza amurallada: cero hundimientos o
  elevaciones espurios.
- Alternado en plena carrera: ≤ 0.018 m por tick; se asienta en 31 ticks (`rise_time = 0.5 s`) y restaura los pasos.
  Guardado activo al iniciar, el héroe flota desde el fotograma 1.

## OccludedSilhouette: una sola forma, el arma contorneada, un borde

Cuando muros, montañas, casas o árboles ocultan al héroe, `OccludedSilhouette` dibuja una silueta azul claro plana con
el equipamiento sostenido contorneado encima y un borde exterior brillante alrededor de toda la figura.

`OccludedSilhouette` (`Silhouette` en `player.tscn`) asigna `material_overlay` a cada malla bajo `target` —incluidas
mallas añadidas después mediante `SceneTree.node_added` (como aspectos o armas intercambiados)— sin modificar los
materiales base del modelo, de modo que el mismo modelo colocado en otro punto del nivel no muestra silueta. Las
mallas del cuerpo y las mallas bajo `gear_nodes` (`RightHand`, `LeftHand`) reciben cadenas de pasadas distintas;
actualiza `gear_nodes` para nombres de mano personalizados (los nodos sin coincidencia usan la cadena del cuerpo).
Cualquier `material_overlay` previo en esas mallas se sustituye.

Un búfer de esténcil garantiza que cada píxel de pantalla se sombree una sola vez: cada pasada dibuja solo donde el
valor de esténcil es menor que el suyo y escribe de inmediato su propio valor
(`stencil_mode read, write, compare_greater, N`). Los shaders y materiales viven en
`addons/iso_orbit/occluded_silhouette/`:

| Pasada | `render_priority` | Esténcil | Propósito |
|---|---|---|---|
| `silhouette_mask` | `1` | escribe `4` | Pasada invisible con prueba de profundidad que marca los píxeles visibles del personaje para que las pasadas de silueta los omitan |
| `silhouette_body` | `2` | `< 2` → `2` | Relleno plano del cuerpo que funde partes superpuestas en una sola forma limpia |
| `silhouette_gear` | `3` | `< 3` → `3` | Relleno más claro para el equipamiento sostenido dibujado sobre el cuerpo con su propio contorno |
| `silhouette_outline` | `4` | `< 1` → `1` | Borde exterior inflado según las normales de vértice un 0.4% de la altura de pantalla, dibujado solo fuera de toda la silueta |

Las pasadas solo se renderizan cuando un oclusor queda al menos 30 cm más cerca que el fragmento (la linealización de
profundidad vive en `silhouette_common.gdshaderinc`). Como los objetos transparentes se ordenan primero por
`render_priority`, cada pasada se ejecuta en todas las mallas antes de empezar la siguiente. Para cambiar el margen de
30 cm, edita `min_gap` a la vez en los materiales de cuerpo, equipamiento y borde antes de iniciar la escena
(`OccludedSilhouette` construye sus cadenas en `_ready()`).

`outline_enabled` (**Configuración (F10) → Pantalla → Contorno de silueta tras obstáculos**) alterna la pasada final de
borde. El grosor del borde es `width` en `silhouette_outline.tres`; los colores son `color` en el material de cada
pasada.

Verificado en el renderizador Forward+. En Godot 4.5+, las lecturas de esténcil son experimentales y requieren pasadas
transparentes. En Godot 4.7 (D3D12 y Vulkan), el eje Y de proyección del shader está invertido
(`PROJECTION_MATRIX[1][1] < 0`), por lo que el shader de contorno usa `abs()` al convertir la fracción de pantalla a
metros para impedir que el borde se invierta y desaparezca.

## Editar los modelos

Aunque originalmente se generaron a partir de primitivas mediante un script, los archivos `.tscn` de personajes son
escenas estándar de Godot y pueden editarse directamente en el editor.

---

*Esta página corresponde a Iso & Orbit 2.0.1.*
