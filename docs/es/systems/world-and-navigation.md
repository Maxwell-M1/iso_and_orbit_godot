<!-- translation of docs/en/systems/world-and-navigation.md @ 8498e931380c -->
# Mundo y navegación

[← Índice de documentación](../index.md)

> Esta es una traducción del [original en inglés](../../en/systems/world-and-navigation.md).
> Si hay diferencias, la versión en inglés es la correcta.

La demo comienza en Valle Verde (`shared/world/levels/world/world.tscn`). Un sendero de tierra lleva desde el brasero
inicial hasta el Círculo Antiguo, cuyo hueco entre columnas enmarca la torre de señales en la ladera; la plataforma de
teletransporte de cristal junto al círculo conduce a Isla Solitaria. Consulta
[Los niveles de la demo](levels.md#los-niveles-de-la-demo) para la disposición de viajes entre niveles.

## Capas de física y navegación

Los obstáculos son nodos `StaticBody3D` en la capa de física 1 (`world`), los personajes móviles viven en la capa 2
(`characters`), los bloqueadores exclusivos de cámara en la capa 3 (`camera`), los muros perimetrales invisibles en la
capa 4 (`bounds`) y los volúmenes interactuables clicables en la capa 5 (`interactables`); consulta
[Capas de física](../project-setup.md#capas-de-física). Las mallas de navegación se procesan desde los colisionadores
de la capa 1 (más la capa 4 en Isla Solitaria) con un radio de agente de 0.5 m —más ancho que la cápsula de 0.35 m del
héroe— para que las rutas mantengan buen margen con las esquinas.

| Grupo → propiedad en Inspector | Propiedad de script | Valor en la demo | Motivo |
|---|---|---|---|
| **Agents → Radius** | `agent_radius` | `0.5 m` | Mantiene las rutas alejadas de las esquinas alrededor de la cápsula de 0.35 m |
| **Agents → Height** | `agent_height` | `1.75 m` | Valor preprocesado de la demo; usa al menos la altura total de la cápsula (`1.8 m`) en niveles nuevos con techos |
| **Agents → Max Climb** | `agent_max_climb` | `0.3 m` (12 celdas) | Coincide con `GroundCharacter.max_step_height` |
| **Agents → Max Slope** | `agent_max_slope` | `40°` | Por debajo de `floor_max_angle` (45°), dejando fuera de la malla las paredes empinadas de la montaña |
| **Cells → Cell Height** | `cell_height` | `0.025 m` | Resolución vertical fina para escaleras; debe coincidir con `navigation/3d/default_cell_height` |
| **Cells → Cell Size** | `cell_size` | `0.25 m` | Resolución horizontal de procesado; debe coincidir con `navigation/3d/default_cell_size` |
| **Geometry → Parsed Geometry Type** | `geometry_parsed_geometry_type` | `Static Colliders` | Procesa colisionadores físicos (incluidos muros invisibles sin malla) en lugar de mallas visuales |
| **Geometry → Collision Mask** | `geometry_collision_mask` | Capa 1 (isla: 1 y 4) | Incluye obstáculos del mundo y límites de la isla; excluye personajes móviles |
| **Geometry → Source Geometry Mode** | `geometry_source_geometry_mode` | `Group With Children` (Valle Verde) / `Root Node Children` (isla) | Valle Verde etiqueta `World` en `navigation_mesh_source_group` para incluir también elementos sólidos interactivos fuera de `NavigationRegion3D` |
| **Filters → Walkable Low Height Spans** | `filter_walkable_low_height_spans` | **Off** en la demo | Actívalo (**On** (Activado)) en niveles nuevos con techos para excluir espacios más bajos que **Agents → Height** |

**Mantén la navegación alineada con la física:** Configura **Agents → Max Climb** como máximo igual a
`GroundCharacter.max_step_height` (0.3 m) y **Agents → Max Slope** menos empinado que `CharacterBody3D.floor_max_angle`
(40° frente a 45°), y reprocesa la malla. Como la rasterización por vóxeles redondea la geometría a los límites de
celda, prueba siempre en juego tu escalón subible más alto y tu bordillo prohibido más bajo (la demo verifica escalones
de 0.2 m y rechaza un bloque de 0.4 m). Celdas verticales finas de 0.025 m distinguen con claridad esas diferencias de
altura.

En niveles nuevos con techos, establece **Agents → Height** al menos a la altura completa de la cápsula (1.8 m), activa
**Filters → Walkable Low Height Spans** e incluye los colisionadores de techo en el procesado. Recuerda que
`CharacterHover` eleva el modelo visual por encima de la cápsula, así que comprueba aparte el margen visual de techo.
Si cambias el radio de la cápsula, actualiza **Agents → Radius**, prueba pasillos estrechos y reprocesa la malla.

Mantén siempre sincronizados el mapa de navegación y cada `NavigationMesh` en **Cell Height** (`0.025 m` en **Project →
Project Settings → General → Navigation → 3D → Default Cell Height** (Proyecto → Configuración del Proyecto → General →
Navegación → 3D → Altura de Celda Predeterminada)) y **Cell Size** (`0.25 m`, `default_cell_size`). Consulta la
[documentación de NavigationMesh](https://docs.godotengine.org/en/stable/classes/class_navigationmesh.html) de Godot
para los detalles de voxelización.

Una `NavigationMesh` procesada queda ligeramente por encima del suelo físico; `NavigationMover` sigue los puntos de
ruta en el plano horizontal XZ mientras la física gobierna la altura vertical. Las capas de física filtran las entradas
del procesado, mientras que las capas de navegación de `NavigationRegion3D` y `NavigationMover.navigation_layers`
filtran las consultas de ruta en tiempo de ejecución.

Cuando no existe ruta, `NavigationMover` recurre al movimiento en línea recta; un destino inalcanzable también puede
generar una ruta parcial que se detiene antes del punto pulsado. Antes de tocar ajustes de movimiento, inspecciona la
malla con **Debug → Visible Navigation** (Depurar → Navegación Visible) en la barra de menú del editor y activa
**Configuración (F10) → Interfaz → Línea de ruta del personaje** en juego (consulta
[NavigationMover](locomotion.md#navigationmover)).

## Reprocesar la malla de navegación

Cada nivel guarda su `NavigationMesh` preprocesada directamente dentro de su escena
(`shared/world/levels/world/world.tscn` y `shared/world/levels/island/island.tscn`); el juego no procesa mallas en
tiempo de ejecución. Cada vez que modifiques la geometría del nivel, reprocesa su malla. Valle Verde usa **Group With
Children** (`navigation_mesh_source_group` en `World`) para incluir elementos sólidos fuera de `NavigationRegion3D`;
Isla Solitaria usa **Root Node Children** con las capas 1 y 4.

**Cuándo reprocesar:** Tras añadir, mover, eliminar o redimensionar cualquier colisionador en la capa 1 (`world`)
—rocas, cajas, muros, árboles, instancias de `StaticProp` (incluidos cambios en `dimensions`), NPCs estáticos o
terreno— y en Isla Solitaria tras editar muros de la capa 4 (`bounds`). No hace falta reprocesar por cambios puramente
visuales, bloqueadores de capa 3 (`camera`), personajes móviles de capa 2 ni activadores `Area3D`. Omitir el
reprocesado hace que las rutas atraviesen obstáculos movidos o rodeen espacio vacío.

**Pasos en el editor:**

1. Abre la escena del nivel (`world.tscn` o `island.tscn`).
2. Selecciona `NavigationRegion3D` en el panel **Scene** (Escena).
3. Haz clic en **Bake NavigationMesh** (Procesar NavigationMesh) en la barra de herramientas del visor 3D (en la parte
   superior del editor 3D). Tras un instante, la superposición azul de navegación se actualiza, tallando un margen de
   0.5 m alrededor de los obstáculos y rellenando el espacio liberado.
4. Guarda la escena (Ctrl+S) para escribir la `NavigationMesh` actualizada en el archivo de escena.

Para inspeccionar o editar los ajustes de procesado, selecciona `NavigationRegion3D` en el panel **Scene** (Escena) y
despliega **Inspector** (Inspector) → **NavigationRegion3D → Navigation Mesh**.

Tras reprocesar los niveles de la demo, ejecuta las pruebas headless ([Pruebas](../testing.md)) para verificar que las
rutas siguen pasando. Para inspeccionar la navegación en vivo al ejecutar desde el editor, activa **Debug → Visible
Navigation** (Depurar → Navegación Visible) en el menú superior del editor y **Configuración (F10) → Interfaz → Línea
de ruta del personaje** en juego.

## El nivel

- **Centro (zona de inicio):** Rodeado por un anillo de columnas en ruinas, una trampa de búsqueda de rutas en forma de
  U frente al inicio, un muro largo con un paso, cajas, una arboleda, un laberinto de setos y una plataforma de 1.6 m
  con una rampa al oeste y siete escalones de 0.2 m (huellas de 0.4 m, un solo cuerpo estático) al este. Las pruebas
  automatizadas dependen de estas ubicaciones.
- **Caminos:** Franjas de tierra que van desde la valla sur atravesando el paso del muro hasta el inicio, la entrada
  del sendero de montaña, las ruinas, el campamento, la rampa y la granja. Se dibujan de forma procedimental mediante
  `ROADS` en `shared/world/shaders/terrain.gdshaderinc` (tanto en el suelo como en la hierba de la base de la montaña)
  sin efecto jugable. El inicio del sendero entra desde el oeste; justo al este hay un acantilado vertical de 4 m.
- **Elementos (`shared/world/props/`):** Bosque perimetral y arboleda del noroeste (`trees/`), arbustos, rocas de campo
  (`stones/`), Campamento de Viajeros al este (tienda, hoguera parpadeante, barriles) y Granja del Pozo al suroeste
  (casa y pozo).
- **Montaña:** De 10 m de altura al noreste con un único sendero en espiral hacia la cima.
- **Palanca y brasero:** Prefabricados `StaticProp` separados junto al inicio (`shared/world/levels/world/brazier/`),
  ambos procesados en la navegación. El `Interactable` de la palanca controla el resaltado al pasar el cursor, los
  Clic izq. a distancia y el aviso de acción cercano mientras un colisionador cilíndrico independiente impide subirse a
  la base; accionar la palanca enciende o apaga las llamas y la luz del brasero. La barca visual de Isla Solitaria se
  describe en [Los niveles de la demo](levels.md#los-niveles-de-la-demo).
- **Diez aspectos del héroe:** Situados en una fila numerada junto al muro sur al este del paso (consulta
  [Aspectos del héroe](characters.md#aspectos-del-héroe)).

Cada elemento sólido tiene una raíz `StaticProp`: muévelo desde su raíz y redimensiona modelo y colisión juntos con
`dimensions` (consulta [Objetos sólidos](../editor_authoring.md#objetos-sólidos)). El valle y la isla comparten las
rocas con colisión convexa en `shared/world/props/stones/`. Tras editar instancias en un nivel, reprocesa la
navegación. Como las pruebas de regresión dependen de las posiciones concretas de los obstáculos de la demo, construye
diseños personalizados en un nivel aparte o actualiza las pruebas junto con los cambios de geometría de la demo.

### Lugares y NPCs

Cuatro áreas `PointOfInterest` en Valle Verde disparan un aviso "Lugar descubierto: …" la primera vez que se entra. En
cada punto de referencia hay NPCs estáticos con nombres en `Label3D` sobre la cabeza; el Caballero patrulla desde la
granja.

| Lugar | Ubicación | NPCs |
|---|---|---|
| Cumbre de los Vientos | Cima de la montaña (noreste) | Mago junto a un altar de cristal |
| Campamento de Viajeros | Este (tienda, hoguera, barriles) | Explorador y Enano junto al fuego |
| Granja del Pozo | Suroeste (casa, pozo) | Caballero patrullando por el laberinto de setos y de vuelta |
| Círculo Antiguo | Anillo de columnas en ruinas (noroeste del inicio) | Pícaro junto al altar |

Los NPCs estáticos son cápsulas `StaticBody3D` en la capa 1 bajo `World/NavigationRegion3D/Characters` para que la
navegación los rodee. El Caballero es un `PatrolActor` de capa 2 que recorre `World/Routes/KnightPatrol`
atravesando el laberinto de setos y regresando, con una pausa de 10 s entre vueltas
([PatrolController](locomotion.md#patrolcontroller-recorrer-una-ruta)). Bloquearlo a menos de 1 m por delante detiene
su patrulla y hace que gire suavemente hacia quien le impide el paso; tras 2.5 s dice una línea de subtítulo. En Isla
Solitaria, un Explorador patrulla un recorrido corto cerca de `Arrival`, deteniéndose 1 s en cada punto de paso. Las
zonas activadoras de lugares viven bajo `World/Places` (Cumbre de los Vientos vive dentro de `mountain.tscn`).

**Añadir un lugar:** Añade un `PointOfInterest` (`Area3D` con `collision_mask` que incluya la capa 2, un
`CollisionShape3D` y un `title`) en cualquier nivel. `DiscoveryToast` detecta automáticamente todos los lugares a
través del grupo `points_of_interest` sin conectar señales a mano. Añade `title` a `l10n/ui/*.po` (consulta
[Traducciones](ui.md#traducciones)). Isla Solitaria añade un quinto lugar, Campamento del Ermitaño.

## Superficies

La mayoría de las superficies del mundo usan shaders personalizados en `shared/world/shaders/` combinados con
materiales de paleta compartida en `shared/world/materials/` o materiales locales de escena (las excepciones con
`StandardMaterial3D` simple se listan al final de esta sección). La macroestructura que depende de las dimensiones del
objeto —hiladas de piedra, tablones, entramado de madera, duelas de barril, estrías de columna, caminos de tierra,
estratos de roca— se calcula por shader para que las cajas redimensionadas nunca estiren patrones. El microdetalle de
alta frecuencia (briznas de hierba, piedrecillas, hojas, corteza, veta de piedra) proviene de texturas horneadas sin
costuras.

| Superficie | Shader | Detalles visuales |
|---|---|---|
| Muros, plataforma, rampa, escaleras | `stone_masonry` | Hiladas de piedra desplazadas ajustadas a la altura de la caja, tinte/grano/muescas por bloque, relieve normal, suciedad y musgo en la base |
| Laberinto de setos | `hedge_foliage` | Hojas rotadas en dos capas con huecos interiores profundos y costados irregulares desplazados |
| Cajas, valla | `wood_planks` | Tablones desgastados con anillos, vetas, nudos, juntas, marcos/travesaños/clavos de cajas y postes de valla de 2.5 m |
| Columnas, pozo | `stone_column` | Estrías con mapa normal, tambores de 0.8 m, base lisa, vetas, grietas, liquen y musgo (mampostería circular en el pozo) |
| Rocas, menhires | `rock` | Piedra granulada triplanar (`triplanar.gdshaderinc`) con vetas, grietas, liquen arriba y musgo en la base |
| Paredes de la casa | `timber_plaster` | Yeso con entramado de madera, manchas, grietas finas, vigas y zócalo de piedra |
| Techos de casa y pozo | `thatch` | Capas de paja en hileras con sombras inferiores, tallos en pendiente, cumbrera atada y musgo |
| Tienda, solapa, estandarte | `canvas` | Paños tejidos con costuras, pliegues, parches y borde/emblema del estandarte |
| Barriles | `barrel` | Duelas individuales, aros de hierro oxidado y tapa de tablones |
| Troncos, fustes, asta, velero | `bark` | Corteza surcada con musgo en la base y cara norte; troncos carbonizados humeantes en la hoguera; la madera lisa del velero desactiva el desplazamiento según la posición del nodo (`vary_by_position = false`), así que su patrón se mueve con él |
| Copas de árboles, arbustos | `foliage` | Follaje de dos capas en tres planos con puntas más claras; agujas de pino y tonos otoñales de roble |
| Suelo | `ground_grid` | Hierba multiescala y caminos (ver abajo); `island_ground.tres` desactiva `roads` |
| Montaña | `mountain` | Hierba, sendero de tierra y estratos de roca seleccionados por color de vértice/cara |
| Agua del pozo, lago de la isla | `water` | Ondas suaves (`lake_water.tres` usa azul más claro y `ripple = 0.55` frente a `0.35`) |

Los shaders de mampostería, yeso, tablones y tela leen las semidimensiones de caja desde los vértices de esquina de un
`BoxMesh` sin subdividir (`abs(VERTEX)` pasado en un varying `flat`) para que la interpolación de píxeles nunca parpadee
en los límites de media hilada. Las hiladas laterales llenan la altura de la caja con hiladas enteras, y la hilada
superior de una cara es el borde de las piedras superiores, de modo que sus juntas continúan las de la cara superior (la
losa fina de la rampa es una de esas hiladas). En cambio, las cajas del laberinto de setos se subdividen cada 25 cm
(`subdivide_*`) y desplazan vértices con ruido en espacio global para mantener soldados los bordes adyacentes mientras
la física conserva colisionadores de caja simples.

**Suelo (`ground_grid.gdshader`, `terrain.gdshaderinc`):** Combina mosaicos horneados de microdetalle de 3.84 m
(briznas de hierba, flores, piedrecillas, relieve normal) con un `ground_mask` de todo el nivel para grandes parches de
hierba y caminos, desvaneciéndose mediante mipmaps a distancia. Una cuadrícula de medición de 1 m / 5 m
está desactivada por defecto; sube `grid_strength` en `shared/world/levels/world/valley_ground.tres` (o en
`shared/world/levels/island/island_ground.tres`) para activarla.

Las funciones auxiliares compartidas de shader viven en `noise.gdshaderinc` y `leaves.gdshaderinc`. Solo los materiales
de equipamiento de personajes (`shared/characters/materials/`) y los emisivos `crystal.tres` / `fire.tres`
(`shared/world/materials/`) usan `StandardMaterial3D` simple.

## Texturas horneadas

Los patrones de alta frecuencia existen como texturas prehorneadas sin costuras en `shared/world/textures/`, cambiando
ruido costoso por píxel por lecturas rápidas de textura. Conserva intactos sus ajustes de importación al sustituir
archivos, porque los canales alfa y de color empaquetan datos de shader y no simple albedo:

- **Repetición sin costuras:** Los rasgos continúan a través de los bordes del mosaico (salvo `ground_mask`, que cubre
  todo el suelo de 96 m una sola vez).
- **Color controlado por shader:** Hojas, piedra de columna, corteza y veta de madera guardan máscaras y factores de
  tinte sin colores horneados, de modo que un solo mapa de hojas sirve para roble, roble otoñal y setos. Solo hierba,
  flores y piedrecillas hornean color directamente.
- **Relieve horneado:** La inclinación normal se precalcula en dos canales a partir de diferencias de altura.
- **Formato de importación:** WebP sin pérdida (conservando RGB bajo alfa cero), compresión en GPU (BPTC) con mipmaps y
  **Fix Alpha Border** desactivado para no alterar los datos de alfa.

## La montaña y la Cumbre de los Vientos

La montaña de 10 m se alza en la esquina noreste (con laderas que se extienden más allá de la valla), visible desde
todo el valle. Su sendero de 3 m de ancho arranca al final del camino `(23, 0, -19)` y asciende en espiral 340° hasta
la cima con una pendiente de 12°. Las paredes laterales tienen 76° arriba y 60° abajo —intransitables para la física
(límite de 45°) y la navegación (límite de 40°)— mientras `LedgeGuard` impide salirse del sendero. Un Clic izq. en
la cima desde el suelo traza una ruta de 51 m por el sendero en ~9.8 s.

La cima alberga el santuario de la Cumbre de los Vientos (altar de cristal flotante, cinco menhires, estandarte) y un
`PointOfInterest`.

La malla de la montaña (`shared/world/levels/world/mountain/`) se genera desde un mapa de alturas con colores planos
por cara que seleccionan hierba, tierra del sendero o estratos rocosos en `mountain.tres`, emparejada con una forma de
colisión triangular exacta (`*.res`). Tres restricciones geométricas garantizan una navegación fiable por la espiral:

- **Curvas interiores suaves:** Como el sendero permanece nivelado a lo ancho, el borde interior es más empinado que el
  eje central. Los radios de giro se mantienen amplios (`9.5 → 7 m`) para que el borde interior quede por debajo de 16°
  (evitando cortes de vóxel con 0.075 m de subida por celda de 0.25 m).
- **Entrada ensanchada:** Por debajo de 1 m de elevación, la ladera exterior se suaviza para que la entrada nunca se
  estreche por debajo del margen de agente de 0.5 m.
- **Llegada nivelada a la cima:** Los últimos 3 m se aplanan a la altura de la cima para que el sendero se una a ella
  en toda una franja y no en un solo vértice.

Como la cámara por defecto mira desde el sureste, la montaña oculta al héroe a lo largo de la ladera trasera, mostrando
en acción `OccludedSilhouette` (consulta
[OccludedSilhouette](characters.md#occludedsilhouette-una-sola-forma-el-arma-contorneada-un-borde)).

---

*Esta página corresponde a Iso & Orbit 2.0.1.*
