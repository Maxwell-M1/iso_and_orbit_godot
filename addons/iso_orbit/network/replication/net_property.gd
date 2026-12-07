class_name NetProperty
extends Resource
## One property of a networked object that is network state ([NetSchema]): where it is, who gets it and how copies on
## the clients show it. Its type is the type of its value in the object; the types that can be sent are those of
## [constant NetCodec.TYPES].
##
## The values that place the object's root ([code]position[/code], [code]rotation[/code], [code]transform[/code]...)
## are sent relative to the root of its space, which stays at the origin on every peer: an object inside another node
## is in the same place on a client whose copy is elsewhere in the tree.

## How copies show the property between two states of the server.
enum Display {
	## The value of the newest state at or before the display tick; for values that change often.
	SNAP,
	## Like [constant SNAP]; for values that change seldom.
	HOLD,
	## Blended in a straight line: a float, a vector or a color; a float with a [member period] goes the short way
	## round.
	LINEAR,
	## An angle in radians, blended the short way round.
	ANGLE,
	## A rotation, blended along the arc: a [Basis] (its scale in a straight line) or a [Quaternion].
	BASIS,
	## A [Transform3D]: rotation along the arc, position and scale in a straight line.
	TRANSFORM,
}

## Who gets the property.
enum Audience {
	## Every player who sees the object.
	ALL,
	## Only the player who owns the object.
	OWNER,
	## Every player who sees the object except its owner.
	OTHERS,
	## Every player who sees the object, once, when it appears: a value that never changes, such as a look.
	SPAWN,
}

# Root properties that place the object: written before it enters the tree.
const _PLACING: Array[StringName] = [&"position", &"rotation", &"rotation_degrees", &"quaternion", &"basis",
		&"scale", &"transform"]

## The node from the object's root and its property: [code]^":on"[/code] is the property [code]on[/code] of the root,
## [code]^"Sail:progress"[/code] the property [code]progress[/code] of its child [code]Sail[/code]. A nested value,
## such as [code]^":position:y"[/code], works too.
@export var path := NodePath():
	set(value):
		path = value
		var names := value.get_concatenated_names()
		_node_path = NodePath(names if not names.is_empty() else ".")
		_property_path = NodePath(":" + value.get_concatenated_subnames())
		_placing = names.is_empty() and value.get_subname_count() > 0 \
				and _PLACING.has(StringName(value.get_subname(0)))
## How copies show it.
@export var display := Display.HOLD
## Who gets it.
@export var audience := Audience.ALL
## The step a float is sent in (each axis of a vector, each number of a rotation or transform): 0.001 sends
## millimetres. 0 sends 32-bit floats. Whole numbers, flags and text are always exact.
@export_range(0.0, 1.0, 0.0001, "or_greater") var precision := 0.0
## [constant Display.LINEAR] floats only: the value goes round within [code][0, period)[/code], such as the progress
## along a closed route, and is blended the short way round. 0 for none.
@export_range(0.0, 1000.0, 0.001, "or_greater") var period := 0.0
## [constant Display.LINEAR] floats only: the method of the property's node that returns the [member period], when it
## depends on the object (the length of its route). Empty for none.
@export var period_method := &""
## A copy's [member NetSchema.changed_method] is called when this property changes.
@export var notify := false
## How often the server reads the value for a new state: every tick (1), every so many ticks, spread over the objects,
## or only when the game marks the object with [method NetWorld.mark_dirty] (0), for a value the game changes in its
## own code. The server also reads every value of an object when it comes into play, moves, changes owner or carrier.
## Read when the object's layout is made.
@export_range(0, 600, 1, "or_greater") var poll_ticks := 1
## The player who controls the object chooses the value in its game ([method NetWorld.set_controlled]): a setting of
## its character, such as how high it jumps. Each change goes to the server as one of the player's commands
## ([constant NetSession.CHOICE_COMMAND]) and runs there between the same frames of input as in the player's game. The
## server takes a finite value within the property's [annotation @export_range] that
## [member NetSession.choice_rule] allows; a value it refuses comes back ([signal NetWorld.choice_refused]). The
## player's game shows its own value, the other games the server's. The resources on the path are the object's own
## ([method own_resources]). For an object whose schema has an [member NetSchema.input], not for a value that places
## it, sent to ALL or to the OWNER.
@export var choice := false


var _node_path := NodePath(".")
var _property_path := NodePath()
var _placing := false


