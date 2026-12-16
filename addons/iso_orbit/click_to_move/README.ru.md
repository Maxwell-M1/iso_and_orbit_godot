<!-- translation of addons/iso_orbit/click_to_move/README.md @ 25ab93bf29e4 -->
# Перемещение по щелчку

[← Оглавление документации (репозиторий демо)](../../../docs/ru/index.md)

[English](README.md) · [Español](README.es.md) · [日本語](README.ja.md) · [Português (Brasil)](README.pt_BR.md) · **Русский** · [Türkçe](README.tr.md) · [简体中文](README.zh_CN.md)

> Это перевод [английского оригинала](README.md). При расхождениях верен оригинал.

Перемещение по щелчку для изометрических игр и игр с видом сверху: щёлкните ЛКМ по земле, чтобы пройти по
навигационному пути и остановиться в его достижимом конце без проскакивания; зажмите ЛКМ, чтобы бежать за курсором.
Обеспечивает постоянные разгон и торможение, ограниченную скорость поворота, мгновенный разворот с места, движение
ПКМ + WASD относительно камеры и осмотр с помощью ПКМ во время удержания ЛКМ без потери курса.

Часть Iso & Orbit. Проверено на Godot 4.7.2 и 4.8. Лицензия MIT (см. `LICENSE`).

## Состав

| Файл | Класс | Назначение |
|---|---|---|
| `locomotion_settings.gd` | `LocomotionSettings` (`Resource`) | Базовая скорость, разгон, торможение, скорость поворота, множители ускоренного бега (спринта) и движения назад |
| `ground_motion.gd` | `GroundMotion` (`RefCounted`) | Кинематика без узлов: желаемое направление и оставшееся расстояние → горизонтальная скорость |
| `navigation_mover.gd` | `NavigationMover` (`Node`) | `move_to()`, `steer()`, `stop()`, `halt()`, `face()`, `get_distance_left()`; возвращает скорость, не перемещая тело. Испускает `command_given` и поддерживает `apply_command()`, `capture_state()` и `restore_state()` для перепрогонов и сети |
| `mover_state.gd` | `MoverState` (`RefCounted`) | Изменяемый за тик снимок контроллера перемещения вместе с путём; двоичная сериализация с путём или без него |
| `point_click_move_input.gd` | `PointClickMoveInput` (`Node`) | ЛКМ, ПКМ и ПКМ + WASD → команды контроллеру; испускает `hold_started`, `hold_ended` (за каждым `hold_started` следует свой `hold_ended`), `hold_steer_changed`, `destination_picked`, `run_requested`; предоставляет `is_holding()`, `get_hold_steer()` (что ведёт удержание: курсор, камера или осмотр) и `cancel()`; `click_filter` позволяет другому узлу первым забрать нажатие ЛКМ |
| `click_marker.gd`, `click_marker.tscn` | `ClickMarker` (`Node3D`) | Кольцо на земле в точке назначения (`show_at(point, normal = Vector3.UP)` поддерживает выравнивание по уклону) |
| `navigation_path_view.gd` | `NavigationPathView` (`Node3D`) | Необязательная отладочная линия оставшегося навигационного пути |
| `patrol_controller.gd` | `PatrolController` (`Node`) | Водит персонажа по маршруту `Path3D` уровня с `waypoint_wait`, `cycle_wait` и обнаружением помехи впереди (`state_changed`, `get_blocker()`, `blocked_long_enough`) |

Самостоятельный аддон — не требует других аддонов. Для готового тела с гравитацией, прыжками, лестницами, ускоренным
бегом и защитой от обрывов добавьте `addons/iso_orbit/ground_character/` и
`addons/iso_orbit/adapter_click_to_move_to_ground_character/` (`NavigationMoverDrive`).

## Настройка

