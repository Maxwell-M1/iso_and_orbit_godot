<!-- translation of docs/en/configurations.md @ 0a81aa8112c7 -->
# Oynanabilir kahramanı yapılandırma

[← Belge dizini](index.md)

> Bu, [İngilizce orijinalin](../en/configurations.md) çevirisidir; fark varsa İngilizce sürüm doğrudur.

[Demonun kahramanını aktarma](integration.md#demonun-kahramanını-projenize-aktarma) adımlarını tamamladıktan sonra
`gdscript/player/playable_hero.tscn` ile başlayın. Aşağıdaki üç ön ayar, sağlanan kapsül boyutlarını,
`LocomotionSettings` kaynağını ve kamera çarpışma maskelerini korurken oyuncunun kahramanı nasıl yönlendirdiğini ve
kamerayı nasıl kontrol ettiğini değiştirir.

| Kurulum | En uygun kullanım | Temel ödünleşim |
|---|---|---|
| [Varsayılan: elle yörünge döndürme](#varsayılan-elle-yörünge-döndürme) | Hem Sol tuşla tıklama yol bulması hem de doğrudan Sol tuşu basılı tutma yönlendirmesiyle sabit kadraj | Oyuncu kamerayı Sağ tuşla elle döndürür |
| [Yol kılavuzlu fare hareketi](#yol-kılavuzlu-fare-hareketi) | Sol tuşu basılı tutarken fırınlanmış engellerin etrafından dolaşma | Rampalar ve çıkıntılar yakınında yollar rotalar arasında sıçrayabilir |
| [Kamera takibiyle keşif](#kamera-takibiyle-keşif) | Kameranın koşunun arkasına yumuşakça geçmesi gereken uzun yolculuklar | Hareket yönü değiştikçe kamera otomatik olarak döner |

## Bir ayar nerede değiştirilir

Değerler üç katmandan gelir — hangisini düzenlediğinizi doğrulayın:

| Kaynak | Ne zaman uygulanır | Örnek |
|---|---|---|
| Betik varsayılanları | Sahne geçersiz kılması olmayan yeni oluşturulmuş bir düğüm | `PointClickMoveInput.keys_with_camera` varsayılan olarak `SIDESTEP` değerindedir |
| Kayıtlı sahne veya `.tres` kaynağı | Bir `playable_hero.tscn` / `player_locomotion.tres` örneği | `playable_hero.tscn`, `TURN` ve `follow_time = 1.1 s` ayarlar |
| Demo ayarları (`SettingsApplier`) | Demoda başlangıçta ve oyun içi **Ayarlar (F10)** değişikliklerinde | Sahnede kapalı olsa bile `user://settings.cfg` kamera takibini etkinleştirebilir |

Demoda ön ayarları karşılaştırmadan önce **Ayarlar (F10) → Tümünü sıfırla** düğmesine tıklayın. Menü değişiklikleri
`user://settings.cfg` dosyasında saklanır; **Scene → Remote** (Sahne → Uzak) altında yapılan canlı değişiklikler
geçicidir. Tek başına bir kahraman için kopyaladığınız sahneyi düzenleyin veya her çeşitleme için miras alınmış bir
sahne oluşturun (iç içe düğümleri düzenlerken **Scene** (Sahne) panelinde örneğe sağ tıklayıp **Editable Children**
(Düzenlenebilir Alt-ögeler) seçeneğini etkinleştirin). Kayıtlı demo ayarlarının sahne özelliklerini geçersiz kılmasını
istemiyorsanız `SettingsApplier` düğümünü dahil etmeyin.

Aşağıdaki düğüm yolları `PlayableHero` köküne göredir:

| Ayarlanacak bölüm | Düğüm veya kaynak |
|---|---|
| Sol tuşla tıklama/basılı tutma, Sağ tuş + WASD, imleç | `PlayerInput` (`PointClickMoveInput`) |
| Hızlı koşu (sprint) tuş modu ve zıplama girdisi | `PlayerActionInput` (`CharacterActionInput`) |
| Hız, ivmelenme, frenleme, dönüş hızı | `Character/NavigationMover` → `settings` (`player_locomotion.tres`) |
| Hareket yönlendiricisinden karaktere köprü | `Character/Drive` (`NavigationMoverDrive`, `mover = Character/NavigationMover`) |
| Zıplama, yerçekimi, basamaklar, dayanıklılık kullanımı | `Character` (`GroundCharacter`) |
| Kenar koruması / dayanıklılık yenilenmesi | `Character/LedgeGuard` / `Character/Stamina` |
| Sağ tuşla yörünge dönüşü, takip, dikey kamera açısı (pitch) ve yakınlaştırma | `CameraRig` (`OrbitCameraRig`) |
| Kamera çarpışması, yaklaşma ve saydamlaşma | `CameraRig/CameraArm` (`CameraArm`) |
| Görsel süzülme modu | `Character/Visual/Hover` (`CharacterHover`) |

`OrbitCameraRig` açı özellikleri ve `LocomotionSettings.turn_speed` **Inspector** (Denetleyici) panelinde **derece**
olarak görünür, ancak GDScript **radyan** atar (`deg_to_rad(30.0)`). `Camera3D.fov` hem Denetleyici'de hem de kodda
derece kullanır. Aşağı bakan dikey kamera açısı (pitch) kodda negatiftir; buna karşılık **Ayarlar (F10) → Kamera → Aşağı
eğim** pozitif derece, **Yükseklik** ise %0–100 gösterir (`55%`, metre değil `follow_zoom_level = 0.55` değerine
eşlenir).

## Varsayılan: elle yörünge döndürme

Değiştirilmemiş `playable_hero.tscn` ile **Tümünü sıfırla** sonrasındaki demo durumuna karşılık gelir. Sol tuşla tıklama
engellerin etrafından yol bulur, Sol tuşu basılı tutma doğrudan yönlendirir ve Sağ tuş + WASD kameraya göre hareket
eder. Kamera otomatik dönmeden gövdenin konumunu izler.

| Parça | Temel değerler |
|---|---|
| `LocomotionSettings` | `max_speed = 5.5`, `sprint_speed_multiplier = 1.5`, `acceleration_time = 0.18`, `stop_time = 0.22`, `turn_speed = 720°/s` |
| `GroundCharacter` | `jump_height = 1.0`, `gravity_scale = 3.0`, `max_step_height = 0.3`, `sprint_tires = true`, `sprint_duration = 5.0` |
| `PointClickMoveInput` | `hold_mode = STEER`, `hold_delay = 0.2`, iki tuş modu da `TURN`, `look_around_while_held = true`, `keep_aim_on_camera_turn = true` |
| `OrbitCameraRig` | `follow_movement = false`, `follow_pitch = false`, `follow_zoom = false`, `mouse_pitch = false`, `height_follow_time = 0.15 s` |
| Başlangıç kadrajı | `start_yaw = 45°`, `start_zoom = 0.55`, `Camera3D.fov = 45°` |
| `CameraArm` | `keep_out_of_geometry = true`, `pull_in_on_occlusion = false`, `collision_mask` = katman 1 ve 3 |

`LedgeGuard.enabled = true` ve `CameraArm.fade_target = Character/Visual` ayarlarını koruyun. `OccludedSilhouette`
kahramanı duvarların arkasından çizerken `CameraArm` kamerayı geometrinin dışında tutar — ikisi ayrı görevler görür.

**Doğrulama:** Etrafından dolaşılabilir bir duvarın arkasına Sol tuşla tıklayın, duvarın içine doğru Sol tuşu basılı
tutun, ardından Sol tuşu basılı tutarken etrafa bakmak için Sağ tuşu basılı tutun. Tıklama duvarın etrafından yol
bulmalı, basılı tutma çarpışma boyunca kaymalı veya durmalı ve etrafa bakmak rotayı korumalıdır. Hareket değerlerini
değiştirmeden önce 0,2 m'lik bir basamağı ve Space (Boşluk) zıplamasını test edin.

## Yol kılavuzlu fare hareketi

Varsayılan ön ayarla başlayın ve `PlayerInput` üzerinde şu özellikleri güncelleyin:

| Özellik | Değer | Etki |
|---|---|---|
| `hold_mode` | `FOLLOW_POINT` | Sol tuşu basılı tutmak doğrudan yönlendirmek yerine navigasyon hedefini günceller |
| `stop_on_release` | `true` | Sol tuşu bırakmak yolu bitirmek yerine olduğu yerde frenler |
| `keys_with_camera` | `OFF` | Sağ tuş + WASD kombinasyonunu kapatır |
| `keys_with_camera_steer` | `OFF` | Sol tuş + Sağ tuş sırasında A / D çapraz yönlendirmesini kapatır |

Kamera açısının elle kalması için üç kamera takibi anahtarını da kapalı bırakın. `LocomotionSettings` değişikliği
gerekmez.

Kısa Sol tuşla tıklamalar yine de tıklanan noktaya kadar koşmayı tamamlar. `stop_on_release` **yalnızca basılı
tutmalar** için geçerlidir ve **Inspector** (Denetleyici) panelinden veya koddan ayarlanır (demo ayarlar menüsünde
yoktur). İki tuş modunu da `OFF` yapmak, Sol tuş + Sağ tuş kamera yönlü koşusunu devre dışı **bırakmaz** (yol bulma
olmadan düz ilerlemeyi sürdürür).

Seviyelerinizde boşluksuz fırınlanmış örgüler ve belirsizliği olmayan zemin ışınları varsa bu ön ayarı seçin. Rampalar
veya üst üste binen platformlar yakınında ışınlar yükseklik değiştirip rotaları yeniden kurabilir — orada doğrudan elle
kontrol istiyorsanız `STEER` modunu yeğleyin. Boş bir yolun düz harekete düştüğünü unutmayın; kahraman duvara yürüyorsa
fırınlanmış örgüyü inceleyin.

**Doğrulama:** Bir duvarın uzak tarafında Sol tuşu basılı tutun, imleci ulaşılabilir başka bir noktaya kaydırın ve yarı
yolda bırakın: kahraman duvarın etrafından dolaşmalı, hedefi yenilemeli ve bırakıldığında frenlemelidir. Ardından kısa
bir Sol tuşla tıklama yapın ve işaretçiye kadar koştuğunu doğrulayın.

## Kamera takibiyle keşif

Varsayılan `STEER` ve `TURN` girdi ayarlarıyla başlayın ve `CameraRig` üzerinde şu özellikleri etkinleştirin:

| Özellik | Değer | Neden |
|---|---|---|
| `follow_movement` | `true` | Sol tuşla tıklama ve imleç yönlendirmeli koşuların arkasına yatay açıyı yumuşakça hizalar |
| `follow_time` | `1.1 s` | Kahraman sahnesi için ayarlanmış oturma süresi |
| `follow_toward_camera_angle` | `30°` | Neredeyse doğrudan kameraya doğru koşuları yok sayar |
| `sharp_turn_speed` | `360°/s` | `LocomotionSettings.turn_speed` (720°/sn) değerinin yarısı; ani tersine dönüşleri süzer |
| `follow_wait_after_rotate` | `true` | Kahraman durana veya yeni bir hareket komutu alana kadar elle döndürülen görünümü korur |
| `follow_pitch` / `follow_pitch_angle` / `follow_pitch_time` | `true` / `−22°` / `1.1 s` | Koşarken pitch açısını ileriye bakan bir açıya indirir |
| `follow_zoom` / `follow_zoom_level` / `follow_zoom_time` | `true` / `0.55` / `1.5 s` | Koşarken varsayılan yakınlaştırmaya yumuşakça döner |

Yatay açı, pitch ve yakınlaştırma takibi birbirinden bağımsızdır: fare tekerleği yakınlaştırmasının kalıcı olması için
`follow_zoom` kapalı, fare tekerleğinin pitch açısını tek başına kontrol etmesi için `follow_pitch` kapalı
bırakılabilir.

Demoda **Ayarlar (F10) → Kamera** altında **Kamerayı koşu yönüne çevir**, **Koşarken kamera eğimini hizala** ve
**Koşarken kamera yüksekliğini hizala** seçeneklerini etkinleştirin (varsayılan hedefleri tabloyla eşleşir).

Elle Sağ tuş dönüşü her zaman takibi geçersiz kılar ve Sağ tuş basılı olduğu için Sağ tuş + WASD koşuları hiçbir zaman
takip edilmez. Dönüş sonrası beklemenin yeni Sol tuş komutlarında bitmesi ve kamera dönüşünün imleç yönlendirmesini
bükmemesi için `PlayerInput.run_requested` → `CameraRig.end_follow_wait` bağlantısını ve
`PlayerInput.keep_aim_on_camera_turn = true` ayarını koruyun.

**Doğrulama:** Ekran boyunca koşun, 90° dönün, ardından doğrudan kameraya doğru tersine dönün: 90° dönüş kamerayı
arkanıza yumuşakça getirmeli, tersine dönüş ise kamerayı savurmamalıdır. Koşarken Sağ tuşla kamerayı elle döndürüp
bırakın: seçtiğiniz görünüm durana veya yeni bir Sol tuş komutu verene kadar kalmalıdır. `CameraArm` davranışını
doğrulamak için bir duvarın yanında yineleyin.

Tek başına bir kahraman için kod karşılığı (oyun sahnenizin `_ready()` işlevinde çalıştırın):

```gdscript
extends Node3D

@onready var hero: PlayableHero = $Hero


func _ready() -> void:
    hero.place_at($Spawn, false)
    var rig := hero.camera_rig
    rig.follow_movement = true
    rig.follow_time = 1.1
    rig.follow_toward_camera_angle = deg_to_rad(30.0)
    rig.sharp_turn_speed = deg_to_rad(360.0)
    rig.follow_wait_after_rotate = true
    rig.follow_pitch = true
    rig.follow_pitch_angle = deg_to_rad(-22.0)
    rig.follow_pitch_time = 1.1
    rig.follow_zoom = true
    rig.follow_zoom_level = 0.55
    rig.follow_zoom_time = 1.5
```

Tam demoda kayıtlı ayarların eşzamanlı kalması için tercihleri bunun yerine **Ayarlar (F10)** veya
`Settings.set_value()` üzerinden değiştirin.

## İsteğe bağlı: süzülen kahraman

Yukarıdaki tüm ön ayarlar süzülme ile birleştirilebilir: **Inspector** (Denetleyici) panelinde
`Character/Visual/Hover.enabled = true` yapın veya demoda **Ayarlar (F10) → Karakter → Yerden yüksekte süzül**
seçeneğini açın. `height = 0.35 m`, `glide_time = 0.3 s` ve `player_floating_fall.tres` (`gravity_scale = 0.5`,
`max_speed = 2 m/s`) değerlerini koruyun.

Süzülme yalnızca görsel modeli hareket ettirir — çarpışma gövdesi hâlâ basamakları çıkar, düşüşlerden iner ve
`LedgeGuard` kısıtlarına uyar. Zıplamalar aynı tepe noktasına ulaşır ve 2 m/sn hızla (`landing_min_speed = 2.5 m/s`
altında) yumuşakça iner; ayak ve iniş sesleri bastırılır. Yükselen model kapsülün üstüne çıktığı için tavan boşluğunu
denetleyin. Ayrıntılar: [Karakterler](systems/characters.md) ve [Hareket](systems/locomotion.md).

## Kurulumu bozmadan ince ayar yapma

- **Karaktere özel düzenlemelerden önce paylaşılan kaynakları benzersiz yapın:** Tek bir karakteri düzenlemeden önce
  **Inspector** (Denetleyici) panelinde `NavigationMover.settings` üzerinde **Make Unique** (Benzersiz Yap) seçeneğine
  tıklayın ve yeni bir `.tres` yoluna kaydedin; paylaşılan bir kaynağı düzenlemek onu kullanan her hareket
  yönlendiricisini etkilerken `mover.settings` kaynağını değiştirmek yalnızca o yönlendiriciyi anında etkiler.
- **Hızlı koşu durma mesafesini hesaba katın:** `acceleration_time` ve `stop_time` temel hızda geçerlidir. Hızlı koşu
  aynı frenleme oranını koruduğu için 1,5× hızlı koşuda durmak 1,5× daha uzun sürer (5,5 m/sn hızda ~0,22 sn ve ~0,61 m
  yerine 8,25 m/sn hızda ~0,33 sn ve ~1,36 m).
- **`sharp_turn_speed` değerini `turn_speed` ile eşli tutun:** Dönüş hızını her değiştirdiğinizde
  `OrbitCameraRig.sharp_turn_speed` değerini `LocomotionSettings.turn_speed` değerinin yarısı veya altında tutun.
- **Gövdeyi, kenar korumasını ve navigasyonu hizalı tutun:** Kapsülü yeniden boyutlandırmak veya `max_step_height` /
  `floor_max_angle` değiştirmek, `LedgeGuard.max_drop` ve `NavigationMesh` **Agents** özelliklerini gözden geçirip
  yeniden fırınlamayı gerektirir.
- **Her seferinde tek bir değişkeni değiştirin:** Yönlendirme, çarpışma, girdi ve kamera sorunlarını ayırmak için
  **Ayarlar (F10) → Arayüz → Karakter yol çizgisi** ve **Karakter durumu ve olaylar** seçeneklerini (editörde ayrıca
  **Debug → Visible Navigation** (Hata Ayıklama → Görünür Gezinti)) kullanın.

Tam başvurular: [Girdi](systems/input.md), [Hareket](systems/locomotion.md) ve [Kamera](systems/camera.md).

---

*Bu sayfa Iso & Orbit 2.0.0 sürümüne karşılık gelir.*
