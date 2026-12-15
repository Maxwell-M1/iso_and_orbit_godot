<!-- translation of addons/iso_orbit/points_of_interest/README.md @ 76d8aa649311 -->
# ポイント・オブ・インタレスト

[← ドキュメント目次（デモリポジトリ）](../../../docs/ja/index.md)

[English](README.md) · [Español](README.es.md) · **日本語** · [Português (Brasil)](README.pt_BR.md) · [Русский](README.ru.md) · [Türkçe](README.tr.md) · [简体中文](README.zh_CN.md)

> これは[英語の原文](README.md)の翻訳です。内容が異なる場合は、英語版が正しいものとします。

初回進入を通知する場所発見エリア（`PointOfInterest`）と、「発見：…」を表示する自動配線型HUDバナー（`DiscoveryToast`）です。

Iso & Orbitの一部です。Godot 4.7.2と4.8で動作確認済みです。MITライセンス（`LICENSE`を参照）。単体で動作し、他のアドオンは不要です。

## 内容

| ファイル | クラス | 役割 |
|---|---|---|
| `point_of_interest.gd` | `PointOfInterest`（`Area3D`） | `player_group`（`player`）のボディが入ったとき一度だけ`discovered(title)`を発火。`points_of_interest`グループに参加し、`is_discovered()`と`mark_discovered()`（再読み込みやセーブ復元用に発火せず発見済みにする）を公開 |
| `discovery_toast.gd`、`discovery_toast.tscn` | `DiscoveryToast`（`Label`） | 発見時に`show_time`秒間「発見：…」を表示。動的に追加される場所も監視し（`watch_added_places = true`）、自身の3Dワールド内へ限定する（`own_world_only = true`） |

## セットアップ

1. このフォルダーを`res://addons/iso_orbit/points_of_interest/`にコピーします。
2. プレイヤーボディを`player`グループへ追加します（または**Inspector**（インスペクター）で`PointOfInterest.player_group`を変更します）。
3. 各名所ごとに、`point_of_interest.gd`と`CollisionShape3D`を付けた`Area3D`を追加して`title`を設定し、`collision_mask`にプレイヤーの物理レイヤーを含めます。
4. HUD内に`discovery_toast.tscn`をインスタンス化します。起動時およびレベル読み込み時（`watch_added_places = true`）にすべての`points_of_interest`ノードへ自動接続されるため、手動の配線は一切不要です。`own_world_only = true`により同居するサーバー側ワールドからの通知を遮断します。HUDが場所とは別の`World3D`で描画される場合のみ`false`にしてください。

発見状態は各`PointOfInterest`インスタンスが保持するため、レベルを解放して再読み込みするとリセットされます。維持したい場合はゲーム側で発見済みIDを記録し（`gdscript/main.gd`のレベルごとの管理と同様）、再読み込み時に`mark_discovered()`を呼び出してください。バナー文言と場所タイトルは`TranslationServer`を通じて自動翻訳され、`DiscoveryToast`テーマタイプバリエーションでスタイル付けされます。

## 例とテスト

レベルをインスタンス化した後に`place.mark_discovered()`を呼ぶと保存済みの発見状態を無音で復元でき、`place.discovered`へ接続すれば新しい発見を永続化できます（たとえばレベルシーンパスとノードパスで記録）。

デモリポジトリでは`tests/run_checks.gd -- world_checks level_checks localization`を実行し（コマンドは`docs/ja/testing.md`を参照）、検出、マルチワールド隔離、ローカライズ、およびレベル切り替えをまたぐ状態維持を検証します。

検出には、ボディのグループと一致する物理マスクの両方が必要です。発見状態の保存や、ネットワークゲームでのプレイヤーごとの発見ルールはゲーム側で実装します。

## ドキュメント

デモリポジトリ内：`docs/ja/systems/world-and-navigation.md`、`docs/ja/systems/ui.md`、`docs/ja/systems/levels.md`。

---

*このページは Iso & Orbit 2.0.0 に対応しています。*
