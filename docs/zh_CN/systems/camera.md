<!-- translation of docs/en/systems/camera.md @ ae8f48016556 -->
# 相机

[← 文档目录](../index.md)

> 本文是[英文原文](../../en/systems/camera.md)的翻译。两者不一致时，以英文版为准。

`OrbitCameraRig` 可以跟随任意 `Node3D` 目标，通过右键 + 鼠标环绕目标旋转，并通过鼠标滚轮联动调节距离和相机俯仰角（pitch）。它的子节点 `CameraArm` 将 `Camera3D` 放置在局部 +Z 方向上，遇到附近几何体时自动缩短臂长以防穿模，并支持在极近距离淡出目标模型。奔跑时的自动水平偏航跟随、俯仰角对齐与缩放高度对齐是三个彼此独立的选项。

```text
PlayableHero (可操控英雄场景中的静止根节点)
├── Character (移动目标)
└── CameraRig (OrbitCameraRig; target = ../Character)
    └── CameraArm (CameraArm)
        └── Camera3D (current = true)
```

请将 `OrbitCameraRig` 放置为移动目标的同级节点，不要作为其子节点：支架会自行驱动自己的全局位置与旋转。请将支架、相机臂、相机及其所有祖先节点的 **Transform → Scale** 都保持为 `(1, 1, 1)`，以保证臂长与碰撞半径计算准确。在每个渲染帧（`_process()`）中，支架都会读取 `target.get_global_transform_interpolated()`，并在 `_ready()` 中关闭自身的物理插值（子节点默认继承该模式）。只要目标是在物理刻（physics tick）中移动的，就应启用 **Project → Project Settings → General → Physics → Common → Physics Interpolation**（项目 → 项目设置 → 常规 → 物理 → 通用 → 物理插值，位于 **Advanced Settings**（高级设置）下）；否则目标在画面上会随每个物理刻肉眼可见地步进跳动。`height_follow_time` 可在插值之上额外提供垂直平滑（上下楼梯时尤为有用）。

