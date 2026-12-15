<!-- translation of addons/iso_orbit/adapter_levels_to_network/README.md @ 58e76b16fcfb -->
# Seviyeler → Ağ

[← Belge dizini (demo deposu)](../../../docs/tr/index.md)

> Bu, [İngilizce orijinalin](README.md) çevirisidir; fark varsa İngilizce sürüm doğrudur.

`levels` (`addons/iso_orbit/levels/`) eklentisini `network` (`addons/iso_orbit/network/`) eklentisine bağlayan adaptör.
İki eklenti de birbirine bağımlı değildir: `network` eşlenen uzayları yönetir ve istemcilere hangi uzayı izleyeceklerini
söylerken `levels` seviye sahnelerini yükleyip değiştirir. Bu adaptör aralarında köprü kurar: sunucuda bir `LevelSet`
içindeki her seviye, doğuş noktası duyarlı seviyeler arası geçişle tüm isteyen sistemler için tek kez yüklenen bir
`NetSpace` olur; her istemcide `LevelHost`, oyuncunun etkin seviyesini otomatik olarak izler.

Adaptör yalnızca mekanizmaları sağlar — oyun politikası (kimin yolculuk edeceği, toplu mu tekli mi geçiş, varış doğuş
noktası seçimi ve boş seviyelerin ne zaman kaldırılacağı) oyun kodunuzda kalır. Çok seviyeli çok oyunculu için
kopyalayın; tek oyunculu projelerde atlayın.

Iso & Orbit'in bir parçasıdır. Godot 4.7.2 ve 4.8 ile test edilmiştir. MIT lisansı (bkz. `LICENSE`).

## İçerik

| Dosya | Sınıf | Sorumluluk |
|---|---|---|
| `net_levels.gd` | `NetLevels` (`Node`) | Sunucu: `LevelSet` seviyelerini ağ uzayları olarak kaydeder, eşzamanlı seviye yüklemelerini tekilleştirir ve doğuş noktası yolculuğunu yürütür. İstemci: `LevelHost` bileşenini oyuncunun mevcut uzayını izleyecek biçimde sürer |
| `net_level_load.gd` | `NetLevelLoad` (`RefCounted`) | `load_level()` tarafından döndürülen sunucu yükleme tutamacı: `ready(space)` veya `failed(error)` sinyalini bir kez yayar ve `release()` çağrılana kadar seviyeyi yüklü tutar |

`addons/iso_orbit/levels/` ve `addons/iso_orbit/network/` gerektirir. `session` atanmamışken **Inspector**
(Denetleyici) bir uyarı gösterir. `level_set` ve `level_host` yalnızca düğüm ağaca girdiğinde denetlenir; böylece oyun
kodu bunları düğümü eklemeden önce atayabilir. İkisi de atanmamışsa adaptör bir uyarı yazar.

## Kurulum

1. Bu klasörü `levels` ve `network` ile birlikte `res://addons/iso_orbit/` içine kopyalayın.
2. Sunucuda `NetSession` ve `LevelSet` düğümlerinizin yanına bir `NetLevels` düğümü yerleştirin:

   ```gdscript
   var net_levels := NetLevels.new()
   net_levels.session = session
   net_levels.level_set = $Levels      # bir LevelSet
   add_child(net_levels)
   ```

   Sunucu başladığında `LevelSet` içinde zaten bulunan seviyeler (`initial_level` dâhil) otomatik olarak uzay diye
   kaydedilir. Sonradan eklenen seviyeler yalıtılmış dünyalarına girmeden önce `LevelSet.level_made` üzerinde uzay olur.
   Bunlar için elle `world.add_space()` çağırmayın.
3. Her istemcide `level_set` yerine `level_host` atayın:

   ```gdscript
   net_levels.session = session
   net_levels.level_host = $LevelHost
   ```

   Bir seviye yüklenirken fare tıklamaları ve klavye odağı `LoadingScreen` üzerinden geçsin diye bağlantı katmanınızı
   `NetLevels` düğümüne kaydedin. `NetConnectionOverlay` ile panelini kaydedin ve (hemen ardından istemci oturumunu
   sonlandıran) `following_failed` üzerinde bir kapanış mesajı ayarlayın:

   ```gdscript
   net_levels.register_overlay(overlay.panel)
   net_levels.following_failed.connect(func(_reason: StringName) -> void:
       overlay.set_close_message("The level could not be loaded"))
   ```

### Sunucu API'si

