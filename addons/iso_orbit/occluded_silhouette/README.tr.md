<!-- translation of addons/iso_orbit/occluded_silhouette/README.md @ cc6f1f0f9696 -->
# Engel Arkası Siluet

[← Belge dizini (demo deposu)](../../../docs/tr/index.md)

[English](README.md) · [Español](README.es.md) · [日本語](README.ja.md) · [Português (Brasil)](README.pt_BR.md) · [Русский](README.ru.md) · **Türkçe** · [简体中文](README.zh_CN.md)

> Bu, [İngilizce orijinalin](README.md) çevirisidir; fark varsa İngilizce sürüm doğrudur.

Bir karakteri kapatan geometrinin arkasından, elde tutulan ekipman üstte konturlu ve tüm figürün etrafında parlak bir
dış kenar bulunan düz bir gövde silueti olarak çizer. Kapanmayan piksellere dokunulmaz ve modelin taban malzemeleri
hiçbir zaman değiştirilmez; bu nedenle aynı modeli başka bir yerde yeniden kullanmak siluet göstermez.

Iso & Orbit'in bir parçasıdır. Godot 4.7.2 ve 4.8 ile test edilmiştir. MIT lisansı (bkz. `LICENSE`).
Bağımsızdır — başka eklenti gerektirmez.

## İçerik

| Dosya | Sorumluluk |
|---|---|
| `occluded_silhouette.gd` | `OccludedSilhouette` (`Node`): sonradan eklenenler dâhil `target` altındaki her örgüye `material_overlay` üzerinden geçiş zincirleri uygular |
| `silhouette_mask.gdshader`, `.tres` | Görünür karakter piksellerini işaretleyen derinlik sınamalı şablon maskesi |
| `silhouette_body.gdshader`, `.tres` | Düz gövde siluet dolgusu |
| `silhouette_gear.gdshader`, `.tres` | `gear_nodes` altındaki elde tutulan ekipman için daha açık dolgu |
| `silhouette_outline.gdshader`, `.tres` | Köşe normalleri boyunca şişirilen dış kenar |
| `silhouette_common.gdshaderinc` | Ortak derinlik doğrusallaştırma ve şablon yardımcıları |

## Kurulum

1. Bu klasörü `res://addons/iso_orbit/occluded_silhouette/` konumuna kopyalayın (paketteki malzemeler gölgelendiricilere
   bu yolla başvurur).
2. Karakterinize `occluded_silhouette.gd` betikli bir `Node` ekleyin. **Inspector** (Denetleyici) içinde `target`
   alanını model köküne ayarlayın (demo `Character/Visual` kullanır) ve `mask`, `body_fill`, `gear_fill` ile `outline`
   alanlarına `silhouette_mask.tres`, `silhouette_body.tres`, `silhouette_gear.tres` ve `silhouette_outline.tres`
   kaynaklarını atayın.
3. `gear_nodes` listesinde belirtilen düğümlerin (`RightHand`, `LeftHand` varsayılan) altındaki örgüler ekipman
   zincirini, diğer tüm örgüler gövde dolgusunu alır. İskeletiniz farklı el yuva adları kullanıyorsa `gear_nodes`
   listesini güncelleyin.

Geçiş malzemelerindeki `color` ile renkleri, `silhouette_outline.tres` içindeki `width` ile kenar kalınlığını
özelleştirin ve çalışma zamanında `outline_enabled` ile dış kenarı açıp kapatın. Kapanma için geometrinin parçacıktan
en az 30 cm önde olması gerekir (`silhouette_body`, `silhouette_gear` ve `silhouette_outline` içindeki `min_gap` — geçiş
zincirleri sahneye girişte kurulduğu için üçünü birden `_ready()` öncesinde değiştirin).

`OccludedSilhouette`, `target` altındaki örgülerde (sonradan `SceneTree.node_added` ile eklenen değiştirilmiş modeller
dâhil) `material_overlay` özelliğini sahiplenir ve önceki kaplamayı değiştirir. Godot 4.5+'ın deneysel şablon
arabelleğini kullanır; Forward+ işleyicisinde doğrulanmıştır.

## Örnek ve denetimler

`Visual` altında bir model ve `RightHand`/`LeftHand` altında silahlar varken ayrı gövde ve ekipman dolguları almak için
`target = Visual` atayın. Dış kenar olmadan düz dolguları korumak için çalışma zamanında `outline_enabled = false`
yapın.

Demo deposunda görünüm değiştirme ve ayarlar entegrasyonu için `tests/run_checks.gd -- hero_look` çalıştırın (komut
`docs/tr/testing.md` içindedir); başsız çalıştırmalar şablon çıktısını doğrulamadığından işlenen silueti canlı bir
Forward+ penceresinde de inceleyin.

## Belgeler

Demo deposunda: `docs/tr/systems/characters.md` ve `docs/tr/integration.md`.

---

*Bu sayfa Iso & Orbit 2.0.0 sürümüne karşılık gelir.*
