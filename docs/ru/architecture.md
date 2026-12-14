<!-- translation of docs/en/architecture.md @ 0b0e441a349c -->
# Архитектура

[← Оглавление документации](index.md)

> Это перевод [английского оригинала](../en/architecture.md). При расхождениях верен оригинал.

Постоянная сцена демо — `gdscript/main.tscn`, содержащая активный уровень, игрового героя и интерфейс. Главная сцена
проекта (`gdscript/boot.tscn`) запускает эту игру поверх локальной одиночной сессии, если присутствуют
`gdscript/network/` и аддон `network`, и открывает `gdscript/main.tscn` напрямую в противном случае. Каждая зона
ответственности вынесена в отдельный узел, читающий экспортируемые свойства, предоставляющий типизированные методы и
сигналы и связывающийся с соседями через ссылки в **Inspector** (Инспектор) и соединения сигналов. Лишь несколько
настраиваемых поисков опираются на группы или имена: `DiscoveryToast` и `main.gd` находят узлы `PointOfInterest` по
группе, `LevelHost` находит `LevelPortal` и `SpawnPoint` по группе, `PointOfInterest` и `LevelPortal` фильтруют группу
`player` (`player_group`, `traveller_group`), `CharacterAppearance` находит модели и руки по экспортируемым именам, а
`CharacterSounds` при пустом `character` берёт родителя.

## Главная сцена

```
Main (Node3D, main.gd)          оболочка игры, связывающая уровни, героя и UI
├── Levels                      LevelHost: активный уровень за LoadingScreen (initial_level = World)
│   └── World                   shared/world/levels/world/world.tscn: WorldLighting, навигация, места, NPC, площадка
├── Hero                        gdscript/player/playable_hero.tscn: PlayableHero
│   ├── Character               gdscript/player/player.tscn: GroundCharacter (группа "player")
│   │   ├── CollisionShape3D    капсула (радиус 0,35 м, высота 1,8 м)
│   │   ├── Visual              поворачивается по направлению взгляда
│   │   │   └── Hover           CharacterHover: визуальное парение (выкл. по умолчанию)
│   │   │       └── Model       активный облик героя; RightHand держит посох
│   │   ├── Silhouette          OccludedSilhouette: силуэт за препятствиями
│   │   ├── Appearance          CharacterAppearance: смена Visual/Hover/Model во время игры
│   │   ├── RightHandSway       HandSway: размах шагов и инерция на RightHand
│   │   ├── NavigationMover     пути и математика горизонтальной скорости
│   │   ├── Drive               NavigationMoverDrive: адаптер CharacterDrive поверх NavigationMover
│   │   ├── LedgeGuard          защита от обрывов и скольжение вдоль края
│   │   ├── Stamina             запас выносливости для ускоренного бега
│   │   └── Sounds              CharacterSounds и пять узлов AudioStreamPlayer3D
│   ├── PlayerInput             PointClickMoveInput: ЛКМ, ПКМ и ПКМ + WASD → Character/NavigationMover
│   ├── PlayerActionInput       CharacterActionInput: Shift и Space → Character
│   ├── CameraRig               OrbitCameraRig: следует за Character, вращение ПКМ, зум колесом, смещение
│   │   └── CameraArm           CameraArm: коллизия с препятствиями, подтягивание, затухание вблизи
│   │       └── Camera3D
│   ├── ClickMarker             кольцо на земле с выравниванием по уклону в точке щелчка
│   └── PathView                NavigationPathView: необязательная линия пути (скрыта по умолчанию)
├── Hud                         DiscoveryToast, StaminaBar, ActionPrompt, Subtitles
├── DebugPanels                 DebugPanelDock: Controls (подсказка управления и скорость), FpsCounter, CharacterState,
│                               InteractablesState, панели сетевой игры; остаётся на экране во время
│                               смены уровня
├── ControlsHint                DemoControlsHint: строки подсказки управления и строка скорости
├── SettingsApplier             автозагрузка Settings → свойства героя/камеры/HUD (только демо)
├── UiRoot                      DemoUiRoot (это UiRoot): стек окон с паузой; окно настроек по F10
│   └── UpdateChecker           необязательная проверка обновлений (только демо)
├── LoadingScreen               LoadingScreen: полноэкранный экран загрузки
└── ImageSettings               DemoImageSettings: настройки изображения → свет уровня (только демо)
```

