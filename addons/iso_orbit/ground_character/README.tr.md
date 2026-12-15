<!-- translation of addons/iso_orbit/ground_character/README.md @ f04163af6cd9 -->
# Zemin Karakteri

[← Belge dizini (demo deposu)](../../../docs/tr/index.md)

[English](README.md) · [Español](README.es.md) · [日本語](README.ja.md) · [Português (Brasil)](README.pt_BR.md) · [Русский](README.ru.md) · **Türkçe** · [简体中文](README.zh_CN.md)

> Bu, [İngilizce orijinalin](README.md) çevirisidir; fark varsa İngilizce sürüm doğrudur.

Yerçekimi, adım hızından bağımsız zıplama (kenardan ayrıldıktan sonraki zıplama payı (coyote time) ve zıplama
arabelleği), özelleştirilebilir düşüş yerçekimi/son hızı, dayanıklılıklı hızlı koşu (sprint), merdiven çıkma ve inme ile
isteğe bağlı kenar koruması içeren hazır bir 3B karakter gövdesi (`GroundCharacter`). Yatay hareket takılabilir bir
`CharacterDrive` hareket kaynağından gelir (`NavigationMover` için `adapter_click_to_move_to_ground_character` kullanın
veya kendi hareket kaynağınızı yazın). Animasyonlar, görsel efektler, ses ve arayüz için zemin yüzeyi/normal/eğim
sorguları, `CharacterSounds`, `CharacterMonitor`, `HandSway`, `CharacterHover` ve `CharacterAppearance` dâhil sinyaller
ve sorgular sunar.

Iso & Orbit'in bir parçasıdır. Godot 4.7.2 ve 4.8 ile test edilmiştir. MIT lisansı (bkz. `LICENSE`).

## İçerik

| Dosya | Sınıf | Sorumluluk |
|---|---|---|
| `ground_character.gd` | `GroundCharacter` (`CharacterBody3D`) | Yerçekimi, zıplama, hızlı koşu, merdivenler, `move_and_slide()`, görsel dönüş, durum/animasyon sinyalleri ve sorguları (`get_ground_surface()`, `get_ground_normal()`, `get_ground_angle()`), `teleport()`, dışarıdan adımlama (`simulation_mode`, `simulate()`), komutlar, anlık görüntüler ve `REPLICA` oynatma (`show_state()`) |
| `ground_surface.gd` | `GroundSurface` (`RefCounted`) | Üzerinde durulabilir zemin teması (`position`, `height`, `normal`, `collider`, `get_slope_angle()`) |
| `character_drive.gd` | `CharacterDrive` (`Node`, soyut) | Adım başına yatay hız, bakış yönü, koşu/hızlı koşu hızları, komutlar ve yeniden oynatma durumu sağlar |
| `character_state.gd` | `CharacterState` (`RefCounted`) | `FULL`, `OWNER` ve `VISIBLE` dilimlerinde serileştirilebilir tam fizik adımı (physics tick) anlık görüntüsü |
| `character_drive_state.gd` | `CharacterDriveState` (`RefCounted`, soyut) | Hareket kaynağına özgü durum taban sınıfı |
| `character_tick_component.gd`, `character_component_state.gd` | `CharacterTickComponent`, `CharacterComponentState` (`RefCounted`, soyut) | `CharacterState` içinde taşınan adım eşzamanlı bileşen durumu (`CharacterHover` tarafından kullanılır) |
| `stamina_state.gd` | `StaminaState` (`RefCounted`) | Serileştirilebilir `Stamina` anlık görüntüsü |
| `fall_settings.gd` | `FallSettings` (`Resource`) | Aşağı doğru yerçekimi ölçeği, en yüksek düşüş hızı ve frenleme süresi |
| `ledge_guard.gd` | `LedgeGuard` (`Node`) | Uçurum kenarlarında yatay hareketi durdurur veya kaydırır; `constraining_changed`, `is_constraining()` ve `reset()` sunar. `GroundCharacter.restore_state()` sonrasında sinyal gelmez ve koruma yeniden çalışana kadar `is_constraining()` değeri `false` olur; yeniden oynatılan adımlar yalnızca dinleyicilerin en son duyduğuna göre olan bir değişikliği bildirir (`GroundCharacter` tarafından çağrılan `notify_restored()`, `set_replaying()`, `notify_replayed()`) |
| `stamina.gd` | `Stamina` (`Node`) | Bağımsız hızlı koşu dayanıklılık havuzu |
| `character_action_input.gd` | `CharacterActionInput` (`Node`) | Shift ve Space (Boşluk) **Input Map** (Girdi Haritası) eylemlerini `sprint_requested` ve `jump()` çağrılarına eşler |
| `character_sounds.gd` | `CharacterSounds` (`Node3D`) | Karakter sinyalleriyle sürülen uzamsal 3B ses |
| `hand_sway.gd` | `HandSway` (`Node`) | Eldeki eşyalar için adım salınımı ve yay eylemsizliği |
| `character_hover.gd` | `CharacterHover` (`Node3D`) | Yerden yüksekte görsel süzülme, pürüzsüz merdiven kayışı, salınım, eğilme, adım bastırma ve isteğe bağlı düşüş geçersiz kılması |
| `damped_spring.gd` | `DampedSpring` (`RefCounted`) | Alt adımlı skaler sönümlü yay |
| `character_monitor.gd` | `CharacterMonitor` (`Label`) | Durum sorguları ve olay geçmişi için canlı metin paneli; `character` atanmamışsa üst düğümündeki karakteri izler. `character` oyun sırasında değişebilir ve ağ kopyaları (network replica) desteklenir |
| `character_appearance.gd` | `CharacterAppearance` (`Node`) | Çalışma zamanı model değiştiricisi |
| `stamina_bar.gd`, `stamina_bar.tscn` | `StaminaBar` (`ProgressBar`) | `Stamina` sinyalleriyle sürülen HUD çubuğu |

