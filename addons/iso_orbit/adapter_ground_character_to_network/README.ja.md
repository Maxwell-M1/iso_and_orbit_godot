<!-- translation of addons/iso_orbit/adapter_ground_character_to_network/README.md @ 38f330b7ddd5 -->
# Ground Character → Network

[← ドキュメント目次（デモリポジトリ）](../../../docs/ja/index.md)

> これは[英語の原文](README.md)の翻訳です。内容が異なる場合は、英語版が正しいものとします。

`GroundCharacter`（`addons/iso_orbit/ground_character/`）と`network`（`addons/iso_orbit/network/`）をつなぐアダプターです。両アドオンは互いに依存していません。`network`は各スキーマの`NetStateCodec`にレプリケーション状態を、`NetInputSource`にプレイヤー入力を問い合わせ、このアダプターが`GroundCharacter`向けにその両方を実装します。マルチプレイヤーのキャラクターにはこのアダプターをコピーし、シングルプレイヤープロジェクトでは省いてください。

Iso & Orbitの一部です。Godot 4.7.2と4.8で動作確認済みです。MITライセンス（`LICENSE`を参照）。

## 内容

| ファイル | クラス | 役割 |
|---|---|---|
| `ground_character_net_codec.gd` | `GroundCharacterNetCodec`（`NetStateCodec`） | ネットワークレプリカ向けの公開キャラクター状態と、所有クライアント向けの完全な予測状態をエンコード。リモートレプリカを`GroundCharacter`自身のシグナル経由で駆動し、アニメーション・足音・エフェクトがローカルシミュレーションと同一に動くようにする。ピアごとのシミュレーションモード切り替えと、所有プレイヤーのキャラクターの予測・整合を担当 |
| `ground_character_net_input.gd` | `GroundCharacterNetInput`（`NetInputSource`） | 1ティック分のプレイヤー入力（ジャンプ、目的地、操舵方向、ダッシュ要求）を記録し、権威ステップ用にサーバーへ送信し、予測補正後のローカルリプレイにも使う |

`addons/iso_orbit/ground_character/`および`addons/iso_orbit/network/`が必要です。

## セットアップ

1. `ground_character`および`network`と並べて、このフォルダーを`res://addons/iso_orbit/`へコピーします。
2. キャラクターの`NetSchema`にコーデックを割り当て、プレイヤー操作のキャラクターには入力ソースも追加します。

   ```gdscript
   var hero := NetSchema.new()
   hero.codec = GroundCharacterNetCodec.new()
   hero.input = GroundCharacterNetInput.new()
   session.kinds = NetKinds.new().add(&"hero", preload("res://characters/hero.tscn"), hero)
   ```

   ネットワーク化されるルートノードが`GroundCharacter`の上位にある場合（ラッパーのアクターノードなど）は、コーデックと入力ソースの両方の`character`に`GroundCharacter`への相対`NodePath`を設定します。NPCコントローラー（`PatrolController`やカスタムAIなど）は、クライアントのレプリカがツリーに入る前に取り除かれるよう`NetSchema.server_only`へ列挙してください。
3. サーバー側でプレイヤーのスロット向けにヒーローをスポーンし、操作権を与えます。

   ```gdscript
   var node := session.world.spawn(&"hero", space, at, {}, slot.id)
   session.world.set_controlled(node)
   ```

4. クライアント側ではシングルプレイヤーと同様に、入力コールバックまたは優先度`0`未満の`_physics_process()`から`GroundCharacter.jump()`、移動ソース（drive）のコマンド（`adapter_click_to_move_to_ground_character`経由の`NavigationMover.move_to()`、`steer()`、`stop()`など）、および`sprint_requested`を与えます。`GroundCharacter.command_given`が各コマンドを現在の入力フレームへ記録します。シーンにすでにあるヒーローノード（カメラやUIが配線済み）をそのまま使いたい場合は、`session.world.adopt(&"hero", $Hero)`で採用（adopt）します。

### ピアごとのシミュレーションモード

| キャラクターの役割 | `SimulationMode` | 駆動元 |
|---|---|---|
| サーバーNPC（非操作） | `AUTOMATIC` | 自身の移動ソースとAIコントローラー |
| サーバーのプレイヤーキャラクター | `MANUAL` | ネットワーク：クライアントの入力フレームを1件ずつ適用し、`simulate()`で1ティック進める |
| クライアント自身のキャラクター（`PREDICTED`） | `MANUAL` | ネットワーク：毎ティックでローカル入力を即座に適用し、サーバー状態と整合（リコンシリエーション）する |
| クライアントのネットワークレプリカ（他プレイヤー、NPC、または初回状態受信前・キャリア搭乗中・`predict`が`false`の自プレイヤー） | `REPLICA` | サーバー状態を補間し、`GroundCharacter`自身のシグナルを通じて適用 |

