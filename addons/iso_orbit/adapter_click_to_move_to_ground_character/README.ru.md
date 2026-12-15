<!-- translation of addons/iso_orbit/adapter_click_to_move_to_ground_character/README.md @ 1d2894ac7b77 -->
# Перемещение по щелчку → Наземный персонаж

[← Оглавление документации (репозиторий демо)](../../../docs/ru/index.md)

> Это перевод [английского оригинала](README.md). При расхождениях верен оригинал.

Адаптер, соединяющий `NavigationMover` (`addons/iso_orbit/click_to_move/`) с `GroundCharacter`
(`addons/iso_orbit/ground_character/`). Ни один из аддонов не зависит от другого: `GroundCharacter` каждый физический
тик опрашивает свой источник движения `CharacterDrive` (`GroundCharacter.drive`), а `NavigationMoverDrive` реализует
этот интерфейс поверх `NavigationMover`. Скопируйте этот адаптер, если персонажи движутся по щелчку, по WASD
относительно камеры или по навигации ИИ; не берите его, если управляете `GroundCharacter` собственным `CharacterDrive`.

Часть Iso & Orbit. Проверено на Godot 4.7.2 и 4.8. Лицензия MIT (см. `LICENSE`).

## Состав

| Файл | Класс | Назначение |
|---|---|---|
| `navigation_mover_drive.gd` | `NavigationMoverDrive` (`Node`) | Мост от `NavigationMover` к `GroundCharacter`: вычисляет горизонтальную скорость и направление взгляда каждый физический тик, передаёт команды персонажу, применяет множители ускоренного бега (спринта), отдаёт эталонные скорости для смешивания анимаций и сохраняет/восстанавливает состояние для перепрогонов |
| `navigation_mover_drive_state.gd` | `NavigationMoverDriveState` (`RefCounted`) | Типизированный снимок источника движения, оборачивающий `MoverState`; полное состояние содержит навигационный путь, снимок предсказания клиента-владельца опускает путь, а удалённым сетевым копиям он вообще не нужен |

Требует `addons/iso_orbit/click_to_move/` и `addons/iso_orbit/ground_character/`.

## Настройка

1. Скопируйте эту папку вместе с `click_to_move` и `ground_character` в `res://addons/iso_orbit/`.
2. На панели **Scene** (Сцена) под телом `GroundCharacter` (рядом с его `NavigationMover`) добавьте `Node` со скриптом
   `navigation_mover_drive.gd`. В **Inspector** (Инспектор) назначьте свойству `mover` источника движения узел
   `NavigationMover`, а свойству `drive` персонажа — этот узел источника движения:

   ```
   Player           CharacterBody3D с ground_character.gd; drive = Drive
   ├── NavigationMover
   └── Drive        navigation_mover_drive.gd; mover = NavigationMover
   ```

3. Подавайте команды в `NavigationMover` как обычно: `PointClickMoveInput`, `PatrolController` или собственный ИИ
   вызывают `move_to()`, `steer()` и `stop()`. `GroundCharacter` следует скорости контроллера, переходит на ускоренный
   бег при `sprint_requested`, равном `true`, и поворачивает модель в сторону взгляда контроллера.

Если `mover` не назначен или не делит с источником движения общего родителя `GroundCharacter`, `NavigationMoverDrive`
показывает предупреждение настройки на панели **Scene** (Сцена). Сцены, сохранённые до Iso & Orbit 2.0 и всё ещё
ссылающиеся на удалённое свойство `GroundCharacter.mover`, выводят разовое сообщение о миграции при загрузке и ту же
подсказку в виде предупреждения настройки.

## Проверки и границы применимости

В репозитории демо запустите `tests/run_checks.gd -- drive replay` командой из `docs/ru/testing.md`. Эти наборы
проверяют передачу команд, множители скорости и ускоренного бега, типизированное сохранение и восстановление состояния,
а также детерминированный перепрогон с `GroundCharacter`.

И `NavigationMover`, и `NavigationMoverDrive` должны быть прямыми потомками одного `GroundCharacter`. Адаптер отвечает
только за горизонтальную скорость и взгляд; гравитация, прыжки, лестницы, защита у краёв и столкновения тела остаются
задачей `GroundCharacter`. При обновлении персонажей до версии 2.0 сохраняйте прежние настройки и ссылки
`NavigationMover` — полный порядок обновления сцен и кода см. в `docs/ru/migration-2.0.md`.

## Документация

В репозитории демо: `docs/ru/systems/locomotion.md` и `docs/ru/integration.md`.

---

*Страница соответствует Iso & Orbit 2.0.0.*