## A property at [param property_path], shown with [param shown] and sent to [param sent_to].
static func of(property_path: NodePath, shown := Display.HOLD, sent_to := Audience.ALL) -> NetProperty:
	var property := NetProperty.new()
	property.path = property_path
	property.display = shown
	property.audience = sent_to
	return property


## The value on the object [param root]; null if the node is not there. A value that places the root is read relative
## to the root of its space: [param frame] is where the root's parent is there ([method NetLayout.frame_of]).
func read(root: Node, frame := Transform3D.IDENTITY) -> Variant:
	if _placing and frame != Transform3D.IDENTITY:
		var spatial := root as Node3D
		return _value_at(frame * spatial.transform, spatial.rotation_order)
	var node := root.get_node_or_null(_node_path)
	return node.get_indexed(_property_path) if node != null else null


## Writes [param value] on the object [param root], relative to [param frame] as [method read] reads it. Returns false
## if the node is not there.
func write(root: Node, value: Variant, frame := Transform3D.IDENTITY) -> bool:
	if _placing and frame != Transform3D.IDENTITY:
		var spatial := root as Node3D
		spatial.transform = _local_of(spatial, value, frame)
		return true
	var node := root.get_node_or_null(_node_path)
	if node == null:
		return false
	node.set_indexed(_property_path, value)
	return true


## A value that places the root ([method is_placing]): [param value], relative to [param from], as [method read] would
## read it relative to [param to] once [method write] wrote it relative to [param from]. The object stays as it is.
func moved(root: Node, value: Variant, from: Transform3D, to: Transform3D) -> Variant:
	var spatial := root as Node3D
	return _value_at(to * _local_of(spatial, value, from), spatial.rotation_order)


## Whether the property places the object's root ([code]position[/code], [code]transform[/code]...): a copy gets it
## before it enters the tree, the rest when it has entered.
func is_placing() -> bool:
	return _placing


# The value of a placing property of a Node3D placed at [param place], as the node gives it.
func _value_at(place: Transform3D, order: EulerOrder) -> Variant:
	var value: Variant = _part_of(StringName(path.get_subname(0)), place, order)
	for index in range(1, path.get_subname_count()):
		value = value[StringName(path.get_subname(index))]
	return value


# The transform of [param spatial] that puts [param value] where [param frame] places it; the rest of its place stays.
func _local_of(spatial: Node3D, value: Variant, frame: Transform3D) -> Transform3D:
	var place := frame * spatial.transform
	var name := StringName(path.get_subname(0))
	if path.get_subname_count() > 1:
		value = _set_in(_part_of(name, place, spatial.rotation_order), 1, value)
	return frame.affine_inverse() * _with_part(name, place, value, spatial.rotation_order)


# The value [param name] of a Node3D placed at [param place], as the node gives it.
static func _part_of(name: StringName, place: Transform3D, order: EulerOrder) -> Variant:
	match name:
		&"position":
			return place.origin
		&"rotation", &"rotation_degrees":
			var rotation := place.basis.orthonormalized()
			if rotation.determinant() < 0.0:
				rotation = rotation.scaled(-Vector3.ONE)
			var euler := rotation.get_euler(order)
			if name == &"rotation":
				return euler
			return Vector3(rad_to_deg(euler.x), rad_to_deg(euler.y), rad_to_deg(euler.z))
		&"quaternion":
			return place.basis.get_rotation_quaternion()
		&"basis":
			return place.basis
		&"scale":
			return place.basis.get_scale()
	return place


# [param place] with its value [param name] set to [param value], as the node sets it: a rotation keeps the scale.
static func _with_part(name: StringName, place: Transform3D, value: Variant, order: EulerOrder) -> Transform3D:
	var scale := place.basis.get_scale()
	match name:
		&"position":
			place.origin = value
		&"rotation":
			place.basis = Basis.from_euler(value, order).scaled_local(scale)
		&"rotation_degrees":
			var degrees: Vector3 = value
			place.basis = Basis.from_euler(Vector3(deg_to_rad(degrees.x), deg_to_rad(degrees.y), deg_to_rad(degrees.z)),
					order).scaled_local(scale)
		&"quaternion":
			place.basis = Basis(value as Quaternion).scaled_local(scale)
		&"basis":
			place.basis = value
		&"scale":
			place.basis = Basis(place.basis.get_rotation_quaternion()).scaled_local(value)
		_:
			place = value
	return place


# [param container] with its part at the subnames of the path from [param at] set to [param value].
func _set_in(container: Variant, at: int, value: Variant) -> Variant:
	if at == path.get_subname_count():
		return value
	var name := StringName(path.get_subname(at))
	container[name] = _set_in(container[name], at + 1, value)
	return container


