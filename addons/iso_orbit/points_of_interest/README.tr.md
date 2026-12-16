<!-- translation of addons/iso_orbit/points_of_interest/README.md @ fabbc34fd5c5 -->
# İlgi Noktaları

[← Belge dizini (demo deposu)](../../../docs/tr/index.md)

[English](README.md) · [Español](README.es.md) · [日本語](README.ja.md) · [Português (Brasil)](README.pt_BR.md) · [Русский](README.ru.md) · **Türkçe** · [简体中文](README.zh_CN.md)

> Bu, [İngilizce orijinalin](README.md) çevirisidir; fark varsa İngilizce sürüm doğrudur.

İlk kez girişi duyuran konum keşif alanları (`PointOfInterest`) ve "Keşfedildi: …" gösteren kendi kendine bağlanan bir
HUD başlığı (`DiscoveryToast`).

Iso & Orbit'in bir parçasıdır. Godot 4.7.2 ve 4.8 ile test edilmiştir. MIT lisansı (bkz. `LICENSE`).
Bağımsızdır — başka eklenti gerektirmez.

## İçerik

| Dosya | Sınıf | Sorumluluk |
|---|---|---|
| `point_of_interest.gd` | `PointOfInterest` (`Area3D`) | `player_group` (`player`) grubundaki bir gövde girdiğinde bir kez `discovered(title)` yayar; `points_of_interest` grubuna katılır; `is_discovered()` ve `mark_discovered()` (yeniden yüklemeler veya kayıtlar için sinyal yaymadan bulunmuş işaretler) sunar |
| `discovery_toast.gd`, `discovery_toast.tscn` | `DiscoveryToast` (`Label`) | Keşifte `show_time` saniye boyunca "Keşfedildi: …" gösterir, dinamik eklenen yerleri izler (`watch_added_places = true`) ve kendi 3B dünyasıyla sınırlar (`own_world_only = true`) |

## Kurulum

1. Bu klasörü `res://addons/iso_orbit/points_of_interest/` konumuna kopyalayın.
2. Oyuncu gövdenizi `player` grubuna ekleyin (veya **Inspector** (Denetleyici) içinde `PointOfInterest.player_group`
   alanını özelleştirin).
3. Her dönüm noktası için `point_of_interest.gd` betikli bir `Area3D` ve bir `CollisionShape3D` ekleyin, `title`
   ayarlayın ve `collision_mask` içine oyuncunun fizik katmanını dâhil edin.
4. HUD içinde `discovery_toast.tscn` sahnesini örneklendirin. Hiç elle bağlantı olmadan başlangıçta ve seviye
   yüklemelerinde (`watch_added_places = true`) tüm `points_of_interest` düğümlerine otomatik bağlanır.
   `own_world_only = true`, aynı süreçte barındırılan sunucu dünyalarını sessiz tutar; bunu yalnızca HUD'ınız
   yerlerinden farklı bir `World3D` içinde işleniyorsa `false` yapın.

Keşif durumu her `PointOfInterest` örneğinde yaşar: oyununuz keşfedilen kimlikleri kaydetmedikçe (`gdscript/main.gd`
dosyasının seviye başına yaptığı gibi) ve yeniden yüklemede `mark_discovered()` çağırmadıkça bir seviyeyi serbest
bırakıp yeniden yüklemek onu sıfırlar. Başlık metni ve yer adları `TranslationServer` üzerinden otomatik çevrilir ve
`DiscoveryToast` tema türü çeşidiyle biçimlendirilir.

## Örnek ve denetimler

Kayıtlı keşifleri sessizce geri yüklemek için bir seviyeyi örneklendirdikten sonra `place.mark_discovered()` çağırın;
yeni keşifleri kalıcı kılmak için (örneğin seviye sahne yolu ve düğüm yoluna göre) `place.discovered` sinyaline
bağlanın.

Demo deposunda `tests/run_checks.gd -- world_checks level_checks localization` çalıştırın (komut `docs/tr/testing.md`
içindedir); algılamayı, çoklu dünya yalıtımını, yerelleştirmeyi ve seviye geçişlerinde kalıcılığı doğrular.

Algılama hem gövde grubunu hem eşleşen bir fizik maskesini gerektirir. Keşiflerin kaydedilmesi ve ağ oyununda oyuncu
başına keşif kuralları oyununuza aittir.

## Belgeler

Demo deposunda: `docs/tr/systems/world-and-navigation.md`, `docs/tr/systems/ui.md` ve `docs/tr/systems/levels.md`.

---

*Bu sayfa Iso & Orbit 2.0.1 sürümüne karşılık gelir.*
