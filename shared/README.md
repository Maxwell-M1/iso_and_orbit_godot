# Shared Resource Layout (`shared/`)

**English** · [Español](README.es.md) · [日本語](README.ja.md) · [Português (Brasil)](README.pt_BR.md) · [Русский](README.ru.md) · [Türkçe](README.tr.md) · [简体中文](README.zh_CN.md)

These rules define where the demo assets in `shared/` go and what they may reference. `tests/resource_checks.gd`
checks dependency directions, unused assets, shadowed materials, model imports, edits inside imported models,
texture formats and sizes, and the number of `.tres` files in `shared/world/materials/`. Review the other rules by
hand. Change the layout when the project needs it (see [Evolving the layout](#evolving-the-layout)).

## Core Principles

1. **Rule of two (local first, shared second).**
   - A resource used by one model, zone, or level lives next to its owner.
   - Once a second independent object or level needs it, move it to the shared library (`props/`, `materials/`,
     `textures/`, `shaders/`).
2. **Strict dependency direction (specific → general).** References go only from `levels/<level>/` to `props/`, to
   `materials/`, to `textures/` and `shaders/`. The check reads every `res://` path in the scenes, resources, scripts,
   shaders and model import settings of `shared/`:
   - `shared/world/props/` never references `shared/world/levels/`;
   - `shared/world/materials/` never references `levels/` or `props/`;
   - `shared/world/textures/` and `shared/world/shaders/` never reference `levels/`, `props/`, or `materials/`;
   - `shared/world/lighting/` never references `levels/` or `props/`;
   - `shared/characters/`, `shared/audio/`, and `shared/ui/` never reference `shared/world/levels/`;
   - nothing in `shared/` references `gdscript/`, except the few files that the check lists and
     [Known issues](../docs/en/known-issues.md#project-files) describes.
3. **One source of truth for meshes and materials.**
   - Keep images out of `.glb` files. In `shared/world/`, give each mesh surface a named material and remove unused
     slots. Match each name to the material filename, e.g. `weathered_larch` for `weathered_larch.tres`.
   - In the model's advanced import settings, enable **Use External** for each slot and select its `.tres` file.
     Commit the `.glb.import` file with the model. Each slot's UID and fallback path must point to the same material.
     Material links and import scripts count as dependencies of the model.
   - Set shadows, visibility ranges and render layers on the imported nodes in the import settings. For properties
     the importer does not expose, such as `lod_bias` or animation autoplay, use an `EditorScenePostImport` script.
   - Keep **Editable Children** off for imported models, including those nested inside other scenes. Place the model
     by its root. Edit geometry in the source file. Put markers, lights, interaction areas and independently
     animated parts alongside the model in the containing scene.
   - Leave `StaticProp.surface_material` empty on props with imported models. For another finish, use a model variant
     with its own import settings, as in `world/props/trees/oak_autumn.tscn`. Outside `tests/`, use
     `material_override` or `surface_material_override/N` only on meshes without their own materials.
   - Every scene, resource, model, shader, texture, and sound in `shared/` is used by a file outside `shared/` and
     `tests/`, directly or through other used assets. Assets that only reference each other count as unused. Test
     fixtures belong in `tests/`.

## Directory Map

- `shared/world/`
  - `levels/<level>/`: playable level scenes and the assets only that level uses (ground material, trail masks,
    level-specific zones and landmarks such as `levels/world/ancient_circle/`, `levels/world/brazier/`,
    `levels/world/tower/`, `levels/world/mountain/`).
  - `props/`: props used by several levels, and the prop scripts (`static_prop.gd`, `flicker.gd`, `hover_spin.gd`,
    `interact_zone_ring.gd`):
    - simple single-scene props without assets of their own may share a category folder (`props/trees/`,
      `props/stones/`) or sit directly in `props/`;
    - a prop with its own `.glb`, textures, or single-use materials gets its own folder (`props/<name>/`, for example
      `props/teleport_pad/`, `props/signal_fire/`, `props/barrel/`, `props/house/`, `props/well/`, `props/tent/`).
  - `materials/`: the shared world palette, materials used by two or more independent props or levels.
  - `textures/`: shared tiling, detail, normal, and mask textures.
  - `shaders/`: all world `.gdshader` and `.gdshaderinc` files, and the `shader_includes.gd` autoload that preloads
    the includes.
  - `lighting/`: shared environment presets (`world_environment_*.tres`, `world_shadow_curve.tres`) and
    `world_lighting.gd`.
- `shared/characters/`
  - `models/`: character models and hero variants (`mage_options/`).
  - `equipment/`: weapons, staves, and held items.
  - `materials/`: shared character materials and `character_lighting*.tres` (with a dissolve driven per mesh by the
    instance parameters `dissolve_amount` and `dissolve_span`); materials of a single look live in
    `materials/looks/`.
- `shared/audio/`: sound effects grouped by domain (`character/`, `lever/`).
- `shared/ui/`: the UI theme and interface assets.

## Formats, Sizes, and Import Settings

- **Textures:** every image in `shared/` is a `.webp` file with its `.import` file, imported with VRAM compression
  (`compress/mode=2`) and mipmaps (`mipmaps/generate=true`). Cursor images in `ui/cursors/` are the exception:
  lossless (`compress/mode=0`) without mipmaps, because a hardware cursor takes the texture's pixels as they are.
- **Source files:** a `.webp` file whose channels hold data (normal and roughness maps, masks, packed shader data,
  alpha) is lossless; a texture of plain color, such as the stone tiles, is lossy WebP at quality 90, a quarter of
  the size, because lossy WebP mixes the channels and halves the resolution of color.
- **Dimensions:** width and height are powers of two: at most 1024 px under `shared/world/props/`, at most 2048 px
  elsewhere in `shared/`.
- **Normal maps:** for a texture whose name ends in `_normal`, an RGB map uses `compress/normal_map=1`. A packed RGBA
  map, which carries extra shader data such as cracks or lichen in B and A, never uses `compress/normal_map=1`, since
  that compression drops B and A.
- **UIDs:** move `.uid` and `.import` files together with their assets, and keep `uid=` on `ext_resource` entries.

## Evolving the Layout

The layout should prevent clutter, not block work. Change it when one of these happens:

- a flat folder grows past 25–30 files: split it into subfolders by topic (the check allows at most 30 `.tres` files
  in `shared/world/materials/`);
- a local asset gets a second independent user: move it to the shared library;
- a new kind of asset appears (for example `vfx/`, `decals/`, `animations/`): add a folder under the same dependency
  rules.

When you change the layout, update this page and `tests/resource_checks.gd` together, then run the check.

---

*This page matches Iso & Orbit 2.0.1.*
