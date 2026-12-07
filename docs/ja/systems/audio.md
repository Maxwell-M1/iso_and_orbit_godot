<!-- translation of docs/en/systems/audio.md @ 059f0bc70ebd -->
# オーディオ

[← ドキュメント目次](../index.md)

> これは[英語の原文](../../en/systems/audio.md)の翻訳です。内容が異なる場合は、英語版が正しいものとします。

`GroundCharacter`は離散的な移動イベントごとにシグナルを発火します（`stepped(sprinting)`、`jumped`、`landed(impact_speed)`、`sprint_changed(sprinting)`。[キャラクターが報告すること](locomotion.md#キャラクターが報告すること)を参照）。オーディオ、VFX、アニメーションはこれらのシグナルに接続し、`GroundCharacter`自体はそれらから疎結合のまま保たれます。歩数が無効化または抑制されている場合（`steps_enabled`が`false`、または`CharacterHover`で浮遊中）、`footsteps_enabled`の設定に関わらず足音は鳴りません。浮遊中のヒーローが2 m/秒で降下して着地する場合は`landing_min_speed`（2.5 m/秒）を下回るため、`landed`ではなく`touched_floor`のみが発火し、着地音は鳴りません。

## CharacterSounds

`CharacterSounds`（`Hero/Character/Sounds`）は`GroundCharacter`の子ノード（`Node3D`）で、配下に`AudioStreamPlayer3D`ノードを持つため、キャラクターの位置から立体音響として再生され、NPCやネットワークレプリカでも同じように動作します。`CharacterSounds`を削除してもキャラクターの物理挙動やゲームプレイは変わらず、無音になるだけです。

| サウンド | 子ノード | 挙動 |
|---|---|---|
| 足音 | `Footsteps` | `AudioStreamRandomizer`が4種類のバリエーションをピッチ・音量±8%のランダム化付きで再生（同時発音最大3ボイス）。ダッシュ中はピッチ（`sprint_step_pitch = 1.08`）と音量（`+2 dB`）を上げ、歩数が距離基準なのでテンポも自然に速くなる |
| ジャンプ | `Jump` | 地面の蹴り出しと衣擦れの音 |
| 着地 | `Land` | 落下速度に応じた衝撃音。`land_full_speed`（10 m/秒）で最大音量になり、下限は`min_land_volume`（`0.3` / 30%） |
| ダッシュ開始 | `SprintStart` | ダッシュ開始時の蹴り出しと風切り音 |
| ダッシュ中 | `SprintLoop` | 2秒の速い呼吸と風切りのループ音。`sprint_loop_fade`（0.25秒）でフェードイン・フェードアウトする |

| プロパティ | デフォルト | 意味 |
|---|---|---|
| `character` | 親ノード | 再生トリガーとなるシグナルを発する`GroundCharacter` |
| `footsteps`、`jump`、`land`、`sprint_start`、`sprint_loop` | — | 子ノード`AudioStreamPlayer3D`への参照 |
| `footsteps_enabled`、`jump_enabled`、`sprint_enabled` | `true`（`player.tscn`では`sprint_enabled = false`） | カテゴリ別のサウンド切り替え（`jump_enabled`はジャンプと着地、`sprint_enabled`は開始とループを制御） |
| `sprint_step_pitch`、`sprint_step_volume_db` | `1.08`、`+2 dB` | ダッシュ中の足音のピッチ倍率と音量オフセット |
| `land_full_speed`、`min_land_volume` | 10 m/秒、`0.3` | 着地音が最大音量に達する落下速度と、最小音量の割合 |
| `sprint_loop_fade` | 0.25秒 | `SprintLoop`のフェードイン・フェードアウト時間 |

基本音量は`gdscript/player/player.tscn`内の各`AudioStreamPlayer3D`ノードに設定されており、エディターの**Scene → Remote**（シーン → リモート）から実行中にライブ調整できます。唯一の例外は`Land`で、着地ごとに`impact_speed`、`land_full_speed`、`min_land_volume`から音量が算出されます。デモではサウンドグループとマスター音量が**設定（F10）→ サウンド**にまとめられており、`sprint_enabled`は`player.tscn`でも保存デフォルト値でも`false`です。マスター音量は`Master`オーディオバスを線形振幅パーセンテージで制御します（50%＝−6 dB、0%でバスをミュート）。

## サウンドそのもの

`shared/audio/character/`にある`.wav`アセットは手続き的に合成されたものです（下降ピッチのサイン波による衝撃音、バンドパスフィルターをかけたノイズによる足音と風切り音）。`SprintLoop`にはクロスフェード済みの継ぎ目とともに`smpl`ループチャンクが埋め込まれているため、Godotデフォルトの**Detect From WAV**インポートのループモードでクリックノイズなく再生されます。

録音済みオーディオに差し替えるには、同じファイル名の`.wav`または`.ogg`ファイルを`shared/audio/character/`へ配置してください（または`player.tscn`内の各`AudioStreamPlayer3D`ノードのストリームを差し替えます）。

---

*このページは Iso & Orbit 2.0.0 に対応しています。*
