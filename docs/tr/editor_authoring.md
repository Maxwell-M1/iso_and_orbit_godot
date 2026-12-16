<!-- translation of docs/en/editor_authoring.md @ 2ff0310b150e -->
# Editörde sahne düzenleme

[← Belge dizini](index.md)

> Bu, [İngilizce orijinalin](../en/editor_authoring.md) çevirisidir; fark varsa İngilizce sürüm doğrudur.

Projenin sahneleri doğrudan Godot editöründe düzenlenecek biçimde kurulmuştur. Bileşenler kardeş düğümlere **Inspector**
(Denetleyici) özellikleri üzerinden bağlanır, geçersiz kurulumları **Scene** (Sahne) panelinde canlı yapılandırma
uyarıları olarak bildirir ve çalışma zamanı kadrajını, karakter modellerini, portal tabelalarını ve katı dekor nesnesi
boyutlarını doğrudan 3B görünüm alanında önizler. Editör önizlemeleri hiçbir zaman `.tscn` dosyalarına kaydedilmez;
böylece git farklarında hiç görünmezler.

## Bağlantılar ve uyarılar

Bileşenler iş birliği yaptıkları düğümlere dışa aktarılmış özellikler (`PlayableHero.character`,
`GroundCharacter.drive`, `OccludedSilhouette.target` vb.) aracılığıyla bağlanır — bağlamak için **Scene** (Sahne)
panelinden bir düğümü **Inspector** (Denetleyici) alanına sürükleyin. Gerekli bir başvuru boş kaldığında, bir düğüm
yanlış yerde durduğunda (örneğin bir `NavigationMover` doğrudan gövdesinin altında değilse veya bir `LevelPortal`
düğümünde `target_level` eksikse) ya da bir **Input Map** (Girdi Haritası) eylemi eksikse, **Scene** (Sahne) panelinde
düğümün yanında bir uyarı simgesi belirir; nedeni okumak için simgenin üzerine gelin. Uyarılar özellikleri
düzenledikçe, düğümlerin üst ögesini değiştirdikçe, devriye eğrilerini düzenledikçe veya `LedgeGuard.max_drop` ve
`FallSettings` ayarlarını değiştirdikçe sahneyi yeniden yüklemeye gerek kalmadan canlı olarak güncellenir.

Bu bileşen betikleri `@tool` betikleri olduğundan, oynanış girdisini, fiziği veya zamanlayıcıları çalıştırmadan ve
kayıtlı sahne verisini değiştirmeden editörde doğrulama ve önizleme yürütürler.

## Başlangıç seviyesi

`gdscript/main.tscn`, alt ögesi `World` olan ve `Levels.initial_level` özelliği `World` olarak ayarlanmış `Levels`
(`LevelHost`) düğümünü barındırır. `initial_level` boşsa `LevelHost` ilk `Node3D` alt ögesini seçer; `initial_level`
boşken birden çok 3B alt öge varsa **Scene** (Sahne) panelinde bir yapılandırma uyarısı görünür (bkz.
[Seviyeler](systems/levels.md)).

## Editörde kamera

`Hero/CameraRig`, başlangıç kamera görünümünü 3B görünüm alanında canlı olarak önizler: `target` üzerinde `focus_height`
kadar yukarıda konumlanır, `start_yaw` açısına döner ve `start_zoom` değerine göre eğilip mesafelenir; `CameraArm` ise
`Camera3D` düğümünü bu mesafeye yerleştirir. Başlangıç kadrajınızı anında ayarlamak için bu özellikleri **Inspector**
(Denetleyici) panelinde düzenleyin.

