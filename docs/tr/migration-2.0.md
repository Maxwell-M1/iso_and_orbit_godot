<!-- translation of docs/en/migration-2.0.md @ a555ea6d26c3 -->
# 1.3.0 sürümünden 2.0.0 sürümüne geçiş

[← Belge dizini](index.md)

> Bu, [İngilizce orijinalin](../en/migration-2.0.md) çevirisidir; fark varsa İngilizce sürüm doğrudur.

Bu kılavuz yayınlanan 1.3.0 kodundan (`d6cacf6`) yükseltmeyi kapsar. İki çatı değişikliği kodda değişiklik gerektirir:
`GroundCharacter` ile `NavigationMover` arasındaki bağlantı (`GroundCharacter` artık bir `CharacterDrive` (hareket
kaynağı) alır ve ayrı bir bağdaştırıcı bunu `NavigationMover` düğümüne bağlar) ve yalnızca `LevelHost.change_level()`
yöntemini geçersiz kılan bir GDScript alt sınıfında, yöntemin yeni dördüncü argümanı (6. adım). Mevcut hareket
varsayılanları ve **Input Map** (Girdi Haritası) eylemleri değişmemiştir.

Aşağıdaki tüm yollar proje köküne (`project.godot` yanına) göredir; Godot içinde `res://` aynı köke karşılık gelir.
Eklenti klasörlerini güncellerken kendi sahnelerinizi ve ayarlanmış `.tres` kaynaklarınızı koruyun, sahne
değişikliklerini Godot editöründe yapın ve başvuruları yeniden atadıktan sonra her sahneyi kaydedin.

## 1. Paket klasörlerini güncelleyin

Tıklayarak hareket eden karakter kurulumu için ilk iki eklenti klasörünü güncelleyin ve yeni bağdaştırıcıyı ekleyin:

```text
addons/iso_orbit/click_to_move/
addons/iso_orbit/ground_character/
addons/iso_orbit/adapter_click_to_move_to_ground_character/
```

Her klasörü — `.gd.uid` dosyaları, kaynaklar, `LICENSE` ve paket kimliğini, türünü, sürümünü ve açık bağımlılıkları
kaydeden `module.json` dahil (her paketin sürümünü orada denetleyin) — bütün olarak kopyalayın. Bağdaştırıcı
birleştirdiği iki paketi de bildirir ve `ground_character` artık `click_to_move` eklentisine bağımlı değildir.

