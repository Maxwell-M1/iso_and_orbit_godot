# Points of Interest

[← Documentation index (demo repository)](../../../docs/en/index.md)

**English** · [Español](README.es.md) · [日本語](README.ja.md) · [Português (Brasil)](README.pt_BR.md) · [Русский](README.ru.md) · [Türkçe](README.tr.md) · [简体中文](README.zh_CN.md)

Location discovery areas (`PointOfInterest`) that announce first-time entry and a self-wiring HUD banner
(`DiscoveryToast`) displaying "Discovered: …".

Part of Iso & Orbit. Tested on Godot 4.7.2 and 4.8. MIT license (see `LICENSE`).
Standalone—requires no other addon.

## Contents

| File | Class | Responsibility |
|---|---|---|
| `point_of_interest.gd` | `PointOfInterest` (`Area3D`) | Emits `discovered(title)` once when a body in `player_group` (`player`) enters; joins group `points_of_interest`; exposes `is_discovered()` and `mark_discovered()` (marks found without emitting, for reloads or saves) |
| `discovery_toast.gd`, `discovery_toast.tscn` | `DiscoveryToast` (`Label`) | Displays "Discovered: …" for `show_time` seconds on discovery, watching dynamically added places (`watch_added_places = true`) and scoping to its own 3D world (`own_world_only = true`) |

## Setup

1. Copy this folder to `res://addons/iso_orbit/points_of_interest/`.
2. Add your player body to group `player` (or customize `PointOfInterest.player_group` in the **Inspector**).
3. For each landmark, add an `Area3D` with `point_of_interest.gd` and a `CollisionShape3D`, set `title`, and include
   the player's physics layer in `collision_mask`.
4. Instance `discovery_toast.tscn` in your HUD. It auto-connects to all `points_of_interest` nodes at startup and on
   level loads (`watch_added_places = true`) with zero manual wiring. `own_world_only = true` keeps co-hosted server
   worlds silent; set it to `false` only if your HUD renders in a different `World3D` than its places.

Discovery state lives on each `PointOfInterest` instance: freeing and reloading a level resets it unless your game
records discovered IDs (as `gdscript/main.gd` does per level) and calls `mark_discovered()` on reload. Banner text and
place titles localize automatically through `TranslationServer`, styled via theme type variation `DiscoveryToast`.

## Example and checks

Call `place.mark_discovered()` after instantiating a level to restore saved discoveries silently; connect
`place.discovered` to persist new discoveries (for example, by level scene path and node path).

In the demo repository, run `tests/run_checks.gd -- world_checks level_checks localization` (command in
`docs/en/testing.md`), verifying detection, multi-world isolation, localization, and persistence across level changes.

Detection needs both the body group and a matching physics mask. Saving discoveries and per-player discovery rules in
a network game belong to your game.

## Documentation

In the demo repository: `docs/en/systems/world-and-navigation.md`, `docs/en/systems/ui.md`, and
`docs/en/systems/levels.md`.

---

*This page matches Iso & Orbit 2.0.1.*
