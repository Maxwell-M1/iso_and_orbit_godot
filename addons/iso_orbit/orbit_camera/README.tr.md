<!-- translation of addons/iso_orbit/orbit_camera/README.md @ 127769ba8326 -->
# Yörünge Kamerası

[← Belge dizini (demo deposu)](../../../docs/tr/index.md)

[English](README.md) · [Español](README.es.md) · [日本語](README.ja.md) · [Português (Brasil)](README.pt_BR.md) · [Русский](README.ru.md) · **Türkçe** · [简体中文](README.zh_CN.md)

> Bu, [İngilizce orijinalin](README.md) çevirisidir; fark varsa İngilizce sürüm doğrudur.

İzometrik ve yukarıdan bakışlı oyunlar için bir yörünge kamerası. Herhangi bir `Node3D` hedefini izler, Sağ tuş + fare
ile yörüngede döner ve fare tekerleği ile bağlı bir mesafe/dikey kamera açısı (pitch) eğrisi boyunca ya da
**Inspector** (Denetleyici) içinde biçimlendirilen bir kadraj profilinin eğrileri boyunca yakınlaşır. Koşarken bağımsız
otomatik yatay dönüş takibi, pitch hizalaması ve yakınlaştırma hizalaması ile engel çarpışması, isteğe bağlı kapanmada
öne çekme ve yakın mesafe hedef soluklaşması sunar.

Iso & Orbit'in bir parçasıdır. Godot 4.7.2 ve 4.8 ile test edilmiştir. MIT lisansı (bkz. `LICENSE`).
Bağımsızdır — başka eklenti gerektirmez.

| Betik | Sınıf | Sorumluluk |
|---|---|---|
| `orbit_camera_rig.gd` | `OrbitCameraRig` (`Node3D`) | Hedef takibi, Sağ tuş yörüngesi (`rotating_changed`), fare tekerleği yakınlaştırması ve isteğe bağlı otomatik takip |
| `camera_arm.gd` | `CameraArm` (`Node3D`) | Kamera yerleşimi, geometriden kaçınma, isteğe bağlı kapanmada öne çekme ve yakın mesafe soluklaşması (`get_fade()`) |
| `orbit_camera_framing.gd` | `OrbitCameraFraming` (`Resource`) | Kadraj profili: `OrbitCameraRig.framing` için yakınlaştırmaya göre pitch ve mesafe eğrileri |
| `editor/`, `plugin.cfg` | — | **Iso & Orbit – Camera** (Iso & Orbit – Kamera) editör eklentisi: düzeneğin **Inspector** (Denetleyici) panelindeki kadraj editörü |

## Kurulum

1. Bu klasörü `res://addons/iso_orbit/orbit_camera/` konumuna kopyalayın.
2. **Project → Project Settings → Input Map** (Proje → Proje Ayarları → Girdi Haritası) penceresini açın ve
   `camera_rotate` (Sağ tuş), `camera_zoom_in` (fare tekerleği yukarı) ile `camera_zoom_out` (fare tekerleği aşağı)
   eylemlerini ekleyin. Eylem adları dışa aktarılan özelliklerdir; eksik eylemler başlangıçta bir kez hata yazar ve
   etkin olmaz.
3. Kamera alt ağacını hareket eden hedefinizin yanına (altına değil) ekleyin, **Inspector** (Denetleyici) içinde
   `CameraRig.target` alanını atayın ve düzenek, kol, kamera ile tüm üst düğümleri **Transform → Scale** `(1, 1, 1)`
   değerinde tutun:

   ```text
   Scene
   ├── Character (hareket eden hedef)
   └── CameraRig (Node3D + orbit_camera_rig.gd; target = ../Character)
       └── CameraArm (Node3D + camera_arm.gd)
           └── Camera3D (Current = On)
   ```

   Düzenek ve kol ilk doğrudan `CameraArm` ve `Camera3D` alt düğümlerini otomatik algılar (veya `arm`/`camera` açıkça
   atanabilir). `CameraArm` çalışma zamanında kontrol ettiği için `Camera3D` yerel dönüşümünü birim olarak bırakın;
   editörde düzenek başlangıç kadrajını (`start_zoom`, `start_yaw`) önizleme dönüşümlerini kayıtlı sahneye yazmadan
   önizler. **Inspector** (Denetleyici) → **Camera3D → Current** seçeneğini açın (demo kadrajı 45° FOV ve 300 m uzak
   düzlem kullanır).
