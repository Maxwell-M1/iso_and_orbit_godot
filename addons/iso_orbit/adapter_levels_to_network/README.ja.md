<!-- translation of addons/iso_orbit/adapter_levels_to_network/README.md @ 58e76b16fcfb -->
# Levels → Network

[← ドキュメント目次（デモリポジトリ）](../../../docs/ja/index.md)

> これは[英語の原文](README.md)の翻訳です。内容が異なる場合は、英語版が正しいものとします。

`levels`（`addons/iso_orbit/levels/`）と`network`（`addons/iso_orbit/network/`）をつなぐアダプターです。両アドオンは互いに依存していません。`network`は複製された空間を管理してクライアントに追従先空間を指示し、`levels`はレベルシーンを読み込んで差し替えます。このアダプターが両者を橋渡しします。サーバー側では`LevelSet`内の各レベルが全要求元で一度だけ読み込まれる`NetSpace`となり、スポーン地点を考慮したレベル間移動を提供します。各クライアント側では、`LevelHost`がプレイヤーのアクティブなレベルへ自動追従します。

このアダプターが提供するのは仕組みのみであり、ゲーム側のポリシー（誰が移動するか、全員同行か単独移動か、到着スポーン地点の選択、空になったレベルをいつアンロードするか）はゲームコード側にとどめます。複数レベルのマルチプレイヤーではコピーし、シングルプレイヤープロジェクトでは省いてください。

Iso & Orbitの一部です。Godot 4.7.2と4.8で動作確認済みです。MITライセンス（`LICENSE`を参照）。

## 内容

| ファイル | クラス | 役割 |
|---|---|---|
| `net_levels.gd` | `NetLevels`（`Node`） | サーバー：`LevelSet`のレベルをネットワーク空間として登録し、同時レベル読み込みを重複排除し、スポーン地点付きの移動を実行する。クライアント：プレイヤーの現在の空間へ追従するよう`LevelHost`を駆動する |
| `net_level_load.gd` | `NetLevelLoad`（`RefCounted`） | `load_level()`が返すサーバー読み込みハンドル。`ready(space)`または`failed(error)`を一度発火し、`release()`が呼ばれるまでレベルを読み込み済み状態に保つ |

`addons/iso_orbit/levels/`および`addons/iso_orbit/network/`が必要です。`session`が未割り当ての間は**Inspector**（インスペクター）に警告が表示されます。`level_set`と`level_host`はノードがツリーに入るときにだけ確認されるため、ゲームコードはノードを追加する前にそれらを割り当てられます。どちらも割り当てられていない場合、アダプターは警告をログに出力します。

## セットアップ

1. `levels`および`network`と並べて、このフォルダーを`res://addons/iso_orbit/`へコピーします。
2. サーバー側では、`NetSession`および`LevelSet`と並べて`NetLevels`ノードを配置します。

   ```gdscript
   var net_levels := NetLevels.new()
   net_levels.session = session
   net_levels.level_set = $Levels      # LevelSet ノード
   add_child(net_levels)
   ```

   サーバー開始時にすでに`LevelSet`内にあるレベル（`initial_level`を含む）は自動で空間として登録されます。後から追加されたレベルは独立ワールドへ入る前の`LevelSet.level_made`時に空間になります。これらに対して手動で`world.add_space()`を呼ばないでください。
3. 各クライアント側では、`level_set`の代わりに`level_host`を割り当てます。

   ```gdscript
   net_levels.session = session
   net_levels.level_host = $LevelHost
   ```

   レベル読み込み中もマウスクリックやキーボードフォーカスが`LoadingScreen`を通過できるよう、接続オーバーレイを`NetLevels`へ登録します。`NetConnectionOverlay`を使う場合はパネルを登録し、`following_failed`（直後にクライアントセッションが終了）で終了メッセージを設定します。

   ```gdscript
   net_levels.register_overlay(overlay.panel)
   net_levels.following_failed.connect(func(_reason: StringName) -> void:
       overlay.set_close_message("The level could not be loaded"))
   ```

### サーバーAPI

