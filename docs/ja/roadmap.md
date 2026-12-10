<!-- translation of docs/en/roadmap.md @ 60fd2e2db6ee -->
# ロードマップ

[← ドキュメント目次](index.md)

> これは[英語の原文](../en/roadmap.md)の翻訳です。内容が異なる場合は、英語版が正しいものとします。

今後の開発予定です（順不同）。以下はいずれもまだ実装されていません。

- **スクリプトを持たない`shared/`コンテンツ。**現在レベルシーンにはGDScriptコンポーネント（`point_of_interest.gd`、`spawn_point.gd`、`level_portal.gd`）、`gdscript/npc/`のデモ用巡回キャラクター、`gdscript/things/`のインタラクティブオブジェクトがアタッチされており、`WorldLighting`（`shared/world/lighting/world_lighting.gd`）、`shader_includes.gd`（`shared/world/shaders/`）、4つの小道具スクリプト（`shared/world/props/`）も`shared/world/`内に置かれています。C#デモでも使える形にする必要があります（[既知の問題](known-issues.md#プロジェクトファイル)を参照）。
- **`csharp/`のC#サンプル。**`shared/world/levels/`のレベル上で同じコンポーネントとゲームシェルを提供します。GDScriptの`class_name`とC#の`[GlobalClass]`は同一のグローバル名前空間を共有するため、C#側のグローバルクラス名はGDScript名と変える必要があります。
- **骨格アニメーション。**`GroundCharacter`のシグナルとクエリで`AnimationTree`を駆動するリグ付きキャラクターモデル：静止・走行・ダッシュのブレンドに`get_locomotion_blend()`または`get_local_movement()`、足音を移動距離に合わせる`get_gait_cycle()`、傾斜合わせとフットIKに`get_ground_surface()`／`get_ground_normal()`、ジャンプと着地に状態・接地シグナルを利用します。

---

*このページは Iso & Orbit 2.0.0 に対応しています。*
