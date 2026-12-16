<!-- translation of shared/README.md @ 64526a721076 -->
# 共有リソースの構成（`shared/`）

[English](README.md) · [Español](README.es.md) · **日本語** · [Português (Brasil)](README.pt_BR.md) · [Русский](README.ru.md) · [Türkçe](README.tr.md) · [简体中文](README.zh_CN.md)

> これは[英語の原文](README.md)の翻訳です。内容が異なる場合は、英語版が正しいものとします。

これらのルールは、`shared/`内のデモアセットをどこに置き、何を参照してよいかを定めます。`tests/resource_checks.gd`は、依存の方向、未使用のアセット、隠されたマテリアル、モデルのインポート設定、インポートしたモデル内部の編集、テクスチャの形式とサイズ、`shared/world/materials/`内の`.tres`ファイル数を検査します。その他のルールは手作業で守ります。プロジェクトに必要になったら構成を変更してください（[構成の見直し](#構成の見直し)を参照）。

## 基本原則

1. **2回ルール（まずローカル、次に共有）。**
   - 1つのモデル、ゾーン、レベルだけが使うリソースは、その所有者の隣に置きます。
   - 2つ目の独立したオブジェクトやレベルが必要とした時点で、共有ライブラリ（`props/`、`materials/`、`textures/`、`shaders/`）へ移します。
2. **厳格な依存の方向（個別 → 汎用）。**参照は`levels/<level>/`から`props/`へ、`materials/`へ、`textures/`と`shaders/`へという方向にだけ向かいます。チェックは`shared/`のシーン、リソース、スクリプト、シェーダー、モデルのインポート設定内のすべての`res://`パスを読み取ります：
   - `shared/world/props/`は`shared/world/levels/`を参照しない。
   - `shared/world/materials/`は`levels/`や`props/`を参照しない。
   - `shared/world/textures/`と`shared/world/shaders/`は`levels/`、`props/`、`materials/`を参照しない。
   - `shared/world/lighting/`は`levels/`や`props/`を参照しない。
   - `shared/characters/`、`shared/audio/`、`shared/ui/`は`shared/world/levels/`を参照しない。
   - `shared/`内のものは`gdscript/`を参照しない。ただし、チェックが列挙し[既知の問題](../docs/ja/known-issues.md#プロジェクトファイル)が説明する少数のファイルは例外とする。
3. **メッシュとマテリアルの情報源は1つ。**
   - `.glb` ファイルに画像を含めないでください。`shared/world/` ではメッシュの各サーフェスに名前付きのマテリアルを割り当て、未使用のスロットを削除します。マテリアル名はファイル名から拡張子を除いたものにします。たとえば `weathered_larch.tres` なら `weathered_larch` です。
   - モデルの高度なインポート設定で、各スロットの **Use External**（外部を使用）を有効にし、対応する `.tres` ファイルを選びます。`.glb.import` ファイルはモデルと一緒にコミットします。各スロットの UID と代替パスは同じマテリアルを指す必要があります。マテリアルへの参照とインポートスクリプトもモデルの依存先に含まれます。
   - インポートするノードの影、表示範囲、描画レイヤーはインポート設定で指定します。`lod_bias` やアニメーションの自動再生など、インポーターで指定できないプロパティには `EditorScenePostImport` スクリプトを使います。
   - 別のシーンに組み込んだものも含め、インポートしたモデルでは **Editable Children**（編集可能な子）をオフにしておきます。モデルの配置はルートノードで行い、ジオメトリは元のファイルで編集します。マーカー、ライト、インタラクション領域、独立してアニメーションするパーツは、モデルを配置したシーンでモデルと同じ階層に置きます。
   - インポートしたモデルを使う小道具では `StaticProp.surface_material` を空にします。外観を変えるには、`world/props/trees/oak_autumn.tscn` のように、専用のインポート設定を持つモデルのバリエーションを使います。`tests/` 以外で `material_override` または `surface_material_override/N` を使えるのは、独自のマテリアルがないメッシュだけです。
   - `shared/`内のすべてのシーン、リソース、モデル、シェーダー、テクスチャ、サウンドは、`shared/`と`tests/`の外にあるファイルから、直接または他の使用中のアセットを介して使われます。互いを参照し合うだけのアセットは未使用とみなされます。テスト用のフィクスチャは`tests/`に置きます。

## ディレクトリ構成

- `shared/world/`
  - `levels/<level>/`：プレイ可能なレベルシーンと、そのレベルだけが使うアセット（地面のマテリアル、道のマスク、`levels/world/ancient_circle/`、`levels/world/brazier/`、`levels/world/tower/`、`levels/world/mountain/`のようなレベル固有のゾーンや名所）。
  - `props/`：複数のレベルで使う小道具と、小道具スクリプト（`static_prop.gd`、`flicker.gd`、`hover_spin.gd`、`interact_zone_ring.gd`）：
    - 自前のアセットを持たない単一シーンの単純な小道具は、カテゴリーフォルダ（`props/trees/`、`props/stones/`）を共有するか、`props/`の直下に置けます。
    - 自前の`.glb`、テクスチャ、単一用途のマテリアルを持つ小道具には専用のフォルダを用意します（`props/<name>/`。たとえば`props/teleport_pad/`、`props/signal_fire/`、`props/barrel/`、`props/house/`、`props/well/`、`props/tent/`）。
  - `materials/`：共有のワールドパレット。2つ以上の独立した小道具やレベルが使うマテリアル。
  - `textures/`：共有のタイリング、ディテール、法線、マスクのテクスチャ。
  - `shaders/`：ワールドのすべての`.gdshader`と`.gdshaderinc`ファイル、およびincludeをプリロードする`shader_includes.gd`自動読み込み。
  - `lighting/`：共有の環境プリセット（`world_environment_*.tres`、`world_shadow_curve.tres`）と`world_lighting.gd`。
- `shared/characters/`
  - `models/`：キャラクターモデルと主人公のバリエーション（`mage_options/`）。
  - `equipment/`：武器、杖、手に持つアイテム。
  - `materials/`：共有のキャラクターマテリアルと`character_lighting*.tres`（メッシュごとにインスタンスパラメータ`dissolve_amount`と`dissolve_span`で制御するディゾルブ付き）。1つの外見だけのマテリアルは`materials/looks/`に置きます。
- `shared/audio/`：領域ごとにまとめた効果音（`character/`、`lever/`）。
- `shared/ui/`：UIテーマとインターフェース用のアセット。

## 形式、サイズ、インポート設定

- **テクスチャ：**`shared/`内のすべての画像は`.import`ファイルを伴う`.webp`ファイルで、VRAM圧縮（`compress/mode=2`）とミップマップ（`mipmaps/generate=true`）付きでインポートされます。例外は`ui/cursors/`内のカーソル画像で、ミップマップなしの可逆圧縮（`compress/mode=0`）でインポートされます。ハードウェアカーソルはテクスチャのピクセルをそのまま使うためです。
- **ソースファイル：**チャンネルにデータを持つ`.webp`ファイル（法線マップやラフネスマップ、マスク、パック済みシェーダーデータ、アルファ）は可逆圧縮です。石のタイルのように色だけを持つテクスチャは品質90の非可逆WebPで、サイズは4分の1になります。非可逆WebPはチャンネルを混ぜ合わせ、色の解像度を半分にするためです。
- **寸法：**幅と高さは2のべき乗です。`shared/world/props/`配下では最大1024 px、`shared/`内のそれ以外の場所では最大2048 pxです。
- **法線マップ：**名前が`_normal`で終わるテクスチャのうち、RGBマップは`compress/normal_map=1`を使います。BとAにひび割れや地衣類などの追加シェーダーデータを持つパック済みRGBAマップは、`compress/normal_map=1`を使いません。この圧縮はBとAを捨ててしまうためです。
- **UID：**`.uid`と`.import`ファイルはアセットと一緒に移動し、`ext_resource`エントリの`uid=`を保持します。

## 構成の見直し

この構成は散らかりを防ぐためのもので、作業を妨げるためのものではありません。次のいずれかが起きたら変更してください：

- フラットなフォルダのファイル数が25–30を超えた：トピックごとのサブフォルダに分けます（チェックは`shared/world/materials/`内の`.tres`ファイルを最大30個まで許可します）。
- ローカルのアセットに2つ目の独立した利用者ができた：共有ライブラリへ移します。
- 新しい種類のアセットが現れた（たとえば`vfx/`、`decals/`、`animations/`）：同じ依存ルールのもとでフォルダを追加します。

構成を変更するときは、このページと`tests/resource_checks.gd`を一緒に更新し、チェックを実行してください。

---

*このページは Iso & Orbit 2.0.1 に対応しています。*
