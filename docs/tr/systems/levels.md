<!-- translation of docs/en/systems/levels.md @ 5a756bc46d0e -->
# Seviyeler

[← Belge dizini](../index.md)

> Bu, [İngilizce orijinalin](../../en/systems/levels.md) çevirisidir; fark varsa İngilizce sürüm doğrudur.

Seviyelerin nasıl yönetildiği ve değiştirildiği: `LevelHost` ve `LoadingScreen`, `LevelPortal` ve `SpawnPoint`, çok
seviyeli sunucular için `LevelSet`, `PlayableHero` ve demonun üç seviyesi. Yeniden kullanılabilir paket
`addons/iso_orbit/levels/` klasörüdür; `PlayableHero`, `ActionPrompt` ve oyun kabuğu (`gdscript/main.tscn`)
eklentilerden kurulan demo dosyalarıdır.

## Kabuk

`gdscript/main.tscn`, seviye geçişleri boyunca yüklü kalan kalıcı sahnedir. Etkin seviye `LevelHost` altında yer alırken
kahraman ve arayüz `LevelHost` düğümünün kardeşleri olarak kalır; böylece seviyeler onların etrafında değişir.

| Düğüm | Sınıf | Sorumluluk |
|---|---|---|
| `Levels` | `LevelHost` | Etkin seviyeyi tutar ve geçişleri yürütür (`initial_level` başlangıç seviyesini belirtir) |
| `Levels/World` | — | Editörde örneklendirilen başlangıç seviyesi (`shared/world/levels/world/world.tscn`) |
| `Hero` | `PlayableHero` | Girdi, kamera, tıklama işaretçisi ve yol önizlemesiyle oyuncu karakteri |
| `Hud/ActionPrompt` | `ActionPrompt` | Işınlanma platformları ve kullanılabilir nesneler için ortak eylem istemi |
| `Hud/Subtitles` | `SubtitleDisplay` | Zamanlı karakter konuşma altyazıları |
| `LoadingScreen` | `LoadingScreen` | Seviyeler yüklenirken gösterilen tam ekran geçiş katmanı |

`gdscript/main.gd` bunları birbirine bağlar:

| Sinyal | Kabuk eylemi |
|---|---|
| `LevelHost.portal_entered(portal)` | `portal` için eylem istemini gösterir (`auto_travel` değeri `true` değilse). Birden çok seçenek örtüştüğünde önce en yüksek `priority`, ardından en kısa yatay mesafe seçilir |
| `LevelHost.portal_exited(portal)` | O istemi gizler; kahraman hâlâ başka bir portal veya `Interactable` içindeyse onun istemini geri getirir |
| `ActionPrompt.confirmed(source)` | Kahramanın hâlâ `source` ile etkileşime girebildiğini doğrular, ardından `portal.travel()` çağırır veya `Interactable` düğümünü etkinleştirir |
| `LevelHost.level_change_started` | Eylem istemini, altyazıları ve HUD'ı gizler; kahraman kontrollerini devre dışı bırakır |
| `LevelHost.level_loaded(level, spawn)` | Daha önce keşfedilmiş `PointOfInterest` durumlarını geri yükler, seviye karakter konuşmalarını `SubtitleDisplay` bileşenine bağlar, kahramanı kamera arkasında olacak biçimde `spawn` noktasına yerleştirir ve yükleme ekranı arkasında HUD görünürlüğünü geri getirir |
| `LevelHost.level_change_finished` | Kahraman kontrollerini yeniden etkinleştirir |
| `LevelHost.level_change_failed` | HUD'ı geri getirir, kahraman kontrollerini yeniden etkinleştirir ve değişmeyen seviyedeki etkin portal istemini geri yükler |

Başlangıçta kabuk, kameranın ilk `OrbitCameraRig.start_yaw` açısını koruyarak kahramanı başlangıç seviyesinin `default`
doğuş noktasına yerleştirir; bir portaldan gelmek ise kamerayı doğuş noktasının −Z bakış yönünün arkasına hizalar.
Keşfedilen yerler oturum boyunca seviye yolu ve düğüm yoluna göre izlenir: bir seviyeyi yeniden yüklemek, iki kez
duyurulmamaları için bunları `PointOfInterest.mark_discovered()` ile işaretler (bir kayıt sistemi aynı listeyi
saklayabilir).

`Hero` örneği seviye geçişleri boyunca dayanıklılığını, seçili görünümünü ve süzülme durumunu koruyarak yaşar.
Işınlanma etkin hareketi temizler ve kamera takibini sıfırlar; kayıtlı tercihler `Settings` otomatik yüklemesinde kalır.

Portallar ve yakınlık izlemeli `Interactable` düğümleri (`addons/iso_orbit/interactables/`) kabukta tek bir etkin
istemi paylaşır. Birden çok seçenek örtüştüğünde kabuk önce en yüksek `priority` değerini, ardından en kısa yatay
mesafeyi seçer (histerezis ve hafif bakış yönü eşitlik bozmasıyla), kahraman hareket ettikçe canlı günceller ve seçili
nesneyi isteğe bağlı olarak vurgular. Tek bir E basışı veya isteme Sol tuşla tıklama yalnızca etkin seçeneği onaylar.
Seviye geçişi istemi gizler, başarılı bir geçiş listeyi temizler ve başarısız bir geçiş mevcut seviyedeki geçerli
istemi geri getirir.

