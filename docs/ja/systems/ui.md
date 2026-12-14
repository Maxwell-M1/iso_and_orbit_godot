<!-- translation of docs/en/systems/ui.md @ 080f061aae8d -->
# UI

[← ドキュメント目次](../index.md)

> これは[英語の原文](../../en/systems/ui.md)の翻訳です。内容が異なる場合は、英語版が正しいものとします。

一時停止対応のウィンドウスタック（`UiRoot` / `UiScreen`）、デモの設定システムと設定ウィンドウ、HUDウィジェット、テーマバリエーション、および実行中のキー名差し込みを伴う動的ローカライズについて解説します。

## ウィンドウ：UiRootとUiScreen

`UiRoot`（`CanvasLayer`、`addons/iso_orbit/ui_screens/ui_root.gd`。デモでは`gdscript/ui/ui_root.tscn`としてインスタンス化）はオーバーレイウィンドウをスタックとして管理します。

- `open(scene)`でウィンドウをスタックへ積み、`close_top()`で最上位ウィンドウを閉じ、`toggle(scene)`はそのウィンドウが開いていれば（その上に積まれたウィンドウも含めて）閉じ、閉じていれば開きます。Esc（`ui_cancel`）は最上位ウィンドウを閉じ、F10（`toggle_settings`）は`settings_screen`を切り替えます。
- いずれかのウィンドウが開いており`pause_game`が`true`の間、`UiRoot`はシーンツリーを一時停止してマウスカーソルを表示します。一時停止するのは動作中のゲームだけで、解除するのも自身が開始した一時停止だけです。ウィンドウを開いた時点で別の仕組みがすでにゲームを一時停止していた場合、その所有者が引き続き一時停止を管理します（[レベル切り替えの流れ](levels.md#レベル切り替えの流れ)を参照）。`UiRoot`は`PROCESS_MODE_ALWAYS`で動作し、配下のウィンドウもこれを継承します。`pause_game`が`false`のとき（マルチプレイヤー中など）は開いたウィンドウの背後でゲームが動き続け、ゲームシェルが`screen_opened` / `screen_closed`でキャラクター操作を無効化します。同じシグナルで、ホストのゲームとシングルプレイヤーゲームは自プロセスのサーバーセッションに一時停止を要求します（`NetSession.request_pause()`）。この一時停止は、別のコンピューターのプレイヤーがゲームにいない間だけ有効です。
- キーボードフォーカスはウィンドウを開いた次のフレーム（レイアウトが完了して`ScrollContainer`が正しくスクロールできるタイミング）にウィンドウの`initial_focus`へ移ります。`screen_opened`ハンドラーがウィンドウ内の別コントロールへフォーカスを移すこともできます。ウィンドウを閉じると、直前にフォーカスされていた`Control`が依然として有効かつ表示中であればそこへフォーカスを戻します。そのコントロールが解放されていても、ウィンドウが閉じられなくなったりゲームが再開しなくなったりすることはありません。
- `UiRoot`をシーンツリーから外すと、所有していた一時停止を解放し保留中のフォーカス処理をキャンセルします。開いたウィンドウを保持したままツリーへ再入すると、一時停止を再取得してフォーカスを再スケジュールします（同一フレーム内でも同様）。他の場所で開始された一時停止はその所有者のもとに残り、ウィンドウを閉じると、その間に`pause_game`が変わっていてもルート自身の一時停止が解除されます。
- シグナル：`screen_opened(screen)`、`screen_closed(screen)`。クエリ：`has_open_screens()`、`get_top_screen()`。

各ウィンドウシーンのルートは`UiScreen`（全画面の`Control`）を継承します。ウィンドウは自身を直接解放せず`request_close()`を呼び、`close_requested`を発火して`UiRoot`に閉じさせることで、スタックの整合性・フォーカス復元・一時停止状態を正しく保ちます。ライフサイクル遷移に応答するには`_screen_opened()`と`_screen_closed()`をオーバーライドします。`_screen_opened()`内で`request_close()`が呼ばれた場合、`open()`は古い`screen_opened`を発火せずに`null`を返します。

**ウィンドウを追加する：** コンテナでレイアウトしテーマでスタイル付けした`UiScreen`ルートのシーンを作成し、`UiRoot.open(scene)`で開きます。

## 設定

### GameSettings

`Settings`自動読み込み（`gdscript/settings/game_settings.gd`、`class_name GameSettings`）が設定の保存と適用を担います。

- キーは`StringName`定数（`GameSettings.LEDGE_GUARD = &"gameplay/ledge_guard"`など）になっており、`match`ブロックで扱えます。`/`より前の接頭辞が`ConfigFile`のセクション名になります。
- `DEFAULTS`がすべてのキーをデフォルト値および期待される型へ対応付けており、`user://settings.cfg`を手編集して型が合わなくなった値はデフォルトへフォールバックします。
- 公開API：`get_value(key)`、`set_value(key, value)`、`reset_to_defaults()`、`set_scene_defaults(values)`、および`changed(key, value)`シグナル。`set_scene_defaults()`により、保存済みの上書き値がない場合はシーンに設定したプロパティ値がデフォルトとして機能し、**すべてリセット**でもその値へ戻ります。
- 値は初回アクセス時（遅くともシーンノードより先の`Settings._ready()`）に`path`（`user://settings.cfg`）から遅延読み込みされ、設定ウィンドウを閉じたときとアプリ終了時に保存されます。`persistent = false`にするとディスク書き込みを無効化できます（自動テストがプレイヤーの設定を書き換えないようにするため使用）。
- `_OBSOLETE_KEYS`に列挙された廃止キーは読み込み時に自動で取り除かれます。
- エンジンおよびレンダリング設定（フルスクリーン、FPS上限、V-Sync、物理補間、UIスケール、言語、マスター音量、およびルートビューポートとレンダリングサーバーの`graphics/*`設定。これらのデフォルトは、プロジェクトとビューポートの起動時の値です）は`_apply_to_engine()`内で直接適用されます。シーン単位のプロパティは`gdscript/demo/settings_applier.gd`（ヒーロー・カメラ・HUD）および`gdscript/demo/image_settings_applier.gd`（`DemoImageSettings`：`image/*`設定と、太陽の影や環境エフェクトなど、グラフィックス設定のうちレベル側の部分を現在のレベルに適用）が適用します。
- 読み込み値やUIで編集した数値は`GRAPHICS_RANGES` / `IMAGE_RANGES`でクランプされ、不正な列挙選択肢は`GRAPHICS_CHOICES`によってデフォルトへフォールバックします。

**設定を追加する：**

1. `gdscript/settings/game_settings.gd`の`DEFAULTS`にキー定数とデフォルト項目を追加します。
2. `gdscript/ui/settings/settings_screen.tscn`にバインド済みコントロールを追加します（ウィンドウのスクリプト自体は編集不要です）。
3. `gdscript/demo/settings_applier.gd`でそのキーを適用し（`_capture_scene_defaults()`に初期シーン値も記録）、エンジンレベルの設定であれば`GameSettings._apply_to_engine()`で処理します。
4. UI文字列を`l10n/ui/*.po`に追加します（[翻訳](#翻訳)を参照）。

### 設定ウィンドウ

`gdscript/ui/settings/settings_screen.tscn` のタブは左から **操作**、**カメラ**、**キャラクター**、**インターフェース**、**表示**、**グラフィックス**、**映像**、**サウンド**、**ネットワーク**、**更新** の順に並びます。**ネットワーク** はネットワークモジュールがある場合にのみ表示され、**更新** は常に右端にあります。全項目の一覧は[設定](../settings.md)を参照してください。

`SettingGroup` は関連する項目を枠で囲み、先頭の行を見出しとして使います。枠はページの余白と行間に収まります。

- 自己バインド型のコントロールスクリプトが`GameSettings`と双方向同期します。
  - `SettingCheckButton`：真偽値のトグル。
  - `SettingOptionButton`：各選択肢の**Inspector**（インスペクター）項目IDへ対応付けた整数列挙（項目の並べ替えが可能）。
  - `SettingSlider`：書式付き`value_label`（`value_format`）、任意の`zero_text`（「即時」など）、およびレイアウトサイズを変えるスライダー向けの`apply_on_release`を備えた数値範囲。範囲と刻みは自身の`Range`プロパティで決まる。
  - `SettingLanguageButton`：読み込み済み翻訳から構築されるUI言語セレクター。
  - `SettingFramingButton`：`GameSettings.CAMERA_FRAMING_FOLDER`（`gdscript/player/framing/`）内の`OrbitCameraFraming`リソースから構築されるカメラプロファイルセレクター。
- 親機能がオフのときは従属コントロールが自動で暗くなり無効化されます（`_update_dependent_rows()`、`_update_render_controls()`、`GameSettings.supports_render_setting()`）：**横移動**なしの後退減速、ジャンプなしのジャンプの高さ、ダッシュなしのダッシュ下位項目、疲労なしのスタミナ持続時間、スイッチなしのカメラ追従時間およびピッチ角・高さ目標、浮遊中の足音、無効時のグロー/霧/影/SSAO/ボリュームフォグの下位項目、FSR 2.2有効時のTAA、バイリニア時のFSRシャープネス、および現在のレンダラーで非対応の効果。
- `DemoUiRoot`は開閉をまたいで選択中タブと各タブのスクロール位置を保持し（`get_view_state()` / `restore_view_state()`）、スクロール位置を飛ばさずに最初の表示行へフォーカスします。**グラフィックス**と**映像**ではリアルタイムの見た目変化が見やすいよう暗い背景幕を非表示にします。
- 各ページは`ScrollContainer`内に収まっており（`TabContainer`の`custom_minimum_size.y = 440`）、項目の多いタブ（**カメラ**、**キャラクター**）も100%スケールで画面内でスクロールします。
- **すべてリセット**は`reset_to_defaults()`を呼びます。ウィンドウを閉じると`user://settings.cfg`へ書き出されます。
- V-Syncのヒント文字列にはモニターのリフレッシュレートが動的に挿入されます。

### UIスケール

**設定（F10）→ インターフェース → UIスケール**はルートウィンドウの`content_scale_factor`を設定します。`display/window/stretch/mode = "canvas_items"`との組み合わせにより、3Dレンダリングに触れずにすべての2D UIを拡大縮小します（`100%`が作成時サイズ、`50%`が半分）。マウスでスライダーをドラッグしている間はスライダーがポインターの下で動かないよう離した時点で適用され（`apply_on_release`）、キーボードとマウスホイールによる操作は即座に適用されます。

## HUD

| `gdscript/main.tscn`のノード | スクリプト | 表示内容 |
|---|---|---|
| `Hud` | —（`CanvasLayer`） | ゲーム画面に重なるインターフェース。画面下部の固定された段に並ぶ：下から順にスタミナバー、アクションプロンプト、字幕。ほかの要素が表示されているかどうかに関係なく各段は位置を保つため、アクションプロンプトが現れたり消えたりしても何も動かない |
| `DebugPanels/Dock` | `DebugPanelDock`（`Container`） | 画面の隅に分けて配置されるデモのデバッグパネル：`Controls`（操作ヒント、左上）、`FpsCounter`（毎秒のフレーム数とフレーム時間、右上、一時停止中も更新）、`CharacterState`（`GroundCharacter.get_debug_facts()`と`get_debug_log()`）とその下の`InteractablesState`（どちらもデフォルトでは非表示）。ネットワークゲームでは右下にそのパネルが加わる。`Hud`より下の専用レイヤー上（`layer = 0`）にあるため、レベル切り替え中に`Hud`が隠れてもパネルは画面に残る。パネルの配置領域は字幕の段より上で終わり、1行を超える字幕はパネルの上に描画される |
| `Hud/DiscoveryToast` | `DiscoveryToast`（`Label`） | `PointOfInterest`に初めて入ったとき`show_time`（3.5秒）の間「発見：…」を表示。`points_of_interest`グループ経由で場所を自動検出し（`watch_added_places`が`true`のときは動的読み込みレベルにも対応）、自身の3Dワールド内へ限定する（`own_world_only = true`で同居するサーバー側レベルを黙らせる）。必要なら`show_discovery(title)`を手動呼び出し可能 |
| `Hud/StaminaBar` | `StaminaBar`（`ProgressBar`） | スタミナが満タンを下回ると表示され、疲労中はテーマバリエーション`StaminaBarExhausted`へ切り替わり、満タン復帰後に0.6秒かけてフェードアウト |
| `Hud/Subtitles` | `SubtitleDisplay`（`PanelContainer`、`gdscript/ui/subtitle_display.gd`） | 画面下部中央の時間付きセリフ行（`display_time = 5 s`）。翻訳済みの話者名（`%s: %s`）付きで、アクションプロンプトの上の固定された段に表示され、長い行は同じ下端から上へ伸びる。`main.gd`がレベル内キャラクターの`speech_requested`シグナルを`show_line()`へ接続し、レベル切り替え時にクリアする |
| `Hud/ActionPrompt` | `ActionPrompt`（`Control`、`gdscript/ui/action_prompt.gd`） | スタミナバーの上に表示される単一のアクティブなアクションプロンプト。`interact`キーバッジと翻訳済みラベル（「<場所>へテレポート」や「レバーを引く」など）を表示する。Eの押下（修飾キー併用時も可）または左ボタンクリックでそのソースだけを確定する（`confirmed(source)`）。Space（スペース）で引き続きジャンプできるようキーボードフォーカスは奪わない |

`LoadingScreen`（`gdscript/main.tscn`、`addons/iso_orbit/levels/`由来）は`Hud`とは別ノードであり、レベル遷移中はビューポート全体を覆います（[ローディング画面](levels.md#ローディング画面)を参照）。`LoadingScreen`が背景フレームをキャプチャする間だけ`Hud`が一時的に隠れ、その背後で復帰します。

`Controls`は`ControlsHint`（`DemoControlsHint`、`gdscript/demo/controls_hint.gd`）のデータを表示します。`lines`に含まれる各操作（`DemoHintLine`リソース）ごとに、現在割り当てられているキーを埋め込んだ翻訳済みの行を表示し（[文章内のキー名](#文章内のキー名)を参照）、その下に実際の速度（`GroundCharacter.get_move_speed()`）を、クリック移動中は`NavigationMover.get_distance_left()`による残り経路距離とともに表示します。`settings_applier.gd`は無効な機能の行をオフにします（`set_line_shown()`）。オフにした行は空白として残るため、パネルのサイズは変わりません。

操作ヒント、FPSカウンター、経路線、キャラクター状態モニターの表示は**設定（F10）→ インターフェース**で切り替えられます。

## テーマ

`shared/ui/ui_theme.tres`（`gui/theme/custom`）が`theme_type_variation`を通じてデモの全ウィンドウとHUD要素をスタイル付けしています：`WindowPanel`、`WindowLayout`、`TabPage`、`SettingsList`、`HintLabel`、`FpsCounter`、`DiscoveryToast`、`StaminaBar`、`StaminaBarExhausted`、`KeyBadge`、`TravelButton`、`SubtitlePanel`、`SubtitleText`。`LoadingScreen`はどのプロジェクトでも一貫した見た目になるよう、`addons/iso_orbit/levels/`内に自己完結型の`loading_screen_theme.tres`を同梱しています。

## 翻訳

シーンとスクリプトは英語で記述されています。翻訳は`l10n/ui/<locale>.po`のgettext `.po`ファイルとして用意され、**Project → Project Settings → Localization → Translations**（プロジェクト → プロジェクト設定 → ローカライズ → 翻訳、`internationalization/locale/translations`）に登録されています。**設定（F10）→ インターフェース → 言語**（`interface/language`、デフォルトは英語）を切り替えると`TranslationServer.set_locale()`が呼ばれ、再起動なしで即座にUIが更新されます。

文字列が翻訳される仕組み：

- **シーンに記述したテキスト：** Godotが自動翻訳します（`Label`、`Button`、`CheckButton`、`OptionButton`の項目、ツールチップ、タブ名、NPC・ポータルの`Label3D`看板、`auto_translate_mode`経由の`LoadingScreen`タイトル）。
- **スクリプトで組み立てるテキスト：** `tr()`を使い（発見バナー、`"Teleport to %s"`のようなアクションプロンプト、書式付きスライダー単位、V-Syncヒント、操作ヒントの各行）、組み立て済み文字列をGodotが二重翻訳しないよう`auto_translate_mode = AUTO_TRANSLATE_MODE_DISABLED`にしたうえで`NOTIFICATION_TRANSLATION_CHANGED`時に再構築します。
- **言語名：** `GameSettings.LOCALE_NAMES`（エイリアス`SettingLanguageButton.NATIVE_NAMES`）により各言語の現地表記（`"English"`、`"Русский"`など）のまま表示します。

`LanguagePrompt`（`CanvasLayer`、`gdscript/ui/language_prompt.tscn`、`gdscript/ui/language_prompt.gd`）は、任意のシーンへ配置できる再利用可能な初回起動用の言語セレクターです。`enabled`と`auto_show`がオンのとき（`gdscript/main.tscn`と同様のデフォルト設定）、`interface/language_chosen`が`false`であれば`_ready()`で開き、`LanguagePrompt.detect_system_locale()`でOSのロケールに初期フォーカスを当て、`pause_tree`が`true`の間はシーンツリーを一時停止し、`remember_choice`が`true`なら選択を保存します。独自の起動フローを制御するシーン（`gdscript/boot.tscn`、`gdscript/network/net_launcher.tscn`）では`auto_show`と`pause_tree`をオフにし、`prompt_if_needed()`を呼んで`completed(locale)`を待ってから続行します（そのためランチャーは初回DTLS確認ダイアログを翻訳済みの状態で開けます）。

**新しい言語を追加する：**

1. `l10n/ui/ru.po`を`l10n/ui/<locale>.po`へコピーし、`Language`および`Plural-Forms`ヘッダーを更新して、すべての`msgstr`を翻訳します（Poeditなどを使用）。
2. その`.po`ファイルを**Project → Project Settings → Localization → Translations**（プロジェクト → プロジェクト設定 → ローカライズ → 翻訳）へ登録します。
3. `gdscript/settings/game_settings.gd`の`LOCALE_NAMES`へ現地表記の言語名を追加します。
4. `tests/localization_checks.gd`を実行し、訳抜け、不要項目、壊れた`{action}`トークンがないか確認します。

**新しいUI文字列を追加する：** 英語で記述し（入力名には`{action}`トークンを使用）、すべての`l10n/ui/*.po`へ対応する`msgid` / `msgstr`項目を追加します。コード内の`tr()`呼び出しにのみ存在する文字列であれば、`tests/localization_checks.gd`の`SCRIPT_STRINGS`にも登録してください。

### 文章内のキー名

テンプレート文字列に物理キーを直接書き込まず、**Input Map**（インプットマップ）のアクション名を波括弧で埋め込むことで、キー割り当てを変更してもラベルが常に正確に保たれます。たとえば`{sprint} — run faster`は「Shift：速く走る」と表示され、`sprint`をCtrlに割り当てると「Ctrl：速く走る」になります。`InputNames`（`addons/iso_orbit/ui_screens/`）は次の3種類のトークン形式を整形します。

- `{action}`：`action`に割り当てられた最初のキーまたはマウスボタンを、プレイヤーの現在のキーボード配列（QWERTYやロシア語配列ではW、AZERTYではZ）と修飾キー（`Ctrl+S`）、または短いマウス名（「左ボタン」「右ボタン」「中ボタン」「ホイール上」）で表示します。左右いずれかの修飾キーに限定した物理バインドでは左右を明記し（Ctrl+右Shift）、論理バインドでは区別しません。記号を入力するキーはその記号（「[」「;」）で、テンキーのキーは「Num」に記号または名前を添えて（「Num +」「Num Enter」）表示します。ゲームパッドにのみ割り当てられたアクションは、操作部をその位置で示します（「Bottom action」「Left stick up」）。
- `{a/b}`：複数のアクションを`/`で連結します（`{move_left/move_right}` → `"A/D"`）。修飾キーなしで対になったホイール上とホイール下のアクションは「ホイール」にまとめられます。
- `{a+b+c+d}`：1文字のキー名を連結します（`{move_forward+move_left+move_back+move_right}` → `"WASD"`）。それ以外は`/`で繋ぎます。
- イベントが1つもないアクションは「未割り当て」と表示されます。未知のアクション名は誤記に気付きやすいよう生の`{token}`のまま残り、`/`と`+`を混在させたトークンも同様です。

マウス名（`InputNames.get_mouse_names()`）、ゲームパッド名（`InputNames.get_gamepad_names()`）、`"Space"`などのエンジンのキー名、`"Unbound"`、`"Left %s"`、`"Right %s"`、`"Num %s"`は、メッセージコンテキスト`input`（`InputNames.CONTEXT`。`msgid`の前に置く`msgctxt "input"`行）で`l10n/ui/*.po`を通じてローカライズされます。そのため、インターフェースの文言と同じ名前のキー（Home、Back）がその文言として翻訳されることはありません。デモは表示する名前を翻訳しています（たとえばロシア語では`"ЛКМ"`、`"Пробел"`、`"Правый Shift"`、日本語では「左ボタン」「スペース」「右Shift」）。一般的なキーラベルはロケールを問わず一貫して表示されます。すべての翻訳で`{action}`トークンをそのまま残す必要があります（`tests/localization_checks.gd`が検証します）。

トークンが展開される場所：

- **`ActionTexts`ノード：** 親ノード（または`root`）配下の子孫を走査し、テキスト、ツールチップ、選択肢の項目にトークンを含む（原文またはその翻訳に含む）コントロールのテンプレートをキャッシュし、それらのテキストをコントロール自身と同じ方法（`atr()`）で翻訳したうえでキー名を埋め込んで設定します。起動時、言語変更時、プレイヤーがキーボード配列を切り替えたときに再整形します（`settings_screen.tscn`で使用）。コントロールは自身の翻訳を保つため、そのスクリプト内の`tr()`も引き続き機能します。完成したテキストが偶然翻訳内の別のメッセージと一致した場合は、そのコントロールを名指しする警告が出ます。トークンを含まないコントロールには触れず、編集可能な`LineEdit`と`TextEdit`の本文はユーザー入力を保ったままツールチップとプレースホルダーだけを更新します。スクリプトがテキストを書き込むコントロールは`ActionTexts.IGNORE_GROUP`グループ（`action_texts_ignore`。子孫も対象）に入れ、そのスクリプト内で整形してください。実行中に`InputMap`を編集した後は`get_tree().call_group(ActionTexts.GROUP, &"refresh")`を呼びます（一時停止中でも動作します）。
- **直接コード呼び出し：** 完全な文字列には`InputNames.format(tr(text))`、単一バッジには`InputNames.of_action(&"interact")`を呼びます（`ActionPrompt`はリフレッシュ時にバッジが更新されるよう`ActionTexts.GROUP`へ参加しています）。`DemoControlsHint`はパネルが読み取るたびにこの方法で各行を整形するため、キー割り当ての変更は次の読み取り時に反映されます。
- **`LoadingScreen`のヒント：** `gdscript/main.gd`が`LoadingScreen.tip_format = InputNames.format`を設定し、`LoadingScreen`を`ActionTexts.GROUP`へ登録しています（`LoadingScreen.refresh()`がタイマーをリセットせず表示中のヒントを更新）。`levels`は`ui_screens`に依存しないため、`tip_format`が未設定の場合は翻訳済みヒントをそのまま表示します。

起動前に**Project → Project Settings → Input Map**（プロジェクト → プロジェクト設定 → インプットマップ）で行った変更は自動で反映され、実行中に`InputMap`へ行った変更は`ActionTexts.GROUP`のrefreshを呼んだ直後に反映されます。

---

*このページは Iso & Orbit 2.0.0 に対応しています。*
