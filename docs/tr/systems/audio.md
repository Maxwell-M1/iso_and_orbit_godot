<!-- translation of docs/en/systems/audio.md @ 059f0bc70ebd -->
# Ses

[← Belge dizini](../index.md)

> Bu, [İngilizce orijinalin](../../en/systems/audio.md) çevirisidir; fark varsa İngilizce sürüm doğrudur.

`GroundCharacter`, ayrık hareket olayları için sinyaller yayar (`stepped(sprinting)`, `jumped`, `landed(impact_speed)`
ve `sprint_changed(sprinting)`; bkz. [Karakterin bildirdikleri](locomotion.md#karakterin-bildirdikleri)). Ses, görsel
efektler (VFX) ve animasyonlar bu sinyallere bağlanırken `GroundCharacter` bunlardan bağımsız kalır. Adımlar devre dışı
veya bastırılmış olduğunda (`steps_enabled` değeri `false` veya `CharacterHover` süzülüyorken), `footsteps_enabled`
durumundan bağımsız olarak ayak sesi çalmaz. 2 m/sn hızla alçalan süzülen bir kahraman `landing_min_speed` (2,5 m/sn)
altında yere değer; `landed` olmadan `touched_floor` yayar ve dolayısıyla iniş sesi çalmaz.

## CharacterSounds

`CharacterSounds` (`Hero/Character/Sounds`), `AudioStreamPlayer3D` alt düğümleri içeren bir `GroundCharacter` alt
`Node3D` düğümüdür; böylece sesler karakterden uzamsal olarak yayılır ve NPC'ler ile ağ kopyaları (network replica) için
de aynı şekilde çalışır. `CharacterSounds` düğümünü kaldırmak karakter fiziğini ve oynanışı değiştirmez — yalnızca
sessiz olur.

| Ses | Alt düğüm | Davranış |
|---|---|---|
| Ayak sesleri | `Footsteps` | ±%8 perde ve ses düzeyi rastgeleleştirmesiyle dört çeşidi sırayla çalan `AudioStreamRandomizer` (en fazla 3 eşzamanlı ses). Hızlı koşu (sprint) sırasında perdeyi (`sprint_step_pitch = 1.08`) ve ses düzeyini (`+2 dB`) artırır; adımlar mesafeyi izlediği için tempo doğal olarak hızlanır |
| Zıplama | `Jump` | Ayak itişi ve kumaş hışırtısı |
| İniş | `Land` | Düşüş hızına göre ölçeklenen çarpma sesi: `land_full_speed` (10 m/sn) hızında tam ses düzeyi, `min_land_volume` (`0.3` / %30) alt sınırıyla |
| Hızlı koşu başlangıcı | `SprintStart` | Hızlı koşu başladığında itiş ve yükselen hava akımı |
| Hızlı koşu | `SprintLoop` | `sprint_loop_fade` (0,25 sn) boyunca açılıp kısılan 2 sn'lik hızlı nefes ve hava döngüsü |

| Özellik | Varsayılan | Anlam |
|---|---|---|
| `character` | üst düğüm | Sinyalleri çalmayı tetikleyen kaynak `GroundCharacter` |
| `footsteps`, `jump`, `land`, `sprint_start`, `sprint_loop` | — | `AudioStreamPlayer3D` alt düğüm başvuruları |
| `footsteps_enabled`, `jump_enabled`, `sprint_enabled` | `true` (`player.tscn` içinde `sprint_enabled = false`) | Kategori bazlı ses anahtarları (`jump_enabled` zıplama ve inişi; `sprint_enabled` başlangıç ve döngüyü kapsar) |
| `sprint_step_pitch`, `sprint_step_volume_db` | `1.08`, `+2 dB` | Hızlı koşu sırasında ayak sesleri için perde ölçeği ve ses düzeyi farkı |
| `land_full_speed`, `min_land_volume` | 10 m/sn, `0.3` | Tam iniş ses düzeyine ulaşan hız ve en düşük iniş ses düzeyi oranı |
| `sprint_loop_fade` | 0,25 sn | `SprintLoop` için açılma ve kısılma süresi |

Temel oyuncu ses düzeyleri `gdscript/player/player.tscn` içindeki `AudioStreamPlayer3D` düğümlerinde yapılandırılır ve
editörde **Scene → Remote** (Sahne → Uzak) üzerinden canlı olarak ayarlanabilir. Tek istisna `Land` düğümüdür — ses
düzeyi her inişten önce `impact_speed`, `land_full_speed` ve `min_land_volume` değerlerinden hesaplanır. Demoda ses
grupları ve ana ses düzeyi **Ayarlar (F10) → Ses** altında yer alır; `sprint_enabled` hem `player.tscn` içinde hem de
kayıtlı varsayılanlarda `false` değerindedir. Ana ses düzeyi `Master` ses veriyolunu doğrusal genlik yüzdesi olarak
yönetir (%50 = −6 dB; %0 veriyolunu sessize alır).

## Seslerin kendisi

`shared/audio/character/` içindeki `.wav` varlıkları prosedürel olarak sentezlenmiştir (alçalan perdeli sinüs vuruşları,
bant geçiren filtreli gürültü çıtırtıları ve hava sesi). `SprintLoop`, çapraz geçişli ek yerine sahip bir `smpl` döngü
parçası gömülü olarak gelir; böylece Godot'nun varsayılan **Detect From WAV** içe aktarma döngü kipi tıklama olmadan
çalar.

Bunları kayıtlı seslerle değiştirmek için aynı adlara sahip `.wav` veya `.ogg` dosyalarını `shared/audio/character/`
klasörüne bırakın (veya `player.tscn` içindeki `AudioStreamPlayer3D` düğümlerinde akışları yeniden atayın).

---

*Bu sayfa Iso & Orbit 2.0.0 sürümüne karşılık gelir.*
