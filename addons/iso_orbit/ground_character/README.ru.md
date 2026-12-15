<!-- translation of addons/iso_orbit/ground_character/README.md @ f04163af6cd9 -->
# Наземный персонаж

[← Оглавление документации (репозиторий демо)](../../../docs/ru/index.md)

[English](README.md) · [Español](README.es.md) · [日本語](README.ja.md) · [Português (Brasil)](README.pt_BR.md) · **Русский** · [Türkçe](README.tr.md) · [简体中文](README.zh_CN.md)

> Это перевод [английского оригинала](README.md). При расхождениях верен оригинал.

Готовое 3D-тело персонажа (`GroundCharacter`) с гравитацией, не зависящими от частоты тиков прыжками (запас времени
после схода с уступа — coyote time — и буфер прыжка), настраиваемой гравитацией и предельной скоростью падения,
ускоренным бегом (спринтом) с выносливостью, подъёмом и спуском по лестницам и необязательной защитой от падения с
обрывов. Горизонтальное движение поступает из подключаемого источника движения `CharacterDrive` (используйте
`adapter_click_to_move_to_ground_character` для `NavigationMover` или напишите собственный источник). Предоставляет
сигналы и запросы для анимаций, VFX, звука и UI — включая запросы опорной поверхности, нормали и уклона,
`CharacterSounds`, `CharacterMonitor`, `HandSway`, `CharacterHover` и `CharacterAppearance`.

Часть Iso & Orbit. Проверено на Godot 4.7.2 и 4.8. Лицензия MIT (см. `LICENSE`).

## Состав

| Файл | Класс | Назначение |
|---|---|---|
| `ground_character.gd` | `GroundCharacter` (`CharacterBody3D`) | Гравитация, прыжок, ускоренный бег, лестницы, `move_and_slide()`, поворот модели, сигналы и запросы состояния и анимаций (`get_ground_surface()`, `get_ground_normal()`, `get_ground_angle()`), `teleport()`, внешние тики (`simulation_mode`, `simulate()`), команды, снимки и воспроизведение `REPLICA` (`show_state()`) |
| `ground_surface.gd` | `GroundSurface` (`RefCounted`) | Попадание в проходимую опору (`position`, `height`, `normal`, `collider`, `get_slope_angle()`) |
| `character_drive.gd` | `CharacterDrive` (`Node`, абстрактный) | Источник горизонтальной скорости, взгляда, эталонных скоростей бега/ускоренного бега, команд и состояния перепрогона на каждом тике |
| `character_state.gd` | `CharacterState` (`RefCounted`) | Полный снимок тика, сериализуемый в срезах `FULL`, `OWNER` и `VISIBLE` |
| `character_drive_state.gd` | `CharacterDriveState` (`RefCounted`, абстрактный) | Базовый класс состояния источника движения |
| `character_tick_component.gd`, `character_component_state.gd` | `CharacterTickComponent`, `CharacterComponentState` (`RefCounted`, абстрактный) | Синхронизированное с тиками состояние компонента внутри `CharacterState` (используется в `CharacterHover`) |
| `stamina_state.gd` | `StaminaState` (`RefCounted`) | Сериализуемый снимок `Stamina` |
| `fall_settings.gd` | `FallSettings` (`Resource`) | Множитель гравитации вниз, максимальная скорость падения и время торможения |
| `ledge_guard.gd` | `LedgeGuard` (`Node`) | Останавливает или ведёт горизонтальное движение вдоль краёв обрыва; предоставляет `constraining_changed`, `is_constraining()` и `reset()`. После `GroundCharacter.restore_state()` сигнал не приходит, а `is_constraining()` возвращает `false`, пока защита не сработает снова; перепрогнанные тики сообщают только об изменении относительно того, что слушатели услышали последним (`notify_restored()`, `set_replaying()`, `notify_replayed()`, их вызывает `GroundCharacter`) |
| `stamina.gd` | `Stamina` (`Node`) | Независимый запас выносливости для ускоренного бега |
| `character_action_input.gd` | `CharacterActionInput` (`Node`) | Преобразует действия **Input Map** (Список действий) Shift и Space (Пробел) в `sprint_requested` и `jump()` |
| `character_sounds.gd` | `CharacterSounds` (`Node3D`) | Пространственный 3D-звук по сигналам персонажа |
| `hand_sway.gd` | `HandSway` (`Node`) | Размах в такт шагам и пружинная инерция для предметов в руках |
| `character_hover.gd` | `CharacterHover` (`Node3D`) | Визуальное парение над землёй, плавное скольжение по лестницам, покачивание, наклон, подавление шагов и необязательное переопределение падения |
| `damped_spring.gd` | `DampedSpring` (`RefCounted`) | Скалярная демпфированная пружина с дроблением шага |
| `character_monitor.gd` | `CharacterMonitor` (`Label`) | Живая текстовая панель запросов состояния и истории событий; если `character` не задан, следит за родительским персонажем. `character` можно менять во время игры, сетевые копии поддерживаются |
| `character_appearance.gd` | `CharacterAppearance` (`Node`) | Переключатель моделей во время игры |
| `stamina_bar.gd`, `stamina_bar.tscn` | `StaminaBar` (`ProgressBar`) | Полоса выносливости в HUD, управляемая сигналами `Stamina` |

