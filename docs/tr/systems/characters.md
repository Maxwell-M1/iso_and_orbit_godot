<!-- translation of docs/en/systems/characters.md @ b166a9a58d2d -->
# Karakterler

[← Belge dizini](../index.md)

> Bu, [İngilizce orijinalin](../../en/systems/characters.md) çevirisidir; fark varsa İngilizce sürüm doğrudur.

Karakter modelleri bir betikle temel örgülerden (kapsül, silindir, küre, prizma) oluşturulur ve oynanış mantığından
ayrı olarak `shared/characters/` altında saklanır. Herhangi bir model oyuncu kahramanı veya seviye NPC'si olarak
kullanılabilir. Hazır oynanabilir kahramanı başka bir projeye kopyalamak için
[Demonun kahramanını projenize aktarma](../integration.md#demonun-kahramanını-projenize-aktarma) kılavuzunu izleyin;
hareket ve kamera ön ayarları için [Yapılandırmalar](../configurations.md) sayfasına bakın.

## Modeller ve ekipmanlar

| Model (`shared/characters/models/`) | Görünüm | Ekipman |
|---|---|---|
| `knight.tscn` | Şövalye: plaka zırh, T-vizörlü ve kırmızı sorguçlu kova miğfer, haçlı kırmızı cübbe, omuzluklar | Kılıç, haçlı yuvarlak kalkan |
| `ranger.tscn` | Korucu: kuyruklu yeşil kukuleta, gölgede solgun gözler, sırtta ok sadağı | Yay |
| `mage.tscn` | Büyücü: altın şeritli çan biçimli mor cübbe, bükük sivri şapka, beyaz sakal | Halkalı parlayan uçan küre, büyü kitabı |
| `dwarf.tscn` | Cüce: kısa ve geniş, boncuklu kızıl sakal, burun, boynuzlu miğfer | Çift elli balta |
| `rogue.tscn` | Haydut: koyu kukuleta, sarı gözler, kırmızı maske, üç parçalı pelerin, kemer kesesi | İki hançer (soldaki ters tutuşta) |

Yukarıdaki beş bağımsız modelin ortak kuralları:

- Model, ayakları yerel `(0, 0, 0)` noktasında olacak şekilde −Z yönüne bakar.
- Eller, `RightHand` ve `LeftHand` adlı boş `Node3D` yuvalarıdır. `equipment/` klasöründen bir silah veya eşyayı (asa,
  kılıç, kalkan, yay, balta, hançer, kitap, küre) bir el düğümünün alt ögesi olarak örneklendirin; ekipman sahnesinin
  başlangıç noktası tutuş noktasıdır. Editörde veya çalışma zamanında el düğümünün alt ögesini değiştirerek silah
  değiştirin; silah eğimini ayarlamak için alt ögeyi döndürün.
- Ortak ekipman malzemeleri (çelik, pirinç, deri, kemik, parlayan taşlar ve gözler) `shared/characters/materials/`
  altında; görünüme özel gölgelendirici malzemeleri ise `shared/characters/materials/looks/` altında yer alır. Gövde ve
  giysi renkleri ortak dünya malzemelerinden değil bu gölgelendiricilerden gelir.

## Kahraman görünümleri

Oynanabilir kahraman on büyücü görünümünden birini giyer (varsayılan olarak 8. görünüm, Ölü Çağıran) ve `Visual` ile
dönüp `Hover` ile süzülebilmesi için `Hero/Character/Visual/Hover/Model` konumuna yerleştirilir. On görünümün tamamı
oyuncunun çarpışma kapsülüne sığar, `EyeRight` ve `EyeLeft` düğümlerini sağlar ve `RightHand` altında bir asa taşır.

| # | Görünüm | Öne çıkanlar |
|---|---|---|
| 1 | Fırtına Büyücüsü | Şimşekli ve parlayan etekli barut grisi cübbe, omuzlarda fırtına bulutları, kıvılcımlı kukuleta tepesi ve gözler, top-şimşek asası |
| 2 | Zaman Büyücüsü | Turkuaz ve bronz cübbe, göğüs saat kadranı, saat halesi, uçan dişliler, kehribar camlı pirinç gözlük, kum saati asası |
| 3 | Kukuletalı Mistik | Derin kukuleta ve pelerin; gölgede parlayan iki kehribar göz dışında yüzsüz |
| 4 | Yıldız Gözcüsü | Gece mavisi yıldızlı cübbe, ay şapkası, yukarı bakan iri gözler, halkalı yıldız asası |
| 5 | Ateş Büyücüsü | Etek, omuz ve taç boyunca alevli kızıl cübbe, ateşli gözler, ateş asası |
| 6 | Buz Büyücüsü | Beyaz kürklü cübbe, buz tacı ve omuz kristalleri, parlak mavi gözler, kristal asa |
| 7 | Druid | Kahverengi cübbe, yaprak pelerin, dallanan geyik boynuzları, kehribar çizgi bebekli gözler, budaklı tohum asası |
| 8 | Ölü Çağıran | Siyah ve mor yırtık cübbe, yelpaze yaka, göz çukurlarında yeşil ışıklar, omuzda ve asada kafatası |
| 9 | Başbüyücü | Beyaz ve altın cübbe, sakal, uzun safir şapka, monokllü safir gözler, rünlü bel halkası |
| 10 | Savaş Büyücüsü | Kısa cübbe, plaka omuzluklar, pelerin, kemer iksirleri, kalça kitabı, çatık kaşlar altında altın gözler, mızrak asa |

Modeller `shared/characters/models/mage_options/` içinde, asaları ise `shared/characters/equipment/staff*.tscn` içinde
yer alır. Asaların cübbeye değmemesi için `RightHand` gövde ekseninden 0,52 m dışarıdadır (Başbüyücü'de 0,55 m, Savaş
Büyücüsü'nde 0,49 m). Kahraman görünümleri yalnızca `RightHand` sağlar; Savaş Büyücüsü'nün kitabı `LeftHip` düğümüne
bağlanır.

Başlangıç seviyesinde (`shared/world/levels/world/world.tscn`), on görünümün tamamı güney duvarının güneyinde (geçidin
doğusunda), önlerinde açık bir yürüyüş yoluyla güneye dönük numaralı bir sıra hâlinde durur.

## CharacterAppearance

Kahraman modelini çalışma zamanında değiştirir (**Ayarlar (F10) → Karakter → Kahraman görünümü**). `set_look(number)`
mevcut modeli serbest bırakır, yenisini aynı `model_name` adıyla örneklendirir, fizik ara değerlemesini sıfırlar (dünya
başlangıç noktasından bir karelik kaymayı önleyerek) ve yeni modelin `RightHand` düğümünü `HandSway` bileşenine verir.
`OccludedSilhouette` yeni örgüleri otomatik olarak algılar.

| Özellik | Varsayılan | Anlam |
|---|---|---|
| `slot` | — | Modeli tutan kapsayıcı düğüm (oyuncuda `GroundCharacter` tarafından döndürülen `Visual` altındaki `Visual/Hover`) |
| `model_name` | `Model` | `slot` içinde örneklendirilen modele atanan düğüm adı |
| `models` | — | Seçilebilir `PackedScene` modelleri dizisi; görünüm numaraları bu listede 1 tabanlı dizinlerdir |
| `hand_sway` | — | Değişimde yeni modelin eline yeniden hedeflenen isteğe bağlı `HandSway` |
| `hand_path` | `RightHand` | Model sahnesi içinde elde tutulan eşya el düğümünün göreli yolu |

`get_look()` etkin 1 tabanlı dizini (mevcut model `models` içinde değilse `0`), `get_model()` ise etkin model düğümünü
veya `null` döndürür. Sinyal: `look_changed(model)`. `look` özelliği `get_look()` ve `set_look()` yöntemlerini sararak
kayıt sistemlerinin veya ağ şemalarının görünümü bir özellik yolu üzerinden bağlamasına olanak tanır.

### Oynanabilir kahramanda kendi modelinizi kullanma

1. Kopyaladığınız `gdscript/player/player.tscn` sahnesini açın (veya düğüm yollarını koruyarak ya da `PlayableHero`
   dışa aktarılan bağlantılarını yeniden atayarak `playable_hero.tscn` içindeki `Character` örneğini değiştirin).
   `Visual/Hover/Model` düğümünü kendi model sahnenizle değiştirin ve kökünü `Model` olarak adlandırın. `Visual`
   düğümünü `GroundCharacter` dönüşü için serbest bırakarak model sahnesinin içinde ayakları yerel `(0, 0, 0)` noktasına
   koyun ve önünü −Z yönüne çevirin. Karakterinizin farklı bir açıklığa gereksinimi varsa gövdenin `CollisionShape3D`
   şeklini yeniden boyutlandırın ve navigasyon örgüsünü yeniden fırınlayın (bkz.
   [Fizik katmanları ve navigasyon](world-and-navigation.md#fizik-katmanları-ve-navigasyon)).
2. Değiştirilebilir görünümleri desteklemek için **Inspector** (Denetleyici) içinde `Appearance.models` listesini
   doldurun (1 tabanlı görünüm numaraları) ve her modele `Appearance.hand_path` (varsayılan `RightHand`) yolunda bir el
   düğümü verin. Elde tutulan eşya yoksa `RightHandSway` düğümünü kaldırın ve `Appearance.hand_sway` alanını temizleyin.
   `CharacterAppearance.set_look()` hem `HandSway` hem `OccludedSilhouette` düğümlerini otomatik yeniden hedefler.
3. Tek bir durağan model için `Appearance` düğümünü kaldırın ve `PlayableHero.appearance` alanını (ve kullanılmıyorsa
   `RightHandSway` düğümünü) temizleyin. Tam demo içinde `Appearance` düğümünü tutuyorsanız `Appearance.models`
   listesini de değiştirin — aksi hâlde `SettingsApplier` başlangıçta kayıtlı dizinle `set_look()` çağırarak tekrar bir
   büyücü görünümüne döner.

Modelinizin çarpışma kapsülüne ve seviye tavanlarına sığdığından emin olun. `CharacterHover.enabled` değeri `true` iken
görsel model çarpıştırıcısını yükseltmeden gövdenin üzerine çıkar; bu yüzden fazladan tavan açıklığı bırakın veya
`Hover.enabled` ayarını kapalı tutun. `Silhouette.target` ve `CameraArm.fade_target` zaten `Visual` düğümüne işaret
eder; dolayısıyla `Visual` altındaki yedek modeller otomatik olarak dâhil edilir.

## HandSway: eldeki asa, yana yapışmış değil

`HandSway` (oyuncuda `RightHandSway`), modelin el düğümünü dinlenme dönüşümüne göre kaydırır ve eğer:

- **Adım salınımı:** Ayak sesleriyle eşzamanlı olarak `GroundCharacter.get_step_phase()` tarafından sürülür. Her adımda
  el sırayla ileri/geri uç noktaya (±7 cm) ulaşır ve 2,5 cm aşağı iner; adımların tam ortasında merkezden geçer. Eşya
  eğimi biraz geriden gelir (±7°). Genlik hızla ölçeklenir, hızlı koşu (sprint) sırasında 1,5× büyür ve durulduğunda,
  havadayken veya adımlar sayılmıyorken (`is_counting_steps()` değeri `false`) yumuşakça dinlenme hâline döner.
- **İleri koşu eğimi:** Koşu hızında eşyayı 6° ileri eğer.
- **Yay eylemsizliği:** Bir `DampedSpring` (1,8 Hz, sönüm 0,45), `GroundCharacter.get_local_acceleration()` okuyarak
  eşya ucunun ivmelenmede geride kalmasını, frenlemede öne eğilmesini ve dönüşlerde merdiven sarsıntısı olmadan dışa
  salınmasını sağlar. Yere değmek (`touched_floor`, yumuşak inişler dâhil) eli düşüş hızıyla orantılı aşağı çeker;
  zıplama hafifçe aşağı çeker. Pozitif `tilt_per_acceleration` (0,45°) ivmenin gerisinde kalır; negatif değer ivmeye
  doğru eğilir.

`HandSway`, fizik adımında (physics tick) `GroundCharacter` sonrasında çalışır; bu nedenle fizik ara değerlemesi onu
gövdeyle özdeş biçimde yumuşatır. Adım fazı duruşlar boyunca sürekli kalır: adım ortasındaki bir duruştan sonra devam
etmek faz sıçraması olmadan bir sonraki adımı `first_step_distance` mesafesinde tetikler. İkinci bir el veya NPC'ler
için ek `HandSway` düğümleri ekleyin. İnce ayar özellikleri **Inspector** (Denetleyici) → **Swing** ve **Inspector**
(Denetleyici) → **Inertia** altındadır. `HandSway` genel `GroundCharacter` sorgularını okuduğu için ağ kopyalarında
(network replica) da özdeş çalışır (bkz.
[Dışarıdan sürme ve yeniden oynatmalar](locomotion.md#dışarıdan-sürme-ve-yeniden-oynatmalar)).

## CharacterHover: yerden yüksekte süzülme

`CharacterHover`, bir `GroundCharacter` düğümünün görsel modelini yerden `height` kadar yüksekte süzerek taşır;
merdivenlerde yumuşakça kayar, hafifçe inip çıkar, harekete ve ivmeye doğru eğilir ve yere değdiğinde çöker. Yalnızca
görsel model hareket eder — çarpışma gövdesi her zamanki gibi eğimlerde yürür, merdiven çıkar, zıplar, `LedgeGuard`
kurallarına uyar ve kamerayı sürer. İsteğe bağlı bir `FallSettings` kaynağı aşağı düşüş hızını geçersiz kılar (demoda
yavaş süzülen iniş için kullanılır). Demoda **Ayarlar (F10) → Karakter → Yerden yüksekte süzül** üzerinden açıp kapatın.

`CharacterHover` düğümünü `Visual` ile `Model` arasına yerleştirin:

```
Player (GroundCharacter)   demoda Hero/Character
└── Visual                 GroundCharacter tarafından hareket bakışına döndürülür
    └── Hover              CharacterHover: kendini yükseltir, sallar ve eğer
        └── Model          etkin görünüm; CharacterAppearance.slot, Visual/Hover'a bakar
```

`GroundCharacter` yalnızca `Visual` dönüşünü ve `CharacterHover` yalnızca kendi dönüşümünü yazdığı için ikisi hiçbir
zaman çakışmaz. `CharacterAppearance.slot` (`Visual/Hover`) içine konan modeller `OccludedSilhouette` ve
`CameraArm.fade_target` tarafından otomatik kapsanır. Eğim `Visual` yerel eksenlerinde hesaplandığı için farklı
yöneltilmiş bir model adına `Hover` döndürülse bile gidiş boyunca doğru eğilir.

### Adımlar

Süzülürken `CharacterHover`, `GroundCharacter.set_steps_suppressed(self, true)` yoluyla ayak seslerini bastırır —
`stepped` sinyalini, ayak sesi seslerini ve asa adım salınımını susturur — ve yere geri oturduğunda bastırmayı bırakır.
`steps_enabled` özelliğini hiçbir zaman değiştirmez; böylece oynanış anahtarları ve birden fazla bastıran bileşen bir
arada yaşar; ağaçtan ayrılmak bastırmayı bırakır, yeniden girmek tekrar uygular. Süzülürken yerden ritmik olarak güç
alan yaratıklar için `steps_while_floating` seçeneğini açın. Adımların o an etkin olup olmadığını görmek için
`GroundCharacter.is_counting_steps()` değerine bakın.

### Düşüş

`fall` (`FallSettings`; bkz. [Hareket: Düşüş](locomotion.md#düşüş)) atandığında `CharacterHover`, yükselişin
başlangıcından modelin yere geri oturmasına kadar `0` öncelikli bir düşüş geçersiz kılması
(`GroundCharacter.set_fall_override(self, fall)`) kaydeder. Zıplama yükselmesi değişmez; aşağı ivme yavaşlar ve
`fall.max_speed` ile sınırlanır. Düşüş ortasında süzülmeyi açmak fazla aşağı hızı `braking_time` boyunca frenler;
kapatmak model oturana kadar yavaş alçalmayı sürdürür, ardından normal yerçekimine döner. Sahne ağacından ayrılmak
geçersiz kılmayı bırakır ve `fall` boş bırakıldığında normal yerçekimi korunur. `CharacterHover` geçersiz kılmasını her
yükselişin başında yeniden kaydeder; böylece o anda `0` öncelikli düşüşlerin en sonuncusu olur ve aralarındaki
eşitliklerde kazanır; `1` veya daha yüksek öncelikle kaydedilen herhangi bir oynanış geçersiz kılması ise onun önüne
geçer. Süzülürken `fall` yeniden atanırsa etkin geçersiz kılma yerinde güncellenir.

Demo `gdscript/player/player_floating_fall.tres` dosyasını atar (gövdenin `3` değerine karşılık
`gravity_scale = 0.5`, `max_speed =
2 m/s`). Süzülen kahraman 1 m zıplamanın tepesinden 0,25 sn yerine 0,68 sn içinde alçalır ve 2 m/sn hızla yere değer —
`landing_min_speed` (2,5 m/sn) değerinin altında kalarak `landed` veya iniş sesi olmadan yumuşak `touched_floor` üretir.

### Zemini nasıl izler

Yerdeyken `CharacterHover`, `glide_time` zaman sabitiyle ileri bakış zemin yüksekliğine doğru kayar. İleri bakış
mesafesi yumuşatma gecikmesiyle eşleştiği için rampalarda sıfır gecikme olur ve merdivenler basamaklar arasında
çökmeden düzgün bir çapraz çizgi çizer (her basamak kenarı üzerinde statik `height` değerinden kabaca yarım basamak
daha alçak).

İleri bakış yoklamaları 0,9 m ileriye kadar ≤ 0,15 m aralıklarla adım atar; her bölüm zemin yüksekliğinin en fazla
`max_step_height` veya en dik yürünebilir eğim kadar değişmesine izin verir ve geometri içinde başlayan ışınlar
başarısız olarak taramayı duvarlarda, çitlerde, boşluklarda ve korumalı kenarlarda durdurur. Rampa geçişlerinde kayma
köşeleri nazikçe yuvarlar (demonun 15° rampa bükümlerinde ~0,05 m çökme).

Havadayken ve iniş adımında model gövdeyi bire bir izler; böylece zıplama yayları ve düşüşler fizikle tam eşleşir;
artık kayma sapması `glide_time` boyunca sönümlenir.

Işın atım bütçesi: süzülüp koşarken fizik adımı başına en fazla 7 ışın, dururken 1, havadayken veya kapalıyken 0.
`GroundCharacter.teleport()` fizik ara değerlemesinden bağımsız olarak süzülmeyi anında oturtur (süren herhangi bir
yükselişi tamamlayarak); aynısını elle yapmak için `snap()` çağırın. `reset_physics_interpolation()` veya tek adımda
1 m üzeri yatay sıçrama da etkin bir yükselişin sürmesine izin verirken yüksekliği oturtur.

### Salınım

Dikey salınım geçen zamana göre çalışır (dururken `bob_period = 2.4 s`, `bob_height = 4 cm`) ve hızla yumuşakça
harmanlanır: daha sakin ve canlı bir süzülme için taban koşu hızında `run_bob_rate` (1,5×) kat daha hızlı ve
`run_bob_scale` (0,5×) genlikle çalışır. Faz sürekli bütünleştirildiği için hız değişimleri modeli hiç zıplatmaz ve
`random_bob_phase` birden çok süzülen karakterin eşzamanlılığını bozar. Modelin zemine batmaması için salınım `height`
ile sınırlanır.

### Eğilme ve eylemsizlik

- **Hareket eğilmesi:** Taban koşu hızında yatay gidiş yönüne (ileri, yana veya geri) `run_lean` (8°) kadar eğilir,
  hızlı koşarken `max_lean_scale` (1,5×) katına kadar ölçeklenir.
- **İvme eylemsizliği:** `GroundCharacter.get_local_acceleration()` değerinin her 1 m/sn²'si için
  `tilt_per_acceleration` uygular ve `max_inertia_tilt` (15°) ile sınırlar. `HandSway` ile aynı işaret kuralını
  kullanır: pozitif değer ivmenin gerisinde kalır, negatif (varsayılan −0,25°) süzülen bir araç gibi ivmeye doğru
  eğilir.
- Hem hareket eğilmesi hem eylemsizlik, ayakların geniş savrulmaması için `tilt_pivot_height` (ayakların 0,9 m üstü, bel
  hizası) etrafında dönen `DampedSpring` (`spring_frequency = 1.5 Hz`, `spring_damping = 0.5`) üzerinden süzülür.
- **Yere temas ve zıplama çökmesi:** `touched_floor`, düşüş hızının her 1 m/sn'si için modeli `landing_kick` kadar aşağı
  iter ve `jumped` ise `jump_kick` uygular; yay ile geri döner. Çökme `max_drop` (0,15 m) ve mevcut süzülme yüksekliği
  ile sınırlanır (demonun `landing_kick = 0.2` değeri 2 m/sn temasta ~2 cm çöker).

### Açma ve kapatma

`enabled` açıldığında model `rise_time` (0,5 sn) içinde yumuşakça `height` yüksekliğine çıkar; kapatıldığında aynı
sürede geri oturur ve yer temasında ayak seslerini geri getirir. Salınım, eğilme ve çökme yükselme ilerlemesiyle
ölçeklenir. İlk fizik adımından önce (sahnede veya başlangıç ayarlarıyla) `enabled` açılırsa yükselme animasyonu olmadan
tam süzülerek başlar.

`floating_changed(floating)` yükseliş başlangıcında (`true`) ve tamamen oturduğunda (`false`) yayılır. `is_floating()`
geçerli durumu bildirir ve `get_hover_height()` modelin gövde ayakları üzerindeki mevcut dikey sapmasını döndürür.

Yükselme/oturma ilerlemesi — ve açıp kapattığı adım bastırma ile düşüş geçersiz kılması — bir `CharacterTickComponent`
olarak kaydolur (`GroundCharacter.add_tick_component()`; bkz.
[Dışarıdan sürme ve yeniden oynatmalar](locomotion.md#dışarıdan-sürme-ve-yeniden-oynatmalar)); böylece geri alma yeniden
oynatmalarında ve ağ kopyalarında belirlenimci biçimde ilerler ve `CharacterState` içinde serileştirilir. Görsel kayma,
salınım ve yay eğilmesi gövdeden sonraki fizik adımında çalışır.

### Özellikler

| Grup | Özellik | Varsayılan | Anlam |
|---|---|---|---|
| | `character` | — | Hedef `GroundCharacter` (atanmazsa en yakın üst düğüm) |
| | `enabled` | `true` (`player.tscn` içinde `false`) | Süzülmeyi etkinleştir |
| | `height` | 0,35 m | Modelin ayaklarının yerden süzülme yüksekliği |
| | `rise_time` | 0,5 sn | Yükselme ve oturma süresi (`0` anlıktır) |
| | `steps_while_floating` | `false` | Süzülürken adımları saymayı sürdür |
| | `fall` | — (demoda `player_floating_fall.tres`) | Süzülürken isteğe bağlı `FallSettings` geçersiz kılması |
| **Glide** | `glide_time` | 0,3 sn | Bir zemin yüksekliği değişiminin %95'ini kapatma süresi (`0` her basamağı doğrudan izler) |
| **Sway** | `bob_height` | 0,04 m | Dururken dikey salınım genliği |
| **Sway** | `bob_period` | 2,4 sn | Dururken tam salınım döngüsü süresi (en az 0,5 sn) |
| **Sway** | `run_bob_scale` | `0.5` | Koşu hızında salınım genliği ölçeği |
| **Sway** | `run_bob_rate` | `1.5` | Koşu hızında salınım frekansı çarpanı |
| **Sway** | `random_bob_phase` | `true` | Başlangıç salınım fazını rastgeleleştir |
| **Tilt** | `run_lean` | 8° | Koşu hızında gidiş yönüne eğilme açısı |
| **Tilt** | `max_lean_scale` | `1.5` | Hızlı koşarken en büyük eğilme çarpanı |
| **Tilt** | `tilt_pivot_height` | 0,9 m | Eğilme için ayakların üzerindeki dönme ekseni yüksekliği |
| **Inertia** | `tilt_per_acceleration` | m/sn² başına −0,25° | Pozitif geride kalır; negatif ivmeye doğru eğilir |
| **Inertia** | `max_inertia_tilt` | 15° | İvme kaynaklı en büyük eğilme |
| **Inertia** | `landing_kick` | `0.05` (demoda `0.2`) | `touched_floor` üzerine 1 m/sn düşüş hızı başına aşağı itki |
| **Inertia** | `jump_kick` | 0,3 m/sn | Zıplama kalkışında aşağı itki |
| **Inertia** | `max_drop` | 0,15 m | En büyük çökme (mevcut süzülme yüksekliğiyle de sınırlanır) |
| **Inertia** | `spring_frequency`, `spring_damping` | 1,5 Hz, `0.5` | Eğilme ve çökme için `DampedSpring` ayarı |

### Bilinmesi gerekenler

- Model gövdeden `height` kadar yüksekte süzülürken `OrbitCameraRig.focus_height` ve `CameraArm.occlusion_points` gövde
  başlangıç noktasından ölçüldüğünden, yüksek bir süzülme yapılandırıyorsanız bunları yükseltin.
- Çarpışma kapsülü görselle birlikte yükselmediği için alçak tavanlar süzülen modelle kesişebilir.
- `CharacterHover` merdivenleri yalnızca model için yumuşatır; kamerayı yumuşatmak için
  `OrbitCameraRig.height_follow_time` (demoda 0,15 sn) kullanın.
- `fall.max_speed < GroundCharacter.landing_min_speed` ise süzülen zıplamalar `landed` olmadan `touched_floor` yayar.
  Süzülürken iniş sesleri istiyorsanız `fall.max_speed` değerini artırın veya `landing_min_speed` değerini düşürün.
- Yukarı yön, `GroundCharacter` ile eşleşecek biçimde +Y (`Vector3.UP`) olmalıdır.
- `Engine.time_scale` değeri `0` iken hem `CharacterHover` hem `HandSway` pozlarını korur (bkz.
  [GroundCharacter](locomotion.md#groundcharacter)).
- `CharacterHover`, `GroundCharacter.is_on_ground()` okuduğu ve ağ kopyası ışınlanmalarında oturduğu için ağ kopyaları
  simüle edilen karakterlerle özdeş süzülür; geri alma yeniden oynatmaları yükselme ilerlemesini fizik adımlarıyla
  eşzamanlı yürütür.
- Geçersiz kurulumlar başlangıçta uyarı yazdırır (`Visual` altında olmayan süzülme, eksik model, tek karakterde çift
  süzülme veya süzülmeye bakmayan `CharacterAppearance.slot`).
- `DampedSpring` (`CharacterHover` ve `HandSway` tarafından paylaşılır), kararlılık için sert yayları otomatik alt
  adımlayarak `update(target, frequency, damping, delta)`, `value`, `speed`, `keep_within(limit)` ve `reset()` sunar.

### Ölçülen davranış

`tests/character_state_checks.gd` içinde saniyede 60 fizik adımında demo varsayılanlarıyla doğrulanmıştır (yol ölçümleri
için salınım kapalı):

- Dururken: ayakların 0,31–0,39 m üzerinde (0,35 m yükseklik ± 4 cm salınım).
- Platformun doğusundaki merdivenler: adım başına ≤ 0,031 m dikey değişim (gövdenin yukarı 0,100 m ve aşağı 0,138 m
  değerine karşılık), gidiş boyunca monoton, basamakların üzerinde ≥ 0,17 m açıklık koruyarak.
- Rampa boyunca: sıfır gecikmeyle yerden 0,347–0,350 m yukarıda; bükümlerde ~0,30 m'ye çöker.
- İtkisiz zıplama: havada ve inişte yüksekliği 0,6 mm içinde korur; itkilerle 2 m/sn temasta 0,021 m çöker.
- Daha yavaş düşüş: 1 m zıplama 1,000 m tepe yapar ve `landed` olmadan 2,00 m/sn hızla yere değer. Düşüş ortasında
  6,4 m/sn hızda açıldığında 0,3 sn içinde 2,2 m/sn'ye yavaşlar (adım başına ≤ 0,67 m/sn); düşüş ortasında
  kapatıldığında 29,4 m/sn² yerçekimine dönmeden önce 30 oturma adımı boyunca 2 m/sn hızını korur.
- Korumalı platform kenarında, 0,4 m bloğa karşı ve duvarlı teras önünde: sıfır yapay çökme veya yükselme.
- Koşu ortasında açılıp kapatıldığında: adım başına ≤ 0,018 m; 31 adımda (`rise_time = 0.5 s`) oturur ve ayak seslerini
  geri getirir. Başlangıçta açık kayıtlıysa kahraman 1. kareden itibaren süzülür.

## OccludedSilhouette: tek biçim, konturlu silah, dış kenar

Duvarlar, dağlar, evler veya ağaçlar kahramanı gizlediğinde `OccludedSilhouette`, elde tutulan ekipman üstte konturlu
ve tüm figürün etrafında parlak dış kenar bulunan düz açık mavi bir siluet çizer.

`OccludedSilhouette` (`player.tscn` üzerinde `Silhouette`), modelin taban malzemelerini değiştirmeden `target` altındaki
her örgüye — sonradan `SceneTree.node_added` ile eklenen örgüler dâhil (değiştirilen görünümler veya silahlar gibi) —
`material_overlay` atar; böylece bir seviyede başka yere konan aynı modelin silueti olmaz. Gövde örgüleri ile
`gear_nodes` (`RightHand`, `LeftHand`) altındaki örgüler ayrı geçiş zincirleri alır; özel yuva adları için `gear_nodes`
listesini güncelleyin (eşleşmeyen düğümler varsayılan olarak gövde zincirini alır). Bu örgülerdeki mevcut
`material_overlay` değiştirilir.

Şablon (stencil) arabelleği her ekran pikselinin yalnızca bir kez gölgelenmesini sağlar: her geçiş yalnızca şablon
değeri kendisininkinden düşük olan yerlere çizer ve hemen kendi değerini yazar
(`stencil_mode read, write, compare_greater, N`). Gölgelendiriciler ve malzemeler
`addons/iso_orbit/occluded_silhouette/` içinde yer alır:

| Geçiş | `render_priority` | Şablon | Amaç |
|---|---|---|---|
| `silhouette_mask` | `1` | `4` yazar | Görünür karakter piksellerini işaretleyen, derinlik sınamalı görünmez geçiş (siluet geçişleri bunları atlar) |
| `silhouette_body` | `2` | `< 2` → `2` | Örtüşen gövde parçalarını tek temiz biçimde birleştiren düz gövde dolgusu |
| `silhouette_gear` | `3` | `< 3` → `3` | Gövdenin üzerinde kendi konturuyla çizilen elde tutulan ekipman için daha açık dolgu |
| `silhouette_outline` | `4` | `< 1` → `1` | Köşe normalleri boyunca ekran yüksekliğinin %0,4'ü kadar şişirilen ve yalnızca tam siluetin dışında çizilen dış kenar |

Geçişler yalnızca bir engelleyici parçacıktan en az 30 cm daha yakındayken çizilir (derinlik doğrusallaştırması
`silhouette_common.gdshaderinc` içindedir). Saydam nesneler önce `render_priority` sırasına göre sıralandığından, bir
sonraki geçiş başlamadan önce her geçiş tüm örgüler üzerinde çalışır. 30 cm açıklığı değiştirmek için sahne başlamadan
önce gövde, ekipman ve dış kenar malzemelerindeki `min_gap` değerini birlikte düzenleyin (`OccludedSilhouette`
zincirlerini `_ready()` içinde kurar).

`outline_enabled` (**Ayarlar (F10) → Görüntü → Engel arkasında siluet konturu**), son dış kenar geçişini açıp kapatır.
Kenar kalınlığı `silhouette_outline.tres` içindeki `width`; renkler her geçiş malzemesindeki `color` özelliğidir.

Forward+ işleyicisinde doğrulanmıştır. Godot 4.5+ sürümlerinde şablon okumaları deneyseldir ve saydam geçişler
gerektirir. Godot 4.7'de (D3D12 ve Vulkan) gölgelendirici izdüşüm Y ekseni ters çevrildiği için
(`PROJECTION_MATRIX[1][1] < 0`), kenarın ters dönüp kaybolmasını önlemek adına dış kenar gölgelendiricisi ekran kesrini
metreye çevirirken `abs()` kullanır.

## Modelleri düzenleme

Başlangıçta bir betikle temel şekillerden üretilmiş olsalar da karakter `.tscn` dosyaları standart Godot sahneleridir ve
doğrudan editörde düzenlenebilirler.

---

*Bu sayfa Iso & Orbit 2.0.1 sürümüne karşılık gelir.*
