# UI Screens

[← Documentation index (demo repository)](../../../docs/en/index.md)

**English** · [Español](README.es.md) · [日本語](README.ja.md) · [Português (Brasil)](README.pt_BR.md) · [Русский](README.ru.md) · [Türkçe](README.tr.md) · [简体中文](README.zh_CN.md)

Stack-based modal windows over gameplay: open windows on top of one another, close the top window with Esc,
automatically pause the game and show the mouse cursor while any window is open, move keyboard focus into the active
window, and restore focus when it closes. Includes a pause-safe FPS counter and localized key/mouse-button formatting
for on-screen text.

Part of Iso & Orbit. Tested on Godot 4.7.2 and 4.8. MIT license (see `LICENSE`).

## Contents

| File | Class | Responsibility |
|---|---|---|
| `ui_root.gd` | `UiRoot` (`CanvasLayer`) | Window stack (`open()`, `close_top()`, `toggle()`), pause ownership, cursor visibility, and focus routing |
| `ui_screen.gd` | `UiScreen` (`Control`) | Base class for modal screens: `initial_focus` and the `close_requested` signal |
| `fps_counter.gd`, `fps_counter.tscn` | `FpsCounter` (`Label`) | Pause-safe frames-per-second readout |
| `input_names.gd` | `InputNames` (`RefCounted`, static) | Resolves an action's bound key or mouse button (`of_action()`, `of_event()`) according to the active keyboard layout and locale; `format()` substitutes action tokens such as `{sprint}` into text |
| `action_texts.gd` | `ActionTexts` (`Node`) | Expands `{action}` tokens in controls under its parent, automatically updating on locale changes and `refresh()` |

Standalone—requires no other addon.

## Setup

1. Copy this folder to `res://addons/iso_orbit/ui_screens/`.
2. Add a `CanvasLayer` with `ui_root.gd` to your main scene. It continues processing while the scene tree is paused.
3. Build each modal window as a scene whose root extends `UiScreen`. A screen never frees itself directly—call
   `request_close()` and let `UiRoot` close it.
4. Open screens via `UiRoot.open(scene)`. To bind a toggle key (such as F10), assign `settings_screen` in the
   **Inspector** and define the `toggle_settings` action under **Project → Project Settings → Input Map** (or set
   `settings_action` to an existing action). If the action is missing, `UiRoot` logs a warning once at startup and the
   toggle shortcut does nothing. Closing the top window uses Godot's built-in `ui_cancel` action (Esc).
5. Optional: instance `fps_counter.tscn` under your HUD.
6. Optional: write input hints in UI labels and tooltips using `{action}` tokens (for example, `{jump} — jump`) and add
   an `ActionTexts` node under the container that holds those controls. After the player rebinds controls, call
   `get_tree().call_group(ActionTexts.GROUP, &"refresh")`. Custom controls that compose their own formatted strings can
   implement `refresh()` and join `ActionTexts.GROUP`; controls whose text a script writes go into
   `ActionTexts.IGNORE_GROUP`. To localize key names, provide translation entries in the message context
   `InputNames.CONTEXT` (`msgctxt "input"`) for `InputNames.get_mouse_names()`, `InputNames.get_gamepad_names()`,
   engine key names such as `"Space"`, `InputNames.UNBOUND`, `InputNames.LEFT_KEY`, `InputNames.RIGHT_KEY`, and
   `InputNames.KEYPAD_KEY` (the last three keep `%s` for the key name).

### Pause ownership and lifecycle

`UiRoot` pauses only an unpaused game and releases only the pause it created. If the game is already paused when a
window opens (for example, during a level transition), the original pause owner stays in charge; if that owner unpauses,
gameplay resumes behind the window.

When `UiRoot` leaves the scene tree, it releases its owned pause and cancels pending focus work; re-entering the tree
restores both for any retained open windows. Externally owned pauses are preserved, and same-frame re-entry safely
replaces queued focus restoration.

For networked games, set `pause_game` to `false` so the world continues running behind open windows, and disable local
gameplay controls yourself in response to `screen_opened` and `screen_closed`.

Visual styling comes from the project theme; `FpsCounter` uses the `FpsCounter` theme type variation.

## Example, checks, and scope

For any `PackedScene` whose root extends `UiScreen`, call `ui_root.open(menu_scene)` to push it onto the stack and
`ui_root.close_top()` to close it. Wire the screen's close button to `request_close()` and assign `initial_focus` in the
**Inspector** to the control that should receive focus first. Automatic focus runs on the next frame after layout; if a
`screen_opened` handler already focused a control inside the screen, `UiRoot` keeps that focus.

A `screen_opened` or `_ready()` hook may call `request_close()` immediately: the cancelled `open()` returns `null`
without emitting a stale `screen_opened` signal. On refresh or locale change, `ActionTexts` updates action tooltips on
editable controls without overwriting user-entered text, while preserving translations on static captions and
placeholders.

In the demo repository, run `tests/run_checks.gd -- settings_window localization input` using the command in
`docs/en/testing.md`. These suites verify window stacking, pause ownership, keyboard focus, localized action names, and
UI input consumption.

This addon manages window lifecycle and input-name formatting only. It does not persist settings or bind them to game
systems. When `pause_game` is `false`, your game is responsible for gating gameplay input while modal windows are open.

## Documentation

In the demo repository: `docs/en/systems/ui.md`, and `docs/en/systems/levels.md` for coordinating windows with level
transitions.

---

*This page matches Iso & Orbit 2.0.1.*
