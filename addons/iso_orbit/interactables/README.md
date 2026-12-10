# Interactables

[← Documentation index (demo repository)](../../../docs/en/index.md)

**English** · [Español](README.es.md) · [日本語](README.ja.md) · [Português (Brasil)](README.pt_BR.md) · [Русский](README.ru.md) · [Türkçe](README.tr.md) · [简体中文](README.zh_CN.md)

Hoverable and usable 3D world objects with cursor feedback, non-destructive highlight overlays, and unified range
validation: drop an `Interactable` under any prop, portal, or character, point an `InteractablePointer` at the camera,
and let your game or network server decide how each interaction executes.

Part of Iso & Orbit for Godot 4.7. MIT license (see `LICENSE`).

## Contents

| File | Class | Responsibility |
|---|---|---|
| `interactable.gd` | `Interactable` (`Area3D`) | Click/hover hitbox on its own physics layer, unified `can_interact()` and `get_refusal_reason()`, `pick_nearby()` priority/distance selector, `approach_point` / nearest-navmesh fallback, optional `track_proximity` signals (`actor_entered_range`, `actor_exited_range`), and non-destructive `material_overlay` highlights |
| `interactable_pointer.gd` | `InteractablePointer` (`Node`) | Frame-throttled camera raycasts on mouse/camera/target movement, `priority` tie-breaking, optional solid-wall occlusion (`occluder_mask`), UI and cursor-mode suppression, and automatic cursor-shape restoration |
| `interactable_debug_view.gd` | `InteractableDebugView` (`Node3D`) | Optional 3D wireframe and approach-point overlay with a status readout when `visible` is `true` |

Standalone—requires no other addon. To automatically walk a `NavigationMover` to a clicked `Interactable` from afar,
add `addons/iso_orbit/click_to_move/` and `addons/iso_orbit/adapter_click_to_move_to_interactables/`
(`ClickToInteract`).

## Setup

1. Copy this folder to `res://addons/iso_orbit/interactables/`.
2. Reserve a physics layer for clickable interactables under **Project → Project Settings → Layer Names → 3D Physics**
   (layer 5 by default, mask bit `16`).
3. Add an `Interactable` node as a child of any interactive 3D object, and add one or more `CollisionShape3D` children
   sizing the clickable hover volume closely around the object:

   ```
   Lever              StaticBody3D
   ├── Mechanism      Node3D (visual meshes)
   ├── SolidCollision CollisionShape3D (layer 1)
   └── Interactable   Area3D (interactable.gd, layer 5, mask 0)
       └── ClickShape CollisionShape3D
   ```

   Configure `prompt_text`, `cursor_shape`, `priority`, `user_group`, `interaction_range` (always measured from the
   object itself) or `proximity_area` (a custom `Area3D` trigger such as a portal pad or one-sided floor mat),
   optional `approach_point` (`Marker3D` inside the range where mouse clicks walk the actor), and `highlight_target` /
   `highlight_material` in the **Inspector**. Enable `track_proximity` when nearby actors should also receive a
   keyboard action prompt (`actor_entered_range` / `actor_exited_range`).
4. Add an `InteractablePointer` node in your gameplay scene (for example under the player root), assign `camera` and
   `default_highlight_material` in the **Inspector**, and set `suppress_check` if your game should pause hover while
   rotating the camera, holding a movement drag, or changing levels.
5. Connect `Interactable.interacted(actor)` to your object's behavior. In authoritative multiplayer, do not call
   `interact()` locally on network replicas: send the interactable's level-relative path to the server and let the
   server call `interactable.interact(server_character)` using the same `can_interact()` check.

## Highlights and custom cursors

- Highlights assign a `Material` to `GeometryInstance3D.material_overlay` on `MeshInstance3D` nodes under
  `highlight_target` (or the parent `Node3D`) while active, skipping `Label3D`, `Sprite3D`, and particles. Meshes are
  collected fresh on each activation so dynamically spawned or swapped models work without extra wiring. Named
  highlight sources (`set_hovered()` and `set_highlight_source()`) stay independent, so pointer hover and nearby key
  prompts never cancel each other; a mesh's previous overlay is restored only when all sources release it and it is
  still the highlight material applied by `Interactable`.
- `InteractablePointer` changes the cursor via `Input.set_default_cursor_shape()` and never touches `Input.mouse_mode`.
  Games using custom cursor textures can register DPI-scaled textures onto `Input.CursorShape` slots at startup with
  `Input.set_custom_mouse_cursor()`.

## Checks and scope

In the demo repository, run `tests/run_checks.gd -- interactables` (command in `docs/en/testing.md`).

`Interactable` never reads input and never mutates game state by itself. Highlights are purely local visual feedback
and are not replicated across a network.

---

*This page matches Iso & Orbit 2.0.0.*
