<!-- translation of docs/en/integration.md @ a6082888526c -->
# プロジェクトへの組み込み

[← ドキュメント目次](index.md)

> これは[英語の原文](../en/integration.md)の翻訳です。内容が異なる場合は、英語版が正しいものとします。

デモの移動とカメラをそのまま別プロジェクトへ持ち込みたい場合は、組み立て済みのプレイアブルヒーローから始めてください。すでに独自のキャラクターコントローラーがある場合やカメラだけが必要な場合は、個別のアドオンを選んで組み込めます。すべてのパッケージは通常のGDScriptクラス（`class_name`）であり、有効化するエディタープラグインも`Settings`自動読み込みも不要です。

| 目的 | 開始先 |
|---|---|
| 入力とカメラを備えた完成済みヒーロー | [デモのヒーローを移植する](#デモのヒーローを自分のプロジェクトへ移植する)、続いて[構成を選ぶ](configurations.md) |
| 既存キャラクター向けのオービットカメラ | [カメラ単体で使う](#カメラ単体で使う) |
| 独自キャラクターモデルでプロジェクトの移動機能を使う | [完成済みのボディでクリック移動する](#完成済みのボディでクリック移動する)、続いて[プレイアブルヒーローで独自モデルを使う](systems/characters.md#プレイアブルヒーローで独自モデルを使う) |
| 独自コントローラーやAIでナビゲーション移動を使う | [独自のボディ](#独自のボディ)と[移動コントローラーへの命令](#移動コントローラーへの命令) |

以下のファイルパスはプロジェクトルート（`project.godot`と同じ階層）からの相対パスで、Godot内では同じルートが`res://`に対応します。最初に動作させる段階では、付属のフォルダ構成をそのまま保ってください。

## アドオン

| アドオン | クラス | 要件 |
|---|---|---|
| `orbit_camera` | `OrbitCameraRig`、`CameraArm` | **Input Map**（インプットマップ）アクション`camera_rotate`、`camera_zoom_in`、`camera_zoom_out`、`CameraArm`用の物理レイヤー |
| `click_to_move` | `LocomotionSettings`、`GroundMotion`、`NavigationMover`、`MoverState`、`PointClickMoveInput`、`ClickMarker`、`NavigationPathView`、`PatrolController` | レベル内のベイク済み`NavigationRegion3D`（ない場合、移動コントローラーは直線移動へフォールバック）。プレイヤー入力には任意の`Camera3D`と`move_to_cursor`、`camera_rotate`、`move_forward`、`move_back`、`move_left`、`move_right`アクション |
| `ground_character` | `GroundCharacter`、`CharacterDrive`、`GroundSurface`、`CharacterState`、`CharacterDriveState`、`CharacterTickComponent`、`CharacterComponentState`、`FallSettings`、`LedgeGuard`、`Stamina`、`StaminaState`、`CharacterActionInput`、`CharacterSounds`、`HandSway`、`CharacterHover`、`DampedSpring`、`CharacterAppearance`、`CharacterMonitor`、`StaminaBar` | `CharacterDrive`（下記アダプターの`NavigationMoverDrive`または独自の移動ソース）。キー操作には`sprint`と`jump`アクション。オーディオには独自ファイルまたは`shared/audio/character/`。`HandSway`と`CharacterAppearance`には−Z向きで手ソケットを持つモデル |
| `occluded_silhouette` | `OccludedSilhouette`（シェーダーとマテリアル付き） | なし — 任意の3Dモデルで動作 |
| `points_of_interest` | `PointOfInterest`、`DiscoveryToast` | エリアが検出する物理レイヤー上で`player`グループに属するプレイヤーボディ |
| `interactables` | `Interactable`、`InteractablePointer`、`InteractableDebugView` | クリック可能な`Interactable`ボリューム用の専用物理レイヤー（既定はレイヤー5）とアクティブな`Camera3D` |
| `cursors` | `CursorStyle`、`CursorBinding`、`CursorController` | エンジンのみ。`CursorController`で`CursorStyle`アセットを`Input.CursorShape`スロットへ割り当てる |
| `ui_screens` | `UiRoot`、`UiScreen`、`FpsCounter`、`InputNames`、`ActionTexts` | 組み込みの`ui_cancel`。キーでウィンドウを開く場合は`toggle_settings`。キー表記整形は**Input Map**（インプットマップ）を参照 |
| `debug_panels` | `DebugPanel`、`DebugPanelLayout`とそのウィジェット、`DebugPanelStyle`、`DebugPanelDock` | エンジンのみ。パネルごとにデータソース（ノード、エンジン、または`set_data()`）が必要。エディタープラグインはエディター内でのプレビューにのみ使用 |
| `levels` | `LevelHost`、`LevelSet`、`LevelPortal`、`SpawnPoint`、`LoadingScreen` | エンジンのみ。ポータルが検出する物理レイヤー上で`player`グループに属する移動対象ボディ |
| `network` | `NetSession`、`PlayerSlot`、`NetSessionSettings`、`NetReturnFile`、`NetTransport`、`ENetTransport`、`LoopbackNetwork`、`NetWorld`、`NetSpace`、`NetKinds`、`NetSchemaRegistry`、`NetSchema`、`NetProperty`、`NetStateCodec`、`NetInputSource`、`NetPredictor`、`NetOperation`、`NetEvent`、`NetConnectionOverlay` | エンジンのみ。`NetSession`はシーンツリー内に配置が必要（物理ティックで実行）。サーバーとクライアントで物理ティックレート、種別、スキーマ、コマンドを一致させる必要がある。クライアントはワールドから通知されたレベルを読み込み`describe_space()`で記述する |
| `adapter_click_to_move_to_ground_character` | `NavigationMoverDrive`、`NavigationMoverDriveState` | `click_to_move` + `ground_character`：`NavigationMover`を`GroundCharacter`へ接続 |
| `adapter_click_to_move_to_interactables` | `ClickToInteract` | `click_to_move` + `interactables`：クリックしたインタラクト可能オブジェクトへナビゲーションで歩かせ、到着時に起動する |
| `adapter_ground_character_to_network` | `GroundCharacterNetCodec`、`GroundCharacterNetInput` | `ground_character` + `network`：`GroundCharacter`の状態をネットワークレプリカへ同期し、プレイヤー入力を送信・予測 |
| `adapter_levels_to_network` | `NetLevels`、`NetLevelLoad` | `levels` + `network`：サーバーの`LevelSet`レベルをワールドスペースとして公開し、クライアントの`LevelHost`遷移を同期（ゲーム固有の移動ルールは`gdscript/network/demo_travel_policy.gd`などゲームコード側に置く） |

各アドオンフォルダには独自の`README.md`、`module.json`、`LICENSE`が含まれています。独立アドオン同士の依存はなく、フォルダ名に示された2つのアドオンに依存するのは`adapter_<one>_to_<other>`パッケージだけです。内部クラス同士が型で参照し合っており未使用ファイルにコストはかからないため、各アドオンフォルダは丸ごとコピーしてください。同梱のシーンやマテリアルが兄弟アセットをパス参照しているため、フォルダは`res://addons/iso_orbit/<addon>/`配下に置きます。後から場所を変えたい場合は、Godotが内部パスを書き換えられるよう**FileSystem**（ファイルシステム）ドック上で移動してください。

HUDウィジェット（`StaminaBar`、`DiscoveryToast`、`FpsCounter`）は`shared/ui/ui_theme.tres`の対応する`theme_type_variation`を探し、存在しない場合はGodotのデフォルトテーマへフォールバックします。

デモ専用のファイルはデモ全体を結び付けるため`addons/`の外に配置されています：`gdscript/settings/game_settings.gd`、`gdscript/ui/settings/`（[設定](#設定)を参照）、`gdscript/ui/ui_root.tscn`、`gdscript/player/playable_hero.tscn`（[プレイアブルヒーロー](#プレイアブルヒーロー)を参照）、`gdscript/ui/action_prompt.tscn`、`gdscript/main.gd`、`gdscript/demo/settings_applier.gd`。

インタラクティブオブジェクトの例は、レバーとかがり火（スクリプトは`gdscript/things/`、プレハブは`shared/world/levels/world/brazier/`）、巡回NPC（`gdscript/npc/`）、およびボート（`gdscript/things/boat.tscn`）です。各インタラクティブオブジェクトは再利用可能な`Interactable`（`addons/iso_orbit/interactables/`）をアタッチして条件を検証し、確定時に`interacted(actor)`を発行します。シェルは近くのポータルや`Interactable`の中から最も優先度が高く最も近い対象（ヒステリシスと向きのタイブレーク付き）を選んで`ActionPrompt.show_for(source, text, arguments)`へ渡し、言語切り替え時の再翻訳とEまたは左ボタンクリック時の`confirmed(source)`発行を行います。これらは参考実装としてコピーして使ってください（どのアドオンもこれらに依存しません）。

## カメラ単体で使う

任意の`Node3D`ターゲットで動作し、`addons/iso_orbit/orbit_camera/`だけがあれば使えます。

1. `orbit_camera_rig.gd`をアタッチした`Node3D`を、ターゲットの子ではなく兄弟ノードとして追加します。
2. `camera_arm.gd`をアタッチした子`Node3D`を追加し、さらにその子として`Camera3D`を追加します。
3. **Inspector**（インスペクター）で、リグの`target`に移動ボディを、`arm`にアームノードを割り当てます。カメラで**Inspector**（インスペクター）→ **Camera3D → Current**をオンにします。近距離でフェードさせたいモデルルートがあればアームの`fade_target`に割り当てます（空でも構いません）。
4. [プロジェクトのセットアップ](project-setup.md)に従って、カメラの**Input Map**（インプットマップ）アクションと物理レイヤーを追加します。

リグ、アーム、カメラ、およびそれらの祖先ノードの**Transform → Scale**はすべて`(1, 1, 1)`に保ち、`Camera3D`のローカルTransformは初期状態のままにしてください（実行時は`CameraArm`が制御します）。構図の調整はノードのスケールではなくリグのプロパティで行います。

障害物衝突が不要な場合は`CameraArm`を省き、`OrbitCameraRig`の直下に`Camera3D`を置いても構いません。リグは`_process()`で`target.get_global_transform_interpolated()`を使って動作するため、ターゲットが物理ティックで動く場合は**Project → Project Settings → General → Physics → Common → Physics Interpolation**（プロジェクト → プロジェクト設定 → 一般 → 物理 → 一般 → 物理補間）（**Advanced Settings**（高度な設定）内）を有効にしてください。詳細：[カメラ](systems/camera.md)。

## 完成済みのボディでクリック移動する

`addons/iso_orbit/click_to_move/`、`addons/iso_orbit/ground_character/`、`addons/iso_orbit/adapter_click_to_move_to_ground_character/`をコピーします。

1. レベルの`NavigationMesh`をベイクします。**Scene**（シーン）ドックで`NavigationRegion3D`を選択し、**3D viewport toolbar**（3Dビューポートツールバー）の**Bake NavigationMesh**（NavigationMesh をベイク）をクリックします。エージェント半径と最大段差はキャラクターに合わせてください（[物理レイヤーとナビゲーション](systems/world-and-navigation.md#物理レイヤーとナビゲーション)を参照）。
2. `ground_character.gd`をアタッチした`CharacterBody3D`、`CollisionShape3D`、−Z向きのモデルを入れる`Visual`ノードを作成し、その子として`NavigationMover`（`navigation_mover.gd`を付けた`Node`）、`Drive`（`navigation_mover_drive.gd`を付けた`Node`、`mover`プロパティに`NavigationMover`を設定）、および任意で`LedgeGuard`と`Stamina`を追加します。**Inspector**（インスペクター）で`GroundCharacter`の`drive`、`visual`、`ledge_guard`、`stamina`を割り当てます。
3. `NavigationMover.settings`に`LocomotionSettings`リソースを割り当てるか、スクリプトデフォルトを使う場合は空のままにします。
4. シーンの任意の場所に`point_click_move_input.gd`を付けた`Node`を追加し、`mover`と`camera`プロパティを割り当てます。
5. ダッシュとジャンプを使う場合は、任意で`character_action_input.gd`を付けた`Node`を追加し、`character`プロパティを割り当てます。

`gdscript/player/player.tscn`はまさにこの構成に`CharacterSounds`、`HandSway`、`CharacterHover`（デフォルト無効、`player_floating_fall.tres`付き）、`CharacterAppearance`、`OccludedSilhouette`を加えたシーンです。インスタンス化して不要なノードを取り除いて使えます。構成ミスは起動時に警告が出力され、`drive`や`Drive.mover`が未設定の場合は**Scene**（シーン）ドックにリアルタイムの構成警告が表示されます。

## プレイアブルヒーロー

`gdscript/player/playable_hero.tscn`はプレイヤー操作のヒーロー一式をまとめたシーンです。`Character`（`player`グループ所属の`player.tscn`）、`PointClickMoveInput`、`CharacterActionInput`、`OrbitCameraRig` + `CameraArm` + `Camera3D`、`ClickMarker`、`NavigationPathView`がシーン接続・スクリプト接続済みで収められています。メインシーンにレベルの兄弟ノードとして1つだけインスタンス化してください（レベルの内側には置かないこと）。スクリプト（`playable_hero.gd`）はアドオンクラスのみを使います：

- `place_at(marker, turn_camera = true)`と`teleport(place, facing = Vector3.ZERO, turn_camera = true)`は進行中のマウス入力をキャンセルし、`GroundCharacter.teleport()`でキャラクターを急な揺れなしに移動させ、任意でカメラのヨー角を合わせてカメラを即座にスナップします。`turn_camera = false`を渡すと現在のカメラヨー角を保ちます（デモ起動時と同様）。
- `controls_enabled = false`を設定すると、進行中のマウス入力をキャンセルして移動・ダッシュ・ジャンプの入力を無効化しつつ、カメラの回転操作は有効なまま残し、すでに開始していたクリック移動経路も最後まで走らせます（減速停止するには`hero.mover.stop()`、即時停止するには`hero.mover.halt()`を呼びます）。シーンツリーの一時停止とは独立しています。
- 型付きノード参照：`character`、`mover`、`input`、`actions`、`camera_rig`、`camera_arm`、`camera`、`click_marker`、`path_view`に加え、`sounds`、`appearance`、`hover`、`silhouette`を備えます。

独自モデルを使うには、`playable_hero.tscn`を複製して`Character`を差し替えるか、ノードを手動で組み立てます。カメラ追従に必須のシグナル接続は`PointClickMoveInput.run_requested` → `OrbitCameraRig.end_follow_wait`の1本だけです（新しい移動コマンドで手動回転後の待機を終了するため）。その他の接続は`ClickMarker`の表示・傾斜合わせ・非表示を行います（インスタンス化された`Character`内部からの接続は、シーン保存時に消えないよう`playable_hero.gd`で接続しています。[シーン内で行われる接続](architecture.md#シーン内で行われる接続)を参照）。1.3.0以前のように`hold_pending_changed`を`set_follow_paused()`へ接続しないでください。また`CameraRig.sharp_turn_speed`は`LocomotionSettings.turn_speed`の半分以下に保ってください（`turn_speed`を下回っていない場合、`PlayableHero`が起動時に警告します）。

## デモのヒーローを自分のプロジェクトへ移植する

検証済みのデモ環境と一致させるため、Jolt PhysicsとForward+レンダラー構成のGodot 4.7.2 または 4.8を使用してください。まず最小テストレベルで移植したヒーローの動作を確認してから、独自のモデル、レベル、設定へ置き換えていきます。

1. **必要なフォルダを元のパスのままコピーする。**以下のフォルダを名前を変えずにプロジェクトルート（`project.godot`と同じ階層）へコピーします：
   - `addons/iso_orbit/click_to_move/`、`addons/iso_orbit/ground_character/`、`addons/iso_orbit/adapter_click_to_move_to_ground_character/`、`addons/iso_orbit/orbit_camera/`、`addons/iso_orbit/occluded_silhouette/`
   - `gdscript/player/`：プレイアブルヒーローのシーン、キャラクターシーン、ヒーロースクリプト、キャラクター設定リソース
   - `shared/characters/`：10種類の主人公モデル、杖と本、および全キャラクターマテリアル（`materials/`と`materials/looks/`、外部マテリアル依存なしの自己完結構成）
   - `shared/audio/character/`：足音、ジャンプ、着地、ダッシュのサウンド

   シーンがUIDとパスの両方でスクリプト・マテリアル・オーディオを解決できるよう、隣接する`.uid`と`.import`ファイルも一緒にコピーしてください。`.godot/`はコピーしないでください（エディターがキャッシュを自動再生成します）。後からフォルダ構成を変えたい場合は、まず元のパスにコピーしてプロジェクトを開き、Godotが内部参照を更新できるよう**FileSystem**（ファイルシステム）ドック上で移動してください。

2. **プロジェクト設定を構成する。** **Project → Project Settings**（プロジェクト → プロジェクト設定）を開き、以下を設定します（アクション割り当てとレイヤーの完全な一覧は[プロジェクトのセットアップ](project-setup.md)を参照）：
   - **Input Map**（インプットマップ）タブ：`move_to_cursor`、`camera_rotate`、`camera_pan`、`camera_pan_modifier`、`camera_pan_drag`、`camera_zoom_in`、`camera_zoom_out`、`move_forward`、`move_back`、`move_left`、`move_right`、`sprint`、`jump`を追加します（WASDは物理キーイベントを使用）。不足しているアクションは起動時にエラーを1回記録し、その操作が無効のままになります。
   - **General → Navigation → 3D → Default Cell Height**（一般 → ナビゲーション → 3D → Default Cell Height）（`navigation/3d/default_cell_height`）：手順4のナビゲーションメッシュのセル高さと一致させるため`0.025`に設定します。ナビゲーションマップとそこに割り当てるすべての`NavigationMesh`は、同じセルサイズとセル高さを使う必要があります。
   - **General → Physics → Common → Physics Interpolation**（一般 → 物理 → 一般 → 物理補間）（`physics/common/physics_interpolation`）：ダイアログ右上の**Advanced Settings**（高度な設定）をオンにしてこの項目を有効化し、カメラがキャラクターの補間位置を滑らかに追うようにします。
   - **General → Physics → 3D → Physics Engine**（一般 → 物理 → 3D → 物理エンジン）（`physics/3d/physics_engine`）：検証済みバックエンドの`Jolt Physics`を選択します（変更するとエディターが再起動します）。
   - **物理レイヤー**（任意で**General → Layer Names → 3D Physics**（一般 → レイヤー名 → 3D物理）で命名可能）：重要なのは名前ではなくレイヤー番号です。`Character`はレイヤー2に置かれてレイヤー1・2・4と衝突し、左ボタンクリックのレイキャストはレイヤー1を読み、`CameraArm`はレイヤー1・3と衝突します。レベルの床と壁をレイヤー1に置くか、コピーした`playable_hero.tscn`側でマスクを調整してください。

3. **`NavigationRegion3D`の下にテストレベルを作成する。**新しい3Dシーン（ルートを`Game`という名前の`Node3D`）を作成して`NavigationRegion3D`の子を追加し、`NavigationRegion3D`の下に以下の子ノードを配置します：
   - `Ground`：衝突レイヤー1（**Inspector**（インスペクター）→ **CollisionObject3D → Collision → Layer**）の`StaticBody3D`に、20 × 1 × 20 mの`BoxShape3D`を持つ`CollisionShape3D`と同じサイズの`BoxMesh`を持つ`MeshInstance3D`を付け、歩行可能な上面がY = 0になるよう`(0, -0.5, 0)`に配置します。
   - `Obstacle`：衝突レイヤー1の`StaticBody3D`に2 × 2 × 2 mの`BoxShape3D`と`BoxMesh`を付け、`(0, 0, 4)`から`(0, 0, -8)`への直線経路をふさぐよう`(0, 1, -4)`に配置します。
   - 任意のテスト段差：レイヤー1の`StaticBody3D`に3 × 0.2 × 3 mのボックスを付け、`(5, 0.1, 0)`に配置します。

   `Game`に`DirectionalLight3D`を追加します。`MeshInstance3D`だけでは物理衝突を持ちません。

4. **ナビゲーションメッシュを作成してベイクする。** **Scene**（シーン）ドックで`NavigationRegion3D`を選択します。**Inspector**（インスペクター）→ **NavigationRegion3D → Navigation Mesh**で**New NavigationMesh**（新規 NavigationMesh）を選び、新しいリソースをクリックして展開し、以下のプロパティを設定します：

   | Inspectorグループ → プロパティ | テストレベル用の値 | 理由 |
   |---|---|---|
   | **Geometry → Parsed Geometry Type** | `Static Colliders` | ボディを遮る衝突ジオメトリと同じ形状をベイクする |
   | **Geometry → Collision Mask** | レイヤー1 | 床と障害物を含め、レイヤー2のヒーローを除外する |
   | **Agents → Radius** | `0.5 m` | ヒーローのカプセル半径0.35 mに対する余裕 |
   | **Agents → Height** | `1.8 m` | カプセル全高以上。最も低い天井と照らし合わせて確認する |
   | **Agents → Max Climb** | `0.3 m` | `GroundCharacter.max_step_height`に一致させる |
   | **Agents → Max Slope** | `40°` | ボディの45°の`floor_max_angle`上限より低く保つ |
   | **Cells → Cell Height** / **Cell Size** | `0.025 m` / `0.25 m` | 細かい段差分解能のため`default_cell_height`に一致させる |
   | **Filters → Walkable Low Height Spans** | **オン**（`true`） | **Agents → Height**未満の天井高しかない床領域を除外する |

   `Ground`と`Obstacle`が`NavigationRegion3D`の子になっていることを確認し、`NavigationRegion3D`を選択した状態で**3D viewport toolbar**（3Dビューポートツールバー、3Dエディター上部）の**Bake NavigationMesh**（NavigationMesh をベイク）をクリックしてシーンを保存します。デモの事前ベイク済みレベルではエージェント高さ1.75 m・**Walkable Low Height Spans**オフを使っていますが、天井のある新規レベルでは全高1.8 mを使いフィルターをオンにしてください。ナビゲーションメッシュは経路計画を行うだけで物理衝突の代わりにはならず、有効な経路がないと`NavigationMover`は直線移動へフォールバックして壁を迂回できません（[物理レイヤーとナビゲーション](systems/world-and-navigation.md#物理レイヤーとナビゲーション)を参照）。

5. **ヒーローをインスタンス化し、スポーンマーカーを追加する。** **Scene**（シーン）ドックで`NavigationRegion3D`の兄弟ノードとして`gdscript/player/playable_hero.tscn`をインスタンス化し、`Hero`と名付けます。`(0, 0, 4)`に`Spawn`という名前の`Marker3D`を追加します。`Hero`の**Transform → Scale**は`(1, 1, 1)`のままにし、`Hero/CameraRig/CameraArm/Camera3D`の**Inspector**（インスペクター）→ **Camera3D → Current**が有効であることを確認してください。最小シーンツリーは次のようになります：

   ```text
   Game (Node3D)
   ├── NavigationRegion3D
   │   ├── Ground (StaticBody3D：CollisionShape3D と MeshInstance3D を子に持つ)
   │   └── Obstacle (StaticBody3D：CollisionShape3D と MeshInstance3D を子に持つ)
   ├── Hero (playable_hero.tscn のインスタンス)
   ├── Spawn (Marker3D)
   └── DirectionalLight3D
   ```

   `Game`に次のスクリプトをアタッチしてシーンを実行します：

   ```gdscript
   extends Node3D

   @onready var hero: PlayableHero = $Hero


   func _ready() -> void:
       hero.place_at($Spawn, false)
   ```

   `false`を渡すとカメラ初期値の45°ヨー角が保たれます。省略する（または`true`を渡す）と、`Spawn`の−Z方向の背後へカメラが揃います。キャラクターの移動やテレポートには必ず`PlayableHero.place_at()`または`PlayableHero.teleport()`を使ってください。`Hero`ルートノードは静止コンテナでありボディに追従しないため、プレイヤーのワールド位置は`hero.character.global_position`から取得します。

6. **カスタマイズ前にすべての操作を確認する。**障害物の奥にある`(0, 0, -8)`付近の地面を左ボタンでクリックすると、ヒーローが障害物を迂回し、クリックした地点で停止するはずです（必要ならマウスホイールを下に回してズームアウトしてください）。左ボタン長押しでカーソルへ直接操舵し、離すと減速停止します。右ボタン回転、マウスホイールズーム、右ボタン + WASD、Shift、Space（スペース）も試してください。付属の`LocomotionSettings`では通常速度5.5 m/s、ダッシュ速度8.25 m/s、ジャンプ高度1 mとなり、任意の0.2 m段差はジャンプなしで上れます。**Debugger**（デバッガー）と**Output**（出力）パネルで不足アクション、欠落リソース、構成警告が出ていないか確認してください。

デモの設定システムを入れない場合、コピーしたヒーローシーンはシーン設定済みのデフォルトで動作します（両方の右ボタンキーモードが`TURN`、カメラ追従とピッチ角／高さ調整はオフ、浮遊オフ、ダッシュ音オフ、外見は8番の死霊術師）。正確なノードパス、デフォルトレイヤー、完成済み操作プリセットは[構成](configurations.md)を参照してください。

### 移植時のトラブルシューティング

| 症状 | 最初に確認すること |
|---|---|
| グローバルクラスやリソースが見つからない | 5つのアドオンフォルダとアセットフォルダがすべて元のパスへコピーされているか確認し、Godotのインポート完了を待つ |
| ヒーローが床をすり抜けて落ちる | 床の`StaticBody3D`が物理レイヤー1の`CollisionShape3D`を持っているか確認する（`MeshInstance3D`だけでは見た目のみ） |
| 左ボタンでクリックしても反応しない | **Input Map**（インプットマップ）の`move_to_cursor`、**Camera3D → Current**、`PlayerInput.camera`、`PointClickMoveInput.ground_mask`を確認し、表示中の`Control`がマウス入力を遮っていないか調べる |
| ヒーローが壁を迂回せず壁にぶつかる | コライダーが`NavigationRegion3D`の子になっているか確認し、リージョンと`NavigationMover`のナビゲーションレイヤーを照合し、3Dビューポートでベイク済みメッシュを見る |
| ヒーローが上れない段差を経路が通過する | **Agents → Max Climb**を`GroundCharacter.max_step_height`に合わせ、**Cells → Cell Height**を細かくして再ベイクし、実際の衝突ジオメトリで確認する |
| シーンで編集した値が起動時に消える | コピーした`SettingsApplier`が`user://settings.cfg`でプロパティを上書きしている可能性がある。`use_saved_settings`をオフにするか、単体ヒーローには不要な`SettingsApplier`を削除する |
| 移動値を編集したらカメラが意図せず回る | `LocomotionSettings.turn_speed`と`OrbitCameraRig.sharp_turn_speed`を比較する（`sharp_turn_speed`は`turn_speed`の半分以下に保つ。[構成を崩さずに調整する](configurations.md#構成を崩さずに調整する)を参照） |

補足：

- 各アドオンと`playable_hero.gd`はグローバルの`class_name`型（`GroundCharacter`、`NavigationMover`、`OrbitCameraRig`、`PlayableHero`、および[アドオン](#アドオン)に記載のクラス）を登録します。既存プロジェクトに同名クラスがある場合は、どちらかの名前を変更してください。
- `LocomotionSettings.turn_speed`を変更するときは、`CameraRig.sharp_turn_speed`を`turn_speed`の半分以下に保ってください。そうしないと、カメラ方向への反転が横方向への旋回と誤判定されることがあります。`sharp_turn_speed`が`turn_speed`より厳密に小さくない場合、`PlayableHero`が起動時に警告を出力します。
- `Settings`自動読み込みも設定ウィンドウも必須ではありません。HUD（`StaminaBar`、`DiscoveryToast`）は`playable_hero.tscn`の一部ではなく、デモでは`gdscript/main.tscn`側で追加しています（[アドオン](#アドオン)のテーマに関する注記を参照）。
- すべてのキャラクターモデルとオーディオファイルは、コードと同じプロジェクトのMITライセンスで提供されています。

## レベル

`addons/iso_orbit/levels/`をコピーします。メインシーンに`LevelHost`を配置して開始レベルをその子にし（ホストに3D子ノードが複数ある場合は`initial_level`を設定）、兄弟ノードとしてプレイアブルヒーローと`loading_screen.tscn`を置きます。メインスクリプトで`LevelHost`のシグナルを接続してください：`level_change_started`で操作を無効にし、`level_loaded(level, spawn)`でヒーローを`spawn`へ配置し、`level_change_finished`と`level_change_failed`で操作を戻し（失敗時は前のレベルが維持され`level_change_finished`は発行されない）、`portal_entered`／`portal_exited`でアクションプロンプトを表示／非表示にします（`gdscript/main.gd`がこのパターンを実装しています）。すべてのレベルに`spawn_name = &"default"`の`SpawnPoint`が必要で、ポータルは移動先レベルシーンパスを指す`LevelPortal`エリアです。

独自のレベルローダーを使う場合は、`PlayableHero`だけを取り込み、レベル読み込み後に`place_at()`を呼んでください（独自ヒーローなら`GroundCharacter.teleport()`）。詳細：[レベル](systems/levels.md)。

## 独自のボディ

既存のキャラクターコントローラーを使い続けたい場合は、`addons/iso_orbit/click_to_move/`だけをコピーします。必要な契約は最小限です：

- `NavigationMover`をボディ（`Node3D`または`CharacterBody3D`）の直接の子として配置します。ボディの位置と3Dワールドのナビゲーションマップを自動で読み取ります。
- 物理ティックごとに`move_and_slide()`の前で`mover.compute_velocity(delta)`を1回呼び出し、そのX成分とZ成分を適用します。`NavigationMover`自体はボディを動かしません。
- 垂直速度（重力、ジャンプ、ノックバック）は自身のボディスクリプト側で管理します。

```gdscript
extends CharacterBody3D

@onready var mover: NavigationMover = $NavigationMover


func _physics_process(delta: float) -> void:
	var planar := mover.compute_velocity(delta)
	velocity.x = planar.x
	velocity.z = planar.z
	if not is_on_floor():
		velocity += get_gravity() * delta
	move_and_slide()
```

自身の`CollisionShape3D`、床、カメラ、および−Z向きに配置した`Visual`子ノードを追加してください（ワールド空間で−Zを`mover.get_facing()`へ向けると移動方向を向きます。回転した親ノードや滑らかな見た目旋回を自前で書きたくない場合は`GroundCharacter`が自動で処理します）。

`LedgeGuard`は任意です（`addons/iso_orbit/ground_character/`）。ボディの子として追加し、`move_and_slide()`の前に`velocity = ledge_guard.constrain(velocity, delta)`を呼びます。ダッシュするには`mover.sprinting = true`を設定して速度上限を`LocomotionSettings.sprint_speed_multiplier`倍にします。ジャンプ、スタミナ、階段、状態シグナル、見た目の補間は自身の側で自由に制御できます。

## 移動コントローラーへの命令

プレイヤー入力、AI、カットシーン、ネットワーク層はいずれも同じメソッドで`NavigationMover`を駆動できます：

| 呼び出し | 効果 |
|---|---|
| `move_to(point)` | グローバル座標の地点までナビゲーション経路をたどる（到達不能な地点では最寄りの到達可能地点で止まり、経路が空なら直線移動へフォールバック）。現在目的地から`retarget_tolerance`（0.1 m）以内の目標では経路を再構築しない |
| `steer(direction, facing = Vector3.ZERO)` | 別のコマンドが来るまで経路探索なしで水平方向へ直接移動する。`facing`を渡すと移動しながらその方向を向く（横移動／後退） |
| `stop()` | 滑らかに減速して停止する |
| `halt()` | 水平速度を即座にゼロにする（スタン時など） |
| `face(direction)` | 静止中キャラクターの進行方向と向きを即座に回転させる（スポーン時など） |

速度スパイクなしでキャラクター全体を移動するには、`GroundCharacter.teleport(position, facing)`を呼びます。移動ソースを即座にリセット（`CharacterDrive.reset()`。`NavigationMoverDrive`の場合は`NavigationMover.reset()`）し、ボディとモデルを回転させ、補間をスナップします。すべての移動コマンドは`NavigationMover.command_given(command, first, second)`を発行し、`apply_command()`で再生できます（[外部からの駆動とリプレイ](systems/locomotion.md#外部からの駆動とリプレイ)を参照）。

シグナル：`destination_changed(point)`、`path_changed`、`arrived`、`destination_cancelled`（`steer()`や`stop()`で中断されたとき）、`command_given(command, first, second)`。クエリ：`is_moving()`、`is_steering()`、`has_destination()`、`get_destination()`、`get_distance_left()`、`get_speed()`、`get_heading()`、`get_facing()`、`get_remaining_path()`。詳細：[ロコモーション](systems/locomotion.md)。

## NPC

`gdscript/player/player.tscn`（または`NavigationMover`と`NavigationMoverDrive`を持つ独自ボディシーン）をインスタンス化し、プレイヤー専用の`Silhouette`と`Appearance`ノードを外し、入力ノードをすべて省きます。AIから`NavigationMover.move_to()`を呼び出す（または`PatrolController`をアタッチする）とともに`arrived`シグナルへ接続してください。デモのキャラクターモデルを使う場合は、`Visual/Hover`の下に`Model`として配置します。エディター上でNPCを回転させると起動時の向きになり、実行時は`GroundCharacter.teleport()`または`NavigationMover.face()`を使います。なお、デモの名所に立っている静止NPCは移動キャラクターではなく`StaticBody3D`の小道具です（[場所とNPC](systems/world-and-navigation.md#場所とnpc)を参照）。

## 設定

フレームワークコンポーネントは`Settings`を読みません。各コンポーネントが自身のエクスポートプロパティを読み取ります。独自メニューに設定項目を出す場合は、設定変更時にプロパティへ書き込んでください（`gdscript/demo/settings_applier.gd`に、キーとノードプロパティを1つの`match`で対応付ける例があります）。デモの設定システム自体を再利用したい場合は、`gdscript/settings/game_settings.gd`をコピーして**Project → Project Settings → Globals → Autoload**（プロジェクト → プロジェクト設定 → グローバル → 自動読み込み）に`Settings`として登録し、キーと`DEFAULTS`を置き換えたうえで`gdscript/ui/settings/`のバインド済みコントロールを利用してください（[UI：設定](systems/ui.md#設定)を参照）。

---

*このページは Iso & Orbit 2.0.0 に対応しています。*
