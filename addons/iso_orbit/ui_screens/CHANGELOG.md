# UI Screens Changelog

## 2.0.0

- `UiRoot` waits for layout before assigning keyboard focus and respects a focus change made by a
  `screen_opened` handler. Closing a screen restores the previous focus when that control still exists.
- `UiRoot.open()` returns `null` when the opening hook immediately closes or removes the screen.
- `ActionTexts` refreshes hints when the keyboard layout changes. `InputNames` uses a translation context
  for key and button names and identifies gamepad controls by position.

See the [migration guide from 1.3.0](../../../docs/en/migration-2.0.md) in the demo repository.
