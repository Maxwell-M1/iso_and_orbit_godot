<!-- translation of addons/iso_orbit/debug_panels/README.md @ 5c3fd8eeda5d -->
# Hata ayıklama panelleri

[← Belge dizini (demo deposu)](../../../docs/tr/index.md)

[English](README.md) · [Español](README.es.md) · [日本語](README.ja.md) · [Português (Brasil)](README.pt_BR.md) · [Русский](README.ru.md) · **Türkçe** · [简体中文](README.zh_CN.md)

> Bu, [İngilizce orijinalin](README.md) çevirisidir; fark varsa İngilizce sürüm doğrudur.

Bir düğümün, motorun veya kendi kodunuzun bildirdiklerini oyunun üzerinde gösteren, yerleşimi kaynaklarda tanımlanan
paneller: satırlardan oluşan bölümler, çipler, çubuklar, grafikler, tablolar ve bir günlüğün son satırları. Yerleşim,
**Inspector** (Denetleyici) panelinde canlı önizlemeyle düzenlenen bir `.tres` dosyasıdır; her değer verideki yerini
adıyla belirtir, bu yüzden aynı yerleşim aynı biçimdeki her veri kaynağını gösterebilir. Paneller değerleri değişirken
boyutlarını korur, iki yenileme arasında hiçbir yük getirmez ve arayüz ölçeği ne olursa olsun ekrandaki metin
boyutlarını korur.

Iso & Orbit'in bir parçasıdır. Godot 4.7.2 ve 4.8 ile test edilmiştir. MIT lisansı (bkz. `LICENSE`).

## İçerik

| Dosya | Sınıf | Sorumluluk |
|---|---|---|
| `debug_panel.gd` | `DebugPanel` (`Control`) | Verisini her `refresh_seconds` aralığında bir düğümden (`source_node`, isteğe bağlı olarak `source_method`), motordan veya `set_data()` üzerinden okur ve `layout` yerleşimini `style` stiliyle çizer; `toggle_action`, `preview()`, `get_missing_paths()` |
| `debug_panel_layout.gd` | `DebugPanelLayout` (`Resource`) | Bir panelin yukarıdan aşağıya widget'ları; istenen sayıda panel tarafından paylaşılabilir |
| `debug_panel_widget.gd` | `DebugPanelWidget` (`Resource`) | Widget'ların temeli; `path` yolu verinin widget'a ait kısmını belirtir |
| `debug_panel_section.gd`, `debug_panel_row.gd` | `DebugPanelSection`, `DebugPanelRow` (`Resource`) | Bir başlığın altındaki satırlar; her birinde bir etiket ve sütunlar halinde hizalanan hücreler |
| `debug_panel_cell.gd` | `DebugPanelCell` (`Resource`) | Hücrelerin temeli: veri içindeki `path`, `warn_at` ve `bad_at` ile birlikte `judge` (`HIGH_IS_BAD`, `LOW_IS_BAD`), `negative_unknown` |
| `debug_panel_value.gd` | `DebugPanelValue` (`Resource`) | Metin olarak bir değer: `format`, `scale`, `unit`, sabit genişlikli bir yer (`sample`, `clip`) ve belirli metinler için `colors` |
| `debug_panel_bar.gd` | `DebugPanelBar` (`Resource`) | Bir sayıyı `min_value` ile `max_value` arasında, sabit `length` uzunluğunda bir çubuk olarak gösterir |
| `debug_panel_chips.gd` | `DebugPanelChips` (`Resource`) | Durumlar ve adlar için renkli kutular içinde yan yana değerler |
| `debug_panel_graph.gd` | `DebugPanelGraph` (`Resource`) | Bir sayının son `samples` yenilemedeki seyri; değerlendirme sınırları boydan boya çizilir |
| `debug_panel_table.gd`, `debug_panel_column.gd` | `DebugPanelTable`, `DebugPanelColumn` (`Resource`) | Bir dizinin her öğesi için bir satır, örneğin her oyuncu için bir satır; en fazla `max_rows` satır |
| `debug_panel_log.gd` | `DebugPanelLog` (`Resource`) | Bir metin listesinin son `lines` satırı; en yenisi en altta, `length` genişliğinde kesilir |
| `debug_panel_style.gd`, `default_style.tres` | `DebugPanelStyle` (`Resource`) | Metin boyutu (`size`: ekran pikseli cinsinden Tiny, Small, Medium, Large), yazı tipi, ince ve arka plansız boyutlar, renkler; kendi stili olmayan her panelin paylaştığı stil |
| `debug_panel_dock.gd` | `DebugPanelDock` (`Container`) | Panellerini, belirttikleri köşelere (`DebugPanel.dock_corner`) birbirini örtmeden yerleştirir |
| `layouts/frame_time.tres` | — | Hazır bir yerleşim: `source` değeri motor olan bir panel için değerlendirilmiş saniyedeki kare sayısı ve kare süresi |
| `editor/` | — | Editör eklentisi: bir yerleşimin **Inspector** (Denetleyici) panelinin üstündeki önizlemesi ve düzenlenen sahnedeki panellerin her düzenleme, geri alma ve yinelemeden sonra yeniden çizilen önizlemeleri |

