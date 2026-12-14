<!-- translation of docs/en/editor_authoring.md @ 4bca390bef13 -->
# Edición de escenas en el editor

[← Índice de documentación](index.md)

> Esta es una traducción del [original en inglés](../en/editor_authoring.md). Si hay diferencias, la versión en inglés
> es la correcta.

Las escenas del proyecto están pensadas para editarse directamente en el editor de Godot. Los componentes se enlazan con
nodos hermanos mediante propiedades del **Inspector** (Inspector), informan configuraciones no válidas como advertencias
de configuración en vivo en el panel **Scene** (Escena) y muestran vistas previas del encuadre inicial, modelos de
personaje, letreros de portal y tamaños de objetos sólidos directamente en el viewport 3D. Las vistas previas del editor
nunca se guardan en los archivos `.tscn`, así que nunca aparecen en los diffs de git.

## Enlaces y advertencias

Los componentes se conectan con nodos colaboradores mediante propiedades exportadas (`PlayableHero.character`,
`GroundCharacter.drive`, `OccludedSilhouette.target`, etc.): arrastra un nodo desde el panel **Scene** (Escena) al campo
del **Inspector** (Inspector) para enlazarlo. Siempre que una referencia obligatoria esté vacía, un nodo esté en un
lugar equivocado (como un `NavigationMover` que no cuelgue directamente de su cuerpo o un `LevelPortal` sin
`target_level`) o falte una acción de **Input Map** (Mapa de Entrada), aparece un icono de advertencia junto al nodo en
el panel **Scene** (Escena); pasa el cursor por encima para leer la causa. Las advertencias se actualizan en vivo al
editar propiedades, cambiar padres de nodos, editar curvas de patrulla o ajustar `LedgeGuard.max_drop` y `FallSettings`,
sin recargar la escena.

Como estos scripts de componente son scripts `@tool`, ejecutan validación y vistas previas en el editor sin ejecutar
entrada de juego, física ni temporizadores, y sin alterar los datos guardados de la escena.

## El nivel inicial

`gdscript/main.tscn` contiene `Levels` (`LevelHost`) con `World` como hijo y `Levels.initial_level` establecido en
`World`. Si `initial_level` está vacío, `LevelHost` elige su primer hijo `Node3D`; si existen varios hijos 3D con
`initial_level` vacío, aparece una advertencia de configuración en el panel **Scene** (Escena) (consulta
[Niveles](systems/levels.md)).

## La cámara en el editor

`Hero/CameraRig` previsualiza en vivo la vista inicial de cámara en el viewport 3D: colocada `focus_height` por encima
de `target`, rotada a `start_yaw` y con pitch/distancia según `start_zoom`, mientras `CameraArm` coloca `Camera3D` a esa
distancia. Edita esas propiedades en el **Inspector** (Inspector) para encuadrar tu toma inicial al instante.

Como el juego dirige la transformación del soporte, la transformación de `Camera3D` y `length` del brazo (bajo un
soporte) en cada fotograma, se comportan como vistas previas de solo lectura en el editor: los movimientos manuales
vuelven atrás, `CameraArm.length` es de solo lectura bajo un soporte y al guardar se conservan los valores originales de
la escena para que las vistas previas nunca aparezcan en los diffs. Un soporte sin `target` conserva su posición editada
y previsualiza únicamente la guiñada (yaw).