4. Katı dünya geometrisini 1. fizik katmanına koyun (`CameraArm.collision_mask` varsayılan olarak 1 ve 3. katmanlardır,
   `0b101`; 3. katman çatılar gibi yalnızca kamerayı engelleyen yapıları tutar). Karakterleri bu maskenin dışında tutun
   veya yoksayılmasını istediğiniz gövdelere ya da dekor köklerine `camera_ignore` ekleyin. Yakından bir model kökünü
   soluklaştırmak için isteğe bağlı olarak `CameraArm.fade_target` atayın (çalışma zamanında `fade_target` yeniden
   atandığında önceki hedefteki saydamlık otomatik temizlenir; `get_fade()`, `fade_target` olmadan da geçerli soluklaşma
   değerini döndürür).
5. `target` fizik adımlarında (physics tick) hareket ediyorsa **Project → Project Settings → General → Physics → Common
   → Physics Interpolation** (Proje → Proje Ayarları → Genel → Fizik → Ortak → Fizik Ara Değerleme) yolunu açın (önce
   sağ üst köşeden **Advanced Settings** (Gelişmiş Ayarlar) anahtarını açın) ve etkinleştirin. Düzenek `_process()`
   içinde `target.get_global_transform_interpolated()` izler ve kendi fizik ara değerlemesini kapatır (kol ve kamera
   bunu devralır).
