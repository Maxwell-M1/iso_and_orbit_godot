extends RefCounted
## What a [DebugPanel] draws with: the font and sizes of its [DebugPanelStyle] in pixels of the screen, and the style's
## colors. The panel draws its views in pixels of the screen, so text keeps its size and stays sharp whatever the
## scale of the canvas; the views lay themselves out and draw with this.
##
## The scripts of the views form no cycle: the resources of the layout know nothing of them, each view knows only
## the resources and the views below it. A cycle among scripts loaded early would outlive the end of the game.

## The style it was made from: its colors.
var style: DebugPanelStyle
var font: Font
var font_size := 1
## The height of the text: the unit of the other sizes.
var em := 1.0
var line_height := 1.0
## Between the edge of the panel and its contents.
var padding := 0.0
## Between columns, chips and widgets.
var gap := 0.0
## The background of the panel; null for a size without it.
var background: StyleBoxFlat
## Where the shadow of the text is, for a size without the background; zero for none.
var shadow_offset := Vector2.ZERO
## A box to draw chips with: its color is set before each.
var chip_box := StyleBoxFlat.new()
## The oversampling of the glyphs: 1 where one pixel of the panel's drawing is one of the screen, 0 for the
## viewport's own (in the editor, whose view may be zoomed).
var oversampling := 1.0


## The look of [param from] at its size now.
func _init(from: DebugPanelStyle) -> void:
	style = from
	font = from.get_text_font()
	font_size = from.get_text_px()
	em = font_size
	line_height = ceilf(font.get_height(font_size) + 0.15 * em)
	padding = roundf(0.5 * em)
	gap = roundf(0.6 * em)
	if from.is_bare():
		shadow_offset = Vector2.ONE * maxf(1.0, roundf(0.08 * em))
	else:
		background = StyleBoxFlat.new()
		background.bg_color = from.background_color
		background.set_corner_radius_all(roundi(0.3 * em))
	chip_box.set_corner_radius_all(roundi(0.25 * em))


## Shapes [param text] into [param line] with the look's font.
func shape(line: TextLine, text: String) -> void:
	line.clear()
	line.add_string(text, font, font_size)


## Draws [param line] with its top left corner at [param position], on a whole pixel, with the shadow where the look
## has one. The glyphs are drawn at the font's own size ([member oversampling]).
func draw_line(canvas: CanvasItem, line: TextLine, position: Vector2, color: Color) -> void:
	var at := position.round()
	if shadow_offset != Vector2.ZERO:
		line.draw(canvas.get_canvas_item(), at + shadow_offset, style.shadow_color, oversampling)
	line.draw(canvas.get_canvas_item(), at, color, oversampling)


## The color of a value of [param tone] ([enum DebugPanelCell.Tone]).
func get_tone_color(tone: DebugPanelCell.Tone) -> Color:
	match tone:
		DebugPanelCell.Tone.GOOD:
			return style.good_color
		DebugPanelCell.Tone.WARN:
			return style.warn_color
		DebugPanelCell.Tone.BAD:
			return style.bad_color
		DebugPanelCell.Tone.UNKNOWN:
			return style.label_color
	return style.text_color
