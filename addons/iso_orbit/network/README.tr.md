<!-- translation of addons/iso_orbit/network/README.md @ 07c093217320 -->
# Ağ Oyunu

[← Belge dizini (demo deposu)](../../../docs/tr/index.md)

> Bu, [İngilizce orijinalin](README.md) çevirisidir; fark varsa İngilizce sürüm doğrudur.

Godot için sunucu yetkili çok oyunculu oyun. Sunucu oyuncuları her an kabul eder; bağlantısı kopan bir oyuncunun
aynı veya yeni bir bağlantı üzerinden — bir istemci çökmesinden sonra bile — aynı yuvaya dönmek için yapılandırılabilir
bir bekleme süresi (varsayılan 60 sn) vardır; ayrılan veya süresi dolan oyuncular oturumun geri kalanını hiç aksatmaz.

Aktarım katmanı, ENet (UDP) veya otomatik testler ve yerel ev sahibi istemcisi için bir süreç içi geri döngü ağı
(in-process loopback) üzerinde çalışır. Sunucuda `session.world`, tüm ağ nesnelerinin (türler, uzaylar/seviyeler,
sahiplik ve yaşam döngüleri) sahibidir. Her istemci görüş alanındaki nesnelerin paket titreşimine rağmen yumuşak hareket
için sunucunun hafifçe gerisinde çizilen ağ kopyalarını (network replica) alır, oyuncusunu seviyeler arasında izler,
yönetilen nesneler için adım başına girdi kareleri akıtır ve sunucuda her biri bir kez yürütülen güvenilir komutlar
gönderir.

Iso & Orbit'in bir parçasıdır. Godot 4.7.2 ve 4.8 ile test edilmiştir. MIT lisansı (bkz. `LICENSE`).

## İçerik

| Dosya | Sınıf | Sorumluluk |
|---|---|---|
| `session/net_session.gd` | `NetSession` (`Node`) | Oturum uç noktası: sunucu (`start_server()`, `open()`, `stop()`) veya istemci (`start_client()`, `start_return()`, `leave()`); katılma, bağlantı kaybı, yeniden bağlanma, sabit adım aşamaları, duraklatma sahipliği (`request_pause()`), komutlar (`register_command()`, `send_command()`) ve oyuncu seçimi doğrulaması (`choice_rule`) |
| `session/player_slot.gd` | `PlayerSlot` (`RefCounted`) | Sunucu tarafı oyuncu kaydı: yuva kimliği, benzersiz ad, yerel bayrağı, durum (`ACTIVE`, `LOST`, `LEFT`), ayrılma nedeni ve dönem |
| `session/net_session_settings.gd` | `NetSessionSettings` (`Resource`) | Oyuncu üst sınırı, bağlantı/dönüş zaman aşımları, bütçeler, ara değerleme gecikmesi ve girdi kuyruğu ayarı |
| `session/net_return_file.gd` | `NetReturnFile` (`RefCounted`) | Çökme sonrası aynı yuvaya dönmeyi sağlayan kalıcı oturum belirteci |
| `session/net_packets.gd`, `session/net_stream.gd` | `NetPackets`, `NetStream` (`RefCounted`) | Sınır denetimli paket serileştirme, bağlantı kopma kodları, sıra numaraları ve onaylar |
| `session/net_clock.gd` | `NetClock` (`RefCounted`) | Gidiş-dönüş süresi tahmini, tahmini sunucu adımı ve ağ kopyası ara değerlemesi için istemci görüntü adımı |
| `transport/net_transport.gd`, `transport/net_host.gd`, `transport/net_host_event.gd` | `NetTransport`, `NetHost`, `NetHostEvent` | Aktarım soyutlaması: konaklar, eşler, 1200 bayta kadar güvenilmez paketler ve kodlu bağlantı kopmaları |
| `transport/enet_transport.gd`, `transport/enet_host.gd` | `ENetTransport`, `ENetHost` | Godot'nun `ENetConnection` sınıfına dayanan, aralık kodlayıcı sıkıştırması (`compression`, varsayılan olarak açık) ve isteğe bağlı DTLS şifrelemesi (`tls_options`, `tls_hostname`) sunan UDP aktarımı |
| `transport/loopback_network.gd`, `transport/loopback_transport.gd`, `transport/loopback_host.gd` | `LoopbackNetwork`, `LoopbackTransport`, `LoopbackHost` | ENet benzeri el sıkışma, gecikme, titreşim, paket kaybı/çoğaltma, kayıp patlamaları, tek yönlü/çift yönlü kesintiler ve tohumla tekrarlanabilir adres değişiklikleri içeren belirlenimci süreç içi ağ |
| `world/net_world.gd` | `NetWorld` (`Node`) | Yetkili nesne kayıt defteri (`session.world`): kimlikler, sahipler, uzaylar, dönemler, ertelenmiş sunucu istekleri (`spawn()`, `despawn()`, `set_owner_slot()`, `set_controlled()`, `set_carrier()`, `move_to_space()`, `add_space()`, `remove_space()`, `mark_teleported()`, `mark_dirty()`, `emit_event()`, `emit_space_event()`), yaşam döngüsü sinyalleri; istemci ağ kopyaları, seviye takibi (`describe_space()`, `release_space()`) ve kahraman benimseme (`adopt()`, `release()`) |
| `world/net_space.gd` | `NetSpace` (`RefCounted`) | Kayıtlı seviye veya küresel uzay: seviye nesne kimlikleri, sahne nesne listesi özeti ve etkinleştirme durumu |
| `world/net_kinds.gd`, `world/net_kind.gd` | `NetKinds`, `NetKind` (`Resource`) | Çalışma zamanında doğurulabilir nesne türleri kataloğu (sahne artı `NetSchema`) |
| `world/net_schema_registry.gd` | `NetSchemaRegistry` (`Resource`) | Önceden yerleştirilmiş seviye nesnelerini sahne veya betiğe göre `NetSchema` girdilerine eşler |
| `world/net_operation.gd` | `NetOperation` (`RefCounted`) | Bir oyuncuya ve nesneye bağlı, ikisinden biri kaybolursa veya dönem değiştirirse otomatik iptal olan çok adımlı sunucu işlemi |
| `replication/net_schema.gd`, `replication/net_property.gd` | `NetSchema`, `NetProperty` (`Resource`) | Eşlenen özellik listesi, ara değerleme kipleri, `server_only` düğümleri, görünürlük kuralları ve yaşam döngüsü geri çağrı adları |
| `replication/net_state_codec.gd` | `NetStateCodec` (`Resource`) | Karmaşık nesneler (karakterler gibi) için özel ikili durum kodlayıcısı: okuma, kodlama, çözme, harmanlama, uygulama ve eş simülasyon denetimi |
| `prediction/net_input_source.gd` | `NetInputSource` (`Resource`) | İstemcide adım başına oyuncu girdisini kaydeder ve sunucuda yetkili nesneye besler |
| `prediction/net_predictor.gd` | `NetPredictor` (`RefCounted`) | `NetWorld` tarafından yönetilen istemci tarafı öngörü motoru: girdi/durum geçmişini tutar, sunucu durumlarıyla karşılaştırır, uyuşmazlıkta yeniden oynatır ve görsel düzeltmeleri kaydırır |
| `replication/net_codec.gd`, `replication/net_layout.gd`, `replication/net_reader.gd` | `NetCodec`, `NetLayout`, `NetReader` (`RefCounted`) | Sınır denetimli tel kodlaması, duyarlılık nicemlemesi, ara değerleme ve izleyici bazlı nesne düzenleri |
| `replication/net_server_stream.gd`, `replication/net_slot_view.gd` | `NetServerStream`, `NetSlotView` (`RefCounted`) | Sunucu eşleme akışı: oyuncu başına görünürlük, onay takibi ve yeniden iletim |
| `replication/net_client_stream.gd`, `replication/net_copy.gd` | `NetClientStream`, `NetCopy` (`RefCounted`) | İstemci eşleme akışı: ağ kopyası durum arabellekleri, olaylar ve görüntü adımında ara değerleme |
| `replication/net_entries.gd`, `replication/net_event.gd` | `NetEntries`, `NetEvent` (`RefCounted`) | Akış paketi girdileri ve tek seferlik nesne/uzay olayları |
| `ui/net_connection_overlay.tscn`, `ui/net_connection_overlay.gd` | `NetConnectionOverlay` (`CanvasLayer`) | Hazır bağlantı durumu katmanı: bağlanıyor başlığı, **Ayrıl** düğmeli bağlantı kaybı geri sayımı ve **Tamam** düğmeli ayrılma nedeni |

Bağımsızdır — başka eklenti gerektirmez.

## Kurulum

1. Bu klasörü `res://addons/iso_orbit/network/` konumuna kopyalayın.
2. Sunucuda (adanmış veya oyun kuran), sahne ağacınıza bir `NetSession` düğümü ekleyin ve başlatın:

   ```gdscript
   var transports: Array[NetTransport] = [ENetTransport.new(7000)]
   session.start_server(transports)
   ```

   `NetSession` fizik adımlarında (physics tick) çalıştığı için sahne ağacı içinde olmalıdır. Oyuncu karakterlerini
   doğurmak, bağlantı kopmalarını yönetmek ve ayrılan oyuncuları temizlemek için `slot_joined`, `slot_lost`,
   `slot_returned` ve `slot_left` sinyallerine bağlanın; `slots_changed` her geçişten sonra (ve istemcilerde oyuncu
   listesi her güncellendiğinde) tetiklenir. Çalışma zamanında başka bir aktarım eklemek için (örneğin yerel tek
   oyunculu bir oturumu yerel ağ istemcilerine açmak) `open(transport)`, sunucuyu kapatıp tüm bağlı istemcilere anında
   bildirmek için `stop()` çağırın.
3. Her istemcide bir `NetSession` düğümü ekleyin ve bağlanın:

   ```gdscript
   session.start_client(ENetTransport.new(), "192.168.1.20", 7000, "Wanderer")
   ```

   `ui/net_connection_overlay.tscn` sahnesini örneklendirin, `session` alanını atayın ve oturum bittiğinde menünüze
   dönün:

   ```gdscript
   overlay.session = session
   overlay.finished.connect(func(_reason: NetSession.CloseReason) -> void:
       get_tree().change_scene_to_file(MENU))
   ```

   Özel bağlantı arayüzü kuran oyunlar bunun yerine `state_changed` ve `closed(reason)` sinyallerine bağlanır:
   `CONNECTED` normal oyunu yürütür; `LOST` ve `RECONNECTING` kopan bir bağlantıyı `get_return_time_left()` ve `leave()`
   çağıran bir düğmeyle gösterir; `closed` istemci oturumunu sonlandırır.