`player.tscn` содержит только тело персонажа и компоненты представления; узлы ввода игрока находятся в
`playable_hero.tscn`, чтобы ИИ, кат-сцены и сетевой слой могли управлять той же сценой персонажа. `Hero` расположен
рядом с `Levels`, а не внутри уровня, поэтому смена уровня его не затрагивает (см. [Уровни](systems/levels.md)).

## Поток данных

```
ЛКМ, ПКМ, WASD ──► PointClickMoveInput ──move_to(point)────► NavigationMover ──► GroundMotion
                                       ──steer(direction)──► (путь или           (разгон, торможение,
                                       ──stop()────────────►  направление)        поворот: чистая математика)
                                                                   ▲
                                                                   │ compute_velocity(delta) через NavigationMoverDrive
Shift, Space ───► CharacterActionInput ──sprint_requested──► GroundCharacter ──► LedgeGuard.constrain()
                                       ──jump()────────────►  (CharacterBody3D)  ──► move_and_slide()
                                                                       │
        сигналы: state_changed, stepped, jumped, left_floor, touched_floor, landed, sprint_changed, stair_taken,
                 teleported (плюс LedgeGuard.constraining_changed)
                                                                       ▼
                       CharacterSounds, HandSway, CharacterHover, CharacterMonitor, HUD, анимации

СКМ или C + ЛКМ, ПКМ, колесо мыши ──► OrbitCameraRig ──► CameraArm ──► Camera3D
                     (следит за интерполированным трансформом цели, вращение, зум, автоследование)

LevelPortal ──traveller_entered──► LevelHost ──portal_entered──► main.gd ──► ActionPrompt
     ▲                                  │                                       │ E или щелчок ЛКМ
     └───────────── travel() ───────────┼─────────── main.gd ◄── confirmed ─────┘
                                        ▼
    change_level(): пауза, LoadingScreen, фоновая загрузка, подмена ──level_loaded──► main.gd ──► PlayableHero.place_at()
```

Ввод никогда не трогает тело напрямую — он подаёт команды в `NavigationMover`. Контроллер перемещения никогда не
двигается сам — он отдаёт горизонтальную скорость через `CharacterDrive`. `GroundCharacter` знает только свой
`CharacterDrive` (а не `NavigationMover`), а `OrbitCameraRig` и `PointClickMoveInput` не зависят друг от друга напрямую.

`OrbitCameraRig` отвечает за захват мыши и смещение камеры. По сигналу `pan_gesture_changed` в начале смещения
`PlayableHero` отменяет ожидающий щелчок, снимает подсветку объекта под мышью и через `CursorController` показывает
курсор в точке нажатия. В основной сцене задаётся `cursor_controller_path`, а сигнал `pan_changed` обновляет кнопку
возврата к герою. Оба модуля можно использовать независимо.

## Один физический тик

1. Первым исполняется `PatrolController` (`process_physics_priority = -2`), чтобы команды патрульных NPC применялись в
   том же тике.
2. Следом исполняется `CharacterActionInput` (`process_physics_priority = -1`), передавая `sprint_requested` и `jump()`
   в `GroundCharacter` без задержки на лишний тик.
