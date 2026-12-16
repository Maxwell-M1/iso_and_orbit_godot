<!-- translation of docs/en/systems/levels.md @ 5a756bc46d0e -->
# レベル

[← ドキュメント目次](../index.md)

> これは[英語の原文](../../en/systems/levels.md)の翻訳です。内容が異なる場合は、英語版が正しいものとします。

レベルの管理と切り替えの仕組み：`LevelHost`と`LoadingScreen`、`LevelPortal`と`SpawnPoint`、マルチレベルサーバー向けの`LevelSet`、`PlayableHero`、およびデモの3つのレベルについて解説します。再利用可能なパッケージは`addons/iso_orbit/levels/`にあり、`PlayableHero`、`ActionPrompt`、およびゲームシェル（`gdscript/main.tscn`）はアドオンを組み合わせて作られたデモ側ファイルです。

## ゲーム全体のシーン

`gdscript/main.tscn`はレベル切り替えをまたいで読み込み続けられる永続シーンです。アクティブなレベルは`LevelHost`配下に配置され、ヒーローとUIは`LevelHost`の兄弟ノードとして残るため、それらの周囲でレベルだけが差し替わります。

| ノード | クラス | 役割 |
|---|---|---|
| `Levels` | `LevelHost` | アクティブなレベルを保持し、切り替えを実行する（`initial_level`が開始レベルを指定） |
| `Levels/World` | — | エディターでインスタンス化された開始レベル（`shared/world/levels/world/world.tscn`） |
| `Hero` | `PlayableHero` | 入力、カメラ、クリックマーカー、経路プレビューを備えたプレイヤーキャラクター |
| `Hud/ActionPrompt` | `ActionPrompt` | テレポートパッドと使用可能オブジェクト共用のアクションプロンプト |
| `Hud/Subtitles` | `SubtitleDisplay` | 時間表示のキャラクターセリフ字幕 |
| `LoadingScreen` | `LoadingScreen` | レベル読み込み中に表示される全画面トランジションオーバーレイ |

`gdscript/main.gd`がこれらを連携させます。

| シグナル | シェルの動作 |
|---|---|
| `LevelHost.portal_entered(portal)` | `portal`のアクションプロンプトを表示する（`auto_travel`が`true`でない限り）。複数の候補が重なっているときは最も高い`priority`、次いで水平距離が最も近いものを選ぶ |
| `LevelHost.portal_exited(portal)` | そのプロンプトを隠す。ヒーローが別のポータルや`Interactable`内にまだ立っていればそのプロンプトを復元 |
| `ActionPrompt.confirmed(source)` | ヒーローが引き続き`source`とやり取り可能か検証し、`portal.travel()`を呼ぶか`Interactable`を起動する |
| `LevelHost.level_change_started` | アクションプロンプト、字幕、HUDを隠し、ヒーローの操作を無効化 |
| `LevelHost.level_loaded(level, spawn)` | 以前発見済みの`PointOfInterest`状態を復元し、レベルのキャラクターのセリフを`SubtitleDisplay`へ接続し、カメラを背後に向けた状態でヒーローを`spawn`へ配置し、ローディング画面の背後でHUD表示を復元 |
| `LevelHost.level_change_finished` | ヒーローの操作を再び有効化 |
| `LevelHost.level_change_failed` | HUDを復元し、ヒーローの操作を再び有効化し、そのまま残ったレベル上で有効なポータルプロンプトを復元 |

起動時、シェルはカメラの初期`OrbitCameraRig.start_yaw`を保ったまま、開始レベルの`default`スポーン地点へヒーローを配置します。ポータル経由で到着した場合は、スポーン地点の−Z方向の背後にカメラを合わせます。発見済みの場所はセッション中、レベルパスとノードパスで記録されます。レベルを再読み込みする際は`PointOfInterest.mark_discovered()`でマークして二重通知を防ぎます（セーブシステムも同じリストを保存できます）。

`Hero`インスタンスはレベル切り替えをまたいで維持され、スタミナ、選択中の外見、浮遊状態を保ちます。テレポート時にはアクティブな移動がクリアされてカメラ追従がリセットされ、保存済みの設定は`Settings`自動読み込みに残ります。

