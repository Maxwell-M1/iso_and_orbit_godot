<!-- translation of addons/iso_orbit/orbit_camera/README.md @ 127769ba8326 -->
# 轨道相机

[← 文档目录（演示仓库）](../../../docs/zh_CN/index.md)

[English](README.md) · [Español](README.es.md) · [日本語](README.ja.md) · [Português (Brasil)](README.pt_BR.md) · [Русский](README.ru.md) · [Türkçe](README.tr.md) · **简体中文**

> 本文是[英文原文](README.md)的翻译。两者不一致时，以英文版为准。

适用于等距视角与俯视角游戏的轨道相机。跟随任意 `Node3D` 目标，使用右键 + 鼠标环绕旋转，并通过鼠标滚轮沿距离/相机俯仰角（pitch）联动曲线缩放，或沿在 **Inspector**（检查器）中调整的取景配置曲线缩放。支持奔跑时各自独立的自动偏航跟随、俯仰角对齐与缩放对齐，并提供障碍物碰撞避让、可选遮挡拉近及近距目标淡出。

这是 Iso & Orbit 的一部分。已在 Godot 4.7.2 和 4.8 上通过测试。采用 MIT 许可证（见 `LICENSE`）。独立可用——不依赖任何其他插件。

| 脚本 | 类 | 职责 |
|---|---|---|
| `orbit_camera_rig.gd` | `OrbitCameraRig`（`Node3D`） | 目标追踪、右键环绕（`rotating_changed`）、鼠标滚轮缩放及可选自动跟随 |
| `camera_arm.gd` | `CameraArm`（`Node3D`） | 相机定位、几何体避让、可选遮挡拉近及近距淡出（`get_fade()`） |
| `orbit_camera_framing.gd` | `OrbitCameraFraming`（`Resource`） | 取景配置：随缩放变化的俯仰角与距离曲线，供 `OrbitCameraRig.framing` 使用 |
| `editor/`、`plugin.cfg` | — | 编辑器插件 **Iso & Orbit – Camera**（Iso & Orbit – 相机）：支架 **Inspector**（检查器）中的取景编辑器 |

## 配置步骤

1. 将此文件夹复制到 `res://addons/iso_orbit/orbit_camera/`。
2. 打开 **Project → Project Settings → Input Map**（项目 → 项目设置 → 输入映射），添加 `camera_rotate`（右键）、`camera_zoom_in`（鼠标滚轮上滚）和 `camera_zoom_out`（鼠标滚轮下滚）。动作名均为导出属性；缺失动作会在启动时记录一次错误并保持未激活。
3. 将相机子树添加为移动目标的同级节点（不要作为其子节点），在 **Inspector**（检查器）中指定 `CameraRig.target`，并将支架、相机臂、相机及其祖先节点的 **Transform → Scale** 都保持为 `(1, 1, 1)`：

   ```text
   Scene
   ├── Character (移动目标)
   └── CameraRig (Node3D + orbit_camera_rig.gd; target = ../Character)
       └── CameraArm (Node3D + camera_arm.gd)
           └── Camera3D (Current = On)
   ```

   支架和相机臂会自动查找各自的首个直接 `CameraArm` / `Camera3D` 子节点（也可显式指定 `arm`/`camera`）。请将 `Camera3D` 的局部变换保持为单位变换，因为运行时由 `CameraArm` 控制它；在编辑器中，支架会预览启动取景（`start_zoom`、`start_yaw`）而不把预览变换写入保存的场景。在 **Inspector**（检查器）中启用 **Camera3D → Current**（演示项目取景采用 45° FOV 与 300 米远裁剪面）。
