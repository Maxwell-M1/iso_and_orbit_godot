<!-- translation of docs/en/systems/camera.md @ e6661c634057 -->
# カメラ

[← ドキュメント目次](../index.md)

> これは[英語の原文](../../en/systems/camera.md)の翻訳です。内容が異なる場合は、英語版が正しいものとします。

`OrbitCameraRig`は任意の`Node3D`ターゲットを追従し、右ボタン＋マウスでその周囲をオービット回転させ、マウスホイールで距離とカメラのピッチ角（pitch）を連動して調整します。子ノードの`CameraArm`はローカル+Z方向に`Camera3D`を配置し、近くのジオメトリに入り込まないようアームを短縮し、必要に応じて近距離でターゲットをフェードさせます。ターゲット走行中の自動ヨー追従、ピッチ角の調整、ズームの調整は、それぞれ独立した3つのオプションです。

```text
PlayableHero (プレイアブルヒーローシーン内の動かないルート)
├── Character (移動するターゲット)
└── CameraRig (OrbitCameraRig; target = ../Character)
    └── CameraArm (CameraArm)
        └── Camera3D (current = true)
```

`OrbitCameraRig`は移動するターゲットの子ではなく兄弟ノードとして配置します。リグ自身がグローバル位置と回転を制御するためです。アームの長さや衝突半径を正確に保つため、リグ、アーム、カメラ、およびそれらのすべての祖先ノードは**Transform → Scale**を`(1, 1, 1)`のままにしてください。リグは描画フレームごと（`_process()`）に`target.get_global_transform_interpolated()`を読み取り、`_ready()`で自身の物理補間を無効にします（子ノードはデフォルトでこのモードを継承します）。ターゲットが物理ティックで動く場合は、必ず**Project → Project Settings → General → Physics → Common → Physics Interpolation**（プロジェクト → プロジェクト設定 → 一般 → 物理 → 一般 → 物理補間。**Advanced Settings**（高度な設定）で表示）を有効にしてください。無効だと、ターゲットが物理ティックごとにカクついて見えます。`height_follow_time`を使うと、補間に加えて垂直方向の平滑化を追加できます（階段で有効です）。