## Whether the object [param root] may take [param value] as a player's choice ([member choice]): its numbers are
## finite, and a number is within the range of the property's [annotation @export_range], if it has one. False if the
## node is not there.
func allows(root: Node, value: Variant) -> bool:
	var holder: Variant = root.get_node_or_null(_node_path)
	if holder == null or not _finite(value):
		return false
	var last := path.get_subname_count() - 1
	for index in last:
		holder = (holder as Object).get(StringName(path.get_subname(index)))
		# A part of a value, such as an axis of a vector, has no range of its own.
		if not holder is Object:
			return true
	var name := StringName(path.get_subname(last))
	for entry: Dictionary in (holder as Object).get_property_list():
		if entry.name == name:
			return entry.hint != PROPERTY_HINT_RANGE or _in_range(value, entry.hint_string)
	return true


## The resources on the path from the object [param root] ([code]^"Mover:settings:speed"[/code]: the mover's
## settings) become the object's own copies, as a value the network writes must be the object's alone: copies of one
## scene share its resources. [param done] holds the copies made for the object, so that none is copied twice.
func own_resources(root: Node, done: Dictionary) -> void:
	var holder: Variant = root.get_node_or_null(_node_path)
	for index in path.get_subname_count() - 1:
		if not holder is Object:
			return
		var name := StringName(path.get_subname(index))
		var value: Variant = (holder as Object).get(name)
		if value is Resource and not done.has((value as Resource).get_instance_id()):
			var resource := (value as Resource).duplicate()
			done[resource.get_instance_id()] = true
			(holder as Object).set(name, resource)
		holder = (holder as Object).get(name)


# Whether the numbers of [param value] are finite.
static func _finite(value: Variant) -> bool:
	match typeof(value):
		TYPE_FLOAT:
			return is_finite(value)
		TYPE_VECTOR2, TYPE_VECTOR3, TYPE_VECTOR4, TYPE_QUATERNION, TYPE_BASIS, TYPE_TRANSFORM3D:
			return value.is_finite()
		TYPE_COLOR:
			var color: Color = value
			return is_finite(color.r) and is_finite(color.g) and is_finite(color.b) and is_finite(color.a)
	return true


# Whether the number [param value] is within the range [param hint] of an [annotation @export_range]:
# [code]"min,max[,step][,or_greater][,or_less]"[/code].
static func _in_range(value: Variant, hint: String) -> bool:
	var parts := hint.split(",")
	if not (value is float or value is int) or parts.size() < 2 or not parts[0].strip_edges().is_valid_float() \
			or not parts[1].strip_edges().is_valid_float():
		return true
	var words := PackedStringArray()
	for part in parts.slice(2):
		words.append(part.strip_edges())
	return (value >= parts[0].to_float() or words.has("or_less")) \
			and (value <= parts[1].to_float() or words.has("or_greater"))


## The period of a [constant Display.LINEAR] float on the object [param root]; 0 for none.
func period_on(root: Node) -> float:
	if period_method.is_empty():
		return period
	var node := root.get_node_or_null(_node_path)
	return float(node.call(period_method)) if node != null and node.has_method(period_method) else 0.0


## What is wrong with this property, one line each; empty if nothing.
func get_problems() -> PackedStringArray:
	var problems := PackedStringArray()
	if path.get_subname_count() == 0:
		problems.append("the path %s names no property; write it as ^\":name\" or ^\"Child:name\"." % path)
	elif _node_path == ^"." and path.get_subname(0).begins_with("global_"):
		problems.append("%s: the root's global values are not set outside the tree; use the local ones (the network"
				% path + " sends them relative to the root of the object's space).")
	if precision < 0.0 or period < 0.0 or poll_ticks < 0:
		problems.append("%s: precision, period and poll ticks are not below 0." % path)
	if (period > 0.0 or not period_method.is_empty()) and display != Display.LINEAR:
		problems.append("%s: a period is for LINEAR display only." % path)
	if period > 0.0 and not period_method.is_empty():
		problems.append("%s: a period and a period method at once." % path)
	if notify and audience == Audience.SPAWN:
		problems.append("%s: a property sent only when the object appears never changes; notify does nothing." % path)
	if choice and (_placing or audience == Audience.SPAWN or audience == Audience.OTHERS):
		problems.append("%s: a player's choice does not place the object and goes to its player: ALL or OWNER." % path)
	return problems


## What the server and its clients must have the same, as text.
func describe() -> String:
	return "%s/%d/%d/%s/%s/%s/%s" % [path, display, audience, precision, period, period_method, choice]
