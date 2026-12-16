<!-- translation of docs/en/systems/input.md @ 953ad657409c -->
# Girdi

[← Belge dizini](../index.md)

> Bu, [İngilizce orijinalin](../../en/systems/input.md) çevirisidir; fark varsa İngilizce sürüm doğrudur.

Oyuncu girdisini hareket ve eylem komutlarına iki düğüm çevirir. Hiçbiri gövdeyi doğrudan hareket ettirmez.

- `PointClickMoveInput`: Sol tuş, Sağ tuş ve Sağ tuş + WASD → `NavigationMover.move_to()`, `steer()` ve `stop()`.
- `CharacterActionInput`: Shift ve Space (Boşluk) → `GroundCharacter.sprint_requested` ve `jump()`.

Her ikisi de `player.tscn` yerine oynanabilir kahraman sahnesinde (`gdscript/player/playable_hero.tscn`) yer alır;
böylece aynı karakter sahnesi yapay zekâ tarafından da sürülebilir. Oyuncuya dönük genel bakış için
[Kontroller](../controls.md) sayfasına bakın. Hazır kahramanı başka bir projeye kopyalamak için
[Demonun kahramanını projenize aktarma](../integration.md#demonun-kahramanını-projenize-aktarma) kılavuzunu izleyin;
hazır ayar bileşimleri için [Yapılandırmalar](../configurations.md) sayfasına bakın.

## PointClickMoveInput

| Girdi | Komut |
|---|---|
| Zemine Sol tuşla tıklama | `move_to(point)`: kameradan `ground_mask` katmanlarına karşı bir fizik ışını gönderir |
| Sol tuşu basılı tutma | `hold_mode` ayarına göre imlece doğru `steer()` veya imleç altındaki zemin noktasına `move_to()` |
| Önce Sağ tuş, sonra Sol tuş basılı tutma (veya ikisi `hold_delay` içinde) | Kameranın ileri yönü boyunca `steer()`; A ve D çapraz ileri yönlendirir (`keys_with_camera_steer`) |
| Önce Sol tuş, sonra Sağ tuş basılı tutma | Yeni komut yok: Sol tuşu basılı tutma hedefi boyunca yönlendirmeyi sürdürürken Sağ tuş kamerayı döndürür (`look_around_while_held`) |
| Sağ tuş + WASD | Kameraya göre `SIDESTEP` veya `TURN` kipinde `steer()` (`keys_with_camera`); bırakıldığında `stop()` |

Her fizik adımındaki (physics tick) komut önceliği tek bir yerde (`_physics_process()`) belirlenir: etkin bir Sol tuşu
basılı tutma önceliklidir; aksi hâlde karakteri Sağ tuş + WASD yönlendirir. Bu nedenle Sağ tuş ve W hâlâ basılıyken Sol
tuşu bırakmak karakteri durdurmaz; Sağ tuş + W hemen devralır.

Tersine, Sol tuş + Sağ tuş koşusu sırasında Sağ tuşu bırakmak kameranın ileri rotasını korur (`keep_camera_course`).
`cursor_takeover_delay` (0,2 sn; el yörünge dönüşünü tamamlarken yanlışlıkla devralmayı önler) geçtikten sonra fare 8
pikselden fazla hareket ettiğinde, karakterin rotası boyunca 4 m ilerisindeki bir nişan noktasından başlayarak imleç
kontrolü devralır. O ana kadar Sol tuşu bırakmak o rota boyunca yumuşakça frenler; böylece Sol tuş ve Sağ tuşu hangi
sırayla bırakırsanız bırakın karakter eski bir imleç konumuna aniden dönmeden durur. `keep_camera_course` değeri `false`
olduğunda, Sağ tuş bırakılır bırakılmaz imleç yörünge öncesi ekran konumundan kontrolü hemen devralır ve bu da karakteri
keskin biçimde döndürebilir.

### Koşarken etrafa bakma

Sol tuşu basılı tutma imlece doğru yönlendirmeyi zaten yaparken Sağ tuşa basmak yalnızca kamerayı döndürür
(`look_around_while_held` varsayılan olarak `true`): oyuncu hareketi kameraya devretmek değil, etrafa bakmak ister.
Devre dışı bırakıldığında Sağ tuşa basmak karakteri anında kameranın ileri yönüne çevirir; otomatik kamera takibi
kapalıyken bu, oyuncunun koşmak istediği yön nadiren olur. Basış sırası Sağ tuşa basıldığı anda yakalanır:

- **İmleç yönlendirmesi sırasında (Sol tuş `hold_delay` süresini aşarak basılı tutulurken):** Etrafa bakma kipi — Sağ
  tuş yalnızca kamerayı döndürür.
- **Sol tuş basılı tutmaya dönüşmeden önce (`hold_delay`, 0,2 sn içinde) veya önce Sağ tuşa basıldığında:** Kameranın
  ileri yönü boyunca kamera yönlendirmeli koşu.
- **Sağ tuş bırakıldıktan sonra kamera rotasını hâlâ koruyan bir Sol tuşu basılı tutma sırasında
  (`keep_camera_course`):** Kamera yönlendirmeli koşuya geri döner. Fare hareket edip imleç yönlendirmesi devraldıktan
  sonra bir sonraki Sağ tuş basışı bunun yerine etrafa bakma kipine girer.

Bu davranış, `camera_steer_action` eyleminin kamerayı `OrbitCameraRig.rotate_action` üzerinden döndürdüğünü varsayar
(her ikisi de varsayılan olarak `camera_rotate`), dolayısıyla Sağ tuş sırasında fare hareketi imleç hedefini
kaydırmaz. Farklı bir eylem veya `camera_steer_action` ile dönmeyen bir kamera kullanıyorsanız `look_around_while_held`
değerini `false` yapın. Etrafa bakarken kontrol Sol tuşu basılı tutmada kaldığı için WASD tuşlarının etkisi olmaz.

Etrafa bakarken yönlendirme ham fare hareketini izlemez: karakterin ayaklarına göre zemin nişan noktasını izler
(`keep_aim_on_camera_turn` ile aynı mekanizma). `STEER` kipinde, fare kamerayı döndürürken karakter o zemin noktasına
doğru koşar. Sağ tuş bırakıldığında gizli imleç o noktaya döner ve fare hareketi yönlendirmeyi sürdürür. Geniş bir
yörünge dönüşü nişan noktasını ekran dışına taşırsa, pencere kenarında ani bir dönüşü önlemek için bileşen noktayı aynı
yön boyunca yakına çeker.

`FOLLOW_POINT` kipinde hedef, etrafa bakma sırasında ve sonrasında fare hareket edene kadar (`cursor_takeover_delay`
sonrasında 8 pikselden fazla, `keep_camera_course` ile uyumlu) karakterin ayaklarına göre sabit kalır; böylece karakter
erken varmak yerine yönünü korur. Aynı zemin alanı üzerinde yeni bir kamera açısından yeniden ışın atmak araya giren bir
rampaya veya platforma çarpabilir. Basılı tutma ayaklara zaten ulaştıysa korunacak bir sapma yoktur ve karakter yerinde
kalır. Sağ tuş bırakıldıktan sonra, bir engel gizlemediği sürece imleç yeni açıdan korunan noktaya nişan alır.

Sağ tuş hâlâ kamerayı döndürürken Sol tuş bırakılırsa, gizli imleç Sağ tuş bırakıldığı anda kamera düzeneğinin yörünge
öncesinden geri getirdiği yerde değil, korunan nişan noktasının üzerinde yeniden belirir.

`keep_aim_on_camera_turn` değeri `false` olduğunda imleç ekranda sabit kalır ve kamerayı döndürmek otomatik kamera
takibinde olduğu gibi koşuyu kamerayla birlikte döndürür (90° dönüş koşuyu 90° döndürür). Durmadan etrafa bakmadan
kamera yönlendirmeli koşuya geçmek için Sağ tuşu basılı tutarken Sol tuşu bırakıp yeniden basın.
`look_around_while_held` değeri `false` iken hem Sol tuşu hem Sağ tuşu basılı tutmak, basış sırasından bağımsız olarak
kamera görünümü boyunca yönlendirir.

### Tıklama mı, basılı tutma mı

Sol tuş basışı (`move_action`), `hold_delay` (0,2 sn) sonrasında basılı tutmaya dönüşür. Bu gecikme dolana kadar
karakter mevcut durumunu (durmayı veya süren hareketini) korur; ne tıklama işaretçisi ne de yeni bir yol görünür.

- **`hold_delay` dolmadan bırakıldığında (tıklama):** İmleç sonradan hareket etmiş olsa bile karakter, Sol tuşa
  basıldığı anda örneklenen zemin noktasına bir navigasyon yolu boyunca koşar. `destination_picked(point)` tetiklenir ve
  karakter varana ya da bir basılı tutma veya hareket tuşu yolu iptal edene kadar tıklama işaretçisini gösterir.
- **`hold_delay` süresini aşarak basılı tutulduğunda (basılı tutma):** `hold_started` tetiklenir ve karakter, önce basış
  noktasına dönmeden anında imleci izlemeye başlar. Basış anında bir yol örneklemek, karakteri yakındaki engellerin
  etrafından dolaşacak şekilde döndürmeye başlayabilir ve bu da imleçten uzağa bakmasına yol açabilir.

Tıklama algılaması Sol tuşun bırakılmasını beklediği için tıklama, basış anına kıyasla yaklaşık 0,1 sn daha geç başlar.
`hold_delay` sırasında imleç farenin taşıdığı yerde kalır ve otomatik kamera takibi kesintisiz sürer. Basış basılı
tutmaya dönüştüğünde yönlendirme o anki imleç konumundan başlar. `hold_pending_changed(true)` bu bekleme penceresini
bildirir ve `hold_pending_changed(false)` sonlandırır; oynanabilir kahraman sahnesi bu sinyale bağlanmaz.
`hold_pending_changed` sinyalini `OrbitCameraRig.set_follow_paused()` yöntemine bağlamayın (1.3.0 öncesi sürümlerde
olduğu gibi): her tıklama etkin bir kamera takip dönüşünü duraklatıp yeniden başlatır.

Sol tuşa basıldığında Sağ tuş (`camera_steer_action`) zaten basılıysa tıklama algılaması atlanır ve karakter anında
kameranın ileri yönüne yönlendirilir.

### Basılı tutma kipleri

`hold_mode` (**Ayarlar (F10) → Kontroller → Basılı Sol tuş**):

- `STEER` (varsayılan): Yol bulma olmadan doğrudan imlece doğru yönlendirir. Karakter engeller boyunca kayar ve imlece
  doğru rampalardan çıkar. `steer_dead_zone` (karakterin çevresinde 0,5 m) içinde, küçük imleç hareketlerinden doğan
  titremeyi önlemek için yönlendirme doğrultusu kilitlenir. Sol tuşu bırakmak yumuşakça frenleyerek durdurur.
- `FOLLOW_POINT`: İmlecin altındaki zemin noktasına bir navigasyon yolunu izler. İmleç hareket ettikçe yol yeniden
  kurulur; dolayısıyla yükseklik değişimlerinin yakınında (rampa veya platform kenarı gibi) rota alternatif yollar
  arasında geçiş yapabilir. Sol tuşu bırakmak karakterin son örneklenen noktaya koşuyu tamamlamasını sağlar ve
  `destination_picked(point)` yayar. `stop_on_release` değeri `true` olduğunda Sol tuşu bırakmak bunun yerine olduğu
  yerde frenler; kısa Sol tuşla tıklamalar seçilen noktaya koşmayı sürdürür. Yol bulunamazsa hareket yönlendiricisi
  doğrudan düz harekete düşer ve kısmi bir yol istenen noktadan önce durabilir (bkz.
  [Hareket](locomotion.md#navigationmover)).

### Sağ tuşla kullanılan tuşlar

Hareket tuşları (varsayılan olarak WASD) yalnızca kamera fareyle dönerken ve imleç yakalanmışken, yani Sağ tuş
(`camera_steer_action`) basılı tutulduğunda etkindir. Sağ tuş olmadan WASD'nin etkisi yoktur. **Inspector**
(Denetleyici) → **Keys** altında yalnızca Sağ tuş (`keys_with_camera`) ve Sol tuş + Sağ tuş birlikte
(`keys_with_camera_steer`) için `OFF`, `SIDESTEP` veya `TURN` seçeneklerini ayrı ayrı belirleyin.

| Girdi | `SIDESTEP` | `TURN` |
|---|---|---|
| Sağ tuş + W | Kamera görünümü boyunca ileri | Kamera görünümü boyunca ileri |
| Sağ tuş + A / D | Yüz kameranın ilerisine dönük yana adım | Sola / sağa döner ve o yöne hareket eder |
| Sağ tuş + S | Yüz kameranın ilerisine dönük geri geri (daha yavaş) | Arkasını döner ve kameraya doğru koşar |
| İki tuş (W + A, S + D vb.) | Yüz kameranın ilerisine dönük çapraz | Yüz hareket yönüne dönük çapraz |
| Sol tuş + Sağ tuş + A / D | Yüz kameranın ilerisine dönük çapraz ileri | Yüz hareket yönüne dönük çapraz ileri |

Her iki özellik de betikte varsayılan olarak `SIDESTEP` değerindedir; demo ve `playable_hero.tscn` her ikisini de `TURN`
olarak geçersiz kılar. `keys_with_camera_steer` değerini `OFF` yapmak Sol tuş + Sağ tuş hareketi sırasında A ve D
tuşlarını devre dışı bırakır; Sol tuş + Sağ tuş ise kamera görünümü boyunca yönlendirmeyi sürdürür. Sol tuş + Sağ tuş
yönlendirmesinin kendisini devre dışı bırakmak için `camera_steer_action` temizlenmelidir; bu, etrafa bakmayı ve Sağ tuş
+ WASD hareketini de devre dışı bırakır.

Çapraz hareket tam koşu hızını kullanır. Geri hareket daha yavaştır: `NavigationMover`, hızı hareket yönünün bakış
vektörüne ne kadar zıt olduğuna göre ölçekler (bkz. [Hareket](locomotion.md#navigationmover)). `SIDESTEP` kipinde
`PointClickMoveInput`, kameranın ileri yönünü `steer(direction, facing)` çağrısının `facing` argümanı olarak geçirir.
Durduktan sonra karakter, bir Sol tuşla tıklama veya basılı tutma onu yeni koşu yönüne çevirene kadar o bakış yönünü
korur.

Hareket tuşlarını veya Sağ tuşu bırakmak karakteri yumuşakça frenler. Yalnızca Sağ tuşu (hareket tuşları olmadan) basılı
tutmak tıklayarak hareket yolunu iptal etmez; böylece tıklanan bir noktaya koşarken kamerayı döndürebilirsiniz. Sağ
tuşla birlikte herhangi bir hareket tuşuna basmak o yolu iptal eder ve tıklama işaretçisini soldurur. Hareket tuşları,
**Project → Project Settings → Input Map** (Proje → Proje Ayarları → Girdi Haritası) içindeki fiziksel tuş konumuna
bağlı `move_forward`, `move_back`, `move_left` ve `move_right` eylemlerini okur (bkz.
[Proje yapılandırması](../project-setup.md#girdi-eylemleri)).

### Sol tuşu basılı tutarken imleç davranışı

**İmleci gizleme (`hide_cursor_while_held`, varsayılan olarak açık).** Kısa tıklamalarda imleç görünür kalır.
`hold_delay` süresi aşılınca imleç gizlenir ve tuş bırakılınca nişan konumuna döner. macOS'ta `MOUSE_MODE_CAPTURED`
sistem imlecini pencerenin merkezinde tutar. Göreli fare hareketi karakteri yönlendirir. Diğer platformlarda
`MOUSE_MODE_CONFINED_HIDDEN` kullanılır. Kamerayı döndürdükten sonra sol tuş basılıyken sağ tuşu bıraktığınızda imleç
gizli kalır ve karakteri yeniden yönlendirebilirsiniz. Oyun duraklatılınca imleç hemen görünür. Pencere veya uygulama
odağı kaybettiğinde tuşa basma işlemi de iptal edilir. `is_cursor_hidden()` bu bileşenin imleci gizleyip gizlemediğini
bildirir.

**macOS'ta görünür imleç.** `hide_cursor_while_held` kapalıyken demo oyun imlecini nişan noktasında çizer ve sistem
işaretçisini yakalanmış durumda tutar. Böylece macOS tam ekran modunda bile Dock ve pencere kenarları imleci
değiştirmez. Nişan noktası, okun tamamının sığdığı yerde durur. Sol tuşu bırakınca sistem işaretçisi nişan noktasına
döner. İmleci çizecek bir bileşen yoksa görünür işaretçi serbest kalır.

**Nişan takibi (`keep_aim_on_camera_turn`, varsayılan olarak `true`):** Sol tuş basılıyken yönlendirme doğrultusu
imlecin ekran konumundan alınır. İmleç ekranda sabit dururken kamera dönerse imlecin altına farklı bir zemin noktası
gelir; bu da karakterle kameranın daireler çizerek birbirini kovalamasına yol açar. Sol tuş basışı basılı tutmaya
dönüştüğünde bu seçenek nişan noktasını dünyayla birlikte taşır; böylece kamera dönerken (hem otomatik takipte hem de
Sağ tuşla etrafa bakarken) karakter sabit bir rota izler. Fareyi hareket ettirmek normal biçimde yönlendirmeyi sürdürür.
Basılı tutma başlamadan önceki `hold_delay` sırasında imlece dokunulmaz.

`keep_aim_on_camera_turn` değeri `false` iken yönlendirme bir direksiyon gibi davranır: imleci sağda tutmak, imleç tam
önüne gelene kadar karakteri sağa kıvırır. İmleç ışınlamasına izin vermeyen platformlarda (Wayland gibi), görünür imleç
yerinde kalırken koşu yönü yine de korunur.

İmleç ayarı, kamera işlenen kare için güncellendikten sonra `_process()` içinde çalışır (`process_priority = 1`, kamera
düzeneğinin `0` değerine karşılık). `PointClickMoveInput`, `Camera3D` düğümünü doğrudan okur ve `OrbitCameraRig`
düğümüne bağımlılığı yoktur.

### Özellikler

| Grup | Özellik | Varsayılan | Anlam |
|---|---|---|---|
| | `mover` | — | Komut verilecek `NavigationMover` (gerekli) |
| | `camera` | — | Işın atımları ve bakış yönleri için `Camera3D`; boşsa çerçevenin etkin kamerasını kullanır |
| | `move_action` | `move_to_cursor` | Sol tuşla tıklama ve basılı tutma eylemi |
| | `hold_mode` | `STEER` | Sol tuş basılıyken davranış (`STEER` veya `FOLLOW_POINT`) |
| | `keep_aim_on_camera_turn` | `true` | Kamera dönerken nişanı aynı zemin noktası üzerinde tutar |
| | `hide_cursor_while_held` | `true` | Etkin bir Sol tuşu basılı tutma sırasında imleci gizler |
| | `camera_steer_action` | `camera_rotate` | Kamera yönlendirmeli koşu, etrafa bakma ve Sağ tuş + WASD için Sol tuşla eşleşen eylem. Temizlemek üçünü de devre dışı bırakır |
| | `look_around_while_held` | `true` | İmleç yönlendirmesi sırasında Sağ tuşa basmak rotayı koruyarak yalnızca kamerayı döndürür; `false` herhangi bir sırada kamera görünümü boyunca yönlendirir |
| | `keep_camera_course` | `true` | Sol tuş + Sağ tuş sırasında Sağ tuş bırakıldıktan sonra fare hareket edene kadar kamera rotasını korur, ardından karakterin önünden yönlendirmeyi sürdürür; `false` önceki imleç konumundan hemen devreder |
| | `cursor_takeover_delay` | 0,2 sn | Fare hareketinin `keep_camera_course` koşusunu devralabilmesi için Sağ tuş bırakıldıktan sonraki en az bekleme süresi |
| | `ground_mask` | katman 1 | Sol tuşla tıklama ışınlarının çarpacağı fizik katmanları. Karakterler katmanını (katman 2) ve görünmez sınırları (katman 4) hariç tutun |
| | `hold_delay` | 0,2 sn | Sol tuş basışının basılı tutmaya dönüşme süresi |
| | `steer_dead_zone` | 0,5 m | `STEER`: karakterin çevresinde yönlendirme doğrultusunun kilitli kaldığı yarıçap |
| | `stop_on_release` | `false` | `FOLLOW_POINT`: son noktaya kadar yolu tamamlamak yerine Sol tuş bırakıldığında hemen frenler |
| | `ray_length` | 1000 m | En fazla kamera ışın uzunluğu |
| **Keys** | `keys_with_camera` | `SIDESTEP` (demoda `TURN`) | Sağ tuş + WASD kipi (`OFF`, `SIDESTEP` veya `TURN`) |
| **Keys** | `keys_with_camera_steer` | `SIDESTEP` (demoda `TURN`) | Sol tuş + Sağ tuş + A/D kipi (`OFF`, `SIDESTEP` veya `TURN`) |
| **Keys** | `move_forward_action` … `move_right_action` | `move_forward` … `move_right` | Hareket tuşlarının **Input Map** (Girdi Haritası) eylemleri |

`ground_mask`, Sol tuş ışınları için fiziksel çarpıştırıcıları süzerken `NavigationMover.navigation_layers` yürünebilir
navigasyon bölgelerini süzer; bunlar bağımsız maskelerdir. Tıklamaların engelleyici hacimler yerine zemine düşmesi için
karakterleri ve görünmez sınırları her zaman `ground_mask` dışında bırakın.

Tablo, demonun `TURN` geçersiz kılmalarını belirterek betik varsayılanlarını listeler. Demoda `SettingsApplier`,
başlangıçta kaydedilmiş `user://settings.cfg` değerlerini `hold_mode`, `hide_cursor_while_held`, her iki tuş kipi,
`look_around_while_held` ve `keep_aim_on_camera_turn` özelliklerine uygular. `SettingsApplier` olmadan tek başına
kullanılan bir `playable_hero.tscn` kopyası sahnede tanımlanan değerlerini kullanır.

### Sinyaller, sorgular ve iptal

| Üye | Tür | Anlam |
|---|---|---|
| `destination_picked(point)` | Sinyal | Sol tuşla tıklama bir zemin noktası seçtiğinde veya `FOLLOW_POINT` kipinde Sol tuş bırakıldığında (`stop_on_release` değeri `false` iken) yayılır |
| `hold_started` | Sinyal | Sol tuş basışı `hold_delay` süresini aştığında (veya Sağ tuş basılıyken hemen başladığında) yayılır |
| `hold_ended` | Sinyal | Etkin bir basılı tutma sona erdiğinde yayılır: Sol tuş bırakıldığında, `cancel()` yoluyla veya bırakma görülmeden yeni bir Sol tuş basışı geldiğinde (iki fizik adımı arasında bir bırakma ve bir basış). Her `hold_started` kendi `hold_ended` sinyalini alır |
| `hold_pending_changed(pending)` | Sinyal | Sol tuşa basılıp `hold_delay` beklenirken `true`, tıklama, basılı tutma veya iptal olarak sonuçlandığında `false` ile yayılır |
| `run_requested` | Sinyal | Oyuncu girdisi yeni hareket komutu başlattığında yayılır: yeni bir noktaya tıklama, yeni bir basılı tutma veya dururken Sağ tuş + WASD ile hareket başlatma. Mevcut hedefe tıklamada ya da Sağ tuş + WASD bırakılan bir basılı tutmayı devraldığında yayılmaz. `playable_hero.tscn` içinde `CameraRig.end_follow_wait()` yöntemine bağlıdır (bkz. [Kamera](camera.md#takip-kipi)) |
| `hold_steer_changed(steer)` | Sinyal | Basılı tutarak koşuyu neyin yönlendirdiği değiştiğinde yayılır (`get_hold_steer()`): bir basılı tutma başlar veya biter, bu sırada Sağ tuşa basılır veya bırakılır ya da imleç kameranın rotasını devralır. `hold_started` ve `hold_ended` sinyallerinden sonra gelir |
| `is_holding()` | Sorgu | Etkin bir Sol tuşu basılı tutma sürerken (`hold_started` ile `hold_ended` arasında) `true` döndürür |
| `get_hold_steer()` | Sorgu | Basılı tutarak koşuyu şu anda neyin yönlendirdiği (`HoldSteer`): `NONE` (basılı tutma yok; basış `hold_delay` süresini beklerken de), `CURSOR` (koşu imleci izler), `CAMERA` (Sağ tuş önce basılı tutuldu, basış basılı tutmaya dönmeden önce basıldı ya da `look_around_while_held` kapalıyken basılı tutma sırasında basıldı; Sağ tuş bırakıldıktan sonra fare kameranın rotasını devralana kadar), `LOOK_AROUND` (imlecin peşinden koşarken basılan Sağ tuş yalnızca kamerayı döndürür). Koşunun kendisi de aynı yanıta göre yönlendirilir |
| `is_cursor_hidden()` | Sorgu | Bu bileşen şu anda imleci gizliyorsa `true` döndürür |
| `click_filter` | Özellik | Bir Sol tuş basışında her şeyden önce çağrılan isteğe bağlı `Callable(screen_position: Vector2) -> bool`; `true` döndürmesi basışı alır (zemin işaretçisi yok, basılı tutma yok). `ClickToInteract` etkileşimli nesneleri seçmek için bunu ayarlar |

`cancel()` çağrısı, `PointClickMoveInput` tarafından yönetilen etkin basış veya basılı tutmaları sıfırlar:

- `hold_delay` içindeki bekleyen bir Sol tuş basışı atılır ve bırakıldığında `destination_picked(point)` yaymaz.
- Etkin Sol tuşu basılı tutma yönlendirmesi (`FOLLOW_POINT` dâhil, son noktaya koşmaya devam etmeden) ve Sağ tuş + WASD
  yönlendirmesi yumuşakça frenleyerek durur; etkin bir basılı tutma varsa `hold_ended` yayar.
- Bileşen imleci gizlediyse imleç son nişan konumunda yeniden belirir.
- Basılı kalmaya devam eden bir Sol tuş, yeniden basılana kadar yoksayılır; Sağ tuş + WASD tuşları her fizik adımında
  sorgulanır ve kontroller etkin kaldığı sürece hemen devam eder.
- Zaten sürmekte olan bir tıklayarak hareket yolu `NavigationMover` düğümüne aittir ve `NavigationMover.stop()` veya
  `NavigationMover.halt()` çağrılana kadar sürer. `PlayableHero`, ışınlanmadan önce ve `controls_enabled` değeri `false`
  yapıldığında `cancel()` yöntemini otomatik olarak çağırır.

Başlangıçta `PointClickMoveInput`, yapılandırılan her eylemin **Input Map** (Girdi Haritası) içinde bulunup
bulunmadığını denetler ve her eksik eylem için bir kez hata günlüğe yazar. Eksik eylemler sonrasında atlanır ve yeni
hata oluşmaz; yalnızca bazı hareket tuşları eksikse kalan tuşlar çalışmayı sürdürür. `CharacterActionInput` ve
`OrbitCameraRig` de aynı kuralı izler.

## CharacterActionInput

| Özellik | Varsayılan | Anlam |
|---|---|---|
| `character` | — | Komut verilecek `GroundCharacter` |
| `sprint_action` | `sprint` | Shift |
| `jump_action` | `jump` | Space |
| `sprint_mode` | `HOLD` | `HOLD`: Shift basılı tutulduğu sürece hızlı koşu (sprint). `TOGGLE`: hızlı koşuyu açmak için bir kez, kapatmak için tekrar basın; dayanıklılık tükendiğinde otomatik kapanır ve dayanıklılık toparlandıktan sonra kapalı kalır |

`CharacterActionInput` yalnızca istekleri iletir; dayanıklılığın hızlı koşuya izin verip vermediğine ve zıplamanın
mümkün olup olmadığına `GroundCharacter` karar verir. `GroundCharacter` düğümünden bir fizik önceliği önce çalışır
(`process_physics_priority = -1`); böylece basış ve bırakışlar fazladan bir adım gecikme olmadan gövdeye ulaşır.
`is_sprint_toggled()`, geçerli `TOGGLE` durumunu döndürür.

### Shift takılı kalmaz

`HOLD` kipinde hızlı koşu durumu her fizik adımında okunur; bu nedenle Shift'i bırakmak normalde hızlı koşuyu anında
sonlandırır. Ara sıra bir tuş bırakma olayı editörün gömülü **Game** (Oyun) sekmesinde kaybolabilir veya işletim sistemi
tarafından yakalanabilir. `sprint_action` eylemine bağlı tüm tuşlar değiştirici tuş olduğunda (Shift, Ctrl, Alt veya
Meta), `CharacterActionInput` takılı kalmış bir hızlı koşu durumunu temizlemek için sonraki fare ve klavye olaylarındaki
değiştirici bayraklarını çapraz denetler. Mevcut atamalar dinamik olarak sorgulandığı için çalışma zamanı tuş yeniden
atamaları da kapsanır; değiştirici olmayan hızlı koşu tuşları standart eylem sorgulamasına dayanır.

---

*Bu sayfa Iso & Orbit 2.0.0 sürümüne karşılık gelir.*