4. 将实体世界几何体放在物理层 1（`CameraArm.collision_mask` 默认覆盖层 1 和层 3，即 `0b101`，其中层 3 用于屋顶等仅阻挡相机的物体）。将角色排除在该掩码之外，或给需要忽略的刚体/道具根节点添加 `camera_ignore` 分组。可选：指定 `CameraArm.fade_target` 以在近距离淡出模型根节点（运行时重新赋值 `fade_target` 会自动还原前一个目标的透明度；即使不设置 `fade_target`，`get_fade()` 也会返回当前淡出值）。
5. 如果 `target` 在物理刻（physics tick）中移动，请打开 **Project → Project Settings → General → Physics → Common → Physics Interpolation**（项目 → 项目设置 → 常规 → 物理 → 通用 → 物理插值，先启用右上角的 **Advanced Settings**（高级设置））并将其开启。支架会在 `_process()` 中追踪 `target.get_global_transform_interpolated()`，并关闭自身的物理插值（由相机臂和相机继承）。
6. 可选：在 **Project → Project Settings → Plugins**（项目 → 项目设置 → 插件）中启用 **Iso & Orbit – Camera**，即可在支架 **Inspector**（检查器）中的 **Framing** 上方使用取景编辑器。在那里指定一个新的 `OrbitCameraFraming`，然后调整它的俯仰角与距离曲线，同时用滑块让编辑器中的相机沿其路径移动。游戏中的取景配置不需要此插件也能生效。若要看到画面本身，请在 3D 视口的 **Perspective**（透视）菜单中开启 **Cinematic Preview**（效果预览），并在目标位于真实关卡中的场景里调整配置：在 **Scene**（场景）面板右键点击包含支架的实例，选择 **Editable Children**（子节点可编辑），然后选中其中的支架（保存前请再次关闭该选项）。演示仓库提供了一个取景测试台，在前方 3 米到 100 米处摆放了已知尺寸的物体（见[相机](../../../docs/zh_CN/systems/camera.md#取景编辑器)）。

脚本默认值配置为纯手动环绕（三项跟随开关全关）。若要套用演示项目英雄的调优跟随参数，可设置 `follow_time = 1.1 s`、`follow_pitch_angle = −22°`、`follow_pitch_time = 1.1 s`、`follow_zoom_level = 0.55`、`follow_zoom_time = 1.5 s`、`follow_wait_after_rotate = true` 及 `height_follow_time = 0.15 s`，再按需开启 `follow_movement`、`follow_pitch` 和/或 `follow_zoom`。角度在 **Inspector**（检查器）中以度数显示，在 GDScript 中以弧度（`deg_to_rad()`）读写。

当 `follow_wait_after_rotate = true` 时，手动右键环绕结束后自动跟随会先暂停，直到目标减速或 `end_follow_wait()` 报告收到新的移动命令（`playable_hero.tscn` 将 `PointClickMoveInput.run_requested` 连接到 `end_follow_wait()`；不要把 `hold_pending_changed` 连接到 `set_follow_paused()`）。请将 `sharp_turn_speed` 保持在角色转向速度的一半或更低（演示项目 720°/s 对应 360°/s）。`get_turn_speed_warning(target_turn_speed)` 会按目标以弧度每秒表示的转向速度检查这一点：设置有问题时返回警告文本，设置正常时返回空字符串。

暂停游戏会自动结束正在进行的右键环绕并释放光标；在未暂停游戏之上打开覆盖窗口时（例如多人联机）请显式调用 `end_rotation()`。监听 `rotating_changed(rotating)` 可获知鼠标环绕的开始与结束。若不需要障碍物避让和淡出，可省略 `CameraArm` 并将 `Camera3D` 直接作为 `OrbitCameraRig` 的子节点。

镜头平移默认关闭。开启 `pan_enabled`，将 `camera_pan` 绑定到中键，`camera_pan_modifier` 绑定到物理按键 C，`camera_pan_drag` 绑定到左键。默认情况下，需要同时按住 C 和左键。要像演示中那样只按住 C，关闭 `pan_require_button` 即可。两种模式都可以使用中键。对于打开时游戏仍在运行的菜单，可在菜单显示期间启用 `pan_input_paused`。拥有键盘焦点的界面控件会优先接收修饰键输入。

`pan_speed` 为 100% 时，无论缩放程度或俯仰角如何，鼠标每移动 100 像素，焦点就沿相同方向移动 2.5 米。开启 `pan_inverted` 可反转方向。拖动期间仍可用鼠标滚轮缩放。

平移时，镜头会捕获鼠标并读取相对位移。收到 `pan_gesture_changed` 后，检查 `is_panning()`，再用 `get_pan_anchor()` 返回的视口坐标固定指针。`pan_changed` 还会通知 `can_recenter()` 的变化。

使用 `CameraArm` 时，焦点会根据 `height_follow_time` 随地形起伏。`get_surface_height(at)` 使用 `collision_mask` 和 `ignored_groups`，返回指定点上下各 100 米范围内能阻挡相机臂的最高表面的高度。若未命中，方法返回 `NAN`，镜头保持上一次的高度。如果 `Camera3D` 是直接子节点，焦点会保持在目标高度。

相机控制节点将从相机臂原点指向跟随点的向量按世界坐标轴写入 `CameraArm.target_offset`。角色的淡出程度取决于相机到该点的距离。偏移为零时，距离等于相机臂的长度。平移期间，即使角色被障碍物挡住，`pull_in_on_occlusion` 也会让移动后的焦点保持可见。

## 检查与适用范围

在演示仓库中运行 `tests/run_checks.gd -- camera_checks camera_arm editor_authoring`（命令格式见 `docs/zh_CN/testing.md`），覆盖环绕、`rotating_changed`、跟随、缩放、取景配置、碰撞、遮挡拉近、`get_fade()`、运行时 `fade_target` 清理、输入顺序、无损编辑器预览以及取景编辑器。

`OrbitCameraRig` 需要一个 `Node3D` 目标和未缩放的祖先节点；`CameraArm` 检测的是物理碰撞体（不带碰撞形状的视觉网格不会阻挡相机）。

完整的缩放曲线、取景配置、属性与遮挡细节见[相机](../../../docs/zh_CN/systems/camera.md)；迁移英雄见[在你的项目中使用](../../../docs/zh_CN/integration.md#将演示中的英雄迁移到你的项目)与[项目配置](../../../docs/zh_CN/project-setup.md)。

---

*本页对应 Iso & Orbit 2.0.0。*
