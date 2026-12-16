# Cursors Changelog

## 2.0.1

- Keep the visible cursor inside the viewport during capture. Account for the hotspot and Retina scale
  when drawing the cursor on macOS.

## 2.0.0

- Added `pin_cursor()` and `unpin_cursor()` to display a bound cursor at a fixed viewport position during mouse
  capture. The image shares its frames, hotspot and display scale with the hardware cursor.
- Fixed the cursor getting stuck on the arrow when the pointer returns to the game window and a gesture handles
  mouse motion before it reaches the UI.
- Added `CursorStyle` (`Resource`): reusable static (1 frame) or animated (multi-frame) hardware cursor definition
  with `frames`, `fps`, `hotspot`, `base_size`, `loop`, `AtlasTexture` region cropping, and clamped `16..256 px`
  baking from the pixels of the imported texture (import cursor images lossless, without mipmaps).
- Added `CursorBinding` (`Resource`): typed `Input.CursorShape` to `CursorStyle` mapping for Inspector authoring.
- Added `CursorController` (`Node`): cursor registration scaled by the display scale of the window's screen
  (Windows: its DPI, checked twice a second; macOS: logical points), live `cursor_scale` and display scale updates,
  a warning for VRAM-compressed frames, zero-allocation cached frame swapping, active-shape-only animation ticking
  with clean headless testing support, and cursors registered again when the controller enters the tree again.

See the [migration guide from 1.3.0](../../../docs/en/migration-2.0.md) in the demo repository.
