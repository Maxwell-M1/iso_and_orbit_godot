<!-- translation of README.md @ 8884791a4708 -->
# Iso & Orbit - Camera and Character Controller Template

[English](README.md) · [Español](README.es.md) · **日本語** · [Português (Brasil)](README.pt_BR.md) · [Русский](README.ru.md) · [Türkçe](README.tr.md) · [简体中文](README.zh_CN.md)

> これは[英語の原文](README.md)の翻訳です。内容が異なる場合は、英語版が正しいものとします。

バージョン 2.0.1 · Godot 4.7（4.7.2 と 4.8でテスト済み） · GDScript · MIT

アイソメトリックやトップダウンのRPG向けの、クリック移動式キャラクターコントローラーとオービットカメラのフレームワークです。地面を左ボタンでクリックすると、主人公は障害物を避けながらその地点へ走り、左ボタンを長押しするとカーソルを追います。カメラは右ボタンで回転し、マウスホイールでズームでき、壁にめり込みません。

**初めての方へ：**[デモを実行](docs/ja/getting-started.md)し、[デモのヒーローを移植](docs/ja/integration.md#デモのヒーローを自分のプロジェクトへ移植する)してから、[移動とカメラの構成](docs/ja/configurations.md)を選んでください。

**1.3.0のゲームを更新する場合：**[2.0.0移行ガイド](docs/ja/migration-2.0.md)に沿って`NavigationMoverDrive`を接続し、コピーしたシーンとコードを更新してください。

![クリックで移動、長押しで操舵、カメラの回転とズーム、場所の発見](docs/images/demo.gif)

サードパーティ製アセットは使用していません。キャラクターモデルはスクリプトがプリミティブから組み立て、表面の模様はシェーダーで生成してシームレステクスチャにベイクし、効果音は合成しています。デフォルトの視点には視野角45°の透視投影`Camera3D`を使います。再利用可能なパッケージはすべて通常のGDScript（`class_name`）コンポーネントであり、有効化が必要なエディタープラグインはありません。

**マウスホイールでのズーム**。Godot のインスペクターにあるカーブエディターで、ズームの各段階に応じてカメラの距離と俯角を調整できます。スライダーを動かすと、キャラクターの前方の地面がどこまで映るかを確認できます。

![ズームカーブの編集とスライダーによるカメラの動きのプレビュー](docs/images/wheel-zoom.gif)

## はじめに

1. Godot 4.7.2 または 4.8（標準版または.NET版）をインストールします。Jolt Physicsはエンジンに組み込まれており、レンダラーはForward+です。
2. リポジトリをクローンし、**Project Manager**（プロジェクトマネージャー）を開いて**Import**（インポート）をクリックし、`project.godot`を選んでプロジェクトを開きます。初回のインポートが完了するまで待ってください（`.godot/`はgitで追跡されません）。
3. F5を押してデモを実行します（`res://gdscript/boot.tscn`が起動し、ローカルでシングルプレイヤーを実行します。ネットワーク機能がない場合は`res://gdscript/main.tscn`へフォールバックします）。

現在の操作ヒントは画面左上に表示されます。非表示にするには、**設定（F10）→ インターフェース**を開き、**操作ヒントと速度**をオフにしてください。インターフェースの言語も同じタブで選べます。

## 操作方法

| 入力 | 動作 |
|---|---|
| 地面を左ボタンでクリック | その地点までナビゲーション経路に沿って走る |
| インタラクト可能オブジェクトを左ボタンでクリック | ホバーで強調表示されてカーソルが切り替わる。左ボタンクリックで近づいて起動する |
| 左ボタン長押し | カーソルを追って連続的に操舵する |
| 左ボタン長押し、続けて右ボタン | 走りながら見回す（主人公は進路を保つ） |
| 右ボタン長押し、続けて左ボタン | カメラの前方へ走る。AとDで斜め前方に曲がる |
| 右ボタン + マウス | 主人公の周囲でカメラを回転させる |
| 中ボタンまたは C | [カメラの平行移動](docs/ja/systems/camera.md#カメラの平行移動)。カーソルは操作を始めた位置に留まります。**左ボタンを押し続ける**がオンの場合は C + 左ボタンまたは中ボタンを使います。 |
| 右ボタン + WASD | カメラ基準で移動する |
| マウスホイール | ズーム：上スクロールで低く接近、下スクロールで高く離れる |
| Shift | 押している間ダッシュ（**設定**で切り替え式に変更可能） |
| Space（スペース） | ジャンプ |
| E | 表示中のアクションプロンプトを実行する（テレポートパッド、近くのレバー、または巡回中のNPC） |
| Tab | ネットワークプレイで同じレベルの次のプレイヤーを観戦するか、自分の主人公に戻ります。 |
| F10 | **設定**を開閉する（シングルプレイヤーを一時停止。Escでも閉じられる） |

すべての入力モードと組み合わせ：[操作方法](docs/ja/controls.md)。

## 機能

**移動**

- 地面を左ボタンでクリックすると、`NavigationMesh`に沿って障害物を避けながら移動し、傾斜に追従するクリックマーカーが行き先を示します。
- 左ボタン長押しでカーソルを追従します。デフォルトは直接操舵（障害物に沿って滑る）で、連続的なナビゲーション経路追従にも切り替えられます。
- 0.2秒の`hold_delay`で左ボタンクリックと左ボタン長押しを区別するため、長押し開始時に主人公が最初の押下地点へ寄り道することはありません。
- 右ボタンの後に左ボタン（または0.2秒以内に両方）を押すとカメラの向く方向へ走り、左ボタンの後に右ボタンを押すと進路を保ったまま見回せます。右ボタン + WASDではカメラ基準で**横移動**または**旋回**モードで移動できます。
- 一定の加速と減速、行き過ぎのない正確な停止、上限付きの旋回速度、および静止状態からの即時旋回を備えます。
- `Stamina`を使ったダッシュ、段差から離れた直後のジャンプ猶予（コヨーテタイム / coyote time）とジャンプ入力の先行受付（ジャンプバッファ）を備えたジャンプ（物理ティックレートに依存しない跳躍高度）、および設定可能な`FallSettings`（重力倍率、終端速度、減速時間）を搭載しています。
- `LedgeGuard`：`max_drop`より深い段差の手前でキャラクターを停止させ、斜めに進入した場合は縁に沿って滑らせます。現在の制約状態とシグナルも取得できます。
- 高さ0.3 mまでの階段を地面から離れずに上り下りでき、45°までの斜面を歩けます。
- 任意の浮遊モード（`CharacterHover`）：モデルを地面の上に浮かせて階段を滑らかに越え、移動に合わせて揺れと傾きを付け、足音を抑え、緩やかな落下設定を適用します。
- `PatrolController`：レベル上の`Path3D`ルートを巡回し、周回の合間に待機し、行く手をふさぐキャラクターがいれば一時停止してその対象を公開し、状態変化や長時間ブロックのシグナルを発行します。
- 外部からの決定論的シミュレーション（`MANUAL`）、遅延シグナル付きのステート保存・復元・リプレイ、およびリプレイやマルチプレイヤー向けのネットワークレプリカ（`REPLICA`）スナップショット再生に対応しています。

**カメラ**

- 右ボタンで回転、マウスホイールでズームします。距離とピッチ角は連動カーブで制御され、近づくほど視線が滑らかに水平に近づくため前方の地面が見やすくなります。フレーミングプロファイルを使うと、この曲線を独自のカーブに置き換えられます。カーブは**Inspector**（インスペクター）内のエディターで調整でき、このエディターはエディターのカメラを経路に沿って動かして、前方の地面がどこまで視界に残るかを示します。
- ヨー角、ピッチ角、ズームの自動追従を任意で有効化できます。それぞれ独立したフレームレート非依存のスプリングで動作し、カメラへ向かう走行や急反転での不自然な挙動を防ぎます。
- 左ボタン長押し中にカメラが回転しても、非表示カーソルが同じ地面上の地点を追跡するため（`keep_aim_on_camera_turn`）、主人公はぐるぐる回らず真っすぐ進みます。
- `CameraArm`：背後の壁、山、屋根の手前で停止し、任意で遮蔽時に接近でき、近距離でキャラクターをフェードさせます（`get_fade()`）。`OrbitCameraRig`はマウスによるオービットの開始と終了を通知します（`rotating_changed`）。
- `OccludedSilhouette`：障害物の裏にいる主人公を、装備の輪郭線とリム付きの単一フラットシルエットとして描画します。

**レベル**

- `PlayableHero`とUIをレベルの外に残したまま、`LevelHost`がぼかした`LoadingScreen`（タイトル、進捗バー、操作ヒント）の背後でレベルを切り替えます。
- `LevelPortal`は確認プロンプト（デモの「E ○○へテレポート」パッド）と即時遷移の両方に対応しています。
- `PlayableHero`はキャラクター、入力、カメラリグ、アーム、カメラ、クリックマーカー、経路プレビューを1つの再利用可能なシーンにまとめ、`place_at()`と`teleport()`ヘルパーを提供します。

**エディター内**

- 各コンポーネントが自身の構成を検証し、未設定のノード参照、不正な親ノード、不足している**Input Map**（インプットマップ）アクションを**Scene**（シーン）ドックにリアルタイムの構成警告として表示します。
- エディタープレビューにより、カメラの開始視点、巡回キャラクターのモデルと名前、ポータル看板のタイトル、`StaticProp`のサイズを、`.tscn`ファイルへプレビュー状態を書き込まずに可視化できます。

**その他の同梱物**

- ゲーム内の**設定（F10）**ウィンドウ（操作、カメラ、キャラクター、インターフェース、表示、グラフィックス、映像、サウンド、任意のネットワーク、更新）を備え、`user://settings.cfg`へ保存し、インターフェース言語をリアルタイムに切り替えられます。
- アニメーション、VFX、オーディオ、UI向けのキャラクター状態取得機能：状態シグナル、歩数・足・歩行周期のクエリ、ローカル移動ベクトルと加速度ベクトル、旋回速度、地面の表面・法線・傾斜クエリ（`GroundSurface`）、およびデバッグパネル向けの`get_debug_facts()`（**設定（F10）→ インターフェース → キャラクターの状態とイベント**）。
- `.tres`リソースでレイアウトを定義し、**Inspector**（インスペクター）でプレビューできるデバッグパネル：フレームレート、キャラクターの状態、インタラクト可能オブジェクト、操作ヒント、ネットワークの各パネルを画面の隅に分けて配置し、サイズは画面のピクセル単位で決まります（**設定（F10）→ インターフェース → デバッグパネルのサイズ**）。
- `LevelPortal`の遷移で結ばれた3つのデモレベル（ナビゲーション、階段と斜面、巡回ルート、注目ポイント、クリックでインタラクトできるオブジェクトや近接優先度付きオブジェクト、DPI対応カスタムカーソル、遮蔽シルエット、切り替え可能な主人公の外見を実装）に加え、最大8人対応のネットワークデモ（`gdscript/network/net_launcher.tscn`）を収録しています。
- 移動、入力、アクション、状態観測、階段・斜面、カメラとアーム、外見、設定・ローカライズ（l10n）、デバッグパネル、レベル、巡回、インタラクト可能オブジェクト、カスタムカーソル、小道具、リプレイ、ネットワークを網羅するヘッドレステストスイートと、エディター側のチェックを備えています。

**含まれないもの：**ゲームパッド対応、ゲーム内のキー割り当て変更メニュー、骨格アニメーションです。入力バインドは**Project → Project Settings → Input Map**（プロジェクト → プロジェクト設定 → インプットマップ）で編集でき、UIは現在の割り当てを動的に読み込みます。キャラクターモデルは静的なプリミティブの組み合わせです。

## 全体の構成

```
マウス, WASD ──► PointClickMoveInput ──move_to(point)────► NavigationMover ──► GroundMotion
                                     ──steer(direction)──► (経路または          (加速、ブレーキ、
                                                            方向)               旋回：純粋な計算)
                                                                │ NavigationMoverDrive経由の速度
                                                                ▼
Shift, Space ──► CharacterActionInput ───────────────────► GroundCharacter
                                                           (CharacterBody3D: 重力、ジャンプ、ダッシュ、
                                                            move_and_slide、モデルの旋回)

マウス ──► OrbitCameraRig ──► CameraArm ──► Camera3D
```

- **ボディを動かすのは`GroundCharacter`だけです。**移動ソースは水平速度を返すだけで`move_and_slide()`を呼ばないため、重力、ジャンプ、崖での制限、将来のノックバックを1か所で管理できます。
- **`GroundMotion`はシーンノードを使わない純粋な計算**なので、単体でテストできます。
- **キャラクターはプレイヤー入力について何も知りません。**入力ノードは`player.tscn`ではなく`playable_hero.tscn`にあります。NPCを作る場合は、`Silhouette`と`Appearance`を除いた`player.tscn`をインスタンス化し、AIから`NavigationMover.move_to()`を呼び出します。
- **ヒーローはレベルの外側に配置されます。**`gdscript/main.tscn`では`Hero`が`LevelHost`の兄弟ノードとして置かれており、周囲のレベルだけが入れ替わります。
- **アドオンは`Settings`を読みません。**各ノードは自身のエクスポートプロパティのみを読み取り、`Settings`自動読み込みを使うのはデモの`settings_applier.gd`、`image_settings_applier.gd`、`demo_ui_root.gd`と設定ウィンドウだけです。

詳細：[アーキテクチャ](docs/ja/architecture.md)。

## プロジェクトへの組み込み

`addons/iso_orbit/`から必要なパッケージをプロジェクト内の同じパスにコピーします。11個の独立したパッケージは単独でも組み合わせても使えます。4個のアダプターは任意です。各アダプターを使う場合は、その`module.json`の`dependencies`にある両方のパッケージが必要です。たとえば地面をクリックしてキャラクターを移動させるには、`click_to_move`、`ground_character`、`adapter_click_to_move_to_ground_character`を導入します。

| アドオン | 提供内容 |
|---|---|
| `orbit_camera` | `OrbitCameraRig`と`CameraArm`。任意の`Node3D`ターゲットで動作 |
| `click_to_move` | `NavigationMover`、`GroundMotion`、`LocomotionSettings`、`PointClickMoveInput`、`ClickMarker`、`NavigationPathView`、`PatrolController` |
| `ground_character` | `GroundCharacter`、`CharacterDrive`、`GroundSurface`、`FallSettings`、`LedgeGuard`、`Stamina`、`CharacterActionInput`、`CharacterSounds`、`HandSway`、`CharacterHover`、`CharacterAppearance`、`CharacterMonitor`、`StaminaBar` |
| `occluded_silhouette` | 障害物の裏に描画するフラットシルエット＋装備輪郭＋リムシェーダーオーバーレイ |
| `points_of_interest` | `PointOfInterest`エリアと`DiscoveryToast`通知 |
| `interactables` | `Interactable`、`InteractablePointer`、`InteractableDebugView`：ホバー強調表示、壁の遮蔽、統一された射程／近接判定、優先度選択 |
| `cursors` | `CursorStyle`、`CursorBinding`、`CursorController`：`Input.CursorShape`に紐づけるDPI対応の静的・アニメーションハードウェアマウスカーソル |
| `ui_screens` | 一時停止可能なウィンドウスタック`UiRoot`、`FpsCounter`、`InputNames`、`ActionTexts` |
| `debug_panels` | `DebugPanel`とそのレイアウトリソース、`DebugPanelStyle`、`DebugPanelDock`：`.tres`ファイルでレイアウトを定義し、**Inspector**（インスペクター）でプレビューできる、ゲーム画面上のデバッグパネル |
| `levels` | `LevelHost`、`LevelSet`、`LevelPortal`、`SpawnPoint`、`LoadingScreen` |
| `network` | 権威サーバー／クライアント型ネットワーク（`ENetTransport`、`LoopbackNetwork`、予測、再接続、ワールド／スペーススキーマ、接続オーバーレイ） |
| `adapter_click_to_move_to_ground_character` | `NavigationMoverDrive`：`click_to_move`を`ground_character`へ接続 |
| `adapter_click_to_move_to_interactables` | `ClickToInteract`：遠距離からのクリックインタラクト用に`click_to_move`を`interactables`へ接続 |
| `adapter_ground_character_to_network` | `GroundCharacterNetCodec`と`GroundCharacterNetInput`：`ground_character`を`network`へ接続 |
| `adapter_levels_to_network` | `NetLevels`と`NetLevelLoad`：`levels`を`network`へ接続 |

最短で動作させるには、[デモのヒーローを移植](docs/ja/integration.md#デモのヒーローを自分のプロジェクトへ移植する)の手順に従い、最小テストレベルと確認チェックリストを実施してください。ヒーローはデモの設定ウィンドウやレベルシステムなしでも動作します。

独自のボディやAIで使う場合は、`NavigationMover.move_to(point)`または`steer(direction)`を呼び、物理ティックごとに1回`compute_velocity(delta)`を適用します。[独自のボディ](docs/ja/integration.md#独自のボディ)を参照してください。

プリセットの比較は[構成](docs/ja/configurations.md)、必要なアクション・物理レイヤー・任意のデモ依存関係は[プロジェクトのセットアップ](docs/ja/project-setup.md)を参照してください。

## ドキュメント

- **スタート：**[はじめに](docs/ja/getting-started.md) · [操作方法](docs/ja/controls.md) · [構成](docs/ja/configurations.md) · [設定](docs/ja/settings.md)
- **コード：**[アーキテクチャ](docs/ja/architecture.md) · [プロジェクトへの組み込み](docs/ja/integration.md) · [プロジェクトのセットアップ](docs/ja/project-setup.md) · [2.0.0への移行](docs/ja/migration-2.0.md)
- **システム：**[ロコモーション](docs/ja/systems/locomotion.md) · [カメラ](docs/ja/systems/camera.md) · [入力](docs/ja/systems/input.md) · [キャラクター](docs/ja/systems/characters.md) · [オーディオ](docs/ja/systems/audio.md) · [UI](docs/ja/systems/ui.md) · [ワールドとナビゲーション](docs/ja/systems/world-and-navigation.md) · [レベル](docs/ja/systems/levels.md)
- **保守：**[テスト](docs/ja/testing.md) · [既知の問題](docs/ja/known-issues.md) · [用語集](docs/ja/glossary.md) · [ロードマップ](docs/ja/roadmap.md)

## リポジトリの構成

| フォルダ | 内容 |
|---|---|
| `addons/iso_orbit/` | 独立した再利用可能アドオンと明示的な`adapter_*`パッケージ |
| `gdscript/` | アドオンを組み合わせたデモアプリ：`boot.tscn`、`main.tscn`、`playable_hero.tscn`、設定、HUD、NPC、インタラクティブな小道具、ネットワークデモ |
| `shared/` | GDScript版および将来のC#版サンプルで共有するデモコンテンツ：レベル（`shared/world/levels/`）、小道具（`shared/world/props/`）、キャラクター、装備、シェーダー、テクスチャ、オーディオ、UIテーマ（[shared/README.ja.md](shared/README.ja.md)を参照）。`WorldLighting`、`ShaderIncludes`自動読み込み、3つの小道具スクリプトもここにあります。レベルには`gdscript/npc/`のデモキャラクターと`gdscript/things/`のオブジェクトが配置されています |
| `l10n/` | インターフェース翻訳（gettext `.po`） |
| `tests/` | ヘッドレス検証スイート |
| `docs/` | 多言語ドキュメント |

## テスト

```bash
godot --headless --fixed-fps 60 --path . --script res://tests/run_checks.gd
```

`godot`はGodot 4.7.2 または 4.8の実行ファイルに置き換えてください（Windowsでは標準出力と終了コードを得るため`_console.exe`版を使います）。特定のスイートだけを実行するには、`--`の後に名前フィルターを指定します（例：`-- camera input`）。いずれかのチェックが失敗すると終了コード`1`で終了します。詳細：[テスト](docs/ja/testing.md)。

## ロードマップ

- `shared/world/levels/`のレベルを共有する`csharp/`のC#サンプル。
- `GroundCharacter`のシグナルとクエリから`AnimationTree`を駆動するリグ付き骨格アニメーション。

## ライセンス

MIT — [LICENSE](LICENSE)を参照してください。例外：`icon.svg`（Andrea CalabróによるGodotロゴ、CC BY 4.0）。

---

*このページは Iso & Orbit 2.0.1 に対応しています。*
