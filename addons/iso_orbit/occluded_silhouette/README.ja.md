<!-- translation of addons/iso_orbit/occluded_silhouette/README.md @ cc6f1f0f9696 -->
# 遮蔽シルエット

[← ドキュメント目次（デモリポジトリ）](../../../docs/ja/index.md)

[English](README.md) · [Español](README.es.md) · **日本語** · [Português (Brasil)](README.pt_BR.md) · [Русский](README.ru.md) · [Türkçe](README.tr.md) · [简体中文](README.zh_CN.md)

> これは[英語の原文](README.md)の翻訳です。内容が異なる場合は、英語版が正しいものとします。

遮蔽ジオメトリの裏にいるキャラクターを平らな体シルエットとして描画し、その上に手持ち装備を輪郭付きで重ね、全身の周囲に明るい外縁を描きます。遮られていないピクセルには触れず、モデルのベースマテリアルも一切変更しないため、同じモデルを別の場所へ再利用してもシルエットは表示されません。

Iso & Orbitの一部です。Godot 4.7.2と4.8で動作確認済みです。MITライセンス（`LICENSE`を参照）。単体で動作し、他のアドオンは不要です。

## 内容

| ファイル | 役割 |
|---|---|
| `occluded_silhouette.gd` | `OccludedSilhouette`（`Node`）：後から追加されるメッシュも含め、`target`配下のすべてのメッシュへ`material_overlay`でパスチェーンを適用 |
| `silhouette_mask.gdshader`、`.tres` | キャラクターの見えるピクセルに印を付ける深度テスト付きステンシルマスク |
| `silhouette_body.gdshader`、`.tres` | 平らな体シルエットの塗りつぶし |
| `silhouette_gear.gdshader`、`.tres` | `gear_nodes`配下の手持ち装備用の明るい塗りつぶし |
| `silhouette_outline.gdshader`、`.tres` | 頂点法線に沿って膨らませる外縁 |
| `silhouette_common.gdshaderinc` | 共通の深度線形化とステンシルヘルパー |

## セットアップ

1. このフォルダーを`res://addons/iso_orbit/occluded_silhouette/`にコピーします（同梱マテリアルがこのパスでシェーダーを参照しています）。
2. キャラクターに`occluded_silhouette.gd`を付けた`Node`を追加します。**Inspector**（インスペクター）で`target`にモデルルート（デモでは`Character/Visual`）を設定し、`mask`、`body_fill`、`gear_fill`、`outline`へそれぞれ`silhouette_mask.tres`、`silhouette_body.tres`、`silhouette_gear.tres`、`silhouette_outline.tres`を割り当てます。
3. `gear_nodes`（デフォルトは`RightHand`、`LeftHand`）に列挙されたノード配下のメッシュには装備チェーンが、それ以外の全メッシュには体塗りつぶしが適用されます。リグの手ソケット名が異なる場合は`gear_nodes`を更新してください。

色は各パスマテリアルの`color`、外縁の幅は`silhouette_outline.tres`の`width`でカスタマイズでき、実行時は`outline_enabled`で外縁をオン・オフできます。遮蔽判定にはフラグメントより少なくとも30 cm手前のジオメトリが必要です（`silhouette_body`、`silhouette_gear`、`silhouette_outline`の`min_gap`。パスチェーンはシーン投入時に構築されるため、3つ揃えて`_ready()`前に変更してください）。

`OccludedSilhouette`は`target`配下のメッシュ（`SceneTree.node_added`で追加された交換モデルを含む）の`material_overlay`を所有し、既存のオーバーレイを置き換えます。Godot 4.5以降の実験的ステンシルバッファを使用しており、Forward+レンダラーで検証済みです。

## 例とテスト

`Visual`配下にモデル、`RightHand` / `LeftHand`配下に武器がある場合、`target = Visual`を設定するだけで体と装備で異なる塗りつぶしが得られます。実行時に`outline_enabled = false`にすると外縁なしの平らな塗りつぶしだけを維持できます。

デモリポジトリでは、外見の切り替えと設定連携の検証に`tests/run_checks.gd -- hero_look`を実行します（コマンドは`docs/ja/testing.md`を参照）。ヘッドレス実行ではステンシル出力を検証できないため、描画されたシルエットは実際のForward+ウィンドウ上でも目視確認してください。

## ドキュメント

デモリポジトリ内：`docs/ja/systems/characters.md`および`docs/ja/integration.md`。

---

*このページは Iso & Orbit 2.0.0 に対応しています。*
