# UI

[← Documentation index](../index.md)

Pauseable window stack (`UiRoot` / `UiScreen`), the demo settings system and window, HUD widgets, theme variations, and
dynamic localization with live key-name substitution.

## Windows: UiRoot and UiScreen

`UiRoot` (`CanvasLayer`, `addons/iso_orbit/ui_screens/ui_root.gd`; instanced in the demo as `gdscript/ui/ui_root.tscn`)
manages overlay windows as a stack:

- `open(scene)` pushes a window onto the stack, `close_top()` closes the top window, and `toggle(scene)` closes that
  window (plus any above it) if open or opens it otherwise. Esc (`ui_cancel`) closes the top window; F10
  (`toggle_settings`) toggles `settings_screen`.
- While any window is open and `pause_game` is `true`, `UiRoot` pauses the scene tree and reveals the mouse cursor. It
  pauses only a running game and releases only a pause it started itself: if something else already paused the game
  when a window opened, that owner retains control of the pause (see [A level change](levels.md#a-level-change)).
  `UiRoot` runs in `PROCESS_MODE_ALWAYS` and its windows inherit it. When `pause_game` is `false` (for example, during
  multiplayer), the game keeps running behind open windows while the game shell disables character controls on
  `screen_opened` / `screen_closed`. On the same signals, the host's game and the single-player game request a pause
  from their own process's server session (`NetSession.request_pause()`); it holds only while no player from another
  computer is in the game.
- Keyboard focus moves to the window's `initial_focus` on the frame after opening (once layout finishes, so a
  `ScrollContainer` scrolls accurately). A `screen_opened` handler may move focus elsewhere inside the window. Closing
  the window restores focus to the previously focused `Control` if it is still valid and visible; a freed one does not
  keep the window from closing or the game from resuming.
- Removing `UiRoot` from the tree releases its owned pause and cancels pending focus work; re-entering with open
  windows reacquires the pause and reschedules focus (even within the same frame). A pause started elsewhere stays
  with its owner, and closing a window releases the root's own pause even if `pause_game` changed meanwhile.
- Signals: `screen_opened(screen)`, `screen_closed(screen)`. Queries: `has_open_screens()`, `get_top_screen()`.

Each window scene uses a root extending `UiScreen` (full-screen `Control`). Windows never free themselves directly—they
call `request_close()`, emitting `close_requested` so `UiRoot` closes them, keeps the stack accurate, and restores
focus and pause state. Override `_screen_opened()` and `_screen_closed()` to react to lifecycle transitions. If
`_screen_opened()` calls `request_close()`, `open()` returns `null` without emitting a stale `screen_opened`.

**Adding a window:** Create a scene with a `UiScreen` root laid out with containers and styled by the theme, then open
it via `UiRoot.open(scene)`.

## Settings

### GameSettings

The `Settings` autoload (`gdscript/settings/game_settings.gd`, `class_name GameSettings`) stores and applies settings:

- Keys are `StringName` constants (such as `GameSettings.LEDGE_GUARD = &"gameplay/ledge_guard"`) so they work in
  `match` blocks. The prefix before `/` is the `ConfigFile` section name.
- `DEFAULTS` maps every key to its default value and expected type; mismatched hand-edited values in
  `user://settings.cfg` fall back to the default.
- Public API: `get_value(key)`, `set_value(key, value)`, `reset_to_defaults()`, `set_scene_defaults(values)`, and
  signal `changed(key, value)`. `set_scene_defaults()` lets scene-authored property values act as defaults whenever no
  saved override exists, and **Reset all** returns to them.
- Values load lazily on first access (and no later than `Settings._ready()`, ahead of scene nodes) from `path`
  (`user://settings.cfg`) and save on settings-window close and application exit. Setting `persistent = false` disables
  disk writes (used by automated tests so player preferences are never touched).
- Keys listed in `_OBSOLETE_KEYS` are stripped automatically on load.
- Engine and rendering settings apply directly inside `_apply_to_engine()` (fullscreen, FPS cap, V-Sync, physics
  interpolation, interface scale, language, master volume, and the `graphics/*` settings of the root viewport and the
  rendering server, whose defaults are the values the project and the viewport start with). Scene-level properties are
  applied by `gdscript/demo/settings_applier.gd` (hero/camera/HUD) and `gdscript/demo/image_settings_applier.gd`
  (`DemoImageSettings`: the `image/*` settings and the level's part of the graphics settings, such as sun shadows and
  environment effects, applied to the current level).
- Loaded and UI-edited numeric values are clamped to `GRAPHICS_RANGES` / `IMAGE_RANGES`, and invalid enum choices fall
  back to defaults via `GRAPHICS_CHOICES`.

**Adding a setting:**

1. Add a key constant and default entry to `DEFAULTS` in `gdscript/settings/game_settings.gd`.
2. Add a bound control in `gdscript/ui/settings/settings_screen.tscn` (the window script itself needs no edits).
3. Apply the key in `gdscript/demo/settings_applier.gd` (and record its initial scene value in
   `_capture_scene_defaults()`), or handle it in `GameSettings._apply_to_engine()` for engine-level preferences.
4. Add its UI strings to `l10n/ui/*.po` (see [Translations](#translations)).

### The settings window

The first four tabs in `gdscript/ui/settings/settings_screen.tscn` are **Controls**, **Camera**, **Character** and
**Interface**, followed by **Display**, **Graphics**, **Image** and **Sound**. **Network** appears only when the
network module is present. **Updates** always comes last. See [Settings](../settings.md) for the full list of options.

`SettingGroup` draws a frame around related controls. Its first row serves as the heading. The frame uses the
existing margins and row spacing.

- Self-binding control scripts sync bidirectionally with `GameSettings`:
  - `SettingCheckButton`: boolean toggle.
  - `SettingOptionButton`: integer enum mapped by each option's **Inspector** item ID (allowing items to be reordered).
  - `SettingSlider`: numeric range with formatted `value_label` (`value_format`), optional `zero_text` (such as
    "instant"), and `apply_on_release` for layout-resizing sliders. Its limits and step are its `Range` properties.
  - `SettingLanguageButton`: interface locale selector populated from loaded translations.
  - `SettingFramingButton`: camera profile selector populated from the `OrbitCameraFraming` resources in
    `GameSettings.CAMERA_FRAMING_FOLDER` (`gdscript/player/framing/`).
- Dependent controls dim and disable automatically when their parent feature is off (`_update_dependent_rows()`,
  `_update_render_controls()`, and `GameSettings.supports_render_setting()`): backward slowdown without **Sidestep**,
  jump height without jump, sprint sub-options without sprint, stamina duration without fatigue, camera follow times
  and pitch/height targets without their switches, footsteps while floating, Glow/fog/shadow/SSAO/volumetric fog
  sub-options when disabled, TAA under FSR 2.2, FSR sharpness under Bilinear, and renderer-unsupported effects.
- `DemoUiRoot` preserves the active tab and each tab's scroll offset across opens (`get_view_state()` /
  `restore_view_state()`), focusing the first visible row without jumping scroll position. **Graphics** and **Image**
  hide the dark backdrop so live visual changes remain clear.
- Each page sits inside a `ScrollContainer` (`TabContainer` `custom_minimum_size.y = 440`) so long tabs (**Camera**,
  **Character**) scroll within the screen at 100% scale.
- **Reset all** calls `reset_to_defaults()`. Closing the window writes `user://settings.cfg`.
- The V-Sync hint string dynamically inserts the monitor's refresh rate.

### Interface scale

**Settings (F10) → Interface → Interface scale** sets the root window's `content_scale_factor`. Combined with
`display/window/stretch/mode = "canvas_items"`, this scales all 2D UI without touching 3D rendering (`100%` is
authored size, `50%` is half). Dragging the slider with the mouse applies on release (`apply_on_release`) so the slider
never shifts under the pointer; keyboard and mouse wheel changes apply immediately.

## HUD

| Node in `gdscript/main.tscn` | Script | What it shows |
|---|---|---|
| `Hud` | — (`CanvasLayer`) | The interface over the game, in fixed rows at the bottom: from the bottom up, the stamina bar, the action prompt, and the subtitles. Each row keeps its place whether the others are shown or not, so nothing moves when the action prompt appears or goes |
| `DebugPanels/Dock` | `DebugPanelDock` (`Container`) | The demo's debug panels, kept apart in the corners of the screen: `Controls` (the controls hint, top left), `FpsCounter` (frames a second and frame time, top right, updates even while paused), `CharacterState` (`GroundCharacter.get_debug_facts()` and `get_debug_log()`) and `InteractablesState` below it, both hidden by default; a network game adds its panels at the bottom right. On a layer of its own under `Hud` (`layer = 0`), so the panels stay on screen while `Hud` hides during a level change. The dock ends above the subtitle row, and a subtitle longer than one line is drawn over the panels |
| `Hud/DiscoveryToast` | `DiscoveryToast` (`Label`) | Displays "Discovered: …" for `show_time` (3.5 s) when entering a `PointOfInterest` for the first time. Discovers places via group `points_of_interest` (including dynamically loaded levels when `watch_added_places` is `true`), scoped to its own 3D world (`own_world_only = true` keeps co-hosted server levels silent); call `show_discovery(title)` manually if needed |
| `Hud/StaminaBar` | `StaminaBar` (`ProgressBar`) | Appears when stamina drops below full, switches to theme variation `StaminaBarExhausted` while exhausted, and fades out over 0.6 s after refilling |
| `Hud/Subtitles` | `SubtitleDisplay` (`PanelContainer`, `gdscript/ui/subtitle_display.gd`) | Timed bottom-center speech line (`display_time = 5 s`) with translated speaker name (`%s: %s`), in a fixed row above the action prompt; a longer line grows up from the same lower edge. `main.gd` connects level characters' `speech_requested` signals to `show_line()` and clears on level change |
| `Hud/ActionPrompt` | `ActionPrompt` (`Control`, `gdscript/ui/action_prompt.gd`) | Single active action prompt above the stamina bar showing the `interact` key badge and translated label (such as "Teleport to <place>" or "Pull the lever"). Pressing E (even with modifiers held) or LMB clicking confirms only that source (`confirmed(source)`). Never grabs keyboard focus so Space still jumps |

`LoadingScreen` (`gdscript/main.tscn`, from `addons/iso_orbit/levels/`) is separate from `Hud` and covers the full
viewport during level transitions (see [The loading screen](levels.md#the-loading-screen)). `Hud` hides briefly while
`LoadingScreen` captures its backdrop frame, then returns behind it.

`Controls` shows the data of `ControlsHint` (`DemoControlsHint`, `gdscript/demo/controls_hint.gd`): a translated line
for each control in its `lines` (`DemoHintLine` resources), with the keys bound now (see
[Key names in texts](#key-names-in-texts)), and below them the actual speed (`GroundCharacter.get_move_speed()`),
with the remaining path distance from `NavigationMover.get_distance_left()` during click-to-move runs.
`settings_applier.gd` switches off the lines of disabled features (`set_line_shown()`); a switched-off line leaves
an empty place, so the panel keeps its size.

Toggle the controls hint, FPS counter, path line, and character state monitor under **Settings (F10) → Interface**.

## Theme

`shared/ui/ui_theme.tres` (`gui/theme/custom`) styles all demo windows and HUD elements via `theme_type_variation`:
`WindowPanel`, `WindowLayout`, `TabPage`, `SettingsList`, `HintLabel`, `FpsCounter`, `DiscoveryToast`, `StaminaBar`,
`StaminaBarExhausted`, `KeyBadge`, `TravelButton`, `SubtitlePanel`, and `SubtitleText`. `LoadingScreen` ships its own
self-contained `loading_screen_theme.tres` inside `addons/iso_orbit/levels/` so it renders consistently in any project.

## Translations

Scenes and scripts are authored in English. Translations are gettext `.po` files in `l10n/ui/<locale>.po`, registered
under **Project → Project Settings → Localization → Translations** (`internationalization/locale/translations`).
Switching **Settings (F10) → Interface → Language** (`interface/language`, English by default) calls
`TranslationServer.set_locale()` and updates the UI immediately without restarting.

How strings translate:

- **Scene-authored texts:** Translated automatically by Godot (`Label`, `Button`, `CheckButton`, `OptionButton` items,
  tooltips, tab titles, NPC/portal `Label3D` signs, and `LoadingScreen` titles via `auto_translate_mode`).
- **Script-composed texts:** Use `tr()` (discovery banners, action prompts like `"Teleport to %s"`, formatted slider
  units, V-Sync hints, and the lines of the controls hint) and rebuild on `NOTIFICATION_TRANSLATION_CHANGED` with
  `auto_translate_mode = AUTO_TRANSLATE_MODE_DISABLED` so Godot does not double-translate composed strings.
- **Language names:** Kept in their native script (`"English"`, `"Русский"`, etc.) via `GameSettings.LOCALE_NAMES`
  (aliased as `SettingLanguageButton.NATIVE_NAMES`).

`LanguagePrompt` (`CanvasLayer`, `gdscript/ui/language_prompt.tscn`, `gdscript/ui/language_prompt.gd`) is a reusable
first-run language selector that can be instanced onto any scene. With `enabled` and `auto_show` on (default, as in
`gdscript/main.tscn`), it opens on `_ready()` when `interface/language_chosen` is `false`, pre-focuses the operating
system locale via `LanguagePrompt.detect_system_locale()`, pauses the tree while `pause_tree` is `true`, and saves the
choice when `remember_choice` is `true`. Scenes that gate their own startup (`gdscript/boot.tscn`,
`gdscript/network/net_launcher.tscn`) disable `auto_show` and `pause_tree`, call `prompt_if_needed()`, and wait for
`completed(locale)` before continuing (so the launcher opens its first-run DTLS dialog already translated).

**Adding a new language:**

1. Copy `l10n/ui/ru.po` to `l10n/ui/<locale>.po`, update `Language` and `Plural-Forms` headers, and translate every
   `msgstr` (for example, in Poedit).
2. Register the `.po` file under **Project → Project Settings → Localization → Translations**.
3. Add the native display name to `LOCALE_NAMES` in `gdscript/settings/game_settings.gd`.
4. Run `tests/localization_checks.gd` to catch missing strings, obsolete entries, or broken `{action}` tokens.

**Adding a new UI string:** Author it in English (using `{action}` tokens for input names), add matching `msgid` /
`msgstr` entries to every `l10n/ui/*.po`, and—if the string exists only inside a `tr()` call in code—register it in
`SCRIPT_STRINGS` in `tests/localization_checks.gd`.

### Key names in texts

Templates never hardcode physical keys; they embed **Input Map** action names in braces so labels stay accurate after
rebinding. For example, `{sprint} — run faster` renders as "Shift — run faster", or "Ctrl — run faster" if `sprint`
is bound to Ctrl. `InputNames` (`addons/iso_orbit/ui_screens/`) formats three token forms:

- `{action}`: First key or mouse button bound to `action`, displayed using the player's active keyboard layout (W on
  QWERTY/Russian, Z on AZERTY) with modifiers (`Ctrl+S`), or short mouse names ("LMB", "RMB", "MMB", "Wheel up").
  Physical bindings restricted to a left/right modifier include side (Ctrl+Right Shift); logical bindings do not.
  A key that types a sign shows the sign ("[", ";"), a numeric keypad key shows "Num" with its sign or name ("Num +",
  "Num Enter"). An action bound only to a gamepad names the control by its place ("Bottom action", "Left stick up").
- `{a/b}`: Joins multiple actions with `/` (`{move_left/move_right}` → `"A/D"`). Paired wheel-up and wheel-down actions
  without modifiers collapse to "Wheel".
- `{a+b+c+d}`: Concatenates single-letter names (`{move_forward+move_left+move_back+move_right}` → `"WASD"`); otherwise
  joins with `/`.
- An action with no events renders as "Unbound". An unknown action stays as a raw `{token}` so typos are visible, and
  so does a token that mixes `/` and `+`.

Mouse names (`InputNames.get_mouse_names()`), gamepad names (`InputNames.get_gamepad_names()`), engine key names
such as `"Space"`, `"Unbound"`, `"Left %s"`, `"Right %s"`, and `"Num %s"` are localized via `l10n/ui/*.po` in the
message context `input` (`InputNames.CONTEXT`, a `msgctxt "input"` line before the `msgid`), so a key named like an
interface text (Home, Back) is never translated as that text. The demo translates the names it shows (for example
`"ЛКМ"`, `"Пробел"`, `"Правый Shift"` in Russian); standard key labels stay consistent across locales. Every
translation must preserve all `{action}` tokens intact (`tests/localization_checks.gd` enforces this).

Where tokens are resolved:

- **`ActionTexts` node:** Scans descendants of its parent (or `root`), caches templates on controls whose text, tooltip,
  or option items contain tokens (in the source text or in its translation), and sets those texts translated the way
  the control translates them (`atr()`) with the key names filled in. It re-formats them on startup, on language
  changes, and when the player switches the keyboard layout (used on `settings_screen.tscn`). The control
  keeps its own translation, so `tr()` in its script still works; if a finished text happens to match another message
  of the translation, a warning names the control. Controls without tokens stay untouched; editable `LineEdit` and
  `TextEdit` contents remain user-owned while their tooltips and placeholders update. Put controls whose text a script
  writes into the `ActionTexts.IGNORE_GROUP` group (`action_texts_ignore`, descendants included) and format them in
  that script. After editing `InputMap` at runtime, call `get_tree().call_group(ActionTexts.GROUP, &"refresh")` (works
  while paused too).
- **Direct code:** Call `InputNames.format(tr(text))` for full strings or `InputNames.of_action(&"interact")` for a
  single badge (`ActionPrompt` joins `ActionTexts.GROUP` so refreshes update its badge). `DemoControlsHint` formats
  its lines this way each time its panel reads them, so a rebinding shows at the next read.
- **`LoadingScreen` tips:** `gdscript/main.gd` sets `LoadingScreen.tip_format = InputNames.format` and registers
  `LoadingScreen` in `ActionTexts.GROUP` (`LoadingScreen.refresh()` updates the active tip without resetting its timer).
  Because `levels` does not depend on `ui_screens`, an unset `tip_format` displays translated tips verbatim.

Changes made in **Project → Project Settings → Input Map** before launch take effect automatically; changes made via
`InputMap` at runtime update immediately after calling the `ActionTexts.GROUP` refresh.

---

*This page matches Iso & Orbit 2.0.0.*