4. Çökme sonrası kurtarmayı desteklemek için başlangıçta bir dönüş dosyasını denetleyin:

   ```gdscript
   var file := NetReturnFile.read(settings.return_file)
   if file != null and file.can_return():
       session.start_return(ENetTransport.new(), file)
   ```

Sunucu ve istemciler fizik adım hızı, `kinds`, `schemas` ve `game_hash` (oyun sürümü gibi eşleşmesi gereken diğer her
şeyi kapsayan sayısal bir değer) üzerinde anlaşmalıdır; uyuşmazlıklar `VERSION` koduyla reddedilir.

Demo deposunda `gdscript/network/` tüm yığını birbirine bağlar: `demo_net_game.gd` her iki rolü tek yerden
yapılandırır, `net_server.tscn` bir sunucu çalıştırır, `net_client.tscn` katman, kayıp oyuncu rozetleri ve çökme dönüşü
ile bir istemci çalıştırır ve `net_launcher.tscn` bunları başlatır.

## Katılma, bağlantı kaybı ve yeniden bağlanma

Bağlanan bir istemci sunucu yanıt verene kadar merhaba (hello) paketleri gönderir. Sunucu benzersiz bir görünen adla
yuva atar: yinelenen adlar 2'den başlayan en küçük kullanılmamış son eki alır (`"Wanderer 2"`), karşılaştırma
büyük/küçük harfe duyarsızdır, denetim karakterleri ile çift yönlü işaretler temizlenir ve adlar 24 karakterle
sınırlıdır. Dolu sunucular yeni gelenleri `FULL` ile reddederken dönen oyuncular ayrılmış yuvalarını geri alır.

Kabul edildikten sonra iki taraf her fizik adımında bir paket değiş tokuş eder. Oyuncu, her iki taraf diğerinin ilk
adım paketini alır almaz oyuna girer: sunucu istemcinin ilk paketinde `slot_joined` yayar ve istemci sunucunun ilk
paketinde `CONNECTED` durumuna geçer (o ana kadar yuva oyuncu tablosundan gizlidir). İlk girişim 4 sn içinde kabul
edilmezse istemci, 10 sn `connect_timeout` süresine kadar yeni bir girişim başlatır; tek başlatmadaki her girişim aynı
rastgele istemci belirtecini paylaşır, böylece sunucu yeniden denemeleri tanıyıp aynı yuvayı ve adı korur. İstemci
vazgeçerse (`CONNECT_FAILED`), sunucu son merhabasından 4 sn sonra onaylanmamış yuvayı sessizce atar.

Varsayılan ayarlarla:

| Olay | İstemci durumu | Sunucu ve diğer oyuncular |
|---|---|---|
| 2 sn boyunca sunucu paketi veya yeni onay gelmez (tek yönlü hatları algılar) | `LOST` (bağlantı kopmuş gösterilir) | — |
| 3 sn boyunca istemci paketi gelmez | — | Yuva `LOST` durumuna geçer (`slot_lost`); diğer oyuncular kesintisiz sürdürür |
| Özgün bağlantıda paketler geri döner | `CONNECTED` | Yuva `ACTIVE` durumuna döner (`slot_returned`, dönem artar) |
| Özgün bağlantı kayıptan sonra 3 sn sessiz kalır | `RECONNECTING`: yuva belirteciyle bir seferde bir yeni bağlantı dener (her biri 4 sn); istemci IP/port değişimleri desteklenir | Yuva yeni bağlantıya taşınır (`slot_returned`); eski bağlantı düşer |
| İki yönlü paket alışverişi olmadan 60 sn geçer (istemcide: sunucu paketi ya da yeni bir onay gelmeden) | `CLOSED` (`TIMEOUT`) | Yuva kaldırılır (`slot_left`, `TIMEOUT`) |
| İstemci okuyamadığı bir paket yüzünden kapanır | `CLOSED` (`PROTOCOL_ERROR`); dönüş dosyası silinir | Yuva hemen kaldırılır (`slot_left`, `PROTOCOL_ERROR`) |
| Oyuncu `leave()` çağırır | Anında `CLOSED` (`LEFT`) | Bağlantı kopmasında yuva kaldırılır (`slot_left`, `LEFT`); yeniden bağlanma sürerken yeni bağlantının merhabası ayrılan başlatmayı bildirir, böylece yuva sunucu henüz yanıt vermeden bile hemen kaldırılır |
| Sunucu `stop()` çağırır | Bağlantı kopmasında `CLOSED` (`SERVER_STOPPED`) | — |

Tüm süre sınırları duraklatılmamış fizik adımlarıyla sayılır; böylece tekil veya ev sahibi oturumunu duraklatmak hiç
zaman aşımı tetiklemez. Tek istisna, yabancıların eş havuzunu işgal edememesi için duraklatılmışken bile
`attempt_timeout` sonrasında düşürülen ve hiç merhaba göndermeyen bilinmeyen bağlantıdır. Normal bir çıkış dönüş
dosyasını siler; çökme dosyayı korur, böylece `return_window` içinde yeniden başlatmak `start_return()` ile aynı yuvaya
ve ada yeniden bağlanır (istemci dünya durumunu sıfırdan kurarak). Aynı makinedeki ikinci bir başlatma etkin dönüş
dosyasını görür ve yeni oyuncu olarak katılır; başka bir başlatmadan (rastgele istemci belirteciyle ayırt edilir) şu
anda etkin olan bir yuvaya dönüş `SLOT_BUSY` ile reddedilir. Başka bir başlatma yuvayı devraldıktan sonra önceki
başlatma, elinde tuttuğu dünyayla yeniden bağlanırsa (donan ve oyuncu onu yeniden başlattıktan sonra uyanan bir
oyun) o da `SLOT_BUSY` ile reddedilir: yuva artık daha yeni başlatmaya aittir. Sunucuya hiç ulaşmayan bir dönüş
(`CONNECT_FAILED`) dönüş dosyasını korur, böylece oyuncu `return_window` sürdükçe yeniden deneyebilir.

`get_return_time_left()` son ölçülen gidiş-dönüş süresini ayırır: sunucu, istemcinin göremediği, kendisine ulaşan son
paketten itibaren sayar; böylece istemcinin geri sayımı sunucunun kalan bekleme süresini hiç abartmaz (sunucu
vazgeçmeden o kadar önce `0` değerine ulaşır). İstemci, bağlantının iki yönde de çalıştığı son andan itibaren sayar:
sunucu istemciden yeni hiçbir şeyi onaylamazken gelmeye devam eden sunucu paketleri (tek yönlü hat) ek süre vermez.

## Duraklatma sahipliği

Çok oyunculuda sahne ağacı duraklatmasının sahibi `NetSession` düğümüdür. `SceneTree.paused` özelliğini doğrudan
değiştirmek yerine sunucu oturumunun `request_pause(source, on)` yöntemiyle duraklatma isteyin ve diğer eklentilerde
tek başına duraklatmayı kapatın (`LevelHost.pause_game = false` ve `UiRoot.pause_game = false`).

Sunucu, en az bir kaynak duraklatma istediğinde ve (başka bir süreçten) katılmış, bağlantısı kopmuş veya katılmakta olan
hiçbir uzak oyuncu olmadığında — yerel tekil oturum veya henüz kimsenin katılmadığı bir ev sahibi gibi — ağacı
duraklatır. Herhangi bir uzak oyuncu mevcut olduğunda duraklatma istekleri kuyrukta bekler ve tek bir oyuncu sunucuyu
dondurmasın diye dışarıdan yapılan herhangi bir duraklatma bir uyarıyla temizlenir. Son uzak oyuncu ayrıldığında
kuyruktaki duraklatma istekleri yeniden devreye girer. Uzak oyuncu yokken oturumun oluşturmadığı haricî duraklatmalara
dokunulmaz.

Serbest bırakılan istek kaynakları otomatik bırakılır. Ağaç yalnızca fizik adımları arasında duraklatılır ve devam
ettirilir (hiçbir zaman adım ortasında değil) ve sunucu durduğunda her zaman duraklatmadan çıkar. Uzak bir istemcide
`request_pause()` çağırmak bir şey yapmaz (ve hata ayıklama derlemelerinde uyarı yazar). Duraklatılmışken oturumlar
bağlantılar canlı kalsın diye ağ trafiğini işlemeyi ve yanıtlamayı sürdürür, ancak oturum adımları, RTT örneklemesi ve
uygulama/görüntü/girdi aşamaları askıya alınır.

## Bağlantı katmanı

`NetConnectionOverlay`, üst paneli olan 30. katmanda bir `CanvasLayer` düğümüdür. `session` atandığında şunları
gösterir:

| Oturum durumu | Katman görünümü |
|---|---|
| `CONNECTING` | "Sunucuya bağlanılıyor…" ve **Ayrıl** (hemen iptal eder); oyununuz kendi bağlanma ekranını gösteriyorsa `show_while_connecting` değerini `false` yapın |
| `CONNECTED` | Gizli |
| `LOST`, `RECONNECTING` | "Bağlantı kesildi", kalan tam saniye (`get_return_time_left()`) ve **Ayrıl** (hemen bağlantıyı keser) |
| `LEFT` veya sunucu `STOPPED` ile kapandı | Gizli; hemen `finished(reason)` yayar |
| Başka herhangi bir nedenle kapandı | Neden mesajı (örneğin `TIMEOUT` için "Oyuna geri dönülemedi", `FULL` için "Sunucu dolu") ve `finished(reason)` yayan **Tamam** |

`LOST`/`RECONNECTING` sırasında oynanış sürdüğü için katman **Ayrıl** düğmesini gösterirken klavye odağını almaz — oyun
sırasında basılan Space (Boşluk) veya Enter oyuncunun bağlantısını yanlışlıkla hiç kesmez. Oyuncu **Ayrıl** düğmesine
Sol tuşla tıklamalı (veya odağı açıkça oraya taşımalıdır); kapanıştaki **Tamam** düğmesi ise odağı hemen alır. Oyun
**Tamam** basılmadan önce oturumu yeniden başlatmadıkça `finished` kapanış başına bir kez tetiklenir ve işleyiciler
oturumu doğrudan `finished` içinden yeniden başlatabilir.

Oyun kodu bir istemci oturumunu kendi nedeniyle kapattığında, kapanış nedeninden bağımsız olarak katmanın o mesajı
gösterip **Tamam** beklemesi için öncesinde `set_close_message(text)` çağırın. Örneğin `adapter_levels_to_network` ile:

