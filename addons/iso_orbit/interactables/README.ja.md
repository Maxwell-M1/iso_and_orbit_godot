<!-- translation of addons/iso_orbit/interactables/README.md @ 7363847bce5b -->
# インタラクト可能オブジェクト

[← ドキュメント目次（デモリポジトリ）](../../../docs/ja/index.md)

[English](README.md) · [Español](README.es.md) · **日本語** · [Português (Brasil)](README.pt_BR.md) · [Русский](README.ru.md) · [Türkçe](README.tr.md) · [简体中文](README.zh_CN.md)

> これは[英語の原文](README.md)の翻訳です。内容が異なる場合は、英語版が正しいものとします。

カーソル応答、非破壊のハイライトオーバーレイ、統一された射程判定を備えた3Dインタラクト可能オブジェクトです。任意の小道具、ポータル、キャラクターの下に`Interactable`を置き、`InteractablePointer`をカメラへ向けるだけで、各操作の実行方法はゲーム側やネットワークサーバー側が自由に決められます。

Iso & Orbitの一部です。Godot 4.7.2と4.8で動作確認済みです。MITライセンス（`LICENSE`を参照）。

## 内容

| ファイル | クラス | 役割 |
|---|---|---|
| `interactable.gd` | `Interactable`（`Area3D`） | 専用物理レイヤー上のクリック／ホバー判定、統一された`can_interact()`と`get_refusal_reason()`、優先度と距離で選ぶ`pick_nearby()`、`approach_point`／最寄りナビメッシュへのフォールバック、任意の`track_proximity`シグナル（`actor_entered_range`、`actor_exited_range`）、非破壊の`material_overlay`ハイライト |
| `interactable_pointer.gd` | `InteractablePointer`（`Node`） | マウス・カメラ・対象が動いたときのみフレーム単位で実行するカメラレイキャスト、`priority`による優先解決、任意の壁遮蔽チェック（`occluder_mask`）、UIおよびカーソルモードに応じた抑制、カーソル形状の自動復元、`get_debug_facts()`（ポインターが捉えている内容をデバッグパネル向けのデータとして返す） |
| `interactable_debug_view.gd` | `InteractableDebugView`（`Node3D`） | `visible`が`true`のときにクリック判定ボリューム、接近地点、射程を3Dで重ねる任意のオーバーレイ |

単体で動作し、他のアドオンは不要です。遠くからクリックした`Interactable`へ`NavigationMover`を自動で歩かせるには、`addons/iso_orbit/click_to_move/`と`addons/iso_orbit/adapter_click_to_move_to_interactables/`（`ClickToInteract`）を追加してください。

## セットアップ

1. このフォルダーを`res://addons/iso_orbit/interactables/`にコピーします。
2. **Project → Project Settings → Layer Names → 3D Physics**（プロジェクト → プロジェクト設定 → レイヤー名 → 3D物理）でクリック可能な対象用の物理レイヤーを確保します（既定はレイヤー5、マスクビット`16`）。
3. インタラクト可能な3Dオブジェクトの子として`Interactable`ノードを追加し、クリック／ホバー範囲をオブジェクトに沿わせる1つ以上の`CollisionShape3D`を子に置きます：

   ```
   Lever              StaticBody3D
   ├── Mechanism      Node3D（表示メッシュ）
   ├── SolidCollision CollisionShape3D（レイヤー1）
   └── Interactable   Area3D（interactable.gd、レイヤー5、マスク0）
       └── ClickShape CollisionShape3D
   ```

   **Inspector**（インスペクター）で`prompt_text`、`cursor_shape`、`priority`、`user_group`、`interaction_range`（常にオブジェクト本体から計測）または`proximity_area`（ポータル床や片側マットなどのカスタム`Area3D`トリガー）、任意の`approach_point`（マウスクリックでキャラクターが歩いていく範囲内の`Marker3D`）、および`highlight_target`／`highlight_material`を設定します。近くのアクターへキーボード用のアクションプロンプトも出したい場合は`track_proximity`を有効にします（`actor_entered_range`／`actor_exited_range`）。`Interactable`の**Collision → Layer**、**Mask**、**Monitoring**を変更しても、**Inspector**（インスペクター）はそれぞれクリック用レイヤー、マスクなし、監視なしに戻します。
