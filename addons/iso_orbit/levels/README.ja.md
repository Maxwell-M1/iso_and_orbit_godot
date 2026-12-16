<!-- translation of addons/iso_orbit/levels/README.md @ 6a2b8a01dac3 -->
# レベル

[← ドキュメント目次（デモリポジトリ）](../../../docs/ja/index.md)

[English](README.md) · [Español](README.es.md) · **日本語** · [Português (Brasil)](README.pt_BR.md) · [Русский](README.ru.md) · [Türkçe](README.tr.md) · [简体中文](README.zh_CN.md)

> これは[英語の原文](README.md)の翻訳です。内容が異なる場合は、英語版が正しいものとします。

プレイヤーキャラクター、カメラ、UIを生かしたままローディング画面の背後で行う永続的なレベル切り替え機能です。次のレベルを非同期読み込みしてシーンを差し替え、各段階をシグナルで報告するレベルホスト、任意の確認付きポータル、衝突を考慮するスポーン地点、マルチワールド対応のサーバー向けレベルホスト、さらに直前フレームのぼかしキャプチャ・レベルタイトル・後戻りしないプログレスバー・ヒントを備えたローディング画面を提供します。

Iso & Orbitの一部です。Godot 4.7.2と4.8で動作確認済みです。MITライセンス（`LICENSE`を参照）。

## 内容

| ファイル | クラス | 役割 |
|---|---|---|
| `level_host.gd` | `LevelHost`（`Node3D`） | アクティブなレベルを所有。`change_level(path, spawn_name, title, held)`で非同期読み込み・シーン差し替え・ライフサイクルシグナル発火を行う。保留切り替えは`release_change()`まで`level_built`で待機し、`cancel_change()`で任意の段階から中断可能。ポータルの重なり（動的追加されたポータルを含む）を`portal_entered` / `portal_exited`として転送 |
| `level_set.gd` | `LevelSet`（`Node`） | プレイヤーが異なるレベルに分かれるサーバー向けに、それぞれ独立した物理・ナビゲーションワールド（`SubViewport`）内で複数レベルを同時ホスト。バックグラウンド読み込み、削除、ライフサイクルシグナル、事前位置決め付きの移動（`move_into()`）、ノードからレベルへの逆引きを提供 |
| `level_portal.gd` | `LevelPortal`（`Area3D`） | レベル出口トリガー：移動対象を検出し、`travel()`または`auto_travel`が`true`のときは即座に移動を実行。任意の看板へ`title`を表示し、`has_body()`と`is_traveller()`を公開 |
| `spawn_point.gd` | `SpawnPoint`（`Marker3D`） | マーカーの−Z軸を向く名前付き到着地点。`find_free_place()`と`find_free_place_around()`により、重なり合うボディや監視中エリア（`keep_out_of_areas`）を避けて複数キャラクターを`spacing`間隔で配置 |
| `loading_screen.gd`、`loading_screen.tscn`、`loading_background.gdshader`、`loading_screen_theme.tres` | `LoadingScreen`（`CanvasLayer`） | トランジションオーバーレイ：直前フレームのぼかし・暗転・緩やかなズーム付きスナップショット、レベルタイトル、逆行しないプログレスバー、ヒントを表示。表示中は`let_input_through()`で登録されたコントロールを除きゲームプレイ入力を遮断 |

単体で動作し、他のアドオンは不要です。`LevelHost`はキャラクター、カメラ、UIに依存せず、メインシーン側でシグナルを通じて連携します。

## セットアップ