1. Скопируйте эту папку в `res://addons/iso_orbit/click_to_move/`.
2. Запеките `NavigationMesh` для уровня: выберите `NavigationRegion3D` на панели **Scene** (Сцена), согласуйте
   **Agents → Radius** и **Max Climb** с персонажем и нажмите **Bake NavigationMesh** (Запечь NavigationMesh) на панели
   инструментов 3D-окна. Без сетки или при пустом пути контроллер бежит напрямую; неполный путь завершается в ближайшей
   достижимой точке. Телу по-прежнему нужны собственный физический коллайдер и пол.
3. Добавьте `NavigationMover` прямым потомком тела персонажа. Вызывайте `compute_velocity(delta)` один раз за физический
   тик перед `move_and_slide()`:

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

   Назначьте ресурс `LocomotionSettings` в `NavigationMover.settings` (или оставьте пустым для значений скрипта по
   умолчанию). Нажмите **Make Unique** (Сделать уникальным) в **Inspector** (Инспектор), если каждому персонажу нужна
   независимая настройка; правка полей влияет на всех персонажей с этим ресурсом, а замена `mover.settings` сразу
   действует на одного персонажа.
4. Для управления игроком добавьте `Node` с `point_click_move_input.gd` в любом месте сцены и назначьте `mover` и
   `camera` в **Inspector** (Инспектор). В **Project → Project Settings → Input Map** (Проект → Настройки проекта →
   Список действий) добавьте `move_to_cursor` (ЛКМ), `camera_rotate` (ПКМ) и `move_forward`, `move_back`, `move_left`,
   `move_right` (WASD, физические клавиши); отсутствующие действия выводят одну ошибку при старте и остаются
   неактивными. Лучи ЛКМ используют `ground_mask` (по умолчанию слой 1) — исключайте из этой маски персонажей и
   невидимые границы. С `addons/iso_orbit/orbit_camera/` подключите `run_requested` к `OrbitCameraRig.end_follow_wait()`
   (не подключайте `hold_pending_changed` к `set_follow_paused()`). Опция `look_around_while_held` предполагает, что
   `camera_steer_action` совпадает с `OrbitCameraRig.rotate_action` (`camera_rotate`).
5. Для ИИ управляйте `NavigationMover` напрямую через `move_to(point)`, `steer(direction)` и `stop()`, подписываясь на
   `arrived` и запрашивая `get_distance_left()`.
6. Для патрулей добавьте `Node` с `patrol_controller.gd` под телом рядом с `NavigationMover`, нарисуйте `Path3D` на
   уровне по проходимому пространству и назначьте его в `route`. Подключайтесь к `state_changed(state, previous)` и
   `blocked_long_enough(blocker)` или опрашивайте `get_blocker()`. Для обнаружения мешающих персонажей включите их слой
   физики в `collision_mask` патрульного тела.

Руководство по переносу собранного героя — в `docs/ru/integration.md`; подробности режимов ввода и работы с курсором — в
`docs/ru/systems/input.md`.

## Проверки и границы применимости

В репозитории демо запустите `tests/run_checks.gd -- movement input patrol drive` (команда в `docs/ru/testing.md`). Эти
наборы проверяют прибытие по пути, `get_distance_left()`, разгон, порядок нажатий ЛКМ/ПКМ, `hold_ended`/`is_holding()`,
`get_hold_steer()`/`hold_steer_changed` для каждого вида удержания, выровненный по уклону `ClickMarker`, движение
относительно камеры, состояния и помехи патруля, отложенный старт патруля, перестроение пути отсоединённого контроллера
и `NavigationMoverDrive`.

`NavigationMover` вычисляет только горизонтальную скорость — коллизии и гравитация остаются задачей тела. Карту
навигации он берёт из мира своего родительского тела. `ground_mask` (слои физических лучей) и `navigation_layers`
(проходимые области навигации) — независимые маски. На частичном пути `arrived` означает, что закончилась достижимая
часть пути, а не что персонаж дошёл до запрошенной точки.

## Документация

В репозитории демо: `docs/ru/integration.md`, `docs/ru/systems/locomotion.md` и `docs/ru/systems/input.md`.

---

*Страница соответствует Iso & Orbit 2.0.1.*
