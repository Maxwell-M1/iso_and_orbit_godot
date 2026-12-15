<!-- translation of addons/iso_orbit/cursors/README.md @ ebd8f37453c0 -->
# İmleçler

[← Belge dizini (demo deposu)](../../../docs/tr/index.md)

[English](README.md) · [Español](README.es.md) · [日本語](README.ja.md) · [Português (Brasil)](README.pt_BR.md) · [Русский](README.ru.md) · **Türkçe** · [简体中文](README.zh_CN.md)

> Bu, [İngilizce orijinalin](README.md) çevirisidir; fark varsa İngilizce sürüm doğrudur.

Godot'nun yerleşik `Input.CursorShape` yuvalarına bağlı, DPI duyarlı özel durağan ve animasyonlu donanım fare
imleçleri: **Inspector** (Denetleyici) panelinde yeniden kullanılabilir `CursorStyle` kaynakları oluşturun,
`CursorController` içinde şekilleri eşleyin ve herhangi bir oyun veya arayüz düğümünün standart
`Input.set_default_cursor_shape()` ya da `Control.mouse_default_cursor_shape` üzerinden imleç değiştirmesini sağlayın.

Iso & Orbit'in bir parçasıdır. Godot 4.7.2 ve 4.8 ile test edilmiştir. MIT lisansı (bkz. `LICENSE`).

## İçerik

| Dosya | Sınıf | Sorumluluk |
|---|---|---|
| `cursor_style.gd` | `CursorStyle` (`Resource`) | `frames`, `fps`, `hotspot`, `base_size`, `loop`, `AtlasTexture` bölge kırpma ve içe aktarılan dokunun piksellerinden 16–256 piksel aralığına sabitlenmiş hazırlama ile durağan (1 kare) veya animasyonlu (çok kareli) imleç tanımı |
| `cursor_binding.gd` | `CursorBinding` (`Resource`) | **Inspector** (Denetleyici) düzenlemesi için türlendirilmiş `Input.CursorShape`–`CursorStyle` eşleme girdisi |
| `cursor_controller.gd` | `CursorController` (`Node`) | Hazırlanan imleçleri `Input.CursorShape` yuvalarına kaydeder, pencerenin bulunduğu ekranın görüntü ölçeğini izler (macOS: mantıksal noktalar), `cursor_scale` ve görüntü ölçeği değişikliklerine tepki verir, VRAM ile sıkıştırılmış kareler için uyarır ve animasyonlu şekilleri yalnızca etkinken ilerletir |

Bağımsızdır — başka eklenti gerektirmez. Standart `Input.CursorShape` yuvaları sayesinde
`addons/iso_orbit/interactables/` ve tüm arayüz denetimlerinden ayrı çalışır (adaptör gerekmez).

## Kurulum

1. Bu klasörü `res://addons/iso_orbit/cursors/` yoluna kopyalayın.
2. Bir veya daha fazla `CursorStyle` kaynağı (`.tres`) oluşturun:
   - Durağan bir imleç için `frames` içine tek bir `Texture2D`, animasyonlu bir imleç için birden fazla kare (veya
     `AtlasTexture` dilimleri) ekleyin.
   - İlk kaynak karenin pikselleri cinsinden `hotspot`, `base_size` (varsayılan %100 ölçek ve 1,0 DPI'da 48 px) ve
     animasyonlar için `fps` / `loop` değerlerini ayarlayın.
   - İmleç görüntülerini mipmap olmadan **Lossless** olarak içe aktarın (**Import** (İçe Aktar) paneli:
     **Compress → Mode** Lossless, **Mipmaps → Generate** kapalı). Donanım imleci dokunun piksellerini olduğu gibi
     kullanır; bu yüzden VRAM ile sıkıştırılmış bir kare keskin kenarlarını kaybeder ve `CursorController` böyle bir
     kare için uyarı verir.
3. Ana sahnenize bir `CursorController` düğümü ekleyin, `bindings` altına `CursorBinding` girdileri yerleştirin ve her
   `Input.CursorShape` yuvasını kendi `CursorStyle` kaynağıyla eşleyin.
4. İsteğe bağlı olarak bir kullanıcı ölçek kaydırıcısını `CursorController.cursor_scale` (0,5–2,5) özelliğine bağlayın.
   Her değişiklik hazırlanan kare önbelleğini anında yeniden oluşturur.

Fare yakalandığında `pin_cursor(shape, point)` ile imlecin etkin noktasını görünüm alanında sabitleyin. Görüntü,
donanım imleciyle aynı kareleri ve ölçeği kullanır. Fare serbest bırakıldığında `unpin_cursor()` çağırın. Fare
yakalamayı oyun yönetir.

## Performans ve platform notları

- Kareler, `CursorController` başlatıldığında veya `cursor_scale`, DPI ya da bağlı bir `CursorStyle` değiştiğinde tek
  seferde `ImageTexture` örneklerine ölçeklenir — `_process` içinde kare başına hiç bellek ayrılmaz.
- Bağlı tüm stiller tek kareli olduğunda `_process` kapatılır; yalnızca Windows'ta açık kalır ve orada görüntü ölçeğini
  her `DPI_CHECK_INTERVAL` (0,5 sn) aralığında denetler.
- Kontrolcü, ağaca her girdiğinde imleçlerini kaydeder ve ağaçtan çıkınca onları temizler; böylece oyun onu başka bir
  üst düğüme taşıyabilir.
- Animasyonlu stiller yalnızca bağlı `Input.CursorShape` yuvası etkinken ilerler (`Input.get_current_cursor_shape()`) ve
  `Input.set_custom_mouse_cursor()` yöntemini sadece kare dizini değiştiğinde çağırır; şekil değiştiğinde animasyon
  zamanlayıcısı sıfırlanır.
- Donanım imleç görüntüleri fiziksel piksel kullanır, bu yüzden `CursorController` boyutlarını görüntü ölçeğiyle
  çarpar (`resolve_dpi_scale()`). Windows'ta bu değer, pencerenin bulunduğu ekranın DPI değerinin 96'ya bölümüdür
  (%150 için 1,5). Windows bu değerin değiştiğini bildirmez; bu yüzden kontrolcü değeri saniyede iki kez denetler ve
  pencere başka ölçekli bir ekrana geçtiğinde imleçleri yeniden hazırlar. Wayland, Android ve web bir ekran ölçeği
  bildirir; X11 bildirmez, bu yüzden orada imleçler boyutlarını korur. macOS'ta donanım imleçleri mantıksal noktalarla
  boyutlandırılır ve Retina ekranlarda işletim sistemi tarafından ölçeklenir; bu nedenle ek çarpan uygulanmaz. Son
  imleç kenarları her zaman 16–256 px aralığında sınırlandırılır.

## Denetimler ve kapsam

Demo deposunda `tests/run_checks.gd -- cursors` çalıştırın (komut `docs/tr/testing.md` içinde).

`DisplayServer.cursor_get_shape()` yönteminin her zaman `CURSOR_ARROW` döndürdüğü başsız (headless) testlerde etkin
şekli `CursorController.step_animation(delta, shape)` yöntemine geçirin veya `CursorController.active_shape_override`
alanını ayarlayın.

---

*Bu sayfa Iso & Orbit 2.0.0 sürümüne karşılık gelir.*