1. このフォルダーを`res://addons/iso_orbit/levels/`にコピーします。
2. 永続的なメインシーンに`level_host.gd`を付けた`Node3D`を追加し、開始レベルをその子としてインスタンス化します。ホストは**Inspector**（インスペクター）で`initial_level`が指定されていればそれを、未指定なら最初の`Node3D`子ノードを使います。ホストに他の`Node3D`子ノード（マーカーやライトなど）がある場合は警告を避けるため`initial_level`を明示してください。キャラクター、カメラ、UIはレベルシーン内ではなく`LevelHost`の隣に配置します。
3. メインシーンに`loading_screen.tscn`をインスタンス化し、**Inspector**（インスペクター）で`LevelHost.loading_screen`へ割り当てます（ローディング画面なしで切り替える場合は空のままにします）。
4. 各レベルシーンの地面上に`spawn_point.gd`を付けた`Marker3D`を追加して`spawn_name`を`default`にし、さらにポータル到着用の名前付きスポーン地点を必要に応じて追加します。
5. 各ポータルごとに、`level_portal.gd`と`CollisionShape3D`を付けた`Area3D`を追加します。`collision_mask`にキャラクターの衝突レイヤーが含まれるようにし、**Inspector**（インスペクター）で`target_level`（シーンファイルパス）、`target_spawn`、`title`を設定します。キャラクターのボディを`player`グループへ追加します（または合わせて`traveller_group`を変更します）。
6. メインシーンのスクリプトで`LevelHost`のシグナルを接続します。
   - `level_change_started`：ローディング用スナップショットに写り込ませたくない要素（アクションプロンプトやデバッグマーカーなど）を隠し、ゲームプレイ入力を無効化する。
   - `level_loaded(level, spawn)`：キャラクターを`spawn`へ移動し（補間の引きずりを防ぐため`GroundCharacter.teleport()`を使用）、カメラの向きを合わせる。
   - `level_change_finished`：ゲームプレイ入力を復元する。
   - `level_change_failed(path, error)`：ゲームプレイ入力と隠したUIを復元する。現在のレベルがそのまま残る。失敗時はこのシグナルだけが発火し、`level_change_finished`は発火しない。
   - `level_change_cancelled(path)`（`cancel_change()`を使う場合）：失敗時と同様に処理する。
   - `portal_entered(portal)`と`portal_exited(portal)`：移動用アクションプロンプトを表示・非表示にし、確定時に`portal.travel()`を呼ぶ。

`LevelHost`は初期レベルに対してシグナルを発火しないため、メインシーンの`_ready()`で`get_current_level()`と`find_spawn_point()`を使って初期化してください。

### 遷移、キャンセル、および一時停止の挙動

デフォルトではポータルは確認を待ち、ゲーム側がアクションプロンプトを表示して`portal.travel()`を呼びます。`auto_travel`が`true`のときは、許可された移動対象が入った瞬間にポータルが発動します（出入口やマップ端に便利です）。遷移は要求直後に遅延開始するため、物理の重なりコールバック内から安全にポータルを発動できます。

通常の遷移では、`LevelHost`は読み込みとシーン差し替えの間シーンツリーを一時停止し、一時停止のままナビゲーションマップへ新レベルが取り込まれるのを待ち、一時停止を解除してからローディング画面の背後で数フレーム描画してシェーダーコンパイルを目立たなくしたうえで画面をフェードアウトします。主な設定は`min_loading_time`（最小表示時間0.6秒）、`warmup_frames`（画面背後で描画する3フレーム）、`navigation_timeout`（ナビゲーションマップ準備の最大待機時間2秒）です。遷移中かどうかは`is_changing()`で照会できます。

`change_level()`は、別の遷移やホストのツリー離脱が進行中なら`ERR_BUSY`を、不正なシーンパスなら`ERR_FILE_NOT_FOUND`または`ERR_INVALID_PARAMETER`を返します。非同期読み込みの失敗時は現在のレベルを維持したまま`level_change_failed`を発火し、後続の要求でシーンを新しく読み込み直せます。`LevelHost`が解除するのは自身が所有する一時停止だけなので、一時停止を伴うモーダルウィンドウは`level_change_finished`以降に開いてください。画面アニメーションと待機時間はすべて`Engine.time_scale`に依存しない実時間で進みます。

`LevelHost`がシーンツリー外にある間に受理された要求は、ホストがツリーに入る（または再入する）まで待機し、初期化後に開始します。再びツリーから外れると予約されていた再開はキャンセルされ、待機中のホストを解放すると保留中の読み込みが回収されます。要求完了後、保持されているホストは即座に次の遷移を受け付けられます。

