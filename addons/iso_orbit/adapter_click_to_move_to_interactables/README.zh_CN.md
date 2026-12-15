<!-- translation of addons/iso_orbit/adapter_click_to_move_to_interactables/README.md @ 14bd32b328dd -->
# 点击移动 → 可交互对象

[← 文档目录（演示仓库）](../../../docs/zh_CN/index.md)

> 本文是[英文原文](README.md)的翻译。两者不一致时，以英文版为准。

用于将 `PointClickMoveInput` 和 `NavigationMover`（`addons/iso_orbit/click_to_move/`）连接到 `InteractablePointer` 与 `Interactable`（`addons/iso_orbit/interactables/`）的适配器。两个独立插件彼此互不依赖：`ClickToInteract` 通过轻量级的 `PointClickMoveInput.click_filter` 拦截点击，引导角色前往被点击 `Interactable` 的接近位置，对移动中的目标动态重设路线，并在到达时委派执行交互。

这是 Iso & Orbit 的一部分。已在 Godot 4.7.2 和 4.8 上通过测试。采用 MIT 许可证（见 `LICENSE`）。

## 内容

| 文件 | 类 | 职责 |
|---|---|---|
| `click_to_interact.gd` | `ClickToInteract`（`Node`） | 拦截指向可交互对象的左键按下，不放置地面光环也不触发按住奔跑；若已在范围内（或已位于指定的 `approach_point`）则立即激活，移动前校验导航可达性，追踪移动目标，在出现其他移动输入或目标丢失时取消，并在到达时调用 `interact_action` 或 `Interactable.interact()` |

需要 `addons/iso_orbit/click_to_move/` 和 `addons/iso_orbit/interactables/`。

## 配置步骤

1. 将此文件夹与 `click_to_move` 和 `interactables` 一同复制到 `res://addons/iso_orbit/`。
2. 在玩家场景中添加 `InteractablePointer` 和 `ClickToInteract`，并在 **Inspector**（检查器）中指定 `pointer`、`move_input` 与 `mover`：

   ```
   Hero
   ├── Character            （包含 NavigationMover）
   ├── PlayerInput          PointClickMoveInput
   ├── InteractablePointer  InteractablePointer (camera = Camera3D)
   └── ClickToInteract      ClickToInteract (pointer, move_input, mover)
   ```

3. 可选地将 `approach_started` 连接到 `OrbitCameraRig.end_follow_wait()` 和 `ClickMarker.fade_out()`。
4. 单人游戏中可将 `interact_action` 留空，以便到达时直接调用 `Interactable.interact(actor)`。多人联机游戏中请指定 `interact_action`，将激活请求转发给服务器命令策略，而不是在本地修改网络副本。
5. 如果 `move_input` 上已经设置了游戏自己的 `click_filter`，`ClickToInteract` 会保留它并发出警告：此时点击可交互对象只会像点击地面一样走到那里。

适配器每次进入场景树时都会连接它所使用的节点，离开场景树时则断开这些连接，因此游戏可以将它移到其他父节点下。`get_debug_facts()` 会告知角色正在走向哪个对象，供调试面板显示。

## 检查与适用范围

在演示仓库中，运行 `tests/run_checks.gd -- interactables` 和 `tests/run_checks.gd -- net_demo_objects`（命令见 `docs/zh_CN/testing.md`）。

`ClickToInteract` 自身从不执行游戏特定操作，只发送常规的 `NavigationMover.move_to()` / `stop()` / `face()` 命令，因此客户端预测与服务器同步无需额外编写网络移动代码即可正常工作。

---

*本页对应 Iso & Orbit 2.0.0。*
