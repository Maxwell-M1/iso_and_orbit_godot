<!-- translation of docs/en/settings.md @ 7a802a99561d -->
# 設定

[← ドキュメント目次](index.md)

> これは[英語の原文](../en/settings.md)の翻訳です。内容が異なる場合は、英語版が正しいものとします。

F10を押すと**設定**が開き（シングルプレイヤーと他の参加者がいないホストでは一時停止）、EscまたはF10で閉じます。変更は即座に適用され（マウスで**UIスケール**をドラッグした場合のみ離したときに適用）、ウィンドウを閉じたときと終了時に`user://settings.cfg`へ保存されます。**すべてリセット**をクリックするとデフォルトへ戻ります。同一セッション内では、ウィンドウを再度開いたときに前回開いていたタブと各ページのスクロール位置が復元されます。

デフォルト値は`gdscript/settings/game_settings.gd`内の`DEFAULTS`で定義されており、`gdscript/demo/settings_applier.gd`がゲームプレイ用キーをデモノードのプロパティへ割り当てます（独立コンポーネントのスクリプトデフォルトと異なる場合は下記に注記します）。保存された上書きがない場合および**すべてリセット**をクリックした場合は、シーンに設定されたプロパティ値がデフォルトとして機能します。エンジンやレンダリング設定を適用しつつヒーローのシーン設定値をそのまま保ちたい場合は`SettingsApplier.use_saved_settings`を`false`にしてください。レベルのライティングには別のフラグ`DemoImageSettings.use_saved_settings`を使います。実装の詳細は[UI：設定](systems/ui.md#設定)を参照してください。

デモメニューなしの単体ヒーローを使う場合は、[構成](configurations.md)を参照して**Inspector**（インスペクター）のプロパティを直接編集してください。以下のラベルはデフォルトの割り当てで記載していますが、実行中のメニューでは**Input Map**（インプットマップ）の現在のキーに自動で置き換わります。

## 操作

| 設定項目 | キー | デフォルト | 適用先 |
|---|---|---|---|
| **左ボタン長押し**：カーソルへ直進 / 経路に沿って地点へ | `gameplay/hold_mode` | カーソルへ直進 | `PointClickMoveInput.hold_mode` |
| **右ボタン + WASD**：オフ / 横移動 / 旋回 | `gameplay/camera_keys_mode` | 旋回 | `PointClickMoveInput.keys_with_camera`（スクリプトデフォルト：`SIDESTEP`）。オフ時は操作ヒントの該当行も非表示 |
| **左ボタン + 右ボタン + A/D**：オフ / 横移動 / 斜め | `gameplay/camera_steer_keys_mode` | 斜め | `PointClickMoveInput.keys_with_camera_steer`（スクリプトデフォルト：`SIDESTEP`）。オフ時は操作ヒントの該当行も非表示 |
| **後退（S）の減速** 0…80%（横移動のみ） | `gameplay/backward_slowdown` | 30% | `LocomotionSettings.backward_speed_multiplier = 1 − value / 100` |
| **左ボタン長押しで走る間はカーソルを隠す** | `gameplay/hide_cursor_on_hold` | オン | `PointClickMoveInput.hide_cursor_while_held` |
| **左ボタンで走行中の右ボタンはカメラを回すだけ** | `gameplay/look_around` | オン | `PointClickMoveInput.look_around_while_held`。オフ時は操作ヒントの該当行も非表示 |
| **インタラクション**：マウスとキー / マウスのみ / キーのみ | `gameplay/interaction_mode` | マウスとキー | `InteractablePointer.enabled`、`ClickToInteract.enabled`、`ActionPrompt.enabled` |
| **Eで使える近くのオブジェクトを強調表示** | `gameplay/highlight_nearby` | オン | `Main.set_highlight_nearby()`（**インタラクション**が**マウスのみ**のときはロック） |

## カメラ

| 設定項目 | キー | デフォルト | 適用先 |
|---|---|---|---|
| **カメラプロファイル**：標準 / ヒーローに近く / 遠くまで見渡す / なめらかな傾き | `camera/framing` | 標準 | `OrbitCameraRig.framing`：`gdscript/player/framing/`のプロファイル（標準ではクリアされ、リグ自身のピッチ角と距離の設定が使われる） |
| **カメラの平行移動** | `camera/pan` | オン | `OrbitCameraRig.pan_enabled` |
| **カメラを主人公に戻すタイミング** (主人公が動いたとき / ボタンを離したとき) | `camera/pan_return` | 主人公が動いたとき | `OrbitCameraRig.pan_return` |
| **カメラの平行移動速度** (10–300%) | `camera/pan_speed` | 100% | `OrbitCameraRig.pan_speed` |
| **カメラの平行移動方向を反転** | `camera/pan_inverted` | オフ | `OrbitCameraRig.pan_inverted` |
| **左ボタンを押し続ける** | `camera/pan_require_button` | オフ | `OrbitCameraRig.pan_require_button` |
| **右ボタンでカメラを上下に傾ける** | `camera/mouse_pitch` | オフ | `OrbitCameraRig.mouse_pitch` |
| **走る方向へカメラを回す** | `camera/follow` | オフ | `OrbitCameraRig.follow_movement` |
| **回転時間** 0…10秒（0で「即時」） | `camera/follow_time` | 1.1秒 | `OrbitCameraRig.follow_time`（スクリプトデフォルト：1.5秒） |
| **カメラへ向かって走るときは除く** | `camera/follow_except_toward` | オン | `OrbitCameraRig.follow_toward_camera_angle`（オフにすると`0`になり、カメラ方向への走行でもヨー角追従する） |
| **角度** 5…60° | `camera/follow_except_toward_angle` | 30° | 例外がオンの間`OrbitCameraRig.follow_toward_camera_angle = value` |
| **走る間カメラの傾きを揃える** | `camera/align_pitch` | オフ | `OrbitCameraRig.follow_pitch` |
| **見下ろし角** 8…80° | `camera/align_pitch_angle` | 22° | `OrbitCameraRig.follow_pitch_angle = -deg_to_rad(value)`（スクリプトデフォルト：−40°） |
| **傾きの調整時間** 0…10秒（0で「即時」） | `camera/align_pitch_time` | 1.1秒 | `OrbitCameraRig.follow_pitch_time`（スクリプトデフォルト：1.5秒） |
| **走る間カメラの高さを揃える** | `camera/align_height` | オフ | `OrbitCameraRig.follow_zoom` |
| **高さ** 0…100% | `camera/align_height_level` | 55% | `OrbitCameraRig.follow_zoom_level = value / 100`（0%が最近接／最低、100%が最遠／最高） |
| **高さの調整時間** 0…10秒（0で「即時」） | `camera/align_height_time` | 1.5秒 | `OrbitCameraRig.follow_zoom_time` |
| **カメラ回転中もカーソルが狙いを保つ** | `camera/keep_aim` | オン | `PointClickMoveInput.keep_aim_on_camera_turn` |
| **カメラが背後の障害物で止まる** | `camera/keep_out_of_geometry` | オン | `CameraArm.keep_out_of_geometry` |
| **キャラクターが隠れたら寄る** | `camera/pull_in_on_occlusion` | オフ | `CameraArm.pull_in_on_occlusion` |

**カメラの平行移動**をオフにすると、すぐに主人公が画面の中心に戻り、平行移動に関する他の設定を変更できなくなります。設定値は保存され、オンに戻すと再び使えます。詳しくは「[カメラの平行移動](systems/camera.md#カメラの平行移動)」を参照してください。

**カメラプロファイル**には、`gdscript/player/framing/`にあるすべての[フレーミングプロファイル](systems/camera.md#フレーミングプロファイル)がリソース名（ない場合はファイル名）で並ぶため、そこへ`.tres`ファイルを追加すると一覧に表示されます。設定にはファイル名が保存され、保存したプロファイルがなくなっている場合はデフォルトに戻ります。デフォルトは標準、またはヒーローシーンの`CameraRig.framing`に割り当てられた、このフォルダー内のプロファイルです。

## キャラクター

| 設定項目 | キー | デフォルト | 適用先 |
|---|---|---|---|
| **主人公の外見**：1–10 | `character/look` | 8 · 死霊術師 | `CharacterAppearance.set_look()` |
| **地面の上に浮く** | `character/hover` | オフ | `Hero/Character/Visual/Hover`上の`CharacterHover.enabled`（スクリプトデフォルト：`true`、`player.tscn`で無効化）。浮遊中は足音を抑え`player_floating_fall.tres`を適用 |
| **崖から落ちない** | `gameplay/ledge_guard` | オン | `LedgeGuard.enabled` |
| **ジャンプ（Space（スペース））** | `character/jump` | オン | `GroundCharacter.can_jump`。オフ時は操作ヒントの該当行も非表示 |
| **ジャンプの高さ** 0.5…1.5 m | `character/jump_height` | 1.0 m | `GroundCharacter.jump_height` |
| **ダッシュ（Shift）** | `character/sprint` | オン | `GroundCharacter.can_sprint`。オフ時は操作ヒントの該当行も非表示 |
| **Shift**：長押し / 押すとオン、もう一度でオフ | `character/sprint_mode` | 長押し | `CharacterActionInput.sprint_mode` |
| **速度ボーナス** +10…+100% | `character/sprint_bonus` | +50% | `LocomotionSettings.sprint_speed_multiplier = 1 + value / 100` |
| **ダッシュの疲労** | `character/fatigue` | オン | `GroundCharacter.sprint_tires` |
| **スタミナ持続時間** 3…10秒 | `character/sprint_duration` | 5.0秒 | `GroundCharacter.sprint_duration` |

**崖から落ちない**の切り替えは**キャラクター**タブにありますが、設定キーは`gameplay/ledge_guard`に保存されます。

## インターフェース

| 設定項目 | キー | デフォルト | 適用先 |
|---|---|---|---|
| **言語**（導入済みのUI翻訳） | `interface/language` | English | `TranslationServer.set_locale()` |
| **UIスケール** 50…100% | `interface/ui_scale` | 75% | ルートウィンドウの`content_scale_factor` |
| **カーソルスケール** 50…200% | `interface/cursor_scale` | 100% | `CursorController.cursor_scale = value / 100`（100%は各`CursorStyle.base_size`、既定で48 pxを使用） |
| **FPSカウンター** | `interface/fps_counter` | オン | `DebugPanels/Dock/FpsCounter`の表示 |
| **操作ヒントと速度** | `interface/help` | オン | `DebugPanels/Dock/Controls`（`DemoControlsHint.get_hint()`を表示する`DebugPanel`）の表示 |
| **キャラクターの経路線** | `interface/path_line` | オフ | `Hero/PathView`の表示 |
| **キャラクターの状態とイベント** | `interface/character_state` | オフ | `DebugPanels/Dock/CharacterState`（`GroundCharacter.get_debug_facts()`と`get_debug_log()`を表示する`DebugPanel`）の表示 |
| **オブジェクト：クリック範囲と到達範囲** | `interface/interactables_debug` | オフ | `DebugPanels/Dock/InteractablesState`（`InteractablePointer.get_debug_facts()`と`ClickToInteract.get_debug_facts()`を表示する`DebugPanel`）とヒーローの`InteractableDebugView`の表示 |
| **デバッグパネルのサイズ**：極小 / 小 / 標準 / 大 | `interface/debug_panel_size` | 標準 | 共有の`default_style.tres`の`DebugPanelStyle.size`：デモのすべてのデバッグパネル（画面上で14、15、19、24 px） |

**UIスケール**は3Dビューポートを変えずに、すべての2D HUDオーバーレイ、プロンプト、ローディング画面、ウィンドウを拡大縮小します（100%が作成時のサイズです）。デバッグパネルは独自のサイズを保ちます（**デバッグパネルのサイズ**）。スライダーをマウスでドラッグしている最中に位置がずれないよう、変更はボタンを離したときに適用されます。キーボードやマウスホイールでの調整は即座に反映されます。

もう一つの保存フラグである`interface/language_chosen`は、初回起動時にUI言語が選択済みかどうか（または**インターフェース → 言語**で手動変更されたかどうか）を記録します。**すべてリセット**を実行すると`interface/language`は英語に戻りますが`interface/language_chosen`は保持されるため、初回の言語選択画面が再表示されることはありません。

## 表示

| 設定項目 | キー | デフォルト | 適用先 |
|---|---|---|---|
| **フルスクリーン** | `display/fullscreen` | オフ | `DisplayServer.window_set_mode()` |
| **FPS上限**：24、30、60、120、240、無制限 | `display/max_fps` | 無制限 | `Engine.max_fps` |
| **垂直同期（V-Sync）** | `display/vsync` | オフ | `DisplayServer.window_set_vsync_mode()` |
| **物理補間（キャラクターとカメラ）** | `display/physics_interpolation` | オン | `SceneTree.physics_interpolation` |
| **障害物の裏のシルエット輪郭** | `display/silhouette_outline` | オン | `OccludedSilhouette.outline_enabled` |

エディターの**Game**（ゲーム）タブ内またはフローティングウィンドウ（**Make Game Workspace Floating on Next Play**（次の実行時にゲームのワークスペースをフローティング化する））に埋め込んで実行しているときは、ウィンドウをエディターが管理しているため**フルスクリーン**は無効になります。エディターからフルスクリーンをテストするには、**Game**（ゲーム）タブのオプションメニューで**Embed Game on Next Play**（次の実行時にゲームを埋め込む）をオフにして独立ウィンドウで起動してください。

垂直同期が有効な場合、モニターのリフレッシュレート以上のFPS上限は無視され、エンジンの上限と垂直同期が競合してリフレッシュレートを下回るのを防ぎます。

物理補間をオフにすると、キャラクターとカメラの位置更新が目に見えて60 Hz刻みになります（`get_global_transform_interpolated()`が直前ティックの位置を返します）。60 Hzを超えるモニターではカクつきとして見え、カメラが毎フレーム更新される一方でボディが物理ティックごとにしか進まないため、旋回中にブレが生じます。

## グラフィックス

デフォルト値はプロジェクトの初期レンダリング設定と一致します。透明な設定ウィンドウの背後でゲームが一時停止したまま、変更がリアルタイムに反映されます。

| 設定項目 | キー | デフォルト | 適用先 |
|---|---|---|---|
| **ジオメトリのアンチエイリアス (MSAA)**：オフ、2×、4×、8× | `graphics/msaa` | 4× | ルート`Viewport.msaa_3d` |
| **スクリーンスペースのアンチエイリアス**：オフ、FXAA、SMAA | `graphics/screen_aa` | オフ | ルート`Viewport.screen_space_aa` |
| **時間的アンチエイリアス (TAA)** | `graphics/taa` | オフ | ルート`Viewport.use_taa`（FSR 2.2選択時はロック） |
| **3Dレンダリング倍率** 50…200% | `graphics/render_scale` | 100% | ルート`Viewport.scaling_3d_scale = value / 100` |
| **解像度スケーリング**：バイリニア、FSR 1.0、FSR 2.2 | `graphics/upscaler` | バイリニア | ルート`Viewport.scaling_3d_mode` |
| **FSRシャープネス** 0…100% | `graphics/sharpness` | 90% | ルート`Viewport.fsr_sharpness = 2 − value / 50`（バイリニア選択時はロック） |
| **メッシュLODしきい値** 0…8 px（0で「最大詳細度」） | `graphics/mesh_lod` | 1 px | ルート`Viewport.mesh_lod_threshold` |
| **太陽の影を有効化** | `graphics/shadows` | オン | レベルの太陽`DirectionalLight3D.shadow_enabled` |
| **シャドウマップ解像度**：512…8192 | `graphics/shadow_size` | 4096 | `RenderingServer.directional_shadow_atlas_set_size()` |
| **影のフィルタリング**：ハード…最高 | `graphics/shadow_filter` | 最高 | `RenderingServer.directional_soft_shadow_filter_set_quality()` |
| **影の描画距離** 10…150 m | `graphics/shadow_distance` | 70 m | レベルの太陽`DirectionalLight3D.directional_shadow_max_distance` |
| **影のカスケードをブレンド** | `graphics/shadow_blend_splits` | オフ | レベルの太陽`DirectionalLight3D.directional_shadow_blend_splits` |
| **影のフェード開始** 0…100% | `graphics/shadow_fade_start` | 80% | レベルの太陽`DirectionalLight3D.directional_shadow_fade_start = value / 100` |
| **SSAO品質**：最低…最高 | `graphics/ssao_quality` | 中 | `RenderingServer.environment_set_ssao_quality()` |
| **SSAO強度** 0…4 | `graphics/ssao_intensity` | 2.00 | レベルの`Environment.ssao_intensity` |
| **スクリーンスペース反射 (SSR)** | `graphics/ssr` | オフ | レベルの`Environment.ssr_enabled` |
| **スクリーンスペース間接照明 (SSIL)** | `graphics/ssil` | オフ | レベルの`Environment.ssil_enabled` |
| **グラデーションの縞模様を軽減** | `graphics/debanding` | オフ | ルート`Viewport.use_debanding` |
| **ボリュームフォグを有効化** | `graphics/volumetric_fog` | オフ | レベルの`Environment.volumetric_fog_enabled` |
| **ボリュームフォグの密度** 0…0.2 | `graphics/volumetric_fog_density` | 0.050 | レベルの`Environment.volumetric_fog_density` |

FSR 2.2には時間的アンチエイリアスが含まれるため、FSR 2.2の選択中は**時間的アンチエイリアス (TAA)**がロックされ、別の方式へ戻すと元の状態へ復帰します。100%を超えるレンダリング倍率ではバイリニアによるスーパーサンプリングが使われます（倍率を100%超に上げるとFSRからバイリニアへ切り替わり、FSRを選ぶと倍率が100%以下に制限されます）。**FSRシャープネス**はFSR選択時だけ編集できます。太陽の影がオフのときは影関連の項目がロックされ、**映像**タブで**アンビエントオクルージョン（SSAO）**がオフのときはSSAO品質と強度がロックされ、ボリュームフォグがオフのときはボリュームフォグの密度がロックされます。現在のレンダラー（MobileまたはCompatibility）で未対応の効果は注記付きでロックされ、Forward+向けの保存値はそのまま保持されます。

**影の描画距離**を変えるとカスケード分割の境界も移動し、**影のカスケードをブレンド**を有効にすると、追加のGPU負荷とわずかな影の精細さの低下と引き換えに分割の継ぎ目が滑らかになります。**影のフェード開始**は最大描画距離付近でのフェードアウトを制御します（80%なら残り20%の範囲で徐々に消え、値を下げるとフェードが長くなり、100%なら境界でくっきり切れます）。いずれもレベル遷移時に新しいレベルの太陽へ引き継がれ、移動しても保存済みの選択は保たれ、リセットするとレベルの初期設定値へ戻ります。

## 映像

**ライティングプリセット**で**クラシック（1.3.0）**と**現在の設定**（デフォルト、2.0.0で制作されたライティング）を切り替えられます。**クラシック（1.3.0）**は太陽の明るさ1.1で1.3.0の空、環境光、霧、トーンマッピングを復元します。プリセットを切り替えると、そのプリセットの画像調整値に戻ります。その後の手動調整は**グラフィックス**設定とは独立して再起動やレベル遷移をまたいで保存されます。

各レベルの`WorldLighting`ルート（`shared/world/lighting/world_lighting.gd`）がそのレベルの`WorldEnvironment`と`Sun`を示します。`DemoImageSettings`（`gdscript/demo/image_settings_applier.gd`）は共有`.tres`プリセットを書き換えないよう、ユーザー設定を適用する前に環境リソース（空や色補正を含む）を個別に複製します。レベル本来のライティングをそのまま保ちたい場合は`DemoImageSettings.use_saved_settings = false`に設定してください。

| 設定項目 | キー | デフォルト（両デモレベル共通） | 適用先 |
|---|---|---|---|
| **ライティングプリセット**：クラシック（1.3.0）、現在の設定 | `image/lighting_preset` | 現在の設定 | ライティング基準（`0`＝クラシック、`1`＝現在の設定） |
| **露出** 0.05…3 | `image/exposure` | 0.95 | `Environment.tonemap_exposure` |
| **コントラスト** 0.5…2 | `image/contrast` | 0.99 | `Environment.adjustment_contrast` |
| **彩度** 0…3 | `image/saturation` | 1.35 | `Environment.adjustment_saturation` |
| **グロー** | `image/glow` | オン | `Environment.glow_enabled` |
| **グローの強さ** 0…1 | `image/glow_intensity` | 0.15 | `Environment.glow_intensity`（グローがオフの間はロック） |
| **アンビエントオクルージョン（SSAO）** | `image/ssao` | オン | `Environment.ssao_enabled` |
| **太陽の明るさ** 0…5 | `image/sun_energy` | 1.50 | レベルの太陽`DirectionalLight3D.light_energy` |
| **影の明るさ** 0…3 | `image/ambient_energy` | 0.80 | `Environment.ambient_light_energy` |
| **霧を有効にする** | `image/fog` | オン | `Environment.fog_enabled` |
| **霧の濃さ** 0…0.04 | `image/fog_density` | 0.0040 | `Environment.fog_density`（霧がオフの間はロック） |

**グラフィックス**と**映像**タブでは見た目の変化を直接確認できるよう、モーダル背景の暗転を無効にしています。表は**現在の設定**の値を示しています。**すべてリセット**を押すと**現在の設定**が選ばれ、レベルとプロジェクトの初期レンダリング値に戻ります。**コントラスト**と**彩度**は**クラシック（1.3.0）**でも機能します。中立でない値にするとその色調整が有効になり、中立の値に戻すと元の処理に戻ります。`user://settings.cfg`を手動編集して範囲外の値を入れた場合は有効範囲に丸められ、不明な選択肢はデフォルトへフォールバックします。

## サウンド

| 設定項目 | キー | デフォルト | 適用先 |
|---|---|---|---|
| **音量** 0…100%（0で「オフ」） | `sound/volume` | 100% | `Master`オーディオバスの音量（`0`でミュート） |
| **足音** | `sound/footsteps` | オン | `CharacterSounds.footsteps_enabled` |
| **ジャンプと着地** | `sound/jump` | オン | `CharacterSounds.jump_enabled` |
| **ダッシュ開始とダッシュ中** | `sound/sprint` | オフ | `CharacterSounds.sprint_enabled`（スクリプトデフォルト：`true`） |

## ネットワーク

プロジェクトに任意のネットワークデモと`network`アドオンが含まれている場合にのみ表示されます（それ以外の場合、このタブは自動的に隠れます）。

| 設定項目 | キー | デフォルト | 適用先 |
|---|---|---|---|
| **ネットワーク接続を暗号化（DTLS）** | `network/dtls_enabled` | オフ | `DemoNetTls`のサーバーおよびクライアントにおける`ENetTransport`暗号化 |

**ネットワーク接続を暗号化（DTLS）**をオンにすると、証明書がまだ存在しない場合にローカルの自己署名証明書（`user://net_dtls.key`および`user://net_dtls.crt`）が作成されます。**暗号化をセットアップ** / **証明書を再作成**では必要に応じて証明書を作成または再生成でき、ファイルや権限のエラーがあればタブ上に直接表示されます。変更は次回のネットワーク接続またはサーバー起動時から反映されます。

もう一つの保存フラグである`network/dtls_prompted`は、ランチャーの初回起動時の暗号化確認ダイアログに応答済みかどうかを記録します。**すべてリセット**を実行しても`network/dtls_prompted`は保持されるため、一度断った確認が再び表示されることはありません。

## 更新

| 設定項目 | キー | デフォルト | 適用先 |
|---|---|---|---|
| **自動確認を有効にする** | `updates/automatic_check` | オフ | 起動時および有効化した直後に新しい安定リリースを確認する |

`application/config/version`を表示し、**新しいバージョンを確認**でGitHub ReleasesとGodot Asset Storeを問い合わせます。より新しい安定リリースが見つかると、公開日、ダウンロードページを開くボタン（Storeに新しいバージョンがあればStoreのページ、なければGitHubのページ）、タブ上のバッジが表示されます。テレメトリは送信せず、エディター内では自動確認を行いません。`UiRoot/UpdateChecker`（`gdscript/updates/update_checker.gd`）はウィンドウの開閉をまたいで常駐するため、進行中の確認はバックグラウンドで完了します。

## 依存する設定

親項目がオフのときに意味を持たない設定は、自動的にグレーアウトされてロックされます。**横移動**なしの後退減速、**マウスのみ**のときの**Eで使える近くのオブジェクトを強調表示**、**ジャンプ**なしのジャンプ高さ、**ダッシュ**なしのダッシュ関連項目、**ダッシュの疲労**なしのスタミナ持続時間、対応トグルなしのカメラ追従時間やピッチ角・高さの目標値、浮遊中の足音などが該当します。

---

*このページは Iso & Orbit 2.0.1 に対応しています。*
