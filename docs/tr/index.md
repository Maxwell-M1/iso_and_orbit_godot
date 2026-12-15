<!-- translation of docs/en/index.md @ fff900dea8ad -->
# Belgeler

[English](../en/index.md) · [Español](../es/index.md) · [日本語](../ja/index.md) · [Português (Brasil)](../pt_BR/index.md) · [Русский](../ru/index.md) · **Türkçe** · [简体中文](../zh_CN/index.md)

> Bu, [İngilizce orijinalin](../en/index.md) çevirisidir; fark varsa İngilizce sürüm doğrudur.

Iso & Orbit, izometrik ve yukarıdan bakışlı RPG'ler için tıklayarak hareket eden bir karakter kontrolcüsü ve yörünge
kamerası sunar. Üç seviyeli demoyu tek başınıza veya ağ üzerinden oynayabilirsiniz. Iso & Orbit, Godot 4.7.2 ve 4.8
ile test edilmiştir. Genel bakış için [README](../../README.tr.md) ile başlayın.

İngilizce belgeler önce güncellenir ve geriden gelebilecek çeviriler için başvuru kaynağı işlevi görür.

## İlk çalışan kurulum

1. Varsayılan kontrolleri ve demo seviyelerini denemek için [demoyu çalıştırın](getting-started.md).
2. [Demonun kahramanını](integration.md#demonun-kahramanını-projenize-aktarma) projenizde en küçük bir test seviyesine
   aktarın. Karakteri özelleştirmeden önce dosya kopyalama, **Input Map** (Girdi Haritası) ve navigasyon örgüsü
   adımlarını tamamlayın.
3. [Bir yapılandırma seçin](configurations.md): elle yörünge döndürme, yol kılavuzlu fare hareketi veya kamera takibiyle
   keşif.
4. Tekil özellikleri ince ayarlamak için [Hareket](systems/locomotion.md), [Girdi](systems/input.md) ve
   [Kamera](systems/camera.md) başvurularını; modeli değiştirmek veya görsel efekt bağlamak için
   [Karakterler](systems/characters.md) sayfasını kullanın.

## Belge menüsü

Aşağıdan bir konu seçin. Bağımsız eklenti kurulum kılavuzları sistem başvurularının ardından gelir.

### Başlangıç

- [Başlarken](getting-started.md): gereksinimler, demoyu açma ve çalıştırma (tek oyunculu ve ağ) ile test paketini
  çalıştırma.
- [Kontroller](controls.md): tam fare ve klavye başvurusu, Sol tuşla tıklama ve basılı tutma farkı, Sağ tuş + WASD
  modları, kamera kontrolleri ve eylem istemleri.
- [Ayarlar](settings.md): oyun içi **Ayarlar (F10)** penceresindeki her seçenek, kayıt anahtarı, varsayılan değeri ve
  kontrol ettiği düğüm özelliği.
- [Yapılandırmalar](configurations.md): betik varsayılanları, sahne geçersiz kılmaları ve kayıtlı ayarların nasıl
  etkileştiği, tam düğüm yolları ve üç hazır kurulum.
- [Editörde sahne düzenleme](editor_authoring.md): düğüm başvuruları, yapılandırma uyarıları, editör kamera önizlemesi,
  yeniden boyutlandırılabilir katı dekor nesneleri, devriye rotaları ve editör içi denetimler.

### Kod

- [1.3.0 sürümünden 2.0.0 sürümüne geçiş](migration-2.0.md): `NavigationMoverDrive` ekleme, kopyalanan sahneleri ve kodu
  güncelleme ve yeni 2.0.0 API'lerini benimseme.
- [Mimari](architecture.md): sahne hiyerarşisi, bir fizik adımı (physics tick) boyunca veri akışı, paket sınırları ve
  tasarım gerekçeleri.
- [Kendi projenizde kullanma](integration.md): eklenti bağımlılık tablosu, tek başına kamera, hazır gövde, tam kahraman
  aktarımı, özel gövdeler ve NPC'ler.
- [Proje kurulumu](project-setup.md): bileşenlerin beklediği fizik katmanları, **Input Map** (Girdi Haritası) eylemleri,
  düğüm grupları, otomatik yüklemeler ve **Project Settings** (Proje Ayarları).

### Sistemler

- [Hareket](systems/locomotion.md): `LocomotionSettings`, `GroundMotion`, `NavigationMover`, `PatrolController`,
  `CharacterDrive`, `GroundCharacter`, durum sinyalleri ve sorguları (zemin yüzeyleri ve `CharacterMonitor` dahil),
  merdivenler, eğimler, zıplama, `FallSettings`, dayanıklılık, `LedgeGuard` ile yeniden oynatmalar/ağ kopyaları
  (network replicas).
- [Kamera](systems/camera.md): `OrbitCameraRig` (Sağ tuşla yörünge dönüşü, fare tekerleği yakınlaştırma eğrisi, otomatik
  takip) ve `CameraArm` (çarpışma, görüş engeli yaklaşması, yakın mesafe saydamlaşması).
- [Girdi](systems/input.md): `PointClickMoveInput` (Sol tuşla tıklama/basılı tutma, Sağ tuşla etrafa bakma,
  Sağ tuş + WASD, imleç yönetimi) ve `CharacterActionInput`.
- [Karakterler](systems/characters.md): bağımsız modeller ve ekipman, on kahraman görünümü (`CharacterAppearance`),
  `HandSway`, `CharacterHover` ve `OccludedSilhouette`.
- [Ses](systems/audio.md): `CharacterSounds` ve sentezlenmiş ses varlıkları.
- [Arayüz](systems/ui.md): `UiRoot` pencere yığını, ayarlar penceresi, HUD bileşenleri, tema çeşitlemeleri ve çeviriler.
- [Dünya ve navigasyon](systems/world-and-navigation.md): demo seviyeleri, yerler ve NPC'ler, yüzey materyalleri ve
  fırınlanmış dokular, dağ ve navigasyon örgüsünü fırınlama.
- [Seviyeler](systems/levels.md): oyun kabuğu, `LevelHost`, `LoadingScreen`, `LevelPortal`, `SpawnPoint`, `PlayableHero`
  ve Issız Ada.

### Eklenti kurulum kılavuzları

- [Tıklayarak hareket bileşenleri](../../addons/iso_orbit/click_to_move/README.tr.md)
- [Yerde hareket eden karakter](../../addons/iso_orbit/ground_character/README.tr.md)
- [Tıklayarak hareket → yer karakteri](../../addons/iso_orbit/adapter_click_to_move_to_ground_character/README.tr.md)
- [Etkileşimli nesneler](../../addons/iso_orbit/interactables/README.tr.md)
- [Tıklayarak hareket → etkileşimli
  nesneler](../../addons/iso_orbit/adapter_click_to_move_to_interactables/README.tr.md)
- [İmleçler](../../addons/iso_orbit/cursors/README.tr.md)
- [Ağ oyunu](../../addons/iso_orbit/network/README.tr.md)
- [Yerde hareket eden karakter → ağ](../../addons/iso_orbit/adapter_ground_character_to_network/README.tr.md)
- [Seviyeler → ağ](../../addons/iso_orbit/adapter_levels_to_network/README.tr.md)
- [Yörünge kamerası](../../addons/iso_orbit/orbit_camera/README.tr.md)
- [Engellerin arkasında siluet](../../addons/iso_orbit/occluded_silhouette/README.tr.md)
- [İlgi noktaları](../../addons/iso_orbit/points_of_interest/README.tr.md)
- [Arayüz pencereleri](../../addons/iso_orbit/ui_screens/README.tr.md)
- [Hata ayıklama panelleri](../../addons/iso_orbit/debug_panels/README.tr.md)
- [Seviye geçişleri](../../addons/iso_orbit/levels/README.tr.md)

### Bakım

- [Testler](testing.md): penceresiz test paketini çalıştırma, paketlere göre kapsam ve yeni denetimler yazma.
- [Bilinen sorunlar](known-issues.md): mevcut sınırlamalar, motor tuhaflıkları ve geçici çözümler.
- [Sözlük](glossary.md): kod ve belgeler boyunca kullanılan kanonik terimler.
- [Yol haritası](roadmap.md): planlanan gelecek çalışmalar.

---

*Bu sayfa Iso & Orbit 2.0.0 sürümüne karşılık gelir.*
