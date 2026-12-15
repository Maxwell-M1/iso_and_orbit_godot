<!-- translation of addons/iso_orbit/levels/README.md @ d415bdfa2e10 -->
# Seviyeler

[← Belge dizini (demo deposu)](../../../docs/tr/index.md)

[English](README.md) · [Español](README.es.md) · [日本語](README.ja.md) · [Português (Brasil)](README.pt_BR.md) · [Русский](README.ru.md) · **Türkçe** · [简体中文](README.zh_CN.md)

> Bu, [İngilizce orijinalin](README.md) çevirisidir; fark varsa İngilizce sürüm doğrudur.

Oyuncunun karakteri, kamerası ve arayüzü canlı kalırken yükleme ekranı arkasında kalıcı seviye geçişleri: bir sonraki
seviyeyi eşzamansız yükleyen, sahneleri değiştiren ve her aşamayı sinyallerle bildiren bir seviye konağı;
isteğe bağlı onaylı portallar; çarpışma duyarlı doğuş noktaları; çok dünyalı sunucu seviye barındırma; son karenin
bulanık yakalamasını, seviye başlığını, monoton ilerleme çubuğunu ve ipuçlarını gösteren bir yükleme ekranı.

Iso & Orbit'in bir parçasıdır. Godot 4.7.2 ve 4.8 ile test edilmiştir. MIT lisansı (bkz. `LICENSE`).

## İçerik

| Dosya | Sınıf | Sorumluluk |
|---|---|---|
| `level_host.gd` | `LevelHost` (`Node3D`) | Etkin seviyenin sahibidir; `change_level(path, spawn_name, title, held)` eşzamansız yükler, sahneleri değiştirir ve yaşam döngüsü sinyallerini yayar; bekletilen değişimler `release_change()` çağrılana kadar `level_built` aşamasında duraklar ve `cancel_change()` herhangi bir aşamada iptal eder; portal örtüşmelerini (dinamik eklenen portallar dâhil) `portal_entered` ve `portal_exited` olarak iletir |
| `level_set.gd` | `LevelSet` (`Node`) | Oyuncuları farklı seviyelerde bulunan sunucular için birden çok seviyeyi her biri yalıtılmış bir fizik/navigasyon dünyasında (`SubViewport`) eşzamanlı barındırır: arka plan yüklemesi, kaldırma, yaşam döngüsü sinyalleri, önceden konumlandırılmış aktarımlar (`move_into()`) ve düğümden seviyeye arama |
| `level_portal.gd` | `LevelPortal` (`Area3D`) | Seviye çıkış tetikleyicisi: gezginleri algılar, `travel()` yoluyla veya `auto_travel` değeri `true` iken anında geçiş yapar, isteğe bağlı bir tabelada `title` gösterir ve `has_body()` ile `is_traveller()` sunar |
| `spawn_point.gd` | `SpawnPoint` (`Marker3D`) | İşaretçinin −Z eksenine bakan adlı varış noktası; `find_free_place()` ve `find_free_place_around()` birden çok karakteri örtüşen gövdelerin ve izleyici alanların (`keep_out_of_areas`) dışında `spacing` aralığıyla yerleştirir |
| `loading_screen.gd`, `loading_screen.tscn`, `loading_background.gdshader`, `loading_screen_theme.tres` | `LoadingScreen` (`CanvasLayer`) | Geçiş katmanı: son karenin bulanıklaştırılmış, koyulaştırılmış, yavaşça yakınlaşan görüntüsü, seviye başlığı, gerilemeyen ilerleme çubuğu ve ipuçları; görünürken `let_input_through()` ile kaydedilen denetimler dışında oynanış girdisini engeller |

Bağımsızdır — başka eklenti gerektirmez. `LevelHost` karakterlere, kameralara veya arayüze bağımlı değildir; ana
sahneniz bunları onun sinyalleri üzerinden bağlar.

## Kurulum

1. Bu klasörü `res://addons/iso_orbit/levels/` konumuna kopyalayın.
2. Kalıcı ana sahnenize `level_host.gd` betikli bir `Node3D` ekleyin ve başlangıç seviyesini alt ögesi olarak
   örneklendirin. Konak **Inspector** (Denetleyici) içinde atanmışsa `initial_level` değerini, yoksa ilk `Node3D` alt
   düğümünü kullanır. Konağın başka `Node3D` alt düğümleri varsa (işaretçiler veya ışıklar gibi), uyarıyı önlemek için
   `initial_level` alanını açıkça atayın. Karakteri, kamerayı ve arayüzü hiçbir zaman bir seviye sahnesinin içine değil,
   `LevelHost` düğümünün yanına yerleştirin.
