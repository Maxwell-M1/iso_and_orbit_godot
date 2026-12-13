# Editing scenes in the editor

[← Documentation index](index.md)

The project's scenes are built to be authored directly in the Godot editor. Components link to sibling nodes through
**Inspector** properties, report invalid setups as live configuration warnings in the **Scene** dock, and preview
runtime framing, character models, portal signs, and solid prop sizes directly in the 3D viewport. Editor previews are
never saved into `.tscn` files, so they never show up in git diffs.

## Links and warnings

Components connect to collaborating nodes through exported properties (`PlayableHero.character`,
`GroundCharacter.drive`, `OccludedSilhouette.target`, etc.)—drag a node from the **Scene** dock into the **Inspector**
field to link it. Whenever a required reference is empty, a node sits in the wrong place (such as a `NavigationMover`
not directly under its body or a `LevelPortal` missing `target_level`), or an **Input Map** action is missing, a
warning icon appears beside the node in the **Scene** dock; hover over the icon to read the cause. Warnings update live
as you edit properties, reparent nodes, edit patrol curves, or adjust `LedgeGuard.max_drop` and `FallSettings`—no scene
reload required.

Because these component scripts are `@tool` scripts, they run validation and previews in the editor without running
gameplay input, physics, or timers, and without mutating saved scene data.

## The start level

`gdscript/main.tscn` holds `Levels` (`LevelHost`) with `World` as its child and `Levels.initial_level` set to `World`.
If `initial_level` is empty, `LevelHost` picks its first `Node3D` child; if multiple 3D children exist with
`initial_level` empty, a configuration warning appears in the **Scene** dock (see [Levels](systems/levels.md)).

## The camera in the editor

`Hero/CameraRig` previews the startup camera view live in the 3D viewport: positioned `focus_height` above `target`,
rotated to `start_yaw`, and pitched/distanced according to `start_zoom`, with `CameraArm` placing `Camera3D` at that
distance. Edit those properties in the **Inspector** to frame your starting shot immediately.

Because gameplay drives the rig's transform, `Camera3D`'s transform, and the arm's `length` (under a rig) every frame,
they behave as read-only previews in the editor: manual moves snap back, `CameraArm.length` is read-only under a rig,
and saving preserves the scene's original values so previews never appear in diffs. A rig with no `target` keeps its
authored editor position and previews yaw only.

