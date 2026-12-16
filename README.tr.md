<!-- translation of README.md @ 5e6e5c48118b -->
# Iso & Orbit — Kamera ve Karakter Kontrolcüsü Şablonu

[English](README.md) · [Español](README.es.md) · [日本語](README.ja.md) · [Português (Brasil)](README.pt_BR.md) · [Русский](README.ru.md) · **Türkçe** · [简体中文](README.zh_CN.md)

> Bu, [İngilizce orijinalin](README.md) çevirisidir; fark varsa İngilizce sürüm doğrudur.

Sürüm 2.0.0 · Godot 4.7 (4.7.2 ve 4.8 üzerinde test edildi) · GDScript · MIT

İzometrik ve yukarıdan bakışlı RPG'ler için tıklayarak hareket eden karakter kontrolcüsü ve yörünge kamerası çatısı.
Zemine Sol tuşla tıklayın, kahraman engellerin etrafından dolanarak o noktaya koşar; Sol tuşu basılı tutun, kahraman
imleci takip eder. Kamera Sağ tuşla etrafında döner, fare tekerleğiyle yakınlaşıp uzaklaşır ve duvarlardan uzak durur.

**Projeye yeni mi başladınız?** [Demoyu çalıştırın](docs/tr/getting-started.md),
[demonun kahramanını aktarın](docs/tr/integration.md#demonun-kahramanını-projenize-aktarma), ardından
[bir hareket ve kamera yapılandırması seçin](docs/tr/configurations.md).

**1.3.0 sürümündeki bir oyunu mu güncelliyorsunuz?** `NavigationMoverDrive` bağlantısını kurmak ve kopyalanan
sahnelerle kodu güncellemek için [2.0.0 geçiş kılavuzunu](docs/tr/migration-2.0.md) izleyin.

![Tıklayarak hareket, basılı tutarak yönlendirme, kamerayı döndürme ve yakınlaştırma, yer keşfi](docs/images/demo.gif)

Üçüncü taraf varlık yoktur: karakter modelleri bir betikle ilkel şekillerden oluşturulur, yüzey desenleri
gölgelendiricilerle üretilip dikişsiz dokulara fırınlanır ve ses efektleri sentezlenir. Varsayılan görünüm 45° görüş
açılı perspektif bir `Camera3D` kullanır. Yeniden kullanılabilir tüm paketler, etkinleştirilmesi gereken editör
eklentisi olmayan düz GDScript (`class_name`) bileşenleridir.

**Fare tekerleğiyle yakınlaştırma.** Godot’nun Inspector panelindeki eğri düzenleyicisinde her yakınlaştırma
düzeyi için kameranın karaktere uzaklığını ve eğimini ayarlayın. Karakterin önündeki zeminin ne kadarının
göründüğünü görmek için kaydırıcıyı sürükleyin.

![Yakınlaştırma eğrilerini düzenleme ve kaydırıcıyla kamera hareketini önizleme](docs/images/wheel-zoom.gif)

## Başlarken

1. Godot 4.7.2 veya 4.8 kurun (standart veya .NET sürümü). Jolt Physics motora yerleşiktir ve işleyici Forward+
   olarak seçilidir.
2. Depoyu klonlayın, **Project Manager** (Proje Yöneticisi) penceresini açın, **Import** (İçe Aktar) düğmesine tıklayın,
   `project.godot` dosyasını seçin ve projeyi açın. İlk içe aktarmanın tamamlanmasını bekleyin (`.godot/` git tarafından
   izlenmez).
3. Demoyu çalıştırmak için F5 tuşuna basın (`res://gdscript/boot.tscn`, tek oyunculuyu yerel olarak başlatır ve ağ
   eklentisi yoksa doğrudan `res://gdscript/main.tscn` sahnesine geçer).

Etkin kontrol ipuçları sol üst köşede görünür. Gizlemek için **Ayarlar (F10) → Arayüz** sekmesini açıp **Kontrol
ipuçları ve hız** seçeneğini kapatın. Arayüz dili de aynı sekmeden seçilir.

## Kontroller

| Girdi | Eylem |
|---|---|
| Zemine Sol tuşla tıklama | O noktaya navigasyon yolu boyunca koşar |
| Etkileşimli nesneye Sol tuşla tıklama | Üzerine gelmek nesneyi vurgular ve imleci değiştirir; Sol tuşla tıklamak yanına yürüyüp etkinleştirir |
| Sol tuşu basılı tutma | İmlecin peşinden kesintisiz yönlendirir |
| Sol tuşu basılı tutup ardından Sağ tuşa basma | Kahraman rotasını korurken koşarken etrafa bakar |
| Sağ tuşu basılı tutup ardından Sol tuşa basma | Kameranın ileri yönünde koşar; A ve D çapraz ileri yönlendirir |
| Sağ tuş + fare | Kamerayı kahramanın etrafında döndürür |
| Orta tuş veya C | [Kamerayı kaydırma](docs/tr/systems/camera.md#kamerayı-kaydırma). İmleç başlangıç konumunda kalır. **Sol tuş basılı tutulsun** açıksa C + Sol tuş veya Orta tuş kullanın. |
| Sağ tuş + WASD | Kameraya göre hareket eder |
| Fare tekerleği | Yakınlaştırma: yukarı kaydırmak alçaltıp yaklaştırır, aşağı kaydırmak yükseltip uzaklaştırır |
| Shift | Basılı tutulduğu sürece hızlı koşu (sprint) (veya basınca aç/kapa, **Ayarlar** penceresinden yapılandırılır) |
| Space (Boşluk) | Zıplar |
| E | Etkin eylem istemini onaylar (ışınlanma platformu, yakındaki kol veya devriye NPC) |
| Tab | Ağ oyununda aynı seviyedeki sıradaki oyuncuyu izleyin veya kendi kahramanınıza dönün. |
| F10 | **Ayarlar** penceresini açar veya kapatır (tek oyunculuda oyunu duraklatır; Esc de kapatır) |

Tüm girdi modları ve kombinasyonları: [Kontroller](docs/tr/controls.md).

## Özellikler

**Hareket**

- Zemine Sol tuşla tıklayarak bir `NavigationMesh` üzerinde engellerin etrafından yol bulur; eğime oturan tıklama
  işaretçisi hedefi gösterir.
- Sol tuşu basılı tutarak imleci izler: varsayılan olarak doğrudan yönlendirme (engeller boyunca kayarak) veya
  kesintisiz navigasyon yolu takibi.
- 0,2 sn'lik `hold_delay`, Sol tuşla tıklamayı Sol tuşu basılı tutmadan ayırır; böylece basılı tutmaya başlamak
  kahramanı asla ilk basış noktasına saptırmaz.
- Önce Sağ tuş sonra Sol tuş basılı tutarak (veya ikisine 0,2 sn içinde basarak) kameranın baktığı yöne koşar; önce Sol
  tuş sonra Sağ tuş basılı tutarak rotasını koruyup etrafa bakar; Sağ tuş + WASD ile **Yana adım** veya **Dönüş**
  modunda kameraya göre hareket eder.
- Sabit ivmelenme ve frenleme, hedefi aşmadan tam durma, sınırlı dönüş hızı ve dururken anında yön değiştirme.
- `Stamina` ile hızlı koşu, kenardan ayrıldıktan sonraki zıplama payı (coyote time) ve zıplama arabelleğiyle fizik adım
  hızından bağımsız yükseklikte zıplama, ayrıca yapılandırılabilir `FallSettings` (yerçekimi ölçeği, son hız, frenleme
  süresi).
- `LedgeGuard`: `max_drop` değerinden derin düşüşlerde karakteri durdurur veya açılı koşuları kenar boyunca kaydırır;
  canlı kısıtlama durumu ve sinyali sunar.
- 0,3 m'ye kadar basamakları yerden kesilmeden çıkar ve iner; 45°'ye kadar eğimlere tırmanır.
- İsteğe bağlı süzülme modu (`CharacterHover`): modeli yerden yukarı kaldırır, basamakların üzerinden akıcı biçimde
  süzülür, hareketle salınıp eğilir, ayak seslerini bastırır ve daha yavaş düşüş ayarları uygular.
- `PatrolController`: seviyedeki bir `Path3D` rotasını yürür, turlar arasında bekler, yolu tıkayan karakteri algılayıp
  duraklar, durum değişikliği ve uzun süreli engellenme sinyalleri yayar.
- Belirlenimci dış simülasyon (`MANUAL`), ertelenmiş sinyallerle durum yakalama/geri yükleme/yeniden oynatma ve tekrar
  oynatmalar ya da çok oyunculu için `REPLICA` anlık görüntü yürütümü.

**Kamera**

- Sağ tuşla yörünge dönüşü, fare tekerleğiyle yakınlaştırma. Mesafe ve dikey kamera açısı (pitch) birbirine bağlı bir
  eğriyi izler; yaklaştıkça açı yumuşakça yataylaşır, böylece ilerideki zemin görünür kalır. Kadraj profilleri bu
  eğrinin yerine kendi eğrilerinizi koyar; onları **Inspector** (Denetleyici) içindeki bir editörde biçimlendirirsiniz.
  Bu editör, editördeki kamerayı yolu boyunca hareket ettirir ve ilerideki zeminin ne kadarının görünür kaldığını
  gösterir.
- Yatay açı, pitch ve yakınlaştırma için isteğe bağlı otomatik takip — her biri kare hızından bağımsız zamanlamalı ayrı
  bir yay üzerindedir; kameraya doğru koşulara ve keskin dönüşlere karşı korumalıdır.
- Sol tuş basılıyken kamera döndüğünde gizli imleç aynı zemin noktasını izler (`keep_aim_on_camera_turn`), böylece
  kahraman daireler çizmek yerine düz rotasını korur.
- `CameraArm`: kameranın arkasındaki duvar, dağ ve çatılarda durur; isteğe bağlı olarak görüş engellendiğinde yaklaşır
  ve yakın mesafede karakteri saydamlaştırır (`get_fade()`). `OrbitCameraRig`, fareyle yörünge dönüşünün ne zaman
  başlayıp bittiğini bildirir (`rotating_changed`).
- `OccludedSilhouette`: engellerin arkasındaki kahramanı konturlu ekipman ve dış kenar çizgisiyle tek bir düz siluet
  olarak işler.

**Seviyeler**

- `PlayableHero` ve arayüz seviye dışında kalırken `LevelHost`, bulanıklaştırılmış bir `LoadingScreen` (başlık, ilerleme
  çubuğu, kontrol ipuçları) arkasında seviyeleri değiştirir.
- `LevelPortal` hem onay istemlerini (demodaki "E Işınlan: …" platformları) hem de anında geçişleri destekler.
- `PlayableHero`, karakter, girdi, kamera düzeneği, kol, kamera, tıklama işaretçisi ve yol önizlemesini `place_at()` ve
  `teleport()` yardımcılarıyla tek bir yeniden kullanılabilir sahnede birleştirir.

**Editörde**

- Bileşenler kendi kurulumlarını doğrular; eksik düğüm bağlantıları, geçersiz üst düğümler veya eksik **Input Map**
  (Girdi Haritası) eylemleri için **Scene** (Sahne) panelinde canlı yapılandırma uyarıları gösterir.
- Editör önizlemeleri kamera başlangıç görünümünü, devriye modelini ve adını, portal tabelası başlığını ve `StaticProp`
  boyutlarını `.tscn` dosyalarına önizleme verisi yazmadan görselleştirir.

**Ayrıca dahil**

- `user://settings.cfg` dosyasına kaydedilen ve arayüz dilini anında değiştirebilen oyun içi **Ayarlar (F10)**
  penceresi (Kontroller, Kamera, Karakter, Arayüz, Görüntü / Display, Grafikler, Görüntü / Image, Ses,
  isteğe bağlı Ağ ve Güncellemeler).
- Animasyonlar, görsel efektler, ses ve arayüz için karakter gözlemlenebilirliği: durum sinyalleri,
  adım/ayak/yürüyüş sorguları, yerel hareket ve ivme vektörleri, dönüş hızı, zemin yüzeyi/normali/eğimi sorguları
  (`GroundSurface`) ve bir hata ayıklama paneli için `get_debug_facts()`
  (**Ayarlar (F10) → Arayüz → Karakter durumu ve olaylar**).
- Yerleşimi `.tres` kaynaklarında tanımlanan ve **Inspector** (Denetleyici) panelinde önizlenen hata ayıklama
  panelleri: kare hızı, karakterin durumu, etkileşimli nesneler, kontrol ipucu ve ağ; ekranın köşelerinde birbirinden
  ayrı durur ve boyutları ekran pikseli cinsinden belirlenir
  (**Ayarlar (F10) → Arayüz → Hata ayıklama panellerinin boyutu**).
- `LevelPortal` geçişleriyle birbirine bağlı üç demo seviyesi (navigasyon, merdivenler ve eğimler, devriye rotaları,
  ilgi noktaları, tıklayarak etkileşim ve yakınlık öncelikli nesneler, DPI duyarlı özel imleçler, engel arkası
  siluetler ve seçilebilir kahraman görünümleri sunar) ile 8 oyuncuya kadar ağ demosu
  (`gdscript/network/net_launcher.tscn`).
- Hareket, girdi, eylemler, durum gözlemlenebilirliği, basamaklar/eğimler, kamera ve kolu, görünümler,
  ayarlar/yerelleştirme (l10n), hata ayıklama panelleri, seviyeler, devriyeler, etkileşimli nesneler, özel imleçler,
  dekor nesneleri, yeniden oynatmalar ve ağ için penceresiz test paketi ile editör içi denetimler.

**Dahil olmayanlar:** oyun kumandası desteği, oyun içi tuş yeniden atama menüsü veya iskelet karakter animasyonları.
Girdi atamaları **Project → Project Settings → Input Map** (Proje → Proje Ayarları → Girdi Haritası) bölümünden
düzenlenir; arayüz geçerli atamaları canlı olarak okur. Karakter modelleri durağan ilkel şekil birleşimleridir.

## Nasıl bir araya gelir

```
fare, WASD ──► PointClickMoveInput ──move_to(point)────► NavigationMover ──► GroundMotion
                                   ──steer(direction)──► (yol veya           (ivme, frenleme,
                                                          yön)                dönüş: saf matematik)
                                                              │ NavigationMoverDrive üzerinden hız
                                                              ▼
Shift, Space ──► CharacterActionInput ──────────────────► GroundCharacter
                                                          (CharacterBody3D: yerçekimi, zıplama, hızlı koşu,
                                                           move_and_slide, modeli döndürme)

fare ──► OrbitCameraRig ──► CameraArm ──► Camera3D
```

- **Gövdeyi yalnızca `GroundCharacter` hareket ettirir.** Hareket kaynakları yatay hız döndürür ve hiçbir zaman
  `move_and_slide()` çağırmaz; böylece yerçekimi, zıplamalar, kenar kısıtlamaları ve olası geri itmeler tek yerde kalır.
- **`GroundMotion` sahne düğümü olmayan saf matematiktir**, bu sayede tek başına test edilebilir.
- **Karakter, oyuncu girdisi hakkında hiçbir şey bilmez.** Girdi düğümleri `player.tscn` içinde değil,
  `playable_hero.tscn` içindedir. Bir NPC için `player.tscn` sahnesini `Silhouette` ve `Appearance` olmadan örnekleyip
  yapay zekâdan `NavigationMover.move_to()` çağırın.
- **Kahraman seviyelerin dışında yaşar.** `gdscript/main.tscn` içinde `Hero`, `LevelHost` düğümünün kardeşidir; böylece
  seviyeler kahramanın etrafında değişir.
- **Eklentiler hiçbir zaman `Settings` okumaz.** Her düğüm kendi dışa aktarılmış özelliklerini okur; `Settings`
  otomatik yüklemesini yalnızca demonun `settings_applier.gd`, `image_settings_applier.gd`, `demo_ui_root.gd` dosyaları
  ve ayarlar penceresi kullanır.

Ayrıntılar: [Mimari](docs/tr/architecture.md).

## Kendi projenizde kullanma

`addons/iso_orbit/` içinden istediğiniz paketleri projenizde aynı yola kopyalayın. 11 bağımsız paketi ayrı
ayrı veya birlikte kullanabilirsiniz. İsteğe bağlı 4 bağdaştırıcının her biri için kendi `module.json` dosyasının
`dependencies` alanında belirtilen iki paket gerekir. Örneğin yere tıklayarak karakteri hareket ettirmek için
`click_to_move`, `ground_character` ve `adapter_click_to_move_to_ground_character` paketlerini kurun.

| Eklenti | Ne sağlar |
|---|---|
| `orbit_camera` | `OrbitCameraRig` ve `CameraArm`; herhangi bir `Node3D` hedefiyle çalışır |
| `click_to_move` | `NavigationMover`, `GroundMotion`, `LocomotionSettings`, `PointClickMoveInput`, `ClickMarker`, `NavigationPathView` ve `PatrolController` |
| `ground_character` | `GroundCharacter`, `CharacterDrive`, `GroundSurface`, `FallSettings`, `LedgeGuard`, `Stamina`, `CharacterActionInput`, `CharacterSounds`, `HandSway`, `CharacterHover`, `CharacterAppearance`, `CharacterMonitor` ve `StaminaBar` |
| `occluded_silhouette` | Engellerin arkasında düz siluet + ekipman konturu + kenar çizgisi gölgelendiricisi |
| `points_of_interest` | `PointOfInterest` alanları ve `DiscoveryToast` bildirimleri |
| `interactables` | `Interactable`, `InteractablePointer` ve `InteractableDebugView`: üzerine gelme vurguları, duvar engellemesi, birleşik menzil/yakınlık denetimleri ve öncelik seçimi |
| `cursors` | `CursorStyle`, `CursorBinding` ve `CursorController`: `Input.CursorShape` yuvalarına bağlı DPI duyarlı durağan ve animasyonlu donanım fare imleçleri |
| `ui_screens` | Duraklatılabilir `UiRoot` pencere yığını, `FpsCounter`, `InputNames` ve `ActionTexts` |
| `debug_panels` | `DebugPanel`, onun yerleşim kaynakları, `DebugPanelStyle` ve `DebugPanelDock`: yerleşimi `.tres` dosyalarında tanımlanan ve **Inspector** (Denetleyici) panelinde önizlenen, oyunun üzerindeki hata ayıklama panelleri |
| `levels` | `LevelHost`, `LevelSet`, `LevelPortal`, `SpawnPoint` ve `LoadingScreen` |
| `network` | Yetkili sunucu-istemci ağı (`ENetTransport`, `LoopbackNetwork`, öngörü, yeniden bağlanma, dünya/uzay şemaları, bağlantı katmanı) |
| `adapter_click_to_move_to_ground_character` | `NavigationMoverDrive`: `click_to_move` eklentisini `ground_character` eklentisine bağlar |
| `adapter_click_to_move_to_interactables` | `ClickToInteract`: uzaktan tıklayarak etkileşim için `click_to_move` eklentisini `interactables` eklentisine bağlar |
| `adapter_ground_character_to_network` | `GroundCharacterNetCodec` ve `GroundCharacterNetInput`: `ground_character` eklentisini `network` eklentisine bağlar |
| `adapter_levels_to_network` | `NetLevels` ve `NetLevelLoad`: `levels` eklentisini `network` eklentisine bağlar |

En hızlı çalışan kurulum için en küçük test seviyesi ve doğrulama listesiyle birlikte
[Demonun kahramanını aktarma](docs/tr/integration.md#demonun-kahramanını-projenize-aktarma) kılavuzunu izleyin.
Kahraman, demonun ayarlar penceresi veya seviye sistemi olmadan çalışır.

Kendi gövdeniz veya yapay zekâ için `NavigationMover.move_to(point)` ya da `steer(direction)` çağırın ve
`compute_velocity(delta)` sonucunu her fizik adımında (physics tick) bir kez uygulayın; bkz.
[Kendi gövdeniz](docs/tr/integration.md#kendi-gövdeniz).

Ön ayarları karşılaştırmak için [Yapılandırmalar](docs/tr/configurations.md) sayfasına, gerekli eylemler, fizik
katmanları ve isteğe bağlı demo bağımlılıkları için [Proje kurulumu](docs/tr/project-setup.md) sayfasına bakın.

## Belgeler

- **Başlangıç:** [Başlarken](docs/tr/getting-started.md) · [Kontroller](docs/tr/controls.md) ·
  [Yapılandırmalar](docs/tr/configurations.md) · [Ayarlar](docs/tr/settings.md)
- **Kod:** [Mimari](docs/tr/architecture.md) · [Kendi projenizde kullanma](docs/tr/integration.md) ·
  [Proje kurulumu](docs/tr/project-setup.md) · [2.0.0 sürümüne geçiş](docs/tr/migration-2.0.md)
- **Sistemler:** [Hareket](docs/tr/systems/locomotion.md) · [Kamera](docs/tr/systems/camera.md) ·
  [Girdi](docs/tr/systems/input.md) · [Karakterler](docs/tr/systems/characters.md) ·
  [Ses](docs/tr/systems/audio.md) · [Arayüz](docs/tr/systems/ui.md) ·
  [Dünya ve navigasyon](docs/tr/systems/world-and-navigation.md) · [Seviyeler](docs/tr/systems/levels.md)
- **Bakım:** [Testler](docs/tr/testing.md) · [Bilinen sorunlar](docs/tr/known-issues.md) ·
  [Sözlük](docs/tr/glossary.md) · [Yol haritası](docs/tr/roadmap.md)

## Depo yapısı

| Klasör | İçerik |
|---|---|
| `addons/iso_orbit/` | Bağımsız yeniden kullanılabilir eklentiler ve açık `adapter_*` paketleri |
| `gdscript/` | Eklentileri bir araya getiren demo uygulaması: `boot.tscn`, `main.tscn`, `playable_hero.tscn`, ayarlar, HUD, NPC'ler, etkileşimli nesneler ve ağ demosu |
| `shared/` | GDScript ve gelecekteki C# örneği için paylaşılan demo içeriği: seviyeler (`shared/world/levels/`), dekor nesneleri (`shared/world/props/`), karakterler, ekipman, gölgelendiriciler, dokular, ses ve arayüz teması (bkz. [shared/README.tr.md](shared/README.tr.md)). Ayrıca `WorldLighting`, `ShaderIncludes` otomatik yüklemesini ve üç dekor nesnesi betiğini barındırır; seviyeler `gdscript/npc/` içindeki demo karakterlerini ve `gdscript/things/` içindeki nesneleri yerleştirir |
| `l10n/` | Arayüz çevirileri (gettext `.po`) |
| `tests/` | Penceresiz doğrulama paketleri |
| `docs/` | Çok dilli belgeler |

## Testler

```bash
godot --headless --fixed-fps 60 --path . --script res://tests/run_checks.gd
```

`godot` yerine kendi Godot 4.7.2 veya 4.8 çalıştırılabilir dosyanızı yazın (Windows'ta standart çıktı ve çıkış
kodları için `_console.exe` sürümünü kullanın). Yalnızca belirli paketleri çalıştırmak için `--` sonrasına
`-- camera input` gibi ad filtreleri ekleyin. Herhangi bir başarısızlıkta `1` çıkış koduyla sonlanır. Ayrıntılar:
[Testler](docs/tr/testing.md).

## Yol haritası

- `shared/world/levels/` altındaki seviyeleri paylaşan, `csharp/` içinde bir C# örneği.
- Bir `AnimationTree` içinde `GroundCharacter` sinyalleri ve sorgularıyla sürülen iskelet animasyonları.

## Lisans

MIT — bkz. [LICENSE](LICENSE). İstisna: Andrea Calabró tarafından tasarlanan Godot logosu `icon.svg`, CC BY 4.0
lisansıyla sunulur.

---

*Bu sayfa Iso & Orbit 2.0.0 sürümüne karşılık gelir.*
