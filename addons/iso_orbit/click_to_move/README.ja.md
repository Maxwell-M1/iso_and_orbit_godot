<!-- translation of addons/iso_orbit/click_to_move/README.md @ b0fefae9af9f -->
# クリック移動

[← ドキュメント目次（デモリポジトリ）](../../../docs/ja/index.md)

[English](README.md) · [Español](README.es.md) · **日本語** · [Português (Brasil)](README.pt_BR.md) · [Русский](README.ru.md) · [Türkçe](README.tr.md) · [简体中文](README.zh_CN.md)

> これは[英語の原文](README.md)の翻訳です。内容が異なる場合は、英語版が正しいものとします。

アイソメトリックやトップダウンゲーム向けのクリック移動ロコモーションです。地面を左ボタンでクリックするとナビゲーション経路に沿って走り、到達可能な終端で行き過ぎずに停止し、左ボタン長押しでカーソルを追従します。一定の加速と減速、上限付きの旋回速度、静止からの即時方向転換、右ボタン＋WASDによるカメラ基準移動、そして左ボタン長押し中に進路を崩さず右ボタンで周囲を見回す操作を提供します。

Iso & Orbitの一部です。Godot 4.7.2と4.8で動作確認済みです。MITライセンス（`LICENSE`を参照）。

## 内容

| ファイル | クラス | 役割 |
|---|---|---|
| `locomotion_settings.gd` | `LocomotionSettings`（`Resource`） | 基本速度、加速、減速、旋回速度、ダッシュ倍率、後退倍率 |
| `ground_motion.gd` | `GroundMotion`（`RefCounted`） | ノード非依存の運動計算：目標方向と残り距離 → 水平速度 |
| `navigation_mover.gd` | `NavigationMover`（`Node`） | `move_to()`、`steer()`、`stop()`、`halt()`、`face()`、`get_distance_left()`。ボディを動かさずに速度を返す。リプレイやネットワーク向けに`command_given`を発火し、`apply_command()`、`capture_state()`、`restore_state()`をサポート |
| `mover_state.gd` | `MoverState`（`RefCounted`） | 経路を含む、ティックごとに変化する移動コントローラーのスナップショット。経路の有無を選べるバイナリシリアライズに対応 |
| `point_click_move_input.gd` | `PointClickMoveInput`（`Node`） | 左ボタン、右ボタン、右ボタン＋WASD → 移動コントローラーへのコマンド。`hold_started`、`hold_ended`（すべての`hold_started`に対応する`hold_ended`が届く）、`hold_steer_changed`、`destination_picked`、`run_requested`を発火し、`is_holding()`、`get_hold_steer()`（長押しを何が導いているか：カーソル、カメラ、または見回し）、`cancel()`を公開。`click_filter`を使うと、左ボタンの押下を別のノードに先に処理させられる |
| `click_marker.gd`、`click_marker.tscn` | `ClickMarker`（`Node3D`） | 地面の目的地リング（`show_at(point, normal = Vector3.UP)`で斜面への整列に対応） |
| `navigation_path_view.gd` | `NavigationPathView`（`Node3D`） | 残りのナビゲーション経路を可視化する任意のデバッグ線 |
| `patrol_controller.gd` | `PatrolController`（`Node`） | `waypoint_wait`、`cycle_wait`、前方妨害者検出（`state_changed`、`get_blocker()`、`blocked_long_enough`）付きでレベルの`Path3D`に沿ってキャラクターを歩かせる |

単体で動作し、他のアドオンは不要です。重力、ジャンプ、階段、ダッシュ、段差保護を備えた完成済みボディが必要な場合は、`addons/iso_orbit/ground_character/`と`addons/iso_orbit/adapter_click_to_move_to_ground_character/`（`NavigationMoverDrive`）を追加してください。

## セットアップ