```gdscript
net_levels.following_failed.connect(func(_reason: StringName) -> void:
    overlay.set_close_message("The level could not be loaded"))
```

`NetConnectionOverlay` proje temasını (veya paneline atanan özel bir temayı) devralır. Tüm etiketler Godot'nun
yerelleştirme sistemiyle çevrilen dışa aktarılan özelliklerdir (demonun çeviri katalogları bunları içerir). Katman ağaç
duraklatılmışken çalışmayı sürdürür. Yükleme ekranı etkinken tıklamaları kabul etmesi için panelini yükleme ekranına
kaydedin (örneğin `net_levels.register_overlay(overlay.panel)`).

Diğer oyuncuların bağlantısı kopmuş bir oyuncuyu nasıl göreceği oyun koduna bağlıdır. Sunucuda yönetilen nesneler
karakterin yerinde durması için tarafsız girdi alır. Demo deposunda `gdscript/network/demo_lost_badges.gd`
(`DemoLostBadges`), her kayıp oyuncunun nesneleri üzerinde bir durum rozeti göstermek için `session.get_slots()` okur
(dışa aktarılan `badge` sahnesiyle yapılandırılır; kapatmak için boş bırakın).

## Sunucuda ağ nesneleri

Bir ağ nesnesi; eşlenen özelliklerini, yalnızca sunucudaki alt düğümlerini, görünürlük kapsamını ve yaşam döngüsü geri
çağrılarını tanımlayan bir `NetSchema` ile eşleştirilmiş sıradan bir Godot düğümüdür. Kollar, kapılar veya sandıklar
gibi dekorlar ağ şablon kodu gerektirmez. Önceden yerleştirilmiş seviye nesneleri `session.schemas` içinden bir şemayla
eşleşir (sahneye, betiğe veya taban betiğe göre); çalışma zamanında doğurulan nesneler `session.kinds` içinden gelir:

```gdscript
var lever := NetSchema.of([^":on"])
lever.spawned_method = &"net_spawned"           # net_spawned(role): nesne oyuna girdi
lever.despawning_method = &"net_despawning"     # net_despawning(reason): çıkış öncesi son geri çağrı
session.schemas = NetSchemaRegistry.new().add_script(Lever, lever)
session.kinds = NetKinds.new().add(&"crate", preload("res://things/crate.tscn"), NetSchema.of([^":opened"]))
```

`NetSession` başlangıçta her iki kataloğu da doğrular: eksik sahneler veya şemalar, yinelenen özellikler veya geçersiz
özellik yolları başlatmayı `ERR_INVALID_DATA` ile durdurur ve her hatayı bildirir.

### Uzaylar

Her seviye sahne ağacına girmeden önce bir `NetSpace` olarak kaydedilir:

```gdscript
var space := session.world.add_space(level)
add_child(level)
```

Seviye nesneleri sahne ağacı sırasına göre belirlenimci kimlikler alır ve uzay, istemcilerin kendi yerel seviye sahne
kopyalarına karşı doğruladığı bir nesne listesi özeti hesaplar. Nesneler, seviye ağaçta hazır olduktan sonraki ilk
uygulama aşamasında etkinleşir (`space_activated`). `remove_space(space)` çağırmak onları oyundan çıkarır (her nesnenin
silinme geri çağrısını `SPACE_REMOVED` ile çağırıp `space_removed` yayarak) ve düğüm serbest bırakmayı seviyenin
sahibine bırakır. `remove_space()` çağırmadan bir seviyeyi serbest bırakmak uzayını tek bir uyarıyla söker.

İstemciler her seviyeyi kendi `.tscn` dosyasından örneklendirdiği için `add_space()`, taban durumunu örneklemek adına
sahneden kısaca ağaç dışı bir kopya örneklendirir ve hemen serbest bırakır. `add_space()` öncesinde veya sonrasında
yapılan sunucu düzenlemeleri (kayıtlı dünya durumunu yüklemek gibi) otomatik olarak eşlenirken değişmemiş seviye
nesneleri sıfır bant genişliği harcar. Sahne dosyası olmadan kodla kurulan seviyeler tüm nesneler için tam durum eşler.

Fiziksel bir seviye konumu olmayan nesneler (envanter eşyaları veya görev durumu gibi), tüm oturum boyunca yaşayan ve
ağaçla birlikte duraklayan `world.global_space` içinde bulunur. Görünürlük kuralları:

| `visibility` | İzin verilen uzay | Kimlere görünür |
|---|---|---|
| `SPACE` (varsayılan) | Seviye uzayı | Şu anda o seviyeyi izleyen oyuncular (yönetilen nesnelerinden birinin en son doğduğu veya taşındığı seviye) |
| `OWNER` | Küresel uzay | Yalnızca sahip oyuncu |
| `ALL` | Küresel uzay | Tüm oyuncular |

`spawn()` ve `move_to_space()` bu tabloyu ihlal eden bileşimleri reddeder; önceden yerleştirilmiş seviye nesneleri
`SPACE` kullanmalıdır.

### İstekler ve bildirimler

Sunucu oyun kodu istekleri `NetWorld` düğümüne iletir; o da hemen doğrular ve bir sonraki uygulama aşamasında yürütür.
Her fizik adımında iki uygulama aşaması çalışır: gelen ağ trafiği alındıktan hemen sonra ve adımın sonunda giden
paketler gönderilmeden hemen önce.

| İstek | Anlık etki | Uygulama aşaması etkisi |
|---|---|---|
| `spawn(kind, space, at, params, owner)` | Düğümü ağaç dışında örneklendirir ve kimliğini atar (`get_id()`, `find_pending()`) | `_ready()` öncesinde `params` uygular, düğümü `at` dönüşümüyle ekler, ardından `spawned_method` çağırır ve `object_spawned` yayar (bir yığındaki tüm düğümler herhangi bir geri çağrı tetiklenmeden önce ağaca girer) |
| `despawn(node, reason)` | Düğümü `find()` içinden hemen çıkarır | `despawning_method` çağırır, `object_despawning` yayar ve düğümü serbest bırakır (iç içe ağ nesneleri sırayla izler). Bekleyen doğmamış nesneler sessizce serbest bırakılır |
| `set_owner_slot(node, slot)` | — | Sahibi değiştirir, dönemi artırır, denetimi temizler, izleyiciye uygun durumu yeniden gönderir, `owner_changed` yayar |
| `set_controlled(node, on)` | — | Sahip yuva için oyuncu girdi denetimini verir veya geri alır (bir oyuncu birden çok nesneyi yönetebilir; sunucu yuvası `0` hiçbirini yönetmez) |
| `set_in_transit(node, on)` | — | Yönetilen bir nesneyi geçişte işaretler: bir kez tarafsız girdi uygular (`NetInputSource.neutral()`), girdisiz adımlar, istemci karelerini atar, komutları hemen çalıştırır. İstemci kare üretmeyi bırakır, işaret kalkana kadar sunucu durumunu gösterir, ardından yeniden öngörür (iki tarafta `is_in_transit()`). Bayrağın başka her anlamı oyuna kalmıştır. Sahip değişimi bayrağı temizler |
| `move_to_space(node, space, at)` | — | Nesneyi hedef uzayın `placement` yöntemine göre taşır, dönemi artırır, iç içe ağ nesnelerini birlikte taşır, `space_changed` yayar. Önceden yerleştirilmiş seviye nesneleri uzay değiştiremez (`ERR_INVALID_PARAMETER`) |

Geri çağrılar ve sinyal işleyicileri serbestçe yeni istekler verebilir, oturumu durdurabilir veya düğümleri serbest
bırakabilir — `NetWorld` hiçbir zaman değişim ortasında geri çağrı çalıştırmaz ve takip eden istekleri aynı uygulama
aşamasının bir sonraki turunda işler (aşama başına en fazla `MAX_ROUNDS = 16` tur; taşan turlar bir hatayla sonraki
aşamaya ertelenir).

Sunucuda `despawn()` dışı ağaç değişiklikleri:

| Sunucu eylemi | Sonuç |
|---|---|
| `queue_free()` | `FREED` nedeni ile `despawn()` gibi işlenir (silinmeden önce geri çağrılar çalışır) |
| `free()` | Kaydı geri çağrısız anında düşürür ve uyarı yazar (tüm seviyeyi serbest bırakmak tek uyarı yazar) |
| Ağaçtan çıkarma | Nesne uzayına yeniden eklenene kadar ayrılmış (`is_detached()`) olarak kayıtlı kalır |
| Herhangi bir uzay dışına ekleme | Uyarılı olarak ayrılmış sayılır |
| Başka bir uzaya elle taşıma | Çalışma zamanı nesneleri uyarı ve artan dönemle taşınır; önceden yerleştirilmiş seviye nesneleri kendi seviyelerine dönene kadar uyarıyla ayrılmış olur |
| Aynı uzay içinde başka bir düğüm altına taşıma | Geçerlidir; istemciler nesneyi uzay köküne göre dönüşümünde görür |
| Oturumu durdurma | Her nesnede `SESSION_ENDED` ile `despawning_method` çağırır, ardından önceden yerleştirilmiş seviye nesnelerine dokunmadan çalışma zamanı nesnelerini serbest bırakır. Etkin bir `NetSession` düğümünü ağaçtan çıkarmak geri çağrısız kapatır; bir adımın ortasında kendi sinyallerinden birinin işleyicisi tarafından çıkarılırsa (`slot_left` üzerinde sahne değişimi), bir sinyalden yapılan `stop()` sonrasında olduğu gibi o adımın geri kalanını atlar ve geçerli aşama bitince kapanır |

Bir oyuncu ayrıldığında, `slot_left` işleyiciniz ne yapılacağına karar verene kadar nesneleri onun yuvasına ait kalır:

```gdscript
func _on_slot_left(slot: PlayerSlot) -> void:
	for node in session.world.get_owned(slot.id):   # bekleyen doğuşlar dâhil
		session.world.despawn(node, &"left")
```

### Uzun süren işler

`start_operation(slot_id, node, timeout)`, yolculuk öncesi hedef seviyeyi yüklemek gibi çok adımlı sunucu iş akışlarını
izler. Bir uygulama aşamasında tam bir sinyalle sonuçlanır — ya `finished` (tüm ön koşullar hâlâ geçerliyse `complete()`
sonrasında) ya da `cancelled(reason)`:

