<!-- translation of docs/en/systems/world-and-navigation.md @ 88c19037f04e -->
# Dünya ve navigasyon

[← Belge dizini](../index.md)

> Bu, [İngilizce orijinalin](../../en/systems/world-and-navigation.md) çevirisidir; fark varsa İngilizce sürüm doğrudur.

Demo Yeşil Vadi'de (`shared/world/levels/world/world.tscn`) başlar. Toprak bir patika başlangıç mangalından Kadim
Çember'e gider; çemberdeki sütun aralığı yamaçtaki sinyal kulesini çerçeveler; çemberin yanındaki kristal ışınlanma
platformu Issız Ada'ya çıkar. Seviyeler arası geçiş düzeni için [Demonun seviyeleri](levels.md#demonun-seviyeleri)
bölümüne bakın.

## Fizik katmanları ve navigasyon

Engeller fizik katmanı 1 (`world`) üzerinde `StaticBody3D` düğümleri, hareket eden karakterler katman 2 (`characters`),
yalnızca kamerayı engelleyen yapılar katman 3 (`camera`), görünmez çevre duvarları katman 4 (`bounds`) ve tıklanabilir
etkileşimli hacimler katman 5 (`interactables`) üzerindedir; bkz.
[Fizik katmanları](../project-setup.md#fizik-katmanları). Navigasyon örgüleri, rotaların köşelerden rahatça uzak
kalması için kahramanın 0,35 m kapsülünden daha geniş 0,5 m ajan yarıçapıyla katman 1 çarpıştırıcılarından (Issız
Ada'da ek olarak katman 4) fırınlanır.

| Inspector (Denetleyici) grubu → özellik | Betik özelliği | Demo değeri | Neden |
|---|---|---|---|
| **Agents → Radius** | `agent_radius` | `0.5 m` | 0,35 m kapsül etrafında yolları köşelerden uzak tutar |
| **Agents → Height** | `agent_height` | `1.75 m` | Önceden fırınlanmış demo değeri; tavanlı yeni seviyelerde en az tam kapsül yüksekliğini (`1.8 m`) kullanın |
| **Agents → Max Climb** | `agent_max_climb` | `0.3 m` (12 hücre) | `GroundCharacter.max_step_height` ile eşleşir |
| **Agents → Max Slope** | `agent_max_slope` | `40°` | `floor_max_angle` (45°) altında kalarak dik dağ duvarlarını örgü dışında tutar |
| **Cells → Cell Height** | `cell_height` | `0.025 m` | Merdivenler için ince dikey çözünürlük; `navigation/3d/default_cell_height` ile eşleşmelidir |
| **Cells → Cell Size** | `cell_size` | `0.25 m` | Yatay fırınlama çözünürlüğü; `navigation/3d/default_cell_size` ile eşleşmelidir |
| **Geometry → Parsed Geometry Type** | `geometry_parsed_geometry_type` | `Static Colliders` | Görsel örgüler yerine fizik çarpıştırıcılarını (örgüsüz görünmez duvarlar dâhil) fırınlar |
| **Geometry → Collision Mask** | `geometry_collision_mask` | Katman 1 (ada: 1 ve 4) | Dünya engellerini ve ada sınırlarını içerir; hareket eden karakterleri dışlar |
| **Geometry → Source Geometry Mode** | `geometry_source_geometry_mode` | `Group With Children` (Yeşil Vadi) / `Root Node Children` (ada) | Yeşil Vadi, `NavigationRegion3D` dışındaki katı etkileşimli dekorların da fırınlanması için `World` düğümünü `navigation_mesh_source_group` grubuna etiketler |
| **Filters → Walkable Low Height Spans** | `filter_walkable_low_height_spans` | Demoda **Off** | **Agents → Height** değerinden kısa alanları dışlamak için tavanlı yeni seviyelerde etkinleştirin (**On**) |

**Navigasyonu fizikle uyumlu tutun:** **Agents → Max Climb** değerini `GroundCharacter.max_step_height` (0,3 m)
değerinden yüksek, **Agents → Max Slope** değerini ise `CharacterBody3D.floor_max_angle` (45° karşısında 40°)
değerinden dik yapmayın, ardından yeniden fırınlayın. Voksel taraması geometriyi hücre sınırlarına yuvarladığından,
tırmanılabilir en yüksek basamağı ve yasaklı en kısa kenarı her zaman oyun içinde sınayın (demo 0,2 m merdivenleri
doğrular ve 0,4 m bloğu reddeder). İnce 0,025 m dikey hücreler bu yükseklik farklarını ayırt edilebilir kılar.

Tavanlı yeni seviyelerde **Agents → Height** değerini en az tam kapsül yüksekliği (1,8 m) yapın, **Filters → Walkable
Low Height Spans** seçeneğini açın ve tavan çarpıştırıcılarını fırınlamaya dâhil edin. `CharacterHover` görsel modeli
kapsülün üzerine kaldırdığından görsel tavan açıklığını ayrıca denetlemeyi unutmayın. Kapsül yarıçapını değiştirirseniz
**Agents → Radius** değerini güncelleyin, dar koridorları sınayın ve yeniden fırınlayın.

Navigasyon haritasını ve her `NavigationMesh` kaynağını her zaman **Cell Height** (**Project → Project Settings →
General → Navigation → 3D → Default Cell Height** (Proje → Proje Ayarları → Genel → Gezinti → 3B → Varsayılan Hücre
Yüksekliği) içinde `0.025 m`) ve **Cell Size** (`0.25 m`, `default_cell_size`) değerlerinde eşzamanlı tutun.
Vokselleştirme ayrıntıları için Godot'nun
[NavigationMesh belgelerine](https://docs.godotengine.org/en/stable/classes/class_navigationmesh.html) bakın.

Fırınlanmış bir `NavigationMesh`, fiziksel zeminin biraz üzerinde durur; dikey yüksekliği fizik yönetirken
`NavigationMover` yol noktalarını yatay XZ düzleminde izler. Fırınlama girdilerini fizik katmanları süzer; çalışma
zamanı yol sorgularını ise `NavigationRegion3D` navigasyon katmanları ile `NavigationMover.navigation_layers` süzer.

Yol bulunamadığında `NavigationMover` düz çizgi hareketine düşer; erişilemeyen bir hedef de tıklamadan önce duran kısmi
bir yol üretebilir. Hareket ayarlarını kurcalamadan önce editör menü çubuğundan **Debug → Visible Navigation** (Hata
Ayıklama → Görünür Gezinti) ile örgüyü inceleyin ve oyun içinde **Ayarlar (F10) → Arayüz → Karakter yol çizgisi**
seçeneğini açın (bkz. [NavigationMover](locomotion.md#navigationmover)).

## Navigasyon örgüsünü yeniden fırınlama

Her seviye önceden fırınlanmış `NavigationMesh` kaynağını doğrudan kendi sahnesinde saklar
(`shared/world/levels/world/world.tscn` ve `shared/world/levels/island/island.tscn`); oyun çalışma zamanında örgü
fırınlamaz. Seviye geometrisini her değiştirdiğinizde örgüyü yeniden fırınlayın. Yeşil Vadi, `NavigationRegion3D`
dışındaki katı dekorları katmak için **Group With Children** (`World` üzerinde `navigation_mesh_source_group`); Issız
Ada ise 1 ve 4. katmanlarla **Root Node Children** kullanır.

**Ne zaman yeniden fırınlanmalı:** Katman 1 (`world`) üzerindeki herhangi bir çarpıştırıcıyı — kayalar, sandıklar,
duvarlar, ağaçlar, `StaticProp` örnekleri (`dimensions` düzenlemeleri dâhil), durağan NPC'ler veya arazi — ekledikten,
taşıdıktan, sildikten veya yeniden boyutlandırdıktan sonra ve Issız Ada'da katman 4 (`bounds`) duvarlarını düzenledikten
sonra. Salt görsel düzenlemeler, katman 3 (`camera`) engelleyicileri, katman 2 hareketli karakterler veya `Area3D`
tetikleyicileri için yeniden fırınlama gerekmez. Yeniden fırınlamayı atlamak, yolların taşınmış engellerin içinden
geçmesine veya boş alanların etrafından dolaşmasına neden olur.

**Editörde adımlar:**

1. Seviye sahnesini (`world.tscn` veya `island.tscn`) açın.
2. **Scene** (Sahne) panelinde `NavigationRegion3D` düğümünü seçin.
3. **3B görünüm araç çubuğunda** (3B editörün üst kısmında) **Bake NavigationMesh** düğmesine tıklayın. Kısa bir süre
   sonra mavi navigasyon katmanı güncellenir — engellerin çevresinde 0,5 m pay açar ve boşalan alanı doldurur.
4. Güncellenmiş `NavigationMesh` kaynağını sahne dosyasına yazmak için sahneyi kaydedin (Ctrl+S).

Fırınlama ayarlarını incelemek veya düzenlemek için **Scene** (Sahne) panelinde `NavigationRegion3D` düğümünü seçin ve
**Inspector** (Denetleyici) → **NavigationRegion3D → Navigation Mesh** bölümünü genişletin.

Demo seviyelerini yeniden fırınladıktan sonra rotaların hâlâ geçtiğini doğrulamak için başsız testleri
([Testler](../testing.md)) çalıştırın. Editörden çalıştırırken navigasyonu canlı incelemek için editörün üst menü
çubuğunda **Debug → Visible Navigation** (Hata Ayıklama → Görünür Gezinti) ve oyun içinde **Ayarlar (F10) → Arayüz →
Karakter yol çizgisi** seçeneklerini etkinleştirin.

## Seviye

- **Merkez (doğuş alanı):** Yıkık sütunlardan bir halka, başlangıca dönük U biçimli bir yol bulma tuzağı, geçitli uzun
  bir duvar, sandıklar, bir koru, bir çit labirenti ve batısında rampa, doğusunda yedi adet 0,2 m merdiven (0,4 m
  basamak derinliği, tek statik gövde) bulunan 1,6 m yüksekliğinde bir platformla çevrilidir. Otomatik testler bu
  yerleşimlere dayanır.
- **Yollar:** Güney çitinden duvar geçidi boyunca başlangıca, dağ patikası girişine, yıkıntılara, kampa, rampaya ve
  çiftliğe uzanan toprak şeritler. `shared/world/shaders/terrain.gdshaderinc` içindeki `ROADS` tarafından (hem zeminde
  hem dağ eteği çiminde) prosedürel olarak çizilir ve oynanış etkisi yoktur. Patika girişi batıdan girer; hemen doğusu
  dik 4 m bir uçurumdur.
- **Dekorlar (`shared/world/props/`):** Çevre ormanı ve kuzeybatı korusu (`trees/`), çalılar, tarla kayaları
  (`stones/`), doğuda Yolcular Kampı (çadır, titreyen kamp ateşi, variller) ve güneybatıda Kuyu Başındaki Çiftlik (ev ve
  kuyu).
- **Dağ:** Kuzeydoğuda zirveye çıkan tek bir sarmal patikayla 10 m yükseklikte.
- **Kol ve mangal:** Başlangıcın yanında her ikisi de navigasyona fırınlanmış ayrı `StaticProp` hazır sahneleri
  (`shared/world/levels/world/brazier/`). Kolun `Interactable` bileşeni üzerine gelme vurgusunu, uzaktan Sol tuşla
  tıklamaları ve yakındaki eylem istemini yönetirken ayrı bir silindir çarpıştırıcı kol tabanına yürümeyi engeller;
  kolu çevirmek mangalın alevlerini ve ışığını yakar veya söndürür. Issız Ada'nın görsel teknesi
  [Demonun seviyeleri](levels.md#demonun-seviyeleri) bölümünde anlatılır.
- **On kahraman görünümü:** Güney duvarı boyunca geçidin doğusunda numaralı bir sıra hâlinde dururlar (bkz.
  [Kahraman görünümleri](characters.md#kahraman-görünümleri)).

Her katı dekorun bir `StaticProp` kökü vardır: kökünden taşıyın ve model ile çarpışmayı `dimensions` üzerinden birlikte
yeniden boyutlandırın (bkz. [Katı dekor nesneleri](../editor_authoring.md#katı-dekor-nesneleri)). Vadi ve ada,
`shared/world/props/stones/` içindeki dışbükey çarpışmalı kayaları paylaşır. Bir seviyede dekor örneklerini
düzenledikten sonra navigasyonu yeniden fırınlayın. Gerileme testleri belirli demo engel konumlarına bağlı olduğundan,
özel yerleşimleri ayrı bir seviyede kurun veya demo geometrisi değişiklikleriyle birlikte testleri de güncelleyin.

### Yerler ve NPC'ler

Yeşil Vadi'deki dört `PointOfInterest` alanı ilk girişte "Keşfedildi: …" başlığını tetikler. Durağan NPC'ler baş üstü
`Label3D` adlarıyla her dönüm noktasında durur; Şövalye çiftlikten çıkıp devriye atar.

| Yer | Konum | NPC'ler |
|---|---|---|
| Rüzgârlı Doruk | Dağ zirvesi (kuzeydoğu) | Kristal sunağın yanında Büyücü |
| Yolcular Kampı | Doğu (çadır, kamp ateşi, variller) | Ateşin başında Korucu ve Cüce |
| Kuyu Başındaki Çiftlik | Güneybatı (ev, kuyu) | Çit labirentinden geçip dönerek devriye atan Şövalye |
| Kadim Çember | Yıkık sütun halkası (başlangıcın kuzeybatısı) | Sunağın yanında Haydut |

Durağan NPC'ler, navigasyonun etraflarından dolaşabilmesi için `World/NavigationRegion3D/Characters` altında katman 1
`StaticBody3D` kapsülleridir. Şövalye, `World/Routes/KnightPatrol` rotasını çit labirentinden geçip dönerek yürüyen ve
turlar arasında 10 sn bekleyen katman 2 bir `PatrolActor` düğümüdür
([PatrolController](locomotion.md#patrolcontroller-bir-rotada-yürüme)). Önünde 1 m içinde yolunu kesmek devriyesini
durdurur ve engelleyene yumuşakça dönmesini sağlar; 2,5 sn sonra bir altyazı repliği söyler. Issız Ada'da devriye atan
bir Korucu `Arrival` yakınında her yol noktasında 1 sn bekleyerek kısa bir döngü yürür. Dönüm noktası tetikleme alanları
`World/Places` altındadır (Rüzgârlı Doruk `mountain.tscn` içindedir).

**Yeni yer ekleme:** Herhangi bir seviyeye bir `PointOfInterest` (`collision_mask` içinde katman 2 bulunan bir `Area3D`,
bir `CollisionShape3D` ve bir `title`) ekleyin. `DiscoveryToast`, elle sinyal bağlamadan `points_of_interest` grubu
üzerinden tüm yerleri otomatik bulur. `title` değerini `l10n/ui/*.po` dosyalarına ekleyin (bkz.
[Çeviriler](ui.md#çeviriler)). Issız Ada beşinci bir yer olarak Münzevinin Kampı'nı ekler.

## Yüzeyler

Çoğu dünya yüzeyi, `shared/world/shaders/` içindeki özel gölgelendiricileri `shared/world/materials/` içindeki ortak
palet malzemeleriyle veya sahneye özgü malzemelerle eşleştirir (düz `StandardMaterial3D` istisnaları bu bölümün sonunda
listelenir). Yeniden boyutlandırılan kutularda desenler esnemesin diye nesne boyutlarına bağlı makro yapı — taş
sıraları, tahtalar, ahşap karkas, varil çıtaları, sütun yivleri, toprak yollar, kaya katmanları — gölgelendirici başına
hesaplanır. Yüksek frekanslı mikro ayrıntı (çim yaprakları, çakıllar, yapraklar, kabuk, taş dokusu) fırınlanmış
dikişsiz dokulardan gelir.

| Yüzey | Gölgelendirici | Görsel ayrıntılar |
|---|---|---|
| Duvarlar, platform, rampa, merdivenler | `stone_masonry` | Kutu yüksekliğine uydurulmuş kaydırılmış taş sıraları, blok başına ton/doku/çentik, normal kabartması, zemin kiri ve yosun |
| Çit labirenti | `hedge_foliage` | Derin iç boşluklu ve yer değiştirilmiş düzensiz kenarlı iki katmanlı döndürülmüş yapraklar |
| Sandıklar, çit | `wood_planks` | Halkalı, damarlı, budaklı, aralıklı yıpranmış tahtalar, sandık çerçeveleri/destekleri/çivileri ve 2,5 m çit direkleri |
| Sütunlar, kuyu | `stone_column` | Normal haritalı yivler, 0,8 m tamburlar, düz kaide, akıntı izleri, çatlaklar, liken ve yosun (kuyuda yuvarlak taş örgü) |
| Kayalar, dikili taşlar | `rock` | Damarlı, çatlaklı, üstü likenli ve tabanı yosunlu üç düzlemli (`triplanar.gdshaderinc`) taneli taş |
| Ev duvarları | `timber_plaster` | Lekeli, ince çatlaklı, kirişli ve taş subasmanlı ahşap karkaslı sıva |
| Ev ve kuyu çatıları | `thatch` | Alt sıra gölgeli, eğimli saman telli, bağlı mahyalı ve yosunlu katmanlı saz sıraları |
| Çadır, kanat, sancak | `canvas` | Dikişli, kıvrımlı, yamalı dokuma paneller ve sancak kenarı/arması |
| Variller | `barrel` | Ayrı çıtalar, paslı demir çemberler ve tahta kapak |
| Kütükler, gövdeler, sancak direği, yelkenli | `bark` | Taban/kuzey yosunlu yarıklı kabuk; kömürleşmiş közlü kamp ateşi kütükleri; yelkenlinin pürüzsüz ahşabında düğüm konumuna göre kaydırma kapalıdır (`vary_by_position = false`), böylece deseni tekneyle birlikte hareket eder |
| Ağaç taçları, çalılar | `foliage` | Üstü daha parlak üç düzlemde iki katmanlı yaprak; çam iğneleri ve sonbahar meşe renkleri |
| Zemin | `ground_grid` | Çok ölçekli çim ve yollar (aşağıya bakın); `island_ground.tres` içinde `roads` kapalıdır |
| Dağ | `mountain` | Köşe/yüzey rengiyle seçilen çim, toprak patika ve kaya katmanları |
| Kuyu suyu, ada gölü | `water` | Hafif dalgalar (`lake_water.tres` daha açık mavi ve `0.35` yerine `ripple = 0.55` kullanır) |

Taş örgü, sıva, tahta ve kumaş gölgelendiricileri, piksel ara değerlemesi yarım sıra sınırlarında hiç titreşmesin diye
kutu yarı boyutlarını alt bölünmemiş `BoxMesh` köşe noktalarından (`flat` varying ile aktarılan `abs(VERTEX)`) okur. Yan
yüzeylerdeki sıralar kutu yüksekliğine tam sıralar hâlinde sığar ve bir yan yüzün en üst sırası üst taşların kenarıdır;
böylece derzleri üst yüzün derzlerini sürdürür (ince rampa levhası da böyle bir sıradır). Çit labirenti kutuları ise
bunun yerine her 25 cm aralıkla alt bölünür (`subdivide_*`) ve bitişik kenar köşeleri kaynaklı kalırken fizik düz kutu
çarpıştırıcılarını koruyacak biçimde köşeleri dünya uzayı gürültüsüyle kaydırır.

**Zemin (`ground_grid.gdshader`, `terrain.gdshaderinc`):** Fırınlanmış 3,84 m mikro ayrıntı karolarını (çim yaprakları,
çiçekler, çakıllar, normal kabartması), geniş çim alanları ve yollar için tüm seviyeyi kaplayan `ground_mask` ile
birleştirir ve mesafede mip haritaları üzerinden yumuşatır. 1 m / 5 m ölçüm ızgarası varsayılan olarak
kapalıdır; etkinleştirmek için `shared/world/levels/world/valley_ground.tres` (veya
`shared/world/levels/island/island_ground.tres`) üzerinde `grid_strength` değerini artırın.

Ortak gölgelendirici yardımcıları `noise.gdshaderinc` ve `leaves.gdshaderinc` içindedir. Yalnızca karakter ekipman
malzemeleri (`shared/characters/materials/`) ile parlayan `crystal.tres` / `fire.tres` (`shared/world/materials/`) düz
`StandardMaterial3D` kullanır.

## Fırınlanmış dokular

Yüksek frekanslı desenler, pahalı piksel başına gürültüyü hızlı doku okumalarıyla değiştirerek `shared/world/textures/`
içinde önceden fırınlanmış dikişsiz dokular olarak bulunur. Alfa ve renk kanalları düz albedo yerine gölgelendirici
verisi paketlediğinden dosyaları değiştirirken içe aktarma ayarlarını bozmayın:
- **Dikişsiz döşeme:** Özellikler karo sınırları boyunca sarmalanır (tüm 96 m zemini tek seferde kaplayan
  `ground_mask` hariç).
- **Gölgelendirici kaynaklı renk:** Yapraklar, sütun taşı, kabuk ve ahşap damarı fırınlanmış renkler olmadan maskeleri
  ve ton çarpanlarını saklar; böylece tek bir yaprak haritası meşe, sonbahar meşesi ve çit malzemelerine hizmet eder.
  Yalnızca çim, çiçekler ve çakıllar doğrudan renk fırınlar.
- **Fırınlanmış kabartma:** Normal eğimi yükseklik farklarından iki kanala önceden hesaplanır.
- **İçe aktarma biçimi:** Kayıpsız WebP (sıfır alfa altında RGB'yi korur), mip haritalı GPU sıkıştırmalı (BPTC) ve alfa
  verisinin dokunulmadan kalması için **Fix Alpha Border** (Alfa Kenarını Düzelt) devre dışı.

## Dağ ve Rüzgârlı Doruk

10 m yüksekliğindeki dağ kuzeydoğu köşesinde yer alır (yamaçları çitin dışına uzanır) ve tüm vadiden görünür. 3 m
genişliğindeki patikası yol sonundaki `(23, 0, -19)` noktasından başlar ve 12° eğimle zirve etrafında 340° sarmal
çizer. Yan duvarlar yukarıda 76° ve aşağıda 60° olup fizik (45° sınırı) ve navigasyon (40° sınırı) için yürünemezdir;
`LedgeGuard` ise patikadan dışarı adım atmayı engeller. Zemin seviyesinden zirveye Sol tuşla tıklamak patika boyunca
51 m rotayı ~9,8 sn içinde alır.

Zirvede Rüzgârlı Doruk tapınağı (uçan kristal sunak, beş dikili taş, sancak) ve bir `PointOfInterest` bulunur.

Dağ örgüsü (`shared/world/levels/world/mountain/`), `mountain.tres` içinde çim, toprak patika veya kaya katmanlarını
seçen düz gölgeli yüzey renkleriyle yükseklik haritasından üretilir ve tam üçgen çarpışma şekliyle (`*.res`) eşleşir.
Sarmal boyunca güvenilir yol bulmayı üç geometrik kısıt sağlar:

- **Yumuşak iç dönüşler:** Patika genişliği boyunca yatay kaldığından iç kenar orta çizgiden daha diktir. İç kenar 16°
  altında kalsın diye dönüş yarıçapları geniş (`9.5 → 7 m`) tutulur (0,25 m hücre başına 0,075 m tırmanmada voksel
  kopmalarını önleyerek).
- **Genişletilmiş patika girişi:** 1 m yüksekliğin altında dış yamaç nazikçe açılır; böylece giriş hiçbir zaman 0,5 m
  ajan payından dar sıkışmaz.
- **Düz zirve yaklaşımı:** Son 3 m zirve yüksekliğinde düzleşir; böylece patika zirveye tek bir köşe yerine tam bir
  şerit boyunca bağlanır.

Varsayılan kamera güneydoğudan baktığı için dağ arka yamaç boyunca kahramanı kapatarak `OccludedSilhouette` özelliğini
gösterir (bkz. [OccludedSilhouette](characters.md#occludedsilhouette-tek-biçim-konturlu-silah-dış-kenar)).

---

*Bu sayfa Iso & Orbit 2.0.0 sürümüne karşılık gelir.*
