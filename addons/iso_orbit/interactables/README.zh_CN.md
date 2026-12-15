<!-- translation of addons/iso_orbit/interactables/README.md @ 7363847bce5b -->
# 可交互对象

[← 文档目录（演示仓库）](../../../docs/zh_CN/index.md)

[English](README.md) · [Español](README.es.md) · [日本語](README.ja.md) · [Português (Brasil)](README.pt_BR.md) · [Русский](README.ru.md) · [Türkçe](README.tr.md) · **简体中文**

> 本文是[英文原文](README.md)的翻译。两者不一致时，以英文版为准。

提供悬停光标反馈、非破坏性高亮叠层与统一交互距离校验的 3D 世界对象：在任意道具、传送门或角色下挂载 `Interactable`，将 `InteractablePointer` 指向相机，并由你的游戏或联机服务器决定每次交互的具体行为。

这是 Iso & Orbit 的一部分。已在 Godot 4.7.2 和 4.8 上通过测试。采用 MIT 许可证（见 `LICENSE`）。

## 内容

| 文件 | 类 | 职责 |
|---|---|---|
| `interactable.gd` | `Interactable`（`Area3D`） | 独立物理层上的点击/悬停碰撞体积、统一的 `can_interact()` 与 `get_refusal_reason()`、按优先级与距离择优的 `pick_nearby()`、`approach_point` / 最近导航网格点回退、可选的 `track_proximity` 信号（`actor_entered_range`、`actor_exited_range`）以及非破坏性 `material_overlay` 高亮 |
| `interactable_pointer.gd` | `InteractablePointer`（`Node`） | 仅在鼠标、相机或目标移动时按帧节流执行相机射线检测、按 `priority` 解决重叠、可选实心墙体遮挡检测（`occluder_mask`）、悬停 UI 或隐藏光标时自动抑制、自动恢复光标形状，以及 `get_debug_facts()`（以数据形式提供指针当前所见，供调试面板使用） |
| `interactable_debug_view.gd` | `InteractableDebugView`（`Node3D`） | 当 `visible` 为 `true` 时以 3D 方式显示点击体积、接近点和交互范围的可选叠层 |

独立可用——不依赖任何其他插件。若希望远距离点击 `Interactable` 时由 `NavigationMover` 自动寻路前往，请同时添加 `addons/iso_orbit/click_to_move/` 与 `addons/iso_orbit/adapter_click_to_move_to_interactables/`（`ClickToInteract`）。

## 配置步骤

1. 将此文件夹复制到 `res://addons/iso_orbit/interactables/`。
2. 在 **Project → Project Settings → Layer Names → 3D Physics**（项目 → 项目设置 → 层名称 → 3D 物理）中为可点击对象预留一个物理层（默认第 5 层，掩码位 `16`）。
3. 将 `Interactable` 节点作为任意可交互 3D 对象的子节点，并在其下添加一个或多个贴合对象轮廓的 `CollisionShape3D` 子节点：

   ```
   Lever              StaticBody3D
   ├── Mechanism      Node3D（可视网格）
   ├── SolidCollision CollisionShape3D（第 1 层）
   └── Interactable   Area3D（interactable.gd，第 5 层，掩码 0）
       └── ClickShape CollisionShape3D
   ```

   在 **Inspector**（检查器）中配置 `prompt_text`、`cursor_shape`、`priority`、`user_group`、`interaction_range`（始终以对象自身为基准测量）或 `proximity_area`（自定义 `Area3D` 触发区域，例如传送台或单侧脚垫）、可选的 `approach_point`（位于可交互范围内的 `Marker3D`，鼠标点击时角色会走向该点）以及 `highlight_target` / `highlight_material`。若希望靠近对象的角色也能收到键盘交互提示，请启用 `track_proximity`（`actor_entered_range` / `actor_exited_range`）。**Inspector**（检查器）会将 `Interactable` 的 **Collision → Layer**、**Mask** 和 **Monitoring** 恢复为点击层、无掩码、不监测。
4. 在游戏场景中（例如玩家根节点下）添加 `InteractablePointer` 节点，在 **Inspector**（检查器）中指定 `camera` 和 `default_highlight_material`，并在需要于旋转相机、按住移动或切换关卡时暂停悬停检测的场景下设置 `suppress_check`。
5. 将 `Interactable.interacted(actor)` 连接到对象的具体逻辑。在服务器权威多人联机中，不要在网络副本上本地调用 `interact()`：请将对象相对关卡的路径发送给服务器，由服务器通过相同的 `can_interact()` 校验调用 `interactable.interact(server_character)`。
6. 若要决定按键作用于附近的哪个目标，请将各目标的位置及其优先级传给 `Interactable.pick_nearby()`：它返回优先级最高、其次距离最近的目标的索引（带有滞回与朝向打破平局机制）。目标可以是可交互对象（取其 `get_range_anchor()`），也可以是游戏提供的其他任何对象，例如传送门。

## 高亮与自定义光标

- 高亮激活时会为 `highlight_target`（或父节点 `Node3D`）下所有 `MeshInstance3D` 节点的 `GeometryInstance3D.material_overlay` 指定 `Material`，并跳过 `Label3D`、`Sprite3D` 与粒子。每次激活都会重新收集网格，因此动态生成或切换的模型无需额外接线即可正常工作。具名高亮来源（`set_hovered()` 与 `set_highlight_source()`）彼此独立，指针悬停与近处按键提示不会相互抵消；只有当所有来源均已释放且网格上仍为 `Interactable` 设置的高亮材质时，才会恢复网格原有的叠层材质。
- `InteractablePointer` 通过 `Input.set_default_cursor_shape()` 切换光标，从不修改 `Input.mouse_mode`。使用自定义光标贴图的游戏可在启动时调用 `Input.set_custom_mouse_cursor()`，将按 DPI 缩放后的贴图注册到 `Input.CursorShape` 槽位。

## 生命周期与调试

- `Interactable` 和 `InteractablePointer` 每次进入场景树时都会连接它们所使用的节点，离开场景树时则断开这些连接，因此游戏可以将它们移到其他父节点下。暂停结束或重新回到场景树后，指针无需等待鼠标移动就会重新拾取目标；被悬停的对象若被释放，会通过 `hovered_changed` 以 `null` 通知。
- `InteractableDebugView` 只在游戏世界中绘制：每条线都稍微朝相机方向偏移（`lift_toward_camera`），使地面上的线不会与地面交错闪烁；并且它绘制在所有其他半透明物体之下，使线条永远不会遮住 `Label3D` 标牌上的文字。一个小圆环标出角色使用对象前要走到的位置：对象的 `approach_point`（并有一条连向对象的线），或其 `proximity_area` 所在的位置。两者都没有的对象没有这样的位置，因为角色一进入范围圆环就会使用它。如需文字信息，请用 `InteractablePointer.get_debug_facts()` 为调试面板提供数据：当前悬停的对象、其优先级和范围、可交互对象的数量、射线检测次数，以及悬停是否被抑制。

## 检查与适用范围

在演示仓库中，运行 `tests/run_checks.gd -- interactables`（命令见 `docs/zh_CN/testing.md`）。

`Interactable` 自身不读取输入，也不会直接修改游戏状态。高亮纯粹是本地视觉反馈，不会通过网络同步。

---

*本页对应 Iso & Orbit 2.0.0。*
