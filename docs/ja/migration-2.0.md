<!-- translation of docs/en/migration-2.0.md @ a555ea6d26c3 -->
# 1.3.0から2.0.0への移行

[← ドキュメント目次](index.md)

> これは[英語の原文](../en/migration-2.0.md)の翻訳です。内容が異なる場合は、英語版が正しいものとします。

このガイドでは、リリース済みの1.3.0コード（`d6cacf6`）からのアップグレード手順を説明します。フレームワークの変更のうち、コードの変更が必要なものは2つです。`GroundCharacter`と`NavigationMover`の接続（`GroundCharacter`は`CharacterDrive`を受け取るようになり、別のアダプターがそれを`NavigationMover`へ接続します）と、`LevelHost.change_level()`をオーバーライドするGDScriptサブクラスの場合に限り、このメソッドの新しい第4引数です（手順6）。既存の移動デフォルト値と**Input Map**（インプットマップ）アクションに変更はありません。

以下のパスはすべてプロジェクトルート（`project.godot`と同じ階層）からの相対パスで、Godot内では同じルートが`res://`に対応します。アドオンフォルダを更新するときは自身のシーンや調整済み`.tres`リソースを保持し、シーン変更はGodotエディター上で行い、参照を再割り当てしたら各シーンを保存してください。

## 1. パッケージフォルダを更新する

クリック移動キャラクター構成の場合は、最初の2つのアドオンフォルダを更新し、新しいアダプターを追加します：

```text
addons/iso_orbit/click_to_move/
addons/iso_orbit/ground_character/
addons/iso_orbit/adapter_click_to_move_to_ground_character/
```

`.gd.uid`ファイル、リソース、`LICENSE`、`module.json`（パッケージID、種別、バージョン、明示的な依存関係を記録します。各パッケージのバージョンはここで確認してください）を含め、各フォルダを丸ごとコピーしてください。アダプターは自身がつなぐ両方のパッケージを依存関係として宣言し、`ground_character`はもはや`click_to_move`に依存しません。

