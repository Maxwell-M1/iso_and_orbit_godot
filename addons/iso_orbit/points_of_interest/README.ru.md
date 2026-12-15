<!-- translation of addons/iso_orbit/points_of_interest/README.md @ 76d8aa649311 -->
# Точки интереса

[← Оглавление документации (репозиторий демо)](../../../docs/ru/index.md)

[English](README.md) · [Español](README.es.md) · [日本語](README.ja.md) · [Português (Brasil)](README.pt_BR.md) · **Русский** · [Türkçe](README.tr.md) · [简体中文](README.zh_CN.md)

> Это перевод [английского оригинала](README.md). При расхождениях верен оригинал.

Области открытия мест (`PointOfInterest`), объявляющие о первом посещении, и самоподключающийся баннер HUD
(`DiscoveryToast`), выводящий «Открыто место: …».

Часть Iso & Orbit. Проверено на Godot 4.7.2 и 4.8. Лицензия MIT (см. `LICENSE`).
Самостоятельный аддон — не требует других аддонов.

## Состав

| Файл | Класс | Назначение |
|---|---|---|
| `point_of_interest.gd` | `PointOfInterest` (`Area3D`) | Один раз испускает `discovered(title)`, когда входит тело из `player_group` (`player`); входит в группу `points_of_interest`; предоставляет `is_discovered()` и `mark_discovered()` (отмечает открытым без сигнала — для перезагрузок и сохранений) |
| `discovery_toast.gd`, `discovery_toast.tscn` | `DiscoveryToast` (`Label`) | Показывает «Открыто место: …» на `show_time` секунд при открытии, отслеживая динамически добавляемые места (`watch_added_places = true`) в пределах своего 3D-мира (`own_world_only = true`) |

## Настройка

1. Скопируйте эту папку в `res://addons/iso_orbit/points_of_interest/`.
2. Добавьте тело игрока в группу `player` (или измените `PointOfInterest.player_group` в **Inspector** (Инспектор)).
3. Для каждой достопримечательности добавьте `Area3D` с `point_of_interest.gd` и `CollisionShape3D`, задайте `title` и
   включите слой физики игрока в `collision_mask`.
4. Инстанцируйте `discovery_toast.tscn` в HUD. Узел сам подключается ко всем узлам `points_of_interest` при запуске и
   при загрузке уровней (`watch_added_places = true`) без ручной привязки. Флаг `own_world_only = true` не даёт
   параллельным серверным мирам срабатывать; выключайте его (`false`) только если ваш HUD рендерится в другом `World3D`,
   чем его места.

Состояние открытия хранится на каждом экземпляре `PointOfInterest`: освобождение и повторная загрузка уровня сбрасывают
его, если ваша игра не сохраняет список открытых ID (как делает `gdscript/main.gd` по уровням) и не вызывает
`mark_discovered()` при загрузке. Текст баннера и названия мест переводятся автоматически через `TranslationServer`, а
оформление задаётся вариацией темы `DiscoveryToast`.

## Пример и проверки

Вызывайте `place.mark_discovered()` после инстанцирования уровня, чтобы тихо восстановить сохранённые открытия;
подписывайтесь на `place.discovered`, чтобы сохранять новые открытия (например, по пути сцены уровня и пути узла).

В репозитории демо запустите `tests/run_checks.gd -- world_checks level_checks localization` (команда в
`docs/ru/testing.md`): проверяются обнаружение, изоляция миров, локализация и сохранение между сменами уровней.

Для обнаружения нужны и группа тела, и подходящая маска физики. Сохранение открытий и правила открытия для каждого
игрока в сетевой игре — задача вашей игры.

## Документация

В репозитории демо: `docs/ru/systems/world-and-navigation.md`, `docs/ru/systems/ui.md` и `docs/ru/systems/levels.md`.

---

*Страница соответствует Iso & Orbit 2.0.0.*
