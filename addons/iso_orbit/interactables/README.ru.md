<!-- translation of addons/iso_orbit/interactables/README.md @ 55f4da49ac6f -->
# Интерактивные объекты

[← Оглавление документации (репозиторий демо)](../../../docs/ru/index.md)

[English](README.md) · [Español](README.es.md) · [日本語](README.ja.md) · [Português (Brasil)](README.pt_BR.md) · **Русский** · [Türkçe](README.tr.md) · [简体中文](README.zh_CN.md)

> Это перевод [английского оригинала](README.md). При расхождениях верен оригинал.

Трёхмерные объекты мира с наведением, сменой курсора, неразрушающей подсветкой и единой проверкой досягаемости:
добавьте `Interactable` дочерним узлом к любому предмету, порталу или персонажу, направьте `InteractablePointer` на
камеру и позвольте игре или серверу решать, как именно выполняется взаимодействие.

Часть Iso & Orbit для Godot 4.7. Лицензия MIT (см. `LICENSE`).

## Состав

| Файл | Класс | Назначение |
|---|---|---|
| `interactable.gd` | `Interactable` (`Area3D`) | Объём наведения и щелчка на собственном слое физики, единые `can_interact()` и `get_refusal_reason()`, выбор ближайшей цели по приоритету `pick_nearby()`, `approach_point` / запасной подбор ближайшей точки навмеша, необязательные сигналы `track_proximity` (`actor_entered_range`, `actor_exited_range`) и неразрушающая подсветка через `material_overlay` |
| `interactable_pointer.gd` | `InteractablePointer` (`Node`) | Ограниченные частотой кадров лучи от камеры при движении мыши, камеры или целей, разрешение перекрытий по `priority`, необязательное перекрытие твёрдыми стенами (`occluder_mask`), подавление над UI и при скрытом курсоре, а также автоматический возврат формы курсора |
| `interactable_debug_view.gd` | `InteractableDebugView` (`Node3D`) | Необязательное отладочное наложение с трёхмерным каркасом, точкой подхода и панелью состояния, когда `visible` равно `true` |

Самостоятельный аддон — не требует других аддонов. Чтобы `NavigationMover` сам подводил персонажа к объекту
`Interactable` по щелчку издалека, добавьте `addons/iso_orbit/click_to_move/` и
`addons/iso_orbit/adapter_click_to_move_to_interactables/` (`ClickToInteract`).

## Настройка

1. Скопируйте эту папку в `res://addons/iso_orbit/interactables/`.
2. Выделите слой физики для кликабельных объектов в **Project → Project Settings → Layer Names → 3D Physics** (Проект →
   Настройки проекта → Имена слоя → Физика 3D; по умолчанию слой 5, бит маски `16`).
3. Добавьте узел `Interactable` дочерним к любому интерактивному 3D-объекту и вложите в него один или несколько узлов
   `CollisionShape3D`, плотно охватывающих область наведения:

   ```
   Lever              StaticBody3D
   ├── Mechanism      Node3D (визуальные меши)
   ├── SolidCollision CollisionShape3D (слой 1)
   └── Interactable   Area3D (interactable.gd, слой 5, маска 0)
       └── ClickShape CollisionShape3D
   ```

   Настройте в **Inspector** (Инспектор) свойства `prompt_text`, `cursor_shape`, `priority`, `user_group`,
   `interaction_range` (всегда отсчитывается от самого объекта) или `proximity_area` (собственный триггер `Area3D`,
   например площадка портала или односторонний коврик), необязательный `approach_point` (`Marker3D` внутри досягаемости,
   куда ведёт щелчок ЛКМ), а также `highlight_target` / `highlight_material`. Включите `track_proximity`, если стоящие
   рядом персонажи должны также получать подсказку действия с клавиатуры (`actor_entered_range` / `actor_exited_range`).
4. Добавьте узел `InteractablePointer` в игровую сцену (например, под корнем игрока), назначьте `camera` и
   `default_highlight_material` в **Inspector** (Инспектор) и задайте `suppress_check`, если нужно приостанавливать
   наведение при вращении камеры, удержании ЛКМ для бега или смене уровня.
5. Подключите `Interactable.interacted(actor)` к действию вашего объекта. В сетевой игре с авторитетным сервером не
   вызывайте `interact()` локально на сетевых копиях: отправьте серверу путь объекта относительно уровня, и пусть сервер
   вызовет `interactable.interact(server_character)` с той же проверкой `can_interact()`.

## Подсветка и собственные курсоры

- Подсветка назначает `Material` свойству `GeometryInstance3D.material_overlay` на узлах `MeshInstance3D` под
  `highlight_target` (или родительским `Node3D`), пропуская `Label3D`, `Sprite3D` и частицы. Меши собираются заново при
  каждом включении, поэтому динамически создаваемые и сменяемые модели работают без дополнительной привязки. Именованные
  источники подсветки (`set_hovered()` и `set_highlight_source()`) независимы, поэтому наведение курсора и подсказка для
  клавиши не сбивают друг друга; прежнее наложение меша восстанавливается только когда все источники освободили его и на
  меше всё ещё стоит материал подсветки `Interactable`.
- `InteractablePointer` меняет курсор через `Input.set_default_cursor_shape()` и не трогает `Input.mouse_mode`. Игры со
  своими текстурами курсоров могут зарегистрировать масштабированные под DPI текстуры в слотах `Input.CursorShape` при
  старте с помощью `Input.set_custom_mouse_cursor()`.

## Проверки и границы применимости

В репозитории демо запустите `tests/run_checks.gd -- interactables` (команда в `docs/ru/testing.md`).

`Interactable` не читает ввод и сам не меняет состояние игры. Подсветка — чисто локальный визуальный отклик и не
реплицируется по сети.

---

*Страница соответствует Iso & Orbit 2.0.0.*
