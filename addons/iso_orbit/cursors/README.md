# Cursors

[← Documentation index (demo repository)](../../../docs/en/index.md)

**English** · [Español](README.es.md) · [日本語](README.ja.md) · [Português (Brasil)](README.pt_BR.md) · [Русский](README.ru.md) · [Türkçe](README.tr.md) · [简体中文](README.zh_CN.md)

DPI-aware custom static and animated hardware mouse cursors bound to Godot's built-in `Input.CursorShape` slots:
author reusable `CursorStyle` resources in the **Inspector**, map shapes in a `CursorController`, and let any gameplay
or UI node switch cursors through standard `Input.set_default_cursor_shape()` or `Control.mouse_default_cursor_shape`.

Part of Iso & Orbit. Tested on Godot 4.7.2 and 4.8. MIT license (see `LICENSE`).

## Contents

| File | Class | Responsibility |
|---|---|---|
| `cursor_style.gd` | `CursorStyle` (`Resource`) | Static (1 frame) or animated (multi-frame) cursor definition with `frames`, `fps`, `hotspot`, `base_size`, `loop`, `AtlasTexture` region cropping, and clamped 16–256 px baking from the pixels of the imported texture |
| `cursor_binding.gd` | `CursorBinding` (`Resource`) | Typed `Input.CursorShape` to `CursorStyle` entry for Inspector authoring |
| `cursor_controller.gd` | `CursorController` (`Node`) | Registers baked cursors onto `Input.CursorShape` slots, follows the display scale of the window's screen (macOS: logical points), reacts to `cursor_scale` and display scale changes, warns about VRAM-compressed frames, and ticks animated shapes only while active |

Standalone—requires no other addon. Decoupled from `addons/iso_orbit/interactables/` and all UI controls through
standard `Input.CursorShape` slots (no adapter needed).

## Setup

1. Copy this folder to `res://addons/iso_orbit/cursors/`.
2. Create one or more `CursorStyle` resources (`.tres`):
   - Add one `Texture2D` to `frames` for a static cursor, or multiple frames (or `AtlasTexture` slices) for an animated
     cursor.
   - Set `hotspot` in pixels of the first source frame, `base_size` (default 48 px at 100% scale and 1.0 DPI), and
     `fps` / `loop` for animations.
   - Import the cursor images as **Lossless** without mipmaps (**Import** dock: **Compress → Mode** Lossless,
     **Mipmaps → Generate** off). A hardware cursor takes the texture's pixels as they are, so a VRAM-compressed
     frame loses its crisp edges; `CursorController` warns about one.
3. Add a `CursorController` node to your main scene, add `CursorBinding` entries under `bindings`, and pair each
   `Input.CursorShape` slot with its `CursorStyle`.
4. Optionally connect a user scale slider to `CursorController.cursor_scale` (0.5–2.5). Any change rebuilds the baked
   frame cache immediately.

During mouse capture, call `pin_cursor(shape, point)` to draw a bound cursor with its hotspot at a viewport
position. The image uses the same frames and scale as the hardware cursor. Call `unpin_cursor()` on release. The
caller manages mouse capture.

## Performance and platform notes

- Frames are pre-scaled once into `ImageTexture` instances when `CursorController` initializes or when `cursor_scale`,
  DPI, or a bound `CursorStyle` changes—there are zero per-frame allocations in `_process`.
- When all bound styles have a single frame, `_process` is turned off, except on Windows, where it checks the
  display scale every `DPI_CHECK_INTERVAL` (0.5 s).
- A controller registers its cursors whenever it enters the tree and clears them when it leaves, so a game may
  move it to another parent.
- Animated styles advance only while their bound `Input.CursorShape` is active (`Input.get_current_cursor_shape()`) and
  call `Input.set_custom_mouse_cursor()` only when the frame index changes; switching shapes resets the animation timer.
- Hardware cursor images use physical pixels, so `CursorController` multiplies their size by the display scale
  (`resolve_dpi_scale()`). On Windows that is the DPI of the window's screen over 96 (150% gives 1.5); Windows
  does not report a change of it, so the controller checks it twice a second and rebakes the cursors when a window
  moves to a screen with another scale. Wayland, Android, and the web report a screen scale; X11 reports none,
  so cursors keep their size there. On macOS, hardware cursors are sized in logical points and scaled by the OS on
  Retina displays, so no extra multiplier is applied. Final cursor sides are always clamped to 16–256 px.

## Checks and scope

In the demo repository, run `tests/run_checks.gd -- cursors` (command in `docs/en/testing.md`).

For headless testing where `DisplayServer.cursor_get_shape()` always reports `CURSOR_ARROW`, pass the active shape to
`CursorController.step_animation(delta, shape)` or set `CursorController.active_shape_override`.

---

*This page matches Iso & Orbit 2.0.0.*
