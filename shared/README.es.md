<!-- translation of shared/README.md @ 64526a721076 -->
# Organización de los recursos compartidos (`shared/`)

[English](README.md) · **Español** · [日本語](README.ja.md) · [Português (Brasil)](README.pt_BR.md) · [Русский](README.ru.md) · [Türkçe](README.tr.md) · [简体中文](README.zh_CN.md)

> Esta es una traducción del [original en inglés](README.md).
> Si hay diferencias, la versión en inglés es la correcta.

Estas reglas definen dónde van los recursos de la demo en `shared/` y a qué pueden hacer referencia.
`tests/resource_checks.gd` comprueba las direcciones de dependencia, los recursos sin usar, los materiales tapados,
la importación de modelos, las modificaciones internas de los modelos importados, los formatos y tamaños de las
texturas y el número de archivos `.tres` en `shared/world/materials/`; las demás reglas se cumplen a mano. Cambia la
organización cuando el proyecto lo necesite (consulta [Evolución de la organización](#evolución-de-la-organización)).

## Principios básicos

1. **Regla de dos (primero local, después compartido).**
   - Un recurso que usa un solo modelo, zona o nivel vive junto a su propietario.
   - En cuanto lo necesita un segundo objeto o nivel independiente, muévelo a la biblioteca compartida (`props/`,
     `materials/`, `textures/`, `shaders/`).
2. **Dirección de dependencias estricta (de lo específico a lo general).** Las referencias solo van de
   `levels/<level>/` a `props/`, a `materials/`, a `textures/` y `shaders/`. La comprobación lee cada ruta `res://`
   de las escenas, recursos, scripts, shaders y ajustes de importación de modelos de `shared/`:
   - `shared/world/props/` nunca hace referencia a `shared/world/levels/`;
   - `shared/world/materials/` nunca hace referencia a `levels/` ni a `props/`;
   - `shared/world/textures/` y `shared/world/shaders/` nunca hacen referencia a `levels/`, `props/` ni `materials/`;
   - `shared/world/lighting/` nunca hace referencia a `levels/` ni a `props/`;
   - `shared/characters/`, `shared/audio/` y `shared/ui/` nunca hacen referencia a `shared/world/levels/`;
   - nada en `shared/` hace referencia a `gdscript/`, salvo los pocos archivos que enumera la comprobación y que
     describe [Problemas conocidos](../docs/es/known-issues.md#archivos-del-proyecto).
3. **Una sola fuente de verdad para mallas y materiales.**
   - No incluyas imágenes en los archivos `.glb`. En `shared/world/`, asigna un material con nombre a cada superficie de
     la malla y elimina las ranuras sin usar. El nombre del material debe coincidir con el del archivo sin extensión,
     por ejemplo `weathered_larch` para `weathered_larch.tres`.
   - En los ajustes avanzados de importación del modelo, activa **Use External** (Usar Externo) para cada ranura y elige
     su archivo `.tres`. Incluye el archivo `.glb.import` en el mismo commit que el modelo. El UID y la ruta
     alternativa de cada ranura deben apuntar al mismo material. Los enlaces a materiales y los scripts de
     importación cuentan como dependencias del modelo.
   - Configura las sombras, los rangos de visibilidad y las capas de renderizado de los nodos en los ajustes de
     importación. Para las propiedades que el importador no expone, como `lod_bias` o la reproducción automática de
     animaciones, usa un script `EditorScenePostImport`.
   - Mantén **Editable Children** (Hijos editables) desactivado en los modelos importados, incluso si están anidados en
     otras escenas. Coloca el modelo mediante su nodo raíz. Edita la geometría en el archivo de origen. Añade los
     marcadores, las luces, las áreas de interacción y las partes con animación propia junto al modelo en la escena
     que lo contiene.
   - Deja `StaticProp.surface_material` vacío en los objetos con modelos importados. Para cambiar el acabado, usa una
     variante del modelo con sus propios ajustes de importación, como en `world/props/trees/oak_autumn.tscn`. Fuera
     de `tests/`, usa `material_override` o `surface_material_override/N` solo en mallas sin materiales propios.
   - Cada escena, recurso, modelo, shader, textura y sonido de `shared/` lo usa algún archivo fuera de `shared/` y
     `tests/`, directamente o a través de otros recursos usados. Los recursos que solo se referencian entre sí cuentan
     como sin usar. Los datos de prueba (fixtures) pertenecen a `tests/`.

## Mapa de carpetas

- `shared/world/`
  - `levels/<level>/`: escenas de niveles jugables y los recursos que solo usa ese nivel (material del suelo, máscaras
    de senderos, zonas y lugares emblemáticos propios del nivel, como `levels/world/ancient_circle/`,
    `levels/world/brazier/`, `levels/world/tower/`, `levels/world/mountain/`).
  - `props/`: objetos que usan varios niveles, y los scripts de objetos (`static_prop.gd`, `flicker.gd`,
    `hover_spin.gd`, `interact_zone_ring.gd`):
    - los objetos simples de una sola escena sin recursos propios pueden compartir una carpeta de categoría
      (`props/trees/`, `props/stones/`) o estar directamente en `props/`;
    - un objeto con su propio `.glb`, texturas o materiales de un solo uso tiene su propia carpeta (`props/<name>/`, por
      ejemplo `props/teleport_pad/`, `props/signal_fire/`, `props/barrel/`, `props/house/`, `props/well/`,
      `props/tent/`).
  - `materials/`: la paleta compartida del mundo, materiales que usan dos o más objetos o niveles independientes.
  - `textures/`: texturas compartidas de mosaico, detalle, normales y máscaras.
  - `shaders/`: todos los archivos `.gdshader` y `.gdshaderinc` del mundo, y el autoload `shader_includes.gd` que
    precarga los includes.
  - `lighting/`: preajustes de entorno compartidos (`world_environment_*.tres`, `world_shadow_curve.tres`) y
    `world_lighting.gd`.
- `shared/characters/`
  - `models/`: modelos de personaje y variantes del héroe (`mage_options/`).
  - `equipment/`: armas, bastones y objetos sostenidos.
  - `materials/`: materiales de personaje compartidos y `character_lighting*.tres` (con una disolución controlada por
    malla mediante los parámetros de instancia `dissolve_amount` y `dissolve_span`); los materiales de un solo aspecto
    viven en `materials/looks/`.
- `shared/audio/`: efectos de sonido agrupados por ámbito (`character/`, `lever/`).
- `shared/ui/`: el tema de la interfaz y sus recursos.

## Formatos, tamaños y ajustes de importación

- **Texturas:** cada imagen de `shared/` es un archivo `.webp` con su archivo `.import`, importado con compresión VRAM
  (`compress/mode=2`) y mipmaps (`mipmaps/generate=true`). Las imágenes de cursor de `ui/cursors/` son la excepción: sin
  pérdida (`compress/mode=0`) y sin mipmaps, porque un cursor por hardware toma los píxeles de la textura tal cual.
- **Archivos de origen:** un archivo `.webp` cuyos canales guardan datos (mapas de normales y de rugosidad, máscaras,
  datos de shader empaquetados, alfa) es sin pérdida; una textura de solo color, como las baldosas de piedra, es WebP
  con pérdida a calidad 90, una cuarta parte del tamaño, porque WebP con pérdida mezcla los canales y reduce a la mitad
  la resolución del color.
- **Dimensiones:** el ancho y el alto son potencias de dos: como mucho 1024 px bajo `shared/world/props/` y como mucho
  2048 px en el resto de `shared/`.
- **Mapas de normales:** en una textura cuyo nombre termina en `_normal`, un mapa RGB usa `compress/normal_map=1`. Un
  mapa RGBA empaquetado, que lleva datos adicionales para el shader en B y A, como grietas o liquen, nunca usa
  `compress/normal_map=1`, ya que esa compresión descarta B y A.
- **UID:** mueve los archivos `.uid` e `.import` junto con sus recursos, y conserva `uid=` en las entradas
  `ext_resource`.

## Evolución de la organización

La organización debe evitar el desorden, no bloquear el trabajo. Cámbiala cuando ocurra alguna de estas cosas:

- una carpeta plana supera los 25–30 archivos: divídela en subcarpetas por tema (la comprobación permite como mucho 30
  archivos `.tres` en `shared/world/materials/`);
- un recurso local consigue un segundo usuario independiente: muévelo a la biblioteca compartida;
- aparece un nuevo tipo de recurso (por ejemplo `vfx/`, `decals/`, `animations/`): añade una carpeta con las mismas
  reglas de dependencia.

Al cambiar la organización, actualiza juntos esta página y `tests/resource_checks.gd`, y luego ejecuta la comprobación.

---

*Esta página corresponde a Iso & Orbit 2.0.1.*
