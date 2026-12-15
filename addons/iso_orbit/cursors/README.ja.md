<!-- translation of addons/iso_orbit/cursors/README.md @ ebd8f37453c0 -->
# カーソル

[← ドキュメント目次（デモリポジトリ）](../../../docs/ja/index.md)

[English](README.md) · [Español](README.es.md) · **日本語** · [Português (Brasil)](README.pt_BR.md) · [Русский](README.ru.md) · [Türkçe](README.tr.md) · [简体中文](README.zh_CN.md)

> これは[英語の原文](README.md)の翻訳です。内容が異なる場合は、英語版が正しいものとします。

Godot標準の`Input.CursorShape`スロットへ割り当てる、DPI対応の静的・アニメーション対応ハードウェアマウスカーソルです。**Inspector**（インスペクター）で再利用可能な`CursorStyle`リソースを作成し、`CursorController`で形状を紐づけるだけで、任意のゲームプレイノードやUIノードから通常の`Input.set_default_cursor_shape()`や`Control.mouse_default_cursor_shape`によってカーソルを切り替えられます。

Iso & Orbitの一部です。Godot 4.7.2と4.8で動作確認済みです。MITライセンス（`LICENSE`を参照）。

## 内容

| ファイル | クラス | 役割 |
|---|---|---|
| `cursor_style.gd` | `CursorStyle`（`Resource`） | `frames`、`fps`、`hotspot`、`base_size`、`loop`、`AtlasTexture`領域切り出し、インポート済みテクスチャのピクセルからの16〜256 pxへのクランプ付きベイクを備えた静的（1フレーム）またはアニメーション（複数フレーム）カーソル定義 |
| `cursor_binding.gd` | `CursorBinding`（`Resource`） | **Inspector**（インスペクター）編集向けの、型付き`Input.CursorShape`と`CursorStyle`の対応エントリ |
| `cursor_controller.gd` | `CursorController`（`Node`） | ベイク済みカーソルを`Input.CursorShape`スロットへ登録し、ウィンドウがある画面の表示倍率に追従し（macOSは論理ポイント）、`cursor_scale`と表示倍率の変更に反応し、VRAM圧縮されたフレームについて警告し、アニメーション形状はアクティブな間だけ更新する |

単体で動作し、他のアドオンは不要です。標準の`Input.CursorShape`スロットを介するため、`addons/iso_orbit/interactables/`およびすべてのUIコントロールと疎結合で動作します（アダプター不要）。

## セットアップ

1. このフォルダーを`res://addons/iso_orbit/cursors/`にコピーします。
2. 1つ以上の`CursorStyle`リソース（`.tres`）を作成します：
   - 静的カーソルなら`frames`に`Texture2D`を1枚、アニメーションカーソルなら複数フレーム（または`AtlasTexture`の切り出し）を追加します。
   - 最初の元フレーム基準のピクセル単位で`hotspot`を設定し、`base_size`（既定は倍率100%・DPI 1.0で48 px）とアニメーション用の`fps`／`loop`を指定します。
   - カーソル画像はミップマップなしの**Lossless**としてインポートします（**Import**（インポート）ドック：**Compress → Mode**をLossless、**Mipmaps → Generate**をオフ）。ハードウェアカーソルはテクスチャのピクセルをそのまま使うため、VRAM圧縮されたフレームはくっきりした輪郭を失います。そのようなフレームがあると`CursorController`が警告します。
3. メインシーンに`CursorController`ノードを追加し、`bindings`に`CursorBinding`エントリを加えて、各`Input.CursorShape`スロットと`CursorStyle`を紐づけます。
4. 必要に応じてユーザー用の倍率スライダーを`CursorController.cursor_scale`（0.5〜2.5）に接続します。変更するとベイク済みフレームキャッシュが即座に再構築されます。

マウスのキャプチャ中に `pin_cursor(shape, point)` を呼ぶと、カーソルのホットスポットを指定したビューポート座標に固定できます。ハードウェアカーソルと同じフレームと倍率を使います。キャプチャの解除時には `unpin_cursor()` を呼びます。マウスのキャプチャはゲーム側で管理します。

## パフォーマンスとプラットフォーム上の注意

- フレームは`CursorController`初期化時、または`cursor_scale`・DPI・紐づけた`CursorStyle`の変更時に1度だけ`ImageTexture`へ事前スケーリングされるため、`_process`での毎フレーム割り当てはゼロです。
- 紐づけられたすべてのスタイルが単一フレームの場合、`_process`は無効になります。ただしWindowsでは、`DPI_CHECK_INTERVAL`（0.5 s）ごとに表示倍率を確認するため無効になりません。
- コントローラーはツリーに入るたびに自身のカーソルを登録し、ツリーから出るときにそれらを解除するため、ゲーム側で別の親ノードの下へ移動できます。
- アニメーションスタイルは紐づけ先の`Input.CursorShape`がアクティブな間のみ進行し（`Input.get_current_cursor_shape()`）、フレーム番号が実際に変わったときだけ`Input.set_custom_mouse_cursor()`を呼びます。形状が変わるとアニメーションタイマーはリセットされます。
- ハードウェアカーソル画像は物理ピクセルで扱われるため、`CursorController`はそのサイズに表示倍率（`resolve_dpi_scale()`）を掛けます。Windowsでは、これはウィンドウがある画面のDPIを96で割った値です（150%なら1.5）。Windowsはこの値の変化を通知しないため、コントローラーは1秒に2回これを確認し、ウィンドウが別の倍率の画面へ移るとカーソルをベイクし直します。Wayland、Android、Webは画面の倍率を報告しますが、X11は報告しないため、X11ではカーソルは元のサイズのままです。macOSではハードウェアカーソルが論理ポイントで指定されRetinaディスプレイではOS側が拡大するため、追加の倍率は掛けません。最終的なカーソルの各辺は常に16〜256 pxに収められます。

## テストと範囲

デモリポジトリでは、`tests/run_checks.gd -- cursors`を実行します（コマンドは`docs/ja/testing.md`を参照）。

`DisplayServer.cursor_get_shape()`が常に`CURSOR_ARROW`を返すヘッドレス環境でテストする場合は、アクティブ形状を`CursorController.step_animation(delta, shape)`へ渡すか、`CursorController.active_shape_override`を設定してください。

---

*このページは Iso & Orbit 2.0.0 に対応しています。*
