<!-- translation of docs/en/known-issues.md @ 5339a8efc4d1 -->
# Bilinen sorunlar

[← Belge dizini](index.md)

> Bu, [İngilizce orijinalin](../en/known-issues.md) çevirisidir; fark varsa İngilizce sürüm doğrudur.

Bilinen proje sınırlamaları ve Godot motor tuhaflıkları ile pratik geçici çözümleri.

## Sınırlamalar

- **Yalnızca fare ve klavye:** Oyun kumandası girdisi desteklenmez.
- **Oyun içi tuş yeniden atama menüsü yok:** Atamaları **Project → Project Settings → Input Map** (Proje → Proje
  Ayarları → Girdi Haritası) altında veya kodda `InputMap` üzerinden düzenleyin. Arayüz tuş adlarını otomatik yeniler,
  ancak yeniden atama ekranı, çakışma denetimi veya atama kayıt dosyası dahil değildir (bkz.
  [Metinlerdeki tuş adları](systems/ui.md#metinlerdeki-tuş-adları)).
- **İskelet animasyonları yok:** Paketteki karakter modelleri yordamsal asa salınımına (`HandSway`) sahip durağan ilkel
  şekillerdir. `GroundCharacter`, bir `AnimationTree` için gereken tüm sinyalleri ve sorguları sunar — durum, hareket
  karışımları, yerel hareket ve ivme, yürüyüş döngüsü ve zemin yüzeyleri (bkz.
  [Karakterin bildirdikleri](systems/locomotion.md#karakterin-bildirdikleri)).
- **Merdivenlerde kapsül kenar yuvarlanması:** Bir kapsülün yuvarlatılmış tabanı basamak kenarlarına dik açılarla temas
  ettiği için yatay hız basamak başına yaklaşık bir fizik adımı (physics tick) boyunca ~%70 düzeyine düşer ve basamak
  çıkma işlemi gövdeyi kenarın birkaç santimetre ilerisine yerleştirir. Uzun merdiven dizileri için görünmez bir rampa
  çarpıştırıcısı kullanın (bkz. [Merdivenler ve eğimler](systems/locomotion.md#merdivenler-ve-eğimler)).
- **Süzülme yalnızca görseldir:** `CharacterHover`, çarpışma kapsülünü yükseltmeden yalnızca modeli yükseltir; bu
  nedenle alçak tavanlar modelin içine geçebilir, `OrbitCameraRig.focus_height` ve `CameraArm.occlusion_points` gövde
  yüksekliğinde kalır ve gövde boşluklardan yine düşer.
- **Yukarı ekseni +Y olmalıdır:** `GroundCharacter` ve yardımcıları `up_direction = Vector3.UP` gerektirir.
- **Hareketli karakterler arasında dinamik kaçınma yok:** `NavigationMover`, RVO kaçınması kullanmaz. Fizik katmanı
  2'deki hareketli karakterler birbirleriyle çarpışıp yolu tıkar ve `PatrolController` yol açılana kadar duraklar.
  Durağan yer işareti NPC'leri katman 1'de yaşar ve navigasyon örgüsüne fırınlanır.
- **Navigasyon örgüleri önceden fırınlanır:** Çalışma zamanında engel hareketleri yolları güncellemez; seviye
  geometrisini düzenledikten sonra editörde yeniden fırınlayın (bkz.
  [Navigasyon örgüsünü yeniden fırınlama](systems/world-and-navigation.md#navigasyon-örgüsünü-yeniden-fırınlama)).
- **Test edilen motor ve işleyici:** Tam demo Godot 4.7.2 ve 4.8, Jolt Physics ve Forward+ üzerinde doğrulanmıştır.
  Temel hareket, karakter, yeniden oynatma ve hareket kaynağı paketleri GodotPhysics3D üzerinde de geçer (bkz. [Fizik
  hızları ve isteğe bağlı paketler](testing.md#fizik-hızları-ve-isteğe-bağlı-paketler)). `OccludedSilhouette` şablon
  arabelleği desteği gerektirir.

## Girdi

- **Sol tuşla tıklamalar tuş bırakıldığında çalışır:** `PointClickMoveInput`, tıklamayı basılı tutmadan ayırmak için
  `hold_delay` (0,2 sn) süresine kadar beklediğinden bir tıklama basış anında değil basıştan ~0,1 sn sonra tetiklenir.
  Bu, basılı tutmaların önce basış noktasına giden bir yola dönmesini önler (bkz.
  [Tıklama mı, basılı tutma mı](systems/input.md#tıklama-mı-basılı-tutma-mı)).
- **Bazı platformlarda imleç konumlandırma kısıtları:** `keep_aim_on_camera_turn`, işletim sistemi işaretçisini
  `Viewport.warp_mouse()` ile taşır. İmleç taşımaya izin vermeyen görüntü sunucularında (örneğin Wayland) görünür imleç
  ekranda sabit kalırken koşu yönü yine de korunur.
- **`FOLLOW_POINT` basılı tutma modunda rota sıçraması:** Rampalar veya yükseltilmiş platformlar yakınında sürekli yol
  yenileme rotalar arasında sıçrayabilir; yükseklik geçişlerinde doğrudan kontrol gerektiğinde varsayılan `STEER` modunu
  kullanın.
- **Gömülü Oyun sekmesi içinde değiştirici tuş bırakılması:** Odağı Godot'nun gömülü **Game** (Oyun) sekmesinden editöre
  geçirmek tuş bırakma olaylarını yutabilir. `CharacterActionInput`, takılı kalan değiştirici tuş hızlı koşularını
  (sprint) sonraki fare veya klavye olayında temizler. Windows Yapışkan Tuşlar devreye girerse (beş kez Shift basışı),
  Windows ayarlarından Yapışkan Tuşları kapatın (bkz. [Shift takılı kalmaz](systems/input.md#shift-takılı-kalmaz)).

## Kamera

- **Bir engelin arkasındaki bitişik çarpıştırıcılar:** Jolt şekil taramaları, tarama başlangıcında zaten örtüşen
  çarpıştırıcıları bildirmez. Kamerayı barındıran engelin hemen arkasında başka bir çarpıştırıcı varsa (örneğin bir
  uçurumun önündeki çit), `CameraArm` başlangıç hacmini ayrı test eder ve hedefe daha yakında arama yapar (bkz.
  [Kamera engel algılama](systems/camera.md#kol-bir-engelin-arkasındaki-boşlukla-gövde-içini-nasıl-ayırt-eder)).
- **Fizik enterpolasyonu olmadan basamaklı hareket:** Fizik enterpolasyonu varsayılan olarak açıktır. Kapatmak
  (**Ayarlar (F10) → Görüntü** (Display) → **Fizik enterpolasyonu (karakter ve kamera)**) karakter ve kamera konumlarını
  60 Hz hızında adımlandırır; 60 Hz üzeri monitörlerde kesik görünür ve otomatik kamera takibi sırasında dönüş
  titreşimine yol açar.

## Testler

- **`--fixed-fps` altında Jolt iş kuyruğu tükenmesi:** Jolt bir fizik işini ancak işçi iş parçacığı havuzu görevini
  tamamladığında serbest bırakır (havuz sınırı: 2048 iş). Penceresiz `--fixed-fps` altında kareler işçi havuzu
  uyanmadan art arda çalışır; *"Jolt Physics job system exceeded the maximum number of jobs"* yazdırıp uyarı sayan test
  çalıştırıcılarını başarısız kılar. `tests/run_checks.gd` bunu `_physics_process()` içinde fizik karesi başına sıradaki
  bir işçi görevini eşzamanlayarak önler; fiziği bu şekilde adımlayan kendi çalıştırıcınız veya aracınız da aynı
  beklemeye ihtiyaç duyar. Gerçek zamanlı oyunlar etkilenmez.

## İşleme

- **Deneysel şablon arabelleği:** `OccludedSilhouette`, saydam geçişlerde şablon arabelleğini okur (Godot 4.5+ içinde
  deneysel); gelecek Godot sürümleri şablon gölgelendirici söz dizimini değiştirirse ilk olarak bu eklentiyi denetleyin.
- **Godot 4.7'de ters çevrilmiş gölgelendirici izdüşüm Y ekseni:** D3D12 ve Vulkan altında gölgelendiricilerde
  `PROJECTION_MATRIX[1][1]` negatiftir. Siluet kenar çizgisi gölgelendiricisi, ekran oranından metreye dönüşümün asla
  negatifleşip konturu gizlememesi için `abs()` kullanır.

## Proje dosyaları

- **Yuvarlanmış döndürmeler "non-uniform scale" uyarılarını tetikler:** `.tscn` içinde `Transform3D` taban değerlerini
  yalnızca 4 basamakla kaydetmek > `1e-5` eksen uzunluğu kaymasına yol açar. `Transform3D` değerlerini her zaman tam
  duyarlılıkla (9 anlamlı basamak) serileştirin.
- **`shared/` hâlâ birkaç GDScript bağlantısı barındırır:** Seviye sahneleri, `teleport_pad.tscn` ve
  `brazier_lever.tscn`, `point_of_interest.gd`, `spawn_point.gd`, `level_portal.gd` ve `interactable.gd` betiklerini
  bağlar; demo seviyeleri `gdscript/npc/` devriyelerini ve `gdscript/things/` içindeki tekneyi yerleştirir; kol ve
  mangal prefab'ları `gdscript/things/` içindeki `lever.gd` ve `brazier.gd` betiklerini bağlar; `shared/world/` içinde
  ise `WorldLighting`, `shader_includes.gd` ile dört dekor nesnesi betiği (`static_prop.gd`, `flicker.gd`,
  `hover_spin.gd`, `interact_zone_ring.gd`) bulunur. Bir C# uyarlaması eşleşen C# bileşenleri veya dilden bağımsız
  işaretçiler gerektirecektir.
- **Penceresiz hemen çıkışta ses yürütme sızıntıları:** `--fixed-fps` altında simüle edilen oyun süresi gerçek zamanlı
  ses yürütümünü geride bırakır; bu nedenle ayak seslerinden hemen sonra çıkmak sızdırılmış `AudioStreamPlayback`
  nesneleri bildirebilir. Çıkmadan önce sahneyi serbest bırakın ve kısa süre bekleyin (`tests/run_checks.gd` 0,1 sn
  bekler).
- **Çıkışta iş parçacıklı gölgelendirici içerme sızıntısı (Godot 4.7):** Bir `.gdshaderinc` içerme dosyası ana iş
  parçacığında hiç yüklenmemişken `LevelHost.change_level()` veya `LevelSet.add_level()` ile arka planda bir seviye
  yüklemek, çıkışta içerme başına bir `RefCounted` sızdırır
  ([godotengine/godot#120661](https://github.com/godotengine/godot/issues/120661)). Tüm gölgelendirici içermelerini
  başlangıçta önceden yüklenmiş tutun (`shared/world/shaders/shader_includes.gd` dosyasının **Project → Project
  Settings → Globals → Autoload** (Proje → Proje Ayarları → Geneller → Otomatik yükleme) üzerinden yaptığı gibi; kendi
  oyununuzun içermelerini de aynı şekilde listeleyin). `tests/level_load_leak_checks.gd` her demo seviyesini ayrı bir
  Godot sürecinde yükler ve çıkıştaki her sızıntıda başarısız olur; böylece o listede eksik olan bir içermeyi yakalar.

---

*Bu sayfa Iso & Orbit 2.0.1 sürümüne karşılık gelir.*
