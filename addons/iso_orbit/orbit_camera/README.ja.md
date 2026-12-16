<!-- translation of addons/iso_orbit/orbit_camera/README.md @ 3211620634eb -->
# オービットカメラ

[← ドキュメント目次（デモリポジトリ）](../../../docs/ja/index.md)

[English](README.md) · [Español](README.es.md) · **日本語** · [Português (Brasil)](README.pt_BR.md) · [Русский](README.ru.md) · [Türkçe](README.tr.md) · [简体中文](README.zh_CN.md)

> これは[英語の原文](README.md)の翻訳です。内容が異なる場合は、英語版が正しいものとします。

アイソメトリックやトップダウンゲーム向けのオービットカメラです。任意の`Node3D`ターゲットを追従し、右ボタン＋マウスでオービット回転し、距離とカメラのピッチ角（pitch）が連動した曲線に沿って、または**Inspector**（インスペクター）で形を整えたフレーミングプロファイルのカーブに沿って、マウスホイールでズームします。走行中の独立した自動ヨー追従、ピッチ角の調整、ズームの調整に加え、障害物衝突、任意の遮蔽時引き寄せ、近距離でのターゲットフェードをサポートします。

Iso & Orbitの一部です。Godot 4.7.2と4.8で動作確認済みです。MITライセンス（`LICENSE`を参照）。単体で動作し、他のアドオンは不要です。

| スクリプト | クラス | 役割 |
|---|---|---|
| `orbit_camera_rig.gd` | `OrbitCameraRig`（`Node3D`） | ターゲット追従、右ボタンオービット（`rotating_changed`）、マウスホイールズーム、任意の自動追従 |
| `camera_arm.gd` | `CameraArm`（`Node3D`） | カメラ配置、ジオメトリ回避、任意の遮蔽時引き寄せ、近距離フェード（`get_fade()`） |
| `orbit_camera_framing.gd` | `OrbitCameraFraming`（`Resource`） | フレーミングプロファイル：`OrbitCameraRig.framing`用の、ズームに対するピッチ角と距離のカーブ |
| `editor/`、`plugin.cfg` | — | エディタープラグイン**Iso & Orbit – Camera**：リグの**Inspector**（インスペクター）にあるフレーミングエディター |

## セットアップ

1. このフォルダーを`res://addons/iso_orbit/orbit_camera/`にコピーします。
2. **Project → Project Settings → Input Map**（プロジェクト → プロジェクト設定 → インプットマップ）を開き、`camera_rotate`（右ボタン）、`camera_zoom_in`（マウスホイール上）、`camera_zoom_out`（マウスホイール下）を追加します。アクション名はエクスポートプロパティであり、欠けているアクションは起動時に一度エラーを出力して無効のままになります。
3. 移動するターゲットの子ではなく兄弟としてカメラサブツリーを配置し、**Inspector**（インスペクター）で`CameraRig.target`を割り当て、リグ・アーム・カメラおよび祖先ノードの**Transform → Scale**を`(1, 1, 1)`に保ちます。

   ```text
   Scene
   ├── Character (移動するターゲット)
   └── CameraRig (Node3D + orbit_camera_rig.gd; target = ../Character)
       └── CameraArm (Node3D + camera_arm.gd)
           └── Camera3D (Current = On)
   ```

   リグとアームは最初の直接の子`CameraArm`および`Camera3D`を自動検出します（または`arm` / `camera`を明示的に指定します）。`CameraArm`が実行時に制御するため`Camera3D`のローカルトランスフォームは初期状態のままにしておきます。エディター上ではリグが起動時の画角（`start_zoom`、`start_yaw`）をプレビューしますが、プレビュー用トランスフォームは保存シーンへ書き込まれません。**Inspector → Camera3D → Current**（インスペクター → Camera3D → Current）を有効にしてください（デモの画角はFOV 45°、遠方クリップ面300 mです）。
