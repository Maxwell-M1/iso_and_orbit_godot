<!-- translation of docs/en/architecture.md @ 0b0e441a349c -->
# アーキテクチャ

[← ドキュメント目次](index.md)

> これは[英語の原文](../en/architecture.md)の翻訳です。内容が異なる場合は、英語版が正しいものとします。

デモの常駐シーンは`gdscript/main.tscn`で、現在のレベル、プレイアブルヒーロー、UIを保持します。プロジェクトのメインシーン（`gdscript/boot.tscn`）は、`gdscript/network/`と`network`アドオンが存在する場合はローカルのシングルプレイヤーセッション上でゲームを起動し、存在しない場合は`gdscript/main.tscn`へ直接フォールバックします。各責務は個別のノードに分離されており、自身のエクスポートプロパティを読み取り、型付きのメソッドとシグナルを公開し、**Inspector**（インスペクター）参照とシグナル接続で隣接ノードと連携します。グループや名前による検索はごく一部の設定可能な箇所に限定されています：`DiscoveryToast`と`main.gd`はグループで`PointOfInterest`ノードを検出し、`LevelHost`はグループで`LevelPortal`と`SpawnPoint`ノードを検出し、`PointOfInterest`と`LevelPortal`は`player`グループ（`player_group`、`traveller_group`）で絞り込み、`CharacterAppearance`はエクスポートされた名前でモデルや手を特定し、`CharacterSounds`は`character`が空のときに親ノードへフォールバックします。

## メインシーン

```
Main (Node3D, main.gd)          レベル、ヒーロー、UIをつなぐゲームシェル
├── Levels                      LevelHost：LoadingScreenの背後でレベルを切り替え（initial_level = World）
│   └── World                   shared/world/levels/world/world.tscn：WorldLighting、ナビゲーションメッシュ、場所、NPC、パッド
├── Hero                        gdscript/player/playable_hero.tscn：PlayableHero
│   ├── Character               gdscript/player/player.tscn：GroundCharacter（グループ "player"）
│   │   ├── CollisionShape3D    カプセル（半径 0.35 m、高さ 1.8 m）
│   │   ├── Visual              移動時の向きに合わせて回転
│   │   │   └── Hover           CharacterHover：見た目の浮遊モード（デフォルトはオフ）
│   │   │       └── Model       現在の主人公の外見。RightHandが杖を持つ
│   │   ├── Silhouette          OccludedSilhouette：障害物の裏のシルエット
│   │   ├── Appearance          CharacterAppearance：実行時のVisual/Hover/Model切り替え
│   │   ├── RightHandSway       HandSway：RightHandの歩行スイングと慣性
│   │   ├── NavigationMover     経路探索と水平速度の計算
│   │   ├── Drive               NavigationMoverDrive：NavigationMover上のCharacterDriveアダプター
│   │   ├── LedgeGuard          落下防止と縁に沿うスライド
│   │   ├── Stamina             ダッシュ用スタミナプール
│   │   └── Sounds              CharacterSounds + 5つのAudioStreamPlayer3Dノード
│   ├── PlayerInput             PointClickMoveInput：左ボタン、右ボタン、右ボタン + WASD → Character/NavigationMover
│   ├── PlayerActionInput       CharacterActionInput：Shift、Space → Character
│   ├── CameraRig               OrbitCameraRig：Characterを追跡、右ボタン回転、マウスホイールズーム、パン
│   │   └── CameraArm           CameraArm：障害物衝突、任意の接近、近距離フェード
│   │       └── Camera3D
│   ├── ClickMarker             クリック地点に表示される傾斜追従の地面リング
│   └── PathView                NavigationPathView：任意のデバッグ経路線（デフォルト非表示）
├── Hud                         DiscoveryToast、StaminaBar、ActionPrompt、Subtitles
├── DebugPanels                 DebugPanelDock：Controls（操作ヒントと速度）、FpsCounter、CharacterState、
│                               InteractablesState、ネットワークゲームのパネル。レベルの
│                               切り替え中も画面に残る
├── ControlsHint                DemoControlsHint：操作ヒントの各行と速度の行
├── SettingsApplier             Settings自動読み込み → ヒーロー／カメラ／HUDのプロパティ（デモ専用）
├── UiRoot                      DemoUiRoot（UiRootの一種）：一時停止付きのウィンドウスタック。F10で設定ウィンドウ
│   └── UpdateChecker           オプトイン式の更新チェッカー（デモ専用）
├── LoadingScreen               LoadingScreen：全画面の遷移オーバーレイ
└── ImageSettings               DemoImageSettings：映像設定 → 現在レベルのライティング（デモ専用）
```

