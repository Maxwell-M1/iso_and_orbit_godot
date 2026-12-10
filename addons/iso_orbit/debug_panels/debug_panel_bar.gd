@tool
class_name DebugPanelBar
extends DebugPanelCell
## A number of a [DebugPanel]'s data as a bar of a fixed length: filled from [member min_value] to the number, in the
## color of its [member DebugPanelCell.judge] (the color of titles when it is not judged). An unknown value leaves
## the bar empty.

## The number of an empty bar.
@export var min_value := 0.0
## The number of a full bar.
@export var max_value := 100.0
## The length of the bar in heights of the text.
@export_range(1.0, 40.0, 0.5) var length := 6.0


## How full the bar is for [param value], from 0 to 1; below zero for an unknown value.
func get_fill(value: Variant) -> float:
	if get_tone(value) == Tone.UNKNOWN or not is_number(value):
		return -1.0
	if max_value == min_value:
		return 1.0 if float(value) >= max_value else 0.0
	return clampf((float(value) - min_value) / (max_value - min_value), 0.0, 1.0)