Bağımsızdır — başka eklenti gerektirmez. Bir modül durumunu veri olarak sunar (Iso & Orbit paketleri
`get_debug_facts()` ve `get_debug_log()` sağlar), panel de bunu yollarla okur: hiçbir modül bu pakete bağımlı değildir.

## Kurulum

1. Bu klasörü `res://addons/iso_orbit/debug_panels/` konumuna kopyalayın. Editördeki önizlemeler için
   **Project → Project Settings → Plugins** (Proje → Proje Ayarları → Eklentiler) altında
   **Iso & Orbit – Debug panels** eklentisini etkinleştirin; paneller oyunda bu eklenti olmadan da çalışır.
2. Bir `DebugPanelLayout` kaynağı oluşturun ve `widgets` altına widget'lar ekleyin: `DebugPanelValue` ve
   `DebugPanelBar` hücrelerinden oluşan satırlarıyla bir `DebugPanelSection`, `DebugPanelChips`, bir `DebugPanelGraph`,
   sütunlarıyla bir `DebugPanelTable` ya da bir `DebugPanelLog`. Her hücreye değerinin `path` yolunu ve en geniş değeri
   kadar geniş bir `sample` verin. **Inspector** (Denetleyici) panelinin üstündeki önizleme, siz düzenlerken yerleşimi
   bu örneklerle gösterir.
3. Bir `CanvasLayer` altına bir `DebugPanel` ekleyin; `layout` yerleşimini ve verinin nereden geleceğini ayarlayın:
   - `source` `NODE`: `source_node` ve onun veriyi (genellikle bir sözlük) döndüren bir yöntemini çağırmak için
     `source_method`; yöntem yoksa hücreler düğümün özelliklerini okur.
   - `source` `ENGINE`: `fps`, `frame_ms`, `frame_ms_max`, `process_ms`, `physics_ms`, `draw_calls`, `primitives`,
     `objects_drawn`, `objects`, `nodes`, `orphan_nodes`, `memory_mib` ve `video_mib` (`layouts/frame_time.tres` ilk
     ikisini okur).
   - `source` `CODE`: yolların okuduğu herhangi bir değerle `set_data()` yöntemini çağırın.
4. Bir oyunun panellerini, oyunun üzerindeki bir `CanvasLayer` içinde ekranı kaplayan (**Full Rect** (Tam Dikdörtgen)
   çapa hazır ayarı) bir `DebugPanelDock` içine koyun ve her panelin `dock_corner` köşesini seçin. Tek bir panel
   bunun yerine bir köşeye çapalanabilir; büyüme yönü o köşeden uzağa doğru olmalıdır.
5. İsteğe bağlı olarak panellere **Input Map** (Girdi Haritası) içinden bir `toggle_action` verin; birden fazla panel
   aynı eylemi paylaşabilir.

## Veri içindeki yollar