- `SLOT_LEFT`: oyuncu ayrıldı;
- `DESPAWNED`: nesne oyundan çıktı;
- `EPOCH_CHANGED`: nesne sahip veya uzay değiştirdi;
- `TIMEOUT`: zaman aşımı doldu;
- açık `cancel()` çağrısı veya
- `SESSION_ENDED`: oturum durdu.

Uzun iş akışlarının oyuncunun ve nesnenin hâlâ var olup olmadığını elle yeniden denetlemesi gerekmez.

## İstemcilerde ağ kopyaları

Her istemci, oyuncusunun görebildiği her şeyin ağ kopyalarını tutar: küresel uzaydaki `ALL` ve oyuncuya ait `OWNER`
nesneleri ile oyuncunun şu anda izlediği seviyedeki nesneler (yönetilen nesnelerinden birinin en son doğduğu veya
taşındığı seviye; oyuncunun kahramanı ölürse istemci seviye kaldırılana kadar o seviyede kalır). Çalışma zamanında
doğurulan türlerin ağ kopyaları, `server_only` düğümleri çıkarılarak türün sahnesinden örneklendirilir; önceden
yerleştirilmiş seviye nesnelerinin ağ kopyaları istemcinin o seviyedeki yerel sahne kopyasının içindeki düğümlerdir.

Her ağ kopyası `_ready()` çalışmadan önce ilk sunucu durumunu alır; böylece `Area3D` düğümleri dünya başlangıç
noktasında yanlış örtüşme hiç tetiklemez. Ağ kopyaları tahmini sunucu adımının (`session.get_display_tick()`)
`interpolation_delay` (varsayılan 0,1 sn) gerisinde çizilir. Bellek içi geri döngü (loopback) aktarımı üzerinden
(yerel ev sahibi istemcisi), paketler hiç geç kalmadığından ve daha uzun bir gecikme ev sahibinin kahramanıyla teması
bozacağından ağ kopyaları yalnızca 1 adım geride kalır.

İstemci `NetWorld` değiştiren sunucu isteklerini hata olarak reddederken okuma sorguları ağ kopyalarında özdeş çalışır:
`find()`, `get_id()`, `get_owner_slot()`, `get_epoch()`, `get_space()`, `get_role()`, `same_space()`, `get_spaces()` ve
`get_controlled()` (yerel oyuncunun yuvası için). `session.get_slots()`, `slots_changed` ile birlikte eşlenen oyuncu
tablosunu sunar.

### Oyuncunun seviyesini izleme

İstemci oyun kodu seviye sahnelerini yüklerken hangi uzayın izleneceğini ve ilk durumunun ne zaman tamamlandığını
`NetWorld` belirler:

```gdscript
var world := session.world
world.space_announced.connect(func(space: NetSpace) -> void:
	var level: Node = load(space.key).instantiate()   # space.key, add_space() anahtarıyla eşleşir
	world.describe_space(space, level))               # eşzamanlanana kadar sahne ağacı dışında tutun
world.space_synced.connect(func(space: NetSpace) -> void: levels.add_child(space.root))
world.space_removed.connect(func(space: NetSpace) -> void:
	if is_instance_valid(space.root) and not space.root.is_queued_for_deletion():
		space.root.queue_free())
```

| Olay | İstemci davranışı |
|---|---|
| Yönetilen nesne bir seviyede doğar veya oraya taşınır | `space_announced(space)` yayar; oyun seviye sahnesini örneklendirir ve `describe_space()` çağırır |
| `describe_space(space, root)` | Seviyenin nesne özetini sunucuya karşı doğrular (uyuşmazlıkta `ERR_INVALID_DATA`), `server_only` düğümlerini çıkarır ve değiştirilmiş seviye nesnelerini, silinmeleri ve çalışma zamanı nesnelerini akıtması için sunucuya işaret verir |
| İlk eşzamanlama tamamlanır | Eski seviye ağ kopyaları `SPACE_LEFT` ile `despawning_method` alıp ayrılır; oyunun `space.root` düğümünü ağaca ekleyip nesnelerini etkinleştirmesi (`space_activated`) için `space_synced(space)` yayar. Doğrudan eski seviyeden yenisine taşınan nesneler silinmeden aktarılır |
| Yükleme ortasında daha yeni bir seviye duyurulur | Yüklenen uzayı düşürür (`space_removed`); en yeni duyuru kazanır |
| Sunucu seviyeyi kaldırır | Ağ kopyaları `SPACE_REMOVED` alır, ardından `space_removed` tetiklenir |

İlk eşzamanlama tamamlanmadan bir uzayı terk etmek için `release_space(space)` çağırın.

Sunucuda, istemci bir uzayın tam ilk durumunu onayladığında `describe_space()` başına bir kez
`slot_space_synced(slot, space)` tetiklenir (`is_space_synced(slot_id, space)` aynı durumu sorgular). `LevelSet` ve
`LevelHost` kullanan projelerde `addons/iso_orbit/adapter_levels_to_network/` yolculuk dâhil tüm bu yaşam döngüsünü
otomatikleştirir.

### Ağ kopyalarının durumu gösterme biçimi

Şemadaki her `NetProperty`, ağ kopyalarının iki sunucu anlık görüntüsü arasında nasıl ara değerleme yapacağını seçer:

| `display` | Desteklenen türler | Ağ kopyası ara değerlemesi |
|---|---|---|
| `HOLD` (varsayılan) | Desteklenen herhangi bir tür | Görüntü adımındaki veya öncesindeki en son değer (seyrek değişimler için) |
| `SNAP` | Desteklenen herhangi bir tür | Görüntü adımındaki veya öncesindeki en son değer (sık ayrık değişimler için) |
| `LINEAR` | `float`, vektörler, `Color` | Doğrusal ara değerleme; `period` içeren bir `float` en kısa yol boyunca sarmalanır (döngüsel ilerleme için) |
| `ANGLE` | `float` (radyan) | En kısa yay açısal ara değerlemesi |
| `BASIS` | `Basis`, `Quaternion` | Küresel/yay dönüş ara değerlemesi |
| `TRANSFORM` | `Transform3D` | Doğrusal konum ve ölçek ara değerlemesiyle yay dönüşü |

Desteklenen Variant türleri: `bool`, `int`, `float`, `String`, `StringName`, `Vector2`, `Vector2i`, `Vector3`,
`Vector3i`, `Vector4`, `Color`, `Quaternion`, `Basis`, `Transform3D` ve `PackedByteArray` (düğümdeki özelliğin
değerinden çıkarılır).

- `audience` alıcıları belirler: `ALL`, `OWNER`, `OTHERS` (sahip dışında herkes) veya `SPAWN` (değişmez görsel
  özellikler için görünürken bir kez gönderilir). Sahip değiştirmek etkilenen her oyuncunun görünümünü yeniden gönderir.
- `precision` ondalıklı sayıları sabit adımlara nicemler (örneğin milimetre için `0.001`; `0` tam 32 bit ondalıklı sayı
  gönderir).
- `notify`, görüntü adımında özellik her değiştiğinde `NetSchema.changed_method` yöntemini çağırır.
- Nesne ve oyuncu başına kodlanan durum 1000 baytı geçemez (doğuşta veya seviye kaydında `params` dâhil); sonradan 1000
  baytın üzerine çıkan büyüme bir kez günlük yazar ve diğer nesneleri aksatmadan o nesneyi atlar.

```gdscript
var schema := NetSchema.of([^":position", ^":quaternion", ^":health"])
schema.properties[0].display = NetProperty.Display.LINEAR
schema.properties[0].precision = 0.001
schema.properties[1].display = NetProperty.Display.BASIS
schema.properties[2].notify = true             # ağ kopyalarında net_changed(^":health") çağırır
schema.changed_method = &"net_changed"
```

Kök yerleşim özellikleri (`position`, `rotation`, `quaternion`, `basis`, `scale`, `transform`), tüm eşlerde başlangıç
noktasında duran uzay köküne göre eşlenir; dolayısıyla sunucunun uzayı içinde üst düğüm değiştirmek istemcileri hizalı
tutar. `mark_teleported(node)` ve `move_to_space()` boşluk boyunca ara değerlemek yerine ağ kopyalarını anında oturtur
ve güncellemelerdeki duraksamalar ağ kopyalarının boşta geçen aralıkta kaymasına hiç neden olmaz.

Ağ kopyaları tek yazar kuralını izler: istemci kodu bir `HOLD` veya `SNAP` özelliğini yerelde ezerse, akış 15 adım
içinde yetkili değeri geri yükler ve uyarı yazar. İstemcide bir ağ kopyasını elle serbest bırakmak uyarı yazar ve hâlâ
görüş alanındayken sunucunun onu yeniden oluşturmasına yol açar.

### Kodlayıcı yönetimli durum

