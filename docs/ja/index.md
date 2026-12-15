<!-- translation of docs/en/index.md @ fff900dea8ad -->
# ドキュメント

[English](../en/index.md) · [Español](../es/index.md) · **日本語** · [Português (Brasil)](../pt_BR/index.md) · [Русский](../ru/index.md) · [Türkçe](../tr/index.md) · [简体中文](../zh_CN/index.md)

> これは[英語の原文](../en/index.md)の翻訳です。内容が異なる場合は、英語版が正しいものとします。

Iso & Orbitは、アイソメトリックやトップダウンのRPG向けに、クリック移動式のキャラクターコントローラーとオービットカメラを提供します。シングルプレイとネットワークプレイの両方に対応した3つのレベルのデモを同梱しています。Godot 4.7.2と4.8で動作確認済みです。全体像は[README](../../README.ja.md)からご覧ください。

英語のドキュメントが最初に保守されており、翻訳の基準となります。翻訳は英語版の更新から遅れる場合があります。

## 最初に動く状態まで組み込む

1. [デモを実行する](getting-started.md)で、デフォルトの操作方法とデモレベルを試します。
2. [デモのヒーローを移植する](integration.md#デモのヒーローを自分のプロジェクトへ移植する)で、自分のプロジェクトに最小テストレベルを作って配置します。キャラクターをカスタマイズする前に、ファイルコピー、**Input Map**（インプットマップ）、ナビゲーションメッシュの手順を完了してください。
3. [構成を選ぶ](configurations.md)で、手動オービット、経路に沿うマウス移動、移動方向に追従するカメラを比較します。
4. [ロコモーション](systems/locomotion.md)、[入力](systems/input.md)、[カメラ](systems/camera.md)のリファレンスで個々のプロパティを調整し、[キャラクター](systems/characters.md)でモデルの差し替えや視覚効果の接続を行います。

## ドキュメントメニュー

以下のトピックから選んでください。システムリファレンスの後に、独立アドオンのセットアップガイドがあります。

### スタート

- [はじめに](getting-started.md)：動作要件、デモの起動と実行（シングルプレイヤーおよびネットワーク）、テストスイートの実行方法。
- [操作方法](controls.md)：マウスとキーボードの完全リファレンス、左ボタンクリックと左ボタン長押しの違い、右ボタン + WASDモード、カメラ操作、アクションプロンプト。
- [設定](settings.md)：ゲーム内の**設定（F10）**ウィンドウにある全項目について、保存キー、デフォルト値、対応するノードプロパティを一覧化。
- [構成](configurations.md)：スクリプトデフォルト、シーン上書き、保存設定の関係、正確なノードパス、3種類の完成済みセットアップ。
- [エディターでのシーン編集](editor_authoring.md)：ノード参照、構成警告、エディター上のカメラプレビュー、サイズ変更可能な固体小道具、巡回ルート、エディター側のチェック。

### コード

- [1.3.0から2.0.0への移行](migration-2.0.md)：`NavigationMoverDrive`の追加、コピーしたシーンとコードの更新、2.0.0の新APIの導入。
- [アーキテクチャ](architecture.md)：シーン階層、1回の物理ティックにおけるデータの流れ、パッケージ境界、設計意図。
- [プロジェクトへの組み込み](integration.md)：アドオン依存表、カメラ単体利用、完成済みボディ、ヒーロー一式の移植、独自ボディ、NPC。
- [プロジェクトのセットアップ](project-setup.md)：コンポーネントが前提とする物理レイヤー、**Input Map**（インプットマップ）アクション、ノードグループ、自動読み込み、**Project Settings**（プロジェクト設定）。

### システム

- [ロコモーション](systems/locomotion.md)：`LocomotionSettings`、`GroundMotion`、`NavigationMover`、`PatrolController`、`CharacterDrive`、`GroundCharacter`、状態シグナルとクエリ（地面情報と`CharacterMonitor`を含む）、階段、斜面、ジャンプ、`FallSettings`、スタミナ、`LedgeGuard`、リプレイとネットワークレプリカ。
- [カメラ](systems/camera.md)：`OrbitCameraRig`（右ボタン回転、マウスホイールズームカーブ、自動追従）と`CameraArm`（衝突、遮蔽時接近、近距離フェード）。
- [入力](systems/input.md)：`PointClickMoveInput`（左ボタンクリック／左ボタン長押し、右ボタンでの見回し、右ボタン + WASD、カーソル制御）と`CharacterActionInput`。
- [キャラクター](systems/characters.md)：単体モデルと装備、10種類の主人公の外見（`CharacterAppearance`）、`HandSway`、`CharacterHover`、`OccludedSilhouette`。
- [オーディオ](systems/audio.md)：`CharacterSounds`と合成オーディオアセット。
- [UI](systems/ui.md)：`UiRoot`ウィンドウスタック、設定ウィンドウ、HUDウィジェット、テーマバリエーション、翻訳。
- [ワールドとナビゲーション](systems/world-and-navigation.md)：デモレベル、場所とNPC、表面マテリアルとベイク済みテクスチャ、山、ナビゲーションメッシュのベイク方法。
- [レベル](systems/levels.md)：ゲームシェル、`LevelHost`、`LoadingScreen`、`LevelPortal`、`SpawnPoint`、`PlayableHero`、孤島。

### アドオンのセットアップガイド

- [クリック移動コンポーネント](../../addons/iso_orbit/click_to_move/README.ja.md)
- [地上キャラクター](../../addons/iso_orbit/ground_character/README.ja.md)
- [クリック移動 → 地上キャラクター](../../addons/iso_orbit/adapter_click_to_move_to_ground_character/README.ja.md)
- [インタラクト可能オブジェクト](../../addons/iso_orbit/interactables/README.ja.md)
- [クリック移動 → インタラクト可能オブジェクト](../../addons/iso_orbit/adapter_click_to_move_to_interactables/README.ja.md)
- [カーソル](../../addons/iso_orbit/cursors/README.ja.md)
- [ネットワークプレイ](../../addons/iso_orbit/network/README.ja.md)
- [地上キャラクター → ネットワーク](../../addons/iso_orbit/adapter_ground_character_to_network/README.ja.md)
- [レベル → ネットワーク](../../addons/iso_orbit/adapter_levels_to_network/README.ja.md)
- [オービットカメラ](../../addons/iso_orbit/orbit_camera/README.ja.md)
- [遮蔽物越しのシルエット](../../addons/iso_orbit/occluded_silhouette/README.ja.md)
- [注目ポイント](../../addons/iso_orbit/points_of_interest/README.ja.md)
- [UI画面](../../addons/iso_orbit/ui_screens/README.ja.md)
- [デバッグパネル](../../addons/iso_orbit/debug_panels/README.ja.md)
- [レベル切り替え](../../addons/iso_orbit/levels/README.ja.md)

### 保守

- [テスト](testing.md)：ヘッドレステストスイートの実行方法、スイートごとの対象範囲、新しいチェックの書き方。
- [既知の問題](known-issues.md)：現在の制限事項、エンジンの癖、回避策。
- [用語集](glossary.md)：コードとドキュメント全体で使われる標準用語。
- [ロードマップ](roadmap.md)：今後の開発予定。

---

*このページは Iso & Orbit 2.0.0 に対応しています。*
