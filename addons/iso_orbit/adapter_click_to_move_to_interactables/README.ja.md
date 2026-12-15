<!-- translation of addons/iso_orbit/adapter_click_to_move_to_interactables/README.md @ 14bd32b328dd -->
# クリック移動 → インタラクト可能オブジェクト

[← ドキュメント目次（デモリポジトリ）](../../../docs/ja/index.md)

> これは[英語の原文](README.md)の翻訳です。内容が異なる場合は、英語版が正しいものとします。

`PointClickMoveInput`および`NavigationMover`（`addons/iso_orbit/click_to_move/`）と、`InteractablePointer`および`Interactable`（`addons/iso_orbit/interactables/`）をつなぐアダプターです。どちらの独立アドオンも互いに依存せず、`ClickToInteract`が軽量な`PointClickMoveInput.click_filter`を登録し、クリックした`Interactable`の接近地点へキャラクターを歩かせ、移動中の対象を再追尾し、到着時に起動処理を委譲します。

Iso & Orbitの一部です。Godot 4.7.2と4.8で動作確認済みです。MITライセンス（`LICENSE`を参照）。

## 内容

| ファイル | クラス | 役割 |
|---|---|---|
| `click_to_interact.gd` | `ClickToInteract`（`Node`） | インタラクト可能オブジェクト上の左ボタン押下を地面マーカー設置や長押しステアリングなしで横取りし、すでに射程内（または指定済み`approach_point`上）なら即座に起動し、移動前にナビゲーション到達性を検証し、移動中の対象を追尾し、別の移動入力や対象の消失でキャンセルし、到着時に`interact_action`または`Interactable.interact()`を呼び出す |

`addons/iso_orbit/click_to_move/`と`addons/iso_orbit/interactables/`が必要です。

## セットアップ

1. このフォルダーを`click_to_move`および`interactables`と並べて`res://addons/iso_orbit/`へコピーします。
2. プレイヤーシーンに`InteractablePointer`と`ClickToInteract`を追加し、**Inspector**（インスペクター）で`pointer`、`move_input`、`mover`を割り当てます：

   ```
   Hero
   ├── Character            （NavigationMover を含む）
   ├── PlayerInput          PointClickMoveInput
   ├── InteractablePointer  InteractablePointer (camera = Camera3D)
   └── ClickToInteract      ClickToInteract (pointer, move_input, mover)
   ```

3. 必要に応じて`approach_started`を`OrbitCameraRig.end_follow_wait()`および`ClickMarker.fade_out()`に接続します。
4. シングルプレイでは`interact_action`を空のままにすると、到着時に直接`Interactable.interact(actor)`が呼ばれます。ネットワーク対戦では`interact_action`を設定し、ネットワークレプリカをローカルで書き換えずにサーバーのコマンドポリシーへ転送してください。
5. `move_input`にゲーム独自の`click_filter`がすでに設定されている場合、`ClickToInteract`はそれを残したまま警告を出します。このときインタラクト可能オブジェクトをクリックしても、地面をクリックしたときと同じくその場所へ歩くだけになります。

アダプターはツリーに入るたびに使用するノードへ接続し、ツリーから出るときにそれらとの接続を解除するため、ゲーム側で別の親ノードの下へ移動できます。`get_debug_facts()`は、アクターがどのオブジェクトへ向かって歩いているかをデバッグパネル向けに返します。

## テストと範囲

デモリポジトリでは、`tests/run_checks.gd -- interactables`と`tests/run_checks.gd -- net_demo_objects`を実行します（コマンドは`docs/ja/testing.md`を参照）。

`ClickToInteract`自体はゲーム固有の処理を行わず、通常の`NavigationMover.move_to()`／`stop()`／`face()`コマンドのみを送るため、クライアント予測とサーバー複製は専用のネットワーク移動コードなしでそのまま機能します。

---

*このページは Iso & Orbit 2.0.0 に対応しています。*
