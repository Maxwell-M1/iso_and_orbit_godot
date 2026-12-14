<!-- translation of docs/en/getting-started.md @ 56b94c46c341 -->
# Başlarken

[← Belge dizini](index.md)

> Bu, [İngilizce orijinalin](../en/getting-started.md) çevirisidir; fark varsa İngilizce sürüm doğrudur.

## Gereksinimler

- **Godot 4.7.2 veya 4.8** (standart sürüm yeterlidir; proje saf GDScript ile yazılmıştır ve .NET SDK gerektirmez).
- **Dış bağımlılık yok:** Jolt Physics Godot'ya yerleşiktir, işleyici Forward+ olarak seçilidir ve tüm modeller, dokular
  ile sesler depoya dahildir.

## Açma ve çalıştırma

1. Depoyu klonlayın.
2. Godot **Project Manager** (Proje Yöneticisi) penceresini açın, **Import** (İçe Aktar) düğmesine tıklayın,
   `project.godot` dosyasını seçin ve projeyi açın. İlk içe aktarmanın tamamlanmasını bekleyin (`.godot/` önbelleği git
   içinde saklanmaz).
3. Demoyu çalıştırmak için F5 tuşuna basın. Ana sahne (`res://gdscript/boot.tscn`), tek oyunculu oyunu yerel geri döngü
   oturumu (local loopback) üzerinden başlatır — oyun ve sunucu tek süreçte çalışır ve uzak bağlantı kabul etmez. Ağ
   demosu klasörü (`gdscript/network/`) veya `network` eklentisi yoksa `boot.tscn`, ağ olmadan doğrudan
   `res://gdscript/main.tscn` sahnesini başlatır. İkisi de aynı şekilde oynanır.

İlk açılışta `LanguagePrompt`, oyun başlamadan önce arayüz dili seçmenizi ister (işletim sistemi yerel ayarınızı
önceden vurgular) ve seçimi `user://settings.cfg` dosyasına kaydeder. Sonraki açılışlarda önceden kaydedilmiş ayarlar
otomatik olarak geri yüklenir; varsayılanlara dönmek için **Ayarlar (F10)** penceresini açıp **Tümünü sıfırla**
düğmesine tıklayın (tek seferlik ilk açılış bayrakları korunur). Yeni bir klonda betikleri açmadan veya testleri
çalıştırmadan önce içe aktarmanın bitmesini bekleyin ve başka bir projeden asla `.godot/` klasörü kopyalamayın.

## Ekranda gördükleriniz

Kahraman çitlerle çevrili bir açıklığın ortasında doğar. Etkin kontrol ipuçları sol üst köşede, FPS sayacı ise sağ üst
köşede görünür.

- **Zemine Sol tuşla tıklama:** Engellerin etrafından o noktaya koşar; bir tıklama işaretçisi hedefi gösterir.
- **Sol tuşu basılı tutma:** İmlecin peşinden kesintisiz yönlendirir.
- **Sağ tuş + fare:** Kamerayı döndürür. **Fare tekerleği:** Yakınlaştırır veya uzaklaştırır.
- **Sağ tuşu basılı tutup ardından Sol tuşa basma:** Kameranın ileri yönünde koşar. **Sol tuşu basılı tutup ardından Sağ
  tuşa basma:** Rotasını koruyarak etrafa bakar. **Sağ tuş + WASD:** Kameraya göre hareket eder.
- **Shift** hızlı koşu (sprint) yapar, **Space (Boşluk)** zıplar, **E** eylem istemlerini onaylar ve **F10** **Ayarlar**
  penceresini açar.

Tam başvuru için bkz. [Kontroller](controls.md).

Demoda keşfedilecek yerler:

- **Kadim Çember** (doğuş noktasının kuzeybatısında): Kahramanın engel arkası siluetini görmek için sütunların arkasına
  yürüyün.
- **Yolcular Kampı** (doğuda) ve **Kuyu Başındaki Çiftlik** (güneybatıda): Durağan NPC'lerle karşılaşın. Şövalye
  çiftlikten çalı labirentinin içinden geçerek devriye gezer — yolunu kestiğinizde size döner ve kısa bir beklemeden
  sonra konuşur.
