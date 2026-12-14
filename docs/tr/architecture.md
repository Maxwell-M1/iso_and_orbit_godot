<!-- translation of docs/en/architecture.md @ 0b0e441a349c -->
# Mimari

[← Belge dizini](index.md)

> Bu, [İngilizce orijinalin](../en/architecture.md) çevirisidir; fark varsa İngilizce sürüm doğrudur.

Demonun kalıcı sahnesi olan `gdscript/main.tscn`, etkin seviyeyi, oynanabilir kahramanı ve arayüzü barındırır. Projenin
ana sahnesi (`gdscript/boot.tscn`), `gdscript/network/` ve `network` eklentisi mevcutsa bu oyunu yerel tek oyunculu bir
oturum üzerinden çalıştırır, aksi hâlde doğrudan `gdscript/main.tscn` sahnesine geçer. Her sorumluluk kendi düğümünde
yaşar: dışa aktarılmış özellikleri okur, tür güvenli yöntemler ile sinyaller sunar ve komşularına **Inspector**
(Denetleyici) başvuruları ile sinyal bağlantıları üzerinden bağlanır. Yalnızca birkaç yapılandırılabilir arama grup veya
ad kullanır: `DiscoveryToast` ve `main.gd`, `PointOfInterest` düğümlerini grupla bulur; `LevelHost`, `LevelPortal` ve
`SpawnPoint` düğümlerini grupla bulur; `PointOfInterest` ve `LevelPortal`, `player` grubuna göre (`player_group`,
`traveller_group`) süzer; `CharacterAppearance` modelleri/elleri dışa aktarılmış adlarla bulur ve `CharacterSounds`,
`character` boşsa üst düğümüne düşer.

## Ana sahne

```
Main (Node3D, main.gd)          seviyeleri, kahramanı ve arayüzü bağlayan oyun kabuğu
├── Levels                      LevelHost: LoadingScreen arkasında değiştirilen etkin seviye (initial_level = World)
│   └── World                   shared/world/levels/world/world.tscn: WorldLighting, navigasyon örgüsü, yerler, NPC'ler, platform
├── Hero                        gdscript/player/playable_hero.tscn: PlayableHero
│   ├── Character               gdscript/player/player.tscn: GroundCharacter (grup "player")
│   │   ├── CollisionShape3D    kapsül (yarıçap 0,35 m, yükseklik 1,8 m)
│   │   ├── Visual              hareket bakış yönüne döndürülür
│   │   │   └── Hover           CharacterHover: görsel süzülme modu (varsayılan kapalı)
│   │   │       └── Model       etkin kahraman görünümü; RightHand asayı tutar
│   │   ├── Silhouette          OccludedSilhouette: engellerin arkasında siluet
│   │   ├── Appearance          CharacterAppearance: çalışma zamanında Visual/Hover/Model değiştirici
│   │   ├── RightHandSway       HandSway: RightHand üzerinde adım salınımı ve atalet
│   │   ├── NavigationMover     yollar ve yatay hız matematiği
│   │   ├── Drive               NavigationMoverDrive: NavigationMover üzerinde CharacterDrive bağdaştırıcısı
│   │   ├── LedgeGuard          düşüş koruması ve kenar kayması
│   │   ├── Stamina             hızlı koşu kaynak havuzu
│   │   └── Sounds              CharacterSounds + beş AudioStreamPlayer3D düğümü
│   ├── PlayerInput             PointClickMoveInput: Sol tuş, Sağ tuş ve Sağ tuş + WASD → Character/NavigationMover
│   ├── PlayerActionInput       CharacterActionInput: Shift ve Space → Character
│   ├── CameraRig               OrbitCameraRig: Character izler, Sağ tuşla döner, fare tekerleğiyle yakınlaşır, kaydırma
│   │   └── CameraArm           CameraArm: engel çarpışması, isteğe bağlı yaklaşma, yakın mesafe saydamlaşması
│   │       └── Camera3D
│   ├── ClickMarker             tıklanan hedefte eğime hizalanan zemin halkası
│   └── PathView                NavigationPathView: isteğe bağlı hata ayıklama yol çizgisi (varsayılan gizli)
├── Hud                         DiscoveryToast, StaminaBar, ActionPrompt, Subtitles
├── DebugPanels                 DebugPanelDock: Controls (kontrol ipucu ve hız), FpsCounter, CharacterState,
│                               InteractablesState, ağ oyununun panelleri; seviye değişirken ekranda
│                               kalır
├── ControlsHint                DemoControlsHint: kontrol ipucunun satırları ve hız satırı
├── SettingsApplier             Settings otomatik yüklemesi → kahraman/kamera/HUD özellikleri (yalnızca demo)
├── UiRoot                      DemoUiRoot (bir UiRoot): duraklatmalı pencere yığını; F10 ile Ayarlar penceresi
│   └── UpdateChecker           isteğe bağlı sürüm denetleyici (yalnızca demo)
├── LoadingScreen               LoadingScreen: tam ekran geçiş katmanı
└── ImageSettings               DemoImageSettings: görüntü ayarları → etkin seviye aydınlatması (yalnızca demo)
```