4. ゲームシーン（例：プレイヤーのルート配下）に`InteractablePointer`ノードを追加し、**Inspector**（インスペクター）で`camera`と`default_highlight_material`を割り当てます。カメラ回転中、長押し移動中、レベル遷移中などにホバーを一時停止したい場合は`suppress_check`を設定します。
5. `Interactable.interacted(actor)`をオブジェクトの処理へ接続します。サーバー権威マルチプレイヤーではネットワークレプリカ上でローカルに`interact()`を呼ばず、レベル相対パスをサーバーへ送り、同じ`can_interact()`判定を用いる`interactable.interact(server_character)`をサーバー側で実行してください。
6. キー操作の対象を近くの候補から選ぶには、候補の位置と優先度を`Interactable.pick_nearby()`に渡します。この関数は優先度が最も高く、その中で最も近い候補のインデックスを返します（ヒステリシスと向きのタイブレーク付き）。候補はインタラクト可能オブジェクト（その`get_range_anchor()`）でも、ポータルなどゲームが提供するその他の対象でも構いません。

## ハイライトとカスタムカーソル

- ハイライト有効時は、`highlight_target`（未指定なら親`Node3D`）配下の`MeshInstance3D`にある`GeometryInstance3D.material_overlay`へ`Material`を設定し、`Label3D`、`Sprite3D`、パーティクルは除外します。メッシュは有効化のたびに収集されるため、動的に生成・差し替えされるモデルも追加設定なしで動作します。名前付きハイライトソース（`set_hovered()`と`set_highlight_source()`）は独立しており、ポインターのホバーと近接キープロンプトが互いを打ち消しません。元のオーバーレイは、すべてのソースが解除され、かつ`Interactable`が適用したマテリアルのままである場合のみ復元されます。
- `InteractablePointer`は`Input.set_default_cursor_shape()`でカーソルを変更し、`Input.mouse_mode`には一切触れません。独自のカーソル画像を使うゲームは、起動時に`Input.set_custom_mouse_cursor()`でDPIスケーリング済みテクスチャを`Input.CursorShape`スロットへ登録できます。

## ライフサイクルとデバッグ

- `Interactable`と`InteractablePointer`は、ツリーに入るたびに使用するノードへ接続し、ツリーから出るときにそれらとの接続を解除するため、ゲーム側で別の親ノードの下へ移動できます。一時停止の後やツリーへ戻った後、ポインターはマウスが動くのを待たずに対象を選び直します。ホバー中のオブジェクトが解放されると、`hovered_changed`で`null`が通知されます。
- `InteractableDebugView`はワールド内にのみ描画します。地面上の線がちらつかないように各線を少しカメラ側へ寄せ（`lift_toward_camera`）、また線が`Label3D`の看板の文字を覆わないように、他のすべての半透明物よりも下に描画します。小さなリングは、アクターがオブジェクトを使う前に歩いて乗る地点を示します。これはオブジェクトの`approach_point`（オブジェクトへの線付き）か、その`proximity_area`の場所です。どちらも持たないオブジェクトにはこの地点がありません。アクターが射程リングに入った時点ですぐに使用するためです。テキストで表示するには、デバッグパネルに`InteractablePointer.get_debug_facts()`を渡します。ホバー中のオブジェクト、その優先度と射程、インタラクト可能オブジェクトの数、レイキャストの回数、ホバーが抑制されているかどうかが得られます。

## テストと範囲

デモリポジトリでは、`tests/run_checks.gd -- interactables`を実行します（コマンドは`docs/ja/testing.md`を参照）。

`Interactable`自体は入力を読まず、ゲーム状態も直接変更しません。ハイライトは純粋にローカルな視覚表現であり、ネットワーク越しには複製されません。

---

*このページは Iso & Orbit 2.0.0 に対応しています。*