Para ajustar cómo la rueda del ratón baja y sube la cámara, usa el editor de encuadre situado encima de **Framing** en
el **Inspector** (Inspector) del soporte: su deslizador **Path from the top** (trayectoria desde arriba) mueve esta
vista previa a lo largo de la trayectoria de la cámara mientras editas las curvas de pitch y distancia de un perfil de
encuadre (consulta [El editor de encuadre](systems/camera.md#el-editor-de-encuadre)). Para ello, el banco de pruebas de
encuadre `gdscript/player/framing_stand/framing_stand.tscn` coloca objetos de tamaño conocido a lo largo de la vista de
la cámara, y **Cinematic Preview** (Vista Previa Cinemática) en el menú **Perspective** (Perspectiva) del viewport 3D
muestra la vista a través de la cámara.

## Ajustes de la ventana de configuración

En la demo, `SettingsApplier` aplica las preferencias guardadas de `user://settings.cfg` sobre los valores editados de
escena, mientras que los valores de escena actúan como base predeterminada para las claves no tocadas y **Restablecer
todo**. Al ajustar nodos del héroe en el **Inspector** (Inspector), desactiva `SettingsApplier.use_saved_settings` (y
`DemoImageSettings.use_saved_settings` para la iluminación del nivel) para que los ajustes guardados del usuario no
sobrescriban tus cambios de escena al iniciar. `GameSettings` sigue aplicando las preferencias de motor y renderizado
(consulta [Configuración](settings.md)).

## Objetos sólidos

Un objeto sólido es una escena cuya raíz es `StaticProp` (`StaticBody3D` que ejecuta
`shared/world/props/static_prop.gd`). Sus mallas visibles y nodos `CollisionShape3D` son hijos agrupados para que un
Clic izq. en el viewport 3D seleccione el objeto entero:

- **Moverlo** arrastrando su raíz `StaticProp`.
- **Redimensionarlo** mediante `dimensions` en el **Inspector** (Inspector) (metros a lo largo de los ejes locales),
  escalando juntas las mallas y formas de colisión. Dejar un eje en `0` conserva su tamaño original (por ejemplo, sube
  solo Y para alargar una columna). No escales la raíz ni los nodos hijos: escalar la raíz muestra una advertencia de
  configuración.
- **Alinea los tramos de valla** haciendo coincidir el marcador `End` de uno con el marcador `Start` del siguiente.
  Un nodo `Marker3D` que sea hijo directo de la raíz del objeto se mueve al cambiar `dimensions` y no afecta al
  tamaño original del objeto.
- **Cambia el material** mediante `surface_material` si las mallas no tienen materiales propios. Si el objeto usa un
  modelo importado, deja el campo vacío y elige una escena con el acabado deseado, como `trees/oak_autumn.tscn`. Para
  crear un acabado nuevo, sigue las [reglas de importación de modelos](../../shared/README.es.md#principios-básicos).

Las áreas de interacción (`Interactable`, `LevelPortal`, `PointOfInterest`) conservan su propio alcance editado: sus
formas no cuentan para el tamaño natural del objeto, y `dimensions` no las redimensiona. Colócalas fuera de ramas
visuales móviles. La palanca y el brasero de la demo siguen el mismo contrato de objeto completo: sus formas sólidas
pertenecen a sus propios prefabs, y el nivel solo define su ubicación y `Lever.brazier`.

Las escenas de objetos sólidos compartidos están en `shared/world/props/`: `solid_box.tscn` (muros, cajas,
plataforma, rampa), `campfire.tscn`, `barrel/barrel.tscn`, `house/house.tscn`, `well/well.tscn`, `tent/tent.tscn`,
`trees/grove_tree.tscn` (además de árboles de bosque y arbusto en `trees/`), `stones/*.tscn`,
`signal_fire/signal_fire.tscn` y `teleport_pad/teleport_pad.tscn` (el arbusto no tiene colisión).

Selecciona la raíz de `StaticProp` para cambiar el tamaño de una sola instancia. Si editas la escena del objeto, se
actualizan todas sus instancias. La geometría exclusiva de cada nivel se guarda en su carpeta
(`shared/world/levels/world/` o `shared/world/levels/island/`). Las mallas del laberinto de setos tienen tamaños
fijos porque el shader del follaje necesita vértices cada 25 cm.

Editar partes hijas dentro de un `StaticProp` actualiza automáticamente sus límites naturales (los ejes con
`dimensions = 0` adoptan el nuevo tamaño; los ejes distintos de cero conservan su tamaño objetivo). Al crear un nuevo
`StaticProp`, selecciona su raíz y haz clic en el botón **Group Selected Node(s)** (Agrupar Nodo(s) Seleccionado(s)) en
la **barra de herramientas del viewport 3D** para que los clics en el viewport seleccionen todo el objeto. Redimensionar
crea copias de forma por instancia al cargar/iniciar sin ensuciar la escena guardada; las esferas y cápsulas estiradas
de forma no uniforme se convierten en formas convexas estiradas.

Mantén las partes animadas bajo un ancla `Node3D` simple para que `StaticProp` redimensione el ancla en lugar de un nodo
animado (por ejemplo, `CrystalAnchor/Crystal` en Cumbre de los Vientos y `HandleAnchor/Handle` en la palanca).

Siempre que añadas, muevas, redimensiones o borres un objeto sólido con colisión, vuelve a hornear la malla de
navegación (consulta
[Volver a hornear la malla de navegación](systems/world-and-navigation.md#reprocesar-la-malla-de-navegación)).

## Patrullas

Para editar la patrulla del Caballero en Valle Verde, abre `shared/world/levels/world/world.tscn` y selecciona
`Routes/KnightPatrol` (`Path3D`) en el panel **Scene** (Escena). Edita su curva en el viewport 3D usando las
herramientas de curvas de Godot: para redondear una esquina, haz clic en **Select Control Points** (Seleccionar Puntos
de Control) en la **barra de herramientas del viewport 3D** y arrastra con Shift desde un punto para sacar manejadores
Bézier. Mantén la curva separada de los setos aproximadamente el ancho del personaje, ya que la patrulla dirige
directamente a lo largo de la curva sin búsqueda de rutas. `NavigationRegion3D/Characters/Knight`
(`gdscript/npc/knight_patrol.tscn`) referencia la curva mediante su propiedad **Route**; las aproximaciones desde su
punto de descanso hasta el punto 0 y de vuelta usan búsqueda de rutas de navegación. En Isla Solitaria,
`island_patrol.tscn` sigue `Routes/IslandPatrol`. Una ruta vacía o un `Path3D` colocado dentro del personaje muestra
una advertencia de configuración en la raíz de la patrulla.

En el editor, `PatrolActor` previsualiza su modelo y su nombre encima sin escribirlos en la escena. Configura **Model
Scene**, **Speaker Name** y **Blocked Line** en la raíz en el **Inspector** (Inspector). Para ajustar el comportamiento
de patrulla, haz clic derecho en la instancia en el panel **Scene** (Escena), activa **Editable Children** (Hijos
Editables), selecciona `Character/PatrolController` y edita **Cycle Wait** (10 s), **Waypoint Wait**, **Blocked Delay**
(2,5 s para el Caballero), **Blocking Distance** (1 m) y **Blocking Angle** (25°); consulta
[PatrolController](systems/locomotion.md#patrolcontroller-recorrer-una-ruta).

## Palanca, brasero y bote

Los prefabs de la palanca y el brasero son `shared/world/levels/world/brazier/brazier_lever.tscn` y
`start_brazier.tscn`; sus scripts y el bote (`boat.tscn`) viven en `gdscript/things/`. En Valle Verde,
`Things/Lever.brazier` apunta a `Things/Brazier`. El `Interactable` de la palanca (`addons/iso_orbit/interactables/`)
establece `prompt_text`, `user_group`, `cursor_shape` e `interaction_range` (o `proximity_area`), mientras que su hijo
`ClickShape` define el volumen de paso del cursor y clic. Ajusta los valores iniciales `on` y `lit` en el **Inspector**
(Inspector) (la animación del mango y los cambios de llama/luz se ejecutan en tiempo de ejecución sin modificar el
prefab en el editor).

En Isla Solitaria, `Things/Boat.route` apunta a `Routes/BoatRoute` (`Path3D`). Mantén la curva cerrada para un bucle
continuo; configura `speed` (m/s) y `progress` inicial (m a lo largo de la curva). Su hijo `Sailing` avanza el progreso
durante el juego; el bote es solo visual y no tiene colisión.

## Comprobar las herramientas del editor

La suite headless `tests/run_checks.gd` ejercita solo la jugabilidad; el comportamiento `@tool` del editor tiene su
propia escena de pruebas dentro del editor. Abre `tests/editor_tool_checks.tscn` en Godot, selecciona su raíz en el
panel **Scene** (Escena) y haz clic en **Run Checks** en el **Inspector** (Inspector). Los resultados aparecen en
**Status** y **Results** (no se guardan en la escena), en **Output** (Salida) y en
`.godot/editor_tool_checks/results.json`. Las escenas temporales se escriben solo dentro de
`.godot/editor_tool_checks/` (se borran en cada ejecución), dejando intactas todas las escenas del proyecto y los
ajustes del usuario (consulta [Comprobaciones en el editor](testing.md#comprobaciones-en-el-editor)).

---

*Esta página corresponde a Iso & Orbit 2.0.0.*