`player.tscn` yalnızca karakter gövdesini ve sunum bileşenlerini içerir; oyuncu girdi düğümleri `playable_hero.tscn`
içindedir, böylece yapay zekâ, ara sahneler veya ağ katmanları aynı karakter sahnesini sürebilir. `Hero`, herhangi bir
seviyenin içinde değil `Levels` düğümünün yanında durur; böylece seviye değişimi onu yerinde bırakır (bkz.
[Seviyeler](systems/levels.md)).

## Veri akışı

```
Sol tuş, Sağ tuş, WASD ──► PointClickMoveInput ──move_to(point)────► NavigationMover ──► GroundMotion
                                               ──steer(direction)──► (yol veya           (ivme, frenleme,
                                               ──stop()────────────►  yön)                dönüş: saf matematik)
                                                                           ▲
                                                                           │ NavigationMoverDrive üzerinden compute_velocity(delta)
Shift, Space ───────────► CharacterActionInput ──sprint_requested──► GroundCharacter ──► LedgeGuard.constrain()
                                               ──jump()────────────►  (CharacterBody3D)  ──► move_and_slide()
                                                                               │
       sinyaller: state_changed, stepped, jumped, left_floor, touched_floor, landed, sprint_changed, stair_taken,
                  teleported (ayrıca LedgeGuard.constraining_changed)
                                                                               ▼
                       CharacterSounds, HandSway, CharacterHover, CharacterMonitor, HUD, animasyonlar

Orta tuş veya C + Sol tuş, Sağ tuş, fare tekerleği ──► OrbitCameraRig ──► CameraArm ──► Camera3D
                            (hedefin ara değerlenmiş dönüşümünü izler, yörünge, yakınlaştırma, isteğe bağlı takip)

LevelPortal ──traveller_entered──► LevelHost ──portal_entered──► main.gd ──► ActionPrompt
     ▲                                  │                                       │ E veya Sol tuşla tıklama
     └───────────── travel() ───────────┼─────────── main.gd ◄── confirmed ─────┘
                                        ▼
    change_level(): duraklat, LoadingScreen, iş parçacıklı yükleme, değiştir ──level_loaded──► main.gd ──► PlayableHero.place_at()
```

Girdi asla gövdeye doğrudan dokunmaz — `NavigationMover` düğümüne komut gönderir. Hareket yönlendiricisi asla gövdeyi
hareket ettirmez — `CharacterDrive` üzerinden yatay hız döndürür. `GroundCharacter` yalnızca kendi `CharacterDrive`
bileşenini tanır (`NavigationMover` düğümünü değil) ve `OrbitCameraRig` ile `PointClickMoveInput` arasında doğrudan
bağımlılık yoktur.

`OrbitCameraRig` fare yakalamayı ve kaydırmayı yönetir. Kaydırma başlarken `PlayableHero`, `pan_gesture_changed`
sinyalini alır, bekleyen tıklamayı iptal eder, vurguyu kaldırır ve `CursorController` ile imleci basılan noktada
gösterir. Ana sahne `cursor_controller_path` değerini ayarlar ve ortalama düğmesini `pan_changed` ile günceller. İki
modül bağımsız çalışır.

## Bir fizik adımı

1. NPC devriye komutlarının aynı fizik adımında (physics tick) uygulanması için önce `PatrolController` çalışır
   (`process_physics_priority = -2`).
2. Ardından `CharacterActionInput` çalışır (`process_physics_priority = -1`); `sprint_requested` ve `jump()`
   çağrılarını ek bir adım gecikmesi olmadan `GroundCharacter` düğümüne iletir.