`player.tscn`にはキャラクターボディと表現用コンポーネントだけが含まれ、プレイヤー入力ノードは`playable_hero.tscn`に置かれているため、AI、カットシーン、ネットワーク層から同じキャラクターシーンを駆動できます。`Hero`はレベルの内部ではなく`Levels`の横に配置されているため、レベルが切り替わってもその場に残ります（[レベル](systems/levels.md)を参照）。

## データの流れ

```
左ボタン, 右ボタン, WASD ──► PointClickMoveInput ──move_to(point)────► NavigationMover ──► GroundMotion
                                                 ──steer(direction)──► (経路または          (加速、ブレーキ、
                                                 ──stop()────────────►  方向)               旋回：純粋な計算)
                                                                           ▲
                                                                           │ NavigationMoverDrive経由の compute_velocity(delta)
Shift, Space ───► CharacterActionInput ──sprint_requested──► GroundCharacter ──► LedgeGuard.constrain()
                                       ──jump()────────────►  (CharacterBody3D)  ──► move_and_slide()
                                                                       │
        シグナル: state_changed, stepped, jumped, left_floor, touched_floor, landed, sprint_changed, stair_taken,
                 teleported (および LedgeGuard.constraining_changed)
                                                                       ▼
                       CharacterSounds, HandSway, CharacterHover, CharacterMonitor, HUD, アニメーション

中ボタンまたは C + 左ボタン, 右ボタン, マウスホイール ──► OrbitCameraRig ──► CameraArm ──► Camera3D
                            (ターゲットの補間Transformを追跡、回転、ズーム、任意追従)

LevelPortal ──traveller_entered──► LevelHost ──portal_entered──► main.gd ──► ActionPrompt
     ▲                                  │                                       │ E または左ボタンクリック
     └───────────── travel() ───────────┼─────────── main.gd ◄── confirmed ─────┘
                                        ▼
    change_level(): 一時停止、LoadingScreen、バックグラウンド読み込み、切り替え ──level_loaded──► main.gd ──► PlayableHero.place_at()
```

入力はボディに直接触れず、`NavigationMover`へコマンドを送ります。移動コントローラーはボディを直接動かさず、`CharacterDrive`を通じて水平速度を返します。`GroundCharacter`が知っているのは自身の`CharacterDrive`だけであり（`NavigationMover`は知らない）、`OrbitCameraRig`と`PointClickMoveInput`の間にも直接の依存関係はありません。

`OrbitCameraRig` はマウスのキャプチャとパンの移動量を管理します。パン開始時に `PlayableHero` は `pan_gesture_changed` を受けて保留中のクリックを取り消し、ホバー表示を解除し、`CursorController` でボタンを押した位置にカーソルを表示します。メインシーンは `cursor_controller_path` を設定し、`pan_changed` に応じて主人公に戻るボタンを更新します。両アドオンは単独でも動作します。

## 1回の物理ティック

