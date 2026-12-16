<!-- translation of shared/README.md @ 64526a721076 -->
# 共享资源布局（`shared/`）

[English](README.md) · [Español](README.es.md) · [日本語](README.ja.md) · [Português (Brasil)](README.pt_BR.md) · [Русский](README.ru.md) · [Türkçe](README.tr.md) · **简体中文**

> 本文是[英文原文](README.md)的翻译。两者不一致时，以英文版为准。

这些规则规定 `shared/` 中的演示资源放在哪里，以及它们可以引用什么。`tests/resource_checks.gd` 检查依赖方向、未使用的资源、被覆盖的材质、模型导入设置、对已导入模型内部的修改、纹理格式与尺寸，以及 `shared/world/materials/` 中 `.tres` 文件的数量；其余规则由人工遵守。项目需要时即可调整布局（见[调整布局](#调整布局)）。

## 核心原则

1. **二次使用规则（先本地，后共享）。**
   - 只被一个模型、区域或关卡使用的资源，放在其所有者旁边。
   - 一旦有第二个独立对象或关卡需要它，就将其移入共享库（`props/`、`materials/`、`textures/`、`shaders/`）。
2. **严格的依赖方向（具体 → 通用）。** 引用只能从 `levels/<level>/` 指向 `props/`，再指向 `materials/`，再指向 `textures/` 和 `shaders/`。检查会读取 `shared/` 中场景、资源、脚本、着色器和模型导入设置里的每个 `res://` 路径：
   - `shared/world/props/` 从不引用 `shared/world/levels/`；
   - `shared/world/materials/` 从不引用 `levels/` 或 `props/`；
   - `shared/world/textures/` 和 `shared/world/shaders/` 从不引用 `levels/`、`props/` 或 `materials/`；
   - `shared/world/lighting/` 从不引用 `levels/` 或 `props/`；
   - `shared/characters/`、`shared/audio/` 和 `shared/ui/` 从不引用 `shared/world/levels/`；
   - `shared/` 中的任何文件都不引用 `gdscript/`，但检查中列出、[已知问题](../docs/zh_CN/known-issues.md#项目文件)中说明的少数文件除外。
3. **网格与材质只有一个来源。**
   - 不要在 `.glb` 文件中包含图像。在 `shared/world/` 中，为每个网格表面指定有名称的材质并移除未使用的槽位。材质名称应与去掉扩展名的文件名一致，例如 `weathered_larch.tres` 对应 `weathered_larch`。
   - 在模型的高级导入设置中，为每个槽位启用 **Use External**（使用外部），并选择对应的 `.tres` 文件。将 `.glb.import` 文件与模型一起提交。每个槽位的 UID 和备用路径必须指向同一材质。材质引用和导入脚本都计入模型的依赖项。
   - 在导入设置中配置导入节点的阴影、可见范围和渲染层。对于导入器未提供的属性，例如 `lod_bias` 或动画自动播放，请使用 `EditorScenePostImport` 脚本。
   - 对已导入的模型保持关闭 **Editable Children**（子节点可编辑），嵌套在其他场景中的模型也一样。通过根节点摆放模型，在源文件中编辑几何体。将标记、灯光、交互区域和独立播放动画的部件放在容纳模型的场景中，与模型同级。
   - 如果道具使用导入的模型，请将 `StaticProp.surface_material` 留空。要更换外观，请使用具有独立导入设置的模型变体，例如 `world/props/trees/oak_autumn.tscn`。在 `tests/` 之外，只有自身没有材质的网格才能使用 `material_override` 或 `surface_material_override/N`。
   - `shared/` 中的每个场景、资源、模型、着色器、纹理和声音，都由 `shared/` 和 `tests/` 之外的某个文件直接使用，或经由其他被使用的资源间接使用。只彼此引用的资源算作未使用。测试夹具应放在 `tests/` 中。

## 目录结构

- `shared/world/`
  - `levels/<level>/`：可游玩的关卡场景，以及只有该关卡使用的资源（地面材质、小径遮罩、关卡专属的区域和地标，例如 `levels/world/ancient_circle/`、`levels/world/brazier/`、`levels/world/tower/`、`levels/world/mountain/`）。
  - `props/`：多个关卡共用的道具，以及道具脚本（`static_prop.gd`、`flicker.gd`、`hover_spin.gd`、`interact_zone_ring.gd`）：
    - 没有自有资源的简单单场景道具可以共用一个分类文件夹（`props/trees/`、`props/stones/`），或直接放在 `props/` 中；
    - 拥有自己的 `.glb`、纹理或仅自己使用的材质的道具，放在单独的文件夹中（`props/<name>/`，例如 `props/teleport_pad/`、`props/signal_fire/`、`props/barrel/`、`props/house/`、`props/well/`、`props/tent/`）。
  - `materials/`：共享的世界调色板，即被两个或更多独立道具或关卡使用的材质。
  - `textures/`：共享的平铺纹理、细节纹理、法线纹理和遮罩纹理。
  - `shaders/`：所有世界 `.gdshader` 和 `.gdshaderinc` 文件，以及预加载这些包含文件的 `shader_includes.gd` 自动加载。
  - `lighting/`：共享的环境预设（`world_environment_*.tres`、`world_shadow_curve.tres`）以及 `world_lighting.gd`。
- `shared/characters/`
  - `models/`：角色模型与英雄变体（`mage_options/`）。
  - `equipment/`：武器、法杖和手持物品。
  - `materials/`：共享的角色材质和 `character_lighting*.tres`（带有溶解效果，每个网格由实例参数 `dissolve_amount` 和 `dissolve_span` 控制）；只属于单个外观的材质放在 `materials/looks/` 中。
- `shared/audio/`：按用途分组的音效（`character/`、`lever/`）。
- `shared/ui/`：UI 主题和界面资源。

## 格式、尺寸与导入设置

- **纹理：** `shared/` 中的每张图像都是附带 `.import` 文件的 `.webp` 文件，导入时启用 VRAM 压缩（`compress/mode=2`）和 Mipmap（`mipmaps/generate=true`）。`ui/cursors/` 中的光标图像是例外：以无损方式（`compress/mode=0`）导入且不生成 Mipmap，因为硬件光标会原样使用纹理的像素。
- **源文件：** 通道中存放数据的 `.webp` 文件（法线贴图和粗糙度贴图、遮罩、打包的着色器数据、Alpha）采用无损格式；只承载颜色的纹理（例如石砖）采用质量 90 的有损 WebP，体积只有四分之一，因为有损 WebP 会混合各通道，并把颜色分辨率减半。
- **尺寸：** 宽度和高度都是 2 的幂：`shared/world/props/` 下最大 1024 像素，`shared/` 中其他位置最大 2048 像素。
- **法线贴图：** 名称以 `_normal` 结尾的纹理中，RGB 贴图使用 `compress/normal_map=1`。打包的 RGBA 贴图在 B 和 A 通道中携带额外的着色器数据（如裂纹或地衣），绝不使用 `compress/normal_map=1`，因为这种压缩会丢弃 B 和 A 通道。
- **UID：** 移动资源时连同它的 `.uid` 和 `.import` 文件一起移动，并保留 `ext_resource` 条目上的 `uid=`。

## 调整布局

布局应当防止杂乱，而不是妨碍工作。出现以下情况之一时就调整它：

- 某个不分子文件夹的文件夹超过 25–30 个文件：按主题拆分为子文件夹（检查允许 `shared/world/materials/` 中最多 30 个 `.tres` 文件）；
- 某个本地资源有了第二个独立使用者：将其移入共享库；
- 出现了新类型的资源（例如 `vfx/`、`decals/`、`animations/`）：按同样的依赖规则新增一个文件夹。

调整布局时，同时更新本页和 `tests/resource_checks.gd`，然后运行检查。

---

*本页对应 Iso & Orbit 2.0.1。*
