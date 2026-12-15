<!-- translation of addons/iso_orbit/occluded_silhouette/README.md @ cc6f1f0f9696 -->
# 遮挡剪影

[← 文档目录（演示仓库）](../../../docs/zh_CN/index.md)

[English](README.md) · [Español](README.es.md) · [日本語](README.ja.md) · [Português (Brasil)](README.pt_BR.md) · [Русский](README.ru.md) · [Türkçe](README.tr.md) · **简体中文**

> 本文是[英文原文](README.md)的翻译。两者不一致时，以英文版为准。

当角色被几何体遮挡时，将其穿透渲染为一层平涂身体剪影，并在其上勾勒手持装备与整个人物外围的明亮描边。未被遮挡的像素保持原样，且绝不改动模型的基础材质，因此在别处复用同一模型不会出现剪影。

这是 Iso & Orbit 的一部分。已在 Godot 4.7.2 和 4.8 上通过测试。采用 MIT 许可证（见 `LICENSE`）。独立可用——不依赖任何其他插件。

## 内容

| 文件 | 职责 |
|---|---|
| `occluded_silhouette.gd` | `OccludedSilhouette`（`Node`）：通过 `material_overlay` 为 `target` 下的每个网格（包括后续新增网格）应用通道链 |
| `silhouette_mask.gdshader`、`.tres` | 带深度测试的模板遮罩，标记角色可见像素 |
| `silhouette_body.gdshader`、`.tres` | 身体平涂剪影填充 |
| `silhouette_gear.gdshader`、`.tres` | 位于 `gear_nodes` 下的手持装备浅色填充 |
| `silhouette_outline.gdshader`、`.tres` | 沿顶点法线外扩的外缘描边 |
| `silhouette_common.gdshaderinc` | 共享的深度线性化与模板辅助函数 |

## 配置步骤

1. 将此文件夹复制到 `res://addons/iso_orbit/occluded_silhouette/`（随附材质按此路径引用着色器）。
2. 为角色添加一个挂载 `occluded_silhouette.gd` 的 `Node`。在 **Inspector**（检查器）中，将 `target` 设为模型根节点（演示项目使用 `Character/Visual`），并将 `silhouette_mask.tres`、`silhouette_body.tres`、`silhouette_gear.tres` 和 `silhouette_outline.tres` 分别赋给 `mask`、`body_fill`、`gear_fill` 与 `outline`。
3. 位于 `gear_nodes`（默认为 `RightHand`、`LeftHand`）下方的网格使用装备通道链，其余所有网格使用身体填充。如果骨骼手部挂点名称不同，请更新 `gear_nodes`。

可通过各通道材质的 `color` 自定义颜色、通过 `silhouette_outline.tres` 的 `width` 调整描边宽度，并在运行时用 `outline_enabled` 开关外缘描边。触发遮挡要求遮挡几何体至少比片元近 30 厘米（由 `silhouette_body`、`silhouette_gear` 和 `silhouette_outline` 中的 `min_gap` 控制——由于通道链在入树时构建，修改时请在 `_ready()` 前将三者一并调整）。

`OccludedSilhouette` 接管 `target` 下所有网格（含通过 `SceneTree.node_added` 切换加入的新模型）的 `material_overlay`，会替换原有叠加材质。本插件依赖 Godot 4.5+ 的实验性模板缓冲区，已在 Forward+ 渲染器上验证。

## 示例与检查

当模型位于 `Visual` 下且武器挂在 `RightHand`/`LeftHand` 下时，设置 `target = Visual` 即可获得区分身体与装备的填充效果。运行时将 `outline_enabled = false` 可仅保留平涂填充而关闭外缘描边。

在演示仓库中，可运行 `tests/run_checks.gd -- hero_look`（命令格式见 `docs/zh_CN/testing.md`）验证外观切换与设置联动；同时请在实时 Forward+ 窗口中目视检查剪影渲染，因为无头运行无法验证模板输出。

## 相关文档

在演示仓库中：`docs/zh_CN/systems/characters.md` 与 `docs/zh_CN/integration.md`。

---

*本页对应 Iso & Orbit 2.0.0。*