1. 最初に`PatrolController`が動作し（`process_physics_priority = -2`）、NPCの巡回コマンドを同じティック内で適用します。
2. 次に`CharacterActionInput`が動作し（`process_physics_priority = -1`）、1ティックの遅れもなく`sprint_requested`と`jump()`を`GroundCharacter`へ渡します。
3. `GroundCharacter.simulate(delta)`（`AUTOMATIC`モードでは`_physics_process()`から呼び出される）：
   1. ダッシュ条件（要求あり、許可あり、移動中、疲労なし）を判定し、`Stamina`を消費します。
   2. `drive.compute_velocity(delta)`（`NavigationMoverDrive` → `NavigationMover`）を呼び、水平方向のX/Z速度を取得します。
   3. 接地中または段差から離れた直後のジャンプ猶予（コヨーテタイム / coyote time）内であれば、予約されていたジャンプを実行します。
   4. 空中にいる間は重力を適用します（上昇時は`gravity_scale`、下降時は有効な`get_fall_settings()`）。
   5. ジャンプ中でなければ`LedgeGuard.constrain()`を実行し、駆動速度から`get_local_acceleration()`を算出します。
   6. 前段の段差上りと後段の段差下り（`max_step_height`）付きで`move_and_slide()`を実行します。
   7. `left_floor`、`touched_floor`、`landed`、`stair_taken`、`stepped`を発行し、`Visual`を`drive.get_facing()`へ向けて回転させ、状態が変わっていれば`state_changed`を発行します。
   8. ロールバックリプレイの決定論性を保つため、登録された`CharacterTickComponent`（`CharacterHover`の上昇・着座を含む）を進めます。
4. `HandSway`と`CharacterHover`はボディの後（`process_physics_priority = 1`）で動作し、ボディの新しい状態から見た目のオフセットとスプリングを更新します。

`SimulationMode.MANUAL`では、外部のリプレイまたはネットワーク予測コードが`simulate(delta)`を直接呼び出します（1ティックに1回、またはロールバック時は1ティック内に複数回）。`SimulationMode.REPLICA`では、外部コードが`show_state()`でスナップショットを流し込みます。

`PointClickMoveInput._physics_process()`はコマンド優先度（実行中の左ボタン長押しが最優先、そうでなければ右ボタン + WASD）を1か所で解決し、`NavigationMover`へ`move_to()`、`steer()`、または`stop()`を発行します。

描画フレームごと（`_process()`）に、`OrbitCameraRig`（`process_priority = 0`）がターゲットの補間済みTransformへ自身を配置して`CameraArm`を更新し、続いて`PointClickMoveInput`（`process_priority = 1`）がカメラ確定後に非表示カーソルの狙い地点を調整します。

## コンポーネント

再利用可能なパッケージは`addons/iso_orbit/`にアドオン単位の独立フォルダとして配置されており、各スクリプトは`class_name`のスネークケース名を使います（例：`OrbitCameraRig` → `addons/iso_orbit/orbit_camera/orbit_camera_rig.gd`）。

