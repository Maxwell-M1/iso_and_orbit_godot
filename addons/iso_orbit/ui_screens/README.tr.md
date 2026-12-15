<!-- translation of addons/iso_orbit/ui_screens/README.md @ c5bf76534752 -->
# Arayüz Ekranları

[← Belge dizini (demo deposu)](../../../docs/tr/index.md)

[English](README.md) · [Español](README.es.md) · [日本語](README.ja.md) · [Português (Brasil)](README.pt_BR.md) · [Русский](README.ru.md) · **Türkçe** · [简体中文](README.zh_CN.md)

> Bu, [İngilizce orijinalin](README.md) çevirisidir; fark varsa İngilizce sürüm doğrudur.

Oynanış üzerinde yığın tabanlı kalıcı (modal) pencereler: pencereleri üst üste açın, en üstteki pencereyi Esc ile
kapatın, herhangi bir pencere açıkken oyunu otomatik duraklatıp fare imlecini gösterin, klavye odağını etkin pencereye
taşıyın ve kapandığında odağı geri verin. Duraklatma güvenli bir FPS sayacı ve ekran metinleri için yerelleştirilmiş
tuş/fare düğmesi biçimlendirmesi içerir.

Iso & Orbit'in bir parçasıdır. Godot 4.7.2 ve 4.8 ile test edilmiştir. MIT lisansı (bkz. `LICENSE`).

## İçerik

| Dosya | Sınıf | Sorumluluk |
|---|---|---|
| `ui_root.gd` | `UiRoot` (`CanvasLayer`) | Pencere yığını (`open()`, `close_top()`, `toggle()`), duraklatma sahipliği, imleç görünürlüğü ve odak yönlendirmesi |
| `ui_screen.gd` | `UiScreen` (`Control`) | Kalıcı ekranlar için taban sınıf: `initial_focus` ve `close_requested` sinyali |
| `fps_counter.gd`, `fps_counter.tscn` | `FpsCounter` (`Label`) | Duraklatma güvenli saniye başına kare göstergesi |
| `input_names.gd` | `InputNames` (`RefCounted`, statik) | Etkin klavye düzenine ve dile göre bir eylemin bağlı tuşunu veya fare düğmesini (`of_action()`, `of_event()`) çözümler; `format()` metinlere `{sprint}` gibi eylem belirteçlerini yerleştirir |
| `action_texts.gd` | `ActionTexts` (`Node`) | Üst düğümünün altındaki denetimlerde `{action}` belirteçlerini açar, dil değişimlerinde ve `refresh()` çağrısında otomatik günceller |

Bağımsızdır — başka eklenti gerektirmez.

## Kurulum

1. Bu klasörü `res://addons/iso_orbit/ui_screens/` konumuna kopyalayın.
2. Ana sahnenize `ui_root.gd` betikli bir `CanvasLayer` ekleyin. Sahne ağacı duraklatılmışken işlemeyi sürdürür.
3. Her kalıcı pencereyi kökü `UiScreen` sınıfından türeyen bir sahne olarak oluşturun. Bir ekran kendini hiçbir zaman
   doğrudan serbest bırakmaz — `request_close()` çağırın ve `UiRoot` onu kapatsın.
4. Ekranları `UiRoot.open(scene)` ile açın. Bir açma/kapama tuşu (F10 gibi) bağlamak için **Inspector** (Denetleyici)
   içinde `settings_screen` atayın ve **Project → Project Settings → Input Map** (Proje → Proje Ayarları → Girdi
   Haritası) altında `toggle_settings` eylemini tanımlayın (veya `settings_action` alanını mevcut bir eyleme ayarlayın).
   Eylem eksikse `UiRoot` başlangıçta bir kez uyarı yazar ve kısayol bir şey yapmaz. En üstteki pencereyi kapatmak
   Godot'nun yerleşik `ui_cancel` eylemini (Esc) kullanır.
