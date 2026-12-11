<!-- translation of shared/README.md @ dd53be43532c -->
# Paylaşılan Kaynak Düzeni (`shared/`)

[English](README.md) · [Español](README.es.md) · [日本語](README.ja.md) · [Português (Brasil)](README.pt_BR.md) · [Русский](README.ru.md) · **Türkçe** · [简体中文](README.zh_CN.md)

> Bu, [İngilizce orijinalin](README.md) çevirisidir; fark varsa İngilizce sürüm doğrudur.

Bu kurallar `shared/` içindeki demo varlıklarının nereye konacağını ve neye başvurabileceklerini belirler.
`tests/resource_checks.gd` bağımlılık yönlerini, kullanılmayan varlıkları, gölgelenen materyalleri, `.glb`
modellerindeki görüntüleri, doku biçimlerini ve boyutlarını ve `shared/world/materials/` içindeki `.tres` dosyalarının
sayısını denetler; diğer kurallar elle korunur. Proje gerektirdiğinde düzeni değiştirin (bkz.
[Düzenin Geliştirilmesi](#düzenin-geliştirilmesi)).

## Temel İlkeler

1. **İkiler kuralı (önce yerel, sonra paylaşılan).**
   - Tek bir modelin, bölgenin veya seviyenin kullandığı kaynak, sahibinin yanında durur.
   - İkinci bağımsız bir nesne veya seviye ona ihtiyaç duyduğunda kaynağı paylaşılan kütüphaneye (`props/`,
     `materials/`, `textures/`, `shaders/`) taşıyın.
2. **Katı bağımlılık yönü (özelden genele).** Başvurular yalnızca `levels/<level>/` klasöründen `props/` klasörüne,
   oradan `materials/` klasörüne, oradan da `textures/` ve `shaders/` klasörlerine gider. Denetim, `shared/` içindeki
   sahnelerde, kaynaklarda, betiklerde ve gölgelendiricilerde geçen her `res://` yolunu okur:
   - `shared/world/props/` hiçbir zaman `shared/world/levels/` klasörüne başvurmaz;
   - `shared/world/materials/` hiçbir zaman `levels/` veya `props/` klasörüne başvurmaz;
   - `shared/world/textures/` ve `shared/world/shaders/` hiçbir zaman `levels/`, `props/` veya `materials/` klasörüne
     başvurmaz;
   - `shared/world/lighting/` hiçbir zaman `levels/` veya `props/` klasörüne başvurmaz;
   - `shared/characters/`, `shared/audio/` ve `shared/ui/` hiçbir zaman `shared/world/levels/` klasörüne başvurmaz;
   - denetimin listelediği ve [Bilinen sorunlar](../docs/tr/known-issues.md#proje-dosyaları) sayfasının açıkladığı
     birkaç dosya dışında `shared/` içindeki hiçbir şey `gdscript/` klasörüne başvurmaz.
3. **Örgüler ve materyaller için tek doğru kaynak.**
   - Bir `.glb` dosyası geometriyi (ve gerektiğinde bir iskeleti veya animasyonları) tutar: gömülü görüntü ve
     kullanılmayan materyal içermez.
   - Bir örgü yüzeyinin tek bir etkin materyali vardır. `tests/` dışındaki herhangi bir sahnede `material_override` veya
     `surface_material_override/N` ayarlayan bir düğüm, hiçbir zaman kendi materyalini taşıyan bir örgü kullanmaz.
   - `shared/` içindeki her sahne, kaynak, model, gölgelendirici, doku ve ses, `shared/` ve `tests/` dışındaki bir dosya
     tarafından doğrudan veya kullanılan başka varlıklar üzerinden kullanılır. Yalnızca birbirine başvuran varlıklar
     kullanılmıyor sayılır. Test deneme dosyaları `tests/` içinde yer alır.

## Dizin Haritası

- `shared/world/`
  - `levels/<level>/`: oynanabilir seviye sahneleri ve yalnızca o seviyenin kullandığı varlıklar (zemin materyali,
    patika maskeleri, `levels/world/ancient_circle/`, `levels/world/brazier/`, `levels/world/tower/`,
    `levels/world/mountain/` gibi seviyeye özgü bölgeler ve simge yapılar).
  - `props/`: birden çok seviyenin kullandığı dekor nesneleri ve dekor nesnesi betikleri (`static_prop.gd`,
    `flicker.gd`, `hover_spin.gd`, `interact_zone_ring.gd`):
    - kendi varlıkları olmayan basit, tek sahneli dekor nesneleri bir kategori klasörünü paylaşabilir (`props/trees/`,
      `props/stones/`) veya doğrudan `props/` içinde durabilir;
    - kendi `.glb` dosyası, dokuları veya tek kullanımlık materyalleri olan bir dekor nesnesi kendi klasörünü alır
      (`props/<name>/`, örneğin `props/teleport_pad/`, `props/signal_fire/`, `props/barrel/`, `props/house/`,
      `props/well/`, `props/tent/`).
  - `materials/`: paylaşılan dünya paleti, iki veya daha fazla bağımsız dekor nesnesinin ya da seviyenin kullandığı
    materyaller.
  - `textures/`: paylaşılan döşenen, ayrıntı, normal ve maske dokuları.
  - `shaders/`: tüm dünya `.gdshader` ve `.gdshaderinc` dosyaları ile içerme dosyalarını önceden yükleyen
    `shader_includes.gd` otomatik yüklemesi.
  - `lighting/`: paylaşılan ortam ön ayarları (`world_environment_*.tres`, `world_shadow_curve.tres`) ve
    `world_lighting.gd`.
- `shared/characters/`
  - `models/`: karakter modelleri ve kahraman çeşitleri (`mage_options/`).
  - `equipment/`: silahlar, asalar ve elde tutulan eşyalar.
  - `materials/`: paylaşılan karakter materyalleri ve `character_lighting*.tres` (her mesh için `dissolve_amount` ve
    `dissolve_span` örnek parametreleriyle yönetilen bir çözülme efektiyle); tek bir görünüme ait materyaller
    `materials/looks/` içinde yer alır.
- `shared/audio/`: alana göre gruplanmış ses efektleri (`character/`, `lever/`).
- `shared/ui/`: arayüz teması ve arayüz varlıkları.

## Biçimler, Boyutlar ve İçe Aktarma Ayarları

- **Dokular:** `shared/` içindeki her görüntü, `.import` dosyasıyla birlikte bir `.webp` dosyasıdır ve VRAM
  sıkıştırmasıyla (`compress/mode=2`) ve mip haritalarıyla (`mipmaps/generate=true`) içe aktarılır. `ui/cursors/`
  içindeki imleç görüntüleri istisnadır: donanım imleci dokunun piksellerini olduğu gibi kullandığından bunlar mip
  haritası olmadan kayıpsız (`compress/mode=0`) içe aktarılır.
- **Kaynak dosyalar:** kanalları veri taşıyan bir `.webp` dosyası (normal ve pürüzlülük haritaları, maskeler,
  paketlenmiş gölgelendirici verileri, alfa) kayıpsızdır; taş karolar gibi yalnızca renk taşıyan bir doku, 90
  kalitesinde kayıplı WebP'dir ve boyutu dörtte birine iner, çünkü kayıplı WebP kanalları karıştırır ve renk
  çözünürlüğünü yarıya düşürür.
- **Boyutlar:** genişlik ve yükseklik ikinin kuvvetleridir: `shared/world/props/` altında en fazla 1024 px, `shared/`
  içinde başka yerlerde en fazla 2048 px.
- **Normal haritaları:** adı `_normal` ile biten bir dokuda RGB harita `compress/normal_map=1` kullanır. B ve A
  kanallarında çatlaklar veya liken gibi ek gölgelendirici verileri taşıyan paketlenmiş bir RGBA harita hiçbir zaman
  `compress/normal_map=1` kullanmaz, çünkü bu sıkıştırma B ve A kanallarını atar.
- **UID'ler:** `.uid` ve `.import` dosyalarını varlıklarıyla birlikte taşıyın ve `ext_resource` girdilerinde `uid=`
  değerini koruyun.

## Düzenin Geliştirilmesi

Düzen karmaşayı önlemeli, işi engellememelidir. Şunlardan biri olduğunda düzeni değiştirin:

- düz bir klasör 25–30 dosyayı aşar: onu konuya göre alt klasörlere bölün (denetim `shared/world/materials/` içinde
  en fazla 30 `.tres` dosyasına izin verir);
- yerel bir varlık ikinci bağımsız bir kullanıcı edinir: onu paylaşılan kütüphaneye taşıyın;
- yeni bir varlık türü ortaya çıkar (örneğin `vfx/`, `decals/`, `animations/`): aynı bağımlılık kuralları altında bir
  klasör ekleyin.

Düzeni değiştirdiğinizde bu sayfayı ve `tests/resource_checks.gd` dosyasını birlikte güncelleyin, ardından denetimi
çalıştırın.

---

*Bu sayfa Iso & Orbit 2.0.0 sürümüne karşılık gelir.*
