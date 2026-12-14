<!-- translation of docs/en/systems/ui.md @ 080f061aae8d -->
# Arayüz

[← Belge dizini](../index.md)

> Bu, [İngilizce orijinalin](../../en/systems/ui.md) çevirisidir; fark varsa İngilizce sürüm doğrudur.

Duraklatılabilir pencere yığını (`UiRoot` / `UiScreen`), demo ayarlar sistemi ve penceresi, HUD bileşenleri, tema
çeşitleri ve canlı tuş adı yerleştirmeli dinamik yerelleştirme.

## Pencereler: UiRoot ve UiScreen

`UiRoot` (`CanvasLayer`, `addons/iso_orbit/ui_screens/ui_root.gd`; demoda `gdscript/ui/ui_root.tscn` olarak
örneklendirilir), katman pencerelerini bir yığın olarak yönetir:

- `open(scene)` yığına bir pencere ekler, `close_top()` en üstteki pencereyi kapatır ve `toggle(scene)` o pencere
  açıksa kendisini (ve üstündekileri) kapatır, değilse açar. Esc (`ui_cancel`) en üstteki pencereyi kapatır; F10
  (`toggle_settings`) `settings_screen` penceresini açıp kapatır.
- Herhangi bir pencere açıkken ve `pause_game` değeri `true` iken, `UiRoot` sahne ağacını duraklatır ve fare imlecini
  gösterir. Yalnızca çalışan bir oyunu duraklatır ve yalnızca kendisinin başlattığı duraklatmayı bırakır: pencere
  açıldığında oyunu başka bir sistem zaten duraklatmışsa, duraklatma denetimi o sahibinde kalır (bkz.
  [Seviye geçişi](levels.md#seviye-geçişi)). `UiRoot`, `PROCESS_MODE_ALWAYS` kipinde çalışır ve pencereleri bunu
  devralır. `pause_game` değeri `false` olduğunda (örneğin çok oyunculu oyunda), açık pencerelerin arkasında oyun
  çalışmayı sürdürürken oyun kabuğu `screen_opened` / `screen_closed` üzerine karakter kontrollerini devre dışı bırakır.
  Aynı sinyallerde ev sahibinin oyunu ve tek oyunculu oyun, kendi süreçlerindeki sunucu oturumundan duraklatma ister
  (`NetSession.request_pause()`); duraklatma yalnızca oyunda başka bir bilgisayardan oyuncu yokken geçerlidir.
- Klavye odağı, açıldıktan sonraki karede (yerleşim tamamlanıp `ScrollContainer` doğru kaydırabildiğinde) pencerenin
  `initial_focus` düğümüne geçer. Bir `screen_opened` işleyicisi odağı pencere içinde başka bir yere taşıyabilir.
  Pencereyi kapatmak, hâlâ geçerli ve görünürse odağı daha önce odaklı olan `Control` düğümüne geri verir; serbest
  bırakılmış bir denetim pencerenin kapanmasını veya oyunun sürmesini engellemez.
- `UiRoot` düğümünü sahne ağacından çıkarmak, sahiplendiği duraklatmayı bırakır ve bekleyen odak işini iptal eder; açık
  pencerelerle ağaca yeniden girmek duraklatmayı geri alır ve odağı yeniden planlar (aynı kare içinde bile). Başka
  yerde başlatılan bir duraklatma sahibinde kalır ve bir pencereyi kapatmak, bu arada `pause_game` değişmiş olsa bile
  kökün kendi duraklatmasını bırakır.
- Sinyaller: `screen_opened(screen)`, `screen_closed(screen)`. Sorgular: `has_open_screens()`, `get_top_screen()`.

Her pencere sahnesi `UiScreen` (tam ekran `Control`) sınıfından türeyen bir kök kullanır. Pencereler kendilerini hiçbir
zaman doğrudan serbest bırakmaz — `request_close()` çağırarak `close_requested` yayarlar; böylece `UiRoot` onları
kapatır, yığını doğru tutar ve odak ile duraklatma durumunu geri yükler. Yaşam döngüsü geçişlerine tepki vermek için
`_screen_opened()` ve `_screen_closed()` yöntemlerini geçersiz kılın. `_screen_opened()` içinde `request_close()`
çağrılırsa, `open()` eski bir `screen_opened` yaymadan `null` döndürür.

**Yeni pencere ekleme:** Kapsayıcılarla yerleşimi yapılmış ve temayla biçimlendirilmiş `UiScreen` köklü bir sahne
oluşturun, ardından `UiRoot.open(scene)` ile açın.

## Ayarlar

### GameSettings

`Settings` otomatik yüklemesi (`gdscript/settings/game_settings.gd`, `class_name GameSettings`) ayarları saklar ve
uygular:

- Anahtarlar `match` bloklarında çalışabilmeleri için `StringName` sabitleridir
  (`GameSettings.LEDGE_GUARD = &"gameplay/ledge_guard"` gibi). `/` işaretinden önceki ön ek `ConfigFile` bölüm adıdır.
- `DEFAULTS`, her anahtarı varsayılan değerine ve beklenen türüne eşler; `user://settings.cfg` içinde elle düzenlenip
  türü bozulmuş değerler varsayılana döner.
- Genel API: `get_value(key)`, `set_value(key, value)`, `reset_to_defaults()`, `set_scene_defaults(values)` ve
  `changed(key, value)` sinyali. `set_scene_defaults()`, kayıtlı bir geçersiz kılma olmadığında sahnede tanımlanan
  özellik değerlerinin varsayılan sayılmasını sağlar ve **Tümünü sıfırla** bunlara döner.
- Değerler ilk erişimde (ve en geç sahne düğümlerinden önce `Settings._ready()` içinde) `path` (`user://settings.cfg`)
  konumundan tembel olarak yüklenir; ayarlar penceresi kapatıldığında ve uygulamadan çıkarken kaydedilir.
  `persistent = false` yapmak disk yazımlarını devre dışı bırakır (otomatik testler oyuncu tercihlerine dokunmasın diye
  bunu kullanır).
- `_OBSOLETE_KEYS` listesinde yer alan anahtarlar yükleme sırasında otomatik olarak temizlenir.
- Motor ve işleme ayarları doğrudan `_apply_to_engine()` içinde uygulanır (tam ekran, FPS sınırı, V-Sync, fizik ara
  değerlemesi, arayüz ölçeği, dil, ana ses düzeyi ve kök görünüm alanı ile işleme sunucusunun `graphics/*` ayarları;
  bunların varsayılanları projenin ve görünüm alanının başlangıç değerleridir). Sahne düzeyindeki özellikleri
  `gdscript/demo/settings_applier.gd` (kahraman/kamera/HUD) ve `gdscript/demo/image_settings_applier.gd`
  (`DemoImageSettings`: `image/*` ayarları ile grafik ayarlarının güneş gölgeleri ve ortam efektleri gibi seviyeye ait
  kısmı, geçerli seviyede) uygular.
- Yüklenen ve arayüzden düzenlenen sayısal değerler `GRAPHICS_RANGES` / `IMAGE_RANGES` aralıklarına kırpılır; geçersiz
  numaralandırma seçimleri `GRAPHICS_CHOICES` üzerinden varsayılanlara döner.

**Yeni ayar ekleme:**

1. `gdscript/settings/game_settings.gd` içinde `DEFAULTS` sözlüğüne bir anahtar sabiti ve varsayılan girdi ekleyin.
2. `gdscript/ui/settings/settings_screen.tscn` içine bağlı bir denetim ekleyin (pencere betiğinde değişiklik gerekmez).
3. Anahtarı `gdscript/demo/settings_applier.gd` içinde uygulayın (ve ilk sahne değerini `_capture_scene_defaults()`
   içinde kaydedin) ya da motor düzeyindeki tercihler için `GameSettings._apply_to_engine()` içinde işleyin.
4. Arayüz metinlerini `l10n/ui/*.po` dosyalarına ekleyin (bkz. [Çeviriler](#çeviriler)).

### Ayarlar penceresi

`gdscript/ui/settings/settings_screen.tscn` penceresinde önce **Kontroller**, **Kamera**, **Karakter** ve
**Arayüz** sekmeleri, ardından **Görüntü** (Display), **Grafikler**, **Görüntü** (Image) ve **Ses** gelir. **Ağ**
sekmesi yalnızca ağ modülü varsa görünür. **Güncellemeler** her zaman en sağdadır. Tüm seçenekler için
[Ayarlar](../settings.md) bölümüne bakın.

`SettingGroup` ilgili denetimleri çerçeve içine alır ve ilk satırı başlık olarak kullanır. Çerçeve, sayfa kenar
boşluklarına ve satır aralarına sığar.

- Kendi kendine bağlanan denetim betikleri `GameSettings` ile çift yönlü eşzamanlanır:
  - `SettingCheckButton`: mantıksal (boolean) anahtar.
  - `SettingOptionButton`: her seçeneğin **Inspector** (Denetleyici) öğe kimliğiyle eşlenen tamsayı numaralandırması
    (öğelerin yeniden sıralanmasına olanak tanır).
  - `SettingSlider`: biçimlendirilmiş `value_label` (`value_format`), isteğe bağlı `zero_text` ("anında" gibi) ve
    yerleşimi yeniden boyutlandıran kaydırıcılar için `apply_on_release` içeren sayısal aralık. Sınırları ve adımı
    kendi `Range` özellikleridir.
  - `SettingLanguageButton`: yüklü çevirilerden doldurulan arayüz dili seçicisi.
  - `SettingFramingButton`: `GameSettings.CAMERA_FRAMING_FOLDER` (`gdscript/player/framing/`) içindeki
    `OrbitCameraFraming` kaynaklarından doldurulan kamera profili seçicisi.
- Bağımlı denetimler, üst özellikleri kapalıyken otomatik olarak soluklaşır ve devre dışı kalır
  (`_update_dependent_rows()`, `_update_render_controls()` ve `GameSettings.supports_render_setting()`): **Yana adım**
  olmadan geri yavaşlama, zıplama olmadan zıplama yüksekliği, hızlı koşu (sprint) olmadan hızlı koşu alt seçenekleri,
  yorgunluk olmadan dayanıklılık süresi, anahtarları olmadan kamera takip süreleri ve dikey kamera açısı
  (pitch)/yükseklik hedefleri, süzülürken ayak sesleri, kapalıyken Parlama/sis/gölge/SSAO/hacimsel sis alt seçenekleri,
  FSR 2.2 altında TAA, Çift doğrusal altında FSR keskinliği ve işleyici tarafından desteklenmeyen efektler.
- `DemoUiRoot`, açılışlar arasında etkin sekmeyi ve her sekmenin kaydırma konumunu korur (`get_view_state()` /
  `restore_view_state()`) ve kaydırma konumunu sıçratmadan ilk görünür satıra odaklanır. **Grafikler** ve **Görüntü**
  sekmeleri canlı görsel değişikliklerin net kalması için koyu arka planı gizler.
- Uzun sekmelerin (**Kamera**, **Karakter**) %100 ölçekte ekran içinde kaydırılabilmesi için her sayfa bir
  `ScrollContainer` (`TabContainer` `custom_minimum_size.y = 440`) içinde yer alır.
- **Tümünü sıfırla**, `reset_to_defaults()` çağırır. Pencereyi kapatmak `user://settings.cfg` dosyasına yazar.
- V-Sync ipucu metni monitörün yenileme hızını dinamik olarak yerleştirir.

### Arayüz ölçeği

**Ayarlar (F10) → Arayüz → Arayüz ölçeği**, kök pencerenin `content_scale_factor` özelliğini ayarlar.
`display/window/stretch/mode = "canvas_items"` ile birlikte bu, 3B işlemeye dokunmadan tüm 2B arayüzü ölçekler
(`100%` tasarlanan boyut, `50%` yarısıdır). Kaydırıcıyı fareyle sürüklemek bırakıldığında uygulanır
(`apply_on_release`), böylece kaydırıcı hiçbir zaman işaretçinin altından kaymaz; klavye ve fare tekerleği
değişiklikleri anında uygulanır.

## HUD

| `gdscript/main.tscn` içindeki düğüm | Betik | Gösterdikleri |
|---|---|---|
| `Hud` | — (`CanvasLayer`) | Oyunun üzerindeki arayüz, altta sabit sıralar hâlinde: aşağıdan yukarıya dayanıklılık çubuğu, eylem istemi ve altyazılar. Her sıra, diğerleri gösterilse de gösterilmese de yerini korur; böylece eylem istemi belirip kaybolduğunda hiçbir şey kaymaz |
| `DebugPanels/Dock` | `DebugPanelDock` (`Container`) | Demonun ekranın köşelerine ayrı ayrı yerleştirilen hata ayıklama panelleri: `Controls` (kontrol ipucu, sol üst), `FpsCounter` (saniyedeki kare sayısı ve kare süresi, sağ üst, duraklatıldığında bile güncellenir), `CharacterState` (`GroundCharacter.get_debug_facts()` ve `get_debug_log()`) ve onun altında `InteractablesState`; bu ikisi varsayılan olarak gizlidir; bir ağ oyunu kendi panellerini sağ alta ekler. `Hud` altında kendine ait bir katmanda durur (`layer = 0`); böylece seviye değişirken `Hud` gizlendiğinde paneller ekranda kalır. Panel alanı altyazı sırasının üstünde biter ve bir satırdan uzun bir altyazı panellerin üzerine çizilir |
| `Hud/DiscoveryToast` | `DiscoveryToast` (`Label`) | Bir `PointOfInterest` alanına ilk kez girildiğinde `show_time` (3,5 sn) boyunca "Keşfedildi: …" gösterir. Yerleri `points_of_interest` grubu üzerinden (`watch_added_places` değeri `true` iken dinamik yüklenen seviyeler dâhil) kendi 3B dünyasıyla sınırlı biçimde bulur (`own_world_only = true` aynı süreçteki sunucu seviyelerini sessiz tutar); gerekirse `show_discovery(title)` elle çağrılabilir |
| `Hud/StaminaBar` | `StaminaBar` (`ProgressBar`) | Dayanıklılık tam seviyenin altına düştüğünde görünür, tükendiğinde `StaminaBarExhausted` tema çeşidine geçer ve dolduktan sonra 0,6 sn içinde soluklaşarak kaybolur |
| `Hud/Subtitles` | `SubtitleDisplay` (`PanelContainer`, `gdscript/ui/subtitle_display.gd`) | Çevrilmiş konuşmacı adıyla (`%s: %s`) alt ortada zamanlı konuşma satırı (`display_time = 5 s`), eylem isteminin üstündeki sabit bir sırada durur; daha uzun bir satır aynı alt kenardan yukarı doğru büyür. `main.gd`, seviye karakterlerinin `speech_requested` sinyallerini `show_line()` yöntemine bağlar ve seviye geçişinde temizler |
| `Hud/ActionPrompt` | `ActionPrompt` (`Control`, `gdscript/ui/action_prompt.gd`) | Dayanıklılık çubuğunun üzerinde `interact` tuş rozetini ve çevrilmiş etiketi ("Işınlan: <yer>" veya "Kolu çek" gibi) gösteren tek etkin eylem istemi. E tuşuna basmak (değiştirici tuşlar basılı olsa bile) veya Sol tuşla tıklamak yalnızca o kaynağı onaylar (`confirmed(source)`). Space (Boşluk) tuşunun zıplamaya devam etmesi için klavye odağını hiçbir zaman almaz |

`LoadingScreen` (`gdscript/main.tscn`, `addons/iso_orbit/levels/` paketinden), `Hud` düğümünden ayrıdır ve seviye
geçişleri sırasında tüm çerçeveyi kaplar (bkz. [Yükleme ekranı](levels.md#yükleme-ekranı)). `LoadingScreen` arka plan
karesini yakalarken `Hud` kısaca gizlenir, ardından arkasında geri döner.

`Controls`, `ControlsHint` (`DemoControlsHint`, `gdscript/demo/controls_hint.gd`) verilerini gösterir: `lines`
listesindeki (`DemoHintLine` kaynakları) her kontrol için o an atanmış tuşlarla çevrilmiş bir satır (bkz.
[Metinlerdeki tuş adları](#metinlerdeki-tuş-adları)) ve bunların altında gerçek hız
(`GroundCharacter.get_move_speed()`); tıklayarak hareket koşularında buna `NavigationMover.get_distance_left()` kalan
yol mesafesi eklenir.
`settings_applier.gd`, devre dışı özelliklerin satırlarını kapatır (`set_line_shown()`); kapatılan bir satır boş bir
yer bırakır, böylece panel boyutunu korur.

Kontrol ipucunu, FPS sayacını, yol çizgisini ve karakter durumu izleyicisini **Ayarlar (F10) → Arayüz** altından açıp
kapatın.

## Tema

`shared/ui/ui_theme.tres` (`gui/theme/custom`), tüm demo pencerelerini ve HUD öğelerini `theme_type_variation` üzerinden
biçimlendirir: `WindowPanel`, `WindowLayout`, `TabPage`, `SettingsList`, `HintLabel`, `FpsCounter`, `DiscoveryToast`,
`StaminaBar`, `StaminaBarExhausted`, `KeyBadge`, `TravelButton`, `SubtitlePanel` ve `SubtitleText`. `LoadingScreen`,
her projede tutarlı görünmesi için `addons/iso_orbit/levels/` içinde kendi bağımsız `loading_screen_theme.tres` temasını
taşır.

## Çeviriler

Sahneler ve betikler İngilizce yazılmıştır. Çeviriler, `l10n/ui/<locale>.po` içindeki gettext `.po` dosyalarıdır ve
**Project → Project Settings → Localization → Translations** (Proje → Proje Ayarları → Yerelleştirme → Çeviriler;
`internationalization/locale/translations`) altına kayıtlıdır. **Ayarlar (F10) → Arayüz → Dil** (`interface/language`,
varsayılan İngilizce) seçeneğini değiştirmek `TranslationServer.set_locale()` çağırır ve yeniden başlatmadan arayüzü
anında günceller.

Metinlerin çevrilme biçimi:

- **Sahnede tanımlanan metinler:** Godot tarafından otomatik çevrilir (`Label`, `Button`, `CheckButton`, `OptionButton`
  öğeleri, ipuçları, sekme başlıkları, NPC/portal `Label3D` tabelaları ve `auto_translate_mode` üzerinden
  `LoadingScreen` başlıkları).
- **Betikle oluşturulan metinler:** `tr()` kullanır (keşif başlıkları, `"Teleport to %s"` gibi eylem istemleri,
  biçimlendirilmiş kaydırıcı birimleri, V-Sync ipuçları ve kontrol ipucunun satırları) ve Godot'nun birleştirilmiş
  dizeleri iki kez çevirmemesi için `auto_translate_mode = AUTO_TRANSLATE_MODE_DISABLED` ile
  `NOTIFICATION_TRANSLATION_CHANGED` üzerine yeniden kurulur.
- **Dil adları:** `GameSettings.LOCALE_NAMES` (`SettingLanguageButton.NATIVE_NAMES` takma adıyla) üzerinden kendi özgün
  yazılarıyla (`"English"`, `"Русский"` vb.) korunur.

`LanguagePrompt` (`CanvasLayer`, `gdscript/ui/language_prompt.tscn`, `gdscript/ui/language_prompt.gd`), herhangi bir
sahneye eklenebilen yeniden kullanılabilir bir ilk açılış dil seçicisidir. `enabled` ve `auto_show` açıkken (varsayılan,
`gdscript/main.tscn` içindeki gibi) `interface/language_chosen` değeri `false` olduğunda `_ready()` içinde açılır,
`LanguagePrompt.detect_system_locale()` ile işletim sistemi yerel ayarını önceden odaklar, `pause_tree` değeri `true`
iken ağaç akışını duraklatır ve `remember_choice` değeri `true` iken seçimi kaydeder. Kendi başlangıç akışını yöneten
sahneler (`gdscript/boot.tscn`, `gdscript/network/net_launcher.tscn`) `auto_show` ve `pause_tree` özelliklerini
kapatır, `prompt_if_needed()` çağırır ve devam etmeden önce `completed(locale)` sinyalini bekler (böylece başlatıcı ilk
açılış DTLS penceresini seçilen dilde açar).

**Yeni bir dil ekleme:**

1. `l10n/ui/ru.po` dosyasını `l10n/ui/<locale>.po` olarak kopyalayın, `Language` ve `Plural-Forms` başlıklarını
   güncelleyin ve her `msgstr` alanını çevirin (örneğin Poedit ile).
2. `.po` dosyasını **Project → Project Settings → Localization → Translations** (Proje → Proje Ayarları → Yerelleştirme
   → Çeviriler) altına kaydedin.
3. Dilin kendi dilindeki adını `gdscript/settings/game_settings.gd` içindeki `LOCALE_NAMES` sözlüğüne ekleyin.
4. Eksik metinleri, kullanılmayan girdileri veya bozuk `{action}` belirteçlerini yakalamak için
   `tests/localization_checks.gd` testini çalıştırın.

**Yeni bir arayüz metni ekleme:** İngilizce olarak yazın (girdi adları için `{action}` belirteçlerini kullanarak), her
`l10n/ui/*.po` dosyasına eşleşen `msgid` / `msgstr` girdilerini ekleyin ve metin yalnızca koddaki bir `tr()` çağrısında
geçiyorsa `tests/localization_checks.gd` içindeki `SCRIPT_STRINGS` listesine kaydedin.

### Metinlerdeki tuş adları

Şablonlar hiçbir zaman fiziksel tuşları sabit kodlamaz; yeniden atamadan sonra etiketlerin doğru kalması için süslü
parantez içinde **Input Map** (Girdi Haritası) eylem adlarını gömerler. Örneğin `{sprint} — run faster` şablonu,
Türkçede "Shift — daha hızlı koş" ya da `sprint` eylemi Ctrl'ye atanmışsa "Ctrl — daha hızlı koş" olarak işlenir.
`InputNames` (`addons/iso_orbit/ui_screens/`) üç belirteç biçimini biçimlendirir:

- `{action}`: `action` eylemine bağlı ilk tuş veya fare tuşu; oyuncunun etkin klavye düzeniyle (QWERTY/Rusçada W,
  AZERTY'de Z), değiştiricilerle (`Ctrl+S`) veya kısa fare adlarıyla ("Sol tuş", "Sağ tuş", "Orta tuş", "Tekerlek
  yukarı") gösterilir. Sol/sağ değiştiriciyle sınırlı fiziksel atamalar tarafı içerir (Ctrl+Sağ Shift); mantıksal
  atamalar içermez. İşaret yazan bir tuş o işareti ("[", ";"), sayısal tuş takımındaki bir tuş işareti veya adıyla
  birlikte "Num" gösterir ("Num +", "Num Enter"). Yalnızca bir oyun kumandasına atanmış bir eylem, denetimi
  konumuyla adlandırır ("Bottom action", "Left stick up").
- `{a/b}`: Birden fazla eylemi `/` ile birleştirir (`{move_left/move_right}` → `"A/D"`). Değiştiricisiz eşleşmiş
  tekerlek yukarı ve tekerlek aşağı eylemleri "Tekerlek" olarak tekilleştirilir.
- `{a+b+c+d}`: Tek harfli adları bitişik yazar (`{move_forward+move_left+move_back+move_right}` → `"WASD"`); diğer
  durumlarda `/` ile birleştirir.
- Olayı olmayan bir eylem "Atanmamış" olarak gösterilir. Bilinmeyen bir eylem, yazım hataları görünsün diye ham
  `{token}` hâlinde kalır; `/` ile `+` işaretlerini karıştıran bir belirteç de öyle kalır.

Fare adları (`InputNames.get_mouse_names()`), oyun kumandası adları (`InputNames.get_gamepad_names()`), `"Space"` gibi
motor tuş adları, `"Unbound"`, `"Left %s"`, `"Right %s"` ve `"Num %s"` metinleri `l10n/ui/*.po` üzerinden `input` ileti
bağlamında (`InputNames.CONTEXT`, `msgid` satırından önce gelen bir `msgctxt "input"` satırı) yerelleştirilir; böylece
bir arayüz metniyle aynı adı taşıyan bir tuş (Home, Back) hiçbir zaman o metin olarak çevrilmez. Demo, gösterdiği
adları çevirir (örneğin Rusçada `"ЛКМ"`, `"Пробел"`, `"Правый Shift"`; Türkçede "Sol tuş", "Boşluk", "Sağ Shift");
standart tuş etiketleri diller arasında tutarlı kalır. Her çeviri tüm `{action}` belirteçlerini
bozmadan korumalıdır (`tests/localization_checks.gd` bunu denetler).

Belirteçlerin çözümlendiği yerler:

- **`ActionTexts` düğümü:** Üst düğümünün (veya `root` düğümünün) alt ögelerini tarar, metni, ipucu veya seçenek
  öğeleri belirteç içeren (kaynak metinde ya da çevirisinde) denetimlerdeki şablonları önbelleğe alır ve bu metinleri
  denetimin kendi çevirdiği biçimde (`atr()`) çevirip tuş adlarını doldurarak yerleştirir. Bunları başlangıçta, dil
  değişimlerinde ve oyuncu klavye düzenini değiştirdiğinde yeniden biçimlendirir (`settings_screen.tscn` üzerinde
  kullanılır). Denetim kendi çevirisini korur, bu yüzden betiğindeki `tr()` çalışmaya devam eder; bitmiş bir metin
  rastlantıyla çevirideki başka bir iletiyle aynı olursa bir uyarı o denetimi adıyla bildirir. Belirteç içermeyen
  denetimlere dokunulmaz; düzenlenebilir `LineEdit` ve `TextEdit` içerikleri kullanıcıda kalırken ipuçları ve yer
  tutucuları güncellenir. Metnini bir betiğin yazdığı denetimleri `ActionTexts.IGNORE_GROUP` grubuna
  (`action_texts_ignore`, alt ögeler dâhil) koyun ve o betikte biçimlendirin. Çalışma zamanında `InputMap`
  düzenlendikten sonra `get_tree().call_group(ActionTexts.GROUP, &"refresh")` çağırın (duraklatılmışken de çalışır).
- **Doğrudan kod:** Tam metinler için `InputNames.format(tr(text))`, tek bir rozet için
  `InputNames.of_action(&"interact")` çağırın (`ActionPrompt`, yenilemelerin rozetini güncellemesi için
  `ActionTexts.GROUP` grubuna katılır). `DemoControlsHint`, kendi paneli satırları her okuduğunda bunları
  bu yolla biçimlendirir; böylece yeniden atanan bir tuş bir sonraki okumada görünür.
- **`LoadingScreen` ipuçları:** `gdscript/main.gd`, `LoadingScreen.tip_format = InputNames.format` atamasını yapar ve
  `LoadingScreen` düğümünü `ActionTexts.GROUP` grubuna kaydeder (`LoadingScreen.refresh()`, zamanlayıcısını sıfırlamadan
  etkin ipucunu günceller). `levels`, `ui_screens` eklentisine bağımlı olmadığından atanmamış bir `tip_format` çevrilmiş
  ipuçlarını olduğu gibi gösterir.

Başlatmadan önce **Project → Project Settings → Input Map** (Proje → Proje Ayarları → Girdi Haritası) içinde yapılan
değişiklikler otomatik olarak devreye girer; çalışma zamanında `InputMap` üzerinden yapılan değişiklikler
`ActionTexts.GROUP` yenilemesi çağrıldıktan hemen sonra güncellenir.

---

*Bu sayfa Iso & Orbit 2.0.0 sürümüne karşılık gelir.*
