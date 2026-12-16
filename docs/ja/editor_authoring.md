<!-- translation of docs/en/editor_authoring.md @ 2ff0310b150e -->
# エディターでのシーン編集

[← ドキュメント目次](index.md)

> これは[英語の原文](../en/editor_authoring.md)の翻訳です。内容が異なる場合は、英語版が正しいものとします。

このプロジェクトのシーンは、Godotエディター上で直接オーサリングできるように作られています。各コンポーネントは**Inspector**（インスペクター）のプロパティを通じて兄弟ノードを参照し、不正な設定は**Scene**（シーン）ドックにリアルタイムの構成警告として表示し、実行時のカメラ構図・キャラクターモデル・ポータル看板・固体小道具のサイズを3Dビューポート上に直接プレビューします。エディタープレビューは`.tscn`ファイルへ一切保存されないため、gitの差分に現れることはありません。

## 参照と警告

各コンポーネントはエクスポートプロパティ（`PlayableHero.character`、`GroundCharacter.drive`、`OccludedSilhouette.target`など）を通じて連携ノードに接続します。**Scene**（シーン）ドックからノードを**Inspector**（インスペクター）のフィールドへドラッグしてリンクしてください。必須の参照が空だったり、ノードの配置場所が誤っていたり（`NavigationMover`がボディの直下にない、`LevelPortal`の`target_level`が未設定など）、**Input Map**（インプットマップ）のアクションが不足していると、**Scene**（シーン）ドックのノード横に警告アイコンが表示されます。アイコンにカーソルを合わせると原因を確認できます。プロパティの編集、ノードの親子変更、巡回カーブの編集、`LedgeGuard.max_drop`や`FallSettings`の調整に応じて警告は即座に更新され、シーンを開き直す必要はありません。

これらのコンポーネントスクリプトは`@tool`スクリプトですが、エディター内では検証とプレビューだけを実行し、ゲームプレイ入力・物理・タイマーを動かさず、保存済みシーンデータも書き換えません。

## 開始レベル

`gdscript/main.tscn`には`Levels`（`LevelHost`）があり、その子として`World`が置かれ、`Levels.initial_level`に`World`が設定されています。`initial_level`が空の場合、`LevelHost`は最初の`Node3D`の子を選びます。複数の3D子ノードがある状態で`initial_level`が空だと、**Scene**（シーン）ドックに構成警告が表示されます（[レベル](systems/levels.md)を参照）。

## エディターでのカメラ

`Hero/CameraRig`は起動時のカメラ視点を3Dビューポート上にリアルタイムでプレビューします。`target`から`focus_height`だけ上の位置に置かれ、`start_yaw`の向きへ回転し、`start_zoom`に応じたピッチ角と距離になり、`CameraArm`がその距離に`Camera3D`を配置します。**Inspector**（インスペクター）でこれらのプロパティを編集すると、開始ショットの構図が即座に反映されます。

リグのTransform、`Camera3D`のTransform、およびリグ配下にあるアームの`length`は実行時に毎フレーム駆動されるため、エディター上では読み取り専用プレビューとして振る舞います。手動で動かしても元に戻り、リグ配下の`CameraArm.length`は読み取り専用となり、シーン保存時には元の値が維持されるためプレビューが差分に現れません。`target`が未設定のリグはエディター上の配置位置を維持し、ヨー角だけをプレビューします。

