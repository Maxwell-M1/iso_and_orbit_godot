<!-- translation of docs/en/testing.md @ 238d6faea8b0 -->
# Testler

[← Belge dizini](index.md)

> Bu, [İngilizce orijinalin](../en/testing.md) çevirisidir; fark varsa İngilizce sürüm doğrudur.

Test paketi demoyu gerçek girdi olayları ve gerçek fizikle penceresiz olarak çalıştırır, ölçülen sonuçları beklenen
toleranslarla karşılaştırır.

```bash
godot --headless --fixed-fps 60 --path . --script res://tests/run_checks.gd
```

`godot` yerine kendi Godot 4.7.2 veya 4.8 çalıştırılabilir dosyanızı yazın. Windows'ta `_console.exe` sürümünü
kullanın: normal sürüm uçbirimden ayrılır, bu yüzden hiçbir çıktı görmezsiniz ve çıkış kodu alamazsınız. Yeni bir
klonda önce projeyi bir kez içe aktarın — ya editörde ya da `godot --headless --path . --import` komutuyla.

Çalıştırılabilir dosyayı `PATH` içine eklemeden tam yoluyla çağırabilirsiniz (PowerShell'de tırnaklı yolun başına `&`
koyun):

```powershell
& 'C:\path\to\Godot_console.exe' --headless --fixed-fps 60 --path . --script res://tests/run_checks.gd
```

Yalnızca belirli paketleri çalıştırmak için (örneğin kamera veya girdi kodunu düzenlerken) `--` sonrasına ad alt
dizelerini geçirin:

```bash
godot --headless --fixed-fps 60 --path . --script res://tests/run_checks.gd -- camera input
```

Herhangi bir denetim başarısız olursa veya beklenmedik bir motor/betik hatası ya da uyarısı oluşursa çalıştırıcı `1`
çıkış koduyla sonlanır ve sonunda paket başına geçen/kalan sayılarını yazdırır.

## Eklenti paketleri

Tam bir çalıştırma eklenti paketi denetimleriyle başlar; yalnızca bunları çalıştırmak için
`godot --headless --path . --script res://tests/run_checks.gd -- package` kullanın. Bağımlılık grafiği her
`module.json` dosyasını (kimlik, tür, sürüm, bağımlılıklar: döngü yok, kullanılmayan girdi yok, bir bağdaştırıcı tam
olarak adındaki iki bağımsız eklentiye bağımlıdır) eklenti dosyalarındaki tür başvuruları ve düz `res://` ile `uid://`
yollarıyla karşılaştırır. Ardından her eklenti yalnızca bildirdiği bağımlılıklarla yeni bir projeye kopyalanıp içe
aktarılır ve içindeki her `.gd`, `.tscn` ve `.tres` dosyası yüklenebilmelidir (soyut olmayan betikler ve sahneler
örneklenebilir olmalıdır); her bağdaştırıcının iki eklentisi o bağdaştırıcı olmadan birlikte de yüklenir. Demonun
kendisi de ağ bölümü olmadan sınanır: `network` eklentisi, ona bağımlı eklentiler, `gdscript/network/` ve ağ
denetimleri çıkarılmış bir proje kopyası içe aktarılır, içindeki her `.gd`, `.tscn` ve `.tres` dosyası yüklenebilmeli,
başlangıç sahnesi oyunu ağ olmadan başlatmalı ve ayarlar penceresi **Ağ** sekmesini gizlemelidir. Negatif kontroller,
denetimlerin bildirilmemiş başvuruları, eksik kaynakları ve demoda bırakılmış bir ağ eklentisi başvurusunu yakaladığını
doğrular. Yalıtılmış projeler ve günlükleri `.godot/package-checks/` altına yazılır; geçen bir çalıştırma bunları
temizler.

Eklenti paketi ve seviye yükleme denetimleri, denetimleri çalıştıran çalıştırılabilir dosyayla alt Godot süreçleri
başlatır. Bunları başka bir başlatıcı üzerinden çalıştırmak için test sürecinde `ISO_ORBIT_TEST_GODOT_COMMAND`
değişkenini, çalıştırılabilir dosyayı ve ardından önek argümanlarını içeren bir JSON dizisine ayarlayın; çalıştırıcı
Godot argümanlarını sona ekler. Başlatıcı Godot'nun çıkış kodunu iletmeli, çıktısını ve günlük dosyasını korumalıdır.

