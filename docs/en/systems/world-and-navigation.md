# World and navigation

[← Documentation index](../index.md)

The demo starts in Green Vale (`shared/world/levels/world/world.tscn`). A dirt trail leads from the starting brazier to
the Ancient Circle, whose column gap frames the signal tower on the slope; the crystal teleport pad beside the circle
leads to Lonely Isle. See [The demo's levels](levels.md#the-demos-levels) for level travel layout.

## Physics layers and navigation

Obstacles are `StaticBody3D` nodes on physics layer 1 (`world`), moving characters live on layer 2 (`characters`),
camera-only blockers live on layer 3 (`camera`), invisible perimeter walls live on layer 4 (`bounds`), and clickable
interactable volumes live on layer 5 (`interactables`); see
[Physics layers](../project-setup.md#physics-layers). Navigation meshes bake from layer 1 colliders (plus layer 4 on
Lonely Isle) with a 0.5 m agent radius—wider than the hero's 0.35 m capsule—so routes stay comfortably clear of
corners.

| Inspector group → property | Script property | Demo value | Reason |
|---|---|---|---|
| **Agents → Radius** | `agent_radius` | `0.5 m` | Keeps paths clear of corners around the 0.35 m capsule |
| **Agents → Height** | `agent_height` | `1.75 m` | Pre-baked demo value; use at least full capsule height (`1.8 m`) on new levels with ceilings |
| **Agents → Max Climb** | `agent_max_climb` | `0.3 m` (12 cells) | Matches `GroundCharacter.max_step_height` |
| **Agents → Max Slope** | `agent_max_slope` | `40°` | Below `floor_max_angle` (45°), keeping steep mountain walls off the mesh |
| **Cells → Cell Height** | `cell_height` | `0.025 m` | Fine vertical resolution for stairs; must match `navigation/3d/default_cell_height` |
| **Cells → Cell Size** | `cell_size` | `0.25 m` | Horizontal bake resolution; must match `navigation/3d/default_cell_size` |
| **Geometry → Parsed Geometry Type** | `geometry_parsed_geometry_type` | `Static Colliders` | Bakes physics colliders (including meshless invisible walls) rather than visual meshes |
| **Geometry → Collision Mask** | `geometry_collision_mask` | Layer 1 (island: 1 and 4) | Includes world obstacles and island bounds; excludes moving characters |
| **Geometry → Source Geometry Mode** | `geometry_source_geometry_mode` | `Group With Children` (Green Vale) / `Root Node Children` (island) | Green Vale tags `World` in `navigation_mesh_source_group` so solid interactive props beside `NavigationRegion3D` are baked too |
| **Filters → Walkable Low Height Spans** | `filter_walkable_low_height_spans` | **Off** in demo | Enable (**On**) on new levels with ceilings to exclude spaces shorter than **Agents → Height** |

**Keep navigation matched to physics:** Set **Agents → Max Climb** no higher than `GroundCharacter.max_step_height`
(0.3 m) and **Agents → Max Slope** no steeper than `CharacterBody3D.floor_max_angle` (40° vs. 45°), then rebake.
Because voxel rasterization rounds geometry to cell boundaries, always test your tallest climbable step and shortest
forbidden ledge in-game (the demo verifies 0.2 m stairs and rejects a 0.4 m block). Fine 0.025 m vertical cells make
those height differences distinct.

For new levels with ceilings, set **Agents → Height** to at least the full capsule height (1.8 m), enable **Filters →
Walkable Low Height Spans**, and include ceiling colliders in the bake. Remember that `CharacterHover` lifts the visual
model above the capsule, so check visual ceiling clearance separately. If you resize the capsule radius, update
**Agents → Radius**, test narrow corridors, and rebake.

Always keep the navigation map and every `NavigationMesh` synced on **Cell Height** (`0.025 m` in **Project → Project
Settings → General → Navigation → 3D → Default Cell Height**) and **Cell Size** (`0.25 m`, `default_cell_size`). See
Godot's [NavigationMesh documentation](https://docs.godotengine.org/en/stable/classes/class_navigationmesh.html) for
voxelization details.

A baked `NavigationMesh` sits slightly above the physical floor; `NavigationMover` tracks waypoints in the horizontal
XZ plane while physics governs vertical height. Physics layers filter bake inputs, whereas `NavigationRegion3D`'s
navigation layers and `NavigationMover.navigation_layers` filter runtime path queries.

When no path exists, `NavigationMover` falls back to straight-line movement; an unreachable target can also produce a
partial path stopping short of the click. Before tweaking movement settings, inspect the mesh via **Debug → Visible
Navigation** in the editor menu bar and enable **Settings (F10) → Interface → Character path line** in-game (see
[NavigationMover](locomotion.md#navigationmover)).

## Rebaking the navigation mesh

Each level stores its pre-baked `NavigationMesh` directly inside its scene (`shared/world/levels/world/world.tscn` and
`shared/world/levels/island/island.tscn`); the game does not bake meshes at runtime. Whenever you modify level
geometry, rebake its mesh. Green Vale uses **Group With Children** (`navigation_mesh_source_group` on `World`) to
include solid props outside `NavigationRegion3D`; Lonely Isle uses **Root Node Children** with layers 1 and 4.

**When to rebake:** After adding, moving, deleting, or resizing any collider on layer 1 (`world`)—rocks, crates, walls,
trees, `StaticProp` instances (including `dimensions` edits), stationary NPCs, or terrain—and on Lonely Isle after
editing layer 4 (`bounds`) walls. You do not need to rebake for purely visual edits, layer 3 (`camera`) blockers,
layer 2 moving characters, or `Area3D` triggers. Skipping a rebake causes paths to run through moved obstacles or
detour around empty space.

**Steps in the editor:**

1. Open the level scene (`world.tscn` or `island.tscn`).
2. Select `NavigationRegion3D` in the **Scene** dock.
3. Click **Bake NavigationMesh** in the **3D viewport toolbar** (at the top of the 3D editor). After a moment, the blue
   navigation overlay updates—carving a 0.5 m margin around obstacles and filling vacated space.
4. Save the scene (Ctrl+S) to write the updated `NavigationMesh` into the scene file.

To inspect or edit bake settings, select `NavigationRegion3D` in the **Scene** dock and expand **Inspector →
NavigationRegion3D → Navigation Mesh**.

After rebaking demo levels, run the headless tests ([Tests](../testing.md)) to verify routes still pass. To inspect
navigation live while running from the editor, enable **Debug → Visible Navigation** in the editor's top menu bar and
**Settings (F10) → Interface → Character path line** in-game.

## The level

- **Center (spawn area):** Surrounded by a ring of ruined columns, a U-shaped pathfinding trap facing spawn, a long
  wall with a gap, crates, a grove, a hedge maze, and a 1.6 m platform with a ramp on the west and seven 0.2 m stairs
  (0.4 m treads, one static body) on the east. Automated tests rely on these placements.
- **Roads:** Dirt strips leading from the south fence through the wall gap to spawn, the mountain trailhead, ruins,
  camp, ramp, and farmstead. Drawn procedurally by `ROADS` in `shared/world/shaders/terrain.gdshaderinc` (both on the
  ground and on the mountain foot grass) with no gameplay effect. The trailhead enters from the west; immediately east
  is a sheer 4 m cliff.
- **Props (`shared/world/props/`):** Perimeter forest and north-west grove (`trees/`), bushes, fieldstone boulders
  (`stones/`), Travelers' Camp in the east (tent, flickering campfire, barrels), and Farmstead by the Well in the
  south-west (house and well).
- **Mountain:** 10 m tall in the north-east with a single spiral trail to the summit.
- **Lever and brazier:** Separate `StaticProp` prefabs beside spawn (`shared/world/levels/world/brazier/`), both baked
  into navigation. The lever's `Interactable` drives hover highlight, distant LMB clicks, and the nearby action prompt
  while a separate cylinder collider blocks walking onto the lever base; toggling the lever lights or extinguishes the
  brazier's flames and light. Lonely Isle's visual boat is described in [The demo's levels](levels.md#the-demos-levels).
- **Ten hero looks:** Standing in a numbered row along the south wall east of the gap (see
  [Hero looks](characters.md#hero-looks)).

Every solid prop has a `StaticProp` root: move it by its root and resize model and collision together via `dimensions`
(see [Solid props](../editor_authoring.md#solid-props)). The valley and island share the convex-colliding boulders in
`shared/world/props/stones/`. After editing prop instances in a level, rebake navigation. Because regression tests
depend on specific demo obstacle positions, build custom layouts in a separate level or update tests alongside demo
geometry changes.

### Places and NPCs

Four `PointOfInterest` areas in Green Vale trigger a "Discovered: …" banner on first entry. Stationary NPCs stand at
each landmark with overhead `Label3D` names; the Knight patrols out from the farmstead.

| Place | Location | NPCs |
|---|---|---|
| Windswept Peak | Mountain summit (north-east) | Wizard beside a crystal altar |
| Travelers' Camp | East (tent, campfire, barrels) | Ranger and Dwarf by the fire |
| Farmstead by the Well | South-west (house, well) | Knight patrolling through the hedge maze and back |
| Ancient Circle | Ruined column ring (north-west of spawn) | Rogue beside the altar |

Stationary NPCs are layer 1 `StaticBody3D` capsules under `World/NavigationRegion3D/Characters` so navigation routes
around them. The Knight is a layer 2 `PatrolActor` walking `World/Routes/KnightPatrol` through the hedge maze
and back, pausing 10 s between rounds ([PatrolController](locomotion.md#patrolcontroller-walking-a-route)). Blocking
him within 1 m in front stops his patrol and makes him turn smoothly toward the blocker; after 2.5 s he delivers a
subtitle line. On Lonely Isle, a patrolling Ranger walks a short loop near `Arrival`, pausing 1 s at each waypoint.
Landmark trigger zones live under `World/Places` (Windswept Peak lives inside `mountain.tscn`).

**Adding a place:** Add a `PointOfInterest` (`Area3D` with `collision_mask` including layer 2, a `CollisionShape3D`,
and a `title`) to any level. `DiscoveryToast` finds all places through the `points_of_interest` group automatically
without manual signal wiring. Add `title` to `l10n/ui/*.po` (see [Translations](ui.md#translations)). Lonely Isle
adds a fifth place, Hermit's Camp.

## Surfaces

Most world surfaces use custom shaders in `shared/world/shaders/` paired with shared palette materials in
`shared/world/materials/` or scene-local materials (plain `StandardMaterial3D` exceptions are listed at the end of this
section). Macro structure that depends on object dimensions—masonry courses, planks, timber framing, barrel staves,
column flutes, dirt roads, rock strata—is computed per shader so resized boxes never stretch patterns. High-frequency
micro-detail (grass blades, pebbles, leaves, bark, stone grain) comes from baked seamless textures.

| Surface | Shader | Visual details |
|---|---|---|
| Walls, platform, ramp, stairs | `stone_masonry` | Offset stone courses fitted to box height, per-block tint/grain/chips, normal relief, ground dirt and moss |
| Hedge maze | `hedge_foliage` | Two-layer rotated leaves with deep interior gaps and displaced irregular sides |
| Crates, fence | `wood_planks` | Weathered planks with rings, grain, knots, gaps, crate frames/braces/nails, and 2.5 m fence posts |
| Columns, well | `stone_column` | Normal-mapped flutes, 0.8 m drums, smooth base, streaks, cracks, lichen, and moss (round masonry on the well) |
| Boulders, standing stones | `rock` | Triplanar (`triplanar.gdshaderinc`) grainy stone with veins, cracks, top lichen, and base moss |
| House walls | `timber_plaster` | Timber-framed plaster with stains, fine cracks, beams, and stone plinth |
| House and well roofs | `thatch` | Layered thatch rows with under-row shadows, slope straws, tied ridge, and moss |
| Tent, flap, banner | `canvas` | Woven panels with seams, folds, patches, and banner border/emblem |
| Barrels | `barrel` | Individual staves, rusty iron hoops, and plank lid |
| Logs, trunks, banner pole, sailboat | `bark` | Furrowed bark with base/north moss; charred smoldering campfire logs; the sailboat's smooth wood turns off the offset by the node position (`vary_by_position = false`), so its pattern moves with it |
| Tree crowns, bushes | `foliage` | Two-layer foliage on three planes with brighter tops; pine needles and autumn oak colors |
| Ground | `ground_grid` | Multi-scale grass and roads (see below); `island_ground.tres` disables `roads` |
| Mountain | `mountain` | Grass, dirt trail, and rock strata selected by vertex/face color |
| Well water, island lake | `water` | Gentle ripples (`lake_water.tres` uses lighter blue and `ripple = 0.55` vs. `0.35`) |

Masonry, plaster, plank, and cloth shaders read box half-sizes from unsubdivided `BoxMesh` corner vertices
(`abs(VERTEX)` passed via a `flat` varying) so pixel interpolation never flickers on half-course boundaries. Side
courses fit the box height in whole courses, and a side's top course is the edge of the top stones, so its joints
continue the top face's joints (the thin ramp slab is one such course). Hedge maze boxes instead subdivide every 25 cm
(`subdivide_*`) and displace vertices by world-space noise so adjacent edge vertices stay welded while physics keeps
plain box colliders.

**Ground (`ground_grid.gdshader`, `terrain.gdshaderinc`):** Combines baked 3.84 m micro-detail tiles (grass blades,
flowers, pebbles, normal relief) with a whole-level `ground_mask` for large grass patches and roads, fading through
mipmaps at distance. A 1 m / 5 m measurement grid is off by default; raise `grid_strength` on
`shared/world/levels/world/valley_ground.tres` (or `shared/world/levels/island/island_ground.tres`) to enable it.

Shared shader helpers live in `noise.gdshaderinc` and `leaves.gdshaderinc`. Only character equipment materials
(`shared/characters/materials/`) and glowing `crystal.tres` / `fire.tres` (`shared/world/materials/`) use plain
`StandardMaterial3D`.

## Baked textures

High-frequency patterns live as pre-baked seamless textures in `shared/world/textures/`, replacing expensive per-pixel
noise with fast texture lookups. Keep their import settings intact when replacing files, because alpha and color
channels pack shader data rather than plain albedo:

- **Seamless tiling:** Features wrap across tile borders (except `ground_mask`, which spans the entire 96 m
  ground once).
- **Shader-driven color:** Leaves, column stone, bark, and wood grain store masks and tint factors without baked colors
  so one leaf map serves oak, autumn oak, and hedge materials. Only grass, flowers, and pebbles bake color directly.
- **Baked relief:** Normal tilt is precomputed into two channels from height differences.
- **Import format:** Lossless WebP (preserving RGB under zero alpha), GPU-compressed (BPTC) with mipmaps and **Fix
  Alpha Border** disabled so alpha data stays untouched.

## The mountain and Windswept Peak

The 10 m mountain sits in the north-east corner (slopes extending beyond the fence), visible across the valley. Its 3 m
wide trail starts at the road end `(23, 0, -19)` and spirals 340° around the peak at a 12° grade. Flanking walls are
76° above and 60° below—unwalkable for physics (45° limit) and navigation (40° limit)—while `LedgeGuard` prevents
stepping off the trail. An LMB click on the summit from ground level routes 51 m along the trail in ~9.8 s.

The summit houses the Windswept Peak shrine (floating crystal altar, five standing stones, banner) and a
`PointOfInterest`.

The mountain mesh (`shared/world/levels/world/mountain/`) is heightmap-generated with flat-shaded face colors selecting
grass, trail dirt, or rock strata in `mountain.tres`, paired with an exact triangle collision shape (`*.res`). Three
geometric constraints ensure reliable pathfinding along the spiral:

- **Gentle inner turns:** Because the trail stays level across its width, the inner edge is steeper than the centerline.
  Turn radii stay broad (`9.5 → 7 m`) so the inner edge stays under 16° (avoiding voxel breaks at 0.075 m climb per
  0.25 m cell).
- **Flared trailhead:** Below 1 m elevation, the outer slope eases gently so the entrance never pinches narrower than
  the 0.5 m agent margin.
- **Level summit approach:** The final 3 m flatten to summit height so the trail joins the summit along a full strip
  rather than a single vertex.

Because the default camera looks from the south-east, the mountain occludes the hero along the back slope, demonstrating
`OccludedSilhouette` (see
[OccludedSilhouette](characters.md#occludedsilhouette-one-shape-the-weapon-outlined-a-rim)).

---

*This page matches Iso & Orbit 2.0.0.*
