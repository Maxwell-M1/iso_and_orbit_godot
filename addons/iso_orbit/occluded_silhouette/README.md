# Occluded Silhouette

[← Documentation index (demo repository)](../../../docs/en/index.md)

**English** · [Español](README.es.md) · [日本語](README.ja.md) · [Português (Brasil)](README.pt_BR.md) · [Русский](README.ru.md) · [Türkçe](README.tr.md) · [简体中文](README.zh_CN.md)

Renders a character through occluding geometry as a flat body silhouette, with held equipment outlined on top and a
bright rim around the whole figure. Unoccluded pixels are untouched, and the model's base materials are never modified,
so reusing the same model elsewhere shows no silhouette.

Part of Iso & Orbit. Tested on Godot 4.7.2 and 4.8. MIT license (see `LICENSE`).
Standalone—requires no other addon.

## Contents

| File | Responsibility |
|---|---|
| `occluded_silhouette.gd` | `OccludedSilhouette` (`Node`): applies pass chains via `material_overlay` on every mesh under `target`, including meshes added later |
| `silhouette_mask.gdshader`, `.tres` | Depth-tested stencil mask marking visible character pixels |
| `silhouette_body.gdshader`, `.tres` | Flat body silhouette fill |
| `silhouette_gear.gdshader`, `.tres` | Lighter fill for held equipment under `gear_nodes` |
| `silhouette_outline.gdshader`, `.tres` | Outer rim inflated along vertex normals |
| `silhouette_common.gdshaderinc` | Shared depth linearization and stencil helpers |

## Setup

1. Copy this folder to `res://addons/iso_orbit/occluded_silhouette/` (bundled materials reference shaders by this path).
2. Add a `Node` with `occluded_silhouette.gd` to your character. In the **Inspector**, set `target` to the model root
   (the demo uses `Character/Visual`) and assign `silhouette_mask.tres`, `silhouette_body.tres`, `silhouette_gear.tres`,
   and `silhouette_outline.tres` to `mask`, `body_fill`, `gear_fill`, and `outline`.
3. Meshes under nodes listed in `gear_nodes` (`RightHand`, `LeftHand` by default) receive the equipment chain; all
   other meshes receive the body fill. Update `gear_nodes` if your rig uses different hand socket names.

Customize colors via `color` on the pass materials, rim width via `width` in `silhouette_outline.tres`, and toggle the
rim at runtime with `outline_enabled`. Occlusion requires geometry at least 30 cm in front of the fragment (`min_gap`
in `silhouette_body`, `silhouette_gear`, and `silhouette_outline`—change all three together before `_ready()` because
pass chains build on scene entry).

`OccludedSilhouette` owns `material_overlay` on meshes under `target` (including swapped models added via
`SceneTree.node_added`), replacing any previous overlay. Uses Godot 4.5+'s experimental stencil buffer; verified on the
Forward+ renderer.

## Example and checks

With a model under `Visual` and weapons under `RightHand`/`LeftHand`, assign `target = Visual` to get distinct body
and equipment fills. Set `outline_enabled = false` at runtime to keep flat fills without the outer rim.

In the demo repository, run `tests/run_checks.gd -- hero_look` (command in `docs/en/testing.md`) for look-swapping and
settings integration; also inspect the rendered silhouette in a live Forward+ window because headless runs do not
verify stencil output.

## Documentation

In the demo repository: `docs/en/systems/characters.md` and `docs/en/integration.md`.

---

*This page matches Iso & Orbit 2.0.0.*
