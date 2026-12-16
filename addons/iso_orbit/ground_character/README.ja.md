<!-- translation of addons/iso_orbit/ground_character/README.md @ bc3de5e039e8 -->
# 地上キャラクター

[← ドキュメント目次（デモリポジトリ）](../../../docs/ja/index.md)

[English](README.md) · [Español](README.es.md) · **日本語** · [Português (Brasil)](README.pt_BR.md) · [Русский](README.ru.md) · [Türkçe](README.tr.md) · [简体中文](README.zh_CN.md)

> これは[英語の原文](README.md)の翻訳です。内容が異なる場合は、英語版が正しいものとします。

重力、物理ティックレート非依存のジャンプ（段差から離れた直後のジャンプ猶予（コヨーテタイム / coyote time）とジャンプ入力の先行受付（ジャンプバッファ）付き）、カスタマイズ可能な落下重力・終端速度、スタミナ付きダッシュ、階段の昇降、および任意の段差保護を備えた完成済みの3Dキャラクターボディ（`GroundCharacter`）です。水平移動は差し替え可能な移動ソース（drive）である`CharacterDrive`から受け取ります（`NavigationMover`を使うには`adapter_click_to_move_to_ground_character`を使用し、あるいは独自の移動ソースを作成します）。地面の表面・法線・傾斜クエリ、`CharacterSounds`、`CharacterMonitor`、`HandSway`、`CharacterHover`、`CharacterAppearance`をはじめ、アニメーション・VFX・オーディオ・UI向けのシグナルとクエリを提供します。

Iso & Orbitの一部です。Godot 4.7.2と4.8で動作確認済みです。MITライセンス（`LICENSE`を参照）。

## 内容

| ファイル | クラス | 役割 |
|---|---|---|
| `ground_character.gd` | `GroundCharacter`（`CharacterBody3D`） | 重力、ジャンプ、ダッシュ、階段、`move_and_slide()`、モデルの回転、状態・アニメーション用シグナルとクエリ（`get_ground_surface()`、`get_ground_normal()`、`get_ground_angle()`）、`teleport()`、外部ティック駆動（`simulation_mode`、`simulate()`）、コマンド、スナップショット、および`REPLICA`再生（`show_state()`） |
| `ground_surface.gd` | `GroundSurface`（`RefCounted`） | 立脚可能な地面ヒット情報（`position`、`height`、`normal`、`collider`、`get_slope_angle()`） |
| `character_drive.gd` | `CharacterDrive`（`Node`、抽象） | 毎ティックの水平速度、向き、走行・ダッシュ速度、コマンド、リプレイ状態を提供 |
| `character_state.gd` | `CharacterState`（`RefCounted`） | `FULL`、`OWNER`、`VISIBLE`の3スライスでシリアライズ可能なティック全体スナップショット |
| `character_drive_state.gd` | `CharacterDriveState`（`RefCounted`、抽象） | 移動ソース固有状態の基底クラス |
| `character_tick_component.gd`、`character_component_state.gd` | `CharacterTickComponent`、`CharacterComponentState`（`RefCounted`、抽象） | `CharacterState`内に運ばれるティック同期コンポーネント状態（`CharacterHover`が使用） |
| `stamina_state.gd` | `StaminaState`（`RefCounted`） | シリアライズ可能な`Stamina`スナップショット |
| `fall_settings.gd` | `FallSettings`（`Resource`） | 降下時の重力倍率、最大落下速度、減速時間 |
| `ledge_guard.gd` | `LedgeGuard`（`Node`） | 崖際での水平移動を停止または滑らせる。`constraining_changed`、`is_constraining()`、`reset()`を公開。`GroundCharacter.restore_state()`の後はシグナルが届かず、ガードが再び実行されるまで`is_constraining()`は`false`。リプレイされたティックは、リスナーが最後に受け取った内容からの変化だけを通知する（`notify_restored()`、`set_replaying()`、`notify_replayed()`。`GroundCharacter`が呼び出す） |
| `stamina.gd` | `Stamina`（`Node`） | 分離されたダッシュ用スタミナプール |
| `character_action_input.gd` | `CharacterActionInput`（`Node`） | ShiftとSpace（スペース）の**Input Map**（インプットマップ）アクションを`sprint_requested`と`jump()`へ割り当て |
| `character_sounds.gd` | `CharacterSounds`（`Node3D`） | キャラクターシグナルで駆動される立体3Dオーディオ |
| `hand_sway.gd` | `HandSway`（`Node`） | 手持ちアイテムの歩調の振りとスプリング慣性 |
| `character_hover.gd` | `CharacterHover`（`Node3D`） | 地面からの視覚的浮遊、滑らかな階段滑空、上下揺れ、傾き、歩数抑制、任意の落下上書き |
| `damped_spring.gd` | `DampedSpring`（`RefCounted`） | サブステップ分割対応のスカラー減衰スプリング |
| `character_monitor.gd` | `CharacterMonitor`（`Label`） | 状態クエリとイベント履歴のライブ表示パネル。`character`が未設定なら親のキャラクターを監視する。`character`はプレイ中に変更でき、ネットワークレプリカにも対応 |
| `character_appearance.gd` | `CharacterAppearance`（`Node`） | 実行時のモデル切り替え |
| `stamina_bar.gd`、`stamina_bar.tscn` | `StaminaBar`（`ProgressBar`） | `Stamina`のシグナルで駆動されるHUDバー |

