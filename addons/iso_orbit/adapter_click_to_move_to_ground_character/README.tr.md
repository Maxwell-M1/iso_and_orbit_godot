<!-- translation of addons/iso_orbit/adapter_click_to_move_to_ground_character/README.md @ d4c0a9bf47f9 -->
# Tıklayarak Hareket → Zemin Karakteri

[← Belge dizini (demo deposu)](../../../docs/tr/index.md)

> Bu, [İngilizce orijinalin](README.md) çevirisidir; fark varsa İngilizce sürüm doğrudur.

`NavigationMover` (`addons/iso_orbit/click_to_move/`) düğümünü `GroundCharacter` (`addons/iso_orbit/ground_character/`)
düğümüne bağlayan adaptör. İki eklenti de birbirine bağımlı değildir: `GroundCharacter` her fizik adımında (physics
tick) kendi `CharacterDrive` hareket kaynağını (`GroundCharacter.drive`) sorgular ve `NavigationMoverDrive` bu arayüzü
bir `NavigationMover` kullanarak karşılar. Karakterler tıklayarak hareket, kameraya göre WASD veya navigasyon tabanlı
yapay zekâ ile hareket ettiğinde bu adaptörü kopyalayın; `GroundCharacter` düğümünü özel bir `CharacterDrive` ile
sürüyorsanız atlayın.

Iso & Orbit'in bir parçasıdır. Godot 4.7.2 ve 4.8 ile test edilmiştir. MIT lisansı (bkz. `LICENSE`).

## İçerik

| Dosya | Sınıf | Sorumluluk |
|---|---|---|
| `navigation_mover_drive.gd` | `NavigationMoverDrive` (`Node`) | `NavigationMover` ile `GroundCharacter` arasında köprü kurar: her fizik adımında yatay hız ve bakış yönü hesaplar, komutları karaktere iletir, hızlı koşu (sprint) çarpanlarını uygular, animasyon karışımları için hareket hızlarını sunar ve yeniden oynatmalar için hareket kaynağı durumunu yakalar/geri yükler |
| `navigation_mover_drive_state.gd` | `NavigationMoverDriveState` (`RefCounted`) | `MoverState` saran türlendirilmiş hareket kaynağı anlık görüntüsü; tam durum navigasyon yolunu içerir, sahip istemcinin öngörü anlık görüntüsü yolu atlar ve uzak ağ kopyalarının (network replica) hiçbirine ihtiyacı yoktur |

`addons/iso_orbit/click_to_move/` ve `addons/iso_orbit/ground_character/` gerektirir.

## Kurulum

1. Bu klasörü `click_to_move` ve `ground_character` ile birlikte `res://addons/iso_orbit/` içine kopyalayın.
2. **Scene** (Sahne) panelinde `GroundCharacter` gövdenizin altına (`NavigationMover` yanına)
   `navigation_mover_drive.gd` betikli bir `Node` ekleyin. **Inspector** (Denetleyici) içinde hareket kaynağının `mover`
   özelliğini `NavigationMover` düğümüne ve karakterin `drive` özelliğini bu hareket kaynağı düğümüne atayın:

   ```
   Player           ground_character.gd betikli CharacterBody3D; drive = Drive
   ├── NavigationMover
   └── Drive        navigation_mover_drive.gd; mover = NavigationMover
   ```

3. Komutları her zamanki gibi `NavigationMover` düğümüne verin: `PointClickMoveInput`, `PatrolController` veya özel
   yapay zekâ `move_to()`, `steer()` ve `stop()` çağırır. `GroundCharacter` hareket yönlendiricisinin hızını izler,
   `sprint_requested` değeri `true` iken hızlı koşar ve modelini hareket yönlendiricisinin bakış yönüne döndürür.

`mover` atanmamışsa veya aynı üst `GroundCharacter` düğümünü paylaşmıyorsa `NavigationMoverDrive`, **Scene** (Sahne)
panelinde bir yapılandırma uyarısı gösterir. Iso & Orbit 2.0 öncesinde kaydedilmiş ve hâlâ kaldırılan
`GroundCharacter.mover` özelliğine başvuran sahneler yüklemede bir kez geçiş mesajı yazar ve aynı ipucunu yapılandırma
uyarısı olarak gösterir.

## Denetimler ve kapsam

Demo deposunda `docs/tr/testing.md` içindeki komutla `tests/run_checks.gd -- drive replay` çalıştırın. Bu paketler komut
iletimini, hız ve hızlı koşu çarpanlarını, türlendirilmiş durum yakalama/geri yüklemeyi ve `GroundCharacter` ile
belirlenimci yeniden oynatmayı doğrular.

Hem `NavigationMover` hem `NavigationMoverDrive` aynı `GroundCharacter` düğümünün doğrudan alt düğümleri olmalıdır.
Adaptör yalnızca yatay hız ve bakış yönü sağlar; yerçekimi, zıplama, merdivenler, kenar koruması ve gövde çarpışması
`GroundCharacter` sorumluluğunda kalır. 2.0 öncesi karakterleri geçirirken mevcut `NavigationMover` ayarlarınızı ve
düğüm başvurularınızı koruyun — tam sahne ve kod geçiş adımları için `docs/tr/migration-2.0.md` sayfasına bakın.

## Belgeler

Demo deposunda: `docs/tr/systems/locomotion.md` ve `docs/tr/integration.md`.

---

*Bu sayfa Iso & Orbit 2.0.1 sürümüne karşılık gelir.*