3. Ana sahnede `loading_screen.tscn` sahnesini örneklendirin ve **Inspector** (Denetleyici) içinde
   `LevelHost.loading_screen` alanına atayın (veya yükleme ekranı olmadan geçiş yapmak için boş bırakın).
4. Her seviye sahnesinde zemine `spawn_point.gd` betikli bir `Marker3D` ekleyin ve `spawn_name` değerini `default`
   yapın; portal varışları için ek adlı doğuş noktaları ekleyin.
5. Her portal için `level_portal.gd` betikli bir `Area3D` ve bir `CollisionShape3D` ekleyin. `collision_mask` maskesinin
   karakterin çarpışma katmanını içerdiğinden emin olun ve **Inspector** (Denetleyici) içinde `target_level` (sahne
   dosya yolu), `target_spawn` ile `title` alanlarını ayarlayın. Karakterin gövdesini `player` grubuna ekleyin (veya
   `traveller_group` alanını buna göre değiştirin).
6. Ana sahne betiğinizde `LevelHost` sinyallerini bağlayın:
   - `level_change_started`: yükleme anlık görüntüsünde görünmemesi gereken öğeleri (eylem istemleri veya hata ayıklama
     işaretçileri gibi) gizleyin ve oynanış girdisini devre dışı bırakın;
   - `level_loaded(level, spawn)`: karakteri `spawn` noktasına taşıyın (ara değerleme kaymasını önlemek için
     `GroundCharacter.teleport()` kullanın) ve kamerayı yöneltin;
   - `level_change_finished`: oynanış girdisini geri açın;
   - `level_change_failed(path, error)`: oynanış girdisini ve gizli arayüzü geri açın; mevcut seviye etkin kalır. Hata
     durumunda yalnızca bu sinyal tetiklenir — `level_change_finished` hiçbir zaman tetiklenmez;
   - `level_change_cancelled(path)` (`cancel_change()` çağırıyorsanız): hata gibi işleyin;
   - `portal_entered(portal)` ve `portal_exited(portal)`: yolculuk eylem istemini gösterip gizleyin ve onayda
     `portal.travel()` çağırın.

`LevelHost`, başlangıç seviyesi için sinyal yaymaz; ana sahnenizin `_ready()` yönteminde `get_current_level()` ve
`find_spawn_point()` kullanarak başlatın.

### Geçişler, iptal ve duraklatma davranışı

Varsayılan olarak portallar onay bekler: oyununuz bir eylem istemi gösterir ve `portal.travel()` çağırır. `auto_travel`
değeri `true` olduğunda geçerli bir gezgin girer girmez portal tetiklenir (kapılar veya harita sınırları için
kullanışlıdır). Portallar fizik örtüşme geri çağrılarından güvenle tetiklenebilsin diye geçişler istekten hemen sonra
ertelenmiş olarak başlar.

Standart bir geçiş sırasında `LevelHost`, yükleme ve sahne değişimi için sahne ağacını duraklatır, duraklatılmışken
navigasyon haritasının yeni seviyeyi katmasını bekler, duraklatmayı kaldırır ve ekran kapanmadan önce gölgelendiriciler
görünmeden derlensin diye yükleme ekranı arkasında birkaç kare işler. Temel ayarlar: `min_loading_time` (en az 0,6 sn
ekran süresi), `warmup_frames` (ekran arkasında işlenen 3 kare) ve `navigation_timeout` (navigasyon haritası hazır
beklemesi için en fazla 2 sn). Etkin geçişleri `is_changing()` ile sorgulayın.

Bir geçiş veya konağın ağaçtan ayrılması zaten sürüyorsa `change_level()` çağrısı `ERR_BUSY`, geçersiz bir sahne yolu
için `ERR_FILE_NOT_FOUND` / `ERR_INVALID_PARAMETER` döndürür. Eşzamansız hatalar mevcut seviyeyi korur,
`level_change_failed` yayar ve sonraki isteklerin sahneyi sıfırdan yeniden yüklemesine izin verir. `LevelHost` yalnızca
kendi sahiplendiği duraklatmayı bırakır — duraklatan herhangi bir kalıcı pencereyi yalnızca `level_change_finished`
sonrasında açın. Tüm ekran animasyonları ve beklemeleri `Engine.time_scale` değerinden bağımsız gerçek zaman kullanır.

`LevelHost` sahne ağacı dışındayken kabul edilen bir istek, konak ağaca girene (veya yeniden girene) kadar bekler ve
başlatmadan sonra başlar. Ağaçtan tekrar ayrılmak kuyruktaki sürdürmeyi iptal eder ve bekleyen bir konağı serbest
bırakmak bekleyen yüklemesini toplar. Bir istek tamamlandıktan sonra elde tutulan konak hemen bir sonraki geçişe hazır
hâle gelir.

