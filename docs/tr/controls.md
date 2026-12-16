<!-- translation of docs/en/controls.md @ 82e80c1709cf -->
# Kontroller

[← Belge dizini](index.md)

> Bu, [İngilizce orijinalin](../en/controls.md) çevirisidir; fark varsa İngilizce sürüm doğrudur.

Demoda fare ve klavye kullanılır. Fare düğmeleri **Sol tuş** (sol fare tuşu), **Orta tuş** (orta fare tuşu) ve
**Sağ tuş** (sağ fare tuşu) olarak gösterilir. Kontrolleri [Ayarlar (F10)](settings.md) penceresinden
değiştirebilirsiniz. Uygulama ayrıntıları için [Girdi](systems/input.md) sayfasına bakın.

Bu sayfadaki ve belgeler genelindeki tüm tuş ve fare atamaları **Project → Project Settings → Input Map** (Proje → Proje
Ayarları → Girdi Haritası) içindeki demo varsayılanlarını ifade eder. Oyun içi ipuçları, ayar etiketleri ve yükleme
ipuçları geçerli atamaları canlı olarak okur ve değiştirdiğinizde otomatik güncellenir (bkz.
[Metinlerdeki tuş adları](systems/ui.md#metinlerdeki-tuş-adları)).

| Girdi | Eylem |
|---|---|
| Zemine Sol tuşla tıklama | Engellerin etrafından bir navigasyon yolu boyunca o noktaya koşar; zeminde tıklama işaretçisi görünür |
| Etkileşimli nesneye Sol tuşla tıklama | Üzerine gelmek nesneyi vurgular ve imleci değiştirir; Sol tuşla tıklamak zemin işaretçisi koymadan navigasyon yolu boyunca yaklaşma konumuna yürür ve nesneyi etkinleştirir |
| Sol tuşu basılı tutma | İmlecin peşinden kesintisiz koşar; koşarken imleç gizlenir |
| Sol tuşu basılı tutup ardından Sağ tuşa basma | Koşarken etrafa bakma: fareyi hareket ettirmek kamerayı döndürürken kahraman rotasını korur. Fareyle yönlendirmeye dönmek için Sağ tuşu bırakın |
| Sağ tuşu basılı tutup ardından Sol tuşa basma (veya ikisi 0,2 sn içinde) | Kameranın ileri yönünde koşar ve kamerayla birlikte döner; A ve D çapraz ileri yönlendirir. Durmak için Sol tuşu (veya her iki tuşu herhangi bir sırayla) bırakın |
| Sağ tuş + fare | Kamerayı kahramanın etrafında döndürür; bırakıldığında imleç önceki konumuna döner |
| Orta tuş veya C | [Kamerayı kaydırma](systems/camera.md#kamerayı-kaydırma). İmleç başlangıç konumunda kalır. **Sol tuş basılı tutulsun** açıksa C + Sol tuş veya Orta tuş kullanın. |
| Sağ tuş + WASD | **Yana adım** veya **Dönüş** modunda kameraya göre hareket eder (aşağıya bakın). Durmak için tuşları veya Sağ tuşu bırakın |
| Fare tekerleği | Yakınlaştırmak için tekerleği yukarı, uzaklaştırmak için aşağı çevirin. Kamerayı kaydırırken de tekerleği kullanabilirsiniz. |
| Shift | Basılı tutulduğu sürece hızlı koşu (sprint) veya basınca aç/kapa (yapılandırılabilir). Yorgunluk açıkken dayanıklılık bitene kadar sürer (ekranın altındaki dayanıklılık çubuğu) |
| Space (Boşluk) | Zıplar |
| E | Etkin eylem istemini onaylar (ışınlanma platformunu kullanır, kolu çeker veya devriye NPC ile konuşur). İsteme Sol tuşla tıklamak da aynı işi yapar. Mod (**Fare ve tuş**, **Yalnızca fare** veya **Yalnızca tuş**) **Ayarlar (F10) → Kontroller** altından ayarlanabilir |
| F10 | **Ayarlar** penceresini açar veya kapatır (tek oyunculu oyunları ve boş oyun kurucuları duraklatır; Esc de kapatır). Başka oyuncuların bağlı olduğu çok oyunculuda dünya çalışmayı sürdürürken kahraman girdisi devre dışı kalır |
| Tab | Yalnızca ağ demosunda: kamerayı seviyenizdeki diğer oyuncular arasında ve tekrar kahramanınıza döndürür (başka bir oyuncuyu izlerken kontroller devre dışıdır; izlenen oyuncu seviyenizden ayrılınca kamera kahramanınıza döner) |
| F3 | Yalnızca ağ demosunda: ağ hata ayıklama panelini gösterir veya gizler (gidiş-dönüş süresi, kayıplar, trafik, ağ kopyaları, öngörüler ve komutlar; oyun kurucu ayrıca oyuncularını da listeler). Komut satırında `--net-debug` paneli baştan gösterir |

## Tıklama veya basılı tutma

Bir Sol tuş basışı, 0,2 sn (`hold_delay`) sonra tıklama veya basılı tutma olarak sınıflandırılır:

- **Sol tuşla tıklama (0,2 sn dolmadan bırakıldığında):** Fare bırakılmadan önce hareket etmiş olsa bile kahraman, basış
  anında örneklenen zemin noktasına bir navigasyon yolu boyunca koşar ve orada tıklama işaretçisi görünür. Hareket, tuş
  bırakıldığında başlar. İşaretçi varışta ya da bir basılı tutma veya hareket tuşları yolu iptal ettiğinde kaybolur.
- **Sol tuşu basılı tutma (0,2 sn'den uzun tutulduğunda):** Kahraman ilk basış noktasına dönmeden hemen imleci izlemeye
  başlar.

0,2 sn'lik bu aralıkta kahraman mevcut hareketini sürdürür, imleç yerinde kalır ve etkin kamera takibi kesintisiz devam
eder.

Sol tuşu basılı tutmanın kahramanı nasıl yönlendireceğini **Ayarlar (F10) → Kontroller → Basılı Sol tuş** bölümünden
seçin:

- **Doğrudan imlece** (varsayılan): Yol bulma olmadan doğrudan yönlendirme. Kahraman engeller boyunca kayar, rampalardan
  imlece doğru çıkar ve bırakıldığında yumuşakça frenler.
- **Yol boyunca noktaya**: İmlecin altındaki noktaya bir navigasyon yolu boyunca ilerler. Yükseklik geçişlerinin
  yakınında (rampa veya platform kenarı gibi) rota alternatif yollar arasında sıçrayabilir. Bırakıldığında kahraman son
  örneklenen noktaya kadar koşmayı tamamlar.

Sol tuş basılı tutulurken kamera — otomatik takip ya da Sağ tuşla etrafa bakma yoluyla — döndüğünde, imleç dünyayla
birlikte hareket ederek aynı zemin noktası üzerinde kalır ve kahraman rotasını korur (**Ayarlar (F10) → Kamera →
Kamera dönerken imleç hedefini korur**).

## Her iki tuş: ne zaman ne olur

Sağ tuş her zaman kamerayı döndürür. Kahramanı da yönlendirip yönlendirmeyeceği basma sırasına bağlıdır. Varsayılan
ayarlarla:

| Girdi sırası | Kahraman | Kamera |
|---|---|---|
| Sol tuşu basılı tutma | Doğrudan imlece doğru yönlenir | Mevcut açısında kalır (kamera takibi varsayılan olarak kapalıdır) |
| …ardından Sağ tuşu basılı tutup fareyi hareket ettirme | Mevcut rotasını korur (etrafa bakmak yönlendirmez; WASD bir şey yapmaz) | Kahramanın etrafında döner |
| …ardından Sol tuşu tutarken Sağ tuşu bırakma | Koşmayı sürdürür; gizli imleç hedef noktasında kalır ve fare hareketi yönlendirmeyi devralır | Bıraktığınız yerde kalır |
| …veya önce Sol tuşu bırakma | Yumuşakça frenler; Sağ tuş bırakıldığında imleç hedef noktasında yeniden belirir | Sağ tuş bırakılana kadar dönmeyi sürdürür |
| Sağ tuşu basılı tutup ardından Sol tuşa basma (veya ikisi 0,2 sn içinde) | Kameranın ileri yönünde koşar ve onunla birlikte döner; A ve D çapraz ileri yönlendirir | Fareyle döner |
| …ardından Sol tuşu tutarken Sağ tuşu bırakma | Fare hareket edene kadar kameranın rotasını korur; ardından imleç kahramanın 4 m önünden kontrolü devralır | Bıraktığınız yerde kalır |
| …ve fareyi oynatmadan tekrar Sağ tuşa basma | Kameranın ileri yönünde koşmayı sürdürür. Fare oynayıp imleç yönlendirmeyi devraldıktan sonra Sağ tuşa basmak bunun yerine etrafa bakmayı başlatır | Fareyle döner |
| Sol tuşu bırakma | Yaklaşık 0,25 sn içinde yumuşakça frenler. Sağ tuş ve W basılıysa Sağ tuş + WASD hemen devralır | — |
| İki tuşu herhangi bir sırayla bırakma (arada fare sabitken) | İmlece doğru dönmeden mevcut rotası boyunca durur | — |
| Sol tuşla tıklama, ardından Sağ tuşu basılı tutma | Tıklanan hedefe koşmayı sürdürür | Kahramanın etrafında döner |
| Sağ tuş + WASD | Hareket yönüne dönerek kameraya göre hareket eder | Fareyle döner |

Durmadan etrafa bakmaktan kamera yönünde koşmaya geçmek için Sağ tuşu basılı tutarken Sol tuşu bırakıp tekrar basın.

### Ayarlar neleri değiştirir

Aşağıdaki tüm seçenekler **Ayarlar (F10)** penceresinde parantez içinde gösterilen sekmededir:

- **Sol tuş ile koşarken Sağ tuş yalnızca kamerayı döndürür** (**Kontroller**), kapalı: Sol tuş + Sağ tuş basma
  sırasından bağımsız olarak kamera bakış yönünde yönlendirir. İmleçle yönlendirirken Sağ tuşa basmak kahramanı anında
  kameraya hizalar.
- **Kamera dönerken imleç hedefini korur** (**Kamera**), kapalı: Etrafa bakarken veya otomatik kamera takibi sırasında
  imleç ekranda sabit kalır; bu da kahramanın koşusunu kamera dönüşüyle birlikte büker.
- **Basılı Sol tuş → Yol boyunca noktaya** (**Kontroller**): Etrafa bakarken — ve sonrasında fare hareket edene kadar —
  hedef yeni açıdan imleç altına yeniden ışın atmak yerine (bu bir rampaya veya platforma çarpabilir) kahramana göre
  sabit kalır. Sol tuşu bırakmak kahramanın son hedef noktasına koşmayı tamamlamasını sağlar.
- **Basılı Sol tuş ile koşarken imleci gizle** (**Kontroller**), kapalı: Etrafa baktıktan sonra görünür imleç, kamera
  dönüşünün ardından dünya hedef noktasının ekran konumuna sıçrar.
- **Kamerayı koşu yönüne çevir**, **Koşarken kamera eğimini hizala** (dikey kamera açısı — pitch hizalaması) ve
  **Koşarken kamera yüksekliğini hizala** (**Kamera**): Kamera, imleçle yönlendirme veya tıklayarak hareket koşularının
  arkasına yumuşakça hizalanır; Sağ tuş basılıyken duraklar. Elle Sağ tuş dönüşünden (etrafa bakma dahil) sonra seçilen
  açı, kahraman durana veya Sol tuşla yeni bir hareket komutu (yeni bir noktaya tıklama ya da yeni bir basılı tutma)
  verilene kadar korunur. Sağ tuş basılı olduğu için Sağ tuş + WASD koşuları hiçbir zaman takip edilmez.
- **Sağ tuş + WASD** ve **Sol tuş + Sağ tuş + A/D** (**Kontroller**): Hareket tuşlarının nasıl davranacağını seçer
  (sonraki bölüme bakın).

## Sağ tuş ile kullanılan tuşlar

WASD yalnızca Sağ tuş basılıyken çalışır; Sağ tuş olmadan hiçbir etkisi yoktur. **Ayarlar (F10) → Kontroller** altında
**Sağ tuş + WASD** ve **Sol tuş + Sağ tuş + A/D** seçeneklerini birbirinden bağımsız yapılandırın; her biri **Kapalı**
ve iki hareket modu sunar:

| Girdi | Yana adım | Dönüş / Çapraz (varsayılan) |
|---|---|---|
| Sağ tuş + W | Kamera bakış yönünde ileri | Kamera bakış yönünde ileri |
| Sağ tuş + A / D | Kamera önüne bakarak yana doğru | Sola / sağa dönerek o yöne hareket eder |
| Sağ tuş + S | Kamera önüne bakarak geri geri (daha yavaş) | Geriye dönüp kameraya doğru koşar |
| İki tuş (W + A, S + D vb.) | Kamera önüne bakarak çapraz | Hareket yönüne dönerek çapraz |
| Sol tuş + Sağ tuş + A / D | Kamera önüne bakarak çapraz ileri | Hareket yönüne dönerek çapraz ileri |

Çapraz hareket tam hızda gerçekleşir. Düz geri yürüme varsayılan olarak %30 daha yavaştır (5,5 m/sn yerine 3,85 m/sn;
**Ayarlar (F10) → Kontroller → Geri yürürken (S) yavaşlama**). Çapraz geri hareket orantılı biçimde yavaşlar (**Yana
adım** modunda S + D %21 daha yavaştır), saf yan harekette ise hız cezası yoktur. **Dönüş** modu gidiş yönüne baktığı
için geri yavaşlama yalnızca **Yana adım** modunda uygulanır.

Durduktan sonra kahraman, bir sonraki Sol tuşla tıklama veya basılı tutma onu yeni koşu yönüne çevirene kadar bakış
yönünü korur.

Tuş modlarından birini **Kapalı** yapmak, kontrol ipuçlarındaki ilgili satırı da gizler. Fare tuşları ve klavye
geçişleri için bkz. [Her iki tuş: ne zaman ne olur](#her-iki-tuş-ne-zaman-ne-olur).

WASD, ABD QWERTY düzenindeki fiziksel tuş konumlarına atanmıştır; HUD etiketleri ise etkin klavye düzeninizi gösterir
(örneğin AZERTY'de ZQSD). Atamaları **Project → Project Settings → Input Map** (Proje → Proje Ayarları → Girdi Haritası)
bölümünde düzenleyin; demoda oyun içi tuş yeniden atama menüsü yoktur.

## Kamera

- **Yörünge dönüşü:** Sağ tuşu basılı tutup fareyi hareket ettirin. **Ayarlar (F10) → Kamera → Sağ tuş kamerayı yukarı
  ve aşağı eğer** etkinse (varsayılan olarak kapalıdır) dikey fare hareketi dikey kamera açısını (pitch) da ayarlar.
- **Yakınlaştırma:** Mesafeyi ve pitch açısını birlikte değiştirmek için fare tekerleğini yukarı veya aşağı kaydırın.
  Orta noktanın altında pitch hızla yataylaşır, böylece ileriyi daha uzak görebilirsiniz.
- **Takip** (varsayılan olarak kapalıdır): **Ayarlar (F10) → Kamera** altında **Kamerayı koşu yönüne çevir**,
  **Koşarken kamera eğimini hizala** ve **Koşarken kamera yüksekliğini hizala** seçeneklerini etkinleştirin. Sağ tuş
  basılıyken takip duraklar; Sol tuşla tıklamalar takibi kesmez. Elle Sağ tuş dönüşünden (etrafa bakma dahil) sonra
  kamera, kahraman durana veya yeni bir Sol tuş hareket komutu verilene kadar seçtiğiniz açıyı korur; böylece frenlerken
  veya tıklanan yolu bitirirken asla geri savrulmaz. Sağ tuş + WASD koşuları hiçbir zaman takip edilmez.
- **Engeller:** Kamera kolu kameranın arkasındaki duvar, dağ ve çatılarda durur ve isteğe bağlı olarak bir engel
  kahramanı gizlediğinde yaklaşabilir. Engellerin arkasında kahraman konturlu bir siluet olarak görünür.

Ayrıntılar: [Kamera](systems/camera.md).

## Eylem istemleri ve ışınlanma platformları

Işınlanma platformları ve kullanılabilir nesneler ekranın altındaki tek bir eylem istemini paylaşır. Tetikleme alanları
örtüştüğünde önce en yüksek öncelikli, sonra en yakın alan gösterilir; oradan çıkınca sıradaki gösterilir. E tuşuna
basmak veya isteme Sol tuşla tıklamak yalnızca görüntülenen eylemi onaylar. Çayırdaki doğuş noktasının yakınında kol
"Kolu çek" istemini gösterir: mangalı yakmak için bir kez, söndürmek için tekrar kullanın.

Kadim Çember yanındaki parlayan ışınlanma platformu Issız Ada'ya götürür; adadaki eşleşen platform ise Yeşil Vadi'ye
döner. Bir platformun üzerine çıkmak "E Işınlan: …" istemini gösterir; inmek istemi gizler. E tuşuna basın (platforma
hızlı koşuyla çıktıktan sonra Shift basılıyken de çalışır) veya isteme Sol tuşla tıklayın: kahraman ayaklarından
yukarı doğru ışığa karışarak çözülür, ardından yükleme ekranı geçişi örter ve kahraman eksiksiz olarak, kamera
arkasında ve kontroller yeniden açık hâlde hedef platformun yanında belirir. Geçiş boyunca basılı tutulan Sol tuş
tekrar basılana kadar yok sayılır; basılı Sağ tuş + WASD tuşları veya Shift hemen devam eder. Ayrıntılar:
[Seviyeler](systems/levels.md).

## Hızlı koşu ve zıplama

- **Hızlı koşu:** Shift basılı tutulurken ve kahraman hareket hâlindeyken 1,5× daha hızlı koşar. Yorgunluk açıkken dolu
  bir dayanıklılık çubuğu 5 sn sürer; tükendiğinde kahraman dayanıklılık %30 seviyesine dönene kadar normal hıza düşer,
  ardından Shift hâlâ basılıysa otomatik olarak yeniden hızlı koşmaya başlar. Yerinde dururken Shift basılı tutmak
  dayanıklılık harcamaz. Aç/kapa modunda (**Ayarlar (F10) → Karakter → Shift**), Shift tuşuna basmak hızlı koşuyu açar
  veya kapatır; tükenme de hızlı koşuyu kapatır.
- **Zıplama:** 1 m yüksekliğe zıplamak için Space tuşuna basın. Zıplama arabelleği, yere inmeden kısa süre önce yapılan
  basışı tetikler; kenardan ayrıldıktan sonraki zıplama payı (coyote time) ise bir kenardan ayrıldıktan hemen sonra
  zıplamaya izin verir. Kenar koruması, kenardan bilinçli bir zıplamayı asla engellemez.

Ayrıntılar: [Hareket](systems/locomotion.md).

---

*Bu sayfa Iso & Orbit 2.0.1 sürümüne karşılık gelir.*
