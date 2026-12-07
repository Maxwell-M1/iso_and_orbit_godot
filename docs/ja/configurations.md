<!-- translation of docs/en/configurations.md @ 0a81aa8112c7 -->
# プレイアブルヒーローの設定

[← ドキュメント目次](index.md)

> これは[英語の原文](../en/configurations.md)の翻訳です。内容が異なる場合は、英語版が正しいものとします。

[デモのヒーローを移植する](integration.md#デモのヒーローを自分のプロジェクトへ移植する)の手順を終えたら、`gdscript/player/playable_hero.tscn`をベースに構成を調整できます。以下の3つのプリセットは、付属のカプセル寸法、`LocomotionSettings`リソース、カメラの衝突マスクはそのまま保ちつつ、プレイヤーによるヒーローの操舵方法とカメラ操作を切り替えます。

| 構成 | 向いている用途 | 主なトレードオフ |
|---|---|---|
| [デフォルト：手動オービット](#デフォルト手動オービット) | 左ボタンクリックの経路移動と左ボタン長押しの直接操舵の両方を安定したカメラ構図で使う | プレイヤーが右ボタンでカメラを手動回転する |
| [経路に沿うマウス移動](#経路に沿うマウス移動) | 左ボタン長押し中もベイク済み障害物を避けて進ませたい場合 | スロープや張り出しの近くで経路が別ルートへ切り替わることがある |
| [移動方向に追従するカメラ](#移動方向に追従するカメラ) | カメラを走行方向の背後へ滑らかに回り込ませたい長距離の探索 | 進行方向が変わるたびにカメラが自動で回転する |

## 設定値を変更する場所

設定値は3つの層から供給されるため、どれを編集しているか確認してください：

| 供給元 | 適用される場面 | 例 |
|---|---|---|
| スクリプトのデフォルト値 | シーン上書きがない新規作成ノード | `PointClickMoveInput.keys_with_camera`のデフォルトは`SIDESTEP` |
| 保存済みシーンまたは`.tres`リソース | `playable_hero.tscn`や`player_locomotion.tres`のインスタンス | `playable_hero.tscn`では`TURN`と`follow_time = 1.1 s`を設定 |
| デモ設定（`SettingsApplier`） | デモの起動時とゲーム内の**設定（F10）**による変更 | シーン側でオフでも、`user://settings.cfg`によりカメラ追従がオンになることがある |

デモ内でプリセットを比較する前に、**設定（F10）→ すべてリセット**をクリックしてください。メニューの変更は`user://settings.cfg`に保存されますが、**Scene → Remote**（シーン → リモート）での実行中編集は一時的です。単体のヒーローを使う場合は、コピーしたシーンを直接編集するか、バリエーションごとに継承シーンを作成してください（ネストされたノードを編集する場合は、**Scene**（シーン）ドックでインスタンスを右クリックして**Editable Children**（編集可能な子）を有効にします）。保存済みのデモ設定でシーンのプロパティを上書きしたくない場合は、`SettingsApplier`を外してください。

以下のノードパスは`PlayableHero`ルートからの相対パスです：

| 調整したい項目 | ノードまたはリソース |
|---|---|
| 左ボタンクリック／長押し、右ボタン + WASD、カーソル | `PlayerInput`（`PointClickMoveInput`） |
| ダッシュのキーモードとジャンプ入力 | `PlayerActionInput`（`CharacterActionInput`） |
| 速度、加速、ブレーキ、旋回速度 | `Character/NavigationMover` → `settings`（`player_locomotion.tres`） |
| 移動コントローラーからキャラクターへの橋渡し | `Character/Drive`（`NavigationMoverDrive`、`mover = Character/NavigationMover`） |
| ジャンプ、重力、階段、スタミナ消費 | `Character`（`GroundCharacter`） |
| 落下防止／スタミナ回復 | `Character/LedgeGuard`／`Character/Stamina` |
| 右ボタン回転、追従、ピッチ角、ズーム | `CameraRig`（`OrbitCameraRig`） |
| カメラの衝突、接近、フェード | `CameraRig/CameraArm`（`CameraArm`） |
| 見た目の浮遊モード | `Character/Visual/Hover`（`CharacterHover`） |

`OrbitCameraRig`の角度プロパティと`LocomotionSettings.turn_speed`は**Inspector**（インスペクター）では**度数**で表示されますが、GDScriptでは**ラジアン**（`deg_to_rad(30.0)`）で代入します。`Camera3D.fov`はインスペクターでもコードでも度数です。下向きのカメラのピッチ角はコードでは負の値ですが、**設定（F10）→ カメラ → 見下ろし角**では正の度数で表示され、**高さ**は0–100%で表示されます（`55%`はメートルではなく`follow_zoom_level = 0.55`に対応します）。

## デフォルト：手動オービット

未編集の`playable_hero.tscn`および**すべてリセット**直後のデモに一致する構成です。左ボタンクリックで障害物を避けて移動し、左ボタン長押しで直接操舵し、右ボタン + WASDでカメラ基準に移動します。カメラはボディの位置を追いますが、自動では回転しません。

| 対象 | 主な値 |
|---|---|
| `LocomotionSettings` | `max_speed = 5.5`、`sprint_speed_multiplier = 1.5`、`acceleration_time = 0.18`、`stop_time = 0.22`、`turn_speed = 720°/s` |
| `GroundCharacter` | `jump_height = 1.0`、`gravity_scale = 3.0`、`max_step_height = 0.3`、`sprint_tires = true`、`sprint_duration = 5.0` |
| `PointClickMoveInput` | `hold_mode = STEER`、`hold_delay = 0.2`、両キーモードとも`TURN`、`look_around_while_held = true`、`keep_aim_on_camera_turn = true` |
| `OrbitCameraRig` | `follow_movement = false`、`follow_pitch = false`、`follow_zoom = false`、`mouse_pitch = false`、`height_follow_time = 0.15 s` |
| 初期構図 | `start_yaw = 45°`、`start_zoom = 0.55`、`Camera3D.fov = 45°` |
| `CameraArm` | `keep_out_of_geometry = true`、`pull_in_on_occlusion = false`、`collision_mask` = レイヤー1と3 |

`LedgeGuard.enabled = true`と`CameraArm.fade_target = Character/Visual`はそのまま維持してください。`OccludedSilhouette`は壁越しにヒーローを描画する役割、`CameraArm`はカメラをジオメトリの外に保つ役割であり、それぞれ別の目的を持っています。

**確認手順：**迂回ルートがある壁の向こう側を左ボタンでクリックし、続いて壁へ向かって左ボタンを長押しし、さらに左ボタン長押し中に右ボタンを長押しして見回します。クリックでは壁を迂回し、長押しでは壁に沿って滑るか止まり、見回し中は進路が保たれるはずです。移動値を調整する前に、高さ0.2 mの段差の上り下りとSpace（スペース）によるジャンプも試してください。

## 経路に沿うマウス移動

デフォルト構成をベースに、`PlayerInput`の以下のプロパティを変更します：

| プロパティ | 値 | 効果 |
|---|---|---|
| `hold_mode` | `FOLLOW_POINT` | 左ボタン長押し時に直接操舵ではなくナビゲーション目的地を更新する |
| `stop_on_release` | `true` | 左ボタンを離したときに経路を走り切らずその場で減速停止する |
| `keys_with_camera` | `OFF` | 右ボタン + WASDを無効にする |
| `keys_with_camera_steer` | `OFF` | 左ボタン + 右ボタン中のA / Dによる斜め移動を無効にする |

カメラ角度を手動のままにするため、3つのカメラ追従スイッチはすべてオフのままにします。`LocomotionSettings`の変更は不要です。

短い左ボタンクリックは引き続きクリック地点まで走り切ります。`stop_on_release`は**長押しのみ**に効く設定であり、**Inspector**（インスペクター）またはコードから設定します（デモの設定メニューには表示されません）。両キーモードを`OFF`にしても、左ボタン + 右ボタンによるカメラ方向走行（経路探索なしで直進）は無効には**なりません**。

このプリセットは、ベイク済みメッシュに隙間がなく、床のレイキャストに曖昧さがないレベルに向いています。スロープや重なり合う足場の近くでは、レイキャスト先の高さが切り替わって経路が再構築されることがあるため、そうした場所で直接操作したい場合は`STEER`を選んでください。経路が空のときは直進へフォールバックするため、ヒーローが壁へ突き進む場合はベイク済みメッシュを確認してください。

**確認手順：**壁の向こう側で左ボタンを長押しし、到達可能な別の場所へカーソルを動かしてから途中で離します。ヒーローが壁を迂回し、目標を切り替え、ボタンを離した時点で減速停止することを確認してください。続けて短い左ボタンクリックを行い、マーカーまで走り切ることを確認します。

## 移動方向に追従するカメラ

デフォルトの`STEER`と`TURN`入力設定をベースに、`CameraRig`の以下のプロパティを有効にします：

| プロパティ | 値 | 理由 |
|---|---|---|
| `follow_movement` | `true` | 左ボタンクリックとカーソル操舵の走行に合わせてカメラのヨー角を背後へ滑らかに回す |
| `follow_time` | `1.1 s` | ヒーローシーン向けに調整された収束時間 |
| `follow_toward_camera_angle` | `30°` | カメラへほぼ正面から向かう走行を無視する |
| `sharp_turn_speed` | `360°/s` | `LocomotionSettings.turn_speed`（720°/s）の半分に設定し、急な反転を除外する |
| `follow_wait_after_rotate` | `true` | 手動回転した視点を、ヒーローが止まるか新しい移動コマンドを受けるまで維持する |
| `follow_pitch` / `follow_pitch_angle` / `follow_pitch_time` | `true` / `−22°` / `1.1 s` | 走行中にピッチ角を前方を見渡しやすい角度へ揃える |
| `follow_zoom` / `follow_zoom_level` / `follow_zoom_time` | `true` / `0.55` / `1.5 s` | 走行中にズームをデフォルト位置へ滑らかに戻す |

ヨー角、ピッチ角、ズームの追従はそれぞれ独立しています。マウスホイールで変えたズームを維持したい場合は`follow_zoom`をオフのままにし、ピッチ角もマウスホイール操作だけに任せたい場合は`follow_pitch`をオフのままにしてください。

デモ内では**設定（F10）→ カメラ**で**走る方向へカメラを回す**、**走る間カメラの傾きを揃える**、**走る間カメラの高さを揃える**を有効にします（それぞれのデフォルト目標値は上表と一致しています）。

右ボタンによる手動回転は常に追従より優先され、右ボタン + WASDでの走行中は右ボタンが押されているため追従されません。手動回転後の待機を新しい左ボタンコマンドで解除し、カメラ回転でカーソル操舵が曲がらないようにするため、`PlayerInput.run_requested` → `CameraRig.end_follow_wait`の接続と`PlayerInput.keep_aim_on_camera_turn = true`を維持してください。

**確認手順：**画面を横切るように走ってから90°曲がり、その後カメラに向かって真っすぐ反転します。90°の方向転換ではカメラが背後へ滑らかに回り込み、反転ではカメラが急に振り回されないはずです。走行中に右ボタンで手動回転して離し、停止するか新しい左ボタンコマンドを出すまでその視点が維持されることを確認します。壁際でも試して`CameraArm`の動作を確認してください。

単体ヒーローで同じ構成をコードで設定する例（ゲームシーンの`_ready()`で実行）：

```gdscript
extends Node3D

@onready var hero: PlayableHero = $Hero


func _ready() -> void:
    hero.place_at($Spawn, false)
    var rig := hero.camera_rig
    rig.follow_movement = true
    rig.follow_time = 1.1
    rig.follow_toward_camera_angle = deg_to_rad(30.0)
    rig.sharp_turn_speed = deg_to_rad(360.0)
    rig.follow_wait_after_rotate = true
    rig.follow_pitch = true
    rig.follow_pitch_angle = deg_to_rad(-22.0)
    rig.follow_pitch_time = 1.1
    rig.follow_zoom = true
    rig.follow_zoom_level = 0.55
    rig.follow_zoom_time = 1.5
```

フルデモ環境では保存設定との同期を保つため、代わりに**設定（F10）**または`Settings.set_value()`から変更してください。

## オプション：浮遊するヒーロー

上記のどのプリセットも浮遊モードと組み合わせられます。**Inspector**（インスペクター）で`Character/Visual/Hover.enabled = true`を有効にするか、デモ内で**設定（F10）→ キャラクター → 地面の上に浮く**を切り替えてください。`height = 0.35 m`、`glide_time = 0.3 s`、および`player_floating_fall.tres`（`gravity_scale = 0.5`、`max_speed = 2 m/s`）はそのまま維持します。

浮遊は見た目上のモデルだけを動かします。衝突ボディ自体は通常どおり階段を上り、段差から落ち、`LedgeGuard`に従います。ジャンプは同じ最高点に達した後、2 m/sの緩やかな速度（`landing_min_speed = 2.5 m/s`未満）で下降するため、足音と着地音は鳴りません。持ち上げたモデルがカプセルより上に突き出るため、天井の高さに余裕があるか確認してください。詳細：[キャラクター](systems/characters.md)および[ロコモーション](systems/locomotion.md)。

## 構成を崩さずに調整する

- **キャラクター個別に編集する前に共有リソースをユニーク化する：**1体だけの値を変える前に、**Inspector**（インスペクター）で`NavigationMover.settings`に対して**Make Unique**（ユニーク化）をクリックし、新しい`.tres`パスに保存してください。共有リソースを直接編集するとそれを使う全移動コントローラーへ影響しますが、`mover.settings`自体を差し替えた場合はその移動コントローラーだけに即座に反映されます。
- **ダッシュ時の制動距離を考慮する：**`acceleration_time`と`stop_time`は基本速度に対する時間です。ダッシュ中も減速度は変わらないため、1.5倍のダッシュでは停止に1.5倍の時間と距離がかかります（5.5 m/sの約0.22秒・約0.61 mに対して、8.25 m/sでは約0.33秒・約1.36 m）。
- **`sharp_turn_speed`を`turn_speed`と連動させておく：**旋回速度を調整するときは、常に`OrbitCameraRig.sharp_turn_speed`を`LocomotionSettings.turn_speed`の半分以下に保ってください。
- **ボディ、落下防止、ナビゲーションの整合性を保つ：**カプセルサイズや`max_step_height`／`floor_max_angle`を変更した場合は、`LedgeGuard.max_drop`と`NavigationMesh`の**Agents**プロパティを見直してから再ベイクしてください。
- **一度に1つずつ変える：**経路、衝突、入力、カメラのどれに原因があるかを切り分けるため、**設定（F10）→ インターフェース → キャラクターの経路線**と**キャラクターの状態とイベント**（およびエディターの**Debug → Visible Navigation**（デバッグ → ナビゲーションを表示））を活用してください。

詳細なリファレンス：[入力](systems/input.md)、[ロコモーション](systems/locomotion.md)、[カメラ](systems/camera.md)。

---

*このページは Iso & Orbit 2.0.0 に対応しています。*
