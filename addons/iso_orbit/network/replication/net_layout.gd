class_name NetLayout
extends RefCounted
## The value types of one networked object's properties, read from the object, and the work that needs them: reading
## the object's state, writing it for one player, reading it back and blending two states for display. Objects of
## one kind share a layout; a level object has its own.
##
## An object's values are those of its properties in their order, then, if its schema has a codec
## ([member NetSchema.codec]), the codec's state: [member types] covers the properties alone.

## The most bytes of an object's state for one player.
const MAX_STATE_BYTES := 1000

## The object's schema.
var schema: NetSchema
## The type of each property's value, in the order of [member NetSchema.properties].
var types := PackedInt32Array()
## The schema's codec, whose state follows the properties' values; null for none.
var codec: NetStateCodec
## A 16-bit hash of the schema and the types: a client checks a spawned object's against its own.
var check := 0
## The places of the player's choices among the properties ([member NetProperty.choice]), in their order.
var choices := PackedInt32Array()

# The properties read every tick, those read every so many ticks, and their periods ([member NetProperty.poll_ticks]).
var _every := PackedInt32Array()
var _periodic := PackedInt32Array()
var _periods := PackedInt32Array()
# How many ticks apart the server reads each value, the codec's state last: 1 for every tick or only when marked dirty.
var _read_ticks := PackedInt32Array()


## The layout of [param node] with [param schema], read from the values the node has now. Null, with a line in
## [param problems] for each, if a property's node is missing, its value cannot be sent or shown as the schema says, or
## the codec reads no state from the node.
static func of(schema: NetSchema, node: Node, problems: PackedStringArray) -> NetLayout:
	var layout := NetLayout.new()
	layout.schema = schema
	layout.codec = schema.codec
	var found := problems.size()
	if layout.codec != null and layout.codec.capture(node, Transform3D.IDENTITY) == null:
		problems.append("%s: its codec reads no state from it." % node.name)
	for property in schema.properties:
		var value: Variant = property.read(node)
		var type := typeof(value)
		if value == null:
			problems.append("%s: %s has no value there." % [node.name, property.path])
			continue
		var problem := NetCodec.check(property.display, type)
		if not problem.is_empty():
			problems.append("%s: %s: %s" % [node.name, property.path, problem])
		if property.poll_ticks == 1:
			layout._every.append(layout.types.size())
		elif property.poll_ticks > 1:
			layout._periodic.append(layout.types.size())
			layout._periods.append(property.poll_ticks)
		layout._read_ticks.append(maxi(property.poll_ticks, 1))
		if property.choice:
			layout.choices.append(layout.types.size())
		layout.types.append(type)
	if problems.size() > found:
		return null
	if layout.codec != null:
		layout._read_ticks.append(maxi(layout.codec.poll_ticks, 1))
	var hashing := HashingContext.new()
	hashing.start(HashingContext.HASH_SHA256)
	hashing.update((schema.describe() + "|" + layout.describe()).to_utf8_buffer())
	layout.check = hashing.finish().decode_u16(0)
	return layout


## The types as text, for a level's manifest.
func describe() -> String:
	var names := PackedStringArray()
	for type in types:
		names.append(str(type))
	return ",".join(names)


## The object's values as the other side reads them, in the order of the properties, then the codec's state; a
## property whose node is gone gives its type's zero value. [param frame] is where the object's parent is in its space
## ([method frame_of]).
func read(node: Node, frame := Transform3D.IDENTITY) -> Array:
	var values := []
	values.resize(types.size() + (1 if codec != null else 0))
	for index in types.size():
		var property := schema.properties[index]
		values[index] = NetCodec.quantize(types[index], property.read(node, frame), property.precision)
	if codec != null:
		values[-1] = codec.capture(node, frame)
	return values


## Whether values of [method read] differ as the stream sends them.
func differs(first: Array, second: Array) -> bool:
	if first.size() != second.size():
		return true
	for index in types.size():
		if first[index] != second[index]:
			return true
	return codec != null and codec.differs(first[-1], second[-1])


## Whether a property or the codec's state is read at [param phase]: the tick, shifted by the object so that objects of
## one kind are read in different ticks ([member NetProperty.poll_ticks], [member NetStateCodec.poll_ticks]).
func is_due(phase: int) -> bool:
	if not _every.is_empty() or _codec_due(phase):
		return true
	for index in _periodic.size():
		if phase % _periods[index] == 0:
			return true
	return false


## Reads into [param values], as [method read] gives them, the properties and the codec's state that are read at
## [param phase] (see [method is_due]). Returns whether one of them changed.
func read_due(node: Node, frame: Transform3D, values: Array, phase: int) -> bool:
	var changed := false
	for index in _every:
		changed = _read_into(node, frame, values, index) or changed
	for at in _periodic.size():
		if phase % _periods[at] == 0:
			changed = _read_into(node, frame, values, _periodic[at]) or changed
	if _codec_due(phase):
		var state: Variant = codec.capture(node, frame)
		if codec.differs(state, values[-1]):
			values[-1] = state
			changed = true
	return changed


