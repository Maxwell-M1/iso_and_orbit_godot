<!-- translation of addons/iso_orbit/click_to_move/README.md @ b0fefae9af9f -->
# Tıklayarak Hareket

[← Belge dizini (demo deposu)](../../../docs/tr/index.md)

[English](README.md) · [Español](README.es.md) · [日本語](README.ja.md) · [Português (Brasil)](README.pt_BR.md) · [Русский](README.ru.md) · **Türkçe** · [简体中文](README.zh_CN.md)

> Bu, [İngilizce orijinalin](README.md) çevirisidir; fark varsa İngilizce sürüm doğrudur.

İzometrik ve yukarıdan bakışlı oyunlar için tıklayarak hareket: bir navigasyon yolunu izleyip erişilebilir ucunda
onu aşmadan durmak için zemine Sol tuşla tıklayın; imleci takip etmek için Sol tuşu basılı tutun. Sabit ivmelenme ve
frenleme, sınırlı dönüş hızı, dururken anında yön değiştirme, Sağ tuş + WASD ile kameraya göre hareket ve Sol tuş
basılıyken rotayı kaybetmeden Sağ tuşla etrafa bakma sunar.

Iso & Orbit'in bir parçasıdır. Godot 4.7.2 ve 4.8 ile test edilmiştir. MIT lisansı (bkz. `LICENSE`).

## İçerik

| Dosya | Sınıf | Sorumluluk |
|---|---|---|
| `locomotion_settings.gd` | `LocomotionSettings` (`Resource`) | Taban hız, ivmelenme, frenleme, dönüş hızı, hızlı koşu (sprint) ve geri gitme çarpanları |
| `ground_motion.gd` | `GroundMotion` (`RefCounted`) | Düğümsüz kinematik: istenen yön ve kalan mesafe → yatay hız |
| `navigation_mover.gd` | `NavigationMover` (`Node`) | `move_to()`, `steer()`, `stop()`, `halt()`, `face()`, `get_distance_left()`; gövdeyi hareket ettirmeden hız döndürür. Yeniden oynatmalar veya ağ oyunu için `command_given` yayar ve `apply_command()`, `capture_state()` ile `restore_state()` destekler |
| `mover_state.gd` | `MoverState` (`RefCounted`) | Adımla değişen hareket yönlendiricisi anlık görüntüsü (yol dâhil); yollu veya yolsuz ikili serileştirme |
| `point_click_move_input.gd` | `PointClickMoveInput` (`Node`) | Sol tuş, Sağ tuş ve Sağ tuş + WASD → hareket yönlendiricisi komutları; `hold_started`, `hold_ended` (her `hold_started` kendi `hold_ended` sinyalini alır), `hold_steer_changed`, `destination_picked`, `run_requested` yayar; `is_holding()`, `get_hold_steer()` (basılı tutmayı neyin yönlendirdiği: imleç, kamera veya etrafa bakma) ve `cancel()` sunar; `click_filter`, bir Sol tuş basışını önce başka bir düğümün almasını sağlar |
| `click_marker.gd`, `click_marker.tscn` | `ClickMarker` (`Node3D`) | Zemin hedef halkası (`show_at(point, normal = Vector3.UP)` eğim hizalamasını destekler) |
| `navigation_path_view.gd` | `NavigationPathView` (`Node3D`) | Kalan navigasyon yolunu görselleştiren isteğe bağlı hata ayıklama çizgisi |
| `patrol_controller.gd` | `PatrolController` (`Node`) | Bir karakteri seviyedeki `Path3D` boyunca `waypoint_wait`, `cycle_wait` ve ileri engel algılamasıyla (`state_changed`, `get_blocker()`, `blocked_long_enough`) yürütür |

Bağımsızdır — başka eklenti gerektirmez. Yerçekimi, zıplama, merdivenler, hızlı koşu ve kenar koruması içeren hazır bir
gövde için `addons/iso_orbit/ground_character/` ve `addons/iso_orbit/adapter_click_to_move_to_ground_character/`
(`NavigationMoverDrive`) ekleyin.

## Kurulum

1. Bu klasörü `res://addons/iso_orbit/click_to_move/` konumuna kopyalayın.
2. Seviyeniz için bir `NavigationMesh` fırınlayın: **Scene** (Sahne) panelinde `NavigationRegion3D` düğümünü seçin,
   **Agents → Radius** ve **Max Climb** ayarlarını karakterinize uydurun ve **3B görünüm araç çubuğunda** **Bake
   NavigationMesh** düğmesine tıklayın. Örgü yoksa veya yol boşsa hareket yönlendiricisi düz çizgi hareketine düşer;
   kısmi yol en yakın erişilebilir noktada durur. Gövdenizin yine de kendi fizik çarpıştırıcısına ve zemin geometrisine
   ihtiyacı vardır.
