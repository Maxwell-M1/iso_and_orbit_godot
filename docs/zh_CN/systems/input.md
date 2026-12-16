<!-- translation of docs/en/systems/input.md @ 953ad657409c -->
# 输入

[← 文档目录](../index.md)

> 本文是[英文原文](../../en/systems/input.md)的翻译。两者不一致时，以英文版为准。

两个节点负责将玩家输入转换为移动与动作命令，两者本身都不会移动角色刚体。

- `PointClickMoveInput`：左键、右键和右键 + WASD → `NavigationMover.move_to()`、`steer()` 和 `stop()`。
- `CharacterActionInput`：Shift 和 Space（空格） → `GroundCharacter.sprint_requested` 和 `jump()`。

这两个节点都位于可操控英雄场景（`gdscript/player/playable_hero.tscn`）中，而不是放在 `player.tscn` 里，因此同一个角色场景也可以直接改由 AI 驱动。面向玩家的操作说明见[操作](../controls.md)。将装配好的英雄复制到其他项目的方法见[将演示中的英雄迁移到你的项目](../integration.md#将演示中的英雄迁移到你的项目)；预设参数组合见[配置方案](../configurations.md)。

## PointClickMoveInput

| 输入 | 命令 |
|---|---|
| 左键点击地面 | `move_to(point)`：从相机向 `ground_mask` 发射一条物理射线以拾取地面点 |
| 按住左键 | 根据 `hold_mode`，执行 `steer()` 朝向光标方向，或执行 `move_to()` 前往光标下方的地面点 |
| 先按住右键，再按左键（或在 `hold_delay` 内同时按下） | 沿相机正前方执行 `steer()`；A 和 D 控制斜向前方偏转（`keys_with_camera_steer`） |
| 先按住左键，再按右键 | 不下达新命令：按住左键继续沿当前瞄准方向引导，右键仅环绕旋转相机（`look_around_while_held`） |
| 右键 + WASD | 以 `SIDESTEP` 或 `TURN` 模式相对相机执行 `steer()`（`keys_with_camera`）；松开时执行 `stop()` |

每个物理刻（physics tick）的命令优先级都在一处集中裁决（`_physics_process()`）：生效中的左键按住优先，否则由右键 + WASD 驱动角色。因此，在按住右键和 W 时松开左键，角色不会停下——右键 + W 会立即接管控制。

反过来，在左键 + 右键奔跑期间松开右键时，角色会保持原先的相机正前航向（`keep_camera_course`）。在经过 `cursor_takeover_delay`（0.2 秒，避免手刚结束环绕相机时误触发接管）之后，只要鼠标移动超过 8 像素，光标就会接管引导，且从角色当前航向前方 4 米处的瞄准点起算。在此之前松开左键会沿该航向平滑制动，因此无论按哪种顺序松开左键和右键都能停下，而不会突然转向旧的光标位置。当 `keep_camera_course` 为 `false` 时，松开右键瞬间光标会从环绕前的屏幕位置立刻接管，可能导致角色猛然转向。

### 奔跑时环顾四周

当按住左键已经进入光标引导状态时，再按下右键只会环绕相机（`look_around_while_held` 默认为 `true`）：此时玩家是想环顾四周，而不是把移动方向交给相机。禁用该选项后，按下右键会立刻让角色转向相机正前方；在相机自动跟随关闭时，这很少是玩家想要奔跑的方向。按下顺序会在按下右键的那一刻确定：

- **光标引导期间（左键按住已超过 `hold_delay`）：** 进入环顾模式——右键仅环绕相机。
- **左键尚未成为按住状态（处于 `hold_delay` 的 0.2 秒内）或先按下右键：** 进入相机引导奔跑，沿相机正前方前进。
- **松开右键后左键按住仍在保持相机航向期间（`keep_camera_course`）：** 恢复相机引导奔跑。一旦鼠标移动并由光标接管引导，下一次按下右键则会进入环顾模式。

此行为假设 `camera_steer_action` 通过 `OrbitCameraRig.rotate_action` 环绕相机（两者默认均为 `camera_rotate`），因此按住右键移动鼠标时不会改变光标瞄准位置。如果你使用了不同的动作，或相机不会在 `camera_steer_action` 时环绕，请将 `look_around_while_held` 设为 `false`。环顾期间由于左键按住仍掌握控制权，WASD 不会产生效果。

环顾期间，引导并不跟随原始鼠标移动量，而是追踪相对于角色脚底的地面瞄准点（与 `keep_aim_on_camera_turn` 使用同一机制）。在 `STEER` 模式下，鼠标环绕相机时角色会继续朝该地面点奔跑；松开右键后，隐藏的光标会回到该位置，鼠标移动随之恢复引导。如果大幅环绕使该瞄准点移出屏幕，组件会沿同一航向将其拉近，以避免在窗口边缘突然转向。

在 `FOLLOW_POINT` 模式下，环顾期间以及环顾结束后鼠标移动之前（同样需在 `cursor_takeover_delay` 后移动超过 8 像素，与 `keep_camera_course` 一致），目的地会相对于角色脚底保持固定，使角色维持当前航向而不会提前到达。如果从新相机视角对同一片地面重新发射射线，可能会改命中挡在中间的坡道或平台。如果按住前就已经到达脚底位置，则没有需要保留的偏移，角色会保持原地不动。松开右键后，除非有障碍物挡住，光标会从新的视角瞄准该保留点。

如果在右键仍在环绕相机时松开左键，隐藏的光标会在松开右键后重新出现在保留的瞄准点上，而不是相机支架在环绕前记录的旧位置。

当 `keep_aim_on_camera_turn` 为 `false` 时，光标固定在屏幕上，环绕相机会带动奔跑方向一起旋转（环绕 90° 则奔跑方向偏转 90°），与自动相机跟随的表现一致。若要在不停步的情况下从环顾切换到相机引导奔跑，请保持按住右键并松开再重新按下左键。当 `look_around_while_held` 为 `false` 时，无论按下顺序如何，同时按住左键和右键都会沿相机朝向引导。

### 点击还是按住

按下左键（`move_action`）持续超过 `hold_delay`（0.2 秒）后会转为按住状态。在该延迟到期前，角色保持当前状态（站立或延续已有移动），既不显示点击标记，也不生成新路径。

- **在 `hold_delay` 内松开（点击）：** 角色沿导航路径跑向按下左键那一刻采样的地面点，即使按下后光标移动过也是如此。此时会触发 `destination_picked(point)` 并显示点击标记，直到角色到达终点，或被按住操作/移动按键取消路径。
- **按住超过 `hold_delay`（按住）：** 触发 `hold_started`，角色立即跟随光标移动，不会先转向按下时的点。如果在按下瞬间就采样路径，角色可能会先绕向附近障碍物的另一侧，反而偏离光标方向。

由于点击判定需要等待左键松开，点击起步会比按下瞬间晚约 0.1 秒。在 `hold_delay` 期间，光标留在鼠标移到的位置，自动相机跟随也不会被打断。当按下转为按住后，引导从当前光标位置开始。`hold_pending_changed(true)` 会报告这段等待窗口，`hold_pending_changed(false)` 则表示等待结束；可操控英雄场景未连接该信号。不要像 1.3.0 之前的版本那样把 `hold_pending_changed` 连接到 `OrbitCameraRig.set_follow_paused()`，否则每次点击都会暂停并重启正在进行的相机跟随转向。

如果按下左键时已经按住了右键（`camera_steer_action`），则会跳过点击判定，角色立即沿相机正前方引导。

### 按住模式

`hold_mode`（**设置 (F10) → 操作 → 按住左键**）：

- `STEER`（默认）：不经寻路直接朝光标引导。角色会沿障碍物滑动并朝光标跑上坡道。在 `steer_dead_zone`（角色周围 0.5 米）内会锁定引导方向，防止光标微小晃动引起抖动。松开左键后平滑制动直至停下。
- `FOLLOW_POINT`：沿导航路径前往光标下方的地面点。随着光标移动，路径会不断重建，因此在高度变化附近（例如坡道或平台边缘），路线可能在多条备选路径之间切换。松开左键后，角色会继续跑完前往最后采样点的路径，并触发 `destination_picked(point)`。当 `stop_on_release` 为 `true` 时，松开左键会改为原地制动；短促的左键点击仍会跑向选中的目标点。如果找不到路径，移动控制器会回退为直线移动，且部分路径可能会在目标点之前提前停下（见[移动](locomotion.md#navigationmover)）。

### 配合右键的按键

移动按键（默认为 WASD）仅在按住右键（`camera_steer_action`）、即鼠标环绕相机且光标被捕获时生效。未按右键时，WASD 无效。可在 **Inspector**（检查器）的 **Keys** 分组中分别为单独按住右键（`keys_with_camera`）以及同时按住左键 + 右键（`keys_with_camera_steer`）选择 `OFF`、`SIDESTEP` 或 `TURN`。

| 输入 | `SIDESTEP` | `TURN` |
|---|---|---|
| 右键 + W | 沿相机朝向前进 | 沿相机朝向前进 |
| 右键 + A / D | 横向侧移，面朝相机前方 | 向左 / 向右转身并朝该方向移动 |
| 右键 + S | 向后倒退，面朝相机前方（较慢） | 转身朝向相机奔跑 |
| 同时按两个键（W + A、S + D 等） | 斜向移动，面朝相机前方 | 斜向移动，面朝前进方向 |
| 左键 + 右键 + A / D | 斜向前进，面朝相机前方 | 斜向前进，面朝前进方向 |

这两个属性在脚本中均默认为 `SIDESTEP`；演示项目与 `playable_hero.tscn` 将两者都覆写为 `TURN`。将 `keys_with_camera_steer` 设为 `OFF` 会在左键 + 右键移动期间禁用 A 和 D，但左键 + 右键本身仍会沿相机朝向引导。若要禁用左键 + 右键引导本身，需要清空 `camera_steer_action`，这也会同时禁用环顾模式和右键 + WASD 移动。

斜向移动保持全速奔跑。后退移动更慢：`NavigationMover` 会根据移动方向与面朝向量的反向程度按比例缩放速度（见[移动](locomotion.md#navigationmover)）。在 `SIDESTEP` 模式下，`PointClickMoveInput` 会将相机前方方向作为 `steer(direction, facing)` 的 `facing` 参数传入。停下后角色会维持这一朝向，直到下一次左键点击或按住将其转向新的奔跑方向。

松开移动按键或松开右键都会让角色平滑制动。仅按住右键（不按移动按键）不会取消已有的点击移动路径，因此你可以在跑向点击目标的途中环绕相机。按住右键的同时按下任意移动按键会取消该路径并淡出点击标记。移动按键读取 **Project → Project Settings → Input Map**（项目 → 项目设置 → 输入映射）中的 `move_forward`、`move_back`、`move_left` 和 `move_right` 动作，按物理键位绑定（见[项目配置](../project-setup.md#输入动作)）。

### 按住左键时的光标行为

**隐藏光标（`hide_cursor_while_held`，默认开启）** 短按时光标保持可见。按住左键超过 `hold_delay` 后，光标隐藏，松开时回到瞄准位置。在 macOS 上，`MOUSE_MODE_CAPTURED` 将系统指针固定在窗口中心，角色根据鼠标的相对移动量转向。其他平台使用 `MOUSE_MODE_CONFINED_HIDDEN`。旋转相机后，若松开右键时仍按住左键，就会恢复对角色的控制，光标保持隐藏。暂停时光标立即显示。窗口或应用失去焦点时还会取消当前的按下操作。`is_cursor_hidden()` 可查询此组件是否正在隐藏光标。

**在 macOS 上显示光标。** 关闭 `hide_cursor_while_held` 后，演示项目会捕获系统指针，并在瞄准位置绘制游戏光标。这样，程序坞和窗口边框就不会改变光标形状，在 macOS 全屏模式下也一样。瞄准点会停在仍能完整显示箭头的位置。松开鼠标左键后，系统指针会回到瞄准位置。单独使用该组件且未提供光标绘制功能时，可见指针仍可自由移动。

**保持瞄准（`keep_aim_on_camera_turn`，默认为 `true`）：** 按住左键时，引导方向来自光标的屏幕位置。如果光标停在屏幕原地不动而相机旋转，光标下方就会换到另一处地面，导致角色与相机互相追逐打转。开启此选项后，左键进入按住状态时瞄准点会随世界同步移动，从而在相机旋转期间（无论是自动跟随还是右键环顾）保持稳定的奔跑航向；主动移动鼠标仍可正常转向。在 `hold_delay` 期间、按住尚未开始之前，光标不会被改动。

当 `keep_aim_on_camera_turn` 为 `false` 时，引导表现类似方向盘：把光标保持在右侧会让角色一直向右拐弯，直到光标落在正前方。在不允许强制移动光标位置的平台（如 Wayland）上，奔跑航向仍会保持稳定，而可见光标停留在原地。

光标校准在相机完成当前渲染帧更新之后的 `_process()` 中执行（`process_priority = 1`，而相机支架为 `0`）。`PointClickMoveInput` 直接读取 `Camera3D`，不依赖 `OrbitCameraRig`。

### 属性

| 分组 | 属性 | 默认值 | 说明 |
|---|---|---|---|
| | `mover` | — | 要下达命令的 `NavigationMover`（必填） |
| | `camera` | — | 用于射线检测与视角方向的 `Camera3D`；留空时使用视口当前相机 |
| | `move_action` | `move_to_cursor` | 左键点击与按住对应的输入动作 |
| | `hold_mode` | `STEER` | 按住左键时的行为（`STEER` 或 `FOLLOW_POINT`） |
| | `keep_aim_on_camera_turn` | `true` | 相机旋转时让瞄准保持在同一地面点上 |
| | `hide_cursor_while_held` | `true` | 在生效的左键按住期间隐藏光标 |
| | `camera_steer_action` | `camera_rotate` | 与左键配合实现相机引导奔跑、环顾四周以及右键 + WASD 的动作；清空将同时禁用三者 |
| | `look_around_while_held` | `true` | 光标引导期间按右键仅环绕相机并保持航向；`false` 则无论顺序均沿相机朝向引导 |
| | `keep_camera_course` | `true` | 左键 + 右键期间松开右键后先维持相机航向，直到鼠标移动再从角色前方接管引导；`false` 则立即从环绕前的光标位置接管 |
| | `cursor_takeover_delay` | 0.2 秒 | 松开右键后允许鼠标移动接管 `keep_camera_course` 奔跑的最短延迟 |
| | `ground_mask` | 层 1 | 左键点击射线检测的物理层。请排除角色层（层 2）和隐形边界（层 4） |
| | `hold_delay` | 0.2 秒 | 左键按下转为按住状态的时长 |
| | `steer_dead_zone` | 0.5 米 | `STEER`：角色周围锁定引导方向的半径 |
| | `stop_on_release` | `false` | `FOLLOW_POINT`：松开左键时立即制动，而不是继续走完到最后一点的路径 |
| | `ray_length` | 1000 米 | 相机射线的最大长度 |
| **Keys** | `keys_with_camera` | `SIDESTEP`（演示项目中为 `TURN`） | 右键 + WASD 模式（`OFF`、`SIDESTEP` 或 `TURN`） |
| **Keys** | `keys_with_camera_steer` | `SIDESTEP`（演示项目中为 `TURN`） | 左键 + 右键 + A/D 模式（`OFF`、`SIDESTEP` 或 `TURN`） |
| **Keys** | `move_forward_action` … `move_right_action` | `move_forward` … `move_right` | 移动按键在 **Input Map**（输入映射）中的动作名 |

`ground_mask` 用于过滤左键射线检测的物理碰撞体，而 `NavigationMover.navigation_layers` 用于过滤可行走的导航区域——两者是相互独立的掩码。务必从 `ground_mask` 中排除角色和隐形边界，以免点击被阻挡体截断而无法落到地面上。

上表列出的是脚本默认值，并注明了演示项目中覆写为 `TURN` 的项。在演示项目中，`SettingsApplier` 会在启动时把 `user://settings.cfg` 里保存的设置应用到 `hold_mode`、`hide_cursor_while_held`、两种按键模式、`look_around_while_held` 以及 `keep_aim_on_camera_turn`。脱离 `SettingsApplier` 单独使用 `playable_hero.tscn` 副本时，会使用场景中配置的值。

### 信号、查询与取消

| 成员 | 类型 | 说明 |
|---|---|---|
| `destination_picked(point)` | 信号 | 左键点击选中地面点时触发，或在 `FOLLOW_POINT` 模式下（`stop_on_release` 为 `false`）松开左键时触发 |
| `hold_started` | 信号 | 左键按下超过 `hold_delay`（或按住右键时立即按下左键）时触发 |
| `hold_ended` | 信号 | 生效中的按住状态结束时触发：松开左键、调用 `cancel()`，或在察觉到松开之前就收到新的左键按下（松开与按下发生在两个物理刻之间）。每个 `hold_started` 都有对应的 `hold_ended` |
| `hold_pending_changed(pending)` | 信号 | 左键按下并等待 `hold_delay` 时传入 `true` 触发；判定为点击、按住或被取消时传入 `false` 触发 |
| `run_requested` | 信号 | 玩家输入发起新的移动命令时触发：点击新目标点、开始新的按住操作，或从静止通过右键 + WASD 起步。点击当前目的地，或右键 + WASD 接管刚松开的按住状态时不会触发。在 `playable_hero.tscn` 中连接到 `CameraRig.end_follow_wait()`（见[相机](camera.md#跟随模式)） |
| `hold_steer_changed(steer)` | 信号 | 按住期间引导奔跑的来源（`get_hold_steer()`）改变时触发：按住开始或结束、按住期间按下或松开右键，或光标接管相机的方向。在 `hold_started` 之后以及 `hold_ended` 之后到达 |
| `is_holding()` | 查询 | 左键按住处于生效状态（`hold_started` 与 `hold_ended` 之间）时返回 `true` |
| `get_hold_steer()` | 查询 | 当前引导按住奔跑的来源（`HoldSteer`）：`NONE`（没有按住，包括按下仍在等待 `hold_delay` 时）、`CURSOR`（奔跑跟随光标）、`CAMERA`（先按住右键，或在按下变为按住之前按下右键，或在 `look_around_while_held` 关闭时于按住期间按下；松开右键后，直到鼠标接管相机的方向为止）、`LOOK_AROUND`（在跟随光标奔跑时按下的右键只转动相机）。奔跑本身也按同一答案引导 |
| `is_cursor_hidden()` | 查询 | 当前组件正在隐藏光标时返回 `true` |
| `click_filter` | 属性 | 可选的 `Callable(screen_position: Vector2) -> bool`，在左键按下时先于其他任何处理被调用；返回 `true` 即接管此次按下（不放置地面标记，也不进入按住）。`ClickToInteract` 设置它来拾取可交互对象 |

调用 `cancel()` 会重置 `PointClickMoveInput` 当前处理的任何按下或按住状态：

- 处于 `hold_delay` 内的待判定左键按下会被丢弃，松开时不再触发 `destination_picked(point)`。
- 生效中的左键按住引导（包括 `FOLLOW_POINT`，且不会继续跑向最后一点）以及右键 + WASD 引导都会平滑制动停下；如果此前处于按住状态，会触发 `hold_ended`。
- 如果光标正由本组件隐藏，光标会在上次瞄准位置重新显示。
- 此时仍按着不放的左键会被忽略，直到重新按下；右键 + WASD 按键会在每个物理刻轮询，只要操作仍处于启用状态就会立即恢复响应。
- 已经启动的点击移动路径归 `NavigationMover` 管理，会持续运行直到调用 `NavigationMover.stop()` 或 `NavigationMover.halt()`。`PlayableHero` 会在传送前以及将 `controls_enabled` 设为 `false` 时自动调用 `cancel()`。

启动时，`PointClickMoveInput` 会检查每个已配置的动作是否存在于 **Input Map**（输入映射）中，并对每个缺失动作记录一次错误；此后会跳过缺失动作，避免反复刷屏报错；如果只有部分移动按键缺失，其余按键仍能正常工作。`CharacterActionInput` 和 `OrbitCameraRig` 也遵循同一规则。

## CharacterActionInput

| 属性 | 默认值 | 说明 |
|---|---|---|
| `character` | — | 要下达命令的 `GroundCharacter` |
| `sprint_action` | `sprint` | Shift |
| `jump_action` | `jump` | Space |
| `sprint_mode` | `HOLD` | `HOLD`：按住 Shift 期间冲刺。`TOGGLE`：按一次开启冲刺，再按一次关闭；体力力竭时也会自动关闭，体力恢复后保持关闭 |

`CharacterActionInput` 只负责转发请求；是否允许因体力而冲刺以及是否允许跳跃由 `GroundCharacter` 决定。它的物理处理优先级比 `GroundCharacter` 早一级（`process_physics_priority = -1`），因此按键的按下与松开都能在当前物理刻抵达角色刚体，不会多出 1 刻延迟。`is_sprint_toggled()` 返回当前的 `TOGGLE` 切换状态。

### 避免 Shift 卡键

在 `HOLD` 模式下，冲刺状态每个物理刻都会读取，因此松开 Shift 通常会立即结束冲刺。不过，在编辑器内嵌的 **Game**（游戏）选项卡中，或按键事件被操作系统拦截时，偶尔会出现按键释放事件丢失的情况。当绑定到 `sprint_action` 的所有按键都是修饰键（Shift、Ctrl、Alt 或 Meta）时，`CharacterActionInput` 会在后续鼠标和键盘事件中交叉核对修饰键标志位，从而清除任何卡住的冲刺状态。当前绑定是动态查询的，因此也支持运行时改键；非修饰键绑定的冲刺按键则使用标准的动作轮询。

---

*本页对应 Iso & Orbit 2.0.0。*
