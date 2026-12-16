<!-- translation of docs/en/systems/locomotion.md @ 8b9975fb7a7f -->
# Hareket

[← Belge dizini](../index.md)

> Bu, [İngilizce orijinalin](../../en/systems/locomotion.md) çevirisidir; fark varsa İngilizce sürüm doğrudur.

Bir karakterin nasıl koştuğu, durduğu, döndüğü, hızlı koşu (sprint) yaptığı, zıpladığı, merdiven çıktığı, düşüşlerden
kaçındığı, devriye rotalarında yürüdüğü ve yeniden oynatmalar ya da çok oyunculu ortamda nasıl çalıştığı. Hazır
kahramanı projenize aktarmak için
[Demonun kahramanını projenize aktarma](../integration.md#demonun-kahramanını-projenize-aktarma) kılavuzuyla başlayın;
hazır hareket ve kamera kurulumları için [Yapılandırmalar](../configurations.md) sayfasına bakın. Beş sınıf işi üç
eklentiye böler: yol bulma ve hareket matematiği `click_to_move`, fiziksel gövde `ground_character` ve ikisi arasındaki
köprü `adapter_click_to_move_to_ground_character` içindedir.

| Sınıf | Tür | Sorumluluk |
|---|---|---|
| `LocomotionSettings` | `Resource` | Taban hız, ivmelenme, frenleme, dönüş hızı, hızlı koşu ve geri gitme çarpanları |
| `GroundMotion` | `RefCounted` | Saf matematik: istenen yön ve kalan mesafe → yatay hız |
| `NavigationMover` | `Node` (gövdenin alt düğümü) | Navigasyon yolları ve hareket komutları; gövdeyi hareket ettirmeden yatay hız döndürür |
| `NavigationMoverDrive` | `Node` (gövdenin alt düğümü) | `NavigationMover` üzerinde `CharacterDrive` adaptörü: hızı, bakış yönünü, hızlı koşuyu ve komutları gövdeye iletir |
| `GroundCharacter` | `CharacterBody3D` | Yerçekimi, zıplama, hızlı koşu, merdivenler, `move_and_slide()`, model dönüşü ve durum bildirimi; kendi `CharacterDrive` hareket kaynağını sorgular |

`GroundCharacter` düğümüne iki isteğe bağlı bileşen bağlanır: `Stamina` (hızlı koşu kaynağı) ve `LedgeGuard` (kenardan
düşme koruması). Bir `FallSettings` kaynağı aşağı doğru yerçekimini ve son düşüş hızını yapılandırır.
`CharacterMonitor`, canlı karakter durumunu ve son olayları metin olarak gösterir. `CharacterHover`, görsel modeli
yerden yüksekte süzerek taşır (bkz.
[CharacterHover: yerden yüksekte süzülme](characters.md#characterhover-yerden-yüksekte-süzülme)).

## Koşu hissi

- **Sabit ivmelenme ve frenleme:** Hız, `acceleration_time` ve `stop_time` değerlerine göre doğrusal değişir.
- **Taşmadan tam duruş:** Hedefe yaklaşırken hız `√(2 · braking · distance_left)` ile sınırlandırılır; böylece karakter
  hedef üzerinde durmak için gereken tam noktada frenlemeye başlar.
- **Hedef değiştirirken hız sıfırlanmaz:** Frenlerken yeni bir hedefe tıklamak mevcut hızı korur ve oradan yumuşakça
  ivmelenir.
- **Sınırlı dönüş hızı:** Koşarken gidiş yönü `turn_speed` hızıyla döner; `turn_slowdown` ise yön yetişene kadar hızı
  kısarak geniş savrulmalar yerine dar kavisler oluşturur.
- **Dururken anında dönüş:** `pivot_speed` altında karakter anında döner; böylece herhangi bir yöne başlarken gecikme
  veya kavis olmaz.
- **Acil frenleme:** Koşan bir karakterin hemen önüne yeni bir hedef konduğunda, zamanında durabilmek için frenleme
  `max_braking_multiplier` katına kadar artabilir.

## LocomotionSettings

Tablo, `gdscript/player/player_locomotion.tres` ile eşleşen betik varsayılanlarını listeler. Kahramanın kaynağını ayrı
tutmak, demonun ayarlarının diğer karakterleri etkilemeden oyuncunun hızlı koşu ve geri yürüme hızını değiştirmesini
sağlar.

| Özellik | Varsayılan | Anlam |
|---|---|---|
| `max_speed` | 5,5 m/sn | Taban koşu hızı |
| `acceleration_time` | 0,18 sn | Durgun durumdan `max_speed` hızına ulaşma süresi |
| `stop_time` | 0,22 sn | `max_speed` hızından durma süresi; fren mesafesi `max_speed × stop_time / 2` (~0,61 m) |
| `turn_speed` | 720°/sn | Gidiş yönü dönüş hızı. `OrbitCameraRig.sharp_turn_speed` değerini bunun yarısı veya daha düşük tutun (bkz. [Takip kipi](camera.md#takip-kipi)) |
| `turn_slowdown` | `0.75` | Dönerken hız azaltma: `0` tam hızı korur (geniş kavis), `1` 90° ve üzeri dönüşlerde sıfıra frenler |
| `pivot_speed` | 1 m/sn | Altında karakterin anında döndüğü hız |
| `max_braking_multiplier` | `3` | Öndeki yakın bir hedefte durmak için en fazla ek frenleme çarpanı |
| `sprint_speed_multiplier` | `1.5` | Hızlı koşarken taban hız çarpanı (varsayılan 8,25 m/sn); ivmelenme ve frenleme oranları değişmez |
| `backward_speed_multiplier` | `0.7` | Doğrudan geri geri giderken (hareket yönüne ters bakarken) hız çarpanı |

Hızlı koşu yalnızca hız üst sınırını yükselttiği için, tam hızlı koşudan durmak daha fazla mesafe kateder (5,5 m/sn'deki
~0,61 m'ye karşılık 8,25 m/sn'de ~1,36 m). Çok yakın öne tıklamak daha çabuk durmak için `max_braking_multiplier`
çarpanını devreye sokabilir.

Demoda `SettingsApplier`, kayıtlı ayarlardan `sprint_speed_multiplier` ve `backward_speed_multiplier` değerlerini
günceller. Demoyu editörde çalıştırırken değerleri canlı ayarlamak için **Scene** (Sahne) panelini açın, **Remote**
(Uzak) sekmesine geçin, `Hero/Character/NavigationMover` düğümünü seçin ve **Inspector** (Denetleyici) panelinde
`settings` kaynağını düzenleyin. `NavigationMover` kaynak alanlarını her fizik adımında (physics tick) okur, ancak
**Remote** (Uzak) düzenlemeleri kaydedilmez — ayarlanan değerleri `.tres` dosyanıza geri aktarın. Her karaktere bağımsız
çalışma zamanı ayarı vermek için ayrı bir `.tres` dosyası atayın veya **Inspector** (Denetleyici) içinde **Make Unique**
(Benzersiz Yap) seçeneğine tıklayın. Çalışma zamanında `mover.settings` kaynağını yeniden atamak bir sonraki fizik
adımında etkili olur; tek bir `.tres` kaynağı aynı türdeki tüm NPC'ler tarafından da paylaşılabilir.

## NavigationMover

Hareket eden gövdenin (herhangi bir `Node3D`, genellikle `CharacterBody3D`) doğrudan alt düğümü olmalıdır. İki hareket
kipini destekler:

- `move_to(point)`: engellerin etrafından bir `NavigationServer3D` yolunu izler ve yol sonunda tam olarak durur. Yol
  sonucu boşsa (fırınlanmış `NavigationMesh` bulunmayan dünyalar dâhil), hareket yönlendiricisi `point` noktasına
  doğrudan düz çizgi hareketine düşer.
- `steer(direction, facing = Vector3.ZERO)`: `stop()`, `halt()` veya `move_to()` çağrılana kadar yol bulma olmadan
  dünya yatay yönünde doğrudan koşar; engeller boyunca kayma fizik çarpışmalarına dayanır. Sıfır olmayan bir `facing`
  vermek karakterin hareket ederken o yöne bakmasını sağlar (yana adım veya geri geri gitme). Bu bakış yönü `stop()`
  sonrasında korunur ve `move_to()`, `facing` olmadan `steer()`, `halt()` veya `face()` ile temizlenir.

Gövde, her fizik adımında `move_and_slide()` öncesinde bir kez `compute_velocity(delta)` çağırır. `stop()` yumuşakça
frenler, `halt()` anında durdurur (örneğin sersemlemede) ve `face(direction)` duran bir karakterin gidiş ve bakış
yönünü anında çevirir (bir `GroundCharacter` ardından modelini `visual_turn_speed` ile döndürür; yalnızca
`GroundCharacter.teleport(position, facing)` modeli de anında çevirir). `reset(facing)`, `GroundCharacter.teleport()`
işleminin bir parçası olarak anında durma ve bakış sıfırlaması yapar.

Bir gövde kendi `NavigationMover` düğümüyle birlikte sahne ağacından ayrılıp yeniden girebilir: ağaç dışındayken hareket
yönlendiricisi hedefini koruyarak küresel navigasyon haritası aboneliğini bırakır; yeniden girdiğinde tekrar abone olur
ve bir sonraki hız adımında yolu mevcut dünyanın navigasyon haritasına göre yeniden kurar.

Her hareket komutu (`move_to()`, `steer()`, `stop()`, `halt()`, `face()`), adı ve en fazla iki vektörle
`command_given(command, first, second)` yayar (`steer` yön ve bakış taşır; `move_to` ve `face` bir vektör taşır; `stop`
ve `halt` hiç taşımaz; kullanılmayan vektörler `Vector3.ZERO` değerindedir ve `COMMANDS` argüman sayılarını listeler).
`apply_command(command, first, second)` bir komutu yeniden oynatır (`reset()` bir komut değildir).
`capture_state(into)` ve `restore_state(from)`, etkin yol dâhil tüm adım durumunu `MoverState` üzerinden anlık
görüntüler ve geri yükler (bkz. [Dışarıdan sürme ve yeniden oynatmalar](#dışarıdan-sürme-ve-yeniden-oynatmalar)).

| Özellik | Varsayılan | Anlam |
|---|---|---|
| `settings` | — | `LocomotionSettings`; atanmazsa `_ready()` içinde varsayılan bir örnek oluşturur |
| `use_navigation` | `true` | Navigasyon yollarını sorgular; `false` iken (veya navigasyon örgüsü yoksa) doğrudan noktaya gider |
| `navigation_layers` | `1` | Yol sorguları için izin verilen navigasyon katmanları |
| `waypoint_radius` | 0,4 m | Bir ara yol noktasının geçilmiş sayıldığı mesafe (daha büyük değerler köşeleri daha erken keser) |
| `arrive_distance` | 0,005 m | Yol sonunda tam duruşa oturma mesafesi (frenleme karakteri tam noktaya getirdiği için çok küçüktür) |
| `retarget_tolerance` | 0,1 m | Mevcut hedefe bundan daha yakın yeni hedeflerde yolu yeniden kurmayı atlar (`FOLLOW_POINT` basılı tutmaları için önemlidir) |
| `max_path_deviation` | 2 m | Rotayı yeniden kurmadan önce yoldan sapma mesafesi |
| `sprinting` | `false` | `sprint_speed_multiplier` çarpanını etkinleştirir. Gövdeye aittir: `NavigationMoverDrive` ile `GroundCharacter` kullanırken bunun yerine `GroundCharacter.sprint_requested` ayarlayın |

Sinyaller: `destination_changed(point)`, `path_changed`, `arrived`, `destination_cancelled` ve
`command_given(command, first, second)`.

`arrived`, karakter yolunun sonuna ulaştığında tetiklenir. Bir navigasyon yolu istenen koordinatlar yerine en yakın
erişilebilir noktada bitebileceğinden, tam koordinatlar önemliyse konumları karşılaştırın. Doğrudan yedek hareket
engellerden yalnızca çarpışma kaymasıyla kaçınır.

| Sorgu | Döndürdüğü |
|---|---|
| `is_moving()` | Etkin olarak bir hedefe veya yönlendirme doğrultusuna komut verilmişken `true` (hızı değil niyeti yansıtır: ivmelenme öncesi başlangıçta `true`, `stop()` sonrası frenlerken `false`) |
| `is_steering()` | `move_to()` yerine `steer()` ile hareket ederken `true` |
| `has_destination()`, `get_destination()` | Etkin bir `move_to()` hedefi olup olmadığı (varışa veya iptale kadar); o küresel hedef nokta |
| `get_distance_left()` | Geçerli yol boyunca `get_destination()` noktasına kalan yatay mesafe, m (etkin hedef yokken `0`). `move_to()` çağrısından hemen sonra, bir sonraki adım yeni yolu aramadan önce, yeni hedefe olan düz mesafe |
| `get_speed()` | Geçerli komut verilen yatay hız, m/sn |
| `get_heading()` | Birim yatay gidiş yönü (dururken son gidiş yönü) |
| `get_facing()` | İstenen yatay bakış vektörü: `get_heading()` veya `steer()` çağrısındaki açık `facing` |
| `get_body()` | Bu hareket yönlendiricisinin sürdüğü üst `Node3D` |
| `get_remaining_path()` | Navigasyon örgüsü yüksekliğinde, bir sonraki yol noktasından başlayarak kalan yol noktaları (doğrudan hareket sırasında boş) |

**Yatay yol noktası karşılaştırmaları:** Recast navigasyon örgüleri fiziksel zeminin kabaca iki hücre yüksekliği kadar
(burada ~0,05 m) üzerinde yüzer. Ayak konumuyla 3B mesafe karşılaştırmak sabit bir sapma oluşturur; bu nedenle
`NavigationMover`, `NavigationAgent3D` kullanmak yerine yol noktalarını doğrudan XZ düzleminde ilerletir.

**Geri hareket hız ölçeklemesi:** `steer()` açık bir `facing` aldığında, gidiş yönü `facing` yönüne zıtlaştıkça hız
yumuşakça düşer: doğrudan geri gitmek tam `backward_speed_multiplier` uygular, çapraz geri gitmek kısmi azaltma uygular
(`SIDESTEP` kipinde S + D %21 daha yavaştır) ve saf yana adım ceza almaz (bkz. [Girdi](input.md)).

## PatrolController: bir rotada yürüme

`PatrolController`, `NavigationMover` düğümüne komut vererek özerk bir karakteri seviyedeki bir `Path3D` rotası boyunca
yürütür (fizik hareketini yine gövdenin kendi betiği yapar). Rota boyunca denetleyici yol bulma olmadan ileri bakış
noktasına doğru yumuşakça yönlendirir, bu yüzden eğriyi yürünebilir alan içinden çizin; navigasyon yol bulması karakteri
başlangıç noktasından ilk yol noktasına ve döngü sonunda geri götürür. Demonun şövalyesi ve ada korucusu bunu kullanır
(bkz. [Yerler ve NPC'ler](world-and-navigation.md#yerler-ve-npcler)).

Rotayı seviyede (karakterin dışında) bir `Path3D` düğümüyle çizin. Karakter, nokta konumları, Bézier tutamaçları ve
eğrinin **Bake Interval** (varsayılan 0,2 m) ayarıyla belirlenen editördeki tam eğriyi (`PathFollow3D` ile eşleşen)
izler: boş tutamaçlar ve kısa **Bake Interval** ile düz bölümler, tutamaçları dışarı çekince yuvarlatılmış köşeler.
Devriye başladığında (`restart()` veya `enabled` etkinleştirildiğinde), fırınlanmış eğri boyunca her `sample_spacing`
aralığında yol noktaları örneklenir. Karakter çizgi boyunca `look_ahead` kadar ilerideki noktaya yönelerek virajları
yumuşatır ve son noktada tam durur. `return_to_start` etkinken başlangıç konumuna yol bularak döner, `cycle_wait` kadar
bekler ve tekrarlar (`repeat`); `return_to_start` kapalıyken son noktada bekler ve ilk noktaya yürür. Karakteri her
zaman çizili eğri üzerinde tutmak için ilk noktaya yerleştirin ve `Curve3D` üzerinde **Closed** seçeneğini açın.
Eğri düzenlemeleri bir sonraki devriye başlangıcında okunur. Betikler noktaları doğrudan `set_route_points()` ile de
verebilir; rota yoksa karakter yerinde bekler.

Doğrudan önünde duran başka bir karakter devriyeyi durdurur: algılama, gövdenin çarpıştırıcısının önünde
`blocking_distance` kadar uzanan ve her iki yana `blocking_angle` açılan fener biçimli bir ileri koridoru denetler
(yandaki veya arkadaki karakterler engellemez). Devriye yol noktasını atlamadan bekler ve yol açıldığında sürdürür.
`blocked_delay` boyunca kesintisiz engellenirse duruş başına bir kez `blocked_long_enough(blocker)` tetiklenir (demonun
şövalyesi bir altyazı repliği söyler). Engelleyen karakterleri algılamak için devriye gövdesinin çarpışma maskesi
onların fizik katmanını (demoda katman 2) içermelidir.

| Özellik | Varsayılan | Anlam |
|---|---|---|
| `character`, `mover` | — (üst gövde ve ilk `NavigationMover` alt düğümü) | Devriye atan `CharacterBody3D` ve doğrudan alt `NavigationMover` düğümü |
| `route` | — | İzlenecek seviye `Path3D` eğrisi |
| `sample_spacing` | 0,25 m | Rota boyunca örneklenen noktalar arasındaki en büyük aralık |
| `look_ahead` | 0,75 m | Rota boyunca ileri nişan mesafesi (büyük değerler köşeleri daha yumuşak döner) |
| `enabled` | `true` | `false` olduğu yerde durdurur; yeniden açmak mevcut konumdan yeni devriye başlatır |
| `repeat`, `return_to_start` | `true`, `true` | Döngüleri sürekli tekrarla; son noktadan sonra başlangıç konumuna dön |
| `cycle_wait` | 10 sn | Tamamlanan döngüler arasındaki oyun zamanı beklemesi |
| `waypoint_wait` | 0 sn | Her özgün `Path3D` kontrol noktasında bekleme süresi |
| `blocked_delay` | 6 sn | `blocked_long_enough(blocker)` yayılmadan önce kesintisiz engellenme süresi |
| `blocking_distance` | 1 m | Gövde önünde ileri algılama menzili |
| `blocking_angle` | 25° | İleri koridorun her iki yana açılan yarı açısı |

`NavigationMover.use_navigation` etkinken devriye, navigasyon haritası hazır olana kadar `State.WAITING_FOR_NAVIGATION`
durumunda bekler. `stop()` karakteri anında durdurur ve `enabled` değerini kapatır.

Sinyaller: `state_changed(state, previous)` (`PatrolController.State` değeri `IDLE`, `WAITING_FOR_NAVIGATION`, `MOVING`,
`BLOCKED` ve `WAITING` arasında değiştiğinde), `cycle_completed` (her turdan sonra) ve `blocked_long_enough(blocker)`
(`blocked_delay` sonrasında duruş başına bir kez). Sorgular: `get_state()`, `get_blocker()` (şu anda devriyeyi
engelleyen `CharacterBody3D` veya `State.BLOCKED` dışında `null`), `get_waypoint_index()`, `get_completed_cycles()` ve
`get_blocked_time()`.

Demonun `PatrolActor` sahnesi (`gdscript/npc/patrol_actor.tscn`), bu denetleyiciyi değiştirilebilir model, baş üstü
etiket ve engelleyene bakma tepkisiyle (`state_changed` üzerinde `get_blocker()` yönüne yumuşakça dönerek) sarar: bir
seviyede örneklendirin ve **Inspector** (Denetleyici) içinde **Route** atayın (bkz.
[Devriyeler](../editor_authoring.md#devriyeler)).

## CharacterDrive: karaktere ne yön verir

`GroundCharacter` düğümünün `NavigationMover` düğümüne doğrudan bağımlılığı yoktur. Her fizik adımında kendi `drive`
hareket kaynağından (bir `CharacterDrive`) yatay hız ve bakış yönü ister; ardından yerçekimini, zıplamayı, hızlı
koşuyu, merdivenleri, kenar sınırlamasını ve `move_and_slide()` çağrısını kendisi yapar. Bir hareket kaynağı gövdeyi
hiçbir zaman hareket ettirmez; bu da `ground_character` eklentisinin `click_to_move` olmadan veya herhangi bir özel
denetleyiciyle çalışmasını sağlar.

Yerleşik hareket kaynağı `NavigationMoverDrive` (`addons/iso_orbit/adapter_click_to_move_to_ground_character/`)
sınıfıdır: `GroundCharacter` altında `NavigationMover` yanına yerleştirin ve `mover` özelliğini o hareket
yönlendiricisine bağlayın. Oyuncu girdisi ve yapay zekâ doğrudan `NavigationMover` düğümüne komut vermeyi sürdürür.
`NavigationMoverDrive` hızı, bakış yönünü ve komutları `GroundCharacter` düğümüne iletir, `mover.sprinting` değerini
eşzamanlar ve animasyon karışımları için koşu/hızlı koşu hız sınırlarını sağlar. Eksik veya yanlış konumlu `mover`
bağlantıları **Scene** (Sahne) panelinde yapılandırma uyarısı gösterir.

Özel bir hareket kaynağı (araç, ray veya özel yapay zekâ yönlendirmesi gibi) `CharacterDrive` sınıfını genişletir ve
şunları uygular:

| Yöntem | `GroundCharacter` tarafından beklenen sözleşme |
|---|---|
| `compute_velocity(delta)` | Her fizik adımında hareketten önce bir kez çağrılır: istenen yatay hızı (m/sn) döndürür |
| `get_facing()` | İstenen model bakış yönü (birim yatay vektör) |
| `is_moving()` | Karaktere etkin olarak hareket komutu verilip verilmediği (hızlı koşu yalnızca `true` iken devreye girer) |
| `set_sprinting(sprinting)` | Karakterin hızlı koşu kararını uygular (`GroundCharacter` tarafından istek, `can_sprint` ve dayanıklılığa göre belirlenir) |
| `get_run_speed()`, `get_sprint_speed()` | `get_locomotion_blend()` içinde `1` ve `2` değerlerine karşılık gelen başvuru koşu ve hızlı koşu hızları (m/sn) |
| `stop()` | Olduğu yerde yumuşak duruş (örneğin ağ girdisi durduğunda) |
| `reset(facing)` | Anında durma ve gidiş/bakış yönü sıfırlaması (`teleport()` parçasıdır, komut olarak yayılmaz) |
| `get_commands()`, `apply_command(command, first, second)` | `command_given` ile eşleşen komut argüman sayısı haritası (komut başına 0, 1 veya 2 vektör); bir komutu yeniden oynatır |
| `create_state()`, `capture_state(into)`, `restore_state(from)`, `notify_replayed(before)` | Özel bir `CharacterDriveState` üzerinden anlık görüntü alma ve sinyal uzlaştırma (bkz. [Dışarıdan sürme ve yeniden oynatmalar](#dışarıdan-sürme-ve-yeniden-oynatmalar)) |
| `set_replaying(replaying)` | Geri alma (rollback) yeniden oynatması sırasında hareket kaynağında ve alt bileşenlerinde ara sinyalleri bastırır |

Tam anlık görüntü durumuna sahip en küçük özel `CharacterDrive` örneği için `tests/drive_checks.gd` dosyasına bakın.

## GroundCharacter

Karakter gövdesini hareket ettiren tek düğümdür. Her fizik adımında hızlı koşu durumunu günceller, `drive` kaynağından
yatay hızı okur, zıplama ve yerçekimini (veya `FallSettings`) uygular, `LedgeGuard` bileşeninin yatay hızı
kısıtlamasına izin verir, öncesinde merdiven çıkma ve sonrasında merdiven inme ile `move_and_slide()` çalıştırır, görsel
dönüşü `drive.get_facing()` yönüne günceller ve durum sinyallerini yayar.

**Inspector** (Denetleyici) panelinde özellikler üst düzey başvuruların ardından **Ground**, **Jump and fall**,
**Sprint** ve **Steps** gruplarına ayrılır:

| Grup | Özellik | Varsayılan | Anlam |
|---|---|---|---|
| | `drive` | — | Gerekli `CharacterDrive` (genellikle `NavigationMover` yanında `NavigationMoverDrive`). Kaldırılan `mover` özelliğine başvuran 2.0 öncesi sahneler çalışma zamanı hatası yazar ve editör uyarısı gösterir |
| | `visual` | — | Gövdeye göre `drive.get_facing()` yönüne döndürülen model kapsayıcısı (ön yön −Z'dir) |
| | `visual_turn_speed` | 1080°/sn | Görsel dönüş hızı |
| | `simulation_mode` | `AUTOMATIC` | Adımları kimin ilerlettiği: `AUTOMATIC`, `MANUAL` (`simulate()`) veya `REPLICA` (`show_state()`). Bkz. [Dışarıdan sürme ve yeniden oynatmalar](#dışarıdan-sürme-ve-yeniden-oynatmalar) |
| **Ground** | `max_step_height` | 0,3 m | Zıplamadan çıkılan ve yerden kesilmeden inilen en yüksek basamak (`0` basamak çıkışını kapatır) |
| **Ground** | `ledge_guard` | — | İsteğe bağlı `LedgeGuard` alt düğümü; olmazsa karakter her yükseklikten yürüyüp düşebilir |
| **Jump and fall** | `can_jump` | `true` | Zıplamaya izin verir; `false` iken `jump()` hiçbir şey yapmaz |
| **Jump and fall** | `jump_height` | 1 m | Sıçrama anına göre en yüksek ayak yüksekliği |
| **Jump and fall** | `coyote_time` | 0,1 sn | Kenardan ayrıldıktan sonraki zıplama payı (coyote time) |
| **Jump and fall** | `jump_buffer_time` | 0,12 sn | Yere inmeden hemen önce basılan zıplamayı kuyruğa alma süresi (zıplama arabelleği) |
| **Jump and fall** | `gravity_scale` | `3` | Zıplama yükselmesinde ve `fall` ile geçersiz kılınmadıkça inişte yerçekimi çarpanı (RPG koşu hızlarında havada süzülen düşüşleri önler: 1,6 m düşüş 0,57 sn yerine 0,33 sn sürer) |
| **Jump and fall** | `fall` | — | Aşağı doğru ivmeyi ve en yüksek hızı şekillendiren isteğe bağlı `FallSettings` (bkz. [Düşüş](#düşüş)) |
| **Jump and fall** | `landing_min_speed` | 2,5 m/sn | `landed` yaymak için en düşük aşağı hız (daha yavaş temaslar yalnızca `touched_floor` yayar) |
| **Sprint** | `can_sprint` | `true` | Hızlı koşuya izin verir; hızlı koşu ortasında kapatmak yumuşakça koşu hızına frenler |
| **Sprint** | `stamina` | — | İsteğe bağlı `Stamina`; olmazsa hızlı koşu hiç tükenmez |
| **Sprint** | `sprint_tires` | `true` | Hızlı koşunun dayanıklılık harcayıp harcamadığı |
| **Sprint** | `sprint_duration` | 5 sn | Dolu bir dayanıklılık çubuğunun yettiği saniye (saniyede `max_value / sprint_duration` harcar) |
| **Steps** | `steps_enabled` | `true` | `stepped` sinyallerini ve yürüyüş döngüsü takibini etkinleştirir (bacağı olmayan karakterler için kapatın) |
| **Steps** | `stride_length` | 1,5 m | Ardışık ayak sesleri arasındaki yer mesafesi |
| **Steps** | `first_step_distance` | 0,3 m | Durgun durumdan ilk ayak sesine kadar olan yer mesafesi |

En dik yürünebilir eğim `CharacterBody3D.floor_max_angle` (**Inspector** (Denetleyici) → **CharacterBody3D → Floor → Max
Angle**, varsayılan 45°) özelliğidir. Daha dik yüzeyler hareket, merdivenler ve `LedgeGuard` için duvar gibi davranır.
`up_direction` her zaman `Vector3.UP` (+Y) olarak kalmalıdır.

Kapsülü yeniden boyutlandırırken veya seviye merdivenlerini değiştirirken şu dört ayarı birlikte düzenleyin:
`max_step_height` en az merdivenleriniz kadar yüksek, `LedgeGuard.max_drop` en az `max_step_height` kadar yüksek,
`NavigationMesh` **Agents → Max Climb** geçilebilir basamak yüksekliğiyle eşleşen (ardından yeniden fırınlayın) ve
basamak inerken `stair_taken` olayları istiyorsanız `floor_snap_length` değeri `max_step_height` değerinden kısa
olmalıdır. Demo 1,8 m × 0,35 m yarıçaplı kapsül, 0,3 m `max_step_height`, 0,5 m `LedgeGuard.max_drop` ile 0,3 m **Max
Climb** ve 0,025 m **Cell Height** ayarlı `NavigationMesh` kullanır (bkz.
[Fizik katmanları ve navigasyon](world-and-navigation.md#fizik-katmanları-ve-navigasyon)).

Gövde bir seviyede döndürülmüş olarak başlayabilir (örneğin editörde yerleştirilmiş bir NPC veya döndürülmüş bir
`PlayableHero`): `GroundCharacter` yalnızca `visual` düğümünü gövdeye göre döndürür ve ilk gidiş yönünü gövdenin −Z
ekseninden alır. Sonrasında `teleport(position, facing)` veya `NavigationMover.face()` bakış yönünü günceller.

Yardımcı bileşenler `steps_enabled` özelliğini değiştirmeden `set_steps_suppressed(self, true)` ile ayak seslerini
geçici olarak bastırabilir ve `false` ile bırakabilir (`CharacterHover` süzülürken bunu kullanır). Adımlar yalnızca
`steps_enabled` değeri `true` iken ve hiçbir bileşen bastırma tutmuyorken sayılır (`is_counting_steps()`). Serbest
bırakılan bileşenler bastırmalarını bir sonraki adımda otomatik bırakır. Düşüş geçersiz kılmaları da aynı sahiplik
modelini izler (bkz. [Düşüş](#düşüş)).

Kurulum hataları ağaca girişte uyarı yazdırır ve `get_setup_warnings()` ile okunabilir: `ledge_guard` gövdenin alt
düğümü değilse, `LedgeGuard.max_drop < max_step_height`, `floor_snap_length >= max_step_height`, `can_jump` etkinken
sıfır `jump_height` veya `gravity_scale`, `fall.max_speed < landing_min_speed` veya +Y olmayan `up_direction`. Eksik
`drive` veya yanlış yapılandırılmış `NavigationMoverDrive` ayrıca **Scene** (Sahne) panelinde canlı yapılandırma
uyarısı gösterir.

Hızlı koşu istemek için `sprint_requested = true` yapın ve zıplamak için `jump()` çağırın (oyuncu için bunu
`CharacterActionInput` yapar; yapay zekâ aynı API'yi çağırabilir).

`teleport(position, facing)` karakteri anında yeni konuma taşır (doğuş noktasına veya başka bir seviyeye gibi): hareket
kaynağını sıfırlar (`CharacterDrive.reset()`; bir `NavigationMoverDrive` için `NavigationMover.reset()`), `LedgeGuard`
sıfırlar, hızı/ivmeyi/dönüş hızını sıfırlar, fizik ara değerlemesini sıfırlar (`CharacterHover` dâhil oturtarak),
arabelleğe alınmış zıplamaları temizler ve `facing` verildiyse hem karakteri hem `visual` düğümünü anında çevirir.
Dayanıklılık ve yerde olma durumu korunur, dolayısıyla hedef konumlar zeminde olmalıdır. Son olarak kameraların ve
izlerin yeni yere oturması için `teleported` tetiklenir. Işınlanma `command_given` üzerinden yayılmaz: örneğin bir ağ
oyununda karakterleri ait oldukları yere sunucu koyar, oyuncuların oyunları da onu izler.

Godot'nun fizik sunucusu kinematik gövde konumlarını bir sonraki fizik adımında güncellediği için, fizik sorguları o
adıma kadar ışınlanan gövdeyi eski konumunda bulur. Yeni doğan karakterleri sahne ağacına ekledikten sonra ışınlamak
yerine eklemeden önce hedef konumlarına yerleştirin. Aynı karede ışınlanan birkaç karakter de o adıma kadar fizik
sorgularında birbirini görmez.

`GroundCharacter.teleport()` oyuncu girdisini veya kamera durumunu değiştirmez. Oyuncu kahramanı için etkin fare
girdisini de iptal edip kamerayı oturtan `PlayableHero.teleport()` veya `PlayableHero.place_at()` çağırın (bkz.
[Oynanabilir kahraman](levels.md#oynanabilir-kahraman)). `GroundCharacter.teleport()` doğrudan çağrılırken önce
`PointClickMoveInput.cancel()` çağırın ve `teleported` sinyalini `OrbitCameraRig.snap()` yöntemine bağlayın.

`Engine.time_scale` değeri `0` iken fizik adımları `delta = 0` ile sürmeye devam eder ve karakter donar: konum,
`get_move_velocity()`, durum, yürüyüş fazı, `CharacterHover` ve `HandSway` değerlerini korurken ivme ve dönüş hızı `0`
bildirir. Zaman yeniden aktığında her şey aynı değerlerden devam eder. Donmuşken gelen girdiler yine de karaktere ulaşır
(hızlı koşu istekleri ve yerden zıplamalar işlenir); duraklatılmışken girdi engellenmek isteniyorsa
`PlayableHero.controls_enabled = false` yapın.

### Karakterin bildirdikleri

Animasyonların, görsel efektlerin, sesin ve arayüzün ham hızdan karakter durumu çıkarması gerekmez. Ayrık olaylar
sinyallerle gelir; sürekli değerler her karede veya fizik adımında sorgu yöntemleriyle okunur.

| Sinyal | Ne zaman tetiklenir |
|---|---|
| `state_changed(state, previous)` | `get_state()` değişti. O adımın diğer tüm sinyallerinden sonra, fizik adımının sonunda yayılır |
| `stepped(sprinting)` | Bir ayak yere değdi (`get_step_foot()` hangisi olduğunu söyler): yerde katedilen her `stride_length` mesafede bir, ilk adım durgun durumdan `first_step_distance` sonra. Adımlar zamanı değil mesafeyi izler: koşarken ~3,7 adım/sn, hızlı koşarken 5,5 adım/sn; duvara takılıyken veya havadayken hiç olmaz |
| `jumped` | Karakter yerden iterek sıçradı; `left_floor` aynı fizik adımında daha sonra tetiklenir |
| `left_floor` | Karakter zıplama veya kenardan yürüme sonrası havalandı. `max_step_height` içinde bir basamaktan inmek bunu tetiklemez |
| `touched_floor(fall_speed)` | Karakter herhangi bir havada kalma aralığından sonra yere döndü (her `left_floor` için bir kez); `fall_speed` temas anındaki aşağı hızdır, m/sn |
| `landed(impact_speed)` | `landing_min_speed` veya daha hızlı bir `touched_floor` olayı: küçük bir temas değil, sert bir iniş |
| `sprint_changed(sprinting)` | Hızlı koşu başladı (`true`) veya bitti (`false`) |
| `stair_taken(height)` | Karakter bir basamağa adım attı: `height` metre cinsinden zeminden zemine yükseklik farkıdır (yukarı pozitif, aşağı negatif; demoda ±0,2 m), adım sonunda `state_changed` öncesinde yayılır. Kapsül tabanının doğal olarak üzerinden yuvarlanabileceği kadar alçak (`radius × (1 − cos floor_max_angle)`, burada 0,1 m) veya `floor_snap_length` ile inilen basamaklar bunu yaymaz |
| `teleported` | İzleyicilerin (kameralar, izler) harita boyunca ara değerleme yapmak yerine yeni konuma anında oturması için `teleport()` sonunda yayılır |
| `command_given(command, first, second)` | Bir komut verildi: `jump()` veya bir hareket kaynağı komutu (`CharacterDrive.command_given`, `NavigationMoverDrive` üzerinden `NavigationMover` komutlarını iletir), adı ve en fazla iki vektör taşır (bkz. [Dışarıdan sürme ve yeniden oynatmalar](#dışarıdan-sürme-ve-yeniden-oynatmalar)) |

| Durum (`GroundCharacter.State`) | Anlam |
|---|---|
| `IDLE` | Yerde ve duvara doğru iterken dâhil `IDLE_SPEED` (0,1 m/sn) altında hareket ediyor |
| `RUNNING` | Yerde, `IDLE_SPEED` veya üzerinde hareket ediyor, hızlı koşmuyor |
| `SPRINTING` | Yerde ve hızlı koşuyor |
| `JUMPING` | Zıplama sonrası havada, tepe noktasına kadar yukarı doğru hareket ediyor |
| `FALLING` | Zıplama tepesinden sonra veya bir kenardan düşerek havada aşağı doğru hareket ediyor |

| Sorgu | Döndürdüğü |
|---|---|
| `get_state()` | Geçerli `GroundCharacter.State` değeri |
| `get_move_velocity()`, `get_move_speed()` | Gövdenin gerçekte katettiği yatay hız vektörü ve sürat (m/sn). `CharacterBody3D.get_real_velocity()` yönteminden farklı olarak merdiven çıkış hareketini de içerir ve `Engine.time_scale` değeri `0` iken son değerini korur |
| `get_locomotion_blend()` | Normalize 1B animasyon karışımı: ayarlanan hız değerlerinden bağımsız olarak dururken `0` (`IDLE_SPEED` altı), taban koşu hızında `1`, tam hızlı koşu hızında `2` |
| `get_local_movement()` | Modelin yerel yatay düzleminde 2B animasyon karışımı: `x` sağa (negatif sola), `y` ileri (negatif geri), vektör uzunluğu `get_locomotion_blend()` değerine eşittir. Örnekler: koşu `(0, 1)`, hızlı koşu `(0, 2)`, sağa yana adım `(1, 0)`, sola yana adım `(−1, 0)`, ileri-sol `(−0.71, 0.71)`, geri gitme `(0, −0.7)` |
| `get_local_acceleration()` | Aynı yerel eksenlerde yatay ivmelenme, frenleme ve dönüş eylemsizliği (m/sn²; `y > 0` ivmelenme, `y < 0` frenleme, `x < 0` sola dönüş). Sürülen hızdan hesaplandığı için basamaklar sıçrama yapmaz ve duvar çarpışmaları kirletmez |
| `get_turn_rate()` | Modelin açısal dönüş hızı (rad/sn): sola dönerken pozitif, sağa dönerken negatif |
| `get_air_time()` | Havada geçirilen saniye; yerdeyken `0` |
| `get_step_phase()` | Ondalıklı sayı olarak birikimli adım sayısı: her adımda tam sayılar oluşur; kesirli kısım adımlar arasında mesafeyle doğrusal artar |
| `get_gait_cycle()` | `[0, 1)` aralığında iki adımlı yürüyüş döngüsü: sol ayak yere değdiğinde `0`, sağ ayak yere değdiğinde `0.5` |
| `get_step_foot()` | En son adımın ayağı: `Foot.LEFT` veya `Foot.RIGHT` (duruşlar boyunca da sırayla değişir) |
| `is_sprinting()`, `is_exhausted()`, `get_jump_speed()` | Hızlı koşunun etkin olup olmadığı; dayanıklılığın tükenip tükenmediği; bir zıplamanın yukarı kalkış hızı (m/sn) |
| `is_on_ground()` | Son fizik adımındaki yerde olma durumu veya bir ağ kopyasındaki (network replica; `SimulationMode.REPLICA`) eşlenen zemin bayrağı. Ağ kopyalarında da çalışması için görsellerde, seste ve arayüzde `is_on_floor()` yerine bunu tercih edin |
| `get_ground_normal()`, `get_ground_angle()` | Ayakların altındaki yüzey normali (havadayken `Vector3.ZERO`) ve radyan cinsinden eğim açısı (düz zeminde veya havadayken `0`). Hem simüle edilen karakterlerde hem ağ kopyalarında çalışır |
| `get_ground_height(point, above, below)` | `point` altındaki üzerinde durulabilir zemin yüksekliği (m); gövdenin çarpışma maskesine karşı `point` noktasının `above` m üstünden `below` m altına tek ışın kullanarak `up_direction` boyunca ölçülür. Durulabilir zemin bulunamazsa veya ışın geometri içinde başlarsa `NAN` döndürür |
| `get_ground_surface(point, above, below)` | `get_ground_height()` ile aynı ışın atımı; bir `GroundSurface` (`position`, `height`, `normal`, `collider`, `get_slope_angle()`) veya `null` döndürür |
| `is_counting_steps()` | `steps_enabled` değeri `true` iken ve şu anda hiçbir bileşen adımları bastırmıyorken `true` |
| `get_fall_settings()` | Etkin `FallSettings`: en yüksek öncelikli geçersiz kılma (eşitlikte en yeni), yoksa `fall`, o da yoksa sınırsız `gravity_scale` için `null` |

Yaygın görevler için hangi API kullanılmalı:

- **Hareket animasyon karışımları:** `get_locomotion_blend()` değerini bir `BlendSpace1D` düğümüne (`0`, `1`, `2`
  noktaları), yana adım ve geri gitmeyi desteklerken `get_local_movement()` değerini bir `BlendSpace2D` düğümüne verin.
- **Hıza bağlı görsel efekt ve ses:** `CharacterBody3D.get_real_velocity()` yerine `get_move_velocity()` kullanın.
  `get_real_velocity()` her basamak çıkışında (`GroundCharacter` gövdeyi `move_and_slide()` dışında konumlandırdığı
  için) düşer ve `Engine.time_scale` değeri `0` olduğunda `NAN` (`0 / 0`) olur.
- **İkincil eylemsizlik** (eldeki eşyalar, eğilen modeller, pelerinler): `get_local_acceleration()` okuyun.
- **Dönüş eğilmesi ve yerinde dönüş:** `get_turn_rate()` okuyun. Bir açı değil açısal hız olduğu için dönüş sırasında
  adımdan adıma değişir ve bakış yönü yetişince `0` değerine düşer — bir pozu sürmeden önce yumuşatın.
- **Kısa düşüş ile tam düşüş:** Kısa kenarlarda düşüş animasyonlarını atlamak veya iniş şiddetini düşüş süresine göre
  ölçeklemek için `get_air_time()` okuyun.
- **`touched_floor` ile `landed`:** Havada animasyon durumlarından her zaman `touched_floor` ile çıkın (her `left_floor`
  için garantilidir); `landed` sinyalini iniş sesi, kamera sarsıntısı veya çömelme toparlanması gibi sert darbelere
  ayırın.
- **Ayak izleri, toz ve ayak bazlı ses:** Bir `stepped` işleyicisi içinde `get_step_foot()` değerine bakın.
- **Ayak sesi malzemeleri, eğim hizalaması ve ayak IK:** `get_ground_normal()`, `get_ground_angle()` veya (çarpılan
  `collider` nesnesini de döndüren ve ağ kopyalarında da aynı çalışan) `get_ground_surface()` kullanın.
- **Merdiven sesi veya basamak vurguları:** `stair_taken(height)` sinyaline bağlanın. Tırmanışı yumuşatmak için
  kullanmayın — sinyal tetiklendiğinde gövde zaten basamağın üzerindedir.

Adımlar devre dışı veya bastırılmış olduğunda (`is_counting_steps()` değeri `false` döndürdüğünde), `stepped`
tetiklenmez ve `get_step_phase()`, `get_gait_cycle()` ile `get_step_foot()` son değerlerinde donar; bacak animasyonları
bu durumda bunları izlememelidir. Koşma, zıplama ve merdiven çıkma değişmeden sürer.

`HandSway` asa hareketini `get_step_phase()` ile sürer; iskelet animasyonları aynı kalıbı izleyebilir. Bir
`AnimationTree` düğümünü sürmenin standart yolu, her karede sorgulardan karışım parametrelerini güncellemek ve
sinyallerden durum geçişlerini tetiklemektir:

```gdscript
@export var character: GroundCharacter
@export var tree: AnimationTree


func _ready() -> void:
	character.state_changed.connect(_on_state_changed)
	character.landed.connect(func(_speed: float) -> void:
		tree.set("parameters/land/request", AnimationNodeOneShot.ONE_SHOT_REQUEST_FIRE))


func _process(_delta: float) -> void:
	# 0'da durma, 1'de koşu, 2'de hızlı koşu olan BlendSpace1D; yana adımlar için BlendSpace2D ve get_local_movement().
	tree.set("parameters/ground/blend_position", character.get_locomotion_blend())


func _on_state_changed(state: GroundCharacter.State, _previous: GroundCharacter.State) -> void:
	var in_air := state == GroundCharacter.State.JUMPING or state == GroundCharacter.State.FALLING
	var playback: AnimationNodeStateMachinePlayback = tree.get("parameters/playback")
	playback.travel("air" if in_air else "ground")
```

Ayak kaymasını önlemek için koşu döngüsünü geçen süre yerine mesafeyle sürün: animasyonu `get_gait_cycle()` ile klip
uzunluğunun çarpımına konumlandırın (`AnimationTree` içinde bir `TimeSeek` düğümü veya `seek()` ile güncellenen
duraklatılmış bir `AnimationPlayer` yoluyla). Döngüyü sol ayak `0` anında yere basacak biçimde hazırlayın.

### CharacterMonitor: metin olarak durum

Animasyon ayarı veya hata ayıklama için bir `GroundCharacter` düğümünün canlı sorgularını ve son sinyallerini gösteren
bir `Label`. Yalnızca yukarıdaki genel sinyalleri ve sorguları okuduğundan (eğim değerlerinin ağ kopyalarında da
çalışması için `get_ground_angle()` dâhil), betiği aynı zamanda çalışan bir entegrasyon örneği işlevi görür. Çalışma
zamanında `character` özelliğini yeniden atamak önceki karakterin bağlantısını keser, olay günlüğünü temizler ve
yenisine bağlanır. Demo aynı durumu bunun yerine bir hata ayıklama paneliyle gösterir (`get_debug_facts()` ve
`get_debug_log()` ile beslenen `DebugPanels/Dock/CharacterState`); panel
**Ayarlar (F10) → Arayüz → Karakter durumu ve olaylar** üzerinden açılıp kapatılır. Ağ demosu, Tab izlenen oyuncular
arasında geçiş yaptığında paneli izlenen oyuncuya yöneltir.

```
Koşuyor
Hız 5.5 m/sn · karışım 1.00
İleri +1.00 · sağa +0.00
Dönüş +0°/sn
Yerde · eğim 0°
Adım 38 · sol ayak · döngü 0.03
Dayanıklılık %100

11.83 sn  Zıplıyor → Düşüyor
12.08 sn  7.8 m/sn hızla yere değdi
12.08 sn  7.8 m/sn hızla iniş
12.08 sn  Düşüyor → Koşuyor
12.35 sn  adım, sağ ayak
12.62 sn  adım, sol ayak
```

Satır satır:

1. `get_state()` üzerinden geçerli durum.
2. Gerçek yatay hız (`get_move_speed()`) ve 1B karışım (`get_locomotion_blend()`).
3. Yerel hareket (`get_local_movement()`): ileri `+1.00` tam koşu, `−0.70` geri gitme; sağa `−1.00` sola yana adımdır.
4. Derece/saniye cinsinden model dönüş hızı (`get_turn_rate()`, sola pozitif); hizalandıktan sonra `0` değerine döner.
5. Eğim açısıyla (`get_ground_angle()`) yerde olma durumu veya havada kalma süresi ve dikey hız.
6. Adım sayısı, son ayak (`get_step_foot()`) ve yürüyüş döngüsü (`get_gait_cycle()`) veya bastırılmışsa "Adım yok".
7. Dayanıklılık yüzdesi ve hızlı koşu kilitliyken "tükendi" etiketi.

Durum satırlarının altında en son olaylar en eskiden yeniye doğru geçen zaman damgalarıyla sıralanır. Görünürken
etiket metnini her karede yeniden oluşturur; gizliyken metin biçimlendirmesini atlar ama olayları arabelleğe almayı
(ve `log_events` değeri `true` iken yazdırmayı) sürdürür.

| Özellik | Varsayılan | Anlam |
|---|---|---|
| `character` | — | İzlenecek `GroundCharacter` (atanmazsa üst düğüm; çalışma zamanında güvenle değiştirilebilir) |
| `history_size` | `6` | Durum satırlarının altında gösterilen son olay sayısı (`0` günlüğü gizler) |
| `log_events` | `false` | Her olayı zaman damgası ve karakter adıyla **Output** (Çıktı) paneline de yazdırır |
| `include_steps` | `true` | Sık oluşan `stepped` ve `stair_taken` olaylarını da içerir |

Yöntemler: `get_text_now()`, `get_state_lines()`, `get_event_lines()`, `get_state_name(state, translated)`. Ekrandaki
metinler yerelleştirme için `tr()` üzerinden geçer; **Output** (Çıktı) günlükleri İngilizce kalır.

### Merdivenler ve eğimler

**Eğimler** doğal olarak `move_and_slide()` tarafından işlenir: gövde `floor_max_angle` açısına kadar yüzeylere tırmanır
ve daha dik duvarlarda durur. `floor_constant_speed` etkinken (demoda olduğu gibi), rampalarda koşu hızı sabit kalır.

**Merdivenler:** Bir kapsül doğal olarak yalnızca `radius × (1 − cos floor_max_angle)` yüksekliğine kadar (0,35 m
kapsül için 0,1 m) kenarların üzerinden yuvarlanır. `max_step_height` yüksekliğine kadar daha yüksek basamaklar açıkça
işlenir:

- **Yukarı basamak:** Yatay hareket (5 cm ileriden yoklanır) yürünemeyecek kadar dik bir duvarla karşılaştığında
  `GroundCharacter` bir basamak sınar: (varsa tavanla sınırlı olarak) `max_step_height` kadar yukarı kaldırır, adımın
  hareketi kadar ileri kaydırır ve yürünebilir bir yüzeye aşağı oturtur. Bir ışın, iniş yüksekliğinin ayakların en
  fazla `max_step_height` üzerinde olduğunu doğrular; böylece 0,4 m bir blok veya dik eğim reddedilir. Gövde,
  `move_and_slide()` oturtmadan önce basamağın üzerine çıkar.
- **Aşağı basamak:** Fizik adımından önce yerdeyse ve zıplamadan adım sonrasında havadaysa, aşağı yönlü bir denetim
  gövdeyi `max_step_height` içindeki durulabilir zemine oturtarak `left_floor` ve düşüşü önler.
- İşlenen her basamak, zeminden zemine farkla `stair_taken(height)` yayar (demonun merdivenlerinde yukarı +0,2 m, aşağı
  −0,2 m).
- Yuvarlak kapsül tabanı basamak kenarına geçmeden hemen önce yürünemez bir açıyla temas ettiğinden, yukarı basamak
  yoklaması 2 cm aralıklarla ileri ilerler ve gövdeyi nominal adım mesafesinin birkaç santimetre ilerisine koyar.

Her basamak kenarı geçmek için kabaca bir fizik adımı sürer ve `get_move_speed()` değerini kısa süreliğine ~%70'e
düşürür (`HandSway`, `get_local_acceleration()` okuduğu için etkilenmez). Uzun merdivenler için görünmez bir rampa
çarpıştırıcısı en pürüzsüz hareketi verir.

Fiziksel olarak gövde anında yükselir (0,2 m basamakta temas adımında ~0,1 m ve sonraki iki-üç adımda kalanı). Fizik
ara değerlemesi bunu karelere yayarak ekranda kısa bir dikey basamak bırakır; `CharacterHover` modeli merdivenlerde
yumuşakça kaydırır ve `OrbitCameraRig.height_follow_time` (demoda 0,15 sn; bkz.
[Kamera özellikleri](camera.md#özellikler)) dikey kamera hareketini yumuşatır.

Navigasyon örgüsünü yürünebilir basamak yükseklikleriyle hizalı tutun: demoda **Agents → Max Climb** değeri 0,3 m olup
`max_step_height` ile eşleşir (bkz.
[Fizik katmanları ve navigasyon](world-and-navigation.md#fizik-katmanları-ve-navigasyon)).

### Zıplama

Kalkış hızı `v = √(2·g·h)` formülüyle hesaplanır. Kalkış adımında (kenardan ayrıldıktan sonraki zıplama payı (coyote
time) zıplamaları dâhil), gövde o adımda ek yerçekimi uygulanmadan `v − g·dt/2` alır; bu da sonraki her adımı kesin
parabol üzerine yerleştirir ve tepe yüksekliğini fizik adım hızından bağımsız kılar (düz `v`, `v·dt/2` kadar taşarak
60 Hz'de 1 m yerine 1,064 m'ye ulaşırdı). Demoda `gravity_scale = 3` ile 1 m zıplama 0,52 sn sürer.

Havadayken yatay yönlendirme normal biçimde sürer. `LedgeGuard` zıplamaları hiçbir zaman engellemez — bir kenardan
zıplamak kasıtlı kabul edilir.

### Düşüş

Zıplama tepesinden veya bir kenardan sonraki aşağı hareket bir `FallSettings` kaynağını izler — ya
`GroundCharacter.fall` ya da etkin bir bileşen geçersiz kılması. Zıplama yükselmesi her zaman `gravity_scale` kullanır,
dolayısıyla düşüş ayarlarından bağımsız olarak `jump_height` sabit kalır. `FallSettings` olmadan yerçekimi hız sınırı
olmaksızın `gravity_scale` ile tekdüze ölçeklenir. `FallSettings` ile yatay alan yerçekimi yine normal uygulanır ve
yukarı yönlü yerçekimi (yukarı hava akımı gibi) değiştirilmez.

| Özellik | Varsayılan | Anlam |
|---|---|---|
| `gravity_scale` | `0` | Aşağı doğru yerçekimi çarpanı (düşük değerler zıplama yükselmesinden daha yavaş alçalır). `0` karakterin `gravity_scale` değerini devralır |
| `max_speed` | 0 m/sn | Son aşağı düşüş hızı (`0` sınırı kaldırır) |
| `braking_time` | 0,3 sn | Aşağı fırlatıldığında veya düşüş ortasında etkinleştiğinde `max_speed` üzerindeki fazla aşağı hızın %95'ini azaltma süresi (`0` anında kırpar) |

Bileşenler `set_fall_override(self, settings, priority)` ile `fall` ayarını geçici olarak geçersiz kılar ve `null`
geçerek bırakır. Birden fazla geçersiz kılma arasında en yüksek öncelik kazanır (`0` varsayılan); eşitlikte en son
kaydedilen kaynak kazanır (bir kaynağın ayarlarını veya önceliğini güncellemek kayıt sırasını korur). Karakterin kendi
`fall` özelliği hiçbir zaman değiştirilmez ve geçersiz kılmalar bırakıldığında (veya kaynak nesne serbest
bırakıldığında) otomatik geri döner. `get_fall_settings()` şu anda etkin olan `FallSettings` kaynağını döndürür.
`CharacterHover` her yükselişte `fall` geçersiz kılmasını `0` önceliğiyle kaydeder (bkz.
[CharacterHover: Düşüş](characters.md#düşüş)), bu nedenle `1` önceliğiyle kaydedilen bir oynanış büyüsü her zaman
öncelik kazanır.

`touched_floor` ve `landed` çarpma anındaki aşağı hızı bildirir. `max_speed < landing_min_speed` olduğunda normal
zıplamalar yalnızca `touched_floor` yayar (`landed` yalnızca karakter `landing_min_speed` altına frenlemeden yere
çarparsa tetiklenir). Karakterin kendisinde `fall.max_speed < landing_min_speed` ayarlamak bir kurulum uyarısı yazdırır;
`CharacterHover` ise bunu demoda yumuşak süzülme inişleri için bilinçli olarak kullanır. `landing_min_speed` değerine
eşit bir `max_speed` ise `landed` tetikler.

Demonun kahramanı `fall` özelliğini boş bırakır; `CharacterHover` bileşeni `gdscript/player/player_floating_fall.tres`
(`gravity_scale = 0.5`, `max_speed = 2 m/s`) atayarak 1 m zıplamayı 0,52 sn ve 7,8 m/sn yerine 0,95 sn havada kalma ve
2 m/sn yumuşak temas hâline getirir. Özel gövdeler `FallSettings.get_next_speed(speed, acceleration, delta)` ve
`get_gravity_scale(own)` yöntemlerini doğrudan çağırabilir.

## Hızlı koşu ve dayanıklılık

`sprint_requested` değeri `true` iken ve karaktere etkin olarak hareket komutu verilmişken (tıklama, basılı tutma, Sol
tuş + Sağ tuş veya Sağ tuş + WASD ile), hız `sprint_speed_multiplier` ile çarpılır ve `Stamina` azalır. Shift basılıyken
yerinde durmak dayanıklılık harcamaz. Dayanıklılık `0` değerine ulaştığında karakter tükenir ve dayanıklılık
`recover_ratio` oranına dönene kadar taban hıza düşer; bu noktada Shift hâlâ basılıysa hızlı koşu otomatik olarak
yeniden başlar.

`Stamina`, `GroundCharacter` düğümünden bağımsızdır:

| Özellik | Varsayılan | Anlam |
|---|---|---|
| `max_value` | `100` | Tam dayanıklılık havuzu |
| `recovery_rate` | 12,5 / sn | Boştan doluya 8 sn'de dolar |
| `recovery_delay` | 1 sn | Harcamadan sonra toparlanmanın başlaması için gecikme |
| `recover_ratio` | `0.3` | Tükenmişliği kaldırma toparlanma eşiği (1 sn gecikme + 2,4 sn toparlanma) |

Yöntemler: `spend(amount)`, `can_spend()`, `get_ratio()`, `is_exhausted()`, `refill()`. Sinyaller: `changed(ratio)`,
`exhausted_changed(exhausted)` (HUD içindeki `StaminaBar` tarafından tüketilir).

Varsayılan olarak `Stamina` kendi `_physics_process()` içinde toparlanır (`recovers_by_itself = true`).
`SimulationMode.MANUAL` kipindeki bir `GroundCharacter` bu bayrağı kapatır ve `simulate()` sonunda
`Stamina.advance(delta)` çağırarak geri alma adımlarının dayanıklılığı belirlenimci (deterministik) biçimde
toparlamasını sağlar. `capture_state(into)`, `restore_state(from)` ve `notify_replayed(before)` dayanıklılığı
`StaminaState` üzerinden anlık görüntüler ve uzlaştırır.

## LedgeGuard

Yerdeki bir karakterin `max_drop` derinliğinden fazla düşüşlerden yürüyüp inmesini önler. `GroundCharacter`,
`move_and_slide()` öncesinde `constrain(velocity, delta)` çağırır. Adımın yatay hareketi karakteri bir düşüşün üzerine
çıkaracaksa `LedgeGuard`, hızı kenar boyunca en yakın güvenli yöne döndürür ve dönüş açısının kosinüsüyle ölçekler
(duvar kaymasıyla uyumlu). Doğrudan bir uçuruma koşmak karakteri durdurur.

| Özellik | Varsayılan | Anlam |
|---|---|---|
| `enabled` | `true` | Kenar korumasını etkinleştirir (kapatmak etkin kısıtlamayı hemen temizler) |
| `max_drop` | 0,5 m | Bundan derin düşüşler engellenir; daha sığ düşüşler geçilebilir (yalnızca `GroundCharacter.max_step_height` içindeki düşüşler düşmeden inilir) |
| `edge_margin` | 0,15 m | Karakter merkeziyle kenar arasında korunan en küçük yatay açıklık |
| `margin_probes` | `6` | `edge_margin` çemberi etrafında eşit aralıklı yoklama ışınları |
| `probe_height` | 0,5 m | Yukarı rampaları veya basamakları algılamak için ayakların üzerinde ışın başlangıç yüksekliği |
| `floor_mask` | `0` | Zemin sayılan fizik katmanları (`0` gövdenin `collision_mask` değerini devralır) |
| `slide_iterations` | `6` | Kayma açısını incelten ikiye bölme adımları (`6` ~1,4° duyarlılık verir) |

`LedgeGuard` üzerindeki sinyaller ve yöntemler:

- `constraining_changed(constraining)`: koruma karakteri bir kenar boyunca engellemeye veya kaydırmaya başladığında
  (`true`) ya da durdurduğunda (`false`) yayılır — denge animasyonları, kenar tutunma efektleri veya HUD uyarıları için
  yararlıdır.
- `is_constraining()`: koruma son adımında yatay hareketi engellediyse veya kaydırdıysa `true` döndürür.
- `reset()`: etkin bir kısıtlamayı temizler; `true` bildirilmişse `constraining_changed(false)` yayar (`GroundCharacter`
  tarafından zıplama kalkışında, `teleport()` çağrısında ve bir ağ kopyasında `show_state()` çağrısında otomatik
  çağrılır).
- `notify_restored()`, `set_replaying(replaying)`, `notify_replayed()`: durum geri yüklemeleri ve yeniden oynatmalar
  çevresinde `GroundCharacter` tarafından çağrılır. `restore_state()` sonrasında koruma, hiçbir şey olmadığı için son
  sonucunu sinyal vermeden unutur ve yeniden çalışana kadar `is_constraining()` `false` döndürür. Yeniden oynatma
  sırasında sinyal bekletilir; sonrasında ve bir geri yüklemeden sonraki adımda, yalnızca sonuç dinleyicilerin en son
  duyduğundan farklıysa gelir.

Işın atım maliyeti açık zeminde adım başına 7 ışın, uçurum kenarında en fazla 98 ışın ve havadayken sıfırdır.
Durulabilir yüzeyler `floor_max_angle + GroundCharacter.FLOOR_ANGLE_MARGIN` açısından daha dik olmamalıdır.
`floor_mask` içinde gövdenin `collision_mask` değerinde bulunmayan bitleri açmak, koruma katı olmayan yüzeyleri güvenli
zemin sayacağından kurulum uyarısı tetikler.

## Dışarıdan sürme ve yeniden oynatmalar

Girdi yeniden oynatma kaydedicisi veya istemci tarafı öngörü ağ katmanı gibi haricî bir denetleyici, bir
`GroundCharacter` düğümünü her seferinde bir fizik adımı ilerletebilir ve daha önceki bir anlık görüntüye geri
sarabilir. Fizik adımını kimin sürdüğünü `GroundCharacter.simulation_mode` belirler:

| Kip (`GroundCharacter.SimulationMode`) | Adımı kim ilerletir | Tipik kullanım |
|---|---|---|
| `AUTOMATIC` | `GroundCharacter._physics_process()` | Tek oyunculu oyunlar; sunucu tarafı NPC'ler |
| `MANUAL` | `simulate(delta)` ile haricî çağırıcı (adım başına bir kez veya geri alma yeniden oynatmasında tek adımda birden çok kez) | Kayıtlı girdi yeniden oynatmaları; hem istemcide hem sunucuda öngörülen oyuncu karakterleri |
| `REPLICA` | Haricî çağırıcı alınan anlık görüntüleri `show_state(state, delta, snap)` ile gösterir | Başka bir eşte simüle edilen karakterlerin ağ kopyaları |

- **Komutlar.** Her karakter komutu, adı ve en fazla iki `Vector3` argümanıyla `command_given(command, first, second)`
  üzerinden yayılır: `jump()` ve etkin hareket kaynağının komutları (`NavigationMoverDrive` kullanırken `move_to()`,
  `steer()`, `stop()`, `halt()` ve `face()`). `get_commands()` desteklenen komutları ve vektör sayılarını döndürür;
  `apply_command(command, first, second)` bir komutu yeniden oynatır. Her adımın komutlarını `sprint_requested` ile
  birlikte kaydetmek simülasyonu yeniden üretmek için yeterlidir. `can_jump` değeri `false` olsa bile `jump()` yayılır:
  komutlar oyuncu niyetini kaydeder, uygulayıp uygulamayacağına `GroundCharacter` karar verir. `teleport()` ve
  `CharacterDrive.reset()` komut değil, durum sıfırlamalarıdır.
- **Durum anlık görüntüleri.** Karakterin hareket kaynağına ve `Stamina` bileşenine uygun yeniden kullanılabilir bir
  `CharacterState` ayırmak için yuva başına bir kez `create_state()` çağırın. `capture_state(into)` adımla değişen tüm
  verileri `into` içine kopyalar: gövde dönüşümü, hız, zemin teması, zıplama ve düşüş zamanlayıcıları, adım fazı, görsel
  yatay açı, `State`, `sprint_requested`, etkin hızlı koşu, birikimli sayaçlar (zıplamalar, inişler, basamaklar,
  ışınlanmalar), hareket kaynağı durumu (`NavigationMoverDrive` için yol dâhil `MoverState`), `StaminaState` ve adım
  bileşeni durumları (`CharacterHover` yükselme ilerlemesi gibi). `restore_state(from)` bunların tamamını gövdeyi
  hareket ettirmeden veya sinyal yaymadan geri yükler. Ayrıca adım bileşenleri yeniden kaydolduktan sonra canlı düşüş
  geçersiz kılmalarının göreli etkinleşme sırasını da geri yükler, böylece eşit öncelikli geçersiz kılmalar aynı şekilde
  çözümlenir; anlık görüntüden sonra etkinleştirilen geçersiz kılmalar daha yeni kalır ve serbest bırakılanlar
  diriltilmez. `path_dirty` işaretli bir `MoverState` bir sonraki adımda yolunu yeniden kurar.
- **İkili serileştirme.** `CharacterState.write(buffer, part)` ve `read(buffer, part)`, anlık görüntüleri bir
  `StreamPeerBuffer` üzerinden üç dilimde (`CharacterState.Part`) serileştirir:
  - `FULL`: navigasyon yolunu ve canlı düşüş geçersiz kılma örnek kimliklerini (nesne başvurusu tutmadan kimlik olarak
    saklanır) içeren tam yerel anlık görüntü; yerel geri alma yeniden oynatmaları içindir.
  - `OWNER`: sahip oyuncuya gönderilen yetkili sunucu düzeltmesi; istemcinin yerel hareket kaynağı verilerini ve düşüş
    geçersiz kılma örnek kimliklerini korur (ve hedef eşleştiği sürece istemcinin mevcut yolunu yeniden kullanır). Ağ
    dilimleri hiçbir zaman uzak örnek kimliklerini göndermez veya karşılaştırmaz.
  - `VISIBLE`: bir ağ kopyasının tükettiği en küçük sunum anlık görüntüsü.

  `read()` kesilmiş arabellekleri, sonlu olmayan ondalıklı sayıları ve 1024 noktadan uzun yolları `false` döndürerek
  reddeder; başarısız bir okuma hedefi kısmen yazılmış bıraktığı için geçici bir `CharacterState` içine okuyun.
  `differs_from(other, position_tolerance)` konum, hız, zemin teması, durum, hızlı koşu, zıplama ve ışınlanma
  sayaçlarını, hedefi ve dayanıklılığı karşılaştırarak öngörü uzlaştırmasının gerekip gerekmediğini denetler. Performans
  için `MoverState.path` dizi başvurusunu `NavigationMover` ile paylaşır — `path` dizisini yerinde değiştirmek yerine
  her zaman yeni bir dizi atayın.
- **Adım bileşenleri.** Bir fizik adımını etkileyen herhangi bir yardımcı bileşen — düşüş geçersiz kılması uygulayan ve
  adımları bastıran `CharacterHover` gibi — `add_tick_component(component)` yoluyla (örneğin `_ready()` içinde) bir
  `CharacterTickComponent` kaydeder. `GroundCharacter` kayıtlı bileşenleri her `simulate()` ve `show_state()` çağrısının
  sonunda ilerletir, `teleport()` çağrısını onlara iletir (`CharacterHover` yükselme animasyonunu atlayabilsin diye),
  yeniden oynatma sırasında sinyallerini erteler ve her bileşenin `CharacterComponentState` durumunu
  `CharacterState.components` içinde saklar. Geri alma yeniden oynatması sonrasında bir ışınlanma yalnızca `teleported`
  yayar, çünkü geri yüklenen anlık görüntü bileşen etkilerini zaten içerir. Bir bileşen kaydedilmeden önce ayrılan anlık
  görüntüler onun yuvasını bir sonraki `capture_state()` çağrısında alır. Adım bileşenleri olmadan geri alma adımları
  bileşenin geri alma sonrası durumunu okurdu (örneğin düzeltme penceresinde açılıp kapanan bir geçersiz kılma
  zincirleme öngörü hatalarına yol açardı).
- **Yeniden oynatma sonrası sinyal uzlaştırması.** `GroundCharacter`, hareket kaynağı, `NavigationMover`, `Stamina`,
  `LedgeGuard` ve adım bileşenlerinin ara sinyalleri bastırması için geri alma adımlarını `set_replaying(true)` ve
  `set_replaying(false)` arasına sarın. Ardından net durum farklarını yaymak için geri almadan önce alınan anlık
  görüntüyle `notify_replayed(before)` çağırın: hızlı koşu, hedef değişiklikleri, varış veya iptal, yol güncellemeleri,
  dayanıklılık, kenar kısıtlaması ve `state_changed`. Zemin teması çift hâlinde uzlaştırılır — öncesinde yerde,
  sonrasında havadaysa (zıplama sayacı arttıysa `jumped` ile birlikte) `left_floor`; öncesinde havada, sonrasında
  yerdeyse (iniş sayacı arttıysa `landed` ile birlikte) `touched_floor` yayılır — böylece her `left_floor` bir
  `touched_floor` ile eşli kalır. Adımlar özgün adımlarda zaten tetiklendiği için yeniden yayılmaz. Işınlanma sayacı
  arttıysa fizik ara değerlemesi sıfırlanır ve `teleported` tetiklenir.
- **Ağ kopyaları (`REPLICA`).** Bir `VISIBLE` anlık görüntüsü uzak bir ağ kopyasının gereksinim duyduğu her şeyi taşır:
  konum, gerçek yatay ve dikey hız, model bakışı, yerde olma durumu, düşüş hızı, hızlı koşu, `State` ve zıplamalar,
  inişler (son çarpma hızıyla), basamaklar (son yükseklikle) ile ışınlanmalar için sayaçlar. Bir `REPLICA` karakterini
  sürmek için her fizik adımında `show_state(state, delta, snap)` çağırın.
  `CharacterState.interpolate(older, newer, weight)` iki `VISIBLE` anlık görüntüsünü harmanlar (bir ışınlanma boyunca
  `older` tutarak) ve `extrapolate(from, seconds)` zemin boyunca kısaca ileri yansıtır. Ağ kopyası, simüle edilen bir
  karakterle aynı sunum sinyallerini yayar — hızlı koşu, zıplama, zemin teması, iniş, basamak, mesafe tabanlı ayak
  sesleri, model dönüşü ve `state_changed` — ve aynı sorguları destekler (hız, karışımlar, yerel hareket ve ivme, adım
  fazı ve zemin normali/eğimi). Ayrık olaylar monoton sayaçlar kullandığından tek bir sunucu adımı atlansa bile hiçbiri
  kaçırılmaz. `snap = true` geçmek veya artmış bir ışınlanma sayacı almak ağ kopyasını anında oturtur, fizik ara
  değerlemesini sıfırlar ve `CharacterHover` düğümünü oturtur.
- **Zemin ve dayanıklılık kuralları.** Görsel ve hata ayıklama bileşenleri (`CharacterHover`, `HandSway`,
  `CharacterMonitor`), bir `REPLICA` gövdesi `move_and_slide()` çağırmak yerine doğrudan konumlandırıldığından
  `is_on_floor()` yerine `is_on_ground()` ve `get_ground_angle()` sorgularını kullanır. `MANUAL` kipinde
  `GroundCharacter`, `Stamina` bileşeninin kendi fizik döngüsünü kapatır ve `simulate()` sonunda
  `Stamina.advance(delta)` çağırarak geri alma adımlarının dayanıklılığı belirlenimci biçimde toparlamasını sağlar.

Simülasyon belirlenimcidir: aynı başlangıç `CharacterState`, komutlar ve `sprint_requested` verildiğinde `simulate()`
özdeş adımlar üretir. `tests/replay_checks.gd` içinde dışarıdan sürülen bir kahraman merdivenler, hızlı koşu ve
zıplamayla 220 adım boyunca bir `AUTOMATIC` kahramanla bire bir eşleşir; geri sarıp yeniden oynatmak sonraki her anlık
görüntüyü ve yolu 0,1 mm içinde yeniden üretir. Serileştirme tüm alanları kayıpsız gidiş-dönüş işler, `OWNER`
güncellemelerinde sahip istemcinin yolunu korur, bozuk arabellekleri reddeder ve bir `REPLICA` düğümünü özdeş
zıplamalar, inişler, basamaklar, hızlı koşular, durumlar ve ışınlanmalarla sürer (ayak sesi sayısı en fazla 1 fark
eder).

## Ölçülen davranış

Başsız sahne test paketleri (`tests/movement_checks.gd`, `tests/character_actions_checks.gd` ve
`tests/character_state_checks.gd`), sunulan kahramanı saniyede 60 fizik adımında doğrular:

- Varsayılan 5,5 m/sn hız ve 0,18 sn ivmelenme ile kahraman 0,18 sn içinde %95 hıza ulaşır ve %95 hızdan ~0,20 sn içinde
  frenler. Frenlerken hedef değiştirmek hızı korur ve arkaya tıklamak yumuşak bir kavisle döner.
- Hızlı koşu 8,25 m/sn hıza ulaşır; dayanıklılık tükenir, `recover_ratio` üzerine toparlanır ve Shift basılı kaldıkça
  hızlı koşuya devam eder.
- 1 m zıplama ~0,52 sn havada kalma süresiyle 1,000 m tepe yüksekliğine ulaşır; hem zıplama arabelleği hem kenardan
  ayrıldıktan sonraki zıplama payı (coyote time) güvenilir biçimde tetiklenir.
- Demonun 0,2 m merdivenleri yerden kesilmeden çıkılıp inilir ve her basamak için `stair_taken` yayar. 0,4 m blok ve
  50° eğim ileri hareketi engeller. `LedgeGuard`, platform kenarından doğrudan koşuları durdurur ve açılı koşuları
  kenar boyunca kaydırırken `constraining_changed` bildirir.
- `CharacterHover` bileşeninin 0,5 düşüş yerçekimi ve 2 m/sn son hızıyla tepe yüksekliği 1 m kalırken yere temas 2 m/sn
  hızına yavaşlar (2,5 m/sn `landing_min_speed` eşiğinin altında). Kapsül boyutlarını, çarpıştırıcıları, navigasyon
  örgüsü ayarlarını veya ayar kaynaklarını her değiştirdiğinizde yeniden doğrulayın.

---

*Bu sayfa Iso & Orbit 2.0.1 sürümüne karşılık gelir.*