3. `NavigationMover` düğümünü karakter gövdenizin doğrudan alt düğümü olarak ekleyin. Her fizik adımında (physics tick)
   `move_and_slide()` öncesinde bir kez `compute_velocity(delta)` çağırın:

   ```gdscript
   extends CharacterBody3D

   @onready var mover: NavigationMover = $NavigationMover


   func _physics_process(delta: float) -> void:
   	var planar := mover.compute_velocity(delta)
   	velocity.x = planar.x
   	velocity.z = planar.z
   	if not is_on_floor():
   		velocity += get_gravity() * delta
   	move_and_slide()
   ```

   `NavigationMover.settings` alanına bir `LocomotionSettings` kaynağı atayın (veya betik varsayılanları için boş
   bırakın). Her karakterin bağımsız ayara ihtiyacı varsa **Inspector** (Denetleyici) içinde **Make Unique** (Benzersiz
   Yap) seçeneğine tıklayın; alanları düzenlemek o kaynağı paylaşan tüm karakterleri etkilerken `mover.settings`
   özelliğini yeniden atamak yalnızca tek karaktere hemen uygulanır.
4. Oyuncu kontrolleri için sahnenin herhangi bir yerine `point_click_move_input.gd` betikli bir `Node` ekleyin ve
   **Inspector** (Denetleyici) içinde `mover` ile `camera` alanlarını atayın. **Project → Project Settings → Input Map**
   (Proje → Proje Ayarları → Girdi Haritası) altında `move_to_cursor` (Sol tuş), `camera_rotate` (Sağ tuş) ile
   `move_forward`, `move_back`, `move_left`, `move_right` (WASD, fiziksel tuşlar) eylemlerini ekleyin; eksik eylemler
   başlangıçta bir kez hata yazar ve etkin olmaz. Sol tuş ışınları `ground_mask` (varsayılan katman 1) kullanır —
   karakterleri ve görünmez sınırları bu maskenin dışında tutun. `addons/iso_orbit/orbit_camera/` ile birlikte
   `run_requested` sinyalini `OrbitCameraRig.end_follow_wait()` yöntemine bağlayın (`hold_pending_changed` sinyalini
   `set_follow_paused()` yöntemine bağlamayın). `look_around_while_held`, `camera_steer_action` eyleminin
   `OrbitCameraRig.rotate_action` (`camera_rotate`) ile eşleştiğini varsayar.
5. Yapay zekâ için `NavigationMover` düğümüne doğrudan `move_to(point)`, `steer(direction)` ve `stop()` ile komut
   verin; `arrived` sinyalini dinleyin ve `get_distance_left()` sorgusunu kullanın.
6. Devriyeler için gövdenin altında `NavigationMover` yanına `patrol_controller.gd` betikli bir `Node` ekleyin,
   seviyede yürünebilir alan içinden bir `Path3D` çizin ve `route` özelliğine atayın. `state_changed(state, previous)`
   ile `blocked_long_enough(blocker)` sinyallerine bağlanın veya `get_blocker()` sorgusunu okuyun. Engelleyen
   karakterleri algılamak için devriye gövdesinin `collision_mask` maskesine onların fizik katmanını ekleyin.

Hazır kahramanı aktarma kılavuzu için `docs/tr/integration.md`, ayrıntılı girdi kipleri ve imleç davranışı için
`docs/tr/systems/input.md` sayfasına bakın.

## Denetimler ve kapsam

Demo deposunda `tests/run_checks.gd -- movement input patrol drive` çalıştırın (komut `docs/tr/testing.md` içindedir).
Bu paketler yola varışı, `get_distance_left()` sorgusunu, ivmelenmeyi, Sol tuş/Sağ tuş basış sırasını,
`hold_ended`/`is_holding()` durumlarını, her basılı tutma türünde `get_hold_steer()`/`hold_steer_changed` değerlerini,
eğime hizalanan `ClickMarker` işaretçisini, kameraya göre yönlendirmeyi, devriye durumlarını/engelleyicilerini,
ertelenmiş devriye başlangıcını, ayrılmış hareket yönlendiricisi yeniden kurulumlarını ve `NavigationMoverDrive`
adaptörünü doğrular.

`NavigationMover` yalnızca yatay hız hesaplar — çarpışma ve yerçekimi gövdeye aittir. Navigasyon haritasını üst
gövdesinin dünyasından alır. `ground_mask` (fizik ışın atım katmanları) ve `navigation_layers` (yürünebilir bölgeler)
bağımsız maskelerdir. Kısmi bir yolda `arrived`, istenen noktaya varıldığı değil, yolun erişilebilir kısmının bittiği
anlamına gelir.

## Belgeler

Demo deposunda: `docs/tr/integration.md`, `docs/tr/systems/locomotion.md` ve `docs/tr/systems/input.md`.

---

*Bu sayfa Iso & Orbit 2.0.0 sürümüne karşılık gelir.*