- **Rüzgârlı Doruk** (kuzeydoğuda): Kahramanın sarmal patikayı izlemesini görmek için zirveye Sol tuşla tıklayın.
- **Yol bulma test öğeleri:** Çalı labirenti, rampalı ve merdivenli platform ile doğuş noktasının yakınındaki U biçimli
  tuzak.
- **Kahraman görünümü dizilimi:** On kahraman görünümünün tamamı güney duvarının yanında sıra hâlinde durur. Görünümleri
  **Ayarlar (F10) → Karakter → Kahraman görünümü** bölümünden değiştirin.
- Kadim Çember yanındaki **ışınlanma platformu**: Platforma çıkıp E tuşuna basarak (veya eylem istemine Sol tuşla
  tıklayarak) **Issız Ada** ve **Münzevinin Kampı** konumuna geçin. Geri dönmek için adadaki platformu ("Işınlan: Yeşil
  Vadi") kullanın.
- Doğuş noktası yakınındaki **kol ve mangal**: Mangalı yakmak veya söndürmek için kola yürüyüp E veya Sol tuşla tıklama
  ile "Kolu çek" istemini onaylayın. Issız Ada'da kıyı çevresinde dolaşan yelkenliyi izleyin.

## Ağ üzerinden oynama

Ağ demosu kendi sahnesinden başlatılır: editörde `res://gdscript/network/net_launcher.tscn` sahnesini açıp F6
(**Run Current Scene** (Geçerli Sahneyi Oynat)) tuşuna basın veya uçbirimden
`godot --path . res://gdscript/network/net_launcher.tscn` komutunu çalıştırın. Tek bir sunucuda sekiz oyuncuya kadar
aynı seviyeleri paylaşır.

- **Yerel test:** Çok oyunculuyu tek makinede test etmenin en hızlı yoludur. Ekranın sağ tarafında penceresiz bir sunucu
  ve ikinci bir istemci penceresi başlatırken başlatıcı penceresi ilk istemciye dönüşür. Hemen başlatmak için komut
  satırında `-- --local-test` parametresini geçirin. İlk pencereyi kapatmak sunucuyu ve ikinci pencereyi otomatik olarak
  kapatır. İkinci istemci kendi yeniden bağlanma dosyasını kullanır; bu yüzden **Oyuna dön** her zaman ilk pencerenin
  oturumunu geri yükler.
- **Katıl:** Sunucu adresini, portu (varsayılan `7777`) ve oyuncu adını girip **Katıl** düğmesine tıklayın. Yinelenen
  adlar sunucuda otomatik olarak numaralandırılır (örneğin "Gezgin 2").
- **Oyun kur:** Diğer oyuncuların seçilen porttan katılabilmesi için tek süreçte bütünleşik bir sunucu ve yerel istemci
  başlatır. Başka oyuncu bağlı değilken **F10** oyun kurucuyu duraklatır. Pencereyi kapatmak sunucuyu herkes için
  durdurur.
- **Sunucu:** Bağlı oyuncuları listeleyen adanmış bir sunucu penceresi çalıştırır. Penceresiz bir sunucu için
  `godot --headless --path . res://gdscript/network/net_server.tscn -- --port 7777` komutunu çalıştırın.
- **Oyuna dön:** Yalnızca beklenmedik bir istemci çökmesinden sonra sunucu yerinizi hâlâ saklı tutarken görünür
  (varsayılan bir dakika). Kaldığınız yerden kahramanınıza yeniden bağlanmak için tıklayın; istemci asla kendiliğinden
  yeniden bağlanmaz.
- **Ağ şifrelemesi (DTLS):** İlk açılışta başlatıcı, yerel kendinden imzalı bir sertifikayla isteğe bağlı DTLS
  şifrelemesini kurmak isteyip istemediğinizi bir kez sorar (henüz bir arayüz dili seçilmemişse dil seçiminden sonra
  açılır, böylece şifreleme penceresi seçilen dilde görünür). Reddetmeniz seçiminizi kaydeder ve bir daha sormaz;
  sertifikayı dilediğiniz zaman başlatıcıdaki **Ağ ayarları** veya **Ayarlar (F10) → Ağ** üzerinden etkinleştirebilir,
  devre dışı bırakabilir ya da yeniden oluşturabilirsiniz.

Çok oyunculu bir istemcide olanlar:

- Sunucu her fizik adımını (physics tick) doğrularken kendi kahramanınız istemci tarafı öngörüyle fare ve klavye
  girdilerine anında yanıt verir. Diğer oyuncular ve NPC'ler sunucu anlık görüntüleriyle sürülen ağ kopyaları (network
  replicas) olarak işlenir.