Bir yol; sözlüklerin anahtarlarını, dizilerin indislerini ve nesnelerin özelliklerini `/` ile birleştirir, örneğin
`slots/0/round_trip_ms`; sıfırdan küçük bir indis sondan sayar ve `()` ile biten bir parça o yöntemi argümansız
çağırır. Bir widget'ın `path` yolu, verinin ona ait kısmının başladığı yerdir; bu yüzden bir düğümü gösteren panel bir
bölüme `get_debug_facts()`, bir günlüğe de `get_debug_log()` verebilir: kaç widget adını verirse versin, her yöntem
yenileme başına bir kez çağrılır. Veride olmayan bir değer `?` (`DebugPanelCell.UNKNOWN_TEXT`) olarak görünür;
"henüz ölçülmedi" için -1 veren verilerde olduğu gibi, `negative_unknown` açık bir hücredeki negatif sayı da öyle
görünür. `get_missing_paths()`, bir yerleşimi veri kaynağıyla karşılaştıran bir denetim için, şu anda veride hiçbir şey
bulamayan yolları listeler.

## Boyutlar, renkler ve köşe yerleşimi

- Metin boyutları ekran pikselidir: ne arayüz ölçeği ne de pencerenin boyutu onları değiştirir. Paylaşılan stil
  (`default_style.tres`), kendi stili olmayan tüm paneller için tek bir `size` değeri tutar; bu yüzden bir ayarlar
  penceresi hepsini tek seferde yeniden boyutlandırır: Tiny 14 px, Small 15 px, Medium 19 px (kaydedilmiş bir videoda
  okunabilir), Large 24 px (`tiny_px` ve diğerleri). Her boyutta metin, panel arka planının üzerinde normal kalınlıkta
  yazılır; `thin_sizes` ve `bare_sizes` bir boyutun metnini inceltir ya da o boyutu arka plansız yapıp metnin altına
  arka plan yerine gölge koyar.
- `font` verilmezse stil, bilgisayarda bulunan ilk eş aralıklı yazı tipini (`SYSTEM_FONTS`) alır; böylece rakamlar
  yerlerini korur. Değerlendirilen bir değer `good_color`, `warn_color` veya `bad_color` rengini alır; bir değerin
  `colors` listesinde yer alan belirli bir metnin rengi önceliklidir.
- `DebugPanelDock`, bir köşenin panellerini o köşeden başlayan sütunlara dizer: üst köşeden aşağı, alt köşeden yukarı
  doğru; bir kenarın iki köşesi sütunlarını paylaşır ve bir panel kendisine yer olan ilk sütuna girer. Gizli paneller
  yer kaplamaz. Yer kalmadığında hiçbir panel kapsayıcının dışına çıkmaz: karşı kenarı aşacak bir sütun o kenarda durur
  ve önceki sütunların üzerine biner. Boşlukları `margin` ve `gap` belirler. Kapsayıcı fareyi engellemez.

## Performans ve davranış

- Bir panel verisini her `refresh_seconds` aralığında (varsayılan 0,25 sn, gerçek zamanla, oyun duraklatıldığında da)
  okur ve yalnızca bir metin veya renk değiştiğinde yeniden çizer. Gizli bir panel hiçbir şey okumaz.
- Her değerin sabit genişlikte bir yeri vardır, bu yüzden panel değerleri değişirken boyutunu korur; yerinden geniş bir
  değer, panel gizlenene kadar paneli genişletir. Bir tablo o ana kadar gösterdiği en fazla satırın yüksekliğini korur,
  bir günlük ise her zaman `lines` satır yüksekliğindedir.
- Etiketler, başlıklar ve değerler verildiği gibi gösterilir: panel hiçbir şeyi çevirmez. Çevrilmiş metin gösteren bir
  veri kaynağı onu kendisi çevirir.
- Panel fareyi engellemez, bu yüzden oyundan hiçbir tıklamayı almaz.

## Denetimler ve kapsam

Demo deposunda `tests/run_checks.gd -- debug_panels` çalıştırın (komut `docs/tr/testing.md` içinde). Demo kare
hızını, karakterin durumunu, etkileşimli nesneleri, kontrol ipucunu ve ağ üzerinden oynanan bir oyunda oyuncunun ve
sunucunun panellerini bu şekilde gösterir (`gdscript/demo/*_layout.tres`, `gdscript/network/net_*_layout.tres`).

---

*Bu sayfa Iso & Orbit 2.0.1 sürümüne karşılık gelir.*