3. `GroundCharacter.simulate(delta)` (вызывается из `_physics_process()` в режиме `AUTOMATIC`):
   1. Оценивает возможность ускоренного бега (спринта: запрошен, разрешён, есть движение, нет истощения) и тратит
      `Stamina`.
   2. Вызывает `drive.compute_velocity(delta)` (`NavigationMoverDrive` → `NavigationMover`) для горизонтальной скорости
      X/Z.
   3. Выполняет буферизованный прыжок, если персонаж на земле или в окне запаса после схода с уступа (coyote time).
   4. Применяет гравитацию в воздухе (`gravity_scale` на подъёме; активный `get_fall_settings()` на спуске).
   5. Вызывает `LedgeGuard.constrain()` (кроме прыжка) и вычисляет `get_local_acceleration()` из заданной скорости.
   6. Выполняет `move_and_slide()` с подъёмом на ступень до и спуском после (`max_step_height`).
   7. Испускает `left_floor`, `touched_floor`, `landed`, `stair_taken` и `stepped`, поворачивает `Visual` к
      `drive.get_facing()` и испускает `state_changed`, если состояние изменилось.
   8. Продвигает зарегистрированные `CharacterTickComponent` (включая подъём/опускание `CharacterHover`), чтобы
      перепрогоны отката оставались детерминированными.
4. `HandSway` и `CharacterHover` исполняются после тела (`process_physics_priority = 1`), обновляя визуальные смещения
   и пружины по новому состоянию тела.

В режиме `SimulationMode.MANUAL` внешний перепрогон или сетевой предиктор вызывает `simulate(delta)` напрямую (раз за
тик или несколько раз за тик при откате). В режиме `SimulationMode.REPLICA` внешний код передаёт снимки через
`show_state()`.

`PointClickMoveInput._physics_process()` разрешает приоритет команд в одном месте (сначала активное удержание ЛКМ, иначе
ПКМ + WASD) и передаёт `move_to()`, `steer()` или `stop()` в `NavigationMover`.

В каждом кадре рендера (`_process()`) сначала `OrbitCameraRig` (`process_priority = 0`) ставит себя в интерполированный
трансформ цели и обновляет `CameraArm`, затем `PointClickMoveInput` (`process_priority = 1`) корректирует точку
прицеливания скрытого курсора после установки камеры.

## Компоненты

Переиспользуемые пакеты находятся в `addons/iso_orbit/`, по одной самостоятельной папке на аддон; каждый скрипт назван
в snake_case от своего `class_name` (например, `OrbitCameraRig` → `addons/iso_orbit/orbit_camera/orbit_camera_rig.gd`).

