<!-- translation of addons/iso_orbit/adapter_ground_character_to_network/README.md @ 38f330b7ddd5 -->
# Zemin Karakteri → Ağ

[← Belge dizini (demo deposu)](../../../docs/tr/index.md)

> Bu, [İngilizce orijinalin](README.md) çevirisidir; fark varsa İngilizce sürüm doğrudur.

`GroundCharacter` (`addons/iso_orbit/ground_character/`) düğümünü `network` (`addons/iso_orbit/network/`) eklentisine
bağlayan adaptör. İki eklenti de birbirine bağımlı değildir: `network`, eşleme durumu için her şemanın `NetStateCodec`
bileşenine ve oyuncu girdisi için `NetInputSource` bileşenine başvurur; bu adaptör ikisini de `GroundCharacter` için
uygular. Çok oyunculu karakterler için kopyalayın; tek oyunculu projelerde atlayın.

Iso & Orbit'in bir parçasıdır. Godot 4.7.2 ve 4.8 ile test edilmiştir. MIT lisansı (bkz. `LICENSE`).

## İçerik

| Dosya | Sınıf | Sorumluluk |
|---|---|---|
| `ground_character_net_codec.gd` | `GroundCharacterNetCodec` (`NetStateCodec`) | Ağ kopyaları (network replica) için genel karakter durumunu ve sahip istemci için tam öngörü durumunu kodlar; animasyonlar, ayak sesleri ve efektler yerel simülasyonla özdeş çalışsın diye uzak ağ kopyalarını `GroundCharacter` düğümünün kendi sinyalleri üzerinden sürer; eş başına simülasyon kipini değiştirir ve sahip oyuncunun karakterini öngörür/uzlaştırır |
| `ground_character_net_input.gd` | `GroundCharacterNetInput` (`NetInputSource`) | Tek bir fizik adımının (physics tick) oyuncu girdisini (zıplama, hedef, yönlendirme doğrultusu ve hızlı koşu (sprint) isteği) yakalar, yetkili adımlama için sunucuya gönderir ve öngörü düzeltmelerinden sonra yerelde yeniden oynatır |

`addons/iso_orbit/ground_character/` ve `addons/iso_orbit/network/` gerektirir.

## Kurulum

1. Bu klasörü `ground_character` ve `network` ile birlikte `res://addons/iso_orbit/` içine kopyalayın.
2. Kodlayıcıyı karakterin `NetSchema` şemasına atayın ve oyuncu tarafından yönetilen karakterler için girdi kaynağını
   ekleyin:

   ```gdscript
   var hero := NetSchema.new()
   hero.codec = GroundCharacterNetCodec.new()
   hero.input = GroundCharacterNetInput.new()
   session.kinds = NetKinds.new().add(&"hero", preload("res://characters/hero.tscn"), hero)
   ```

   Ağ kök düğümü `GroundCharacter` üzerinde duruyorsa (örneğin bir sarmalayıcı aktör düğümü), hem kodlayıcıda hem girdi
   kaynağında `character` alanını `GroundCharacter` düğümüne giden göreli `NodePath` olarak ayarlayın. İstemci ağ
   kopyaları ağaca girmeden önce bunları kaldırsın diye NPC denetleyicilerini (`PatrolController` veya özel yapay zekâ
   gibi) `NetSchema.server_only` içinde listeleyin.
3. Sunucuda oyuncunun kahramanını yuvası için doğurun ve denetim verin:

   ```gdscript
   var node := session.world.spawn(&"hero", space, at, {}, slot.id)
   session.world.set_controlled(node)
   ```

4. İstemcide girdileri tıpkı tek oyunculudaki gibi verin: girdi geri çağrılarından veya önceliği `0` altında bir
   `_physics_process()` içinden `GroundCharacter.jump()`, hareket kaynağı komutları
   (`adapter_click_to_move_to_ground_character` üzerinden `NavigationMover.move_to()`, `steer()`, `stop()` gibi) çağırın
   ve `sprint_requested` ayarlayın. `GroundCharacter.command_given` her komutu geçerli girdi karesine yakalar.
   Sahnenizdeki mevcut kahraman düğümünü (kamerası ve arayüzü zaten bağlı) korumak için onu
   `session.world.adopt(&"hero", $Hero)` ile benimseyin.

### Eş simülasyon kipleri

