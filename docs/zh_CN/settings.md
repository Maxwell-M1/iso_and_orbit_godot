<!-- translation of docs/en/settings.md @ 7a802a99561d -->
# 设置

[← 文档目录](index.md)

> 本文是[英文原文](../en/settings.md)的翻译。两者不一致时，以英文版为准。

按 F10 打开**设置**（单人模式和无其他玩家连接的主机会暂停）；按 Esc 或 F10 关闭。所有修改均即时生效（用鼠标拖动**界面缩放**滑块时除外，该项在松开鼠标时生效），并在关闭窗口和退出游戏时保存到 `user://settings.cfg`。点击**全部重置**可恢复默认设置。在同一次运行会话中，窗口重新打开时会回到上次停留的选项卡，并恢复每一页的滚动位置。

默认值定义在 `gdscript/settings/game_settings.gd` 的 `DEFAULTS` 中，`gdscript/demo/settings_applier.gd` 负责将玩法相关键映射到演示节点的属性上（独立组件的脚本默认值可能不同，下文已注明）。只要不存在已保存的覆盖值，或者点击了**全部重置**，场景中配置好的属性值就会作为默认值使用。将 `SettingsApplier.use_saved_settings` 设为 `false` 可保持场景中编辑的英雄属性不被覆盖，同时仍应用引擎与渲染设置；关卡光照则使用单独的 `DemoImageSettings.use_saved_settings` 开关。实现细节见[UI：设置](systems/ui.md#设置)。

如果脱离演示菜单单独使用英雄，请按[配置方案](configurations.md)直接在 **Inspector**（检查器）中编辑属性。下表标签显示的是默认绑定；运行中的菜单会从 **Input Map**（输入映射）实时替换当前按键。

## 操作

| 设置项 | 键名 | 默认值 | 作用目标 |
|---|---|---|---|
| **按住左键**：直奔光标 / 沿路径前往该点 | `gameplay/hold_mode` | 直奔光标 | `PointClickMoveInput.hold_mode` |
| **右键 + WASD**：关闭 / 侧移 / 转向 | `gameplay/camera_keys_mode` | 转向 | `PointClickMoveInput.keys_with_camera`（脚本默认值：`SIDESTEP`）；选关闭时同时隐藏操作提示中的对应行 |
| **左键 + 右键 + A/D**：关闭 / 侧移 / 斜向 | `gameplay/camera_steer_keys_mode` | 斜向 | `PointClickMoveInput.keys_with_camera_steer`（脚本默认值：`SIDESTEP`）；选关闭时同时隐藏操作提示中的对应行 |
| **后退（S）减速** 0…80%（仅限侧移） | `gameplay/backward_slowdown` | 30% | `LocomotionSettings.backward_speed_multiplier = 1 − value / 100` |
| **按住左键奔跑时隐藏光标** | `gameplay/hide_cursor_on_hold` | 开 | `PointClickMoveInput.hide_cursor_while_held` |
| **按住左键奔跑时，右键只旋转相机** | `gameplay/look_around` | 开 | `PointClickMoveInput.look_around_while_held`；关闭时同时隐藏操作提示中的对应行 |
| **交互方式**：鼠标和按键 / 仅鼠标 / 仅按键 | `gameplay/interaction_mode` | 鼠标和按键 | `InteractablePointer.enabled`、`ClickToInteract.enabled` 和 `ActionPrompt.enabled` |
| **高亮附近可用 E 交互的物体** | `gameplay/highlight_nearby` | 开 | `Main.set_highlight_nearby()`（**交互方式**设为**仅鼠标**时锁定） |

## 相机

| 设置项 | 键名 | 默认值 | 作用目标 |
|---|---|---|---|
| **摄像机配置**：标准 / 更靠近英雄 / 远景视野 / 平滑倾角 | `camera/framing` | 标准 | `OrbitCameraRig.framing`：来自 `gdscript/player/framing/` 的配置（选择标准会清空该属性，保留支架自身的俯仰角和距离设置） |
| **镜头平移** | `camera/pan` | 开 | `OrbitCameraRig.pan_enabled` |
| **镜头回到主角的时机** (主角移动时 / 松开按键时) | `camera/pan_return` | 主角移动时 | `OrbitCameraRig.pan_return` |
| **镜头平移速度** (10–300%) | `camera/pan_speed` | 100% | `OrbitCameraRig.pan_speed` |
| **反转镜头平移方向** | `camera/pan_inverted` | 关 | `OrbitCameraRig.pan_inverted` |
| **按住左键** | `camera/pan_require_button` | 关 | `OrbitCameraRig.pan_require_button` |
| **右键可上下倾斜相机** | `camera/mouse_pitch` | 关 | `OrbitCameraRig.mouse_pitch` |
| **相机随奔跑方向转动** | `camera/follow` | 关 | `OrbitCameraRig.follow_movement` |
| **转动用时** 0…10 秒（0 时显示“立即”） | `camera/follow_time` | 1.1 秒 | `OrbitCameraRig.follow_time`（脚本默认值：1.5 秒） |
| **朝相机奔跑时除外** | `camera/follow_except_toward` | 开 | `OrbitCameraRig.follow_toward_camera_angle`（关闭时设为 `0`，允许朝相机奔跑时偏航角也跟随） |
| **角度** 5…60° | `camera/follow_except_toward_angle` | 30° | 启用该例外时设置 `OrbitCameraRig.follow_toward_camera_angle = value` |
| **奔跑时对齐相机倾角** | `camera/align_pitch` | 关 | `OrbitCameraRig.follow_pitch` |
| **向下倾角** 8…80° | `camera/align_pitch_angle` | 22° | `OrbitCameraRig.follow_pitch_angle = -deg_to_rad(value)`（脚本默认值：−40°） |
| **倾角对齐用时** 0…10 秒（0 时显示“立即”） | `camera/align_pitch_time` | 1.1 秒 | `OrbitCameraRig.follow_pitch_time`（脚本默认值：1.5 秒） |
| **奔跑时对齐相机高度** | `camera/align_height` | 关 | `OrbitCameraRig.follow_zoom` |
| **高度** 0…100% | `camera/align_height_level` | 55% | `OrbitCameraRig.follow_zoom_level = value / 100`（0% 最近／最低，100% 最远／最高） |
| **高度对齐用时** 0…10 秒（0 时显示“立即”） | `camera/align_height_time` | 1.5 秒 | `OrbitCameraRig.follow_zoom_time` |
| **相机转动时光标保持瞄准** | `camera/keep_aim` | 开 | `PointClickMoveInput.keep_aim_on_camera_turn` |
| **相机遇到后方障碍物时停下** | `camera/keep_out_of_geometry` | 开 | `CameraArm.keep_out_of_geometry` |
| **角色被遮挡时拉近** | `camera/pull_in_on_occlusion` | 关 | `CameraArm.pull_in_on_occlusion` |

关闭**镜头平移**后，镜头会立即回到主角身上，暂时无法调整其他平移设置。重新开启后即可继续使用原有设置。详见“[镜头平移](systems/camera.md#镜头平移)”。

**摄像机配置**会以资源名称（没有资源名称时以文件名）列出 `gdscript/player/framing/` 中的每个[取景配置](systems/camera.md#取景配置)，因此添加到该文件夹的 `.tres` 文件会出现在列表中。该设置保存的是文件名；已保存的配置若已不存在，则回退为默认值。默认值为标准，或者英雄场景中赋给 `CameraRig.framing` 的、来自该文件夹的配置。

## 角色

| 设置项 | 键名 | 默认值 | 作用目标 |
|---|---|---|---|
| **英雄外观**：1–10 | `character/look` | 8 · 死灵法师 | `CharacterAppearance.set_look()` |
| **悬浮在地面上方** | `character/hover` | 关 | `Hero/Character/Visual/Hover` 上的 `CharacterHover.enabled`（脚本默认值：`true`；在 `player.tscn` 中禁用）；悬浮会抑制脚步声并应用 `player_floating_fall.tres` |
| **防止从边缘跌落** | `gameplay/ledge_guard` | 开 | `LedgeGuard.enabled` |
| **跳跃**（Space（空格）） | `character/jump` | 开 | `GroundCharacter.can_jump`；关闭时同时隐藏操作提示中的对应行 |
| **跳跃高度** 0.5…1.5 米 | `character/jump_height` | 1.0 米 | `GroundCharacter.jump_height` |
| **冲刺（Shift）** | `character/sprint` | 开 | `GroundCharacter.can_sprint`；关闭时同时隐藏操作提示中的对应行 |
| **Shift**：按住 / 按下开启，再按关闭 | `character/sprint_mode` | 按住 | `CharacterActionInput.sprint_mode` |
| **速度加成** +10…+100% | `character/sprint_bonus` | +50% | `LocomotionSettings.sprint_speed_multiplier = 1 + value / 100` |
| **冲刺疲劳** | `character/fatigue` | 开 | `GroundCharacter.sprint_tires` |
| **体力持续** 3…10 秒 | `character/sprint_duration` | 5.0 秒 | `GroundCharacter.sprint_duration` |

注意：**防止从边缘跌落**虽然显示在**角色**选项卡中，但其偏好键保存在 `gameplay/ledge_guard` 下。

## 界面

| 设置项 | 键名 | 默认值 | 作用目标 |
|---|---|---|---|
| **语言**（已安装的界面翻译） | `interface/language` | English | `TranslationServer.set_locale()` |
| **界面缩放** 50…100% | `interface/ui_scale` | 75% | 根窗口 `content_scale_factor` |
| **光标缩放** 50…200% | `interface/cursor_scale` | 100% | `CursorController.cursor_scale = value / 100`（100% 使用各 `CursorStyle.base_size`，默认为 48 像素） |
| **FPS 计数器** | `interface/fps_counter` | 开 | `DebugPanels/Dock/FpsCounter` 可见性 |
| **操作提示和速度** | `interface/help` | 开 | `DebugPanels/Dock/Controls` 可见性（显示 `DemoControlsHint.get_hint()` 的 `DebugPanel`） |
| **角色路径线** | `interface/path_line` | 关 | `Hero/PathView` 可见性 |
| **角色状态和事件** | `interface/character_state` | 关 | `DebugPanels/Dock/CharacterState` 可见性（显示 `GroundCharacter.get_debug_facts()` 和 `get_debug_log()` 的 `DebugPanel`） |
| **物体：点击区域与交互范围** | `interface/interactables_debug` | 关 | `DebugPanels/Dock/InteractablesState`（显示 `InteractablePointer.get_debug_facts()` 和 `ClickToInteract.get_debug_facts()` 的 `DebugPanel`）以及英雄的 `InteractableDebugView` 的可见性 |
| **调试面板大小**：极小 / 小 / 标准 / 大 | `interface/debug_panel_size` | 标准 | 共享的 `default_style.tres` 的 `DebugPanelStyle.size`：演示项目的所有调试面板（屏幕上的 14、15、19 或 24 px） |

**界面缩放**会统一缩放所有 2D HUD 浮层、操作提示、加载画面和窗口，而不影响 3D 视口（100% 为场景原始制作尺寸）；调试面板保持各自的大小（**调试面板大小**）。用鼠标拖动滑块会在松开鼠标时应用，避免滑块在光标下方移位；键盘与鼠标滚轮调整则会立即生效。

另一项保存的标志 `interface/language_chosen` 用于记录首次启动时是否已选择界面语言（或已在**界面 → 语言**中手动更改）。点击**全部重置**会将 `interface/language` 重置为英文，同时保留 `interface/language_chosen`，确保首次启动的语言选择窗口不会再次出现。

## 显示

| 设置项 | 键名 | 默认值 | 作用目标 |
|---|---|---|---|
| **全屏** | `display/fullscreen` | 关 | `DisplayServer.window_set_mode()` |
| **FPS 上限**：24、30、60、120、240、不限 | `display/max_fps` | 不限 | `Engine.max_fps` |
| **垂直同步（V-Sync）** | `display/vsync` | 关 | `DisplayServer.window_set_vsync_mode()` |
| **物理插值（角色和相机）** | `display/physics_interpolation` | 开 | `SceneTree.physics_interpolation` |
| **障碍物后的剪影描边** | `display/silhouette_outline` | 开 | `OccludedSilhouette.outline_enabled` |

当游戏嵌入在编辑器的 **Game**（游戏）选项卡或其浮动窗口（**Make Game Workspace Floating on Next Play**（下次运行时浮动游戏工作区））中运行时，**全屏**会被禁用，因为该窗口归编辑器管理。如需从编辑器测试全屏，请在 **Game**（游戏）选项卡的选项菜单中关闭 **Embed Game on Next Play**（下次运行时嵌入游戏），让游戏以独立窗口打开。

开启 V-Sync 后，任何大于或等于显示器刷新率的 FPS 上限都会被跳过，以免引擎限帧与 V-Sync 冲突导致帧率跌破刷新率。

关闭物理插值后，角色与相机会明显按 60 Hz 步进（`get_global_transform_interpolated()` 返回上一个物理刻的位置）。在高于 60 Hz 的显示器上会出现肉眼可见的卡顿，且转身时会明显抖动——因为相机每帧都在更新，而角色身体仅在每个物理刻（physics tick）步进一次。

## 图形

默认值与项目的初始渲染设置一致。修改在游戏于半透明窗口后方保持暂停时即会实时生效。

| 设置项 | 键名 | 默认值 | 作用目标 |
|---|---|---|---|
| **几何抗锯齿 (MSAA)**：关闭、2×、4×、8× | `graphics/msaa` | 4× | 根 `Viewport.msaa_3d` |
| **屏幕空间抗锯齿**：关闭、FXAA、SMAA | `graphics/screen_aa` | 关闭 | 根 `Viewport.screen_space_aa` |
| **时间抗锯齿 (TAA)** | `graphics/taa` | 关 | 根 `Viewport.use_taa`（在 FSR 2.2 下锁定） |
| **3D 渲染比例** 50…200% | `graphics/render_scale` | 100% | 根 `Viewport.scaling_3d_scale = value / 100` |
| **分辨率缩放**：双线性、FSR 1.0、FSR 2.2 | `graphics/upscaler` | 双线性 | 根 `Viewport.scaling_3d_mode` |
| **FSR 锐度** 0…100% | `graphics/sharpness` | 90% | 根 `Viewport.fsr_sharpness = 2 − value / 50`（在双线性下锁定） |
| **网格 LOD 阈值** 0…8 像素（0 时显示“完整细节”） | `graphics/mesh_lod` | 1 像素 | 根 `Viewport.mesh_lod_threshold` |
| **启用太阳阴影** | `graphics/shadows` | 开 | 关卡太阳 `DirectionalLight3D.shadow_enabled` |
| **阴影贴图分辨率**：512…8192 | `graphics/shadow_size` | 4096 | `RenderingServer.directional_shadow_atlas_set_size()` |
| **阴影过滤**：硬阴影…极高 | `graphics/shadow_filter` | 极高 | `RenderingServer.directional_soft_shadow_filter_set_quality()` |
| **阴影距离** 10…150 米 | `graphics/shadow_distance` | 70 米 | 关卡太阳 `DirectionalLight3D.directional_shadow_max_distance` |
| **混合阴影级联** | `graphics/shadow_blend_splits` | 关 | 关卡太阳 `DirectionalLight3D.directional_shadow_blend_splits` |
| **阴影淡出起点** 0…100% | `graphics/shadow_fade_start` | 80% | 关卡太阳 `DirectionalLight3D.directional_shadow_fade_start = value / 100` |
| **SSAO 质量**：极低…极高 | `graphics/ssao_quality` | 中 | `RenderingServer.environment_set_ssao_quality()` |
| **SSAO 强度** 0…4 | `graphics/ssao_intensity` | 2.00 | 关卡 `Environment.ssao_intensity` |
| **屏幕空间反射 (SSR)** | `graphics/ssr` | 关 | 关卡 `Environment.ssr_enabled` |
| **屏幕空间间接光照 (SSIL)** | `graphics/ssil` | 关 | 关卡 `Environment.ssil_enabled` |
| **减少渐变色带** | `graphics/debanding` | 关 | 根 `Viewport.use_debanding` |
| **启用体积雾** | `graphics/volumetric_fog` | 关 | 关卡 `Environment.volumetric_fog_enabled` |
| **体积雾密度** 0…0.2 | `graphics/volumetric_fog_density` | 0.050 | 关卡 `Environment.volumetric_fog_density` |

由于 FSR 2.2 已内置时间抗锯齿，选择 FSR 2.2 时**时间抗锯齿 (TAA)** 会锁定，切回其他缩放模式时恢复原状。超过 100% 的渲染比例使用双线性超采样（将比例调至 100% 以上时会将 FSR 切回双线性，而选择 FSR 时会将比例上限限制在 100%）；**FSR 锐度**仅在选择 FSR 时解锁。关闭太阳阴影时阴影相关项锁定，在**画面**选项卡关闭**环境光遮蔽（SSAO）**时 SSAO 质量与强度锁定，关闭体积雾时体积雾密度锁定。当前渲染器（Mobile 或 Compatibility）不支持的效果会锁定并给出提示说明，同时保留为 Forward+ 保存的值。

**阴影距离**同时会移动级联分割边界；**混合阴影级联**以额外 GPU 开销和略少的阴影细节为代价柔化分割接缝。**阴影淡出起点**控制接近最大阴影距离时的淡出范围（80% 表示在最后 20% 距离内淡出，更低的值会拉长淡出范围，100% 则直接截断）。两者在切换关卡时会跟随新关卡的太阳光并保留已保存的选择，也可重置为关卡原本配置的值。

## 画面

**光照预设**可在**经典（1.3.0）**与**当前**（默认，采用 2.0.0 制作的光照）之间切换。**经典（1.3.0）**会恢复 1.3.0 的天空、环境光、雾效与色调映射，并将太阳亮度设为 1.1。切换预设会恢复该预设的图像调整值；之后所做的手动微调会独立于**图形**设置，在重启游戏与切换关卡后持久保留。

每个关卡的 `WorldLighting` 根节点（`shared/world/lighting/world_lighting.gd`）会标识其 `WorldEnvironment` 和 `Sun`。`DemoImageSettings`（`gdscript/demo/image_settings_applier.gd`）在应用用户设置前会克隆一份私有环境副本（包含天空与色彩校正），确保共享 `.tres` 预设不被改动。将 `DemoImageSettings.use_saved_settings = false` 可保留关卡原有的光照设置。

| 设置项 | 键名 | 默认值（两个演示关卡） | 作用目标 |
|---|---|---|---|
| **光照预设**：经典（1.3.0）、当前 | `image/lighting_preset` | 当前 | 光照基准（`0` = 经典，`1` = 当前） |
| **曝光** 0.05…3 | `image/exposure` | 0.95 | `Environment.tonemap_exposure` |
| **对比度** 0.5…2 | `image/contrast` | 0.99 | `Environment.adjustment_contrast` |
| **饱和度** 0…3 | `image/saturation` | 1.35 | `Environment.adjustment_saturation` |
| **辉光** | `image/glow` | 开 | `Environment.glow_enabled` |
| **辉光强度** 0…1 | `image/glow_intensity` | 0.15 | `Environment.glow_intensity`（辉光关闭时锁定） |
| **环境光遮蔽（SSAO）** | `image/ssao` | 开 | `Environment.ssao_enabled` |
| **太阳亮度** 0…5 | `image/sun_energy` | 1.50 | 关卡太阳 `DirectionalLight3D.light_energy` |
| **阴影亮度** 0…3 | `image/ambient_energy` | 0.80 | `Environment.ambient_light_energy` |
| **启用雾** | `image/fog` | 开 | `Environment.fog_enabled` |
| **雾浓度** 0…0.04 | `image/fog_density` | 0.0040 | `Environment.fog_density`（雾关闭时锁定） |

切换到**图形**和**画面**选项卡时，模态背景暗化遮罩会自动隐藏，便于直接观察画面变化。表中列出的是**当前**预设的值。点击**全部重置**会选回**当前**预设，并恢复关卡和项目原本的渲染数值。**对比度**和**饱和度**在**经典（1.3.0）**预设下同样有效：非中性值会开启它的颜色调整，中性值则恢复它原本的处理方式。手动编辑 `user://settings.cfg` 造成的超范围数值会被钳制到有效区间，未知选项则会回退为默认值。

## 声音

| 设置项 | 键名 | 默认值 | 作用目标 |
|---|---|---|---|
| **音量** 0…100%（0 时显示“关”） | `sound/volume` | 100% | `Master` 音频总线音量（`0` 时静音该总线） |
| **脚步声** | `sound/footsteps` | 开 | `CharacterSounds.footsteps_enabled` |
| **跳跃和落地** | `sound/jump` | 开 | `CharacterSounds.jump_enabled` |
| **冲刺起步和冲刺中** | `sound/sprint` | 关 | `CharacterSounds.sprint_enabled`（脚本默认值：`true`） |

## 网络

仅当项目中包含可选的网络演示与 `network` 插件时显示（否则该选项卡会自动隐藏）。

| 设置项 | 键名 | 默认值 | 作用目标 |
|---|---|---|---|
| **加密网络连接（DTLS）** | `network/dtls_enabled` | 关 | `DemoNetTls` 服务端与客户端的 `ENetTransport` 加密 |

开启**加密网络连接（DTLS）**时，如果本地尚无证书，会自动创建本地自签名证书（`user://net_dtls.key` 与 `user://net_dtls.crt`）。**配置加密** / **重新生成证书**可按需创建或重新生成证书，并将任何文件或权限错误直接显示在选项卡中。更改将在下次网络连接或启动服务器时生效。

另一项保存的标志 `network/dtls_prompted` 用于记录是否已响应启动器首次运行时的加密提示；点击**全部重置**会保留 `network/dtls_prompted`，确保已拒绝的提示不会再次出现。

## 更新

| 设置项 | 键名 | 默认值 | 作用目标 |
|---|---|---|---|
| **启用自动检查** | `updates/automatic_check` | 关 | 在启动时及开启此选项时检查是否有更新的稳定版本 |

此选项卡显示 `application/config/version`，并可通过**检查新版本**查询 GitHub Releases 与 Godot Asset Store。若存在更新的稳定版，页面会展示版本号、发布日期、一个打开其下载页面的按钮（Store 有更新版本时打开 Store 的页面，否则打开 GitHub 的页面）以及选项卡角标。该功能不发送任何遥测数据，且自动检查不会在编辑器内运行。`UiRoot/UpdateChecker`（`gdscript/updates/update_checker.gd`）在窗口开关之间保持存活，使进行中的检查能够在后台完成。

## 联动依赖设置

当父级选项关闭、子选项失去作用时，相关控件会自动变暗并锁定：未选**侧移**时的后退减速、选择**仅鼠标**时的**高亮附近可用 E 交互的物体**、关闭**跳跃**时的跳跃高度、关闭**冲刺**时的全部冲刺子项、关闭**冲刺疲劳**时的体力持续时间、关闭对应开关时的相机跟随用时与倾角／高度目标，以及悬浮状态下的脚步声音效。

---

*本页对应 Iso & Orbit 2.0.1。*