| アドオン | クラス | 責務 |
|---|---|---|
| `orbit_camera` | `OrbitCameraRig`（`Node3D`） | 任意の`Node3D`ターゲットを追跡、右ボタン回転（`rotating_changed`）、マウスホイールズーム、任意の滑らかな追従、パン (`pan_gesture_changed`) |
| | `CameraArm`（`Node3D`） | `Camera3D`の配置、ジオメトリ貫通防止、任意の遮蔽時接近、近距離フェード（`get_fade()`） |
| `click_to_move` | `LocomotionSettings`（`Resource`） | 速度、加速、ブレーキ、旋回速度、ダッシュ／後退倍率（複数キャラクターで共有可能） |
| | `GroundMotion`（`RefCounted`） | ノード非依存の運動学：方向と残り距離 → 水平速度 |
| | `NavigationMover`（`Node`） | 経路探索（`move_to()`、`get_distance_left()`）、直接操舵（`steer()`）、減速停止（`stop()`／`halt()`）。ボディ自体は動かさない |
| | `MoverState`（`RefCounted`） | リプレイとネットワーク向けの経路を含むティック可変スナップショット |
| | `PointClickMoveInput`（`Node`） | 左ボタン、右ボタン、右ボタン + WASD → 移動コントローラーのコマンド。カーソル非表示、狙い追跡、`hold_started`／`hold_ended`／`is_holding()`、`get_hold_steer()`／`hold_steer_changed` |
| | `ClickMarker`（`Node3D`） | 傾斜合わせ（`show_at(point, normal)`）対応の地面リング（`click_marker.tscn`） |
| | `NavigationPathView`（`Node3D`） | 移動コントローラーの残りナビゲーション経路を描画 |
| | `PatrolController`（`Node`） | レベル上の`Path3D`に沿ってキャラクターを駆動し、`state_changed`、`get_blocker()`、`cycle_completed`、`blocked_long_enough`を通知 |
| `ground_character` | `GroundCharacter`（`CharacterBody3D`） | 重力、ジャンプ、ダッシュ、階段、`move_and_slide()`、見た目の旋回、状態シグナル／クエリ、地面の表面・法線・傾斜クエリ |
| | `GroundSurface`（`RefCounted`） | 歩行可能な地面ヒット情報（`position`、`height`、`normal`、`collider`、`get_slope_angle()`） |
| | `CharacterDrive`（`Node`、抽象） | `GroundCharacter`へ水平速度、向き、コマンドを供給する契約 |
| | `CharacterState`、`CharacterDriveState`、`StaminaState`（`RefCounted`） | ロールバックリプレイとネットワークレプリケーション用のシリアライズ可能なスナップショット |
| | `CharacterTickComponent`、`CharacterComponentState` | ティック同期される補助状態（`CharacterHover`が使用） |
| | `FallSettings`（`Resource`） | 下降時の重力倍率、終端速度、減速時間（複数キャラクターで共有可能） |
| | `LedgeGuard`（`Node`） | 落下防止と縁スライド。`constraining_changed`、`is_constraining()`、`reset()`を提供 |
| | `Stamina`（`Node`） | 回復遅延と疲労しきい値を持つ独立したスタミナプール |
| | `CharacterActionInput`（`Node`） | ShiftとSpace（スペース） → `GroundCharacter.sprint_requested`および`jump()` |
| | `CharacterSounds`（`Node3D`） | `GroundCharacter`のシグナルで鳴らす3D空間オーディオ |
| | `HandSway`（`Node`） | 手持ち装備の歩幅スイングとスプリング慣性 |
| | `CharacterHover`（`Node3D`） | 地面上での視覚的浮遊、滑らかな階段通過、上下揺れ、傾き、足音抑制、任意の落下設定上書き |
| | `DampedSpring`（`RefCounted`） | `HandSway`と`CharacterHover`が共有するサブステップ付き減衰スプリング |
| | `CharacterMonitor`（`Label`） | キャラクタークエリとイベント履歴のリアルタイム表示オーバーレイ（実行時の`character`切り替えとネットワークレプリカ対応） |
| | `CharacterAppearance`（`Node`） | 実行時にキャラクターモデルシーンを差し替える |
| | `StaminaBar`（`ProgressBar`） | HUDスタミナバー（`stamina_bar.tscn`） |
| `occluded_silhouette` | `OccludedSilhouette`（`Node`） | 障害物の裏に描画するステンシル方式のフラットシルエット、装備輪郭、リムオーバーレイ |
| `points_of_interest` | `PointOfInterest`（`Area3D`） | プレイヤーの初回進入時に`discovered(title)`を発行する発見ゾーン |
| | `DiscoveryToast`（`Label`） | 一定時間表示される「発見：…」バナー（`discovery_toast.tscn`） |
| `interactables` | `Interactable`（`Area3D`） | 専用レイヤー上のクリック可能なホバーボリューム、統一された`can_interact()`／`get_refusal_reason()`、`pick_nearby()`、`approach_point`、任意の`track_proximity`、非破壊の`material_overlay`ハイライト |
| | `InteractablePointer`（`Node`） | フレーム単位のカメラレイキャスト、`priority`順の解決、壁遮蔽（`occluder_mask`）、UI／カーソルによる抑制、カーソル形状の復元、`get_debug_facts()` |
| | `InteractableDebugView`（`Node3D`） | `visible`が`true`のときにクリック判定ボリューム、接近地点、射程を3Dで重ねる任意のオーバーレイ |
| `cursors` | `CursorStyle`、`CursorBinding`（`Resource`） | 再利用可能な静的／アニメーションハードウェアカーソル定義（`frames`、`fps`、`hotspot`、`base_size`、`loop`）と型付きの形状バインディング |
| | `CursorController`（`Node`） | DPI対応ハードウェアカーソルのベイク（16–256 px）、`cursor_scale`の即時更新、アクティブ形状のアニメーション更新、カーソルの固定 (`pin_cursor()`) |
| `ui_screens` | `UiRoot`（`CanvasLayer`） | Esc／F10、一時停止の所有権、カーソル表示、フォーカスを管理するウィンドウスタック |
| | `UiScreen`（`Control`） | ウィンドウ基底クラス（`initial_focus`、`close_requested`） |
| | `FpsCounter`（`Label`） | リアルタイムFPS表示（`fps_counter.tscn`） |
| | `InputNames`（`RefCounted`） | 現在の**Input Map**（インプットマップ）割り当てから`{action}`トークンを整形 |
| | `ActionTexts`（`Node`） | 起動時と言語変更時にUIコントロール内のキートークンを更新 |
| `debug_panels` | `DebugPanel`（`Control`） | `refresh_seconds`ごとにノード、エンジン、または`set_data()`からデータを読み取ってレイアウトを描画し、値が変わってもサイズを保つ |
| | `DebugPanelLayout`とそのウィジェット（`Resource`） | 行をまとめたセクション、チップ、バー、グラフ、テーブル、ログ。各セルの`path`でデータ内の値を指定 |
| | `DebugPanelStyle`（`Resource`） | 画面のピクセル単位の文字サイズ、フォント、色。`default_style.tres`をすべてのパネルで共有 |
| | `DebugPanelDock`（`Container`） | パネルを互いに重ならないよう、それぞれの隅に配置 |
| `levels` | `LevelHost`（`Node3D`） | `LoadingScreen`の背後で行うスレッド読み込みのレベル遷移（ナビゲーション同期とウォームアップ付き） |
| | `LevelSet`（`Node`） | 各レベルを独立した`SubViewport` 3Dワールドに隔離して保持するマルチレベルサーバー用コンテナ |
| | `LevelPortal`（`Area3D`） | 確認プロンプトまたは即時の`auto_travel`に対応する移動トリガー |
| | `SpawnPoint`（`Marker3D`） | 複数プレイヤーの非衝突配置（`find_free_place()`）を備えた名前付き到着マーカー |
| | `LoadingScreen`（`CanvasLayer`） | ぼかし背景、移動先タイトル、進捗バー、ローカライズ済み操作ヒント（`loading_screen.tscn`） |
| `network` | `NetSession`、`PlayerSlot`、`NetSessionSettings`、`NetReturnFile`、`NetConnectionOverlay` | 権威サーバー／クライアントのセッション管理、再接続、期限管理、一時停止協調、接続バナー |
| | `NetTransport`、`NetHost`、`ENetTransport`、`LoopbackNetwork` | パケット転送の抽象化：実ENet UDPまたは障害注入可能な同一プロセス内のループバックネットワーク（in-process loopback） |
| | `NetWorld`、`NetSpace`、`NetOperation` | ネットワークオブジェクト登録簿、スペース、所有権、適用フェーズ変更、キャンセル可能な非同期処理 |
| | `NetKinds`、`NetSchemaRegistry`、`NetSchema`、`NetProperty`、`NetStateCodec`、`NetInputSource` | 動的スポーンカタログ、シーンスキーマ、プロパティ同期、カスタムコーデック、ティック単位の入力ストリーム |
| | `NetServerStream`、`NetClientStream`、`NetClock`、`NetPredictor` | スナップショット配信、インタレスト／帯域予算管理、補間／外挿、クライアント側予測 |
| `adapter_click_to_move_to_ground_character` | `NavigationMoverDrive`（`Node`） | `NavigationMover`を`GroundCharacter`へ接続 |
| `adapter_click_to_move_to_interactables` | `ClickToInteract`（`Node`） | インタラクト可能オブジェクト上の左ボタンクリックを横取り（`PointClickMoveInput.click_filter`）し、`NavigationMover`で歩いて到着時に`interact_action`または`Interactable.interact()`を呼ぶ |
| `adapter_ground_character_to_network` | `GroundCharacterNetCodec`、`GroundCharacterNetInput`（`Resource`） | `GroundCharacter`をネットワークレプリカへ同期し、所有者の入力を送信・予測 |
| `adapter_levels_to_network` | `NetLevels`（`Node`）、`NetLevelLoad`（`RefCounted`） | サーバーの`LevelSet`とクライアントの`LevelHost`を`NetSession`へ接続 |