| Аддон | Класс | Назначение |
|---|---|---|
| `orbit_camera` | `OrbitCameraRig` (`Node3D`) | Следит за любой целью `Node3D`, вращение ПКМ (`rotating_changed`), зум колесом мыши, необязательное автоследование, смещение (`pan_gesture_changed`) |
| | `CameraArm` (`Node3D`) | Размещает `Camera3D`, защищает от проникновения в геометрию, необязательное подтягивание при перекрытии, затухание вблизи (`get_fade()`) |
| `click_to_move` | `LocomotionSettings` (`Resource`) | Скорость, разгон, торможение, скорость поворота, множители ускоренного бега и движения назад (общий для персонажей) |
| | `GroundMotion` (`RefCounted`) | Кинематика без узлов: направление и оставшееся расстояние → горизонтальная скорость |
| | `NavigationMover` (`Node`) | Поиск пути (`move_to()`, `get_distance_left()`), прямое ведение (`steer()`), торможение (`stop()`/`halt()`); тело не перемещает |
| | `MoverState` (`RefCounted`) | Изменяемый за тик снимок контроллера перемещения вместе с путём для перепрогонов и сети |
| | `PointClickMoveInput` (`Node`) | ЛКМ, ПКМ и ПКМ + WASD → команды контроллеру; скрытие курсора, удержание цели, `hold_started`/`hold_ended`/`is_holding()`, `get_hold_steer()`/`hold_steer_changed` |
| | `ClickMarker` (`Node3D`) | Кольцо на земле (`click_marker.tscn`) с поддержкой выравнивания по уклону (`show_at(point, normal)`) |
| | `NavigationPathView` (`Node3D`) | Рисует оставшийся навигационный путь контроллера |
| | `PatrolController` (`Node`) | Водит персонажа по маршруту `Path3D` уровня, сообщая `state_changed`, `get_blocker()`, `cycle_completed` и `blocked_long_enough` |
| `ground_character` | `GroundCharacter` (`CharacterBody3D`) | Гравитация, прыжок, ускоренный бег, лестницы, `move_and_slide()`, поворот модели, сигналы и запросы состояния, запросы поверхности/нормали/уклона |
| | `GroundSurface` (`RefCounted`) | Попадание луча в проходимую поверхность (`position`, `height`, `normal`, `collider`, `get_slope_angle()`) |
| | `CharacterDrive` (`Node`, абстрактный) | Контракт источника горизонтальной скорости, взгляда и команд для `GroundCharacter` |
| | `CharacterState`, `CharacterDriveState`, `StaminaState` (`RefCounted`) | Сериализуемые снимки для перепрогона отката и сетевой репликации |
| | `CharacterTickComponent`, `CharacterComponentState` | Вспомогательное состояние, синхронизированное с тиками (используется в `CharacterHover`) |
| | `FallSettings` (`Resource`) | Множитель гравитации вниз, предельная скорость падения и время торможения (общий для персонажей) |
| | `LedgeGuard` (`Node`) | Защита от обрывов и скольжение вдоль края с `constraining_changed`, `is_constraining()` и `reset()` |
| | `Stamina` (`Node`) | Независимый запас выносливости с задержкой восстановления и порогом истощения |
| | `CharacterActionInput` (`Node`) | Shift и Space (Пробел) → `GroundCharacter.sprint_requested` и `jump()` |
| | `CharacterSounds` (`Node3D`) | Пространственный 3D-звук по сигналам `GroundCharacter` |
| | `HandSway` (`Node`) | Размах в такт шагам и пружинная инерция для предметов в руках |
| | `CharacterHover` (`Node3D`) | Визуальное парение над землёй, плавное скольжение по лестницам, покачивание, наклон, подавление шагов и необязательное переопределение падения |
| | `DampedSpring` (`RefCounted`) | Демпфированная пружина с дроблением шага, общая для `HandSway` и `CharacterHover` |
| | `CharacterMonitor` (`Label`) | Текстовая панель текущих запросов и истории событий персонажа (поддерживает смену `character` во время игры и сетевые копии) |
| | `CharacterAppearance` (`Node`) | Переключает сцены моделей персонажа во время игры |
| | `StaminaBar` (`ProgressBar`) | Полоса выносливости в HUD (`stamina_bar.tscn`) |
| `occluded_silhouette` | `OccludedSilhouette` (`Node`) | Плоский трафаретный силуэт, контур снаряжения и внешняя кайма за препятствиями |
| `points_of_interest` | `PointOfInterest` (`Area3D`) | Зона открытия, испускающая `discovered(title)` при первом входе игрока |
| | `DiscoveryToast` (`Label`) | Временный баннер «Открыто место: …» (`discovery_toast.tscn`) |
| `interactables` | `Interactable` (`Area3D`) | Область наведения и щелчка на отдельном слое, единые `can_interact()` / `get_refusal_reason()`, `pick_nearby()`, `approach_point`, необязательный `track_proximity` и неразрушающая подсветка через `material_overlay` |
| | `InteractablePointer` (`Node`) | Прореженные по кадрам лучи камеры, сортировка по `priority`, перекрытие стенами (`occluder_mask`), подавление при UI/скрытом курсоре, возврат формы курсора и `get_debug_facts()` |
| | `InteractableDebugView` (`Node3D`) | Необязательное 3D-наложение объёмов щелчка, точек подхода и зон досягаемости, когда `visible` равно `true` |
| `cursors` | `CursorStyle`, `CursorBinding` (`Resource`) | Переиспользуемые описания статичных/анимированных аппаратных курсоров (`frames`, `fps`, `hotspot`, `base_size`, `loop`) и типизированные привязки форм |
| | `CursorController` (`Node`) | Запекание аппаратных курсоров с учётом DPI (16–256 пикс.), живое обновление `cursor_scale` и пошаговая анимация активной формы, фиксация указателя (`pin_cursor()`) |
| `ui_screens` | `UiRoot` (`CanvasLayer`) | Стек окон: Esc/F10, владение паузой, видимость курсора и фокус |
| | `UiScreen` (`Control`) | Базовый класс окна (`initial_focus`, `close_requested`) |
| | `FpsCounter` (`Label`) | Живой счётчик FPS (`fps_counter.tscn`) |
| | `InputNames` (`RefCounted`) | Форматирует токены `{action}` из текущих привязок **Input Map** (Список действий) |
| | `ActionTexts` (`Node`) | Заполняет и обновляет токены клавиш в элементах UI на старте и при смене языка |
| `debug_panels` | `DebugPanel` (`Control`) | Каждые `refresh_seconds` читает узел, движок или `set_data()` и рисует свой макет, сохраняя размер при смене значений |
| | `DebugPanelLayout` и его виджеты (`Resource`) | Разделы из строк, плашки, шкалы, графики, таблицы и журналы; у каждой ячейки свой путь `path` в данных |
| | `DebugPanelStyle` (`Resource`) | Размеры текста в пикселях экрана, шрифт и цвета; `default_style.tres` — общий стиль всех панелей |
| | `DebugPanelDock` (`Container`) | Расставляет панели по их углам так, чтобы они не перекрывали друг друга |
| `levels` | `LevelHost` (`Node3D`) | Фоновые переходы уровней за `LoadingScreen` с синхронизацией навигации и прогревом |
| | `LevelSet` (`Node`) | Серверный контейнер нескольких уровней, изолирующий каждый уровень в собственном 3D-мире `SubViewport` |
| | `LevelPortal` (`Area3D`) | Триггер перехода с подтверждением или мгновенным `auto_travel` |
| | `SpawnPoint` (`Marker3D`) | Именованный маркер прибытия с поиском свободных мест для нескольких игроков (`find_free_place()`) |
| | `LoadingScreen` (`CanvasLayer`) | Размытый фон, заголовок места, полоса прогресса и локализованные советы (`loading_screen.tscn`) |
| `network` | `NetSession`, `PlayerSlot`, `NetSessionSettings`, `NetReturnFile`, `NetConnectionOverlay` | Авторитативная серверно-клиентская сессия, переподключение, таймеры, координация паузы и панель связи |
| | `NetTransport`, `NetHost`, `ENetTransport`, `LoopbackNetwork` | Абстракция транспорта: реальный ENet UDP или детерминированная внутрипроцессная петлевая сеть (in-process loopback) с имитацией сбоев |
| | `NetWorld`, `NetSpace`, `NetOperation` | Реестр сетевых объектов, пространства, владение, изменения в фазах применения и отменяемая долгая работа |
| | `NetKinds`, `NetSchemaRegistry`, `NetSchema`, `NetProperty`, `NetStateCodec`, `NetInputSource` | Каталог динамического спавна, схемы сцен, репликация свойств, кодеки и потиковые потоки ввода |
| | `NetServerStream`, `NetClientStream`, `NetClock`, `NetPredictor` | Потоки снимков, видимость и бюджеты, интерполяция/экстраполяция и клиентское предсказание |
| `adapter_click_to_move_to_ground_character` | `NavigationMoverDrive` (`Node`) | Связывает `NavigationMover` с `GroundCharacter` |
| `adapter_click_to_move_to_interactables` | `ClickToInteract` (`Node`) | Перехватывает щелчки ЛКМ по интерактивным объектам (`PointClickMoveInput.click_filter`), подводит персонажа через `NavigationMover` и вызывает `interact_action` или `Interactable.interact()` по прибытии |
| `adapter_ground_character_to_network` | `GroundCharacterNetCodec`, `GroundCharacterNetInput` (`Resource`) | Реплицирует `GroundCharacter` в сетевые копии и передаёт/предсказывает ввод владельца |
| `adapter_levels_to_network` | `NetLevels` (`Node`), `NetLevelLoad` (`RefCounted`) | Связывает серверный `LevelSet` и клиентский `LevelHost` с `NetSession` |