3. `GroundCharacter.simulate(delta)` (`AUTOMATIC` modunda `_physics_process()` içinden çağrılır):
   1. Hızlı koşu (sprint) koşullarını (istendi, izinli, hareketli, tükenmemiş) değerlendirir ve `Stamina` tüketir.
   2. Yatay X/Z hızı için `drive.compute_velocity(delta)` (`NavigationMoverDrive` → `NavigationMover`) çağırır.
   3. Yerindeyse veya kenardan ayrıldıktan sonraki zıplama payı (coyote time) içindeyse arabelleğe alınmış zıplamayı
      gerçekleştirir.
   4. Havadayken yerçekimi uygular (yükselirken `gravity_scale`; alçalırken etkin `get_fall_settings()`).
   5. Zıplamıyorsa `LedgeGuard.constrain()` çalıştırır ve sürülen hızdan `get_local_acceleration()` değerini hesaplar.
   6. Öncesinde basamak çıkma ve sonrasında basamak inme (`max_step_height`) ile `move_and_slide()` çalıştırır.
   7. `left_floor`, `touched_floor`, `landed`, `stair_taken` ve `stepped` sinyallerini yayar, `Visual` düğümünü
      `drive.get_facing()` yönüne çevirir ve durum değiştiyse `state_changed` yayar.
   8. Geri alma yeniden oynatmalarının belirlenimci kalması için kayıtlı `CharacterTickComponent` girdilerini
      (`CharacterHover` yükseliş/oturma dahil) ilerletir.
4. `HandSway` ve `CharacterHover` gövdeden sonra çalışır (`process_physics_priority = 1`), görsel kaymaları ve yayları
   gövdenin yeni durumundan günceller.

`SimulationMode.MANUAL` modunda, harici bir yeniden oynatıcı veya ağ öngörücüsü doğrudan `simulate(delta)` çağırır (adım
başına bir kez veya geri alma sırasında tek adımda birden çok kez). `SimulationMode.REPLICA` modunda dış kod anlık
görüntüleri `show_state()` aracılığıyla besler.

`PointClickMoveInput._physics_process()`, komut önceliğini tek yerde çözer (önce etkin Sol tuşu basılı tutma, değilse
Sağ tuş + WASD) ve `NavigationMover` düğümüne `move_to()`, `steer()` veya `stop()` komutları verir.

Her işlenen karede (`_process()`), `OrbitCameraRig` (`process_priority = 0`) kendisini hedefin ara değerlenmiş
dönüşümüne yerleştirip `CameraArm` düğümünü günceller; ardından `PointClickMoveInput` (`process_priority = 1`) kamera
yerleştikten sonra gizli imleç hedef noktasını ayarlar.

## Bileşenler

Yeniden kullanılabilir paketler `addons/iso_orbit/` içinde her eklenti için ayrı bir klasörde bulunur; her betik kendi
`class_name` adının snake_case biçimini kullanır (örneğin `OrbitCameraRig` →
`addons/iso_orbit/orbit_camera/orbit_camera_rig.gd`).