4. 固体のワールドジオメトリを物理レイヤー1に配置します（`CameraArm.collision_mask`のデフォルトはレイヤー1と3の`0b101`で、レイヤー3は屋根などのカメラ専用ブロッカー用）。キャラクターはこのマスクから外すか、無視したいボディや小道具のルートへ`camera_ignore`グループを付けます。近距離でモデルルートをフェードしたい場合は任意で`CameraArm.fade_target`を指定します（実行時に`fade_target`を差し替えると前のターゲットの透明度が自動で元に戻り、`fade_target`未設定でも`get_fade()`が現在のフェード値を返します）。
5. `target`が物理ティックで動く場合は、**Project → Project Settings → General → Physics → Common → Physics Interpolation**（プロジェクト → プロジェクト設定 → 一般 → 物理 → 一般 → 物理補間。まず右上の**Advanced Settings**（高度な設定）を有効化）を開いてオンにします。リグは`_process()`で`target.get_global_transform_interpolated()`を追従し、自身の物理補間を無効にします（アームとカメラへ継承されます）。
6. 必要に応じて**Project → Project Settings → Plugins**（プロジェクト → プロジェクト設定 → プラグイン）で**Iso & Orbit – Camera**を有効にすると、リグの**Inspector**（インスペクター）で**Framing**の上にフレーミングエディターが表示されます。そこで新しい`OrbitCameraFraming`を割り当て、スライダーでエディターのカメラを経路に沿って動かしながら、そのピッチ角と距離のカーブを調整します。プロファイルはプラグインなしでもゲーム内で機能します。視点そのものを確認するには、3Dビューポートの**Perspective**（透視投影）メニューで**Cinematic Preview**（シネマティックプレビュー）をオンにし、ターゲットが実際のレベル内に立っているシーンでプロファイルを調整してください。**Scene**（シーン）ドックでリグを含むインスタンスを右クリックし、**Editable Children**（編集可能な子）を選んで、そのリグを選択します（保存前に再びオフにしてください）。デモリポジトリには、3 mから100 m先まで既知のサイズの物体を並べたフレーミング検証シーンがあります（[カメラ](../../../docs/ja/systems/camera.md#フレーミングエディター)を参照）。

スクリプトのデフォルトは手動オービット構成（3つの追従スイッチはすべてオフ）です。デモヒーロー向けに調整された追従パラメーターを使うには、`follow_time = 1.1 s`、`follow_pitch_angle = −22°`、`follow_pitch_time = 1.1 s`、`follow_zoom_level = 0.55`、`follow_zoom_time = 1.5 s`、`follow_wait_after_rotate = true`、`height_follow_time = 0.15 s`を設定し、必要に応じて`follow_movement`、`follow_pitch`、`follow_zoom`を有効にしてください。角度は**Inspector**（インスペクター）では度表示、GDScriptではラジアン（`deg_to_rad()`）です。

`follow_wait_after_rotate = true`のとき、手動の右ボタンオービット後はターゲットが減速するか`end_follow_wait()`が新しい移動コマンドを通知するまで自動追従が一時停止します（`playable_hero.tscn`では`PointClickMoveInput.run_requested`を`end_follow_wait()`へ接続しています。`hold_pending_changed`を`set_follow_paused()`へ接続しないでください）。`sharp_turn_speed`はキャラクター旋回速度の半分以下に保ってください（デモの720°/秒に対して360°/秒）。`get_turn_speed_warning(target_turn_speed)`は、ターゲットの旋回速度（ラジアン毎秒）に対してこの条件を確認し、警告テキストを返します。設定に問題がなければ空文字列を返します。

一時停止するとアクティブな右ボタンオービットが終了してカーソルが解放されます。一時停止しないゲーム上（マルチプレイヤーなど）に開くオーバーレイウィンドウでは`end_rotation()`を呼びます。マウスオービットの開始・終了に反応するには`rotating_changed(rotating)`を購読してください。障害物回避とフェードが不要なら`CameraArm`を省いて`Camera3D`を`OrbitCameraRig`直下へ配置しても構いません。

平行移動はデフォルトで無効です。`pan_enabled` を有効にして、`camera_pan` に中ボタン、`camera_pan_modifier` に物理キーの C、`camera_pan_drag` に左ボタンを割り当てます。デフォルトでは C と左ボタンを同時に押し続けます。デモのように C だけで操作するには `pan_require_button` を無効にします。中ボタンはどちらの設定でも使えます。ゲームを一時停止しないメニューでは、開いている間だけ `pan_input_paused` を有効にできます。キーボードフォーカスを持つ UI コントロールが修飾キーの入力を優先して受け取ります。

`pan_speed` が 100% の場合、マウスを 100 ピクセル動かすとズームやピッチ角にかかわらず、注視点が同じ方向に 2.5 m 移動します。方向を反転するには `pan_inverted` を有効にします。ドラッグ中もマウスホイールでズームできます。

平行移動中はマウスをキャプチャし、相対移動量を読み取ります。`pan_gesture_changed` を受けたら `is_panning()` を確認し、`get_pan_anchor()` が返すビューポート座標にポインターを固定します。`pan_changed` は `can_recenter()` の変化も通知します。

`CameraArm` がある場合、注視点は `height_follow_time` の設定に従って地形を追従します。`get_surface_height(at)` は `collision_mask` と `ignored_groups` を使い、指定点の上下 100 m の範囲でアームを遮る最も高い面の高さを返します。交差がなければ `NAN` を返し、リグは直前の高さを維持します。`Camera3D` がリグの直下にある場合、注視点はターゲットの高さに留まります。

リグはアームの原点から追従点までのベクトルをワールド座標系で `CameraArm.target_offset` に設定します。キャラクターのフェードはカメラから追従点までの距離で決まります。オフセットがゼロなら、この距離はアームの長さと一致します。平行移動中は、キャラクターが障害物に隠れていても `pull_in_on_occlusion` によって注視点が見えるようになります。

## テストと範囲

デモリポジトリでは`tests/run_checks.gd -- camera_checks camera_arm editor_authoring`を実行します（コマンドは`docs/ja/testing.md`を参照）。オービット、`rotating_changed`、追従、ズーム、フレーミングプロファイル、衝突、遮蔽引き寄せ、`get_fade()`、実行時の`fade_target`クリーンアップ、入力順、非破壊のエディタープレビュー、およびフレーミングエディターを網羅しています。

`OrbitCameraRig`には`Node3D`ターゲットとスケール未変更の祖先ノードが必要です。`CameraArm`は物理コライダーを検査するため、衝突形状のない表示メッシュでは遮られません。

ズーム曲線の詳細、フレーミングプロファイル、全プロパティ、遮蔽の仕組みは[カメラ](../../../docs/ja/systems/camera.md)、ヒーローの移植は[組み込み](../../../docs/ja/integration.md#デモのヒーローを自分のプロジェクトへ移植する)と[プロジェクトのセットアップ](../../../docs/ja/project-setup.md)を参照してください。

---

*このページは Iso & Orbit 2.0.1 に対応しています。*