Самостоятельные аддоны не имеют взаимных зависимостей; только пакеты `adapter_<one>_to_<other>` зависят от двух
аддонов, указанных в имени их папки. Требования каждого аддона — в [Использование в своём проекте](integration.md).

Демо в `gdscript/` собирает эти пакеты:

| Файл | Назначение |
|---|---|
| `boot.tscn`, `boot.gd` | `DemoBoot` (главная сцена): запускает одиночную игру через локальный `network/net_host.tscn`, если он доступен, иначе `main.tscn` (без статической зависимости от сетевых классов) |
| `main.tscn`, `main.gd` | Постоянная оболочка игры, связывающая `LevelHost`, `PlayableHero`, `ActionPrompt`, `Interactable`, `CursorController`, `SubtitleDisplay` и `LoadingScreen`. `use_action` — единственное место, где активация превращается в действие (если оно пустое, герой сразу вызывает `Interactable.interact()`), а `places_hero = false` оставляет размещение героя другому коду, например сетевому серверу |
| `player/player.tscn`, `player_locomotion.tres` | Переиспользуемая сборка тела персонажа и стандартный `LocomotionSettings` |
| `player/playable_hero.tscn`, `.gd` | `PlayableHero`: персонаж, ввод, камера, выровненная по уклону метка щелчка, линия пути и `InteractablePointer` / `ClickToInteract` / `InteractableDebugView` |
| `ui/action_prompt.tscn`, `.gd` | `ActionPrompt`: общая подсказка для порталов и объектов `Interactable` |
| `demo/hero_dissolve.tscn`, `.gd` | `DemoHeroDissolve`: герой, уходящий через портал, растворяется в свете, начиная с ног, а вверх взлетают искры; эффект задают параметры экземпляра шейдера персонажа |
| `things/` | Скрипты рычага и жаровни (их префабы лежат в `shared/world/levels/world/brazier/`), сцена парусной лодки и `DemoBoatSailing`, который продвигает лодку в физических тиках |
| `ui/subtitle_display.tscn`, `.gd` | `SubtitleDisplay`: субтитры реплик персонажей внизу экрана |
| `npc/patrol_actor.tscn`, `.gd`, `knight_patrol.tscn`, `island_patrol.tscn` | `PatrolActor`: патрульный NPC с предпросмотром модели/имени и поворотом к помехе (`state_changed` + `get_blocker()`) |
| `network/demo_travel_policy.gd` | `DemoTravelPolicy`: правила переходов демо поверх `NetLevels`: команда портала и сообщение только игре этого игрока, когда переход оставляет его персонажа на прежнем уровне (`STAYS_ON_LEVEL`: переход отклонён, отменён или ведёт в пределах уровня), одиночный или групповой переход (`travel_together`), место появления новичков и момент выгрузки уровня без игроков |
| `network/demo_use_policy.gd` | `DemoUsePolicy`: клиент просит сервер активировать `Interactable` (через `use_action` в `main.gd`), а сервер проверяет и активирует его персонажем этого игрока; игра игрока никогда не активирует свои интерактивные объекты на сетевых копиях |
| `network/demo_lost_badges.gd`, `lost_badge.tscn` | `DemoLostBadges`: на каждом клиенте значок над каждым объектом игрока, с которым сервер потерял связь, по данным таблицы игроков; вблизи значок затухает вместе с `CameraArm.get_fade()` |
| `network/demo_net_game.gd` | `DemoNetGame`: общее для сервера и клиентов: вид героя с выбором игрока, схемы рычага/жаровни/лодки/патрулей (включая `look_offset` патрулей), версия и опции запуска |
| `network/net_launcher.tscn`, `.gd` | `DemoNetLauncher`: стартовый экран сетевого демо: локальный тест, подключение, хост, сервер в этом окне и возврат после сбоя |
| `network/net_host.tscn`, `.gd` | `DemoNetHost`: сервер и клиент его игрока в одном процессе через транспорт в памяти; остальные подключаются через ENet, если это не одиночная игра (`single`); клиент просит паузу у своего сервера |
| `network/net_server.tscn`, `.gd` | `DemoNetServer`: выделенный сервер с уровнями, правилами и репликами патрулей, отправляемыми как события; с `--headless` работает без окна |
| `network/net_client.tscn`, `.gd` | `DemoNetClient`: клиент — `main.tscn` без встроенного уровня, а также сессия, правила, панель связи, значки, столбы света, строка состояния и наблюдение по Tab (синхронизирует `CameraArm.fade_target` и `CharacterMonitor.character`); внутри хоста он просит паузу у своего сервера (`pause_session`) |
| `network/travel_effect.tscn`, `.gd` | `DemoTravelEffect`: столб света там, где игрок появляется или исчезает |
| `demo/controls_hint.gd`, `hint_line.gd` | `DemoControlsHint`: подсказка управления, скорость и оставшаяся дистанция пути в виде данных для панели отладки; `DemoHintLine`: одна строка подсказки |
| `demo/settings_applier.gd`, `image_settings_applier.gd` | Связка демо, передающая ключи `Settings` в свойства узлов (`SettingsApplier`) и освещение уровня (`DemoImageSettings`) |
| `settings/game_settings.gd`, `ui/ui_root.tscn`, `ui/settings/*` | Автозагрузка `Settings`, `DemoUiRoot` (окно настроек, необязательная проверка обновлений) и самопривязывающиеся элементы |

