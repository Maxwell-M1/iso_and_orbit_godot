<!-- translation of docs/en/testing.md @ ee395e8dd748 -->
# テスト

[← ドキュメント目次](index.md)

> これは[英語の原文](../en/testing.md)の翻訳です。内容が異なる場合は、英語版が正しいものとします。

テストスイートは実際の入力イベントと物理演算を使ってデモをヘッドレスで実行し、実測値を許容誤差と照合します。

```bash
godot --headless --fixed-fps 60 --path . --script res://tests/run_checks.gd
```

`godot`はGodot 4.7.2の実行ファイルに置き換えてください。Windowsでは`_console.exe`版を使います。通常版はターミナルから切り離されるため、出力が表示されず、終了コードも得られません。新規クローン直後は、エディターまたは`godot --headless --path . --import`で先に一度プロジェクトをインポートしてください。

`PATH`へ追加せずにフルパスで実行ファイルを実行することもできます（PowerShellでは引用符で囲んだパスの前に`&`を付けます）：

```powershell
& 'C:\path\to\Godot_console.exe' --headless --fixed-fps 60 --path . --script res://tests/run_checks.gd
```

カメラや入力コードの編集中など特定のスイートだけを実行するには、`--`の後に名前の部分文字列を指定します：

```bash
godot --headless --fixed-fps 60 --path . --script res://tests/run_checks.gd -- camera input
```

いずれかのチェックが失敗するか、予期しないエンジン／スクリプトのエラーまたは警告が発生すると終了コード`1`で終了し、最後にスイートごとの合格・不合格数を出力します。

## アドオンパッケージ

完全な実行はパッケージチェックから始まります。パッケージチェックだけを実行するには`godot --headless --path . --script res://tests/run_checks.gd -- package`を使います。依存関係グラフのチェックは、すべての`module.json`（ID、種別、バージョン、依存関係：循環がないこと、未使用のエントリがないこと、アダプターは名前に含まれる2つの独立アドオンだけに依存すること）を、アドオンファイル内の型付き参照およびリテラルの`res://`と`uid://`パスと照合します。続いて各アドオンを、宣言された依存関係だけを持つ新しいプロジェクトへコピーしてインポートし、その中のすべての`.gd`、`.tscn`、`.tres`ファイルが読み込めることを確認します（抽象でないスクリプトとシーンはインスタンス化できる必要があります）。各アダプターの2つのアドオンも、そのアダプターなしで一緒に読み込まれます。デモ自体もネットワーク機能なしで検証されます。`network`アドオン、それに依存するアドオン、`gdscript/network/`、およびネットワークチェックを除いたプロジェクトのコピーをインポートし、その中のすべての`.gd`、`.tscn`、`.tres`ファイルが読み込めること、起動シーンがネットワークなしでゲームを開始すること、設定ウィンドウが**ネットワーク**タブを隠すことを確認します。否定対照によって、チェックが未宣言の参照、欠落リソース、およびデモ内に残ったネットワークアドオンへの参照を検出できることを確認します。隔離されたプロジェクトとそのログは`.godot/package-checks/`配下に書き出され、合格した実行では削除されます。

パッケージとレベル読み込みのチェックは、チェックを実行している実行ファイルでGodotの子プロセスを起動します。別のランチャー経由で実行するには、テストプロセスの`ISO_ORBIT_TEST_GODOT_COMMAND`に、実行ファイルとその前置引数を並べたJSON配列を設定します。ランナーはGodotの引数をその後ろに付け加えます。ランチャーはGodotの終了コードをそのまま返し、出力とログファイルを保持する必要があります。

生成されたシーンと設定フィクスチャは、`.godot/check-fixtures/`配下にあるテストプロセスごとの専用ディレクトリに書き出されます。

## スイート

各スイートは`tests/run_checks.gd`で宣言された順に1つのメインシーンを共有して実行されます。作業中はフィルターで絞って回し、システム横断の変更を統合する前に全スイートを実行してください。