| Eklenti | Sınıf | Sorumluluk |
|---|---|---|
| `orbit_camera` | `OrbitCameraRig` (`Node3D`) | Herhangi bir `Node3D` hedefini izler, Sağ tuşla döner (`rotating_changed`), fare tekerleğiyle yakınlaşır, isteğe bağlı yumuşak takip sunar, kaydırmayı destekler (`pan_gesture_changed`) |
| | `CameraArm` (`Node3D`) | `Camera3D` düğümünü yerleştirir, geometri içine girmeyi önler, isteğe bağlı görüş engeli yaklaşması ve yakın mesafe saydamlaşması (`get_fade()`) sağlar |
| `click_to_move` | `LocomotionSettings` (`Resource`) | Hız, ivmelenme, frenleme, dönüş hızı, hızlı koşu/geri yürüme çarpanları (karakterler arasında paylaşılabilir) |
| | `GroundMotion` (`RefCounted`) | Düğümsüz kinematik: yön ve kalan mesafe → yatay hız |
| | `NavigationMover` (`Node`) | Yol bulma (`move_to()`, `get_distance_left()`), doğrudan yönlendirme (`steer()`), frenleme (`stop()`/`halt()`); gövdeyi asla hareket ettirmez |
| | `MoverState` (`RefCounted`) | Yeniden oynatmalar ve ağ için yol dahil adım bazında değişen hareket yönlendiricisi anlık görüntüsü |
| | `PointClickMoveInput` (`Node`) | Sol tuş, Sağ tuş ve Sağ tuş + WASD → hareket yönlendiricisi komutları; imleç gizleme, hedef takibi, `hold_started`/`hold_ended`/`is_holding()`, `get_hold_steer()`/`hold_steer_changed` |
| | `ClickMarker` (`Node3D`) | Eğime hizalanmayı (`show_at(point, normal)`) destekleyen zemin halkası (`click_marker.tscn`) |
| | `NavigationPathView` (`Node3D`) | Hareket yönlendiricisinin kalan navigasyon yolunu çizer |
| | `PatrolController` (`Node`) | Karakteri seviyedeki bir `Path3D` boyunca yürütür; `state_changed`, `get_blocker()`, `cycle_completed` ve `blocked_long_enough` bildirir |
| `ground_character` | `GroundCharacter` (`CharacterBody3D`) | Yerçekimi, zıplama, hızlı koşu, basamaklar, `move_and_slide()`, görsel dönüş, durum sinyalleri/sorguları, zemin yüzeyi/normali/açısı sorguları |
| | `GroundSurface` (`RefCounted`) | Üzerinde durulabilir zemin ışın teması (`position`, `height`, `normal`, `collider`, `get_slope_angle()`) |
| | `CharacterDrive` (`Node`, soyut) | `GroundCharacter` için yatay hız, bakış yönü ve komutlar sağlayan hareket kaynağı sözleşmesi |
| | `CharacterState`, `CharacterDriveState`, `StaminaState` (`RefCounted`) | Geri alma yeniden oynatması ve ağ eşlemesi için serileştirilebilir anlık görüntüler |
| | `CharacterTickComponent`, `CharacterComponentState` | Fizik adımıyla eşzamanlı yardımcı durum (`CharacterHover` tarafından kullanılır) |
| | `FallSettings` (`Resource`) | Aşağı yönlü yerçekimi ölçeği, son hız ve frenleme süresi (karakterler arasında paylaşılabilir) |
| | `LedgeGuard` (`Node`) | `constraining_changed`, `is_constraining()` ve `reset()` ile düşüş önleme ve kenar kayması |
| | `Stamina` (`Node`) | Yenilenme gecikmesi ve tükenme eşiği olan ayrık dayanıklılık havuzu |
| | `CharacterActionInput` (`Node`) | Shift ve Space (Boşluk) → `GroundCharacter.sprint_requested` ve `jump()` |
| | `CharacterSounds` (`Node3D`) | `GroundCharacter` sinyalleriyle sürülen uzamsal 3B ses |
| | `HandSway` (`Node`) | Elde tutulan eşyalar için adım salınımı ve yay ataleti |
| | `CharacterHover` (`Node3D`) | Yerden görsel süzülme, yumuşak basamak geçişi, salınım, eğilme, adım bastırma ve isteğe bağlı düşüş geçersiz kılması |
| | `DampedSpring` (`RefCounted`) | `HandSway` ve `CharacterHover` tarafından paylaşılan alt adımlı sönümlü yay |
| | `CharacterMonitor` (`Label`) | Karakter sorguları ve olay geçmişi için canlı metin katmanı (çalışma zamanında `character` değiştirmeyi ve ağ kopyalarını destekler) |
| | `CharacterAppearance` (`Node`) | Çalışma zamanında karakter model sahnelerini değiştirir |
| | `StaminaBar` (`ProgressBar`) | HUD dayanıklılık çubuğu (`stamina_bar.tscn`) |
| `occluded_silhouette` | `OccludedSilhouette` (`Node`) | Engellerin arkasında şablon arabelleği tabanlı düz siluet, ekipman konturu ve kenar çizgisi katmanı |
| `points_of_interest` | `PointOfInterest` (`Area3D`) | İlk oyuncu girişinde `discovered(title)` yayan keşif bölgesi |
| | `DiscoveryToast` (`Label`) | Süreli "Keşfedildi: …" şeridi (`discovery_toast.tscn`) |
| `interactables` | `Interactable` (`Area3D`) | Kendi katmanında tıklanabilir hacim, birleşik `can_interact()` / `get_refusal_reason()`, `pick_nearby()`, `approach_point`, isteğe bağlı `track_proximity` ve tahribatsız `material_overlay` vurguları |
| | `InteractablePointer` (`Node`) | Kare hızıyla sınırlı kamera ışınları, `priority` sıralaması, duvar engellemesi (`occluder_mask`), arayüz/imleç bastırması, imleç şekli geri yükleme ve `get_debug_facts()` |
| | `InteractableDebugView` (`Node3D`) | `visible` değeri `true` iken tıklama hacimlerini, yaklaşma noktalarını ve menzilleri gösteren isteğe bağlı 3B katman |
| `cursors` | `CursorStyle`, `CursorBinding` (`Resource`) | Yeniden kullanılabilir durağan/animasyonlu donanım imleci tanımları (`frames`, `fps`, `hotspot`, `base_size`, `loop`) ve türlendirilmiş şekil bağları |
| | `CursorController` (`Node`) | DPI duyarlı donanım imleci hazırlama (16–256 px), canlı `cursor_scale` güncellemeleri ve etkin şekil animasyonu ilerletme, sabit imleç (`pin_cursor()`) |
| `ui_screens` | `UiRoot` (`CanvasLayer`) | Esc/F10, duraklatma sahipliği, imleç görünürlüğü ve odağı yöneten pencere yığını |
| | `UiScreen` (`Control`) | Temel pencere sınıfı (`initial_focus`, `close_requested`) |
| | `FpsCounter` (`Label`) | Canlı FPS göstergesi (`fps_counter.tscn`) |
| | `InputNames` (`RefCounted`) | Canlı **Input Map** (Girdi Haritası) atamalarından `{action}` belirteçlerini biçimlendirir |
| | `ActionTexts` (`Node`) | Başlangıçta ve dil değişikliklerinde arayüz kontrollerindeki tuş belirteçlerini doldurur ve yeniler |
| `debug_panels` | `DebugPanel` (`Control`) | Her `refresh_seconds` aralığında bir düğümü, motoru veya `set_data()` verisini okur ve yerleşimini çizer; değerler değişirken boyutunu korur |
| | `DebugPanelLayout` ve widget'ları (`Resource`) | Satırlardan oluşan bölümler, çipler, çubuklar, grafikler, tablolar ve günlükler; her hücrenin veri içindeki `path` yolu |
| | `DebugPanelStyle` (`Resource`) | Ekran pikseli cinsinden metin boyutları, yazı tipi ve renkler; tüm panellerin paylaştığı `default_style.tres` |
| | `DebugPanelDock` (`Container`) | Panelleri birbirini örtmeden kendi köşelerine yerleştirir |
| `levels` | `LevelHost` (`Node3D`) | Navigasyon eşzamanlaması ve ısınmayla `LoadingScreen` arkasında iş parçacıklı seviye geçişleri |
| | `LevelSet` (`Node`) | Her seviyeyi kendi `SubViewport` 3B dünyasında yalıtan çok seviyeli sunucu kapsayıcısı |
| | `LevelPortal` (`Area3D`) | Onay istemlerini veya anında `auto_travel` geçişini destekleyen yolculuk tetikleyicisi |
| | `SpawnPoint` (`Marker3D`) | Çarpışmasız çok oyunculu yerleştirme (`find_free_place()`) sunan adlandırılmış varış işaretçisi |
| | `LoadingScreen` (`CanvasLayer`) | Bulanık arka plan, hedef başlığı, ilerleme çubuğu ve yerelleştirilmiş kontrol ipuçları (`loading_screen.tscn`) |
| `network` | `NetSession`, `PlayerSlot`, `NetSessionSettings`, `NetReturnFile`, `NetConnectionOverlay` | Yetkili sunucu/istemci oturum yaşam döngüsü, yeniden bağlanma, zaman aşımları, duraklatma eşgüdümü ve bağlantı şeridi |
| | `NetTransport`, `NetHost`, `ENetTransport`, `LoopbackNetwork` | Paket aktarım soyutlaması: gerçek ENet UDP veya süreç içi belirlenimci hata enjekte eden geri döngü ağı (in-process loopback) |
| | `NetWorld`, `NetSpace`, `NetOperation` | Ağ nesne kayıt defteri, uzaylar, sahiplik, uygulama evresi değişiklikleri ve iptal edilebilir eşzamansız işler |
| | `NetKinds`, `NetSchemaRegistry`, `NetSchema`, `NetProperty`, `NetStateCodec`, `NetInputSource` | Dinamik doğurma kataloğu, sahne şemaları, özellik eşlemesi, özel kodekler ve adım başına girdi akışları |
| | `NetServerStream`, `NetClientStream`, `NetClock`, `NetPredictor` | Anlık görüntü akışı, ilgi/bütçe yönetimi, ara değerleme/dış değerleme ve istemci tarafı öngörü |
| `adapter_click_to_move_to_ground_character` | `NavigationMoverDrive` (`Node`) | `NavigationMover` ile `GroundCharacter` arasında köprü kurar |
| `adapter_click_to_move_to_interactables` | `ClickToInteract` (`Node`) | Etkileşimli nesnelerdeki Sol tuş tıklamalarını (`PointClickMoveInput.click_filter`) yakalar, `NavigationMover` ile yürür ve varışta `interact_action` ya da `Interactable.interact()` çağırır |
| `adapter_ground_character_to_network` | `GroundCharacterNetCodec`, `GroundCharacterNetInput` (`Resource`) | `GroundCharacter` durumunu ağ kopyalarına (network replicas) eşler ve sahip girdisini aktarır/öngörür |
| `adapter_levels_to_network` | `NetLevels` (`Node`), `NetLevelLoad` (`RefCounted`) | Sunucu `LevelSet` ve istemci `LevelHost` düğümlerini `NetSession` oturumuna bağlar |

