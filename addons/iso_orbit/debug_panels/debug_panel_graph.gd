@tool
class_name DebugPanelGraph
extends DebugPanelWidget
## A number of a [DebugPanel]'s data over time: its label and its value now on one line, below them a line through its
## last [member samples] values, one taken at each refresh of the panel. The line takes the color the value has now;
## the limits of a judged value are drawn across the graph.

## The text before the value now, in the color of titles; empty for none.
@export var title := ""
## The number: where it is (from the widget's [member DebugPanelWidget.path]), how it is written and judged.
@export var value: DebugPanelValue
## How many values the graph shows, one a refresh: 120 at the panel's 4 refreshes a second are 30 seconds.
@export_range(2, 2000, 1) var samples := 120
## The number at the bottom of the graph, in the units of the data, before the value's
## [member DebugPanelValue.scale], as the limits of its [member DebugPanelCell.judge] are.
@export var min_value := 0.0
## The number at the top of the graph, in the same units; at or below [member min_value]: the largest value the
## graph shows, so that the line fills it.
@export var max_value := 0.0
## The width of the graph in heights of the text.
@export_range(2.0, 80.0, 0.5) var length := 16.0
## The height of the graph in heights of the text.
@export_range(1.0, 20.0, 0.5) var height := 3.0