独立アドオン同士の依存関係はゼロです。依存を持つのは、フォルダ名に示された2つのアドオンを結ぶ`adapter_<one>_to_<other>`パッケージだけです。アドオンごとの要件は[プロジェクトへの組み込み](integration.md)を参照してください。

`gdscript/`配下のデモはこれらのパッケージを次のように組み立てています：

| ファイル | 責務 |
|---|---|
| `boot.tscn`、`boot.gd` | `DemoBoot`（メインシーン）：利用可能ならローカルの`network/net_host.tscn`経由でシングルプレイヤーを起動し、なければ`main.tscn`へフォールバック（ネットワーククラスへの静的依存なし） |
| `main.tscn`、`main.gd` | `LevelHost`、`PlayableHero`、`ActionPrompt`、`Interactable`、`CursorController`、`SubtitleDisplay`、`LoadingScreen`を接続する常駐ゲームシェル。`use_action`は、起動がアクションになる唯一の場所であり（空なら主人公が即座に`Interactable.interact()`を呼ぶ）、`places_hero = false`にすると主人公の配置をネットワークサーバーなど別の仕組みに任せる |
| `player/player.tscn`、`player_locomotion.tres` | 再利用可能なキャラクターボディ構成とデフォルトの`LocomotionSettings` |
| `player/playable_hero.tscn`、`.gd` | `PlayableHero`：キャラクター + 入力 + カメラ + 傾斜追従クリックマーカー + 経路プレビュー + `InteractablePointer`／`ClickToInteract`／`InteractableDebugView` |
| `ui/action_prompt.tscn`、`.gd` | `ActionPrompt`：ポータルと`Interactable`オブジェクト共通のプロンプト |
| `demo/hero_dissolve.tscn`、`.gd` | `DemoHeroDissolve`：ポータルを使うヒーローが、立ち上る火花とともに足元から光に溶けるように消える。キャラクターシェーダーのインスタンスパラメータで制御する |
| `things/` | レバーとかがり火のスクリプト（プレハブは`shared/world/levels/world/brazier/`にある）、帆船シーン、そして物理ティック単位で船を進める`DemoBoatSailing` |
| `ui/subtitle_display.tscn`、`.gd` | `SubtitleDisplay`：画面下部のキャラクターセリフ字幕 |
| `npc/patrol_actor.tscn`、`.gd`、`knight_patrol.tscn`、`island_patrol.tscn` | `PatrolActor`：モデル／名前プレビューとブロック相手を見る頭・体の回転（`state_changed` + `get_blocker()`）を備えた巡回NPC |
| `network/demo_travel_policy.gd` | `DemoTravelPolicy`：`NetLevels`上のデモの移動ルール。ポータルコマンドと、移動の結果キャラクターが元のレベルに残るときにそのプレイヤーのゲームだけへ送る通知（`STAYS_ON_LEVEL`：拒否、取り消し、または同じレベル内での移動）、単独またはグループでの移動（`travel_together`）、新しく参加したプレイヤーが現れる場所、プレイヤーのいないレベルをアンロードするタイミング |
| `network/demo_use_policy.gd` | `DemoUsePolicy`：クライアントは（`main.gd`の`use_action`を通じて）`Interactable`の起動をサーバーに依頼し、サーバーがそのプレイヤーのキャラクターで検証・起動する。プレイヤー側のゲームがネットワークレプリカ上の自身のインタラクト可能オブジェクトを起動することはない |
| `network/demo_lost_badges.gd`、`lost_badge.tscn` | `DemoLostBadges`：各クライアントで、サーバーとの接続が失われたプレイヤーのすべてのオブジェクトの上にバッジを表示する（プレイヤー一覧から読み取る）。近距離では`CameraArm.get_fade()`に合わせてフェードする |
| `network/demo_net_game.gd` | `DemoNetGame`：サーバーとクライアントが共有するもの。プレイヤーの選択を含むヒーロー種別、レバー／かがり火／ボート／巡回のスキーマ（巡回の`look_offset`を含む）、バージョン、ランチャー設定 |
| `network/net_launcher.tscn`、`.gd` | `DemoNetLauncher`：ネットワークデモの開始画面。ローカルテスト、参加、ホスト、このウィンドウでのサーバー起動、クラッシュ後の復帰 |
| `network/net_host.tscn`、`.gd` | `DemoNetHost`：サーバーとそのプレイヤーのクライアントを、メモリ内トランスポートで1つのプロセスにまとめる。シングルプレイヤーゲーム（`single`）でなければ、他のプレイヤーはENetで参加する。クライアントはサーバーに一時停止を依頼する |
| `network/net_server.tscn`、`.gd` | `DemoNetServer`：レベル、ポリシー、イベントとして送られる巡回NPCのセリフを備えた専用サーバー。`--headless`ではウィンドウなしで動作する |
| `network/net_client.tscn`、`.gd` | `DemoNetClient`：クライアント。組み込みレベルを除いた`main.tscn`に、セッション、ポリシー、接続オーバーレイ、バッジ、光の柱、ステータス行、Tab観戦（`CameraArm.fade_target`と`CharacterMonitor.character`を同期）を加えたもの。ホスト内では自分のサーバーに一時停止を依頼する（`pause_session`） |
| `network/travel_effect.tscn`、`.gd` | `DemoTravelEffect`：プレイヤーが現れる、または消える場所に立つ光の柱 |
| `demo/controls_hint.gd`、`hint_line.gd` | `DemoControlsHint`：操作ヒントと、速度＋残り経路距離をデバッグパネル向けのデータとして提供。`DemoHintLine`：その1行 |
| `demo/settings_applier.gd`、`image_settings_applier.gd` | `Settings`キーをノードプロパティ（`SettingsApplier`）とレベルライティング（`DemoImageSettings`）へ反映するデモ用ブリッジ |
| `settings/game_settings.gd`、`ui/ui_root.tscn`、`ui/settings/*` | `Settings`自動読み込み、`DemoUiRoot`（設定ウィンドウ、オプトイン式の更新チェック）、自己バインド型コントロール |