`LevelHost` durum makinesini eşyordam olmadan `SceneTree.process_frame` üzerinde ilerletir. Sahne değişimini iki ek
sinyal çevreler: `level_built(level)` yeni seviye örneklendirildiğinde (ağaca girmeden önce), `level_leaving(level)` ise
eski seviye çıkmadan hemen önce tetiklenir. `change_level(path, spawn_name, title, true)` çağrısında `held = true`
geçmek geçişi `release_change()` çağrılana kadar `level_built` aşamasında bekletir (ağ oyununda sunucunun seviyeyi
eşzamanlamayı bitirmesini beklerken kullanılır). `cancel_change()` herhangi bir aşamada iptal eder ve
`level_change_cancelled(path)` yayar: `level_leaving` öncesinde eski seviye kalır ve yeni oluşturulan serbest bırakılır;
`level_leaving` sonrasında yeni seviye kalır ve kalan beklemeler hemen biter; değişim ortasında istenen iptal
`level_loaded` hemen sonrasında tetiklenir. Her durumda sahiplenilen duraklatma sona erer, yükleme ekranı kapanır ve
sinyal işleyicisinden doğrudan yeni bir geçiş başlatılabilir. Etkin bir geçiş (veya bekletilen bir geçiş) yoksa
`cancel_change()` ve `release_change()`, `ERR_DOES_NOT_EXIST` döndürür.

### Çok dünyalı sunucular, doğuş yerleşimi ve uç durumlar

Ağ oyunları için, diğer oyuncular adına oynanış yükleme ekranı arkasında sürsün diye `pause_game` değerini `false` ve
portallar yerelde geçiş yapmak yerine `portal_travel_requested(portal)` yaysın diye `portals_change_level` değerini
`false` yapın (böylece istemci sunucuya sorabilir).

Sunucuda `LevelSet` her seviyeyi kendi yalıtılmış dünyasında barındırır: `initial_level` hemen girer, `add_level(path)`
ek seviyeleri eşzamansız yükler (sunucu kaydedebilsin diye seviye dünyasına girmeden önce `level_made`, ardından
`level_added` yayarak), `remove_level()` bir seviyeyi ve içeriğini `level_leaving` sonrasında kaldırır ve
`move_into(node, level, at)` bir gövdeyi hedef dünyaya girmeden önce `at` dönüşümüyle başka bir seviyeye aktarır.
Seviyeler yol sözdiziminden bağımsız olarak standart sahne dosyasına göre eşleştirilir (`LevelSet.file_of()`, `uid://`
ve `..` yollarını standartlaştırır).

`SpawnPoint.find_free_place(body)` varış yapan bir karakter için en yakın engelsiz yeri bulur. Bekleyen varışlar, aynı
dünyadaki tüm doğuş noktaları boyunca bir sonraki fizik adımına (physics tick) kadar etkin çarpışma şekillerini ayırarak
eşzamanlı varışların büyük gövdelerle örtüşmesini önler. Varışta dönecek bir gövde için
`find_free_place_with_basis(body, body_basis, ignored = [])`, gövdeyi değiştirmeden gelecekteki küresel tabanını (ölçek
dâhil) sınar ve ayırır; standart sorgu mevcut tabanını kullanır (döndürülmüş üst düğüm dâhil bağlı dünya yönelimi veya
henüz ağaçta değilse yerel taban). `keep_out_of_areas` değeri `true` iken (varsayılan), maskesi gövdenin katmanıyla
eşleşen izleyici alanlarla — portallar, etkileşim alanları veya keşif alanları gibi — örtüşen noktalar reddedilir.
`SpawnPoint.find_free_place_around(near, origin, body, body_basis)`, `near` dünyasında herhangi bir dönüşüm etrafında
ortak ayırmalarla aynı aramayı yürütür ve kalabalığı çağıranın yönetebilmesi için boş yer yoksa `NAN` döndürür.

`LevelPortal.has_body(body)` güncel dönüşümde canlı şekil örtüşmesini denetler; karakterin hareket ettiği aynı karede
bile çalışır ve gövde başka bir seviyeye taşındığı anda `false` döndürür. Portal abonelikleri etkin seviyeyi izler:
üst düğümü değiştirilen bir portal yalnızca yeni konağına bildirir ve içinde gezgin bulunan bir portal seviyesinden
ayrıldığında yolculuk eylem istemini kapatır.

Arka plan yüklemesi etkinken bir `LevelHost` veya `LevelSet` düğümünü serbest bırakmak (çıkışta dâhil), arka plan iş
parçacıkları kapanışta hata bırakmasın diye yüklemenin bitmesini bekler. Bir konak ağaçtan ayrıldığında etkin geçişini
iptal eder, duraklatmasını bırakır, bitmemiş navigasyon beklemelerini keser ve yükleme ekranı ile girdi yakalamasını
bırakır. İptal gerçekten açılan ekran örneğini hedefler, daha yeni ekran işlemlerini korur, özel bir ekranın genel
`close()` yöntemini eski bir `open()` beklemeden çağırır ve yinelenen kapatmalardan kaçınır. İsteğe bağlı bir yükleme
ekranı geçiş ortasında serbest bırakılırsa hayatta kalan konak geçişi onsuz tamamlar.