Bağımsızdır — başka eklenti gerektirmez: `CharacterDrive` uygulayan herhangi bir düğümü `GroundCharacter.drive` alanına
atayın. Tıklayarak hareket navigasyonu için `addons/iso_orbit/click_to_move/` ve
`addons/iso_orbit/adapter_click_to_move_to_ground_character/` (`NavigationMoverDrive`) ile eşleştirin; bkz.
[tıklayarak hareket talimatları](../../../docs/tr/integration.md#hazır-gövdeyle-tıklayarak-hareket).

## Kurulum

1. Bu klasörü `res://addons/iso_orbit/ground_character/` konumuna kopyalayın (navigasyon hareketi kullanıyorsanız
   `click_to_move/` ve `adapter_click_to_move_to_ground_character/` ile birlikte).
2. Karakter hiyerarşisini kurun:

   ```
   Player               ground_character.gd betikli CharacterBody3D
   ├── CollisionShape3D
   ├── Visual           −Z yönüne bakan modeli tutan Node3D
   ├── NavigationMover  click_to_move eklentisinden
   ├── Drive            adapter_click_to_move_to_ground_character eklentisinden NavigationMoverDrive
   ├── LedgeGuard       isteğe bağlı
   └── Stamina          isteğe bağlı
   ```

   **Inspector** (Denetleyici) içinde `Drive.mover` alanını `NavigationMover` düğümüne; `Player` üzerinde `drive`,
   `visual`, `ledge_guard` ve `stamina` alanlarını atayın. Demo `floor_constant_speed` seçeneğini açar (karakter
   rampalarda hızını korur) ve karakterleri 1, 2 ve 4. katmanlarla (seviye, diğer karakterler, görünmez duvarlar)
   çarpışan 2. fizik katmanına yerleştirir. `get_ground_height()` ve `floor_mask` varsayılan `0` değerindeyken
   `LedgeGuard` gövdenin çarpışma maskesiyle arama yapar; bu yüzden diğer karakterler üzerinde durulabilir zemin
   sayılır. Onları dışarıda bırakmak için `LedgeGuard.floor_mask` maskesini 1 ve 4. katmanlara ayarlayın. Koruma,
   gövdenin `floor_max_angle` değerinden dik bir yüzeyi hiçbir zaman zemin saymaz. `NavigationMesh`
   **Agents → Max Climb** değerini `max_step_height` (0,3 m) ile eşleştirip fırınlanmış rotayı gerçek çarpıştırıcıyla
   sınayın, `LedgeGuard.max_drop >= max_step_height` tutun ve aşağı basamaklarda `stair_taken` istiyorsanız
   `floor_snap_length < max_step_height` tutun. Gövde seviyede döndürülmüş durabilir: karakter yalnızca `Visual`
   düğümünü gövdeye göre döndürür, başlangıçta gövdenin −Z yönüne bakar ve daha sonra `teleport(position, facing)` onu
   döndürür.
3. Klavyeyle hızlı koşu ve zıplama için `character_action_input.gd` betikli bir `Node` ekleyin, `character` alanını
   atayın ve **Project → Project Settings → Input Map** (Proje → Proje Ayarları → Girdi Haritası) altında `sprint`
   (Shift) ile `jump` (Space) eylemlerini ekleyin (eksik eylemler başlangıçta bir kez hata yazar ve etkin olmaz).
4. İsteğe bağlı yardımcılar: `AudioStreamPlayer3D` alt düğümleriyle `CharacterSounds`, `character` ve bir el düğümüne
   bağlı `HandSway`, `slot` ve `models` atanmış `CharacterAppearance` ile bir `CanvasLayer` içinde `CharacterMonitor`.
5. Görsel süzülme için `Visual` ile `Model` arasına (`Visual/Hover/Model`) `character_hover.gd` betikli bir `Node3D`
   ekleyin ve `CharacterAppearance.slot` alanını `Hover` düğümüne bağlayın. Süzülme yalnızca görsel modeli hareket
   ettirir, varsayılan olarak ayak seslerini bastırır ve isteğe bağlı olarak daha yavaş `FallSettings` uygular.
6. Temel düşüş yerçekimini/hızını özelleştirmek için isteğe bağlı olarak `GroundCharacter.fall` alanına bir
   `FallSettings` kaynağı atayın.

Kurulum hataları başlangıçta uyarı yazdırır (ve eksik `drive` **Scene** (Sahne) panelinde canlı uyarı gösterir).
Demonun `gdscript/player/player.tscn` sahnesinde 1,8 m'lik bir kapsül, açık `floor_constant_speed`, bir kenar koruması,
dayanıklılık ve başlangıçta kapalı olan, süzülürken daha yavaş düşüş için bir `FallSettings` kullanan bir süzülme
bulunur; demonun `settings_applier.gd` dosyası kaydedilmiş ayarları başlangıçta ve her değişiklikte bu değerlerin
bazılarının üzerine uygular. Hazır kahramanı kopyalamak için `docs/tr/integration.md`, modelleri değiştirmek için
`docs/tr/systems/characters.md` sayfasına bakın.

Yapay zekâ aynı gövdeye doğrudan `NavigationMover.move_to()`, `GroundCharacter.jump()` ve `sprint_requested` üzerinden
komut verebilir.

Yeniden oynatmalar veya ağ oyunu için `simulation_mode = SimulationMode.MANUAL` yapın ve adımları `simulate(delta)` ile
ilerletin; belirlenimci geri almalar için (yeniden oynatma güvenli `LedgeGuard` durumu dâhil) `create_state()`,
`capture_state()`, `restore_state()`, `command_given` ve `apply_command()` kullanın. Geri yüklenen durum, etkin düşüş
geçersiz kılmalarının (`set_fall_override()`) hangi göreli sırayla konduğunu da geri getirir; böylece eşit öncelikli
geçersiz kılmalar sıralarını korur. Bu sıra yalnızca `FULL` baytlarına girer, sahibin düzeltmesi alan eşin kendi
sırasını korur ve bir anlık görüntü ne bir kaynağı canlı tutar ne de serbest bırakılmış veya kaldırılmış bir kaynağı
geri getirir. Ağ kopyaları için `simulation_mode = SimulationMode.REPLICA` yapın ve `show_state()` çağırın: ağ
kopyaları adımları, zıplamaları ve inişleri simüle edilen bir karakter gibi bildirir; görsel ve ses bileşenleri
`is_on_ground()`, `get_ground_normal()` ve `get_ground_angle()` sorgularını kullandığından ağ kopyalarında da özdeş
davranır.

Bir komut, karakterin ne yapmak istediğini belirler (ilk fırsatta zıplamak, bir hedef, bir yön, bir bakış yönü, durmak);
bu yüzden bir adımda iki kez verilen komut karakteri bir kez verilmiş gibi yönlendirir. Oyuncusunun karakterini düzelten
bir ağ eşi buna dayanır: daha önceki bir durumu geri yükler, o zamandan beri geçen adımları yeniden oynatır ve geçerli
adımın komutlarını üstüne yeniden verir. Özel hareket kaynakları ve özel `CharacterTickComponent` uygulamaları iki
değişmezi korumalıdır: adımla değişen her alan durumda yer almalı ve aynı adım içinde aynı komutu tekrar uygulamak
eşgüçlü (idempotent) olmalıdır.

`GodotPhysics3D` üzerinde bir gövdenin yerçekimi, uzayına girdikten sonraki ilk fizik adımına kadar sıfır okunur; Jolt
Physics ise onu hemen bilir. O adımdan önce dışarıdan adımlanan bir gövde — örneğin bir ağ eşinin, ağaca girdiği
karede öngörmeye başladığı bir oyuncu karakteri — o zamana kadar uzayın kendi yerçekimini kullanır; Jolt Physics de ona
bunu verir. Yerçekimi alanları ilk adımından itibaren uygulanır. Bu, Godot 4.7.2 için bir geçici çözümdür ve her motor
güncellemesinde yeniden denetlenir.

## Örnek ve denetimler

`Player`, `NavigationMover` ve `NavigationMoverDrive` bağlandığında:

```gdscript
mover.move_to(Vector3(0, 0, -8))
character.sprint_requested = true
character.jump()
```

Demo deposunda `tests/run_checks.gd -- movement character_actions character_state replay drive` çalıştırın (komut
`docs/tr/testing.md` içindedir). Bu paketler hareketi, zıplama/dayanıklılığı, zemin yüzeylerini ve normallerini,
`LedgeGuard` kısıtlama sinyallerini/yeniden oynatma güvenliğini, `CharacterMonitor` çalışma zamanı geçişini,
merdivenleri, ışınlanmaları, `CharacterDrive` sözleşmesini, belirlenimci yeniden oynatmaları, iki kez verilen komutları
ve dünyaya yeni giren bir gövdenin ilk adımını hemen yürütmesini hem Jolt Physics hem `GodotPhysics3D` üzerinde
doğrular.

`GroundCharacter`, sahne ağacına girmeden önce `up_direction = Vector3.UP` ve atanmış bir `drive` gerektirir.
Navigasyon ve girdi ayrı paketlerdir; sesler ve model sahneleri oyuna aittir. `CharacterState` anlık görüntülerini
paylaşan eşler adım bileşenlerini aynı sırada kaydetmelidir.

## Belgeler

Demo deposunda: `docs/tr/integration.md`, `docs/tr/systems/locomotion.md`, `docs/tr/systems/input.md`
(`CharacterActionInput`), `docs/tr/systems/audio.md`, `docs/tr/systems/characters.md` ve `docs/tr/systems/levels.md`.

---

*Bu sayfa Iso & Orbit 2.0.0 sürümüne karşılık gelir.*
