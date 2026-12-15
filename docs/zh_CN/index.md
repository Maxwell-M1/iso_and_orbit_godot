<!-- translation of docs/en/index.md @ fff900dea8ad -->
# 文档

[English](../en/index.md) · [Español](../es/index.md) · [日本語](../ja/index.md) · [Português (Brasil)](../pt_BR/index.md) · [Русский](../ru/index.md) · [Türkçe](../tr/index.md) · **简体中文**

> 本文是[英文原文](../en/index.md)的翻译。两者不一致时，以英文版为准。

Iso & Orbit 为等距视角和俯视角 RPG 提供点击移动角色控制器和环绕相机。随附的演示项目包含三个关卡，支持单人游戏和联网游戏。框架已在 Godot 4.7.2 和 4.8 上通过测试。请先阅读 [README](../../README.zh_CN.md) 了解概况。

英文文档先行维护，并作为各语言译本的参考依据；译本可能略有滞后。

## 首次完成集成

1. [运行演示](getting-started.md)，体验默认操作与演示关卡。
2. [将演示中的英雄迁移到你的项目](integration.md#将演示中的英雄迁移到你的项目)中的最小测试关卡。在自定义角色之前，先完成文件复制、**Input Map**（输入映射）与导航网格步骤。
3. [选择配置方案](configurations.md)：手动环绕、鼠标沿路径移动，或跟随相机探索。
4. 参考[移动](systems/locomotion.md)、[输入](systems/input.md)和[相机](systems/camera.md)微调具体属性，参考[角色](systems/characters.md)替换模型或接入视觉效果。

## 文档菜单

请从下方选择主题。系统参考之后列有独立插件的配置指南。

### 入门

- [快速上手](getting-started.md)：环境要求、打开并运行演示项目（单人与网络）以及运行测试套件。
- [操作](controls.md)：完整的鼠标和键盘参考、左键点击与按住的区别、右键 + WASD 模式、相机控制及操作提示。
- [设置](settings.md)：游戏内**设置（F10）**窗口中的每一项选项、保存的键名、默认值及其控制的节点属性。
- [配置方案](configurations.md)：脚本默认值、场景覆盖值与已保存设置如何相互作用、精确节点路径，以及三套现成配置。
- [在编辑器中编辑场景](editor_authoring.md)：节点引用、配置警告、编辑器相机预览、可缩放实体道具、巡逻路线及编辑器侧检查。

### 代码

- [从 1.3.0 迁移到 2.0.0](migration-2.0.md)：添加 `NavigationMoverDrive`、更新已复制的场景与代码，以及采用 2.0.0 新增 API。
- [架构](architecture.md)：场景层级、单个物理刻（physics tick）内的数据流、包边界及设计考量。
- [在你的项目中使用](integration.md)：插件依赖表、独立相机、现成角色身体、完整英雄迁移、自定义身体及 NPC。
- [项目配置](project-setup.md)：各组件所需的物理层、**Input Map**（输入映射）动作、节点分组、自动加载和 **Project Settings**（项目设置）。

### 系统

- [移动](systems/locomotion.md)：`LocomotionSettings`、`GroundMotion`、`NavigationMover`、`PatrolController`、`CharacterDrive`、`GroundCharacter`、状态信号与查询（含地面表面与 `CharacterMonitor`）、台阶、斜坡、跳跃、`FallSettings`、体力、`LedgeGuard`，以及重放与网络副本（network replica）。
- [相机](systems/camera.md)：`OrbitCameraRig`（右键环绕、鼠标滚轮缩放曲线、自动跟随）和 `CameraArm`（碰撞、遮挡拉近、近距离淡化）。
- [输入](systems/input.md)：`PointClickMoveInput`（左键点击／按住、右键环顾四周、右键 + WASD、光标处理）和 `CharacterActionInput`。
- [角色](systems/characters.md)：独立模型与装备、十种英雄外观（`CharacterAppearance`）、`HandSway`、`CharacterHover` 和 `OccludedSilhouette`。
- [音频](systems/audio.md)：`CharacterSounds` 与程序合成音频资产。
- [UI](systems/ui.md)：`UiRoot` 窗口栈、设置窗口、HUD 控件、主题变体与翻译。
- [世界与导航](systems/world-and-navigation.md)：演示关卡、地点与 NPC、表面材质与烘焙纹理、山体以及烘焙导航网格。
- [关卡](systems/levels.md)：游戏框架、`LevelHost`、`LoadingScreen`、`LevelPortal`、`SpawnPoint`、`PlayableHero` 与孤岛。

### 插件设置指南

- [点击移动组件](../../addons/iso_orbit/click_to_move/README.zh_CN.md)
- [地面角色](../../addons/iso_orbit/ground_character/README.zh_CN.md)
- [点击移动 → 地面角色](../../addons/iso_orbit/adapter_click_to_move_to_ground_character/README.zh_CN.md)
- [可交互对象](../../addons/iso_orbit/interactables/README.zh_CN.md)
- [点击移动 → 可交互对象](../../addons/iso_orbit/adapter_click_to_move_to_interactables/README.zh_CN.md)
- [自定义光标](../../addons/iso_orbit/cursors/README.zh_CN.md)
- [网络联机](../../addons/iso_orbit/network/README.zh_CN.md)
- [地面角色 → 网络](../../addons/iso_orbit/adapter_ground_character_to_network/README.zh_CN.md)
- [关卡 → 网络](../../addons/iso_orbit/adapter_levels_to_network/README.zh_CN.md)
- [环绕相机](../../addons/iso_orbit/orbit_camera/README.zh_CN.md)
- [遮挡剪影](../../addons/iso_orbit/occluded_silhouette/README.zh_CN.md)
- [兴趣点](../../addons/iso_orbit/points_of_interest/README.zh_CN.md)
- [界面窗口](../../addons/iso_orbit/ui_screens/README.zh_CN.md)
- [调试面板](../../addons/iso_orbit/debug_panels/README.zh_CN.md)
- [关卡切换](../../addons/iso_orbit/levels/README.zh_CN.md)

### 维护

- [测试](testing.md)：运行无头测试套件、各套件覆盖范围以及编写新检查。
- [已知问题](known-issues.md)：当前局限、引擎怪癖及应对方案。
- [术语表](glossary.md)：代码与文档中使用的规范术语。
- [路线图](roadmap.md)：计划中的后续工作。

---

*本页对应 Iso & Orbit 2.0.0。*
