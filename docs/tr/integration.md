<!-- translation of docs/en/integration.md @ a6082888526c -->
# Kendi projenizde kullanma

[← Belge dizini](index.md)

> Bu, [İngilizce orijinalin](../en/integration.md) çevirisidir; fark varsa İngilizce sürüm doğrudur.

Demonun hareket ve kamera sistemini başka bir projede istiyorsanız birleştirilmiş oynanabilir kahramanla başlayın. Zaten
kendi karakter kontrolcünüz varsa veya yalnızca kameraya ihtiyacınız varsa tek tek eklentileri alın. Tüm paketler düz
GDScript sınıflarıdır (`class_name`): etkinleştirilmesi gereken editör eklentisi yoktur ve `Settings` otomatik yüklemesi
gerekmez.

| Hedef | Buradan başlayın |
|---|---|
| Girdi ve kamerayla eksiksiz kahraman | [Demonun kahramanını aktarma](#demonun-kahramanını-projenize-aktarma), ardından [bir yapılandırma seçin](configurations.md) |
| Mevcut bir karakter için yörünge kamerası | [Tek başına kamera](#tek-başına-kamera) |
| Kendi karakter modelinizle proje hareketi | [Hazır gövdeyle tıklayarak hareket](#hazır-gövdeyle-tıklayarak-hareket), ardından [kendi modelinizi kullanın](systems/characters.md#oynanabilir-kahramanda-kendi-modelinizi-kullanma) |
| Özel bir kontrolcü veya yapay zekâ için navigasyon hareketi | [Kendi gövdeniz](#kendi-gövdeniz) ve [Hareket yönlendiricisine komut verme](#hareket-yönlendiricisine-komut-verme) |

Aşağıdaki dosya yolları proje köküne (`project.godot` yanına) göredir; Godot içinde `res://` aynı köke karşılık gelir.
İlk çalışan kurulumunuz boyunca sağlanan klasör yollarını koruyun.

## Eklentiler

| Eklenti | Sınıflar | Gereksinimler |
|---|---|---|
| `orbit_camera` | `OrbitCameraRig`, `CameraArm` | **Input Map** (Girdi Haritası) eylemleri `camera_rotate`, `camera_zoom_in`, `camera_zoom_out`; `CameraArm` için fizik katmanları |
| `click_to_move` | `LocomotionSettings`, `GroundMotion`, `NavigationMover`, `MoverState`, `PointClickMoveInput`, `ClickMarker`, `NavigationPathView`, `PatrolController` | Seviyede fırınlanmış bir `NavigationRegion3D` (olmazsa hareket yönlendiricisi düz çizgi hareketine düşer). Oyuncu girdisi için: herhangi bir `Camera3D` ile `move_to_cursor`, `camera_rotate`, `move_forward`, `move_back`, `move_left`, `move_right` eylemleri |
| `ground_character` | `GroundCharacter`, `CharacterDrive`, `GroundSurface`, `CharacterState`, `CharacterDriveState`, `CharacterTickComponent`, `CharacterComponentState`, `FallSettings`, `LedgeGuard`, `Stamina`, `StaminaState`, `CharacterActionInput`, `CharacterSounds`, `HandSway`, `CharacterHover`, `DampedSpring`, `CharacterAppearance`, `CharacterMonitor`, `StaminaBar` | Bir `CharacterDrive` (aşağıdaki bağdaştırıcıdan `NavigationMoverDrive` veya özel bir hareket kaynağı). Tuşlar için: `sprint` ve `jump` eylemleri. Ses için: kendi dosyalarınız veya `shared/audio/character/`. `HandSway` ve `CharacterAppearance` için: −Z yönüne bakan ve el soketi olan modeller |
| `occluded_silhouette` | `OccludedSilhouette` (gölgelendiriciler ve materyallerle) | Yok — herhangi bir 3B modelde çalışır |
| `points_of_interest` | `PointOfInterest`, `DiscoveryToast` | Alanların gördüğü bir fizik katmanında ve `player` grubunda yer alan oyuncu gövdesi |
| `interactables` | `Interactable`, `InteractablePointer`, `InteractableDebugView` | Tıklanabilir `Interactable` hacimleri için ayrılmış bir fizik katmanı (varsayılan katman 5) ve etkin bir `Camera3D` |
| `cursors` | `CursorStyle`, `CursorBinding`, `CursorController` | Yalnızca motor. `CursorController` içinde `CursorStyle` varlıklarını `Input.CursorShape` yuvalarına bağlayın |
| `ui_screens` | `UiRoot`, `UiScreen`, `FpsCounter`, `InputNames`, `ActionTexts` | Yerleşik `ui_cancel`; pencereyi tuşla açmak için `toggle_settings`. Tuş biçimlendirme **Input Map** (Girdi Haritası) verisini okur |
| `debug_panels` | `DebugPanel`, `DebugPanelLayout` ve widget'ları, `DebugPanelStyle`, `DebugPanelDock` | Yalnızca motor. Her panel için bir veri kaynağı: bir düğüm, motor veya `set_data()`; editör eklentisi yalnızca editördeki önizlemeler için |
| `levels` | `LevelHost`, `LevelSet`, `LevelPortal`, `SpawnPoint`, `LoadingScreen` | Yalnızca motor. Portalların gördüğü bir fizik katmanında ve `player` grubunda yer alan yolcu gövdesi |
| `network` | `NetSession`, `PlayerSlot`, `NetSessionSettings`, `NetReturnFile`, `NetTransport`, `ENetTransport`, `LoopbackNetwork`, `NetWorld`, `NetSpace`, `NetKinds`, `NetSchemaRegistry`, `NetSchema`, `NetProperty`, `NetStateCodec`, `NetInputSource`, `NetPredictor`, `NetOperation`, `NetEvent`, `NetConnectionOverlay` | Yalnızca motor. `NetSession` sahne ağacında yer almalıdır (fizik adımlarında çalışır); sunucu ve istemciler aynı fizik adım (physics tick) hızını, türleri, şemaları ve komutları paylaşmalıdır. İstemciler dünyanın duyurduğu seviyeleri yükler ve tanımlar (`describe_space()`) |
| `adapter_click_to_move_to_ground_character` | `NavigationMoverDrive`, `NavigationMoverDriveState` | `click_to_move` + `ground_character`: `NavigationMover` ile `GroundCharacter` düğümlerini bağlar |
| `adapter_click_to_move_to_interactables` | `ClickToInteract` | `click_to_move` + `interactables`: aktörü navigasyonla tıklanan etkileşimli nesnelere yürütür ve varışta etkinleştirir |
| `adapter_ground_character_to_network` | `GroundCharacterNetCodec`, `GroundCharacterNetInput` | `ground_character` + `network`: `GroundCharacter` durumunu ağ kopyalarına (network replicas) eşler ve oyuncu girdisini aktarır/öngörür |
| `adapter_levels_to_network` | `NetLevels`, `NetLevelLoad` | `levels` + `network`: sunucudaki `LevelSet` seviyelerini dünya uzayları olarak sunar ve istemci `LevelHost` geçişlerini eşzamanlar (oyun yolculuk kuralları oyun kodunda kalır, örn. `gdscript/network/demo_travel_policy.gd`) |

Her eklenti klasörü kendi `README.md`, `module.json` ve `LICENSE` dosyalarını içerir. Bağımsız eklentiler birbirine asla
bağımlı değildir — yalnızca `adapter_<one>_to_<other>` paketleri adlarındaki iki eklentiye bağımlıdır. Her eklenti
klasörünü bütün olarak kopyalayın: içindeki sınıflar birbirine tür üzerinden başvurur ve kullanılmayan dosyaların
maliyeti yoktur. Pakete dahil sahneler ve materyaller kardeş varlıklara yol üzerinden başvurduğu için klasörleri
`res://addons/iso_orbit/<addon>/` altında tutun; bir eklentiyi daha sonra taşımak için Godot'nun iç yolları yeniden
yazması adına **FileSystem** (DosyaSistemi) panelinde taşıyın.

HUD bileşenleri (`StaminaBar`, `DiscoveryToast`, `FpsCounter`) `shared/ui/ui_theme.tres` içindeki eşleşen
`theme_type_variation` girdilerini arar ve dosya yoksa Godot'nun varsayılan temasına düşer.

Demoya özgü dosyalar demoyu bir araya getirdiği için `addons/` dışında yer alır: `gdscript/settings/game_settings.gd`,
`gdscript/ui/settings/` (bkz. [Ayarlar](#ayarlar)), `gdscript/ui/ui_root.tscn`, `gdscript/player/playable_hero.tscn`
(bkz. [Oynanabilir kahraman](#oynanabilir-kahraman)), `gdscript/ui/action_prompt.tscn`, `gdscript/main.gd` ve
`gdscript/demo/settings_applier.gd`.

Örnek etkileşimli nesneler kol ve mangal (betikleri `gdscript/things/` içinde, prefabrikleri
`shared/world/levels/world/brazier/` içinde), devriye NPC'leri (`gdscript/npc/`) ve teknedir
(`gdscript/things/boat.tscn`). Her etkileşimli nesne, uygunluğu doğrulayıp onaylandığında `interacted(actor)` yayan
yeniden kullanılabilir bir `Interactable` (`addons/iso_orbit/interactables/`) ekler; kabuk en yüksek öncelikli ve en
yakın portal veya `Interactable` nesnesini seçer (histerezis ve bakış yönü eşitlik bozmasıyla) ve bunu
`ActionPrompt.show_for(source, text, arguments)` yöntemine aktarır; bu yöntem dil değişikliklerinde metni yeniden
çevirir ve E veya Sol tuşla tıklama üzerine `confirmed(source)` yayar. Bunları örnek olarak kopyalayın — hiçbir eklenti
bunlara bağımlı değildir.

## Tek başına kamera

Herhangi bir `Node3D` hedefiyle çalışır ve yalnızca `addons/iso_orbit/orbit_camera/` gerektirir.

1. Hedefin alt ögesi değil kardeşi olarak `orbit_camera_rig.gd` ekli bir `Node3D` ekleyin.
2. Alt öge olarak `camera_arm.gd` ekli bir `Node3D` ekleyin ve kolun altına bir `Camera3D` ekleyin.
3. **Inspector** (Denetleyici) panelinde düzeneğin `target` özelliğini hareket eden gövdeye, `arm` özelliğini ise kol
   düğümüne atayın. Kamerada **Inspector → Camera3D → Current** seçeneğini açın. İsteğe bağlı olarak kolun `fade_target`
   özelliğini yakın mesafede saydamlaşacak model köküne atayın (veya boş bırakın).
4. [Proje kurulumu](project-setup.md) sayfasından kamera **Input Map** (Girdi Haritası) eylemlerini ve fizik
   katmanlarını ekleyin.

Düzeneğin, kolun, kameranın ve tüm üst düğümlerinin **Transform → Scale** değerini `(1, 1, 1)` olarak koruyun ve
`Camera3D` yerel dönüşümünü birim dönüşümde bırakın (`CameraArm` çalışma zamanında sürer). Kadrajı düğüm ölçeği yerine
düzenek özellikleriyle ayarlayın.

Engel çarpışmasına ihtiyacınız yoksa `CameraArm` düğümünü atlayıp `Camera3D` düğümünü doğrudan `OrbitCameraRig` altına
yerleştirebilirsiniz. Düzenek `_process()` içinde `target.get_global_transform_interpolated()` kullandığından hedef
fizik adımlarında hareket ediyorsa **Project → Project Settings → General → Physics → Common → Physics Interpolation**
(Proje → Proje Ayarları → Genel → Fizik → Ortak → Fizik Ara Değerleme) seçeneğini (**Advanced Settings** (Gelişmiş
Ayarlar) altında) etkinleştirin. Ayrıntılar: [Kamera](systems/camera.md).

## Hazır gövdeyle tıklayarak hareket

`addons/iso_orbit/click_to_move/`, `addons/iso_orbit/ground_character/` ve
`addons/iso_orbit/adapter_click_to_move_to_ground_character/` klasörlerini kopyalayın.

1. Seviyeniz için bir `NavigationMesh` fırınlayın: **Scene** (Sahne) panelinde `NavigationRegion3D` düğümünü seçin ve
   ajan yarıçapı ile tırmanma değerlerini karakterinize uydurarak 3B görünüm alanı araç çubuğunda **Bake
   NavigationMesh** (NavigationMesh'i Fırınla) düğmesine tıklayın (bkz.
   [Fizik katmanları ve navigasyon](systems/world-and-navigation.md#fizik-katmanları-ve-navigasyon)).
2. `ground_character.gd` ekli bir `CharacterBody3D`, bir `CollisionShape3D`, −Z yönüne bakan modelinizi tutan bir
   `Visual` düğümü ve şu alt düğümleri oluşturun: `NavigationMover` (`navigation_mover.gd` ekli `Node`), `Drive`
   (`navigation_mover_drive.gd` ekli `Node`, `mover` özelliği `NavigationMover` olarak atanmış) ve isteğe bağlı
   `LedgeGuard` ile `Stamina`. **Inspector** (Denetleyici) panelinde `GroundCharacter` üzerindeki `drive`, `visual`,
   `ledge_guard` ve `stamina` özelliklerini atayın.
3. `NavigationMover.settings` özelliğine bir `LocomotionSettings` kaynağı atayın veya betik varsayılanları için boş
   bırakın.
4. Sahnede herhangi bir yere `point_click_move_input.gd` ekli bir `Node` ekleyin ve `mover` ile `camera` özelliklerini
   atayın.
5. Hızlı koşu (sprint) ve zıplama için isteğe bağlı olarak `character_action_input.gd` ekli bir `Node` ekleyin ve
   `character` özelliğini atayın.

`gdscript/player/player.tscn` tam olarak bu birleşimi ve ek olarak `CharacterSounds`, `HandSway`, `CharacterHover`
(varsayılan kapalı, `player_floating_fall.tres` ile), `CharacterAppearance` ve `OccludedSilhouette` bileşenlerini sunar.
Bunu örnekleyin ve ihtiyacınız olmayan parçaları kaldırın. Kurulum hataları başlangıç uyarıları yazar; eksik `drive`
veya `Drive.mover` ise **Scene** (Sahne) panelinde canlı yapılandırma uyarısı gösterir.

## Oynanabilir kahraman

`gdscript/player/playable_hero.tscn` eksiksiz oyuncu kontrollü kahramanı paketler: `Character` (`player.tscn`, `player`
grubunda), `PointClickMoveInput`, `CharacterActionInput`, `OrbitCameraRig` + `CameraArm` + `Camera3D`, `ClickMarker` ve
`NavigationPathView`, sahne ve betik bağlantıları önceden kurulmuş hâlde. Ana sahnenizde seviyelerinizin içine değil
kardeşi olarak bir kez örnekleyin. Betiği (`playable_hero.gd`) yalnızca eklenti sınıflarını kullanır:

- `place_at(marker, turn_camera = true)` ve `teleport(place, facing = Vector3.ZERO, turn_camera = true)` etkin fare
  girdisini iptal eder, karakteri sarsıntısız taşır (`GroundCharacter.teleport()`), isteğe bağlı olarak kamera yatay
  açısını hizalar ve kamerayı anında oturtur. `turn_camera = false` geçirmek (demo başlangıcındaki gibi) mevcut kamera
  yatay açısını korur.
- `controls_enabled = false` yapmak etkin fare girdisini iptal eder; kamera yörünge dönüşünü açık bırakıp mevcut
  tıklayarak hareket yolunun bitmesine izin verirken hareket, hızlı koşu ve zıplama girdilerini kapatır (frenlemek için
  `hero.mover.stop()`, anında durmak için `hero.mover.halt()` çağırın). Sahne ağacı duraklatması bundan ayrıdır.
- Tür güvenli düğüm başvuruları: `character`, `mover`, `input`, `actions`, `camera_rig`, `camera_arm`, `camera`,
  `click_marker`, `path_view` ile `sounds`, `appearance`, `hover` ve `silhouette`.

Kendi modelinizi kullanmak için `playable_hero.tscn` sahnesini çoğaltıp `Character` düğümünü değiştirin veya düğümleri
elle bir araya getirin. Kamera takibi için gereken tek sinyal bağlantısı `PointClickMoveInput.run_requested` →
`OrbitCameraRig.end_follow_wait` bağlantısıdır (böylece dönüş sonrası bekleme yeni bir hareket komutunda biter). Kalan
bağlantılar `ClickMarker` işaretçisini gösterir, eğime hizalar ve gizler (örneklenen `Character` sahnesinin içinden
kaynaklanan bağlantılar, kahraman sahnesi kaydedilirken kaybolmasın diye `playable_hero.gd` içinde kurulur; bkz.
[Sahnede kurulan bağlantılar](architecture.md#sahnede-kurulan-bağlantılar)). `hold_pending_changed` sinyalini
`set_follow_paused()` işlevine bağlamayın (1.3.0 öncesi sürümlerde olduğu gibi). `CameraRig.sharp_turn_speed` değerini
`LocomotionSettings.turn_speed` değerinin yarısı veya altında tutun (`turn_speed` değerinden düşük olmadığında
`PlayableHero` başlangıçta uyarır).

## Demonun kahramanını projenize aktarma

Test edilen demo kurulumuyla eşleşmek için Jolt Physics ve Forward+ işleyicisiyle Godot 4.7.2 veya 4.8 kullanın.
Aktarılan kahramanı önce en küçük bir test seviyesinde doğrulayın, ardından kendi modellerinizi, seviyelerinizi ve
ayarlarınızı yerleştirin.

1. **Gerekli klasörleri özgün yollarıyla kopyalayın.** Bu klasörleri yeniden adlandırmadan projenizin köküne
   (`project.godot` yanına) kopyalayın:
   - `addons/iso_orbit/click_to_move/`, `addons/iso_orbit/ground_character/`,
     `addons/iso_orbit/adapter_click_to_move_to_ground_character/`, `addons/iso_orbit/orbit_camera/` ve
     `addons/iso_orbit/occluded_silhouette/`;
   - `gdscript/player/`: oynanabilir kahraman sahnesi, karakter sahnesi, kahraman betiği ve karakter ayar kaynakları;
   - `shared/characters/`: on kahraman modeli, asaları ve kitapları ile tüm karakter materyalleri (`materials/` ve
     `materials/looks/`, dış materyal bağımlılığı olmadan kendi kendine yeterli);
   - `shared/audio/character/`: ayak sesi, zıplama, iniş ve hızlı koşu sesleri.

   Sahnelerin betikleri, materyalleri ve sesleri hem UID hem de yol üzerinden çözebilmesi için kardeş `.uid` ve
   `.import` dosyalarını dahil edin. `.godot/` klasörünü kopyalamayın: editörünüz önbelleği otomatik yeniden üretir.
   Daha sonra farklı bir klasör düzeni isterseniz önce dosyaları özgün yollarına kopyalayın, projeyi açın ve Godot'nun
   iç başvuruları güncellemesi için **FileSystem** (DosyaSistemi) panelinde taşıyın.

2. **Proje Ayarlarını yapılandırın.** **Project → Project Settings** (Proje → Proje Ayarları) penceresini açın ve
   aşağıdaki öğeleri yapılandırın (tam eylem atamaları ve katman başvurusu için bkz.
   [Proje kurulumu](project-setup.md)):
   - **Input Map** (Girdi Haritası) sekmesi: `move_to_cursor`,
     `camera_pan`, `camera_pan_modifier`, `camera_pan_drag`, `camera_rotate`, `camera_zoom_in`, `camera_zoom_out`,
     `move_forward`, `move_back`, `move_left`, `move_right`, `sprint` ve `jump` eylemlerini ekleyin (WASD için fiziksel
     tuş olayları kullanın). Eksik herhangi bir eylem başlangıçta bir hata günlüğe yazar ve o atamayı etkisiz bırakır.
   - **General → Navigation → 3D → Default Cell Height** (Genel → Gezinti → 3B → Varsayılan Hücre Yüksekliği)
     (`navigation/3d/default_cell_height`): 4. Adımdaki navigasyon örgüsü hücre yüksekliğiyle eşleşmesi için `0.025`
     yapın. Navigasyon haritası ve ona atanan her `NavigationMesh` aynı hücre boyutunu ve hücre yüksekliğini
     kullanmalıdır.
   - **General → Physics → Common → Physics Interpolation** (Genel → Fizik → Ortak → Fizik Ara Değerleme)
     (`physics/common/physics_interpolation`): kameranın karakterin ara değerlenmiş konumunu akıcı izlemesi için
     pencerenin sağ üst köşesinde **Advanced Settings** (Gelişmiş Ayarlar) anahtarını açıp bu seçeneği etkinleştirin.
   - **General → Physics → 3D → Physics Engine** (Genel → Fizik → 3B → Fizik Motoru) (`physics/3d/physics_engine`):
     `Jolt Physics` seçin (test edilen arka uç; bu seçeneği değiştirmek editörü yeniden başlatır).
   - **Fizik katmanları** (isteğe bağlı olarak **General → Layer Names → 3D Physics** (Genel → Katman İsimleri → 3B
     Fizik) altında adlandırın): önemli olan adlar değil katman numaralarıdır. `Character` katman 2'de yaşar ve katman
     1, 2 ve 4 ile çarpışır; Sol tuşla tıklama ışınları katman 1'i okur; `CameraArm` katman 1 ve 3 ile çarpışır. Seviye
     zeminlerini ve duvarlarını katman 1'e yerleştirin veya `playable_hero.tscn` kopyanızda bu maskeleri uyarlayın.

3. **`NavigationRegion3D` altında bir test seviyesi kurun.** Yeni bir 3B sahne (`Game` adlı `Node3D` kökü) oluşturun,
   bir `NavigationRegion3D` alt düğümü ekleyin ve `NavigationRegion3D` altına şu alt düğümleri yerleştirin:
   - `Ground`: çarpışma katmanı 1 olan (**Inspector → CollisionObject3D → Collision → Layer**), 20 × 1 × 20 m boyutunda
     `BoxShape3D` içeren `CollisionShape3D` ve eşleşen `BoxMesh` içeren `MeshInstance3D` düğümlerine sahip bir
     `StaticBody3D`; yürünebilir üst yüzeyin Y = 0 hizasında olması için `(0, -0.5, 0)` konumuna yerleştirin.
   - `Obstacle`: çarpışma katmanı 1 üzerinde, eşleşen 2 × 2 × 2 m `BoxShape3D` ve `BoxMesh` ile `(0, 1, -4)` konumuna
     yerleştirilmiş bir `StaticBody3D`; böylece `(0, 0, 4)` ile `(0, 0, -8)` arasındaki düz yolu keser.
   - İsteğe bağlı test basamağı: katman 1 üzerinde `(5, 0.1, 0)` konumunda 3 × 0,2 × 3 m'lik bir kutu içeren
     `StaticBody3D`.

   `Game` düğümüne bir `DirectionalLight3D` ekleyin. Tek başına bir `MeshInstance3D` fizik çarpışması sağlamaz.

4. **Navigasyon örgüsünü oluşturun ve fırınlayın.** **Scene** (Sahne) panelinde `NavigationRegion3D` düğümünü seçin.
   **Inspector** (Denetleyici) → **NavigationRegion3D → Navigation Mesh** alanında **New NavigationMesh** (Yeni
   NavigationMesh) seçin, yeni kaynağa tıklayıp genişletin ve şu özellikleri ayarlayın:

   | Denetleyici grubu → özellik | Test seviyesi değeri | Neden |
   |---|---|---|
   | **Geometry → Parsed Geometry Type** | `Static Colliders` | Gövdeyi engelleyen aynı çarpışma geometrisini fırınlar |
   | **Geometry → Collision Mask** | Katman 1 | Zemini ve engeli dahil eder, katman 2'deki kahramanı dışlar |
   | **Agents → Radius** | `0.5 m` | Kahramanın 0,35 m kapsül yarıçapı etrafında boşluk |
   | **Agents → Height** | `1.8 m` | En az tam kapsül yüksekliği; en alçak tavanınıza göre doğrulayın |
   | **Agents → Max Climb** | `0.3 m` | `GroundCharacter.max_step_height` ile eşleşir |
   | **Agents → Max Slope** | `40°` | Gövdenin 45° `floor_max_angle` sınırının altında kalır |
   | **Cells → Cell Height** / **Cell Size** | `0.025 m` / `0.25 m` | İnce basamak çözünürlüğü için `default_cell_height` ile eşleşir |
   | **Filters → Walkable Low Height Spans** | **Açık** (`true`) | **Agents → Height** değerinden az boşluğa sahip zemin alanlarını dışlar |

   `Ground` ve `Obstacle` düğümlerinin `NavigationRegion3D` altında olduğunu doğrulayın, ardından 3B görünüm alanı araç
   çubuğundaki (`NavigationRegion3D` seçiliyken 3B editörün üstünde) **Bake NavigationMesh** (NavigationMesh'i Fırınla)
   düğmesine tıklayın ve sahneyi kaydedin. Demonun önceden fırınlanmış seviyeleri **Walkable Low Height Spans** kapalı
   hâlde 1,75 m ajan yüksekliği kullanır; tavanlı yeni seviyeler için tam 1,8 m yüksekliği kullanın ve filtreyi açık
   tutun. Navigasyon örgüleri yalnızca yol planlar ve fizik çarpışmalarının yerini almaz: geçerli bir yol olmadan
   `NavigationMover` düz çizgi hareketine düşer ve duvarların etrafından dolaşamaz (bkz.
   [Fizik katmanları ve navigasyon](systems/world-and-navigation.md#fizik-katmanları-ve-navigasyon)).

5. **Kahramanı örnekleyin ve bir doğuş işaretçisi ekleyin.** **Scene** (Sahne) panelinde
   `gdscript/player/playable_hero.tscn` sahnesini `NavigationRegion3D` düğümünün kardeşi olarak örnekleyin ve `Hero`
   adını verin. `(0, 0, 4)` konumuna `Spawn` adlı bir `Marker3D` ekleyin. `Hero` düğümünün **Transform → Scale**
   değerini `(1, 1, 1)` olarak koruyun ve `Hero/CameraRig/CameraArm/Camera3D` üzerinde **Inspector → Camera3D →
   Current** seçeneğinin açık olduğunu doğrulayın. En küçük sahne ağacınız şöyle görünmelidir:

   ```text
   Game (Node3D)
   ├── NavigationRegion3D
   │   ├── Ground (StaticBody3D, CollisionShape3D ve MeshInstance3D ile)
   │   └── Obstacle (StaticBody3D, CollisionShape3D ve MeshInstance3D ile)
   ├── Hero (playable_hero.tscn örneği)
   ├── Spawn (Marker3D)
   └── DirectionalLight3D
   ```

   Bu betiği `Game` düğümüne bağlayın ve sahneyi çalıştırın:

   ```gdscript
   extends Node3D

   @onready var hero: PlayableHero = $Hero


   func _ready() -> void:
       hero.place_at($Spawn, false)
   ```

   `false` geçirmek kameranın başlangıçtaki 45° yatay açısını korur; kamerayı `Spawn` düğümünün −Z yönünün arkasına
   hizalamak için bu parametreyi atlayın (veya `true` geçirin). Karakteri her zaman `PlayableHero.place_at()` veya
   `PlayableHero.teleport()` ile taşıyın ya da ışınlayın. `Hero` kök düğümü durağan bir kapsayıcıdır ve gövdeyi izlemez;
   oyuncunun dünya konumunu `hero.character.global_position` üzerinden okuyun.

6. **Özelleştirmeden önce her kontrolü doğrulayın.** Engelin arkasında `(0, 0, -8)` yakınına zemine Sol tuşla tıklayın:
   kahraman engelin etrafından dolaşıp tıklanan noktada durmalıdır (gerekirse uzaklaşmak için fare tekerleğini aşağı
   kaydırın). Sol tuşu basılı tutun: kahraman doğrudan imlece doğru yönlenmeli ve bırakıldığında frenlemelidir.
   Sağ tuşla yörünge dönüşünü, fare tekerleği yakınlaştırmasını, Sağ tuş + WASD, Shift ve Space (Boşluk) kontrollerini
   test edin. Sağlanan `LocomotionSettings` ile temel hız 5,5 m/sn, hızlı koşu hızı 8,25 m/sn, zıplama yüksekliği
   1 m'dir ve isteğe bağlı 0,2 m'lik basamak zıplamadan çıkılır. Eksik eylemler, eksik kaynaklar veya kurulum uyarıları
   için **Debugger** (Hata Ayıklayıcı) ve **Output** (Çıktı) panellerini denetleyin.

Demonun ayarlar sistemi olmadan kopyalanan kahraman sahnesi kendi yazılmış varsayılanlarını kullanır: iki Sağ tuş tuş
modu için de `TURN`, kamera takibi ve dikey açı (pitch)/yükseklik hizalaması kapalı, süzülme kapalı, hızlı koşu sesleri
kapalı ve görünüm 8 (Ölü Çağıran). Tam düğüm yolları, varsayılan katmanlar ve hazır kontrol ön ayarları için bkz.
[Yapılandırmalar](configurations.md).

### Aktarım sorunlarını giderme

| Belirti | İlk denetlenecek yer |
|---|---|
| Eksik küresel sınıf veya kaynak | Beş eklenti klasörünün ve varlık klasörlerinin tamamının özgün yollarına kopyalandığını doğrulayın ve Godot'nun içe aktarmayı bitirmesini bekleyin |
| Kahraman zeminden aşağı düşüyor | Zemin `StaticBody3D` düğümünün fizik katmanı 1 üzerinde bir `CollisionShape3D` içerdiğini doğrulayın; tek başına `MeshInstance3D` yalnızca görseldir |
| Sol tuşla tıklamalar hiçbir şey yapmıyor | **Input Map** (Girdi Haritası) içinde `move_to_cursor`, **Camera3D → Current**, `PlayerInput.camera` ve `PointClickMoveInput.ground_mask` ayarlarını denetleyin; görünür bir `Control` düğümünün fare girdisini kesmediğinden emin olun |
| Kahraman duvarın etrafından dolaşmak yerine içine yürüyor | Çarpıştırıcıların `NavigationRegion3D` alt düğümü olduğunu doğrulayın, bölge ve `NavigationMover` üzerindeki navigasyon katmanlarını denetleyin ve 3B görünüm alanında fırınlanmış örgüyü inceleyin |
| Yol, kahramanın çıkamadığı bir basamaktan geçiyor | **Agents → Max Climb** değerini `GroundCharacter.max_step_height` ile eşleştirin, ince **Cells → Cell Height** kullanın, yeniden fırınlayın ve gerçek çarpışma geometrisini test edin |
| Sahne değişiklikleri başlangıçta kayboluyor | Kopyalanan bir `SettingsApplier` özellikleri `user://settings.cfg` dosyasından eziyor olabilir: `use_saved_settings` seçeneğini kapatın veya tek başına kahramanın gerektirmediği `SettingsApplier` düğümünü kaldırın |
| Hareket düzenlendikten sonra kamera beklenmedik biçimde dönüyor | `LocomotionSettings.turn_speed` ile `OrbitCameraRig.sharp_turn_speed` değerlerini karşılaştırın (`sharp_turn_speed` değerini `turn_speed` değerinin yarısı veya altında tutun); bkz. [Kurulumu bozmadan ince ayar yapma](configurations.md#kurulumu-bozmadan-ince-ayar-yapma) |

Notlar:

- Eklentiler ve `playable_hero.gd` küresel `class_name` türleri (`GroundCharacter`, `NavigationMover`, `OrbitCameraRig`,
  `PlayableHero` ve [Eklentiler](#eklentiler) bölümünde listelenen sınıflar) kaydeder. Projeniz zaten aynı adda bir
  sınıf tanımlıyorsa ikisinden birini yeniden adlandırın.
- `LocomotionSettings.turn_speed` değerini değiştirirken `CameraRig.sharp_turn_speed` değerini `turn_speed` değerinin
  yarısı veya altında tutun; aksi hâlde kameraya doğru tersine dönüş yan dönüş olarak yanlış sınıflandırılabilir.
  `sharp_turn_speed` kesinlikle `turn_speed` değerinden düşük değilse `PlayableHero` başlangıçta uyarı günlüğe yazar.
- Ne `Settings` otomatik yüklemesi ne de ayarlar penceresi gereklidir. HUD (`StaminaBar`, `DiscoveryToast`),
  `playable_hero.tscn` parçası değildir: demo bunu `gdscript/main.tscn` içinde ekler (bkz. [Eklentiler](#eklentiler)
  bölümündeki tema notu).
- Tüm karakter modelleri ve ses dosyaları kodla birlikte projenin MIT lisansı altındadır.

## Seviyeler

`addons/iso_orbit/levels/` klasörünü kopyalayın. Ana sahnenize başlangıç seviyeniz alt düğümü olacak biçimde bir
`LevelHost` (sunucunun birden çok 3B alt ögesi varsa `initial_level` ayarlayın), kardeşi olarak oynanabilir
kahramanınızı ve `loading_screen.tscn` sahnesini yerleştirin. Ana betiğinizde `LevelHost` sinyallerini bağlayın:
`level_change_started` üzerinde kontrolleri kapatın, `level_loaded(level, spawn)` üzerinde kahramanı `spawn` noktasına
yerleştirin, `level_change_finished` ve `level_change_failed` üzerinde kontrolleri geri açın (başarısızlıkta önceki
seviye kalır ve `level_change_finished` tetiklenmez) ve `portal_entered` / `portal_exited` üzerinde eylem isteminizi
gösterip gizleyin (`gdscript/main.gd` bu örüntüyü uygular). Her seviye `spawn_name = &"default"` olan bir `SpawnPoint`
gerektirir; portallar hedef seviye sahne yollarına işaret eden `LevelPortal` alanlarıdır.

Kendi seviye yükleyicinizle yalnızca `PlayableHero` alın ve seviye yüklendiğinde `place_at()` (veya özel bir kahramanla
`GroundCharacter.teleport()`) çağırın. Ayrıntılar: [Seviyeler](systems/levels.md).

## Kendi gövdeniz

Kendi karakter kontrolcünüzü korumak için yalnızca `addons/iso_orbit/click_to_move/` klasörünü kopyalayın. Sözleşme
oldukça yalındır:

- `NavigationMover` düğümünü gövdenizin (`Node3D` veya `CharacterBody3D`) doğrudan alt düğümü olarak yerleştirin; gövde
  konumunu ve 3B dünya navigasyon haritasını otomatik olarak okur.
- Her fizik adımında `move_and_slide()` öncesinde `mover.compute_velocity(delta)` çağırıp X ve Z bileşenlerini
  uygulayın; `NavigationMover` gövdeyi kendisi asla hareket ettirmez.
- Dikey hızı (yerçekimi, zıplamalar, geri itme) kendi gövde betiğinizde tutun.

```gdscript
extends CharacterBody3D

@onready var mover: NavigationMover = $NavigationMover


func _physics_process(delta: float) -> void:
	var planar := mover.compute_velocity(delta)
	velocity.x = planar.x
	velocity.z = planar.z
	if not is_on_floor():
		velocity += get_gravity() * delta
	move_and_slide()
```

Kendi `CollisionShape3D` düğümünüzü, zemini, kamerayı ve −Z yönüne bakan bir `Visual` alt düğümünü ekleyin (harekete
dönmek için −Z yönünü dünya uzayında `mover.get_facing()` yönüne çevirin; bunu kendiniz yazmak istemiyorsanız
`GroundCharacter` döndürülmüş üst düğümleri ve yumuşak görsel dönüşü otomatik yönetir).

`LedgeGuard` isteğe bağlıdır (`addons/iso_orbit/ground_character/`): gövdenizin alt düğümü olarak ekleyin ve
`move_and_slide()` öncesinde `velocity = ledge_guard.constrain(velocity, delta)` çağırın. Hızlı koşu için hız sınırını
`LocomotionSettings.sprint_speed_multiplier` oranında yükseltmek üzere `mover.sprinting = true` yapın. Zıplama,
dayanıklılık, basamaklar, durum sinyalleri ve görsel yumuşatma sizin kontrolünüzde kalır.

## Hareket yönlendiricisine komut verme

Oyuncu girdisi, yapay zekâ, ara sahneler veya ağ katmanları `NavigationMover` düğümünü aynı yöntemlerle sürebilir:

| Çağrı | Etki |
|---|---|
| `move_to(point)` | Küresel bir noktaya navigasyon yolu boyunca ilerler (ulaşılamayan bir nokta en yakın ulaşılabilir yerde bitebilir; boş bir yol düz harekete düşer). Mevcut hedeften `retarget_tolerance` (0,1 m) içinde kalan hedefler yolu yeniden kurmaz |
| `steer(direction, facing = Vector3.ZERO)` | Başka bir komut gelene kadar yol bulma olmadan yatay bir yönde doğrudan ilerler; `facing` geçirmek hareket ederken o yöne bakmayı sağlar (yana adım/geri yürüme) |
| `stop()` | Yumuşakça frenleyerek durur |
| `halt()` | Yatay hızı anında durdurur (örneğin sersemletmede) |
| `face(direction)` | Duran bir karakterin gidiş ve bakış yönünü anında çevirir (örneğin doğuşta) |

Tüm karakteri hız sıçramaları olmadan yer değiştirmek için `GroundCharacter.teleport(position, facing)` çağırın: hareket
kaynağını hemen sıfırlar (`CharacterDrive.reset()`; bir `NavigationMoverDrive` için bu `NavigationMover.reset()`
demektir), gövde ile modeli çevirir ve enterpolasyonu oturtur. Her hareket komutu
`NavigationMover.command_given(command, first, second)` sinyali yayar ve `apply_command()` aracılığıyla yeniden
oynatılabilir (bkz.
[Dışarıdan sürme ve yeniden oynatmalar](systems/locomotion.md#dışarıdan-sürme-ve-yeniden-oynatmalar)).

Sinyaller: `destination_changed(point)`, `path_changed`, `arrived`, `destination_cancelled` (`steer()` veya `stop()`
nedeniyle bırakıldı), `command_given(command, first, second)`. Sorgular: `is_moving()`, `is_steering()`,
`has_destination()`, `get_destination()`, `get_distance_left()`, `get_speed()`, `get_heading()`, `get_facing()`,
`get_remaining_path()`. Ayrıntılar: [Hareket](systems/locomotion.md).

## Bir NPC

`gdscript/player/player.tscn` sahnesini (veya `NavigationMover` ve `NavigationMoverDrive` içeren kendi gövde sahnenizi)
örnekleyin, yalnızca oyuncuya özgü `Silhouette` ve `Appearance` düğümlerini kaldırın ve tüm girdi düğümlerini dışarıda
bırakın: yapay zekâdan `NavigationMover.move_to()` çağırın (veya `PatrolController` ekleyin) ve `arrived` sinyaline
bağlanın. Herhangi bir demo karakter modelini `Visual/Hover` altına `Model` olarak yerleştirin. NPC'yi editörde
döndürmek başlangıç bakış yönünü belirler; çalışma zamanında `GroundCharacter.teleport()` veya `NavigationMover.face()`
kullanın. Durağan demo yer işareti NPC'lerinin hareketli karakter değil `StaticBody3D` dekor nesneleri olduğunu
unutmayın (bkz. [Yerler ve NPC'ler](systems/world-and-navigation.md#yerler-ve-npcler)).

## Ayarlar

Çatı bileşenleri asla `Settings` okumaz — her biri kendi dışa aktarılmış özelliklerini okur. Bir ayar değiştiğinde
özellikleri yazarak seçenekleri kendi menünüzde sunun (`gdscript/demo/settings_applier.gd`, anahtarları düğüm
özelliklerine eşleyen tek bir `match` gösterir). Demonun ayarlar sistemini de yeniden kullanmak için
`gdscript/settings/game_settings.gd` dosyasını kopyalayın, **Project → Project Settings → Globals → Autoload** (Proje →
Proje Ayarları → Geneller → Otomatik yükleme) altında `Settings` olarak kaydedin, anahtarlarını ve `DEFAULTS` sözlüğünü
değiştirin ve `gdscript/ui/settings/` içindeki bağlı kontrolleri yeniden kullanın (bkz.
[Arayüz: Ayarlar](systems/ui.md#ayarlar)).

---

*Bu sayfa Iso & Orbit 2.0.0 sürümüne karşılık gelir.*