Самостоятельный аддон — не требует других аддонов: назначьте в `GroundCharacter.drive` любой узел, реализующий
`CharacterDrive`. Для навигационного перемещения по щелчку подключите `addons/iso_orbit/click_to_move/` и
`addons/iso_orbit/adapter_click_to_move_to_ground_character/` (`NavigationMoverDrive`); см.
[инструкцию по перемещению по щелчку](../../../docs/ru/integration.md#перемещение-по-щелчку-с-готовым-телом).

## Настройка

1. Скопируйте эту папку в `res://addons/iso_orbit/ground_character/` (плюс `click_to_move/` и
   `adapter_click_to_move_to_ground_character/` при использовании навигационного движения).
2. Соберите иерархию персонажа:

   ```
   Player               CharacterBody3D со скриптом ground_character.gd
   ├── CollisionShape3D
   ├── Visual           Node3D с моделью, смотрящей вдоль −Z
   ├── NavigationMover  из click_to_move
   ├── Drive            NavigationMoverDrive из adapter_click_to_move_to_ground_character
   ├── LedgeGuard       необязательно
   └── Stamina          необязательно
   ```

   В **Inspector** (Инспектор) назначьте `Drive.mover` на `NavigationMover`, а на `Player` — `drive`, `visual`,
   `ledge_guard` и `stamina`. В демо включён `floor_constant_speed` (персонаж сохраняет скорость на пандусах), а
   персонажи находятся на слое физики 2 со столкновениями по слоям 1, 2 и 4 (уровень, другие персонажи, невидимые
   стены). `get_ground_height()`, а также `LedgeGuard` при `floor_mask`, равном значению по умолчанию `0`, ищут опору
   по маске столкновений тела, поэтому другие персонажи считаются проходимой опорой; чтобы исключить их, задайте
   `LedgeGuard.floor_mask` равным слоям 1 и 4. Поверхность круче `floor_max_angle` тела защита никогда не считает
   опорой. Согласуйте **Agents → Max Climb** в `NavigationMesh` с `max_step_height` (0,3 м) и проверьте запечённый
   маршрут на настоящем коллайдере, держите `LedgeGuard.max_drop >= max_step_height` и
   `floor_snap_length < max_step_height`, если нужны события `stair_taken` на спуске. Тело может стоять в уровне
   повёрнутым: персонаж поворачивает только `Visual` относительно тела, в начале смотрит вдоль −Z тела, а
   `teleport(position, facing)` поворачивает его позже.
3. Для ускоренного бега и прыжка с клавиатуры добавьте `Node` с `character_action_input.gd`, назначьте `character` и
   добавьте действия `sprint` (Shift) и `jump` (Space) в **Project → Project Settings → Input Map** (Проект → Настройки
   проекта → Список действий; отсутствующие действия выводят одну ошибку при старте и остаются неактивными).
4. Необязательные помощники: `CharacterSounds` с дочерними `AudioStreamPlayer3D`, `HandSway` со ссылками на `character`
   и узел руки, `CharacterAppearance` со `slot` и `models`, а также `CharacterMonitor` внутри `CanvasLayer`.
5. Для визуального парения вставьте `Node3D` с `character_hover.gd` между `Visual` и `Model` (`Visual/Hover/Model`) и
   укажите `Hover` в `CharacterAppearance.slot`. Парение двигает только визуальную модель, по умолчанию подавляет шаги и
   при желании применяет более мягкие `FallSettings`.
6. При желании назначьте ресурс `FallSettings` в `GroundCharacter.fall` для настройки базовых гравитации и скорости
   падения.

Ошибки настройки выводят предупреждения при старте (а отсутствующий `drive` показывает предупреждение на панели
**Scene** (Сцена)). В `gdscript/player/player.tscn` демо есть капсула высотой 1,8 м, включённый `floor_constant_speed`,
защита от падения с обрывов, выносливость и парение, которое в начале выключено и использует более медленное падение
`FallSettings`; `settings_applier.gd` демо при старте и при каждом изменении применяет сохранённые настройки поверх
части этих значений. Перенос собранного героя описан в `docs/ru/integration.md`, а замена моделей — в
`docs/ru/systems/characters.md`.

ИИ может управлять тем же телом напрямую через `NavigationMover.move_to()`, `GroundCharacter.jump()` и
`sprint_requested`.

Для перепрогонов и сетевой игры задайте `simulation_mode = SimulationMode.MANUAL` и продвигайте тики через
`simulate(delta)`; используйте `create_state()`, `capture_state()`, `restore_state()`, `command_given` и
`apply_command()` для детерминированных откатов (включая безопасное для перепрогонов состояние `LedgeGuard`).
Восстановленное состояние возвращает и относительный порядок, в котором были заданы действующие переопределения
падения (`set_fall_override()`), поэтому переопределения равного приоритета сохраняют свой порядок; этот порядок
попадает только в байты `FULL`, коррекция от владельца сохраняет собственный порядок принимающего узла сети, а снимок
не удерживает источник переопределения в живых и не возвращает освобождённый или удалённый источник. Для сетевых копий
задайте `simulation_mode = SimulationMode.REPLICA` и вызывайте `show_state()`: копии сообщают о шагах, прыжках и
приземлениях так же, как симулируемый персонаж, а визуальные и звуковые компоненты опрашивают `is_on_ground()`,
`get_ground_normal()` и `get_ground_angle()`, поэтому ведут себя на сетевых копиях точно так же.

Команда задаёт намерение персонажа (прыжок при первой возможности, точку назначения, направление, взгляд, остановку),
поэтому команда, отданная дважды за один тик, ведёт персонажа так же, как отданная один раз. На это опирается узел сети,
исправляющий персонажа своего игрока: он восстанавливает более раннее состояние, перепрогоняет тики с того момента и
поверх снова отдаёт команды текущего тика. Собственные источники движения и собственные реализации
`CharacterTickComponent` обязаны соблюдать два инварианта: каждое изменяемое за тик поле хранится в состоянии, а
повторное применение той же команды в одном тике идемпотентно.

В `GodotPhysics3D` гравитация тела равна нулю до его первого шага физики после входа в пространство; Jolt Physics знает
её сразу. Тело, которое продвигают извне до этого шага, например персонаж игрока, которого узел сети начинает
предсказывать в том же кадре, когда тот входит в дерево, до этого момента использует гравитацию самого пространства —
ту же, что дал бы Jolt Physics; гравитация областей действует с его первого шага. Это обход ограничения
Godot 4.7.2, и его перепроверяют при каждом обновлении движка.

## Пример и проверки

Когда `Player`, `NavigationMover` и `NavigationMoverDrive` связаны:

```gdscript
mover.move_to(Vector3(0, 0, -8))
character.sprint_requested = true
character.jump()
```

В репозитории демо запустите `tests/run_checks.gd -- movement character_actions character_state replay drive` (команда в
`docs/ru/testing.md`). Эти наборы проверяют передвижение, прыжок и выносливость, опорные поверхности и нормали, сигналы
и перепрогоны `LedgeGuard`, смену цели `CharacterMonitor` во время игры, лестницы, телепортации, `CharacterDrive`,
детерминированные перепрогоны, команды, отданные дважды, и тело, только что появившееся в мире и сразу выполняющее
свой первый тик, — как на Jolt Physics, так и на `GodotPhysics3D`.

`GroundCharacter` требует `up_direction = Vector3.UP` и назначенного `drive` до входа в дерево. Навигация и ввод —
отдельные пакеты; звуки и сцены моделей принадлежат игре. Узлы сети, обменивающиеся снимками `CharacterState`, должны
регистрировать тиковые компоненты в одном и том же порядке.

## Документация

В репозитории демо: `docs/ru/integration.md`, `docs/ru/systems/locomotion.md`, `docs/ru/systems/input.md`
(`CharacterActionInput`), `docs/ru/systems/audio.md`, `docs/ru/systems/characters.md` и `docs/ru/systems/levels.md`.

---

*Страница соответствует Iso & Orbit 2.0.0.*