`LevelHost`はコルーチンを使わず`SceneTree.process_frame`上でステートマシンを進めます。シーン差し替えの前後を挟む2つの追加シグナルがあります：`level_built(level)`は新レベルがインスタンス化された直後（ツリー投入前）、`level_leaving(level)`は旧レベルがツリーから外れる直前に発火します。`change_level(path, spawn_name, title, true)`のように`held = true`を渡すと、`release_change()`が呼ばれるまで`level_built`で遷移を一時停止します（ネットワークプレイでサーバーとのレベル同期完了を待つ際に使用）。`cancel_change()`は任意の段階で中断して`level_change_cancelled(path)`を発火します。`level_leaving`前なら旧レベルが残って構築済み新レベルが解放され、`level_leaving`後なら新レベルが残って以降の待機が即座に終わり、差し替え途中に要求されたキャンセルは`level_loaded`直後に発火します。いずれの場合も所有していた一時停止が解除され、ローディング画面が閉じ、シグナルハンドラー内からそのまま新しい遷移を始められます。アクティブな遷移（または保留遷移）がない場合、`cancel_change()`と`release_change()`は`ERR_DOES_NOT_EXIST`を返します。

### マルチワールドサーバー、スポーン配置、エッジケース

ネットワークゲームでは、ローディング画面の背後でも他プレイヤー向けにゲームプレイを継続させるため`pause_game`を`false`にし、ポータルがローカル切り替えせず`portal_travel_requested(portal)`を発火してクライアントからサーバーへ問い合わせられるよう`portals_change_level`も`false`にします。

サーバー側では、`LevelSet`が各レベルを独立したワールド内でホストします。`initial_level`は即座に入り、`add_level(path)`は追加レベルを非同期読み込みし（サーバーが事前登録できるようワールド投入前に`level_made`、続けて`level_added`を発火）、`remove_level()`は`level_leaving`後にレベルとその中身を取り除き、`move_into(node, level, at)`は移動先ワールド投入前にトランスフォーム`at`へ配置してボディを別レベルへ移します。レベルの照合にはパス記法を問わない正規化シーンファイル名が使われます（`LevelSet.file_of()`が`uid://`や`..`パスを正規化）。

`SpawnPoint.find_free_place(body)`は到着キャラクター向けの最も近い空き地点を探します。到着待ちのキャラクターは同じワールド内の全スポーン地点をまたいで次の物理ティックまで自身の有効な衝突形状を予約するため、同時到着で大きなボディ同士が重なるのを防ぎます。到着時に回転するボディには、`find_free_place_with_basis(body, body_basis, ignored = [])`でボディを書き換えずに予定のグローバル基底（スケール含む）を検査・予約できます（通常のクエリは現在の基底、つまりツリー内なら回転親を含むワールド向き、ツリー外ならローカル基底を使います）。`keep_out_of_areas`が`true`（デフォルト）のとき、ボディのレイヤーに一致するマスクを持つ監視中エリア（ポータル、インタラクションゾーン、発見ゾーンなど）に重なる地点は除外されます。`SpawnPoint.find_free_place_around(near, origin, body, body_basis)`は共通の予約を使って`near`のワールド内の任意のトランスフォーム周囲で同じ探索を行い、空きがなければ`NAN`を返すため、呼び出し側で混雑時の扱いを決められます。

`LevelPortal.has_body(body)`は現在のトランスフォームで即時のシェイプ重なりを検査するため、キャラクターが移動した同一フレームでも機能し、ボディが別レベルへ移ると即座に`false`を返します。ポータルの購読はアクティブなレベルを追跡しており、親を移し替えたポータルは新しいホストへだけ報告し、中に誰かがいるポータルがレベルから抜けると移動用アクションプロンプトが消えます。

