<!-- translation of docs/en/project-setup.md @ 002441231696 -->
# Proje kurulumu

[← Belge dizini](index.md)

> Bu, [İngilizce orijinalin](../en/project-setup.md) çevirisidir; fark varsa İngilizce sürüm doğrudur.

Çatı bileşenlerinin `project.godot` dosyasından ve sahnenizden beklediği her şey. Bağımsız eklentileri başka bir projeye
taşırken yalnızca aldığınız eklentilerin kullandığı kurulum öğelerini kopyalayın.

Birleştirilmiş kahramanı aktarıyorsanız önce
[Demonun kahramanını aktarma](integration.md#demonun-kahramanını-projenize-aktarma) kılavuzunu izleyin. Bu kurulum
hareket, kamera, hızlı koşu (sprint) ve zıplama **Input Map** (Girdi Haritası) eylemlerini, eşleşen navigasyon
ayarlarını ve hizalanmış fizik katmanlarını gerektirir. Demonun otomatik yüklemeleri, arayüz teması, çevirileri,
görüntü ayarları ve seviye sistemi tamamen isteğe bağlıdır.

## Fizik katmanları

İsteğe bağlı katman adları **Project → Project Settings → General → Layer Names → 3D Physics** (Proje → Proje Ayarları
→ Genel → Katman İsimleri → 3B Fizik) altından yapılandırılabilir (çalışma zamanı çarpışmalarını yalnızca katman
numaraları etkiler):

| Katman | Ad | Üzerinde ne var | Kim okur |
|---|---|---|---|
| 1 | `world` | Zemin, duvarlar, dekor nesneleri, dağ ve durağan seviye NPC'leri | Sol tuşla tıklama ışını (`PointClickMoveInput.ground_mask`), oyuncu ve devriye gövdeleri, `LedgeGuard` (`floor_mask = 0` değeri gövdenin maskesini devralır), `CameraArm.collision_mask` ve navigasyon örgüsü fırınlaması |
| 2 | `characters` | Oyuncu gövdesi ve devriye gezen karakterler (`collision_layer = 2`) | `PointOfInterest` ve `LevelPortal` alanları (`collision_mask = 2`); oyuncu ve devriye gövdeleri (birbirlerini engellemeleri için ve gövde maskesi üzerinden dolaylı olarak `LedgeGuard`); `CameraArm` tarafından yok sayılır |
| 3 | `camera` | `shared/world/props/house/house.tscn` içindeki `RoofCameraBlocker` gibi yalnızca kamera engelleyicileri | Yalnızca `CameraArm.collision_mask` |
| 4 | `bounds` | Issız Ada'daki `Edge` gibi görünmez seviye sınır duvarları | Oyuncu ve devriye gövdeleri (`collision_mask` = katman 1, 2 ve 4), `LedgeGuard` ve açıkça etkinleştirildiğinde navigasyon örgüsü fırınlaması (Issız Ada) |
| 5 | `interactables` | Tıklanabilir `Interactable` `Area3D` hacimleri (`collision_layer = 16`, `collision_mask = 0`) | Yalnızca `InteractablePointer.interactable_mask` |

`CameraArm.collision_mask` varsayılan olarak 1 ve 3. katmanları (`0b101`) kullanır; böylece katman 2'deki karakterler
kamerayı asla itmez. Katman 3'teki bir gövde Sol tuşla tıklamalara, navigasyon fırınlamasına ve karakterlere görünmez
kalırken kamerayı durdurur (çatıları yürünebilir yapmadan kamerayı çatıların dışında tutmak için yararlıdır). Katman 4
tersi yönde çalışır: karakterleri engellerken Sol tuşla tıklamalar ve `CameraArm` içinden geçer; böylece görünmez bir
sınırın arkasındaki zemine veya suya tıklamak asla sınır duvarına çarpmaz.

Navigasyon katmanı 1, `ground` olarak adlandırılır (**General → Layer Names → 3D Navigation** (Genel → Katman İsimleri →
3B Gezinti)) ve `NavigationMover.navigation_layers` varsayılan olarak onu kullanır. Fizik katmanları ile navigasyon
katmanları birbirinden bağımsızdır: bir çarpıştırıcının fizik katmanı ışınları ve gövde çarpışmalarını yönetirken, bir
`NavigationRegion3D` düğümünün navigasyon katmanları `NavigationMover` düğümünün hangi bölgelerden yol çizebileceğini
yönetir. Kodda maskeler bit alanlarıdır: 1, 2 ve 4. katmanlar `1 | 2 | 8 = 11`, 1 ve 3. katmanlar ise `1 | 4 = 5`
değerine eşittir. **Inspector** (Denetleyici) panelinde numaralı onay kutularını doğrudan açıp kapatın.

## Girdi eylemleri

Bu eylemleri **Project → Project Settings → Input Map** (Proje → Proje Ayarları → Girdi Haritası) altına ekleyin; harf
tuşları için fiziksel tuş olaylarını kullanın:

| Eylem | Varsayılan | Kullanan |
|---|---|---|
| `move_to_cursor` | Sol tuş | `PointClickMoveInput.move_action` |
| `camera_rotate` | Sağ tuş | `OrbitCameraRig.rotate_action`, `PointClickMoveInput.camera_steer_action` |
| `camera_zoom_in` | Fare tekerleği yukarı | `OrbitCameraRig.zoom_in_action` |
| `camera_zoom_out` | Fare tekerleği aşağı | `OrbitCameraRig.zoom_out_action` |
| `move_forward`, `move_back`, `move_left`, `move_right` | W, S, A, D | `PointClickMoveInput` (Sağ tuş basılıyken etkin) |
| `sprint` | Shift | `CharacterActionInput.sprint_action` |
| `jump` | Space (Boşluk) | `CharacterActionInput.jump_action` |
| `toggle_settings` | F10 | `UiRoot.settings_action` |
| `interact` | E | `ActionPrompt.action`: etkin eylem istemini onaylar (demoda ışınlanma platformu veya kullanılabilir nesne) |
| `ui_cancel` | Esc (yerleşik) | `UiRoot`: en üstteki pencereyi kapatır |
| `watch_player` | Tab | Ağ demosu `DemoNetClient`: kamerayı seviyedeki diğer oyuncular arasında ve geriye döndürür |
| `toggle_net_debug` | F3 | Ağ demosu `DemoNetDebugPanel`: ağ hata ayıklama panelini gösterir ve gizler |
| `camera_pan` | Orta tuş | `OrbitCameraRig.pan_action` |
| `camera_pan_modifier` | C (fiziksel tuş) | `OrbitCameraRig.pan_modifier_action` |
| `camera_pan_drag` | Sol tuş | `OrbitCameraRig.pan_drag_action` |

Oyuncunun denetimler arasında geçiş yapabilmesi için demoda üç kaydırma eylemi de atanır. `pan_enabled` açıkken C
tuşuyla kaydırma için yalnızca `pan_require_button` açıksa `camera_pan_drag` gerekir.

Tek başına oynanabilir kahraman ilk yedi satırı (on eylem) gerektirir. `toggle_settings`, `interact` ve `ui_cancel`
isteğe bağlı demo arayüzü ve etkileşim kabuğuna, `watch_player` ve `toggle_net_debug` ise ağ demosuna aittir. Gerekli
girdileri bu deponun `[input]` bölümünden kendi `project.godot` dosyanıza da kopyalayabilirsiniz — proje dosyanızın
tamamının üzerine asla yazmayın.

WASD tuşlarının tüm klavye düzenlerinde aynı fiziksel kümede kalması için harf tuşları fiziksel tuş konumuna atanır.
Her bileşen kendi eylem adlarını dışa aktarılmış özellik olarak sunar; dolayısıyla kendi eylem adlarınızı da
atayabilirsiniz. Yapılandırılmış bir eylem **Input Map** (Girdi Haritası) içinde eksikse bileşen (ayrıca `UiRoot` ve
`ActionPrompt`) başlangıçta tek bir hata günlüğe yazar ve ardından o eylemi okumayı atlar: hata yağdırmadan o atama
etkisiz kalır ve mevcut diğer hareket tuşları çalışmayı sürdürür.

HUD, ayarlar penceresi ve yükleme ipuçları tuş etiketlerini bu eylemlerden dinamik olarak türetir. Çalışma zamanında
`InputMap` değiştirirseniz bu etiketleri güncellemek için `get_tree().call_group(ActionTexts.GROUP, &"refresh")`
çağırın. Demoda oyun içi tuş yeniden atama menüsü yoktur (bkz.
[Metinlerdeki tuş adları](systems/ui.md#metinlerdeki-tuş-adları)).

## Gruplar

| Grup | Anlam |
|---|---|
| `player` | Oyuncu karakter gövdesi. `PointOfInterest` (`player_group`), `LevelPortal` (`traveller_group`) ve `Interactable` (`user_group`) bu gruba göre süzer. `gdscript/player/playable_hero.tscn` içinde `Character` düğümüne atanır |
| `camera_ignore` | `CameraArm` tarafından yok sayılan gövdeler (`CameraArm.ignored_groups`). Tüm alt ögelere özyinelemeli olarak uygulanır; bu nedenle bir dekor nesnesi köküne veya seviye klasörü düğümüne bir kez atayın (demoda kullanılmaz) |
| `points_of_interest` | Her `PointOfInterest` tarafından otomatik eklenir; `DiscoveryToast` ve demo kabuğu yerleri bu grup üzerinden bulur |
| `level_portals`, `spawn_points` | Her `LevelPortal` ve `SpawnPoint` tarafından otomatik eklenir; `LevelHost` seviye portallarını ve doğuş noktalarını bu gruplar üzerinden bulur |
| `interactables` | Her `Interactable` tarafından otomatik eklenir; `InteractablePointer`, `InteractableDebugView` ve demo kabuğu etkin seviyedeki etkileşimli nesneleri bu grup üzerinden bulur |

## Otomatik yüklemeler

**Project → Project Settings → Globals → Autoload** (Proje → Proje Ayarları → Geneller → Otomatik yükleme) altında
yapılandırılır:

- `Settings` → `res://gdscript/settings/game_settings.gd`: demo ayarlar penceresi ve kontrolleri
  (`gdscript/ui/settings/`), `DemoUiRoot` (`gdscript/ui/demo_ui_root.gd`, isteğe bağlı güncelleme denetimi için) ile
  ayar ve görüntü uygulayıcıları (`gdscript/demo/settings_applier.gd`, `image_settings_applier.gd`) tarafından
  kullanılır. Eklentinin `UiRoot` düğümü, güncelleme denetleyicisi, diğer yeniden kullanılabilir eklentiler ve tek
  başına oynanabilir kahraman bu olmadan çalışır (bkz. [Ayarlar](settings.md)).
- `ShaderIncludes` → `res://shared/world/shaders/shader_includes.gd` (küresel `class_name` yok): arka planda seviye
  yüklemenin Godot 4.7'deki iş parçacıklı içerme yükleyici sızıntısını tetiklememesi için dünya gölgelendirici içerme
  dosyalarını başlangıçta yüklü tutar (bkz. [Bilinen sorunlar](known-issues.md#proje-dosyaları)). Kodda hiçbir yer buna
  başvurmaz; arka plan seviyeleri kullanan özel projeler kendi `.gdshaderinc` dosyalarını aynı biçimde önceden
  yükleyebilir.

## Diğer proje ayarları

**Project → Project Settings → General** (Proje → Proje Ayarları → Genel) altında yapılandırılır
(`physics/common/physics_interpolation` seçeneğini görmek için pencerenin sağ üst köşesindeki **Advanced Settings**
(Gelişmiş Ayarlar) anahtarını açın):

| Ayar | Değer | Notlar |
|---|---|---|
| `application/run/main_scene` | `res://gdscript/boot.tscn` | Demo başlatıcı: tek oyunculuyu yerel oturum üzerinden çalıştırır; ağ eklentisi yoksa `res://gdscript/main.tscn` sahnesine geçer |
| `physics/3d/physics_engine` | `Jolt Physics` | Godot'a yerleşiktir. Godot 4.7.2 ve 4.8 üzerinde Jolt ile yapılan tüm testler, `CameraArm` testleri de dahil olmak üzere, başarıyla tamamlandı. |
| `physics/common/physics_interpolation` | `true` (**Advanced Settings** (Gelişmiş Ayarlar)) | Fizik gövdelerini ekran FPS'inde fizik adımları (physics ticks) arasında yumuşatır; çalışma zamanında **Ayarlar (F10) → Görüntü** (Display) üzerinden açılıp kapatılır |
| `navigation/3d/default_cell_height` | `0.025` | Basamaklar için her `NavigationMesh` kaynağının **Cells → Cell Height** değeriyle eşleşmelidir; bkz. [Dünya ve navigasyon](systems/world-and-navigation.md) |
| `display/window/stretch/mode` | `canvas_items` | Arayüz ölçeği 3B görünüm alanını ölçeklemeden `content_scale_factor` aracılığıyla 2B'yi ayarlar |
| `display/window/stretch/aspect` | `expand` | Her pencere en-boy oranını destekler |
| `gui/theme/custom` | `res://shared/ui/ui_theme.tres` | Demo pencereleri ve HUD bileşenleri için tema |
| `internationalization/locale/translations` | `res://l10n/ui/*.po` | Arayüz çevirileri; bkz. [Arayüz](systems/ui.md) |
| `rendering/rendering_device/driver.windows` | `d3d12` | Windows'ta Direct3D 12 arka ucu |
| `rendering/lights_and_shadows/directional_shadow/soft_shadow_filter_quality` | `5` (`Ultra`) | Yumuşak gölgeler; `shared/world/levels/world/world.tscn` içindeki güneş ayrıca `shadow_blur = 1.25` ve 70 m mesafe kullanır |
| `rendering/anti_aliasing/quality/msaa_3d` | `2` (`4×`) | Çoklu örneklemeli kenar yumuşatma |

Fizik varsayılan olarak saniyede 60 adımda çalışır (`physics/common/physics_ticks_per_second`).

## Kayıtlı veriler

Demo ayarları projenin kullanıcı veri klasöründeki `user://settings.cfg` dosyasına kaydedilir (editörden **Project →
Open User Data Folder** (Proje → Kullanıcı Veri Klasörünü Aç) ile açabilirsiniz). Varsayılanlara sıfırlamak için
dosyayı silin veya **Ayarlar (F10)** penceresinde **Tümünü sıfırla** düğmesine tıklayın.

---

*Bu sayfa Iso & Orbit 2.0.1 sürümüne karşılık gelir.*
