<!-- translation of addons/iso_orbit/interactables/README.md @ 7363847bce5b -->
# Etkileşimli Nesneler

[← Belge dizini (demo deposu)](../../../docs/tr/index.md)

[English](README.md) · [Español](README.es.md) · [日本語](README.ja.md) · [Português (Brasil)](README.pt_BR.md) · [Русский](README.ru.md) · **Türkçe** · [简体中文](README.zh_CN.md)

> Bu, [İngilizce orijinalin](README.md) çevirisidir; fark varsa İngilizce sürüm doğrudur.

İmleç geri bildirimi, tahribatsız vurgu katmanları ve birleşik menzil doğrulaması sunan, üzerine gelinebilir ve
kullanılabilir 3B dünya nesneleri: herhangi bir sahne öğesinin, geçidin veya karakterin altına bir `Interactable`
ekleyin, `InteractablePointer` düğümünü kameraya bağlayın ve her etkileşimin nasıl yürütüleceğine oyununuz veya ağ
sunucusu karar versin.

Iso & Orbit'in bir parçasıdır. Godot 4.7.2 ve 4.8 ile test edilmiştir. MIT lisansı (bkz. `LICENSE`).

## İçerik

| Dosya | Sınıf | Sorumluluk |
|---|---|---|
| `interactable.gd` | `Interactable` (`Area3D`) | Kendi fizik katmanında tıklama/üzerine gelme hacmi, birleşik `can_interact()` ve `get_refusal_reason()`, öncelik/mesafe seçicisi `pick_nearby()`, `approach_point` / en yakın navigasyon örgüsü yedeği, isteğe bağlı `track_proximity` sinyalleri (`actor_entered_range`, `actor_exited_range`) ve tahribatsız `material_overlay` vurguları |
| `interactable_pointer.gd` | `InteractablePointer` (`Node`) | Fare, kamera veya hedef hareketinde kare hızıyla sınırlı kamera ışınları, `priority` öncelik çözümlemesi, isteğe bağlı katı duvar engellemesi (`occluder_mask`), arayüz ve imleç modu bastırması, otomatik imleç şekli geri yükleme ve `get_debug_facts()` (gördüklerini bir hata ayıklama paneli için veri olarak verir) |
| `interactable_debug_view.gd` | `InteractableDebugView` (`Node3D`) | `visible` değeri `true` olduğunda tıklama hacimlerini, yaklaşma noktalarını ve menzilleri 3B olarak gösteren isteğe bağlı katman |

Bağımsızdır — başka eklenti gerektirmez. Uzaktan tıklanan bir `Interactable` nesnesine bir `NavigationMover` düğümünü
otomatik yürütmek için `addons/iso_orbit/click_to_move/` ve `addons/iso_orbit/adapter_click_to_move_to_interactables/`
(`ClickToInteract`) ekleyin.

## Kurulum

1. Bu klasörü `res://addons/iso_orbit/interactables/` yoluna kopyalayın.
2. **Project → Project Settings → Layer Names → 3D Physics** (Proje → Proje Ayarları → Katman İsimleri → 3B Fizik)
   altında tıklanabilir etkileşimli nesneler için bir fizik katmanı ayırın (varsayılan katman 5, maske biti `16`).
3. Herhangi bir etkileşimli 3B nesnenin alt düğümü olarak bir `Interactable` ekleyin ve nesneyi yakından saran bir veya
   daha fazla `CollisionShape3D` alt düğümü yerleştirin:

   ```
   Lever              StaticBody3D
   ├── Mechanism      Node3D (görsel örgüler)
   ├── SolidCollision CollisionShape3D (katman 1)
   └── Interactable   Area3D (interactable.gd, katman 5, maske 0)
       └── ClickShape CollisionShape3D
   ```

   **Inspector** (Denetleyici) panelinde `prompt_text`, `cursor_shape`, `priority`, `user_group`, `interaction_range`
   (her zaman nesnenin kendisinden ölçülür) veya `proximity_area` (geçit zemini ya da tek taraflı paspas gibi özel bir
   `Area3D` tetikleyicisi), isteğe bağlı `approach_point` (fare tıklamalarının aktörü yürüttüğü menzil içi `Marker3D`)
   ve `highlight_target` / `highlight_material` alanlarını yapılandırın. Yakındaki aktörlerin klavye eylem istemi de
   alması gerekiyorsa `track_proximity` seçeneğini açın (`actor_entered_range` / `actor_exited_range`).
   **Inspector** (Denetleyici), bir `Interactable` nesnesinin **Collision → Layer**, **Mask** ve **Monitoring**
   değerlerini tıklama katmanına, boş maskeye ve kapalı izlemeye geri döndürür.