| 呼び出し | 挙動 |
|---|---|
| `load_level(path)` | `NetLevelLoad`を返す。未読み込み・未ロード中であれば`LevelSet`へレベルを追加し、同時の呼び出し元は1つの読み込みを共有する。各ハンドルはレベルのオブジェクトがアクティブになった時点（すでに読み込み済みの場合を含む）で`ready(space)`を一度、失敗時は`failed(error)`を一度、ワールドの適用フェーズ中に発火する。セッションがサーバー稼働中でなければエラーを出して`null`を返す |
| `NetLevelLoad.release()` | この読み込みハンドルを解放する。アダプターが追加したレベルに対してオブジェクトが移動する前に全ハンドルが解放されると、アダプターはそのレベルをアンロードする |
| `travel(node, path, spawn_name, timeout)` | 実行時スポーンされたオブジェクト向けの`NetOperation`を返す（[時間のかかる処理](../network/README.ja.md#時間のかかる処理)を参照）。オブジェクトを移動中（`NetWorld.set_in_transit()`）にし、行き先レベルを読み込む。アクティブになったら適用フェーズで完了し、`spawn_name`の最も近い空き地点へマーカーの向きに合わせて移動する。行き先はオブジェクトの現在レベルと同じでもよい |
| `remove_level(level)` | 先にレベルの`NetSpace`を削除し（オブジェクトは次の適用フェーズで`SPACE_REMOVED`を受け取る）、次に`LevelSet`からレベルを削除する。`LevelSet`から直接レベルを削除した場合は空間も即座に破棄される |
| `get_space(level)`、`get_level(space)` | `LevelSet`のレベルルートと`NetSpace`を相互変換する |

（`travel()`や`NetWorld.move_to_space()`で）レベルへ移されたオブジェクトは、`LevelSet.get_container()`ではなく、クライアントのネットワークレプリカと同じくレベルルート直下に配置されます。これは`NetWorld`が空間ルートノード配下で空間所属を追跡しているためです。

プレイヤー操作オブジェクトは、到着後もクライアントが行き先レベルの同期を完了する（`NetWorld.slot_space_synced`）まで最大`arrival_timeout`の間、移動中（in transit）のままになります。移動中の間、サーバーはプレイヤー入力なしでオブジェクトをステップし、クライアントは予測ではなくサーバー状態を描画します。移動オペレーションは次のいずれかで自動キャンセルされます。

- オブジェクトの所有者または空間が変わった、デスポーンした、または所有プレイヤーが退出した。
- `timeout`を超過した。
- 行き先レベルの読み込みに失敗した。
- `cancel()`が呼ばれた。
- 同じオブジェクトに対して新しい`travel()`が開始された。

キャンセルされると読み込みハンドルが解放され、移動中フラグが解除されます。

### クライアントのレベル追従

クライアントの現在の遷移段階は`get_following()`で照会できます。

| トリガー | クライアントの挙動（`get_following()`の状態） |
|---|---|
| プレイヤーが操作するオブジェクトの1つがあるレベルにスポーンまたは移動した | `LevelHost`がローディング画面の背後で保留読み込みを開始する（`LOADING`） |
| 新しいレベルシーンがインスタンス化された | `NetWorld.describe_space()`を呼び、サーバーがオブジェクトのストリーミングを開始する（`WAIT_SYNC`） |
| レベルの初期同期が完了した | `LevelHost`が保留中の差し替えを解放し（`SWAPPING`）、完了する（`NONE`） |
| 遷移途中でより新しいレベルが通知された | 進行中の切り替えをキャンセルし、新しいレベルの読み込みを開始する |
| 読み込み失敗、レベルオブジェクトがサーバーと一致しない、または接続中に同期が`sync_timeout`を超過した | `following_failed(reason)`（`load_failed`、`level_differs`、または`sync_timeout`）を発火してセッションから退出する |

セッション稼働中、`NetLevels`は`LevelHost.pause_game`と`LevelHost.portals_change_level`を`false`に設定し、セッション終了時に元の値へ戻します。セッション中に手動で`LevelHost.change_level()`を開始するとエラー付きでキャンセルされます。ポータルは`LevelHost.portal_travel_requested`を発火するため、クライアントコードからサーバーへ要求できます（通常はネットワークコマンド経由）。

レベル差し替え中、プレイヤーキャラクターのネットワークレプリカは旧レベルから抜けて新レベルにスポーンします。クライアント側で`NetWorld.adopt()`により永続ヒーローノード（カメラやHUD接続済み）を保持している場合、ヒーローは読み込み中に退避（park）され、行き先レベルで自動的に再接続されます。

| 設定 | デフォルト | 目的 |
|---|---|---|
| `arrival_timeout` | `30.0`秒 | サーバー：新レベル到着後、プレイヤー操作オブジェクトを移動中状態に保つ最大時間 |
| `sync_timeout` | `15.0`秒 | クライアント：記述済みレベルの初期同期完了を待つ最大接続時間（通信断の時間は消費しない） |

## デモの移動ポリシー

デモリポジトリでは、移動ルールはこのアドオンではなくゲームコード側に置かれています：`gdscript/network/demo_travel_policy.gd`（`DemoTravelPolicy`）をサーバーとクライアント両方で`NetLevels`の隣に配置します。プレイヤーがポータルを確定すると、クライアントはポータルのパスを載せた`travel`コマンドを送信します。サーバーはポータルがキャラクターの現在レベルに属し、その移動対象を許可しており、かつ現在キャラクターと重なっていることを検証してから`travel()`を開始します。

| ポリシー設定 | デフォルト | 挙動 |
|---|---|---|
| `travel_together` | `true` | ポータル移動時にそのレベルにいる全プレイヤーを同行させ、新規参加者はグループの現在レベルへスポーンする。`false`のときはプレイヤーが個別に移動し、新規参加者は`LevelSet.initial_level`へスポーンする |
| `character_kind` | `&"hero"` | 到着レベルの`default`スポーン地点の空き位置に新規参加者ごとにスポーンする種類。独自コードでキャラクターをスポーンする場合は空にする |
| `newcomers_near_host` | `true` | ホストのレベルにいるローカルホストのキャラクターの隣に新規参加者をスポーンする。アクティブなホストがいない（専用サーバー）、ホストが移動中、全員同行移動中、または近くに空きがない場合はスポーン地点へフォールバックする |
| `empty_level_delay` | `5.0`秒 | レベルから全プレイヤーがいなくなってからアンロードするまでの猶予時間。現在の到着レベルや進行中の移動の目的地レベルはアンロードされない |

異なるルールを持つゲームでは、同じ`NetLevels`の呼び出しの上に独自のポリシーを書きます。

## テストと範囲

デモリポジトリでは、`docs/ja/testing.md`のコマンドを用いて`tests/run_checks.gd -- net_levels net_travel`を実行します。

- `net_levels_checks.gd`：空間としてのレベル、共有読み込み、スポーン地点移動とキャンセル、全段階を通じたクライアント追従、上書き通知、失敗、通信断、ローカルセッション一時停止、および`LoadingScreen`越しに`NetConnectionOverlay`の**退出**をクリックする操作。
- `net_travel_checks.gd`：デモの移動ポリシー（単独・グループ移動、読み込み中の新規参加、読み込み中の行き先変更、読み込み中のレベル削除、切断中プレイヤー、ポータルに入るNPC、`127.0.0.1`上の実ENet移動、接続切断バッジ）。
- `net_travel_random_checks.gd`：パケットロス・遅延・ジッター下の30通りのシード付き移動シナリオ。

サーバーは各レベルのシーンコピーを1つ保持します（`LevelSet`がシーンファイルごとに1インスタンスを保持）。各クライアントは同じファイルから自身のローカルシーンコピーをインスタンス化するため、サーバーとクライアントは一致するレベルシーンを同梱する必要があります。バックグラウンド読み込みの制約は`addons/iso_orbit/levels/README.md`に従います。

## ドキュメント

デモリポジトリ内：`addons/iso_orbit/network/README.md`、`addons/iso_orbit/levels/README.md`、`docs/ja/systems/levels.md`。

---

*このページは Iso & Orbit 2.0.0 に対応しています。*