| Çağrı | Davranış |
|---|---|
| `load_level(path)` | Bir `NetLevelLoad` döndürür. Henüz yüklü veya yükleniyor değilse seviyeyi `LevelSet` içine ekler; eşzamanlı çağırıcılar tek bir yüklemeyi paylaşır. Her tutamaç bir dünya uygulama aşamasında seviyenin nesneleri etkinleştiğinde bir kez `ready(space)` (zaten yüklüyse de dâhil) veya bir kez `failed(error)` yayar. Oturum sunucu değilse hatayla `null` döndürür |
| `NetLevelLoad.release()` | Bu yükleme tutamacını bırakır. Adaptörün eklediği bir seviyede herhangi bir nesne taşınmadan tüm tutamaçlar bırakıldığında adaptör seviyeyi kaldırır |
| `travel(node, path, spawn_name, timeout)` | Çalışma zamanında doğan bir nesne için bir `NetOperation` döndürür (bkz. [Uzun süren işler](../network/README.tr.md#uzun-süren-işler)). Nesneyi geçişte işaretler (`NetWorld.set_in_transit()`) ve hedef seviyeyi yükler. Etkinleşince bir uygulama aşamasında tamamlanır ve nesneyi `spawn_name` noktasındaki en yakın boş yere işaretçinin yönüne bakarak taşır. Hedef, nesnenin mevcut seviyesi de olabilir |
| `remove_level(level)` | Önce seviyenin `NetSpace` uzayını kaldırır (nesneler bir sonraki uygulama aşamasında `SPACE_REMOVED` alır), ardından seviyeyi `LevelSet` içinden kaldırır. Bir seviyeyi doğrudan `LevelSet` içinden kaldırmak uzayını hemen düşürür |
| `get_space(level)`, `get_level(space)` | Bir `LevelSet` seviye kökü ile onun `NetSpace` uzayı arasında dönüşüm yapar |

Bir seviyeye aktarılan nesneler (`travel()` veya `NetWorld.move_to_space()` yoluyla), `NetWorld` uzay üyeliğini uzayın
kök düğümü altında izlediği için hiçbir zaman `LevelSet.get_container()` altına değil — istemci ağ kopyalarıyla
(network replica) eşleşecek biçimde — doğrudan seviye kökünün altına eklenir.

Oyuncu tarafından yönetilen bir nesne, varıştan sonra istemcisi hedef seviyeyi eşzamanlamayı bitirene
(`NetWorld.slot_space_synced`) kadar en fazla `arrival_timeout` boyunca geçişte kalır. Geçişteyken sunucu onu oyuncu
girdisi olmadan adımlar ve istemci öngörü yerine sunucunun durumunu gösterir. Bir yolculuk işlemi şu durumlarda
otomatik iptal olur:

- nesne sahip veya uzay değiştirir, silinir ya da sahip oyuncusu ayrılırsa;
- `timeout` süresi dolarsa;
- hedef seviye yüklenemezse;
- `cancel()` çağrılırsa veya
- aynı nesne için daha yeni bir `travel()` başlarsa.

İptalde yükleme tutamacı bırakılır ve geçişte bayrağı temizlenir.

### İstemci seviye takibi

İstemcinin geçerli geçiş aşamasını `get_following()` ile sorgulayın:

| Tetikleyici | İstemci davranışı (`get_following()` durumu) |
|---|---|
| Oyuncunun yönettiği nesnelerden biri bir seviyede doğar veya oraya taşınır | `LevelHost` yükleme ekranı arkasında bekletilen bir yükleme başlatır (`LOADING`) |
| Yeni seviye sahnesi örneklendirilir | `NetWorld.describe_space()` çağırır ve sunucu nesneleri akıtmaya başlar (`WAIT_SYNC`) |
| Seviyenin ilk eşzamanlaması tamamlanır | `LevelHost` bekletilen değişimi bırakır (`SWAPPING`), ardından bitirir (`NONE`) |
| Geçiş ortasında daha yeni bir seviye duyurulur | Süren değişimi iptal eder ve daha yeni seviyeyi yüklemeye başlar |
| Yükleme başarısız olur, seviye nesneleri sunucudakinden farklı çıkar veya bağlıyken eşzamanlama `sync_timeout` süresini aşar | `following_failed(reason)` (`load_failed`, `level_differs` veya `sync_timeout`) yayar ve oturumdan ayrılır |

Bir oturum etkinken `NetLevels`, `LevelHost.pause_game` ve `LevelHost.portals_change_level` değerlerini `false` yapar;
oturum durduğunda önceki değerlerini geri yükler. Oturum sırasında elle `LevelHost.change_level()` başlatmak hatayla
iptal edilir. Portallar, istemci kodu sunucudan (genellikle bir ağ komutuyla) isteyebilsin diye
`LevelHost.portal_travel_requested` yayar.

Seviye değişimi sırasında oyuncunun karakterinin ağ kopyası eski seviyeden ayrılır ve yenisinde doğar. İstemciniz
`NetWorld.adopt()` ile kalıcı bir kahraman düğümü (kamera ve HUD bağlı) tutuyorsa, kahraman yükleme sırasında park
edilir ve hedef seviyede otomatik yeniden bağlanır.

| Ayar | Varsayılan | Amaç |
|---|---|---|
| `arrival_timeout` | `30.0` sn | Sunucu: oyuncu yönetimindeki bir nesnenin yeni bir seviyeye vardıktan sonra geçişte kalabileceği en uzun süre |
| `sync_timeout` | `15.0` sn | İstemci: tanımlanan bir seviyenin ilk eşzamanlamasını bitirmesini beklerken geçen en uzun bağlı süre (kesintiler bu zamanlayıcıyı tüketmez) |

## Demo yolculuk politikası

Demo deposunda yolculuk kuralları bu eklentide değil oyun kodunda bulunur: hem sunucuda hem istemcilerde `NetLevels`
yanına konan `gdscript/network/demo_travel_policy.gd` (`DemoTravelPolicy`). Bir oyuncu bir portalı onayladığında
istemci, portalın yolunu taşıyan bir `travel` komutu gönderir. Sunucu `travel()` başlatmadan önce portalın karakterin
mevcut seviyesine ait olduğunu, o gezgine izin verdiğini ve o an karakterle örtüştüğünü doğrular.

| Politika ayarı | Varsayılan | Davranış |
|---|---|---|
| `travel_together` | `true` | Herhangi bir portal yolculuğu o seviyedeki tüm oyuncuları birlikte götürür ve yeni gelenler grubun etkin seviyesinde doğar. `false` iken oyuncular bağımsız gider ve yeni gelenler `LevelSet.initial_level` üzerinde doğar |
| `character_kind` | `&"hero"` | Varış seviyesinin `default` doğuş noktasındaki boş bir yerde her yeni gelen için doğurulan tür; karakterleri kendi kodunuzda doğurmak için boş bırakın |
| `newcomers_near_host` | `true` | Yeni gelenleri yerel ev sahibinin karakterinin yanında, ev sahibinin seviyesinde doğurur. Etkin ev sahibi yoksa (adanmış sunucu), ev sahibi geçişteyse, herkes birlikte yolculuk ediyorsa veya yakında boş yer yoksa doğuş noktasına düşer |
| `empty_level_delay` | `5.0` sn | Tüm oyuncular ayrıldıktan sonra bir seviyeyi kaldırmadan önceki bekleme süresi. Etkin varış seviyesi ve süren yolculukların hedeflediği seviyeler hiçbir zaman kaldırılmaz |

Farklı kuralları olan oyunlar aynı `NetLevels` çağrıları üzerine kendi politikalarını yazar.

## Denetimler ve kapsam

Demo deposunda `docs/tr/testing.md` içindeki komutla `tests/run_checks.gd -- net_levels net_travel` çalıştırın:

- `net_levels_checks.gd`: uzay olarak seviyeler, ortak yüklemeler, doğuş noktasına yolculuk ve iptal, her aşamada
  istemci takibi, üstüne yazılan duyurular, hatalar, kesintiler, yerel oturum duraklatması ve `LoadingScreen` üzerinden
  `NetConnectionOverlay` üzerindeki **Ayrıl** düğmesine tıklama.
- `net_travel_checks.gd`: demo yolculuk politikası (tekli ve toplu yolculuk, yükleme ortasında katılan yeni gelenler,
  yükleme ortasında hedef değişiklikleri, yükleme ortasında seviye kaldırma, bağlantısı kesilen oyuncular, portala giren
  NPC'ler, `127.0.0.1` üzerinde gerçek ENet yolculuğu ve bağlantı kesildi rozetleri).
- `net_travel_random_checks.gd`: paket kaybı, gecikme ve titreşim altında tohumlu 30 yolculuk senaryosu.

Sunucu her seviyenin tek bir sahne kopyasını tutar (`LevelSet` sahne dosyası başına bir örnek tutar). Her istemci aynı
dosyadan kendi yerel sahne kopyasını örneklendirir; dolayısıyla sunucu ve istemciler eşleşen seviye sahneleri
dağıtmalıdır. Arka plan yüklemesi `addons/iso_orbit/levels/README.md` içinde belgelenen sınırları izler.

## Belgeler

Demo deposunda: `addons/iso_orbit/network/README.md`, `addons/iso_orbit/levels/README.md` ve
`docs/tr/systems/levels.md`.

---

*Bu sayfa Iso & Orbit 2.0.0 sürümüne karşılık gelir.*