6. İsteğe bağlı olarak, düzeneğin **Inspector** (Denetleyici) panelinde **Framing** alanının üstündeki kadraj
   editörünü almak için **Project → Project Settings → Plugins** (Proje → Proje Ayarları → Eklentiler) altında
   **Iso & Orbit – Camera** eklentisini etkinleştirin. Orada yeni bir `OrbitCameraFraming` atayın ve bir kaydırıcı
   kamerayı editörde yolu boyunca hareket ettirirken pitch ve mesafe eğrilerini yeniden biçimlendirin. Profiller oyunda
   eklenti olmadan da çalışır. Görüntünün kendisini görmek için 3B görünüm alanının **Perspective** (Bakış Açılı)
   menüsünde **Cinematic Preview** (Sinema Özellikli Önizleme) seçeneğini açın ve profili, hedefin gerçek bir seviyede
   durduğu bir sahnede ayarlayın: **Scene** (Sahne) panelinde düzeneği barındıran örneğe sağ tıklayın, **Editable
   Children** (Düzenlenebilir Alt-ögeler) seçeneğini etkinleştirin ve örneğin düzeneğini seçin (kaydetmeden önce bu
   seçeneği yeniden kapatın). Demo deposunda 3 m'den 100 m'ye kadar ileride bilinen boyutlarda nesneler bulunan bir
   kadraj deneme sahnesi vardır (bkz. [Kamera](../../../docs/tr/systems/camera.md#kadraj-editörü)).

Betik varsayılanları elle yörünge dönüşünü yapılandırır (üç takip anahtarı da kapalıdır). Demo kahramanının ayarlanmış
takip parametreleri için `follow_time = 1.1 s`, `follow_pitch_angle = −22°`, `follow_pitch_time = 1.1 s`,
`follow_zoom_level = 0.55`, `follow_zoom_time = 1.5 s`, `follow_wait_after_rotate = true` ve
`height_follow_time = 0.15 s` ayarlayın; ardından istediğiniz `follow_movement`, `follow_pitch` ve/veya `follow_zoom`
anahtarlarını açın. Açılar **Inspector** (Denetleyici) panelinde derece görünür ve GDScript içinde radyan
(`deg_to_rad()`) kullanır.

`follow_wait_after_rotate = true` iken otomatik takip, elle bir Sağ tuş yörünge dönüşünden sonra hedef yavaşlayana veya
`end_follow_wait()` yeni hareket komutu bildirene kadar duraklar (`playable_hero.tscn`,
`PointClickMoveInput.run_requested` sinyalini `end_follow_wait()` yöntemine bağlar; `hold_pending_changed` sinyalini
`set_follow_paused()` yöntemine bağlamayın). `sharp_turn_speed` değerini karakter dönüş hızının yarısı veya daha düşük
tutun (demonun 720°/sn hızı için 360°/sn). `get_turn_speed_warning(target_turn_speed)` bunu hedefin saniyede radyan
cinsinden dönüş hızına göre denetler: bir uyarı metni, ayarlar uygunsa boş bir dize döndürür.

Duraklatma etkin Sağ tuş yörüngesini sonlandırır ve imleci serbest bırakır; duraklatılmamış bir oyun (çok oyunculu gibi)
üzerinde açılan katman pencereleri `end_rotation()` çağırır. Fare yörüngesinin başladığını veya bittiğini yakalamak için
`rotating_changed(rotating)` sinyalini dinleyin. Engel kaçınma ve soluklaşma gerekmiyorsa `CameraArm` düğümünü atlayıp
`Camera3D` düğümünü doğrudan `OrbitCameraRig` altına koyabilirsiniz.

Kaydırma varsayılan olarak kapalıdır. `pan_enabled` seçeneğini açın. `camera_pan` için Orta tuş, `camera_pan_modifier`
için fiziksel C tuşu ve `camera_pan_drag` için Sol tuş atayın. Varsayılan olarak C ile birlikte Sol tuş da basılı
tutulur. Demodaki gibi yalnızca C kullanmak için `pan_require_button` seçeneğini kapatın. Orta tuş her iki modda da
çalışır. Oyunu duraklatmayan bir menü açıkken `pan_input_paused` seçeneğini etkinleştirebilirsiniz. Klavye odağı bir
arayüz öğesindeyse öncelik o öğededir.

`pan_speed` %100 iken fareyi 100 piksel oynatmak, yakınlaştırma düzeyi ve eğim ne olursa olsun odağı aynı yönde
2,5 m kaydırır. Yönü tersine çevirmek için `pan_inverted` seçeneğini açın. Sürükleme sırasında fare tekerleğiyle
yakınlaştırıp uzaklaştırabilirsiniz.

Kaydırma sırasında kamera fareyi yakalar ve göreli hareketi okur. `pan_gesture_changed` sinyalinde `is_panning()`
değerini kontrol edin ve imleci görünüm alanı koordinatlarında sabitlemek için `get_pan_anchor()` kullanın.
`pan_changed` ayrıca `can_recenter()` değişikliklerini bildirir.

`CameraArm` ile odak, `height_follow_time` ayarına göre araziyi izler. `get_surface_height(at)` noktanın 100 m
yukarısı ile 100 m aşağısı arasında kolu engelleyen en yüksek yüzeyin yüksekliğini döndürür. Sorgu `collision_mask`
ve `ignored_groups` ayarlarını kullanır. Kesişme yoksa yöntem `NAN` döndürür ve kamera son yüksekliği korur.
`Camera3D` doğrudan alt düğümse odak hedefin yüksekliğinde kalır.

Kamera düğümü, kolun başlangıcından takip noktasına uzanan vektörü dünya eksenlerinde `CameraArm.target_offset`
alanına yazar. Karakterin saydamlığı kameranın bu noktaya uzaklığına bağlıdır. Kaydırma sıfırken uzaklık kol
uzunluğuna eşittir. Kaydırırken bir engel karakteri gizlese bile `pull_in_on_occlusion` odağı görünür tutar.

## Denetimler ve kapsam

Demo deposunda `tests/run_checks.gd -- camera_checks camera_arm editor_authoring` çalıştırın (komut `docs/tr/testing.md`
içindedir); yörüngeyi, `rotating_changed` sinyalini, takibi, yakınlaştırmayı, kadraj profillerini, çarpışmayı,
kapanmada öne çekmeyi, `get_fade()` sorgusunu, çalışma zamanı `fade_target` temizliğini, girdi sıralamasını, bozmayan
editör önizlemelerini ve kadraj editörünü kapsar.

`OrbitCameraRig` bir `Node3D` hedefi ve ölçeklenmemiş üst düğümler gerektirir; `CameraArm` fizik çarpıştırıcılarını
sorgular (çarpışma şekli olmayan görsel örgüler onu engellemez).

Tam yakınlaştırma eğrisi, kadraj profilleri, özellikler ve kapanma ayrıntıları için
[Kamera](../../../docs/tr/systems/camera.md); kahramanı aktarmak için
[Entegrasyon](../../../docs/tr/integration.md#demonun-kahramanını-projenize-aktarma) ve
[Proje yapılandırması](../../../docs/tr/project-setup.md) sayfalarına bakın.

---

*Bu sayfa Iso & Orbit 2.0.0 sürümüne karşılık gelir.*
