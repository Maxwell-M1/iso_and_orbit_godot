<!-- translation of addons/iso_orbit/debug_panels/README.md @ 5c3fd8eeda5d -->
# デバッグパネル

[← ドキュメント目次（デモリポジトリ）](../../../docs/ja/index.md)

[English](README.md) · [Español](README.es.md) · **日本語** · [Português (Brasil)](README.pt_BR.md) · [Русский](README.ru.md) · [Türkçe](README.tr.md) · [简体中文](README.zh_CN.md)

> これは[英語の原文](README.md)の翻訳です。内容が異なる場合は、英語版が正しいものとします。

ノード、エンジン、または自分のコードが報告する内容をゲーム画面の上に表示するパネルです。構成はリソースで定義し、行をまとめたセクション、チップ、バー、グラフ、テーブル、ログの末尾の行を並べます。レイアウトは**Inspector**（インスペクター）でライブプレビューを見ながら編集する`.tres`ファイルです。各値はデータ内の位置を名前で指定するため、同じ形のデータであれば、どのソースでも同じレイアウトで表示できます。パネルは値が変わってもサイズを保ち、更新と更新の間は処理コストがかからず、UIスケールにかかわらず画面上の文字サイズを保ちます。

Iso & Orbitの一部です。Godot 4.7.2と4.8で動作確認済みです。MITライセンス（`LICENSE`を参照）。

## 内容

| ファイル | クラス | 役割 |
|---|---|---|
| `debug_panel.gd` | `DebugPanel`（`Control`） | `refresh_seconds`ごとにノード（`source_node`、必要に応じて`source_method`）、エンジン、または`set_data()`からデータを読み取り、`layout`を`style`で描画する。`toggle_action`、`preview()`、`get_missing_paths()` |
| `debug_panel_layout.gd` | `DebugPanelLayout`（`Resource`） | パネルのウィジェットを上から順に並べたもの。任意の数のパネルで共有できる |
| `debug_panel_widget.gd` | `DebugPanelWidget`（`Resource`） | ウィジェットの基底クラス。`path`で、データのうちそのウィジェットが扱う部分を指定する |
| `debug_panel_section.gd`、`debug_panel_row.gd` | `DebugPanelSection`、`DebugPanelRow`（`Resource`） | 見出しの下に並ぶ行。各行はラベルとセルからなり、列ごとに揃えて表示される |
| `debug_panel_cell.gd` | `DebugPanelCell`（`Resource`） | セルの基底クラス：データ内の`path`、`warn_at`と`bad_at`を伴う`judge`（`HIGH_IS_BAD`、`LOW_IS_BAD`）、`negative_unknown` |
| `debug_panel_value.gd` | `DebugPanelValue`（`Resource`） | 値をテキストとして表示する：`format`、`scale`、`unit`、固定幅の表示枠（`sample`、`clip`）、特定のテキストに割り当てる`colors` |
| `debug_panel_bar.gd` | `DebugPanelBar`（`Resource`） | 数値を`min_value`から`max_value`までの範囲で、固定の長さ`length`のバーとして表示する |
| `debug_panel_chips.gd` | `DebugPanelChips`（`Resource`） | 色付きの枠に入れた値を横に並べる。状態や名前の表示向け |
| `debug_panel_graph.gd` | `DebugPanelGraph`（`Resource`） | 直近`samples`回の更新にわたる数値の推移。判定のしきい値を横線で描く |
| `debug_panel_table.gd`、`debug_panel_column.gd` | `DebugPanelTable`、`DebugPanelColumn`（`Resource`） | 配列の要素ごとに1行（たとえばプレイヤーごとに1行）、最大`max_rows`行 |
| `debug_panel_log.gd` | `DebugPanelLog`（`Resource`） | テキストのリストの最後の`lines`行。最新の行が一番下に来て、各行は`length`の幅で切り詰められる |
| `debug_panel_style.gd`、`default_style.tres` | `DebugPanelStyle`（`Resource`） | 文字サイズ（`size`：画面のピクセル単位のTiny、Small、Medium、Large）、フォント、細字にするサイズと背景なしにするサイズ、色。独自のスタイルを持たないすべてのパネルが共有するスタイル |
| `debug_panel_dock.gd` | `DebugPanelDock`（`Container`） | 各パネルを、それぞれが指定した隅（`DebugPanel.dock_corner`）に互いに重ならないよう配置する |
| `layouts/frame_time.tres` | — | 既成のレイアウト：`source`がエンジンのパネル向けに、毎秒のフレーム数とフレーム時間を判定付きで表示する |
| `editor/` | — | エディタープラグイン：レイアウトの**Inspector**（インスペクター）上部に表示されるプレビューと、編集中のシーン内にあるパネルのプレビュー（編集、元に戻す、やり直しのたびに再描画される） |

単体で動作し、他のアドオンは不要です。モジュールは自身の状態をデータとして公開し（Iso & Orbitのパッケージは`get_debug_facts()`と`get_debug_log()`を提供します）、パネルはそれをパスで読み取ります。そのため、どのモジュールもこのパッケージに依存しません。

## セットアップ