単体で動作し、他のアドオンは不要です。`CharacterDrive`を実装した任意のノードを`GroundCharacter.drive`に割り当ててください。クリック移動ナビゲーションを使う場合は`addons/iso_orbit/click_to_move/`および`addons/iso_orbit/adapter_click_to_move_to_ground_character/`（`NavigationMoverDrive`）と組み合わせます。[クリック移動の手順](../../../docs/ja/integration.md#完成済みのボディでクリック移動する)を参照してください。

## セットアップ

1. このフォルダーを`res://addons/iso_orbit/ground_character/`へコピーします（ナビゲーション移動を使う場合は`click_to_move/`と`adapter_click_to_move_to_ground_character/`も併せてコピーします）。
2. キャラクターの階層を組み立てます。

   ```
   Player               ground_character.gd を付けた CharacterBody3D
   ├── CollisionShape3D
   ├── Visual           −Z 正面のモデルを保持する Node3D
   ├── NavigationMover  click_to_move 由来
   ├── Drive            adapter_click_to_move_to_ground_character 由来の NavigationMoverDrive
   ├── LedgeGuard       任意
   └── Stamina          任意
   ```

   **Inspector**（インスペクター）で`Drive.mover`に`NavigationMover`を割り当て、`Player`の`drive`、`visual`、`ledge_guard`、`stamina`を設定します。デモでは`floor_constant_speed`を有効にし（キャラクターは傾斜路でも速度を保ちます）、キャラクターを物理レイヤー2に置いてレイヤー1・2・4（レベル、他のキャラクター、見えない壁）と衝突させています。`get_ground_height()`と、`floor_mask`がデフォルトの`0`のときの`LedgeGuard`はボディの衝突マスクで探索するため、他のキャラクターも立脚可能な地面とみなされます。除外するには`LedgeGuard.floor_mask`をレイヤー1と4に設定してください。ガードはボディの`floor_max_angle`より急な面を地面とみなしません。`NavigationMesh`の**Agents → Max Climb**を`max_step_height`（0.3 m）に揃えてベイクした経路を実際のコライダーで試し、`LedgeGuard.max_drop >= max_step_height`を保ち、ステップダウン時に`stair_taken`が必要なら`floor_snap_length < max_step_height`にしてください。ボディはレベル内で回転させて置いてもかまいません。キャラクターはボディに対して`Visual`だけを回し、最初はボディの−Z方向を向き、後からは`teleport(position, facing)`で向きを変えます。
3. キーボードでダッシュとジャンプを行うには、`character_action_input.gd`を付けた`Node`を追加して`character`を割り当て、**Project → Project Settings → Input Map**（プロジェクト → プロジェクト設定 → インプットマップ）に`sprint`（Shift）と`jump`（Space）を追加します（欠けているアクションは起動時に一度エラーを出力して無効のままになります）。
4. 任意の補助ノード：`AudioStreamPlayer3D`の子を持つ`CharacterSounds`、`character`と手ノードを紐づけた`HandSway`、`slot`と`models`を設定した`CharacterAppearance`、`CanvasLayer`内の`CharacterMonitor`。
5. 見た目を浮かせるには、`Visual`と`Model`の間に`character_hover.gd`を付けた`Node3D`を挿入し（`Visual/Hover/Model`）、`CharacterAppearance.slot`を`Hover`へ向けます。浮遊は表示モデルだけを動かし、デフォルトで足音を抑制し、任意でより緩やかな`FallSettings`を適用します。
6. 基本の落下重力や速度をカスタマイズしたい場合は、`GroundCharacter.fall`に`FallSettings`リソースを割り当てます。

セットアップの誤りは起動時に警告が出力されます（`drive`未設定時は**Scene**（シーン）ドックにライブ警告も表示）。デモの`gdscript/player/player.tscn`は、1.8 mのカプセル、有効な`floor_constant_speed`、落下防止、スタミナ、そして無効の状態で始まり、より緩やかな浮遊用`FallSettings`を持つホバーを備えています。デモの`settings_applier.gd`は、起動時と変更のたびに、保存された設定でこれらの値の一部を上書きします。組み立て済みヒーローのコピーは`docs/ja/integration.md`、モデルの差し替えは`docs/ja/systems/characters.md`を参照してください。

AIからも`NavigationMover.move_to()`、`GroundCharacter.jump()`、`sprint_requested`を通じて同じボディを直接操作できます。

リプレイやネットワーク向けには、`simulation_mode = SimulationMode.MANUAL`にして`simulate(delta)`でティックを進め、決定論的なロールバックに`create_state()`、`capture_state()`、`restore_state()`、`command_given`、`apply_command()`を使います（リプレイ安全な`LedgeGuard`状態を含む）。復元された状態は、有効な落下上書き（`set_fall_override()`）が設定された相対的な順序も元に戻すため、同じ優先度の上書きは順序を保ちます。この順序は`FULL`のバイト列にだけ含まれ、所有者による補正では受信側ピア自身の順序が保たれます。また、スナップショットはソースを存続させることも、解放または削除されたソースを復活させることもありません。ネットワークレプリカには`simulation_mode = SimulationMode.REPLICA`を設定して`show_state()`を呼びます。レプリカはシミュレートされたキャラクターと同じように一歩ごとの歩み、ジャンプ、着地を通知し、ビジュアルおよびオーディオコンポーネントは`is_on_ground()`、`get_ground_normal()`、`get_ground_angle()`を参照するため、レプリカでも同一に動作します。

コマンドはキャラクターが何をするつもりかを設定します（可能になり次第ジャンプする、目的地、方向、向き、停止）。そのため、1ティック内に2回与えられたコマンドは、1回だけ与えられたコマンドと同じようにキャラクターを動かします。自分のプレイヤーのキャラクターを補正するネットワークピアはこの性質を前提にしています。以前の状態を復元し、それ以降のティックをリプレイし、その上で現在のティックのコマンドをもう一度与えるからです。カスタム移動ソースとカスタム`CharacterTickComponent`の実装はどちらも2つの不変条件を守る必要があります：ティックで変化する全フィールドを状態に含めること、そして同一ティック内で同じコマンドを再適用しても冪等であること。

`GodotPhysics3D`では、ボディの重力は空間に入った後の最初の物理ステップまでゼロと読み取られます。Jolt Physicsはすぐに値を把握します。そのステップより前に外部からステップされるボディ（たとえば、ツリーに入ったフレームでネットワークピアが予測を始めるプレイヤーのキャラクター）は、それまで空間自体の重力を使います。これはJolt Physicsが与える値と同じです。重力エリアはボディの最初のステップから適用されます。これはGodot 4.7.2の不具合への回避策で、エンジンを更新するたびに再確認します。

## 例とテスト

`Player`、`NavigationMover`、`NavigationMoverDrive`を配線した状態で：

```gdscript
mover.move_to(Vector3(0, 0, -8))
character.sprint_requested = true
character.jump()
```

デモリポジトリでは`tests/run_checks.gd -- movement character_actions character_state replay drive`を実行します（コマンドは`docs/ja/testing.md`を参照）。これらのスイートは移動、ジャンプ/スタミナ、地面の表面と法線、`LedgeGuard`の制約シグナルとリプレイ安全性、`CharacterMonitor`の実行時切り替え、階段、テレポート、`CharacterDrive`、決定論的リプレイ、2回与えられたコマンド、そしてワールドに入ったばかりで直ちに最初のティックを実行するボディを、Jolt Physicsと`GodotPhysics3D`の両方で検証します。

`GroundCharacter`には`up_direction = Vector3.UP`と、シーンツリー投入前に`drive`が割り当てられていることが必要です。ナビゲーションと入力は別のパッケージで、サウンドとモデルシーンはゲーム側で用意します。`CharacterState`スナップショットを交換するピア同士は、ティックコンポーネントを同じ順序で登録する必要があります。

## ドキュメント

デモリポジトリ内：`docs/ja/integration.md`、`docs/ja/systems/locomotion.md`、`docs/ja/systems/input.md`（`CharacterActionInput`）、`docs/ja/systems/audio.md`、`docs/ja/systems/characters.md`、`docs/ja/systems/levels.md`。

---

*このページは Iso & Orbit 2.0.1 に対応しています。*