`CameraArm`が実行時にローカル位置と回転を制御するため、`Camera3D`のローカルトランスフォームは初期状態（単位変換）のままにしておきます。`gdscript/player/playable_hero.tscn`では、`Camera3D`の**Inspector → Camera3D → Current**（インスペクター → Camera3D → Current）が有効になっており、視野角（FOV）は45°、遠方クリップ面は300 mです。後から別のカメラがカレントになった場合、ヒーローに視点を戻したいときはこのカメラの**Current**を再度有効にしてください。単体でのセットアップは[カメラ単体で使う](../integration.md#カメラ単体で使う)、**Input Map**（インプットマップ）アクションと物理レイヤーは[プロジェクトのセットアップ](../project-setup.md)を参照してください。

Godotエディター上では、リグが起動時の視点をプレビューします。`target`から`focus_height`だけ上の位置に配置され、`start_yaw`の向きへ回転し、`start_zoom`に応じたピッチ角と距離になり、`CameraArm`はその長さの位置に`Camera3D`を表示します。リグのトランスフォーム、`Camera3D`のトランスフォーム、およびリグ配下のアームの`length`は実行時に駆動されるため、エディターでの変更は元に戻り、リグ配下の`CameraArm.length`は読み取り専用となり、保存時にはシーン元の値が維持されます。`target`が未設定のリグは、エディターで配置した位置をそのまま保ちます（[エディターでのカメラ](../editor_authoring.md#エディターでのカメラ)を参照）。

## どの値が有効になるか

以下の**プロパティ**表にはスクリプトのデフォルト値を記載しています。`gdscript/player/playable_hero.tscn`はその一部を上書きしており、さらにデモの`SettingsApplier`が起動時に`user://settings.cfg`の保存値を適用します（シーンに設定した値をそのまま使うには`SettingsApplier.use_saved_settings`を`false`にします）。`playable_hero.tscn`を単独コピーした場合は、デモの設定ウィンドウや`Settings`自動読み込みなしで動作し、シーン内の値が使われます。

| 設定 | スクリプトのデフォルト | プレイアブルヒーローシーン / 初期状態のデモ |
|---|---:|---:|
| 走行中のヨー、ピッチ角、ズームの追従 | すべてオフ | すべてオフ |
| `follow_time` | 1.5秒 | 1.1秒 |
| `follow_pitch_angle`、`follow_pitch_time` | −40°、1.5秒 | −22°、1.1秒 |
| `follow_zoom_level`、`follow_zoom_time` | 0.55、1.5秒 | 0.55、1.5秒 |
| `follow_wait_after_rotate` | `false` | `true` |
| `height_follow_time` | 0秒 | 0.15秒 |

追従時間と目標値は、対応する追従スイッチが有効なときだけ機能します。`height_follow_time`は手動の右ボタンオービット中も含め、常に垂直方向の追従を滑らかにします。デモでは、`SettingsApplier`が設定ウィンドウの正の**見下ろし角**（度）を負の`follow_pitch_angle`（ラジアン）に変換し、0–100%の**高さ**スライダーをリグの`0`–`1`ズーム範囲へ変換します。

距離と速度はGodotのワールド単位を使います（デモでは1単位＝1 m）。`radians_as_degrees`が付いた角度と角速度は**Inspector**（インスペクター）では度で表示されますが、GDScriptではラジアンで読み書きします。`follow_pitch_angle`には`deg_to_rad(-22.0)`、`sharp_turn_speed`には`deg_to_rad(360.0)`を代入してください。`playable_hero.tscn`にシリアライズされている`-0.383972...`は−22°です。

## オービット、ピッチ角、ズーム

`camera_rotate`（デフォルトは右ボタン）を押したままマウスを動かすとオービット回転します。オービット中はカーソルが捕捉され、ボタン解除・一時停止・フォーカス喪失時に元の位置へ復元されます。`mouse_pitch`が`false`のときはマウスの上下移動が無視され、ピッチ角はマウスホイールのズーム曲線に従います。`mouse_pitch`を有効にするとマウスの上下移動でピッチ角を調整でき、`invert_pitch`でその軸を反転できます。マウスホイールを上に回すとカメラが下がってズームインし、下に回すと上がってズームアウトします。トラックパッドや高解像度ホイールでは`zoom_step`の端数単位で動くことがあります。

ズームは`0`（最近距離）から`1`（最遠距離）に正規化されており、`zoom_step`（デフォルト`0.1`）刻みで変化します。[フレーミングプロファイル](#フレーミングプロファイル)がない場合、アーム長は`near_distance`（5 m）と`far_distance`（20 m）の間で線形補間され、基本のピッチ角は近距離ほど急速に水平へ近づく2区間の曲線に従います。

| ズーム | 距離 | 基本のピッチ角 |
|---:|---:|---:|
| `0` | 5 m | −22° |
| `0.2`（`flatten_end_zoom`） | 8 m | −22° |
| `0.5`（`flatten_start_zoom`） | 12.5 m | −38.5° |
| `0.55`（`start_zoom`） | 13.25 m | −40.15° |
| `1` | 20 m | −55° |

ズーム`0.2`から`0.5`の間ではカメラを下げるにつれてピッチ角が素早く水平に近づき、より遠くの前方を見通せるようになります。`0.2`未満では距離だけが変わります。マウスのピッチ角操作と追従ピッチ角はこの曲線にオフセットを加え、`[min_pitch, max_pitch]`（−80°から−8°）の範囲にクランプされます。`mouse_pitch`を無効にすると、`follow_pitch`がピッチ角目標を保持している場合を除き、マウスのオフセットはクリアされます。`rotation_sharpness`と`zoom_sharpness`は手動のマウス入力とマウスホイール入力を平滑化します（`0`で入力を即時反映）。

### フレーミングプロファイル

`OrbitCameraFraming`リソースは、ズームに対する2つの`Curve`リソースを保持します。`pitch_curve`（度。負の値で下を向き、−90°で真下を向く）と`distance_curve`（注視点からカメラまでのメートル単位の距離）です。これをリグの`framing`プロパティに割り当てると、各カーブがそれぞれの担当部分についてリグ自身の設定を置き換えます。`pitch_curve`は`near_pitch`、`far_pitch`、`flatten_start_zoom`、`flatten_end_zoom`を、`distance_curve`は`near_distance`と`far_distance`を置き換えます。空のカーブはその部分をこれらの設定に任せ、`framing`をクリアすると（プレイ中でも）リグ自身の曲線に戻ります。`min_pitch`、`max_pitch`、マウスのピッチ角操作、追従は、プロファイルの上でも引き続き機能します。

カーブの定義域全体は、**Min Domain**と**Max Domain**の値にかかわらず、ズーム`0`（最も低い位置）から`1`（最も高い位置）までに対応します。新しいプロファイルはリグのスクリプトデフォルトに相当するカーブから始まるため、形を変えるまではプロファイルのないリグとまったく同じ構図でカメラを配置します。プロファイルはリソースファイルなので、複数のリグで共有でき、ゲームはプレイ中にプロファイルを切り替えられます（デモの**カメラプロファイル**設定がこれを行います。[設定](../settings.md#カメラ)を参照）。コードからは、`OrbitCameraFraming.make_pitch_curve(near_pitch, far_pitch, flatten_start_zoom, flatten_end_zoom)`（角度は度）と`make_distance_curve(near_distance, far_distance)`で、指定したリグ設定と一致するカーブを作成できます。

### フレーミングエディター

このパッケージのエディタープラグイン**Iso & Orbit – Camera**は、リグの**Inspector**（インスペクター）で**Framing**の上にフレーミングエディターを追加します。**Project → Project Settings → Plugins**（プロジェクト → プロジェクト設定 → プラグイン）で有効にしてください（デモでは有効になっています）。ゲームでプラグインが必要なのはこのエディターを使う場合だけで、プロファイル自体には必要ありません。グラフは、マウスホイールを上に回したときのカメラの動きと同じ向きに、カメラの経路に沿って上（左、ズーム`1`）から下（右、ズーム`0`）へ進みます：

- **Path from the top**（上からの経路）は、エディターの3Dビューポート内でカメラをこの経路に沿って動かすため、各高さでの実際のピッチ角と視界を確認できます。このプレビューは何も保存されず、ゲームはこれまでどおり`start_zoom`から始まります。スライダーのすぐ下にある側面図には、カメラ、地面まで届くその視野の枠、経路全体が描かれます。
- **Pitch**（ピッチ角）と**Distance to the aim point**（注視点までの距離）はプロファイルのカーブを表示し、比較用にリグ自身の設定を破線で示します。ピッチ角のグラフでは`min_pitch`と`max_pitch`を超えるピッチ角が網掛けされ、地平線がフレームの上端に入るピッチ角（カメラの垂直視野角の半分）に印が付きます。
- **Ground in view ahead**（前方に見える地面）は、フレームの上端がターゲットの前方どこまでの地点で地面と交わるかを表示します（上端が地平線より上に出る範囲は網掛け）。

ポイントはドラッグで移動できます（端点は上下にのみ動き、それ以外のポイントは隣のポイントの間にとどまります）。何もない場所を左ボタンでダブルクリックするとポイントを追加し、ポイントを右ボタンでクリックすると削除します（少なくとも2つは残ります）。各編集は**Undo**（元に戻す）の1ステップ（Ctrl+Z）となり、シーンを保存するとプロファイルの`.tres`ファイルに書き込まれます。プロファイルがない場合、パネルにはリグ自身の設定が表示されます。プロファイルを作るには、空の**Framing**フィールドをクリックして**New OrbitCameraFraming**を選び、同じフィールドのメニューにある**Save As...**（名前を付けて保存...）でファイルに保存します。

スライダーを動かしながらカメラに映る映像を確認するには、3Dビューポート左上の**Perspective**（透視投影）メニューで**Cinematic Preview**（シネマティックプレビュー）をオンにします。プロファイルは既知のサイズの物体と並べて判断してください。場所は次の2つのいずれかです：

- **フレーミング検証シーン**`gdscript/player/framing_stand/framing_stand.tscn`：1 mグリッド（10 mごとに太い線）の草地に立つヒーロー、3 mから100 m先までに並ぶデモのキャラクター、樽、テント、井戸、家、木、そして距離を示す看板があります。このシーンの`Hero`ではすでに**Editable Children**（編集可能な子）がオンになっているので、`Hero/CameraRig`を選択してください。ここで割り当てたプロファイルは、ヒーローシーンもデモのデフォルトプロファイルも変更しません。
- **実際のレベル**：`gdscript/main.tscn`を開き、**Scene**（シーン）ドックで`Hero`を右クリックし、**Editable Children**（編集可能な子）を選んで`Hero/CameraRig`を選択します。`main.tscn`が元のまま保たれるよう、シーンを保存する前に**Editable Children**（編集可能な子）を再びオフにしてください。

## 追従モード

`follow_movement`、`follow_pitch`、`follow_zoom`を任意の組み合わせで有効にすると、走行中に水平移動の背後へ自動旋回し、目標のピッチ角やズームへ近づけます。リグは物理ティックごとの水平移動量を`target`のトランスフォームから直接計算するため、キャラクター側に速度プロパティは不要です。追従は`follow_min_speed`未満では作動せず、その2倍の速度で滑らかに最大強度へ達します。停止すると追跡中の進行方向がリセットされ、次の走行に備えます。

各追従軸はそれぞれ独立した滑らかなスプリングで動作します。時間プロパティは、全速走行中に静止状態から変化量の95%を完了するおおよその時間です（`follow_max_turn_speed`の上限にかからない場合）。`0`を指定すると即時の変化を要求します。ターゲットが停止するか追従が一時停止すると、動作中のスプリングは急停止せず`rotation_sharpness` / `zoom_sharpness`で滑らかに減速します。追従はリグを直接駆動するため、手動入力の平滑化による余計な遅延は加わりません。

| プロパティ | スクリプトのデフォルト | 効果 |
|---|---:|---|
| `follow_movement`、`follow_time` | `false`、1.5秒 | 水平移動の背後へ自動ヨー旋回。収束までの目安時間 |
| `follow_max_turn_speed` | 0°/秒 | 自動ヨー旋回の最大速度。`0`で上限無効（即時旋回を含む） |
| `follow_toward_camera_angle` | 30° | カメラへ真正面に向かう方向からこの角度以内の走行を無視し、2倍の角度までに最大強度へ滑らかに移行（`0`でガード無効） |
| `sharp_turn_speed` | 360°/秒 | これより速い急旋回や反転中の途中方向を無視し、新しい方向で再開する（`0`でガード無効） |
| `teleport_speed` | 50 m/秒 | 物理ティック間の水平速度がこのしきい値を超えると走行ではなくテレポートとみなす |
| `follow_pitch`、`follow_pitch_angle`、`follow_pitch_time` | `false`、−40°、1.5秒 | ヨーとは独立してこの下向きピッチ角へ近づける |
| `follow_zoom`、`follow_zoom_level`、`follow_zoom_time` | `false`、0.55、1.5秒 | ヨーやピッチ角とは独立してこの`0`–`1`ズーム値へ近づける |
| `follow_min_speed` | 1 m/秒 | 追従を開始する最小水平速度。2倍の速度で最大強度になる |
| `follow_wait_after_rotate` | `false` | 右ボタンを離した後も、速度が`follow_min_speed`を下回るか`end_follow_wait()`が呼ばれるまで手動オービットした視点を保つ |

`follow_toward_camera_angle`と`sharp_turn_speed`はどちらも**ヨー追従のみ**に作用します。カメラへ向かって走る間や急反転中でもピッチ角とズームの調整は継続し、進行中のヨー旋回は滑らかに惰性停止します。ヒーローのデフォルト`LocomotionSettings.turn_speed`である720°/秒に対して、`sharp_turn_speed`＝360°/秒は緩やかなカーブを許しつつ急反転を除外します。キャラクターの旋回速度を変更したときは、`sharp_turn_speed`を`turn_speed`の半分以下に保ってください。正のしきい値が`turn_speed`に達していると`PlayableHero`が起動時に警告を出します。`follow_toward_camera_angle`を`0`にすると、カメラへ真正面から向かう走行でも背後へ回り込むようになります。

`follow_pitch`と`follow_zoom`の両方を有効にすると、ズームがアーム距離を駆動し、ピッチ角追従がズーム曲線の変化を相殺するため、視点は独立して`follow_pitch_angle`と`follow_zoom_level`へ収束します。走行中でも手動の右ボタンオービットとマウスホイールズームはそのまま使え、操作後に有効な追従軸が緩やかに戻ります。`height_follow_time`はズームとは独立しており、ターゲットの**ワールドY座標**の追従（特に階段）を滑らかにします。`0`で正確に追従し、`0.15 s`（ヒーローシーンのデフォルト）では垂直段差の95%をおおよそその時間で追従します。

### 追従が一時停止するとき

右ボタンを押している間、3つの追従動作はすべて一時停止します。`follow_wait_after_rotate`が有効な場合、0.2秒以上または2 px以上の右ボタンオービットを終えると、現在の走行が終わるまで選んだカメラ角度が保持されます（右ボタンを離す前にフォーカス喪失や一時停止が起きた場合も同様。短いタップでは待機に入りません）。待機は、ターゲットが`follow_min_speed`未満に減速する、`end_follow_wait()`が呼ばれる、`snap()`が呼ばれる、`target`が変わる、または1ティックの移動が`teleport_speed`を超えたときに終了します。前の走行が止まる前に次の走行が始まることもあるため、`follow_wait_after_rotate`を有効にするときは`PointClickMoveInput.run_requested`を`OrbitCameraRig.end_follow_wait()`へ接続してください。このシグナルがないと、動き続けるターゲットに対してカメラがいつまでも待機し続ける場合があります。

左ボタンクリックはカメラ追従を中断しません。`hold_delay`（0.2秒）の間もヨー、ピッチ角、高さの追従は通常どおり継続し、新しい目的地をクリックすると追従先の方向が更新されるだけです。1.3.0以前のバージョンのように`PointClickMoveInput.hold_pending_changed`を`set_follow_paused()`へ接続しないでください。クリックするたびにアクティブなカメラ旋回が止まって最初からやり直しになります。`playable_hero.tscn`では、新しい左ボタンクリック、左ボタン長押し、または右ボタン＋WASDの走行で`run_requested`がオービット後の待機を解除しますが、すでに左ボタン長押し中の右ボタン見回しは右ボタンを離しても新しい走行とはみなされません。`PointClickMoveInput.keep_aim_on_camera_turn`がカメラ回転中も非表示カーソルを地面上の照準点へ固定するため、移動方向がカメラを追い回すことはありません。

`Engine.time_scale`が`0`のとき、追従スプリングは状態を凍結し、時間が再び進み始めるとその状態から再開します。手動で位置を変更した後や`teleport_speed`未満の短いテレポートの後は、`snap()`を呼んでリグとアームを即座に再配置し、移動履歴をリセットしてください。

## プロパティ

| グループ | プロパティ | スクリプトのデフォルト | 意味 |
|---|---|---:|---|
| **Target** | `target` | — | 追従対象の`Node3D` |
| **Target** | `arm`、`camera` | — | 未設定なら最初に一致する直接の子を使用。`camera`は`CameraArm`を省く場合のみ指定 |
| **Input** | `rotate_action`、`zoom_in_action`、`zoom_out_action` | `camera_rotate`、`camera_zoom_in`、`camera_zoom_out` | **Input Map**（インプットマップ）のアクション。欠けていると起動時に一度エラーを出力 |
| **Input** | `mouse_sensitivity`、`mouse_pitch`、`invert_pitch`、`zoom_step` | 0.25°/px、`false`、`false`、`0.1` | 右ボタンオービット感度、マウス縦移動ピッチ角の切り替え、ピッチ角反転、マウスホイールの刻み幅 |
| **Framing** | `focus_height` | 1.2 m | `target`原点からの注視点の高さ |
| **Framing** | `framing` | — | 任意の`OrbitCameraFraming`プロファイル。そのカーブが以下のピッチ角と距離の設定を置き換える |
| **Framing** | `near_distance`、`far_distance` | 5 m、20 m | ズーム`0`と`1`でのアーム長 |
| **Framing** | `near_pitch`、`far_pitch` | −22°、−55° | ズーム`0`と`1`での基本のピッチ角 |
| **Framing** | `flatten_start_zoom`、`flatten_end_zoom` | `0.5`、`0.2` | ピッチ角が急速に水平へ近づくズーム区間 |
| **Framing** | `min_pitch`、`max_pitch` | −80°、−8° | マウスおよび追従オフセットを含む最終的なピッチ角の制限 |
| **Framing** | `start_zoom`、`start_yaw` | `0.55`、45° | 初期ズームとワールド軸基準のヨー角（後から`look_along()`で変更可能） |
| **Smoothing** | `rotation_sharpness`、`zoom_sharpness` | `30`、`10` | 入力の平滑化レート（`0`で即時） |
| **Smoothing** | `height_follow_time` | 0秒 | 垂直追従が約95%完了するまでの時間（`0`でワールドYを正確に追従） |

`OrbitCameraRig`のシグナルとメソッド：

- `rotating_changed(rotating)`：右ボタンによるマウスオービットが開始（`true`）または終了（`false`）したときに発火（`end_rotation()`、一時停止、フォーカス喪失時を含む）。
- `look_along(direction)`：**ワールド空間**の方向ベクトルの水平成分へカメラを即座に向け、進行中の自動ヨー追従を止めます。
- `snap()`：ターゲット位置、ヨー、ピッチ角、ズーム、および`CameraArm`の衝突判定を即座に適用します。テレポート後に呼び出してください。
- `set_follow_paused(paused)`：再開されるまで自動追従を一時停止します（会話中など）。動作中の追従は減速して止まり、再開後は最初から動き出すため、クリックのような短いイベントには使わないでください。
- `end_follow_wait()`：オービット後の待機を解除し、新しい移動コマンドで追従が再開できるようにします。
- `end_rotation()`：右ボタンを離したときと同様にアクティブな右ボタンオービットをキャンセルし、カーソルを復元します。一時停止時は自動で呼ばれ、動作中のマルチプレイヤーセッション上に開くオーバーレイウィンドウでは明示的に呼び出されます。
- `get_turn_speed_warning(target_turn_speed)`：ターゲットの旋回速度（ラジアン毎秒）を受け取り、ガードが有効で`sharp_turn_speed`がその速度を下回っていないとき（ターゲットの旋回が急旋回とみなされなくなるとき）に警告テキストを返します。それ以外では空文字列を返します。`PlayableHero`はこれを構成警告として報告します。
- `get_zoom_pitch(zoom)`と`get_zoom_distance(zoom)`：`0`から`1`のズームでマウスホイールが与える基本のピッチ角（ラジアン）と距離（メートル）を返します。値は`framing`またはリグの設定から求められ、マウスのピッチ角操作、追従、ピッチ角の制限を加える前のものです。
- `set_editor_preview_zoom(zoom)`：エディター内でのみ、`start_zoom`の代わりにそのズームでリグを表示します（負の値で`start_zoom`に戻ります）。フレーミングエディターの**Path from the top**スライダーがこれを使います。
- クエリ：`get_zoom()`、`is_rotating()`、`is_follow_paused()`、`is_follow_waiting()`、`is_target_turning_sharply()`。

リグには`CameraArm`または`Camera3D`の子ノード（または明示的な`arm` / `camera`参照）が必要で、どちらもない場合はデバッグビルドでアサーションが発生します。リグはグローバル回転を直接書き込むため、動かない親ルート（`PlayableHero`など）が回転していても、`start_yaw`、`look_along()`、およびヨー追従は常にワールド軸で動作します。

## 障害物、遮蔽、フェード

デフォルトで`CameraArm`は`keep_out_of_geometry`を有効にしており、希望するカメラ位置に置いた半径`probe_radius`のプローブ球がマスク対象の物理ボディの外側に収まるよう保ちます。壁、斜面、屋根などがその球と重なる場合、アームは即座に短くなります。ターゲットとカメラの間にある薄い障害物（柵など）は、その後ろに十分な空間がある限りアームを縮めません。ターゲットを隠す障害物の手前へカメラを引き寄せたい場合は`pull_in_on_occlusion`を有効にします。`occlusion_delay`経過後にアームが前方へ引き寄せられ（最小`min_pull_in_length`まで）、視界が開けて`return_delay`待ってから滑らかに元の長さへ戻ります（戻る経路上に障害物がある場合は突き抜けず飛び越えて戻ります）。

### アームが障害物の後ろの空間とボディ内部を見分ける方法

アームはまず希望の終点にカメラ球が収まるかを検査するため、終点自体が空いていれば柵の後ろにカメラを留めておけます。希望の終点がコライダーに触れているか内部にある場合、ターゲット寄りに空いた位置を探索します。Joltのシェイプキャストはキャスト開始時点ですでに重なっているコライダーを無視するため、`CameraArm`は開始ボリュームを別途検査し、2つのコライダーが近接している場合（崖のすぐ手前に柵がある場合など）はさらにターゲット寄りの位置から探索をやり直します。

球プローブと視線レイはどちらも`collision_mask`（デフォルトは`0b101`、レイヤー1と3）を使います。デモではレイヤー1がワールドジオメトリ、レイヤー3が`RoofCameraBlocker`のようなカメラ専用ブロッカーであり、キャラクター（レイヤー2）と見えない境界（レイヤー4）がアームを押し出すことはありません。`ignored_groups`（デフォルトは`camera_ignore`）に含まれるボディ、またはそのグループのノード配下にあるボディはスキップされます。小道具のルートに`camera_ignore`を付ければすべてのインスタンスが除外されます。実行時のマスク判定にはレイヤー名ではなくレイヤー番号が使われる点に注意してください。`keep_out_of_geometry`を無効にすると、`pull_in_on_occlusion`の設定に関わらず背後の壁からの保護が無効になります。

デフォルトの5つの`occlusion_points`は、**アームの原点**（`target`原点から`focus_height`上。+Xはカメラ右、+Yは上、+Zは水平にカメラ側）を基準に胸、頭、膝、左右の側面をサンプリングします。`occlusion_share = 0.75`では5点中少なくとも4点が遮られる必要があります。背の高いモデルや浮遊モデルでは`focus_height`と`occlusion_points`を調整してください（`CharacterHover`はデフォルトでヒーローモデルを0.35 m持ち上げます）。

`fade_target`は任意です。指定すると、`CameraArm`はアーム長が`fade_start_length`未満になるにつれて配下のすべての`GeometryInstance3D`の`transparency`を変化させ、`fade_end_length`で`fade_transparency`に達します（`playable_hero.tscn`では`Character/Visual`を指定）。実行時に`fade_target`を差し替えると、前のターゲットの透明度を自動で`0`に戻し、新しいターゲットへ現在のフェードを適用します。`get_fade()`は`fade_target`が未設定でも現在のフェード係数（`0`から`fade_transparency`）を返すため、カスタムシェーダーや3Dオーバーレイ（ネットワークデモの接続切断バッジなど）がキャラクターのフェードに合わせられます。近距離フェードはオプションの`OccludedSilhouette`アドオンとは独立しています。

| プロパティ | スクリプトのデフォルト | 意味 |
|---|---:|---|
| `length`、`camera` | 10 m、— | 希望するアーム長（リグの子なら`OrbitCameraRig`が駆動）および未設定時に使われる直接の子`Camera3D` |
| `keep_out_of_geometry`、`probe_radius` | `true`、0.3 m | カメラのプローブ球をマスク対象ジオメトリの外側に保つ |
| `collision_mask`、`ignored_groups` | レイヤー1＋3、`camera_ignore` | 衝突・遮蔽判定の対象物理レイヤーと除外ノードグループ |
| `pull_in_on_occlusion`、`min_pull_in_length`、`pull_in_sharpness` | `false`、2.5 m、`10` | 遮蔽時の引き寄せ有効化、最小引き寄せ長、内側へ寄る鋭さ（`0`で即時） |
| `occlusion_points`、`occlusion_share`、`occlusion_delay` | 5点、`0.75`、0.25秒 | 視認サンプルのオフセット、遮蔽割合しきい値、引き寄せ開始までの遅延 |
| `return_delay`、`return_sharpness` | 0.3秒、`4` | 遮蔽解消後に元の長さへ戻る際の待機時間と滑らかさ（`0`なら待機後に即時） |
| `fade_target`、`fade_start_length`、`fade_end_length`、`fade_transparency` | —、1.5 m、0.7 m、`0.75` | 任意の近距離ターゲットフェード。`fade_end_length`で最大の`fade_transparency`に達する |
| `debug_draw` | `false` | 希望/現在のアーム長、プローブ球、視線レイを描画（別カメラから見ると確認しやすい） |

`CameraArm`のメソッドとクエリ：`snap()`は戻り遅延なしで衝突を再計算してカメラを配置し、`get_current_length()`は障害物反映後の実際のアーム長を返し、`is_pulled_in_by_occlusion()`はターゲット遮蔽によって現在アームが引き寄せられているかを報告し、`get_fade()`は現在の近距離フェード透明度（`0`から`fade_transparency`）を返します。

自動テストは`tests/camera_checks.gd`と`tests/camera_arm_checks.gd`にあり、追従タイミング、カメラ方向走行と急旋回のガード、オービット後の待機、`rotating_changed`、ピッチ角/ズームの調整、フレーミングプロファイル、階段での垂直平滑化、障害物回避、引き寄せ、除外グループ、`get_fade()`、および実行時の`fade_target`切り替えを検証します。`tests/editor_authoring_checks.gd`はフレーミングエディターを検証します。

---

*このページは Iso & Orbit 2.0.0 に対応しています。*
