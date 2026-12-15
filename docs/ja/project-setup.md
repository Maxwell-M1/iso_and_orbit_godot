<!-- translation of docs/en/project-setup.md @ 83a1f5fee103 -->
# プロジェクトのセットアップ

[← ドキュメント目次](index.md)

> これは[英語の原文](../en/project-setup.md)の翻訳です。内容が異なる場合は、英語版が正しいものとします。

フレームワークのコンポーネントが`project.godot`とシーンに期待する設定をすべてまとめています。個別のアドオンだけを別プロジェクトへ移す場合は、使用するアドオンに必要な項目だけをコピーしてください。

完成済みのヒーローを移植する場合は、まず[デモのヒーローを移植する](integration.md#デモのヒーローを自分のプロジェクトへ移植する)の手順を進めてください。そこでは移動・カメラ・ダッシュ・ジャンプの**Input Map**（インプットマップ）アクション、一致するナビゲーション設定、整合した物理レイヤーが必要になります。デモの自動読み込み、UIテーマ、翻訳、表示設定、レベルシステムはすべて任意です。

## 物理レイヤー

任意のレイヤー名は**Project → Project Settings → General → Layer Names → 3D Physics**（プロジェクト → プロジェクト設定 → 一般 → レイヤー名 → 3D物理）で設定できます（実行時の衝突に影響するのはレイヤー番号だけです）：

| レイヤー | 名前 | 配置するもの | 参照する側 |
|---|---|---|---|
| 1 | `world` | 地面、壁、小道具、山、レベルの静止NPC | 左ボタンクリックのレイキャスト（`PointClickMoveInput.ground_mask`）、プレイヤーと巡回ボディ、`LedgeGuard`（`floor_mask = 0`はボディのマスクを継承）、`CameraArm.collision_mask`、ナビゲーションメッシュのベイク |
| 2 | `characters` | プレイヤーボディと巡回キャラクター（`collision_layer = 2`） | `PointOfInterest`と`LevelPortal`のエリア（`collision_mask = 2`）、プレイヤーと巡回ボディ（互いをブロックし、ボディのマスク経由で間接的に`LedgeGuard`も参照）。`CameraArm`は無視 |
| 3 | `camera` | `shared/world/props/house/house.tscn`の`RoofCameraBlocker`などのカメラ専用ブロッカー | `CameraArm.collision_mask`のみ |
| 4 | `bounds` | 孤島の`Edge`などの見えないレベル境界壁 | プレイヤーと巡回ボディ（`collision_mask` = レイヤー1、2、4）、`LedgeGuard`、明示的に有効化されたナビゲーションメッシュのベイク（孤島） |
| 5 | `interactables` | クリック可能な`Interactable`の`Area3D`ボリューム（`collision_layer = 16`、`collision_mask = 0`） | `InteractablePointer.interactable_mask`のみ |

`CameraArm.collision_mask`のデフォルトはレイヤー1と3（`0b101`）なので、レイヤー2のキャラクターがカメラを押し出すことはありません。レイヤー3のボディは左ボタンクリック、ナビゲーションベイク、キャラクターに対して透明なままカメラだけを止めます（屋根を歩行可能にせずにカメラの侵入だけを防ぎたい場合に便利です）。レイヤー4は逆の働きをします。キャラクターを遮りつつ左ボタンクリックと`CameraArm`を通過させるため、見えない境界の向こう側の地面や水面をクリックしても境界壁に吸われません。

ナビゲーションレイヤー1の名前は`ground`（**General → Layer Names → 3D Navigation**（一般 → レイヤー名 → 3Dナビゲーション））で、`NavigationMover.navigation_layers`のデフォルトもこれです。物理レイヤーとナビゲーションレイヤーは独立しています。コライダーの物理レイヤーはレイキャストとボディ衝突を制御し、`NavigationRegion3D`のナビゲーションレイヤーは`NavigationMover`が経路探索できる領域を制御します。コードではマスクはビットフィールドで指定します（レイヤー1・2・4は`1 | 2 | 8 = 11`、レイヤー1・3は`1 | 4 = 5`）。**Inspector**（インスペクター）では番号付きのチェックボックスを直接オン／オフします。

## 入力アクション

**Project → Project Settings → Input Map**（プロジェクト → プロジェクト設定 → インプットマップ）に以下のアクションを追加してください（アルファベットキーには物理キーイベントを使用します）：

| アクション | デフォルト | 使用箇所 |
|---|---|---|
| `move_to_cursor` | 左ボタン | `PointClickMoveInput.move_action` |
| `camera_rotate` | 右ボタン | `OrbitCameraRig.rotate_action`、`PointClickMoveInput.camera_steer_action` |
| `camera_zoom_in` | マウスホイール上 | `OrbitCameraRig.zoom_in_action` |
| `camera_zoom_out` | マウスホイール下 | `OrbitCameraRig.zoom_out_action` |
| `move_forward`、`move_back`、`move_left`、`move_right` | W、S、A、D | `PointClickMoveInput`（右ボタン押下中に有効） |
| `sprint` | Shift | `CharacterActionInput.sprint_action` |
| `jump` | Space（スペース） | `CharacterActionInput.jump_action` |
| `toggle_settings` | F10 | `UiRoot.settings_action` |
| `interact` | E | `ActionPrompt.action`：表示中のアクションプロンプトを実行（デモのテレポートパッドや使用可能オブジェクト） |
| `ui_cancel` | Esc（組み込み） | `UiRoot`：最前面のウィンドウを閉じる |
| `watch_player` | Tab | ネットワークデモ`DemoNetClient`：レベル内の他プレイヤーへカメラを順に切り替え、元へ戻す |
| `toggle_net_debug` | F3 | ネットワークデモ`DemoNetDebugPanel`：ネットワークデバッグパネルを表示・非表示にする |
| `camera_pan` | 中ボタン | `OrbitCameraRig.pan_action` |
| `camera_pan_modifier` | C（物理キー） | `OrbitCameraRig.pan_modifier_action` |
| `camera_pan_drag` | 左ボタン | `OrbitCameraRig.pan_drag_action` |

デモでは操作方法を切り替えられるように、平行移動用のアクションを 3 つとも割り当てています。`pan_enabled` が有効な場合、C キーでの操作に `camera_pan_drag` が必要なのは `pan_require_button` が有効なときだけです。

単体のプレイアブルヒーローには最初の7行（10アクション）が必要です。`toggle_settings`、`interact`、`ui_cancel`は任意のデモUI・インタラクションシェル用、`watch_player`と`toggle_net_debug`はネットワークデモ用です。このリポジトリの`[input]`セクションから必要な項目だけを自分の`project.godot`へコピーしても構いませんが、プロジェクトファイル全体を上書きしてはいけません。

アルファベットキーは物理キー位置で割り当てられているため、異なるキーボード配列でもWASDが同じ物理配置にとどまります。各コンポーネントはアクション名をエクスポートプロパティとして公開しているため、独自のアクション名を割り当てることもできます。設定されたアクションが**Input Map**（インプットマップ）に見つからない場合、コンポーネント（および`UiRoot`と`ActionPrompt`）は起動時にエラーを1回だけ出力して以降そのアクションの読み取りをスキップします。エラーを出し続けることなくその操作だけが無効になり、他の有効な移動キーは引き続き動作します。

HUD、設定ウィンドウ、ローディング画面のヒントはこれらのアクションからキー表記を動的に生成します。実行時に`InputMap`を変更した場合は`get_tree().call_group(ActionTexts.GROUP, &"refresh")`を呼んで表示を更新してください。デモにはゲーム内のキー割り当て変更メニューはありません（[文章内のキー名](systems/ui.md#文章内のキー名)を参照）。

## グループ

| グループ | 意味 |
|---|---|
| `player` | プレイヤーキャラクターのボディ。`PointOfInterest`（`player_group`）、`LevelPortal`（`traveller_group`）、`Interactable`（`user_group`）がこのグループで判定する。`gdscript/player/playable_hero.tscn`の`Character`に付与されている |
| `camera_ignore` | `CameraArm`が無視するボディ（`CameraArm.ignored_groups`）。すべての子孫ノードに再帰的に適用されるため、小道具ルートやレベルフォルダノードに1回設定すれば足りる（デモでは未使用） |
| `points_of_interest` | 各`PointOfInterest`が自動で自身を追加する。`DiscoveryToast`とデモシェルがこれを経由して場所を検出する |
| `level_portals`、`spawn_points` | 各`LevelPortal`と`SpawnPoint`が自動で自身を追加する。`LevelHost`がこれを経由してポータルとスポーン地点を検出する |
| `interactables` | 各`Interactable`が自動で自身を追加する。`InteractablePointer`、`InteractableDebugView`、およびデモシェルがこれを経由して現在レベル上のアクティブなインタラクト可能オブジェクトを検出する |

## 自動読み込み（Autoload）

**Project → Project Settings → Globals → Autoload**（プロジェクト → プロジェクト設定 → グローバル → 自動読み込み）で設定されています：

- `Settings` → `res://gdscript/settings/game_settings.gd`：デモの設定ウィンドウとそのコントロール（`gdscript/ui/settings/`）、`DemoUiRoot`（`gdscript/ui/demo_ui_root.gd`。オプトイン式の更新チェック用）、設定アプライヤーと映像アプライヤー（`gdscript/demo/settings_applier.gd`、`image_settings_applier.gd`）が使用します。アドオンの`UiRoot`、更新チェッカー、その他の再利用可能なアドオン、単体のプレイアブルヒーローはこれなしで動作します（[設定](settings.md)を参照）。
- `ShaderIncludes` → `res://shared/world/shaders/shader_includes.gd`（グローバル`class_name`なし）：バックグラウンドのレベル読み込みでGodot 4.7のマルチスレッドincludeローダーのリークが発生しないよう、起動時にワールド用シェーダーincludeファイルを常駐させます（[既知の問題](known-issues.md#プロジェクトファイル)を参照）。コードから直接参照されることはありません。バックグラウンド読み込みを使う独自プロジェクトでも、同様に自身の`.gdshaderinc`ファイルをプリロードできます。

## その他のプロジェクト設定

**Project → Project Settings → General**（プロジェクト → プロジェクト設定 → 一般）で設定します（`physics/common/physics_interpolation`を表示するにはダイアログ右上の**Advanced Settings**（高度な設定）をオンにしてください）：

| 設定 | 値 | 備考 |
|---|---|---|
| `application/run/main_scene` | `res://gdscript/boot.tscn` | デモの起動シーン：ローカルセッションでシングルプレイヤーを実行し、ネットワーク機能がない場合は`res://gdscript/main.tscn`へフォールバックする |
| `physics/3d/physics_engine` | `Jolt Physics` | Godotに組み込まれています。Godot 4.7.2と4.8でJoltを使用し、`CameraArm`を含むすべてのテストに合格しました。 |
| `physics/common/physics_interpolation` | `true`（**Advanced Settings**（高度な設定）） | 物理ティック間の物理ボディを表示FPSで滑らかに補間する。実行時は**設定（F10）→ 表示**で切り替え可能 |
| `navigation/3d/default_cell_height` | `0.025` | 階段を正しく扱うため各`NavigationMesh`の**Cells → Cell Height**と一致させる必要がある（[ワールドとナビゲーション](systems/world-and-navigation.md)を参照） |
| `display/window/stretch/mode` | `canvas_items` | 3Dビューポートを拡大縮小せず、`content_scale_factor`で2DのUIスケールを調整する |
| `display/window/stretch/aspect` | `expand` | 任意のウィンドウアスペクト比に対応する |
| `gui/theme/custom` | `res://shared/ui/ui_theme.tres` | デモのウィンドウとHUDウィジェット用のテーマ |
| `internationalization/locale/translations` | `res://l10n/ui/*.po` | インターフェース翻訳（[UI](systems/ui.md)を参照） |
| `rendering/rendering_device/driver.windows` | `d3d12` | WindowsでのDirect3D 12バックエンド |
| `rendering/lights_and_shadows/directional_shadow/soft_shadow_filter_quality` | `5`（`Ultra`） | ソフトシャドウ。`shared/world/levels/world/world.tscn`の太陽でも`shadow_blur = 1.25`と距離70 mを使用 |
| `rendering/anti_aliasing/quality/msaa_3d` | `2`（`4×`） | マルチサンプルアンチエイリアス |

物理はデフォルトの毎秒60ティック（`physics/common/physics_ticks_per_second`）で動作します。

## 保存データ

デモの設定はプロジェクトのユーザーデータフォルダ内の`user://settings.cfg`に保存されます（エディターの**Project → Open User Data Folder**（プロジェクト → ユーザーデータフォルダーを開く）で開けます）。デフォルトへ戻すにはファイルを削除するか、**設定（F10）**の**すべてリセット**をクリックしてください。

---

*このページは Iso & Orbit 2.0.0 に対応しています。*
