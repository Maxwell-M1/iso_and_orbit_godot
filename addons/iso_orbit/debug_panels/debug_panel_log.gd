@tool
class_name DebugPanelLog
extends DebugPanelWidget
## The last lines of a list of texts of a [DebugPanel]'s data, newest at the bottom, for example what a session
## did lately: the widget's [member DebugPanelWidget.path] names the list (an array of texts, or one text whose
## lines are the list). The block keeps its size: [member lines] lines of [member length], a longer line cut with an
## ellipsis.

## The title above the lines, in the color of titles; empty for none.
@export var title := ""
## How many of the last lines are shown.
@export_range(1, 100, 1) var lines := 8
## The width of the lines in heights of the text.
@export_range(4.0, 200.0, 0.5) var length := 30.0