- Işınlanma platformları ve kol, herkesin aynı sonucu görmesi için sunucuya istek gönderir. Varsayılan olarak bir
  ışınlanma platformunu tetiklemek o seviyedeki herkesi birlikte taşır.
- Bir ışık sütunu, başka bir oyuncunun katıldığı veya ayrıldığı yeri işaretler. Kameranızı seviyenizdeki diğer oyuncular
  arasında ve tekrar kahramanınıza döndürmek için **Tab** tuşuna basın (izleyici modundayken kahramanınız hareket
  girdilerini yok sayar).
- Sol alt durum satırı adınızı, sunucu adresini, seviyedeki/toplam oyuncu sayısını ve paket gidiş-dönüş süresini
  gösterir.
- Bağlantı koparsa üstteki şerit yeniden bağlanma geri sayımını ve **Ayrıl** düğmesini gösterir; diğer oyuncular ise
  kahramanınızın üzerinde bağlantı yok rozetini görür. Süre dolduğunda veya sunucu kapandığında **Tamam** sizi
  başlatıcıya döndürür.
- **F10**, çok oyunculu bir oturumu duraklatmadan **Ayarlar** penceresini açar; oyun kurucu yalnızca başka oyuncu bağlı
  değilken duraklatır.
- **F3**, sağ alt köşedeki ağ hata ayıklama panelini gösterir veya gizler: gidiş-dönüş süresi, kayıplar, trafik, ağ
  kopyaları, öngörüler ve komutlar; oyun kurucu paneli oyuncularını da listeler. Baştan göstermek için komut satırında
  `-- --net-debug` geçirin; yerel test bu seçeneği ikinci pencereye de aktarır.

## Ayarlar

**Ayarlar** penceresini açmak için F10 (tek oyunculu oyunları duraklatır), kapatmak için Esc veya F10 tuşuna basın.
Değişiklikler anında uygulanır ve `user://settings.cfg` dosyasına kaydedilir. Sol üstteki ipucunu gizlemek için
**Ayarlar (F10) → Arayüz → Kontrol ipuçları ve hız** seçeneğini kapatın; arayüz dili aynı sekmededir. Tam başvuru:
[Ayarlar](settings.md).

## Testleri çalıştırma

```bash
godot --headless --fixed-fps 60 --path . --script res://tests/run_checks.gd
```

`godot` yerine Godot 4.7.2 veya 4.8 çalıştırılabilir dosyanızı yazın (Windows'ta standart çıktıyı ve doğru çıkış
kodlarını görmek için `_console.exe` çalıştırılabilir dosyasını kullanın). Yeni bir klonda önce projeyi bir kez içe
aktarın — ya editörde ya da `godot --headless --path . --import` komutuyla. Ayrıntılar: [Testler](testing.md).

## Sonraki adımlar

- [1.3.0 oyununu geçirme](migration-2.0.md): `NavigationMoverDrive` bağlantısını kurun ve kopyalanan demo dosyalarını
  güncelleyin.
- [Demonun kahramanını aktarma](integration.md#demonun-kahramanını-projenize-aktarma): kesin dosya listesi, en küçük
  test seviyesi ve doğrulama adımları.
- [Yapılandırmalar](configurations.md): varsayılan kurulumu yol kılavuzlu fare hareketi ve kamera takibiyle keşifle
  karşılaştırın.
- [Mimari](architecture.md): düğüm sorumlulukları ve fizik adımı başına veri akışı.
- [Proje kurulumu](project-setup.md): fizik katmanları, **Input Map** (Girdi Haritası) eylemleri ve isteğe bağlı demo
  ayarları.

---

*Bu sayfa Iso & Orbit 2.0.0 sürümüne karşılık gelir.*