## シーン内で行われる接続

ノード参照は`main.tscn`、`playable_hero.tscn`、`player.tscn`のエクスポートプロパティで設定されます。`PlayableHero`のシグナル接続は以下のとおりです：

| シグナル | 接続先 | 効果 |
|---|---|---|
| `PlayerInput.destination_picked(point)` | `PlayableHero._on_destination_picked`（`playable_hero.gd`内） | `character.get_ground_surface(point, 0.5, 1.0)`を取得し、リングが斜面に沿うよう`ClickMarker.show_at(point, normal)`を呼ぶ |
| `PlayerInput.hold_started` | `ClickMarker.fade_out`（`playable_hero.tscn`内） | 左ボタン長押しでクリック経路が置き換わったときにクリックマーカーをフェードアウトする |
| `Character/NavigationMover.arrived` | `ClickMarker.fade_out`（`playable_hero.gd`内） | 到着時にマーカーをフェードアウトする |
| `Character/NavigationMover.destination_cancelled` | `ClickMarker.fade_out`（`playable_hero.gd`内） | 経路キャンセル時にマーカーをフェードアウトする |
| `PlayerInput.run_requested` | `CameraRig.end_follow_wait`（`playable_hero.tscn`内） | 新しい移動コマンドが始まったときにカメラ手動回転後の待機を終了する |

