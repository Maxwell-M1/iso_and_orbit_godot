<!-- translation of docs/en/systems/world-and-navigation.md @ 8498e931380c -->
# 世界与导航

[← 文档目录](../index.md)

> 本文是[英文原文](../../en/systems/world-and-navigation.md)的翻译。两者不一致时，以英文版为准。

演示项目从翠谷（`shared/world/levels/world/world.tscn`）开始。一条土路从起点火盆通往远古石环，石柱缺口正对着山坡上的信号塔；石环旁的水晶传送阵通往孤岛。关卡切换与布局说明见[演示项目的关卡](levels.md#演示项目的关卡)。

## 物理层与导航

障碍物是位于物理层 1（`world`）的 `StaticBody3D` 节点，移动中的角色位于层 2（`characters`），仅阻挡相机的物体位于层 3（`camera`），隐形边界墙位于层 4（`bounds`），可点击的可交互体积位于层 5（`interactables`）；详见[物理层](../project-setup.md#物理层)。导航网格从层 1 的碰撞体烘焙生成（孤岛上还包括层 4），代理半径设为 0.5 米——比英雄的 0.35 米胶囊更宽——以便路线在拐角处留出舒适余量。

| Inspector 分组 → 属性 | 脚本属性 | 演示项目值 | 原因 |
|---|---|---|---|
| **Agents → Radius** | `agent_radius` | `0.5 m` | 使路径围绕 0.35 米胶囊体与拐角保持余量 |
| **Agents → Height** | `agent_height` | `1.75 m` | 演示项目预烘焙值；带天花板的新关卡请至少使用完整胶囊高度（`1.8 m`） |
| **Agents → Max Climb** | `agent_max_climb` | `0.3 m`（12 格） | 与 `GroundCharacter.max_step_height` 保持一致 |
| **Agents → Max Slope** | `agent_max_slope` | `40°` | 低于 `floor_max_angle`（45°），避免把陡峭山壁纳入导航网格 |
| **Cells → Cell Height** | `cell_height` | `0.025 m` | 适用于楼梯的精细垂直分辨率；必须与 `navigation/3d/default_cell_height` 一致 |
| **Cells → Cell Size** | `cell_size` | `0.25 m` | 水平烘焙分辨率；必须与 `navigation/3d/default_cell_size` 一致 |
| **Geometry → Parsed Geometry Type** | `geometry_parsed_geometry_type` | `Static Colliders` | 烘焙物理碰撞体（包括无网格的隐形墙），而非视觉网格 |
| **Geometry → Collision Mask** | `geometry_collision_mask` | 层 1（孤岛：层 1 和层 4） | 包含世界障碍物和孤岛边界；排除移动角色 |
| **Geometry → Source Geometry Mode** | `geometry_source_geometry_mode` | `Group With Children`（翠谷）/ `Root Node Children`（孤岛） | 翠谷将 `World` 标记在 `navigation_mesh_source_group` 中，使位于 `NavigationRegion3D` 之外的实体可交互道具也会参与烘焙 |
| **Filters → Walkable Low Height Spans** | `filter_walkable_low_height_spans` | 演示项目中为**关闭** | 在带天花板的新关卡中请开启（**启用**），以排除低于 **Agents → Height** 的低矮空间 |

**保持导航与物理一致：** 将 **Agents → Max Climb** 设为不超过 `GroundCharacter.max_step_height`（0.3 米），并将 **Agents → Max Slope** 设为不陡于 `CharacterBody3D.floor_max_angle`（40° 对比 45°），然后重新烘焙。由于体素栅格化会把几何体舍入到单元格边界，请务必在游戏内实测最高可攀爬台阶与最低不可跨越落差（演示项目验证了 0.2 米台阶并拦截 0.4 米方块）。精细的 0.025 米垂直单元格能清晰区分这两种高度。

对于带有天花板的新关卡，请将 **Agents → Height** 设为至少等于完整胶囊高度（1.8 米），启用 **Filters → Walkable Low Height Spans**，并将天花板碰撞体纳入烘焙。请记住 `CharacterHover` 会将视觉模型抬高到胶囊体上方，因此还需单独检查视觉模型与天花板的净空。如果修改了胶囊半径，请同步更新 **Agents → Radius**、测试狭窄通道并重新烘焙。

请始终让导航地图与每个 `NavigationMesh` 在 **Cell Height**（**Project → Project Settings → General → Navigation → 3D → Default Cell Height**（项目 → 项目设置 → 常规 → 导航 → 3D → 默认单元格高度）中的 `0.025 m`）和 **Cell Size**（`0.25 m`，`default_cell_size`）上保持同步。体素化细节见 Godot 的 [NavigationMesh 文档](https://docs.godotengine.org/en/stable/classes/class_navigationmesh.html)。

烘焙后的 `NavigationMesh` 会略高于物理地面；`NavigationMover` 在水平 XZ 平面上追踪路点，而垂直高度由物理系统控制。物理层负责过滤烘焙输入，而 `NavigationRegion3D` 的导航层和 `NavigationMover.navigation_layers` 负责过滤运行时的路径查询。

当不存在有效路径时，`NavigationMover` 会回退为直线移动；无法到达的目标也可能产生一条在点击位置之前提前结束的部分路径。在调整移动参数之前，请先在编辑器顶部菜单栏开启 **Debug → Visible Navigation**（调试 → 显示导航）检查网格，并在游戏内开启 **设置 (F10) → 界面 → 角色路径线**（见 [NavigationMover](locomotion.md#navigationmover)）。

## 重新烘焙导航网格

每个关卡都把预烘焙的 `NavigationMesh` 直接保存在各自的场景中（`shared/world/levels/world/world.tscn` 和 `shared/world/levels/island/island.tscn`）；游戏不会在运行时烘焙网格。只要修改了关卡几何体，就必须重新烘焙其导航网格。翠谷使用 **Group With Children**（在 `World` 上设置 `navigation_mesh_source_group`）以纳入 `NavigationRegion3D` 之外的实体道具；孤岛使用 **Root Node Children** 并勾选层 1 和层 4。

**何时需要重新烘焙：** 添加、移动、删除或缩放层 1（`world`）上的任何碰撞体之后——包括岩石、木箱、墙壁、树木、`StaticProp` 实例（含修改 `dimensions`）、静止 NPC 或地形——以及在孤岛上修改层 4（`bounds`）边界墙之后。纯视觉修改、层 3（`camera`）相机阻挡体、层 2 移动角色或 `Area3D` 触发器则无需重新烘焙。跳过重新烘焙会导致路径穿过已移位的障碍物，或绕开已经腾空的区域。

**编辑器操作步骤：**

1. 打开关卡场景（`world.tscn` 或 `island.tscn`）。
2. 在 **Scene**（场景）面板中选中 `NavigationRegion3D`。
3. 点击 **3D 视口工具栏**（3D 编辑器顶部）中的 **Bake NavigationMesh**（烘焙 NavigationMesh）。片刻后蓝色的导航覆盖层即会更新——在障碍物周围留出 0.5 米边距，并填补腾出的空间。
4. 保存场景（Ctrl+S），将更新后的 `NavigationMesh` 写入场景文件。

要查看或修改烘焙设置，请在 **Scene**（场景）面板中选中 `NavigationRegion3D`，并展开 **Inspector**（检查器）中的 **NavigationRegion3D → Navigation Mesh**。

重新烘焙演示项目关卡后，请运行无头测试（见[测试](../testing.md)）以确认所有路线仍然通过。要在从编辑器运行游戏时实时检查导航，请在编辑器顶部菜单栏启用 **Debug → Visible Navigation**（调试 → 显示导航），并在游戏内启用 **设置 (F10) → 界面 → 角色路径线**。

## 关卡内容

- **中心（出生区域）：** 周围分布着一圈残破石柱、面向出生点的 U 形寻路陷阱、带缺口的长墙、木箱、树林、树篱迷宫，以及一座 1.6 米高的平台（西侧为坡道，东侧为七级 0.2 米台阶，踏面 0.4 米，整座楼梯为单一静态刚体）。自动化测试依赖这些布局位置。
- **道路：** 从南侧栅栏穿过墙体缺口延伸至出生点、登山口、遗迹、营地、坡道和农庄的土路。道路由 `shared/world/shaders/terrain.gdshaderinc` 中的 `ROADS` 程序化绘制（同时作用在地面和山脚草地上），不产生玩法效果。登山口从西侧进入，正东方向是一处 4 米高的垂直悬崖。
- **道具（`shared/world/props/`）：** 外围森林与西北树林（`trees/`）、灌木、原石巨砾（`stones/`）、东部的旅人营地（帐篷、摇曳的篝火、木桶）以及西南部的井边农庄（木屋和水井）。
- **山峰：** 东北方向一座高 10 米的山峰，仅有一条螺旋山路通往山顶。
- **拉杆与火盆：** 出生点旁的两个独立 `StaticProp` 预制件（`shared/world/levels/world/brazier/`），均已烘焙进导航网格。拉杆的 `Interactable` 负责驱动悬停高亮、远距离左键点击和近距离操作提示，而单独的圆柱碰撞体阻止角色踩上拉杆底座；拉动拉杆可点燃或熄灭火盆的火焰与光源。孤岛上的视觉小船见[演示项目的关卡](levels.md#演示项目的关卡)。
- **十种英雄外观：** 沿南墙缺口以东排成一排并标有编号（见[英雄外观](characters.md#英雄外观)）。

所有实体道具都以 `StaticProp` 为根节点：移动时请拖动其根节点，需要缩放时通过 `dimensions` 同时调整模型和碰撞体（见[实体道具](../editor_authoring.md#实体道具)）。翠谷和孤岛共用 `shared/world/props/stones/` 中带凸包碰撞的巨砾。在关卡中编辑道具实例后，请重新烘焙导航网格。由于回归测试依赖演示关卡中特定的障碍物坐标，自定义布局建议建在独立关卡中，或在修改演示几何体时同步更新测试。

### 地点与 NPC

翠谷中有四个 `PointOfInterest` 区域，首次进入时会弹出“发现地点：…”横幅。各地标旁站立着带头顶 `Label3D` 名称的静止 NPC；骑士则会从农庄出发巡逻。

| 地点 | 位置 | NPC |
|---|---|---|
| 风啸峰 | 山顶（东北方向） | 水晶祭坛旁的巫师 |
| 旅人营地 | 东侧（帐篷、篝火、木桶） | 篝火旁的游侠和矮人 |
| 井边农庄 | 西南侧（木屋、水井） | 穿过树篱迷宫往返巡逻的骑士 |
| 远古石环 | 残破石柱环（出生点西北方向） | 祭坛旁的盗贼 |

静止 NPC 是位于 `World/NavigationRegion3D/Characters` 下的层 1 `StaticBody3D` 胶囊体，以便导航路线绕过他们。骑士是层 2 的 `PatrolActor`，沿 `World/Routes/KnightPatrol` 穿过树篱迷宫再折返，每轮之间暂停 10 秒（见 [PatrolController](locomotion.md#patrolcontroller沿路线巡逻)）。在他前方 1 米内挡路会让他暂停巡逻并平滑转向挡路者；持续 2.5 秒后他会说出一句字幕台词。在孤岛上，一名巡逻游侠会在 `Arrival` 附近沿短环线行走，每个路点停留 1 秒。地标触发区域位于 `World/Places` 下（风啸峰位于 `mountain.tscn` 内部）。

**添加新地点：** 在任意关卡中添加一个 `PointOfInterest`（包含层 2 的 `collision_mask`、`CollisionShape3D` 以及 `title` 的 `Area3D`）。`DiscoveryToast` 会通过 `points_of_interest` 分组自动发现所有地点，无需手动连线信号。记得将 `title` 加入 `l10n/ui/*.po`（见[翻译](ui.md#翻译)）。孤岛增加了第五个地点：隐士营地。

## 表面材质

大多数世界表面使用 `shared/world/shaders/` 中的自定义着色器，搭配 `shared/world/materials/` 中的共享调色板材质或场景本地材质（使用普通 `StandardMaterial3D` 的例外列于本节末尾）。依赖物体尺寸的宏观结构——石砌层、木板、木构架、桶板、柱槽、土路、岩层——均在着色器中按尺寸计算，因此缩放方块绝不会拉伸纹理。高频微观细节（草叶、碎石、树叶、树皮、石纹）则来自预先烘焙的无缝贴图。

| 表面 | 着色器 | 视觉细节 |
|---|---|---|
| 墙体、平台、坡道、楼梯 | `stone_masonry` | 适配方块高度的错缝石块、逐块色差/纹理/缺口、法线浮雕、底部泥土与青苔 |
| 树篱迷宫 | `hedge_foliage` | 带深色内部缝隙与不规则位移边缘的双层旋转叶片 |
| 木箱、栅栏 | `wood_planks` | 带年轮、木纹、节疤、板缝、箱框/斜撑/钉子的风化木板，以及 2.5 米栅栏立柱 |
| 石柱、水井 | `stone_column` | 法线贴图凹槽、0.8 米柱鼓、平滑底座、水渍、裂纹、地衣与青苔（水井采用环形石砌） |
| 巨砾、立石 | `rock` | 三平面映射（`triplanar.gdshaderinc`）颗粒岩石，带石脉、裂纹、顶部地衣和底部青苔 |
| 房屋墙壁 | `timber_plaster` | 带污渍、细裂纹、木梁和石质勒脚的木构灰泥墙 |
| 房屋与水井屋顶 | `thatch` | 带层下阴影、斜坡稻草、捆扎屋脊和青苔的分层茅草 |
| 帐篷、门帘、旗帜 | `canvas` | 带接缝、褶皱、补丁及旗边/徽章的织布拼接 |
| 木桶 | `barrel` | 独立桶板、生锈铁箍与木板桶盖 |
| 圆木、树干、旗杆、帆船 | `bark` | 带底部/北侧青苔的沟壑树皮；阴燃焦黑的篝火圆木；帆船的光滑木材关闭了按节点位置的偏移（`vary_by_position = false`），因此其图案随船一起移动 |
| 树冠、灌木 | `foliage` | 分布于三个平面的双层枝叶，顶部更亮；涵盖松针和秋色橡树 |
| 地面 | `ground_grid` | 多尺度草地与道路（见下文）；`island_ground.tres` 禁用了 `roads` |
| 山峰 | `mountain` | 根据顶点/面颜色切换草地、土路与岩层 |
| 井水、孤岛湖水 | `water` | 轻柔水波（`lake_water.tres` 采用更浅的蓝色，且 `ripple = 0.55`，对比井水的 `0.35`） |

石砌、灰泥、木板和布料着色器从未细分 `BoxMesh` 的角点顶点读取方块半尺寸（通过 `flat` varying 传递 `abs(VERTEX)`），因此像素插值绝不会在半层接缝处闪烁。侧面的砖层以整层铺满方块高度，侧面最上面一层就是顶面石块的边缘，因此它的砖缝延续顶面的砖缝（较薄的坡道板就是这样的一层）。树篱迷宫方块则每隔 25 厘米细分一次（`subdivide_*`），并按世界空间噪声偏移顶点，使相邻边缘顶点保持焊接，同时物理上仍保留简单的方块碰撞体。

**地面（`ground_grid.gdshader`、`terrain.gdshaderinc`）：** 将 3.84 米的烘焙微观细节平铺贴图（草叶、野花、碎石、法线浮雕）与覆盖整张关卡的 `ground_mask`（大块草坪与道路）相结合，并在远处通过 mipmap 过渡。1 米 / 5 米测量网格默认关闭；提高 `shared/world/levels/world/valley_ground.tres`（或 `shared/world/levels/island/island_ground.tres`）上的 `grid_strength` 即可启用。

共享着色器辅助函数位于 `noise.gdshaderinc` 和 `leaves.gdshaderinc`。只有角色装备材质（`shared/characters/materials/`）以及发光的 `crystal.tres` / `fire.tres`（`shared/world/materials/`）使用了普通 `StandardMaterial3D`。

## 烘焙贴图

高频图案以预烘焙无缝贴图的形式存放在 `shared/world/textures/` 中，用高速纹理采样替代昂贵的逐像素噪声计算。替换这些文件时请保持其导入设置不变，因为它们的透明通道与颜色通道打包了着色器数据，而非单纯的反照率颜色：

- **无缝平铺：** 图案跨越贴图边界首尾相接（`ground_mask` 除外，它一次性覆盖整片 96 米地面）。
- **着色器驱动配色：** 树叶、柱石、树皮和木纹贴图仅存储遮罩与色调系数而不烘焙固定颜色，因此同一张树叶贴图可同时用于橡树、秋橡和树篱材质。只有草地、野花和碎石直接烘焙颜色。
- **烘焙浮雕：** 法线倾斜度由高度差预先计算并存入两个通道中。
- **导入格式：** 无损 WebP（在零 Alpha 区域也保留 RGB 数据）、带 mipmap 的 GPU 压缩（BPTC），并关闭 **Fix Alpha Border**，以确保 Alpha 数据不被篡改。

## 山峰与风啸峰

这座 10 米高的山峰矗立在东北角（山坡延伸至栅栏之外），在翠谷各处都清晰可见。3 米宽的山路从土路尽头 `(23, 0, -19)` 起步，以 12° 坡度围绕山峰盘旋 340°。两侧山壁上方陡达 76°、下方达 60°——超出物理上限（45°）和导航上限（40°）而无法行走——同时 `LedgeGuard` 可防止角色踏出山路边缘。在平地左键点击山顶，角色会沿山路走完 51 米路程，约耗时 9.8 秒。

山顶坐落着风啸峰祭坛（悬浮水晶祭坛、五根立石、旗帜）以及一处 `PointOfInterest`。

山体网格（`shared/world/levels/world/mountain/`）由高度图生成，利用平面着色的面颜色在 `mountain.tres` 中切换草地、山路土石或岩层，并配以精确的三角形碰撞形状（`*.res`）。三项几何约束确保螺旋山路上的寻路稳定可靠：

- **平缓的内弯：** 由于山路横截面保持水平，内侧边缘比中心线更陡。转弯半径保持足够宽阔（`9.5 → 7 m`），使内侧坡度低于 16°（避免在 0.25 米单元格上每步爬升 0.075 米时产生体素断裂）。
- **外扩的登山口：** 在 1 米海拔以下，外侧坡面平缓展开，避免入口被压缩到窄于 0.5 米的代理边距。
- **平整的山顶衔接：** 最后 3 米放平至山顶高度，让山路沿完整带宽接入山顶，而非仅靠单个顶点相连。

由于默认相机从东南方向望去，山峰会在背坡遮挡英雄，正好展示 `OccludedSilhouette` 的效果（见 [OccludedSilhouette](characters.md#occludedsilhouette整体剪影武器轮廓与外缘描边)）。

---

*本页对应 Iso & Orbit 2.0.1。*
