<!-- translation of addons/iso_orbit/adapter_click_to_move_to_interactables/README.md @ 051ebc49bb76 -->
# Перемещение по щелчку → Интерактивные объекты

[← Оглавление документации (репозиторий демо)](../../../docs/ru/index.md)

> Это перевод [английского оригинала](README.md). При расхождениях верен оригинал.

Адаптер, связывающий `PointClickMoveInput` и `NavigationMover` (`addons/iso_orbit/click_to_move/`) с
`InteractablePointer` и `Interactable` (`addons/iso_orbit/interactables/`). Ни один из самостоятельных аддонов не
зависит от другого: `ClickToInteract` устанавливает лёгкий фильтр `PointClickMoveInput.click_filter`, подводит
персонажа к точке подхода выбранного `Interactable`, перенацеливает путь для движущихся объектов и передаёт активацию
по прибытии.

Часть Iso & Orbit. Проверено на Godot 4.7.2 и 4.8. Лицензия MIT (см. `LICENSE`).

## Состав

| Файл | Класс | Назначение |
|---|---|---|
| `click_to_interact.gd` | `ClickToInteract` (`Node`) | Перехватывает нажатия ЛКМ по интерактивным объектам, не ставя маркер на землю и не запуская удержание для бега; активирует сразу, если персонаж уже в зоне досягаемости (или уже в заданной `approach_point`), проверяет достижимость по навигации перед стартом, отслеживает движущиеся цели, отменяется при конкурирующем движении или потере цели и вызывает `interact_action` либо `Interactable.interact()` по прибытии |

Требует `addons/iso_orbit/click_to_move/` и `addons/iso_orbit/interactables/`.

## Настройка

1. Скопируйте эту папку вместе с `click_to_move` и `interactables` в `res://addons/iso_orbit/`.
2. Добавьте в сцену игрока узлы `InteractablePointer` и `ClickToInteract`, затем назначьте `pointer`, `move_input` и
   `mover` в **Inspector** (Инспектор):

   ```
   Hero
   ├── Character            (содержит NavigationMover)
   ├── PlayerInput          PointClickMoveInput
   ├── InteractablePointer  InteractablePointer (camera = Camera3D)
   └── ClickToInteract      ClickToInteract (pointer, move_input, mover)
   ```

3. При необходимости подключите `approach_started` к `OrbitCameraRig.end_follow_wait()` и `ClickMarker.fade_out()`.
4. В одиночной игре оставьте `interact_action` пустым, чтобы по прибытии напрямую вызывался
   `Interactable.interact(actor)`. В сетевой игре назначьте `interact_action`, чтобы активации передавались политике
   команд сервера, а не меняли сетевые копии локально.
5. Если у `move_input` уже есть собственный `click_filter` игры, `ClickToInteract` оставляет его и выдаёт
   предупреждение: тогда щелчок по интерактивному объекту просто ведёт персонажа к нему, как щелчок по земле.

Адаптер подключается к своим узлам при каждом входе в дерево сцены и отпускает их при выходе из него, поэтому игра
может перенести его к другому родителю. Для панели отладки `get_debug_facts()` сообщает, к какому объекту идёт
персонаж.

## Проверки и границы применимости

В репозитории демо запустите `tests/run_checks.gd -- interactables` и `tests/run_checks.gd -- net_demo_objects`
(команда в `docs/ru/testing.md`).

`ClickToInteract` сам не выполняет игровых действий и отдаёт обычные команды `NavigationMover.move_to()` / `stop()` /
`face()`, поэтому предсказание на клиенте и репликация на сервере продолжают работать без отдельного сетевого кода
передвижения.

---

*Страница соответствует Iso & Orbit 2.0.1.*