インスタンス化された`player.tscn`の内部（`NavigationMover`）を起点とする接続を`playable_hero.gd`で行っているのは、Godotでシーンを保存すると入れ子インスタンス内部からのエディター作成シグナル接続が保持されないためです。`main.gd`は`LevelHost`、`Interactable`、`ActionPrompt`、`SubtitleDisplay`をコードで接続します（[ゲーム全体のシーン](systems/levels.md#ゲーム全体のシーン)を参照）。

## 設定

`Settings`（`GameSettings`）は設定値を保持して`changed(key, value)`を発行し、エンジン／ビューポート／レンダラーの設定を直接適用します。`gdscript/demo/settings_applier.gd`はキャラクター、移動、入力、カメラ、HUDのキーをシーンノードへ割り当て、`gdscript/demo/image_settings_applier.gd`（`DemoImageSettings`）はライティングプリセット、映像の調整、およびレベル側のグラフィックス設定（太陽の影、SSAOの強度、SSR、SSIL、ボリューメトリックフォグ）を現在レベルの環境と太陽に適用します。`DemoUiRoot`はオプトイン式の更新チェックの設定を読み取り、設定ウィンドウのコントロールはそれぞれのキーにバインドされます。再利用可能なアドオンは`Settings`に一切依存しません（[設定](settings.md)を参照）。

## なぜこのような構成なのか

- **ボディを動かすノードを1つに集約（`GroundCharacter`）：**移動ソースは`move_and_slide()`を呼ばずに水平速度だけを返すため、重力、ジャンプ、崖の制約、ノックバックを1か所で統合できます。
- **ノード非依存の運動計算（`GroundMotion`）：**純粋な計算クラスなので単体テストやC#への移植が容易です。
- **入力に依存しないキャラクター：**プレイヤー操作を`playable_hero.tscn`へ分離することで、AI、巡回、カットシーン、ネットワーク再生が`player.tscn`をそのまま再利用できます。
- **レベル外に置いたヒーロー：**`PlayableHero`を`LevelHost`の兄弟に置くことで、各レベルへの重複配置なしにスタミナ・外見・カメラ状態を保ったままレベルを切り替えられます。
- **決定論的シミュレーションとネットワークレプリカ：**外部コードから`simulate()`で`GroundCharacter`を進め、`CharacterState`で保存・復元・リプレイし、あるいは`REPLICA`と`show_state()`でリモートキャラクターを駆動できます。
- **フレームレート非依存の兄弟カメラ：**`OrbitCameraRig`は`_process()`でターゲットの補間済みTransformからサブステップ付きスプリングを更新するため、どのリフレッシュレートでも滑らかに動作します。
- **非破壊なエディタープレビュー：**`@tool`スクリプトがエディター上で構成検証と実行時状態のプレビューをリアルタイム表示しつつ、保存済み`.tscn`ファイルにプレビュー由来の差分を混ぜません。
- **疎結合な設定管理：**各コンポーネントは自身のエクスポートプロパティしか読まないため、すべてのアドオンが自己完結します。
- **コンテナ駆動のUI：**ウィンドウはGodotのコンテナ、テーマバリエーション、**Input Map**（インプットマップ）アクショントークン、適切なフォーカス復元、所有権付きの一時停止管理を採用しています。

## フォルダ

| フォルダ | 内容 |
|---|---|
| `addons/iso_orbit/` | 独立した再利用可能アドオンと`adapter_*`パッケージ |
| `gdscript/` | GDScriptデモ：起動／シェルシーン、ヒーロー、巡回、インタラクティブオブジェクト、設定、HUD、ネットワークデモ |
| `shared/` | GDScript版と将来のC#版デモで共有するためのデモコンテンツ：レベル、小道具、キャラクター、シェーダー、テクスチャ、オーディオ、UIテーマ（[shared/README.ja.md](../../shared/README.ja.md)を参照） |
| `l10n/` | インターフェース翻訳（`.po`） |
| `tests/` | ヘッドレスおよびエディター内の検証スイート（[テスト](testing.md)を参照） |
| `docs/` | 多言語ドキュメント |

`shared/`内にはGDScriptとの一時的な結び付きが3か所残っています（レベル内の`PointOfInterest`／`SpawnPoint`／`LevelPortal`スクリプト、デモレベルとプレハブが使う`gdscript/npc/`の巡回キャラクターと`gdscript/things/`のオブジェクト、および`WorldLighting`／`shader_includes.gd`／小道具スクリプト）。詳細は[既知の問題](known-issues.md#プロジェクトファイル)を参照してください。

---

*このページは Iso & Orbit 2.0.0 に対応しています。*
