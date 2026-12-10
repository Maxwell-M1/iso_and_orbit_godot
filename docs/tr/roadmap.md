<!-- translation of docs/en/roadmap.md @ 60fd2e2db6ee -->
# Yol haritası

[← Belge dizini](index.md)

> Bu, [İngilizce orijinalin](../en/roadmap.md) çevirisidir; fark varsa İngilizce sürüm doğrudur.

Belirli bir sırası olmayan planlı çalışmalar. Aşağıda listelenenlerin hiçbiri henüz uygulanmamıştır.

- **Betiksiz `shared/` içeriği.** Seviye sahneleri şu anda GDScript bileşenleri (`point_of_interest.gd`,
  `spawn_point.gd`, `level_portal.gd`), `gdscript/npc/` içinden demo devriye karakterleri ve `gdscript/things/` içinden
  etkileşimli nesneler bağlamaktadır; `WorldLighting` (`shared/world/lighting/world_lighting.gd`), `shader_includes.gd`
  (`shared/world/shaders/`) ve dört dekor nesnesi betiği (`shared/world/props/`) de `shared/world/` içinde yer alır.
  Bunların bir C# demosunun da kullanabileceği bir biçime kavuşması gerekir (bkz.
  [Bilinen sorunlar](known-issues.md#proje-dosyaları)).
- `csharp/` içinde, `shared/world/levels/` altındaki seviyeler üzerinde aynı bileşenleri ve oyun kabuğunu sunan **C#
  örneği**. GDScript `class_name` ve C# `[GlobalClass]` aynı küresel ad alanını paylaştığından C# içindeki küresel sınıf
  adları GDScript adlarından farklı olmalıdır.
- **İskelet animasyonları.** `GroundCharacter` sinyalleri ve sorgularıyla sürülen bir `AnimationTree` kullanan
  iskeletli karakter modeli: durma/koşma/hızlı koşu (sprint) karışımları için `get_locomotion_blend()` veya
  `get_local_movement()`, ayak seslerini kat edilen zemin mesafesine kilitlemek için `get_gait_cycle()`, eğim
  hizalaması ve ayak IK'si için `get_ground_surface()`/`get_ground_normal()`, zıplama ve inişler için durum/zemin
  sinyalleri.

---

*Bu sayfa Iso & Orbit 2.0.0 sürümüne karşılık gelir.*