Oluşturulan sahneler ve yapılandırma deneme dosyaları, her test süreci için `.godot/check-fixtures/` altındaki kendi
dizinine gider.

## Paketler

Paketler `tests/run_checks.gd` içinde bildirilen sırayla tek bir ana sahneyi paylaşarak çalışır. Geliştirme sırasında
hedefli filtreler, sistemler arası değişiklikleri birleştirmeden önce ise tam paketi çalıştırın.

| Paket | Ana kapsam |
|---|---|
| `movement_checks.gd` | İvmelenme, frenleme, hedef yenileme, dönüş, ulaşılabilir/ulaşılamaz hedefler, engel rotaları, rampalar, kenarlar ve `NavigationMover.get_distance_left()` (`move_to()` çağrısından hemen sonra eski yolun kalanı değil, yeni hedefe olan düz mesafe) |
| `world_checks.gd` | Demo arazi navigasyonu, `PointOfInterest` alanları (`own_world_only` ile çoklu dünya yalıtımı dahil), yer işareti NPC çarpışmaları ve kahraman görünümü dizilimi |
| `hero_look_checks.gd` | On kahraman görünümünün tamamını değiştirme, ekipman yerleşimi, `OccludedSilhouette` ve `HandSway` |
| `character_actions_checks.gd` | Hızlı koşu (sprint) ve yorgunluk, `HOLD`/`TOGGLE` girdisi, yeniden atama ve değiştirici tuş bırakılması, zıplama arabelleği, kenardan ayrıldıktan sonraki zıplama payı (coyote time), düşüş geçersiz kılmaları, karakter sinyalleri ve `CharacterSounds` |
| `character_state_checks.gd` | Kurulum uyarıları, durum/animasyon sorguları, `GroundSurface` ve `get_ground_normal()`/`get_ground_angle()`, `LedgeGuard.constraining_changed`/`is_constraining()`, basamaklar/eğimler, ışınlanma, `CharacterHover`, enterpolasyon, `Engine.time_scale = 0` ve `CharacterMonitor` (çalışma zamanı `character` değişimi dahil) |
| `replay_checks.gd` | Belirlenimci dış `MANUAL` simülasyonu, komut kaydı/yeniden oynatma, 0,1 mm içinde anlık görüntü yakalama/geri yükleme, eşleşik zemin teması uzlaştırması, geri yüklenen durum ve yeniden oynatılan adımlar sonrasında `LedgeGuard` (geri yüklemede sinyal yok, ardından yalnızca en son bildirilene göre bir değişiklik), `CharacterHover` fizik adımı bileşenleri, ikili serileştirme (`FULL`/`OWNER`/`VISIBLE`, bozuk arabellek reddi), `REPLICA` anlık görüntü yürütümü (zemin eğimi sorguları dahil) ve karakterinin altındaki bir `CharacterMonitor` düğümünün bir kez bağlanması |
| `drive_checks.gd` | Özel `CharacterDrive` uygulaması, hızlı koşu/karışım ölçeklemesi, ışınlanma sıfırlaması, sızıntısız hareket kaynağı durum temizliği, `NavigationMoverDrive` uyarıları ve eski `GroundCharacter.mover` geçiş tanılaması |
| `input_checks.gd` | Sol tuşla tıklama ve basılı tutma, Sol tuş/Sağ tuş basış sırası, `STEER` ve `FOLLOW_POINT` modları, `hold_ended`/`is_holding()` (iki adım arasında bir bırakma ve yeni bir basış geldiğinde de), her basılı tutma türü için `get_hold_steer()`/`hold_steer_changed`, Sağ tuş + WASD tuş modları, imleç yakalama/gizleme, `cancel()`, eğime hizalı `ClickMarker` ve eksik **Input Map** (Girdi Haritası) eylemleri |
| `camera_checks.gd` | Sağ tuşla yörünge dönüşü (`rotating_changed`), fare tekerleği yakınlaştırması, farklı kare/fizik adımı hızlarında takip, keskin dönüş ve kameraya doğru koşu korumaları, dönüş sonrası bekleme, takibi kesmeyen Sol tuşla tıklamalar, dikey kamera açısı (pitch)/yakınlaştırma/yükseklik hizalaması, kadraj profilleri (düzeneğin ayarlarıyla eşleşen eğriler, herhangi bir eğri tanım aralığı, oyun sırasında kaldırma, kaydedilmiş boş eğriler) ve `snap()` |
| `camera_arm_checks.gd` | Duvar/engel boşluğu, çarpışma maskeleri, `ignored_groups`, isteğe bağlı görüş engeli yaklaşması, `get_fade()` ve çalışma zamanı `fade_target` saydamlık temizliği (saydamken `fade_target` değiştirmek yeni hedefi hemen saydam, eskisini opak yapar) |
| `settings_window_checks.gd` | Duraklatma/odak yaşam döngüsü, her ayar sekmesi, `SettingsApplier` özellik eşlemesi, kamera profili listesi (artık var olmayan bir profil dâhil), bağımlı kontrol kilitleme, arayüz ölçeği, **Tümünü sıfırla** ve kapatma/kaydetme |
| `image_settings_checks.gd` | Klasik (1.3.0) ve Güncel ön ayarları, özel ortam kopyalama, duraklatılmışken elle değişiklikler, kilitli kontroller, sekme/kaydırma belleği, sıfırlama, kalıcılık, bozuk değerler ve seviye yolculuğu |
| `graphics_settings_checks.gd` | Proje/görünüm alanı taban varsayılanları, tüm görünüm alanı/RenderingServer/güneş kontrolleri, FSR/TAA/süper örnekleme kilitleri, gölge kademesi harmanlama ve solma başlangıcı, sıfırlama ve seviye yolculuğu |
| `localization_checks.gd` | Tüm `.po` dosyalarında çeviri kapsamı, korunan `{action}` belirteçleri, canlı dil değiştirme, 12 eylemin tamamı için yeniden atanmış eylem biçimlendirmesi, açık ipuçları/pencereler/yükleme ipuçları ve ağ arayüz katalogları |
| `debug_panels_checks.gd` | Veri içindeki yollar, biçimler, birimler ve değerlendirme renkleri; her arayüz dilinde panelin boyutunu koruyan sabit genişlikli yerler; yalnızca görünürken okuma ve yalnızca değişiklikte çizme; her arayüz ölçeğinde ekran pikseli cinsinden metin boyutları ve tüm paneller için tek bir boyut ayarı; motorun değerleri; paylaşılan bir aç/kapa eylemi; yerleşim uyarıları; grafikler, tablolar ve günlük sonları; yerleşim önizlemeleri; köşelere yerleştirme; paketin betikleri arasında döngü olmaması |
| `updates_checks.gd` | GitHub ve Godot Asset Store taklitleri arasında semver karşılaştırması, hata yönetimi, **Güncellemeler** sekme rozeti ve isteğe bağlı başlangıç denetimi (çevrimdışı, ağ çağrısı yapılmaz) |
| `level_checks.gd` | `SpawnPoint` araması ve çoklu gövde `find_free_place()` yer ayırmaları, eylem istemleri, platform yolculuğundan önce kahramanın çözülmesi ve yolculuk başarısız olunca ya da kimse yanıt vermeyince eksiksiz geri gelmesi, iptal edilen bir değişikliğin arayüzü, kontrolleri ve eylem istemini geri vermesi, `LoadingScreen` ilerleme ve duraklatma sahipliği, iş parçacıklı geçişler, korunan kahraman durumu, hata kurtarma, bekletilen ve iptal edilen geçişler, `LevelSet` çoklu dünya yalıtımı ve `let_input_through()` |
| `level_load_leak_checks.gd` | `tests/boot_probe.gd` demoyu ayrı bir süreçte başlatır ve kahraman hareket edebildiğinde çıkar. `tests/level_load_probe.gd` her seviyeyi `LevelSet` ve `LevelHost` ile ayrı ayrı yükler. Her iki test de hataları, uyarıları ve çıkışta bellekte kalan kaynakları saptar. [Bilinen sorunlar](known-issues.md#proje-dosyaları) |
| `things_checks.gd` | Kol ve mangal (E, değiştiriciler, Sol tuşla tıklama, erişim, `user_group`, doğrudan ağ kopyası durumu), katı gövdeleri (örnek başına taşınabilir ve yeniden boyutlandırılabilir, elle hareketi engeller), kola sekiz yönden yaklaşıp salınmadan tabanının dışında durma, kapsüle yer bırakan navigasyon yolları, mangalın çevresinde ve kolun çevresinde doğudan batıya ve diğer köşegen boyunca yazılmış rotalar, öncelikli kol + portal eylem istemleri ve Issız Ada'nın desenleri kendisiyle birlikte hareket eden döngüsel yelkenlisi |
| `cursors_checks.gd` | `CursorStyle` hazırlama (16–256 px sınırı, `AtlasTexture` kırpmaları, kayıpsız imleç görüntülerinin piksellerinin aynen korunması, etkin nokta ölçekleme), görüntü ölçeği (Windows'ta ekranın DPI değeri, macOS mantıksal noktaları) ve değişmesi, başka bir üst düğüme taşınan kontrolcü, `CursorController` durağan/animasyonlu ilerletme, `fps`/`loop`, şekil değişiminde sıfırlama, yinelenen şekil yönetimi ve yapılandırma uyarıları |
| `interactables_checks.gd` | `Interactable` uygunluk/red nedenleri, tahribatsız `material_overlay` geri yükleme, dinamik örgü keşfi, `InteractablePointer` öncelik/engelleme/bastırma/durağan imleç yenilemesi, `ClickToInteract` anında/uzaktan/takip/iptaller/ulaşılabilirlik, etkileşim modları ve yakın vurgu, platformlar üzerinden Etkileşim Alanı seviyesine gidiş ve dönüş, oradaki 8 vitrin istasyonunun tamamı, başka bir üst düğüme taşınan düğümler, hata ayıklama paneli ayarı, boş dünyada `InteractableDebugView` ve 130 tohumlu rastgele değişmez |
| `patrol_checks.gd` | Şövalye ve Korucu devriyeleri, eğri **Bake Interval** örneklemesi, ara nokta/tur beklemeleri, ileri engelleyici algılama (`state_changed`, `get_blocker()`, `blocked_long_enough`), `PatrolActor` engelleyene bakma dönüşü, onunla konuşma istemi belirip kaybolurken sırasından kaymayan Şövalye sözleri, betikle sağlanan rotalar ve eksik bağlantı uyarıları |
| `editor_authoring_checks.gd` | Paylaşılan/değiştirilen `LocomotionSettings`, `SettingsApplier.use_saved_settings`, `initial_level`, kurulum uyarıları, `StaticProp` tam dekor nesnesi boyutlandırma/materyaller/animasyonlu çapalar, kamera takip açısı anahtarı ve kadraj editörü (görünüm geometrisi, sürükleme, nokta ekleme ve kaldırma, geri alma verileri, önizleme kaydırıcısı) |
| `resource_checks.gd` | `shared/` klasörünün [shared/README.tr.md](../../shared/README.tr.md) kurallarına uygunluğu: testler dışında hiçbir şeyin kullanmadığı varlık yok, bir geçersiz kılmanın gölgelediği örgü materyali yok, `.glb` modellerinde görüntü yok, içe aktarılan modellerin içinde düzenleme yok, dünya modellerindeki adlandırılmış materyaller içe aktarılırken ilgili `.tres` dosyalarına bağlanıyor, model içe aktarma ayarları dahil tüm başvurular yalnızca `levels/` → `props/` → `materials/` → `textures/` ve `shaders/` yönünde, [Bilinen sorunlar](known-issues.md#proje-dosyaları) içinde adı geçenler dışında `shared/` içinden `gdscript/` başvurusu yok, boyut sınırları içinde, VRAM sıkıştırmalı, mip haritalı ve normal haritaları doğru içe aktarılan ikinin kuvveti boyutlarında `.webp` dokular ve `shared/world/materials/` içinde en fazla 30 `.tres` dosyası; projenin tamamında sahnelerde ve kaynaklarda yalnızca bilinen meta veri anahtarları |

Bu paketlerdeki gerileme denetimleri ayrıca `StaticProp` `dimensions` özelliğinden bağımsız prefabrik etkileşim
alanlarını, sunucudan çıkıldığında anında kesilen navigasyon geri çağrılarını, geçiş ortası iptalleri ve tutulan
sunucu yeniden kullanımını, yükleme ortasında serbest bırakılan bir seviye sunucusunun veya seviye kümesinin yüklemeyi
yükleyiciden geri almasını, portal sunucu aktarımlarını, harita değişiklikleri sonrası ayrılmış `NavigationMover`
yeniden kurulumlarını, döndürülmüş/kaydırılmış doğuş yer ayırmalarını (açıkça verilen gelecekteki bir taban için de),
yeniden oynatmalar ve serileştirme boyunca eşit öncelikli düşüş geçersiz kılma sıralamasını, eklendikleri karede
kaldırılan etkileşimli nesneleri ve ağaç dışı `UiRoot` duraklatma/odak temizliğini de sınar.

Girdi/kamera yapılandırmalarını test ederken `-- movement character_actions input camera settings_window` ile başlayın
(`camera` hem `camera_checks` hem de `camera_arm_checks` paketleriyle eşleşir). Bu deponun testlerinin geçmesi kendi
projenizdeki aktarımı doğrulamaz — hedef projenizde de
[aktarım doğrulama adımlarını](integration.md#demonun-kahramanını-projenize-aktarma) mutlaka çalıştırın.

## Fizik hızları ve isteğe bağlı paketler

`movement`, `character_actions`, `character_state`, `replay` ve `drive` paketleri Jolt Physics ile saniyede 25 fizik
adımı (physics tick) / 60 kare ve 60 / 240 ayarlarında, ayrıca `GodotPhysics3D` ile 60 / 60 ayarında da geçer. Tüm
denetimler adım sürelerini `Engine.physics_ticks_per_second` değerinden türetir ve solmaları oyun süresinde bekler.

Alternatif bir fizik yapılandırmasını test etmek için önce Godot editörünü kapatın ve proje kökünde geçici bir
`override.cfg` dosyası oluşturun:

```ini
[physics]
common/physics_ticks_per_second=25
```

`--fixed-fps 60 -- movement character_actions character_state replay drive` ile çalıştırın (60 / 240 için `60` ve
`--fixed-fps 240`; `GodotPhysics3D` için `[physics]` altına `3d/physics_engine="GodotPhysics3D"` ekleyip
`--fixed-fps 60` kullanın). Editör başlangıç ayarlarını değiştirmemesi için editörü yeniden açmadan önce `override.cfg`
dosyasını silin.

`replay`, `net_character`, `net_prediction`, `net_choice` ve `net_command` paketleri de hem Jolt hem `GodotPhysics3D`
üzerinde 60 / 60, 25 / 60, 60 / 240 ve 60 / 20 (`--fixed-fps 20`, kare başına 3 fizik adımı) hızlarında geçer.

İsteğe bağlı paket testleri `tests/run_checks.gd` içindeki `OPTIONAL_SUITES` altında kayıtlıdır ve dosyaları mevcut
olduğunda otomatik çalışır (isteğe bağlı bir eklentiyi dışarıda bırakmak yalnızca onun paketlerini atlar):

| Paket | Ana kapsam |
|---|---|
| `net_transport_checks.gd` | `LoopbackNetwork` gecikme, paket kaybı, seğirme, yineleme, patlama, kesinti (tohumlu/tekrarlanabilir), 3 yönlü el sıkışma, yarı açık temizlik, dolu havuz reddi, bağlantı kesme kodları, sessiz sıfırlamalar ve boyut sınırları |
| `net_session_checks.gd` | Paket doğrulaması, benzersiz adlar, katılım/dolu/sürüm uyumsuzluğu/ayrılma/durdurma, 20 kötü ağ tohumunda tek yönlü bağlantı ve yeniden bağlanma yarışları, tek yönlü kalan bir bağlantıda geri sayım, istemcinin yuvasını hemen bitiren protokol hatası, yeniden bağlanmanın merhaba dediği adımın ta kendisinde ayrılma, daha yeni bir başlatma yuvasını devraldıktan sonra reddedilen önceki başlatma, `NetReturnFile` ile çökme sonrası dönüş (sunucuya hiç ulaşmayan bir dönüş dosyayı korur), adım ortasında kendi sinyaliyle ağaçtan çıkarılan oturum, oyuncu tablosu doğruluğu, oyun kurucu/tek oyunculu duraklatma eşgüdümü ve hata ayıklama verileri ile günlüğü (saniyelik oranlar, paket numaralarından kayıplar, toplamlar, JSON'a hazır değerler, 128 satırlık günlük) |
| `net_enet_checks.gd` | `127.0.0.1` üzerinde gerçek `ENetTransport`: katılımlar, redler, ağ kopyaları (network replicas), 40 hareketli nesne, taşıyıcı/yolcu sürüşü, sahip ve gözlemci eşlemesi, adım başına girdi akışları, sıralı komutlar ve DTLS şifrelemesi (doğrulama, doğrulanmış/güvensiz istemciler, 1200 bayt azami yük, uyumsuzluk reddi, çökme dönüşü) |
| `net_world_checks.gd` | Sunucu `NetWorld`: katalog doğrulaması ve şema özeti, ağaç öncesi dönüşüm/parametreler, toplu doğurmalar, iç içe kaldırmalar, sahipler/dönemler, yeniden girişli bildirimler, elle serbest bırakmalar, uzay yaşam döngüsü, görünürlük ve `NetOperation` tamamlanma/iptali |
| `net_world_random_checks.gd` | Katılımları/kayıpları, rastgele değişiklikleri, elle düğüm silmelerini ve sunucu yeniden başlatmalarını sınayan, ağaç/kayıt defteri eşitliğini ve katı doğurma/kaldırma bildirim sırasını doğrulayan 50 tohumlu 240 adımlı bulanık test senaryosu |
| `net_stream_checks.gd` | Tüm özellik türleri, nicemleme, açı/periyot sarma, bozulma reddi, RTT/görüntü adımı, güvenilir farklar, kısa ömürlü nesneler, yok olan nesnelerden hiçbir şey tutmayan oyuncu görüşleri, ağ kopyaları, ara değerleme/ışınlanma oturtması, sahne dosyası fark eşzamanlaması, sahip devirleri, ilgi bütçeleri, taşıyıcılar, özel kodekler, kahraman sahiplenme ve kimlik özetleri |
| `net_stream_random_checks.gd` | Gecikme, seğirme, kayıp, yineleme, kesintiler, istemci çökmeleri/yeniden bağlanmaları, sıkı bant genişliği bütçeleri ve hızlı istemci saatleri altında ağ kopyası eşitliğini, kimlik özetlerini, komut teslimini ve istemci öngörüsünü doğrulayan 50 tohumlu 600 adımlı 4 istemcili bulanık test senaryosu |
| `net_command_checks.gd` | Paylaşılan komut tablosu doğrulaması, kayıplı bağlantılarda sıralı yürütme, eski dönem/sahiplik/taşma redleri, ağ yakalaması ve hızlı saat girdi kısma |
| `net_character_checks.gd` | Yalıtılmış sunucu/istemci dünyalarında `adapter_ground_character_to_network`: NPC devriye eşlemesi (adımlar, zıplamalar, inişler, durumlar), oyuncu hareketi + dayanıklılık eşlemesi, girdi duraklamaları/zaman aşımları, bozuk girdi kareleri, patlama sınırları ve kahraman sahiplenme/park etme |
| `net_prediction_checks.gd` | Süreç içi geri döngü ağı (in-process loopback) ve gerçek ENet üzerinde istemci tarafı kahraman öngörüsü: seğirme/kayıp altında sıfır düzeltmeli koşular, görsel yumuşatmalı yalnızca sunucu engel düzeltmesi, düzeltme ortası yönlendirme/zıplama/süzülme yükselişi yeniden oynatmaları, hareketli asansörler, paket kesintileri, sessiz ışınlanmalar ve duran kahraman devri |
| `net_choice_checks.gd` | Eşlenen oyuncu tercihleri (`jump_height`, görünüm, süzülme gibi): sunucu doğrulaması, geri alma yeniden oynatmalı kural redleri, düzeltme ortası anahtarlar, yalnızca sahip alanları, sahiplenilen kahraman varsayılanları ve paylaşılan kaynak yalıtımı |
| `net_levels_checks.gd` | `adapter_levels_to_network`: `LevelSet` uzayları, paylaşılan yüklemeler, boş yer bulmalı çok oyunculu portal yolculuğu, duraklatmadan bekletilen istemci `LevelHost` geçişleri, zaman aşımı/uyumsuzluk kopmaları ve `NetConnectionOverlay` girdi geçişi |
| `net_travel_checks.gd` | `DemoTravelPolicy` tekil ve grup portal yolculuğu, geçersiz portal redleri, yalnızca o oyuncunun oyununa giden `STAYS_ON_LEVEL` (ret, seviye içi yolculuk, yüklenemeyen bir seviye), `uid://` yolları, boş seviye temizliği, ENet gidiş-dönüş yolculuğu ve `DemoLostBadges` bağlantı kesildi rozetleri |
| `net_travel_random_checks.gd` | Ağaç/kayıt defteri eşitliğini, yolculuklar boyunca yalnızca sahip öğelerinin korunmasını ve oturmuş seviye/ağ kopyası yakınsamasını doğrulayan 30 tohumlu kötü ağ yolculuk bulanık test senaryosu |
| `net_overlay_checks.gd` | `NetConnectionOverlay` durumları (bağlanıyor, bağlı, RTT yedekli kopma geri sayımı, bitiş nedenleri), duraklatılmışken **Ayrıl** düğmesi tıklamaları (Space (Boşluk)/Enter yok sayılır) ve **Tamam** yeniden başlatması |
| `net_demo_objects_checks.gd` | `DemoNetGame` ve `DemoUsePolicy`: sürüm denetimi, sunucu doğrulamalı kol/mangal eşzamanlaması (yakın kullanım ve istemciden uzaktan tıklayarak etkileşim), devriye ağ kopyası engelleyene bakma (`look_offset`) eşzamanlaması, döngüsel yelkenli ağ kopyası ve kahraman görünümü/seçimi eşlemesi |
| `net_demo_checks.gd` | ENet ve bellek aktarımı üzerinden uçtan uca `DemoNetServer`, `DemoNetClient`, `DemoNetLauncher`, `DemoNetHost`, `DemoNetTls` ve `DemoBoot`: iki oyunculu katılım/ışık sütunları, Tab izleme (`CameraArm.fade_target`, `CharacterMonitor.character` ve `DemoLostBadges` saydamlaşmasını eşzamanlar; reddedilen bir platform kahramanı geri getirse bile izlerken kontroller kapalı kalır; izlenen oyuncu bu oyunun hâlâ yüklediği seviyeye geçince kamera geri döner), kol/portal yolculuğu (kahraman önce çözülür, sunucunun reddettiği yolculuk onu geri getirir), kopma/yeniden bağlanma katmanı, isteğe bağlı DTLS ilk çalıştırma istemi/hata kurtarma/şifreli katılım, tek oyunculu oyun kurucu duraklatması, F3 ağ hata ayıklama paneli ve ağsız başlatma yedeği |

## Testler nasıl davranır

- Testler varsayılanlarla çalışır ve hiçbir zaman `user://settings.cfg` dosyasının üzerine yazmaz. Ayar testleri kendi
  dosyalarını `.godot/` içine yazar; hareket kaynağı geçiş denetiminin `drive-old-hero.tscn` dosyası gibi oluşturulan
  deneme dosyaları ise `.godot/check-fixtures/` altında geçerli sürecin dizinine gider.
- Devriye gezen NPC'ler ilgisiz rotalara karışmasın diye `patrol_checks.gd` dışındaki tüm paketlerde duraklatılmış
  kalır.
- Koşma, dönme, zıplama ve engellerden kaçınma testleri için boş alan gerekir. `_strip()` ilk çağrıldığında
  `check_suite.gd` bölümden uzakta, kendi gezinme ağına sahip düz bir zemin oluşturur. Böylece bölümdeki nesnelerin
  yerleşimi ölçümleri etkilemez. Bu alanda bölüme ait bir nesne varsa test başarısız olur ve nesnenin yolunu
  bildirir. Test paketi tamamlandığında betik zemini kaldırır.
- Her denetim kendi değişikliklerini temizler ve `Engine.time_scale = 1.0` değerini sıfırlar; hem tam çalıştırmalarda
  hem de tek başına geçer.
- Bir `OS.add_logger()` kancası, `expect_error()` / `take_expected_errors()` ile açıkça çevrelenmediği sürece tüm
  beklenmedik motor/betik hatalarını ve uyarılarını test başarısızlığı sayar.
- Bir doğrulama başarısız olduğunda paket, denetim başına bir kez, ağaçtaki her ağ oturumunun hata ayıklama verilerini
  (`NetSession.get_debug_facts()`, JSON olarak) ve protokol günlüğünü (`get_debug_log()`) yazdırır; rastgele ağ
  paketleri bunları ilk sorunlarıyla birlikte yazdırır.
- `--fixed-fps` altında `_physics_process()`, Jolt iş kuyruğu uyarılarını önlemek için fizik adımı başına bir işçi
  havuzu görevini boşaltır (bkz. [Bilinen sorunlar: Testler](known-issues.md#testler)).
- 600 sn'lik gerçek saat gözcüsü, hızlandırılmış `--fixed-fps` oyun süresinden yanlış pozitif üretmeden takılan
  paketleri başarısız kılar.
- Çıkmadan önce çalıştırıcı ana sahneyi serbest bırakır ve ses sunucusu gerçek zamanlı yürütümleri sızdırılmış
  `AudioStreamPlayback` nesneleri bildirmeden bıraksın diye 0,1 sn bekler.
- Penceresiz pencereler işletim sistemi imlecini taşıyamadığı veya `Input.mouse_mode` değiştiremediği için imleç gizleme
  denetimleri `PointClickMoveInput.is_cursor_hidden()` sorgular.
- Sınırlar mümkün olduğunca bileşenlerin ayarlarından hesaplanır; böylece `LocomotionSettings` ayarlamak tek başına
  testleri bozmaz.

## Editörde denetimler

Editör `@tool` davranışı penceresiz çalışamaz; bunun yerine Godot içinde test edin:

1. Editörde `tests/editor_tool_checks.tscn` sahnesini açın.
2. **Scene** (Sahne) panelinde sahne kökünü seçin ve **Inspector** (Denetleyici) panelinde **Run Checks** düğmesine
   tıklayın.
3. **Inspector** (Denetleyici) panelindeki **Status** ve **Results** alanlarını (ikisi de sahneye kaydedilmez),
   **Output** (Çıktı) panelindeki özet satırını veya `.godot/editor_tool_checks/results.json` dosyasını inceleyin.

Bu denetimler canlı yapılandırma uyarısı güncellemelerini, `OrbitCameraRig`, `StaticProp`, `PatrolActor` ve
`LevelPortal` için tahribatsız önizlemeleri, miras alınmış dekor nesnesi güncellemelerini, editör içinde proje **Input
Map** (Girdi Haritası) doğrulamasını ve `@tool` olmayan `CameraArm` alt sınıf önizlemelerini doğrular. Tüm geçici
sahneler `.godot/editor_tool_checks/` içinde yaşar (her çalıştırmada temizlenir).

## Denetim yazma

Mevcut bir pakete `_check_…` yöntemi ekleyip `_checks()` içine kaydedin veya `check_suite.gd` sınıfını genişleten yeni
bir `tests/<topic>_checks.gd` dosyası ekleyip `tests/run_checks.gd` içindeki `SUITES` (isteğe bağlı eklentiler için
`OPTIONAL_SUITES`) listesine kaydedin. `check_suite.gd` içindeki paylaşılan yardımcılar:

| Yardımcı | Amaç |
|---|---|
| `_teleport(position)` | Kahramanı ışınlar, hareketi durdurur ve birkaç fizik adımı boyunca oturtur |
| `_run_until_arrived(target, max_time)` | `move_to(target)` komutu verir ve süreyi, hızları, mesafeyi ve takılma adımlarını kaydeder |
| `_check_route(title, from, to, max_time)` | Takılmadan zamanında varışı ve ulaşılabilir hedeflerde tam zemin yüksekliğini doğrular |
| `_ticks(count)`, `_frames(count)`, `_wait_until(condition, max_ticks)` | Belirlenimci fizik/kare bekleme |
| `_send_key()`, `_send_button()`, `_send_motion()` | Gerçek Godot girdi olayları enjekte eder |
| `_expect(condition, what)` | Tek bir geçme/kalma doğrulamasını kaydeder ve yazdırır |
| `_error_count()` | Mevcut beklenmedik motor/betik hatası ve uyarısı sayısı |
| `_tree.call(&"expect_error", substring)`, `_tree.call(&"take_expected_errors")` | Beklenen hata günlüklerini beyaz listeye almak ve doğrulamak için çalıştırıcı yöntemleri |
| `_tree.call(&"get_errors_since", count)` | `count` sonrasında günlüğe yazılan beklenmedik hata iletilerini döndüren çalıştırıcı yöntemi |
| `_find_non_finite(found)` | Ana sahnedeki 3B düğümleri `INF`/`NAN` dönüşümleri için tarar |
| `_same_values(a, b)` | İki dizinin sırayla aynı değerleri tutup tutmadığı; diziler arasındaki `==` işlecinden farklı olarak bir `NAN` hiçbir zaman bir `NAN` ile eşleşmez |
| `_median()`, `_min()`, `_max()`, `_first_time_at_most()` | Örneklenen ölçütler üzerinde özet istatistikler |

Test betikleri içinde `Settings` otomatik yüklemesine bağımlı sınıflara asla durağan tür olarak başvurmayın — testler
otomatik yükleme küreselleri oluşmadan önce derlenir. Bunun yerine düğümü `_tree.root.get_node(^"Settings")` ile alıp
türsüz erişim kullanın.

---

*Bu sayfa Iso & Orbit 2.0.0 sürümüne karşılık gelir.*