| スイート | 主な検証対象 |
|---|---|
| `movement_checks.gd` | 加速、ブレーキ、目標再設定、旋回、到達可能／不能な目的地、障害物回避ルート、スロープ、崖、`NavigationMover.get_distance_left()`（`move_to()`の直後は新しい目的地までの直線距離を返し、古い経路の残りを返さないこと） |
| `world_checks.gd` | デモ地形のナビゲーション、`PointOfInterest`エリア（`own_world_only`によるマルチワールド隔離を含む）、名所NPCの衝突、主人公の外見展示列 |
| `hero_look_checks.gd` | 10種類の主人公の外見の切り替え、装備配置、`OccludedSilhouette`、`HandSway` |
| `character_actions_checks.gd` | ダッシュと疲労、`HOLD`／`TOGGLE`入力、キー変更と修飾キー解放、ジャンプ入力の先行受付（ジャンプバッファ）、段差から離れた直後のジャンプ猶予（コヨーテタイム / coyote time）、落下設定の上書き、キャラクターシグナル、`CharacterSounds` |
| `character_state_checks.gd` | 構成警告、状態・アニメーションクエリ、`GroundSurface`と`get_ground_normal()`／`get_ground_angle()`、`LedgeGuard.constraining_changed`／`is_constraining()`、階段・斜面、テレポート、`CharacterHover`、補間、`Engine.time_scale = 0`、`CharacterMonitor`（実行時の`character`切り替えを含む） |
| `replay_checks.gd` | 外部からの決定論的`MANUAL`シミュレーション、コマンド記録・リプレイ、0.1 mm以内のスナップショット保存・復元、床接触ペアの整合、復元された状態とリプレイされたティックの後の`LedgeGuard`（復元時はシグナルなし、その後は最後に通知された内容からの変化だけ）、`CharacterHover`ティックコンポーネント、バイナリシリアライズ（`FULL`／`OWNER`／`VISIBLE`、破損バッファ拒否）、`REPLICA`スナップショット再生（地面傾斜クエリを含む）、およびキャラクターの配下に置いた`CharacterMonitor`が1回だけ接続すること |
| `drive_checks.gd` | 独自の`CharacterDrive`実装、ダッシュ／ブレンドのスケーリング、テレポートリセット、リークのない移動ソース状態解放、`NavigationMoverDrive`の警告、旧`GroundCharacter.mover`移行診断 |
| `input_checks.gd` | 左ボタンクリックと左ボタン長押し、左ボタン／右ボタンの押下順、`STEER`と`FOLLOW_POINT`モード、`hold_ended`／`is_holding()`（2つのティックの間に解除と新しい押下が来た場合も含む）、長押しの種類ごとの`get_hold_steer()`／`hold_steer_changed`、右ボタン + WASDのキーモード、カーソル捕捉・非表示、`cancel()`、傾斜追従`ClickMarker`、不足している**Input Map**（インプットマップ）アクション |
| `camera_checks.gd` | 右ボタン回転（`rotating_changed`）、マウスホイールズーム、複数フレームレート／物理ティックレートでの追従、急旋回およびカメラ方向走行のガード、手動回転後の待機、追従を中断しない左ボタンクリック、ピッチ角／ズーム／高さ調整、フレーミングプロファイル（リグの設定と一致するカーブ、任意のカーブ定義域、プレイ中の解除、保存された空のカーブ）、`snap()` |
| `camera_arm_checks.gd` | 壁・障害物からの離隔、衝突マスク、`ignored_groups`、任意の遮蔽時接近、`get_fade()`、実行時の`fade_target`透過解除（フェード中に`fade_target`を切り替えると、新しいターゲットは即座に透過し、古いターゲットは不透明に戻る） |
| `settings_window_checks.gd` | 一時停止／フォーカスのライフサイクル、全設定タブ、`SettingsApplier`のプロパティ反映、カメラプロファイルの一覧（なくなったプロファイルを含む）、依存コントロールのロック、UIスケール、**すべてリセット**、閉じたときの保存 |
| `image_settings_checks.gd` | クラシック（1.3.0）と現在の設定プリセット、環境リソースの個別複製、一時停止中の手動調整、ロックされたコントロール、タブ／スクロール位置の記憶、リセット、永続化、不正値処理、レベル移動 |
| `graphics_settings_checks.gd` | プロジェクト／ビューポート基準のデフォルト値、全ビューポート／RenderingServer／太陽コントロール、FSR／TAA／スーパーサンプリングのロック、影のカスケードブレンドとフェード開始、リセット、レベル移動 |
| `localization_checks.gd` | 全`.po`ファイルの翻訳網羅率、`{action}`トークンの保持、リアルタイム言語切り替え、全12アクションのキー変更後フォーマット、開いているツールチップ／ウィンドウ／ローディングヒント、ネットワークUIカタログ |
| `debug_panels_checks.gd` | データ内のパス、書式、単位、判定による色、どのインターフェース言語でもパネルのサイズを保つ固定幅の表示枠、表示中に限った読み取りと変化時に限った描画、どのUIスケールでも画面のピクセル単位で決まる文字サイズと全パネル共通の1つのサイズ設定、エンジンの値、共有のトグルアクション、レイアウトの警告、グラフ・テーブル・ログ末尾、レイアウトのプレビュー、ドック、パッケージのスクリプト間に循環がないこと |
| `updates_checks.gd` | GitHubとGodot Asset Storeのモックに対するセマンティックバージョン比較、エラー処理、**更新**タブのバッジ、オプトイン起動チェック（オフライン実行、ネットワーク通信なし） |
| `level_checks.gd` | `SpawnPoint`検索と複数ボディ向け`find_free_place()`予約、アクションプロンプト、パッドでの移動前にヒーローが消える演出と、移動が失敗したとき、または誰も応答しないときに元の姿へ戻ること、取り消されたレベル切り替えでUI、操作、アクションプロンプトが戻ること、`LoadingScreen`の進捗と一時停止所有権、スレッド切り替え、ヒーロー状態の保持、失敗時の復旧、保持・キャンセルされた遷移、`LevelSet`マルチワールド隔離、`let_input_through()` |
| `level_load_leak_checks.gd` | 隔離されたGodot子プロセス（`tests/level_load_probe.gd`）を起動して`LevelSet`と`LevelHost`で各デモレベルを読み込み、終了エラー・警告・シェーダーincludeリークを検出（[既知の問題](known-issues.md#プロジェクトファイル)） |
| `things_checks.gd` | レバーとかがり火（E、修飾キー、左ボタンクリック、操作距離、`user_group`、レプリカ直接状態）、その固体ボディ（インスタンスごとに移動・サイズ変更でき、手動移動をふさぐ）、8方向からレバーに近づいたときに振動せず台座の外側で止まること、カプセルが通れる余裕を残すナビゲーション経路、かがり火の周りと、レバーの周りを東から西へ、およびもう一方の対角線に沿って回る作成済みルート、レバー＋ポータルの優先度付きアクションプロンプト、孤島を周回する帆船（模様が船と一緒に動く） |
| `cursors_checks.gd` | `CursorStyle`のベイク（16–256 pxへのクランプ、`AtlasTexture`切り出し、可逆圧縮のカーソル画像のピクセルがそのまま保たれること、ホットスポット拡縮）、表示倍率（Windowsでは画面のDPI、macOSでは論理ポイント）とその変化、別の親ノードへ移動したコントローラー、`CursorController`の静的／アニメーション更新、`fps`／`loop`、形状切り替えリセット、重複形状の扱い、構成警告 |
| `interactables_checks.gd` | `Interactable`の条件判定／拒否理由、非破壊の`material_overlay`復元、動的メッシュ検出、`InteractablePointer`の優先度／遮蔽／抑制／静止カーソル更新、`ClickToInteract`の即時／遠距離／追尾／キャンセル／到達性、インタラクションモードと近くの強調表示、パッドを通ったインタラクション広場への移動と帰還、その全8展示ステーション、別の親ノードへ移動したノード、デバッグパネルの設定、空ワールドの`InteractableDebugView`、および130シードのランダム不変条件 |
| `patrol_checks.gd` | 騎士とレンジャーの巡回、カーブの**Bake Interval**サンプリング、ウェイポイント／周回待機、前方ブロッカー検出（`state_changed`、`get_blocker()`、`blocked_long_enough`）、`PatrolActor`のブロッカー注視旋回、話しかけるためのプロンプトが現れたり消えたりしても段を保つ騎士のセリフ、スクリプト提供ルート、参照欠落警告 |
| `editor_authoring_checks.gd` | 共有／差し替えられた`LocomotionSettings`、`SettingsApplier.use_saved_settings`、`initial_level`、構成警告、`StaticProp`の全体サイズ変更／マテリアル／アニメーションアンカー、カメラ追従角度トグル、フレーミングエディター（ビューのジオメトリ、ドラッグ、ポイントの追加と削除、元に戻すためのデータ、プレビュースライダー） |
| `resource_checks.gd` | `shared/`が[shared/README.ja.md](../../shared/README.ja.md)に適合していること：テスト以外の何からも使われないアセットがないこと、オーバーライドに隠されたメッシュマテリアルがないこと、`.glb` モデルに画像がないこと、インポートしたモデルの内部に編集がないこと、ワールド用モデルの名前付きマテリアルがインポート時に対応する `.tres` ファイルに紐付けられていること、モデルのインポート設定を含む参照が`levels/` → `props/` → `materials/` → `textures/`および`shaders/`の方向だけであること、[既知の問題](known-issues.md#プロジェクトファイル)で挙げたもの以外に`shared/`から`gdscript/`への参照がないこと、`.webp`テクスチャが2のべき乗の寸法でサイズ上限内にあり、VRAM圧縮、ミップマップ、正しい法線マップのインポートを使っていること、`shared/world/materials/`の`.tres`ファイルが30個以下であること。プロジェクト全体で、シーンとリソースが既知のメタデータキーだけを持つこと |

これらのスイートに含まれる回帰チェックでは、`StaticProp`の`dimensions`から独立した単体プレハブのインタラクションエリア、ホスト終了時のナビゲーションコールバック即時切断、遷移途中のキャンセルと保持ホストの再利用、読み込み途中で解放されたレベルホストやレベルセットがローダーから読み込みを引き取ること、ポータルのホスト間移動、マップ変更後のツリー外`NavigationMover`再構築、回転・オフセット済みスポーン予約（明示的に指定した将来の基底の場合も含む）、リプレイとシリアライズをまたぐ同優先度落下上書きの順序、追加されたフレームのうちに削除されたインタラクト可能オブジェクト、およびツリー外`UiRoot`の一時停止・フォーカスクリーンアップも検証しています。

入力／カメラ構成をテストするときは、まず`-- movement character_actions input camera settings_window`から始めてください（`camera`は`camera_checks`と`camera_arm_checks`の両方に一致します）。このリポジトリのテストに合格しても別プロジェクトへの移植自体は保証されないため、移植先プロジェクトでも必ず[移植確認手順](integration.md#デモのヒーローを自分のプロジェクトへ移植する)を実行してください。

## 物理ティックレートと任意スイート

`movement`、`character_actions`、`character_state`、`replay`、`drive`の各スイートは、Jolt Physicsの毎秒25物理ティック／60フレームおよび60／240に加え、`GodotPhysics3D`の60／60でも合格します。すべてのチェックは`Engine.physics_ticks_per_second`からティック時間を算出し、フェード待機にもゲーム時間を使います。

別の物理構成をテストするには、まずGodotエディターを閉じ、プロジェクトルートに一時的な`override.cfg`を作成します：

```ini
[physics]
common/physics_ticks_per_second=25
```

`--fixed-fps 60 -- movement character_actions character_state replay drive`で実行してください（60／240なら`60`と`--fixed-fps 240`、`GodotPhysics3D`なら`[physics]`下に`3d/physics_engine="GodotPhysics3D"`を追加して`--fixed-fps 60`）。エディター起動時の設定を変えないよう、エディターを再び開く前に`override.cfg`を削除してください。

`replay`、`net_character`、`net_prediction`、`net_choice`、`net_command`は、Joltと`GodotPhysics3D`の両方で60／60、25／60、60／240、さらに60／20（`--fixed-fps 20`、1フレームあたり3ティック実行）でも合格します。

任意パッケージのスイートは`tests/run_checks.gd`の`OPTIONAL_SUITES`に登録されており、ファイルが存在する場合に自動実行されます（任意アドオンを省くと対応スイートだけがスキップされます）：

| スイート | 主な検証対象 |
|---|---|
| `net_transport_checks.gd` | `LoopbackNetwork`の遅延、パケット損失、ジッター、重複、バースト、通信途絶（シード固定で再現可能）、3ウェイハンドシェイク、ハーフオープン回収、満員プール拒否、切断コード、無通知リセット、サイズ上限 |
| `net_session_checks.gd` | パケット検証、一意な名前、参加／満員／バージョン不一致／退出／停止、20種類の悪回線シードでの片方向通信と再接続競合、片方向のまま続く通信でのカウントダウン、スロットを即座に終わらせるクライアントのプロトコルエラー、再接続がhelloを送るまさにそのティックでの退出、新しい起動がスロットを引き継いだ後の以前の起動の拒否、`NetReturnFile`によるクラッシュ復帰（サーバーに届かなかった復帰ではファイルが残る）、ティックの途中で自身のシグナルによってツリーから外されたセッション、プレイヤー一覧の正確性、ホスト／シングルプレイヤーの一時停止協調、およびデバッグ情報とログ（毎秒レート、パケット番号からの損失、累計、JSON対応の値、128行ログ） |
| `net_enet_checks.gd` | `127.0.0.1`上の実`ENetTransport`：参加、拒否、ネットワークレプリカ、40体の移動オブジェクト、乗物／乗客の同乗、所有者対観察者の同期、ティック単位の入力ストリーム、順序付きコマンド、DTLS暗号化（検証、検証済み／未検証クライアント、最大1200バイトのペイロード、不一致拒否、クラッシュ復帰） |
| `net_world_checks.gd` | サーバー`NetWorld`：カタログ検証とスキーマハッシュ、ツリー追加前のTransform／パラメーター、バッチスポーン、入れ子デスポーン、所有者／エポック、再入通知、手動解放、スペースライフサイクル、可視性、`NetOperation`の完了・キャンセル |
| `net_world_random_checks.gd` | 50種類のシード×240ティックのファズシナリオで参加／切断、ランダム変更、手動ノード解放、サーバー再起動をテストし、ツリーと登録簿の一致および厳密なスポーン／デスポーン通知順を検証 |
| `net_stream_checks.gd` | 全プロパティ型、量子化、角度／周期のラップ、破損データ拒否、RTT／表示ティック、信頼デルタ、短寿命オブジェクト、消えたオブジェクトの情報を何も残さないプレイヤーの視界、ネットワークレプリカ、補間／テレポートスナップ、シーンファイル差分同期、所有者移譲、インタレスト帯域予算、キャリア、カスタムコーデック、ヒーロー引き継ぎ、同一性ダイジェスト |
| `net_stream_random_checks.gd` | 遅延、ジッター、損失、重複、途絶、クライアントクラッシュ／再接続、厳しい帯域制限、高速クライアントクロック条件下での50シード×600ティック×4クライアントのファズテストで、レプリカ整合、同一性ダイジェスト、コマンド到達、クライアント予測を検証 |
| `net_command_checks.gd` | 共有コマンドテーブル検証、損失回線上の順序付き実行、旧エポック／所有権／フラッド拒否、ネットワーク追いつき、高速クロック入力の帯域抑制 |
| `net_character_checks.gd` | 隔離されたサーバー／クライアントワールド間での`adapter_ground_character_to_network`：NPC巡回の同期（歩数、ジャンプ、着地、状態）、プレイヤー移動＋スタミナ同期、入力途絶／タイムアウト、不正入力フレーム、バースト上限、ヒーロー引き継ぎ・待機 |
| `net_prediction_checks.gd` | 同一プロセス内のループバックネットワーク（in-process loopback）および実ENet上でのクライアント側ヒーロー予測：ジッター／損失下での補正ゼロ走行、サーバー専用障害物の視覚補間付き補正、補正途中の操舵／ジャンプ／浮遊上昇リプレイ、動くリフト、パケット途絶、無音テレポート、静止ヒーロー引き継ぎ |
| `net_choice_checks.gd` | 同期されるプレイヤー設定（`jump_height`、外見、浮遊など）：サーバー検証、ロールバックリプレイを伴うポリシー拒否、補正途中の切り替え、所有者専用フィールド、引き継ぎヒーローのデフォルト、共有リソースの隔離 |
| `net_levels_checks.gd` | `adapter_levels_to_network`：`LevelSet`スペース、共有読み込み、空き位置配置を伴う複数人ポータル移動、一時停止なしのクライアント`LevelHost`保留遷移、タイムアウト／不一致切断、`NetConnectionOverlay`の入力透過 |
| `net_travel_checks.gd` | `DemoTravelPolicy`の単独・グループポータル移動、不正ポータル拒否、そのプレイヤーのゲームだけに送られる`STAYS_ON_LEVEL`（拒否、同じレベル内の移動、読み込めないレベル）、`uid://`パス、空レベルの片付け、ENet往復移動、`DemoLostBadges`の切断バッジ |
| `net_travel_random_checks.gd` | 30シードの悪回線移動ファズシナリオで、ツリーと登録簿の一致、移動をまたぐ所有者専用アイテム保持、最終的なレベル・レプリカ収束を検証 |
| `net_overlay_checks.gd` | `NetConnectionOverlay`の状態（接続中、接続済み、RTT予備を含む切断カウントダウン、終了理由）、一時停止中の**退出**ボタンクリック（Space（スペース）／Enterは無視）、**OK**による再開 |
| `net_demo_objects_checks.gd` | `DemoNetGame`と`DemoUsePolicy`：バージョン検証、サーバー検証済みレバー／かがり火同期（近接およびクライアントの遠距離クリックインタラクト）、巡回レプリカのブロッカー注視（`look_offset`）同期、周回する帆船レプリカ、主人公の外見・選択同期 |
| `net_demo_checks.gd` | ENetとメモリトランスポート上の`DemoNetServer`、`DemoNetClient`、`DemoNetLauncher`、`DemoNetHost`、`DemoNetTls`、`DemoBoot`エンドツーエンド検証：2人参加／光の柱、Tab観戦（`CameraArm.fade_target`、`CharacterMonitor.character`、`DemoLostBadges`フェードの同期。拒否されたパッドでヒーローが戻っても観戦中は操作が無効のままであること。観戦中のプレイヤーが、このゲームでまだ読み込み中のレベルへ移るとカメラが戻ること）、レバー／ポータル移動（先にヒーローが消え、サーバーが拒否した移動では元に戻る）、切断・再接続オーバーレイ、任意のDTLS初回プロンプト／エラー回復／暗号化参加、シングルプレイヤーホストの一時停止、F3のネットワークデバッグパネル、非ネットワーク起動フォールバック |

## テストの振る舞い

- テストはデフォルト設定で実行され、`user://settings.cfg`を上書きしません。設定テストは`.godot/`内に独自のファイルを書き、移動ソース移行チェックの`drive-old-hero.tscn`のような生成フィクスチャは、`.godot/check-fixtures/`配下にある現在のプロセス用ディレクトリに書き出されます。
- 巡回NPCは、無関係なルートへ干渉しないよう`patrol_checks.gd`以外の全スイートで一時停止されます。
- 走行、方向転換、ジャンプ、障害物の回避のテストには広い空間が必要です。`_strip()` が初めて呼び出されると、`check_suite.gd` はレベルから離れた場所に専用のナビゲーションメッシュを持つ平らな床を作ります。これにより、レベル内の配置が測定に影響しません。この場所にレベルのオブジェクトがあると、テストは失敗し、そのパスを表示します。テストスイートが終了すると床を取り除きます。
- すべてのチェックは自身の変更を元に戻して`Engine.time_scale = 1.0`を復元するため、全実行でも単独実行でも合格します。
- `OS.add_logger()`フックにより、`expect_error()`／`take_expected_errors()`で明示的に囲まれていない予期しないエンジン／スクリプトのエラーや警告はすべてテスト失敗として計上されます。
- アサーションが失敗すると、スイートはチェックごとに1回、ツリー内のすべてのネットワークセッションのデバッグ情報（JSON形式の`NetSession.get_debug_facts()`）とプロトコルログ（`get_debug_log()`）を出力します。ランダムネットワークスイートは最初の問題とあわせてこれらを出力します。
- `--fixed-fps`下では、Joltのジョブキュー警告を防ぐため`_physics_process()`で毎ティック1つのワーカープールタスクを消化します（[既知の問題：テスト](known-issues.md#テスト)を参照）。
- 実時間600秒のウォッチドッグが、高速化された`--fixed-fps`のゲーム時間による誤検知を起こさずにハングしたスイートを失敗させます。
- 終了前にランナーはメインシーンを解放して0.1秒待ち、オーディオサーバーが、リークした`AudioStreamPlayback`オブジェクトを報告することなく実時間の再生を解放できるようにします。
- ヘッドレスウィンドウではOSカーソルの移動や`Input.mouse_mode`の変更ができないため、カーソル非表示チェックは`PointClickMoveInput.is_cursor_hidden()`を参照します。
- 上限値は可能な限りコンポーネントの設定から算出されるため、`LocomotionSettings`を調整しただけでテストが壊れることはありません。

## エディターでのチェック

エディターの`@tool`挙動はヘッドレスで実行できないため、Godotエディター内でテストします：

1. エディターで`tests/editor_tool_checks.tscn`を開きます。
2. **Scene**（シーン）ドックでシーンルートを選択し、**Inspector**（インスペクター）の**Run Checks**をクリックします。
3. **Inspector**（インスペクター）の**Status**と**Results**（どちらもシーンには保存されません）、**Output**（出力）のサマリー行、または`.godot/editor_tool_checks/results.json`を確認します。

これらのチェックは、リアルタイムの構成警告更新、`OrbitCameraRig`／`StaticProp`／`PatrolActor`／`LevelPortal`の非破壊プレビュー、継承した小道具の更新、エディター内でのプロジェクト**Input Map**（インプットマップ）検証、および非`@tool`の`CameraArm`サブクラスプレビューを検証します。一時シーンはすべて`.godot/editor_tool_checks/`内に作られます（実行ごとにクリア）。

## チェックの書き方

既存スイートに`_check_…`メソッドを追加して`_checks()`へ登録するか、`check_suite.gd`を継承する新しい`tests/<topic>_checks.gd`を作成して`tests/run_checks.gd`の`SUITES`（任意アドオン用は`OPTIONAL_SUITES`）に登録します。`check_suite.gd`の共通ヘルパー：

| ヘルパー | 役割 |
|---|---|
| `_teleport(position)` | ヒーローをテレポートし、動きを止めて数ティック安定させる |
| `_run_until_arrived(target, max_time)` | `move_to(target)`を指示し、所要時間、速度、距離、停止ティック数を記録する |
| `_check_route(title, from, to, max_time)` | 引っかかりなく時間内に到着することと、到達可能な目標での正確な床の高さを検証する |
| `_ticks(count)`、`_frames(count)`、`_wait_until(condition, max_ticks)` | 決定論的な物理ティック／フレーム待機 |
| `_send_key()`、`_send_button()`、`_send_motion()` | 実際のGodot入力イベントを注入する |
| `_expect(condition, what)` | 1件の合否アサーションを記録して出力する |
| `_error_count()` | 予期しないエンジン／スクリプトのエラーと警告の現在数 |
| `_tree.call(&"expect_error", substring)`、`_tree.call(&"take_expected_errors")` | 期待されるエラーログを許可リストへ入れ、発生を検証するランナーメソッド |
| `_tree.call(&"get_errors_since", count)` | `count`以降に記録された予期しないエラーメッセージを返すランナーメソッド |
| `_find_non_finite(found)` | メインシーンの3Dノードから`INF`／`NAN`のTransformを走査する |
| `_same_values(a, b)` | 2つの配列が要素ごとに同じ値を持つかどうか。配列同士の`==`と異なり、`NAN`は`NAN`と一致しない |
| `_median()`、`_min()`、`_max()`、`_first_time_at_most()` | サンプリングした計測値の集計統計 |

テストスクリプト内で`Settings`自動読み込みに依存するクラスを静的型として参照しないでください。テストは自動読み込みグローバルが存在する前にコンパイルされます。代わりに`_tree.root.get_node(^"Settings")`でノードを取得し、型なしアクセスを使ってください。

---

*このページは Iso & Orbit 2.0.0 に対応しています。*