1. このフォルダーを`res://addons/iso_orbit/debug_panels/`にコピーします。エディターでプレビューを使うには、**Project → Project Settings → Plugins**（プロジェクト → プロジェクト設定 → プラグイン）で**Iso & Orbit – Debug panels**を有効にします。ゲーム内のパネルはこのプラグインがなくても動作します。
2. `DebugPanelLayout`リソースを作成し、`widgets`にウィジェットを追加します。`DebugPanelValue`と`DebugPanelBar`のセルからなる行を持つ`DebugPanelSection`、`DebugPanelChips`、`DebugPanelGraph`、列を持つ`DebugPanelTable`、`DebugPanelLog`のいずれかです。各セルには値の`path`と、最も幅の広い値と同じ幅の`sample`を設定します。編集中は、**Inspector**（インスペクター）上部のプレビューに、これらのサンプルを使ったレイアウトが表示されます。
3. `CanvasLayer`の下に`DebugPanel`を追加し、`layout`とデータの取得元を設定します：
   - `source`が`NODE`の場合：`source_node`を指定し、データ（通常は辞書）を返すそのノードのメソッドを呼ぶなら`source_method`も指定します。メソッドを指定しない場合、セルはノードのプロパティを読み取ります。
   - `source`が`ENGINE`の場合：`fps`、`frame_ms`、`frame_ms_max`、`process_ms`、`physics_ms`、`draw_calls`、`primitives`、`objects_drawn`、`objects`、`nodes`、`orphan_nodes`、`memory_mib`、`video_mib`を読み取れます（`layouts/frame_time.tres`は最初の2つを読み取ります）。
   - `source`が`CODE`の場合：パスで読み取る任意の値を渡して`set_data()`を呼びます。
4. ゲームのパネルは、ゲームより上にある`CanvasLayer`上で画面全体に広げた`DebugPanelDock`（アンカーのプリセット**Full Rect**（Rect全面））に入れ、各パネルの`dock_corner`を選びます。パネルが1つだけなら、代わりにそのパネルを隅にアンカーし、拡大方向をその隅から離れる向きにしてもかまいません。
5. 必要に応じて、**Input Map**（インプットマップ）のアクションをパネルの`toggle_action`に設定します。複数のパネルで1つのアクションを共有できます。

## データ内のパス

パスは、辞書のキー、配列のインデックス、オブジェクトのプロパティを`/`でつないだものです（例：`slots/0/round_trip_ms`）。負のインデックスは末尾から数え、`()`で終わる部分はそのメソッドを引数なしで呼び出します。ウィジェットの`path`は、データのうちそのウィジェットが扱う部分の起点です。そのため、ノードを表示するパネルでは、あるセクションに`get_debug_facts()`を、ログに`get_debug_log()`を指定できます。同じメソッドを指定するウィジェットがいくつあっても、各メソッドは1回の更新につき1回だけ呼ばれます。データにない値は`?`（`DebugPanelCell.UNKNOWN_TEXT`）と表示されます。`negative_unknown`を設定したセルの負の数も同様で、「まだ計測していない」ことを-1で表すデータに使います。`get_missing_paths()`は、現在のデータで何も見つからないパスを列挙するため、レイアウトをそのソースと照合するチェックに使えます。

## サイズ、色、ドック

- 文字サイズは画面のピクセル単位で、UIスケールやウィンドウのサイズを変えても変わりません。共有スタイル（`default_style.tres`）は、独自のスタイルを持たないすべてのパネルに共通の`size`を1つ持つため、設定ウィンドウから全パネルのサイズを一度に変更できます：Tiny 14 px、Small 15 px、Medium 19 px（録画した動画でも読める大きさ）、Large 24 px（`tiny_px`などで設定）。どのサイズでも、文字は通常の太さでパネルの背景の上に表示されます。`thin_sizes`と`bare_sizes`を使うと、そのサイズの文字を細くしたり、背景の代わりに文字の下に影を付けた背景なしの表示にしたりできます。
- `font`を指定しない場合、スタイルはコンピューター上で最初に見つかった等幅フォント（`SYSTEM_FONTS`）を使うため、数字の位置がずれません。判定される値には`good_color`、`warn_color`、`bad_color`のいずれかが付きます。ただし、値の`colors`に列挙された特定のテキストの色が優先されます。
- `DebugPanelDock`は、各隅のパネルをその隅から列状に並べます。上の隅からは下へ、下の隅からは上へ積み重ねます。同じ辺にある2つの隅は列を共有し、パネルは収まる余地のある最初の列に入ります。非表示のパネルは場所を取りません。余地がなくなってもドックからはみ出すパネルはなく、反対側の端を越えてしまう列はその端に揃えて置かれ、手前の列の上に重なります。間隔は`margin`と`gap`で設定します。ドックはマウス入力を透過します。

## パフォーマンスと動作

- パネルは`refresh_seconds`ごと（デフォルトは0.25 s。実時間で計り、ゲームの一時停止中も読み取る）にデータを読み取り、テキストまたは色が変わったときだけ再描画します。非表示のパネルは何も読み取りません。
- 各値には固定幅の表示枠があるため、値が変わってもパネルのサイズは変わりません。枠より幅の広い値はパネルを広げ、その幅はパネルが非表示になるまで保たれます。テーブルはそれまでに表示した最大行数の高さを保ち、ログの高さは常に`lines`行分です。
- ラベル、見出し、値は渡されたとおりに表示され、パネルは何も翻訳しません。翻訳済みのテキストを表示するソースは、自分で翻訳します。
- パネルはマウス入力を透過するため、ゲームへのクリックを奪うことはありません。

## テストと範囲

デモリポジトリでは、`tests/run_checks.gd -- debug_panels`を実行します（コマンドは`docs/ja/testing.md`を参照）。デモでは、フレームレート、キャラクターの状態、インタラクト可能オブジェクト、操作ヒント、そしてネットワークゲームではプレイヤーとサーバーのパネルを、この方法で表示しています（`gdscript/demo/*_layout.tres`、`gdscript/network/net_*_layout.tres`）。

---

*このページは Iso & Orbit 2.0.1 に対応しています。*
