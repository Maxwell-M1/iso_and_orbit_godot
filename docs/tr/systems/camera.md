<!-- translation of docs/en/systems/camera.md @ 4016d30d4947 -->
# Kamera

[← Belge dizini](../index.md)

> Bu, [İngilizce orijinalin](../../en/systems/camera.md) çevirisidir; fark varsa İngilizce sürüm doğrudur.

`OrbitCameraRig`, herhangi bir `Node3D` hedefini takip eder, Sağ tuş + fare ile etrafında yörüngede döner ve fare
tekerleği ile mesafeyi ve dikey kamera açısını (pitch) birlikte ayarlar. Alt düğümü `CameraArm`, `Camera3D` düğümünü
yerel +Z ekseni boyunca yerleştirir, kamerayı yakındaki geometrinin dışında tutmak için kısalır ve isteğe bağlı olarak
yakından hedefi soluklaştırır. Hedef koşarken otomatik yatay dönüş (yaw) takibi, pitch hizalaması ve yakınlaştırma
hizalaması üç bağımsız seçenektir.

```text
PlayableHero (oynanabilir kahraman sahnesinde sabit kök)
├── Character (hareket eden hedef)
└── CameraRig (OrbitCameraRig; target = ../Character)
    └── CameraArm (CameraArm)
        └── Camera3D (current = true)
```

`OrbitCameraRig` düğümünü hareket eden hedefin alt düğümü olarak değil, kardeşi olarak yerleştirin: düzenek kendi
küresel konumunu ve dönüşünü yönetir. Kol uzunluklarının ve çarpışma yarıçaplarının doğru kalması için düzeneği, kolu,
kamerayı ve tüm üst düğümlerini **Transform → Scale** `(1, 1, 1)` değerinde tutun. Her işlenen karede (`_process()`),
düzenek `target.get_global_transform_interpolated()` değerini okur ve `_ready()` içinde kendi fizik ara değerlemesini
devre dışı bırakır (alt düğümler bu kipi varsayılan olarak devralır). Hedef fizik adımlarında (physics tick) hareket
ettiğinde **Project → Project Settings → General → Physics → Common → Physics Interpolation** (Proje → Proje Ayarları →
Genel → Fizik → Ortak → Fizik Ara Değerleme; **Advanced Settings** (Gelişmiş Ayarlar) altında) seçeneğini etkinleştirin;
aksi hâlde hedef her fizik adımında gözle görülür biçimde sıçrar. `height_follow_time`, ara değerlemenin üzerine isteğe
bağlı dikey yumuşatma ekler (merdivenlerde yararlıdır).