## The longest read period ([member NetProperty.poll_ticks], [member NetStateCodec.poll_ticks]) of the values that
## differ between [param before] and [param after], values of [method read_state] with those not sent taken from the
## state before; 1 if none differs. The server had read each changed value as in [param before] at most that many
## ticks before it read [param after]: a value read every tick, or marked dirty when the game changes it, counts as 1.
func read_gap(before: Array, after: Array) -> int:
	var gap := 1
	for index in mini(_read_ticks.size(), mini(before.size(), after.size())):
		if _read_ticks[index] > gap and before[index] != after[index]:
			gap = _read_ticks[index]
	return gap


func _codec_due(phase: int) -> bool:
	return codec != null and (codec.poll_ticks == 1 or codec.poll_ticks > 1 and phase % codec.poll_ticks == 0)


func _read_into(node: Node, frame: Transform3D, values: Array, index: int) -> bool:
	var property := schema.properties[index]
	var value: Variant = NetCodec.quantize(types[index], property.read(node, frame), property.precision)
	if value == values[index]:
		return false
	values[index] = value
	return true


## Where the parent of [param node] is relative to [param space_root]: what takes the node's own transform to one
## relative to the root of its space. The identity for a node right under the root, a top-level one or one whose
## parent is no 3D node: its own transform is that already.
static func frame_of(node: Node, space_root: Node) -> Transform3D:
	var frame := Transform3D.IDENTITY
	if not node is Node3D or (node as Node3D).top_level:
		return frame
	var parent := node.get_parent()
	while parent != null and parent != space_root and parent is Node3D:
		var spatial := parent as Node3D
		frame = spatial.transform * frame
		if spatial.top_level:
			break
		parent = parent.get_parent()
	return frame


## Where the 3D object [param node] is relative to [param space_root]: its own transform there.
static func place_of(node: Node3D, space_root: Node) -> Transform3D:
	return frame_of(node, space_root) * node.transform


## Whether the property at [param index] goes to a player: its owner ([param owner_view]) or another one, when the
## object appears ([param appearing]) or later. The codec's state, after the properties, goes to every player: the
## codec writes the part each one gets.
func is_sent(index: int, owner_view: bool, appearing: bool) -> bool:
	if index >= types.size():
		return true
	match schema.properties[index].audience:
		NetProperty.Audience.OWNER:
			return owner_view
		NetProperty.Audience.OTHERS:
			return not owner_view
		NetProperty.Audience.SPAWN:
			return appearing
	return true


## Writes the values that go to one player (see [method is_sent]), then the codec's state for that player.
func write(buffer: StreamPeerBuffer, values: Array, owner_view: bool, appearing: bool) -> void:
	for index in types.size():
		if is_sent(index, owner_view, appearing):
			NetCodec.write(buffer, types[index], values[index], schema.properties[index].precision)
	if codec != null:
		codec.write(buffer, values[-1], owner_view)


## Values written by [method write] with the same [param owner_view] and [param appearing]; those not sent are null.
## [member NetReader.failed] if they cannot be read.
func read_state(reader: NetReader, owner_view: bool, appearing: bool) -> Array:
	var values := []
	values.resize(types.size() + (1 if codec != null else 0))
	for index in types.size():
		if is_sent(index, owner_view, appearing):
			values[index] = NetCodec.read(reader, types[index], schema.properties[index].precision)
	if codec != null and not reader.failed:
		values[-1] = codec.read(reader, owner_view)
		if values[-1] == null:
			reader.fail()
	return values


## Whether values of [method read_state] for a player, the owner ([param owner_view]) or another one, are the same as
## the stream sends them. Only the values sent in both are compared: one that goes only when the object appears, or
## only to its owner or to the others, is no difference where the other state lacks it.
func same(first: Array, second: Array, owner_view: bool) -> bool:
	if first.size() != second.size():
		return false
	for index in types.size():
		if first[index] != null and second[index] != null \
				and not NetCodec.equal(types[index], first[index], second[index]):
			return false
	return codec == null or not codec.differs_for(first[-1], second[-1], owner_view)


## The state between [param from] and [param to] at [param weight], each property as it is shown, the codec's state as
## the codec blends it; [param node] gives the periods that depend on the object. A value missing from either stays as
## in [param from].
func blend(from: Array, to: Array, weight: float, node: Node) -> Array:
	var values := from.duplicate()
	for index in types.size():
		if from[index] == null or to[index] == null:
			continue
		var property := schema.properties[index]
		values[index] = NetCodec.blend(property.display, types[index], from[index], to[index], weight,
				property.period_on(node) if property.display == NetProperty.Display.LINEAR else 0.0)
	if codec != null and from[-1] != null and to[-1] != null:
		values[-1] = codec.interpolate(from[-1], to[-1], weight)
	return values