5. İsteğe bağlı: HUD altında `fps_counter.tscn` sahnesini örneklendirin.
6. İsteğe bağlı: arayüz etiketlerinde ve ipuçlarında `{action}` belirteçleriyle girdi ipuçları yazın (örneğin
   `{jump} — jump`) ve bu denetimleri tutan kapsayıcının altına bir `ActionTexts` düğümü ekleyin. Oyuncu kontrolleri
   yeniden atadıktan sonra `get_tree().call_group(ActionTexts.GROUP, &"refresh")` çağırın. Kendi biçimlendirilmiş
   dizelerini oluşturan özel denetimler `refresh()` uygulayabilir ve `ActionTexts.GROUP` grubuna katılabilir; metnini
   bir betiğin yazdığı denetimler `ActionTexts.IGNORE_GROUP` grubuna girer. Tuş adlarını yerelleştirmek için
   `InputNames.CONTEXT` ileti bağlamında (`msgctxt "input"`) `InputNames.get_mouse_names()`,
   `InputNames.get_gamepad_names()`, `"Space"` gibi motor tuş adları, `InputNames.UNBOUND`, `InputNames.LEFT_KEY`,
   `InputNames.RIGHT_KEY` ve `InputNames.KEYPAD_KEY` için çeviri girdileri sağlayın (son üçü tuş adı için `%s` yer
   tutucusunu korur).

### Duraklatma sahipliği ve yaşam döngüsü

`UiRoot` yalnızca duraklatılmamış bir oyunu duraklatır ve yalnızca kendisinin oluşturduğu duraklatmayı bırakır. Bir
pencere açıldığında oyun zaten duraklatılmışsa (örneğin bir seviye geçişi sırasında), özgün duraklatma sahibi kontrolü
elinde tutar; o sahip duraklatmayı kaldırırsa oynanış pencerenin arkasında devam eder.

`UiRoot` sahne ağacından ayrıldığında sahiplendiği duraklatmayı bırakır ve bekleyen odak işini iptal eder; ağaca yeniden
girmek tutulan açık pencereler için ikisini de geri yükler. Dışarıdan sahiplenilen duraklatmalar korunur ve aynı karede
yeniden giriş kuyruktaki odak geri yüklemesini güvenle değiştirir.

Ağ oyunları için açık pencerelerin arkasında dünyanın çalışmayı sürdürmesi adına `pause_game` değerini `false` yapın ve
`screen_opened` ile `screen_closed` sinyallerine yanıt olarak yerel oynanış kontrollerini kendiniz devre dışı bırakın.

Görsel biçimlendirme proje temasından gelir; `FpsCounter`, `FpsCounter` tema türü çeşidini kullanır.

## Örnek, denetimler ve kapsam

Kökü `UiScreen` sınıfından türeyen herhangi bir `PackedScene` için yığına eklemek üzere `ui_root.open(menu_scene)` ve
kapatmak üzere `ui_root.close_top()` çağırın. Ekranın kapat düğmesini `request_close()` yöntemine bağlayın ve
**Inspector** (Denetleyici) içinde ilk odağı alacak denetime `initial_focus` atayın. Otomatik odak yerleşimden sonraki
karede çalışır; bir `screen_opened` işleyicisi ekran içinde bir denetime zaten odaklandıysa `UiRoot` o odağı korur.

Bir `screen_opened` veya `_ready()` kancası anında `request_close()` çağırabilir: iptal edilen `open()`, eski bir
`screen_opened` sinyali yaymadan `null` döndürür. Yenileme veya dil değişiminde `ActionTexts`, sabit başlıklardaki ve
yer tutuculardaki çevirileri korurken kullanıcı tarafından girilen metni ezmeden düzenlenebilir denetimlerdeki eylem
ipuçlarını günceller.

Demo deposunda `docs/tr/testing.md` içindeki komutla `tests/run_checks.gd -- settings_window localization input`
çalıştırın. Bu paketler pencere yığınlamasını, duraklatma sahipliğini, klavye odağını, yerelleştirilmiş eylem adlarını
ve arayüz girdi tüketimini doğrular.

Bu eklenti yalnızca pencere yaşam döngüsünü ve girdi adı biçimlendirmesini yönetir. Ayarları kalıcı olarak kaydetmez
veya oyun sistemlerine bağlamaz. `pause_game` değeri `false` olduğunda, kalıcı pencereler açıkken oynanış girdisini
kısıtlamak oyununuzun sorumluluğundadır.

## Belgeler

Demo deposunda: `docs/tr/systems/ui.md` ve pencereleri seviye geçişleriyle eşgüdümlemek için
`docs/tr/systems/levels.md`.

---

*Bu sayfa Iso & Orbit 2.0.0 sürümüne karşılık gelir.*
