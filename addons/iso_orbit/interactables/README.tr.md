<!-- translation of addons/iso_orbit/interactables/README.md @ 55f4da49ac6f -->
# Etkileşimli Nesneler

[← Belge dizini (demo deposu)](../../../docs/tr/index.md)

[English](README.md) · [Español](README.es.md) · [日本語](README.ja.md) · [Português (Brasil)](README.pt_BR.md) · [Русский](README.ru.md) · **Türkçe** · [简体中文](README.zh_CN.md)

> Bu, [İngilizce orijinalin](README.md) çevirisidir; fark varsa İngilizce sürüm doğrudur.

İmleç geri bildirimi, tahribatsız vurgu katmanları ve birleşik menzil doğrulaması sunan, üzerine gelinebilir ve
kullanılabilir 3B dünya nesneleri: herhangi bir sahne öğesinin, geçidin veya karakterin altına bir `Interactable`
ekleyin, `InteractablePointer` düğümünü kameraya bağlayın ve her etkileşimin nasıl yürütüleceğine oyununuz veya ağ
sunucusu karar versin.

Godot 4.7 için Iso & Orbit'in parçasıdır. MIT lisansı (bkz. `LICENSE`).

## İçerik

| Dosya | Sınıf | Sorumluluk |
|---|---|---|
| `interactable.gd` | `Interactable` (`Area3D`) | Kendi fizik katmanında tıklama/üzerine gelme hacmi, birleşik `can_interact()` ve `get_refusal_reason()`, öncelik/mesafe seçicisi `pick_nearby()`, `approach_point` / en yakın navigasyon örgüsü yedeği, isteğe bağlı `track_proximity` sinyalleri (`actor_entered_range`, `actor_exited_range`) ve tahribatsız `material_overlay` vurguları |
| `interactable_pointer.gd` | `InteractablePointer` (`Node`) | Fare, kamera veya hedef hareketinde kare hızıyla sınırlı kamera ışınları, `priority` öncelik çözümlemesi, isteğe bağlı katı duvar engellemesi (`occluder_mask`), arayüz ve imleç modu bastırması ve otomatik imleç şekli geri yükleme |
| `interactable_debug_view.gd` | `InteractableDebugView` (`Node3D`) | `visible` değeri `true` olduğunda 3B tel kafes, yaklaşma noktası ve durum bilgisi gösteren isteğe bağlı hata ayıklama katmanı |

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
4. Oyun sahnenize (örneğin oyuncu kökünün altına) bir `InteractablePointer` düğümü ekleyin, **Inspector** (Denetleyici)
   içinde `camera` ve `default_highlight_material` alanlarını atayın; kamera döndürülürken, basılı tutarak yürünürken
   veya seviye değişirken üzerine gelmeyi duraklatmak için `suppress_check` ayarlayın.
5. `Interactable.interacted(actor)` sinyalini nesnenizin davranışına bağlayın. Sunucu yetkili çok oyunculu modda ağ
   kopyaları üzerinde yerel olarak `interact()` çağırmayın: etkileşimli nesnenin seviyeye göreli yolunu sunucuya
   gönderin ve sunucunun aynı `can_interact()` denetimiyle `interactable.interact(server_character)` çağırmasını
   sağlayın.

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

## Denetimler ve kapsam

Demo deposunda `tests/run_checks.gd -- interactables` çalıştırın (komut `docs/tr/testing.md` içinde).

`Interactable` hiçbir zaman girdi okumaz ve oyun durumunu kendi başına değiştirmez. Vurgular tamamen yerel görsel geri
bildirimdir ve ağ üzerinden çoğaltılmaz.

---

*Bu sayfa Iso & Orbit 2.0.0 sürümüne karşılık gelir.*
