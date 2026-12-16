<!-- translation of addons/iso_orbit/adapter_click_to_move_to_ground_character/README.md @ d4c0a9bf47f9 -->
# Click to Move → Ground Character

[← ドキュメント目次（デモリポジトリ）](../../../docs/ja/index.md)

> これは[英語の原文](README.md)の翻訳です。内容が異なる場合は、英語版が正しいものとします。

`NavigationMover`（`addons/iso_orbit/click_to_move/`）と`GroundCharacter`（`addons/iso_orbit/ground_character/`）をつなぐアダプターです。両アドオンは互いに依存していません。`GroundCharacter`は毎物理ティックで自身の移動ソース（drive）である`CharacterDrive`（`GroundCharacter.drive`）に問い合わせ、`NavigationMoverDrive`が`NavigationMover`を用いてそのインターフェースを満たします。クリック移動、カメラ基準WASD、またはナビゲーションベースAIでキャラクターを動かす場合はこのアダプターをコピーし、独自の`CharacterDrive`で`GroundCharacter`を駆動する場合は省いてください。

Iso & Orbitの一部です。Godot 4.7.2と4.8で動作確認済みです。MITライセンス（`LICENSE`を参照）。

## 内容

| ファイル | クラス | 役割 |
|---|---|---|
| `navigation_mover_drive.gd` | `NavigationMoverDrive`（`Node`） | `NavigationMover`と`GroundCharacter`を橋渡し：毎物理ティックの水平速度と向きを計算し、コマンドをキャラクターへ転送し、ダッシュ倍率を適用し、アニメーションブレンド用の移動速度を公開し、リプレイ用に移動ソースの状態を保存・復元する |
| `navigation_mover_drive_state.gd` | `NavigationMoverDriveState`（`RefCounted`） | `MoverState`を包む型付き移動ソーススナップショット。完全状態にはナビゲーション経路を含み、所有クライアントの予測スナップショットでは経路を省き、リモートのネットワークレプリカでは不要となる |

`addons/iso_orbit/click_to_move/`および`addons/iso_orbit/ground_character/`が必要です。

## セットアップ

1. `click_to_move`および`ground_character`と並べて、このフォルダーを`res://addons/iso_orbit/`へコピーします。
2. **Scene**（シーン）ドックで`GroundCharacter`ボディ配下（`NavigationMover`の隣）に`navigation_mover_drive.gd`を付けた`Node`を追加します。**Inspector**（インスペクター）で、そのドライブノードの`mover`プロパティに`NavigationMover`を割り当て、キャラクターの`drive`プロパティにドライブノードを設定します。

   ```
   Player           ground_character.gd を付けた CharacterBody3D; drive = Drive
   ├── NavigationMover
   └── Drive        navigation_mover_drive.gd; mover = NavigationMover
   ```

3. これまでどおり`NavigationMover`へコマンドを送ります（`PointClickMoveInput`、`PatrolController`、またはカスタムAIから`move_to()`、`steer()`、`stop()`を呼びます）。`GroundCharacter`は移動コントローラーの速度に従い、`sprint_requested`が`true`のときにダッシュし、移動コントローラーの向きへモデルを回転させます。

`mover`が未割り当て、または同じ親`GroundCharacter`を共有していない場合、`NavigationMoverDrive`は**Scene**（シーン）ドックに設定警告を表示します。Iso & Orbit 2.0以前に保存され、削除された`GroundCharacter.mover`プロパティをまだ参照しているシーンは、読み込み時に一度だけ移行メッセージをログ出力し、同じヒントを設定警告として表示します。

## テストと範囲

デモリポジトリでは、`docs/ja/testing.md`のコマンドを用いて`tests/run_checks.gd -- drive replay`を実行します。これらのスイートはコマンド転送、速度とダッシュ倍率、型付き状態の保存・復元、および`GroundCharacter`での決定論的リプレイを検証します。

`NavigationMover`と`NavigationMoverDrive`はどちらも同じ`GroundCharacter`の直接の子である必要があります。このアダプターが提供するのは水平速度と向きのみであり、重力、ジャンプ、階段、段差保護、ボディ衝突は引き続き`GroundCharacter`の責務です。2.0以前のキャラクターを移行する際は既存の`NavigationMover`設定とノード参照を維持してください。シーンおよびコードの詳しい移行手順は`docs/ja/migration-2.0.md`を参照してください。

## ドキュメント

デモリポジトリ内：`docs/ja/systems/locomotion.md`および`docs/ja/integration.md`。

---

*このページは Iso & Orbit 2.0.1 に対応しています。*