1. このフォルダーを`res://addons/iso_orbit/click_to_move/`にコピーします。
2. レベルの`NavigationMesh`をベイクします。**Scene**（シーン）ドックで`NavigationRegion3D`を選び、**Agents → Radius**と**Max Climb**をキャラクターに合わせて、3Dビューポートのツールバーで**Bake NavigationMesh**（NavigationMesh をベイク）をクリックします。メッシュがない場合や経路が空の場合は直進移動へフォールバックし、部分的な経路では最も近い到達可能地点で止まります。ボディ側にも独自の物理コライダーと床ジオメトリが必要です。
3. キャラクターボディの直接の子として`NavigationMover`を追加し、`move_and_slide()`の前の毎物理ティックで1回`compute_velocity(delta)`を呼びます。

   ```gdscript
   extends CharacterBody3D

   @onready var mover: NavigationMover = $NavigationMover


   func _physics_process(delta: float) -> void:
   	var planar := mover.compute_velocity(delta)
   	velocity.x = planar.x
   	velocity.z = planar.z
   	if not is_on_floor():
   		velocity += get_gravity() * delta
   	move_and_slide()
   ```

   `NavigationMover.settings`に`LocomotionSettings`リソースを割り当てます（空ならスクリプトのデフォルトを使用）。キャラクターごとに独立調整したいときは**Inspector**（インスペクター）で**Make Unique**（ユニーク化）をクリックしてください。フィールドの編集はそのリソースを共有する全キャラクターに反映され、`mover.settings`を差し替えると1体のキャラクターへ即座に適用されます。
4. プレイヤー操作を使う場合は、シーン内の任意の場所に`point_click_move_input.gd`を付けた`Node`を追加し、**Inspector**（インスペクター）で`mover`と`camera`を割り当てます。**Project → Project Settings → Input Map**（プロジェクト → プロジェクト設定 → インプットマップ）に`move_to_cursor`（左ボタン）、`camera_rotate`（右ボタン）、および`move_forward`、`move_back`、`move_left`、`move_right`（WASD、物理キー）を追加してください。欠けているアクションは起動時に一度エラーを出力して無効のままになります。左ボタンクリックのレイキャストは`ground_mask`（デフォルトはレイヤー1）を使うため、キャラクターと見えない境界は除外してください。`addons/iso_orbit/orbit_camera/`と組み合わせる場合は`run_requested`を`OrbitCameraRig.end_follow_wait()`へ接続します（`hold_pending_changed`は`set_follow_paused()`へ接続しないでください）。`look_around_while_held`は`camera_steer_action`が`OrbitCameraRig.rotate_action`（`camera_rotate`）と一致することを前提としています。
5. AIから使う場合は、`move_to(point)`、`steer(direction)`、`stop()`で`NavigationMover`を直接操作し、`arrived`を受信して`get_distance_left()`を照会します。
6. 巡回させる場合は、ボディ配下の`NavigationMover`の隣に`patrol_controller.gd`を付けた`Node`を追加し、レベル内の歩行可能空間を通る`Path3D`を描いて`route`へ割り当てます。`state_changed(state, previous)`と`blocked_long_enough(blocker)`へ接続するか、`get_blocker()`をポーリングします。妨害キャラクターを検出するには、巡回ボディの`collision_mask`に相手の物理レイヤーを含めてください。

組み立て済みヒーローの移植手順は`docs/ja/integration.md`、入力モードやカーソル挙動の詳細は`docs/ja/systems/input.md`を参照してください。

## テストと範囲

デモリポジトリでは`tests/run_checks.gd -- movement input patrol drive`を実行します（コマンドは`docs/ja/testing.md`を参照）。これらのスイートは経路到着、`get_distance_left()`、加速、左ボタン/右ボタンの押下順、`hold_ended` / `is_holding()`、長押しの種類ごとの`get_hold_steer()` / `hold_steer_changed`、斜面整列する`ClickMarker`、カメラ基準操舵、巡回状態と妨害者、遅延巡回開始、ツリー離脱後の移動コントローラー再構築、および`NavigationMoverDrive`を検証します。

`NavigationMover`が計算するのは水平速度のみであり、衝突と重力はボディ側の責務です。ナビゲーションマップは親ボディのワールドから取得します。`ground_mask`（物理レイキャストのレイヤー）と`navigation_layers`（歩行可能なリージョン）は独立したマスクです。部分経路では、`arrived`は到達可能な部分が終わったことを意味し、要求した地点に到達したことを意味しません。

## ドキュメント

デモリポジトリ内：`docs/ja/integration.md`、`docs/ja/systems/locomotion.md`、`docs/ja/systems/input.md`。

---

*このページは Iso & Orbit 2.0.0 に対応しています。*