## Соединения в сцене

Ссылки на узлы заданы экспортируемыми свойствами в `main.tscn`, `playable_hero.tscn` и `player.tscn`. Соединения
сигналов в `PlayableHero`:

| Сигнал | Подключён к | Действие |
|---|---|---|
| `PlayerInput.destination_picked(point)` | `PlayableHero._on_destination_picked` (в `playable_hero.gd`) | Запрашивает `character.get_ground_surface(point, 0.5, 1.0)` и вызывает `ClickMarker.show_at(point, normal)`, чтобы кольцо ложилось ровно на склоны |
| `PlayerInput.hold_started` | `ClickMarker.fade_out` (в `playable_hero.tscn`) | Гасит метку щелчка, когда удержание ЛКМ сменяет путь по щелчку |
| `Character/NavigationMover.arrived` | `ClickMarker.fade_out` (в `playable_hero.gd`) | Гасит метку по прибытии |
| `Character/NavigationMover.destination_cancelled` | `ClickMarker.fade_out` (в `playable_hero.gd`) | Гасит метку при отмене пути |
| `PlayerInput.run_requested` | `CameraRig.end_follow_wait` (в `playable_hero.tscn`) | Снимает ожидание камеры после вращения при новой команде движения |

Соединения, исходящие из узлов внутри инстанцированной `player.tscn` (`NavigationMover`), выполняются в
`playable_hero.gd`, потому что Godot при сохранении сцены не удерживает созданные в редакторе соединения от внутренних
узлов вложенной сцены. `main.gd` связывает `LevelHost`, `Interactable`, `ActionPrompt` и `SubtitleDisplay` в коде (см.
[Оболочка игры](systems/levels.md#оболочка-игры)).

## Настройки

`Settings` (`GameSettings`) хранит параметры и испускает `changed(key, value)`, напрямую применяя опции движка,
вьюпорта и рендера. `gdscript/demo/settings_applier.gd` передаёт ключи персонажа, движения, ввода, камеры и HUD в узлы
сцены, а `gdscript/demo/image_settings_applier.gd` (`DemoImageSettings`) применяет пресеты освещения, коррекцию
изображения и относящиеся к уровню настройки графики (тени от солнца, интенсивность SSAO, SSR, SSIL, объёмный туман) к
окружению и солнцу активного уровня. `DemoUiRoot` читает необязательную проверку обновлений, а элементы окна настроек
сами привязываются к своим ключам. Переиспользуемые аддоны никогда не зависят от `Settings` (см.
[Настройки](settings.md)).

## Почему сделано именно так

- **Единственный перемещающий узел (`GroundCharacter`):** источники движения возвращают горизонтальную скорость и не
  вызывают `move_and_slide()`, поэтому гравитация, прыжки, ограничения у обрывов и отбрасывание сходятся в одном месте.
- **Кинематика без узлов (`GroundMotion`):** чистая математика, которую легко покрыть модульными тестами и перенести на
  C#.
- **Персонаж без привязки к вводу:** управление игрока вынесено в `playable_hero.tscn`, позволяя ИИ, патрулям,
  кат-сценам и сетевому воспроизведению использовать `player.tscn` без изменений.
- **Герой вне уровней:** `PlayableHero` стоит рядом с `LevelHost`, сохраняя выносливость, облик и состояние камеры при
  смене уровней без дублирования на каждом уровне.
- **Детерминированная симуляция и сетевые копии:** внешний код может продвигать `GroundCharacter` через `simulate()`,
  сохранять/восстанавливать/перепрогонять через `CharacterState` или вести удалённых персонажей через `REPLICA` и
  `show_state()`.
- **Соседняя камера, независимая от FPS:** `OrbitCameraRig` обновляется в `_process()` по интерполированному трансформу
  цели с дроблением шага пружин и остаётся плавной на любой частоте обновления экрана.
- **Неразрушающий предпросмотр в редакторе:** `@tool`-скрипты проверяют настройку и показывают игровое состояние прямо
  в редакторе, не засоряя сохранённые файлы `.tscn`.
- **Развязанные настройки:** компоненты читают только свои экспортируемые свойства, сохраняя полную автономность каждого
  аддона.
- **Контейнерный интерфейс:** окна используют контейнеры Godot, вариации темы, токены действий **Input Map** (Список
  действий), корректный возврат фокуса и контролируемое владение паузой.

## Папки

| Папка | Содержимое |
|---|---|
| `addons/iso_orbit/` | Самостоятельные переиспользуемые аддоны и пакеты `adapter_*` |
| `gdscript/` | Демо на GDScript: стартовая сцена и оболочка, герой, патрули, интерактивные объекты, настройки, HUD и сетевое демо |
| `shared/` | Общее содержимое демо для GDScript и будущего примера на C#: уровни, декорации, персонажи, шейдеры, текстуры, звук и тема интерфейса (см. [shared/README.ru.md](../../shared/README.ru.md)) |
| `l10n/` | Переводы интерфейса (`.po`) |
| `tests/` | Наборы проверок в headless-режиме и редакторе (см. [Тесты](testing.md)) |
| `docs/` | Многоязычная документация |

Внутри `shared/` остаются три временные привязки к GDScript (скрипты `PointOfInterest`/`SpawnPoint`/`LevelPortal` на
уровнях, патрули демо из `gdscript/npc/` и объекты из `gdscript/things/`, которые используют уровни и префабы демо, а
также `WorldLighting`, `shader_includes.gd` и скрипты декораций); см.
[Известные проблемы](known-issues.md#файлы-проекта).

---

*Страница соответствует Iso & Orbit 2.0.0.*
