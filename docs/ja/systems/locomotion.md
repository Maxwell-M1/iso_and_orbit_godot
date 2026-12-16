<!-- translation of docs/en/systems/locomotion.md @ 8b9975fb7a7f -->
# ロコモーション

[← ドキュメント目次](../index.md)

> これは[英語の原文](../../en/systems/locomotion.md)の翻訳です。内容が異なる場合は、英語版が正しいものとします。

キャラクターが走り、止まり、旋回し、ダッシュし、ジャンプし、階段を上り下りし、落下を避け、ルートを巡回し、さらにリプレイやマルチプレイヤー上で動作する仕組みです。組み立て済みのヒーローを自分のプロジェクトへ移植する場合は[デモのヒーローを自分のプロジェクトへ移植する](../integration.md#デモのヒーローを自分のプロジェクトへ移植する)から始めてください。移動とカメラのプリセット構成は[構成](../configurations.md)を参照してください。役割は3つのアドオンにまたがる5つのクラスに分かれています。経路探索と運動計算は`click_to_move`、物理ボディは`ground_character`、両者をつなぐブリッジは`adapter_click_to_move_to_ground_character`にあります。

| クラス | 種別 | 役割 |
|---|---|---|
| `LocomotionSettings` | `Resource` | 基本速度、加速、減速、旋回速度、ダッシュ倍率、後退倍率 |
| `GroundMotion` | `RefCounted` | 純粋な計算：目標方向と残り距離 → 水平速度 |
| `NavigationMover` | `Node`（ボディの子） | ナビゲーション経路と移動コマンドを扱い、ボディを動かさずに水平速度を返す |
| `NavigationMoverDrive` | `Node`（ボディの子） | `NavigationMover`に対する`CharacterDrive`アダプター：速度、向き、ダッシュ、コマンドをボディへ転送する |
| `GroundCharacter` | `CharacterBody3D` | 重力、ジャンプ、ダッシュ、階段、`move_and_slide()`、モデルの回転、状態報告を担当し、自身の`CharacterDrive`に問い合わせる |

`GroundCharacter`には2つの任意コンポーネントを取り付けられます：`Stamina`（ダッシュ用リソース）と`LedgeGuard`（落下防止）です。`FallSettings`リソースは落下時の重力と終端落下速度を設定します。`CharacterMonitor`はキャラクターの現在状態と直近イベントをテキストで表示します。`CharacterHover`は表示モデルを地面の上に浮かせます（[CharacterHover：地面の上に浮かせる](characters.md#characterhover地面の上に浮かせる)を参照）。

## 走りの感触

- **一定の加速と減速：** 速度は`acceleration_time`と`stop_time`に従って線形に変化します。
- **行き過ぎない正確な停止：** 目的地付近では速度の上限を`√(2 · braking · distance_left)`に抑えるため、目標地点でぴったり止まるのに必要な正確な位置から減速を始めます。
- **目標変更時に速度をリセットしない：** 減速中に新しい目的地をクリックしても現在速度を保ち、そこから滑らかに加速します。
- **上限付きの旋回速度：** 走行中の進行方向は`turn_speed`で回転し、向きが追いつくまで`turn_slowdown`が速度を抑えるため、大回りにならず引き締まった弧を描きます。
- **静止からの即時方向転換：** `pivot_speed`未満では即座に向きを変えるため、どの方向へ走り出しても遅延や膨らみがありません。
- **緊急減速：** 走行中のキャラクターのすぐ目の前に新しい目的地を指定した場合、間に合うよう最大`max_braking_multiplier`倍まで減速力を高めます。

## LocomotionSettings

下の表はスクリプトのデフォルト値であり、`gdscript/player/player_locomotion.tres`と一致します。ヒーロー用のリソースを分けておくことで、デモの設定からプレイヤーのダッシュ速度や後退速度を変えても他のキャラクターに影響しません。

| プロパティ | デフォルト | 意味 |
|---|---|---|
| `max_speed` | 5.5 m/秒 | 基本の走行速度 |
| `acceleration_time` | 0.18秒 | 静止から`max_speed`に達するまでの時間 |
| `stop_time` | 0.22秒 | `max_speed`から停止するまでの時間。制動距離は`max_speed × stop_time / 2`（約0.61 m） |
| `turn_speed` | 720°/秒 | 進行方向の旋回速度。`OrbitCameraRig.sharp_turn_speed`はこの半分以下に保つこと（[追従モード](camera.md#追従モード)を参照） |
| `turn_slowdown` | `0.75` | 旋回中の減速係数。`0`で全速維持（大回り）、`1`で90°以上の旋回時に速度ゼロまで減速 |
| `pivot_speed` | 1 m/秒 | この速度未満なら即座に向きを変える |
| `max_braking_multiplier` | `3` | すぐ前方の目標で止まるための追加減速倍率の上限 |
| `sprint_speed_multiplier` | `1.5` | ダッシュ中の基本速度倍率（デフォルト8.25 m/秒）。加速・減速の割合は変わらない |
| `backward_speed_multiplier` | `0.7` | 真後ろへ移動するとき（向きと進行方向が正反対）の速度係数 |

ダッシュは速度上限だけを上げるため、全速ダッシュからの制動距離は長くなります（5.5 m/秒の約0.61 mに対し、8.25 m/秒では約1.36 m）。すぐ目の前をクリックした場合は`max_braking_multiplier`が働いて早めに止まれます。

デモでは、`SettingsApplier`が保存済み設定から`sprint_speed_multiplier`と`backward_speed_multiplier`を更新します。エディターでデモを実行しながら値をライブ調整するには、**Scene**（シーン）ドックを開いて**Remote**（リモート）タブへ切り替え、`Hero/Character/NavigationMover`を選んで**Inspector**（インスペクター）で`settings`を編集します。`NavigationMover`は毎物理ティックでリソースのフィールドを読み取りますが、**Remote**（リモート）での編集は保存されないため、調整した値は`.tres`ファイルへ書き戻してください。キャラクターごとに独立して実行時調整したい場合は、別の`.tres`ファイルを割り当てるか**Inspector**（インスペクター）で**Make Unique**（ユニーク化）をクリックします。実行中に`mover.settings`を差し替えると次のティックから反映されます。同じ種類のNPC全員で1つの`.tres`リソースを共有することもできます。

## NavigationMover

移動するボディ（任意の`Node3D`、通常は`CharacterBody3D`）の直接の子として配置する必要があります。2つの移動モードをサポートします。

- `move_to(point)`：`NavigationServer3D`の経路に沿って障害物を迂回し、経路の終端で正確に停止します。経路結果が空の場合（ベイク済み`NavigationMesh`がないワールドを含む）、移動コントローラーは`point`へ直線移動するフォールバックに切り替わります。
- `steer(direction, facing = Vector3.ZERO)`：`stop()`、`halt()`、または`move_to()`が呼ばれるまで、経路探索を使わずワールドの水平方向へ直接走ります。障害物に沿った滑りは物理衝突に任せます。非ゼロの`facing`を渡すと、その方向を向いたまま移動します（横移動や後退）。この向きは`stop()`後も維持され、`move_to()`、`facing`なしの`steer()`、`halt()`、または`face()`で解除されます。

ボディは毎物理ティック、`move_and_slide()`の前に`compute_velocity(delta)`を1回呼びます。`stop()`は滑らかに減速し、`halt()`は即座に停止します（スタン時など）。`face(direction)`は静止中のキャラクターの進行方位と向きを即座に変えます（`GroundCharacter`はその後`visual_turn_speed`でモデルを回転させます。モデルまで即座にスナップするのは`GroundCharacter.teleport(position, facing)`のみです）。`reset(facing)`は`GroundCharacter.teleport()`の一部として即時停止と向きのリセットを行います。

ボディは`NavigationMover`を付けたままシーンツリーから外れて再入できます。ツリー外の間は目的地を保持したままグローバルなナビゲーションマップ購読を解除し、再入時に再購読して次の速度計算ティックで現在のワールドのナビゲーションマップに対して経路を再構築します。

すべての移動コマンド（`move_to()`、`steer()`、`stop()`、`halt()`、`face()`）は、コマンド名と最大2つのベクトルを添えて`command_given(command, first, second)`を発火します（`steer`は方向と向き、`move_to`と`face`はベクトル1つ、`stop`と`halt`はベクトルなし。未使用ベクトルは`Vector3.ZERO`で、`COMMANDS`に引数個数が定義されています）。`apply_command(command, first, second)`はコマンドを再適用します（`reset()`はコマンドではありません）。`capture_state(into)`と`restore_state(from)`は`MoverState`を介して、アクティブな経路を含むティック状態全体をスナップショット・復元します（[外部からの駆動とリプレイ](#外部からの駆動とリプレイ)を参照）。

| プロパティ | デフォルト | 意味 |
|---|---|---|
| `settings` | — | `LocomotionSettings`。未設定なら`_ready()`でデフォルトインスタンスを作成 |
| `use_navigation` | `true` | ナビゲーション経路を照会する。`false`（またはナビゲーションメッシュなし）では地点へ直進する |
| `navigation_layers` | `1` | 経路照会に許可するナビゲーションレイヤー |
| `waypoint_radius` | 0.4 m | 中間ウェイポイントを通過済みとみなす距離（大きいほど早めに角を曲がる） |
| `arrive_distance` | 0.005 m | 経路終端での停止スナップ距離（減速によって地点ぴったりまで寄るためごく小さい値） |
| `retarget_tolerance` | 0.1 m | 現在の目標からの距離がこれ未満の新しい目的地では経路を再構築しない（`FOLLOW_POINT`長押しで重要） |
| `max_path_deviation` | 2 m | 経路からこれ以上離れたらルートを再構築する距離 |
| `sprinting` | `false` | `sprint_speed_multiplier`を有効にする。ボディが所有するフラグのため、`GroundCharacter`と`NavigationMoverDrive`を使う場合は代わりに`GroundCharacter.sprint_requested`を設定する |

シグナル：`destination_changed(point)`、`path_changed`、`arrived`、`destination_cancelled`、`command_given(command, first, second)`。

`arrived`はキャラクターが経路の終端に達したときに発火します。ナビゲーション経路は要求座標ではなく最も近い到達可能地点で終わる場合があるため、厳密な座標が重要なときは位置を比較してください。直進フォールバック移動では衝突の滑りだけで障害物を避けます。

| クエリ | 戻り値 |
|---|---|
| `is_moving()` | 目的地または操舵方向への移動コマンドが有効な間`true`（速度ではなく意図を表す：加速前の開始時点で`true`、`stop()`後の減速中は`false`） |
| `is_steering()` | `move_to()`ではなく`steer()`で移動している間`true` |
| `has_destination()`、`get_destination()` | `move_to()`の目標が有効か（到着またはキャンセルまで）、およびそのグローバル目標地点 |
| `get_distance_left()` | 現在の経路に沿った`get_destination()`までの残り水平距離（m。有効な目的地がないときは`0`）。`move_to()`の直後、次のティックが新しい経路を探索するまでは、新しい目的地までの直線距離 |
| `get_speed()` | 現在指令されている水平速度（m/秒） |
| `get_heading()` | 単位水平進行方向ベクトル（静止時は最後の進行方向） |
| `get_facing()` | 目標の水平向きベクトル：`get_heading()`または`steer()`で明示された`facing` |
| `get_body()` | この移動コントローラーが駆動する親`Node3D` |
| `get_remaining_path()` | 次のウェイポイントから始まる残りの経路点（ナビゲーションメッシュの高さ。直進移動中は空） |

**水平面でのウェイポイント判定：** Recastのナビゲーションメッシュは物理的な床よりおおよそセル高さ2つ分（ここでは約0.05 m）浮いています。足元位置と3D距離で比較すると一定の誤差が生じるため、`NavigationMover`は`NavigationAgent3D`を使わずXZ平面上で直接ウェイポイントを進めます。

**後退時の速度スケーリング：** `steer()`に明示的な`facing`が渡された場合、進行方向が`facing`と逆を向くほど速度が滑らかに低下します。真後ろでは`backward_speed_multiplier`がそのまま適用され、斜め後ろでは部分的に減速し（`SIDESTEP`のS＋Dは21%減速）、真横への移動にはペナルティがありません（[入力](input.md)を参照）。

## PatrolController：ルートを歩く

`PatrolController`は、`NavigationMover`へコマンドを送ることで自律キャラクターをレベル上の`Path3D`ルートに沿って歩かせます（物理移動自体は引き続きボディ側のスクリプトが実行します）。ルート上では経路探索を使わず前方注視点へ向かって滑らかに操舵するため、カーブは歩行可能な空間を通るよう配置してください。開始地点から最初のウェイポイントへの移動とサイクル終了時の帰還にはナビゲーション経路探索が使われます。デモの騎士と孤島のレンジャーがこのコントローラーを使用しています（[場所とNPC](world-and-navigation.md#場所とnpc)を参照）。

レベル内（キャラクターの外側）に`Path3D`ノードでルートを描きます。キャラクターはエディター上に表示されるカーブそのまま（`PathFollow3D`と一致）をたどります。形状は頂点位置、ベジェハンドル、カーブの**Bake Interval**（デフォルト0.2 m）で決まり、ハンドルなしで短い**Bake Interval**にすれば直線区間、ハンドルを引き出せば丸みのある角になります。巡回開始時（`restart()`または`enabled`の有効化）に、ベイク済みカーブから`sample_spacing`間隔でウェイポイントがサンプリングされます。キャラクターは線上の`look_ahead`前方の地点へ操舵し、カーブを滑らかに曲がって最終地点で正確に停止します。`return_to_start`が有効なら開始地点へ経路探索で戻り、`cycle_wait`待ってから繰り返します（`repeat`）。`return_to_start`が無効なら最終地点で待った後、最初の地点へ歩いていきます。常に描いたカーブ上を歩かせたい場合は、キャラクターを最初の地点に配置し`Curve3D`の**Closed**を有効にしてください。カーブの編集は次の巡回開始時に読み込まれます。スクリプトから`set_route_points()`で直接点列を渡すこともでき、ルートがなければキャラクターはその場で待機します。

進行方向のすぐ前に別のキャラクターがいると巡回は一時停止します。検出範囲はボディのコライダー前方へ`blocking_distance`伸び、左右へ`blocking_angle`広がる懐中電灯状の回廊です（横や後ろのキャラクターは妨げになりません）。巡回はウェイポイントを飛ばさずに待機し、前方が開いたら再開します。`blocked_delay`の間連続して遮られると、1回の停止につき一度`blocked_long_enough(blocker)`が発火します（デモの騎士は字幕のセリフを話します）。妨害キャラクターを検出するには、巡回ボディの衝突マスクに相手の物理レイヤー（デモではレイヤー2）を含める必要があります。

| プロパティ | デフォルト | 意味 |
|---|---|---|
| `character`、`mover` | —（親ボディとその最初の`NavigationMover`子ノード） | 巡回する`CharacterBody3D`とその直接の子`NavigationMover` |
| `route` | — | たどるレベルの`Path3D`カーブ |
| `sample_spacing` | 0.25 m | ルート上でサンプリングする点同士の最大間隔 |
| `look_ahead` | 0.75 m | ルート上の前方照準距離（大きいほど角を緩やかに曲がる） |
| `enabled` | `true` | `false`でその場に停止。再度有効にすると現在位置から新しく巡回を開始 |
| `repeat`、`return_to_start` | `true`、`true` | サイクルを継続的に繰り返すか、最終地点の後に開始地点へ戻るか |
| `cycle_wait` | 10秒 | 1サイクル完了ごとの待機時間（ゲーム内時間） |
| `waypoint_wait` | 0秒 | 元の`Path3D`制御点ごとの一時停止時間 |
| `blocked_delay` | 6秒 | `blocked_long_enough(blocker)`を発火するまでの連続遮断時間 |
| `blocking_distance` | 1 m | ボディ前方の検出距離 |
| `blocking_angle` | 25° | 前方回廊の左右それぞれの広がり半角 |

`NavigationMover.use_navigation`が有効な場合、巡回はナビゲーションマップの準備が整うまで`State.WAITING_FOR_NAVIGATION`で待機します。`stop()`はキャラクターを即座に停止させ、`enabled`を無効にします。

シグナル：`state_changed(state, previous)`（`PatrolController.State`が`IDLE`、`WAITING_FOR_NAVIGATION`、`MOVING`、`BLOCKED`、`WAITING`の間で変化したとき）、`cycle_completed`（1周完了ごと）、`blocked_long_enough(blocker)`（1回の停止につき`blocked_delay`経過後に1回）。クエリ：`get_state()`、`get_blocker()`（現在巡回を遮っている`CharacterBody3D`、`State.BLOCKED`以外は`null`）、`get_waypoint_index()`、`get_completed_cycles()`、`get_blocked_time()`。

デモの`PatrolActor`（`gdscript/npc/patrol_actor.tscn`）は、このコントローラーに切り替え可能なモデル、頭上ラベル、妨害者の方を見る反応（`state_changed`時に`get_blocker()`へ滑らかに向き直る）をまとめたものです。レベルにインスタンス化し、**Inspector**（インスペクター）で**Route**を割り当ててください（[巡回](../editor_authoring.md#巡回)を参照）。

## CharacterDrive：キャラクターを動かすもの

`GroundCharacter`は`NavigationMover`へ直接依存しません。毎物理ティックで自身の`drive`（移動ソース（drive）となる`CharacterDrive`）に水平速度と向きを問い合わせ、重力、ジャンプ、ダッシュ、階段、段差クランプ、`move_and_slide()`は自身で処理します。移動ソースはボディを直接動かさないため、`ground_character`を`click_to_move`なしで動かしたり、独自のコントローラーと組み合わせたりできます。

組み込みの移動ソースは`NavigationMoverDrive`（`addons/iso_orbit/adapter_click_to_move_to_ground_character/`）です。`GroundCharacter`の配下に`NavigationMover`と並べて配置し、`mover`プロパティへその移動コントローラーを指定します。プレイヤー入力やAIはこれまでどおり`NavigationMover`へ直接コマンドを送ります。`NavigationMoverDrive`は速度・向き・コマンドを`GroundCharacter`へ転送し、`mover.sprinting`を同期し、アニメーションブレンド用の走行・ダッシュ速度上限を提供します。`mover`のリンクが欠けていたり配置が誤っていたりすると、**Scene**（シーン）ドックに設定警告が表示されます。

独自の移動ソース（乗り物、レール移動、専用AI操舵など）は`CharacterDrive`を継承して以下を実装します。

| メソッド | `GroundCharacter`が期待する契約 |
|---|---|
| `compute_velocity(delta)` | 移動前の毎物理ティックに1回呼ばれ、希望する水平速度（m/秒）を返す |
| `get_facing()` | 希望するモデルの向き（単位水平ベクトル） |
| `is_moving()` | キャラクターへ能動的に移動が指令されているか（ダッシュは`true`のときのみ発動） |
| `set_sprinting(sprinting)` | キャラクター側のダッシュ判定結果を適用する（要求、`can_sprint`、スタミナから`GroundCharacter`が決定） |
| `get_run_speed()`、`get_sprint_speed()` | `get_locomotion_blend()`の`1`と`2`に対応する基準走行・ダッシュ速度（m/秒） |
| `stop()` | その場で滑らかに停止する（ネットワーク入力が途絶えたときなど） |
| `reset(facing)` | 即時停止と進行方位・向きのリセット（`teleport()`の一部であり、コマンドとしては発火しない） |
| `get_commands()`、`apply_command(command, first, second)` | `command_given`に対応するコマンド引数個数マップ（0、1、または2ベクトル）の返却と、コマンドの再適用 |
| `create_state()`、`capture_state(into)`、`restore_state(from)`、`notify_replayed(before)` | 独自の`CharacterDriveState`を通じたスナップショット保存・復元およびシグナル整合（[外部からの駆動とリプレイ](#外部からの駆動とリプレイ)を参照） |
| `set_replaying(replaying)` | ロールバックリプレイ中に移動ソースと下位コンポーネントの中間シグナルを抑制する |

完全なスナップショット状態を備えた最小限のカスタム`CharacterDrive`の例は`tests/drive_checks.gd`を参照してください。

## GroundCharacter

キャラクターのボディを動かす唯一のノードです。毎物理ティックでダッシュ状態を更新し、`drive`から水平速度を読み取り、ジャンプと重力（または`FallSettings`）を適用し、`LedgeGuard`に水平速度を制限させ、ステップアップを事前・ステップダウンを事後に行う`move_and_slide()`を実行し、`drive.get_facing()`へ向けてモデルの回転を更新して、状態シグナルを発火します。

**Inspector**（インスペクター）では、最上位の参照プロパティに続いて**Ground**、**Jump and fall**、**Sprint**、**Steps**の各グループに整理されています。

| グループ | プロパティ | デフォルト | 意味 |
|---|---|---|---|
| | `drive` | — | 必須の`CharacterDrive`（通常は`NavigationMover`の横に置く`NavigationMoverDrive`）。削除された`mover`プロパティを参照する2.0以前のシーンは実行時エラーとエディター警告を表示 |
| | `visual` | — | ボディに対して`drive.get_facing()`方向へ回転させるモデルコンテナ（正面は−Z） |
| | `visual_turn_speed` | 1080°/秒 | モデルの回転速度 |
| | `simulation_mode` | `AUTOMATIC` | ティックを進める主体：`AUTOMATIC`、`MANUAL`（`simulate()`）、または`REPLICA`（`show_state()`）。[外部からの駆動とリプレイ](#外部からの駆動とリプレイ)を参照 |
| **Ground** | `max_step_height` | 0.3 m | ジャンプなしで上れ、地面から離れずに下りられる最大段差（`0`で段差処理を無効化） |
| **Ground** | `ledge_guard` | — | 任意の`LedgeGuard`子ノード。未設定だとあらゆる段差から歩いて落ちられる |
| **Jump and fall** | `can_jump` | `true` | ジャンプの許可。`false`のとき`jump()`は何もしない |
| **Jump and fall** | `jump_height` | 1 m | 離陸位置からの足元の最高到達高さ |
| **Jump and fall** | `coyote_time` | 0.1秒 | 段差から離れた直後のジャンプ猶予（コヨーテタイム / coyote time） |
| **Jump and fall** | `jump_buffer_time` | 0.12秒 | 着地直前に押されたジャンプを予約するジャンプ入力の先行受付（ジャンプバッファ）時間 |
| **Jump and fall** | `gravity_scale` | `3` | ジャンプ上昇時、および`fall`で上書きされていない降下時の重力倍率（RPGの走行速度で浮遊感のある落下になるのを防ぐ：1.6 mの落下は0.57秒ではなく0.33秒） |
| **Jump and fall** | `fall` | — | 降下時の加速度と最高速度を調整する任意の`FallSettings`（[落下](#落下)を参照） |
| **Jump and fall** | `landing_min_speed` | 2.5 m/秒 | `landed`を発火する最小降下速度（これより遅い接触では`touched_floor`のみ発火） |
| **Sprint** | `can_sprint` | `true` | ダッシュの許可。ダッシュ中にオフにすると滑らかに通常走行速度へ減速する |
| **Sprint** | `stamina` | — | 任意の`Stamina`。未設定だとダッシュで疲労しない |
| **Sprint** | `sprint_tires` | `true` | ダッシュでスタミナを消費するか |
| **Sprint** | `sprint_duration` | 5秒 | 満タンのスタミナバーが持続する秒数（毎秒`max_value / sprint_duration`を消費） |
| **Steps** | `steps_enabled` | `true` | `stepped`シグナルと歩行周期の追跡を有効化（脚のないキャラクターではオフ） |
| **Steps** | `stride_length` | 1.5 m | 連続する足音同士の地上移動距離 |
| **Steps** | `first_step_distance` | 0.3 m | 静止状態から最初の1歩目までの地上移動距離 |

歩行可能な最大傾斜角は`CharacterBody3D.floor_max_angle`（**Inspector → CharacterBody3D → Floor → Max Angle**（インスペクター → CharacterBody3D → Floor → Max Angle）、デフォルト45°）です。これより急な面は移動・階段・`LedgeGuard`のいずれでも壁として扱われます。`up_direction`は必ず`Vector3.UP`（+Y）のままにしてください。

カプセルのサイズやレベルの階段を変更するときは、次の4つの設定を合わせて調整してください。`max_step_height`は階段の段差以上に保ち、`LedgeGuard.max_drop`は`max_step_height`以上に保ち、`NavigationMesh`の**Agents → Max Climb**を通行可能な段差に合わせて再ベイクし、階段を下りるときに`stair_taken`イベントが必要なら`floor_snap_length`を`max_step_height`より短くします。デモでは高さ1.8 m × 半径0.35 mのカプセル、`max_step_height` 0.3 m、`LedgeGuard.max_drop` 0.5 m、そして**Max Climb** 0.3 m・**Cell Height** 0.025 mの`NavigationMesh`を使用しています（[物理レイヤーとナビゲーション](world-and-navigation.md#物理レイヤーとナビゲーション)を参照）。

ボディはレベル内で回転した状態から開始できます（エディターで配置したNPCや回転させた`PlayableHero`など）。`GroundCharacter`はボディに対して`visual`だけを回転させ、初期の進行方位はボディの−Z軸から取得します。その後は`teleport(position, facing)`または`NavigationMover.face()`で向きを更新できます。

補助コンポーネントは、`steps_enabled`自体を書き換えることなく`set_steps_suppressed(self, true)`で歩数を一時抑制し、`false`で解除できます（浮遊中の`CharacterHover`が使用します）。歩数は`steps_enabled`が`true`かつどのコンポーネントも抑制していないときのみカウントされます（`is_counting_steps()`）。解放されたコンポーネントの抑制は次のティックまでに自動解除されます。落下設定の上書きも同じ所有モデルに従います（[落下](#落下)を参照）。

セットアップの誤りはシーンツリー投入時に警告として出力され、`get_setup_warnings()`でも取得できます。対象は、`ledge_guard`がボディの子でない、`LedgeGuard.max_drop < max_step_height`、`floor_snap_length >= max_step_height`、`can_jump`が有効なのに`jump_height`または`gravity_scale`がゼロ、`fall.max_speed < landing_min_speed`、`up_direction`が+Y以外、の各項目です。`drive`の未設定や`NavigationMoverDrive`の設定ミスは**Scene**（シーン）ドックにライブの設定警告も表示します。

ダッシュを要求するには`sprint_requested = true`を設定し、ジャンプするには`jump()`を呼びます（プレイヤー向けには`CharacterActionInput`がこれを呼び、AIからも同じAPIを使えます）。

`teleport(position, facing)`はキャラクターを瞬時に移動させます（スポーン地点や別レベルへの移動など）。移動ソースのリセット（`CharacterDrive.reset()`。`NavigationMoverDrive`の場合は`NavigationMover.reset()`）、`LedgeGuard`のリセット、速度・加速度・旋回速度のゼロ化、物理補間のリセット（`CharacterHover`もスナップ）、先行受付中のジャンプのクリアを行い、`facing`が指定されていればキャラクターと`visual`の両方を即座にその向きへ向けます。スタミナと接地状態は維持されるため、移動先は地面上に指定してください。最後に`teleported`を発火してカメラや軌跡が新しい場所へスナップするようにします。テレポートは`command_given`としては発火しません。たとえばネットワークゲームでは、サーバーがキャラクターを本来の位置に置き、プレイヤー側のゲームはそれに従います。

Godotの物理サーバーは次の物理ステップでキネマティックボディの位置を更新するため、そのステップまでは物理クエリがテレポート前の位置でボディを検出します。新しくスポーンするキャラクターは、ツリーへ追加してからテレポートするのではなく、ツリーへ追加する前に目標位置へ配置してください。1フレーム内にテレポートした複数のキャラクターも、そのステップまでは物理クエリで互いを検出しません。

`GroundCharacter.teleport()`はプレイヤー入力やカメラ状態を変更しません。プレイヤーヒーローには、アクティブなマウス入力のキャンセルとカメラのスナップも併せて行う`PlayableHero.teleport()`または`PlayableHero.place_at()`を呼んでください（[プレイアブルヒーロー](levels.md#プレイアブルヒーロー)を参照）。`GroundCharacter.teleport()`を直接呼ぶ場合は、先に`PointClickMoveInput.cancel()`を呼び、`teleported`を`OrbitCameraRig.snap()`へ接続してください。

`Engine.time_scale`が`0`の間も物理ティックは`delta = 0`で進みますが、キャラクターは静止します。位置、`get_move_velocity()`、状態、歩行位相、`CharacterHover`、`HandSway`は値を保持し、加速度と旋回速度は`0`を返します。時間が再開すると、すべてが同じ値から続行します。凍結中に届いた入力は引き続きキャラクターへ渡されるため（ダッシュ要求や地上ジャンプが動作する）、一時停止中に入力を遮断したい場合は`PlayableHero.controls_enabled = false`を設定してください。

### キャラクターが報告すること

アニメーション、VFX、オーディオ、UIが生の速度からキャラクター状態を推測する必要はありません。離散イベントはシグナルとして届き、連続値は毎フレームまたは物理ティックにクエリメソッドから読み取れます。

| シグナル | 発火タイミング |
|---|---|
| `state_changed(state, previous)` | `get_state()`が変化したとき。そのティックの他のすべてのシグナルの後、物理ティック末尾に発火 |
| `stepped(sprinting)` | 足が地面に着いたとき（左右は`get_step_foot()`で判別）。静止からの最初の1歩は`first_step_distance`、以降は地上移動距離`stride_length`ごとに発火。時間ではなく距離基準のため、通常走行で約3.7歩/秒、ダッシュで約5.5歩/秒となり、壁に押し当てているときや空中では発火しない |
| `jumped` | キャラクターが地面を蹴り出したとき。同じティックの後半で`left_floor`も発火 |
| `left_floor` | ジャンプまたは段差から歩いて空中に出たとき。`max_step_height`以内の階段を下りるときは発火しない |
| `touched_floor(fall_speed)` | 空中状態から地面へ戻ったとき（すべての`left_floor`に対して1回）。`fall_speed`は接触時の降下速度（m/秒） |
| `landed(impact_speed)` | `landing_min_speed`以上の速度での`touched_floor`イベント（小さな段差ではなく強い着地） |
| `sprint_changed(sprinting)` | ダッシュを開始したとき（`true`）または終了したとき（`false`） |
| `stair_taken(height)` | 階段の段差を上り下りしたとき。`height`は床面の高低差（m、上りは正・下りは負、デモでは±0.2 m）で、ティック末尾の`state_changed`直前に発火。カプセル底面がそのまま乗り越えられる低い段差（`radius × (1 − cos floor_max_angle)`、ここでは0.1 m）や`floor_snap_length`で下りられる段差では発火しない |
| `teleported` | `teleport()`の末尾で発火し、追従側（カメラや軌跡）がマップを横断して補間せず新位置へスナップできるようにする |
| `command_given(command, first, second)` | コマンドが発行されたとき：`jump()`、または移動ソースのコマンド（`CharacterDrive.command_given`。`NavigationMoverDrive`経由で`NavigationMover`のコマンドを転送）。コマンド名と最大2つのベクトルを運ぶ（[外部からの駆動とリプレイ](#外部からの駆動とリプレイ)を参照） |

| 状態（`GroundCharacter.State`） | 意味 |
|---|---|
| `IDLE` | 接地しており、移動速度が`IDLE_SPEED`（0.1 m/秒）未満（壁に向かって押し続けている場合を含む） |
| `RUNNING` | 接地しており、`IDLE_SPEED`以上で移動中（ダッシュなし） |
| `SPRINTING` | 接地しておりダッシュ中 |
| `JUMPING` | ジャンプ後の空中で、頂点まで上昇中 |
| `FALLING` | 空中で降下中（ジャンプ頂点以降、または段差からの落下） |

| クエリ | 戻り値 |
|---|---|
| `get_state()` | 現在の`GroundCharacter.State`値 |
| `get_move_velocity()`、`get_move_speed()` | ボディが実際に移動した水平速度ベクトルと速さ（m/秒）。`CharacterBody3D.get_real_velocity()`とは異なり、階段のステップアップを含み、`Engine.time_scale`が`0`のときも直前の値を保持する |
| `get_locomotion_blend()` | 正規化された1Dアニメーションブレンド値：静止（`IDLE_SPEED`未満）で`0`、基本走行速度で`1`、全速ダッシュで`2`（調整した速度値に依存しない） |
| `get_local_movement()` | モデルのローカル水平面での2Dアニメーションブレンド：`x`が右（左は負）、`y`が前（後ろは負）で、ベクトル長は`get_locomotion_blend()`と一致。例：走行`(0, 1)`、ダッシュ`(0, 2)`、右横移動`(1, 0)`、左横移動`(−1, 0)`、左斜め前`(−0.71, 0.71)`、後退`(0, −0.7)` |
| `get_local_acceleration()` | 同じローカル軸での水平加速度・減速度・旋回慣性（m/s²、`y > 0`で加速、`y < 0`で減速、`x < 0`で左旋回）。駆動速度から算出するため階段の段差でスパイクせず、壁衝突のノイズも混じらない |
| `get_turn_rate()` | モデルの角速度（rad/秒。左旋回が正、右旋回が負） |
| `get_air_time()` | 滞空時間（秒。接地時は`0`） |
| `get_step_phase()` | 累積歩数の浮動小数点値：各歩で整数になり、歩間の小数部は距離に応じて線形に増える |
| `get_gait_cycle()` | `[0, 1)`の2歩分の歩行周期：左足接地で`0`、右足接地で`0.5` |
| `get_step_foot()` | 直近の歩の足：`Foot.LEFT`または`Foot.RIGHT`（停止をまたいでも交互になる） |
| `is_sprinting()`、`is_exhausted()`、`get_jump_speed()` | ダッシュ中か、スタミナが疲労状態か、ジャンプの上向き離陸速度（m/秒） |
| `is_on_ground()` | 直近物理ティックの接地状態、またはネットワークレプリカ（`SimulationMode.REPLICA`）上の複製済み接地フラグ。レプリカでも動作するよう、ビジュアル・オーディオ・UIでは`is_on_floor()`よりこちらを使うこと |
| `get_ground_normal()`、`get_ground_angle()` | 足元の地面法線（空中では`Vector3.ZERO`）と傾斜角（ラジアン。水平地または空中では`0`）。シミュレーション済みキャラクターでもネットワークレプリカでも動作する |
| `get_ground_height(point, above, below)` | `point`直下の立脚可能な地面の`up_direction`沿いの高さ（m）。ボディの衝突マスクに対して`point`の上`above` mから下`below` mへ1本のレイを飛ばす。立脚可能な地面に当たらないかレイがジオメトリ内部から始まった場合は`NAN`を返す |
| `get_ground_surface(point, above, below)` | `get_ground_height()`と同じレイキャストを行い、`GroundSurface`（`position`、`height`、`normal`、`collider`、`get_slope_angle()`）または`null`を返す |
| `is_counting_steps()` | `steps_enabled`が`true`で、かつ歩数を抑制しているコンポーネントがないとき`true` |
| `get_fall_settings()` | 有効な`FallSettings`：最優先の上書き（同優先度なら最新）、なければ`fall`、上限なしの`gravity_scale`なら`null` |

用途別の推奨API：

- **移動アニメーションのブレンド：** `BlendSpace1D`（点`0`、`1`、`2`）には`get_locomotion_blend()`を、横移動や後退に対応する`BlendSpace2D`には`get_local_movement()`を渡します。
- **速度連動のVFXとオーディオ：** `CharacterBody3D.get_real_velocity()`ではなく`get_move_velocity()`を使います。`get_real_velocity()`はステップアップごとに落ち込み（`GroundCharacter`が`move_and_slide()`の外でボディを移動するため）、`Engine.time_scale`が`0`のとき`NAN`（`0 / 0`）になります。
- **二次慣性**（手持ちアイテム、モデルの傾き、マント）：`get_local_acceleration()`を読み取ります。
- **旋回時の傾きとその場旋回：** `get_turn_rate()`を読み取ります。角度ではなく角速度のため旋回中はティックごとに変動し、向きが追いつくと`0`へ戻るため、ポーズ駆動前に平滑化してください。
- **小さな落下と本格的な落下：** `get_air_time()`を読み取り、ごく短い段差では落下アニメーションを省いたり、滞空時間に応じて着地の強さを調整したりします。
- **`touched_floor`と`landed`の使い分け：** 空中アニメーション状態からの復帰は必ず`touched_floor`で行い（すべての`left_floor`に必ず対になる）、`landed`は着地音、カメラ揺れ、しゃがみ回復といった強い衝撃用に使います。
- **足跡、砂埃、左右別の足音：** `stepped`ハンドラー内で`get_step_foot()`を確認します。
- **足音の材質、斜面への整列、足IK：** `get_ground_normal()`、`get_ground_angle()`、またはヒットした`collider`も返す`get_ground_surface()`を使います（いずれもネットワークレプリカ上で同一に動作します）。
- **階段の音やステップアップ演出：** `stair_taken(height)`に接続します。上りの平滑化用途には使わないでください（シグナル発火時にはボディはすでに段の上にあります）。

歩数が無効または抑制されているとき（`is_counting_steps()`が`false`）、`stepped`は発火せず、`get_step_phase()`、`get_gait_cycle()`、`get_step_foot()`は直前の値で停止します。その間、脚アニメーションはそれらを追従しないようにしてください。走行・ジャンプ・階段昇降自体は変わらず動作します。

`HandSway`は`get_step_phase()`から杖の動きを駆動しており、スケルタルアニメーションでも同じパターンを使えます。`AnimationTree`を駆動する標準的な方法は、毎フレームのクエリでブレンドパラメーターを更新し、シグナルで状態遷移を発火することです。

```gdscript
@export var character: GroundCharacter
@export var tree: AnimationTree


func _ready() -> void:
	character.state_changed.connect(_on_state_changed)
	character.landed.connect(func(_speed: float) -> void:
		tree.set("parameters/land/request", AnimationNodeOneShot.ONE_SHOT_REQUEST_FIRE))


func _process(_delta: float) -> void:
	# 静止 0・走行 1・ダッシュ 2 の BlendSpace1D。横移動を使う場合は BlendSpace2D と get_local_movement() を使用。
	tree.set("parameters/ground/blend_position", character.get_locomotion_blend())


func _on_state_changed(state: GroundCharacter.State, _previous: GroundCharacter.State) -> void:
	var in_air := state == GroundCharacter.State.JUMPING or state == GroundCharacter.State.FALLING
	var playback: AnimationNodeStateMachinePlayback = tree.get("parameters/playback")
	playback.travel("air" if in_air else "ground")
```

足の滑りを防ぐには、経過時間ではなく距離で走行サイクルを駆動します。`get_gait_cycle()`にクリップ長を掛けた位置へアニメーションをシークしてください（`AnimationTree`の`TimeSeek`ノード、または一時停止した`AnimationPlayer`を`seek()`で更新）。ループアニメーションは時刻`0`で左足が接地するよう作成します。

### CharacterMonitor：状態を文字で表示

アニメーション調整やデバッグ向けに、`GroundCharacter`のライブクエリと直近シグナルを表示する`Label`です。上記の公開シグナルとクエリのみを読み取るため（ネットワークレプリカでも傾斜表示が機能するよう`get_ground_angle()`を使用）、このスクリプト自体が実用的な統合サンプルにもなっています。実行中に`character`を差し替えると、前のキャラクターからの接続解除、イベントログのクリア、新しいキャラクターへの接続を行います。デモでは同じ状態を代わりにデバッグパネル（`get_debug_facts()`と`get_debug_log()`からデータを受け取る`DebugPanels/Dock/CharacterState`）で表示し、**設定（F10）→ インターフェース → キャラクターの状態とイベント**で表示を切り替えられます。ネットワークデモでは、Tabで観戦プレイヤーを切り替えると、パネルの対象も観戦中のプレイヤーに切り替わります。

```
走行
速度 5.5 m/s · ブレンド 1.00
前 +1.00 · 右 +0.00
旋回 +0°/秒
接地 · 傾斜 0°
歩数 38 · 左足 · 周期 0.03
スタミナ 100%

11.83秒  ジャンプ → 落下
12.08秒  7.8 m/s で接地
12.08秒  7.8 m/s で着地
12.08秒  落下 → 走行
12.35秒  一歩、右足
12.62秒  一歩、左足
```

各行の内容：

1. `get_state()`による現在の状態。
2. 実際の水平速度（`get_move_speed()`）と1Dブレンド（`get_locomotion_blend()`）。
3. ローカル移動（`get_local_movement()`）：前`+1.00`が全速走行、`−0.70`が後退、右`−1.00`が左横移動。
4. モデルの旋回速度（`get_turn_rate()`、度/秒、左が正）。向きが揃うと`0`に戻る。
5. 接地状態と傾斜角（`get_ground_angle()`）、または滞空時間と垂直速度。
6. 歩数、直近の足（`get_step_foot()`）、歩行周期（`get_gait_cycle()`）、または抑制中は「歩行なし」。
7. スタミナ残量パーセント、およびダッシュ不可の間は「疲労」。

状態行の下に、直近のイベントが経過タイムスタンプ付きで古い順に表示されます。表示中は毎フレーム文字列を再構築し、非表示中は文字列整形を省きつつイベントの記録（および`log_events`が`true`のときのログ出力）を継続します。

| プロパティ | デフォルト | 意味 |
|---|---|---|
| `character` | — | 監視対象の`GroundCharacter`（未設定時は親を使用。実行中の差し替えに対応） |
| `history_size` | `6` | 状態行の下に表示する直近イベント件数（`0`でログ非表示） |
| `log_events` | `false` | すべてのイベントをタイムスタンプとキャラクター名付きで**Output**（出力）にも出力 |
| `include_steps` | `true` | 高頻度の`stepped`および`stair_taken`イベントを含める |

メソッド：`get_text_now()`、`get_state_lines()`、`get_event_lines()`、`get_state_name(state, translated)`。画面表示用の文字列はローカライズのため`tr()`を通過し、**Output**（出力）ログは英語のまま出力されます。

### 階段と斜面

**斜面**は`move_and_slide()`がネイティブに処理し、ボディは`floor_max_angle`までの坂を上り、それより急な壁で止まります。`floor_constant_speed`が有効な場合（デモの設定）、スロープ上でも走行速度が一定に保たれます。

**階段：** カプセルが自然に段差を乗り越えられるのは`radius × (1 − cos floor_max_angle)`までです（半径0.35 mのカプセルでは0.1 m）。それより高く`max_step_height`までの段差は明示的に処理されます。

- **ステップアップ：** 水平移動（5 cm先を探索）が歩けないほど急な壁に当たった場合、`GroundCharacter`は段差テストを行います。最大`max_step_height`まで持ち上げ（天井があればその高さで制限）、そのティックの移動量だけ前へ進め、歩行可能な面へ下ろします。レイで着地高さが足元から`max_step_height`以内であることを確認するため、0.4 mのブロックや急斜面は弾かれます。`move_and_slide()`で着地確定する前にボディを段の上へ移します。
- **ステップダウン：** ティック前に接地しており、ジャンプせずにティック後に空中へ出た場合、下向きチェックで`max_step_height`以内の立脚可能な地面へスナップし、`left_floor`や落下を防ぎます。
- 処理された段差ごとに、床面の高低差を添えて`stair_taken(height)`を発火します（デモの階段では上り+0.2 m、下り−0.2 m）。
- 丸いカプセル底面は段の角を抜け切る少し前に歩行不可角度で接触するため、ステップアップは2 cm刻みで前方を探索し、理論上のティック移動量より数センチ先へボディを配置します。

各段の角を越えるのに約1物理ティックかかり、`get_move_speed()`が一時的に約70%まで落ちます（`HandSway`は`get_local_acceleration()`を読むため影響を受けません）。長い階段では見えないスロープコライダーを使うと最も滑らかな動きになります。

物理的にはボディが即座に段を上ります（0.2 mの段差で接触ティックに約0.1 m、続く2〜3ティックで残り）。物理補間がこれをフレーム間に広げるため画面上にはわずかな上下段差が残りますが、`CharacterHover`が階段上のモデルを滑らかに滑空させ、`OrbitCameraRig.height_follow_time`（デモでは0.15秒。[カメラのプロパティ](camera.md#プロパティ)を参照）がカメラの上下移動を平滑化します。

ナビゲーションメッシュは歩行可能な段差高さと一致させておいてください。デモでは**Agents → Max Climb**を`max_step_height`と同じ0.3 mにしています（[物理レイヤーとナビゲーション](world-and-navigation.md#物理レイヤーとナビゲーション)を参照）。

### ジャンプ

離陸速度は`v = √(2·g·h)`です。離陸ティック（コヨーテタイムによるジャンプを含む）では、そのティックに追加重力を掛けずに`v − g·dt/2`を与えることで、後続のすべてのティックが厳密な放物線上に乗り、最高到達高さが物理ティックレートに依存しなくなります（そのまま`v`を与えると`v·dt/2`だけ行き過ぎ、60 Hzでは1 mではなく1.064 mまで上がってしまいます）。デモでは`gravity_scale = 3`で1 mのジャンプが0.52秒続きます。

空中でも水平操舵は通常どおり機能します。`LedgeGuard`がジャンプを阻害することはなく、端からのジャンプは意図的な行動として扱われます。

### 落下

ジャンプの頂点以降や段差からの降下運動は、`FallSettings`リソース（`GroundCharacter.fall`またはアクティブなコンポーネントの上書き）に従います。ジャンプ上昇時は常に`gravity_scale`を使うため、落下設定を変えても`jump_height`は一定に保たれます。`FallSettings`がない場合は速度上限なしで一律に`gravity_scale`倍の重力が掛かります。`FallSettings`がある場合でも、エリアによる水平重力は通常どおり作用し、上向きの重力（上昇気流など）は変更されません。

| プロパティ | デフォルト | 意味 |
|---|---|---|
| `gravity_scale` | `0` | 降下時の重力倍率（小さいほどジャンプ上昇時よりゆっくり落ちる）。`0`でキャラクターの`gravity_scale`を継承 |
| `max_speed` | 0 m/秒 | 終端降下速度（`0`で上限なし） |
| `braking_time` | 0.3秒 | 下向きに投げ出されたり落下途中で有効化したりした際に、`max_speed`を超える余剰降下速度の95%を減速するまでの時間（`0`で即時クランプ） |

コンポーネントは`set_fall_override(self, settings, priority)`で`fall`を一時的に上書きし、`null`を渡して解除できます。複数の上書きがある場合は最優先のもの（デフォルト`0`）が採用され、同優先度なら最も新しく登録されたソースが勝ちます（既存ソースの設定や優先度を更新しても登録順は維持されます）。キャラクター自身の`fall`プロパティは書き換えられず、上書きが解除される（またはソースオブジェクトが解放される）と自動で戻ります。現在有効な`FallSettings`は`get_fall_settings()`で取得できます。`CharacterHover`は浮上開始ごとに優先度`0`で自身の`fall`上書きを登録するため（[CharacterHover：落下](characters.md#落下)を参照）、優先度`1`で登録したゲームプレイ上の魔法などが常に優先されます。

`touched_floor`と`landed`は着地時の降下速度を報告します。`max_speed < landing_min_speed`のとき、通常のジャンプでは`touched_floor`のみが発火します（`landed`が鳴るのは`landing_min_speed`未満へ減速し切る前に着地した場合のみ）。キャラクター自身に`fall.max_speed < landing_min_speed`を設定するとセットアップ警告が出ますが、デモの`CharacterHover`は柔らかな浮遊着地のために意図的にこの設定を使っています。`max_speed`が`landing_min_speed`と等しい場合は`landed`が発火します。

デモのヒーローは自身の`fall`を未設定にし、`CharacterHover`に`gdscript/player/player_floating_fall.tres`（`gravity_scale = 0.5`、`max_speed = 2 m/s`）を割り当てており、1 mジャンプの滞空時間を0.52秒・着地7.8 m/秒から0.95秒・ソフトな2 m/秒着地へ伸ばしています。カスタムボディでは`FallSettings.get_next_speed(speed, acceleration, delta)`と`get_gravity_scale(own)`を直接呼び出せます。

## ダッシュとスタミナ

`sprint_requested`が`true`かつキャラクターへ能動的に移動が指令されている間（クリック、長押し、左ボタン＋右ボタン、右ボタン＋WASD）、速度が`sprint_speed_multiplier`倍になり`Stamina`を消費します。Shiftを押したまま静止していてもスタミナは減りません。スタミナが`0`になるとキャラクターは疲労状態になって基本速度へ落ち、`recover_ratio`まで回復するとShiftが押されたままなら自動でダッシュを再開します。

`Stamina`は`GroundCharacter`から独立しています。

| プロパティ | デフォルト | 意味 |
|---|---|---|
| `max_value` | `100` | スタミナの最大値 |
| `recovery_rate` | 12.5 / 秒 | 空から満タンまで8秒で回復 |
| `recovery_delay` | 1秒 | 消費後に回復が始まるまでの待機時間 |
| `recover_ratio` | `0.3` | 疲労を解除する回復しきい値（待機1秒＋回復2.4秒） |

メソッド：`spend(amount)`、`can_spend()`、`get_ratio()`、`is_exhausted()`、`refill()`。シグナル：`changed(ratio)`、`exhausted_changed(exhausted)`（HUDの`StaminaBar`が利用）。

デフォルトでは`Stamina`は自身の`_physics_process()`内で回復します（`recovers_by_itself = true`）。`SimulationMode.MANUAL`の`GroundCharacter`はこのフラグを無効にし、`simulate()`の末尾で`Stamina.advance(delta)`を呼ぶことで、ロールバックティックでもスタミナ回復が決定論的に再現されるようにします。`capture_state(into)`、`restore_state(from)`、`notify_replayed(before)`は`StaminaState`を介してスタミナのスナップショットと整合を行います。

## LedgeGuard

接地中のキャラクターが`max_drop`より深い段差から歩いて落ちるのを防ぎます。`GroundCharacter`は`move_and_slide()`の前に`constrain(velocity, delta)`を呼びます。そのティックの水平移動で段差の外へ出てしまう場合、`LedgeGuard`は速度ベクトルを縁に沿った最も近い安全方向へ回転させ、回転角の余弦を掛けてスケーリングします（壁滑りと同じ挙動）。崖に向かって真っすぐ走るとキャラクターは停止します。

| プロパティ | デフォルト | 意味 |
|---|---|---|
| `enabled` | `true` | 段差保護を有効化（無効にするとアクティブな制約が即座に解除される） |
| `max_drop` | 0.5 m | これより深い段差を遮断。これより浅い段差は越えられる（落下せず下りられるのは`GroundCharacter.max_step_height`以内のみ） |
| `edge_margin` | 0.15 m | キャラクター中心と縁の間に保つ最小水平余白 |
| `margin_probes` | `6` | `edge_margin`円周上に均等配置するプローブレイの本数 |
| `probe_height` | 0.5 m | 上りスロープや段差を検出するための足元からのレイ開始高さ |
| `floor_mask` | `0` | 地面とみなす物理レイヤー（`0`でボディの`collision_mask`を継承） |
| `slide_iterations` | `6` | 滑り角度を絞り込む二分探索の反復回数（`6`で約1.4°の精度） |

`LedgeGuard`のシグナルとメソッド：

- `constraining_changed(constraining)`：段差の縁で移動の遮断や滑りを開始（`true`）または終了（`false`）したときに発火。ふらつき/バランスアニメーション、縁での踏ん張り演出、HUD警告などに活用できます。
- `is_constraining()`：直前のティックでガードが水平移動を遮断した、または滑らせた場合に`true`を返します。
- `reset()`：アクティブな制約を解除します。`true`が通知されていた場合は`constraining_changed(false)`を発火します（ジャンプ離陸、`teleport()`、ネットワークレプリカでの`show_state()`の際に`GroundCharacter`が自動で呼びます）。
- `notify_restored()`、`set_replaying(replaying)`、`notify_replayed()`：状態の復元とリプレイの前後で`GroundCharacter`が呼びます。`restore_state()`の後、ガードは何も起きていないため、シグナルを出さずに直前の結果を忘れ、再び実行されるまで`is_constraining()`は`false`を返します。リプレイ中はシグナルが保留されます。リプレイの後、および復元後の次のティックでは、結果がリスナーが最後に受け取った内容と異なる場合にのみシグナルが届きます。

レイキャストコストは平地で1ティック7本、崖際で最大98本、空中では0本です。立脚可能な面は`floor_max_angle + GroundCharacter.FLOOR_ANGLE_MARGIN`以下の傾斜である必要があります。ボディの`collision_mask`に含まれていないビットを`floor_mask`に設定すると、非固体面を安全な地面と誤認してしまうためセットアップ警告が出ます。

## 外部からの駆動とリプレイ

入力リプレイの記録装置やクライアント側予測を行うネットワーク層などの外部コントローラーは、`GroundCharacter`を1物理ティックずつ進めたり、過去のスナップショットへ巻き戻したりできます。物理ティックを誰が進めるかは`GroundCharacter.simulation_mode`で選びます。

| モード（`GroundCharacter.SimulationMode`） | ティックを進める主体 | 主な用途 |
|---|---|---|
| `AUTOMATIC` | `GroundCharacter._physics_process()` | シングルプレイヤーゲーム、サーバー側NPC |
| `MANUAL` | 外部呼び出し元による`simulate(delta)`（通常1ティックに1回、ロールバックリプレイ時は1ティック内に複数回） | 入力リプレイの再生、クライアント・サーバー両側の予測プレイヤーキャラクター |
| `REPLICA` | 外部呼び出し元が`show_state(state, delta, snap)`で受信スナップショットを表示 | 別ピアでシミュレーションされているキャラクターのネットワークレプリカ |

- **コマンド。** すべてのキャラクターコマンドは、名前と最大2つの`Vector3`引数を添えて`command_given(command, first, second)`で発火します。対象は`jump()`と、アクティブな移動ソースのコマンド（`NavigationMoverDrive`使用時は`move_to()`、`steer()`、`stop()`、`halt()`、`face()`）です。`get_commands()`は対応コマンドとベクトル引数個数を返し、`apply_command(command, first, second)`で1件を再適用します。各ティックのコマンドと`sprint_requested`を記録するだけでシミュレーションを再現できます。`jump()`は`can_jump`が`false`でも発火します（コマンドはプレイヤーの意図を記録し、実行可否は`GroundCharacter`が判断します）。`teleport()`と`CharacterDrive.reset()`は状態リセットでありコマンドではありません。
- **状態スナップショット。** スロットごとに1回`create_state()`を呼ぶと、そのキャラクターの移動ソースと`Stamina`に適合した再利用可能な`CharacterState`が確保されます。`capture_state(into)`はティックで変化する全データを`into`へコピーします（ボディのトランスフォーム、速度、床接触、ジャンプ/落下タイマー、歩行位相、モデルのヨー角、`State`、`sprint_requested`、アクティブなダッシュ、累積カウンター（ジャンプ・着地・階段・テレポート）、移動ソースの状態（`NavigationMoverDrive`なら経路を含む`MoverState`）、`StaminaState`、`CharacterHover`の浮上進行度などのティックコンポーネント状態）。`restore_state(from)`はボディを動かさずシグナルも発火せずにこれらをすべて復元します。また、ティックコンポーネントの再登録後に有効な落下上書きの相対登録順も復元するため、同優先度の上書きが同一に解決されます（スナップショット後に有効化された上書きはより新しい扱いを保ち、解放済みの上書きは復活しません）。`path_dirty`が付いた`MoverState`は次のティックで経路を再構築します。
- **バイナリシリアライズ。** `CharacterState.write(buffer, part)`と`read(buffer, part)`は、`StreamPeerBuffer`を通じてスナップショットを3種類のスライス（`CharacterState.Part`）でシリアライズします。
  - `FULL`：ナビゲーション経路と有効な落下上書きのインスタンスID（オブジェクト参照を保持せずIDのみ保存）を含む完全なローカルスナップショット。ローカルのロールバックリプレイ向け。
  - `OWNER`：所有プレイヤーへ送る権威サーバーの補正データ。クライアント側のローカル移動ソースデータと落下上書きインスタンスIDを保持します（目的地が一致していればクライアント既存の経路を再利用）。ネットワークスライスではリモートのインスタンスIDを送信・比較しません。
  - `VISIBLE`：ネットワークレプリカが消費する最小限の表示用スナップショット。

  `read()`は途中切れのバッファ、非有限の浮動小数点数、1024点を超える経路を検出すると`false`を返して拒否します。読み取り失敗時は対象が途中まで書き換わっている可能性があるため、一時用の`CharacterState`へ読み込んでください。`differs_from(other, position_tolerance)`は位置・速度・床接触・状態・ダッシュ・ジャンプ/テレポートカウンター・目的地・スタミナを比較し、予測の整合（リコンシリエーション）が必要かを判定します。性能のため`MoverState.path`は`NavigationMover`と配列参照を共有しているため、`path`をその場で書き換えず必ず新しい配列を代入してください。
- **ティックコンポーネント。** 物理ティックに影響を与える補助コンポーネント（落下上書きと歩数抑制を行う`CharacterHover`など）は、`add_tick_component(component)`で`CharacterTickComponent`を登録します（`_ready()`など）。`GroundCharacter`は毎回の`simulate()`および`show_state()`の末尾で登録コンポーネントを進め、`teleport()`を転送し（`CharacterHover`が浮上アニメーションを飛ばせるように）、リプレイ中はシグナルを保留し、各コンポーネントの`CharacterComponentState`を`CharacterState.components`へ格納します。ロールバックリプレイ後のテレポートでは、復元スナップショットにコンポーネント効果がすでに含まれているため`teleported`のみを発火します。コンポーネント登録前に確保されたスナップショットも、次の`capture_state()`でそのスロットを受け取ります。ティックコンポーネントを使わないと、ロールバックティックが巻き戻し後のコンポーネント状態を読んでしまい（たとえば補正ウィンドウ中に切り替わった上書きが連鎖的な予測外れを起こす）、不整合が生じます。
- **リプレイ後のシグナル整合。** ロールバックティックを`set_replaying(true)`と`set_replaying(false)`で囲むと、`GroundCharacter`、移動ソース、`NavigationMover`、`Stamina`、`LedgeGuard`、およびティックコンポーネントが中間シグナルを抑制します。その後、ロールバック前に保存したスナップショットを渡して`notify_replayed(before)`を呼ぶと、正味の状態差分だけが発火されます（ダッシュ、目的地変更、到着・キャンセル、経路更新、スタミナ、段差制約、`state_changed`）。接地状態は必ず対で整合され、巻き戻し前が接地で後が空中なら`jumped`（ジャンプカウンターが増えた場合）＋`left_floor`を、前が空中で後が接地なら`touched_floor`＋`landed`（着地カウンターが増えた場合）を発火するため、すべての`left_floor`が`touched_floor`と対を保ちます。歩数は元のティックですでに発火済みのため再発火しません。テレポートカウンターが増えていた場合は物理補間をリセットして`teleported`を発火します。
- **ネットワークレプリカ（`REPLICA`）。** `VISIBLE`スナップショットにはリモートレプリカに必要なすべてが含まれます（位置、実際の水平/垂直速度、モデルの向き、接地状態、落下速度、ダッシュ、`State`、およびジャンプ・着地（直近衝撃速度付き）・階段（直近段差高さ付き）・テレポートの各カウンター）。毎物理ティック`show_state(state, delta, snap)`を呼ぶことで`REPLICA`キャラクターを駆動します。`CharacterState.interpolate(older, newer, weight)`は2つの`VISIBLE`スナップショットを補間し（テレポートをまたぐときは`older`を保持）、`extrapolate(from, seconds)`は地面に沿って短時間外挿します。レプリカはシミュレーションされたキャラクターと同一の表示用シグナル（ダッシュ、ジャンプ、接地、着地、階段、距離ベースの足音、モデル回転、`state_changed`）を発火し、同じクエリ（速度、ブレンド、ローカル移動と加速度、歩行位相、地面法線/傾斜）を提供します。離散イベントは単調増加カウンターを使うため、個別のサーバーティックが抜けても取りこぼしません。`snap = true`を渡すかテレポートカウンターの増加を受け取ると、レプリカをスナップして物理補間と`CharacterHover`をリセットします。
- **接地とスタミナのルール。** ビジュアルおよびデバッグ用コンポーネント（`CharacterHover`、`HandSway`、`CharacterMonitor`）は、`is_on_floor()`ではなく`is_on_ground()`と`get_ground_angle()`を参照します。`REPLICA`ボディは`move_and_slide()`を呼ばず直接配置されるためです。`MANUAL`モードでは`GroundCharacter`が`Stamina`独自の物理ループを止め、`simulate()`末尾で`Stamina.advance(delta)`を呼ぶことで、ロールバックティックでもスタミナ回復が決定論的に進みます。

シミュレーションは決定論的です。同じ開始`CharacterState`、コマンド、`sprint_requested`を与えれば、`simulate()`は同一のティック結果を生成します。`tests/replay_checks.gd`では、階段・ダッシュ・ジャンプを含む220ティックにわたって外部駆動ヒーローが`AUTOMATIC`ヒーローと一致し、ロールバックとリプレイが後続の全スナップショットと経路を0.1 mm以内で再現します。シリアライズは全フィールドの往復変換、`OWNER`更新時の所有クライアント経路の保持、破損バッファの拒否、そして同一のジャンプ・着地・階段・ダッシュ・状態・テレポートでの`REPLICA`駆動（足音回数の差は最大1）を検証します。

## 測定された挙動

ヘッドレスのシーンテストスイート（`tests/movement_checks.gd`、`tests/character_actions_checks.gd`、`tests/character_state_checks.gd`）が、秒間60物理ティックで同梱ヒーローの動作を検証しています。

- デフォルトの5.5 m/秒・加速0.18秒では、0.18秒で95%速度に達し、95%から約0.20秒で停止します。減速中の目標変更でも速度が維持され、背後をクリックすると滑らかな弧を描いて旋回します。
- ダッシュは8.25 m/秒に達し、スタミナが尽きると疲労し、`recover_ratio`を超えて回復するとShiftを押したまま自動でダッシュを再開します。
- 1 mジャンプは最高点1.000 m・滞空時間約0.52秒となり、ジャンプ入力の先行受付（ジャンプバッファ）とコヨーテタイムのどちらも確実に発動します。
- デモの0.2 m階段は地面から離れずに上り下りでき、毎段で`stair_taken`が発火します。0.4 mブロックと50°斜面は前進を遮断します。`LedgeGuard`は足場の縁へ向かう直進を止め、斜め進入を縁に沿って滑らせつつ`constraining_changed`を報告します。
- `CharacterHover`の落下重力0.5・終端速度2 m/秒では、最高点は1 mのまま着地速度が2 m/秒（2.5 m/秒の`landing_min_speed`しきい値未満）へ低下します。カプセル寸法、コライダー、ナビゲーションメッシュ設定、または調整用リソースを変更した際は必ず再検証してください。

---

*このページは Iso & Orbit 2.0.1 に対応しています。*
