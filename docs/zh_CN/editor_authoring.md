<!-- translation of docs/en/editor_authoring.md @ 2ff0310b150e -->
# 在编辑器中编辑场景

[← 文档目录](index.md)

> 本文是[英文原文](../en/editor_authoring.md)的翻译。两者不一致时，以英文版为准。

本项目的场景专为直接在 Godot 编辑器中编辑而设计。各组件通过 **Inspector**（检查器）属性连接同级节点，在 **Scene**（场景）面板中以实时配置警告报告无效配置，并直接在 3D 视口中预览运行时镜头构图、角色模型、传送门标牌和实体道具尺寸。编辑器预览绝不会保存到 `.tscn` 文件中，因此从不出现在 git 差异里。

## 引用与警告

各组件通过导出属性连接到协作节点（`PlayableHero.character`、`GroundCharacter.drive`、`OccludedSilhouette.target` 等）——只需将节点从 **Scene**（场景）面板拖入 **Inspector**（检查器）字段即可建立关联。每当必需的引用为空、节点位置不对（例如 `NavigationMover` 未直接位于其身体节点下方，或 `LevelPortal` 缺少 `target_level`），或缺少某个 **Input Map**（输入映射）动作时，**Scene**（场景）面板中该节点旁就会出现警告图标；将鼠标悬停在图标上即可查看原因。编辑属性、重新挂载父节点、编辑巡逻曲线或调整 `LedgeGuard.max_drop` 与 `FallSettings` 时，警告都会实时更新，无需重新加载场景。

由于这些组件脚本是 `@tool` 脚本，它们在编辑器中运行校验与预览时不会执行玩法输入、物理或计时器，也不会修改已保存的场景数据。

## 起始关卡

`gdscript/main.tscn` 包含 `Levels`（`LevelHost`），其子节点为 `World`，且 `Levels.initial_level` 设为 `World`。如果 `initial_level` 为空，`LevelHost` 会选择其第一个 `Node3D` 子节点；如果在 `initial_level` 为空时存在多个 3D 子节点，**Scene**（场景）面板中会显示配置警告（见[关卡](systems/levels.md)）。

## 编辑器中的相机

`Hero/CameraRig` 会在 3D 视口中实时预览启动时的相机视角：定位在 `target` 上方 `focus_height` 处，按 `start_yaw` 旋转，并根据 `start_zoom` 设定相机俯仰角（pitch）与距离，同时由 `CameraArm` 将 `Camera3D` 放置在该距离处。在 **Inspector**（检查器）中编辑这些属性即可立刻构图。

由于游戏运行时每帧都会驱动相机支架的变换、`Camera3D` 的变换以及相机臂的 `length`（在支架下时），它们在编辑器中表现为只读预览：手动移动会自动弹回，支架下的 `CameraArm.length` 为只读，保存场景时会保留场景原有数值，使预览绝不会出现在差异中。未设置 `target` 的相机支架会保持你在编辑器中摆放的位置，并仅预览偏航角。

