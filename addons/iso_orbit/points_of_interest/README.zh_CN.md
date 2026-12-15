<!-- translation of addons/iso_orbit/points_of_interest/README.md @ 76d8aa649311 -->
# 兴趣点

[← 文档目录（演示仓库）](../../../docs/zh_CN/index.md)

[English](README.md) · [Español](README.es.md) · [日本語](README.ja.md) · [Português (Brasil)](README.pt_BR.md) · [Русский](README.ru.md) · [Türkçe](README.tr.md) · **简体中文**

> 本文是[英文原文](README.md)的翻译。两者不一致时，以英文版为准。

用于播报首次踏入地标的地点发现区域（`PointOfInterest`），以及自动连线的 HUD 横幅（`DiscoveryToast`），显示“发现地点：…”。

这是 Iso & Orbit 的一部分。已在 Godot 4.7.2 和 4.8 上通过测试。采用 MIT 许可证（见 `LICENSE`）。独立可用——不依赖任何其他插件。

## 内容

| 文件 | 类 | 职责 |
|---|---|---|
| `point_of_interest.gd` | `PointOfInterest`（`Area3D`） | 当 `player_group`（`player`）分组中的刚体进入时发出一次 `discovered(title)`；自动加入 `points_of_interest` 分组；提供 `is_discovered()` 与 `mark_discovered()`（静默标记已发现且不发出信号，供重载或读档使用） |
| `discovery_toast.gd`、`discovery_toast.tscn` | `DiscoveryToast`（`Label`） | 发现地点时显示“发现地点：…”持续 `show_time` 秒，支持监听动态加载的地点（`watch_added_places = true`）并限定在自身 3D 世界内（`own_world_only = true`） |

## 配置步骤

1. 将此文件夹复制到 `res://addons/iso_orbit/points_of_interest/`。
2. 将玩家刚体加入 `player` 分组（或在 **Inspector**（检查器）中自定义 `PointOfInterest.player_group`）。
3. 为每个地标添加一个挂载 `point_of_interest.gd` 的 `Area3D` 和一个 `CollisionShape3D`，设置 `title`，并将玩家所在物理层包含在 `collision_mask` 中。
4. 在 HUD 中实例化 `discovery_toast.tscn`。它会在启动时和关卡加载时（`watch_added_places = true`）自动连接所有 `points_of_interest` 节点，无需任何手动连线。`own_world_only = true` 可避免同进程托管的服务端世界触发横幅；仅当 HUD 与地点位于不同 `World3D` 时才设为 `false`。

发现状态保存在各自的 `PointOfInterest` 实例上：释放并重载关卡会重置该状态，除非游戏自行记录已发现 ID（如 `gdscript/main.gd` 按关卡记录）并在重载时调用 `mark_discovered()`。横幅文案和地点名称均通过 `TranslationServer` 自动本地化，样式使用 `DiscoveryToast` 主题类型变体。

## 示例与检查

实例化关卡后调用 `place.mark_discovered()` 可静默恢复已保存的发现状态；连接 `place.discovered` 即可持久化新发现（例如按关卡场景路径与节点路径存储）。

在演示仓库中运行 `tests/run_checks.gd -- world_checks level_checks localization`（命令格式见 `docs/zh_CN/testing.md`），覆盖区域检测、多世界隔离、本地化以及跨关卡切换的持久性。

检测既需要刚体属于相应分组，也需要匹配的物理掩码。保存已发现的地点，以及网络游戏中按玩家区分的发现规则，都由你的游戏负责。

## 相关文档

在演示仓库中：`docs/zh_CN/systems/world-and-navigation.md`、`docs/zh_CN/systems/ui.md` 以及 `docs/zh_CN/systems/levels.md`。

---

*本页对应 Iso & Orbit 2.0.0。*