ポータルと近接追跡する`Interactable`ノード（`addons/iso_orbit/interactables/`）は、シェル内で1つのアクティブなプロンプトを共有します。複数の候補が重なっているときは、シェルがまず最も高い`priority`、次に水平距離が最も近い候補（ヒステリシスとわずかな向きのタイブレーク付き）を選び、ヒーローの移動に合わせてリアルタイムに更新し、選択中のオブジェクトを任意で強調表示します。Eの1回押しまたはプロンプトの左ボタンクリックで確定されるのはアクティブな候補だけです。レベル切り替え時にプロンプトは隠れ、遷移成功でリストがクリアされ、遷移失敗時は現在のレベル上の有効なプロンプトが復元されます。

## レベル切り替えの流れ

プレイヤーがテレポートパッドの上に立ってEを押すかアクションプロンプトを左ボタンでクリックすると、次の順序で処理が進みます。

1. `portal.travel()`が遷移を要求します。`LevelHost`は遷移先シーンパスを検証し、バックグラウンドスレッド読み込みをキューに入れて即座に戻ります。遷移は遅延実行（ノードをツリーから外せない物理コールバックの外側）で`level_change_started`を発火して開始します。
2. すでに一時停止中でなく、かつ`pause_game`が`false`でない限り、ホストはシーンツリーを一時停止します（カメラのカーソル捕捉が解除され、非表示カーソルも復元されます）。
3. `LoadingScreen`は（HUDが隠れた後の）次の描画フレームをキャプチャしてぼかし・暗転をかけ、0.35秒かけてフェードインしつつ6%だけ緩やかにズームインし、行き先タイトルと操作ヒントを表示してプログレスバーを進め始めます。
4. `ResourceLoader.load_threaded_request()`がバックグラウンドでレベルを読み込み（進捗0–85%）、インスタンス化して（90%）`level_built(level)`を発火します。保留遷移（`held = true`）はここで`release_change()`が呼ばれるまで待機します。
5. `level_leaving(old_level)`が発火して旧レベルのポータル接続が外れてツリーから外されて解放され、新レベルがツリーに入ってポータルが接続され、シェルがヒーローを配置できるよう`level_loaded(new_level, spawn)`が発火します。読み込み中に外部から一時停止が解除されていた場合、ホストは切り替えのために再度一時停止します。
6. 一時停止のまま、ホストは新レベル内のすべての`NavigationRegion3D`が`NavigationServer3D`へ登録されるまで最大`navigation_timeout`（実時間）待機します（95%）。ナビゲーションサーバーは一時停止中も同期するため、最初のアクティブフレームから経路が利用できます。
7. ホストは自身の一時停止を解除し、シェーダーのコンパイルとヒーローの接地安定のためにローディング画面の背後で`warmup_frames`フレーム描画します。
8. 開始から`min_loading_time`が経過するとバーが100%に達し、ローディング画面がフェードアウトして`level_change_finished(level)`が発火します。

`LevelHost`はこのステートマシンをコルーチンを使わず`SceneTree.process_frame`上で進めるため、ツリーを一時停止しても自身の遷移ステップが止まることはありません。

`LevelHost`のプロパティ：

| プロパティ | デフォルト | 意味 |
|---|---|---|
| `initial_level` | —（デモでは`World`） | 起動時にアクティブな子レベル（未設定なら最初の`Node3D`子ノード。複数の3D子ノードがあるのに未設定だと**Scene**（シーン）ドックに設定警告を表示） |
| `loading_screen` | —（デモでは`LoadingScreen`） | 任意の`LoadingScreen`オーバーレイ。空なら画面切り替えがそのまま見える |
| `min_loading_time` | 0.6秒 | ローディング画面を表示し続ける実時間の最小時間（高速ロード時のちらつきを防ぐ） |
| `warmup_frames` | `3` | シェーダーのコンパイルと物理安定のため一時停止解除後にローディング画面の背後で描画するフレーム数 |
| `navigation_timeout` | 2秒 | 新しいすべてのナビゲーションリージョンの同期を待つ最大実時間（`0`で待機を省略） |
| `pause_game` | `true` | 遷移中にシーンツリーを一時停止する。ティックを止められないマルチプレイヤークライアントでは`false`にする |
| `portals_change_level` | `true` | ポータルが`travel_requested`を発火したときに自動で`change_level()`を呼ぶ。ゲームコードで`portal_travel_requested`を処理する場合は`false`にする |

`LevelHost`のシグナルとメソッド：

