<!-- translation of addons/iso_orbit/cursors/README.md @ e48178ae07dc -->
# 自定义光标

[← 文档目录（演示仓库）](../../../docs/zh_CN/index.md)

[English](README.md) · [Español](README.es.md) · [日本語](README.ja.md) · [Português (Brasil)](README.pt_BR.md) · [Русский](README.ru.md) · [Türkçe](README.tr.md) · **简体中文**

> 本文是[英文原文](README.md)的翻译。两者不一致时，以英文版为准。

绑定到 Godot 内置 `Input.CursorShape` 槽位的 DPI 感知静态与动态硬件鼠标光标：在 **Inspector**（检查器）中编写可复用的 `CursorStyle` 资源，在 `CursorController` 中映射形状，并让任意玩法或 UI 节点通过标准的 `Input.set_default_cursor_shape()` 或 `Control.mouse_default_cursor_shape` 切换光标。

属于适用于 Godot 4.7 的 Iso & Orbit。采用 MIT 许可证（见 `LICENSE`）。

## 内容

| 文件 | 类 | 职责 |
|---|---|---|
| `cursor_style.gd` | `CursorStyle`（`Resource`） | 静态（1 帧）或动态（多帧）光标定义，支持 `frames`、`fps`、`hotspot`、`base_size`、`loop`、`AtlasTexture` 区域裁剪、无损 WebP 解码以及限制在 16–256 px 内的烘焙缩放 |
| `cursor_binding.gd` | `CursorBinding`（`Resource`） | 便于在 **Inspector**（检查器）中编辑的强类型 `Input.CursorShape` 到 `CursorStyle` 映射项 |
| `cursor_controller.gd` | `CursorController`（`Node`） | 将烘焙好的光标注册到 `Input.CursorShape` 槽位，按显示 DPI 适配（Windows/Linux 物理缩放、macOS 逻辑点），响应 `cursor_scale` 与 `NOTIFICATION_WM_DPI_CHANGE`，并仅在动态形状处于激活状态时推进帧 |

独立可用——不依赖任何其他插件。通过标准的 `Input.CursorShape` 槽位与 `addons/iso_orbit/interactables/` 及所有 UI 控件解耦（无需适配器）。

## 配置步骤

1. 将此文件夹复制到 `res://addons/iso_orbit/cursors/`。
2. 创建一个或多个 `CursorStyle` 资源（`.tres`）：
   - 静态光标在 `frames` 中添加一张 `Texture2D`，动态光标则添加多帧（或 `AtlasTexture` 切片）。
   - 按第一张源帧的像素设置 `hotspot`、`base_size`（在 100% 缩放与 1.0 DPI 下默认为 48 px），并为动画配置 `fps` / `loop`。
3. 在主场景中添加 `CursorController` 节点，在 `bindings` 下添加 `CursorBinding` 条目，将每个 `Input.CursorShape` 槽位与其 `CursorStyle` 配对。
4. 可选地将用户缩放滑块连接到 `CursorController.cursor_scale`（0.5–2.5）。任何变更都会立即重建已烘焙的帧缓存。

## 性能与平台说明

- 帧图像仅在 `CursorController` 初始化时，或当 `cursor_scale`、DPI 或绑定的 `CursorStyle` 发生变化时预缩放一次为 `ImageTexture`——`_process` 中零每帧分配。
- 当所有绑定样式均只有单帧时，`_process` 会自动关闭。
- 动态样式仅在所绑定的 `Input.CursorShape` 处于激活状态时推进（`Input.get_current_cursor_shape()`），且仅在帧索引实际变化时才调用 `Input.set_custom_mouse_cursor()`；切换形状时会重置动画计时器。
- 在 Windows 和 Linux 上，硬件光标图像按物理像素计算，因此 `CursorController` 会乘以 `DisplayServer.screen_get_scale()`。在 macOS 上，硬件光标按逻辑点定尺寸并由操作系统在 Retina 屏幕上自动缩放，因此不再叠加额外的 DPI 倍率。最终光标边长始终限制在 16–256 px 之间。

## 检查与适用范围

在演示仓库中，运行 `tests/run_checks.gd -- cursors`（命令见 `docs/zh_CN/testing.md`）。

在 `DisplayServer.cursor_get_shape()` 始终返回 `CURSOR_ARROW` 的无头测试环境中，可将当前形状传入 `CursorController.step_animation(delta, shape)` 或设置 `CursorController.active_shape_override`。

---

*本页对应 Iso & Orbit 2.0.0。*