若要调整鼠标滚轮压低和抬高相机的方式，请使用支架 **Inspector**（检查器）中 **Framing** 上方的取景编辑器：在你编辑取景配置的俯仰角与距离曲线时，它的 **Path from the top**（自上而下的路径）滑块会让这一预览沿相机的路径移动（见[取景编辑器](systems/camera.md#取景编辑器)）。为此，取景测试台 `gdscript/player/framing_stand/framing_stand.tscn` 沿相机视线摆放了已知尺寸的物体，而 3D 视口 **Perspective**（透视）菜单中的 **Cinematic Preview**（效果预览）会显示透过相机看到的画面。

## 来自设置窗口的设置

在演示项目中，`SettingsApplier` 会将 `user://settings.cfg` 中保存的偏好覆盖到场景中配置好的数值上，而场景数值则作为未修改项与**全部重置**的基准默认值。在 **Inspector**（检查器）中调试英雄节点时，请关闭 `SettingsApplier.use_saved_settings`（调试关卡光照时也关闭 `DemoImageSettings.use_saved_settings`），防止启动时已保存的用户设置覆盖你在场景中所做的修改。`GameSettings` 仍会应用引擎和渲染偏好（见[设置](settings.md)）。

## 实体道具

实体道具是以 `StaticProp`（挂载 `shared/world/props/static_prop.gd` 的 `StaticBody3D`）为根节点的场景。其可见网格与 `CollisionShape3D` 节点均已编组为子节点，因此在 3D 视口中左键点击即可选中整个道具：

- **移动：** 拖动其 `StaticProp` 根节点。
- **缩放尺寸：** 在 **Inspector**（检查器）中通过 `dimensions`（沿局部轴的米数）调整，网格与碰撞形状会同步缩放。将某轴留为 `0` 可保留其制作时的原始尺寸（例如仅增大 Y 轴即可拉高石柱）。不要直接缩放根节点或子节点——缩放根节点会触发配置警告。
- **对齐围栏段**时，将一段的 `End` 标记与下一段的 `Start` 标记重合。道具根节点的直接子节点 `Marker3D` 会随 `dimensions` 的变化而移动，且不会影响道具的原始尺寸。
- **更换材质**时，如果网格自身没有材质，可以使用 `surface_material`。如果道具使用导入的模型，请将该字段留空并选择具有所需外观的场景，例如 `trees/oak_autumn.tscn`。制作新外观时请遵循[模型导入规则](../../shared/README.zh_CN.md#核心原则)。

交互区域（`Interactable`、`LevelPortal`、`PointOfInterest`）保持各自配置的作用范围：它们的形状不计入道具的自然尺寸，`dimensions` 也不会调整它们的大小。请将它们放在会移动的视觉分支之外。演示中的拉杆和火盆遵循相同的整体道具约定：它们的实体形状属于各自的预制体，关卡仅设置它们的摆放位置和 `Lever.brazier`。

共享道具场景位于 `shared/world/props/`：`solid_box.tscn`（墙体、木箱、平台、坡道）、`campfire.tscn`、`barrel/barrel.tscn`、`house/house.tscn`、`well/well.tscn`、`tent/tent.tscn`、`trees/grove_tree.tscn`（以及 `trees/` 下的森林树木和灌木）、`stones/*.tscn`、`signal_fire/signal_fire.tscn` 与 `teleport_pad/teleport_pad.tscn`（灌木没有碰撞）。

要单独调整某个实例的尺寸，请选择 `StaticProp` 的根节点。编辑道具场景本身会更新所有实例。关卡专属的几何体保存在各自的关卡文件夹中（`shared/world/levels/world/` 或 `shared/world/levels/island/`）。树篱迷宫使用固定尺寸的网格，因为枝叶着色器需要每隔 25 厘米就有一个顶点。

编辑 `StaticProp` 内部子部件会自动更新其自然边界（`dimensions = 0` 的轴采用新尺寸；非零轴保持目标尺寸）。制作全新的 `StaticProp` 时，请选中根节点并点击 3D 视口工具栏中的 **Group Selected Node(s)**（编组所选节点）按钮，这样在视口中点击即可选中整个道具。调整尺寸会在加载／启动时为每个实例创建独立的形状拷贝，不会弄脏已保存的场景；非均匀拉伸的球体／胶囊体会转换为拉伸后的凸多面体形状。

请将带动画的部件放在普通 `Node3D` 锚点节点之下，这样 `StaticProp` 调整的是锚点而非正在播放动画的节点（例如风啸峰上的 `CrystalAnchor/Crystal` 和拉杆上的 `HandleAnchor/Handle`）。

每当添加、移动、缩放或删除带碰撞的道具后，请重新烘焙导航网格（见[重新烘焙导航网格](systems/world-and-navigation.md#重新烘焙导航网格)）。

## 巡逻

如需编辑翠谷中骑士的巡逻路线，请打开 `shared/world/levels/world/world.tscn` 并在 **Scene**（场景）面板中选中 `Routes/KnightPatrol`（`Path3D`）。在 3D 视口中使用 Godot 的曲线工具编辑路径：如需圆滑拐角，请点击 3D 视口工具栏中的 **Select Control Points**（选择控制点），按住 Shift 从控制点向外拖动以拉出贝塞尔手柄。由于巡逻沿曲线直接引导而不走寻路，请使曲线与树篱保持约一个角色宽度的距离。`NavigationRegion3D/Characters/Knight`（`gdscript/npc/knight_patrol.tscn`）通过其 **Route** 属性引用该曲线；从休息位置前往 0 号点以及返回的往返路段使用导航寻路。在孤岛上，`island_patrol.tscn` 跟随 `Routes/IslandPatrol`。若路线为空或把 `Path3D` 放进了角色节点内部，巡逻根节点上会显示配置警告。

在编辑器中，`PatrolActor` 会预览其模型和头顶名称，且不将其写入场景。可在 **Inspector**（检查器）中于根节点上配置 **Model Scene**、**Speaker Name** 和 **Blocked Line**。如需调整巡逻行为，请在 **Scene**（场景）面板右键点击实例、启用 **Editable Children**（子节点可编辑）、选中 `Character/PatrolController`，然后编辑 **Cycle Wait**（10 秒）、**Waypoint Wait**、**Blocked Delay**（骑士为 2.5 秒）、**Blocking Distance**（1 米）和 **Blocking Angle**（25°）；详见 [PatrolController：沿路线巡逻](systems/locomotion.md#patrolcontroller沿路线巡逻)。

## 拉杆、火盆与小船

拉杆和火盆的预制体是 `shared/world/levels/world/brazier/brazier_lever.tscn` 和 `start_brazier.tscn`；它们的脚本以及小船（`boat.tscn`）位于 `gdscript/things/`。在翠谷中，`Things/Lever.brazier` 指向 `Things/Brazier`。拉杆的 `Interactable`（`addons/iso_orbit/interactables/`）配置 `prompt_text`、`user_group`、`cursor_shape` 和 `interaction_range`（或 `proximity_area`），其 `ClickShape` 子节点定义悬停／点击体积。在 **Inspector**（检查器）中设置初始的 `on` 和 `lit` 值（手柄动画以及火焰／灯光变化均在运行时执行，不会在编辑器中修改预制体）。

在孤岛上，`Things/Boat.route` 指向 `Routes/BoatRoute`（`Path3D`）。保持曲线闭合即可持续循环航行；可配置 `speed`（米/秒）和起始 `progress`（沿曲线的米数）。其 `Sailing` 子节点在游戏运行时推进进度；小船只是视觉对象，没有碰撞。

## 检查编辑器工具

无头测试 `tests/run_checks.gd` 仅验证玩法逻辑；编辑器 `@tool` 行为拥有专属的编辑器内测试场景。在 Godot 中打开 `tests/editor_tool_checks.tscn`，在 **Scene**（场景）面板选中根节点，然后在 **Inspector**（检查器）中点击 **Run Checks**。结果会显示在 **Status** 和 **Results**（不会保存到场景中）、**Output**（输出）面板以及 `.godot/editor_tool_checks/results.json` 中。临时场景只写入 `.godot/editor_tool_checks/`（每次运行时清空），绝不改动任何项目场景或用户设置（见[在编辑器中进行检查](testing.md#在编辑器中进行检查)）。

---

*本页对应 Iso & Orbit 2.0.1。*