4. Oyun sahnenize (örneğin oyuncu kökünün altına) bir `InteractablePointer` düğümü ekleyin, **Inspector** (Denetleyici)
   içinde `camera` ve `default_highlight_material` alanlarını atayın; kamera döndürülürken, basılı tutarak yürünürken
   veya seviye değişirken üzerine gelmeyi duraklatmak için `suppress_check` ayarlayın.
5. `Interactable.interacted(actor)` sinyalini nesnenizin davranışına bağlayın. Sunucu yetkili çok oyunculu modda ağ
   kopyaları üzerinde yerel olarak `interact()` çağırmayın: etkileşimli nesnenin seviyeye göreli yolunu sunucuya
   gönderin ve sunucunun aynı `can_interact()` denetimiyle `interactable.interact(server_character)` çağırmasını
   sağlayın.
6. Bir tuşun yakındaki hangi hedefe etki edeceğini seçmek için hedeflerin konumlarını ve önceliklerini
   `Interactable.pick_nearby()` yöntemine verin: önce en yüksek öncelikli, sonra en yakın hedefin dizinini döndürür
   (histerezis ve bakış yönü eşitlik bozmasıyla). Hedefler etkileşimli nesneler (onların `get_range_anchor()` noktası)
   veya oyunun sunduğu portallar gibi başka herhangi bir şey olabilir.

## Vurgular ve özel imleçler

- Vurgular etkinken `highlight_target` (veya üst `Node3D`) altındaki `MeshInstance3D` düğümlerinin
  `GeometryInstance3D.material_overlay` özelliğine bir `Material` atar; `Label3D`, `Sprite3D` ve parçacıkları atlar.
  Örgüler her etkinleştirmede yeniden toplandığı için dinamik oluşturulan veya değiştirilen modeller ek bağlantı
  gerektirmeden çalışır. Adlandırılmış vurgu kaynakları (`set_hovered()` ve `set_highlight_source()`) bağımsızdır;
  böylece imleçle üzerine gelme ile yakındaki tuş istemi birbirini iptal etmez ve bir örgünün önceki katmanı yalnızca
  tüm kaynaklar serbest kaldığında ve üzerinde hâlâ `Interactable` tarafından uygulanan vurgu malzemesi duruyorsa geri
  yüklenir.
- `InteractablePointer`, imleci `Input.set_default_cursor_shape()` ile değiştirir ve `Input.mouse_mode` değerine hiç
  dokunmaz. Özel imleç dokuları kullanan oyunlar başlangıçta `Input.set_custom_mouse_cursor()` ile `Input.CursorShape`
  yuvalarına DPI ölçekli dokular kaydedebilir.

## Yaşam döngüsü ve hata ayıklama

- `Interactable` ve `InteractablePointer`, ağaca her girdiklerinde kullandıkları düğümlere bağlanır ve ağaçtan
  çıkınca bu bağlantıları bırakır; böylece oyun onları başka bir üst düğüme taşıyabilir. Bir duraklatmadan veya ağaca
  dönüşten sonra işaretçi, farenin hareket etmesini beklemeden yeniden seçim yapar; üzerine gelinen bir nesne serbest
  bırakılırsa bu, `hovered_changed` ile `null` olarak bildirilir.
- `InteractableDebugView` yalnızca dünyada çizer: zemindeki bir çizgi titremesin diye her çizgiyi kameraya doğru biraz
  kaydırır (`lift_toward_camera`) ve bir çizgi hiçbir zaman bir `Label3D` tabelasının yazısını örtmesin diye diğer tüm
  yarı saydam şeylerin altında çizer. Küçük bir halka, aktörün bir nesneyi kullanmadan önce üzerine yürüdüğü noktayı
  gösterir: nesnenin `approach_point` noktası (nesneye giden bir çizgiyle) veya `proximity_area` alanının yeri. İkisi
  de olmayan bir nesnenin böyle bir noktası yoktur, çünkü aktör menzil halkasına girer girmez onu kullanır. Metin için
  bir hata ayıklama panelini `InteractablePointer.get_debug_facts()` ile besleyin: üzerine gelinen nesne, onun önceliği
  ve menzili, kaç etkileşimli nesne olduğu, ışın sayısı ve üzerine gelmenin bastırılıp bastırılmadığı.

## Denetimler ve kapsam

Demo deposunda `tests/run_checks.gd -- interactables` çalıştırın (komut `docs/tr/testing.md` içinde).

`Interactable` hiçbir zaman girdi okumaz ve oyun durumunu kendi başına değiştirmez. Vurgular tamamen yerel görsel geri
bildirimdir ve ağ üzerinden çoğaltılmaz.

---

*Bu sayfa Iso & Orbit 2.0.0 sürümüne karşılık gelir.*
