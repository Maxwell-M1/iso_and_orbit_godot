<!-- translation of addons/iso_orbit/cursors/README.md @ e48178ae07dc -->
# カーソル

[← ドキュメント目次（デモリポジトリ）](../../../docs/ja/index.md)

[English](README.md) · [Español](README.es.md) · **日本語** · [Português (Brasil)](README.pt_BR.md) · [Русский](README.ru.md) · [Türkçe](README.tr.md) · [简体中文](README.zh_CN.md)

> これは[英語の原文](README.md)の翻訳です。内容が異なる場合は、英語版が正しいものとします。

Godot標準の`Input.CursorShape`スロットへ割り当てる、DPI対応の静的・アニメーション対応ハードウェアマウスカーソルです。**Inspector**（インスペクター）で再利用可能な`CursorStyle`リソースを作成し、`CursorController`で形状を紐づけるだけで、任意のゲームプレイノードやUIノードから通常の`Input.set_default_cursor_shape()`や`Control.mouse_default_cursor_shape`によってカーソルを切り替えられます。

Godot 4.7向けIso & Orbitの一部です。MITライセンス（`LICENSE`を参照）。

## 内容

| ファイル | クラス | 役割 |
|---|---|---|
| `cursor_style.gd` | `CursorStyle`（`Resource`） | `frames`、`fps`、`hotspot`、`base_size`、`loop`、`AtlasTexture`領域切り出し、可逆WebPデコード、16〜256 pxへのクランプ付きベイクを備えた静的（1フレーム）またはアニメーション（複数フレーム）カーソル定義 |
| `cursor_binding.gd` | `CursorBinding`（`Resource`） | **Inspector**（インスペクター）編集向けの、型付き`Input.CursorShape`と`CursorStyle`の対応エントリ |
| `cursor_controller.gd` | `CursorController`（`Node`） | ベイク済みカーソルを`Input.CursorShape`スロットへ登録し、画面DPI（Windows/Linuxは物理倍率、macOSは論理ポイント）を調整し、`cursor_scale`と`NOTIFICATION_WM_DPI_CHANGE`に反応して、アニメーション形状はアクティブな間だけ更新する |

単体で動作し、他のアドオンは不要です。標準の`Input.CursorShape`スロットを介するため、`addons/iso_orbit/interactables/`およびすべてのUIコントロールと疎結合で動作します（アダプター不要）。

## セットアップ

1. このフォルダーを`res://addons/iso_orbit/cursors/`にコピーします。
2. 1つ以上の`CursorStyle`リソース（`.tres`）を作成します：
   - 静的カーソルなら`frames`に`Texture2D`を1枚、アニメーションカーソルなら複数フレーム（または`AtlasTexture`の切り出し）を追加します。
   - 最初の元フレーム基準のピクセル単位で`hotspot`を設定し、`base_size`（既定は倍率100%・DPI 1.0で48 px）とアニメーション用の`fps`／`loop`を指定します。
3. メインシーンに`CursorController`ノードを追加し、`bindings`に`CursorBinding`エントリを加えて、各`Input.CursorShape`スロットと`CursorStyle`を紐づけます。
4. 必要に応じてユーザー用の倍率スライダーを`CursorController.cursor_scale`（0.5〜2.5）に接続します。変更するとベイク済みフレームキャッシュが即座に再構築されます。

## パフォーマンスとプラットフォーム上の注意

- フレームは`CursorController`初期化時、または`cursor_scale`・DPI・紐づけた`CursorStyle`の変更時に1度だけ`ImageTexture`へ事前スケーリングされるため、`_process`での毎フレーム割り当てはゼロです。
- 紐づけられたすべてのスタイルが単一フレームの場合、`_process`は自動的に無効になります。
- アニメーションスタイルは紐づけ先の`Input.CursorShape`がアクティブな間のみ進行し（`Input.get_current_cursor_shape()`）、フレーム番号が実際に変わったときだけ`Input.set_custom_mouse_cursor()`を呼びます。形状が変わるとアニメーションタイマーはリセットされます。
- WindowsおよびLinuxではハードウェアカーソル画像が物理ピクセルで扱われるため、`CursorController`は`DisplayServer.screen_get_scale()`を掛けます。macOSではハードウェアカーソルが論理ポイントで指定されRetinaディスプレイではOS側が拡大するため、追加のDPI倍率は掛けません。最終的なカーソルの各辺は常に16〜256 pxに収められます。

## テストと範囲

デモリポジトリでは、`tests/run_checks.gd -- cursors`を実行します（コマンドは`docs/ja/testing.md`を参照）。

`DisplayServer.cursor_get_shape()`が常に`CURSOR_ARROW`を返すヘッドレス環境でテストする場合は、アクティブ形状を`CursorController.step_animation(delta, shape)`へ渡すか、`CursorController.active_shape_override`を設定してください。

---

*このページは Iso & Orbit 2.0.0 に対応しています。*