Durumu bir düz özellikler listesine sığmayan karmaşık nesneler (karakterler gibi) `NetSchema.codec` alanına bir
`NetStateCodec` atar. Kodlayıcı nesne durumunu okur, sahip ve sahip olmayan görünümlerini kodlar, anlık görüntüleri
çözer, durumları harmanlar, ağ kopyalarına uygular, yeni ağ kopyalarını ağaca girmeden önce yerleştirir ve her eşin
nesneyi nasıl simüle edeceğini denetler. Herhangi bir ek şema özelliği aynı sürüm altında kodlayıcı durumuyla birlikte
eşlenir; `poll_ticks`, `mark_dirty()`, taşıyıcılar, bütçeler ve yeniden gönderimleri paylaşır. Öngörü yapan bir
kodlayıcı sahip istemcinin nesnesini anında adımlamasına izin verir (bkz. [Öngörü](#öngörü)).
`addons/iso_orbit/adapter_ground_character_to_network/`, `GroundCharacter` için kodlayıcıyı sağlar.

### Başka bir nesnenin üzerinde taşınma

```gdscript
world.set_carrier(crate, cart)    # sandık arabanın üzerinde taşınır
world.set_carrier(crate, null)    # sandık iner
```

`set_carrier(node, carrier)`, yolcular (asansörler, hareketli arabalar) her karede taşıyıcısının ağ kopyasına kilitli
kalsın diye `node` dönüşümünü `carrier` nesnesine göre eşler. Gerçek fiziksel hareket oyun kodunuzda kalır (üst düğüm
değiştirme, fizik veya betikler). Her iki düğüm de aynı seviye uzayındaki ağ `Node3D` örnekleri olmalıdır ve taşıyıcı
zincirleri döngü içeremez ya da `MAX_CARRIERS` (4 halka) sınırını aşamaz; geçersiz çağrılar anında reddedilir.

Binme ve inme sıçrama olmadan dünya uzayında harmanlanır. Taşıyıcıları silinirse veya ağaçtan ayrılırsa ya da
ikisinden biri uzay değiştirirse yolcular otomatik olarak iner ve mevcut dünya konumlarında kalır. İstemcilerde bir
yolcu yalnızca taşıyıcısı var olduktan sonra oyuna girer; `get_carrier()`, ağ kopyasının görüntü adımında etkin
taşıyıcıyı döndürür.
Taşıyıcı üzerindeyken girdi akışı sürerken istemci tarafı öngörü askıya alınır (`CONTROLLED` rolü) ve inildikten sonra
sunucunun durumundan devam eder.

### Bütçeler ve önceliklendirme

Her adımda sunucu her istemciye en fazla bir 1200 baytlık paket gönderir; `slot_budget` (varsayılan oyuncu başına
64000 B/sn; `0` = sınırsız) ve isteğe bağlı `server_budget` (tüm oyuncular arasında sıra paylaşımıyla toplam yükleme)
ile sınırlandırılır. Paket başlıkları, onaylar ve oyuncu tablosu güncellemeleri her zaman ilk gider. Durum
güncellemeleri kuyruktayken doğuşlar, silinmeler ve olaylar kalan bütçenin en fazla yarısını kullanır; kalan yer önce
oyuncunun yönettiği nesnelerin durumlarına, ardından biriken bekleme süresi çarpı `NetSchema.priority` sırasıyla diğer
görünür nesnelere gider (aç kalmayı önleyerek).

Varsayılan olarak sunucu nesne özelliklerini her adımda örnekler. `poll_ticks = N` ayarlamak okumaları her `N` adımda
bire yayar; `poll_ticks = 0` yalnızca oyun kodu `world.mark_dirty(node)` çağırdığında okur. Tüm özellikler doğuşta,
uzay geçişinde, sahip değişiminde veya taşıyıcı değişiminde her zaman örneklenir. Değişen her durum, izleyici
sayısından bağımsız olarak adım başına en fazla bir kez sahibi ve bir kez sahip olmayanlar için kodlanır.

Her `N` adımda yoklanan herhangi bir ara değerlenen değer (`LINEAR`, `ANGLE`, `BASIS`, `TRANSFORM` veya kodlayıcı
durumu), `N` adım artı ağ gecikmesinden daha büyük bir `interpolation_delay` gerektirir — aksi hâlde ağ kopyaları bir
sonraki örneği beklerken takılır. İstemciler, yoklama dönemi tek başına `interpolation_delay` değerine eşit veya büyük
olan tür ya da seviye nesnesi başına bir kez uyarı yazar.

Değişmemiş nesneler paket yeri boşken her 5–10 sn'de bir fırsatçı biçimde yeniden yayınlanır. Bir ağ kopyasının
karşılaştırılabilir durumu sunucudakinden saparsa (`SPAWN` yalnızca veya izleyici kısıtlı özellikler hariç), istemci onu
düzeltir ve bir kayma uyarısı yazar (test hatası sayılır).

### Ağ kopyası rolleri ve bildirimler

`get_role()` bir ağ kopyasının geçerli rolünü bildirir: `CONTROLLED` (yerel oyuncuya ait ve yönetilen, sunucu durumunu
gösteren), `PREDICTED` (yerelde öngörülen — bkz. [Öngörü](#öngörü)) veya `OBSERVER` (diğer tüm ağ kopyaları). Ağ
kopyaları şemanın yaşam döngüsü geri çağrılarına ek olarak istemciye özgü üç kancayı çağırır:

| Geri çağrı | Tetikleyici |
|---|---|
| `spawned_method(role)` | Ağ kopyası oyuna girer |
| `changed_method(path)` | `notify = true` olan özellik görüntü adımında değişir |
| `role_method(role)` | Yerel oyuncu denetim kazandı/kaybetti veya öngörü başladı/durdu |
| `event_method(name, args)` | Görüntü adımında nesne olayı ulaşır |
| `despawning_method(reason)` | Ağ kopyası ayrılır: sunucu nedenleri (`DESPAWNED`, `FREED`, `SPACE_REMOVED`), `OUT_OF_VIEW` (oyuncu nesneyi artık görmüyor), `DETACHED` (sunucuda ağaçtan çıkarıldı), `SPACE_LEFT` (oyuncu başka bir seviyeye geçti), `RELEASED` (ağ kopyası benimsediği bir düğümü geri verdi) veya `SESSION_ENDED` |

`NetWorld`, istemcilerde de `object_event`, `space_event`, `space_announced` ve `space_synced` dâhil sinyallerini yayar.

### Olaylar

Olaylar geçici tek seferlik efektler taşır (sesler, parlamalar, ses replikleri). Sunucu bunları yayar ve izleyen
istemciler aynı adımdaki herhangi bir silinmeden önce görüntü adımında bunları alır:

```gdscript
world.emit_event(lever, &"creak")                                         # kolu izleyen herkes
world.emit_event(hero, &"hurt", [12], NetEvent.Audience.EXCEPT_OWNER)     # sahibi yerelde zaten çaldı
world.emit_space_event(space, &"thunder", [], Vector3(10.0, 0.0, 4.0))    # konumda uzaydaki herkes
```

Olay adları 32 bayt ve argümanlar 256 bayt ile sınırlıdır (desteklenen Variant türleriyle). Her olay `lifetime`
(varsayılan 1 sn) içinde en fazla bir kez teslim edilir. Paketler arasında doğup silinen nesnelerin olayları nesnenin
konumundaki uzay olaylarına dönüşür. Paket kaybında yeniden iletilen olaylar yayım sırası dışında gelebilir — kalıcı
herhangi bir değişiklik olaylar yerine eşlenen durumda yer almalıdır.

## Oyuncu girdisi ve komutlar

### Girdi kareleri

`NetSchema.input` içinde bir `NetInputSource` bulunan ve yönetilen (`set_controlled()`) olarak işaretlenmiş nesneler,
sunucuda adım başına istemci girdi karelerinden ilerler. İstemciler `0` fizik önceliğindeki girdi aşamasında adım başına
tek kareye girdi örnekler — geçerli adıma düşmesi için girdiyi girdi geri çağrılarından veya önceliği `0` altında bir
`_physics_process()` içinden verin. Her paket 600 bayta ve 1 sn geçmişe kadar tüm onaylanmamış kareleri yeniden gönderir
(en eskiden atarak; kare başına en fazla 512 bayt), bu da tekil paket kayıplarını saydam hâle getirir.

Kodlayıcı nesnenin özerk adımlamasını engellerken sunucu sırayla adım başına bir kare uygular:

| Koşul | Sunucu davranışı |
|---|---|
| Bu adımda kare yok | Önceki girdi durumunu koruyarak nesneyi yerinde tutar ve 1:1 adım eşleşmesini koruyarak yakalama için adımı biriktirir |
| `input_idle_time` (0,5 sn) boyunca kare yok | Bir kez `NetInputSource.neutral()` çağırır ve nesneyi girdisiz adımlar |
| Kuyruk biriktirilmiş adımlarla `input_queue_frames` (3) değerini aşıyor | Biriktirilen adımlar tükenene kadar adım başına iki kare tüketir; kare atmadan gecikme sıçramalarından sonra yetişir |
| Kuyruk 1 sn boyunca kesintisiz `input_queue_frames` üzerinde kalıyor | Hızlı istemci saatlerini, önden göndermeyi veya sunucu takılmalarını algılar; hiçbir istemci sunucu zamanını geçemesin diye ~2 sn boyunca adım başına bir fazla kare düşürür (`PlayerSlot.dropped_frames` içinde sayılır) ve istemci uzlaştırmasını tetikler |
| Kuyruk 1 sn'lik kareyi aşıyor | En eski kareleri düşürür |
| Eski bir dönemden kare (sahip veya uzay değişmiş) | Onaylanır ve yoksayılır |
| Yönetilmeyen nesneye veya bozuk yüke sahip kare | Düşürülür ve `PlayerSlot.dropped_frames` içinde sayılır; yalnızca bozuk kareler geldiği sürece nesne hiç kare gelmemiş gibi bekler |

### Öngörü

Yönetilen bir nesnenin şeması hem bir `NetInputSource` hem öngörü yapan bir `NetStateCodec` (`predicts()` değeri `true`
döndüren, `predict = true` olan `GroundCharacterNetCodec` gibi) sağladığında, sahip istemci nesnesini girdi üzerine
yerelde adımlar — sunucuyu yetkili tutarken sıfır gecikmeli zıplamalar ve dönüşler sağlar (`PREDICTED` rolü):

1. Sunucunun bir oyuncu karesini onaylayan ilk durumu gelmeden önce nesne sunucu ağ kopyası (`CONTROLLED`) olarak
   çizilir. O durum geldiğinde istemci onu geri yükler, sonraki yerel kareleri yeniden oynatır ve girdi aşamasında her
   yeni kareyi yerelde adımlar.
2. İstemci 2 sn'ye kadar (kare, adım sonrası durum) geçmişi tutar. Her sunucu paketi uygulanan son kareyi ve ortaya
   çıkan durum sürümünü etiketler; o durum ulaştığında kodlayıcı bunu `mismatch()` ile saklanan anlık görüntüyle
   karşılaştırır.
3. Uyuşmazlıkta istemci sunucunun durumuyla `restore()` çağırır ve sonraki her kareyi kayıtlı seçimleriyle
   (`begin_replay()`, `end_replay()`) hemen yeniden oynatır, ardından son kareden beri verilen canlı girdileri
   `NetInputSource.give_again()` ile tekrar uygular. Görsel çıktı, `shift_shown()` üzerinden görsel sapmanın %95'ini
   `correction_time` (0,15 sn) içinde kaydırarak kapatır. `snap_distance` (3 m) sınırını aşan veya kodlayıcı tarafından
   `PLACED` işaretlenen düzeltmeler anında oturur.
4. Yeni bir dönemden gelen durumlar öngörüyü o durumdan yeniden başlatır. 2 sn geçmiş arabelleğinden eski bir kareyi
   onaylamak tam uzlaştırma tetikler.

Sunucu kareleri istemciyle 1:1 yürüttüğü ve komutlarla seçimleri aynı kare sınırları arasında uyguladığı için normal
gecikme, titreşim ve geçici paket kaybı sıfır düzeltmeye yol açar. Düzeltmeler yalnızca sunucu durumu
ayrıştığında (yalnızca sunucudaki engeller veya itkiler, ışınlanmalar, kalıcı kayıp kareler ya da düşürülen hızlı saat
kareleri) oluşur. Bir taşıyıcı üzerinde taşınmak öngörüyü askıya alır (bkz.
[Başka bir nesnenin üzerinde taşınma](#başka-bir-nesnenin-üzerinde-taşınma)).

Özel öngörü kodlayıcıları `predicts()`, `mismatch()`, `restore()`, `begin_replay()`, `end_replay()`, `place_of()` ve
`shift_shown()` yöntemlerini; özel girdi kaynakları ise `hold_live()` ve `give_again()` yöntemlerini uygular. Simüle
edilen nesneler herhangi bir geri yüklenen anlık görüntüden belirlenimci biçimde yeniden oynatılmalı ve canlı girdiler
yeniden oynatma sonrasında tekrar uygulandığı için aynı adımda bir komutu yinelemek eşgüçlü olmalıdır.

### Oyuncunun kahramanını benimseme

İstemci sahneleri genellikle yerel kahramanı kamera, girdi ve HUD zaten bağlı hâlde önceden kurar. `adopt(kind, node)`
çağırmak yinelenen bir kopya doğurmak yerine bu mevcut düğümü yerel oyuncunun `kind` türündeki kendi ağ kopyasına
bağlar:

```gdscript
session.world.adopt(&"hero", $Hero)    # yalnızca istemci; düğüm sahne ağacında olmalıdır
```

`kind` türünün ilk sahip olunan ağ kopyası geldiğinde benimsenen düğümü yerinde devralır ve sunucunun dönüşümüne
ışınlar. Düğüm `server_only` yolları içermemelidir (dünya, oyunun sahip olduğu sahneden düğüm silmeyi reddeder) ve
`kind`, `session.kinds` içinde bulunmalıdır. Eşleşen etkin bir ağ kopyası olmadığında (doğuş öncesi, silinme sonrası
veya seviye yüklemesi sırasında), `NetWorld` düğümü park eder — gizler, işlemeyi duraklatır ve çarpışmaları kapatır —
ve bir sonraki ağ kopyası geldiğinde otomatik yeniden bağlar. Park edilmiş bir düğümü değiştirmek uyarı tetikler ve
değişikliği geri alır. Düğümü ayırmak için `release(kind)` çağırın (etkin ağ kopyası `RELEASED` ile ayrılır, yerine
standart bir ağ kopyası geçer ve düğümün park öncesi durumu geri yüklenir). `adopt()` çağrısını sunucuda, zaten ağ
üzerinde olan bir düğümde veya aynı tür için iki kez yapmak hata döndürür.

### Komutlar

Komutlar istemcilerin istediği güvenilir tek seferlik eylemlerdir (kol çekme, portal onaylama, sohbet gönderme). Hem
sunucu hem istemciler başlamadan önce özdeş komut tablolarını kaydeder; işleyiciler yalnızca sunucuda çalışır:

```gdscript
# Hem sunucuda hem istemcilerde kaydedin; istemci işleyicileri hiçbir zaman çağrılmaz.
session.register_command(&"use", [TYPE_INT], _on_use, true)    # nesnenin dönemine bağlı
session.register_command(&"say", [TYPE_STRING], _on_say)

func _on_use(slot: PlayerSlot, object: Node, lever_id: int) -> void:
	...

# İstemciden gönderin:
session.send_command(&"use", [lever_id], hero)    # oyuncunun yönetilen kahramanını hedefler
session.send_command(&"say", ["Hello"])           # oyuncunun yuvasını hedefler
```

`send_command()` bir komut kimliği döndürür ve sunucu onu tam bir kez yürütene veya `command_refused` yayana kadar
(geçici kesintiler boyunca bile) güvenilir biçimde yeniden iletir. Yuva komutları ve girdisiz nesnelerin komutları ilk
uygulama aşamasında sırayla yürütülür; girdi güdümlü nesnelerin komutları ise oyuncunun gördüğü tam durum üzerinde etki
etmeleri için `send_command()` öncesinde kaydedilen girdi karesi ile bir sonraki kare arasında yürütülür (girdi kareleri
beklerken bekleyerek veya nesne boştaysa hemen çalışarak). Döneme bağlı komutlar hedef nesne bu arada uzay veya sahip
değiştirdiyse reddedilir; döneme bağlı olmayan komutlar yine de çalışır.

| Ret kodu | Neden |
|---|---|
| `OTHER_EPOCH` | Döneme bağlı komut, nesne uzay veya sahip değiştirdikten sonra geldi |
| `OBJECT_GONE` | Hedef nesne silindi veya ayrılıyor |
| `NOT_IN_PLAY` | Sunucu nesneyi ağaçtan çıkardı (kare bekleyen komutları da reddeder) |
| `NOT_CONTROLLED` | Gönderen oyuncu hedef nesneyi yönetmiyor |
| `TOO_MANY` | `commands_per_second` (30) artı eşdeğer ani patlama payı aşıldı |
| `INVALID` | Bilinmeyen komut kodu veya argüman türü uyuşmazlığı |
| `RESTARTED` | İstemci çökmeden sonra önceki dünya durumu olmadan yeniden bağlandı (çökme öncesi kuyruktaki kare komutları) |
| `SLOT_LEFT` | Oyuncu oturumdan ayrıldı |

Argümanlar 255 bayt ile sınırlıdır. Her paket en fazla 16 komut (toplam 400 bayt) taşır ve bir istemci en fazla 256
onaylanmamış komutu kuyrukta tutar. Nesne yönetilmiyorsa veya kuyruk doluysa `send_command()` göndermeden `0` döndürür;
geçersiz çağrılarda (sunucudan çağırma, bilinmeyen ad, yanlış argüman türleri veya hedef nesnesiz döneme bağlı komut)
hata yazar.

### Seçimler

Yönetilen bir nesne üzerindeki oyuncu tarafından yapılandırılabilen özellikler (zıplama yüksekliği gibi),
`NetProperty` üzerinde `choice = true` ile işaretlenir:

```gdscript
var jump := NetProperty.of(^":jump_height")
jump.choice = true
schema.properties.append(jump)

# Sunucu doğrulama kancası (aralık ve sonluluk denetimlerinden sonra çalışır):
session.choice_rule = func(slot: PlayerSlot, node: Node, path: NodePath, value: Variant) -> bool:
	return path != ^":jump_height" or value <= 1.2
```

İstemciler seçim özelliklerini tek oyunculudaki gibi doğrudan değiştirir. Her değişiklik `NetSession.CHOICE_COMMAND`
üzerinden iletilir (`commands_per_second` sınırına tabidir) ve öngörü ile yeniden oynatmayı hizalı tutarak iki eşte de
aynı girdi kareleri arasında yürütülür. Sunucu, özelliğin `@export_range` aralığında olan ve `choice_rule` denetiminden
geçen sonlu değerleri kabul eder. Reddedilen, aralık dışı veya 255 baytı aşan değerler istemcide geri alınır ve
`world.choice_refused(node, path, value)` yayar. Nesneyi yönetirken sahip istemci kendi seçim değerlerini gösterir (ve
benimsenen bir kahraman ilk yerel değerlerini otomatik gönderir); diğer istemciler — ve denetimi kaybettikten sonra
sahip — sunucunun değerlerini gösterir. Seçim özellikleri girdi güdümlü bir şema gerektirir, kök yerleşimini
hedefleyemez ve `ALL` veya `OWNER` izleyicisine sahip olmalıdır.

Bir seçim yolu üzerindeki herhangi bir `Resource` (örneğin `^"NavigationMover:settings:sprint_speed_multiplier"`),
sunucu nesnesinde otomatik çoğaltılır — ve her şema özellik yolundaki kaynaklar istemci ağ kopyalarında ağaca girmeden
önce (veya `adopt()` anında) çoğaltılır — böylece bir örneği düzenlemek ortak bir sahne kaynağını hiçbir zaman bozmaz.

## Ayarlar

`NetSessionSettings` içindeki varsayılanlar hem eklenti hem demo ile eşleşir:

| Ayar | Varsayılan | Açıklama |
|---|---|---|
| `max_players` | `8` | Yerel ev sahibi istemcisi dâhil en fazla eşzamanlı oyuncu |
| `lost_after` | `3.0` sn | Sunucu: bir yuvayı `LOST` işaretlemeden önceki sessizlik süresi (seviye yüklemesi gibi en kötü durum istemci takılmalarından uzun tutun) |
| `client_lost_after` | `2.0` sn | İstemci: `LOST` durumuna geçmeden önceki sessizlik veya eksik onay süresi |
| `reconnect_after` | `3.0` sn | İstemci: yeni bağlantı girişimleri başlatmadan önce `LOST` sonrası özgün bağlantıda bekleme süresi |
| `return_window` | `60.0` sn | Kayıp bir yuvayı geri alma süresi (iki taraf da yerel adımları saydığından duraklatılmış bir sunucu hata ayıklayıcısı yuvayı istemcinin beklediğinden uzun tutar) |
| `attempt_timeout` | `4.0` sn | İstemci: tek bir katılma/yeniden bağlanma girişiminin (ve kabul sonrası beklemenin) ömrü; sunucu: sessiz bağlantılar ve onaylanmamış yuvalar için zaman aşımı |
| `connect_timeout` | `10.0` sn | İstemci: ilk bağlantı için girişimler arası toplam süre bütçesi |
| `hello_interval` | `0.25` sn | İstemci: yanıt gelene kadar merhaba paketlerinin yeniden deneme aralığı |
| `busy_slot_window` | `1.0` sn | Sunucu: yinelenen başlatmaları `SLOT_BUSY` ile reddetmek için kullanılan son etkinlik penceresi |
| `slot_budget` | `64000` B/sn | Sunucu: başlıklar dâhil oyuncu başına giden bant genişliği sınırı (`0` = sınırsız; yerel ev sahibi istemcisi için yoksayılır) |
| `server_budget` | `0` B/sn | Sunucu: tüm oyuncular genelinde toplam yükleme sınırı (`0` = sınırsız) |
| `return_file` | `user://net_return.cfg` | İstemci: çökme kurtarma belirteci dosyasının yolu (boş bırakmak çökme dönüşünü kapatır) |
| `peers_per_player` | `3` | Dinleyen konaklarda `max_players` yuvası başına ENet eş havuzu çarpanı |
| `interpolation_delay` | `0.1` sn | İstemci: sunucu zamanının gerisinde ağ kopyası çizim gecikmesi (uzun değer daha fazla titreşim/kayıp emer; kısa değer gecikmeyi azaltır; harmanlanan özellikler için `poll_ticks` + gecikmeden büyük olmalıdır; bellek içi geri döngüde 1 adıma zorlanır) |
| `input_queue_frames` | `3` | Sunucu: yakalamaya geçmeden önce yönetilen nesne başına hedef titreşim arabelleği derinliği (büyük = titreşim altında daha akıcı; küçük = daha düşük gecikme) |
| `input_idle_time` | `0.5` sn | Sunucu: kareler kesildiğinde tarafsız girdi uygulamadan önceki bekleme (`0` = anında) |
| `commands_per_second` | `30` | Sunucu: eşit ani patlama payıyla oyuncu başına komut hız sınırı (fazlası `TOO_MANY` ile reddedilir) |

`NetSession` başlangıçta çelişkili ayarlar için uyarı yazar — `client_lost_after + reconnect_after` toplamından kısa
`return_window` veya `8000` B/sn altında (paket başlıklarından ancak biraz büyük) bir bütçe gibi — ve istemciler
harmanlanan yoklama dönemi `interpolation_delay` değerini aşan tür veya seviye nesnesi başına bir kez uyarı verir.

## Şifreleme (DTLS)

Varsayılan olarak ENet, UDP paketlerini düz metin gönderir. Paylaşılan bir ağda (herkese açık Wi-Fi, LAN veya
güvenilmeyen bir yönlendirici), trafiği dinleyen herkes paketleri okuyabilir veya bir oyuncunun çökme kurtarma yuva
belirtecini (`NetReturnFile`) yakalayıp yuvasını ele geçirebilir.

`ENetTransport`, Godot'nun yerleşik **DTLS** (Datagram Transport Layer Security — HTTPS'nin UDP karşılığı) desteğini
iki isteğe bağlı özellik üzerinden sunar:

- `tls_options: TLSOptions` — varsayılan olarak `null` (şifresiz). Dinleyen bir sunucu aktarımına
  `TLSOptions.server(key, certificate)` ve istemci aktarımına `TLSOptions.client(trusted_chain)` (veya yerel testler
  sırasında `TLSOptions.client_unsafe()`) geçirin.
- `tls_hostname: String` — doğrulanan bir istemci tarafından denetlenen isteğe bağlı sertifika ana bilgisayar adı.
  Boş bırakıldığında aktarım, `start_client()` çağrısına geçirilen (veya `NetReturnFile` dosyasına kaydedilen)
  sunucu adresini kullanır.

`ENetTransport.create_host()`, DTLS'yi etkinleştirmeden önce `TLSOptions` rolünü (sunucu veya istemci) doğrular ve
sunucunun hem özel anahtara hem sertifikaya sahip olduğunu denetler; yanlış yapılandırmada açık bir `get_error()`
iletisiyle `null` döndürür. Şifreli aktarımlar `describe()` çıktısına `(DTLS)` ekler. İki taraf da eşleşmelidir: düz
metin bir istemci DTLS sunucusuna katılamaz (el sıkışma `CONNECT_FAILED` ile zaman aşımına uğrar) ve
`LoopbackNetwork` bellekte şifresiz kalır.

### DTLS neye karşı korur

İki farklı sertifika kurulumu iki koruma düzeyi sunar:

| Kurulum | Dinlemeye ve belirteç çalınmasına karşı korur mu? | Etkin sunucu taklidine (MITM) karşı korur mu? | Tipik kullanım |
|---|---|---|---|
| **Kendinden imzalı sertifika** (`TLSOptions.client_unsafe()`) | Evet — tüm UDP paketleri ve yuva belirteçleri ağda şifreli iletilir | Hayır — istemci, sunucunun kimliğini güvenilen bir yetkiliye göre doğrulamaz | Yerel oyun, LAN oyunları ve alan adı olmayan demo |
| **CA doğrulamalı sertifika** (`TLSOptions.client(ca_chain)`) | Evet — tüm UDP paketleri ve yuva belirteçleri ağda şifreli iletilir | Evet — istemci, sunucunun sertifika zincirini ve ana bilgisayar adını doğrular | Alan adına ve güvenilen sertifikaya sahip üretim sunucuları |

### DTLS'yi oyununuza bağlama

```gdscript
# Sunucu: özel anahtarınızı ve X.509 sertifika zincirinizi yükleyin.
var key := CryptoKey.new()
key.load("res://certs/server.key")
var cert := X509Certificate.new()
cert.load("res://certs/server.crt")

var server_transport := ENetTransport.new(7777)
server_transport.tls_options = TLSOptions.server(key, cert)
session.start_server([server_transport])

# İstemci: sunucu sertifikasını güvendiğiniz CA zincirine (veya null ise sistem CA'larına) göre doğrulayın.
var ca := X509Certificate.new()
ca.load("res://certs/ca.crt")

var client_transport := ENetTransport.new()
client_transport.tls_options = TLSOptions.client(ca)
client_transport.tls_hostname = "game.example.com"
session.start_client(client_transport, "game.example.com", 7777, "Wanderer")
```

### Demo şifrelemeyi nasıl yapılandırır

Demo deposunda (`gdscript/network/demo_net_tls.gd`), oyuncuların hiçbir zaman elle sertifika kurulumuyla uğraşmaması
için şifreleme isteğe bağlıdır:

- `gdscript/network/net_launcher.tscn` ilk kez açıldığında tek seferlik bir pencere DTLS'nin şimdi kurulup
  kurulmayacağını sorar. **Hayır** seçilirse `user://settings.cfg` dosyasına `network/dtls_prompted` kaydedilir
  (**Tümünü sıfırla** sonrasında bile korunur) ve bir daha sorulmaz. Tek oyunculu mod (`gdscript/boot.tscn`)
  bellekte çalışır ve bu istemi hiç göstermez.
- **Evet, kur** seçildiğinde Godot'nun yerleşik `Crypto` sınıfıyla 2048 bitlik yerel bir RSA anahtarı ve kendinden
  imzalı sertifika üretilir, `user://net_dtls.key` ile `user://net_dtls.crt` dosyalarına kaydedilir ve
  `network/dtls_enabled` etkinleştirilir.
- Sertifika oluşturma veya kaydetme başarısız olursa (örneğin antivirüs yazılımı ya da klasör izinleri engellerse),
  demo asla çökmez veya oyunu durdurmaz: şifreleme kapalı kalır, bir hata iletisi oyuncuyu daha sonra yeniden denemek
  üzere **Ayarlar (F10) → Ağ** sekmesine yönlendirir ve başlatıcı normal şekilde devam eder.
- `network/dtls_enabled` açıkken sertifika dosyası eksik veya okunamıyorsa sunucular asla sessizce düz metne düşmez;
  başlatıcı oyuncuyu uyarır ve sertifikayı yeniden oluşturmak ya da şifrelemeyi kapatmak için **Ağ ayarlarını aç**
  seçeneğini sunar.
- Adanmış sunucular ve testler için komut satırı geçersiz kılmaları: `--dtls` / `--no-dtls`, `--cert <path>`,
  `--key <path>`, `--ca <path>` (demo istemcisini doğrulanmış `TLSOptions.client()` kipine geçirir) ve
  `--tls-hostname <name>`.

## Hata ayıklama

`NetSession.get_debug_facts()`, oturum ağının şu anda ne yaptığını `JSON.stringify()` için hazır düz değerler (sayılar,
dizeler ve dize anahtarlı dizi ile sözlükler) olarak döndürür. Kayıplar akışın kendi paket numaralarından sayılır ve
baytlar aktarım başlıkları hariç akış paketlerinin boyutudur; dolayısıyla veriler ENet ve geri döngü (loopback)
üzerinde aynı şekilde okunur. Oturum çalışmıyorken yalnızca `state` ve `close_reason` bulunur.

| Anahtar | Taraf | Anlamı |
|---|---|---|
| `role`, `state`, `tick`, `tick_rate`, `paused` | her ikisi | `"server"` veya `"client"`, oturum durumu, adımı, saniyedeki fizik adımı sayısı ve ağacın duraklatılmış olup olmadığı |
| `net_time_usec` | her ikisi | Son 5 sn içinde fizik karesi başına oturumun kendi işinin mikrosaniye cinsinden `mean`, `p99` ve `max` değerleri |
| `round_trip_ms` | her ikisi, sunucuda oyuncu başına | Milisaniye cinsinden gidiş-dönüş süresi; ilk örnekten önce −1 |
| `loss_in_pct`, `loss_out_pct`, `late_in_pct` | her ikisi, sunucuda oyuncu başına | Son 32 paket içindeki kayıp oranı: karşı tarafın gönderdiklerinden ve bu tarafın gönderdiklerinden (alındı onaylarına göre); ilk paketten önce −1. İstemci yalnızca sunucunun en yeni paketlerini kullanır: daha yeni bir paketten sonra gelen paket kayıp değil, gecikmiş sayılır (`late_in_pct`, sunucuda 0). İstemci bunu onaylamadığı için sunucuda `loss_out_pct` içinde sayılır |
| `packets_out_s`, `bytes_out_s`, `packets_in_s`, `bytes_in_s` | her ikisi, sunucuda oyuncu başına | Son tam saniyedeki akış paketleri ve baytları |
| `packets_out`, `bytes_out`, `packets_in`, `bytes_in` | her ikisi, sunucuda oyuncu başına | Bağlantı başlangıcından beri toplamlar |
| `spaces` | her ikisi | Her uzayın `id`, `key`, `state` değerleri ve etkin `objects` sayısı |
| `slots` | sunucu | Oyuncu başına bir girdi: `id`, `name`, `state`, `epoch`, `local`, `connected`, `dropped_frames`, `commands_run`, `commands_refused`, yukarıdaki akış anahtarları ve aşağıdaki anahtarlar |
| `budget_use_pct` | sunucu, oyuncu başına | Oyuncu paketlerinin son saniyede `slot_budget` bütçesinden kullandığı pay; bütçe yoksa veya yerel oyuncu için −1 |
| `seen`, `waiting`, `followed`, `frames_queued` | sunucu, oyuncu başına | Oyuncunun görüşündeki nesneler, hâlâ gönderilecek verisi olanlar, oyuncunun izlediği seviye ve nesne numarasına göre bekleyen girdi kareleri |
| `objects`, `digest` | sunucu, oyuncu başına | Oyuncunun oyununun tutması gerekenler: nesne sayısı ve kimliklerinin özeti |
| `joining`, `unknown_connections`, `objects` | sunucu | Karşılanan oyuncular, henüz kimliğini bildirmemiş bağlantılar ve tüm ağ nesneleri |
| `slot`, `name`, `attempt` | istemci | Oyuncunun yuvası, adı ve bağlantı denemesi |
| `buffer_ticks`, `display_delay_ticks` | istemci | En yeni sunucu durumunun görüntüleme adımından ne kadar önde olduğu (sıfırın altındaysa ağ kopyaları onu bekler) ve görüntülemenin hedeflediği gecikme |
| `copies` | istemci | Role göre ağ kopyaları: `controlled`, `predicted` ve `observer` |
| `objects`, `digest`, `followed` | istemci | Tutulan ağ kopyaları, kimliklerinin özeti ve duyurulan en yeni seviye |
| `corrections`, `last_correction_m`, `last_correction_reason` | istemci | Öngörü düzeltmeleri, son düzeltmenin metre cinsinden büyüklüğü ve neyin farklı olduğu |
| `set_back`, `resent_differ` | istemci | Ağ dışında değiştirilip geri alınan ağ kopyaları ve yeniden gönderildiğinde ağ kopyasından farklı çıkan durumlar |
| `commands_sent`, `commands_waiting`, `frames_waiting` | istemci | Gönderilen komutlar, henüz onaylanmamış komutlar ve henüz onaylanmamış girdi kareleri |

Bir özet, her nesnenin numara, sahip, uzay ve dönem bilgileri üzerinden numara sırasıyla hesaplanan MD5 özetinin ilk 12
onaltılık basamağıdır: sunucudaki bir oyuncunun `digest` değeri istemcininkiyle eşit olduğunda, her iki taraf oyuncunun
hangi nesnelere sahip olduğu ve bunların kime ait olduğu konusunda hemfikirdir. Sunucuda oyun dışı kalan bir seviye
nesnesi istemcinin seviyesinde son kimliğini korur; bu nedenle oyun dışındayken sahibi veya dönemi değişirse, nesne
geri dönene kadar iki özet farklı olur.

`NetSession.get_debug_log()`, oturum protokolünün son 128 olayını en eskiden en yeniye doğru, her biri gerçekleştiği
oturum adımından sonra gelecek şekilde döndürür: oturum durumları ve denemeler, retler ve kopmalar, katılan, bağlantısı
kopan, dönen ve ayrılan oyuncular, reddedilen komutlar, duyurulan, tamamlanan ve kaldırılan seviyeler, öngörü
düzeltmeleri ve geri alınan ağ kopyaları. Günlük, oturumun başlatmaları arasında korunur.

Demo deposunda başarısız olan bir denetim ağaçtaki her oturumun verilerini ve günlüğünü yazdırır (bkz.
[Testler](../../../docs/tr/testing.md)), demo ise bu verileri bir hata ayıklama panelinde gösterir: **F3**
(`toggle_net_debug`) veya komut satırında `--net-debug`. Bir oyuncunun oyunu kendi bağlantısını, ağ kopyalarını,
öngörülerini ve komutlarını gösterir; bir sunucu ve oyun kurucu oyunu ek olarak oyuncuları da listeler.

## Denetimler

Demo deposunda tüm ağ paketleri isteğe bağlıdır ve bu eklenti mevcutken `tests/run_checks.gd` ile otomatik çalışır:

- `tests/net_transport_checks.gd`: tohumlu geri döngü arızaları, el sıkışma paket kaybı ve onaylanmamış bağlantılar,
  dolu eş havuzları, bağlantı kopma kodları ve sessiz sıfırlamalar.
- `tests/net_session_checks.gd`: katılma, ad tekilleştirme, retler, ayrılma, durdurma, tek yönlü/çift yönlü kesintiler,
  çok aktarımlı sunucular, yeniden bağlanma girişim yarışları (20 tohum), zaman aşımı dolumu, `SLOT_BUSY` (daha yeni
  bir başlatma yuvasını aldıktan sonra uyanan önceki başlatma için de), `NetReturnFile` ile çökme kurtarma (başarısız
  bir dönüş dosyayı korur), ilk katılmada paket kaybı, yarı açık eşlerle dolu sunucu kurtarması, tek yönlü hatta geri
  sayım, istemcinin protokol hatası, yeniden bağlanmanın merhaba dediği adımın ta kendisinde ayrılma, kendi sinyaliyle
  ağaçtan çıkarılan oturum, oyuncu tablosu eşzamanlaması ve uzak oyuncularla/uzak oyuncularsız duraklatma sahipliği.
- `tests/net_overlay_checks.gd`: katman durumları, RTT ayrılmış geri sayım, Space/Enter ile yanlışlıkla tetikleme
  olmadan her durumda (duraklatılmış dâhil) **Ayrıl** tıklamaları, kapanış nedenleri, özel kapanış mesajları ve
  `finished` içinden yeniden başlatma.
- `tests/net_enet_checks.gd`: ağ kopyası yaşam döngüsü, tek seviyede iki oyuncu, hareketli nesneler, taşıyıcı yolcuları,
  izleyici süzmesi, girdi kareleri, komutlar ve DTLS şifrelemesini (rol doğrulaması, doğrulanmış ve kendinden imzalı
  istemciler, tam 1200 baytlık `NetHost.MAX_PAYLOAD` paketleri, düz metin/DTLS uyumsuzluk reddi ve DTLS üzerinden çökme
  dönüşü) kapsayan süreç içi gerçek ENet aktarımı.
- `tests/net_world_checks.gd` ve `tests/net_world_random_checks.gd`: katalog doğrulaması, özetleme, hiyerarşi
  doğurma/silme, sahiplik/denetim, uygulama turları, `free()`/`queue_free()`, geri çağrı ortasında kapatma, uzaylar,
  taşımalar, görünürlük, işlemler ve ayrıca her adımda ağaç/kayıt tutarlılığını, her nesnenin doğuş ve silinme geri
  çağrılarını en fazla bir kez ve bu sırayla aldığını ve sıfır yetim düğümü doğrulayan tohumlu 50 adet 240 adımlı
  bulanıklaştırma senaryosu.
- `tests/net_stream_checks.gd`, `tests/net_command_checks.gd` ve `tests/net_stream_random_checks.gd`: nicemleme, saat ve
  1 adımlık geri döngü gecikmesi, kısa ömürlü nesneler, mezar taşları, yok olan nesneleri unutan oyuncu görüşleri,
  seviye takibi ve özet uyuşmazlıkları, uzaya göre dönüşümler, dünya durumu olmadan çökme dönüşü, olaylar,
  bütçeler/öncelikler, boşta yeniden eşzamanlamalar, taşıyıcılar, `poll_ticks` ve `mark_dirty()`, kodlayıcı durumu,
  komut sıralama/retleri, hızlı saat kare düşürme ve paket kaybı, sırasızlık, çoğaltma, kesintiler, çökmeler, hızlı
  saatler ile dar bütçeler altında tohumlu 50 adet 600 adımlı dört istemcili bulanıklaştırma senaryosu. Her sessiz
  dönemden sonra her istemcinin ağ kopyaları tam olarak oyuncusunun gördüğü nesnelerdir ve sunucudaki sahip, uzay,
  dönem, rol, taşıyıcı ve değerleri taşır; hiçbir olay iki kez görünmez ve her komut tam bir kez çalışmış ya da
  reddedilmiştir.

## Sınırlar

- ENet varsayılan olarak paketleri kendi aralık kodlayıcısıyla sıkıştırır (`ENetTransport.compression`); bu da ağ
  üzerinden giden baytları yaklaşık üçte bir azaltır. Bir sunucu ile oyuncuları aynı kipi kullanmalıdır: ENet bir
  paketi yalnızca sıkıştırınca küçülüyorsa sıkıştırarak gönderir; bu nedenle farklı kiplerde bir oyuncu katılıp
  ardından bağlantıyı kaybedebilir.
- Şifreleme isteğe bağlıdır: `ENetTransport.tls_options` `null` olduğunda ENet paketleri ve yuva belirteçlerini düz
  metin gönderir. Kendinden imzalı bir sertifikayla (`TLSOptions.client_unsafe()`) DTLS etkinleştirildiğinde trafik
  paylaşılan ağlarda dinlenmeye karşı korunur; ancak etkin sunucu taklidini (MITM) önlemek için güvenilen bir
  sertifika ve `TLSOptions.client()` gerekir.
- Süre sınırları ve sıralar adımlarla sayıldığı için sunucu ve istemciler aynı fizik adım hızında çalışmalıdır.
- Eş bağlantı kopmasıyla birlikte gelen paketler atılır (ENet ile uyumlu); ayrılma nedenlerini `NetPackets.Code`
  üzerinden iletin.
- Öngörü yalnızca yönetilen bir nesnenin kodlayıcısı öngörü yaptığında (`NetStateCodec.predicts()`) ve nesne bir
  taşıyıcı üzerinde değilken uygulanır; aksi hâlde gidiş-dönüş süresi artı `interpolation_delay` gecikmesiyle sunucu
  durumunu (`CONTROLLED`) gösterir.
- Akış işlemci maliyeti, değişen sunucu nesnesi ve hareket eden istemci ağ kopyası başına GDScript çağrılarıyla
  ölçeklenir. Bir dizüstü bilgisayarda 60 Hz sürüm derlemesinde 1000 ağ nesneli (100 hareketli, her 2. adımda yoklanan)
  4 oyuncu sunucuda adım başına ~4 ms ve istemci başına ~3,3 ms aldı. Daha yüksek sayılar daha büyük `poll_ticks` veya
  daha düşük `priority` değerlerinden yararlanır.
- Varsayılan 64000 B/sn `slot_budget` ve 60 adım/sn hızında bir istemci akışı adım başına kabaca 45 hareketli nesne
  durumu (her biri ~22 bayt) taşır; daha yüksek sayılar öncelik dönüşüyle bant genişliğini paylaşır.
- Her istemci aynı anda bir seviye uzayı izler.
- `add_space()`, taban değerlerini yakalamak için sunucuda seviye sahnesinin ağaç dışı geçici bir kopyasını
  örneklendirir (`_ready()` çağırmadan).
- Çalışma zamanında doğurulan türlerin içindeki iç içe ağ düğümleri ayrı ağ nesneleri olarak izlenmez; önceden
  yerleştirilmiş seviye nesnelerinin içindeki iç içe ağ düğümleri izlenir ve üst düğümleriyle birlikte taşınır/silinir.
- Ağaç duraklatılmışken uygulama aşamaları çalışmaz: istekler ilk duraklatılmamış adıma kadar bekler ve (oturum
  adımlarıyla sayılan) işlem süre sınırları da buna paralel olarak duraklar.

---

*Bu sayfa Iso & Orbit 2.0.1 sürümüne karşılık gelir.*
