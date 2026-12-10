class_name DemoControlsHint
extends Node
## The demo's controls hint as data for a debug panel ([method get_hint]): a line for each control of [member lines] the
## player can use now, in the interface language and with the keys bound now, and the hero's speed below them. The
## settings switch lines off with [method set_line_shown] when their control is off. A switched-off line leaves its
## place empty, so the panel keeps its size.

## The lines of the hint, in their order.
@export var lines: Array[DemoHintLine] = []
## The hero whose speed the last line shows, and the distance it has left to run to a clicked point.
@export var hero: PlayableHero

# The ids of the lines switched off.
var _off := {}


## Shows or hides the line [param id] of [member lines].
func set_line_shown(id: StringName, shown: bool) -> void:
	if shown:
		_off.erase(id)
	else:
		_off[id] = true


## Whether the line [param id] of [member lines] is shown.
func is_line_shown(id: StringName) -> bool:
	return _find(id) != null and not _off.has(id)


## The line [param id] as the hint shows it: translated, with the keys bound now; empty without such a line.
func get_line_text(id: StringName) -> String:
	var line := _find(id)
	return _format(line) if line != null else ""


## The speed line: the hero's speed, and the distance left while it runs to a clicked point.
func get_speed_text() -> String:
	var character := hero.character if hero != null else null
	if character == null:
		return ""
	var speed := character.get_move_speed()
	if hero.mover != null and hero.mover.has_destination():
		return tr("Speed: %.1f m/s · %.1f m") % [speed, hero.mover.get_distance_left()]
	return tr("Speed: %.1f m/s") % speed


## What the hint's debug panel shows: [code]lines[/code], the shown lines in their order, then an empty line for each
## line switched off, then the speed line; always one more than [member lines].
func get_hint() -> Dictionary:
	var shown := PackedStringArray()
	for line in lines:
		if line != null and not _off.has(line.id):
			shown.append(_format(line))
	for _place in lines.size() - shown.size():
		shown.append("")
	shown.append(get_speed_text())
	return {"lines": shown}


func _find(id: StringName) -> DemoHintLine:
	for line in lines:
		if line != null and line.id == id:
			return line
	return null


func _format(line: DemoHintLine) -> String:
	return InputNames.format(tr(line.text))
