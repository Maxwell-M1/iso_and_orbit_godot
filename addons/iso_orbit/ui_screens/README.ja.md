<!-- translation of addons/iso_orbit/ui_screens/README.md @ 540495774f3c -->
# UIスクリーン

[← ドキュメント目次（デモリポジトリ）](../../../docs/ja/index.md)

[English](README.md) · [Español](README.es.md) · **日本語** · [Português (Brasil)](README.pt_BR.md) · [Русский](README.ru.md) · [Türkçe](README.tr.md) · [简体中文](README.zh_CN.md)

> これは[英語の原文](README.md)の翻訳です。内容が異なる場合は、英語版が正しいものとします。

ゲームプレイ上に重ねるスタックベースのモーダルウィンドウ群です。ウィンドウを積み重ねて開き、Escで最上位のウィンドウを閉じ、いずれかのウィンドウが開いている間は自動でゲームを一時停止してマウスカーソルを表示し、キーボードフォーカスをアクティブなウィンドウへ移して閉じたときに元の場所へ戻します。一時停止中も動作するFPSカウンターと、画面テキスト向けのローカライズ対応キー/マウスボタン名フォーマッターも含みます。

Iso & Orbitの一部です。Godot 4.7.2と4.8で動作確認済みです。MITライセンス（`LICENSE`を参照）。

## 内容

| ファイル | クラス | 役割 |
|---|---|---|
| `ui_root.gd` | `UiRoot`（`CanvasLayer`） | ウィンドウスタック（`open()`、`close_top()`、`toggle()`）、一時停止の所有管理、カーソル表示、フォーカス制御 |
| `ui_screen.gd` | `UiScreen`（`Control`） | モーダル画面の基底クラス：`initial_focus`と`close_requested`シグナル |
| `fps_counter.gd`、`fps_counter.tscn` | `FpsCounter`（`Label`） | 一時停止中でも更新されるフレームレート表示 |
| `input_names.gd` | `InputNames`（`RefCounted`、静的） | アクティブなキーボード配列と言語に応じてアクションに割り当てられたキーまたはマウスボタンを解決（`of_action()`、`of_event()`）。`format()`は`{sprint}`のようなアクショントークンを文章内へ展開 |
| `action_texts.gd` | `ActionTexts`（`Node`） | 親配下のコントロール内の`{action}`トークンを展開し、言語変更時と`refresh()`時に自動更新 |

単体で動作し、他のアドオンは不要です。

## セットアップ

1. このフォルダーを`res://addons/iso_orbit/ui_screens/`にコピーします。
2. メインシーンに`ui_root.gd`を付けた`CanvasLayer`を追加します。シーンツリーが一時停止している間も処理を続けます。
3. 各モーダルウィンドウはルートが`UiScreen`を継承するシーンとして作成します。画面自身が直接解放せず、`request_close()`を呼んで`UiRoot`に閉じさせてください。
4. 画面は`UiRoot.open(scene)`で開きます。トグルキー（F10など）を割り当てるには、**Inspector**（インスペクター）で`settings_screen`を指定し、**Project → Project Settings → Input Map**（プロジェクト → プロジェクト設定 → インプットマップ）に`toggle_settings`アクションを定義します（または既存のアクションを`settings_action`に指定します）。アクションが欠けている場合、`UiRoot`は起動時に一度警告を出力し、トグルショートカットは何もしません。最上位ウィンドウを閉じる操作にはGodot組み込みの`ui_cancel`アクション（Esc）を使います。
5. 任意：HUD配下に`fps_counter.tscn`をインスタンス化します。
6. 任意：UIラベルやツールチップに`{action}`トークンを使って入力ヒントを記述し（例：`{jump} — jump`）、それらのコントロールを収めるコンテナ配下に`ActionTexts`ノードを置きます。プレイヤーがキー割り当てを変更したら`get_tree().call_group(ActionTexts.GROUP, &"refresh")`を呼びます。独自に整形文字列を組み立てるカスタムコントロールは`refresh()`を実装して`ActionTexts.GROUP`へ参加できます。スクリプトがテキストを書き込むコントロールは`ActionTexts.IGNORE_GROUP`に入れます。キー名をローカライズするには、メッセージコンテキスト`InputNames.CONTEXT`（`msgctxt "input"`）で、`InputNames.get_mouse_names()`、`InputNames.get_gamepad_names()`、`"Space"`などのエンジンのキー名、`InputNames.UNBOUND`、`InputNames.LEFT_KEY`、`InputNames.RIGHT_KEY`、`InputNames.KEYPAD_KEY`（後ろ3つはキー名用の`%s`を維持）の翻訳項目を用意します。

### 一時停止の所有とライフサイクル

`UiRoot`が一時停止するのは一時停止していないゲームだけであり、解除するのも自身が作成した一時停止だけです。ウィンドウを開いた時点でゲームがすでに一時停止していた場合（レベル遷移中など）、元の一時停止所有者が引き続き管理し、その所有者が解除すればウィンドウの背後でゲームプレイが再開します。

`UiRoot`がシーンツリーから離れると、自身が所有していた一時停止を解放し保留中のフォーカス処理をキャンセルします。ツリーへ再入すると、保持していた開いたままのウィンドウ向けに両方を復元します。外部所有の一時停止は保持され、同一フレーム内での再入でもキュー済みのフォーカス復元が安全に差し替えられます。

ネットワークゲームでは開いたウィンドウの背後でもワールドが動き続けるよう`pause_game`を`false`にし、`screen_opened`と`screen_closed`に応じてゲーム側でローカルのゲームプレイ操作を無効化してください。

見た目のスタイルはプロジェクトテーマから継承され、`FpsCounter`は`FpsCounter`テーマタイプバリエーションを使います。

## 例、テスト、および範囲

ルートが`UiScreen`を継承する任意の`PackedScene`に対して、`ui_root.open(menu_scene)`でスタックへ積み、`ui_root.close_top()`で閉じます。画面の閉じるボタンを`request_close()`へ接続し、**Inspector**（インスペクター）の`initial_focus`に最初にフォーカスを受け取るコントロールを指定します。自動フォーカスはレイアウト完了後の次フレームで実行され、`screen_opened`ハンドラーが画面内の別コントロールへすでにフォーカスを移していた場合は`UiRoot`がそのフォーカスを尊重します。

`screen_opened`や`_ready()`のフックから即座に`request_close()`を呼ぶこともできます。キャンセルされた`open()`は古い`screen_opened`シグナルを発火せずに`null`を返します。リフレッシュや言語変更の際、`ActionTexts`は編集可能コントロールのユーザー入力テキストを上書きせずアクション付きツールチップだけを更新し、静的キャプションやプレースホルダーの翻訳を維持します。

デモリポジトリでは、`docs/ja/testing.md`のコマンドを用いて`tests/run_checks.gd -- settings_window localization input`を実行します。これらのスイートはウィンドウスタッキング、一時停止の所有権、キーボードフォーカス、ローカライズされたアクション名、およびUIによる入力消費を検証します。

このアドオンが担うのはウィンドウのライフサイクル管理と入力名の整形だけです。設定の永続化やゲームシステムへの反映は行いません。`pause_game`が`false`のとき、モーダルウィンドウ表示中のゲームプレイ入力の遮断はゲーム側の責務です。

## ドキュメント

デモリポジトリ内：`docs/ja/systems/ui.md`、およびレベル遷移との連携については`docs/ja/systems/levels.md`。

---

*このページは Iso & Orbit 2.0.1 に対応しています。*
