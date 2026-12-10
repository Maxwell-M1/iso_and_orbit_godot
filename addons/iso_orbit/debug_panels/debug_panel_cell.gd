@tool
@abstract
class_name DebugPanelCell
extends Resource
## One value of a [DebugPanel]'s data in a [DebugPanelRow] or a [DebugPanelChips]: where it is in the data
## ([member path]) and how it is judged. [DebugPanelValue] shows it as text, [DebugPanelBar] as a bar. A cell is a
## description: several panels may share it, and each panel keeps its own state of it.

## How a number is judged: which of its colors it takes ([member DebugPanelStyle.good_color] and the others).
enum Judge {
	## It is not judged: the plain color.
	NONE,
	## From [member warn_at] up it is a warning, from [member bad_at] up it is bad.
	HIGH_IS_BAD,
	## From [member warn_at] down it is a warning, from [member bad_at] down it is bad.
	LOW_IS_BAD,
}

## What a value is like, for its color.
enum Tone {
	## Not judged.
	PLAIN,
	## Within its limits.
	GOOD,
	## Past its warning limit.
	WARN,
	## Past its bad limit.
	BAD,
	## Unknown: not in the data, or a negative number of a cell with [member negative_unknown].
	UNKNOWN,
}

## The text of an unknown value.
const UNKNOWN_TEXT := "?"

## Where the value is in the panel's data: keys of dictionaries, indexes of arrays (from the end below zero) and
## properties of objects, joined by "/", for example [code]slots/0/round_trip_ms[/code]. A part that ends with
## [code]()[/code] calls that method of an object, without arguments. Empty: the data itself.
@export var path := ""
## A number below zero means that the value is unknown, as in the facts that give -1 for "not measured yet": it shows
## as [constant UNKNOWN_TEXT].
@export var negative_unknown := false
## How a number is judged.
@export var judge := Judge.NONE:
	set(value):
		judge = value
		notify_property_list_changed()
## Where a warning starts.
@export var warn_at := 0.0
## Where bad starts.
@export var bad_at := 0.0


## What [param value], a value of this cell, is like.
func get_tone(value: Variant) -> Tone:
	if not is_number(value):
		return Tone.UNKNOWN if value == null else Tone.PLAIN
	var number := float(value)
	if negative_unknown and number < 0.0:
		return Tone.UNKNOWN
	match judge:
		Judge.HIGH_IS_BAD:
			return Tone.BAD if number >= bad_at else Tone.WARN if number >= warn_at else Tone.GOOD
		Judge.LOW_IS_BAD:
			return Tone.BAD if number <= bad_at else Tone.WARN if number <= warn_at else Tone.GOOD
	return Tone.PLAIN


func _validate_property(property: Dictionary) -> void:
	if property.name in [&"warn_at", &"bad_at"] and judge == Judge.NONE:
		property.usage &= ~PROPERTY_USAGE_EDITOR


## Whether [param value] is a number: an integer or a float.
static func is_number(value: Variant) -> bool:
	return typeof(value) == TYPE_INT or typeof(value) == TYPE_FLOAT


## The value at [param parts], the parts of a [member path], in [param data]; null if there is none. The results of
## methods go into [param calls], and a method found there is not called again: a panel gives each of its refreshes
## a dictionary of its own.
static func read(data: Variant, parts: PackedStringArray, calls := {}) -> Variant:
	var value: Variant = data
	for part in parts:
		var type := typeof(value)
		if type == TYPE_DICTIONARY:
			value = (value as Dictionary).get(part)
		elif type >= TYPE_ARRAY:
			# An array, or an array of a kind (they come after the plain one).
			if not part.is_valid_int():
				return null
			var index := part.to_int()
			var count: int = value.size()
			if index < 0:
				index += count
			if index < 0 or index >= count:
				return null
			value = value[index]
		elif type == TYPE_OBJECT and is_instance_valid(value):
			var object: Object = value
			if part.ends_with("()"):
				var method := part.left(-2)
				var call := "%d %s" % [object.get_instance_id(), method]
				if not calls.has(call):
					calls[call] = object.call(method) if object.has_method(method) else null
				value = calls[call]
			else:
				value = object.get(part)
		else:
			return null
		if value == null:
			return null
	return value