独自のボディコントローラーで`NavigationMover`だけを使っている場合は、`click_to_move`のみを更新してください（既存の移動メソッドはすべてシグネチャを維持しています）。すでに独自の操舵コードを使っているキャラクターなら、`click_to_move`やアダプターを入れずに`CharacterDrive`を直接実装することもできます（[CharacterDrive](systems/locomotion.md#characterdriveキャラクターを動かすもの)を参照）。

## 2. 既存のGroundCharacterを移動ソース経由で接続する

`NavigationMover`はボディの位置とナビゲーションマップを読み取れるよう、引き続きボディの直接の子として残します。同じボディの下に兄弟ノードとして`Drive`を追加します：

変更前（1.3.0）：

```text
Character (CharacterBody3D, ground_character.gd)
├── CollisionShape3D
├── Visual
└── NavigationMover (Node, navigation_mover.gd)

Character.mover = NavigationMover
```

変更後（2.0.0）：

```text
Character (CharacterBody3D, ground_character.gd)
├── CollisionShape3D
├── Visual
├── NavigationMover (Node, navigation_mover.gd)
└── Drive (Node, navigation_mover_drive.gd)

Drive.mover = NavigationMover
Character.drive = Drive
```

1. キャラクターを定義しているベースシーンを開きます（それをインスタンス化している別シーンではありません）。
2. **Scene**（シーン）ドックで`Character`の下に`Drive`という名前の子`Node`を追加し、`addons/iso_orbit/adapter_click_to_move_to_ground_character/navigation_mover_drive.gd`をアタッチします。
3. `Drive`を選択し、**Inspector**（インスペクター）の**Mover**に既存の`NavigationMover`子ノードを割り当てます。
4. `Character`を選択し、**Inspector**（インスペクター）の**Drive**に`Drive`を割り当てます。
5. シーンを保存したら、継承シーンやインスタンスを開き、古い`mover`プロパティをまだ割り当てているローカル上書きをクリアします（既存の`NavigationMover.settings`リソースはそのまま残します）。
6. **Scene**（シーン）ドック上で`Character`と`Drive`に構成警告がないことを確認し、シーンを実行して**Debugger**（デバッガー）／**Output**（出力）に旧moverの移行エラーが出ないことを確認します。

付属の`gdscript/player/player.tscn`と`gdscript/npc/patrol_actor.tscn`にはすでにこの配線が入っています。これらを独自にコピーしたり上書きしたりしていなければ、更新するだけで済みます。独自のキャラクターシーン、NPC、コードから生成するキャラクターにも同じ変更を適用してください。

旧プロパティ`GroundCharacter.mover`は未移行シーンを検出するためだけに残されており、移動コントローラーを接続せず、実行時に移行エラーを1回出してエディターに構成警告を表示します。代わりに上記の移動ソース構成を完了してください。

## 3. character.moverを経由しているコードを更新する

ナビゲーションメソッドを呼んだり`LocomotionSettings`を編集したりするコードでは、`NavigationMover`への直接参照を保持してください。

変更前：

```gdscript
character.mover.move_to(destination)
character.mover.settings.max_speed = 6.0
var run_speed := character.mover.settings.max_speed
```

変更後（`NavigationMoverDrive`を使う場合）：

```gdscript
var mover := (character.drive as NavigationMoverDrive).mover
mover.move_to(destination)
mover.settings.max_speed = 6.0
var run_speed := character.get_run_speed()
```

`get_run_speed()`は移動ソースの基本走行速度（ダッシュ倍率を除く）を返します。実際の水平速度は`character.get_move_speed()`で取得してください。汎用的な停止／リセット処理は`CharacterDrive`を直接呼べますが、経路と`LocomotionSettings`は`NavigationMover`に属します。

`PlayableHero`では、エクスポートされた`mover`プロパティを使います：

```gdscript
hero.mover.move_to(destination)
hero.mover.stop()
```

`gdscript/player/playable_hero.tscn`では`mover`に`Character/NavigationMover`が割り当てられています。カスタムコピーしたヒーローシーンでもこの参照を設定してください。`PointClickMoveInput`、`PatrolController`、`NavigationPathView`、`ClickMarker`は引き続き`NavigationMover`を直接操作し、`CharacterActionInput`も引き続き`GroundCharacter`を対象にします。

ダッシュ判定の所有者は変わらず`GroundCharacter`です。廃止プロパティ越しに`mover`を参照せず、`character.is_sprinting()`を読んでください。独自の移動ソースは`set_sprinting()`でダッシュ状態を受け取り、`get_run_speed()`で基本速度を返します。

## 4. シーン接続とコピー済みデモファイルを確認する

`gdscript/player/playable_hero.tscn`では、`PlayableHero._ready()`がマーカー用の3つのシグナルをコードで接続するようになりました：`PlayerInput.destination_picked`（`ClickMarker.show_at(point, normal)`が斜面に合うよう`character.get_ground_surface()`を取得）、`NavigationMover.arrived`、`NavigationMover.destination_cancelled`（シーン保存時に移動コントローラーの接続が落ちないようにするため）。カスタムのヒーロースクリプトですでに同じハンドラーを接続している場合は、1シグナル1接続だけを残してください。`PlayerInput.hold_started → ClickMarker.fade_out`と`PlayerInput.run_requested → CameraRig.end_follow_wait`はシーン内に残っています。

`NavigationPathView`は`MeshInstance3D`ではなく`Node3D`を継承するようになり、線を内部の子ノードで描画するため、**Inspector**（インスペクター）には自身の設定である**Mover**と**Color**だけが表示されます。1.3.0で保存された経路線ノードは`MeshInstance3D`ノードのままで、メッシュがないことと`Node3D`型が必要であることを示す2つの警告が表示されます。**Scene**（シーン）ドックでそのノードを右クリックし、**Change Type...**（型を変更...）を選んで`Node3D`を指定してください。スクリプト、**Mover**、**Color**、およびノードへの参照は保持されます。デモの`playable_hero.tscn`はすでに変換済みです。

デモの移動プロンプトは`ActionPrompt`へ汎用化されました：

| 1.3.0デモ | 2.0.0デモ |
|---|---|
| `gdscript/ui/travel_prompt.gd`、`.tscn` | `gdscript/ui/action_prompt.gd`、`.tscn` |
| `TravelPrompt` | `ActionPrompt` |
| `Main.travel_prompt`、`Hud/TravelPrompt` | `Main.action_prompt`、`Hud/ActionPrompt` |
| `show_for(portal)` | `show_for(source, text, arguments)`。ポータル用には`show_for(portal, "Teleport to %s", [portal.title])` |
| プロンプトにエクスポートされた`text_format` | `show_for()`の`text`引数として渡し、書式プレースホルダーを`arguments`に渡す |
| `get_portal() -> LevelPortal` | `get_offer() -> Node`（ポータル専用呼び出し元は`get_offer() as LevelPortal`へキャスト可能） |
| `confirmed(portal)` | `confirmed(source)`。ゲームシェル側でポータル移動または`Interactable`操作へ振り分ける |

リネーム前後でスクリプトUIDは維持されています。コピーしたシーンパス、クラス名、エクスポート参照、呼び出し箇所をまとめて更新してください（独自プロンプトを使うゲームは変更不要です）。デモはレバー、かがり火、帆船のスクリプトを`gdscript/things/`に置いており、レバーとかがり火のプレハブは`shared/world/levels/world/brazier/`にあります。

`application/run/main_scene`は`gdscript/boot.tscn`になり、ネットワークアドオンが存在するときはローカルセッション上でシングルプレイヤーを起動し、ないときは`gdscript/main.tscn`へフォールバックします。`main.tscn`をベースに構築したプロジェクトは自身のメインシーンをそのまま維持できます。

`PlayableHero.teleport()`は引数の順序とデフォルト値を維持しています（第1引数の名前のみ`place`に変更）。そのため、位置引数による呼び出し`teleport(point, facing, turn_camera)`と`place_at(marker, turn_camera)`は従来どおり動作します。

1.3.0の`shared/world/world_environment.tres`プリセットは`shared/world/lighting/world_environment_vibrant.tres`に置き換わりました。コピー済みレベルがまだ古いパスを参照している場合は、独自の環境リソースを使い続けるか、**Inspector**（インスペクター）で新しいプリセットを割り当ててください。再利用可能なカメラと移動のパッケージには影響しません。更新されたデモレベルをコピーすると、新たに作り込まれたライティングも一緒に入るため、ゲームの以前の見た目を保ちたい場合は独自の環境リソースを使い続けてください。デモの**設定（F10）→ 映像**タブは各レベルの`WorldLighting`ルートを使います（[設定：映像](settings.md#映像)を参照）。

デモのレベルや小道具をコピーした場合は、`shared/`が再編成されている点に注意してください（ルールは[shared/README.ja.md](../../shared/README.ja.md)）。`shared/world/world.tscn`は`shared/world/levels/world/world.tscn`になり、島は`shared/world/island/`から`shared/world/levels/island/`へ、山は`shared/world/levels/world/mountain/`へ、ワールドのすべてのシェーダーとincludeは`shared/world/shaders/`へ、環境プリセットは`shared/world/lighting/`へ移動しました。1つのレベルや小道具だけが使うマテリアルはその隣へ移り、複数で共有するものは`shared/world/materials/`に残ります。小道具は`shared/world/props/`のサブフォルダ（たとえば`house/house.tscn`、`trees/`、`stones/`）へ移動しました。フォルダを丸ごとコピーし直すか、Godotが参照を書き換えるよう**FileSystem**（ファイルシステム）ドックで自分のファイルを移動してください。これらのレベルをバックグラウンドで読み込むゲームには、ワールドのシェーダーincludeを読み込んだ状態に保つ`ShaderIncludes`自動読み込み（`res://shared/world/shaders/shader_includes.gd`）も必要です。これがないと、Godot 4.7は終了時にリークを報告します（[既知の問題](known-issues.md#プロジェクトファイル)を参照）。ネットワークデモは**Input Map**（インプットマップ）アクション`watch_player`（Tab）を追加します。`DemoNetClient`はこのアクションで、カメラをレベル上の次のプレイヤーへ渡し、また元に戻します。さらに、デバッグパネル（`DemoNetDebugPanel`）を表示・非表示にする`toggle_net_debug`（F3）も追加します。これらはネットワークデモをコピーする場合にのみ追加してください（[プロジェクトのセットアップ](project-setup.md#入力アクション)を参照）。

デモの設定ウィンドウは`get_view_state()`／`restore_view_state(state)`でアクティブタブとスクロール位置を保持し、`setup_updates(checker)`で更新チェッカーと連携するようになりました。デモの設定UIを使っている場合はシーンとスクリプトを一緒にコピーしてください。`GameSettings`には映像・グラフィックス・オプトイン更新設定と`supports_render_setting(key)`が追加されましたが、既存キーの意味は変わらず、アドオンも引き続き`Settings`から独立しています。

## 5. 2つのタイミング変更に対応する

- **ウィンドウ初期フォーカスの遅延：**`UiRoot.open()`は画面を追加した直後に`screen_opened`を発行し、レイアウトが完了した次フレームで`initial_focus`を設定するようになりました（`screen_opened`ハンドラー内で設定されたフォーカスは尊重されます）。`open()`直後の自動フォーカスを前提とするコードは、1フレーム待つかハンドラー内で明示的にフォーカスを設定してください。
- **物理ティック連動の`CharacterHover`上昇：**`CharacterHover`は上昇・着座の進行を`GroundCharacter`のシミュレーションティック内で進めるようになり、見た目のスプリングは引き続きボディの後で動作します。`snap()`と`GroundCharacter.teleport()`は従来どおり上昇を即座に完了しますが、`reset_physics_interpolation()`や1 mを超える直接移動では進行中の上昇を保ったまま見た目のグライドとスプリングだけをリセットします。実際のテレポートにはキャラクターのテレポートを使い、キャラクターを動かさずに上昇だけを省くには`hover.snap()`を使ってください。

`OrbitCameraRig`のエディタープレビューは丸め誤差なしで設定済みスケールを保持するようになり、`CameraArm.occlusion_points`は共通デフォルト定数を使うようになりましたが、いずれも再調整は不要です。

## 6. `LevelHost.change_level()`のオーバーライドを更新する

3つの引数による呼び出しは引き続き動作します。GDScriptのサブクラスがこのメソッドをオーバーライドしている場合は、オーバーライドに省略可能な第4引数`held`を追加してベースメソッドへ渡してください。こうすることで、`adapter_levels_to_network`はホストがネットワークレベルを表示する前にその読み込みを完了できます：

```gdscript
func change_level(path: String, spawn_name := &"default", title := "", held := false) -> Error:
	return super(path, spawn_name, title, held)
```

## 移行元の1.3.0相当がない新API

以下のAPIはすべて追加機能であり、既存のシングルプレイヤーゲームがリプレイやネットワークを導入する必要はありません。

| 領域 | 2.0.0での追加 |
|---|---|
| 移動ソース | `CharacterDrive`、`CharacterDriveState`、`NavigationMoverDrive`、`NavigationMoverDriveState`、`GroundCharacter.get_run_speed()` |
| キャラクターシミュレーション | `simulation_mode`（デフォルト`AUTOMATIC`、`MANUAL`、`REPLICA`）、`simulate()`、`show_state()`、`is_on_ground()` |
| 地面情報クエリ | `GroundSurface`、`GroundCharacter.get_ground_surface()`、`get_ground_normal()`、`get_ground_angle()`（レプリカ対応） |
| 落下防止の観測性 | `LedgeGuard.constraining_changed`、`is_constraining()`、`reset()`。リプレイ向けに`notify_restored()`、`set_replaying()`、`notify_replayed()`（`GroundCharacter`が呼び出す） |
| キャラクターコマンドとスナップショット | `command_given`、`apply_command()`、`get_commands()`、`CharacterState`、`create_state()`、`capture_state()`、`restore_state()`、`notify_replayed()`、`set_replaying()`、`is_replaying()` |
| ティックコンポーネント | `CharacterTickComponent`、`CharacterComponentState`、`add_tick_component()`、`remove_tick_component()`（`CharacterHover`で使用） |
| 移動コントローラーと巡回の観測性 | `NavigationMover.get_distance_left()`、`command_given`、`COMMANDS`、`reset()`、`apply_command()`、`MoverState`、`capture_state()`、`restore_state()`、`notify_replayed()`、`PatrolController.state_changed`、`get_blocker()` |
| 入力とクリックマーカー | `PointClickMoveInput.hold_ended`、`is_holding()`、`HoldSteer`、`get_hold_steer()`、`hold_steer_changed`、`ClickMarker.show_at(point, normal = Vector3.UP)` |
| カメラの平行移動 | 既存のカメラでは平行移動は無効です。使うには`pan_enabled`を有効にします。修飾キーとマウスボタンの同時押しを必須にするには`pan_require_button`を有効にします。直接割り当てたボタンは引き続き使えます。`recenter()`で対象に戻ります。 |
| カメラの観測性 | `OrbitCameraRig.rotating_changed`、`end_rotation()`（ネットワークプレイのように動き続けるゲームの上でウィンドウが開いたとき、オービットを解除する）、`CameraArm.get_fade()`（および`fade_target`変更時の自動フェード解除） |
| スタミナとモニター | `StaminaState`、`recovers_by_itself`、`advance()`、`capture_state()`、`restore_state()`、`notify_replayed()`、`CharacterMonitor`の実行時`character`切り替えとレプリカの傾斜表示 |
| 外見 | `CharacterAppearance.look`プロパティ（`get_look()`／`set_look()`）。`slot`未設定時に`get_model()`が`null`を返す |
| レベルとスポーン地点 | `LevelSet`、`LevelHost.pause_game`、`portals_change_level`、`portal_travel_requested`、`LevelPortal.has_body()`、`is_traveller()`、`SpawnPoint.spacing`、`keep_out_of_areas`、`find(level, point_name)`、`find_free_place(body, ignored)`、`find_free_place_with_basis()`、`find_free_place_around()` |
| 注目ポイント | `DiscoveryToast.own_world_only` |

`GroundCharacter`は、状態の復元とリプレイをまたいで落下防止の通知を一貫させます。復元された状態では`constraining_changed`シグナルが届かず、ガードが再び実行されるまで`is_constraining()`は`false`を返し、リスナーには最後に受け取った内容からの変化だけが通知されます。

`DiscoveryToast.own_world_only`は、同一プロセス内でホストされたサーバーワールドがクライアント側のバナーを発火させないようデフォルトで`true`です。HUDのビューポートが`PointOfInterest`ノードと別の`World3D`にある場合は無効にしてください。

`GroundCharacter.stamina`を割り当てると、`Stamina.recovers_by_itself`は自動で設定されます（`AUTOMATIC`モードでは`true`、`simulate()`が`Stamina.advance()`を呼ぶ`MANUAL`モードでは`false`）。1回の物理ティック内で両方の回復経路を呼ばないようにしてください。

ネットワークレプリカ（`REPLICA`）にも対応させたいアニメーション、VFX、オーディオ、UIでは、`CharacterBody3D`のローカル用`is_on_floor()`／`get_floor_normal()`／`get_floor_angle()`ではなく、`GroundCharacter.is_on_ground()`、`get_ground_normal()`、`get_ground_angle()`を参照してください。

スナップショットは型付きオブジェクトと`StreamPeerBuffer`（2.0.0で追加）を使います。独自の移動ソースやティックコンポーネントを作成する前に、[外部からの駆動とリプレイ](systems/locomotion.md#外部からの駆動とリプレイ)を確認してください。

## 移行後のゲームを確認する

1. 更新したアドオンフォルダを再インポートし、すべてのクラスとリソースがエラーなく読み込まれることを確認します。
2. **Scene**（シーン）／**Debugger**（デバッガー）に旧moverの移行エラーや構成警告が出ない状態でキャラクターシーンを実行し、左ボタンクリックでの経路移動、左ボタン長押しでの操舵、停止、ダッシュ、ジャンプ、階段、テレポートを確認します。
3. メインの主人公だけでなく、すべてのNPCと個別にコピーしたキャラクターシーンも確認します。
4. `ClickMarker`の傾斜合わせ・到着フェード・キャンセル、およびウィンドウ開閉時のキーボードフォーカスを確認します。
5. コピーしたデモUIやレベルを使っている場合は、`ActionPrompt`のパス、環境リソース、`WorldLighting`を確認します。
6. `LevelHost`のサブクラスが`change_level()`をオーバーライドしている場合は、`held`をベースメソッドへ渡していることを確認します（手順6）。
7. デモのヘッドレス回帰スイートの実行方法は[テスト](testing.md)を参照してください。

---

*このページは Iso & Orbit 2.0.0 に対応しています。*
