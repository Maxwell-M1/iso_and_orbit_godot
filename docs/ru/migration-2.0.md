<!-- translation of docs/en/migration-2.0.md @ 73131a1f5b45 -->
# Переход с 1.3.0 на 2.0.0

[← Оглавление документации](index.md)

> Это перевод [английского оригинала](../en/migration-2.0.md). При расхождениях верен оригинал.

Это руководство описывает обновление с выпущенной версии 1.3.0 (`d6cacf6`). Правки кода требуют два изменения
фреймворка: связь между `GroundCharacter` и `NavigationMover` (теперь `GroundCharacter` принимает источник движения
`CharacterDrive`, а с `NavigationMover` его соединяет отдельный адаптер) и — только в подклассе на GDScript, который
переопределяет `LevelHost.change_level()`, — новый четвёртый аргумент этого метода (шаг 6). Прежние значения движения
по умолчанию и действия **Input Map** (Список действий) не изменились.

Все пути ниже указаны относительно корня вашего проекта (рядом с `project.godot`); внутри Godot этому корню
соответствует `res://`. Сохраните собственные сцены и настроенные ресурсы `.tres` при обновлении папок аддонов, вносите
изменения сцен в редакторе Godot и сохраняйте каждую сцену после переназначения ссылок.

## 1. Обновите папки пакетов

Для персонажа с перемещением по щелчку обновите первые две папки аддонов и добавьте новый адаптер:

```text
addons/iso_orbit/click_to_move/
addons/iso_orbit/ground_character/
addons/iso_orbit/adapter_click_to_move_to_ground_character/
```

Скопируйте каждую папку целиком — включая файлы `.gd.uid`, ресурсы, `LICENSE` и `module.json` (в котором записаны ID
пакета, вид, версия и явные зависимости; версию каждого пакета смотрите там). Адаптер объявляет оба пакета, которые он
связывает, а `ground_character` больше не зависит от `click_to_move`.