| Karakter rolü | `SimulationMode` | Kimin sürdüğü |
|---|---|---|
| Sunucu NPC (kontrolsüz) | `AUTOMATIC` | Kendi hareket kaynağı ve yapay zekâ denetleyicisi |
| Sunucu oyuncu karakteri | `MANUAL` | Ağ: her istemci girdi karesini uygular, ardından `simulate()` ile bir adım ilerletir |
| İstemcinin kendi karakteri (`PREDICTED`) | `MANUAL` | Ağ: her adımda yerel girdiyi hemen uygular ve sunucu durumlarıyla uzlaştırır |
| İstemci ağ kopyası (diğer oyuncular, NPC'ler veya ilk durumdan önceki, taşıyıcı üzerindeki ya da `predict` değeri `false` olan yerel oyuncu) | `REPLICA` | `GroundCharacter` düğümünün kendi sinyalleri üzerinden ara değerlenen ve uygulanan sunucu durumları |

Yeni ağ kopyaları dünya başlangıç noktasında örtüşme alanlarını tetiklememek için sahne ağacına girmeden önce
konumlandırılır. Bir istemci girdi karesi göndermeyi bırakırsa sunucu `input_idle_time` (0,5 sn) dolana kadar karakteri
yerinde tutar, ardından hareket kaynağını yumuşakça durdurup hızlı koşu isteğini temizler.

### Öngörü ve uzlaştırma

`predict` değeri `true` iken (varsayılan), sahip istemci kendi karakterini anında adımlar — zıplamalar ve dönüşler tek
oyunculudaki aynı fizik adımında yanıt verir. İstemci her girdi karesinden sonra karakter durumunu saklar ve eşleşen
sunucu durumu geldiğinde karşılaştırır:

| Sunucu durumu karşılaştırması | İstemci tepkisi |
|---|---|
| Eşleşiyor veya konum hatası `correction_threshold` (0,01 m) altında | Düzeltme yok |
| Konum hatası eşiği aşıyor ya da hız, bakış yönü, zemin teması, durum veya hareket kaynağı komutu farklı | Sunucunun durumunu geri yükler ve sonraki tüm girdi karelerini sinyaller bastırılmış hâlde anında yeniden oynatır; görsel model görsel sapmanın %95'ini `correction_time` (0,15 sn) içinde kaydırarak kapatır |
| Sunucu karakteri ışınladı veya konum hatası `snap_distance` (3 m) sınırını aşıyor | Kaydırmadan anında oturtur |

Uzlaştırma, sunucunun işlediği tam girdi karelerini (adım başına hızlı koşu bayrağı ve komutlar), ardından oyuncunun o
an basılı tuttuğu hızlı koşu durumunu ve son kareden beri verilen komutları yeniden oynatır. Yeniden oynatma sırasında
ayak sesleri, inişler ve zıplamalar tekrar yayılmaz. Bir taşıyıcı (hareketli asansör gibi) üzerindeyken öngörü duraklar
— istemci girdi göndermeyi sürdürürken sunucunun yolcu durumunu gösterir — ve karakter indiğinde sunucunun durumundan
devam eder.

| Kodlayıcı ayarı | Varsayılan | Amaç |
|---|---|---|
| `predict` | `true` | Sahip oyuncunun karakterini girdi üzerine yerelde adımlar. `false` iken istemci, sunucunun karakterini gidiş-dönüş süresi artı `interpolation_delay` gecikmesiyle gösterir ve yalnızca dayanıklılık alır. Sunucu ve istemciler aynı değeri kullanmalıdır |
| `correction_threshold` | `0.01` m | Uzlaştırmayı tetiklemeden önce izin verilen en büyük konum uyuşmazlığı |
| `correction_time` | `0.15` sn | Görsel modelin bir düzeltmeyi kaydırarak kapatma süresi (`0` anında oturtur) |
| `snap_distance` | `3.0` m | Üzerinde düzeltmenin kaydırmak yerine anında oturtulduğu konum hatası eşiği |

Öngörü, herhangi bir özel `CharacterDrive` veya adım bileşeninin de koruması gereken iki belirlenimcilik kuralına
dayanır (bkz. `addons/iso_orbit/ground_character/README.md`): adımla değişen her değer karakter anlık görüntüsünde yer
almalıdır ve aynı komutu tek bir adımda iki kez vermek bir kez vermekle aynı sonucu üretmelidir.

## Denetimler ve kapsam

Demo deposunda `docs/tr/testing.md` içindeki komutla `tests/run_checks.gd -- net_character net_prediction net_choice`
çalıştırın. Bu paketler sunucu ve istemciyi yalıtılmış dünyalarda çalıştırır ve devriye NPC eşlemesini (3 adımlık
yoklama aralıkları dâhil), ağaca girmeden önce doğuş yerleşimini, girdi güdümlü oyuncu hareketi ve dayanıklılığını,
geçersiz veya dönem dışı kare reddini, boşta istemcileri, kare pencerelerini ve hızlı saat düşürmeyi, kahraman
benimseme/park etmeyi, hem geri döngü (loopback) hem gerçek ENet üzerinden gecikme ve yalnızca sunucudaki engel
uzlaştırmasını, yeniden oynatma uç durumlarını (aynı adımda yönlendirme + zıplama, süzülme, yinelenen kareler,
duraklatmalar, kesintiler, sessiz ışınlanmalar, kayıp dönüşler, asansör taşıyıcıları, sahiplik devri) ve uzlaştırma
sırasında oyuncu seçim ayarlarını kapsar. Tüm paketler `docs/tr/testing.md` içinde listelenen her iki fizik motorunda
ve tüm adım hızlarında geçer.

Her girdi karesi tek bir fizik adımından dünya uzayındaki vektörlerle en fazla 16 komut (en yenileri korunur) taşır.
Hareket kaynağı ve bileşen alt durumları öngörü için yalnızca sahip istemciye eşlenir; diğer oyuncuların uzak ağ
kopyaları bunları hiçbir zaman almaz.

## Belgeler

Demo deposunda: `addons/iso_orbit/network/README.md` ve `docs/tr/systems/characters.md`.

---

*Bu sayfa Iso & Orbit 2.0.0 sürümüne karşılık gelir.*
