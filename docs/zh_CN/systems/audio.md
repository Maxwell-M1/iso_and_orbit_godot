<!-- translation of docs/en/systems/audio.md @ a0241d8914bf -->
# 音频

[← 文档目录](../index.md)

> 本文是[英文原文](../../en/systems/audio.md)的翻译。两者不一致时，以英文版为准。

`GroundCharacter` 会为离散的移动事件发出信号（`stepped(sprinting)`、`jumped`、`landed(impact_speed)` 和 `sprint_changed(sprinting)`；见[角色报告的状态与事件](locomotion.md#角色报告的状态与事件)）。音频、视觉特效和动画只需连接这些信号，而 `GroundCharacter` 本身与之完全解耦。当脚步计数被禁用或抑制时（`steps_enabled` 为 `false` 或 `CharacterHover` 正在悬浮），无论 `footsteps_enabled` 是否开启，都不会播放脚步声。悬浮中的英雄以 2 米/秒下落触地时低于 `landing_min_speed`（2.5 米/秒），只会触发 `touched_floor` 而不会触发 `landed`，因此也不会播放重落地闷响。

## CharacterSounds

`CharacterSounds`（`Hero/Character/Sounds`）是 `GroundCharacter` 的一个 `Node3D` 子节点，内含多个 `AudioStreamPlayer3D` 子节点，因此音效会从角色所在位置进行 3D 空间化发声，并对 NPC 和网络副本（network replica）以完全相同的方式生效。移除 `CharacterSounds` 不会改变角色物理或玩法——只是变成静音。

| 音效 | 子节点 | 行为 |
|---|---|---|
| 脚步声 | `Footsteps` | 通过 `AudioStreamRandomizer` 轮换四个变体，并带有 ±8% 的音高与音量随机偏移（最多同时播放 3 个声部）。冲刺时提高音高（`sprint_step_pitch = 1.08`）和音量（`+2 dB`）；由于脚步按行进距离触发，节奏会自然加快 |
| 跳跃 | `Jump` | 蹬地起跳与衣物呼啸声 |
| 落地 | `Land` | 随下落速度缩放的落地闷响：在 `land_full_speed`（10 米/秒）处达到满音量，下限为 `min_land_volume`（`0.3` / 30%） |
| 冲刺起步 | `SprintStart` | 开始冲刺时的发力蹬地与上升气流声 |
| 冲刺中 | `SprintLoop` | 2 秒的急促呼吸与风声循环，在 `sprint_loop_fade`（0.25 秒）内淡入淡出 |

| 属性 | 默认值 | 说明 |
|---|---|---|
| `character` | 父节点 | 触发播放信号的源 `GroundCharacter` |
| `footsteps`、`jump`、`land`、`sprint_start`、`sprint_loop` | — | 对应的 `AudioStreamPlayer3D` 子节点引用 |
| `footsteps_enabled`、`jump_enabled`、`sprint_enabled` | `true`（`player.tscn` 中 `sprint_enabled = false`） | 各类音效的独立开关（`jump_enabled` 同时控制跳跃和落地；`sprint_enabled` 同时控制冲刺起步和冲刺循环） |
| `sprint_step_pitch`、`sprint_step_volume_db` | `1.08`、`+2 dB` | 冲刺时脚步声的音高倍率与音量增益 |
| `land_full_speed`、`min_land_volume` | 10 米/秒、`0.3` | 达到满落地音量的速度阈值与最小落地音量比例 |
| `sprint_loop_fade` | 0.25 秒 | `SprintLoop` 的淡入和淡出时长 |

玩家角色的基础音量配置在 `gdscript/player/player.tscn` 的各个 `AudioStreamPlayer3D` 节点上，并可在编辑器运行期间通过 **Scene → Remote**（场景 → 远程）实时微调。`Land` 是唯一的例外——它的音量会在每次落地前根据 `impact_speed`、`land_full_speed` 和 `min_land_volume` 动态计算。在演示项目中，各类音效开关和主音量位于 **设置 (F10) → 声音**；`sprint_enabled` 在 `player.tscn` 和保存的默认值中均默认为 `false`。主音量按线性振幅百分比控制 `Master` 音频总线（50% = −6 dB；0% 时静音该总线）。

## 音效资源本身

`shared/audio/character/` 中的 `.wav` 资源均由程序合成（降调正弦闷响、带通滤波噪声碎石声和气流声）。`SprintLoop` 内嵌了带有交叉淡化接缝的 `smpl` 循环块，使 Godot 默认的 **Detect From WAV** 导入循环模式能够循环播放而无爆音。

若要替换为录制音频，只需将同名 `.wav` 或 `.ogg` 文件放入 `shared/audio/character/`（或在 `player.tscn` 的各 `AudioStreamPlayer3D` 节点上重新指定音频流）。

---

*本页对应 Iso & Orbit 2.0.1。*
