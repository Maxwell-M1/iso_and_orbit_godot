<!-- translation of docs/en/settings.md @ 78aa0addca1f -->
# Ayarlar

[← Belge dizini](index.md)

> Bu, [İngilizce orijinalin](../en/settings.md) çevirisidir; fark varsa İngilizce sürüm doğrudur.

**Ayarlar** penceresini açmak için F10 tuşuna basın (tek oyunculu oyunları ve boş oyun kurucuları duraklatır); kapatmak
için Esc veya F10 tuşuna basın. Değişiklikler anında uygulanır (fareyle sürüklenen **Arayüz ölçeği** bırakılınca
uygulanır) ve kapatılırken ile çıkışta `user://settings.cfg` dosyasına kaydedilir. Varsayılanlara dönmek için **Tümünü
sıfırla** düğmesine tıklayın. Aynı oturum içinde pencere son etkin sekmede yeniden açılır ve her sayfanın kaydırma
konumunu geri yükler.

Varsayılan değerler `gdscript/settings/game_settings.gd` içindeki `DEFAULTS` sözlüğünde tanımlanır ve
`gdscript/demo/settings_applier.gd` oynanış anahtarlarını demo düğüm özelliklerine eşler (bağımsız bileşenlerdeki betik
varsayılanları farklı olabilir, aşağıda belirtilmiştir). Kayıtlı geçersiz kılma olmadığında ve **Tümünü sıfırla**
tıklandığında sahnede yazılmış özellik değerleri varsayılan görevi görür. Motor ve işleme ayarları uygulanmaya devam
ederken sahnede düzenlenen kahraman özelliklerini korumak için `SettingsApplier.use_saved_settings` özelliğini `false`
yapın; seviye aydınlatması ayrı bir `DemoImageSettings.use_saved_settings` bayrağı kullanır. Uygulama ayrıntıları için
bkz. [Arayüz: Ayarlar](systems/ui.md#ayarlar).

Demo menüsü olmadan tek başına bir kahraman için **Inspector** (Denetleyici) özelliklerini doğrudan düzenlemek üzere
[Yapılandırmalar](configurations.md) sayfasını kullanın. Aşağıdaki etiketler varsayılan atamaları gösterir; çalışan menü
**Input Map** (Girdi Haritası) içindeki güncel tuşları yerine koyar.

## Kontroller

| Ayar | Anahtar | Varsayılan | Uygulandığı yer |
|---|---|---|---|
| **Basılı Sol tuş**: Doğrudan imlece / Yol boyunca noktaya | `gameplay/hold_mode` | Doğrudan imlece | `PointClickMoveInput.hold_mode` |
| **Sağ tuş + WASD**: Kapalı / Yana adım / Dönüş | `gameplay/camera_keys_mode` | Dönüş | `PointClickMoveInput.keys_with_camera` (betik varsayılanı: `SIDESTEP`); Kapalı, kontrol ipuçlarındaki satırını da gizler |
| **Sol tuş + Sağ tuş + A/D**: Kapalı / Yana adım / Çapraz | `gameplay/camera_steer_keys_mode` | Çapraz | `PointClickMoveInput.keys_with_camera_steer` (betik varsayılanı: `SIDESTEP`); Kapalı, kontrol ipuçlarındaki satırını da gizler |
| **Geri yürürken (S) yavaşlama** %0…80 (yalnızca Yana adım) | `gameplay/backward_slowdown` | %30 | `LocomotionSettings.backward_speed_multiplier = 1 − value / 100` |
| **Basılı Sol tuş ile koşarken imleci gizle** | `gameplay/hide_cursor_on_hold` | Açık | `PointClickMoveInput.hide_cursor_while_held` |
| **Sol tuş ile koşarken Sağ tuş yalnızca kamerayı döndürür** | `gameplay/look_around` | Açık | `PointClickMoveInput.look_around_while_held`; Kapalı, kontrol ipuçlarındaki satırını da gizler |
| **Etkileşim**: Fare ve tuş / Yalnızca fare / Yalnızca tuş | `gameplay/interaction_mode` | Fare ve tuş | `InteractablePointer.enabled`, `ClickToInteract.enabled` ve `ActionPrompt.enabled` |
| **E için yakındaki nesneyi vurgula** | `gameplay/highlight_nearby` | Açık | `Main.set_highlight_nearby()` (**Etkileşim** **Yalnızca fare** iken kilitlidir) |

## Kamera

| Ayar | Anahtar | Varsayılan | Uygulandığı yer |
|---|---|---|---|
| **Kamera profili**: Standart / Kahramana daha yakın / Uzak görüş / Yumuşak eğim | `camera/framing` | Standart | `OrbitCameraRig.framing`: `gdscript/player/framing/` klasöründeki profil (Standart onu temizler; düzeneğin kendi dikey açı (pitch) ve mesafe ayarları geçerli kalır) |
| **Kamerayı kaydırma** | `camera/pan` | Açık | `OrbitCameraRig.pan_enabled` |
| **Kahramana dönüş** (Kahraman hareket edince / Bırakınca) | `camera/pan_return` | Kahraman hareket edince | `OrbitCameraRig.pan_return` |
| **Kamera kaydırma hızı** (%10–%300) | `camera/pan_speed` | %100 | `OrbitCameraRig.pan_speed` |
| **Kamera kaydırma yönünü tersine çevir** | `camera/pan_inverted` | Kapalı | `OrbitCameraRig.pan_inverted` |
| **Sol tuş basılı tutulsun** | `camera/pan_require_button` | Kapalı | `OrbitCameraRig.pan_require_button` |
| **Sağ tuş kamerayı yukarı ve aşağı eğer** | `camera/mouse_pitch` | Kapalı | `OrbitCameraRig.mouse_pitch` |
| **Kamerayı koşu yönüne çevir** | `camera/follow` | Kapalı | `OrbitCameraRig.follow_movement` |
| **Dönme süresi** 0…10 sn (0'da "anında") | `camera/follow_time` | 1,1 sn | `OrbitCameraRig.follow_time` (betik varsayılanı: 1,5 sn) |
| **Kameraya doğru koşu hariç** | `camera/follow_except_toward` | Açık | `OrbitCameraRig.follow_toward_camera_angle` (Kapalı `0` ayarlar ve kameraya doğru koşularda da yatay takibe izin verir) |
| **Açı** 5…60° | `camera/follow_except_toward_angle` | 30° | İstisna açıkken `OrbitCameraRig.follow_toward_camera_angle = value` |
| **Koşarken kamera eğimini hizala** | `camera/align_pitch` | Kapalı | `OrbitCameraRig.follow_pitch` |
| **Aşağı eğim** 8…80° | `camera/align_pitch_angle` | 22° | `OrbitCameraRig.follow_pitch_angle = -deg_to_rad(value)` (betik varsayılanı: −40°) |
| **Eğim hizalama süresi** 0…10 sn (0'da "anında") | `camera/align_pitch_time` | 1,1 sn | `OrbitCameraRig.follow_pitch_time` (betik varsayılanı: 1,5 sn) |
| **Koşarken kamera yüksekliğini hizala** | `camera/align_height` | Kapalı | `OrbitCameraRig.follow_zoom` |
| **Yükseklik** %0…100 | `camera/align_height_level` | %55 | `OrbitCameraRig.follow_zoom_level = value / 100` (%0 en yakın/alçak, %100 en uzak/yüksek) |
| **Yükseklik hizalama süresi** 0…10 sn (0'da "anında") | `camera/align_height_time` | 1,5 sn | `OrbitCameraRig.follow_zoom_time` |
| **Kamera dönerken imleç hedefini korur** | `camera/keep_aim` | Açık | `PointClickMoveInput.keep_aim_on_camera_turn` |
| **Kamera arkasındaki engellerde durur** | `camera/keep_out_of_geometry` | Açık | `CameraArm.keep_out_of_geometry` |
| **Karakter gizlenince yaklaş** | `camera/pull_in_on_occlusion` | Kapalı | `CameraArm.pull_in_on_occlusion` |

**Kamerayı kaydırma** seçeneğini kapattığınızda kamera hemen kahramana döner. Diğer kaydırma ayarları saklanır.
Seçeneği yeniden açtığınızda bu ayarlara tekrar erişebilirsiniz. Ayrıntılar için [Kamerayı
kaydırma](systems/camera.md#kamerayı-kaydırma) bölümüne bakın.

**Kamera profili**, `gdscript/player/framing/` klasöründeki her [kadraj profilini](systems/camera.md#kadraj-profilleri)
kaynak adıyla (kaynak adı yoksa dosya adıyla) listeler; böylece oraya eklenen bir `.tres` dosyası listede görünür. Ayar
dosya adını saklar; kayıtlı profil artık yoksa ayar varsayılana döner. Varsayılan değer Standart'tır; kahraman
sahnesinde `CameraRig.framing` alanına o klasörden bir profil atanmışsa varsayılan bu profildir.

## Karakter

| Ayar | Anahtar | Varsayılan | Uygulandığı yer |
|---|---|---|---|
| **Kahraman görünümü**: 1–10 | `character/look` | 8 · Ölü Çağıran | `CharacterAppearance.set_look()` |
| **Yerden yüksekte süzül** | `character/hover` | Kapalı | `Hero/Character/Visual/Hover` üzerindeki `CharacterHover.enabled` (betik varsayılanı: `true`; `player.tscn` içinde kapalı); süzülme ayak seslerini bastırır ve `player_floating_fall.tres` dosyasını uygular |
| **Kenarlardan düşmeyi önle** | `gameplay/ledge_guard` | Açık | `LedgeGuard.enabled` |
| **Zıplama (Space (Boşluk))** | `character/jump` | Açık | `GroundCharacter.can_jump`; Kapalı, kontrol ipuçlarındaki satırını da gizler |
| **Zıplama yüksekliği** 0,5…1,5 m | `character/jump_height` | 1,0 m | `GroundCharacter.jump_height` |
| **Depar (Shift)** | `character/sprint` | Açık | `GroundCharacter.can_sprint`; Kapalı, kontrol ipuçlarındaki satırını da gizler |
| **Shift**: Basılı tut / Bas: açık, tekrar: kapalı | `character/sprint_mode` | Basılı tut | `CharacterActionInput.sprint_mode` |
| **Hız artışı** +%10…+%100 | `character/sprint_bonus` | +%50 | `LocomotionSettings.sprint_speed_multiplier = 1 + value / 100` |
| **Depar yorgunluğu** | `character/fatigue` | Açık | `GroundCharacter.sprint_tires` |
| **Dayanıklılık süresi** 3…10 sn | `character/sprint_duration` | 5,0 sn | `GroundCharacter.sprint_duration` |

**Kenarlardan düşmeyi önle** seçeneği **Karakter** sekmesinde görünse de tercihini `gameplay/ledge_guard` anahtarı
altında saklar.

## Arayüz

| Ayar | Anahtar | Varsayılan | Uygulandığı yer |
|---|---|---|---|
| **Dil** (kurulu arayüz çevirileri) | `interface/language` | English | `TranslationServer.set_locale()` |
| **Arayüz ölçeği** %50…100 | `interface/ui_scale` | %75 | Kök pencere `content_scale_factor` |
| **İmleç ölçeği** %50…200 | `interface/cursor_scale` | %100 | `CursorController.cursor_scale = value / 100` (%100 her stilin `CursorStyle.base_size` değerini kullanır, varsayılan 48 px) |
| **FPS sayacı** | `interface/fps_counter` | Açık | `DebugPanels/Dock/FpsCounter` görünürlüğü |
| **Kontrol ipuçları ve hız** | `interface/help` | Açık | `DebugPanels/Dock/Controls` görünürlüğü (`DemoControlsHint.get_hint()` gösteren bir `DebugPanel`) |
| **Karakter yol çizgisi** | `interface/path_line` | Kapalı | `Hero/PathView` görünürlüğü |
| **Karakter durumu ve olaylar** | `interface/character_state` | Kapalı | `DebugPanels/Dock/CharacterState` görünürlüğü (`GroundCharacter.get_debug_facts()` ve `get_debug_log()` gösteren bir `DebugPanel`) |
| **Nesneler: tıklama alanları ve erişim** | `interface/interactables_debug` | Kapalı | `DebugPanels/Dock/InteractablesState` (`InteractablePointer.get_debug_facts()` ve `ClickToInteract.get_debug_facts()` gösteren bir `DebugPanel`) ile kahramanın `InteractableDebugView` düğümünün görünürlüğü |
| **Hata ayıklama panellerinin boyutu**: Çok küçük / Küçük / Normal / Büyük | `interface/debug_panel_size` | Normal | Paylaşılan `default_style.tres` stilinin `DebugPanelStyle.size` değeri: demonun tüm hata ayıklama panelleri (ekranda 14, 15, 19 veya 24 px) |

**Arayüz ölçeği**, 3B görünüm alanına dokunmadan tüm 2B HUD katmanlarını, istemleri, yükleme ekranını ve pencereleri
ölçekler (%100 tasarlanmış boyuttur); hata ayıklama panelleri kendi boyutlarını korur
(**Hata ayıklama panellerinin boyutu**). Kaydırıcıyı fareyle sürüklemek, kaydırıcının imleç altından kaymaması için
fare bırakılınca uygulanır; klavye ve fare tekerleği ayarlamaları anında uygulanır.

Kaydedilen ikinci bir bayrak olan `interface/language_chosen`, ilk açılışta bir arayüz dilinin seçilip seçilmediğini
(veya **Arayüz → Dil** altında elle değiştirilip değiştirilmediğini) kaydeder. **Tümünü sıfırla**, ilk açılış dil
isteminin yeniden görünmemesi için `interface/language_chosen` değerini korurken `interface/language` ayarını
İngilizceye döndürür.

## Görüntü (Display)

| Ayar | Anahtar | Varsayılan | Uygulandığı yer |
|---|---|---|---|
| **Tam ekran** | `display/fullscreen` | Kapalı | `DisplayServer.window_set_mode()` |
| **FPS sınırı**: 24, 30, 60, 120, 240, Sınırsız | `display/max_fps` | Sınırsız | `Engine.max_fps` |
| **Dikey senkronizasyon (V-Sync)** | `display/vsync` | Kapalı | `DisplayServer.window_set_vsync_mode()` |
| **Fizik enterpolasyonu (karakter ve kamera)** | `display/physics_interpolation` | Açık | `SceneTree.physics_interpolation` |
| **Engel arkasında siluet konturu** | `display/silhouette_outline` | Açık | `OccludedSilhouette.outline_enabled` |

Oyun, editörün **Game** (Oyun) sekmesinin içinde gömülü veya kayan penceresinde (**Make Game Workspace Floating on Next
Play** (Sonraki Oynayışta Oyun Çalışma Alanını Serbest Pencere Yap)) çalışırken **Tam ekran** devre dışıdır; çünkü
pencere editöre aittir. Tam ekranı editörden test etmek için **Game** (Oyun) sekmesinin seçenekler menüsünde **Embed
Game on Next Play** (Sonraki Oynayışta Gömülü Oyun) seçeneğini kapatın; böylece oyun bağımsız bir pencerede açılır.

V-Sync etkinken monitörün yenileme hızına eşit veya ondan yüksek FPS sınırları atlanır; böylece motor sınırı V-Sync ile
çakışıp kare hızını yenileme hızının altına düşürmez.

Fizik enterpolasyonu kapatıldığında karakter ve kamera 60 Hz hızında belirgin adımlarla ilerler
(`get_global_transform_interpolated()` son fizik adımının konumunu döndürür). 60 Hz üzerindeki monitörlerde kamera her
karede güncellenirken gövde yalnızca her fizik adımında (physics tick) ilerlediği için bu durum kesik görünür ve
dönüşlerde titreşime yol açar.

## Grafikler

Varsayılanlar projenin başlangıç işleme ayarlarıyla eşleşir. Oyun yarı saydam pencerenin arkasında duraklatılmış hâlde
dururken değişiklikler canlı olarak uygulanır.

| Ayar | Anahtar | Varsayılan | Uygulandığı yer |
|---|---|---|---|
| **Geometri kenar yumuşatma (MSAA)**: Kapalı, 2×, 4×, 8× | `graphics/msaa` | 4× | Kök `Viewport.msaa_3d` |
| **Ekran alanı kenar yumuşatma**: Kapalı, FXAA, SMAA | `graphics/screen_aa` | Kapalı | Kök `Viewport.screen_space_aa` |
| **Zamansal kenar yumuşatma (TAA)** | `graphics/taa` | Kapalı | Kök `Viewport.use_taa` (FSR 2.2 altında kilitlenir) |
| **3B işleme ölçeği** %50…200 | `graphics/render_scale` | %100 | Kök `Viewport.scaling_3d_scale = value / 100` |
| **Çözünürlük ölçekleme**: Çift doğrusal, FSR 1.0, FSR 2.2 | `graphics/upscaler` | Çift doğrusal | Kök `Viewport.scaling_3d_mode` |
| **FSR keskinliği** %0…100 | `graphics/sharpness` | %90 | Kök `Viewport.fsr_sharpness = 2 − value / 50` (Çift doğrusal altında kilitlenir) |
| **Örgü LOD eşiği** 0…8 piksel (0'da "Tam ayrıntı") | `graphics/mesh_lod` | 1 piksel | Kök `Viewport.mesh_lod_threshold` |
| **Güneş gölgelerini etkinleştir** | `graphics/shadows` | Açık | Seviye güneşi `DirectionalLight3D.shadow_enabled` |
| **Gölge haritası çözünürlüğü**: 512…8192 | `graphics/shadow_size` | 4096 | `RenderingServer.directional_shadow_atlas_set_size()` |
| **Gölge filtreleme**: Sert…Ultra | `graphics/shadow_filter` | Ultra | `RenderingServer.directional_soft_shadow_filter_set_quality()` |
| **Gölge mesafesi** 10…150 m | `graphics/shadow_distance` | 70 m | Seviye güneşi `DirectionalLight3D.directional_shadow_max_distance` |
| **Gölge kademelerini harmanla** | `graphics/shadow_blend_splits` | Kapalı | Seviye güneşi `DirectionalLight3D.directional_shadow_blend_splits` |
| **Gölgelerin solmaya başladığı nokta** %0…100 | `graphics/shadow_fade_start` | %80 | Seviye güneşi `DirectionalLight3D.directional_shadow_fade_start = value / 100` |
| **SSAO kalitesi**: Çok düşük…Ultra | `graphics/ssao_quality` | Orta | `RenderingServer.environment_set_ssao_quality()` |
| **SSAO yoğunluğu** 0…4 | `graphics/ssao_intensity` | 2,00 | Seviye `Environment.ssao_intensity` |
| **Ekran alanı yansımaları (SSR)** | `graphics/ssr` | Kapalı | Seviye `Environment.ssr_enabled` |
| **Ekran alanı dolaylı aydınlatması (SSIL)** | `graphics/ssil` | Kapalı | Seviye `Environment.ssil_enabled` |
| **Gradyan bantlaşmasını azalt** | `graphics/debanding` | Kapalı | Kök `Viewport.use_debanding` |
| **Hacimsel sisi etkinleştir** | `graphics/volumetric_fog` | Kapalı | Seviye `Environment.volumetric_fog_enabled` |
| **Hacimsel sis yoğunluğu** 0…0,2 | `graphics/volumetric_fog_density` | 0,050 | Seviye `Environment.volumetric_fog_density` |

FSR 2.2 zamansal kenar yumuşatma içerdiğinden FSR 2.2 seçiliyken **TAA** kilitlenir ve geri dönüldüğünde önceki durumunu
geri yükler. %100 üzerindeki işleme ölçeği Çift doğrusal süper örnekleme kullanır (ölçeği %100 üzerine çıkarmak FSR'ı
Çift doğrusal moduna geçirir; FSR seçmek ise ölçeği %100 ile sınırlar); **FSR keskinliği** yalnızca FSR altında açılır.
Güneş gölgeleri kapalıyken gölge kontrolleri, **Görüntü** (Image) sekmesinde **Ortam gölgelendirmesi (SSAO)** kapalıyken
SSAO kalitesi/yoğunluğu ve hacimsel sis kapalıyken hacimsel sis yoğunluğu kilitlenir. Etkin işleyicinin (Mobile veya
Compatibility) desteklemediği efektler, Forward+ için kayıtlı değerleri koruyarak açıklayıcı bir notla kilitlenir.

**Gölge mesafesi**, kademe bölünme sınırlarını da kaydırır; **Gölge kademelerini harmanla**, ek GPU maliyeti ve biraz
daha az gölge ayrıntısı karşılığında bölünme çizgilerini yumuşatır. **Gölgelerin solmaya başladığı nokta**, en uzak
gölge mesafesine yakın solmayı denetler (%80 menzilin son %20'sinde soldurur, daha düşük değerler solmayı uzatır, %100
ise keskin biçimde keser). Her ikisi de geçişler boyunca etkin seviyenin güneşini izler, yolculukta kayıtlı seçimleri
korur ve sahnede yazılmış seviye değerlerine sıfırlanır.

## Görüntü (Image)

Türkçe arayüzde ikinci **Görüntü** sekmesi olarak görünen bu sayfadaki **Aydınlatma ön ayarı**, **Klasik (1.3.0)** ile
**Güncel** (varsayılan, 2.0.0 aydınlatması) arasında geçiş yapar. **Klasik (1.3.0)**, güneş parlaklığı 1,1 olacak
şekilde 1.3.0 gökyüzünü, ortam ışığını, sisini ve ton eşlemesini geri getirir. Ön ayar değiştirmek o ön ayarın görüntü
ayarlarını geri yükler; ardından elle yapılan değişiklikler yeniden başlatmalar ve seviye geçişleri boyunca
**Grafikler** ayarlarından bağımsız olarak korunur.

Her seviyenin `WorldLighting` kökü (`shared/world/lighting/world_lighting.gd`), kendi `WorldEnvironment` ve `Sun`
düğümlerini belirler. `DemoImageSettings` (`gdscript/demo/image_settings_applier.gd`), paylaşılan `.tres` ön ayarlarına
dokunmamak için kullanıcı ayarlarını uygulamadan önce ortamın (gökyüzü ve renk düzeltmesi dahil) özel bir kopyasını
oluşturur. Sahnede yazılmış aydınlatmayı korumak için `DemoImageSettings.use_saved_settings = false` yapın.

| Ayar | Anahtar | Varsayılan (her iki demo seviyesi) | Uygulandığı yer |
|---|---|---|---|
| **Aydınlatma ön ayarı**: Klasik (1.3.0), Güncel | `image/lighting_preset` | Güncel | Aydınlatma tabanı (`0` = Klasik, `1` = Güncel) |
| **Pozlama** 0,05…3 | `image/exposure` | 0,95 | `Environment.tonemap_exposure` |
| **Kontrast** 0,5…2 | `image/contrast` | 0,99 | `Environment.adjustment_contrast` |
| **Doygunluk** 0…3 | `image/saturation` | 1,35 | `Environment.adjustment_saturation` |
| **Parlama** | `image/glow` | Açık | `Environment.glow_enabled` |
| **Parlama yoğunluğu** 0…1 | `image/glow_intensity` | 0,15 | `Environment.glow_intensity` (Parlama kapalıyken kilitli) |
| **Ortam gölgelendirmesi (SSAO)** | `image/ssao` | Açık | `Environment.ssao_enabled` |
| **Güneş parlaklığı** 0…5 | `image/sun_energy` | 1,50 | Seviye güneşi `DirectionalLight3D.light_energy` |
| **Gölgelerdeki ışık** 0…3 | `image/ambient_energy` | 0,80 | `Environment.ambient_light_energy` |
| **Sisi etkinleştir** | `image/fog` | Açık | `Environment.fog_enabled` |
| **Sis yoğunluğu** 0…0,04 | `image/fog_density` | 0,0040 | `Environment.fog_density` (sis kapalıyken kilitli) |

**Grafikler** ve **Görüntü** (Image) sekmeleri, görsel değişikliklerin doğrudan değerlendirilebilmesi için arka plan
karartmasını gizler. Tablo **Güncel** ön ayarının değerlerini gösterir. **Tümünü sıfırla**, **Güncel** ön ayarını
seçer ve sahnede yazılmış seviye ile proje işleme değerlerini geri getirir. **Kontrast** ve **Doygunluk**,
**Klasik (1.3.0)** üzerinde de çalışır: nötr olmayan değerler onun renk düzeltmesini açar, nötr değerler ise özgün
işlemesini geri getirir. `user://settings.cfg` içinde elle değiştirilen aralık dışı değerler geçerli sınırlara çekilir;
bilinmeyen seçimler ise varsayılanlara döner.

## Ses

| Ayar | Anahtar | Varsayılan | Uygulandığı yer |
|---|---|---|---|
| **Ses düzeyi** %0…100 (0'da "kapalı") | `sound/volume` | %100 | `Master` ses veri yolu düzeyi (`0` veri yolunu susturur) |
| **Ayak sesleri** | `sound/footsteps` | Açık | `CharacterSounds.footsteps_enabled` |
| **Zıplama ve iniş** | `sound/jump` | Açık | `CharacterSounds.jump_enabled` |
| **Depar başlangıcı ve depar** | `sound/sprint` | Kapalı | `CharacterSounds.sprint_enabled` (betik varsayılanı: `true`) |

## Ağ

Yalnızca isteğe bağlı ağ demosu ve `network` eklentisi projede bulunduğunda gösterilir (aksi durumda sekme kendini
otomatik olarak gizler).

| Ayar | Anahtar | Varsayılan | Uygulandığı yer |
|---|---|---|---|
| **Ağ bağlantılarını şifrele (DTLS)** | `network/dtls_enabled` | Kapalı | `DemoNetTls` sunucu ve istemci `ENetTransport` şifrelemesi |

**Ağ bağlantılarını şifrele (DTLS)** seçeneğini açmak, henüz yoksa yerel kendinden imzalı bir sertifika
(`user://net_dtls.key` ve `user://net_dtls.crt`) oluşturur. **Şifrelemeyi kur** / **Sertifikayı yeniden oluştur**
düğmesi sertifikayı isteğe bağlı olarak oluşturur veya yeniler ve dosya ya da izin hatalarını doğrudan sekmede
bildirir. Değişiklikler bir sonraki ağ bağlantısında veya sunucu başlatıldığında geçerli olur.

Kaydedilen ikinci bir bayrak olan `network/dtls_prompted`, başlatıcının ilk çalıştırma şifreleme isteminin yanıtlanıp
yanıtlanmadığını kaydeder; **Tümünü sıfırla** reddedilmiş bir istemin bir daha görünmemesi için `network/dtls_prompted`
değerini korur.

## Güncellemeler

| Ayar | Anahtar | Varsayılan | Uygulandığı yer |
|---|---|---|---|
| **Otomatik denetimi etkinleştir** | `updates/automatic_check` | Kapalı | Başlangıçta ve açıldığında daha yeni kararlı sürüm olup olmadığını denetler |

`application/config/version` değerini gösterir ve **Yeni sürüm denetle** düğmesiyle GitHub Releases ile Godot Asset
Store kaynaklarını sorgulamanızı sağlar. Daha yeni bir kararlı sürüm varsa sekme bunu yayın tarihi, indirme sayfasını
açan bir düğme (Store'da daha yeni bir sürüm varsa Store'un, yoksa GitHub'ın sayfası) ve sekme rozetiyle gösterir.
Hiçbir telemetri gönderilmez ve otomatik denetimler editör içinde çalışmaz.
`UiRoot/UpdateChecker` (`gdscript/updates/update_checker.gd`), devam eden denetimlerin arka planda tamamlanması için
pencere açılıp kapansa da yaşamayı sürdürür.

## Bağımlı ayarlar

Üst seçeneği kapalıyken etkisi olmayan ayarlar otomatik olarak soluklaşır ve kilitlenir: **Yana adım** olmadan geri
yavaşlama, **Yalnızca fare** altında **E için yakındaki nesneyi vurgula**, **Zıplama** olmadan zıplama yüksekliği,
hızlı koşu (sprint) (**Depar**) olmadan alt seçenekleri, **Depar yorgunluğu** olmadan dayanıklılık süresi, anahtarları
olmadan kamera takip süreleri ve dikey açı (pitch)/yükseklik hedefleri ile süzülürken ayak sesleri.

---

*Bu sayfa Iso & Orbit 2.0.0 sürümüne karşılık gelir.*