マウスホイールでカメラが下がったり上がったりする動きを調整するには、リグの**Inspector**（インスペクター）で**Framing**の上にあるフレーミングエディターを使います。その**Path from the top**（上からの経路）スライダーは、フレーミングプロファイルのピッチ角と距離のカーブを編集している間、このプレビューをカメラの経路に沿って動かします（[フレーミングエディター](systems/camera.md#フレーミングエディター)を参照）。このためにフレーミング検証シーン`gdscript/player/framing_stand/framing_stand.tscn`がカメラの視線に沿って既知のサイズの物体を配置しており、3Dビューポートの**Perspective**（透視投影）メニューにある**Cinematic Preview**（シネマティックプレビュー）でカメラから見た映像を確認できます。

## 設定ウィンドウからの設定

デモでは`SettingsApplier`が保存済みの`user://settings.cfg`をシーン設定値の上に適用し、シーン側の値は未変更キーと**すべてリセット**の基準デフォルトとして機能します。**Inspector**（インスペクター）でヒーローのノードを調整するときは、起動時に保存済みユーザー設定でシーン編集が上書きされないよう、`SettingsApplier.use_saved_settings`（レベルのライティングの場合は`DemoImageSettings.use_saved_settings`）を無効にしてください。`GameSettings`は引き続きエンジンとレンダリングの設定を適用します（[設定](settings.md)を参照）。

## 固体の小道具

固体の小道具は、`StaticProp`（`shared/world/props/static_prop.gd`をアタッチした`StaticBody3D`）をルートとするシーンです。表示メッシュと`CollisionShape3D`ノードが子としてグループ化されているため、3Dビューポート上を左ボタンでクリックすると小道具全体が選択されます：

- **移動**するには`StaticProp`ルートをドラッグします。
- **サイズ変更**するには**Inspector**（インスペクター）の`dimensions`（ローカル軸に沿ったメートル単位）を編集し、メッシュと衝突形状をまとめて拡縮します。軸を`0`のままにすると元のサイズを保ちます（たとえばYだけを上げて柱を高くできます）。ルートや子ノードのスケールは変えないでください。ルートを拡縮すると構成警告が表示されます。
- **柵をつなぐ**ときは、片方の `End` マーカーに次の区間の `Start` マーカーを合わせます。小道具のルート直下にある `Marker3D` は `dimensions` の変更に合わせて動き、小道具本来のサイズには影響しません。
- **外観を変える**場合、メッシュにマテリアルがなければ `surface_material` を使います。インポートしたモデルではこの欄を空にし、`trees/oak_autumn.tscn` など目的の外観のシーンを選びます。新しい外観を作るときは[モデルのインポート規則](../../shared/README.ja.md#基本原則)に従ってください。

インタラクションエリア（`Interactable`、`LevelPortal`、`PointOfInterest`）は独自の設定済み判定範囲を維持します。その形状は小道具の本来のサイズに含まれず、`dimensions`でサイズが変わることもありません。動く見た目用ブランチの外側に配置してください。デモのレバーとかがり火も同じ小道具全体の契約に従っています。固体の形状はそれぞれのプレハブに属し、レベル側では配置と`Lever.brazier`だけを設定します。

共有の小道具シーンは`shared/world/props/`にあります：`solid_box.tscn`（壁、木箱、足場、スロープ）、`campfire.tscn`、`barrel/barrel.tscn`、`house/house.tscn`、`well/well.tscn`、`tent/tent.tscn`、`trees/grove_tree.tscn`（および`trees/`配下の森の木と茂み）、`stones/*.tscn`、`signal_fire/signal_fire.tscn`、`teleport_pad/teleport_pad.tscn`（茂みにはコリジョンがありません）。

1 つのインスタンスだけサイズを変更するには、`StaticProp` のルートを選択します。小道具のシーン自体を編集すると全インスタンスが更新されます。レベル固有のジオメトリは各レベルのフォルダー（`shared/world/levels/world/` または `shared/world/levels/island/`）に置きます。生け垣の迷路では葉のシェーダーに 25 cm 間隔の頂点が必要なため、メッシュのサイズを固定しています。

`StaticProp`内部の子パーツを編集すると本来の境界サイズが自動更新されます（`dimensions = 0`の軸は新しいサイズを採用し、非ゼロの軸は目標サイズを維持します）。新しく`StaticProp`を作成するときは、ビューポートのクリックで小道具全体が選択されるよう、ルートを選択して**3D viewport toolbar**（3Dビューポートツールバー）の**Group Selected Node(s)**（選択したノードをグループ化）ボタンをクリックしてください。サイズ変更時は読み込み・起動時にインスタンス専用の形状コピーが作られるため、保存済みシーンを汚しません。不均一に引き伸ばした球体やカプセルは、引き伸ばした凸形状へ変換されます。

アニメーションするパーツは通常の`Node3D`アンカーの下に配置し、`StaticProp`がアニメーション対象ノードではなくアンカーを拡縮するようにしてください（例：吹きさらしの峰の`CrystalAnchor/Crystal`やレバーの`HandleAnchor/Handle`）。

コライダーを持つ小道具を追加・移動・サイズ変更・削除したときは、必ずナビゲーションメッシュを再ベイクしてください（[ナビゲーションメッシュを再ベイクする](systems/world-and-navigation.md#ナビゲーションメッシュを再ベイクする)を参照）。

## 巡回

緑の谷にいる騎士の巡回ルートを編集するには、`shared/world/levels/world/world.tscn`を開き、**Scene**（シーン）ドックで`Routes/KnightPatrol`（`Path3D`）を選択します。Godotのカーブツールで3Dビューポート上のカーブを編集してください。角を丸めるには**3D viewport toolbar**（3Dビューポートツールバー）で**Select Control Points**（コントロールポイントを選択）をクリックし、ポイントからShiftを押しながらドラッグしてベジェハンドルを引き出します。巡回は経路探索を使わずカーブに沿って直接操舵するため、カーブは生け垣からキャラクター幅程度は離しておいてください。`NavigationRegion3D/Characters/Knight`（`gdscript/npc/knight_patrol.tscn`）は**Route**プロパティでこのカーブを参照しています。待機場所からポイント0への移動および帰還にはナビゲーション経路探索を使います。孤島では`island_patrol.tscn`が`Routes/IslandPatrol`をたどります。ルートが空の場合や`Path3D`がキャラクターの内部に置かれている場合は、巡回ルートノードに構成警告が表示されます。

エディター上では、`PatrolActor`がシーンに書き込まずにモデルと頭上の名前をプレビューします。ルートの**Inspector**（インスペクター）で**Model Scene**、**Speaker Name**、**Blocked Line**を設定してください。巡回の挙動を調整するには、**Scene**（シーン）ドックでインスタンスを右クリックして**Editable Children**（編集可能な子）を有効にし、`Character/PatrolController`を選択して**Cycle Wait**（10秒）、**Waypoint Wait**、**Blocked Delay**（騎士は2.5秒）、**Blocking Distance**（1 m）、**Blocking Angle**（25°）を編集します（[PatrolController](systems/locomotion.md#patrolcontrollerルートを歩く)を参照）。

## レバー、かがり火、ボート

レバーとかがり火のプレハブは`shared/world/levels/world/brazier/brazier_lever.tscn`と`start_brazier.tscn`です。それらのスクリプトとボート（`boat.tscn`）は`gdscript/things/`にあります。緑の谷では`Things/Lever.brazier`が`Things/Brazier`を指しています。レバーの`Interactable`（`addons/iso_orbit/interactables/`）で`prompt_text`、`user_group`、`cursor_shape`、`interaction_range`（または`proximity_area`）を設定し、子の`ClickShape`でホバー／クリック判定ボリュームを定義します。初期状態の`on`と`lit`は**Inspector**（インスペクター）で設定します（ハンドルのアニメーションや炎・ライトの変化は実行時に行われ、エディター上でプレハブを書き換えません）。

孤島では`Things/Boat.route`が`Routes/BoatRoute`（`Path3D`）を指しています。連続周回させるにはカーブを閉じたままにし、`speed`（m/s）と開始位置の`progress`（カーブに沿ったm）を設定してください。子の`Sailing`がプレイ中に進行位置を進めます。ボートは見た目専用で衝突を持ちません。

## エディター側の部分のチェック

ヘッドレスの`tests/run_checks.gd`はゲームプレイのみを検証するため、エディターの`@tool`挙動には専用のエディター内テストシーンが用意されています。Godotで`tests/editor_tool_checks.tscn`を開き、**Scene**（シーン）ドックでルートを選択して**Inspector**（インスペクター）の**Run Checks**をクリックしてください。結果は**Status**と**Results**（シーンには保存されません）、**Output**（出力）、および`.godot/editor_tool_checks/results.json`に出力されます。一時シーンはすべて`.godot/editor_tool_checks/`内だけに作成され（実行ごとにクリア）、プロジェクトのシーンやユーザー設定には一切触れません（[エディターでのチェック](testing.md#エディターでのチェック)を参照）。

---

*このページは Iso & Orbit 2.0.1 に対応しています。*