Oynanış her karede düzeneğin dönüşümünü, `Camera3D` dönüşümünü ve (bir düzenek altındayken) kolun `length` değerini
sürdüğü için bunlar editörde salt okunur önizlemeler gibi davranır: elle yapılan taşımalar geri döner, bir düzenek
altında `CameraArm.length` salt okunurdur ve kaydetme işlemi sahnenin özgün değerlerini korur; böylece önizlemeler
farklarda asla görünmez. `target` atanmamış bir düzenek, sahnede yazılmış editör konumunu korur ve yalnızca yatay açıyı
önizler.

Fare tekerleğinin kamerayı nasıl alçaltıp yükselttiğini biçimlendirmek için düzeneğin **Inspector** (Denetleyici)
panelinde **Framing** alanının üstündeki kadraj editörünü kullanın: siz bir kadraj profilinin pitch ve mesafe
eğrilerini düzenlerken editörün **Path from the top** (tepeden itibaren yol) kaydırıcısı bu önizlemeyi kameranın yolu
boyunca hareket ettirir (bkz. [Kadraj editörü](systems/camera.md#kadraj-editörü)). Kadraj deneme sahnesi
`gdscript/player/framing_stand/framing_stand.tscn` bunun için kameranın görüş doğrultusu boyunca bilinen boyutlarda
nesneler yerleştirir; 3B görünüm alanının **Perspective** (Bakış Açılı) menüsündeki **Cinematic Preview** (Sinema
Özellikli Önizleme) ise görüntüyü kameranın gözünden gösterir.

## Ayarlar penceresinden gelen ayarlar

Demoda `SettingsApplier`, kayıtlı `user://settings.cfg` tercihlerini sahnede yazılmış değerlerin üzerine uygular; sahne
değerleri ise dokunulmamış anahtarlar ve **Tümünü sıfırla** için temel varsayılan görevi görür. Kahraman düğümlerini
**Inspector** (Denetleyici) panelinde ayarlarken kayıtlı kullanıcı ayarlarının başlangıçta sahne değişikliklerinizi
ezmemesi için `SettingsApplier.use_saved_settings` (ve seviye aydınlatması için `DemoImageSettings.use_saved_settings`)
seçeneğini kapatın. `GameSettings` motor ve işleme tercihlerini yine de uygular (bkz. [Ayarlar](settings.md)).

## Katı dekor nesneleri

Katı dekor nesnesi, kökü `StaticProp` (`shared/world/props/static_prop.gd` çalıştıran `StaticBody3D`) olan bir sahnedir.
Görünür örgüleri ve `CollisionShape3D` düğümleri gruplanmış alt ögelerdir; böylece 3B görünüm alanında Sol tuşla tıklama
dekor nesnesinin tamamını seçer:

- **Taşıma:** `StaticProp` kökünü sürükleyerek taşıyın.
- **Yeniden boyutlandırma:** Örgüleri ve çarpışma şekillerini birlikte ölçeklemek için **Inspector** (Denetleyici)
  panelinde `dimensions` (yerel eksenler boyunca metre) özelliğini kullanın. Bir ekseni `0` bırakmak özgün boyutunu
  korur (örneğin bir sütunu yükseltmek için yalnızca Y değerini artırın). Kökü veya alt düğümleri ölçeklemeyin — kökü
  ölçeklemek bir yapılandırma uyarısı tetikler.
- **Çit bölümlerini hizalamak** için bir bölümün `End` işaretçisini sonraki bölümün `Start` işaretçisiyle çakıştırın.
  Nesnenin köküne doğrudan bağlı bir `Marker3D`, `dimensions` değiştiğinde onunla birlikte hareket eder ve nesnenin
  doğal boyutunu etkilemez.
- **Materyali değiştirmek** için örgülerin kendi materyali yoksa `surface_material` kullanın. İçe aktarılan
  modellerde bu alanı boş bırakın ve `trees/oak_autumn.tscn` gibi istediğiniz görünüme sahip bir sahne seçin. Yeni
  bir görünüm oluşturmak için [model içe aktarma kurallarını](../../shared/README.tr.md#temel-i̇lkeler) izleyin.

Etkileşim alanları (`Interactable`, `LevelPortal`, `PointOfInterest`) kendi yazılmış erişim alanlarını korur: şekilleri
dekor nesnesinin doğal boyutuna sayılmaz ve `dimensions` onları yeniden boyutlandırmaz. Bunları hareket eden görsel
dalların dışına yerleştirin. Demodaki kol ve mangal aynı bütün nesne sözleşmesini izler: katı şekilleri kendi prefabrik
sahnelerine aittir ve seviye yalnızca konumlarını ve `Lever.brazier` bağlantısını ayarlar.

Paylaşılan dekor nesnesi sahneleri `shared/world/props/` altındadır: `solid_box.tscn` (duvarlar, sandıklar, platform,
rampa), `campfire.tscn`, `barrel/barrel.tscn`, `house/house.tscn`, `well/well.tscn`, `tent/tent.tscn`,
`trees/grove_tree.tscn` (ve `trees/` altındaki orman ağaçları ile çalı), `stones/*.tscn`,
`signal_fire/signal_fire.tscn` ve `teleport_pad/teleport_pad.tscn` (çalının çarpışma şekli yoktur).

Tek bir örneğin boyutunu değiştirmek için `StaticProp` kökünü seçin. Nesnenin sahnesini düzenlerseniz tüm örnekler
güncellenir. Bölüme özgü geometri o bölümün klasöründe (`shared/world/levels/world/` veya
`shared/world/levels/island/`) bulunur. Yaprak gölgelendiricisi her 25 cm'de bir köşe gerektirdiğinden çit
labirentinde örgü boyutları sabittir.

Bir `StaticProp` içindeki alt parçaları düzenlemek doğal sınırlarını otomatik olarak günceller (`dimensions = 0` olan
eksenler yeni boyutu benimser; sıfırdan farklı eksenler hedef boyutlarını korur). Yepyeni bir `StaticProp` hazırlarken
görünüm alanı tıklamalarının tüm dekor nesnesini seçmesi için kökünü seçin ve 3B görünüm alanı araç çubuğundaki **Group
Selected Node(s)** (Seçilen Düğümleri Grupla) düğmesine tıklayın. Yeniden boyutlandırma, kayıtlı sahneyi kirletmeden
yükleme/başlangıç sırasında örnek başına şekil kopyaları oluşturur; orantısız esnetilmiş küreler/kapsüller esnetilmiş
dışbükey şekillere dönüştürülür.

`StaticProp` düğümünün canlandırılan bir düğüm yerine çapayı boyutlandırması için animasyonlu parçaları düz bir `Node3D`
çapasının altında tutun (örneğin Rüzgârlı Doruk üzerindeki `CrystalAnchor/Crystal` ve koldaki `HandleAnchor/Handle`).

Bir çarpıştırıcı dekor nesnesi eklediğinizde, taşıdığınızda, yeniden boyutlandırdığınızda veya sildiğinizde navigasyon
örgüsünü yeniden fırınlayın (bkz.
[Navigasyon örgüsünü yeniden fırınlama](systems/world-and-navigation.md#navigasyon-örgüsünü-yeniden-fırınlama)).

## Devriyeler

Yeşil Vadi'deki Şövalye devriyesini düzenlemek için `shared/world/levels/world/world.tscn` sahnesini açın ve **Scene**
(Sahne) panelinde `Routes/KnightPatrol` (`Path3D`) düğümünü seçin. Eğrisini 3B görünüm alanında Godot'nun eğri
araçlarıyla düzenleyin: bir köşeyi yuvarlamak için 3B görünüm alanı araç çubuğunda **Select Control Points** (Kontrol
Noktalarını Seçin) düğmesine tıklayın ve Bézier tutamaçlarını çekmek için bir noktadan Shift ile sürükleyin. Devriye yol
bulma olmadan doğrudan eğri boyunca yönlendiği için eğriyi çalılardan yaklaşık karakter genişliği kadar uzak tutun.
`NavigationRegion3D/Characters/Knight` (`gdscript/npc/knight_patrol.tscn`), **Route** özelliği üzerinden eğriye
başvurur; dinlenme noktasından 0 noktasına gidiş ve dönüşte navigasyon yol bulması kullanılır. Issız Ada'da
`island_patrol.tscn`, `Routes/IslandPatrol` eğrisini izler. Boş bir rota veya karakterin içine yerleştirilmiş bir
`Path3D`, devriye kökünde bir yapılandırma uyarısı gösterir.

Editörde `PatrolActor`, modelini ve baş üstü adını sahneye yazmadan önizler. Kök üzerinde **Inspector** (Denetleyici)
panelinden **Model Scene**, **Speaker Name** ve **Blocked Line** özelliklerini yapılandırın. Devriye davranışını ince
ayarlamak için **Scene** (Sahne) panelinde örneğe sağ tıklayın, **Editable Children** (Düzenlenebilir Alt-ögeler)
seçeneğini etkinleştirin, `Character/PatrolController` düğümünü seçin ve **Cycle Wait** (10 sn), **Waypoint Wait**,
**Blocked Delay** (Şövalye için 2,5 sn), **Blocking Distance** (1 m) ve **Blocking Angle** (25°) değerlerini düzenleyin;
bkz. [PatrolController](systems/locomotion.md#patrolcontroller-bir-rotada-yürüme).

## Kol, mangal ve tekne

Kol ve mangal prefabrikleri `shared/world/levels/world/brazier/brazier_lever.tscn` ve `start_brazier.tscn`
sahneleridir; betikleri ve tekne (`boat.tscn`) `gdscript/things/` klasöründedir. Yeşil Vadi'de `Things/Lever.brazier`,
`Things/Brazier` düğümüne işaret eder. Kolun `Interactable` düğümü (`addons/iso_orbit/interactables/`) `prompt_text`,
`user_group`, `cursor_shape` ve `interaction_range` (veya `proximity_area`) değerlerini belirlerken alt düğümü
`ClickShape` üzerine gelme/tıklama hacmini tanımlar. **Inspector** (Denetleyici) panelinde başlangıç `on` ve `lit`
değerlerini ayarlayın (kol animasyonu ile alev/ışık değişiklikleri editörde prefabriği değiştirmeden çalışma zamanında
çalışır).

Issız Ada'da `Things/Boat.route`, `Routes/BoatRoute` (`Path3D`) eğrisine işaret eder. Kesintisiz döngü için eğriyi
kapalı tutun; `speed` (m/sn) ve başlangıç `progress` (eğri boyunca m) değerlerini yapılandırın. `Sailing` alt düğümü
oyun sırasında ilerlemeyi artırır; tekne yalnızca görseldir ve çarpışması yoktur.

## Editör araçlarını denetleme

Penceresiz `tests/run_checks.gd` yalnızca oynanışı test eder; editör `@tool` davranışının kendi editör içi test sahnesi
vardır. Godot'da `tests/editor_tool_checks.tscn` sahnesini açın, **Scene** (Sahne) panelinde kökünü seçin ve
**Inspector** (Denetleyici) panelinde **Run Checks** düğmesine tıklayın. Sonuçlar **Status** ve **Results** alanlarında
(sahneye kaydedilmez), **Output** (Çıktı) panelinde ve `.godot/editor_tool_checks/results.json` dosyasında görünür.
Geçici sahneler yalnızca `.godot/editor_tool_checks/` içine yazılır (her çalıştırmada temizlenir) ve tüm proje
sahnelerine ile kullanıcı ayarlarına dokunulmaz (bkz. [Editörde denetimler](testing.md#editörde-denetimler)).

---

*Bu sayfa Iso & Orbit 2.0.1 sürümüne karşılık gelir.*