バックグラウンド読み込み中に`LevelHost`や`LevelSet`を解放した場合（終了時を含む）、終了時にバックグラウンドスレッドがエラーを残さないよう読み込み完了を待ちます。ホストがツリーから抜けると、実行中の遷移をキャンセルし、一時停止を解除し、未完了のナビゲーション待機を切り離し、ローディング画面と入力捕捉を解放します。キャンセルは実際に開いた画面インスタンスのみを対象としてより新しい画面操作を保護し、カスタム画面では古い`open()`の完了を待たずに公開`close()`を呼び、重複クローズを防ぎます。任意のローディング画面が遷移途中で解放されても、残っているホストは画面なしで遷移を完了します。

### ローディング画面のカスタマイズ

`LoadingScreen.open(title)`と`close()`は非同期に開始して即座に戻ります。`LevelHost`は`is_covering()`（シグナル`covered`）と`is_open()`（シグナル`gone`）で進行を追跡するため、`open()`や`close()`をオーバーライドするカスタムサブクラスはこの契約を守る必要があります。画面は`open()`の2フレーム後にビューポートをキャプチャします。すでに表示中またはフェードアウト中に再び開いた場合は既存のスナップショットを維持し、現在のアルファ値から滑らかに再フェードインします。

読み込み中も操作可能にしておく必要があるオーバーレイ（接続切断パネルなど）には`let_input_through(control)`を呼び、`control`上のマウスイベントと`control`内にフォーカスがある間の非マウスイベントがUIへ届くようにします（これらのイベントはツリー上流ノードの`_input()`も通過する点に注意してください。UIが未処理のまま残した入力は画面のショートカットおよび未処理入力ハンドラーが消費します）。転送を止めるには`stop_letting_through(control)`を呼びます。

見た目のスタイルは`loading_screen_theme.tres`（`LoadingTitle`、`LoadingBar`、`LoadingTip`テーマタイプバリエーション）にあります。画面ルートに別テーマを割り当てるか、`loading_screen.tscn`をコピーして独自レイアウトを作れます（スクリプトは`Root`ノードとユニーク名の`Background`、`Title`、`Bar`、`Tip`ノードを前提としています）。`tips`に文字列を追加するとローディングヒントが表示され、各ヒントは翻訳されたうえで任意に`tip_format`を通過します（たとえば`ui_screens`の`InputNames.format`で`{sprint}`を現在割り当てられているキーへ変換します）。

## 例、テスト、および範囲

メインシーンに配線した`LevelHost`でローカル遷移を開始する例：

```gdscript
var error := host.change_level("res://levels/island.tscn", &"dock", "Island")
if error != OK:
	print("Level change did not start: ", error_string(error))
```

`change_level()`が`OK`を返した後に非同期で発生するエラーは`level_change_failed`で処理してください。

デモリポジトリでは、`docs/ja/testing.md`のコマンドを用いて`tests/run_checks.gd -- level_checks`を実行します。このスイートは読み込みと失敗経路、ポータル、スポーン配置、隔離ワールド、キャンセルとツリー再入、ローディング画面の所有権、およびメインシーンでの配置挙動を検証します。

すべてのレベルのルートは`Node3D`である必要があります。`LevelHost`は一度に1つのアクティブレベルを管理し、`LevelSet`は隔離ワールドを提供しますがオブジェクト複製やプレイヤースポーンは行いません。`find_free_place()`はマーカー周囲の有限グリッドを探索して空きがない場合に警告を出すため、想定プレイヤー数に応じた十分な平地をスポーン地点の周囲に確保してください。`LoadingScreen`は自身が属するビューポートをキャプチャするため、サーバー専用ワールド内ではなくプレイヤーの可視ビューポートに配置してください。

> **Godot 4.7の注意点：** シェーダーインクルード（または他のリソース）をローダースレッド内で初めて読み込むレベルをバックグラウンド読み込みすると、終了時にオブジェクトリークが発生します（`godotengine/godot#120661`）。共有シェーダーインクルードは自動読み込みで起動時にプリロードしてください。デモではワールドシェーダーインクルードに対してこれを行っており、`tests/run_checks.gd -- level_load_leak`が専用プロセスで各レベルの終了時リークを検証しています。

## ドキュメント

デモリポジトリ内：`docs/ja/systems/levels.md`および`docs/ja/integration.md`。

---

*このページは Iso & Orbit 2.0.1 に対応しています。*