### Yükleme ekranı özelleştirme

`LoadingScreen.open(title)` ve `close()` eşzamansız başlar ve hemen döner. `LevelHost`, ilerlemeyi `is_covering()`
(`covered` sinyali) ve `is_open()` (`gone` sinyali) üzerinden izler; `open()` veya `close()` yöntemlerini geçersiz
kılan özel alt sınıflar bu sözleşmeyi korumalıdır. Ekran `open()` sonrasında iki kare geçince çerçeveyi yakalar. Zaten
görünürken veya kapanırken yeniden açmak mevcut görüntüyü korur ve geçerli saydamlıktan yumuşakça yeniden belirir.

Yükleme sırasında etkileşimli kalması gereken katmanlar için (bağlantı kesildi paneli gibi), `control` üzerindeki fare
olayları ve odak `control` içindeyken fare dışı olaylar arayüze ulaşsın diye `let_input_through(control)` çağırın (bu
olayların ağaçta daha önceki düğümlerdeki `_input()` yöntemlerinden de geçtiğini unutmayın; arayüzün işlemediği her şey
ekranın kısayol ve işlenmemiş girdi işleyicileri tarafından tüketilir). İletimi durdurmak için
`stop_letting_through(control)` çağırın.

Görsel biçimlendirme `loading_screen_theme.tres` (`LoadingTitle`, `LoadingBar` ve `LoadingTip` tema türü çeşitleri)
içindedir. Ekran köküne başka bir tema atayın veya kendi yerleşiminizi kurmak için `loading_screen.tscn` sahnesini
kopyalayın — betik bir `Root` düğümü ile benzersiz adlı `Background`, `Title`, `Bar` ve `Tip` düğümleri bekler. Yükleme
ipuçları göstermek için `tips` dizisine metin ekleyin; her ipucu çevrilir ve isteğe bağlı olarak `tip_format` üzerinden
geçirilir (örneğin `ui_screens` içindeki `InputNames.format`, `{sprint}` belirtecini bağlı tuşa çevirir).

## Örnek, denetimler ve kapsam

Ana sahnenize bağlı bir `LevelHost` ile yerel geçişi şöyle başlatın:

```gdscript
var error := host.change_level("res://levels/island.tscn", &"dock", "Island")
if error != OK:
	print("Level change did not start: ", error_string(error))
```

`change_level()` çağrısı `OK` döndürdükten sonra eşzamansız oluşan hatalar için `level_change_failed` sinyalini işleyin.

Demo deposunda `docs/tr/testing.md` içindeki komutla `tests/run_checks.gd -- level_checks` çalıştırın. Bu paket yükleme
ve hata yollarını, portalları, doğuş yerleşimini, yalıtılmış dünyaları, iptal ve ağaca yeniden girişi, yükleme ekranı
sahipliğini ve ana sahne yerleşim davranışını doğrular.

Her seviye kökü bir `Node3D` olmalıdır. `LevelHost` aynı anda tek bir etkin seviyeyi yönetir; `LevelSet` yalıtılmış
dünyalar sağlar ancak nesneleri eşlemez veya oyuncu doğurmaz. `find_free_place()` işaretçi çevresinde sonlu bir ızgarada
arama yapar ve uygun yer yoksa uyarı yazar; bu yüzden beklenen oyuncu sayınız için doğuş noktalarının çevresinde yeterli
açık zemin bırakın. `LoadingScreen` bulunduğu çerçeveyi yakalar — onu yalnızca sunucuya ait bir dünyaya değil, her
zaman oyuncunun görünür çerçevesine yerleştirin.

> **Godot 4.7 notu:** Bir gölgelendirici içerme dosyasını (veya başka bir kaynağı) ilk kez yükleyici iş parçacığı
> içinde yükleyen bir seviyeyi arka planda yüklemek çıkışta bir nesne sızdırır (`godotengine/godot#120661`). Ortak
> gölgelendirici içerme dosyalarını başlangıçta bir otomatik yüklemede önceden yükleyin. Demo dünya gölgelendirici
> içerme dosyaları için bunu yapar ve `tests/run_checks.gd -- level_load_leak` her seviyeyi ayrı bir süreçte çıkış
> sızıntılarına karşı doğrular.

## Belgeler

Demo deposunda: `docs/tr/systems/levels.md` ve `docs/tr/integration.md`.

---

*Bu sayfa Iso & Orbit 2.0.0 sürümüne karşılık gelir.*
