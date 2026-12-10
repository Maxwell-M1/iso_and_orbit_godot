<!-- translation of addons/iso_orbit/cursors/README.md @ e48178ae07dc -->
# Курсоры

[← Оглавление документации (репозиторий демо)](../../../docs/ru/index.md)

[English](README.md) · [Español](README.es.md) · [日本語](README.ja.md) · [Português (Brasil)](README.pt_BR.md) · **Русский** · [Türkçe](README.tr.md) · [简体中文](README.zh_CN.md)

> Это перевод [английского оригинала](README.md). При расхождениях верен оригинал.

Статичные и анимированные аппаратные курсоры мыши с учётом DPI, привязанные к встроенным слотам `Input.CursorShape`
Godot: собирайте переиспользуемые ресурсы `CursorStyle` в **Inspector** (Инспектор), сопоставляйте формы в
`CursorController` и переключайте курсоры из любого игрового узла или элемента интерфейса через штатные
`Input.set_default_cursor_shape()` и `Control.mouse_default_cursor_shape`.

Часть Iso & Orbit для Godot 4.7. Лицензия MIT (см. `LICENSE`).

## Состав

| Файл | Класс | Назначение |
|---|---|---|
| `cursor_style.gd` | `CursorStyle` (`Resource`) | Описание статичного (1 кадр) или анимированного (несколько кадров) курсора: `frames`, `fps`, `hotspot`, `base_size`, `loop`, вырезка областей `AtlasTexture`, декодирование WebP без потерь и предмасштабирование в пределах 16–256 пикс. |
| `cursor_binding.gd` | `CursorBinding` (`Resource`) | Типизированная привязка `Input.CursorShape` к `CursorStyle` для настройки в **Inspector** (Инспектор) |
| `cursor_controller.gd` | `CursorController` (`Node`) | Регистрирует запечённые курсоры в слотах `Input.CursorShape`, учитывает DPI экрана (физический масштаб в Windows/Linux, логические точки в macOS), реагирует на `cursor_scale` и `NOTIFICATION_WM_DPI_CHANGE`, а анимированные формы обновляет только пока они активны |

Самостоятельный аддон — не требует других аддонов. Не связан напрямую с `addons/iso_orbit/interactables/` и
элементами UI благодаря стандартным слотам `Input.CursorShape` (адаптер не нужен).

## Настройка

1. Скопируйте эту папку в `res://addons/iso_orbit/cursors/`.
2. Создайте один или несколько ресурсов `CursorStyle` (`.tres`):
   - Добавьте одну `Texture2D` в `frames` для статичного курсора или несколько кадров (либо области `AtlasTexture`) для
     анимированного курсора.
   - Задайте `hotspot` в пикселях первого исходного кадра, `base_size` (по умолчанию 48 пикс. при масштабе 100% и DPI
     1,0), а также `fps` / `loop` для анимаций.
3. Добавьте узел `CursorController` в основную сцену, добавьте записи `CursorBinding` в `bindings` и свяжите каждый
   слот `Input.CursorShape` со своим `CursorStyle`.
4. При желании подключите ползунок масштаба пользователя к `CursorController.cursor_scale` (0,5–2,5). Любое изменение
   сразу пересобирает кэш запечённых кадров.

## Производительность и особенности платформ

- Кадры заранее масштабируются в `ImageTexture` один раз при инициализации `CursorController` или при изменении
  `cursor_scale`, DPI либо привязанного `CursorStyle` — в `_process` нет никаких выделений памяти.
- Если все привязанные стили состоят из одного кадра, `_process` отключается автоматически.
- Анимированные стили продвигаются только пока их `Input.CursorShape` активен (`Input.get_current_cursor_shape()`) и
  вызывают `Input.set_custom_mouse_cursor()` лишь при фактической смене номера кадра; смена формы сбрасывает таймер
  анимации.
- В Windows и Linux аппаратные курсоры используют физические пиксели, поэтому `CursorController` умножает размер на
  `DisplayServer.screen_get_scale()`. В macOS размер аппаратных курсоров задаётся в логических точках, и ОС сама
  масштабирует их на экранах Retina, поэтому дополнительный множитель DPI не применяется. Итоговые стороны курсора
  всегда ограничиваются диапазоном 16–256 пикс.

## Проверки и границы применимости

В репозитории демо запустите `tests/run_checks.gd -- cursors` (команда в `docs/ru/testing.md`).

Для headless-проверок, где `DisplayServer.cursor_get_shape()` всегда возвращает `CURSOR_ARROW`, передавайте активную
форму в `CursorController.step_animation(delta, shape)` или задайте `CursorController.active_shape_override`.

---

*Страница соответствует Iso & Orbit 2.0.0.*
