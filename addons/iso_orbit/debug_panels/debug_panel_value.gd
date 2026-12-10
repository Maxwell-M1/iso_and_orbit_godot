@tool
class_name DebugPanelValue
extends DebugPanelCell
## A value of a [DebugPanel]'s data as text: formatted, with its unit after it, in a place of a fixed width
## ([member sample]) so that the text around it does not move while the value changes. Numbers keep to the right of
## their place, text to the left. The color comes from [member colors] for an exact text, or else from
## [member DebugPanelCell.judge].

## How a number is written, as with the [code]%[/code] operator: [code]%d[/code], [code]%.1f[/code],
## [code]%5.2f[/code]. A format of [code]%s[/code] takes any value; a format for numbers shows other values as they
## are. Exactly one placeholder; the unit goes into [member unit]. A negative number that the format rounds to zero
## is written as zero.
@export var format := "%s"
## What a number is multiplied by before it is formatted, for example 0.001 from bytes to kilobytes.
@export var scale := 1.0
## The unit after the value, in the color of labels; empty for none.
@export var unit := ""
## A text as wide as the widest value, for example [code]9999.9[/code]: the width of the value's place. Empty: the
## place grows to the widest value shown, and the panel with it.
@export var sample := ""
## Whether a value wider than [member sample] is cut to it with an ellipsis instead of widening its place.
@export var clip := false
## Colors of exact texts of the value, for example [code]CONNECTED[/code] green: they come before the judged color.
@export var colors: Dictionary[String, Color] = {}

# A format with one placeholder of the % operator; the group is its kind.
const _FORMAT_PATTERN := "^(?:[^%]|%%)*%[-+ 0]*[0-9]*(?:\\.[0-9]+)?([sdoxXf])(?:[^%]|%%)*$"


## The text of [param value].
func format_value(value: Variant) -> String:
	return format_of_kind(value, get_format_kind(format))


## The text of [param value] for a [member format] of the kind [param kind] ([method get_format_kind]): for a value
## shown again and again, with the kind found once.
func format_of_kind(value: Variant, kind: String) -> String:
	if value == null:
		return UNKNOWN_TEXT
	if is_number(value):
		if negative_unknown and value < 0:
			return UNKNOWN_TEXT
		var number: Variant = value if scale == 1.0 else value * scale
		if kind.is_empty():
			return str(number)
		# A negative number that the format rounds to zero is written as zero: "-0.0" would flicker beside "0.0".
		if number is float and number < 0.0 and format % -number == format % 0.0:
			return format % 0.0
		return format % number
	if kind == "s":
		return format % str(value)
	return str(value)


## The kind of [param text] as a [member format]: [code]s[/code] for any value, [code]n[/code] for numbers, empty
## if the [code]%[/code] operator cannot use it.
static func get_format_kind(text: String) -> String:
	var found := RegEx.create_from_string(_FORMAT_PATTERN).search(text)
	if found == null:
		return ""
	return "s" if found.get_string(1) == "s" else "n"
