@tool
class_name DebugPanelStyle
extends Resource
## How the [DebugPanel]s that use this style look: the size of their text on the screen, their font and their colors.
## Panels without a style of their own share the style of [constant DEFAULT_PATH], so one change of [member size]
## there resizes all of them, for example from a game's settings window. Sizes are pixels of the screen: neither the
## scale of the interface nor the size of the window changes them.

## The style that panels without a style of their own share.
const DEFAULT_PATH := "res://addons/iso_orbit/debug_panels/default_style.tres"
## The fonts looked for when [member font] is empty, in this order: monospace ones, so that digits keep their places.
const SYSTEM_FONTS: PackedStringArray = ["Consolas", "Cascadia Mono", "DejaVu Sans Mono", "Menlo", "monospace"]

## The size of the text.
enum Size {
	## [member tiny_px]; with the defaults, thin text without a background, like a stats line in a corner.
	TINY,
	## [member small_px].
	SMALL,
	## [member medium_px]; readable on a recorded video.
	MEDIUM,
	## [member large_px].
	LARGE,
}

## The size of the text of the panels.
@export var size := Size.MEDIUM:
	set(value):
		size = value
		emit_changed()

@export_group("Sizes")
## The height of the text at the size [constant TINY], pixels of the screen.
@export_range(6, 96, 1, "suffix:px") var tiny_px := 12
## The height of the text at the size [constant SMALL], pixels of the screen.
@export_range(6, 96, 1, "suffix:px") var small_px := 15
## The height of the text at the size [constant MEDIUM], pixels of the screen.
@export_range(6, 96, 1, "suffix:px") var medium_px := 19
## The height of the text at the size [constant LARGE], pixels of the screen.
@export_range(6, 96, 1, "suffix:px") var large_px := 24
## The sizes whose text is thin: [member thin_font], or [member font] made thinner by [member thinning].
@export_flags("Tiny", "Small", "Medium", "Large") var thin_sizes := 1
## The sizes drawn without the background: the text gets a shadow instead, to stay readable over the game.
@export_flags("Tiny", "Small", "Medium", "Large") var bare_sizes := 1

@export_group("Text")
## The font of the panels; empty: the first of [constant SYSTEM_FONTS] found on the computer.
@export var font: Font
## The font of the thin sizes ([member thin_sizes]); empty: [member font] made thinner by [member thinning].
@export var thin_font: Font
## How much thinner the text of the thin sizes is when [member thin_font] is empty: 0 not at all.
@export_range(0.0, 1.0, 0.05) var thinning := 0.4

@export_group("Colors")
## Values that are neither judged nor colored by their text.
@export var text_color := Color(0.9, 0.93, 0.95)
## Row labels, units and unknown values.
@export var label_color := Color(0.6, 0.66, 0.72)
## Section titles.
@export var title_color := Color(0.55, 0.75, 1.0)
## Values within their limits ([member DebugPanelCell.judge]).
@export var good_color := Color(0.45, 0.85, 0.5)
## Values past their warning limit.
@export var warn_color := Color(1.0, 0.78, 0.3)
## Values past their bad limit.
@export var bad_color := Color(1.0, 0.42, 0.38)
## The background of the panel.
@export var background_color := Color(0.043, 0.055, 0.078, 0.85)
## The shadow under the text of the sizes without the background ([member bare_sizes]).
@export var shadow_color := Color(0.0, 0.0, 0.0, 0.85)
## Chips whose value has no color of its own.
@export var chip_color := Color(0.2, 0.25, 0.32, 0.9)
## The empty part of a bar.
@export var track_color := Color(1.0, 1.0, 1.0, 0.14)

# The fonts made from this style, kept so that every panel of the style shares their glyph caches.
var _system_font: SystemFont
var _thinned: FontVariation


## The height of the text at [member size], pixels of the screen.
func get_text_px() -> int:
	return [tiny_px, small_px, medium_px, large_px][size]


## Whether the text at [member size] is thin ([member thin_sizes]).
func is_thin() -> bool:
	return (thin_sizes & (1 << size)) != 0


## Whether the panels at [member size] go without the background ([member bare_sizes]).
func is_bare() -> bool:
	return (bare_sizes & (1 << size)) != 0


## The font of the panels at [member size]: [member font], or a monospace font of the computer; thin at the thin
## sizes. Every panel of the style gets the same font, and so shares its glyphs.
func get_text_font() -> Font:
	var regular := font
	if regular == null:
		if _system_font == null:
			_system_font = SystemFont.new()
			_system_font.font_names = SYSTEM_FONTS
		regular = _system_font
	if not is_thin():
		return regular
	if thin_font != null:
		return thin_font
	if _thinned == null or _thinned.base_font != regular:
		_thinned = FontVariation.new()
		_thinned.base_font = regular
	_thinned.variation_embolden = -thinning
	return _thinned
