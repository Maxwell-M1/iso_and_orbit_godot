<!-- translation of docs/en/integration.md @ f84c5c1ef50c -->
# Использование в своём проекте

[← Оглавление документации](index.md)

> Это перевод [английского оригинала](../en/integration.md). При расхождениях верен оригинал.

Начните с собранного игрового героя, если хотите перенести движение и камеру демо в другой проект. Возьмите отдельные
аддоны, если у вас уже есть свой контроллер персонажа или нужна только камера. Все пакеты — обычные классы GDScript
(`class_name`): включать плагины редактора или подключать автозагрузку `Settings` не требуется.

| Задача | С чего начать |
|---|---|
| Готовый герой с вводом и камерой | [Перенос героя демо в свой проект](#перенос-героя-демо-в-свой-проект), затем [выбор конфигурации](configurations.md) |
| Орбитальная камера для существующего персонажа | [Только камера](#только-камера) |
| Движение фреймворка со своей моделью персонажа | [Перемещение по щелчку с готовым телом](#перемещение-по-щелчку-с-готовым-телом), затем [своя модель с игровым героем](systems/characters.md#своя-модель-с-игровым-героем) |
| Навигационное движение для своего контроллера или ИИ | [Собственное тело персонажа](#собственное-тело-персонажа) и [Управление контроллером перемещения](#управление-контроллером-перемещения) |

Пути файлов ниже указаны относительно корня проекта (рядом с `project.godot`); внутри Godot этому корню соответствует
`res://`. При первой рабочей интеграции сохраняйте исходную раскладку папок.

## Аддоны

| Аддон | Классы | Требования |
|---|---|---|
| `orbit_camera` | `OrbitCameraRig`, `CameraArm` | Действия **Input Map** (Список действий) `camera_rotate`, `camera_zoom_in`, `camera_zoom_out`; слои физики для `CameraArm` |
| `click_to_move` | `LocomotionSettings`, `GroundMotion`, `NavigationMover`, `MoverState`, `PointClickMoveInput`, `ClickMarker`, `NavigationPathView`, `PatrolController` | Запечённый `NavigationRegion3D` на уровне (без него контроллер бежит напрямую). Для ввода игрока: любая `Camera3D` и действия `move_to_cursor`, `camera_rotate`, `move_forward`, `move_back`, `move_left`, `move_right` |
| `ground_character` | `GroundCharacter`, `CharacterDrive`, `GroundSurface`, `CharacterState`, `CharacterDriveState`, `CharacterTickComponent`, `CharacterComponentState`, `FallSettings`, `LedgeGuard`, `Stamina`, `StaminaState`, `CharacterActionInput`, `CharacterSounds`, `HandSway`, `CharacterHover`, `DampedSpring`, `CharacterAppearance`, `CharacterMonitor`, `StaminaBar` | Источник движения `CharacterDrive` (`NavigationMoverDrive` из адаптера ниже или собственный). Для клавиш: `sprint` и `jump`. Для звука: свои файлы или `shared/audio/character/`. Для `HandSway` и `CharacterAppearance`: модели, смотрящие вдоль −Z, с узлом руки |
| `occluded_silhouette` | `OccludedSilhouette` (с шейдерами и материалами) | Нет — работает с любой 3D-моделью |
| `points_of_interest` | `PointOfInterest`, `DiscoveryToast` | Тело игрока в группе `player` на слое физики, который видят области |
| `interactables` | `Interactable`, `InteractablePointer`, `InteractableDebugView` | Отдельный слой физики (по умолчанию слой 5) для объёмов `Interactable` и активная `Camera3D` |
| `cursors` | `CursorStyle`, `CursorBinding`, `CursorController` | Только движок. Привяжите ресурсы `CursorStyle` к слотам `Input.CursorShape` в `CursorController` |
| `ui_screens` | `UiRoot`, `UiScreen`, `FpsCounter`, `InputNames`, `ActionTexts` | Встроенное `ui_cancel`; `toggle_settings`, если окно открывается клавишей. Форматирование клавиш читает **Input Map** (Список действий) |
| `debug_panels` | `DebugPanel`, `DebugPanelLayout` и его виджеты, `DebugPanelStyle`, `DebugPanelDock` | Только движок. Источник для каждой панели: узел, движок или `set_data()`; плагин редактора нужен только для предпросмотра в редакторе |
| `levels` | `LevelHost`, `LevelSet`, `LevelPortal`, `SpawnPoint`, `LoadingScreen` | Только движок. Тело путешественника в группе `player` на слое физики, который видят порталы |
| `network` | `NetSession`, `PlayerSlot`, `NetSessionSettings`, `NetReturnFile`, `NetTransport`, `ENetTransport`, `LoopbackNetwork`, `NetWorld`, `NetSpace`, `NetKinds`, `NetSchemaRegistry`, `NetSchema`, `NetProperty`, `NetStateCodec`, `NetInputSource`, `NetPredictor`, `NetOperation`, `NetEvent`, `NetConnectionOverlay` | Только движок. `NetSession` должен быть в дереве сцены (работает в физических тиках); сервер и клиенты должны разделять частоту тиков, виды, схемы и команды. Клиенты загружают и описывают (`describe_space()`) уровни, объявленные миром |
| `adapter_click_to_move_to_ground_character` | `NavigationMoverDrive`, `NavigationMoverDriveState` | `click_to_move` + `ground_character`: связывает `NavigationMover` с `GroundCharacter` |
| `adapter_click_to_move_to_interactables` | `ClickToInteract` | `click_to_move` + `interactables`: подводит персонажа по навигации к выбранным щелчком объектам и активирует их по прибытии |
| `adapter_ground_character_to_network` | `GroundCharacterNetCodec`, `GroundCharacterNetInput` | `ground_character` + `network`: реплицирует состояние `GroundCharacter` в сетевые копии и передаёт/предсказывает ввод игрока |
| `adapter_levels_to_network` | `NetLevels`, `NetLevelLoad` | `levels` + `network`: представляет серверные уровни `LevelSet` как пространства мира и синхронизирует переходы `LevelHost` на клиенте (правила переходов игры остаются в игровом коде, например `gdscript/network/demo_travel_policy.gd`) |

В каждой папке аддона лежат собственный `README.md`, `module.json` и `LICENSE`. Самостоятельные аддоны никогда не
зависят друг от друга — только пакеты `adapter_<one>_to_<other>` зависят от двух аддонов из своего имени. Копируйте
папку аддона целиком: классы внутри ссылаются друг на друга по типам, а неиспользуемые файлы ничего не стоят. Храните
папки по путям `res://addons/iso_orbit/<addon>/`, так как встроенные сцены и материалы ссылаются на соседние ресурсы по
пути; чтобы перенести аддон позже, перемещайте его через панель **FileSystem** (Файловая система), чтобы Godot обновил
внутренние ссылки.

Виджеты HUD (`StaminaBar`, `DiscoveryToast`, `FpsCounter`) ищут одноимённые `theme_type_variation` в
`shared/ui/ui_theme.tres` и без этой темы переходят на стандартную тему Godot.

Специфичные для демо файлы лежат вне `addons/`, так как склеивают само демо: `gdscript/settings/game_settings.gd`,
`gdscript/ui/settings/` (см. [Настройки](#настройки)), `gdscript/ui/ui_root.tscn`, `gdscript/player/playable_hero.tscn`
(см. [Игровой герой](#игровой-герой)), `gdscript/ui/action_prompt.tscn`, `gdscript/main.gd` и
`gdscript/demo/settings_applier.gd`.

Примеры интерактивных объектов — рычаг и жаровня (скрипты в `gdscript/things/`, префабы в
`shared/world/levels/world/brazier/`), патрулирующие NPC (`gdscript/npc/`) и лодка (`gdscript/things/boat.tscn`). На
каждом интерактивном объекте стоит переиспользуемый `Interactable` (`addons/iso_orbit/interactables/`), который
проверяет допустимость и испускает `interacted(actor)` после подтверждения; оболочка выбирает ближайший портал или
`Interactable` с наивысшим приоритетом (с гистерезисом и учётом направления взгляда при равенстве) и передаёт его в
`ActionPrompt.show_for(source, text, arguments)`, который переводит текст при смене языка и испускает
`confirmed(source)` по клавише E или щелчку ЛКМ. Берите их как примеры — ни один аддон от них не зависит.

## Только камера

Работает с любой целью `Node3D` и требует только `addons/iso_orbit/orbit_camera/`.

1. Добавьте `Node3D` с `orbit_camera_rig.gd` рядом с целью (не её потомком).
2. Добавьте дочерний `Node3D` с `camera_arm.gd`, а под штангой — `Camera3D`.
3. В **Inspector** (Инспектор) назначьте `target` установки на движущееся тело и `arm` на узел штанги. Включите
   **Inspector → Camera3D → Current** на камере. При желании назначьте `fade_target` штанги на корень модели, которая
   должна становиться полупрозрачной вблизи (или оставьте пустым).
4. Добавьте действия камеры в **Input Map** (Список действий) и слои физики из [Настройка проекта](project-setup.md).

Оставляйте **Transform → Scale** равным `(1, 1, 1)` у установки, штанги, камеры и всех их предков, а локальный трансформ
`Camera3D` — единичным (им во время игры управляет `CameraArm`). Кадрирование настраивайте свойствами установки, а не
масштабом узлов.

Узел `CameraArm` можно опустить и поместить `Camera3D` прямо под `OrbitCameraRig`, если не нужны столкновения с
препятствиями. Поскольку установка работает в `_process()` по `target.get_global_transform_interpolated()`, включите
**Project → Project Settings → General → Physics → Common → Physics Interpolation** (Проект → Настройки проекта →
Основное → Физика → Общий → Интерполяция физики; под переключателем **Advanced Settings** / Расширенные настройки)
всегда, когда цель движется в физических тиках. Подробнее: [Камера](systems/camera.md).

## Перемещение по щелчку с готовым телом

Скопируйте `addons/iso_orbit/click_to_move/`, `addons/iso_orbit/ground_character/` и
`addons/iso_orbit/adapter_click_to_move_to_ground_character/`.

1. Запеките `NavigationMesh` для уровня: выберите `NavigationRegion3D` на панели **Scene** (Сцена) и нажмите **Bake
   NavigationMesh** (Запечь NavigationMesh) на панели инструментов 3D-окна просмотра, согласовав радиус агента и подъём
   с вашим персонажем (см. [Слои физики и навигация](systems/world-and-navigation.md#слои-физики-и-навигация)).
2. Создайте `CharacterBody3D` со скриптом `ground_character.gd`, `CollisionShape3D`, узлом `Visual` с вашей моделью
   (лицом вдоль −Z) и такими потомками: `NavigationMover` (`Node` с `navigation_mover.gd`), `Drive` (`Node` с
   `navigation_mover_drive.gd`, указав его `mover` на `NavigationMover`) и при желании `LedgeGuard` и `Stamina`. В
   **Inspector** (Инспектор) назначьте `drive`, `visual`, `ledge_guard` и `stamina` на `GroundCharacter`.
3. Назначьте ресурс `LocomotionSettings` в `NavigationMover.settings` или оставьте пустым для значений скрипта по
   умолчанию.
4. Добавьте `Node` с `point_click_move_input.gd` в любом месте сцены и назначьте его `mover` и `camera`.
5. При желании добавьте `Node` с `character_action_input.gd` и назначьте `character` для ускоренного бега (спринта) и
   прыжка.

`gdscript/player/player.tscn` содержит именно эту сборку плюс `CharacterSounds`, `HandSway`, `CharacterHover` (по
умолчанию выключен, с `player_floating_fall.tres`), `CharacterAppearance` и `OccludedSilhouette`. Инстанцируйте её и
удалите ненужные части. Ошибки настройки выводят предупреждения при запуске, а отсутствующие `drive` или `Drive.mover`
показывают предупреждение настройки на панели **Scene** (Сцена).

## Игровой герой

`gdscript/player/playable_hero.tscn` объединяет полного управляемого героя: `Character` (`player.tscn`, группа
`player`), `PointClickMoveInput`, `CharacterActionInput`, `OrbitCameraRig` + `CameraArm` + `Camera3D`, `ClickMarker` и
`NavigationPathView` с уже настроенными связями в сцене и скрипте. Добавьте его один раз в главную сцену рядом с
уровнями (никогда не внутрь уровня). Его скрипт (`playable_hero.gd`) использует только классы аддонов:

- `place_at(marker, turn_camera = true)` и `teleport(place, facing = Vector3.ZERO, turn_camera = true)` сбрасывают
  активный ввод мыши, переносят персонажа без рывка (`GroundCharacter.teleport()`), при желании выравнивают поворот
  камеры и мгновенно выставляют её. Передача `turn_camera = false` сохраняет текущий поворот камеры (как на старте
  демо).
- Установка `controls_enabled = false` сбрасывает активный ввод мыши и отключает движение, ускоренный бег и прыжок,
  оставляя вращение камеры активным и позволяя текущему пути по щелчку завершиться (вызовите `hero.mover.stop()` для
  торможения или `hero.mover.halt()` для мгновенной остановки). Пауза дерева сцены настраивается отдельно.
- Типизированные ссылки на узлы: `character`, `mover`, `input`, `actions`, `camera_rig`, `camera_arm`, `camera`,
  `click_marker`, `path_view`, а также `sounds`, `appearance`, `hover` и `silhouette`.

Чтобы использовать собственную модель, продублируйте `playable_hero.tscn` и замените `Character` либо соберите узлы
вручную. Единственное соединение сигналов, обязательное для следования камеры, — `PointClickMoveInput.run_requested` →
`OrbitCameraRig.end_follow_wait` (чтобы ожидание после вращения снималось при новой команде движения). Остальные
соединения показывают, выравнивают по уклону и скрывают `ClickMarker` (соединения от узлов внутри инстанцированной
`Character` подключаются в `playable_hero.gd`, чтобы сохранение сцены героя их не теряло; см.
[Соединения в сцене](architecture.md#соединения-в-сцене)). Не подключайте `hold_pending_changed` к `set_follow_paused()`
(как делалось до 1.3.0). Держите `CameraRig.sharp_turn_speed` не выше половины `LocomotionSettings.turn_speed`
(`PlayableHero` предупредит при старте, если она не меньше `turn_speed`).

## Перенос героя демо в свой проект

Используйте Godot 4.7.2 или 4.8 с Jolt Physics и рендерером Forward+, чтобы соответствовать проверенной конфигурации
демо. Сначала проверьте перенесённого героя на минимальном тестовом уровне, и только потом подставляйте свои модели,
уровни и настройки.

1. **Скопируйте нужные папки по их исходным путям.** Скопируйте эти папки в корень вашего проекта (рядом с
   `project.godot`), не переименовывая их:
   - `addons/iso_orbit/click_to_move/`, `addons/iso_orbit/ground_character/`,
     `addons/iso_orbit/adapter_click_to_move_to_ground_character/`, `addons/iso_orbit/orbit_camera/` и
     `addons/iso_orbit/occluded_silhouette/`;
   - `gdscript/player/`: сцена игрового героя, сцена персонажа, скрипт героя и ресурсы настроек персонажа;
   - `shared/characters/`: десять моделей героя, их посохи и книги, а также все материалы персонажей (`materials/` и
     `materials/looks/`, полностью автономные без внешних зависимостей);
   - `shared/audio/character/`: звуки шагов, прыжка, приземления и ускоренного бега.

   Захватите соседние файлы `.uid` и `.import`, чтобы сцены находили скрипты, материалы и звук как по UID, так и по
   пути. Не копируйте `.godot/`: редактор пересоберёт кэш сам. Если позже понадобится другая структура папок, сначала
   скопируйте файлы по исходным путям, откройте проект и перенесите их через панель **FileSystem** (Файловая система),
   чтобы Godot обновил внутренние ссылки.

2. **Настройте Project Settings (Настройки проекта).** Откройте **Project → Project Settings** (Проект → Настройки
   проекта) и задайте перечисленное ниже (полный справочник действий и слоёв — в [Настройка проекта](project-setup.md)):
   - Вкладка **Input Map** (Список действий): добавьте `move_to_cursor`,
     `camera_pan`, `camera_pan_modifier`, `camera_pan_drag`, `camera_rotate`, `camera_zoom_in`,
     `camera_zoom_out`, `move_forward`, `move_back`, `move_left`, `move_right`, `sprint` и `jump` (для WASD используйте
     физические клавиши). Любое отсутствующее действие выведет одну ошибку при старте и останется неактивным.
   - **General → Navigation → 3D → Default Cell Height** (Основное → Навигация → 3D → Высота ячейки по умолчанию;
     `navigation/3d/default_cell_height`): задайте `0.025`, чтобы совпадала с высотой ячейки навигационной сетки из
     шага 4. Карта навигации и каждый назначенный ей `NavigationMesh` обязаны использовать одинаковые размер и высоту
     ячейки.
   - **General → Physics → Common → Physics Interpolation** (Основное → Физика → Общий → Интерполяция физики;
     `physics/common/physics_interpolation`): включите **Advanced Settings** (Расширенные настройки) в правом верхнем
     углу окна, затем активируйте этот параметр, чтобы камера плавно отслеживала интерполированную позицию персонажа.
   - **General → Physics → 3D → Physics Engine** (Основное → Физика → 3D → Физический движок;
     `physics/3d/physics_engine`): выберите `Jolt Physics` (проверенный бэкенд; изменение параметра перезапустит
     редактор).
   - **Слои физики** (при желании подпишите их в **General → Layer Names → 3D Physics** / Основное → Имена слоя → Физика
     3D): важны номера слоёв, а не имена. `Character` находится на слое 2 и сталкивается со слоями 1, 2 и 4; лучи
     щелчков ЛКМ читают слой 1; `CameraArm` сталкивается со слоями 1 и 3. Помещайте пол и стены уровня на слой 1 либо
     измените маски в своей копии `playable_hero.tscn`.

3. **Соберите тестовый уровень под `NavigationRegion3D`.** Создайте новую 3D-сцену (корень `Node3D` с именем `Game`),
   добавьте дочерний `NavigationRegion3D`, а под `NavigationRegion3D` разместите следующие узлы:
   - `Ground`: `StaticBody3D` со слоем коллизии 1 (**Inspector → CollisionObject3D → Collision → Layer**),
     `CollisionShape3D` с `BoxShape3D` размером 20 × 1 × 20 м и `MeshInstance3D` с таким же `BoxMesh` в позиции
     `(0, -0.5, 0)`, чтобы проходимая верхняя грань лежала на Y = 0.
   - `Obstacle`: `StaticBody3D` на слое коллизии 1 с `BoxShape3D` и `BoxMesh` размером 2 × 2 × 2 м в позиции
     `(0, 1, -4)`, чтобы преградить прямой путь от `(0, 0, 4)` к `(0, 0, -8)`.
   - Необязательная тестовая ступень: `StaticBody3D` на слое 1 с блоком 3 × 0,2 × 3 м в позиции `(5, 0.1, 0)`.

   Добавьте `DirectionalLight3D` в `Game`. Один лишь `MeshInstance3D` не создаёт физической коллизии.

4. **Создайте и запеките навигационную сетку.** Выберите `NavigationRegion3D` на панели **Scene** (Сцена). В **Inspector
   → NavigationRegion3D → Navigation Mesh** выберите **New NavigationMesh** (Новый NavigationMesh), раскройте созданный
   ресурс и задайте следующие параметры:

   | Группа → свойство в Inspector | Значение для тестового уровня | Причина |
   |---|---|---|
   | **Geometry → Parsed Geometry Type** | `Static Colliders` | Запекает ту же коллизионную геометрию, которая останавливает тело |
   | **Geometry → Collision Mask** | Слой 1 | Включает пол и препятствие, исключает героя на слое 2 |
   | **Agents → Radius** | `0.5 m` | Отступ вокруг радиуса капсулы героя 0,35 м |
   | **Agents → Height** | `1.8 m` | Не меньше полной высоты капсулы; проверьте по самым низким потолкам |
   | **Agents → Max Climb** | `0.3 m` | Совпадает с `GroundCharacter.max_step_height` |
   | **Agents → Max Slope** | `40°` | Остаётся ниже предела тела `floor_max_angle` (45°) |
   | **Cells → Cell Height** / **Cell Size** | `0.025 m` / `0.25 m` | Совпадает с `default_cell_height` для чёткой обработки ступеней |
   | **Filters → Walkable Low Height Spans** | **Вкл.** (`true`) | Исключает участки пола с просветом ниже **Agents → Height** |

   Убедитесь, что `Ground` и `Obstacle` находятся под `NavigationRegion3D`, затем нажмите **Bake NavigationMesh**
   (Запечь NavigationMesh) на панели инструментов 3D-окна просмотра (вверху редактора 3D, когда выбран
   `NavigationRegion3D`) и сохраните сцену. В готовых уровнях демо используется высота агента 1,75 м с выключенным
   **Walkable Low Height Spans**; для новых уровней с потолками берите полную высоту 1,8 м и держите фильтр включённым.
   Навигационная сетка только прокладывает пути и не заменяет физические коллизии: без найденного пути `NavigationMover`
   бежит напрямую и не сможет обойти стены (см.
   [Слои физики и навигация](systems/world-and-navigation.md#слои-физики-и-навигация)).

5. **Инстанцируйте героя и добавьте маркер появления.** На панели **Scene** (Сцена) инстанцируйте
   `gdscript/player/playable_hero.tscn` рядом с `NavigationRegion3D` и назовите его `Hero`. Добавьте `Marker3D` с именем
   `Spawn` в позиции `(0, 0, 4)`. Оставьте **Transform → Scale** у `Hero` равным `(1, 1, 1)` и проверьте, что на
   `Hero/CameraRig/CameraArm/Camera3D` включено **Inspector → Camera3D → Current**. Минимальное дерево сцены должно
   выглядеть так:

   ```text
   Game (Node3D)
   ├── NavigationRegion3D
   │   ├── Ground (StaticBody3D с CollisionShape3D и MeshInstance3D)
   │   └── Obstacle (StaticBody3D с CollisionShape3D и MeshInstance3D)
   ├── Hero (экземпляр playable_hero.tscn)
   ├── Spawn (Marker3D)
   └── DirectionalLight3D
   ```

   Прикрепите этот скрипт к `Game` и запустите сцену:

   ```gdscript
   extends Node3D

   @onready var hero: PlayableHero = $Hero


   func _ready() -> void:
       hero.place_at($Spawn, false)
   ```

   Передача `false` сохраняет стартовый поворот камеры 45°; опустите аргумент (или передайте `true`), чтобы выровнять
   камеру за спиной по оси −Z маркера `Spawn`. Всегда переносите или телепортируйте персонажа через
   `PlayableHero.place_at()` или `PlayableHero.teleport()`. Корень `Hero` — неподвижный контейнер и не двигается за
   телом; мировую позицию игрока читайте из `hero.character.global_position`.

6. **Проверьте всё управление перед настройкой под себя.** Щёлкните ЛКМ по земле около `(0, 0, -8)` за препятствием:
   герой должен обойти его по пути и остановиться в точке щелчка (при необходимости отдалите камеру колесом мыши вниз).
   Зажмите ЛКМ: герой должен бежать напрямую за курсором и тормозить при отпускании. Проверьте вращение ПКМ, зум колесом
   мыши, ПКМ + WASD, Shift и Space (Пробел). С комплектным `LocomotionSettings` базовая скорость равна 5,5 м/с, скорость
   ускоренного бега — 8,25 м/с, высота прыжка — 1 м, а необязательная ступень 0,2 м проходится без прыжка. Проверьте
   панели **Debugger** (Отладчик) и **Output** (Вывод) на отсутствие ошибок действий, ресурсов и предупреждений
   настройки.

Без системы настроек демо скопированная сцена героя использует значения, заданные в сцене: `TURN` для обоих режимов
клавиш с ПКМ, выключенные следование камеры, выравнивание наклона и высоты, парение и звуки ускоренного бега, облик 8
(Некромант). Точные пути узлов, слои по умолчанию и готовые пресеты управления см. в [Конфигурации](configurations.md).

### Поиск неполадок при переносе

| Симптом | Что проверить в первую очередь |
|---|---|
| Отсутствует глобальный класс или ресурс | Убедитесь, что все пять папок аддонов и папки ассетов скопированы по исходным путям, и дождитесь окончания импорта Godot |
| Герой проваливается сквозь пол | Проверьте, что у `StaticBody3D` пола есть `CollisionShape3D` на слое физики 1; сам `MeshInstance3D` только визуальный |
| Щелчки ЛКМ ничего не делают | Проверьте `move_to_cursor` в **Input Map** (Список действий), **Camera3D → Current**, `PlayerInput.camera` и `PointClickMoveInput.ground_mask`; убедитесь, что видимый `Control` не перехватывает ввод мыши |
| Герой упирается в стену вместо обхода | Убедитесь, что коллайдеры лежат под `NavigationRegion3D`, проверьте слои навигации у области и `NavigationMover` и осмотрите запечённую сетку в 3D-окне |
| Путь идёт через ступень, на которую герой не забирается | Согласуйте **Agents → Max Climb** с `GroundCharacter.max_step_height`, задайте мелкий **Cells → Cell Height**, перепеките сетку и проверьте реальные коллайдеры |
| Правки сцены пропадают при запуске | Скопированный `SettingsApplier` может перезаписывать свойства из `user://settings.cfg`: отключите `use_saved_settings` или удалите `SettingsApplier`, автономному герою он не нужен |
| Камера неожиданно поворачивается после правки движения | Сравните `LocomotionSettings.turn_speed` и `OrbitCameraRig.sharp_turn_speed` (держите `sharp_turn_speed` не выше половины `turn_speed`); см. [Настройка без поломки поведения](configurations.md#настройка-без-поломки-поведения) |

Примечания:

- Аддоны и `playable_hero.gd` объявляют глобальные `class_name` (`GroundCharacter`, `NavigationMover`, `OrbitCameraRig`,
  `PlayableHero` и классы из таблицы [Аддоны](#аддоны)). Если в вашем проекте уже есть класс с таким же именем,
  переименуйте один из них.
- При изменении `LocomotionSettings.turn_speed` держите `CameraRig.sharp_turn_speed` не выше половины `turn_speed`,
  иначе разворот на камеру может ошибочно распознаться как боковой поворот. `PlayableHero` выводит предупреждение при
  старте, если `sharp_turn_speed` не строго меньше `turn_speed`.
- Ни автозагрузка `Settings`, ни окно настроек не обязательны. HUD (`StaminaBar`, `DiscoveryToast`) не входит в
  `playable_hero.tscn`: демо добавляет его в `gdscript/main.tscn` (см. примечание о теме в разделе [Аддоны](#аддоны)).
- Все модели персонажей и аудиофайлы распространяются под лицензией MIT проекта вместе с кодом.

## Уровни

Скопируйте `addons/iso_orbit/levels/`. Поместите `LevelHost` в главную сцену с начальным уровнем внутри него (укажите
`initial_level`, если у хоста несколько 3D-потомков), игрового героя рядом с ним и `loading_screen.tscn`. Подключите
сигналы `LevelHost` в скрипте главной сцены: отключайте управление на `level_change_started`, ставьте героя в `spawn` на
`level_loaded(level, spawn)`, возвращайте управление на `level_change_finished` и `level_change_failed` (при ошибке
остаётся прежний уровень, а `level_change_finished` не испускается), показывайте и скрывайте подсказку действия по
`portal_entered` / `portal_exited` (пример реализации — в `gdscript/main.gd`). На каждом уровне нужна точка `SpawnPoint`
со `spawn_name = &"default"`; порталы — области `LevelPortal`, указывающие пути к сценам целевых уровней.

Если у вас свой загрузчик уровней, возьмите только `PlayableHero` и вызывайте `place_at()` после загрузки уровня (или
`GroundCharacter.teleport()` со своим героем). Подробнее: [Уровни](systems/levels.md).

## Собственное тело персонажа

Чтобы оставить собственный контроллер персонажа, скопируйте только `addons/iso_orbit/click_to_move/`. Контракт
минимален:

- Поместите `NavigationMover` прямым потомком тела (`Node3D` или `CharacterBody3D`); он сам читает позицию тела и карту
  навигации его 3D-мира.
- Вызывайте `mover.compute_velocity(delta)` один раз за физический тик до `move_and_slide()` и применяйте его компоненты
  X и Z; `NavigationMover` сам тело не перемещает.
- Вертикальную скорость (гравитацию, прыжки, отбрасывание) оставьте в скрипте вашего тела.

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

Добавьте свой `CollisionShape3D`, пол, камеру и дочерний `Visual`, ориентированный вдоль −Z (направляйте −Z вдоль
`mover.get_facing()` в мировых координатах, чтобы смотреть по движению; `GroundCharacter` берёт повёрнутых родителей и
плавный поворот модели на себя, если не хотите писать это вручную).

`LedgeGuard` необязателен (`addons/iso_orbit/ground_character/`): добавьте его потомком тела и вызывайте
`velocity = ledge_guard.constrain(velocity, delta)` до `move_and_slide()`. Для ускоренного бега установите
`mover.sprinting = true`, чтобы поднять предел скорости на `LocomotionSettings.sprint_speed_multiplier`. Прыжок,
выносливость, ступени, сигналы состояния и визуальное сглаживание остаются под вашим контролем.

## Управление контроллером перемещения

Ввод игрока, ИИ, кат-сцены и сетевые слои управляют `NavigationMover` одними и теми же методами:

| Вызов | Действие |
|---|---|
| `move_to(point)` | Следовать по навигационному пути к глобальной точке (недостижимая точка может закончиться в ближайшей достижимой; при пустом пути переходит на движение по прямой). Цели ближе `retarget_tolerance` (0,1 м) к текущей не перестраивают путь |
| `steer(direction, facing = Vector3.ZERO)` | Бежать напрямую вдоль горизонтального направления без поиска пути до следующей команды; передача `facing` удерживает взгляд в эту сторону во время движения (боком/спиной вперёд) |
| `stop()` | Плавно затормозить до остановки |
| `halt()` | Мгновенно обнулить горизонтальную скорость (например, при оглушении) |
| `face(direction)` | Мгновенно задать направление и взгляд стоящего персонажа (например, при появлении) |

Чтобы перенести персонажа целиком без скачков скорости, вызывайте `GroundCharacter.teleport(position, facing)`: метод
сразу сбрасывает источник движения (`CharacterDrive.reset()`, что для `NavigationMoverDrive` означает
`NavigationMover.reset()`), поворачивает тело и модель и сбрасывает интерполяцию. Каждая команда движения испускает
`NavigationMover.command_given(command, first, second)` и воспроизводится через `apply_command()` (см.
[Внешнее управление и перепрогоны](systems/locomotion.md#внешнее-управление-и-перепрогоны)).

Сигналы: `destination_changed(point)`, `path_changed`, `arrived`, `destination_cancelled` (отмена из-за `steer()` или
`stop()`), `command_given(command, first, second)`. Запросы: `is_moving()`, `is_steering()`, `has_destination()`,
`get_destination()`, `get_distance_left()`, `get_speed()`, `get_heading()`, `get_facing()`, `get_remaining_path()`.
Подробнее: [Передвижение](systems/locomotion.md).

## NPC

Инстанцируйте `gdscript/player/player.tscn` (или свою сцену тела с `NavigationMover` и `NavigationMoverDrive`), удалите
нужные только игроку узлы `Silhouette` и `Appearance` и не добавляйте узлы ввода: вызывайте `NavigationMover.move_to()`
из ИИ (или добавьте `PatrolController`) и подпишитесь на `arrived`. Поместите любую модель персонажа демо под
`Visual/Hover` с именем `Model`. Поворот NPC в редакторе задаёт его стартовый взгляд; во время игры используйте
`GroundCharacter.teleport()` или `NavigationMover.face()`. Учтите, что неподвижные NPC на достопримечательностях демо
— декорации `StaticBody3D`, а не движущиеся персонажи (см. [Места и NPC](systems/world-and-navigation.md#места-и-npc)).

## Настройки

Компоненты фреймворка никогда не читают `Settings` — каждый читает только свои экспортируемые свойства. Выводите
параметры в собственном меню, записывая свойства узлов при изменении настройки (`gdscript/demo/settings_applier.gd`
показывает один `match`, сопоставляющий ключи со свойствами). Чтобы переиспользовать и систему настроек демо, скопируйте
`gdscript/settings/game_settings.gd`, зарегистрируйте его автозагрузкой `Settings` в **Project → Project Settings →
Globals → Autoload** (Проект → Настройки проекта → Глобальные → Автозагрузка), замените ключи и `DEFAULTS` и возьмите
привязанные элементы управления из `gdscript/ui/settings/` (см. [Интерфейс: Настройки](systems/ui.md#настройки)).

---

*Страница соответствует Iso & Orbit 2.0.1.*