请将 `Camera3D` 的局部变换保持为单位变换，因为运行时由 `CameraArm` 控制它的局部位置和旋转。在 `gdscript/player/playable_hero.tscn` 中，`Camera3D` 在 **Inspector**（检查器）中启用了 **Camera3D → Current**，视角（FOV）为 45°，远裁剪面为 300 米。如果之后有其他相机成为当前相机，在需要英雄重新接管画面时请重新启用此相机的 **Current**。独立使用相机的方法见[仅使用相机](../integration.md#仅使用相机)，**Input Map**（输入映射）动作与物理层见[项目配置](../project-setup.md)。

在 Godot 编辑器中，支架会预览启动视角：定位在 `target` 上方 `focus_height` 处，旋转至 `start_yaw`，并按 `start_zoom` 设定俯仰角与距离，同时 `CameraArm` 也会在该臂长下显示 `Camera3D`。由于支架变换、`Camera3D` 变换以及支架下相机臂的 `length` 均由运行时驱动，在编辑器中直接修改它们会自动弹回，支架下的 `CameraArm.length` 为只读，保存场景时会保留场景原本的数值。未指定 `target` 的支架则会保留你在编辑器中摆放的位置（见[编辑器中的相机](../editor_authoring.md#编辑器中的相机)）。

## 哪些数值正在生效？

下方的**属性**表列出的是脚本默认值。`gdscript/player/playable_hero.tscn` 覆写了其中几项，而演示项目的 `SettingsApplier` 会在启动时应用 `user://settings.cfg` 中保存的设置（将 `SettingsApplier.use_saved_settings` 设为 `false` 可保留场景中配置的值）。不带演示项目设置窗口或 `Settings` 自动加载的独立 `playable_hero.tscn` 副本也能正常工作，并使用其场景内配置的值。

| 设置 | 脚本默认值 | 可操控英雄场景 / 全新演示项目 |
|---|---:|---:|
| 奔跑时的水平偏航、俯仰角和缩放跟随 | 全部关闭 | 全部关闭 |
| `follow_time` | 1.5 秒 | 1.1 秒 |
| `follow_pitch_angle`、`follow_pitch_time` | −40°、1.5 秒 | −22°、1.1 秒 |
| `follow_zoom_level`、`follow_zoom_time` | 0.55、1.5 秒 | 0.55、1.5 秒 |
| `follow_wait_after_rotate` | `false` | `true` |
| `height_follow_time` | 0 秒 | 0.15 秒 |

各项跟随时间与目标值仅在对应的跟随开关启用时生效。`height_follow_time` 则始终对垂直追踪进行平滑，包括手动右键环绕期间。在演示项目中，`SettingsApplier` 会把设置窗口中的正值**向下倾角**度数转换为负的 `follow_pitch_angle` 弧度，并将 0–100% 的**高度**滑块换算到支架的 `0`–`1` 缩放区间。

距离与速度均采用 Godot 世界单位（演示项目中 1 单位 = 1 米）。标有 `radians_as_degrees` 的角度和角速度在 **Inspector**（检查器）中以度数显示，但 GDScript 读写时使用的是弧度：例如向 `follow_pitch_angle` 赋值 `deg_to_rad(-22.0)`，向 `sharp_turn_speed` 赋值 `deg_to_rad(360.0)`。`playable_hero.tscn` 中序列化保存的 `-0.383972...` 即对应 −22°。

## 镜头平移

按住中键或 C并移动鼠标即可查看四周。拖动时仍可用鼠标滚轮缩放。镜头沿鼠标移动的方向平移。**镜头平移速度**为 100% 时，无论缩放程度和俯仰角如何，鼠标每移动 100 像素，焦点就移动 2.5 米。若要反向移动，请开启**设置 (F10) → 相机 → 反转镜头平移方向**。关闭**镜头平移**后，镜头立即回到主角身上，C + 左键也会按普通点击处理。

要使用 C + 左键，请开启**按住左键**。在此模式下，按住 C 时，光标会提示你可以按下左键拖动。如果在按住右键旋转镜头或打开菜单时一直按住 C，结束旋转或关闭菜单后，所选的操作模式会自动恢复。如果界面控件拥有键盘焦点，按键输入由该控件接收。平移期间相机会捕获鼠标，因此平移不会因触及窗口边缘而停止。光标固定在操作开始时的位置，松开按键或鼠标按钮后可以从原处继续移动。

默认情况下，结束拖动后镜头会停在当前位置。点击视野中的目的地，主角就会前往该处。主角开始移动时，镜头会平滑地回到主角身上。要让主角留在原地并将镜头移回去，请按**回到主角**。如果希望结束拖动时镜头就自动返回，请将**镜头回到主角的时机**设为**松开按键时**。

插件默认关闭镜头平移。演示已启用 `pan_enabled`。用 `pan_radius` 设置以目标为圆心的半径（默认 16 米）。要将焦点限制在关卡内，请保持 `pan_limit_to_bounds` 开启，并为 `pan_bounds` 指定直立的长方体或圆柱体碰撞形状。演示将地面的碰撞形状加入 `camera_pan_bounds` 组。

使用 `CameraArm` 时，焦点会随新位置上能阻挡相机臂的最高表面起伏，包括屋顶和悬崖。`get_surface_height()` 从采样点上方 100 米处向下发射射线，直到采样点下方 100 米处。检测使用相机臂的 `collision_mask` 和 `ignored_groups`。如果没有命中，方法返回 `NAN`，镜头沿用上一次的表面高度。高度变化沿用跟随主角时的 `height_follow_time`，设为零时立即改变高度。在返回的最后一米，焦点会平滑地回到主角所在的高度。如果相机控制节点下只有 `Camera3D`，平移过程中焦点始终保持在目标高度。

`pan_inverted` 可反转拖动方向。`pan_return` 可选 `ON_MOVEMENT` 或 `ON_RELEASE`。`pan_return_time` 指定返回时长（默认 0.45 秒）。再次拖动会在当前位置中断返回。`can_recenter()` 为真时显示按钮，并将其连接到 `recenter()`。

## 环绕、俯仰角与缩放

按住 `camera_rotate`（默认为右键）并移动鼠标即可环绕相机。松开按键或暂停游戏时，光标回到按下鼠标的位置。窗口失去焦点时会释放鼠标，其他窗口中的指针位置不受影响。当 `mouse_pitch` 为 `false` 时，鼠标垂直移动会被忽略，俯仰角完全跟随鼠标滚轮的缩放曲线变化；启用 `mouse_pitch` 后即可用鼠标上下移动调节俯仰角，`invert_pitch` 用于反转该轴方向。向上滚动鼠标滚轮会压低并拉近相机；向下滚动会抬高并拉远相机。触控板或高分辨率滚轮可以按 `zoom_step` 的小数步进缩放。

缩放值归一化在 `0`（最近）到 `1`（最远）之间，步长为 `zoom_step`（默认为 `0.1`）。未使用[取景配置](#取景配置)时，相机臂长在 `near_distance`（5 米）和 `far_distance`（20 米）之间线性插值，而基础俯仰角遵循一段在近处快速放平的双段曲线：

| 缩放 | 距离 | 基础俯仰角 |
|---:|---:|---:|
| `0` | 5 米 | −22° |
| `0.2`（`flatten_end_zoom`） | 8 米 | −22° |
| `0.5`（`flatten_start_zoom`） | 12.5 米 | −38.5° |
| `0.55`（`start_zoom`） | 13.25 米 | −40.15° |
| `1` | 20 米 | −55° |

在缩放 `0.2` 到 `0.5` 之间，俯仰角随相机降低而迅速放平，便于看清更远处的前方地形；低于 `0.2` 时则只改变距离。鼠标俯仰调节和俯仰跟随会在该曲线基础上叠加偏移，并钳制在 `[min_pitch, max_pitch]`（−80° 到 −8°）范围内。关闭 `mouse_pitch` 会清除鼠标俯仰偏移，除非 `follow_pitch` 正在主动维持俯仰目标。`rotation_sharpness` 和 `zoom_sharpness` 用于平滑手动鼠标和鼠标滚轮输入（`0` 表示立即生效）。

### 取景配置

`OrbitCameraFraming` 资源包含两条以缩放为横轴的 `Curve` 资源：`pitch_curve`（单位为度；负值表示向下看，−90° 表示垂直向下看）和 `distance_curve`（从瞄准点到相机的距离，单位为米）。将它赋给支架的 `framing` 属性后，每条曲线都会替换支架中负责相应部分的自身设置：`pitch_curve` 替换 `near_pitch`、`far_pitch`、`flatten_start_zoom` 和 `flatten_end_zoom`，`distance_curve` 替换 `near_distance` 和 `far_distance`。空曲线会把相应部分留给这些设置处理；清空 `framing`（游戏运行时也可以）会恢复支架自身的曲线。使用配置时，`min_pitch`、`max_pitch`、鼠标俯仰调节和跟随仍会在其基础上照常生效。

无论 **Min Domain** 和 **Max Domain** 取何值，曲线的整个定义域都对应从 `0`（最低）到 `1`（最高）的缩放范围。新建的配置以支架脚本默认值对应的曲线为起点，因此在你调整曲线形状之前，它的取景效果与未使用配置的支架完全相同。配置是一个资源文件：多个支架可以共用同一个配置，游戏也可以在运行时切换配置（演示的**摄像机配置**设置就是这样做的，见[设置](../settings.md#相机)）。在代码中，`OrbitCameraFraming.make_pitch_curve(near_pitch, far_pitch, flatten_start_zoom, flatten_end_zoom)`（角度单位为度）和 `make_distance_curve(near_distance, far_distance)` 可以生成与给定支架设置相符的曲线。

### 取景编辑器

本包的编辑器插件 **Iso & Orbit – Camera**（Iso & Orbit – 相机）会在支架 **Inspector**（检查器）中的 **Framing** 上方添加取景编辑器。请在 **Project → Project Settings → Plugins**（项目 → 项目设置 → 插件）中启用它（演示已启用）；游戏只有在使用此编辑器时才需要该插件，配置本身并不依赖它。编辑器中的图表沿相机路径从顶部（左侧，缩放 `1`）向下（右侧，缩放 `0`）排列，与向上滚动鼠标滚轮时相机的移动方向一致：

- **Path from the top**（自上而下的路径）会让相机在编辑器的 3D 视口中沿这条路径移动，使你能看到每个高度上的真实俯仰角和画面。此预览不会保存任何内容，游戏仍从 `start_zoom` 开始。滑块正下方的侧视图会绘制相机、相机画面延伸到地面的范围，以及相机的完整路径。
- **Pitch**（俯仰角）和 **Distance to the aim point**（到瞄准点的距离）显示配置的曲线，并以虚线显示支架自身的设置以便比较。俯仰角图表会为超出 `min_pitch` 和 `max_pitch` 的俯仰角加上阴影，并标出地平线开始进入画面顶部时的俯仰角（相机垂直视场角的一半）。
- **Ground in view ahead**（前方可见地面）显示画面上边缘在目标前方多远处与地面相交（上边缘高出地平线的部分以阴影表示）。

拖动点即可移动它（端点只能上下移动，其他点保持在相邻点之间）；左键双击空白处可添加点；右键点击某个点可删除它（至少保留两个点）。每次编辑都是一个 **Undo**（撤销）步骤（Ctrl+Z），并会在你保存场景时写入配置的 `.tres` 文件。没有配置时，面板显示支架自身的设置：要创建配置，请点击空的 **Framing** 字段，选择 **New OrbitCameraFraming**，然后通过同一字段菜单中的 **Save As...**（另存为...）将它保存为文件。

若要在移动滑块时看到相机所见的画面，请在 3D 视口左上角的 **Perspective**（透视）菜单中开启 **Cinematic Preview**（效果预览）。请在已知尺寸的物体旁评估配置，可在以下两个地方之一进行：

- **取景测试台** `gdscript/player/framing_stand/framing_stand.tscn`：草地上的英雄和 1 米网格（每 10 米一条较粗的线），前方 3 米到 100 米处摆放着演示中的角色、木桶、帐篷、一口井、房屋和树木，以及标注距离的标牌。其中的 `Hero` 已开启 **Editable Children**（子节点可编辑）：选中 `Hero/CameraRig` 即可。在这里指定的配置既不会改变英雄场景，也不会改变演示的默认配置。
- **真实关卡**：打开 `gdscript/main.tscn`，在 **Scene**（场景）面板右键点击 `Hero`，选择 **Editable Children**（子节点可编辑），然后选中 `Hero/CameraRig`。保存场景前请再次关闭 **Editable Children**（子节点可编辑），使 `main.tscn` 保持原样。

## 跟随模式

你可以任意组合启用 `follow_movement`、`follow_pitch` 和 `follow_zoom`，使角色奔跑时相机自动转到水平移动方向后方、靠拢目标俯仰角以及靠拢目标缩放高度。支架直接按每个物理刻中 `target` 的变换计算水平位移，因此不要求目标节点提供速度属性。速度低于 `follow_min_speed` 时不会触发跟随，并在达到该速度两倍时平滑递增至全强度。目标停下后会重置所追踪的航向，供下一次奔跑使用。

三个跟随轴各自运行在独立的平滑弹簧上。对应的时间属性表示在全速奔跑时从静止起步完成 95% 变化的大致用时（假设未被 `follow_max_turn_speed` 封顶）；设为 `0` 则请求立即完成变化。当目标停下或跟随暂停时，活动中的弹簧会按 `rotation_sharpness` / `zoom_sharpness` 平滑减速至静止，而不会生硬截断。跟随直接驱动支架，因此手动输入平滑不会带来额外延迟。

| 属性 | 脚本默认值 | 效果 |
|---|---:|---|
| `follow_movement`、`follow_time` | `false`、1.5 秒 | 自动在水平移动方向后方偏航跟随；大致稳定用时 |
| `follow_max_turn_speed` | 0°/s | 自动偏航的最大角速度；`0` 表示不限速（包括即时转向） |
| `follow_toward_camera_angle` | 30° | 忽略正朝相机方向此夹角内的奔跑，并在两倍角度处线性过渡到全强度（`0` 禁用该保护） |
| `sharp_turn_speed` | 360°/s | 忽略更急转弯或折返过程中的中间航向，待新方向稳定后恢复跟随（`0` 禁用该保护） |
| `teleport_speed` | 50 米/秒 | 单个物理刻间的水平速度超过此阈值时视为传送而非奔跑 |
| `follow_pitch`、`follow_pitch_angle`、`follow_pitch_time` | `false`、−40°、1.5 秒 | 独立于偏航，向该向下俯仰角靠拢 |
| `follow_zoom`、`follow_zoom_level`、`follow_zoom_time` | `false`、0.55、1.5 秒 | 独立于偏航和俯仰角，向该 `0`–`1` 缩放级别靠拢 |
| `follow_min_speed` | 1 米/秒 | 触发跟随的最低水平速度；达到两倍速度时为全强度 |
| `follow_wait_after_rotate` | `false` | 松开右键后保持手动环绕选定的视角，直到速度低于 `follow_min_speed` 或调用 `end_follow_wait()` |

`follow_toward_camera_angle` 和 `sharp_turn_speed` 都**仅作用于水平偏航跟随**；在朝向相机奔跑或急转折返期间，俯仰角和缩放对齐仍会继续执行，而原有的偏航摆动则会平滑减速停稳。配合英雄默认的 720°/s `LocomotionSettings.turn_speed`，将 `sharp_turn_speed` 设为 360°/s 可以过滤掉突然折返，同时允许正常跟随平滑弧线转弯。每次调整角色转向速度时，都应将 `sharp_turn_speed` 保持在 `turn_speed` 的一半或更低；如果正值阈值达到或超过 `turn_speed`，`PlayableHero` 会在启动时发出警告。将 `follow_toward_camera_angle` 设为 `0` 则允许相机在角色径直朝相机跑来时转到其背后。

同时启用 `follow_pitch` 和 `follow_zoom` 时，缩放控制臂长，而俯仰角跟随会补偿缩放曲线带来的俯仰变化，使视角分别独立稳定在 `follow_pitch_angle` 和 `follow_zoom_level`。奔跑期间手动右键环绕与鼠标滚轮缩放依然可用，操作结束后已启用的跟随轴会温和回归。`height_follow_time` 独立于缩放：它平滑追踪目标的**世界 Y 坐标**（走楼梯时效果尤其明显），`0` 表示严格紧跟，`0.15 s`（英雄场景的默认值）会在大约该时间内完成 95% 的垂直高度变化。

### 跟随何时暂停

按住右键期间，三个跟随动作都会暂停。启用 `follow_wait_after_rotate` 后，完成一次持续至少 0.2 秒或移动至少 2 像素的右键环绕会保留你选定的相机角度，直到当前这次奔跑结束（如果在松开右键前失去焦点或游戏暂停也同样保留；更短促的轻点不会触发等待）。当目标减速至 `follow_min_speed` 以下、调用 `end_follow_wait()`、调用 `snap()`、更换 `target` 或单刻位移速度超过 `teleport_speed` 时，等待随之结束。因为新的奔跑可能在旧奔跑停稳之前就开始，启用 `follow_wait_after_rotate` 时请把 `PointClickMoveInput.run_requested` 连接到 `OrbitCameraRig.end_follow_wait()`；若缺少该连接，持续移动的目标可能会让相机无限期保持等待。

左键点击不会打断相机跟随。在 `hold_delay`（0.2 秒）期间，偏航、俯仰角和高度跟随都照常运行，点击新目的地只会更新跟随航向。不要像 1.3.0 之前的版本那样把 `PointClickMoveInput.hold_pending_changed` 连接到 `set_follow_paused()`：那样会导致每次点击都中断并重启正在进行的相机转向。在 `playable_hero.tscn` 中，新的左键点击、按住左键或右键 + WASD 奔跑都会通过 `run_requested` 结束环绕后的等待，而在已有左键按住期间用右键环顾四周后松开右键，并不算作一次新奔跑。`PointClickMoveInput.keep_aim_on_camera_turn` 会在相机旋转时把隐藏光标钉在地面瞄准点上，防止角色移动反过来追着相机打转。

当 `Engine.time_scale` 为 `0` 时，跟随弹簧会冻结状态，并在时间恢复推进时从该状态继续。手动修改目标位置或执行低于 `teleport_speed` 的短距离传送后，请调用 `snap()` 立即定位支架与相机臂并重置运动历史。

## 属性

| 分组 | 属性 | 脚本默认值 | 说明 |
|---|---|---:|---|
| **Target** | `target` | — | 要跟随的 `Node3D` |
| **Target** | `arm`、`camera` | — | 留空时自动匹配首个直接子节点；仅在省略 `CameraArm` 时指定 `camera` |
| **Input** | `rotate_action`、`zoom_in_action`、`zoom_out_action` | `camera_rotate`、`camera_zoom_in`、`camera_zoom_out` | **Input Map**（输入映射）动作；缺失动作在启动时记录一次错误 |
| **Input** | `mouse_sensitivity`、`mouse_pitch`、`invert_pitch`、`zoom_step` | 0.25°/px、`false`、`false`、`0.1` | 右键环绕灵敏度、鼠标垂直俯仰开关、俯仰反转、鼠标滚轮步长 |
| **Framing** | `focus_height` | 1.2 米 | 瞄准点高于 `target` 原点的高度 |
| **Framing** | `framing` | — | 可选的 `OrbitCameraFraming` 取景配置；其曲线会替换下方的俯仰角与距离设置 |
| **Framing** | `near_distance`、`far_distance` | 5 米、20 米 | 缩放为 `0` 和 `1` 时的相机臂长 |
| **Framing** | `near_pitch`、`far_pitch` | −22°、−55° | 缩放为 `0` 和 `1` 时的基础俯仰角 |
| **Framing** | `flatten_start_zoom`、`flatten_end_zoom` | `0.5`、`0.2` | 俯仰角快速放平的缩放区间 |
| **Framing** | `min_pitch`、`max_pitch` | −80°、−8° | 计入鼠标与跟随偏移后的最终俯仰角限制 |
| **Framing** | `start_zoom`、`start_yaw` | `0.55`、45° | 初始缩放与世界坐标轴偏航角（之后可用 `look_along()` 改变偏航） |
| **Smoothing** | `rotation_sharpness`、`zoom_sharpness` | `30`、`10` | 输入平滑速率（`0` 为即时生效） |
| **Smoothing** | `height_follow_time` | 0 秒 | 垂直追踪达到约 95% 的用时（`0` 为严格追踪世界 Y） |

`OrbitCameraRig` 的信号与方法：

- `rotating_changed(rotating)`：右键鼠标环绕开始（`true`）或结束（`false`）时触发，包括通过 `end_rotation()`、暂停或窗口失焦结束的情况。
- `look_along(direction)`：立即将相机对准给定**世界空间**方向的水平分量，并停止当前任何水平偏航跟随。
- `snap()`：立即应用目标位置、偏航、俯仰角、缩放及 `CameraArm` 碰撞结果；传送角色后应调用此方法。
- `set_follow_paused(paused)`：暂停自动跟随直到恢复（例如对话演出期间）；正在进行的跟随会平滑停稳并在恢复后重启，因此不要在点击这类短暂事件中调用它。
- `end_follow_wait()`：清除环绕后的等待状态，使跟随在收到新的移动命令时恢复。
- `end_rotation()`：取消当前进行中的右键环绕（如同松开右键）并恢复光标。游戏暂停时会自动调用；在运行中的多人会话之上弹出覆盖窗口时需显式调用。
- `get_turn_speed_warning(target_turn_speed)`：接收目标以弧度每秒表示的转向速度；当防护开启且 `sharp_turn_speed` 不低于该速度时（目标的转向将不再被视为急转弯），返回警告文本，否则返回空字符串。`PlayableHero` 会将其作为配置警告报告。
- `get_zoom_pitch(zoom)` 和 `get_zoom_distance(zoom)`：返回鼠标滚轮在 `0` 到 `1` 之间某个缩放值下给出的基础俯仰角（弧度）和距离（米），取自 `framing` 或支架自身的设置，尚未计入鼠标俯仰调节、跟随和俯仰角限制。
- `set_editor_preview_zoom(zoom)`：仅在编辑器中生效，以该缩放值而非 `start_zoom` 显示支架（负值会恢复为 `start_zoom`）；取景编辑器的 **Path from the top** 滑块使用此方法。
- 查询方法：`get_zoom()`、`is_rotating()`、`is_follow_paused()`、`is_follow_waiting()`、`is_target_turning_sharply()`。

支架必须有一个 `CameraArm` 或 `Camera3D` 子节点（或显式指定 `arm`/`camera` 引用），调试构建中两者都缺失会触发断言。由于支架直接写入全局旋转，即使静止父根节点（例如 `PlayableHero`）带有旋转，`start_yaw`、`look_along()` 和水平偏航跟随也始终在世界坐标系下生效。

## 障碍物、遮挡与淡出

`CameraArm` 默认启用 `keep_out_of_geometry`：在期望相机位置处放置一个半径为 `probe_radius` 的探测球，且该球必须位于被掩码匹配的物理体之外。如果墙体、斜坡或屋顶会与该球重叠，相机臂会立即缩短。只要目标与相机之间的薄障碍物（如栅栏）后方仍有足够空间，相机臂就不会缩短。如果希望在障碍物遮挡目标时把相机拉到障碍物前方，请启用 `pull_in_on_occlusion`：经过 `occlusion_delay` 后，相机臂会向前拉近（最短不低于 `min_pull_in_length`），遮挡消除并等待 `return_delay` 后平滑伸回（回退路径上若存在障碍物会直接跨过，不会穿模穿过）。

### 相机臂如何区分“障碍物后方有空位”与“身处物体内部”

相机臂会先测试期望末端处是否能容纳相机探测球，这样当末端本身处于空旷处时，相机可以留在栅栏后方。如果期望末端接触或落入碰撞体内部，相机臂就会朝更靠近目标的方向搜索空位。由于 Jolt 形状投射会忽略起始位置已经重叠的碰撞体，`CameraArm` 会单独检测起始球体体积，并在两个碰撞体紧挨在一起（例如紧贴悬崖前方的栅栏）时从更靠近目标的位置重新搜索。

球体探测和可见性射线共用 `collision_mask`（默认为 `0b101`，即层 1 和层 3）。在演示项目中，层 1 存放世界几何体，层 3 存放仅阻挡相机的物体（例如 `RoofCameraBlocker`）；角色（层 2）和隐形边界（层 4）绝不会推动相机臂。位于 `ignored_groups`（默认为 `camera_ignore`）中的刚体或处于该分组节点之下的刚体都会被跳过——只要把 `camera_ignore` 添加到道具根节点上即可排除该道具的所有实例。请注意运行时掩码取决于层编号而非层名称。关闭 `keep_out_of_geometry` 会直接禁用相机后方的防穿墙保护，无论 `pull_in_on_occlusion` 是否开启。

默认的五个 `occlusion_points` 分别对应胸部、头部、膝盖和身体两侧。它们以**相机臂原点**为基准，+X 指向相机右侧，+Y 向上，+Z 水平指向相机。平移时，这些采样点会随焦点一起移动。`pull_in_on_occlusion` 会让焦点保持可见，偏离焦点的主角仍可能被障碍物挡住。`occlusion_share = 0.75` 要求五个点中至少四个被遮挡才算触发遮挡。面对更高大或悬浮的模型时请相应调整 `focus_height` 和 `occlusion_points`（`CharacterHover` 默认会将英雄模型抬高 0.35 米）。

相机控制节点将从相机臂原点指向主角身上跟随点的向量按世界坐标轴写入 `target_offset`。淡出程度取决于相机到该点的距离。偏移为零时，这段距离等于相机臂的长度。`fade_target` 为可选项。距离小于 `fade_start_length` 时，其下所有 `GeometryInstance3D` 后代节点的透明度开始增加，距离缩短到 `fade_end_length` 时透明度达到 `fade_transparency`。演示使用 `Character/Visual`。运行时重新赋值 `fade_target` 会自动把前一个目标的透明度恢复为 `0`，并对新目标应用当前淡出值。即使未设置 `fade_target`，`get_fade()` 也会返回当前淡出系数（`0` 到 `fade_transparency`），便于自定义着色器或 3D 覆盖元素（例如网络演示中的断线徽章）与角色保持一致的淡出。近距淡出与可选的 `OccludedSilhouette` 插件相互独立。

| 属性 | 脚本默认值 | 说明 |
|---|---:|---|
| `length`、`camera` | 10 米、— | 期望臂长（作为支架子节点时由 `OrbitCameraRig` 驱动），留空时自动匹配直接 `Camera3D` 子节点 |
| `keep_out_of_geometry`、`probe_radius` | `true`、0.3 米 | 保持相机探测球位于被掩码匹配的几何体之外 |
| `collision_mask`、`ignored_groups` | 层 1 + 3、`camera_ignore` | 碰撞与遮挡检测使用的物理层与排除节点分组 |
| `pull_in_on_occlusion`、`min_pull_in_length`、`pull_in_sharpness` | `false`、2.5 米、`10` | 遮挡拉近开关、最小拉近臂长及拉近平滑度（`0` 为即时生效） |
| `occlusion_points`、`occlusion_share`、`occlusion_delay` | 5 个点、`0.75`、0.25 秒 | 可见性采样偏移点、遮挡比例阈值及拉近前延迟 |
| `return_delay`、`return_sharpness` | 0.3 秒、`4` | 遮挡消失后回伸的等待延迟与平滑度（`0` 为延迟结束后即时回伸） |
| `fade_target`、`fade_start_length`、`fade_end_length`、`fade_transparency` | —、1.5 米、0.7 米、`0.75` | 可选近距目标淡出；在 `fade_end_length` 处达到完整的 `fade_transparency` |
| `debug_draw` | `false` | 绘制期望/当前臂长、探测球和可见性射线（建议从另一台相机观察） |

`CameraArm` 的方法与查询：`snap()` 立即重算碰撞并定位相机，不等待回伸延迟；`get_current_length()` 返回避开障碍物后的实际臂长；`is_pulled_in_by_occlusion()` 报告当前是否因目标被遮挡而拉近了相机臂；`get_fade()` 返回当前的近距淡出透明度（`0` 到 `fade_transparency`）。

自动化测试位于 `tests/camera_checks.gd` 和 `tests/camera_arm_checks.gd`，覆盖跟随计时、朝相机与急转保护、环绕后等待、`rotating_changed`、俯仰/缩放对齐、取景配置、楼梯垂直平滑、障碍物避让、遮挡拉近、忽略分组、`get_fade()` 以及运行时切换 `fade_target`。`tests/editor_authoring_checks.gd` 覆盖取景编辑器。

---

*本页对应 Iso & Orbit 2.0.1。*
