<!-- translation of docs/en/systems/characters.md @ da7ef4bb0fab -->
# 角色

[← 文档目录](../index.md)

> 本文是[英文原文](../../en/systems/characters.md)的翻译。两者不一致时，以英文版为准。

角色模型由脚本使用基础几何网格（胶囊、圆柱、球体、棱柱）拼装而成，与玩法逻辑分离并存放在 `shared/characters/` 下。任何模型都可以用作玩家英雄或关卡 NPC。将装配好的可操控英雄复制到其他项目请参照[将演示中的英雄迁移到你的项目](../integration.md#将演示中的英雄迁移到你的项目)；移动与相机预设见[配置方案](../configurations.md)。

## 模型与装备

| 模型（`shared/characters/models/`） | 外观 | 装备 |
|---|---|---|
| `knight.tscn` | 骑士：板甲、带 T 形面甲和红羽饰的桶盔、带十字徽的红罩袍、肩甲 | 剑、十字圆盾 |
| `ranger.tscn` | 游侠：带长尾的绿兜帽、阴影中微亮的双眼、背负箭袋 | 弓 |
| `mage.tscn` | 巫师：金边钟形紫袍、折弯尖帽、白胡须 | 带光环的悬浮发光宝珠、法术书 |
| `dwarf.tscn` | 矮人：矮壮体型、串珠红胡须、大鼻子、牛角盔 | 双手战斧 |
| `rogue.tscn` | 盗贼：深色兜帽、黄眼、红面罩、三片式披风、腰袋 | 双匕首（左手反握） |

以上五个独立模型共用以下约定：

- 模型面向 −Z，脚底位于局部 `(0, 0, 0)`。
- 双手是名为 `RightHand` 和 `LeftHand` 的空 `Node3D` 挂点。将 `equipment/` 中的武器或道具（法杖、剑、盾、弓、斧、匕首、法书、宝珠）实例化为手部节点的子节点；装备场景的原点即握持点。在编辑器或运行时替换手部节点的子节点即可换装，旋转子节点即可调整武器倾角。
- 共享装备材质（钢、黄铜、皮革、骨骼、发光宝石与眼睛）位于 `shared/characters/materials/`；各外观专属着色器材质位于 `shared/characters/materials/looks/`。身体和服装配色由这些着色器驱动，而不使用共享世界材质。

## 英雄外观

可操控英雄可穿着十种法师外观之一（默认为 8 号外观“死灵法师”），放置在 `Hero/Character/Visual/Hover/Model` 下，从而随 `Visual` 转向并随 `Hover` 悬浮。十种外观全部适配玩家的碰撞胶囊，均带有 `EyeRight` 和 `EyeLeft`，并在 `RightHand` 下持有一柄法杖。

| # | 外观 | 特点 |
|---|---|---|
| 1 | 风暴法师 | 带闪电纹与发光下摆的石板灰长袍、肩部雷云、迸发火花的兜帽顶饰与双眼、球状闪电法杖 |
| 2 | 时空法师 | 青绿与青铜配色长袍、胸口钟面、时钟光环、悬浮齿轮、琥珀镜片黄铜护目镜、沙漏法杖 |
| 3 | 兜帽秘术师 | 深兜帽与披风；阴影中不见面容，唯有一双发光琥珀眼 |
| 4 | 观星者 | 夜蓝星空长袍、新月帽、仰望星空的宽大双眼、星环法杖 |
| 5 | 火焰法师 | 下摆、肩部与头冠饰以烈焰的绯红长袍、炽烈双眼、火焰法杖 |
| 6 | 冰霜法师 | 白毛滚边长袍、冰冠与肩部冰晶、湛蓝双眼、水晶法杖 |
| 7 | 德鲁伊 | 棕袍、树叶披风、分叉鹿角、琥珀竖瞳、虬结种子法杖 |
| 8 | 死灵法师 | 黑紫残破长袍、扇形立领、眼眶绿光、肩部与法杖骷髅 |
| 9 | 大法师 | 白金长袍、白须、高耸蓝宝石尖帽、蓝宝石双眼配单片眼镜、符文腰环 |
| 10 | 战斗法师 | 短袍、板甲肩甲、披风、腰间药水瓶、胯部法书、严峻眉下的金眼、矛形法杖 |

这些模型位于 `shared/characters/models/mage_options/`，法杖位于 `shared/characters/equipment/staff*.tscn`。`RightHand` 距身体轴线 0.52 米，使法杖避开长袍（大法师为 0.55 米，战斗法师为 0.49 米）。英雄外观仅提供 `RightHand`；战斗法师的法书挂载在 `LeftHip`。

在起始关卡（`shared/world/levels/world/world.tscn`）中，全部十种外观在南墙以南（缺口东侧）面朝南方排成带编号的一排，前方留有畅通步道。

## CharacterAppearance

用于在运行时切换英雄模型（**设置 (F10) → 角色 → 英雄外观**）。`set_look(number)` 会释放当前模型，用相同的 `model_name` 实例化新模型，重置其物理插值（防止出现从世界原点滑入的一帧残影），并将新模型的 `RightHand` 交给 `HandSway`。`OccludedSilhouette` 会自动检测新增网格。

| 属性 | 默认值 | 说明 |
|---|---|---|
| `slot` | — | 容纳模型的容器节点（玩家角色上为 `Visual/Hover`，位于由 `GroundCharacter` 旋转的 `Visual` 节点之下） |
| `model_name` | `Model` | 实例化进 `slot` 内的模型节点名称 |
| `models` | — | 可选 `PackedScene` 模型数组；外观编号是此列表从 1 开始的索引 |
| `hand_sway` | — | 可选的 `HandSway`，切换外观时自动重绑到新模型的手部节点 |
| `hand_path` | `RightHand` | 模型场景内指向手持道具手部节点的相对路径 |

`get_look()` 返回当前生效的 1 基索引（若当前模型不在 `models` 中则返回 `0`），`get_model()` 返回当前模型节点或 `null`。信号：`look_changed(model)`。属性 `look` 封装了 `get_look()` 与 `set_look()`，方便存档系统或网络模式通过属性路径直接绑定外观。

### 在可操控英雄上使用自己的模型

1. 打开复制出来的 `gdscript/player/player.tscn`（或在保留节点路径、或重新指定 `PlayableHero` 导出引用的前提下替换 `playable_hero.tscn` 中的 `Character` 实例）。用你的模型场景替换 `Visual/Hover/Model` 并将其根节点命名为 `Model`。在模型场景内部把脚底放在局部 `(0, 0, 0)`、正面朝向 −Z，将 `Visual` 留给 `GroundCharacter` 负责旋转。如果角色需要不同的空间净空，请调整刚体的 `CollisionShape3D` 并重新烘焙导航网格（见[物理层与导航](world-and-navigation.md#物理层与导航)）。
2. 若要支持多外观切换，请在 **Inspector**（检查器）中填写 `Appearance.models`（1 基外观编号），并为每个模型在 `Appearance.hand_path`（默认 `RightHand`）处提供手部节点。若不需要手持道具，可移除 `RightHandSway` 并清空 `Appearance.hand_sway`。`CharacterAppearance.set_look()` 会自动重绑 `HandSway` 和 `OccludedSilhouette`。
3. 若只需单个静态模型，请移除 `Appearance` 并清空 `PlayableHero.appearance`（若不用手持摆动也一并移除 `RightHandSway`）。如果在完整演示项目中保留了 `Appearance`，也务必同步替换 `Appearance.models`——否则 `SettingsApplier` 在启动时会用保存的索引调用 `set_look()`，把模型换回某个法师外观。

请确保模型尺寸适配碰撞胶囊与关卡天花板。当 `CharacterHover.enabled` 为 `true` 时，视觉模型会上浮到刚体上方而碰撞胶囊不会随之抬高，因此需要预留额外的天花板净空或保持 `Hover.enabled` 关闭。`Silhouette.target` 和 `CameraArm.fade_target` 都已指向 `Visual`，因此放在 `Visual` 下的替换模型会自动生效。

## HandSway：握在手中的法杖，而非粘在体侧

`HandSway`（玩家角色上的 `RightHandSway`）相对于手部节点的静止变换施加位移与倾角偏移：

- **步幅摆动：** 由 `GroundCharacter.get_step_phase()` 驱动，与脚步严格同步。每迈一步，手部交替到达前后极值（±7 厘米）并下沉 2.5 厘米，在两步中点经过中心；道具倾角略微滞后（±7°）。摆幅随速度缩放，冲刺时放大 1.5 倍，停步、滞空或脚步未计数（`is_counting_steps()` 为 `false`）时平滑回正。
- **奔跑前倾：** 奔跑速度下道具向前倾斜 6°。
- **弹簧惯性：** 一个 `DampedSpring`（1.8 Hz，阻尼 0.45）读取 `GroundCharacter.get_local_acceleration()`，使道具尖端在加速时后仰、制动时前倾、转弯时向外甩动，且不会受上下楼梯颠簸干扰。触地（`touched_floor`，包含轻柔着陆）按下落速度比例压低手部，起跳时轻微下沉。正值的 `tilt_per_acceleration`（0.45°）滞后于加速度，负值则朝加速方向前倾。

`HandSway` 在 `GroundCharacter` 之后的同一物理刻（physics tick）运行，因此物理插值会以与刚体相同的方式平滑它。步态相位在停步前后保持连续：步中停下再起步会在 `first_step_distance` 处触发下一步，不会出现相位跳变。你可以为另一只手或 NPC 添加额外的 `HandSway` 节点。调参属性位于 **Inspector**（检查器）中的 **Swing** 和 **Inertia** 分组。由于 `HandSway` 读取 `GroundCharacter` 的公开查询，它在网络副本（network replica）上也能以完全相同的方式工作（见[从外部驱动与重放](locomotion.md#从外部驱动与重放)）。

## CharacterHover：悬浮在地面上方

`CharacterHover` 将 `GroundCharacter` 的视觉模型悬浮到地面上方 `height` 处，使其平滑滑过楼梯、轻柔上下起伏、随移动与加速产生模型倾斜，并在触地时轻微下沉。只有视觉模型移动——碰撞刚体依然照常走斜坡、爬楼梯、跳跃、遵守 `LedgeGuard` 并驱动相机。可选的 `FallSettings` 资源可覆写下落速度（演示项目借此实现缓慢漂浮降落）。在演示项目中可通过 **设置 (F10) → 角色 → 悬浮在地面上方** 切换。

请将 `CharacterHover` 放在 `Visual` 与 `Model` 之间：

```
Player (GroundCharacter)   演示项目中的 Hero/Character
└── Visual                 由 GroundCharacter 朝移动朝向旋转
    └── Hover              CharacterHover：抬升、起伏并倾斜自身
        └── Model          当前外观；CharacterAppearance.slot 指向 Visual/Hover
```

因为 `GroundCharacter` 只写入 `Visual` 的旋转，而 `CharacterHover` 只写入自身的变换，两者互不冲突。放置在 `CharacterAppearance.slot`（`Visual/Hover`）内的模型会自动被 `OccludedSilhouette` 和 `CameraArm.fade_target` 识别。模型倾斜在 `Visual` 的局部坐标轴下计算，因此即使为了适配不同朝向的模型而旋转了 `Hover`，倾斜方向仍能准确对齐前进方向。

### 脚步

悬浮期间，`CharacterHover` 通过 `GroundCharacter.set_steps_suppressed(self, true)` 抑制脚步——从而静音 `stepped` 信号、脚步声与法杖步幅摆动——直到模型重新稳稳落回地面才解除抑制。它绝不修改 `steps_enabled`，因此可与玩法开关及其他抑制组件共存；离开场景树时释放抑制，重新入树时再次生效。如果希望某些悬浮生物在飘浮时依然有节奏地蹬地发步，可启用 `steps_while_floating`。检查 `GroundCharacter.is_counting_steps()` 可获知当前是否正在计数脚步。

### 下落

当指定了 `fall`（`FallSettings`；见[移动：下落](locomotion.md#下落)）时，`CharacterHover` 会从开始升起到模型完全降落回地面期间注册一个优先级为 `0` 的下落覆写（`GroundCharacter.set_fall_override(self, fall)`）。跳跃上升不受影响；向下加速度减缓，终端速度受 `fall.max_speed` 限制。在下落中途开启悬浮会在 `braking_time` 内减掉多余下落速度；关闭悬浮则会维持慢速下落直到模型落定，随后恢复正常重力。离开场景树会释放覆写，将 `fall` 留空则保持正常重力。`CharacterHover` 在每次升起开始时重新注册其覆写，因此它此时是优先级为 `0` 的下落覆写中最新的一个，在同优先级覆写之间胜出；任何优先级为 `1` 或更高的玩法覆写都会胜过它。悬浮期间重新赋值 `fall` 会原地更新生效中的覆写。

演示项目指定了 `gdscript/player/player_floating_fall.tres`（`gravity_scale = 0.5`，对比刚体的 `3`；`max_speed =
2 m/s`）。从 1 米跳跃顶点落下时，悬浮英雄落地耗时 0.68 秒而非 0.25 秒，触地速度为 2 米/秒——低于
`landing_min_speed`（2.5 米/秒），只会触发轻柔的 `touched_floor`，不触发 `landed` 也不播放落地音效。

### 如何跟随地面

在地面上时，`CharacterHover` 以时间常数 `glide_time` 向一个前瞻地面高度平滑滑移。由于前瞻距离与平滑滞后量相互匹配，在坡道上几乎零滞后，而在楼梯上则会画出一条平滑斜线，不会在台阶之间一顿一顿地下陷（在每级阶缘上方大约比静态 `height` 低半级台阶）。

前瞻探测以不超过 0.15 米的步进向前最多探测 0.9 米；每一段允许的地面高度变化不超过 `max_step_height` 或最大可行走坡度，且起点落在几何体内部的射线会判为失败，从而在墙体、栅栏、沟壑和受保护的悬崖边缘前及时终止扫描。在坡道拐角过渡处，滑移会柔和圆滑地过渡（在演示项目 15° 坡道折角处约下沉 0.05 米）。

滞空期间与着地那一物理刻，模型 1 对 1 紧跟刚体，使跳跃抛物线和坠落严格符合实测物理；残留的滑移偏移会在 `glide_time` 内衰减归零。

射线预算：悬浮奔跑时每物理刻最多 7 条射线，站立时 1 条，滞空或禁用时 0 条。无论是否开启物理插值，`GroundCharacter.teleport()` 都会立即让悬浮对齐（同时结束进行中的升起）；手动调用 `snap()` 效果相同。`reset_physics_interpolation()` 或单刻水平瞬移超过 1 米也会立即对齐高度，同时允许正在进行的升起继续完成。

### 上下起伏

垂直起伏按流逝时间运行（静止时 `bob_period = 2.4 s`，`bob_height = 4 cm`），并随速度平滑混合：达到基础奔跑速度时频率加快至 `run_bob_rate`（1.5 倍）、振幅缩减至 `run_bob_scale`（0.5 倍），呈现出更沉稳灵动的漂浮感。相位连续积分，因此速度变化绝不会引起模型跳帧；`random_bob_phase` 可错开多名悬浮角色的相位。起伏幅度会被钳制在 `height` 内，确保模型不会陷入地面。

### 倾斜与惯性

- **移动倾斜：** 基础奔跑速度下朝水平行进方向（向前、侧移或后退）倾斜 `run_lean`（8°），冲刺时最高放大至 `max_lean_scale`（1.5 倍）。
- **加速惯性：** 对 `GroundCharacter.get_local_acceleration()` 每 1 米/秒² 施加 `tilt_per_acceleration`，上限为 `max_inertia_tilt`（15°）。符号约定与 `HandSway` 相同：正值滞后于加速度，负值（默认 −0.25°）像悬浮器一样朝加速方向前倾。
- 移动倾斜与加速惯性都经过 `DampedSpring`（`spring_frequency = 1.5 Hz`，`spring_damping = 0.5`）滤波，并围绕 `tilt_pivot_height`（脚底上方 0.9 米，接近腰部）旋转，以免脚底大幅甩动。
- **触地与起跳下沉：** `touched_floor` 按每 1 米/秒下落速度乘以 `landing_kick` 将模型向下压，`jumped` 施加 `jump_kick`，随后由弹簧回弹。下沉量同时受 `max_drop`（0.15 米）和当前悬浮高度钳制（演示项目的 `landing_kick = 0.2` 在 2 米/秒触地时约下沉 2 厘米）。

### 开启与关闭

启用 `enabled` 会在 `rise_time`（0.5 秒）内将模型平滑抬升至 `height`；关闭则用相同时长平滑落回地面，并在触地时恢复脚步。起伏、模型倾斜和下沉都会按升起进度缩放。在第一个物理刻之前就启用 `enabled`（在场景中预设或由启动设置应用）会直接从完全悬浮状态开始，不播放升起动画。

`floating_changed(floating)` 在开始升起时发出 `true`，在完全落回地面后发出 `false`。`is_floating()` 报告当前状态，`get_hover_height()` 返回模型当前高于刚体脚底的垂直偏移量。

升降进度——以及它所切换的脚步抑制与下落覆写——注册为一个 `CharacterTickComponent`（`GroundCharacter.add_tick_component()`；见[从外部驱动与重放](locomotion.md#从外部驱动与重放)），因此会在回滚重放和网络副本中确定性推进，并序列化在 `CharacterState` 内部。视觉滑移、起伏与弹簧倾斜则在刚体之后的物理刻中运行。

### 属性

| 分组 | 属性 | 默认值 | 说明 |
|---|---|---|---|
| | `character` | — | 目标 `GroundCharacter`（留空时自动查找最近的祖先节点） |
| | `enabled` | `true`（`player.tscn` 中为 `false`） | 是否启用悬浮 |
| | `height` | 0.35 米 | 模型脚底悬浮在地面上方的高度 |
| | `rise_time` | 0.5 秒 | 升起与降落的过渡时长（`0` 为瞬时切换） |
| | `steps_while_floating` | `false` | 悬浮期间是否继续计数脚步 |
| | `fall` | —（演示项目中为 `player_floating_fall.tres`） | 悬浮期间可选的 `FallSettings` 下落覆写 |
| **Glide** | `glide_time` | 0.3 秒 | 完成 95% 地面高度变化的时间（`0` 紧跟每一级台阶） |
| **Sway** | `bob_height` | 0.04 米 | 站立时的垂直起伏振幅 |
| **Sway** | `bob_period` | 2.4 秒 | 站立时的完整起伏周期时长（下限 0.5 秒） |
| **Sway** | `run_bob_scale` | `0.5` | 奔跑速度下的起伏振幅比例 |
| **Sway** | `run_bob_rate` | `1.5` | 奔跑速度下的起伏频率倍率 |
| **Sway** | `random_bob_phase` | `true` | 随机化初始起伏相位 |
| **Tilt** | `run_lean` | 8° | 奔跑速度下朝前进方向的倾斜角度 |
| **Tilt** | `max_lean_scale` | `1.5` | 冲刺时的最大倾斜倍率 |
| **Tilt** | `tilt_pivot_height` | 0.9 米 | 倾斜支点高于脚底的高度 |
| **Inertia** | `tilt_per_acceleration` | −0.25° 每米/秒² | 正值滞后于加速度；负值朝加速度方向前倾 |
| **Inertia** | `max_inertia_tilt` | 15° | 由加速度产生的最大倾斜角 |
| **Inertia** | `landing_kick` | `0.05`（演示项目中为 `0.2`） | `touched_floor` 时每 1 米/秒下落速度施加的向下冲量 |
| **Inertia** | `jump_kick` | 0.3 米/秒 | 起跳瞬间施加的向下冲量 |
| **Inertia** | `max_drop` | 0.15 米 | 最大下沉量（同时受当前悬浮高度限制） |
| **Inertia** | `spring_frequency`、`spring_damping` | 1.5 Hz、`0.5` | 倾斜与下沉共用的 `DampedSpring` 参数 |

### 注意事项

- 由于模型比刚体高出 `height`，而 `OrbitCameraRig.focus_height` 和 `CameraArm.occlusion_points` 均从刚体原点起算，若配置了较高的悬浮高度，请同步调高这两项。
- 碰撞胶囊不会随视觉模型升高，因此低矮天花板可能与悬浮模型穿插。
- `CharacterHover` 仅平滑模型的楼梯起伏；若要平滑相机垂直运动，请使用 `OrbitCameraRig.height_follow_time`（演示项目中为 0.15 秒）。
- 如果 `fall.max_speed < GroundCharacter.landing_min_speed`，悬浮跳跃只会发出 `touched_floor` 而不发出 `landed`。若希望悬浮状态也有落地音效，请提高 `fall.max_speed` 或降低 `landing_min_speed`。
- 上方向必须为 +Y（`Vector3.UP`），与 `GroundCharacter` 保持一致。
- 当 `Engine.time_scale` 为 `0` 时，`CharacterHover` 和 `HandSway` 都会定格当前姿态（见 [GroundCharacter](locomotion.md#groundcharacter)）。
- 由于 `CharacterHover` 读取 `GroundCharacter.is_on_ground()` 并在网络副本传送时瞬时对齐，网络副本的悬浮效果与本地模拟角色完全一致；回滚重放中升降进度也会与物理刻严丝合缝地推进。
- 无效配置会在启动时打印警告（例如悬浮节点不在 `Visual` 下、缺少模型、同一角色重复挂多个悬浮组件，或 `CharacterAppearance.slot` 未指向悬浮节点）。
- `DampedSpring`（由 `CharacterHover` 和 `HandSway` 共用）提供 `update(target, frequency, damping, delta)`、`value`、`speed`、`keep_within(limit)` 与 `reset()`，对高刚度弹簧会自动细分步进以保持数值稳定。

### 实测表现

在 `tests/character_state_checks.gd` 中以演示项目默认参数、每秒 60 个物理刻验证（测量路径时关闭上下起伏）：

- 站立：脚底上方 0.31–0.39 米（0.35 米高度 ± 4 厘米起伏）。
- 平台东侧楼梯：每刻垂直变化 ≤ 0.031 米（对比刚体的上阶 0.100 米和下阶 0.138 米），沿行进方向单调过渡，与台阶保持 ≥ 0.17 米净空。
- 沿坡道行走：离地 0.347–0.350 米且零滞后；坡道折角处轻微下探至约 0.30 米。
- 关闭下沉冲量的跳跃：滞空与落地高度误差在 0.6 毫米以内；开启冲量后，2 米/秒触地下沉 0.021 米。
- 缓降下落：1 米跳跃顶点为 1.000 米，以 2.00 米/秒触地且不触发 `landed`。在 6.4 米/秒下落途中开启悬浮，0.3 秒内减速至 2.2 米/秒（每刻 ≤ 0.67 米/秒）；在下落途中关闭悬浮，会保持 2 米/秒降落 30 刻完成降落过渡，再恢复 29.4 米/秒² 重力。
- 在受保护平台边缘、0.4 米方块前以及带墙露台前：零异常下陷或突升。
- 奔跑途中切换开关：每刻变化 ≤ 0.018 米；31 刻内落定（`rise_time = 0.5 s`）并恢复脚步。若启动时保存为开启，英雄从第 1 帧起即处于悬浮状态。

## OccludedSilhouette：整体剪影、武器轮廓与外缘描边

当墙体、山峰、房屋或树木遮挡英雄时，`OccludedSilhouette` 会绘制一层纯色浅蓝剪影，在其上勾勒手持装备，并在整个人物外围渲染一圈明亮的外缘描边。

`OccludedSilhouette`（`player.tscn` 中的 `Silhouette`）会为 `target` 下的每个网格——包括之后通过 `SceneTree.node_added` 动态加入的网格（如切换外观或武器）——分配 `material_overlay`，同时不改动模型的基础材质，因此将同一模型摆放到关卡别处时不会显示剪影。身体网格与位于 `gear_nodes`（`RightHand`、`LeftHand`）下的网格会获得不同的通道链；如果骨骼挂点名称不同，请更新 `gear_nodes`（未匹配的节点默认走身体通道链）。网格上原有的 `material_overlay` 会被替换。

模板缓冲区（stencil buffer）确保每个屏幕像素只着色一次：每个通道仅在模板值低于自身时绘制，并立即写入自身值（`stencil_mode read, write, compare_greater, N`）。着色器与材质位于 `addons/iso_orbit/occluded_silhouette/`：

| 通道 | `render_priority` | 模板值 | 作用 |
|---|---|---|---|
| `silhouette_mask` | `1` | 写入 `4` | 不可见的深度测试通道，标记角色可见像素，使剪影通道跳过它们 |
| `silhouette_body` | `2` | `< 2` → `2` | 平涂身体填充，将重叠的身体部位融合成单一整洁剪影 |
| `silhouette_gear` | `3` | `< 3` → `3` | 绘制在身体之上的浅色手持装备填充，带有独立轮廓 |
| `silhouette_outline` | `4` | `< 1` → `1` | 沿顶点法线按屏幕高度 0.4% 外扩的外缘描边，仅绘制在完整剪影之外 |

各通道仅在遮挡物至少比片元近 30 厘米时才渲染（深度线性化位于 `silhouette_common.gdshaderinc`）。由于透明物体优先按 `render_priority` 排序，每个通道会先画完所有网格再进入下一通道。如需修改 30 厘米间隙阈值，请在场景启动前同时修改身体、装备和描边三个材质的 `min_gap`（`OccludedSilhouette` 在 `_ready()` 中构建通道链）。

`outline_enabled`（**设置 (F10) → 显示 → 障碍物后的剪影描边**）用于开关最后的外缘描边通道。描边宽度由 `silhouette_outline.tres` 中的 `width` 控制，颜色由各通道材质的 `color` 控制。

已在 Forward+ 渲染器上验证。在 Godot 4.5+ 中，模板读取属于实验性特性且要求使用透明通道。在 Godot 4.7（D3D12 和 Vulkan）中，着色器投影矩阵的 Y 轴反向（`PROJECTION_MATRIX[1][1] < 0`），因此描边着色器在将屏幕比例换算为米时使用了 `abs()`，防止外缘描边翻转消失。

## 编辑模型

尽管这些角色 `.tscn` 文件最初由脚本从基础几何体生成，但它们本身是标准的 Godot 场景，可以直接在编辑器中打开并修改。

---

*本页对应 Iso & Orbit 2.0.0。*