`CameraArm` çalışma zamanında `Camera3D`'nin yerel konumunu ve dönüşünü yönettiği için yerel dönüşümünü birim (identity)
olarak bırakın. `gdscript/player/playable_hero.tscn` sahnesinde `Camera3D`, **Inspector** (Denetleyici) → **Camera3D →
Current** etkin, 45° görüş alanı (FOV) ve 300 m uzak düzlem değerlerine sahiptir. Sonradan başka bir kamera
etkinleşirse, görünümü tekrar kahraman devraldığında bu kamerada **Current** seçeneğini yeniden etkinleştirin. Tek
başına kurulum için [Tek başına kamera](../integration.md#tek-başına-kamera), **Input Map** (Girdi Haritası) eylemleri
ve fizik katmanları için [Proje yapılandırması](../project-setup.md) sayfasına bakın.

Godot editöründe düzenek başlangıç görünümünün önizlemesini gösterir: `target` üzerinde `focus_height` kadar yüksekte,
`start_yaw` açısına döndürülmüş ve `start_zoom` değerine göre pitch/mesafe ayarlı; `CameraArm` da `Camera3D`'yi o
uzunlukta gösterir. Düzeneğin dönüşümü, `Camera3D`'nin dönüşümü ve (bir düzenek altındayken) kolun `length` değeri
çalışma zamanında yönetildiği için editör değişiklikleri geri döner, `CameraArm.length` düzenek altında salt okunur olur
ve kaydetme işlemi sahnenin özgün değerlerini korur. `target` atanmamış bir düzenek, editörde verdiğiniz konumu korur
(bkz. [Editörde kamera](../editor_authoring.md#editörde-kamera)).

## Hangi değerler etkin?

Aşağıdaki **Özellikler** tabloları betik varsayılanlarını gösterir. `gdscript/player/playable_hero.tscn` bunlardan
birkaçını geçersiz kılar ve demonun `SettingsApplier` bileşeni başlangıçta `user://settings.cfg` dosyasındaki kayıtlı
değerleri uygular (sahnenin tanımlı değerlerini korumak için `SettingsApplier.use_saved_settings` değerini `false`
yapın). `playable_hero.tscn` sahnesinin tek başına bir kopyası demonun ayarlar penceresi veya `Settings` otomatik
yüklemesi olmadan çalışır ve sahne değerlerini kullanır.

| Ayar | Betik varsayılanı | Oynanabilir kahraman sahnesi / taze demo |
|---|---:|---:|
| Koşuda yatay dönüş, pitch ve yakınlaştırma takibi | tümü kapalı | tümü kapalı |
| `follow_time` | 1,5 sn | 1,1 sn |
| `follow_pitch_angle`, `follow_pitch_time` | −40°, 1,5 sn | −22°, 1,1 sn |
| `follow_zoom_level`, `follow_zoom_time` | 0,55, 1,5 sn | 0,55, 1,5 sn |
| `follow_wait_after_rotate` | `false` | `true` |
| `height_follow_time` | 0 sn | 0,15 sn |

Takip süreleri ve hedefleri yalnızca ilgili takip anahtarları etkin olduğunda devreye girer. `height_follow_time`, elle
Sağ tuş yörünge dönüşü dâhil her zaman dikey takibi yumuşatır. Demoda `SettingsApplier`, ayarlar penceresinin pozitif
**Aşağı eğim** derecelerini negatif `follow_pitch_angle` radyanlarına ve %0–100 **Yükseklik** kaydırıcısını düzeneğin
`0`–`1` yakınlaştırma aralığına dönüştürür.

Mesafeler ve hızlar Godot dünya birimlerini kullanır (demoda 1 birim = 1 m). `radians_as_degrees` ile işaretlenen açılar
ve açısal hızlar **Inspector** (Denetleyici) panelinde derece olarak görünür, ancak GDScript radyan okuyup yazar:
`follow_pitch_angle` için `deg_to_rad(-22.0)` ve `sharp_turn_speed` için `deg_to_rad(360.0)` atayın.
`playable_hero.tscn` içindeki serileştirilmiş `-0.383972...` değeri −22°'dir.

## Kamerayı kaydırma

Etrafa bakmak için Orta tuş veya C tuşunu basılı tutup fareyi hareket ettirin. Kaydırırken fare
tekerleğiyle yakınlaştırıp uzaklaştırabilirsiniz. Kamera fareyle aynı yönde hareket eder. **Kamera kaydırma hızı**
%100 iken fareyi 100 piksel oynatmak, yakınlaştırma düzeyi ve eğim ne olursa olsun odağı 2,5 m kaydırır. Yönü
değiştirmek için **Ayarlar (F10) → Kamera → Kamera kaydırma yönünü tersine çevir** seçeneğini açın.
**Kamerayı kaydırma** seçeneğini kapatırsanız kamera hemen kahramana döner ve C + Sol tuş normal bir tıklama gibi
çalışır.

C + Sol tuş kullanmak için **Sol tuş basılı tutulsun** seçeneğini açın. Bu modda C tuşuna bastığınızda imleç Sol tuş
ile sürüklemeye başlayabileceğinizi gösterir. Sağ tuş ile kamerayı döndürürken veya bir menü açıkken C tuşunu basılı
tutarsanız dönüş bittiğinde ya da menü kapandığında seçili mod devam eder. Klavye odağı bir arayüz öğesindeyse tuş
girdisini o öğe alır. Kaydırma sırasında kamera fareyi yakalar, böylece pencerenin kenarı kaydırmayı durdurmaz. İmleç
başlangıç konumunda kalır. Tuşu veya düğmeyi bıraktığınızda imleci aynı yerden hareket ettirebilirsiniz.

Varsayılan olarak kamera bıraktığınız yerde kalır. Kahramanı göndermek istediğiniz yere tıklayın. Kahraman hareket
edince kamera yumuşak bir geçişle ona döner. Kahramanı hareket ettirmeden dönmek için **Kahramana odaklan**
düğmesine basın. Kameranın sürükleme biter bitmez dönmesi için **Kahramana dönüş** ayarında **Bırakınca** seçeneğini
belirleyin.

Eklentide kaydırma varsayılan olarak kapalıdır. Demoda `pan_enabled` açıktır. Hedefin çevresindeki dairenin
yarıçapını `pan_radius` ile ayarlayın (varsayılan 16 m). Odağı bölüm içinde tutmak için `pan_limit_to_bounds`
açıkken `pan_bounds` alanına dik bir kutu veya silindir atayın. Demoda zeminin çarpışma şekli `camera_pan_bounds`
grubundadır.

`CameraArm` kullanıldığında odak, çatılar ve kayalıklar dahil olmak üzere kamera kolunu engelleyen en yüksek yüzeyi
izler. `get_surface_height()` örnekleme noktasının 100 m yukarısından 100 m aşağısına doğru bir ışın gönderir. Sorgu
`collision_mask` ve `ignored_groups` ayarlarını kullanır. Işın hiçbir yüzeye çarpmazsa yöntem `NAN` döndürür ve
kamera önceki yüksekliği korur. Yükseklik, kahramanı izlerken kullanılan `height_follow_time` süresine göre değişir.
Değer sıfırsa değişiklik anında gerçekleşir. Dönüşün son metresinde odak yumuşak bir geçişle kahramanın yüksekliğine
döner. Yalnızca `Camera3D` alt düğümü varsa odak, kaydırma boyunca hedefin yüksekliğinde kalır.

`pan_inverted` sürükleme yönünü tersine çevirir. `pan_return` ile `ON_MOVEMENT` veya `ON_RELEASE` seçilir. Dönüş
süresini `pan_return_time` belirler (varsayılan 0,45 sn). Yeniden sürüklemek dönüşü o konumda keser.
`can_recenter()` doğru olduğu sürece bir düğme gösterin ve düğmeyi `recenter()` metoduna bağlayın.

## Yörünge, pitch ve yakınlaştırma

Yörüngede dönmek için `camera_rotate` (varsayılan olarak Sağ tuş) tuşunu basılı tutup fareyi hareket ettirin.
Düğmeyi bıraktığınızda veya oyunu duraklattığınızda imleç ilk konumuna döner. Pencere odağı kaybettiğinde oyun başka
bir penceredeki imleci taşımadan fareyi serbest bırakır. `mouse_pitch` değeri `false` iken dikey fare hareketi
yoksayılır ve pitch, fare tekerleği yakınlaştırma eğrisini
izler. Dikey fare hareketiyle pitch ayarlamak için `mouse_pitch` seçeneğini etkinleştirin; `invert_pitch` bu ekseni
tersine çevirir. Fare tekerleğini yukarı kaydırmak kamerayı alçaltıp yakınlaştırır; aşağı kaydırmak yükseltip
uzaklaştırır. Dokunmatik yüzeyler veya yüksek çözünürlüklü tekerlekler `zoom_step` değerinin kesirleriyle adım atabilir.

Yakınlaştırma `0` (en yakın) ile `1` (en uzak) arasında normalize edilmiştir ve `zoom_step` (varsayılan `0.1`)
adımlarıyla değişir. [Kadraj profili](#kadraj-profilleri) yokken kol uzunluğu `near_distance` (5 m) ile
`far_distance` (20 m) arasında doğrusal ara değerleme yaparken, taban pitch yakında hızla yataylaşan iki parçalı bir
eğri izler:

| Yakınlaştırma | Mesafe | Taban pitch |
|---:|---:|---:|
| `0` | 5 m | −22° |
| `0.2` (`flatten_end_zoom`) | 8 m | −22° |
| `0.5` (`flatten_start_zoom`) | 12,5 m | −38,5° |
| `0.55` (`start_zoom`) | 13,25 m | −40,15° |
| `1` | 20 m | −55° |

Yakınlaştırma `0.2` ile `0.5` arasındayken kamera alçaldıkça pitch hızla yataylaşır ve daha ileriyi görmenizi sağlar;
`0.2` altında yalnızca mesafe değişir. Fare pitch'i ve takip pitch'i bu eğriye `[min_pitch, max_pitch]` (−80° ile −8°)
aralığına kırpılan bir sapma ekler. `mouse_pitch` devre dışı bırakıldığında, `follow_pitch` etkin olarak bir pitch
hedefi tutmadığı sürece sapması sıfırlanır. `rotation_sharpness` ve `zoom_sharpness` elle fare ve fare tekerleği
girdisini yumuşatır (`0` girdiyi anında uygular).

### Kadraj profilleri

Bir `OrbitCameraFraming` kaynağı, yakınlaştırmaya göre iki `Curve` kaynağı tutar: `pitch_curve` (derece; negatif değer
aşağı bakar, −90° tam aşağı bakar) ve `distance_curve` (nişan noktasından kameraya metre). Kaynağı düzeneğin `framing`
özelliğine atadığınızda her eğri kendi kısmında düzeneğin kendi ayarlarının yerini alır: `pitch_curve`, `near_pitch`,
`far_pitch`, `flatten_start_zoom` ve `flatten_end_zoom` değerlerinin; `distance_curve` ise `near_distance` ve
`far_distance` değerlerinin yerine geçer. Boş bir eğri kendi kısmını bu ayarlara bırakır ve `framing` değerini
temizlemek (oyun sırasında da) düzeneğin kendi eğrisini geri getirir. `min_pitch`, `max_pitch`, fare pitch'i ve takip
bir profilin üzerinde de çalışmaya devam eder.

Bir eğrinin **Min Domain** ve **Max Domain** değerleri ne olursa olsun, eğrinin tüm tanım aralığı `0` (en alçak) ile
`1` (en yüksek) arasındaki yakınlaştırmayı kapsar. Yeni bir profil, düzeneğin betik varsayılanlarına karşılık gelen
eğrilerle başlar; bu yüzden siz onu yeniden biçimlendirene kadar kamerayı tam olarak profilsiz bir düzenek gibi
kadrajlar. Profil bir kaynak dosyasıdır: birkaç düzenek onu paylaşabilir ve bir oyun, oyun sırasında profilleri
değiştirebilir (demonun **Kamera profili** ayarı bunu yapar, bkz. [Ayarlar](../settings.md#kamera)). Koddan
`OrbitCameraFraming.make_pitch_curve(near_pitch, far_pitch, flatten_start_zoom, flatten_end_zoom)` (açılar derece
cinsinden) ve `make_distance_curve(near_distance, far_distance)`, verilen düzenek ayarlarıyla eşleşen eğriler oluşturur.

### Kadraj editörü

Paketin editör eklentisi **Iso & Orbit – Camera** (Iso & Orbit – Kamera), düzeneğin **Inspector** (Denetleyici)
panelinde **Framing** alanının üstüne bir kadraj editörü ekler. Eklentiyi **Project → Project Settings → Plugins**
(Proje → Proje Ayarları → Eklentiler) altında etkinleştirin (demoda açıktır); oyunlar eklentiye profiller için değil,
yalnızca bu editör için ihtiyaç duyar. Editörün grafikleri, fare tekerleğini yukarı kaydırdığınızda kameranın izlediği
yol boyunca tepeden (solda, yakınlaştırma `1`) aşağıya (sağda, yakınlaştırma `0`) uzanır:

- **Path from the top** (tepeden itibaren yol), kamerayı editörün 3B görünüm alanında bu yol boyunca hareket ettirir;
  böylece her yükseklikte gerçek pitch'i ve görüntüyü görürsünüz. Bu önizlemeden hiçbir şey kaydedilmez ve oyun yine
  `start_zoom` değerinde başlar. Kaydırıcının hemen altındaki yan görünüm kamerayı, zemine kadar inen görüş çerçevesini
  ve tüm yolunu çizer.
- **Pitch** (dikey kamera açısı) ve **Distance to the aim point** (nişan noktasına mesafe), profilin eğrilerini
  gösterir; karşılaştırma için düzeneğin kendi ayarları kesikli çizilir. Pitch grafiği `min_pitch` ve `max_pitch`
  dışında kalan pitch değerlerini gölgeler ve ufkun görüntünün üst kenarına girdiği pitch değerini (kameranın dikey
  görüş alanının yarısı) işaretler.
- **Ground in view ahead** (ileride görünen zemin), görüntünün üst kenarının zemine hedefin ne kadar ilerisinde
  değdiğini gösterir (üst kenarın ufkun üzerine çıktığı yerler gölgelidir).

Bir noktayı taşımak için sürükleyin (uç noktalar yalnızca yukarı ve aşağı hareket eder, diğerleri komşularının arasında
kalır); nokta eklemek için boş bir yere Sol tuşla çift tıklayın; bir noktayı kaldırmak için ona Sağ tuşla tıklayın (en
az iki nokta kalır). Her düzenleme tek bir **Undo** (Geri al) adımıdır (Ctrl+Z) ve sahneyi kaydettiğinizde profilin
`.tres` dosyasına yazılır. Profil yokken panel düzeneğin kendi ayarlarını gösterir: profil oluşturmak için boş
**Framing** alanına tıklayın, **New OrbitCameraFraming** seçeneğini seçin ve profili aynı alanın menüsündeki
**Save As...** (Farklı Kaydet...) komutuyla bir dosyaya kaydedin.

Kaydırıcıyı hareket ettirirken kameranın ne gördüğünü görmek için 3B görünüm alanının sol üstündeki **Perspective**
(Bakış Açılı) menüsünde **Cinematic Preview** (Sinema Özellikli Önizleme) seçeneğini açın. Bir profili bilinen
boyutlardaki nesnelerin yanında, şu iki yerden birinde değerlendirin:

- **Kadraj deneme sahnesi** `gdscript/player/framing_stand/framing_stand.tscn`: 1 m ızgaralı (her 10 m'de bir daha
  kalın çizgi) çimenin üzerinde kahraman; 3 m'den 100 m'ye kadar ileride demonun karakterleri, variller, çadırlar, bir
  kuyu, evler ve ağaçlar; ayrıca mesafeyi gösteren tabelalar. Sahnedeki `Hero` için **Editable Children**
  (Düzenlenebilir Alt-ögeler) zaten açıktır: `Hero/CameraRig` düğümünü seçin. Orada atanan bir profil ne kahraman
  sahnesini ne de demonun varsayılan profilini değiştirir.
- **Gerçek bir seviye**: `gdscript/main.tscn` sahnesini açın, **Scene** (Sahne) panelinde `Hero` düğümüne sağ
  tıklayın, **Editable Children** (Düzenlenebilir Alt-ögeler) seçeneğini etkinleştirin ve `Hero/CameraRig` düğümünü
  seçin. `main.tscn` olduğu gibi kalsın diye sahneyi kaydetmeden önce **Editable Children** (Düzenlenebilir Alt-ögeler)
  seçeneğini yeniden kapatın.

## Takip kipi

Koşarken yatay hareketin arkasına otomatik dönmek, bir hedef pitch'e yaklaşmak ve bir hedef yakınlaştırmaya yaklaşmak
için `follow_movement`, `follow_pitch` ve `follow_zoom` seçeneklerinin herhangi bir bileşimini etkinleştirin. Düzenek
her fizik adımındaki yatay yer değiştirmeyi doğrudan `target` dönüşümünden hesaplar; bu nedenle karakterde hız özelliği
gerekmez. Takip `follow_min_speed` altında devreye girmez ve bu hızın iki katında yumuşakça tam güce çıkar. Durmak,
bir sonraki koşu için izlenen yönü sıfırlar.

Her takip ekseni kendi yumuşak yayı üzerinde çalışır. Süre özelliği, tam hız koşu sırasında durgun durumdan bir
değişimin %95'ini kapatmak için gereken yaklaşık süredir (`follow_max_turn_speed` sınırlamadığı varsayılarak); `0`
anında değişim ister. Hedef durduğunda veya takip durakladığında etkin herhangi bir yay aniden kesilmek yerine
`rotation_sharpness` / `zoom_sharpness` ile yumuşakça durur. Takip düzeneği doğrudan sürdüğü için elle girdi
yumuşatması ek gecikme eklemez.

| Özellik | Betik varsayılanı | Etki |
|---|---:|---|
| `follow_movement`, `follow_time` | `false`, 1,5 sn | Yatay hareketin arkasına otomatik yatay dönüş; yerleşme için yaklaşık süre |
| `follow_max_turn_speed` | 0°/sn | En yüksek otomatik yatay dönüş hızı; `0` sınırı kaldırır (anlık dönüşler dâhil) |
| `follow_toward_camera_angle` | 30° | Doğrudan kameraya doğru olan bu açı içindeki koşuları yoksayar, açının iki katında tam güce çıkar (`0` korumayı kapatır) |
| `sharp_turn_speed` | 360°/sn | Daha hızlı dönüşler veya geri dönüşler sırasındaki ara yönleri yoksayar, ardından yeni yönde sürdürür (`0` korumayı kapatır) |
| `teleport_speed` | 50 m/sn | Fizik adımları arasında bu eşiğin üzerindeki yatay hız koşu değil ışınlanma sayılır |
| `follow_pitch`, `follow_pitch_angle`, `follow_pitch_time` | `false`, −40°, 1,5 sn | Yatay dönüşten bağımsız olarak bu aşağı pitch açısına yaklaşır |
| `follow_zoom`, `follow_zoom_level`, `follow_zoom_time` | `false`, 0,55, 1,5 sn | Yatay dönüş ve pitch'ten bağımsız olarak bu `0`–`1` yakınlaştırma düzeyine yaklaşır |
| `follow_min_speed` | 1 m/sn | Takibi başlatacak en düşük yatay hız; bu hızın iki katında tam güç |
| `follow_wait_after_rotate` | `false` | Sağ tuş bırakıldıktan sonra hız `follow_min_speed` altına düşene veya `end_follow_wait()` çağrılana kadar elle döndürülen açıyı korur |

Hem `follow_toward_camera_angle` hem `sharp_turn_speed` **yalnızca yatay dönüş takibini** etkiler; kameraya doğru
koşularda ve geri dönüşlerde pitch ve yakınlaştırma hizalaması sürerken mevcut yatay dönüş salınımı yumuşakça durur.
Kahramanın varsayılan 720°/sn `LocomotionSettings.turn_speed` değeriyle `sharp_turn_speed` = 360°/sn, yumuşak kavisleri
korurken ani geri dönüşleri süzer. Karakter dönüş hızını değiştirdiğinizde `sharp_turn_speed` değerini `turn_speed`
değerinin yarısı veya daha düşük tutun; pozitif bir eşik `turn_speed` değerine ulaşırsa `PlayableHero` başlangıçta uyarı
verir. `follow_toward_camera_angle` değerini `0` yapmak kameranın doğrudan kendisine doğru koşunun arkasına dönmesine
izin verir.

Hem `follow_pitch` hem `follow_zoom` etkinken, yakınlaştırma kol mesafesini sürer; pitch takibi ise görünümün
`follow_pitch_angle` ve `follow_zoom_level` değerlerine bağımsız olarak oturması için yakınlaştırma eğrisini telafi
eder. Koşu sırasında elle Sağ tuş yörünge dönüşü ve fare tekerleği yakınlaştırması etkin kalır ve etkin takip eksenleri
sonrasında nazikçe geri döner. `height_follow_time` yakınlaştırmadan bağımsızdır: hedefin **dünya Y koordinatı**
takibini (özellikle merdivenlerde) yumuşatır; `0` tam takip eder, `0.15 s` (kahraman sahnesinin varsayılanı) dikey bir
basamağın %95'ini yaklaşık o sürede kapatır.

### Takip ne zaman duraklar

Sağ tuş basılı tutulurken üç takip hareketinin tamamı duraklar. `follow_wait_after_rotate` etkinken, en az 0,2 sn süren
veya en az 2 piksel hareket eden bir Sağ tuş yörünge dönüşünü bitirmek, geçerli koşunun geri kalanı boyunca seçtiğiniz
kamera açısını korur (Sağ tuş bırakılmadan odak kaybolsa veya oyun duraklasa bile; daha kısa bir dokunuş beklemeyi
tetiklemez). Bekleme; hedef `follow_min_speed` altına yavaşladığında, `end_follow_wait()` çağrıldığında, `snap()`
çağrıldığında, `target` değiştiğinde veya bir fizik adımı `teleport_speed` eşiğini aştığında sona erer. Önceki koşu
durmadan yeni bir koşu başlayabileceği için, `follow_wait_after_rotate` etkinleştirildiğinde
`PointClickMoveInput.run_requested` sinyalini `OrbitCameraRig.end_follow_wait()` yöntemine bağlayın; bu sinyal olmadan
sürekli hareket eden bir hedef kamerayı süresiz bekletebilir.

Sol tuşla tıklamalar kamera takibini kesintiye uğratmaz. `hold_delay` (0,2 sn) sırasında yatay dönüş, pitch ve yükseklik
takibi normal biçimde sürer; yeni bir hedefe tıklamak yalnızca takip edilen yönü günceller.
`PointClickMoveInput.hold_pending_changed` sinyalini `set_follow_paused()` yöntemine bağlamayın (1.3.0 öncesi sürümlerde
olduğu gibi): her tıklama etkin kamera dönüşlerini durdurup yeniden başlatır. `playable_hero.tscn` içinde
`run_requested` yeni bir Sol tuşla tıklama, Sol tuşu basılı tutma veya Sağ tuş + WASD koşusunda dönüş sonrası beklemeyi
sonlandırır; mevcut bir Sol tuşu basılı tutma sırasındaki Sağ tuşla etrafa bakma ise Sağ tuş bırakıldığında yeni bir
koşu sayılmaz. `PointClickMoveInput.keep_aim_on_camera_turn`, kamera dönerken gizli imleci zemin nişan noktasına
sabitleyerek hareketin kamerayı kovalamasını önler.

`Engine.time_scale` değeri `0` iken takip yayları durumunu dondurur ve zaman ilerlediğinde o durumdan devam eder. Elle
konum değişikliğinden veya `teleport_speed` altındaki kısa bir ışınlanmadan sonra düzeneği ve kolu hemen konumlandırmak
ve hareket geçmişini sıfırlamak için `snap()` çağırın.

## Özellikler

| Grup | Özellik | Betik varsayılanı | Anlam |
|---|---|---:|---|
| **Target** | `target` | — | Takip edilecek `Node3D` |
| **Target** | `arm`, `camera` | — | Atanmazsa eşleşen ilk doğrudan alt düğüm; `camera` yalnızca `CameraArm` kullanılmadığında atanır |
| **Input** | `rotate_action`, `zoom_in_action`, `zoom_out_action` | `camera_rotate`, `camera_zoom_in`, `camera_zoom_out` | **Input Map** (Girdi Haritası) eylemleri; eksik eylemler başlangıçta bir kez hata yazar |
| **Input** | `mouse_sensitivity`, `mouse_pitch`, `invert_pitch`, `zoom_step` | 0,25°/piksel, `false`, `false`, `0.1` | Sağ tuş yörünge duyarlılığı, dikey fare pitch anahtarı, pitch ters çevirme, fare tekerleği adımı |
| **Framing** | `focus_height` | 1,2 m | `target` başlangıç noktasının üzerindeki nişan noktası yüksekliği |
| **Framing** | `framing` | — | İsteğe bağlı `OrbitCameraFraming` profili; eğrileri aşağıdaki pitch ve mesafe ayarlarının yerini alır |
| **Framing** | `near_distance`, `far_distance` | 5 m, 20 m | `0` ve `1` yakınlaştırmadaki kol uzunlukları |
| **Framing** | `near_pitch`, `far_pitch` | −22°, −55° | `0` ve `1` yakınlaştırmadaki taban pitch değerleri |
| **Framing** | `flatten_start_zoom`, `flatten_end_zoom` | `0.5`, `0.2` | Pitch'in hızla yataylaştığı yakınlaştırma aralığı |
| **Framing** | `min_pitch`, `max_pitch` | −80°, −8° | Fare ve takip sapmaları dâhil son pitch sınırları |
| **Framing** | `start_zoom`, `start_yaw` | `0.55`, 45° | Başlangıç yakınlaştırması ve dünya ekseni yatay açısı (`look_along()` sonradan değiştirebilir) |
| **Smoothing** | `rotation_sharpness`, `zoom_sharpness` | `30`, `10` | Girdi yumuşatma oranları (`0` anlıktır) |
| **Smoothing** | `height_follow_time` | 0 sn | ~%95 dikey takip süresi (`0` dünya Y koordinatını tam izler) |

`OrbitCameraRig` üzerindeki sinyaller ve yöntemler:

- `rotating_changed(rotating)`: Sağ tuş fare yörüngesi başladığında (`true`) veya bittiğinde (`false`) yayılır
  (`end_rotation()`, duraklatma veya odak kaybı dâhil).
- `look_along(direction)`: kamerayı anında **dünya uzayındaki** bir yönün yatay bileşeni boyunca çevirir ve etkin yatay
  dönüş takibini durdurur.
- `snap()`: hedef konumu, yatay açıyı, pitch'i, yakınlaştırmayı ve `CameraArm` çarpışmasını anında uygular; ışınlanma
  sonrasında çağırın.
- `set_follow_paused(paused)`: sürdürülene kadar otomatik takibi duraklatır (örneğin bir diyalog sırasında); etkin takip
  yumuşakça durur ve sonrasında yeniden başlar, dolayısıyla tıklama gibi kısa olaylarda çağırmaktan kaçının.
- `end_follow_wait()`: takibin yeni hareket komutuyla sürmesi için dönüş sonrası beklemeyi temizler.
- `end_rotation()`: etkin bir Sağ tuş yörünge dönüşünü Sağ tuş bırakılmış gibi iptal eder ve imleci geri getirir.
  Duraklatma bunu otomatik çağırır; canlı bir çok oyunculu oturumun üzerinde açılan katman pencereleri bunu açıkça
  çağırır.
- `get_turn_speed_warning(target_turn_speed)`: hedefin saniyede radyan cinsinden dönüş hızını alır; koruma açıkken ve
  `sharp_turn_speed` bu hızdan düşük değilse (hedefin dönüşleri artık keskin sayılmazdı) bir uyarı metni, aksi hâlde
  boş bir dize döndürür. `PlayableHero` bunu bir kurulum uyarısı olarak bildirir.
- `get_zoom_pitch(zoom)` ve `get_zoom_distance(zoom)`: fare tekerleğinin `0` ile `1` arasındaki bir yakınlaştırmada
  verdiği taban pitch (radyan) ve mesafe (metre); `framing` profilinden veya düzeneğin ayarlarından, fare pitch'i,
  takip ve pitch sınırları uygulanmadan önce hesaplanır.
- `set_editor_preview_zoom(zoom)`: yalnızca editörde, düzeneği `start_zoom` yerine bu yakınlaştırmada gösterir (negatif
  bir değer `start_zoom` değerine döndürür); kadraj editörünün **Path from the top** kaydırıcısı bunu kullanır.
- Sorgular: `get_zoom()`, `is_rotating()`, `is_follow_paused()`, `is_follow_waiting()`, `is_target_turning_sharply()`.

Düzenek bir `CameraArm` veya `Camera3D` alt düğümü (ya da açık `arm`/`camera` başvurusu) gerektirir ve ikisi de yoksa
hata ayıklama derlemelerinde doğrulama hatası (assert) tetikler. Küresel dönüş yazdığı için, sabit bir üst kök
(`PlayableHero` gibi) döndürülmüş olsa bile `start_yaw`, `look_along()` ve yatay dönüş takibi her zaman dünya
eksenlerinde çalışır.

## Engeller, kapanma ve soluklaşma

Varsayılan olarak `CameraArm`, `keep_out_of_geometry` özelliğini etkinleştirir: istenen kamera konumundaki
`probe_radius` yarıçaplı yoklama küresi, maskelenmiş fizik gövdelerinin dışına sığmalıdır. Bir duvar, eğim veya çatı bu
küreyle örtüşürse kol anında kısalır. Hedefle kamera arasındaki ince bir engel (çit gibi), arkasındaki boşluk açık
olduğu sürece kolu kısaltmaz. Hedefi gizleyen engellerin önüne kamerayı çekmek için `pull_in_on_occlusion` seçeneğini
etkinleştirin: `occlusion_delay` sonrasında kol öne çekilir (en az `min_pull_in_length` uzunluğuna kadar), görüş
açıldığında `return_delay` kadar bekler ve yumuşakça geri uzar (dönüş yolundaki herhangi bir engelin içinden geçmek
yerine üstünden atlar).

### Kol, bir engelin arkasındaki boşlukla gövde içini nasıl ayırt eder

Kol önce kamera küresinin istenen uç noktaya sığıp sığmadığını sınar; böylece uç noktanın kendisi boşken kamera bir
çitin arkasında kalabilir. İstenen uç bir çarpıştırıcıya dokunuyor veya içinde kalıyorsa, kol hedefe daha yakın boş bir
konum arar. Jolt şekil taramaları başlangıçta zaten örtüşen çarpıştırıcıları yoksaydığı için, `CameraArm` başlangıç
hacmini ayrı sınar ve iki çarpıştırıcı birbirine yakın durduğunda (bir uçurumun hemen önündeki çit gibi) aramayı hedefe
daha yakından yeniden başlatır.

Hem küre yoklaması hem görüş ışınları `collision_mask` (varsayılan `0b101`, 1 ve 3. katmanlar) kullanır. Demoda 1.
katman dünya geometrisini, 3. katman ise `RoofCameraBlocker` gibi yalnızca kamerayı engelleyen yapıları tutar;
karakterler (2. katman) ve görünmez sınırlar (4. katman) kolu hiçbir zaman itmez. `ignored_groups` (varsayılan
`camera_ignore`) içindeki gövdeler veya o gruptaki bir düğümün altındakiler atlanır — tüm örnekleri dışlamak için bir
dekor köküne `camera_ignore` ekleyin. Çalışma zamanı maskelemesini adların değil katman numaralarının belirlediğini
unutmayın. `keep_out_of_geometry` devre dışı bırakıldığında `pull_in_on_occlusion` durumundan bağımsız olarak kameranın
arkasındaki duvar koruması kapanır.

Varsayılan beş `occlusion_points` noktası göğsü, başı, dizleri ve iki yanı temsil eder. Koordinatlar
**kamera kolunun başlangıcına** göredir. +X kameranın sağına, +Y yukarıya, +Z yatay olarak kameraya doğru uzanır.
Kaydırma sırasında noktalar odakla birlikte hareket eder. `pull_in_on_occlusion` odağı görüş alanında tutar. Yanda
kalan kahraman hâlâ bir engelin arkasında olabilir. `occlusion_share = 0.75`, beş noktadan en az dördünün
kapanmasını gerektirir. Daha uzun veya süzülen modeller için `focus_height` ve `occlusion_points` değerlerini
ayarlayın (`CharacterHover` demoda kahraman modelini varsayılan olarak 0,35 m yukarı kaldırır).

Kamera düğümü, kolun başlangıcından kahramanın üzerindeki takip noktasına uzanan vektörü dünya eksenlerinde
`target_offset` alanına yazar. Saydamlığı kamerayla bu nokta arasındaki mesafe belirler. Kaydırma sıfırken mesafe
kol uzunluğuna eşittir. `fade_target` isteğe bağlıdır. Mesafe `fade_start_length` değerinin altına indiğinde tüm
`GeometryInstance3D` alt düğümlerinin saydamlığı artar ve `fade_end_length` mesafesinde `fade_transparency` değerine
ulaşır. Demoda `Character/Visual` atanmıştır. Çalışma zamanında `fade_target` yeniden atanırsa önceki hedefte
saydamlık `0` değerine döndürülür ve mevcut soluklaşma yeni hedefe otomatik uygulanır. `get_fade()`, `fade_target`
atanmamış olsa bile geçerli soluklaşma çarpanını (`0` ile `fade_transparency` arasında) döndürür; böylece özel
gölgelendiriciler veya 3B katmanlar (ağ demosundaki bağlantı kesildi rozeti gibi) karakterin soluklaşmasına
uyabilir. Yakın mesafe soluklaşması, isteğe bağlı `OccludedSilhouette` eklentisinden bağımsızdır.

| Özellik | Betik varsayılanı | Anlam |
|---|---:|---|
| `length`, `camera` | 10 m, — | İstenen kol uzunluğu (bir düzenek altındayken `OrbitCameraRig` sürer) ve atanmazsa doğrudan `Camera3D` alt düğümü |
| `keep_out_of_geometry`, `probe_radius` | `true`, 0,3 m | Kamera yoklama küresini maskelenmiş geometrinin dışında tutar |
| `collision_mask`, `ignored_groups` | katman 1 + 3, `camera_ignore` | Çarpışma ve kapanma için fizik katmanları ve dışlanan düğüm grupları |
| `pull_in_on_occlusion`, `min_pull_in_length`, `pull_in_sharpness` | `false`, 2,5 m, `10` | Kapanmada öne çekme anahtarı, en kısa öne çekme uzunluğu ve içeri yaklaşma keskinliği (`0` anlıktır) |
| `occlusion_points`, `occlusion_share`, `occlusion_delay` | 5 nokta, `0.75`, 0,25 sn | Görüş örnekleme sapmaları, kapalı oran eşiği ve öne çekme öncesi gecikme |
| `return_delay`, `return_sharpness` | 0,3 sn, `4` | Kapanma açıldıktan sonra geri uzama gecikmesi ve yumuşaklığı (`0` gecikmeden sonra anlıktır) |
| `fade_target`, `fade_start_length`, `fade_end_length`, `fade_transparency` | —, 1,5 m, 0,7 m, `0.75` | İsteğe bağlı yakın mesafe hedef soluklaşması; `fade_end_length` noktasında tam `fade_transparency` değerine ulaşır |
| `debug_draw` | `false` | İstenen/mevcut kol uzunluklarını, yoklama küresini ve görüş ışınlarını çizer (en iyi başka bir kameradan görülür) |

`CameraArm` üzerindeki yöntemler ve sorgular: `snap()`, çarpışmayı yeniden hesaplayıp kamerayı dönüş gecikmeleri olmadan
yeniden konumlandırır; `get_current_length()`, engellerden sonraki gerçek kol uzunluğunu döndürür;
`is_pulled_in_by_occlusion()`, hedef kapanmasının şu anda kolu içeri çekip çekmediğini bildirir; `get_fade()`, geçerli
yakın mesafe soluklaşma saydamlığını (`0` ile `fade_transparency` arasında) döndürür.

Otomatik test kapsamı `tests/camera_checks.gd` ve `tests/camera_arm_checks.gd` içindedir; takip zamanlamasını, kameraya
doğru ve keskin dönüş korumalarını, dönüş sonrası beklemeyi, `rotating_changed` sinyalini, pitch/yakınlaştırma
hizalamasını, kadraj profillerini, dikey merdiven yumuşatmasını, engel kaçınmasını, öne çekmeyi, yoksayılan grupları,
`get_fade()` sorgusunu ve çalışma zamanında `fade_target` değiştirmeyi sınar. `tests/editor_authoring_checks.gd` kadraj
editörünü kapsar.

---

*Bu sayfa Iso & Orbit 2.0.0 sürümüne karşılık gelir.*