新しいネットワークレプリカはシーンツリー投入前に位置が設定されるため、ワールド原点で誤って重なりエリアを発動させることはありません。クライアントが入力フレームの送信を止めた場合、サーバーは`input_idle_time`（0.5秒）経過するまでキャラクターをその場に保ち、その後で移動ソースを滑らかに停止させてダッシュ要求をクリアします。

### 予測と整合（リコンシリエーション）

`predict`が`true`（デフォルト）のとき、所有クライアントは自身のキャラクターを即座にステップするため、ジャンプや旋回がシングルプレイヤーと同じ物理ティックで反応します。クライアントは各入力フレーム後のキャラクター状態を保存しておき、対応するサーバー状態が届いたときに比較します。

| サーバー状態との比較 | クライアントの応答 |
|---|---|
| 一致、または位置誤差が`correction_threshold`（0.01 m）未満 | 補正なし |
| 位置誤差がしきい値超、または速度・向き・床接触・状態・移動ソースのコマンドが異なる | サーバー状態を復元し、シグナルを抑制したまま後続の全入力フレームを即座にリプレイする。表示モデルは視覚オフセットの95%を`correction_time`（0.15秒）かけて滑らかに寄せる |
| サーバーがキャラクターをテレポートした、または位置誤差が`snap_distance`（3 m）を超えた | 滑らかに寄せず即座にスナップする |

整合処理は、サーバーが処理した厳密な入力フレーム列（各ティックのダッシュフラグとコマンド）をリプレイし、続けてプレイヤーが現在押し続けているダッシュ状態と直前フレーム以降に出されたコマンドを再適用します。リプレイ中に足音、着地、ジャンプが再発火されることはありません。キャリア（動くリフトなど）に乗っている間は予測を一時停止し、入力の送信は続けつつサーバー側の搭乗者状態を描画し、キャラクターが降りた時点でサーバー状態から予測を再開します。

| コーデック設定 | デフォルト | 目的 |
|---|---|---|
| `predict` | `true` | 入力に応じて所有プレイヤーのキャラクターをローカルでステップする。`false`のときクライアントは往復時間＋`interpolation_delay`遅れたサーバーのキャラクターを表示し、スタミナのみを受信する。サーバーとクライアントで同じ値を使うこと |
| `correction_threshold` | `0.01` m | 整合（リコンシリエーション）を発動させる位置ずれの許容上限 |
| `correction_time` | `0.15`秒 | 表示モデルが補正オフセットを滑らかに吸収する時間（`0`で即時スナップ） |
| `snap_distance` | `3.0` m | 滑らかに寄せず即時スナップへ切り替える位置誤差のしきい値 |

予測は、任意のカスタム`CharacterDrive`やティックコンポーネントも守らなければならない2つの決定論ルールに依存しています（`addons/iso_orbit/ground_character/README.md`を参照）：ティックで変化するすべての値をキャラクタースナップショットへ収めること、そして同一ティック内で同じコマンドを2回発行しても1回と同じ結果になることです。

## テストと範囲

デモリポジトリでは、`docs/ja/testing.md`のコマンドを用いて`tests/run_checks.gd -- net_character net_prediction net_choice`を実行します。これらのスイートはサーバーとクライアントを隔離ワールドで動かし、巡回NPCのレプリケーション（3ティックのポーリング間隔を含む）、ツリー投入前のスポーン配置、入力駆動のプレイヤー移動とスタミナ、不正フレームや古いエポックの拒否、アイドルクライアント、フレームウィンドウと高速クロックのフレーム破棄、ヒーローの採用と退避（parking）、同一プロセス内のループバックネットワーク（in-process loopback）と実ENetの両方での遅延・サーバー専用障害物の整合、リプレイのエッジケース（同一ティックでの操舵＋ジャンプ、浮遊、重複フレーム、一時停止、通信断、無音テレポート、ロストした旋回、リフトキャリア、所有権引き継ぎ）、および整合中のプレイヤー選択設定を網羅します。すべてのスイートは`docs/ja/testing.md`に記載された両方の物理エンジンおよび全ティックレートで通過します。

各入力フレームは1物理ティック分から最大16件のコマンド（最新のものを保持）をワールド空間ベクトルで運びます。移動ソースとコンポーネントのサブ状態は予測のため所有クライアントへだけ複製され、他プレイヤーのリモートネットワークレプリカへは送信されません。

## ドキュメント

デモリポジトリ内：`addons/iso_orbit/network/README.md`および`docs/ja/systems/characters.md`。

---

*このページは Iso & Orbit 2.0.0 に対応しています。*