To shape how the mouse wheel lowers and raises the camera, use the framing editor above **Framing** in the rig's
**Inspector**: its **Path from the top** slider moves this preview along the camera's path while you edit the pitch and
distance curves of a framing profile (see [The framing editor](systems/camera.md#the-framing-editor)). The framing
stand `gdscript/player/framing_stand/framing_stand.tscn` places objects of known size along the camera's view for
this, and **Cinematic Preview** in the 3D viewport's **Perspective** menu shows the view through the camera.

## Settings from the settings window

In the demo, `SettingsApplier` applies saved `user://settings.cfg` preferences over authored scene values, while scene
values act as the baseline defaults for untouched keys and **Reset all**. When tuning hero nodes in the **Inspector**,
disable `SettingsApplier.use_saved_settings` (and `DemoImageSettings.use_saved_settings` for level lighting) so saved
user settings do not override your scene edits at launch. `GameSettings` still applies the engine and rendering
preferences (see [Settings](settings.md)).

## Solid props

A solid prop is a scene whose root is `StaticProp` (`StaticBody3D` running `shared/world/props/static_prop.gd`). Its
visible meshes and `CollisionShape3D` nodes are grouped children so an LMB click in the 3D viewport selects the entire
prop:

- **Move** it by dragging its `StaticProp` root.
- **Resize** it via `dimensions` in the **Inspector** (meters along local axes), scaling meshes and collision shapes
  together. Leaving an axis at `0` keeps its authored size (for example, raise only Y to stretch a column taller). Do
  not scale the root or child nodes—scaling the root triggers a configuration warning.
- **Align fence sections** by matching the `End` marker of one section to the next section's `Start` marker.
  A `Marker3D` directly under the prop root follows changes to `dimensions` and does not affect the prop's natural size.
- **Recolor** a prop with `surface_material` if its meshes have no materials. For props with imported models, leave it
  empty and choose a scene with the finish you want, such as `trees/oak_autumn.tscn`. To make a new finish, follow
  the [model import rules](../../shared/README.md#core-principles).

Interaction areas (`Interactable`, `LevelPortal`, `PointOfInterest`) keep their own authored reach: their shapes do not
count toward the prop's natural size, and `dimensions` does not resize them. Place them outside moving visual branches.
The demo's lever and brazier follow the same whole-prop contract: their solid shapes belong to their own prefabs, and
the level sets only their placement and `Lever.brazier`.

Shared prop scenes live in `shared/world/props/`: `solid_box.tscn` (walls, crates, platform, ramp), `campfire.tscn`,
`barrel/barrel.tscn`, `house/house.tscn`, `well/well.tscn`, `tent/tent.tscn`, `trees/grove_tree.tscn` (plus forest
trees and bush under `trees/`), `stones/*.tscn`, `signal_fire/signal_fire.tscn`, and `teleport_pad/teleport_pad.tscn`
(the bush has no collision).

Select the root of a `StaticProp` to change the size of one placement. Editing the prop scene itself updates every
instance. One-off geometry lives in the level's folder (`shared/world/levels/world/` or `shared/world/levels/island/`).
The hedge maze uses fixed mesh sizes because the foliage shader needs vertices every 25 cm.

Editing child parts inside a `StaticProp` updates its natural bounds automatically (axes with `dimensions = 0` adopt
the new size; non-zero axes keep their target size). When authoring a brand-new `StaticProp`, select its root and click
the **Group Selected Node(s)** button in the **3D viewport toolbar** so viewport clicks select the whole prop.
Resizing creates per-instance shape copies at load/startup without dirtying the saved scene; non-uniformly stretched
spheres/capsules convert to stretched convex shapes.

Keep animated parts beneath a plain `Node3D` anchor so `StaticProp` resizes the anchor rather than an animating node
(for example, `CrystalAnchor/Crystal` on Windswept Peak and `HandleAnchor/Handle` on the lever).

Whenever you add, move, resize, or delete a collider prop, rebake the navigation mesh (see
[Rebaking the navigation mesh](systems/world-and-navigation.md#rebaking-the-navigation-mesh)).

## Patrols

To edit the Knight's patrol in Green Vale, open `shared/world/levels/world/world.tscn` and select `Routes/KnightPatrol`
(`Path3D`) in the **Scene** dock. Edit its curve in the 3D viewport using Godot's curve tools: to round a corner, click
**Select Control Points** in the **3D viewport toolbar** and Shift-drag out from a point to pull Bézier handles. Keep
the curve clear of hedges by roughly the character's width because patrolling steers directly along the curve without
pathfinding. `NavigationRegion3D/Characters/Knight` (`gdscript/npc/knight_patrol.tscn`) references the curve through
its **Route** property; approaches from his resting spot to point 0 and back use navigation pathfinding. On Lonely
Isle, `island_patrol.tscn` follows `Routes/IslandPatrol`. An empty route or a `Path3D` placed inside the character
shows a configuration warning on the patrol root.

In the editor, `PatrolActor` previews its model and overhead name without writing them into the scene. Configure
**Model Scene**, **Speaker Name**, and **Blocked Line** on the root in the **Inspector**. To tune patrol behavior,
right-click the instance in the **Scene** dock, enable **Editable Children**, select `Character/PatrolController`, and
edit **Cycle Wait** (10 s), **Waypoint Wait**, **Blocked Delay** (2.5 s for the Knight), **Blocking Distance** (1 m),
and **Blocking Angle** (25°); see [PatrolController](systems/locomotion.md#patrolcontroller-walking-a-route).

## Lever, brazier, and boat

The lever and brazier prefabs are `shared/world/levels/world/brazier/brazier_lever.tscn` and `start_brazier.tscn`;
their scripts and the boat (`boat.tscn`) live in `gdscript/things/`. In Green Vale, `Things/Lever.brazier` points to
`Things/Brazier`. The lever's `Interactable` (`addons/iso_orbit/interactables/`) sets `prompt_text`, `user_group`,
`cursor_shape`, and `interaction_range` (or `proximity_area`), while its `ClickShape` child defines the hover/click
volume. Set initial `on` and `lit` values in the **Inspector** (handle animation and flame/light changes run at runtime
without modifying the prefab in the editor).

On Lonely Isle, `Things/Boat.route` points to `Routes/BoatRoute` (`Path3D`). Keep the curve closed for continuous
looping; configure `speed` (m/s) and starting `progress` (m along the curve). Its `Sailing` child advances progress
during play; the boat is visual only and has no collision.

## Checking editor tooling

Headless `tests/run_checks.gd` exercises gameplay only; editor `@tool` behavior has its own in-editor test scene. Open
`tests/editor_tool_checks.tscn` in Godot, select its root in the **Scene** dock, and click **Run Checks** in the
**Inspector**. Outcomes appear in **Status** and **Results** (not saved into the scene), in **Output**, and in
`.godot/editor_tool_checks/results.json`. Temporary scenes are written only inside `.godot/editor_tool_checks/`
(cleared on every run), leaving all project scenes and user settings untouched (see
[Checks in the editor](testing.md#checks-in-the-editor)).

---

*This page matches Iso & Orbit 2.0.0.*