## Seviye geçişi

Oyuncu bir ışınlanma platformunda durup E tuşuna bastığında veya eylem istemine Sol tuşla tıkladığında:

1. `portal.travel()` geçişi ister. `LevelHost` hedef sahne yolunu doğrular, iş parçacıklı bir yüklemeyi kuyruğa alır ve
   hemen döner. Geçiş ertelenmiş olarak (düğümlerin ağaçtan ayrılamadığı fizik geri çağrısı dışında)
   `level_change_started` yayarak başlar.
2. Oyun zaten duraklatılmamışsa veya `pause_game` değeri `false` değilse, konak sahne ağacını duraklatır (kamera imleç
   yakalamasını bırakıp gizli imleçleri geri getirerek).
3. `LoadingScreen`, bir sonraki işlenen kareyi (HUD gizlendikten sonra) yakalar, bulanıklaştırıp koyulaştırır, 0,35 sn
   içinde görünür hâle getirir, nazikçe %6 yakınlaştırır, hedef başlığını ile bir kontrol ipucunu gösterir ve ilerleme
   çubuğunu doldurmaya başlar.
4. `ResourceLoader.load_threaded_request()` seviyeyi arka planda yükler (ilerleme %0–85), ardından örneklendirir (%90)
   ve `level_built(level)` yayar. Bekletilen bir geçiş (`held = true`), `release_change()` çağrılana kadar burada
   duraklar.
5. `level_leaving(old_level)` tetiklenir, eski seviye portallarının bağlantısını kesip serbest bırakılmak üzere ağaçtan
   ayrılır, yeni seviye ağaca girer, portalları bağlanır ve kabuğun kahramanı yerleştirmesi için
   `level_loaded(new_level, spawn)` tetiklenir. Yükleme sırasında bir şey oyunu devam ettirdiyse konak değişim için
   yeniden duraklatır.
6. Hâlâ duraklatılmışken konak, yeni seviyedeki her `NavigationRegion3D` düğümü `NavigationServer3D` içine kaydolana
   kadar `navigation_timeout` (gerçek zaman) boyunca bekler (%95). Navigasyon sunucusu duraklatılmışken de
   eşzamanlandığı için yollar ilk etkin karede hazırdır.
7. Konak duraklatmayı bırakır ve gölgelendiricilerin derlenip kahramanın zemine oturması için yükleme ekranı arkasında
   `warmup_frames` kadar kare işler.
8. Başlangıçtan bu yana `min_loading_time` geçtiğinde çubuk %100'e ulaşır, yükleme ekranı soluklaşarak kaybolur ve
   `level_change_finished(level)` tetiklenir.

`LevelHost` bu durum makinesini eşyordam (coroutine) olmadan `SceneTree.process_frame` üzerinde ilerletir; böylece ağacı
duraklatmak kendi geçiş adımlarını hiçbir zaman tıkamaz.

`LevelHost` özellikleri:

| Özellik | Varsayılan | Anlam |
|---|---|---|
| `initial_level` | — (demoda `World`) | Başlangıçta etkin alt seviye (atanmazsa ilk `Node3D` alt düğümü; birden çok 3B alt düğüm varken atanmazsa **Scene** (Sahne) panelinde yapılandırma uyarısı gösterir) |
| `loading_screen` | — (demoda `LoadingScreen`) | İsteğe bağlı `LoadingScreen` katmanı; boşsa geçişler görünür biçimde gerçekleşir |
| `min_loading_time` | 0,6 sn | Yükleme ekranının görünür kalacağı en kısa gerçek zaman süresi (hızlı yüklemelerde rahatsız edici parlamaları önler) |
| `warmup_frames` | `3` | Gölgelendiricilerin derlenmesi ve fiziğin oturması için duraklatma bırakıldıktan sonra yükleme ekranı arkasında işlenen kare sayısı |
| `navigation_timeout` | 2 sn | Tüm yeni navigasyon bölgelerinin eşzamanlanması için en uzun gerçek zaman beklemesi (`0` beklemeyi atlar) |
| `pause_game` | `true` | Geçiş sırasında ağacı duraklat; adımlamayı sürdürmesi gereken çok oyunculu istemciler için `false` yapın |
| `portals_change_level` | `true` | Bir portal `travel_requested` yaydığında otomatik olarak `change_level()` çağır; oyun kodunda `portal_travel_requested` işlemek için `false` yapın |

`LevelHost` sinyalleri ve yöntemleri:

