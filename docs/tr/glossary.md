<!-- translation of docs/en/glossary.md @ bcb22f4629d4 -->
# Sözlük

[← Belge dizini](index.md)

> Bu, [İngilizce orijinalin](../en/glossary.md) çevirisidir; fark varsa İngilizce sürüm doğrudur.

Bu belgeler ve kod tabanı boyunca kullanılan terimler. Fare tuşları metin boyunca **Sol fare tuşu (Sol tuş)** ve
**Sağ fare tuşu (Sağ tuş)** kısaltmalarıyla belirtilir.

| Terim | Anlam |
|---|---|
| **Ağ kopyası (network replica)** | Yerel fizik yerine harici anlık görüntülerle (`show_state()`) sürülen `GroundCharacter.SimulationMode.REPLICA` modundaki karakter; örneğin istemcideki uzak bir oyuncu veya sunucuda simüle edilen bir NPC. Simüle edilen bir karakterle aynı sunum sinyallerini ve sorgularını bildirir |
| **Ajan yarıçapı** | Fırınlanmış navigasyon örgüsünün engellerin etrafında bıraktığı yatay pay: yolların köşelerden uzak kalması için 0,5 m (karakterin 0,35 m'lik çarpışma kapsülünden daha geniş) |
| **Bağdaştırıcı** | Bir eklentinin çıktısını diğerinin girdisine dönüştürerek iki bağımsız eklentiyi birbirine bağlayan `adapter_<one>_to_<other>` adlı eklenti; böylece hiçbiri diğerine bağımlı olmaz. Örneğin `adapter_click_to_move_to_ground_character`, bir `NavigationMover` düğümünün bir `GroundCharacter` gövdesini sürmesini sağlar |
| **Bakış yönü** | Karakter modelinin baktığı yön; yana adım atarken veya geri yürürken hareket yönünden bağımsızdır (`NavigationMover.get_facing()`) |
| **Basamak yüksekliği** | Zıplamadan veya yerden kesilmeden çıkılıp inilebilen en yüksek basamak boyu: 0,3 m (`GroundCharacter.max_step_height`) |
| **Basılı tutma** | `hold_delay` süresinden daha uzun basılı tutulan Sol tuş basışı; karakterin imleci (veya Sağ tuşla birlikteyken kamera bakış yönünü) takip etmesini sağlar |
| **Basılı tutma gecikmesi** | Sol tuşla tıklamayı Sol tuşu basılı tutmadan ayıran eşik: 0,2 sn (`PointClickMoveInput.hold_delay`) |
| **Başlangıç seviyesi** | `LevelHost` altına yerleştirilen ve `initial_level` içinde belirtilen ilk seviye: `shared/world/levels/world/world.tscn` (demoda Yeşil Vadi olarak adlandırılır) |
| **Boyutlar** | `StaticProp.dimensions`: katı dekor nesnesinin yerel eksenleri boyunca metre cinsinden boyutu; örgü ve çarpışmayı birlikte yeniden boyutlandırır. Bir eksende `0` bırakmak alt parçaların özgün boyutunu korur |
| **Dayanıklılık** | Hızlı koşu (sprint) kaynağı (`Stamina`): hızlı koşarken azalır ve `recovery_delay` ardından yenilenir |
| **Dekor nesnesi** | Kökü `StaticProp` olan katı seviye nesnesi: kökünden taşınır ve `dimensions` üzerinden tek parça hâlinde yeniden boyutlandırılır |
| **Devriye** | Bir `Path3D` rotasını izleyen, turlar arasında bekleyen ve yolu kesildiğinde duran özerk karakter (`PatrolController`) |
| **Dikey kamera açısı (pitch)** | Kameranın dikey bakış açısı. Kodda negatif radyan olarak saklanır (aşağı bakış) ve demo ayarlar penceresinde pozitif "Aşağı eğim" derecesi olarak gösterilir |
| **Doğrudan yönlendirme** | Yol bulma olmadan doğrudan bir yönde hareket etme (`NavigationMover.steer()`); Sol tuşu basılı tutarken varsayılan olarak kullanılır |
| **Doğuş noktası** | `SpawnPoint`: seviyedeki adlandırılmış varış işaretçisi; her seviye bir `default` doğuş noktası sunar |
| **Dönüş modu** | Sağ tuş + WASD tuş modu (`KeysMode.TURN`): karakter hareket ettiği yöne doğru döner |
| **Düşüş ayarları** | `FallSettings`: bir zıplamanın tepe noktasından sonra veya bir kenardan inerken uygulanan aşağı yönlü yerçekimi ölçeği, en yüksek düşüş hızı ve frenleme süresi. Zıplama yükselmesini etkilemez |
| **Editör önizlemesi** | Çalışma zamanı kurulumunun doğrudan Godot editöründe görselleştirilmesi: kamera başlangıç görünümü, devriye modeli ve adı, portal tabelası başlığı ve `StaticProp` boyutu. Önizlemeler hiçbir zaman `.tscn` dosyalarına kaydedilmez |
| **Eylem istemi** | `ActionPrompt`: kahramanın yanında durduğu kullanılabilir alan veya nesne için (örneğin bir platformda "Işınlan: …" veya kolun yanında "Kolu çek") ekranın altında görünen tuş ipucu ve çevrilmiş etiket; birkaçı örtüştüğünde önce en yüksek öncelikli, sonra en yakın olanı. E (`interact`) tuşuna basmak veya isteme tıklamak yalnızca o eylemi onaylar; oradan çıkınca sıradaki gösterilir |
| **Fizik adımı (physics tick)** | Bir fizik hesaplama adımı (`_physics_process`); varsayılan olarak saniyede 60 adım (`physics/common/physics_ticks_per_second`) |
| **Fizik enterpolasyonu** | Fizik gövdelerinin ekran kare hızında fizik adımları arasında akıcı biçimde işlenmesi (`physics/common/physics_interpolation`) |
| **Gidiş yönü** | Yatay ilerleme yönü (`NavigationMover.get_heading()`) |
| **Görünüm** | Bkz. **Kahraman görünümü** |
| **Hareket kaynağı** | `CharacterDrive` (`GroundCharacter.drive`, İngilizce drive): her fizik adımında yatay hız ve bakış yönü sağlayan bileşen. `NavigationMoverDrive`, `NavigationMover` düğümünü saran yerleşik hareket kaynağıdır |
| **Hareket yönlendiricisi** | `NavigationMover`: gövdeyi kendisi hareket ettirmeden komutları (`move_to`, `steer`, `stop`, `halt`, `face`) her fizik adımında yatay hıza dönüştürür |
| **Hedefi koruma** | Sol tuş basılıyken kamera döndüğünde gizli imlecin dünyayla birlikte hareket ederek aynı zemin noktası üzerinde kalması (`keep_aim_on_camera_turn`) |
| **Hızlı koşu** | `Stamina` harcayarak Shift basılı tutulurken veya aç/kapa modunda daha hızlı koşma (varsayılan ×1,5) |
| **Isınma** | Gölgelendiricilerin derlenmesi ve fiziğin oturması için seviye yüklendikten sonra `LoadingScreen` arkasında işlenen ek kareler (`LevelHost.warmup_frames`, varsayılan 3) |
| **Işınlanma** | Hareket bulanıklığı, ivme sıçraması veya kamera sürüklenmesi olmadan anında yer değiştirme (`GroundCharacter.teleport()`, `PlayableHero.teleport()`) |
| **İşaretçi** | `ClickMarker`: tıklanan hedefte zeminde görünen, isteğe bağlı olarak yüzey normaline hizalanan halka |
| **Kabuk** | `LevelHost`, `PlayableHero`, `UiRoot` ve `LoadingScreen` düğümlerini tutan kalıcı üst düzey oyun sahnesi (`gdscript/main.tscn` ve `main.gd`) |
| **Kahraman görünümü** | `CharacterAppearance` aracılığıyla 1 tabanlı dizinle değiştirilen on seçilebilir oyuncu karakter modelinden biri |
| **Karakter durumu** | Üst düzey hareket durumu (`GroundCharacter.State`): `IDLE`, `RUNNING`, `SPRINTING`, `JUMPING` veya `FALLING` (`get_state()` ile okunur, `state_changed` ile bildirilir) |
| **Karışım** | `GroundCharacter.get_locomotion_blend()`: 1B animasyon harmanlaması için normalleştirilmiş hız — `0` duruyor, `1` koşuyor, `2` hızlı koşuyor |
| **Kenar koruması** | `LedgeGuard`: `max_drop` değerinden (varsayılan 0,5 m) derin düşüşlerde karakteri durdurur veya açılı hareketi kenar boyunca kaydırır |
| **Kenardan ayrıldıktan sonraki zıplama payı (coyote time)** | Bir kenardan yürüyerek ayrıldıktan sonra `jump()` çağrısının hâlâ geçerli olduğu süre penceresi (varsayılan 0,1 sn) |
| **Keskin dönüş** | `OrbitCameraRig.sharp_turn_speed` değerinden (varsayılan 360°/sn) hızlı yön değişikliği, örneğin tersine dönme: otomatik kamera takibi ara açıları yok sayar ve yeni yönde devam eder |
| **Kol** | `CameraArm`: `OrbitCameraRig` alt düğümüdür; `Camera3D` düğümünü yerel +Z boyunca yerleştirir, yakındaki geometriden kaçınmak için kısalır ve isteğe bağlı olarak yakın mesafede hedefi saydamlaştırır |
| **Komut** | Oyuncu girdisi, yapay zekâ veya bir betik tarafından karaktere gönderilen ayrık niyet: `jump()` ile etkin hareket kaynağının komutları (`move_to`, `steer`, `stop`, `halt`, `face`). Bir ad ve en fazla iki vektörle `GroundCharacter.command_given` üzerinden yayılır, `apply_command()` ile yeniden oynatılır |
| **Koşarken etrafa bakma** | Sol tuşu basılı tutarak imlece doğru yönlendirirken Sağ tuşa basma: karakter rotasını korurken Sağ tuş kamerayı döndürür (`look_around_while_held`). Önce Sağ tuşa basmak (veya her iki tuşa `hold_delay` içinde basmak) bunun yerine kamera bakış yönünde yönlendirir |
| **Navigasyon örgüsü** | Fizik katmanı 1'deki seviye çarpıştırıcılarından (ve yapılandırıldığında katman 4 sınırlarından) fırınlanan ve her seviye sahnesinde saklanan yürünebilir `NavigationMesh` |
| **Olduğu yerde dönüş** | Hız `LocomotionSettings.pivot_speed` altındayken (varsayılan 1 m/sn) durgun durumdan anında yön değiştirme |
| **Oynanabilir kahraman** | `PlayableHero` (`gdscript/player/playable_hero.tscn`): `Character`, girdi düğümleri, `OrbitCameraRig`, `CameraArm`, `Camera3D`, `ClickMarker` ve `NavigationPathView` bileşenlerini birleştiren tam oyuncu kontrollü kahraman prefabrik sahnesi |
| **Portal** | `LevelPortal`: başka bir seviyeye götüren alan; demodaki ışınlanma platformları portaldır |
| **Rota** | Seviyede `PatrolController` tarafından izlenen `Path3D` eğrisi |
| **Sağ tuş** | Sağ fare tuşu |
| **Seviye kümesi** | `LevelSet`: oyuncular farklı seviyelerde bulunduğunda bir ağ sunucusu tarafından kullanılan, her biri kendi `SubViewport` 3B dünyasında eşzamanlı yüklenmiş birden çok seviye |
| **Seviye sunucusu** | `LevelHost`: oynanabilir kahraman ve arayüz seviye dışında kalırken etkin seviyeyi yöneten ve yükleme ekranı arkasında seviyeleri değiştiren düğüm |
| **Sınırlar** | Fizik katmanı 4 (`bounds`): görünmez seviye sınır duvarları. Karakterler bunlarla çarpışır; Sol tuşla tıklama ışınları ve `CameraArm` ise içinden geçer |
| **Siluet** | Engeller karakteri gizlediğinde çizilen düz gölgeli dış hat (`OccludedSilhouette`) |
| **Simülasyon modu** | Fizik adımını kimin ilerleteceğini seçen `GroundCharacter.SimulationMode`: karakterin kendisi (`AUTOMATIC`), `simulate()` aracılığıyla dış bir çağırıcı (`MANUAL`) veya bir ağ kopyası için anlık görüntü yürütümü (`REPLICA`) |
| **Sol tuş** | Sol fare tuşu |
| **Süzülme** | Görsel havada asılı kalma modu (`CharacterHover`): çarpışma gövdesi normal yürürken modeli yerden kaldırır ve basamaklar üzerinden süzülür. Varsayılan olarak ayak seslerini bastırır ve daha yavaş düşüş ayarları uygular |
| **Takip** | Hedef koşarken otomatik kamera hizalaması (`follow_movement`, `follow_pitch`, `follow_zoom`), her biri kendi yumuşak yayı üzerindedir. Elle Sağ tuş dönüşünden sonra hedef durana veya yeni bir hareket komutu başlayana kadar bekleyebilir (`follow_wait_after_rotate`) |
| **Tıklama** | `hold_delay` dolmadan bırakılan Sol tuş basışı. Karakter, basış anında örneklenen zemin noktasına bir navigasyon yolu boyunca koşar |
| **Tükenmiş** | `Stamina` `0` değerine ulaştıktan sonraki durum: dayanıklılık `recover_ratio` oranına (varsayılan %30) dönene kadar hızlı koşu engellenir |
| **Yakınlaştırma** | Kamera kolu uzunluğunu ve taban dikey açısını birlikte kontrol eden, `0` (en yakın) ile `1` (en uzak) arasında normalleştirilmiş değer |
| **Yaklaşma** | Hedefi kapatan engellerin önüne kamerayı çeken isteğe bağlı `CameraArm` modu (`pull_in_on_occlusion`) |
| **Yalnızca kamera gövdesi** | Katman 3 (`camera`) üzerindeki fizik gövdesi: Sol tuşla tıklamaları, navigasyon örgüsü fırınlamasını veya karakter hareketini etkilemeden `CameraArm` düğümünü durdurur |
| **Yana adım** | Sağ tuş + WASD tuş modu (`KeysMode.SIDESTEP`): karakter yana veya geri hareket ederken kameranın ileri yönüne bakmayı sürdürür |
| **Yapılandırma uyarısı** | Kurulum eksik veya geçersiz olduğunda (eksik düğüm başvurusu, yanlış üst düğüm veya eksik **Input Map** (Girdi Haritası) eylemi gibi) **Scene** (Sahne) panelinde düğümün yanında gösterilen uyarı simgesi. Bileşenler otomatik olarak yeniden denetler ve düzeltilince uyarıyı kaldırır |
| **Yatay kamera açısı (yaw)** | Kameranın dikey dünya ekseni (+Y) etrafındaki yatay dönüşü |
| **Yeniden oynatma** | Geri yüklenen bir `CharacterState` anlık görüntüsünden kayıtlı komutları sinyaller ertelenmiş hâlde tek bir fizik adımında yeniden çalıştırma (`restore_state()`, `set_replaying()`, `notify_replayed()`) |
| **Yer** | `PointOfInterest`: oyuncu ilk kez girdiğinde keşif bildirimi ("Keşfedildi: …") gösteren tetikleme alanı |
| **Yolcu** | Bir `LevelPortal` tetiklemesine izin verilen gövde: `traveller_group` grubundaki herhangi bir düğüm (varsayılan `player`, `LevelPortal.is_traveller()` ile denetlenir) |
| **Yükleme ekranı** | `LoadingScreen`: seviye geçişleri sırasında gösterilen tam ekran katman; bulanıklaştırılmış son kareyi, hedef başlığını, ilerleme çubuğunu ve kontrol ipuçlarını gösterir |
| **Yürüyüş döngüsü** | Zamandan ziyade kat edilen zemin mesafesiyle ilerleyen, `[0, 1)` aralığına normalleştirilmiş iki adımlı yürüme/koşma döngüsü (`GroundCharacter.get_gait_cycle()`) |
| **Zemin yüzeyi** | `GroundSurface`: `GroundCharacter.get_ground_surface()` tarafından döndürülen, üzerinde durulabilir zemin temas bilgisi; dünya koordinatında `position`, `height`, `normal`, `collider` ve `get_slope_angle()` taşır |
| **Zıplama arabelleği** | İnişten önce yapılan bir `jump()` basışının sıraya alınıp yere temas anında ateşlendiği süre penceresi (varsayılan 0,12 sn) |
| **Altyazılar** | Ekranın altında konuşmacı adıyla birlikte gösterilen süreli karakter konuşması (`SubtitleDisplay`) |

---

*Bu sayfa Iso & Orbit 2.0.1 sürümüne karşılık gelir.*