Bağımsız eklentilerin birbirine hiç bağımlılığı yoktur; yalnızca `adapter_<one>_to_<other>` paketleri adlarındaki iki
eklentiye bağımlıdır. Eklenti başına gereksinimler için bkz. [Kendi projenizde kullanma](integration.md).

`gdscript/` altındaki demo bu paketleri bir araya getirir:

| Dosya | Sorumluluk |
|---|---|
| `boot.tscn`, `boot.gd` | `DemoBoot` (ana sahne): mevcutsa tek oyunculuyu yerel `network/net_host.tscn` üzerinden, değilse `main.tscn` üzerinden başlatır (ağ sınıflarına durağan bağımlılık yoktur) |
| `main.tscn`, `main.gd` | `LevelHost`, `PlayableHero`, `ActionPrompt`, `Interactable`, `CursorController`, `SubtitleDisplay` ve `LoadingScreen` düğümlerini bağlayan kalıcı oyun kabuğu. Bir etkinleştirme yalnızca `use_action` içinde eyleme dönüşür (boşsa kahraman doğrudan `Interactable.interact()` çağırır); `places_hero = false` ise kahramanın yerleştirilmesini ağ sunucusu gibi başka bir şeye bırakır |
| `player/player.tscn`, `player_locomotion.tres` | Yeniden kullanılabilir karakter gövdesi birleşimi ve varsayılan `LocomotionSettings` |
| `player/playable_hero.tscn`, `.gd` | `PlayableHero`: karakter + girdi + kamera + eğime hizalanan tıklama işaretçisi + yol önizlemesi + `InteractablePointer` / `ClickToInteract` / `InteractableDebugView` |
| `ui/action_prompt.tscn`, `.gd` | `ActionPrompt`: portallar ve `Interactable` nesneleri için paylaşılan eylem istemi |
| `demo/hero_dissolve.tscn`, `.gd` | `DemoHeroDissolve`: portala giren kahraman, yükselen kıvılcımlarla birlikte ayaklarından yukarı doğru ışığa karışarak çözülür; bunu karakter gölgelendiricisinin örnek (instance) parametreleri sağlar |
| `things/` | Kol ve mangal betikleri (prefabrik sahneleri `shared/world/levels/world/brazier/` içindedir), yelkenli sahnesi ve tekneyi fizik adımlarıyla ilerleten `DemoBoatSailing` |
| `ui/subtitle_display.tscn`, `.gd` | `SubtitleDisplay`: ekran altı karakter konuşma altyazıları |
| `npc/patrol_actor.tscn`, `.gd`, `knight_patrol.tscn`, `island_patrol.tscn` | `PatrolActor`: model/ad önizlemeli ve engelleyene dönen baş/gövde dönüşlü devriye NPC'si (`state_changed` + `get_blocker()`) |
| `network/demo_travel_policy.gd` | `DemoTravelPolicy`: demonun `NetLevels` üzerindeki yolculuk kuralları: portal komutu ve bir yolculuk karakteri kendi seviyesinde bıraktığında yalnızca o oyuncunun oyununa gönderilen bildirim (`STAYS_ON_LEVEL`: reddedildi, iptal edildi veya seviye içinde kaldı), tekil veya grup yolculuğu (`travel_together`), yeni gelenlerin nerede belireceği ve oyuncusu kalmayan bir seviyenin ne zaman boşaltılacağı |
| `network/demo_use_policy.gd` | `DemoUsePolicy`: istemci sunucudan bir `Interactable` etkinleştirmesini ister (`main.gd` içindeki `use_action` üzerinden), sunucu da onu o oyuncunun karakteriyle doğrulayıp etkinleştirir; bir oyuncunun oyunu ağ kopyaları üzerindeki kendi etkileşimli nesnelerini asla yerel olarak etkinleştirmez |
| `network/demo_lost_badges.gd`, `lost_badge.tscn` | `DemoLostBadges`: her istemcide, sunucunun bağlantısını kaybettiği bir oyuncunun her nesnesinin üzerinde oyuncu tablosundan okunan bir rozet; yakın mesafede `CameraArm.get_fade()` ile solar |
| `network/demo_net_game.gd` | `DemoNetGame`: sunucu ile istemcilerin paylaştıkları: oyuncunun seçimleriyle kahraman türü, kol/mangal/tekne/devriye şemaları (devriye `look_offset` dahil), sürüm ve başlatıcı seçenekleri |
| `network/net_launcher.tscn`, `.gd` | `DemoNetLauncher`: ağ demosunun başlangıç ekranı: yerel test, katılma, oyun kurma, bu pencerede sunucu ve çökme sonrası oyuna dönüş |
| `network/net_host.tscn`, `.gd` | `DemoNetHost`: bellek içi bir aktarım üzerinden tek süreçte bir sunucu ve oyuncusunun istemcisi; tek oyunculu oyun (`single`) değilse diğerleri ENet üzerinden katılır; istemci duraklatmayı sunucusundan ister |
| `network/net_server.tscn`, `.gd` | `DemoNetServer`: seviyeler, politikalar ve olay olarak gönderilen devriye konuşmalarıyla adanmış sunucu; `--headless` ile penceresiz çalışır |
| `network/net_client.tscn`, `.gd` | `DemoNetClient`: bir istemci: yerleşik seviyesi olmadan `main.tscn`, ayrıca oturum, politikalar, bağlantı katmanı, rozetler, ışık sütunları, durum satırı ve Tab ile izleme (`CameraArm.fade_target` ve `CharacterMonitor.character` eşzamanlanır); bir ev sahibinin içinde duraklatmayı sunucusundan ister (`pause_session`) |
| `network/travel_effect.tscn`, `.gd` | `DemoTravelEffect`: bir oyuncunun belirdiği veya kaybolduğu yerdeki ışık sütunu |
| `demo/controls_hint.gd`, `hint_line.gd` | `DemoControlsHint`: kontrol ipucu ile hız + kalan yol mesafesini bir hata ayıklama paneli için veri olarak sunar; `DemoHintLine`: bunun bir satırı |
| `demo/settings_applier.gd`, `image_settings_applier.gd` | `Settings` anahtarlarını düğüm özelliklerine (`SettingsApplier`) ve seviye aydınlatmasına (`DemoImageSettings`) eşleyen demo tutkalı |
| `settings/game_settings.gd`, `ui/ui_root.tscn`, `ui/settings/*` | `Settings` otomatik yüklemesi, `DemoUiRoot` (ayarlar penceresi, isteğe bağlı güncelleme denetimi) ve kendinden bağlı kontroller |