Если вы используете только `NavigationMover` со своим контроллером тела, обновите только `click_to_move` (все прежние
методы движения сохранили сигнатуры). Если персонаж уже управляется вашим собственным кодом ведения, можно реализовать
`CharacterDrive` напрямую, не подключая `click_to_move` и адаптер (см.
[CharacterDrive](systems/locomotion.md#characterdrive-что-ведёт-персонажа)).

## 2. Подключите каждый существующий GroundCharacter через источник движения

`NavigationMover` остаётся прямым потомком тела, чтобы читать его позицию и карту навигации. Добавьте `Drive` соседним
потомком под тем же телом:

Было (1.3.0):

```text
Character (CharacterBody3D, ground_character.gd)
├── CollisionShape3D
├── Visual
└── NavigationMover (Node, navigation_mover.gd)

Character.mover = NavigationMover
```

Стало (2.0.0):

```text
Character (CharacterBody3D, ground_character.gd)
├── CollisionShape3D
├── Visual
├── NavigationMover (Node, navigation_mover.gd)
└── Drive (Node, navigation_mover_drive.gd)

Drive.mover = NavigationMover
Character.drive = Drive
```

1. Откройте базовую сцену, определяющую персонажа (а не постороннюю сцену с его экземпляром).
2. На панели **Scene** (Сцена) добавьте дочерний узел `Node` с именем `Drive` под `Character` и прикрепите
   `addons/iso_orbit/adapter_click_to_move_to_ground_character/navigation_mover_drive.gd`.
3. Выберите `Drive` и назначьте **Inspector → Mover** (Инспектор → Mover) на существующий дочерний `NavigationMover`.
4. Выберите `Character` и назначьте **Inspector → Drive** на `Drive`.
5. Сохраните сцену, затем откройте все унаследованные сцены и экземпляры и очистите локальные переопределения, всё ещё
   задающие старое свойство `mover` (существующие ресурсы `NavigationMover.settings` сохраните).
6. Убедитесь, что на панели **Scene** (Сцена) нет предупреждений настройки на `Character` и `Drive`, затем запустите
   сцену и проверьте отсутствие ошибки устаревшего свойства mover в **Debugger** (Отладчик) и **Output** (Вывод).

Поставляемые `gdscript/player/player.tscn` и `gdscript/npc/patrol_actor.tscn` уже обновлены; если у вас нет их
независимых копий или переопределений, достаточно обновить эти файлы. Примените то же изменение к собственным сценам
персонажей, NPC и персонажам, создаваемым из кода.

Старое свойство `GroundCharacter.mover` сохранено только для выявления необновлённых сцен: оно один раз выводит
ошибку миграции при запуске и предупреждение настройки в редакторе, но не подключает контроллер. Выполните настройку
источника движения выше.

## 3. Обновите код, обращающийся через character.mover

Храните прямую ссылку на `NavigationMover` везде, где код вызывает методы навигации или редактирует
`LocomotionSettings`.

Было:

```gdscript
character.mover.move_to(destination)
character.mover.settings.max_speed = 6.0
var run_speed := character.mover.settings.max_speed
```

Стало (с `NavigationMoverDrive`):

```gdscript
var mover := (character.drive as NavigationMoverDrive).mover
mover.move_to(destination)
mover.settings.max_speed = 6.0
var run_speed := character.get_run_speed()
```

`get_run_speed()` возвращает базовую скорость бега источника движения без множителя ускоренного бега (спринта);
фактическую горизонтальную скорость читайте через `character.get_move_speed()`. Общий код остановки и сброса может
вызывать `CharacterDrive` напрямую; маршруты и `LocomotionSettings` принадлежат `NavigationMover`.

На `PlayableHero` используйте его экспортируемое свойство `mover`:

```gdscript
hero.mover.move_to(destination)
hero.mover.stop()
```

В `gdscript/player/playable_hero.tscn` свойство `mover` указывает на `Character/NavigationMover`; назначьте эту ссылку
во всех собственных копиях сцены героя. `PointClickMoveInput`, `PatrolController`, `NavigationPathView` и `ClickMarker`
по-прежнему работают с `NavigationMover` напрямую, а `CharacterActionInput` — с `GroundCharacter`.

Решения об ускоренном беге по-прежнему принимает `GroundCharacter`: читайте `character.is_sprinting()` вместо обращения
к `mover` через удалённое свойство. Собственные источники движения получают флаг через `set_sprinting()` и сообщают
базовую скорость через `get_run_speed()`.

## 4. Проверьте соединения в сценах и скопированные файлы демо

В `gdscript/player/playable_hero.tscn` метод `PlayableHero._ready()` теперь подключает три сигнала метки в коде:
`PlayerInput.destination_picked` (запрашивает `character.get_ground_surface()`, чтобы
`ClickMarker.show_at(point, normal)` выравнивался по уклону), `NavigationMover.arrived` и
`NavigationMover.destination_cancelled` (чтобы соединения от контроллера не терялись при сохранении сцены). Если ваш
собственный скрипт героя уже подключает эти обработчики, оставьте по одному соединению на сигнал. Соединения
`PlayerInput.hold_started → ClickMarker.fade_out` и `PlayerInput.run_requested → CameraRig.end_follow_wait` остаются в
сцене.

`NavigationPathView` теперь наследует `Node3D` вместо `MeshInstance3D` и рисует свою линию через внутренний дочерний
узел, поэтому **Inspector** (Инспектор) показывает только его собственные настройки, **Mover** и **Color**. Линия пути,
сохранённая в 1.3.0, остаётся узлом `MeshInstance3D` и показывает два предупреждения: о недостающем меше и о том, что
нужен тип `Node3D`. Щёлкните ПКМ по узлу в доке **Scene** (Сцена), выберите **Change Type...** (Изменить тип…) и укажите
`Node3D`; скрипт, **Mover**, **Color** и ссылки на узел сохраняются. В демо `playable_hero.tscn` уже переведён на новый
тип.

Подсказка телепортации демо обобщена в `ActionPrompt`:

| Демо 1.3.0 | Демо 2.0.0 |
|---|---|
| `gdscript/ui/travel_prompt.gd`, `.tscn` | `gdscript/ui/action_prompt.gd`, `.tscn` |
| `TravelPrompt` | `ActionPrompt` |
| `Main.travel_prompt`, `Hud/TravelPrompt` | `Main.action_prompt`, `Hud/ActionPrompt` |
| `show_for(portal)` | `show_for(source, text, arguments)`; для портала: `show_for(portal, "Teleport to %s", [portal.title])` |
| `text_format`, экспортированный на подсказке | Передаётся аргументом `text` в `show_for()`, а подстановки — в `arguments` |
| `get_portal() -> LevelPortal` | `get_offer() -> Node` (если работают только с порталами, можно привести: `get_offer() as LevelPortal`) |
| `confirmed(portal)` | `confirmed(source)`; оболочка игры различает переход через портал и взаимодействие с `Interactable` |

UID скрипта сохранён при переименовании. Обновите скопированные пути сцен, имена классов, экспортируемые ссылки и вызовы
вместе (играм с собственной подсказкой менять ничего не нужно). Скрипты рычага, жаровни и парусной лодки демо лежат в
`gdscript/things/`, а префабы рычага и жаровни — в `shared/world/levels/world/brazier/`.

Свойство `application/run/main_scene` теперь указывает на `gdscript/boot.tscn`, который запускает одиночную игру поверх
локальной сессии при наличии сетевого аддона и открывает `gdscript/main.tscn` без него. Проекты на основе `main.tscn`
оставляют свою главную сцену.

`PlayableHero.teleport()` сохранил порядок и значения параметров по умолчанию (первый параметр переименован в `place`),
поэтому позиционные вызовы `teleport(point, facing, turn_camera)` и `place_at(marker, turn_camera)` работают как прежде.

Пресет 1.3.0 `shared/world/world_environment.tres` заменён на `shared/world/lighting/world_environment_vibrant.tres`.
Если скопированный уровень всё ещё ссылается на старый путь, оставьте собственный ресурс окружения или назначьте
обновлённый пресет в **Inspector** (Инспектор); переиспользуемых пакетов камеры и движения это не касается. Вместе с
обновлёнными уровнями демо приходит и их новое авторское освещение, поэтому, если хотите сохранить прежний вид своей
игры, оставьте собственный ресурс окружения. Вкладка **Настройки (F10) → Изображение** демо использует корень
`WorldLighting` каждого уровня (см. [Настройки: Изображение](settings.md#изображение)).

Если вы копировали уровни или декорации демо, учтите, что папка `shared/` переустроена (правила — в
[shared/README.ru.md](../../shared/README.ru.md)): `shared/world/world.tscn` теперь лежит по пути
`shared/world/levels/world/world.tscn`, остров переехал из `shared/world/island/` в `shared/world/levels/island/`,
гора — в `shared/world/levels/world/mountain/`, все шейдеры мира и включаемые файлы — в `shared/world/shaders/`, а
пресеты окружения — в `shared/world/lighting/`. Материалы, которые использует один уровень или одна декорация, переехали
к своему владельцу, а общие для нескольких остались в `shared/world/materials/`; декорации разложены по подпапкам
`shared/world/props/` (например, `house/house.tscn`, `trees/`, `stones/`). Скопируйте папки заново целиком или
перенесите свои файлы на панели **FileSystem** (Файловая система), чтобы Godot переписал ссылки на них. Игре, которая
загружает эти уровни в фоне, нужна также автозагрузка `ShaderIncludes`
(`res://shared/world/shaders/shader_includes.gd`): она держит включаемые файлы шейдеров мира загруженными, а без неё
Godot 4.7 сообщает об утечках при выходе (см. [Известные проблемы](known-issues.md#файлы-проекта)). Сетевое демо
добавляет действие **Input Map** (Список действий) `watch_player` (Tab): `DemoNetClient` передаёт камеру следующему
игроку на уровне и обратно. Оно также добавляет `toggle_net_debug` (F3), которое показывает и скрывает панель отладки
(`DemoNetDebugPanel`). Добавляйте их, только если копируете сетевое демо (см.
[Настройка проекта](project-setup.md#действия-ввода)).

Окно настроек демо теперь сохраняет активную вкладку и прокрутку через `get_view_state()` / `restore_view_state(state)`
и подключает проверки обновлений через `setup_updates(checker)`. Если вы используете окно настроек демо, копируйте его
сцену и скрипт вместе. `GameSettings` добавил параметры изображения, графики и добровольной проверки обновлений, а
также `supports_render_setting(key)`; прежние ключи сохранили смысл, а аддоны по-прежнему не зависят от `Settings`.

## 5. Учтите два изменения таймингов

- **Отложенный начальный фокус окна:** `UiRoot.open()` испускает `screen_opened` сразу после добавления экрана, а
  `initial_focus` назначает на следующем кадре после расчёта раскладки (сохраняя фокус, если его уже задал обработчик
  `screen_opened`). Код, проверяющий автоматический фокус сразу после `open()`, должен подождать один кадр либо задать
  фокус явно в обработчике.
- **Подъём `CharacterHover` в тиках симуляции:** `CharacterHover` теперь продвигает прогресс подъёма и опускания внутри
  тика симуляции `GroundCharacter`, тогда как визуальные пружины по-прежнему работают после тела. `snap()` и
  `GroundCharacter.teleport()` всё так же завершают подъём мгновенно; `reset_physics_interpolation()` и прямой перенос
  более чем на 1 м теперь сбрасывают только визуальное скольжение и пружины, не прерывая активный подъём. Для настоящей
  телепортации используйте телепортацию персонажа, а чтобы пропустить подъём, не перемещая персонажа, — `hover.snap()`.

Предпросмотр `OrbitCameraRig` в редакторе сохраняет авторский масштаб без дрейфа округления, а
`CameraArm.occlusion_points` использует общую константу по умолчанию — перенастройка не требуется.

## 6. Обновите переопределения `LevelHost.change_level()`

Вызовы с тремя аргументами работают как прежде. Если подкласс на GDScript переопределяет этот метод, добавьте в
переопределение необязательный четвёртый аргумент `held` и передайте его базовому методу, чтобы
`adapter_levels_to_network` мог закончить загрузку сетевого уровня до того, как хост его покажет:

```gdscript
func change_level(path: String, spawn_name := &"default", title := "", held := false) -> Error:
	return super(path, spawn_name, title, held)
```

## Новые API без аналога в 1.3.0

Все перечисленные ниже API только добавлены; существующим одиночным играм не обязательно внедрять перепрогоны или сеть.

| Область | Добавлено в 2.0.0 |
|---|---|
| Источник движения персонажа | `CharacterDrive`, `CharacterDriveState`, `NavigationMoverDrive`, `NavigationMoverDriveState`, `GroundCharacter.get_run_speed()` |
| Симуляция персонажа | `simulation_mode` (`AUTOMATIC` по умолчанию, `MANUAL`, `REPLICA`), `simulate()`, `show_state()`, `is_on_ground()` |
| Запросы опорной поверхности | `GroundSurface`, `GroundCharacter.get_ground_surface()`, `get_ground_normal()`, `get_ground_angle()` (работают на сетевых копиях) |
| Сведения о состоянии защиты от падения с обрывов | `LedgeGuard.constraining_changed`, `is_constraining()`, `reset()`; для перепрогонов — `notify_restored()`, `set_replaying()`, `notify_replayed()` (их вызывает `GroundCharacter`) |
| Команды и снимки персонажа | `command_given`, `apply_command()`, `get_commands()`, `CharacterState`, `create_state()`, `capture_state()`, `restore_state()`, `notify_replayed()`, `set_replaying()`, `is_replaying()` |
| Тиковые компоненты | `CharacterTickComponent`, `CharacterComponentState`, `add_tick_component()`, `remove_tick_component()` (используется в `CharacterHover`) |
| Сведения о состоянии контроллера и патрулей | `NavigationMover.get_distance_left()`, `command_given`, `COMMANDS`, `reset()`, `apply_command()`, `MoverState`, `capture_state()`, `restore_state()`, `notify_replayed()`; `PatrolController.state_changed`, `get_blocker()` |
| Ввод и метка щелчка | `PointClickMoveInput.hold_ended`, `is_holding()`, `HoldSteer`, `get_hold_steer()`, `hold_steer_changed`; `ClickMarker.show_at(point, normal = Vector3.UP)` |
| Смещение камеры | На существующих камерах смещение по умолчанию выключено. Включите `pan_enabled`. Если требуется зажимать кнопку мыши вместе с клавишей, включите `pan_require_button`. Отдельная кнопка смещения продолжит работать. Вызов `recenter()` вернёт камеру к цели. |
| Сведения о состоянии камеры | `OrbitCameraRig.rotating_changed`, `end_rotation()` (завершает вращение, когда окно открывается поверх продолжающейся игры, как в сетевой игре); `CameraArm.get_fade()` (и автоматический сброс прозрачности при смене `fade_target`) |
| Выносливость и монитор | `StaminaState`, `recovers_by_itself`, `advance()`, `capture_state()`, `restore_state()`, `notify_replayed()`; смена `character` на лету в `CharacterMonitor` и вывод уклона на сетевых копиях |
| Внешний вид | Свойство `CharacterAppearance.look` (`get_look()`/`set_look()`); `get_model()` возвращает `null` при пустом `slot` |
| Уровни и точки появления | `LevelSet`; `LevelHost.pause_game`, `portals_change_level`, `portal_travel_requested`; `LevelPortal.has_body()`, `is_traveller()`; `SpawnPoint.spacing`, `keep_out_of_areas`, `find(level, point_name)`, `find_free_place(body, ignored)`, `find_free_place_with_basis()`, `find_free_place_around()` |
| Точки интереса | `DiscoveryToast.own_world_only` |

`GroundCharacter` сохраняет согласованность сообщений защиты от падения с обрывов при восстановлении состояний и
перепрогонах: восстановленное состояние не приносит сигнала `constraining_changed`, `is_constraining()` возвращает
`false`, пока защита не сработает снова, а слушатели получают только изменение относительно того, что услышали
последним.

`DiscoveryToast.own_world_only` по умолчанию равно `true`, чтобы параллельные серверные миры хоста не вызывали баннеры
на клиенте; выключите его, если вьюпорт вашего HUD находится в другом `World3D`, чем узлы `PointOfInterest`.

Назначение `GroundCharacter.stamina` настраивает `Stamina.recovers_by_itself` автоматически (`true` в режиме
`AUTOMATIC`, `false` в режиме `MANUAL`, где `simulate()` вызывает `Stamina.advance()`). Не вызывайте оба пути
восстановления в одном тике.

Для анимаций, VFX, звука и UI, которые должны работать и на сетевых копиях (`REPLICA`), используйте
`GroundCharacter.is_on_ground()`, `get_ground_normal()` и `get_ground_angle()` вместо локальных методов
`CharacterBody3D` `is_on_floor()`/`get_floor_normal()`/`get_floor_angle()`.

Снимки используют типизированные объекты и `StreamPeerBuffer` (новое в 2.0.0); перед написанием собственных источников
движения или тиковых компонентов ознакомьтесь с разделом
[Внешнее управление и перепрогоны](systems/locomotion.md#внешнее-управление-и-перепрогоны).

## Проверка обновлённой игры

1. Повторно импортируйте обновлённые папки аддонов и убедитесь, что все классы и ресурсы загружаются без ошибок.
2. Запустите сцену персонажа без ошибок устаревшего свойства mover и предупреждений настройки на панелях **Scene**
   (Сцена) и **Debugger** (Отладчик); проверьте бег по щелчку ЛКМ, ведение удержанием ЛКМ, остановку, ускоренный бег,
   прыжок, лестницы и телепортацию.
3. Проверьте каждого NPC и каждую отдельно скопированную сцену персонажа, а не только главного героя.
4. Проверьте выравнивание, затухание по прибытии и отмену `ClickMarker`, а также фокус клавиатуры при открытии и
   закрытии окон.
5. Если используются скопированные интерфейс или уровни демо, проверьте пути `ActionPrompt`, ресурсы окружения и
   `WorldLighting`.
6. Если подкласс `LevelHost` переопределяет `change_level()`, проверьте, что он передаёт `held` базовому методу
   (шаг 6).
7. Запуск регрессионных headless-тестов демо описан в разделе [Тесты](testing.md).

---

*Страница соответствует Iso & Orbit 2.0.1.*