| Üye | Anlam |
|---|---|
| `level_change_started(path)` | Geçiş başladı; önceki seviye hâlâ etkindir |
| `level_built(level)` | Yeni seviye ağaç dışında örneklendirildi; bekletilen geçişler `release_change()` çağrılana kadar burada bekler |
| `level_leaving(level)` | Önceki seviye ağaçtan ayrılıyor ve kare sonunda serbest bırakılacak |
| `level_loaded(level, spawn)` | Yeni seviye ağaçta; yükleme ekranı hâlâ görünümü kaplarken karakteri `spawn` noktasına taşıyın |
| `level_change_finished(level)` | Geçiş tamamlandı ve yükleme ekranı kapandı |
| `level_change_failed(path, error)` | Geçiş başarısız oldu (yükleme hatasında `ERR_CANT_OPEN` veya kök `Node3D` değilse `ERR_INVALID_DATA`); mevcut seviye etkin kalır. `level_change_finished` yerine tetiklenir |
| `level_change_cancelled(path)` | Geçiş `cancel_change()` ile iptal edildi; `level_leaving` öncesinde eski seviye, sonrasında yeni seviye kalır. `level_change_finished` yerine tetiklenir |
| `portal_entered(portal)`, `portal_exited(portal)` | Bir gezgin etkin seviyedeki bir portala girdi veya çıktı |
| `portal_travel_requested(portal)` | Bir portal yolculuk istedi (`portals_change_level` değeri `true` iken otomatik işlenir) |
| `change_level(path, spawn_name = &"default", title = "", held = false)` | `path` yolunu doğrular ve bir geçiş başlatır (`held = true` değeri `release_change()` çağrılana kadar `level_built` aşamasında bekletir) |
| `release_change()` | Bekletilen bir geçişi sürdürür: bir sonraki karede `level_built` aşamasından ya da henüz oraya ulaşmadıysa orada durmadan (bekletilen yoksa `ERR_DOES_NOT_EXIST` döndürür) |
| `cancel_change()` | Etkin bir geçişi herhangi bir adımda iptal eder (çalışan geçiş yoksa `ERR_DOES_NOT_EXIST` döndürür) |
| `get_current_level()` | Etkin seviye düğümü veya başlatmadan önce `null` |
| `is_changing()` | Kabul edilen bir `change_level()` çağrısından bitiş, hata veya iptale kadar `true` |
| `find_spawn_point(spawn_name = &"default", level = null)` | Adlı bir doğuş noktası bulur (bkz. [Doğuş noktaları](#doğuş-noktaları)) |

Başlangıç seviyesi (`initial_level`) için `level_loaded` yayılmaz; `gdscript/main.gd` dosyasının yaptığı gibi `_ready()`
içinde `get_current_level()` ve `find_spawn_point()` ile başlatın.

`is_changing()` değeri `true` iken yapılan istekler `ERR_BUSY` döndürür. `change_level()` yolları anında doğrular;
eksik dosyalar için `ERR_FILE_NOT_FOUND`, sahne olmayan yollar için `ERR_INVALID_PARAMETER` döndürür. Başarısız
yüklemeler hata yazar, konağın duraklatmasını bırakır, `min_loading_time` beklemeden ekranı hemen kapatır, yeniden
denemelerin taze yüklenmesi için başarısız yükleyici girdisini toplar ve `level_change_failed` yayar.

Bekletilen bir geçiş (`held = true`), `release_change()` çağrılana kadar yükleme ekranı arkasında eski seviye etkin
hâlde `level_built` aşamasında duraklar — bir ağ istemcisi, sunucu seviyeyi gönderene kadar bunu kullanır.
`cancel_change()` çağrısı herhangi bir aşamada iptal eder: `level_leaving` öncesinde oluşturulan seviye serbest
bırakılır ve eski seviye kalır; `level_leaving` sonrasında yeni seviye kalır ve kalan beklemeler hemen biter (değişim
ortasında istenen iptal `level_loaded` hemen sonrasında tetiklenir). Konak duraklatmasını bırakır, ekranı kapatmaya
başlar ve `level_change_cancelled` yayar (bu işleyici içinde çağrılan yeni bir `change_level()` ekranı görüntüsünü
koruyarak mevcut solma durumundan geri getirir).

`LevelHost` yalnızca kendi oluşturduğu duraklatmayı bırakır. `level_change_finished` öncesinde duraklatma sahiplenen
menüler (`UiRoot`) açmaktan kaçının (demoda `LoadingScreen` etkinken F10'u engeller). Geçiş ortasında `LevelHost`
düğümünü ağaçtan çıkarmak geçişi iptal eder, bekleyen navigasyon beklemelerini keser, duraklatmasını bırakır ve açtığı
yükleme ekranını kapatır (ekran kardeş düğüm olarak hayatta kalsa bile, daha yeni bir ekran sahibini etkilemeden). Özel
bir ekran, geçersiz kılınmış `open()` yöntemi beklerken bile genel `close()` çağrısını alır ve bunu hiçbir zaman iki kez
almaz. Tutulan bir konağı yeniden eklemek yeni isteklere izin verir ve ağaca girmeden kuyruğa alınan istekler girişte
başlar (yeniden ayrılmak onları iptal eder). İptal edilen bir arka plan yüklemesi toplanana kadar sahipli kalır ve aynı
dosyayı yeniden istemek onu yeniden kullanır. `LevelHost` düğümünü serbest bırakmak (çıkışta dâhil) Godot'nun çıkışta
bekleyen yükleyici kaynaklarını sızdırmaması için etkin iş parçacıklı yüklemenin bitmesini bekler.

İsteğe bağlı bir `LoadingScreen` geçiş ortasında ağaçtan ayrılır veya serbest bırakılırsa, `LevelHost` onsuz devam eder
ve geçişi tamamlar. `LoadingScreen` zamanlaması ve `min_loading_time`, `Engine.time_scale` değerinden bağımsız gerçek
duvar saati zamanıyla çalışır. `warmup_frames` ayarı tüm tembel varlık takılmalarını değil yaygın ilk kare
gölgelendirici işini gizler — geçişleri gerçek seviye içeriğiniz ve işleyicinizle profilleyin.

## Portallar

`LevelPortal` bir `Area3D` düğümüdür (platform, kapı veya harita sınırı). Bir `CollisionShape3D` ile gezginin katmanını
(katman 2, `characters`) gören bir `collision_mask` verin; portalın kendi çarpışma katmanına ihtiyacı yoktur.
`LevelHost`, çalışma zamanında dinamik olarak eklenen portallar dâhil etkin seviyedeki tüm portalları izler. Bir
portalı başka bir seviyeye taşımak aboneliklerini aktarır ve içinde gezgin bulunan bir portalı kaldırmak etkin eylem
isteminin temizlenmesi için `portal_exited` yayar. Bir sinyal işleyicisi `travel_requested` sırasında portalı taşırsa,
eski konağı otomatik seviye değişimini atlar.

| Özellik | Varsayılan | Anlam |
|---|---|---|
| `target_level` | — | Hedef seviyenin sahne yolu (`res://` veya `uid://`); seviyeler döngüsel bağlanabilsin diye `PackedScene` yerine yol olarak saklanır |
| `target_spawn` | `default` | Hedef `SpawnPoint.spawn_name` |
| `title` | — | Eylem isteminde, yükleme ekranında ve isteğe bağlı tabelada gösterilen hedef adı (gösterildiği yerde çevrilir) |
| `title_label` | — | Portal üzerindeki isteğe bağlı `Label3D`; oyunda otomatik doldurulur ve kayıtlı sahne metnini değiştirmeden editörde önizlenir |
| `traveller_group` | `player` | Bu portalı kullanmasına izin verilen grup (yerelde ve ağ sunucularında `is_traveller(body)` ile denetlenir; bu yüzden oyuncuların karakterleri bu gruba ait olmalıdır) |
| `auto_travel` | `false` | Eylem istemi göstermeden girişte hemen yolculuğu tetikle |

Yaygın yapılandırmalar:

- **Onay platformu (demo varsayılanı):** `auto_travel = false`. `traveller_entered`/`traveller_exited` yayar
  (`LevelHost.portal_entered`/`portal_exited` olarak iletilir); kabuk "E Işınlan: <yer>" gösterir (Shift basılıyken
  bile çalışır); onayda kahramanın çözülme efektini oynatır (`DemoHeroDissolve`, yaklaşık bir saniye, bu sırada
  kontroller kapalıdır) ve ardından `portal.travel()` çağırır. Kahramanı başka bir seviyeye götürmeyen bir yolculukta
  kahraman yeniden eksiksiz görünür: konak değişikliği reddeder ya da ağ üzerinden sunucu
  `DemoTravelPolicy.STAYS_ON_LEVEL` gönderir (yolculuk reddedilir veya iptal edilir ya da aynı seviyedeki bir yere
  götürür). `travel_answer_wait` içinde (20 sn; sunucunun yanıtı bağlantıyla birlikte kaybolabilir) hiçbir seviye
  değişikliği başlamazsa kahraman kendiliğinden geri gelir; başarısız olan veya iptal edilen bir değişiklik arayüzü,
  kontrolleri ve eylem istemini geri verir.
- **Anlık kapı / harita sınırı:** `auto_travel = true`. Eylem istemi olmadan girişte hemen `travel()` çağırır.
- **Yükleme ekranı olmadan:** Arka plan yüklemesi bitince seviyeleri doğrudan değiştirmek için
  `LevelHost.loading_screen` alanını boş bırakın.
- **Betikle geçiş:** Ara sahnelerden veya menülerden doğrudan `LevelHost.change_level(path, spawn_name, title)` çağırın.

Hem `travel()` hem `auto_travel`, `travel_requested(portal)` yayar. `has_traveller()` portal içinde herhangi bir gezgin
olup olmadığını bildirir; `has_body(body)` ise `body` gövdesinin güncel fizik konumuna karşı anlık şekil örtüşme
sınaması yapar — ağ sunucularının istekleri varış fizik adımında (physics tick) doğrulayabilmesi için
`Area3D.get_overlapping_bodies()` yönteminin bir adımlık gecikmesinden kaçınır (farklı `LevelSet` 3B dünyalarında,
eşleşmeyen çarpışma maskelerinde veya izleme kapalıyken `false` döndürür). `is_traveller(body)`, `traveller_group`
üyeliğini denetler. Her `LevelPortal`, `level_portals` grubuna katılır.

Varış yapan karakterler hemen dönüş istemini veya bir `auto_travel` döngüsünü yeniden tetiklemesin diye hedef
`SpawnPoint` düğümlerini `Area3D` tetikleme şekillerinin içine değil platformların yanına yerleştirin.

## Doğuş noktaları

`SpawnPoint`, `spawn_name` (varsayılan `default`) özelliğine sahip bir `Marker3D` düğümüdür. Karakterler başlangıç
noktasında −Z ileri eksenine (3B tutamacın mavi +Z okunun tersi) bakarak doğar; `get_facing()` bu yatay birim vektörü
döndürür. Ayakların zemine basması için her `SpawnPoint` düğümünü zemine sıfır yerleştirin. Her `SpawnPoint`,
`spawn_points` grubuna katılır.

`LevelHost.find_spawn_point(name, level)`, `level` içinde (veya verilmezse geçerli seviyede) eşleşen `SpawnPoint`
düğümünü döndürür; bulamazsa `default` veya `null` değerine düşer (seviye geçişi sırasında eksik nokta uyarı yazdırır ve
köke düşer). Her seviye bir `default` doğuş noktası tanımlamalıdır; aramanın düğüm adını değil `spawn_name` özelliğini
eşleştirdiğini unutmayın (demoda `Start` ve `Arrival` ikisi de `spawn_name = &"default"` değerine sahiptir). Birden çok
nokta aynı `spawn_name` adını paylaşıyorsa sahne ağacı sırasındaki ilk nokta kazanır. `SpawnPoint.find(level, name)`
aynı aramayı `LevelHost` olmadan yapar.

Tek bir işaretçide birden çok karakter doğduğunda (çok oyunculu oyuncular gibi), `find_free_place(body, ignored = [])`,
`spacing` (1,5 m) aralıklı bir ızgarada en yakın engelsiz noktayı döndürür — önce işaretçi merkezi, sonra sırayla
sağ/sol, ardından arka sıralar. Bir aday nokta; `body` gövdesinin etkin çarpışma şekilleri çarpışan dünya geometrisine
veya karakterlere (`ignored` hariç) değmiyorsa, altında karakter olmayan katı zemin varsa ve `keep_out_of_areas` değeri
`true` iken gövdenin katmanıyla eşleşen izleyici bir `Area3D` ile örtüşmüyorsa (portallar, yakınlık alanları veya keşif
alanları içinde doğmayı önleyerek) geçerlidir. Döndürülen noktalar bir sonraki fizik adımına kadar ayrılmış kalır;
böylece eşzamanlı doğuşlar üst üste binmez (ayırmalar 3B dünya başına kapsanır ve `body` gövdesinin tam çarpışma şekli
dönüşümlerini gözetir). Gövdenin henüz ağaçta olması gerekmez. Arama gövdenin dünya yönelimini (ağaçta değilse kendi
tabanını) kullanır; yerleştirme gövdeyi döndürüyorsa amaçlanan küresel tabanıyla
`find_free_place_with_basis(body, body_basis, ignored = [])` çağırın. Boş yer yoksa `find_free_place()` işaretçi
başlangıç noktasına düşer ve uyarı yazdırır.

Rastgele bir dönüşümün etrafında arama yapmak için (örneğin katılan oyuncuyu ev sahibinin yanında doğurmak),
`SpawnPoint.find_free_place_around(near, origin, body, body_basis)` çağırın (isteğe bağlı `ignored = []`,
`spacing = 1.5`, `keep_out_of_areas = true`). Aramayı `near` dünyasında yapar: sıralar `origin` dönüşümünün x ekseni
boyunca uzanır ve z ekseni boyunca onun arkasına dizilir. Aynı dünya başına ayırmaları paylaşır ve boş yer yoksa `NAN`
vektörü döndürür.

## Aynı anda birden fazla seviye

Oyuncuları farklı seviyelerde barındıran çok oyunculu bir sunucu `LevelSet` (`addons/iso_orbit/levels/level_set.gd`)
kullanır; fizik, navigasyon haritaları ve aydınlatma seviye başına yalıtılmış kalsın diye her seviyeyi
`own_world_3d = true` ayarlı, görüntü işlemeyen bir `SubViewport` içine yerleştirir.

| Üye | Anlam |
|---|---|
| `initial_level` | `LevelSet` ağaca girdiğinde hemen yüklenen sahne yolu (isteğe bağlı) |
| `add_level(path)` | Bir seviyeyi eşzamansız yükler (`OK`, `ERR_ALREADY_EXISTS`, `ERR_BUSY`, `ERR_FILE_NOT_FOUND`, `ERR_INVALID_PARAMETER`) |
| `level_made(level)` | Dünyasına girmeden önce örneklendirildi (`initial_level` dâhil); ağ sunucuları `_ready()` öncesinde uzay nesnelerini burada kaydeder |
| `level_added(level)`, `level_add_failed(path, error)` | Seviye dünyasına eklendi veya başarısız oldu (`ERR_CANT_OPEN` / `ERR_INVALID_DATA`) |
| `remove_level(level)` | Bir seviyeyi yalıtılmış dünyasıyla birlikte bellekten kaldırır |
| `level_leaving(level)` | `remove_level()` seviyenin düğümlerini ağaçtan çıkarmadan hemen önce yayılır |
| `get_level(path)`, `get_levels()`, `is_loading(path)` | Yüklü seviyeleri yola göre arar, tüm yüklü seviyeleri ekleme sırasıyla listeler veya bekleyen yüklemeleri denetler |
| `get_level_of(node)` | `node` düğümünün dünyasına sahip seviyeyi veya `null` döndürür |
| `get_container(level)`, `move_into(node, level, at)` | O dünyadaki dinamik varlıklar (oyuncular gibi) için kardeş kapsayıcıyı döndürür ve fizik eski dünya konumunu hiç görmesin diye `node` düğümünü ağaca girmeden önce `at` küresel dönüşümüyle oraya taşır |
| `find_spawn_point(level, name)` | `level` üzerinde adlı bir `SpawnPoint` bulur |

`NavigationMover` ve fizik sorguları her zaman güncel `World3D` dünyasını okuduğu için taşınan karakterler yeni
dünyalarında çalışmayı sürdürür. `remove_level()` çağırmadan önce oyuncuları seviyeden çıkarın.
`LevelSet.file_of(path)`, `uid://` ve göreli yolları alttaki sahne yoluna standartlaştırır. `LevelSet` düğümünü serbest
bırakmak, çıkışta yükleyici sızıntılarını önlemek için etkin arka plan yüklemesinin bitmesini bekler.

Çok oyunculuda `adapter_levels_to_network`, `LevelSet` (sunucu) ve `LevelHost` (istemci) bileşenlerini `NetSession`
oturumuna bağlar (bkz.
[adapter_levels_to_network README](../../../addons/iso_orbit/adapter_levels_to_network/README.tr.md)).

## Yükleme ekranı

`LoadingScreen`, duraklatılmışken çalışan 20. katmanda (`UiRoot` pencerelerinin üzerinde) bir `CanvasLayer` düğümüdür.
Açıkken, açıkça izin verilen katman denetimleri dışında Sol tuşla tıklamalar ve F10 dâhil oyun girdilerini engeller.

`open(title)` ve `close()` eşzamansız başlar ve hemen döner. `open()` çağrısından iki kare sonra (HUD gizlendikten
sonra) `LoadingScreen` çerçeve dokusunu yakalar, görünür olur, `is_covering()` değerini `true` yapar ve `covered` yayar.
`close()` çubuğu tamamlar, soluklaştırarak kapatır, `is_open()` değerini `false` yapar ve `gone` yayar. Ekranın nereye
gideceğine, bulunduğu durumdan başlayarak son `open()` veya `close()` çağrısı karar verir: kapanırken yeniden açmak
yakalanmış görüntüyü yeniden kullanır, yakalama yapılmadan kapatmak ise kare yakalamadan hemen çıkar. Ağaçtan ayrılmak
ekranın işlemini sonlandırır.

| Özellik | Varsayılan | Anlam |
|---|---|---|
| `tips` | boş (`gdscript/main.tscn` içinde 6 ipucu) | Rastgele sırada gösterilen ve `tip_format` üzerinden biçimlendirilen çevrilmiş metinler |
| `tip_format` | boş (`gdscript/main.gd` içinde `InputNames.format`) | `{action}` tuş belirteçlerini yerleştiren isteğe bağlı `Callable` (bkz. [Metinlerdeki tuş adları](ui.md#metinlerdeki-tuş-adları)) |
| `tip_time` | 6 sn | İpucu başına gösterim süresi (ipuçları arasında 0,25 sn sönme / 0,25 sn belirme ile) |
| `fade_time` | 0,35 sn | Ekranın belirme ve sönme süresi |
| `zoom` | `0.06` | Yükleme sırasında hafif arka plan yakınlaştırma oranı |
| `zoom_time` | 12 sn | Arka plan yakınlaştırma süresi |

Yakalanan kare 8× küçültülür ve `loading_background.gdshader` (bulanıklık, koyulaştırma, vinyet) ile gölgelenir; kare
üretmeyen başsız veya simge durumuna küçültülmüş çalıştırmalarda düz koyu arka plan gösterilir. İlerleme çubuğu monoton
biçimde ilerler.

Görsel biçimlendirme `loading_screen_theme.tres` (`LoadingTitle`, `LoadingBar`, `LoadingTip` çeşitleri) dosyasından
gelir. Yerleşimi özelleştirmek için `Root` (`Control`) ile benzersiz adlı `%Background` (`TextureRect`), `%Title`
(`Label`), `%Tip` (`Label`) ve `%Bar` (`ProgressBar`) düğümlerini koruyarak `loading_screen.tscn` sahnesini çoğaltın.
Alt sınıflar `is_covering()` ve `is_open()` sözleşmesine uyarak `open()`, `set_progress()` ve `close()` yöntemlerini
geçersiz kılabilir. Sorgular: `is_covering()` (ekran oyunu kaplıyor ve kapanmıyor), `is_open()` (ekran açık, açılıyor
veya kapanıyor), `get_shown_progress()` (`0`–`1`), `get_tip()` ve `refresh()` (zamanlayıcısını sıfırlamadan etkin
ipucunu yeniden çevirir ve biçimlendirir; demo `ActionTexts.GROUP` grubuna katılır).

Yükleme sırasında kritik katmanların (bağlantı kesildi iletişim kutusu gibi) etkileşimli kalması için
`let_input_through(control)` çağırın: denetimin üzerindeki fare olayları ve odak onun içindeyken diğer olaylar arayüze
ulaşır; `stop_letting_through(control)` bunu sonlandırır. Bu olaylar ağaçta daha önceki düğümlerin `_input()`
yöntemlerine de ulaşır (demo, seviye değişimi sırasında kahramanın kontrollerini kapatır); arayüzün işlemeden bıraktığı
her şeyi ekran kendi kısayol ve işlenmemiş girdi işleyicilerinde tüketir. Bu girdinin seviyeye sızmaması için
`LoadingScreen` düğümünü sahne ağacında oynanış düğümlerinden sonra tutun (`main.tscn` içinde olduğu gibi). Denetimin
üzerinde basılan bir fare tuşu bırakılışını denetimin dışında da alır; böylece denetim hiçbir zaman basılı kalmaz.

## Oynanabilir kahraman

`gdscript/player/playable_hero.tscn`, eksiksiz oyuncu kahramanını paketler: `Character` (`player.tscn`, `player` grubu),
`PointClickMoveInput`, `CharacterActionInput`, `OrbitCameraRig` + `CameraArm` + `Camera3D`, `ClickMarker` ve
`NavigationPathView`, sahne ve betik bağlantıları önceden yapılmış hâlde (`playable_hero.gd` ayrıca `ClickMarker`
işaretçisini `GroundCharacter.get_ground_surface()` ve `ClickMarker.show_at(point, normal)` ile tıklanan zemin eğimine
hizalar). Girdi düğümleri `player.tscn` içinde değil burada yaşadığı için yapay zekâ `player.tscn` sahnesini doğrudan
sürebilir.

`PlayableHero` (`playable_hero.gd`), türlendirilmiş düğüm başvurularını (`character`, `mover`, `input`, `actions`,
`camera_rig`, `camera_arm`, `camera`, `click_marker`, `path_view` ile `sounds`, `appearance`, `hover`, `silhouette`) ve
üç üst düzey denetimi sunar:

| Üye | Etki |
|---|---|
| `teleport(place, facing = Vector3.ZERO, turn_camera = true)` | Etkin fare girdisini iptal eder (`PointClickMoveInput.cancel()`), `character` düğümünü anında ışınlar (`GroundCharacter.teleport()`), `turn_camera` değeri `true` iken kamera yatay açısını `facing` yönüne hizalar, kamerayı oturtur ve takip geçmişini sıfırlar. `facing` değerini `Vector3.ZERO` bırakmak mevcut karakter ve kamera bakışını korur |
| `place_at(marker, turn_camera = true)` | `marker.global_position` konumuna, `marker` düğümünün −Z eksenine bakacak biçimde `teleport()` çağırır |
| `controls_enabled` | `false` iken: etkin fare girdisini iptal eder, hızlı koşu (sprint) isteğini temizler ve kamera yörüngesini etkin bırakarak girdi düğümlerini duraklatır (ayrıca `mover.stop()` veya `teleport()` çağrılmadıkça mevcut tıklayarak hareket yolu sürer). `true` iken: girdi işlemeyi geri yükler |

Çalışma zamanında `PlayableHero` kök düğümünü hiçbir zaman taşımayın — `Character` onun içinde hareket eder ve kamera
`Character` düğümünü izler. `PlayableHero`, `LevelHost` olmadan da çalışır: kendi seviye yükleyiciniz bittiğinde
`place_at()` çağırın.

## Demonun seviyeleri

**Yeşil Vadi** (`shared/world/levels/world/world.tscn`; bkz. [Dünya ve navigasyon](world-and-navigation.md)), `Travel`
altında şunları barındırır: başlangıç noktasında kuzeye bakan `Start` (`spawn_name = &"default"`), başlangıcın 12 m
kuzeyinde Kadim Çember yanındaki `IslandPad` ve `YardPad`, ayrıca bu platformların yanındaki `FromIsland`
(`spawn_name = &"from_island"`) ve `FromYard` (`spawn_name = &"from_yard"`). Başlangıcın yanında `Things/Lever` kolu
`Things/Brazier` mangalını açıp kapatır (uzaktan Sol tuşla tıklayın veya yakında durup E tuşuna basın; her iki hazır
sahne de `shared/world/levels/world/brazier/` içindedir). Her üç seviye de örnek bazlı hedef ayarlarıyla
`shared/world/props/teleport_pad/teleport_pad.tscn` sahnesini yeniden kullanır.

**Issız Ada** (`shared/world/levels/island/island.tscn`), Yeşil Vadi'nin ortak dekor ve gölgelendiricileriyle adaya
özgü iki malzemeden kurulmuş 30 m çapında bir adadır:

- `island_ground.tres`: `roads` kapatılmış vadi çim gölgelendiricisi (toprak yollar Yeşil Vadi dünya koordinatlarında
  tanımlı olduğu için);
- `lake_water.tres`: daha açık mavi ve daha güçlü dalgalı 600 m ufuk düzlemi;
- kayalık kıyı şeridi ve dokuz granit/kuvars tarla kayası;
- fizik katmanı 4 (`bounds`) üzerinde karakterleri engelleyip Sol tuşla tıklamaları ve `CameraArm` kolunu geçiren
  görünmez sınır halkası (`Edge`, 14,5 m yarıçapta 24 kutu; adanın 1 ve 4. katmanlardaki navigasyon fırınlamasına
  dâhildir);
- kuzeyde Münzevinin Kampı (çadır, kamp ateşi, variller ve `Places` altında bir `PointOfInterest`);
- güneyde kuzeye bakan `Arrival` (`spawn_name = &"default"`) ve Yeşil Vadi'nin `from_island` doğuş noktasına döndüren
  `HomePad`;
- kendi gömülü `NavigationMesh` kaynağı (bkz.
  [Navigasyon örgüsünü yeniden fırınlama](world-and-navigation.md#navigasyon-örgüsünü-yeniden-fırınlama)).

`Things/Boat` teknesi `Routes/BoatRoute` (ada sınırının dışında kapalı bir eğri) boyunca 2 m/sn hızla ilerler; konumunu
ve sallanmasını tamamen metre cinsinden sarmalanmış rota mesafesinden hesaplar. Teknenin çarpışması yoktur; `Sailing`
alt düğümünü devre dışı bırakmak haricî kodun (bir ağ şeması gibi) ilerlemesini doğrudan sürmesine izin verir.

**Etkileşim Alanı** (`shared/world/levels/interact_yard/interact_yard.tscn`), Yeşil Vadi'deki `YardPad` üzerinden
ulaşılan ve `HomePad` ile `from_yard` noktasına dönen, 8 istasyonla `Interactable` yapılandırmalarını sergileyen bir
kalibrasyon avlusudur: eşit öncelikli çakışma, öncelik baskınlığı, iç içe menziller, özel tıklama `approach_point`
noktası, duvar engellemesi, devre dışı ve ulaşılamaz durumlar, üçlü çakışma ve tek taraflı `proximity_area`.

Her üç seviye de `shared/world/lighting/world_environment_vibrant.tres` ortamını paylaşır; seviye bazlı `Sun` düğümleri
**Ayarlar (F10) → Görüntü** sekmesi için `WorldLighting` ile bağlanır (bkz.
[Ayarlar: Görüntü](../settings.md#görüntü-image)). Altındaki navigasyon örgüleri kesintisiz kalsın diye ışınlanma
platformu hazır sahnesinin çarpışması yoktur.

## Yeni seviye ekleme

1. Aydınlatma, 1. katmanda yürünebilir zemin ve engel çarpıştırıcıları barındıran bir `NavigationRegion3D` ve zeminde
   `spawn_name = &"default"` ayarlı bir `SpawnPoint` içeren `Node3D` köklü bir sahne oluşturun. Görünmez çevre
   duvarlarını fizik katmanı 4 (`bounds`) üzerine yerleştirin.
2. **Scene** (Sahne) panelinde `NavigationRegion3D` düğümünü seçin, yeni ve benzersiz bir `NavigationMesh` atayın ve
   proje ayarlarınıza göre yapılandırın (**Geometry → Parsed Geometry Type** = `Static Colliders`, **Geometry →
   Collision Mask** = katman 1, sınır kullanılıyorsa ek olarak katman 4, **Cells → Cell Height** = `0.025 m`, **Cells →
   Cell Size** = `0.25 m`, **Agents → Radius** = `0.5 m`, **Agents → Height** = `1.8 m`, **Agents → Max Climb** =
   `0.3 m`, **Agents → Max Slope** = `40°`, **Filters → Walkable Low Height Spans** = **On**). **3B görünüm araç
   çubuğunda** **Bake NavigationMesh** düğmesine tıklayıp kaydedin (mevcut bir demo `NavigationMesh` kopyalıyorsanız
   önce **Make Unique** (Benzersiz Yap) tıklayın ve yükseklik ile filtreleri doğrulayın). Bkz.
   [Fizik katmanları ve navigasyon](world-and-navigation.md#fizik-katmanları-ve-navigasyon).
3. Seviyeyi `target_level` ve `target_spawn` ayarlayarak `teleport_pad.tscn` (veya özel bir `LevelPortal`) ile bağlayın
   ve dönüş doğuş noktalarını her portalın tetikleme alanının dışına yerleştirin.
4. Her portal ve `PointOfInterest` başlığını `l10n/ui/*.po` dosyalarına ekleyin: `tests/localization_checks.gd`
   başlangıç seviyesinden portallarla ulaşılabilen tüm seviyeleri dolaşır ve eksik çevirileri bildirir (yalnızca koddan
   çağrılan `change_level()` ile ulaşılan seviyeler otomatik dolaşılmaz).

---

*Bu sayfa Iso & Orbit 2.0.1 sürümüne karşılık gelir.*