## Sahnede kurulan bağlantılar

Düğüm başvuruları `main.tscn`, `playable_hero.tscn` ve `player.tscn` içinde ayarlanan dışa aktarılmış özelliklerdir.
`PlayableHero` içindeki sinyal bağlantıları:

| Sinyal | Bağlandığı yer | Etki |
|---|---|---|
| `PlayerInput.destination_picked(point)` | `PlayableHero._on_destination_picked` (`playable_hero.gd` içinde) | Halkanın eğimlere düz oturması için `character.get_ground_surface(point, 0.5, 1.0)` sorgular ve `ClickMarker.show_at(point, normal)` çağırır |
| `PlayerInput.hold_started` | `ClickMarker.fade_out` (`playable_hero.tscn` içinde) | Sol tuşu basılı tutma bir tıklama yolunun yerini aldığında tıklama işaretçisini soldurur |
| `Character/NavigationMover.arrived` | `ClickMarker.fade_out` (`playable_hero.gd` içinde) | Varışta işaretçiyi soldurur |
| `Character/NavigationMover.destination_cancelled` | `ClickMarker.fade_out` (`playable_hero.gd` içinde) | Yol iptal edildiğinde işaretçiyi soldurur |
| `PlayerInput.run_requested` | `CameraRig.end_follow_wait` (`playable_hero.tscn` içinde) | Yeni bir hareket komutu başladığında dönüş sonrası kamera beklemesini sonlandırır |

