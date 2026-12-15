<!-- translation of addons/iso_orbit/adapter_click_to_move_to_interactables/README.md @ 14bd32b328dd -->
# Tıklayarak Hareket → Etkileşimli Nesneler

[← Belge dizini (demo deposu)](../../../docs/tr/index.md)

> Bu, [İngilizce orijinalin](README.md) çevirisidir; fark varsa İngilizce sürüm doğrudur.

`PointClickMoveInput` ve `NavigationMover` (`addons/iso_orbit/click_to_move/`) bileşenlerini `InteractablePointer` ve
`Interactable` (`addons/iso_orbit/interactables/`) bileşenlerine bağlayan adaptör. Bağımsız eklentilerin hiçbiri
diğerine bağlı değildir: `ClickToInteract` hafif bir `PointClickMoveInput.click_filter` filtresi kurar, karakteri
tıklanan `Interactable` nesnesinin yaklaşma konumuna yürütür, hareketli nesneler için hedefi günceller ve varışta
etkinleştirmeyi devreder.

Iso & Orbit'in bir parçasıdır. Godot 4.7.2 ve 4.8 ile test edilmiştir. MIT lisansı (bkz. `LICENSE`).

## İçerik

| Dosya | Sınıf | Sorumluluk |
|---|---|---|
| `click_to_interact.gd` | `ClickToInteract` (`Node`) | Zemin işaretçisi koymadan veya basılı tutarak yönlendirmeyi başlatmadan etkileşimli nesneler üzerindeki Sol tuş basışlarını yakalar; zaten menzil içindeyse (veya tanımlı `approach_point` noktasındaysa) anında etkinleştirir, hareket etmeden önce navigasyonla ulaşılabilirliği denetler, hareketli hedefleri izler, çakışan hareket veya hedef kaybında iptal eder ve varışta `interact_action` ya da `Interactable.interact()` çağırır |

`addons/iso_orbit/click_to_move/` ve `addons/iso_orbit/interactables/` gerektirir.

## Kurulum

1. Bu klasörü `click_to_move` ve `interactables` ile birlikte `res://addons/iso_orbit/` içine kopyalayın.
2. Oyuncu sahnenize `InteractablePointer` ve `ClickToInteract` ekleyin; **Inspector** (Denetleyici) panelinde
   `pointer`, `move_input` ve `mover` alanlarını atayın:

   ```
   Hero
   ├── Character            (NavigationMover içerir)
   ├── PlayerInput          PointClickMoveInput
   ├── InteractablePointer  InteractablePointer (camera = Camera3D)
   └── ClickToInteract      ClickToInteract (pointer, move_input, mover)
   ```

3. İsteğe bağlı olarak `approach_started` sinyalini `OrbitCameraRig.end_follow_wait()` ve `ClickMarker.fade_out()`
   yöntemlerine bağlayın.
4. Tek oyunculu oyunlarda varışta doğrudan `Interactable.interact(actor)` çağrılması için `interact_action` alanını boş
   bırakın. Ağ oyunlarında ağ kopyalarını yerel olarak değiştirmek yerine etkinleştirmeleri sunucu komut ilkenize
   iletmek için `interact_action` atayın.
5. `move_input` üzerinde oyunun kendi `click_filter` filtresi zaten varsa `ClickToInteract` onu korur ve uyarı verir:
   bu durumda etkileşimli nesnelere tıklamak, zemine tıklamak gibi karakteri yalnızca oraya yürütür.

Adaptör, ağaca her girdiğinde kullandığı düğümlere bağlanır ve ağaçtan çıkınca bu bağlantıları bırakır; böylece oyun
onu başka bir üst düğüme taşıyabilir. `get_debug_facts()`, aktörün hangi nesneye yürüdüğünü bir hata ayıklama paneli
için bildirir.

## Denetimler ve kapsam

Demo deposunda `tests/run_checks.gd -- interactables` ve `tests/run_checks.gd -- net_demo_objects` çalıştırın (komut
`docs/tr/testing.md` içinde).

`ClickToInteract` hiçbir zaman oyuna özgü eylemleri kendisi yürütmez ve olağan `NavigationMover.move_to()` / `stop()` /
`face()` komutlarını gönderir; böylece istemci tarafı tahmin ve sunucu çoğaltması özel bir ağ hareket kodu olmadan
çalışmayı sürdürür.

---

*Bu sayfa Iso & Orbit 2.0.0 sürümüne karşılık gelir.*
