class_name NetSchema
extends Resource
## What in a networked object is network state and how the object hears about its network life. A schema is data: a
## lever, a door or a chest needs no network code, only a schema in the game's [NetKinds] (objects the server makes
## during play) or [NetSchemaRegistry] (objects that lie in levels).
##
## The object hears about its network life only through the methods named here; others watch it through the signals
## of [NetWorld].

## Who sees the object.
enum Visibility {
	## The players whose objects are in the same space (level). Objects of a level space only.
	SPACE,
	## Only the player who owns the object, wherever its objects are. Objects of the global space only.
	OWNER,
	## Every player, wherever its objects are. Objects of the global space only.
	ALL,
}

## The properties that are network state.
@export var properties: Array[NetProperty] = []
## The state of an object too complex for a list of properties, such as a character, as its adapter writes and shows
## it; null for none. The properties go next to it, with the same version.
@export var codec: NetStateCodec
## How the input of the player who controls the object goes to the server ([method NetWorld.set_controlled]), as its
## adapter records and gives it; null for none: the object runs on the server without its player's input.
@export var input: NetInputSource
## Nodes of the object, from its root, that work on the server only (a brain, a route). The clients' copies lose them
## before they enter the tree; a node the player's game adopts must not have them ([method NetWorld.adopt]).
@export var server_only: Array[NodePath] = []
## Who sees the object.
@export var visibility := Visibility.SPACE
## How much sooner the object's state goes when a packet has no room for every waiting state: the time it has waited
## counts this many times. Every waiting state goes in time; 1 for most objects.
@export_range(0.1, 10.0, 0.1) var priority := 1.0
## The object's method called once when the object has entered the play, with its role
## ([enum NetWorld.Role]); empty for none. The objects of one batch are all in the tree by then.
@export var spawned_method := &""
## The object's method called once before the object leaves the play, with the reason ([StringName]); empty for none.
## Nothing comes after it.
@export var despawning_method := &""
## A copy's method called when a property marked [member NetProperty.notify] has changed, with its path
## ([NodePath]); empty for none.
@export var changed_method := &""
## A copy's method called when its role changes ([enum NetWorld.Role]): its player got or lost control of it, or its
## game began or stopped predicting it; empty for none.
@export var role_method := &""
## A copy's method called with the name ([StringName]) and the arguments ([Array]) of each event of the object
## ([method NetWorld.emit_event]); empty for none.
@export var event_method := &""


## A schema of [param property_paths].
static func of(property_paths: Array[NodePath], visible := Visibility.SPACE) -> NetSchema:
	var schema := NetSchema.new()
	for property_path in property_paths:
		schema.properties.append(NetProperty.of(property_path))
	schema.visibility = visible
	return schema


## The property at [param property_path], or null.
func find_property(property_path: NodePath) -> NetProperty:
	for property in properties:
		if property != null and property.path == property_path:
			return property
	return null


## What is wrong with this schema, one line each; empty if nothing.
func get_problems() -> PackedStringArray:
	var problems := PackedStringArray()
	var seen := {}
	for property in properties:
		if property == null:
			problems.append("an empty property.")
			continue
		problems.append_array(property.get_problems())
		if seen.has(property.path):
			problems.append("the property %s twice." % property.path)
		if property.choice and input == null:
			problems.append("%s: a player's choice needs the schema's input source." % property.path)
		seen[property.path] = true
	for node_path in server_only:
		if node_path.is_empty() or node_path.get_subname_count() > 0:
			problems.append("server_only %s must name a node of the object." % node_path)
	if priority <= 0.0:
		problems.append("priority must be above 0: the object's state would wait as long as any other waits.")
	if codec != null and codec.poll_ticks < 0:
		problems.append("the codec's poll ticks are not below 0.")
	return problems


## The longest read period ([member NetProperty.poll_ticks], [member NetStateCodec.poll_ticks]) of the values that
## copies blend between two states: the properties not shown as [constant NetProperty.Display.SNAP] or
## [constant NetProperty.Display.HOLD], and the codec's state. 1 if each is read every tick or when the object is
## marked dirty.
func get_blend_read_ticks() -> int:
	var longest := 1
	for property in properties:
		if property != null and property.display != NetProperty.Display.SNAP \
				and property.display != NetProperty.Display.HOLD:
			longest = maxi(longest, property.poll_ticks)
	if codec != null:
		longest = maxi(longest, codec.poll_ticks)
	return longest


## The object's methods that this schema names, without those that are empty.
func get_methods() -> Array[StringName]:
	var methods: Array[StringName] = []
	for method in [spawned_method, despawning_method, changed_method, role_method, event_method]:
		if not method.is_empty():
			methods.append(method)
	return methods


## What the server and its clients must have the same, as text: the properties, the codec, the input source and who
## sees the object.
func describe() -> String:
	var paths := PackedStringArray()
	for property in properties:
		paths.append(property.describe() if property != null else "")
	var nodes := PackedStringArray()
	for node_path in server_only:
		nodes.append(str(node_path))
	return "%d|%s|%s|%s|%s" % [visibility, ",".join(paths), ",".join(nodes), codec.describe() if codec != null else "",
			input.describe() if input != null else ""]
