<!-- translation of docs/en/project-setup.md @ 83a1f5fee103 -->
# Настройка проекта

[← Оглавление документации](index.md)

> Это перевод [английского оригинала](../en/project-setup.md). При расхождениях верен оригинал.

Всё, что компоненты фреймворка ожидают от `project.godot` и вашей сцены. При переносе отдельных аддонов в другой проект
скопируйте только те настройки, которые нужны выбранным аддонам.

Если вы переносите собранного героя, сначала следуйте разделу
[Перенос героя демо](integration.md#перенос-героя-демо-в-свой-проект). Для него требуются действия **Input Map**
(Список действий) для движения, камеры, ускоренного бега (спринта) и прыжка, согласованные настройки навигации и
совпадающие слои физики. Автозагрузки демо, тема интерфейса, переводы, параметры экрана и система уровней необязательны.

## Слои физики

Необязательные имена слоёв задаются в **Project → Project Settings → General → Layer Names → 3D Physics** (Проект →
Настройки проекта → Основное → Имена слоя → Физика 3D); на столкновения во время игры влияют только номера слоёв:

| Слой | Имя | Что находится на слое | Кто его читает |
|---|---|---|---|
| 1 | `world` | Земля, стены, декорации, гора и неподвижные NPC уровня | Луч щелчка ЛКМ (`PointClickMoveInput.ground_mask`), тела игрока и патрулей, `LedgeGuard` (при `floor_mask = 0` наследует маску тела), `CameraArm.collision_mask` и запекание навигационной сетки |
| 2 | `characters` | Тело игрока и патрулирующие персонажи (`collision_layer = 2`) | Области `PointOfInterest` и `LevelPortal` (`collision_mask = 2`); тела игрока и патрулей (чтобы мешать друг другу, а косвенно и `LedgeGuard` через маску тела); игнорируется `CameraArm` |
| 3 | `camera` | Препятствия только для камеры, например `RoofCameraBlocker` в `shared/world/props/house/house.tscn` | Только `CameraArm.collision_mask` |
| 4 | `bounds` | Невидимые стены границ уровня, например `Edge` на Одиноком острове | Тела игрока и патрулей (`collision_mask` = слои 1, 2 и 4), `LedgeGuard` и запекание навигационной сетки там, где включено явно (Одинокий остров) |
| 5 | `interactables` | Объёмы `Area3D` интерактивных объектов `Interactable` (`collision_layer = 16`, `collision_mask = 0`) | Только `InteractablePointer.interactable_mask` |

`CameraArm.collision_mask` по умолчанию включает слои 1 и 3 (`0b101`), поэтому персонажи на слое 2 никогда не
отталкивают камеру. Тело на слое 3 останавливает камеру, оставаясь невидимым для щелчков ЛКМ, запекания навигации и
персонажей (удобно, чтобы не пускать камеру под крыши, не делая крыши проходимыми). Слой 4 работает наоборот: он
останавливает персонажей, но лучи щелчков ЛКМ и `CameraArm` проходят сквозь него, поэтому щелчок по земле или воде за
невидимой границей никогда не упирается в стену границы.

Слой навигации 1 называется `ground` (**General → Layer Names → 3D Navigation** / Основное → Имена слоя → Навигация 3D),
и `NavigationMover.navigation_layers` по умолчанию ссылается на него. Слои физики и слои навигации независимы: слой
физики коллайдера управляет лучами и столкновениями тел, тогда как слои навигации `NavigationRegion3D` определяют, через
какие области `NavigationMover` может прокладывать путь. В коде маски задаются битовыми полями: слои 1, 2 и 4 равны
`1 | 2 | 8 = 11`, а слои 1 и 3 — `1 | 4 = 5`. В **Inspector** (Инспектор) достаточно отметить нужные флажки по номерам.

## Действия ввода

Добавьте следующие действия в **Project → Project Settings → Input Map** (Проект → Настройки проекта → Список действий),
используя физические клавиши (physical key) для буквенных клавиш:

| Действие | По умолчанию | Кто использует |
|---|---|---|
| `move_to_cursor` | ЛКМ | `PointClickMoveInput.move_action` |
| `camera_rotate` | ПКМ | `OrbitCameraRig.rotate_action`, `PointClickMoveInput.camera_steer_action` |
| `camera_zoom_in` | Колесо мыши вверх | `OrbitCameraRig.zoom_in_action` |
| `camera_zoom_out` | Колесо мыши вниз | `OrbitCameraRig.zoom_out_action` |
| `move_forward`, `move_back`, `move_left`, `move_right` | W, S, A, D | `PointClickMoveInput` (действуют при зажатой ПКМ) |
| `sprint` | Shift | `CharacterActionInput.sprint_action` |
| `jump` | Space (Пробел) | `CharacterActionInput.jump_action` |
| `toggle_settings` | F10 | `UiRoot.settings_action` |
| `interact` | E | `ActionPrompt.action`: подтверждает активную подсказку действия (площадку телепортации или объект в демо) |
| `ui_cancel` | Esc (встроенное) | `UiRoot`: закрывает верхнее окно |
| `watch_player` | Tab | Сетевое демо `DemoNetClient`: переключает камеру между другими игроками на уровне и обратно |
| `toggle_net_debug` | F3 | Сетевое демо `DemoNetDebugPanel`: показывает и скрывает панель сетевой отладки |
| `camera_pan` | СКМ | `OrbitCameraRig.pan_action` |
| `camera_pan_modifier` | C (физическая клавиша) | `OrbitCameraRig.pan_modifier_action` |
| `camera_pan_drag` | ЛКМ | `OrbitCameraRig.pan_drag_action` |

В демо назначены все три действия, чтобы игрок мог менять управление. Смещение камеры включает `pan_enabled`.
Для смещения с помощью C действие `camera_pan_drag` нужно только при включённом `pan_require_button`.

Автономному игровому герою нужны первые семь строк (десять действий). `toggle_settings`, `interact` и `ui_cancel`
относятся к необязательному интерфейсу и оболочке взаимодействия демо, а `watch_player` и `toggle_net_debug` — к
сетевому демо. Нужные записи можно также скопировать из секции `[input]` этого репозитория в собственный
`project.godot` — никогда не перезаписывайте весь файл проекта целиком.

Буквенные клавиши привязаны по физической позиции, чтобы блок WASD оставался на одном месте на любых раскладках. Каждый
компонент выносит имена действий в экспортируемые свойства, поэтому можно задать собственные имена. Если указанное
действие отсутствует в **Input Map** (Список действий), компонент (а также `UiRoot` и `ActionPrompt`) один раз выводит
ошибку при запуске и далее пропускает чтение этого действия: привязка не срабатывает без спама ошибками, а остальные
существующие клавиши движения продолжают работать.

HUD, окно настроек и советы на экране загрузки формируют названия клавиш динамически из этих действий. Если вы меняете
`InputMap` во время игры, вызовите `get_tree().call_group(ActionTexts.GROUP, &"refresh")`, чтобы обновить надписи. В
демо нет внутриигрового меню переназначения клавиш (см.
[Названия клавиш в текстах](systems/ui.md#названия-клавиш-в-текстах)).

## Группы

| Группа | Значение |
|---|---|
| `player` | Тело игрового персонажа. По ней фильтруют `PointOfInterest` (`player_group`), `LevelPortal` (`traveller_group`) и `Interactable` (`user_group`). Назначена узлу `Character` в `gdscript/player/playable_hero.tscn` |
| `camera_ignore` | Тела, игнорируемые `CameraArm` (`CameraArm.ignored_groups`). Действует рекурсивно на всех потомков, поэтому достаточно назначить один раз на корень декорации или узел-папку уровня (в демо не используется) |
| `points_of_interest` | Добавляется автоматически каждым `PointOfInterest`; `DiscoveryToast` и оболочка демо находят места через неё |
| `level_portals`, `spawn_points` | Добавляются автоматически каждым `LevelPortal` и `SpawnPoint`; `LevelHost` находит порталы и точки появления через них |
| `interactables` | Добавляется автоматически каждым `Interactable`; `InteractablePointer`, `InteractableDebugView` и оболочка демо находят активные интерактивные объекты текущего уровня через неё |

## Автозагрузки

Настраиваются в **Project → Project Settings → Globals → Autoload** (Проект → Настройки проекта → Глобальные →
Автозагрузка):

- `Settings` → `res://gdscript/settings/game_settings.gd`: используется окном настроек демо и его элементами
  (`gdscript/ui/settings/`), `DemoUiRoot` (`gdscript/ui/demo_ui_root.gd`, для необязательной проверки обновлений) и
  обработчиками настроек игры и изображения (`gdscript/demo/settings_applier.gd`, `image_settings_applier.gd`). `UiRoot`
  из аддона, проверка обновлений, остальные переиспользуемые аддоны и автономный игровой герой работают без него (см.
  [Настройки](settings.md)).
- `ShaderIncludes` → `res://shared/world/shaders/shader_includes.gd` (без глобального `class_name`): удерживает
  включаемые файлы шейдеров мира загруженными со старта, чтобы фоновая загрузка уровней не вызывала утечку
  многопоточного загрузчика включений в Godot 4.7 (см. [Известные проблемы](known-issues.md#файлы-проекта)). Код на него
  не ссылается; проекты с фоновой загрузкой уровней могут аналогично предзагружать собственные `.gdshaderinc`.

## Прочие настройки проекта

Настраиваются в **Project → Project Settings → General** (Проект → Настройки проекта → Основное; включите **Advanced
Settings** (Расширенные настройки) в правом верхнем углу окна, чтобы увидеть `physics/common/physics_interpolation`):

| Параметр | Значение | Примечания |
|---|---|---|
| `application/run/main_scene` | `res://gdscript/boot.tscn` | Стартовая сцена демо: запускает одиночную игру через локальную сессию и переходит на `res://gdscript/main.tscn`, если сетевого модуля нет |
| `physics/3d/physics_engine` | `Jolt Physics` | Встроен в Godot. На Godot 4.7.2 и 4.8 с Jolt прошли все тесты, включая проверки `CameraArm`. |
| `physics/common/physics_interpolation` | `true` (**Advanced Settings** / Расширенные настройки) | Сглаживает движение физических тел между тиками на частоте экрана; переключается во время игры в **Настройки (F10) → Экран** |
| `navigation/3d/default_cell_height` | `0.025` | Должна совпадать с **Cells → Cell Height** каждого `NavigationMesh` ради лестниц; см. [Мир и навигация](systems/world-and-navigation.md) |
| `display/window/stretch/mode` | `canvas_items` | Масштаб интерфейса меняет 2D через `content_scale_factor`, не масштабируя 3D-рендер |
| `display/window/stretch/aspect` | `expand` | Поддерживает любое соотношение сторон окна |
| `gui/theme/custom` | `res://shared/ui/ui_theme.tres` | Тема окон и виджетов HUD демо |
| `internationalization/locale/translations` | `res://l10n/ui/*.po` | Переводы интерфейса; см. [Интерфейс](systems/ui.md) |
| `rendering/rendering_device/driver.windows` | `d3d12` | Графический бэкенд Direct3D 12 в Windows |
| `rendering/lights_and_shadows/directional_shadow/soft_shadow_filter_quality` | `5` (`Ultra`) | Мягкие тени; солнце в `shared/world/levels/world/world.tscn` также использует `shadow_blur = 1.25` и дальность 70 м |
| `rendering/anti_aliasing/quality/msaa_3d` | `2` (`4×`) | Мультисэмплинговое сглаживание |

Физика работает со стандартной частотой 60 тиков в секунду (`physics/common/physics_ticks_per_second`).

## Сохранённые данные

Настройки демо сохраняются в `user://settings.cfg` в папке пользовательских данных проекта (открывается из редактора
через **Project → Open User Data Folder** (Проект → Открыть папку пользовательских данных)). Удалите этот файл или
нажмите **Сбросить всё** в окне **Настройки (F10)**, чтобы вернуться к значениям по умолчанию.

---

*Страница соответствует Iso & Orbit 2.0.0.*
