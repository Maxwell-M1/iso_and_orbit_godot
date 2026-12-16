<!-- translation of addons/iso_orbit/cursors/README.md @ 5b0c29a78b47 -->
# 自定义光标

[← 文档目录（演示仓库）](../../../docs/zh_CN/index.md)

[English](README.md) · [Español](README.es.md) · [日本語](README.ja.md) · [Português (Brasil)](README.pt_BR.md) · [Русский](README.ru.md) · [Türkçe](README.tr.md) · **简体中文**

> 本文是[英文原文](README.md)的翻译。两者不一致时，以英文版为准。

绑定到 Godot 内置 `Input.CursorShape` 槽位的 DPI 感知静态与动态硬件鼠标光标：在 **Inspector**（检查器）中编写可复用的 `CursorStyle` 资源，在 `CursorController` 中映射形状，并让任意玩法或 UI 节点通过标准的 `Input.set_default_cursor_shape()` 或 `Control.mouse_default_cursor_shape` 切换光标。

这是 Iso & Orbit 的一部分。已在 Godot 4.7.2 和 4.8 上通过测试。采用 MIT 许可证（见 `LICENSE`）。

## 内容

| 文件 | 类 | 职责 |
|---|---|---|
| `cursor_style.gd` | `CursorStyle`（`Resource`） | 静态（1 帧）或动态（多帧）光标定义，支持 `frames`、`fps`、`hotspot`、`base_size`、`loop`、`AtlasTexture` 区域裁剪，以及基于导入后纹理像素、限制在 16–256 px 内的烘焙缩放 |
| `cursor_binding.gd` | `CursorBinding`（`Resource`） | 便于在 **Inspector**（检查器）中编辑的强类型 `Input.CursorShape` 到 `CursorStyle` 映射项 |
| `cursor_controller.gd` | `CursorController`（`Node`） | 将烘焙好的光标注册到 `Input.CursorShape` 槽位，跟随窗口所在屏幕的显示缩放（macOS：逻辑点），响应 `cursor_scale` 与显示缩放的变化，对经过 VRAM 压缩的帧发出警告，并仅在动态形状处于激活状态时推进帧 |

独立可用——不依赖任何其他插件。通过标准的 `Input.CursorShape` 槽位与 `addons/iso_orbit/interactables/` 及所有 UI 控件解耦（无需适配器）。

## 配置步骤

1. 将此文件夹复制到 `res://addons/iso_orbit/cursors/`。
2. 创建一个或多个 `CursorStyle` 资源（`.tres`）：
   - 静态光标在 `frames` 中添加一张 `Texture2D`，动态光标则添加多帧（或 `AtlasTexture` 切片）。
   - 按第一张源帧的像素设置 `hotspot`、`base_size`（在 100% 缩放与 1.0 DPI 下默认为 48 px），并为动画配置 `fps` / `loop`。
   - 将光标图像以 **Lossless** 方式导入且不生成 Mipmap（**Import**（导入）面板：**Compress → Mode** 设为 Lossless，关闭 **Mipmaps → Generate**）。硬件光标会原样使用纹理的像素，因此经过 VRAM 压缩的帧会失去清晰的边缘；遇到这样的帧时 `CursorController` 会发出警告。
3. 在主场景中添加 `CursorController` 节点，在 `bindings` 下添加 `CursorBinding` 条目，将每个 `Input.CursorShape` 槽位与其 `CursorStyle` 配对。
4. 可选地将用户缩放滑块连接到 `CursorController.cursor_scale`（0.5–2.5）。任何变更都会立即重建已烘焙的帧缓存。

捕获鼠标期间，调用 `pin_cursor(shape, point)` 将光标热点固定在指定的视口坐标。图像沿用硬件光标的帧和缩放比例。释放鼠标时调用 `unpin_cursor()`。鼠标捕获由游戏管理。

## 性能与平台说明

- 帧图像仅在 `CursorController` 初始化时，或当 `cursor_scale`、DPI 或绑定的 `CursorStyle` 发生变化时预缩放一次为 `ImageTexture`——`_process` 中零每帧分配。
- 当所有绑定样式均只有单帧时，`_process` 会关闭；但在 Windows 上例外，此时它每隔 `DPI_CHECK_INTERVAL`（0.5 s）检查一次显示缩放。
- 控制器每次进入场景树时都会注册自己的光标，离开时则清除它们，因此游戏可以将它移到其他父节点下。
- 动态样式仅在所绑定的 `Input.CursorShape` 处于激活状态时推进（`Input.get_current_cursor_shape()`），且仅在帧索引实际变化时才调用 `Input.set_custom_mouse_cursor()`；切换形状时会重置动画计时器。
- 硬件光标图像按物理像素计算，因此 `CursorController` 会将其尺寸乘以显示缩放（`resolve_dpi_scale()`）。在 Windows 上，该值为窗口所在屏幕的 DPI 除以 96（150% 对应 1.5）；Windows 不会通知该值的变化，因此控制器每秒检查两次，并在窗口移到缩放不同的屏幕时重新烘焙光标。Wayland、Android 和 Web 会报告屏幕缩放；X11 不报告，因此在 X11 上光标保持原有尺寸。在 macOS 上，硬件光标按逻辑点定尺寸并由操作系统在 Retina 屏幕上自动缩放，因此不再叠加额外的倍率。最终光标边长始终限制在 16–256 px 之间。

## 检查与适用范围

在演示仓库中，运行 `tests/run_checks.gd -- cursors`（命令见 `docs/zh_CN/testing.md`）。

在 `DisplayServer.cursor_get_shape()` 始终返回 `CURSOR_ARROW` 的无头测试环境中，可将当前形状传入 `CursorController.step_animation(delta, shape)` 或设置 `CursorController.active_shape_override`。

---

*本页对应 Iso & Orbit 2.0.1。*