Örneklenen `player.tscn` içinden (`NavigationMover`) kaynaklanan bağlantılar `playable_hero.gd` içinde kurulur; çünkü
Godot'da bir sahneyi kaydetmek, iç içe bir sahne örneğinin içinden kaynaklanan editör bağlantılarını korumaz. `main.gd`
ise `LevelHost`, `Interactable`, `ActionPrompt` ve `SubtitleDisplay` bağlantılarını kodda kurar (bkz.
[Kabuk](systems/levels.md#kabuk)).

## Ayarlar

`Settings` (`GameSettings`) tercihleri saklar ve `changed(key, value)` sinyali yayar; motor/görünüm alanı/işleyici
seçeneklerini doğrudan uygular. `gdscript/demo/settings_applier.gd` karakter, hareket, girdi, kamera ve HUD
anahtarlarını sahne düğümlerine eşler; `gdscript/demo/image_settings_applier.gd` (`DemoImageSettings`) ise aydınlatma
ön ayarlarını, görüntü düzeltmelerini ve seviye tarafındaki grafik tercihlerini (güneş gölgeleri, SSAO yoğunluğu, SSR,
SSIL, hacimsel sis) etkin seviyenin ortamına ve güneşine uygular. `DemoUiRoot` isteğe bağlı güncelleme denetimini okur;
ayarlar penceresinin kontrolleri de kendi anahtarlarına bağlanır. Yeniden kullanılabilir eklentiler hiçbir zaman
`Settings` bağımlılığı taşımaz (bkz. [Ayarlar](settings.md)).

## Neden bu şekilde kuruldu

- **Tek gövde hareket ettirici (`GroundCharacter`):** Hareket kaynakları `move_and_slide()` çağırmadan yatay hız
  döndürür; böylece yerçekimi, zıplamalar, kenar kısıtlamaları ve geri itme tek bir yerde birleşir.
- **Düğümsüz kinematik (`GroundMotion`):** Birim testine veya C#'a aktarmaya elverişli saf matematik.
- **Girdiden bağımsız karakter:** Oyuncu kontrolleri `playable_hero.tscn` içinde yaşar; yapay zekâ, devriyeler, ara
  sahneler veya ağ yürütümü `player.tscn` sahnesini değiştirmeden yeniden kullanabilir.
- **Seviyelerin dışındaki kahraman:** `PlayableHero`, `LevelHost` düğümünün kardeşidir; seviye başına yineleme olmadan
  seviye geçişleri boyunca dayanıklılığı, görünümü ve kamera durumunu korur.
- **Belirlenimci simülasyon ve ağ kopyaları:** Dış çağırıcılar `GroundCharacter` düğümünü `simulate()` ile
  ilerletebilir, `CharacterState` üzerinden anlık görüntü alıp geri yükleyip yeniden oynatabilir veya uzak karakterleri
  `REPLICA` + `show_state()` ile sürebilir.
- **Kare hızından bağımsız kardeş kamera:** `OrbitCameraRig`, `_process()` içinde hedefin ara değerlenmiş dönüşümünden
  alt adımlı yaylarla güncellenerek her ekran yenileme hızında akıcı kalır.
- **Tahribatsız editör önizlemeleri:** `@tool` betikleri kurulumları doğrular ve kayıtlı `.tscn` dosyalarına önizleme
  gürültüsü yazmadan editörde çalışma zamanı durumunu canlı önizler.
- **Ayrıştırılmış ayarlar:** Bileşenler yalnızca dışa aktarılmış özellikleri okur, böylece her eklenti kendi kendine
  yeterli kalır.
- **Kapsayıcı tabanlı arayüz:** Pencereler Godot kapsayıcılarını, tema çeşitlemelerini, **Input Map** (Girdi Haritası)
  eylem belirteçlerini, doğru odak geri yüklemesini ve sahipli duraklatma takibini kullanır.

## Klasörler

| Klasör | İçerik |
|---|---|
| `addons/iso_orbit/` | Bağımsız yeniden kullanılabilir eklentiler ve `adapter_*` paketleri |
| `gdscript/` | GDScript demosu: başlatma/kabuk sahneleri, kahraman, devriyeler, etkileşimli nesneler, ayarlar, HUD ve ağ demosu |
| `shared/` | GDScript ve gelecekteki bir C# demosu için paylaşılan demo içeriği: seviyeler, dekor nesneleri, karakterler, gölgelendiriciler, dokular, ses ve arayüz teması (bkz. [shared/README.tr.md](../../shared/README.tr.md)) |
| `l10n/` | Arayüz çevirileri (`.po`) |
| `tests/` | Penceresiz ve editör içi doğrulama paketleri (bkz. [Testler](testing.md)) |
| `docs/` | Çok dilli belgeler |

`shared/` içinde üç geçici GDScript bağlantısı kalmaktadır (seviyedeki `PointOfInterest`/`SpawnPoint`/`LevelPortal`
betikleri, demo seviyelerinin ve prefabrik sahnelerin kullandığı `gdscript/npc/` devriyeleri ile `gdscript/things/`
nesneleri ve `WorldLighting`/`shader_includes.gd`/dekor nesnesi betikleri); bkz.
[Bilinen sorunlar](known-issues.md#proje-dosyaları).

---

*Bu sayfa Iso & Orbit 2.0.0 sürümüne karşılık gelir.*