Yalnızca kendi gövde kontrolcünüzle `NavigationMover` kullanıyorsanız tek başına `click_to_move` eklentisini güncelleyin
(mevcut tüm hareket yöntemleri imzalarını korur). Karakteriniz zaten özel yönlendirme kodu kullanıyorsa `click_to_move`
veya bağdaştırıcıyı almadan doğrudan `CharacterDrive` uygulayabilirsiniz (bkz.
[CharacterDrive](systems/locomotion.md#characterdrive-karaktere-ne-yön-verir)).

## 2. Mevcut her GroundCharacter düğümünü bir hareket kaynağı üzerinden bağlayın

`NavigationMover`, gövde konumunu ve navigasyon haritasını okuyabilmek için gövdenin doğrudan alt düğümü olarak kalır.
Aynı gövdenin altına kardeş alt düğüm olarak `Drive` ekleyin:

Önce (1.3.0):

```text
Character (CharacterBody3D, ground_character.gd)
├── CollisionShape3D
├── Visual
└── NavigationMover (Node, navigation_mover.gd)

Character.mover = NavigationMover
```

Sonra (2.0.0):

```text
Character (CharacterBody3D, ground_character.gd)
├── CollisionShape3D
├── Visual
├── NavigationMover (Node, navigation_mover.gd)
└── Drive (Node, navigation_mover_drive.gd)

Drive.mover = NavigationMover
Character.drive = Drive
```

1. Karakteri tanımlayan temel sahneyi açın (onun bir örneğini içeren ilgisiz bir sahneyi değil).
2. **Scene** (Sahne) panelinde `Character` altına `Drive` adlı bir `Node` alt düğümü ekleyin ve
   `addons/iso_orbit/adapter_click_to_move_to_ground_character/navigation_mover_drive.gd` betiğini bağlayın.
3. `Drive` düğümünü seçin ve **Inspector** (Denetleyici) → **Mover** alanına mevcut `NavigationMover` alt düğümünü
   atayın.
4. `Character` düğümünü seçin ve **Inspector** (Denetleyici) → **Drive** alanına `Drive` düğümünü atayın.
5. Sahneyi kaydedin, ardından miras alınmış sahneleri veya örnekleri açıp hâlâ eski `mover` özelliğini atayan yerel
   geçersiz kılmaları temizleyin (mevcut `NavigationMover.settings` kaynaklarını koruyun).
6. **Scene** (Sahne) panelinde `Character` veya `Drive` üzerinde yapılandırma uyarısı olmadığını doğrulayın, ardından
   sahneyi çalıştırıp **Debugger** (Hata Ayıklayıcı) / **Output** (Çıktı) panellerinde eski hareket yönlendiricisi
   hatası olmadığını doğrulayın.

Sağlanan `gdscript/player/player.tscn` ve `gdscript/npc/patrol_actor.tscn` sahneleri bu bağlantıyı zaten içerir;
bunların bağımsız kopyaları veya geçersiz kılmaları yoksa onları güncellemek yeterlidir. Aynı değişikliği kendi karakter
sahnelerinize, NPC'lerinize ve kodla örneklenen karakterlerinize uygulayın.

Eski `GroundCharacter.mover` özelliği yalnızca geçirilmemiş sahneleri algılamak için kalır: hareket yönlendiricisini
bağlamadan bir çalışma zamanı geçiş hatası yayar ve bir editör yapılandırma uyarısı gösterir. Bunun yerine yukarıdaki
hareket kaynağı kurulumunu tamamlayın.

## 3. character.mover üzerinden erişen kodu güncelleyin

Kod navigasyon yöntemlerini çağırdığında veya `LocomotionSettings` düzenlediğinde `NavigationMover` düğümüne doğrudan
başvuru tutun.

Önce:

```gdscript
character.mover.move_to(destination)
character.mover.settings.max_speed = 6.0
var run_speed := character.mover.settings.max_speed
```

Sonra (`NavigationMoverDrive` ile):

```gdscript
var mover := (character.drive as NavigationMoverDrive).mover
mover.move_to(destination)
mover.settings.max_speed = 6.0
var run_speed := character.get_run_speed()
```

`get_run_speed()` hareket kaynağının temel koşu hızını döndürür (hızlı koşu (sprint) çarpanı hariç); gerçek yatay hız
için `character.get_move_speed()` okuyun. Genel durdurma/sıfırlama kodu doğrudan `CharacterDrive` çağırabilir; yollar ve
`LocomotionSettings` ise `NavigationMover` düğümüne aittir.

`PlayableHero` üzerinde dışa aktarılmış `mover` özelliğini kullanın:

```gdscript
hero.mover.move_to(destination)
hero.mover.stop()
```

`gdscript/player/playable_hero.tscn`, `mover` özelliğini `Character/NavigationMover` düğümüne atar; kahraman sahnesinin
özel kopyalarında bu başvuruyu ayarlayın. `PointClickMoveInput`, `PatrolController`, `NavigationPathView` ve
`ClickMarker` doğrudan `NavigationMover` ile çalışmayı, `CharacterActionInput` ise `GroundCharacter` hedeflemeyi
sürdürür.

Hızlı koşu kararlarının sahibi hâlâ `GroundCharacter` düğümüdür: kaldırılan özellik üzerinden `mover` sorgulamak yerine
`character.is_sprinting()` okuyun. Özel hareket kaynakları hızlı koşu güncellemelerini `set_sprinting()` üzerinden alır
ve temel hızı `get_run_speed()` ile bildirir.

## 4. Sahne bağlantılarını ve kopyalanan demo dosyalarını denetleyin

`gdscript/player/playable_hero.tscn` içinde `PlayableHero._ready()` artık üç işaretçi sinyalini kodda bağlar:
`PlayerInput.destination_picked` (`ClickMarker.show_at(point, normal)` halkasının eğimlere hizalanması için
`character.get_ground_surface()` sorgular), `NavigationMover.arrived` ve `NavigationMover.destination_cancelled` (sahne
kayıtları boyunca hareket yönlendiricisi bağlantılarını güvende tutar). Özel kahraman betiğiniz bu işleyicileri zaten
bağlıyorsa her sinyal için yalnızca tek bir bağlantı bırakın. `PlayerInput.hold_started → ClickMarker.fade_out` ve
`PlayerInput.run_requested → CameraRig.end_follow_wait` bağlantıları sahnede kalır.

`NavigationPathView` artık `MeshInstance3D` yerine `Node3D` sınıfından türer ve çizgisini bir iç alt düğümle çizer;
böylece **Inspector** (Denetleyici) yalnızca kendi ayarlarını, **Mover** ve **Color** özelliklerini gösterir. 1.3.0 ile
kaydedilmiş bir yol görünümü hâlâ bir `MeshInstance3D` düğümüdür ve iki uyarı gösterir: örgü (mesh) eksiktir ve
`Node3D` türü istenmektedir. **Scene** (Sahne) panelinde düğüme sağ tıklayın, **Change Type...** (Türü Değiştir...)
komutunu seçin ve `Node3D` türünü belirleyin; betik, **Mover**, **Color** ve düğüme yapılan başvurular korunur. Demonun
`playable_hero.tscn` sahnesi zaten dönüştürülmüştür.

Demonun yolculuk istemi `ActionPrompt` olarak genelleştirildi:

| 1.3.0 demosu | 2.0.0 demosu |
|---|---|
| `gdscript/ui/travel_prompt.gd`, `.tscn` | `gdscript/ui/action_prompt.gd`, `.tscn` |
| `TravelPrompt` | `ActionPrompt` |
| `Main.travel_prompt`, `Hud/TravelPrompt` | `Main.action_prompt`, `Hud/ActionPrompt` |
| `show_for(portal)` | `show_for(source, text, arguments)`; bir portal için: `show_for(portal, "Teleport to %s", [portal.title])` |
| İstem üzerinde dışa aktarılmış `text_format` | Biçim yer tutucuları `arguments` içinde olmak üzere `show_for()` yöntemine `text` olarak aktarılır |
| `get_portal() -> LevelPortal` | `get_offer() -> Node` (yalnızca portal kullanan çağırıcılar `get_offer() as LevelPortal` çevrimi yapabilir) |
| `confirmed(portal)` | `confirmed(source)`; oyun kabuğu portal yolculuğunu veya `Interactable` etkileşimini yönlendirir |

Yeniden adlandırma boyunca betik UID'si korundu. Kopyalanan sahne yollarını, sınıf adlarını, dışa aktarılmış başvuruları
ve çağrı noktalarını birlikte güncelleyin (kendi istemini kullanan oyunlarda değişiklik gerekmez). Demo kol, mangal ve
yelkenli betiklerini `gdscript/things/` içinde tutar; kol ve mangal prefabrikleri `shared/world/levels/world/brazier/`
içindedir.

`application/run/main_scene` artık `gdscript/boot.tscn` sahnesidir; ağ eklentisi mevcutsa tek oyunculuyu yerel bir
oturum üzerinden başlatır, aksi hâlde `gdscript/main.tscn` sahnesine geçer. `main.tscn` üzerine kurulu projeler kendi
ana sahnelerini korur.

`PlayableHero.teleport()` aynı parametre sırasını ve varsayılanlarını korur (ilk parametre `place` olarak yeniden
adlandırıldı); böylece `teleport(point, facing, turn_camera)` ve `place_at(marker, turn_camera)` gibi konumsal çağrılar
eskisi gibi çalışır.

1.3.0 sürümündeki `shared/world/world_environment.tres` ön ayarı yerini
`shared/world/lighting/world_environment_vibrant.tres` dosyasına bıraktı. Kopyalanan bir seviye hâlâ eski yola
başvuruyorsa kendi ortam kaynağınızı koruyun veya **Inspector** (Denetleyici) panelinde güncel ön ayarı atayın;
yeniden kullanılabilir kamera ve hareket paketleri bundan etkilenmez. Güncellenmiş demo seviyelerini kopyalamak onların
yeni yazılmış aydınlatmasını da getirir; oyununuzun önceki görünümünü istiyorsanız kendi ortam kaynağınızı koruyun.
Demonun **Ayarlar (F10) → Görüntü** (Image) sekmesi her seviyenin `WorldLighting` kökünü kullanır (bkz.
[Ayarlar: Görüntü (Image)](settings.md#görüntü-image)).

Demo seviyelerini veya dekor nesnelerini kopyaladıysanız `shared/` klasörünün yeniden düzenlendiğini unutmayın
(kurallar [shared/README.tr.md](../../shared/README.tr.md) içindedir): `shared/world/world.tscn` artık
`shared/world/levels/world/world.tscn` konumundadır; ada `shared/world/island/` konumundan
`shared/world/levels/island/` konumuna, dağ `shared/world/levels/world/mountain/` içine, tüm dünya gölgelendiricileri
ve içerme dosyaları `shared/world/shaders/` içine, ortam ön ayarları ise `shared/world/lighting/` içine taşındı. Tek bir
seviyenin veya dekor nesnesinin kullandığı materyaller onun yanına taşındı, birkaçının paylaştıkları ise
`shared/world/materials/` içinde kalır; dekor nesneleri `shared/world/props/` altındaki alt klasörlere taşındı (örneğin
`house/house.tscn`, `trees/`, `stones/`). Klasörleri bütün olarak yeniden kopyalayın veya Godot'nun başvurularını
yeniden yazması için kendi dosyalarınızı **FileSystem** (DosyaSistemi) panelinde taşıyın. Bu seviyeleri arka planda
yükleyen bir oyunun, dünyanın gölgelendirici içermelerini yüklü tutan `ShaderIncludes` otomatik yüklemesine
(`res://shared/world/shaders/shader_includes.gd`) de ihtiyacı vardır; o olmadan Godot 4.7 çıkışta sızıntı bildirir
(bkz. [Bilinen sorunlar](known-issues.md#proje-dosyaları)). Ağ demosu `watch_player` (Tab) **Input Map** (Girdi
Haritası) eylemini ekler: `DemoNetClient` kamerayı seviyedeki bir sonraki oyuncuya ve geri geçirir. Ayrıca hata
ayıklama panelini (`DemoNetDebugPanel`) gösteren ve gizleyen `toggle_net_debug` (F3) eylemini de ekler. Bunları
yalnızca ağ demosunu kopyalıyorsanız ekleyin (bkz. [Proje kurulumu](project-setup.md#girdi-eylemleri)).

Demo ayarlar penceresi artık `get_view_state()` / `restore_view_state(state)` ile etkin sekmeyi ve kaydırma konumlarını
korur ve `setup_updates(checker)` ile güncellemeleri bağlar. Demo ayarlar arayüzünü kullanıyorsanız sahnesini ve
betiğini birlikte kopyalayın. `GameSettings`, görüntü, grafik ve isteğe bağlı güncelleme tercihlerini ve
`supports_render_setting(key)` yöntemini ekler; mevcut anahtarlar anlamlarını korur ve eklentiler `Settings`
bağımlılığından uzak kalır.

## 5. İki zamanlama değişikliğini hesaba katın

- **Ertelenmiş ilk pencere odağı:** `UiRoot.open()` ekranı ekledikten hemen sonra `screen_opened` yayar, ardından düzen
  tamamlandığında bir sonraki karede `initial_focus` atar (bir `screen_opened` işleyicisinde ayarlanan odağa saygı
  gösterir). `open()` çağrısından hemen sonra otomatik odağı doğrulayan kodlar bir kare beklemeli veya odağı işleyicide
  açıkça ayarlamalıdır.
- **Fizik adımına bağlı `CharacterHover` yükselişi:** Görsel yaylar gövdeden sonra çalışmayı sürdürürken
  `CharacterHover` artık yükselme/oturma ilerlemesini `GroundCharacter` simülasyon fizik adımının (physics tick) içinde
  ilerletir. `snap()` ve `GroundCharacter.teleport()` bir yükselişi hâlâ anında bitirir;
  `reset_physics_interpolation()` veya 1 m'den büyük doğrudan taşımalar artık etkin bir yükselişi koruyarak yalnızca
  görsel kaymayı ve yayları sıfırlar. Gerçek bir ışınlanma için karakterin ışınlanmasını, karakteri taşımadan
  yükselişi atlamak içinse `hover.snap()` kullanın.

`OrbitCameraRig` editör önizlemesi yazılmış ölçeği yuvarlama kayması olmadan korur ve `CameraArm.occlusion_points`
paylaşılan bir varsayılan sabit kullanır — ikisi de yeniden ayar gerektirmez.

## 6. `LevelHost.change_level()` geçersiz kılmalarını güncelleyin

Üç argümanlı çağrılar çalışmayı sürdürür. Bir GDScript alt sınıfı bu yöntemi geçersiz kılıyorsa, konak bir ağ
seviyesini göstermeden önce `adapter_levels_to_network` onun yüklenmesini bitirebilsin diye geçersiz kılmaya isteğe
bağlı dördüncü `held` argümanını ekleyin ve onu temel yönteme iletin:

```gdscript
func change_level(path: String, spawn_name := &"default", title := "", held := false) -> Error:
	return super(path, spawn_name, title, held)
```

## 1.3.0 karşılığı olmadan eklenen yeni API'ler

Aşağıdaki tüm API'ler eklemedir; mevcut tek oyunculu oyunların yeniden oynatma veya ağ özelliklerini benimsemesi
gerekmez.

| Alan | 2.0.0 eklemeleri |
|---|---|
| Karakter hareket kaynağı | `CharacterDrive`, `CharacterDriveState`, `NavigationMoverDrive`, `NavigationMoverDriveState`, `GroundCharacter.get_run_speed()` |
| Karakter simülasyonu | `simulation_mode` (varsayılan `AUTOMATIC`, `MANUAL`, `REPLICA`), `simulate()`, `show_state()`, `is_on_ground()` |
| Zemin yüzeyi sorguları | `GroundSurface`, `GroundCharacter.get_ground_surface()`, `get_ground_normal()`, `get_ground_angle()` (ağ kopyası uyumlu) |
| Kenar koruması gözlemlenebilirliği | `LedgeGuard.constraining_changed`, `is_constraining()`, `reset()`; yeniden oynatmalar için `notify_restored()`, `set_replaying()`, `notify_replayed()` (`GroundCharacter` tarafından çağrılır) |
| Karakter komutları ve anlık görüntüler | `command_given`, `apply_command()`, `get_commands()`, `CharacterState`, `create_state()`, `capture_state()`, `restore_state()`, `notify_replayed()`, `set_replaying()`, `is_replaying()` |
| Fizik adımı bileşenleri | `CharacterTickComponent`, `CharacterComponentState`, `add_tick_component()`, `remove_tick_component()` (`CharacterHover` tarafından kullanılır) |
| Hareket yönlendiricisi ve devriye gözlemlenebilirliği | `NavigationMover.get_distance_left()`, `command_given`, `COMMANDS`, `reset()`, `apply_command()`, `MoverState`, `capture_state()`, `restore_state()`, `notify_replayed()`; `PatrolController.state_changed`, `get_blocker()` |
| Girdi ve tıklama işaretçisi | `PointClickMoveInput.hold_ended`, `is_holding()`, `HoldSteer`, `get_hold_steer()`, `hold_steer_changed`; `ClickMarker.show_at(point, normal = Vector3.UP)` |
| Kamerayı kaydırma | Mevcut kameralarda kaydırma kapalıdır. Açmak için `pan_enabled` seçeneğini etkinleştirin. Değiştirici tuşla birlikte bir fare düğmesine basılmasını istiyorsanız `pan_require_button` seçeneğini açın. Doğrudan kaydırma kısayolu çalışmaya devam eder. Hedefe dönmek için `recenter()` çağrısını kullanın. |
| Kamera gözlemlenebilirliği | `OrbitCameraRig.rotating_changed`, `end_rotation()` (ağ oyununda olduğu gibi, çalışmayı sürdüren bir oyunun üzerinde pencere açıldığında yörünge dönüşünü bırakır); `CameraArm.get_fade()` (ve `fade_target` değişiminde otomatik saydamlaşma temizliği) |
| Dayanıklılık ve izleyici | `StaminaState`, `recovers_by_itself`, `advance()`, `capture_state()`, `restore_state()`, `notify_replayed()`; `CharacterMonitor` çalışma zamanı `character` değişimi ve ağ kopyası eğim okuması |
| Görünüm | `CharacterAppearance.look` özelliği (`get_look()`/`set_look()`); `slot` atanmamışken `get_model()` `null` döndürür |
| Seviyeler ve doğuş noktaları | `LevelSet`; `LevelHost.pause_game`, `portals_change_level`, `portal_travel_requested`; `LevelPortal.has_body()`, `is_traveller()`; `SpawnPoint.spacing`, `keep_out_of_areas`, `find(level, point_name)`, `find_free_place(body, ignored)`, `find_free_place_with_basis()`, `find_free_place_around()` |
| İlgi noktaları | `DiscoveryToast.own_world_only` |

`GroundCharacter`, kenar korumasının bildirimini geri yüklenen durumlar ve yeniden oynatmalar boyunca tutarlı tutar:
geri yüklenen bir durum `constraining_changed` sinyali getirmez, koruma yeniden çalışana kadar `is_constraining()`
`false` döndürür ve dinleyiciler yalnızca en son duyduklarına göre olan bir değişikliği duyar.

Aynı süreçte barındırılan sunucu dünyaları istemci şeritlerini tetiklemesin diye `DiscoveryToast.own_world_only`
varsayılan olarak `true` değerindedir; HUD görünüm alanınız `PointOfInterest` düğümlerinizden farklı bir `World3D`
içinde yaşıyorsa kapatın.

`GroundCharacter.stamina` atamak, `Stamina.recovers_by_itself` özelliğini otomatik yapılandırır (`AUTOMATIC` modunda
`true`, `simulate()` yönteminin `Stamina.advance()` çağırdığı `MANUAL` modunda `false`). Aynı fizik adımında iki
yenilenme yolunu birden çağırmayın.

Ağ kopyalarını (network replicas) (`REPLICA`) da desteklemesi gereken animasyonlar, görsel efektler, ses veya arayüz
için `CharacterBody3D` düğümünün yerel `is_on_floor()`/`get_floor_normal()`/`get_floor_angle()` yöntemleri yerine
`GroundCharacter.is_on_ground()`, `get_ground_normal()` ve `get_ground_angle()` sorgularını kullanın.

Anlık görüntüler tür güvenli nesneler ve `StreamPeerBuffer` (2.0.0 ile yeni) kullanır; özel hareket kaynakları veya
fizik adımı bileşenleri yazmadan önce
[Dışarıdan sürme ve yeniden oynatmalar](systems/locomotion.md#dışarıdan-sürme-ve-yeniden-oynatmalar) bölümünü inceleyin.

## Geçirilen oyunu doğrulayın

1. Güncellenen eklenti klasörlerini yeniden içe aktarın ve tüm sınıflarla kaynakların hatasız yüklendiğini doğrulayın.
2. Karakter sahnenizi **Scene** (Sahne) / **Debugger** (Hata Ayıklayıcı) panellerinde eski hareket yönlendiricisi hatası
   veya yapılandırma uyarısı olmadan çalıştırın; Sol tuşla tıklama yol bulmayı, Sol tuşu basılı tutma yönlendirmesini,
   durmayı, hızlı koşuyu, zıplamayı, basamakları ve ışınlanmayı test edin.
3. Yalnızca ana kahramanı değil, her NPC'yi ve bağımsız kopyalanmış her karakter sahnesini doğrulayın.
4. `ClickMarker` hizalanmasını, varışta solmayı ve iptali, ayrıca pencereler açılıp kapanırken klavye odağını
   denetleyin.
5. Kopyalanan demo arayüzü veya seviyeleri kullanıyorsanız `ActionPrompt` yollarını, ortam kaynaklarını ve
   `WorldLighting` kurulumunu doğrulayın.
6. Bir `LevelHost` alt sınıfı `change_level()` yöntemini geçersiz kılıyorsa `held` argümanını temel yönteme ilettiğini
   denetleyin (6. adım).
7. Demonun penceresiz gerileme test paketlerini çalıştırmak için bkz. [Testler](testing.md).

---

*Bu sayfa Iso & Orbit 2.0.0 sürümüne karşılık gelir.*