| メンバー | 意味 |
|---|---|
| `level_change_started(path)` | 遷移開始。前のレベルはまだアクティブ |
| `level_built(level)` | 新レベルをツリー外でインスタンス化完了。保留遷移は`release_change()`までここで待機 |
| `level_leaving(level)` | 前のレベルがツリーから外れ、フレーム末尾で解放される |
| `level_loaded(level, spawn)` | 新レベルがツリーに入った。ローディング画面が覆っている間にキャラクターを`spawn`へ移動する |
| `level_change_finished(level)` | 遷移が完了し、ローディング画面がフェードアウトした |
| `level_change_failed(path, error)` | 遷移失敗（読み込みエラーで`ERR_CANT_OPEN`、ルートが`Node3D`でないと`ERR_INVALID_DATA`）。現在のレベルがそのまま残る。`level_change_finished`の代わりに発火 |
| `level_change_cancelled(path)` | `cancel_change()`で遷移がキャンセルされた。`level_leaving`より前なら旧レベル、後なら新レベルが残る。`level_change_finished`の代わりに発火 |
| `portal_entered(portal)`、`portal_exited(portal)` | アクティブなレベル内のポータルに移動対象が入った／出た |
| `portal_travel_requested(portal)` | ポータルが移動を要求した（`portals_change_level`が`true`のときは自動処理） |
| `change_level(path, spawn_name = &"default", title = "", held = false)` | `path`を検証して遷移を開始（`held = true`は`release_change()`まで`level_built`で一時停止） |
| `release_change()` | 保留中の遷移を再開する。`level_built`で止まっていれば次のフレームでそこから進み、まだ到達していなければそこで止まらずに進む（保留中がなければ`ERR_DOES_NOT_EXIST`を返す） |
| `cancel_change()` | 実行中の遷移を任意の段階でキャンセル（実行中でなければ`ERR_DOES_NOT_EXIST`を返す） |
| `get_current_level()` | アクティブなレベルノード（初期化前は`null`） |
| `is_changing()` | 受理された`change_level()`から完了・失敗・キャンセルまで`true` |
| `find_spawn_point(spawn_name = &"default", level = null)` | 名前付きスポーン地点を検索（[スポーン地点](#スポーン地点)を参照） |

初期レベル（`initial_level`）に対しては`level_loaded`は発火しません。`gdscript/main.gd`と同様に、`_ready()`で`get_current_level()`と`find_spawn_point()`を使って初期化してください。

`is_changing()`が`true`の間の要求は`ERR_BUSY`を返します。`change_level()`はパスを即座に検証し、存在しないファイルなら`ERR_FILE_NOT_FOUND`、シーン以外のパスなら`ERR_INVALID_PARAMETER`を返します。読み込み失敗時はエラーをログ出力し、ホストの一時停止を解除し、`min_loading_time`を待たずに即座に画面をフェードアウトさせ、失敗したローダー項目を回収して再試行で新しく読み込めるようにしたうえで`level_change_failed`を発火します。

保留遷移（`held = true`）はローディング画面の背後に旧レベルを残したまま`level_built`で待機し、`release_change()`が呼ばれるまで進みません（ネットワーククライアントが、サーバーからレベルが送られてくるまで待つ用途で使います）。`cancel_change()`を呼ぶと任意の段階で中断できます。`level_leaving`前なら構築済み新レベルが解放されて旧レベルが残り、`level_leaving`後なら新レベルが残って以後の待機が即座に終わります（切り替え最中にキャンセルされた場合は`level_loaded`直後に発火）。ホストは自身の一時停止を解除し、フェードアウトを始めて`level_change_cancelled`を発火します（そのハンドラー内で新たに`change_level()`を呼ぶと、画面はその画像を保ったまま現在のフェード状態から戻ります）。

`LevelHost`が解除するのは自身が開始した一時停止だけです。一時停止を所有するメニュー（`UiRoot`）は`level_change_finished`まで開かないでください（デモでは動作中の`LoadingScreen`がF10を遮断します）。遷移途中で`LevelHost`をツリーから外すと、遷移をキャンセルし、待機中のナビゲーション接続を解除し、自身の一時停止を解放し、自身が開いたローディング画面を閉じます（ローディング画面が兄弟ノードとして残っていても、より新しい所有者の操作を邪魔せずに閉じます）。カスタム画面は、オーバーライドした`open()`が待機している間も公開の`close()`を受け取り、それを二重に受け取ることはありません。保持していたホストをツリーへ戻せば新しい要求を受け付けられ、ツリー投入前にキューへ入った要求は投入時に開始します（再びツリーから外れるとキャンセルされます）。キャンセルされたバックグラウンド読み込みは回収されるまで所有されたままで、同じファイルを再度要求するとそれが再利用されます。`LevelHost`を解放するとき（終了時を含む）は実行中のスレッド読み込みが完了するまで待機するため、終了時にGodotのローダーリソースがリークすることはありません。

任意の`LoadingScreen`が遷移途中でツリーから外れたり解放されたりしても、`LevelHost`は画面なしで遷移を最後まで完了します。`LoadingScreen`のタイミングと`min_loading_time`は`Engine.time_scale`に関わらず実時間の壁時計で進みます。なお、`warmup_frames`が隠すのは一般的な初回フレームのシェーダー処理であり、遅延ロードされる全アセットの引っかかりを防ぐわけではないため、実際のレベル内容とレンダラーで遷移をプロファイルしてください。

## ポータル

`LevelPortal`は`Area3D`（パッド、扉、マップ境界など）です。`CollisionShape3D`を持たせ、`collision_mask`に移動対象のレイヤー（レイヤー2、`characters`）を含めてください。ポータル自身に衝突レイヤーは不要です。`LevelHost`は実行時に動的追加されたものも含め、アクティブなレベル内の全ポータルを追跡します。ポータルを別レベルへ移動すると購読も引き継がれ、移動対象が入ったままのポータルを削除するとアクティブなアクションプロンプトが消えるよう`portal_exited`が発火します。`travel_requested`のシグナルハンドラー内でポータルが移動された場合、元のホストは自動レベル切り替えをスキップします。

| プロパティ | デフォルト | 意味 |
|---|---|---|
| `target_level` | — | 行き先レベルのシーンパス（`res://`または`uid://`）。レベル同士が循環リンクできるよう`PackedScene`ではなくパスで保持 |
| `target_spawn` | `default` | 行き先の`SpawnPoint.spawn_name` |
| `title` | — | アクションプロンプト、ローディング画面、および任意の看板に表示する行き先名（表示箇所で翻訳される） |
| `title_label` | — | ポータル上方の任意の`Label3D`。ゲーム内で自動設定され、保存シーン文字列を書き換えずにエディター上でもプレビュー表示される |
| `traveller_group` | `player` | このポータルの利用を許可するグループ（ローカルおよびネットワークサーバーで`is_traveller(body)`により検査されるため、プレイヤーのキャラクターはこのグループに属している必要がある） |
| `auto_travel` | `false` | アクションプロンプトを出さず、進入と同時に移動を実行する |

主な構成パターン：

- **確認パッド（デモのデフォルト）：** `auto_travel = false`。`traveller_entered` / `traveller_exited`（`LevelHost.portal_entered` / `portal_exited`として転送）を発火し、シェルが「E <場所>へテレポート」を表示し（Shiftを押したままでも動作）、確定時にヒーローを光に溶かして消す演出（`DemoHeroDissolve`、約1秒、その間は操作不可）を再生してから`portal.travel()`を呼びます。移動してもヒーローが別のレベルへ行かない場合は、ヒーローが元の姿に戻ります。ホストがレベルの切り替えを拒否した場合か、ネットワーク越しにサーバーが`DemoTravelPolicy.STAYS_ON_LEVEL`を送った場合（移動が拒否または取り消された場合、あるいは移動先が同じレベル内の場所である場合）です。`travel_answer_wait`（20秒。サーバーの応答は接続とともに失われることがあります）以内にレベルの切り替えが始まらない場合、ヒーローは自動的に元の姿に戻ります。失敗した切り替えや取り消された切り替えでは、UI、操作、アクションプロンプトが戻ります。
- **即時通過の出入口 / マップ端：** `auto_travel = true`。アクションプロンプトなしで進入と同時に`travel()`を呼びます。
- **ローディング画面なし：** `LevelHost.loading_screen`を空にしておくと、バックグラウンド読み込み後に直接レベルが切り替わります。
- **スクリプトからの遷移：** カットシーンやメニューから`LevelHost.change_level(path, spawn_name, title)`を直接呼びます。

`travel()`と`auto_travel`のどちらも`travel_requested(portal)`を発火します。`has_traveller()`はポータル内に移動対象がいるかを返し、`has_body(body)`は`body`の現在の物理位置に対する即時のシェイプ重なり判定を行います（`Area3D.get_overlapping_bodies()`の1ティック遅延を避けるため、ネットワークサーバーが到着ティック上で即座に要求を検証できます。別の`LevelSet`の3Dワールド、衝突マスク不一致、監視無効の場合は`false`を返します）。`is_traveller(body)`は`traveller_group`への所属を検査します。すべての`LevelPortal`は`level_portals`グループに参加します。

到着したキャラクターが即座に帰還プロンプトや`auto_travel`ループを再発火させないよう、行き先の`SpawnPoint`ノードはパッドの`Area3D`トリガー形状の内側ではなく脇に配置してください。

## スポーン地点

`SpawnPoint`は`spawn_name`（デフォルトは`default`）を持つ`Marker3D`です。キャラクターはその原点に出現し、−Z前方軸（3Dギズモの青い+Z矢印の逆向き）を向きます。その水平単位ベクトルは`get_facing()`で取得できます。足元が地面に接地するよう、各`SpawnPoint`は床面と同じ高さに配置してください。すべての`SpawnPoint`は`spawn_points`グループに参加します。

`LevelHost.find_spawn_point(name, level)`は`level`内（省略時は現在のレベル）で一致する`SpawnPoint`を返し、なければ`default`または`null`へフォールバックします（レベル切り替え時に見つからない場合は警告を出力してルートへフォールバック）。すべてのレベルに`default`スポーン地点を1つ定義してください。検索はノード名ではなく`spawn_name`で照合する点に注意してください（デモでは`Start`と`Arrival`のどちらも`spawn_name = &"default"`です）。同じ`spawn_name`を持つ地点が複数ある場合はシーンツリー順で最初のものが選ばれます。`LevelHost`なしでも`SpawnPoint.find(level, name)`で同じ検索ができます。

1つのマーカーに複数のキャラクターがスポーンする場合（マルチプレイヤーのプレイヤーなど）、`find_free_place(body, ignored = [])`は`spacing`（1.5 m）間隔のグリッド上で最も近い空き地点（マーカー中央、次いで左右交互、さらに後方の列）を返します。候補地点が有効とみなされる条件は、`body`の有効な衝突形状が（`ignored`を除く）ワールドジオメトリやキャラクターに接触せず、真下にキャラクター以外の固体地面があり、さらに`keep_out_of_areas`が`true`のときはボディのレイヤーに一致する監視中`Area3D`（ポータル、近接エリア、発見エリアなど）に重ならないことです。返された地点は次の物理ステップまで予約されるため、同時スポーンでも互いに重なりません（予約は3Dワールドごとに分離され、`body`の衝突形状トランスフォーム全体を尊重します）。このときボディはツリー内にいなくても構いません。探索ではボディのワールド上の向き（ツリー外なら自身の基底）を使います。配置時にボディを回転させる場合は、予定しているグローバル基底を渡して`find_free_place_with_basis(body, body_basis, ignored = [])`を呼びます。空き地点が見つからない場合、`find_free_place()`は警告を出力してマーカー原点へフォールバックします。

任意のトランスフォーム周囲を探索したい場合（参加プレイヤーをホストの隣にスポーンさせる場合など）は、`SpawnPoint.find_free_place_around(near, origin, body, body_basis)`（任意引数`ignored = []`、`spacing = 1.5`、`keep_out_of_areas = true`）を呼びます。`near`のワールド内で、`origin`のx軸に沿って横に並ぶ行を、そのz軸に沿って後方へ重ねながら探索し、同じワールド単位の予約を共有し、空き地点がない場合は`NAN`ベクトルを返します。

## 複数レベルの同時ホスト

異なるレベルにプレイヤーが分散するマルチプレイヤーサーバーでは`LevelSet`（`addons/iso_orbit/levels/level_set.gd`）を使います。各レベルを`own_world_3d = true`の非描画`SubViewport`内に配置するため、物理、ナビゲーションマップ、ライティングがレベルごとに隔離されます。

| メンバー | 意味 |
|---|---|
| `initial_level` | `LevelSet`がツリーに入ったときに即座に読み込むシーンパス（任意） |
| `add_level(path)` | レベルを非同期読み込みする（`OK`、`ERR_ALREADY_EXISTS`、`ERR_BUSY`、`ERR_FILE_NOT_FOUND`、`ERR_INVALID_PARAMETER`） |
| `level_made(level)` | 自身のワールドへ入る前にインスタンス化された（`initial_level`を含む）。ネットワークサーバーは`_ready()`の前にここで空間オブジェクトを登録する |
| `level_added(level)`、`level_add_failed(path, error)` | レベルがワールドへ追加された、または失敗した（`ERR_CANT_OPEN` / `ERR_INVALID_DATA`） |
| `remove_level(level)` | 隔離されたワールドごとレベルをアンロードする |
| `level_leaving(level)` | `remove_level()`がレベルのノードをツリーから外す直前に発火 |
| `get_level(path)`、`get_levels()`、`is_loading(path)` | パスから読み込み済みレベルを検索、挿入順の全読み込み済みレベル一覧、または読み込み中判定 |
| `get_level_of(node)` | `node`のワールドを所有するレベル、または`null`を返す |
| `get_container(level)`、`move_into(node, level, at)` | そのワールド内の動的エンティティ（プレイヤーなど）用の兄弟コンテナを返し、物理が元のワールド位置を見ないようツリー投入前にグローバルトランスフォーム`at`で`node`をそこへ移す |
| `find_spawn_point(level, name)` | `level`内の名前付き`SpawnPoint`を検索 |

`NavigationMover`と物理クエリは常に現在の`World3D`を参照するため、移動されたキャラクターは新しいワールドでもそのまま機能します。`remove_level()`を呼ぶ前にプレイヤーをそのレベルから移動させておいてください。`LevelSet.file_of(path)`は`uid://`や相対パスを元のシーンパスへ正規化します。`LevelSet`を解放するときは終了時のローダーリークを防ぐため、実行中のバックグラウンド読み込みが完了するまで待機します。

マルチプレイヤーでは、`adapter_levels_to_network`が`LevelSet`（サーバー）および`LevelHost`（クライアント）と`NetSession`を橋渡しします（[adapter_levels_to_network README](../../../addons/iso_orbit/adapter_levels_to_network/README.ja.md)を参照）。

## ローディング画面

`LoadingScreen`はレイヤー20（`UiRoot`ウィンドウより手前）に配置され、一時停止中も動作する`CanvasLayer`です。表示中は、明示的に許可されたオーバーレイコントロールを除き、左ボタンクリックやF10を含むゲーム入力を遮断します。

`open(title)`と`close()`は非同期に開始して即座に戻ります。`open()`から2フレーム後（HUDが隠れた後）、`LoadingScreen`はビューポートテクスチャを取得してフェードインし、`is_covering()`を`true`にして`covered`を発火します。`close()`はバーを追いつかせてフェードアウトし、`is_open()`を`false`にして`gone`を発火します。画面の行き先は最後の`open()`または`close()`の呼び出しが決め、画面は現在の状態からそこへ向かいます。フェードアウト中に再び開いた場合はキャプチャ済み画像を再利用し、キャプチャ前に閉じた場合はフレーム取得をせず即座に終了します。ツリーから外れると画面の動作は終了します。

| プロパティ | デフォルト | 意味 |
|---|---|---|
| `tips` | 空（`gdscript/main.tscn`ではヒント6件） | ランダム順で表示され`tip_format`で整形される翻訳済み文字列 |
| `tip_format` | 空（`gdscript/main.gd`では`InputNames.format`） | `{action}`キートークンを置換する任意の`Callable`（[文章内のキー名](ui.md#文章内のキー名)を参照） |
| `tip_time` | 6秒 | ヒント1件あたりの表示時間（切り替え時に0.25秒フェードアウト / 0.25秒フェードイン） |
| `fade_time` | 0.35秒 | 画面のフェードインおよびフェードアウト時間 |
| `zoom` | `0.06` | 読み込み中の控えめな背景ズーム割合 |
| `zoom_time` | 12秒 | 背景ズームの所要時間 |

キャプチャしたフレームは1/8（8×縮小）にダウンサンプリングされ、`loading_background.gdshader`でぼかし・暗転・ビネット処理されます。フレームがないヘッドレス実行や最小化実行では単色の暗い背景を表示します。プログレスバーは単調に前進します。

見た目のスタイルは`loading_screen_theme.tres`（`LoadingTitle`、`LoadingBar`、`LoadingTip`バリエーション）で定義されています。レイアウトをカスタマイズするには、`Root`（`Control`）およびユニーク名ノード`%Background`（`TextureRect`）、`%Title`（`Label`）、`%Tip`（`Label`）、`%Bar`（`ProgressBar`）を保ったまま`loading_screen.tscn`を複製してください。サブクラスは`is_covering()`と`is_open()`の契約を守りつつ`open()`、`set_progress()`、`close()`をオーバーライドできます。クエリは`is_covering()`（画面がゲームを覆っていて、閉じる途中ではない）、`is_open()`（画面が表示中、表示される途中、または消える途中）、`get_shown_progress()`（`0`–`1`）、`get_tip()`、および`refresh()`（タイマーをリセットせずに表示中のヒントを再翻訳・再整形。デモでは`ActionTexts.GROUP`へ参加）です。

読み込み中も操作可能にしておく必要がある重要なオーバーレイ（切断ダイアログなど）には、`let_input_through(control)`を呼びます。コントロール上のマウスイベントと、フォーカスがコントロール内にある間のその他のイベントがUIに届きます。`stop_letting_through(control)`でこれを終了します。こうしたイベントはツリー上で前にあるノードの`_input()`にも届きます（デモではレベル切り替え中にヒーローの操作を無効にしています）。UIが処理しなかった入力は、画面がショートカットと未処理入力のハンドラーで消費します。その入力がレベルへ貫通しないよう、`LoadingScreen`はシーンツリー上でゲームプレイノードより後（`main.tscn`と同じ配置）に置いてください。コントロール上で押されたマウスボタンは、コントロールの外でもその解除を受け取るため、コントロールが押されたままになることはありません。

## プレイアブルヒーロー

`gdscript/player/playable_hero.tscn`は完全なプレイヤーヒーローを一式にまとめたシーンです。`Character`（`player.tscn`、`player`グループ）、`PointClickMoveInput`、`CharacterActionInput`、`OrbitCameraRig`＋`CameraArm`＋`Camera3D`、`ClickMarker`、`NavigationPathView`を含み、シーン接続とスクリプト接続があらかじめ配線されています（`playable_hero.gd`は`GroundCharacter.get_ground_surface()`と`ClickMarker.show_at(point, normal)`でクリックされた地面の傾斜へ`ClickMarker`を揃えます）。入力ノードが`player.tscn`ではなくこちらにあるため、AIは`player.tscn`をそのまま駆動できます。

`PlayableHero`（`playable_hero.gd`）は型付きノード参照（`character`、`mover`、`input`、`actions`、`camera_rig`、`camera_arm`、`camera`、`click_marker`、`path_view`に加え、`sounds`、`appearance`、`hover`、`silhouette`）と3つの高レベル操作を公開しています。

| メンバー | 効果 |
|---|---|
| `teleport(place, facing = Vector3.ZERO, turn_camera = true)` | アクティブなマウス入力をキャンセルし（`PointClickMoveInput.cancel()`）、`character`を即座にテレポートさせ（`GroundCharacter.teleport()`）、`turn_camera`が`true`ならカメラのヨー角を`facing`へ合わせ、カメラをスナップして追従履歴をリセットする。`facing`を`Vector3.ZERO`のままにすると現在のキャラクターとカメラの向きを維持する |
| `place_at(marker, turn_camera = true)` | `marker.global_position`へ`marker`の−Z軸方向を向けて`teleport()`を呼ぶ |
| `controls_enabled` | `false`のとき：アクティブなマウス入力をキャンセルし、ダッシュ要求をクリアし、カメラオービットは有効なまま入力ノードを一時停止する（進行中のクリック移動経路は`mover.stop()`や`teleport()`も呼ばない限り続行）。`true`のとき：入力処理を復元する |

実行時に`PlayableHero`ルートノード自体を動かさないでください。内部の`Character`が動き、カメラが`Character`を追従します。`PlayableHero`は`LevelHost`なしでも動作するため、独自のレベルローダーが完了したタイミングで`place_at()`を呼べます。

## デモのレベル

**緑の谷**（`shared/world/levels/world/world.tscn`。[ワールドとナビゲーション](world-and-navigation.md)を参照）の`Travel`配下には、原点で北を向く`Start`（`spawn_name = &"default"`）、スポーン地点から北へ12 mの古代の円環の脇にある`IslandPad`と`YardPad`、それらのパッドの脇にある`FromIsland`（`spawn_name = &"from_island"`）と`FromYard`（`spawn_name = &"from_yard"`）があります。スポーン地点の近くでは`Things/Lever`が`Things/Brazier`をオン・オフします（遠くから左ボタンでクリックするか、近くに立ってEを押す。両プレハブは`shared/world/levels/world/brazier/`にあります）。3つのレベルすべてが`shared/world/props/teleport_pad/teleport_pad.tscn`を再利用し、インスタンスごとに遷移先を設定しています。

**孤島**（`shared/world/levels/island/island.tscn`）は緑の谷の共通小道具とシェーダーに2つの島専用マテリアルを加えて作られた直径30 mの島です。

- `island_ground.tres`：`roads`を無効にした谷の草地シェーダー（未舗装の道は緑の谷のワールド座標で描かれているため）。
- `lake_water.tres`：明るめの青と強めのさざ波を持つ600 mの水平線プレーン。
- 岩場の海岸線と花崗岩・石英の野石ボルダー9個。
- 物理レイヤー4（`bounds`）上の見えない境界リング（`Edge`、半径14.5 mに24個のボックス）。キャラクターを遮りつつ左ボタンクリックと`CameraArm`は通過させます（島のナビゲーションベイクにはレイヤー1と4を含めています）。
- 北側の隠者の野営地（テント、焚き火、樽、および`Places`配下の`PointOfInterest`）。
- 南側で北を向く`Arrival`（`spawn_name = &"default"`）と、緑の谷の`from_island`スポーン地点へ戻る`HomePad`。
- 独自の埋め込み`NavigationMesh`（[ナビゲーションメッシュを再ベイクする](world-and-navigation.md#ナビゲーションメッシュを再ベイクする)を参照）。

`Things/Boat`は島の境界外にある閉じたカーブ`Routes/BoatRoute`上を2 m/秒で航行し、周回するメートル単位のルート距離のみから位置と上下の揺れを算出します。ボートに衝突判定はなく、子ノードの`Sailing`を無効にすれば外部コード（ネットワークスキーマなど）から進行度を直接駆動できます。

**インタラクション広場**（`shared/world/levels/interact_yard/interact_yard.tscn`）は緑の谷の`YardPad`から移動し、`HomePad`で`from_yard`へ戻れる検証用広場で、`Interactable`の各種構成を示す8つのステーションを備えています：同じ優先度の重なり、優先度の上書き、入れ子の範囲、カスタムのクリック`approach_point`、壁による遮蔽、無効と到達不能状態、3方向の重なり、片側だけの`proximity_area`。

3つのレベルすべてが`shared/world/lighting/world_environment_vibrant.tres`を共有しており、各レベルの`Sun`ノードは**設定（F10）→ 映像**タブ用に`WorldLighting`経由でバインドされています（[設定：映像](../settings.md#映像)を参照）。テレポートパッドのプレハブは下のナビゲーションメッシュが途切れないよう衝突判定を持ちません。

## レベルを追加する

1. ライティング、レイヤー1上の歩行可能な床・障害物コライダーを保持する`NavigationRegion3D`、そして地面上に`spawn_name = &"default"`を設定した`SpawnPoint`を持つ`Node3D`ルートのシーンを作成します。見えない外周壁は物理レイヤー4（`bounds`）に配置してください。
2. **Scene**（シーン）ドックで`NavigationRegion3D`を選択して新しい固有の`NavigationMesh`を割り当て、プロジェクト設定に合わせて構成します（**Geometry → Parsed Geometry Type**＝`Static Colliders`、**Geometry → Collision Mask**＝レイヤー1（境界を使う場合はレイヤー4も追加）、**Cells → Cell Height**＝`0.025 m`、**Cells → Cell Size**＝`0.25 m`、**Agents → Radius**＝`0.5 m`、**Agents → Height**＝`1.8 m`、**Agents → Max Climb**＝`0.3 m`、**Agents → Max Slope**＝`40°`、**Filters → Walkable Low Height Spans**＝**On**）。3Dビューポートのツールバーで**Bake NavigationMesh**（NavigationMesh をベイク）をクリックして保存します（既存のデモ用`NavigationMesh`をコピーする場合は先に**Make Unique**（ユニーク化）をクリックし、高さとフィルターを確認してください）。[物理レイヤーとナビゲーション](world-and-navigation.md#物理レイヤーとナビゲーション)を参照してください。
3. `teleport_pad.tscn`（またはカスタム`LevelPortal`）に`target_level`と`target_spawn`を設定してレベル同士をつなぎ、各ポータルのトリガー範囲の外側に帰還用スポーン地点を配置します。
4. すべてのポータルと`PointOfInterest`のタイトルを`l10n/ui/*.po`に追加します。`tests/localization_checks.gd`は開始レベルからポータル経由で到達可能な全レベルを走査し、未翻訳の項目を報告します（コードから`change_level()`でしか到達できないレベルは自動走査されません）。

---

*このページは Iso & Orbit 2.0.1 に対応しています。*
