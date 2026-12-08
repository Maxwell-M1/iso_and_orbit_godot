class_name NetWorld
extends Node
## The networked objects of a [NetSession] and their life: what they are, where they are, who owns them. Every session
## has one ([member NetSession.world]); it lives and ends with the session.
##
## The server's game asks for changes: [method spawn], [method despawn], [method set_owner_slot],
## [method set_controlled], [method set_in_transit], [method move_to_space], [method set_carrier],
## [method remove_space]. A request is checked when it is made and done in the world's next apply phase: on
## [signal SceneTree.physics_frame] right after the session's own phases, and at the end of the tick, before the session
## sends. So whatever the game's code does from inside a notification (another request, a stop, a free), the world is
## never in the middle of a change: requests made then are done in the next round of the same phase.
##
## An object hears about its network life only through the methods its [NetSchema] names:
## [member NetSchema.spawned_method] once it is in play, [member NetSchema.despawning_method] once before it leaves;
## every object of one batch is in the tree before any of them hears. Others watch the objects through the signals of
## this world, which come in the apply phases only.
##
## A value the network writes is the object's alone: the resources on the paths of a copy's properties, and of the
## server's object's choices ([member NetProperty.choice]), become the object's own copies before it enters the tree,
## and those of an adopted node when it is adopted ([method adopt]).
##
## An object of a level is registered with its level ([method add_space]); an object made during play comes from a
## kind ([NetKinds]). Its life lasts from spawn to despawn: taking it out of the tree and putting it back does not end
## it. Free networked objects with [method despawn]: an object freed otherwise leaves its record at once with a
## warning, and nothing hears about it. [method Node.queue_free] on the server between the session's first phase and
## the end of the tick counts as a despawn with the reason [constant FREED].

## [param node] is in play. Comes after the object's own [member NetSchema.spawned_method].
signal object_spawned(node: Node)
## [param node] leaves the play for [param reason]. Comes after the object's own [member NetSchema.despawning_method];
## the node is freed after it, unless it belongs to a level that goes away.
signal object_despawning(node: Node, reason: StringName)
## [param node] has another owner; [param previous_owner] is the slot before, 0 for the server.
signal owner_changed(node: Node, previous_owner: int)
## [param node] is in another space now.
signal space_changed(node: Node, previous: NetSpace)
## The objects of [param space] are in play.
signal space_activated(space: NetSpace)
## [param space] is gone; its objects have left the play. On a client also a level it has let go.
signal space_removed(space: NetSpace)
## Client: the event [param event_name] of the copy [param node] with [param args] ([method emit_event]). Comes after
## the object's own [member NetSchema.event_method].
signal object_event(node: Node, event_name: StringName, args: Array)
## Client: the event [param event_name] of [param space] with [param args], at [param at] (a [Vector3]) or null
## without a place ([method emit_space_event]).
signal space_event(space: NetSpace, event_name: StringName, args: Array, at: Variant)
## Client: the player's controlled objects are in the level [param space] now: load it and describe it
## ([method describe_space]).
signal space_announced(space: NetSpace)
## Client: everything the described level [param space] had has come: put its root in the tree now. The copies of the
## level the player was in have left just before ([constant SPACE_LEFT]).
signal space_synced(space: NetSpace)
## Server: the client of [param slot] has everything the level [param space] had when it came into its view, and has
## said so: it puts the level in place now. Comes once for each description of the level the client holds.
signal slot_space_synced(slot: PlayerSlot, space: NetSpace)
## Client: the player's choice of [param path] for its object [param node] ([member NetProperty.choice]) was not
## taken: the server or the property refused it, and the property is back at [param value], the server's or the
## player's choice before it, still on its way.
signal choice_refused(node: Node, path: NodePath, value: Variant)

## How an object takes part on this peer.
enum Role {
	## The server: the object is simulated here.
	AUTHORITY,
	## The owner's client: the object runs at once from its player's input; the server corrects it.
	PREDICTED,
	## The owner's client without prediction: the object shows the server's state; the input goes to the server.
	CONTROLLED,
	## Other clients: the object shows the server's state.
	OBSERVER,
}

## The reason of a [method despawn] without one.
const DESPAWNED := &"despawned"
## The reason of an object that was queued for deletion by [method Node.queue_free].
const FREED := &"freed"
## The reason of the objects of a space that goes away.
const SPACE_REMOVED := &"space_removed"
## The reason of every object when the session ends.
const SESSION_ENDED := &"session_ended"
## Client: the reason of a copy whose object went out of the player's view.
const OUT_OF_VIEW := &"out_of_view"
## Client: the reason of a copy whose object was taken out of the tree on the server.
const DETACHED := &"detached"
## Client: the reason of the copies of a level the player has left.
const SPACE_LEFT := &"space_left"
## Client: the reason of a copy that gives back the game's node it took ([method adopt]): the game let it go
## ([method release]), or the object got another owner. A copy of its own comes in its place.
const RELEASED := &"released"
## How many rounds one apply phase does at most: requests made in the last round wait for the next phase.
const MAX_ROUNDS := 16
## The most carriers above an object ([method set_carrier]): a passenger, its carrier, that one's carrier and so on.
const MAX_CARRIERS := 4

## The global space: objects without a place in the world; null while the session does not run.
var global_space: NetSpace

enum _Side {
	NONE,
	SERVER,
	CLIENT,
}

var _session: NetSession
var _side := _Side.NONE
var _kinds: NetKinds
var _schemas: NetSchemaRegistry
# The kinds' names in the order of their numbers in the stream, and the layout of each kind.
var _kind_names: Array[StringName] = []
var _kind_layouts := {}
# Client: the schemas warned of for a read period too long for the display delay, once each.
var _slow_schemas := {}
var _server_stream: NetServerStream
var _client_stream: NetClientStream
var _global_root: Node
# Records by object number, object numbers by node instance id.
var _records := {}
var _ids_by_node := {}
# Spaces by number, by root instance id, and the watch on each level root.
var _spaces := {}
var _space_by_root := {}
var _space_watches := {}
var _queue: Array[Request] = []
# Objects that left or entered the tree since the last apply round: the next round checks where they are.
var _moved := {}
# Records of objects freed by hand, warned about in the next apply phase unless their level root went with them.
var _freed: Array[Record] = []
var _operations: Array[NetOperation] = []
# Client: the game's nodes that copies take, by kind ([method adopt]).
var _adoptions := {}
var _next_id := 1
var _next_space_id := 1
var _tearing_down := false
# How deep the world is in calling the game's code: a notification, a placement, a signal.
var _notifying := 0
# Rounds that started while the game's code was running: must stay 0.
var _rounds_in_notification := 0


## A networked object: what the world knows of it.
class Record:
	enum State {
		## A spawn waits for the apply phase, or the object's level is not active yet.
		PENDING,
		## In play.
		ACTIVE,
		## A despawn was asked for.
		LEAVING,
	}

	var id := 0
	var node: Node
	var node_id := 0
	var label := ""
	var schema: NetSchema
	var kind := &""
	var authored := false
	var space: NetSpace
	var owner := 0
	var epoch := 1
	var controlled := false
	# Server: on its way to another level ([method NetWorld.set_in_transit]).
	var in_transit := false
	var state := State.PENDING
	# The object heard spawned; heard despawning.
	var notified := false
	var done := false
	# Out of the tree, or in it under no space.
	var detached := false
	var watch: Watch
	var on_tree_changed := Callable()
	var at := Transform3D.IDENTITY
	var params := {}
	# Server: values of the schema's properties and its codec's state in the level's scene file (version 0).
	var authored_state: Array = []
	var layout: NetLayout
	# Server: the values as the clients read them, their version, the tick it last grew, the jump counter, and the
	# tick the object came into play or last moved. The version grows only in NetServerStream.prepare, at most once a
	# tick, so that a client knows from the versions whether it missed a state (see NetCopy.add_state).
	var values: Array = []
	var version := 0
	var changed := 0
	var jumps := 0
	var entered := 0
	# Server: the next prepare reads all the values, not only those due ([member NetProperty.poll_ticks]).
	var dirty := false
	# Server: what decides who sees the object and what they must hear of it besides its values, as the last prepare
	# found it (NetServerStream._view_key).
	var view_key := Vector4i.ZERO
	# Server: the number of the object it rides on ([method NetWorld.set_carrier]), 0 for none.
	var carrier := 0
	# Client: the copy's own part, and the game's node it took ([method NetWorld.adopt]), or null.
	var copy: NetCopy
	var adoption: Adoption


## A change asked for, done in the next apply round.
class Request:
	enum Type {
		SPAWN,
		DESPAWN,
		OWNER,
		CONTROLLED,
		MOVE,
		REMOVE_SPACE,
		CARRIER,
		TRANSIT,
	}

	var type := Type.SPAWN
	var id := 0
	var reason := &""
	var owner := 0
	var on := false
	var space: NetSpace
	var at := Transform3D.IDENTITY
	var carrier := 0


## The networked objects of a level in tree order, with their schemas and layouts, and the hash of the list.
class Manifest:
	var nodes: Array[Node] = []
	var schemas: Array[NetSchema] = []
	var layouts: Array[NetLayout] = []
	var paths := PackedStringArray()
	var hash := 0


## Client: a node of the game that a copy of its kind takes ([method adopt]).
class Adoption:
	var kind := &""
	var node: Node
	var watch: Watch
	## The game let go of it ([method release]): done in the next apply phase.
	var released := false
	## Parked: no copy in play has it. What it had before: visible, its process mode, and of each collision object in
	## it [path from the node, layer, mask].
	var parked := false
	var visible := true
	var process_mode := Node.PROCESS_MODE_INHERIT
	var layers: Array = []


## An internal child of a networked object or a space root: tells the world when its parent is freed.
class Watch:
	extends Node
	var on_freed := Callable()

	func _notification(what: int) -> void:
		if what == NOTIFICATION_PREDELETE and on_freed.is_valid():
			on_freed.call()


func _init() -> void:
	_global_root = Node.new()
	_global_root.name = &"Global"
	# The session runs while the tree is paused; the objects of the global space must not.
	_global_root.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(_global_root, false, Node.INTERNAL_MODE_BACK)


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:
		# A stopped world can be started again, but a destroyed one cannot use the game's nodes.
		for adoption: Adoption in _adoptions.values():
			_end_adoption(adoption)


# --- Requests ---


## Server: makes an object of [param kind] in [param space], at [param at] (its transform there; only for a
## [Node3D] root), with [param params] (values of properties of the kind's schema, by path) and owned by the slot
## [param owner] (0: the server). Returns the node outside the tree, with its number already given ([method get_id]),
## or null with an error. It enters the tree in the next apply phase: its transform is set before, the parameters
## when the root has entered and before any [method Node._ready].
func spawn(kind: StringName, space: NetSpace, at := Transform3D.IDENTITY, params := {}, owner := 0) -> Node:
	if not _can_change("spawn"):
		return null
	var found := _kinds.find(kind)
	if found == null or found.scene == null or found.schema == null:
		push_error("NetWorld: spawn: there is no kind %s." % kind)
		return null
	if not _can_enter(found.schema, space, "spawn %s" % kind) or not _is_slot(owner, "spawn %s" % kind):
		return null
	var values := {}
	for key: Variant in params:
		var property_path := NodePath(str(key))
		if found.schema.find_property(property_path) == null:
			push_error("NetWorld: spawn %s: its schema has no property %s." % [kind, property_path])
			return null
		values[property_path] = params[key]
	var node := found.scene.instantiate()
	if not node is Node3D and at != Transform3D.IDENTITY:
		node.free()
		push_error("NetWorld: spawn %s: its root is not a Node3D and takes no transform." % kind)
		return null
	var layout := _layout_of_kind(kind, node)
	if layout == null or not _fits_state(layout, node, "spawn %s" % kind, values):
		node.free()
		return null
	_run_as(found.schema, node, NetStateCodec.Run.ITSELF)
	var record := _add_record(_next_id, node, found.schema, space)
	_next_id += 1
	record.kind = kind
	record.layout = layout
	record.owner = owner
	record.at = at
	record.params = values
	_request(Request.Type.SPAWN, record.id)
	return node


## Server: takes [param node] out of play for [param reason]. [method find] no longer finds it at once; in the next
## apply phase it hears [member NetSchema.despawning_method], [signal object_despawning] comes and it is freed. The
## networked objects inside it hear the same after it and go with it. An object whose spawn has not been done yet is
## freed without any notification, as if it never was.
func despawn(node: Node, reason := DESPAWNED) -> Error:
	if not _can_change("despawn"):
		return ERR_UNAVAILABLE
	var record := _record_of(node)
	if record == null:
		push_error("NetWorld: despawn: %s is not a networked object of this world." % node)
		return ERR_DOES_NOT_EXIST
	if record.state != Record.State.LEAVING:
		_leave(record, reason)
	return OK


## Server: gives [param node] to the slot [param slot_id] (0: the server). The object's epoch grows and it is no
## longer controlled ([method set_controlled]) nor in transit ([method set_in_transit]); each player who sees it gets
## its state again, with the values that go to its owner or to the other players ([member NetProperty.audience]). For
## an object whose spawn has not been done yet, the spawn just takes the new owner; a level object not in play yet takes
## it at once.
func set_owner_slot(node: Node, slot_id: int) -> Error:
	var record := _changeable(node, "set_owner_slot")
	if record == null:
		return ERR_UNAVAILABLE
	if not _is_slot(slot_id, "set_owner_slot"):
		return ERR_INVALID_PARAMETER
	if record.state == Record.State.PENDING:
		if record.owner != slot_id:
			record.owner = slot_id
			_set_controlled(record, false)
			record.in_transit = false
			# The first epoch of a level object is the level as made, without an owner: the clients' copies have it.
			if record.authored:
				record.epoch += 1
		return OK
	var request := _request(Request.Type.OWNER, record.id)
	request.owner = slot_id
	return OK


## Server: sets whether the owner's player controls [param node], that is, sends input for it. A player may control
## several objects (a vehicle and its driver); an object of the server cannot be controlled.
func set_controlled(node: Node, controlled := true) -> Error:
	var record := _changeable(node, "set_controlled")
	if record == null:
		return ERR_UNAVAILABLE
	if record.state == Record.State.PENDING:
		if controlled and record.owner == 0:
			push_error("NetWorld: set_controlled: %s has no owner; give it one first." % record.label)
			return ERR_INVALID_PARAMETER
		_set_controlled(record, controlled)
		return OK
	var request := _request(Request.Type.CONTROLLED, record.id)
	request.on = controlled
	return OK


## Server: sets whether [param node], an object its player controls, is on its way to another level. While it is, it
## runs with no input: what its input kept going stops once ([method NetInputSource.neutral]) and its ticks go on, the
## frames of its player are taken and dropped, and the player's commands for it run as they come. The player's game
## hears it ([method is_in_transit]): it makes no frames for the object and shows it as the server's until the flag
## goes, then predicts it again from the server's state. What else the flag means (the object cannot be hurt, is no
## target) is the game's. A new owner ends it.
func set_in_transit(node: Node, on := true) -> Error:
	var record := _changeable(node, "set_in_transit")
	if record == null:
		return ERR_UNAVAILABLE
	if record.state == Record.State.PENDING:
		record.in_transit = on
		return OK
	var request := _request(Request.Type.TRANSIT, record.id)
	request.on = on
	return OK


## Server: moves [param node], an object made during play, into [param space] at [param at] (its transform there). In
## the apply phase the space's [member NetSpace.placement] puts it in place, with the basis its codec gives
## ([method NetStateCodec.placement_basis]), the codec puts it at [param at] ([method NetStateCodec.place]: a character
## by its teleport) and its epoch grows; the networked objects inside it made during play move with it. For an object
## whose spawn has not been done yet, the spawn just goes there. An object of a level stays in its level: a client makes
## its copy from its own level, so take it out with [method despawn] and spawn an object of a kind in the other space
## instead.
func move_to_space(node: Node, space: NetSpace, at := Transform3D.IDENTITY) -> Error:
	var record := _changeable(node, "move_to_space")
	if record == null:
		return ERR_UNAVAILABLE
	if record.authored:
		push_error("NetWorld: move %s: an object of a level stays in its level; despawn it and spawn a kind instead."
				% record.label)
		return ERR_INVALID_PARAMETER
	if not _can_enter(record.schema, space, "move %s" % record.label):
		return ERR_INVALID_PARAMETER
	if not record.node is Node3D and at != Transform3D.IDENTITY:
		push_error("NetWorld: move %s: its root is not a Node3D and takes no transform." % record.label)
		return ERR_INVALID_PARAMETER
	if record.state == Record.State.PENDING:
		record.space = space
		record.at = at
		return OK
	var request := _request(Request.Type.MOVE, record.id)
	request.space = space
	request.at = at
	return OK


## Server: registers [param root], a level, as a space and numbers its networked objects (those with a schema in
## [member NetSession.schemas]) in tree order. Call it before the level enters the tree: its objects come into play in
## the first apply phase after the root is in the tree and ready. [param key] tells the clients what the level is;
## by default, its scene. The clients make their copies of the level from its scene file, so the objects start from
## it (version 0): the server makes one instance of the scene here to read it, and whatever the game has changed in
## the level, before this call too, goes to the clients. A level without a scene file sends each client the whole
## state of its objects. Returns the space, or null with an error.
func add_space(root: Node, key := "") -> NetSpace:
	if not _can_change("add_space"):
		return null
	if root == null or _space_of_node(root, true) != null or _record_of(root) != null:
		push_error("NetWorld: add_space: %s is a space already, lies in one or is a networked object." % root)
		return null
	for other: NetSpace in _spaces.values():
		if root.is_ancestor_of(other.root):
			push_error("NetWorld: add_space: %s holds the space %d." % [root, other.id])
			return null
	var manifest := _describe_level(root, "add_space")
	var space := NetSpace.new()
	space.id = _next_space_id
	_next_space_id += 1
	space.key = key if not key.is_empty() else root.scene_file_path
	space.range_start = _next_id
	space.count = manifest.nodes.size()
	space.manifest_hash = manifest.hash
	_next_id += space.count
	_hold_level(space, root, manifest)
	return space


## Server: takes [param space] away in the next apply phase: its objects hear [member NetSchema.despawning_method] and
## leave the play, then [signal space_removed] comes. The nodes stay where they are: the level's owner frees it. A root
## freed before that apply phase takes its objects out of the play at once, without notifications or a warning.
func remove_space(space: NetSpace) -> Error:
	if not _can_change("remove_space"):
		return ERR_UNAVAILABLE
	if space == null or space.is_global() or _spaces.get(space.id) != space:
		push_error("NetWorld: remove_space: not a level space of this world.")
		return ERR_INVALID_PARAMETER
	if space.state != NetSpace.State.REMOVING:
		space.state = NetSpace.State.REMOVING
		var request := _request(Request.Type.REMOVE_SPACE)
		request.space = space
	return OK


## Server: starts a long piece of work for the slot [param slot_id] (0: none) and the object [param node] (null:
## none), which must end within [param timeout] seconds of session time (0: no deadline). See [NetOperation].
func start_operation(slot_id := 0, node: Node = null, timeout := 0.0) -> NetOperation:
	if not _can_change("start_operation") or not _is_slot(slot_id, "start_operation"):
		return null
	var operation := NetOperation.new()
	operation.slot_id = slot_id
	if node != null:
		var record := _record_of(node)
		if record == null or record.state == Record.State.LEAVING:
			push_error("NetWorld: start_operation: %s is not in play." % node)
			return null
		operation.object_id = record.id
		operation.object_epoch = record.epoch
	if timeout > 0.0:
		operation.deadline = _session.get_tick() + ceili(timeout * Engine.physics_ticks_per_second)
	_operations.append(operation)
	return operation


## Server: the object [param node] moved without passing the way between (a teleport): copies put it in place at once
## instead of sliding there. [method move_to_space] does this by itself.
func mark_teleported(node: Node) -> Error:
	var record := _changeable(node, "mark_teleported")
	if record == null:
		return ERR_UNAVAILABLE
	record.jumps += 1
	return OK


## Server: the game changed a value of [param node] that the server reads seldom or never by itself
## ([member NetProperty.poll_ticks]): the next tick reads all its values, and its players get them if they changed.
func mark_dirty(node: Node) -> Error:
	var record := _changeable(node, "mark_dirty")
	if record == null:
		return ERR_UNAVAILABLE
	record.dirty = true
	return OK


## Server: puts [param node] on [param carrier], or takes it off with null. While it rides, its place goes to the
## clients relative to the carrier, so that its copy keeps to the carrier's copy without lag: a passenger of a lift, a
## crate on a cart. Moving it along is the game's part (a child node, physics); this changes how its place is sent.
## Both must be networked [Node3D] objects of the same level space, and a chain of carriers has no loop and at most
## [constant MAX_CARRIERS] links. Done in the next apply phase; on an object whose spawn has not been done yet, at once.
## Across a change of carrier a copy is blended where it is in the space, without a jump. A passenger is taken off
## when its carrier leaves the play or the tree, or when either goes into another space: it stays where it is.
func set_carrier(node: Node, carrier: Node) -> Error:
	var record := _changeable(node, "set_carrier")
	if record == null:
		return ERR_UNAVAILABLE
	var ridden: Record = null
	if carrier != null:
		ridden = _record_of(carrier)
		if ridden == null or ridden.state == Record.State.LEAVING:
			push_error("NetWorld: set_carrier %s: %s is not a networked object in play." % [record.label, carrier])
			return ERR_INVALID_PARAMETER
		var problem := _carrier_problem(record, ridden)
		if not problem.is_empty():
			push_error("NetWorld: set_carrier %s: %s" % [record.label, problem])
			return ERR_INVALID_PARAMETER
	var id := ridden.id if ridden != null else 0
	if record.state == Record.State.PENDING:
		record.carrier = id
		return OK
	var request := _request(Request.Type.CARRIER, record.id)
	request.carrier = id
	return OK


## Server: tells the clients that see [param node] of the event [param event_name] with [param args] (values of the
## types of [constant NetCodec.TYPES]): a sound, a flash, a line of speech. [param audience] picks who of them hears
## it; [param lifetime] is how many seconds after it happened it is still worth showing. A copy hears it at the
## display tick, before a despawn of the same tick; a client that never had the object hears it as an event of its
## space at its place.
func emit_event(node: Node, event_name: StringName, args := [], audience := NetEvent.Audience.ALL,
		lifetime := 1.0) -> Error:
	var record := _changeable(node, "emit_event")
	if record == null:
		return ERR_UNAVAILABLE
	var event := _event(event_name, args, lifetime, "emit_event")
	if event == null:
		return ERR_INVALID_PARAMETER
	event.object_id = record.id
	event.owner = record.owner
	event.audience = audience
	event.owner_only = record.schema.visibility == NetSchema.Visibility.OWNER
	event.space_id = record.space.id
	if record.node is Node3D:
		event.has_place = true
		event.place = (record.node as Node3D).global_position if record.node.is_inside_tree() else record.at.origin
	_server_stream.add_event(event)
	return OK


## Server: tells the clients that hold [param space] (the global space: every client) of the event [param event_name]
## with [param args], at the place [param at] (a [Vector3]) or without one (null). See [method emit_event].
func emit_space_event(space: NetSpace, event_name: StringName, args := [], at: Variant = null,
		lifetime := 1.0) -> Error:
	if not _can_change("emit_space_event"):
		return ERR_UNAVAILABLE
	if space == null or _spaces.get(space.id) != space or (at != null and not at is Vector3):
		push_error("NetWorld: emit_space_event: not a space of this world, or a place that is not a Vector3.")
		return ERR_INVALID_PARAMETER
	var event := _event(event_name, args, lifetime, "emit_space_event")
	if event == null:
		return ERR_INVALID_PARAMETER
	event.space_id = space.id
	if at != null:
		event.has_place = true
		event.place = at
	_server_stream.add_event(event)
	return OK


## Client: describes the level [param root] for the announced [param space] ([signal space_announced]): the root is
## the level's scene made on this client, not in the tree yet. Its networked objects are checked against the server's
## list, the parts that only the server has are freed, and the server starts sending the level's objects. When all
## have come, [signal space_synced] says to put the root in the tree. Returns an error, describing nothing, if the space
## is not the announced one or the level differs from the server's.
func describe_space(space: NetSpace, root: Node) -> Error:
	if _side != _Side.CLIENT or space == null or _spaces.get(space.id) != space or space.held \
			or space.state != NetSpace.State.PENDING or root == null or root.is_inside_tree() \
			or _space_by_root.has(root.get_instance_id()):
		push_error("NetWorld: describe_space: a client describes an announced space with a root outside the tree.")
		return ERR_INVALID_PARAMETER
	if space.id != _client_stream.get_announced():
		push_error("NetWorld: describe_space: the player follows another level now; %s is not needed." % space.key)
		return ERR_INVALID_PARAMETER
	var manifest := _describe_level(root, "describe_space")
	if manifest.hash != space.manifest_hash or manifest.nodes.size() != space.count:
		push_error("NetWorld: describe_space: the level %s differs from the server's: the two games are not the same"
				% space.key + " version.")
		return ERR_INVALID_DATA
	for index in manifest.nodes.size():
		for part_path in manifest.schemas[index].server_only:
			var part := manifest.nodes[index].get_node_or_null(part_path)
			if part != null:
				part.get_parent().remove_child(part)
				part.free()
	_hold_level(space, root, manifest)
	space.held = true
	space.hold = _client_stream.next_hold()
	return OK


## Client: lets go of [param space], a level it described, in the next apply phase: its copies hear
## [constant SPACE_LEFT] and leave, and the server stops sending it. The root stays where it is: the caller frees it.
## For a level that is no longer wanted before it is complete; the level the player was in goes by itself when the
## next one is complete. A level not in play yet may also just be freed: it is let go at once then, quietly, since none
## of its copies has been in play.
func release_space(space: NetSpace) -> Error:
	if _side != _Side.CLIENT or space == null or space.is_global() or _spaces.get(space.id) != space:
		push_error("NetWorld: release_space: not a level space of this client.")
		return ERR_INVALID_PARAMETER
	space.held = false
	_client_stream.release(space.id)
	return OK


## Client: the first copy of an object of [param kind] that this player owns takes [param node], a node of the game,
## in place of a new one: the player's own hero, with its camera and its input. The node stays where the game keeps it
## and must be in the tree then; the copy puts it where the server's object is, as a teleport. While no copy in play
## has it (before the first, after its object leaves, while its level loads), it is parked: hidden, not processed and
## without collisions; the next copy of the kind takes it again. Only the world parks it and gives back what it had:
## what the game changes on a parked node is set back, with a warning. [method release] ends this. The resources on
## the paths of the kind's properties become the node's own copies here, once: take them from the node after this
## call. A kind the session does not know, and a node that has a part only the server has
## ([member NetSchema.server_only]), are refused with an error.
func adopt(kind: StringName, node: Node) -> Error:
	if _side == _Side.SERVER:
		push_error("NetWorld: adopt: it is for a player's game; the server makes its own objects.")
		return ERR_UNAVAILABLE
	if node == null or _record_of(node) != null:
		push_error("NetWorld: adopt %s: %s is a networked object already." % [kind, node])
		return ERR_INVALID_PARAMETER
	for other: Adoption in _adoptions.values():
		if other.kind == kind or other.node == node:
			push_error("NetWorld: adopt %s: the kind or the node is adopted already; release() it first." % kind)
			return ERR_ALREADY_IN_USE
	var found := _session.kinds.find(kind) if _session.kinds != null else null
	if found == null or found.schema == null:
		push_error("NetWorld: adopt: there is no kind %s." % kind)
		return ERR_INVALID_PARAMETER
	# The game's node stays the game's: the world takes none of its parts away, and the player's game must not run
	# those that only the server runs.
	for part_path in found.schema.server_only:
		if node.has_node(part_path):
			push_error("NetWorld: adopt %s: %s has %s, a part only the server has; adopt a node without it."
					% [kind, node, part_path])
			return ERR_INVALID_PARAMETER
	_own_resources(found.schema, node, true)
	var adoption := Adoption.new()
	adoption.kind = kind
	adoption.node = node
	adoption.watch = Watch.new()
	adoption.watch.name = &"NetAdoption"
	adoption.watch.on_freed = _on_adopted_freed.bind(adoption)
	node.add_child(adoption.watch, false, Node.INTERNAL_MODE_BACK)
	_adoptions[kind] = adoption
	_park(adoption)
	return OK


## Client: copies of [param kind] take no node of the game any more ([method adopt]). In the next apply phase the copy
## that has it, if any, leaves the play ([constant RELEASED]) and a copy of its own comes in its place; the node gets
## back what it had when it was parked.
func release(kind: StringName) -> Error:
	var adoption: Adoption = _adoptions.get(kind)
	if adoption == null:
		push_error("NetWorld: release: the kind %s has no adopted node." % kind)
		return ERR_DOES_NOT_EXIST
	adoption.released = true
	if _side == _Side.NONE:
		_end_adoption(adoption)
	return OK


# --- Queries ---


## The object number [param id] in play, or null: an object whose despawn was asked for is not found.
func find(id: int) -> Node:
	var record: Record = _records.get(id)
	return record.node if record != null and record.state == Record.State.ACTIVE else null


## The object number [param id] whose spawn has not been done yet, or whose level is not active yet; or null.
func find_pending(id: int) -> Node:
	var record: Record = _records.get(id)
	return record.node if record != null and record.state == Record.State.PENDING else null


## The number of the networked object [param node], 0 if it is none.
func get_id(node: Node) -> int:
	var record := _record_of(node)
	return record.id if record != null else 0


## The slot that owns [param node], 0 for the server or if it is no networked object.
func get_owner_slot(node: Node) -> int:
	var record := _record_of(node)
	return record.owner if record != null else 0


## The epoch of [param node]: it grows when the object gets another owner or goes into another space. 0 if it is no
## networked object.
func get_epoch(node: Node) -> int:
	var record := _record_of(node)
	return record.epoch if record != null else 0


## The space of [param node], or null.
func get_space(node: Node) -> NetSpace:
	var record := _record_of(node)
	return record.space if record != null else null


## How [param node] takes part on this peer.
func get_role(node: Node) -> Role:
	if _side != _Side.CLIENT:
		return Role.AUTHORITY
	var record := _record_of(node)
	return _client_stream._role_of(record.id) if record != null else Role.OBSERVER


## The object [param node] rides on ([method set_carrier]), or null. On a client: the carrier of the state its copy
## shows.
func get_carrier(node: Node) -> Node:
	var record := _record_of(node)
	if record == null:
		return null
	var carrier: Record = _records.get(record.copy.shown_carrier if record.copy != null else record.carrier)
	return carrier.node if carrier != null else null


## Whether [param node] is on its way to another level ([method set_in_transit]). On a client: for an object its
## player controls, as the server's newest packet tells; false for any other.
func is_in_transit(node: Node) -> bool:
	var record := _record_of(node)
	if record == null:
		return false
	if _side == _Side.CLIENT:
		return _client_stream.is_in_transit(record.id)
	return record.in_transit


## Server: the global basis [param node] takes when [method move_to_space] puts it at a place with the basis
## [param at] ([method NetStateCodec.placement_basis]): what a search for a free place there tests.
func get_placement_basis(node: Node, at: Basis) -> Basis:
	var record := _record_of(node)
	if record == null or record.schema.codec == null:
		return at
	return record.schema.codec.placement_basis(node, at)


## Server: whether the client of the slot [param slot_id] holds the level [param space] complete: it has everything
## the level had when it came into its view, and has said so ([signal slot_space_synced]).
func is_space_synced(slot_id: int, space: NetSpace) -> bool:
	if _side != _Side.SERVER or space == null:
		return false
	var slot := _session.find_slot(slot_id)
	var held: NetSlotView.Held = slot.view.held.get(space.id) if slot != null else null
	return held != null and held.synced_acked


## Whether [param node] is out of play for now: out of the tree, or in it under no space.
func is_detached(node: Node) -> bool:
	var record := _record_of(node)
	return record != null and record.detached


## The objects of the slot [param slot_id], those whose spawn has not been done yet included, those whose despawn was
## asked for excluded.
func get_owned(slot_id: int) -> Array[Node]:
	var owned: Array[Node] = []
	for record: Record in _records.values():
		if record.owner == slot_id and record.state != Record.State.LEAVING:
			owned.append(record.node)
	return owned


## The objects that the player of the slot [param slot_id] controls ([method set_controlled]). On a client: only its
## own player's, those whose copies it has.
func get_controlled(slot_id: int) -> Array[Node]:
	var controlled: Array[Node] = []
	if _side == _Side.CLIENT:
		if slot_id == _session.get_slot_id():
			for id: int in _client_stream.get_controlled():
				var record: Record = _records.get(id)
				if record != null:
					controlled.append(record.node)
		return controlled
	for record: Record in _records.values():
		if record.owner == slot_id and record.controlled and record.state != Record.State.LEAVING:
			controlled.append(record.node)
	return controlled


## Whether [param first] and [param second] are both in play and in the same space.
func same_space(first: Node, second: Node) -> bool:
	var one := _record_of(first)
	var other := _record_of(second)
	return one != null and other != null and one.state == Record.State.ACTIVE \
			and other.state == Record.State.ACTIVE and one.space == other.space


## The spaces, the global one first.
func get_spaces() -> Array[NetSpace]:
	var spaces: Array[NetSpace] = []
	for space: NetSpace in _spaces.values():
		spaces.append(space)
	return spaces


## The space number [param id], or null.
func find_space(id: int) -> NetSpace:
	return _spaces.get(id)


## Server: the values of the schema's properties of the level object [param node] in its level's scene file, in the
## order of [member NetSchema.properties], then its codec's state ([member NetSchema.codec]) if it has one; for a level
## without a scene file, those it had when it was added. Empty for an object made during play.
func get_authored_state(node: Node) -> Array:
	var record := _record_of(node)
	return record.authored_state if record != null else []


## What does not agree between the world's records, the nodes and the tree, and between the stream's lists and the
## objects ([method NetServerStream.check_views], [method NetClientStream.check_copies]), one line each; empty if
## everything does. For checks: it walks every object and every space.
func check_records() -> PackedStringArray:
	var problems := PackedStringArray()
	if _rounds_in_notification > 0:
		problems.append("%d apply rounds started while the game's code ran." % _rounds_in_notification)
	var nodes := {}
	for id: int in _records:
		var record: Record = _records[id]
		var what := "object %d (%s)" % [id, record.label]
		if record.id != id or not is_instance_valid(record.node):
			problems.append("%s: its record is broken or its node is gone." % what)
			continue
		if _ids_by_node.get(record.node_id) != id or nodes.has(record.node_id):
			problems.append("%s: its node has another record." % what)
		nodes[record.node_id] = true
		if not is_instance_valid(record.watch) or record.watch.get_parent() != record.node:
			problems.append("%s: its watch is gone." % what)
		if _spaces.get(record.space.id) != record.space:
			problems.append("%s: its space is not in the world." % what)
		if record.controlled and record.owner == 0:
			problems.append("%s: controlled without an owner." % what)
		if record.adoption != null:
			# The game's node stays where the game keeps it, parked while its copy is not in play.
			if record.adoption.parked != (record.state != Record.State.ACTIVE) or _adoptions.get(
					record.adoption.kind) != record.adoption:
				problems.append("%s: its adopted node is parked while in play, or the other way, or not adopted."
						% what)
		elif record.state == Record.State.PENDING:
			if record.authored and record.space.state == NetSpace.State.ACTIVE:
				problems.append("%s: waits in an active level." % what)
			elif not record.authored and record.node.get_parent() != null:
				problems.append("%s: waits for its spawn but has a parent." % what)
		elif not _moved.has(id):
			var space := _space_of_node(record.node) if record.node.is_inside_tree() else null
			# A level object moved by hand into another space is out of play there.
			var out := space == null or (record.authored and space != record.space)
			if record.detached != out or (not out and space != record.space):
				problems.append("%s: its record says space %d, the tree says %s." % [what, record.space.id,
						space.id if space != null else "none"])
		if (_side == _Side.CLIENT) != (record.copy != null):
			problems.append("%s: a copy's part only on a client." % what)
		# A carrier that left the play or the passenger's space is let go of before the next packets.
		var carrier: Record = _records.get(record.carrier)
		if carrier != null and carrier.space == record.space and not record.space.is_global() \
				and _carrier_problem(record, carrier) != "":
			problems.append("%s: its carrier %d is in a loop or a chain too long." % [what, record.carrier])
	for node_id: int in _ids_by_node:
		if not _records.has(_ids_by_node[node_id]):
			problems.append("a node is listed without its record.")
	for adoption: Adoption in _adoptions.values():
		if not adoption.parked and _bound_record(adoption) == null:
			problems.append("the adopted node of %s is out of its parking, and no copy has it." % adoption.kind)
	for space: NetSpace in _spaces.values():
		if space.state == NetSpace.State.ACTIVE and not space.is_global():
			_find_unrecorded(space.root, space.root, problems)
	if _side == _Side.SERVER:
		_server_stream.check_views(problems)
	elif _side == _Side.CLIENT:
		_client_stream.check_copies(problems)
	return problems


# --- Debugging, called by the session ---


# Adds the world's part to [param facts] ([method NetSession.get_debug_facts]): the spaces with their objects in play,
# and a client's copies.
func _add_debug_facts(facts: Dictionary) -> void:
	var counts := {}
	for record: Record in _records.values():
		if record.state == Record.State.ACTIVE:
			counts[record.space.id] = int(counts.get(record.space.id, 0)) + 1
	var spaces := []
	for space: NetSpace in _spaces.values():
		spaces.append({"id": space.id, "key": space.key, "state": NetSpace.State.keys()[space.state],
				"objects": counts.get(space.id, 0)})
	facts["spaces"] = spaces
	if _side == _Side.CLIENT:
		_client_stream.add_debug_facts(facts)
	elif _side == _Side.SERVER:
		facts["objects"] = _records.size()


# Server: the world's part of the facts of [param slot]'s player.
func _slot_facts(slot: PlayerSlot) -> Dictionary:
	return _server_stream.get_slot_facts(slot) if _side == _Side.SERVER else {}


# A short digest of the identities of objects ([number, owner, space, epoch] each), whatever their order: two sides
# that agree on them have the same digest.
static func _digest_of(identities: Array[PackedInt64Array]) -> String:
	identities.sort_custom(func(first: PackedInt64Array, second: PackedInt64Array) -> bool: return first[0] < second[0])
	var bytes := PackedByteArray()
	for identity in identities:
		bytes.append_array(identity.to_byte_array())
	var hashing := HashingContext.new()
	hashing.start(HashingContext.HASH_MD5)
	if not bytes.is_empty():
		hashing.update(bytes)
	return hashing.finish().hex_encode().left(12)


# --- Phases, called by the session ---


func _bind(session: NetSession) -> void:
	_session = session


# The session starts: the world takes the catalogs and makes the global space.
func _start(server: bool, kinds: NetKinds, schemas: NetSchemaRegistry) -> void:
	_side = _Side.SERVER if server else _Side.CLIENT
	_kinds = kinds if kinds != null else NetKinds.new()
	_schemas = schemas if schemas != null else NetSchemaRegistry.new()
	_next_id = 1
	_next_space_id = 1
	_rounds_in_notification = 0
	_kind_names.assign(_kinds.kinds.keys())
	_kind_names.sort_custom(func(first: StringName, second: StringName) -> bool: return str(first) < str(second))
	_kind_layouts.clear()
	_slow_schemas.clear()
	_server_stream = NetServerStream.new(self) if server else null
	_client_stream = null if server else NetClientStream.new(self)
	global_space = NetSpace.new()
	global_space.id = NetSpace.GLOBAL
	global_space.root = _global_root
	global_space.key = "global"
	global_space.state = NetSpace.State.ACTIVE
	_spaces[NetSpace.GLOBAL] = global_space
	_space_by_root[_global_root.get_instance_id()] = global_space


# An apply phase: [param end_of_tick] for the one before sending, which also takes nodes queued for deletion.
func _apply(end_of_tick: bool) -> void:
	if _side == _Side.NONE:
		return
	if OS.is_debug_build():
		for record in _freed:
			if _side == _Side.SERVER:
				push_warning("NetWorld: %s was freed without despawn(); take networked objects out with"
						% record.label + " NetWorld.despawn().")
			else:
				push_warning("NetWorld: the copy %s was freed by the game; the server's object stays, and its copy"
						% record.label + " comes again. A copy leaves when the server says so.")
	_freed.clear()
	if _side == _Side.CLIENT:
		_client_stream.apply()
		# Reconciliation: in the apply phase before the game's nodes run their tick.
		if not end_of_tick and not _quiet():
			_client_stream.reconcile()
		return
	_tell_synced()
	for round in MAX_ROUNDS:
		if _quiet():
			return
		if end_of_tick:
			_take_queued_frees()
		if not _has_work():
			return
		_round()
	if end_of_tick:
		_take_queued_frees()
	if not _quiet() and _has_work():
		push_error("NetWorld: changes kept coming for %d rounds; the rest waits for the next apply phase." % MAX_ROUNDS)


# Server: the players' clients that have acknowledged a level they hold complete since the last apply phase; a level
# the client no longer holds in that description, or that is no longer active, says nothing.
func _tell_synced() -> void:
	for slot in _session.get_slots():
		var view := slot.view
		while not view.synced.is_empty():
			var held: NetSlotView.Held = view.synced.pop_front()
			var space: NetSpace = _spaces.get(held.id)
			if view.held.get(held.id) != held or space == null or space.state != NetSpace.State.ACTIVE:
				continue
			_session._note("player %d has level %d (%s) complete" % [slot.id, space.id, space.key])
			_notifying += 1
			slot_space_synced.emit(slot, space)
			_notifying -= 1
			if _quiet():
				return


# The session ends: every operation is cancelled and every object in play hears its despawn (with [param notify]),
# what the world made is freed, the level objects lose their watches.
func _tear_down(notify: bool) -> void:
	if _side == _Side.NONE:
		return
	_tearing_down = true
	if _client_stream != null:
		_client_stream.stop_recordings()
	_queue.clear()
	_moved.clear()
	_freed.clear()
	if notify:
		for operation in _operations.duplicate():
			_end_operation(operation, NetOperation.SESSION_ENDED)
		for id: int in _records.keys():
			var record: Record = _records.get(id)
			if record != null:
				_notify_despawning(record, SESSION_ENDED)
	# Those a session ending without signals leaves running hear nothing, and hold no one.
	for operation in _operations:
		operation._let_go_listeners()
	_operations.clear()
	for id: int in _records.keys():
		var record: Record = _records.get(id)
		if record == null:
			continue
		_records.erase(id)
		if record.adoption != null:
			_release(record, false)
			continue
		_release(record, not record.authored)
		if not record.authored and not record.node.is_queued_for_deletion():
			record.node.queue_free()
	_records.clear()
	_ids_by_node.clear()
	for space: NetSpace in _spaces.values():
		_forget_space(space)
	if _server_stream != null:
		_server_stream.clear()
	if _client_stream != null:
		_client_stream.clear()
	_server_stream = null
	_client_stream = null
	_side = _Side.NONE
	global_space = null
	_tearing_down = false
	for adoption: Adoption in _adoptions.values():
		if adoption.released:
			_end_adoption(adoption)


# Server: before the packets of a tick.
func _prepare_send() -> void:
	if _side == _Side.SERVER:
		_server_stream.prepare()


# The world's part of a stream packet: on the server for [param slot]'s player, packet number [param seq], the whole
# packet within [param room] bytes.
func _write_part(slot: PlayerSlot, buffer: StreamPeerBuffer, seq: int, room := NetHost.MAX_PAYLOAD) -> void:
	if _side == _Side.SERVER:
		_server_stream.write(slot, buffer, seq, room)
	elif _side == _Side.CLIENT:
		_client_stream.write(buffer, seq)


# Reads the world's part of a stream packet: on the server from [param slot]'s player. Returns false if it cannot be
# read.
func _read_part(slot: PlayerSlot, reader: NetReader, header: NetPackets.StreamHeader, newer: bool) -> bool:
	if _side == _Side.SERVER:
		return _server_stream.read(slot, reader, header, newer)
	if _side == _Side.CLIENT and _client_stream.read(reader):
		_client_stream.acknowledge(header.ack, header.ack_mask)
		return true
	return false


# Client: the copies show the display tick, before the game's nodes run their tick.
func _show() -> void:
	if _side == _Side.CLIENT:
		_client_stream.show()


# The input phase. Server: each object a player controls takes a frame of the player's input and runs its tick; the
# objects by a list of their numbers taken before, each found again after the game's code ran. Client: the frames of
# the player's input are made.
func _run_input() -> void:
	if _side == _Side.CLIENT:
		_client_stream.gather()
		return
	if _side != _Side.SERVER:
		return
	var ids: Array[int] = []
	for record: Record in _records.values():
		if _runs_by_input(record):
			ids.append(record.id)
	for id in ids:
		_run_by_input(id)
		if _quiet():
			return


# Server: whether [param record] runs by its player's frames now.
static func _runs_by_input(record: Record) -> bool:
	return record.controlled and record.state == Record.State.ACTIVE and record.schema.input != null \
			and not record.detached and record.node.is_inside_tree()


# Server: one tick of the controlled object number [param id]: its next frame, or none; while more than
# [member NetSessionSettings.input_queue_frames] wait and it has waited before, a second one. While more stayed waiting
# all through the last second, the second frame came early: it is dropped and counted, not run. Unreadable frames are
# counted and skipped. Without a frame the object waits, and the tick is saved for a catch-up: so it runs the player's
# frames tick for tick as the player's game did, never faster than the server's ticks. After
# [member NetSessionSettings.input_idle_time] without frames what the input kept going stops, once, and the object
# runs without input; an object whose player has left runs without input, stopped. The player's commands for it run
# between the frame they follow and the next one, as in the player's game, so that the state sent with a frame is the
# one its tick left; while the object runs without input, as they come. An object in transit runs by
# [method _run_in_transit].
func _run_by_input(id: int) -> void:
	var record: Record = _records.get(id)
	if record == null or not _runs_by_input(record):
		return
	var source := record.schema.input
	var delta := get_physics_process_delta_time()
	var slot := _session.find_slot(record.owner)
	if slot == null:
		_notifying += 1
		source.neutral(record.node)
		if _records.get(id) == record and _runs_by_input(record):
			source.run_tick(record.node, delta)
		_notifying -= 1
		return
	var queue := _server_stream.input_of(slot, record)
	var idle_ticks := maxi(_session._input_idle_ticks, 1)
	if record.in_transit:
		_run_in_transit(record, slot, queue, idle_ticks)
		return
	if queue.idle >= idle_ticks:
		_server_stream.run_commands(slot, record, queue.last)
		if _records.get(id) != record or not _runs_by_input(record) or _quiet():
			return
	# Frames over the tick's own and the reserve that waited all through a second came early, from a game whose clock
	# runs fast or that sends ahead, or to a server that lost ticks. No tick the object waited pays for them, and run
	# they would make it faster than the server's ticks: they are dropped, one a tick, and counted; the player's game is
	# corrected.
	var waiting := queue.numbers.size()
	queue.smallest = waiting if queue.window == 0 else mini(queue.smallest, waiting)
	queue.window += 1
	if queue.window == Engine.physics_ticks_per_second:
		queue.excess = maxi(queue.smallest - _session._input_queue_frames - 1, 0)
		queue.window = 0
	for step in 2:
		if step == 1 and (queue.numbers.size() <= _session._input_queue_frames or queue.saved + queue.excess == 0):
			return
		# A second frame in the tick is a catch-up of a tick the object waited, or else an early frame.
		var early := step == 1 and queue.saved == 0
		var applied := false
		while not applied and not queue.numbers.is_empty():
			# The commands that follow the frames taken run first, those that came late or after a lost frame too.
			_server_stream.run_commands(slot, record, queue.last)
			if _records.get(id) != record or not _runs_by_input(record) or _quiet():
				return
			if queue.numbers.is_empty():
				break
			var number: int = queue.numbers.pop_front()
			var reader := NetReader.of(queue.frames[number])
			queue.frames.erase(number)
			queue.last = number
			if early:
				queue.excess -= 1
				slot.dropped_frames += 1
				return
			_notifying += 1
			applied = source.apply_frame(record.node, reader)
			_notifying -= 1
			if _records.get(id) != record or not _runs_by_input(record):
				return
			if applied and not reader.is_done():
				push_error("NetWorld: the input source of %s gave a frame and left %d bytes of it: it must read and"
						% [record.label, reader.remaining()] + " check the whole frame first.")
			if not applied:
				slot.dropped_frames += 1
		# A catch-up runs a frame only.
		if step == 1 and not applied:
			return
		if applied:
			queue.applied_tick = _session.get_tick()
			queue.idle = 0
			if step == 1:
				queue.saved -= 1
		else:
			queue.idle += 1
			if queue.idle < idle_ticks:
				# The object waits for its frame, its commands with it; the tick goes to the catch-up.
				queue.saved = mini(queue.saved + 1, Engine.physics_ticks_per_second)
				return
			if queue.idle == idle_ticks:
				_notifying += 1
				source.neutral(record.node)
				_notifying -= 1
				if _records.get(id) != record or not _runs_by_input(record):
					return
				_server_stream.run_commands(slot, record, queue.last)
				if _records.get(id) != record or not _runs_by_input(record) or _quiet():
					return
		_notifying += 1
		source.run_tick(record.node, delta)
		_notifying -= 1
		if _records.get(id) != record or not _runs_by_input(record):
			return


# Server: one tick of the controlled [param record] in transit ([method set_in_transit]). The frames that came are taken
# and dropped, and the player's commands for it run as they come: the player's game makes no frames for it meanwhile.
# The object runs without input, stopped once, as after [member NetSessionSettings.input_idle_time] without frames; so
# once the flag goes it runs stopped until the player's frames come again, and no tick of the transit is saved for a
# catch-up.
func _run_in_transit(record: Record, slot: PlayerSlot, queue: NetSlotView.InputQueue, idle_ticks: int) -> void:
	if not queue.numbers.is_empty():
		queue.last = queue.numbers[-1]
		queue.numbers.clear()
		queue.frames.clear()
	queue.saved = 0
	queue.excess = 0
	queue.window = 0
	# Every frame number: a command given during the transit follows a frame that is never made.
	_server_stream.run_commands(slot, record, 0x7FFFFFFF)
	if _records.get(record.id) != record or not _runs_by_input(record) or _quiet():
		return
	var source := record.schema.input
	if queue.idle < idle_ticks:
		queue.idle = idle_ticks
		_notifying += 1
		source.neutral(record.node)
		_notifying -= 1
		if _records.get(record.id) != record or not _runs_by_input(record):
			return
	_notifying += 1
	source.run_tick(record.node, get_physics_process_delta_time())
	_notifying -= 1


# Server, the first phase: the players' commands of their slots and of objects without input run, and those that cannot
# run any more are refused.
func _run_commands() -> void:
	if _side != _Side.SERVER:
		return
	for slot in _session.get_slots():
		_server_stream.run_commands(slot)
		if _quiet():
			return


# Server: the waiting commands of [param slot]'s player are refused for [param reason]: the player left, or its game
# came back without its world.
func _end_commands(slot: PlayerSlot, reason: NetSession.CommandRefusal) -> void:
	if _side == _Side.SERVER:
		_server_stream.end_commands(slot, reason)


# Client: the command [param code] with the bytes of its arguments goes for [param object], one of the player's
# controlled copies, or for the slot if null. Returns its number, or 0.
func _send_command(code: int, data: PackedByteArray, object: Node) -> int:
	var id := 0
	if object != null:
		var record := _record_of(object)
		if record == null:
			push_error("NetSession: send_command: %s is not a networked object." % object.name)
			return 0
		id = record.id
	return _client_stream.add_command(code, data, id)


# Server: [param slot]'s player chose a value for [param node], an object it controls
# ([constant NetSession.CHOICE_COMMAND]): [param payload] holds the property's place among the schema's properties and
# the value as the player's game wrote it. A value that cannot be read, of a property that is no choice, or that the
# property or the game's rule does not allow is not taken.
func _take_choice(slot: PlayerSlot, node: Node, payload: PackedByteArray) -> void:
	var record := _record_of(node)
	if record == null or record.layout == null:
		return
	var reader := NetReader.of(payload)
	var index := reader.varuint(record.layout.types.size())
	if reader.failed or not record.layout.choices.has(index):
		return
	var property := record.schema.properties[index]
	var value: Variant = NetCodec.read(reader, record.layout.types[index], property.precision)
	if not reader.is_done() or not property.allows(node, value):
		return
	var rule := _session.choice_rule
	if rule.is_valid() and (rule.call(slot, node, property.path, value) != true or not is_instance_valid(node)):
		return
	property.write(node, value)
	record.dirty = true


# --- Apply rounds ---


func _round() -> void:
	if _notifying > 0:
		_rounds_in_notification += 1
		push_error("NetWorld: an apply round started while the game's code ran.")
	var requests := _queue
	_queue = []
	_recheck_moved()
	for request in requests:
		if request.type == Request.Type.DESPAWN:
			_apply_despawn(request.id, request.reason)
			if _quiet():
				return
	for request in requests:
		if request.type == Request.Type.REMOVE_SPACE:
			_apply_remove_space(request.space)
			if _quiet():
				return
	for request in requests:
		if request.type == Request.Type.OWNER or request.type == Request.Type.CONTROLLED \
				or request.type == Request.Type.MOVE or request.type == Request.Type.CARRIER \
				or request.type == Request.Type.TRANSIT:
			_apply_change(request)
			if _quiet():
				return
	var batch: Array[int] = []
	for request in requests:
		if request.type == Request.Type.SPAWN and _insert(request.id):
			batch.append(request.id)
		if _quiet():
			return
	for id in batch:
		_notify_spawned(id)
		if _quiet():
			return
	_activate_spaces()
	if not _quiet():
		_settle_operations()


func _has_work() -> bool:
	if not _queue.is_empty() or not _moved.is_empty():
		return true
	for space: NetSpace in _spaces.values():
		if space.state == NetSpace.State.PENDING and _is_ready(space.root):
			return true
	for operation in _operations:
		if operation._complete_asked or not _operation_end(operation).is_empty():
			return true
	return false


# Objects queued for deletion by the game leave the play now, while they are still there.
func _take_queued_frees() -> void:
	for record: Record in _records.values():
		if record.state != Record.State.LEAVING and record.node.is_queued_for_deletion():
			_leave(record, FREED)


func _recheck_moved() -> void:
	var ids := _moved.keys()
	_moved.clear()
	for id: int in ids:
		var record: Record = _records.get(id)
		if record != null and record.state != Record.State.PENDING:
			_recheck(record)
			if _quiet():
				return


# Where the object is in the tree now: out of play, or in its space, or moved by hand into another one. An object of
# a level is out of play anywhere but in its level.
func _recheck(record: Record) -> void:
	# Its place in the space may have changed with its place in the tree.
	record.dirty = true
	var space := _space_of_node(record.node) if record.node.is_inside_tree() else null
	if space != null and space != record.space and record.authored:
		push_warning("NetWorld: %s, an object of space %d, was moved by hand into space %d; it is out of play until it"
				% [record.label, record.space.id, space.id] + " is back in its level.")
		record.detached = true
		return
	if space == null:
		if record.node.is_inside_tree():
			push_warning("NetWorld: %s is in the tree under no space; it is out of play until it is back in one."
					% record.label)
		record.detached = true
		return
	if record.detached:
		record.entered = _session.get_tick()
	record.detached = false
	if space == record.space:
		return
	push_warning("NetWorld: %s was moved by hand into space %d; move objects with move_to_space()." % [record.label,
			space.id])
	var previous := record.space
	record.space = space
	record.epoch += 1
	record.entered = _session.get_tick()
	record.jumps += 1
	_notifying += 1
	space_changed.emit(record.node, previous)
	_notifying -= 1


# The object and the networked objects inside it leave the play together: each hears despawning, the outer one
# first, then the outer node is freed with everything in it.
func _apply_despawn(id: int, reason: StringName) -> void:
	var record: Record = _records.get(id)
	if record == null:
		return
	var group := _with_inner(record)
	for member in group:
		_notify_despawning(member, reason)
	for member in group:
		if member == record or _records.get(member.id) != member:
			continue
		_drop(member, reason)
		# One taken out of the outer object meanwhile does not go with it: it is freed on its own.
		if is_instance_valid(record.node) and record.node.is_ancestor_of(member.node):
			_release(member, true)
		else:
			_free(member)
	if _records.get(record.id) == record:
		_drop(record, reason)
		_free(record)


# [param record] and the records of the networked objects inside its node.
func _with_inner(record: Record) -> Array[Record]:
	var group: Array[Record] = [record]
	for other: Record in _records.values():
		if other != record and record.node.is_ancestor_of(other.node):
			group.append(other)
	return group


func _apply_remove_space(space: NetSpace) -> void:
	if _spaces.get(space.id) != space:
		return
	for id: int in _records.keys():
		var record: Record = _records.get(id)
		if record == null or record.space != space:
			continue
		_notify_despawning(record, SPACE_REMOVED)
		if _quiet():
			return
		if _records.get(id) != record:
			continue
		_drop(record, SPACE_REMOVED)
		# A spawn not done yet is nowhere: freed. Everything else stays with the level.
		if record.authored or record.notified:
			_release(record, false)
		else:
			_free(record)
	_forget_space(space)
	_notifying += 1
	space_removed.emit(space)
	_notifying -= 1


func _apply_change(request: Request) -> void:
	var record: Record = _records.get(request.id)
	if record == null or record.state != Record.State.ACTIVE:
		return
	match request.type:
		Request.Type.OWNER:
			if record.owner == request.owner:
				return
			var previous := record.owner
			record.owner = request.owner
			record.epoch += 1
			# Which values a player gets depends on whether it owns the object: each one gets a new state.
			_restate(record)
			_set_controlled(record, false)
			record.in_transit = false
			_notifying += 1
			owner_changed.emit(record.node, previous)
			_notifying -= 1
		Request.Type.CONTROLLED:
			if request.on and record.owner == 0:
				push_error("NetWorld: set_controlled: %s has no owner." % record.label)
				return
			_set_controlled(record, request.on)
		Request.Type.TRANSIT:
			record.in_transit = request.on
		Request.Type.CARRIER:
			var carrier: Record = _records.get(request.carrier)
			if request.carrier != 0:
				# A carrier spawned in the same tick is not in play yet: it comes into play in this round.
				var problem := "the carrier is not in play." if carrier == null \
						or carrier.state == Record.State.LEAVING else _carrier_problem(record, carrier)
				if not problem.is_empty():
					push_error("NetWorld: set_carrier %s: %s" % [record.label, problem])
					return
			_set_carrier(record, request.carrier)
		Request.Type.MOVE:
			var space := request.space
			if space.state != NetSpace.State.ACTIVE or _spaces.get(space.id) != space:
				push_error("NetWorld: move %s: the space is gone." % record.label)
				return
			# A level object inside goes along in the tree, but stays an object of its level: out of play elsewhere.
			var group := _with_inner(record)
			var previous: Array[NetSpace] = []
			for member in group:
				previous.append(member.space)
				if member.authored:
					continue
				member.space = space
				member.epoch += 1
				member.entered = _session.get_tick()
				member.jumps += 1
			# The codec says with what basis the object stands there, and puts it in place once it is in (a teleport).
			var codec := record.schema.codec
			var at := request.at
			if codec != null:
				at.basis = codec.placement_basis(record.node, at.basis)
			_notifying += 1
			if space.placement.is_valid():
				space.placement.call(record.node, space, at)
			else:
				_place(record.node, space, at)
			if codec != null and _records.get(record.id) == record and record.node.is_inside_tree():
				codec.place(record.node, request.at)
			_notifying -= 1
			# The objects inside went along: their tree changes are the move's own.
			for member in group:
				_moved.erase(member.id)
			for index in group.size():
				var member := group[index]
				if _records.get(member.id) == member and previous[index] != member.space:
					_notifying += 1
					space_changed.emit(member.node, previous[index])
					_notifying -= 1
			for member in group:
				if _records.get(member.id) == member:
					_recheck(member)


# Server: whether the owner's player controls [param record] from now on. While it does, an object whose schema has an
# input source runs by its player's frames ([method _run_input]), otherwise by itself.
func _set_controlled(record: Record, on: bool) -> void:
	record.controlled = on
	_run_as(record.schema, record.node,
			NetStateCodec.Run.INPUT if on and record.schema.input != null else NetStateCodec.Run.ITSELF)


# [param record] rides on the object number [param id] (0: none) from now on: what its players get changes.
func _set_carrier(record: Record, id: int) -> void:
	if record.carrier == id:
		return
	record.carrier = id
	_restate(record)


# The object's players get a new state of it even if its values stay as they are: the next
# [method NetServerStream.prepare] reads them again and makes one new version, however many changes asked for it.
static func _restate(record: Record) -> void:
	record.values = []


# Why [param carrier] cannot carry [param record], or empty if it can: both 3D objects of one level space, no loop, and
# at most [constant MAX_CARRIERS] carriers above the lowest passenger.
func _carrier_problem(record: Record, carrier: Record) -> String:
	if not record.node is Node3D or not carrier.node is Node3D:
		return "a passenger and its carrier must both be Node3D objects."
	if carrier.space != record.space or record.space.is_global():
		return "a passenger and its carrier must be objects of the same level space."
	var links := _riders_below(record)
	var above := carrier
	while above != null:
		links += 1
		if above == record:
			return "the carriers would go round in a loop."
		if links > MAX_CARRIERS:
			return "a chain of carriers has at most %d links." % MAX_CARRIERS
		above = _records.get(above.carrier)
	return ""


# How many levels of passengers ride on [param record], directly or on one another.
func _riders_below(record: Record) -> int:
	var deepest := 0
	for other: Record in _records.values():
		var levels := 0
		var above := other
		while above != null and above.carrier != 0 and levels <= MAX_CARRIERS:
			levels += 1
			above = _records.get(above.carrier)
			if above == record:
				deepest = maxi(deepest, levels)
				break
	return deepest


func _place(node: Node, space: NetSpace, at: Transform3D) -> void:
	var node_owner := _detach(node)
	if node is Node3D:
		# The space's root is at the origin: the transform under it is the global one.
		(node as Node3D).transform = at
	_put_under(node, space.root, node_owner)


# Takes [param node] out of its parent, if it has one, and returns its owner, which the node no longer has: the engine
# clears an owner left behind only for a node that leaves the tree, and warns of one that is not above a node it adds.
# Every node the world moves goes through this and [method _put_under].
static func _detach(node: Node) -> Node:
	var node_owner := node.owner
	node.owner = null
	var parent := node.get_parent()
	if parent != null:
		parent.remove_child(node)
	return node_owner


# Adds [param node] under [param parent]; it gets [param node_owner] back if that is above it there.
static func _put_under(node: Node, parent: Node, node_owner: Node) -> void:
	parent.add_child(node)
	if node_owner != null and (node_owner == parent or node_owner.is_ancestor_of(parent)):
		node.owner = node_owner


# Puts a spawned object into its space. Returns whether it is in the tree now.
func _insert(id: int) -> bool:
	var record: Record = _records.get(id)
	if record == null or record.state != Record.State.PENDING:
		return false
	var space := record.space
	if space.state != NetSpace.State.ACTIVE or _spaces.get(space.id) != space:
		_drop(record, SPACE_REMOVED)
		_free(record)
		return false
	var node := record.node
	if node.get_parent() != null:
		push_warning("NetWorld: %s was added to the tree by hand before its spawn; the world puts it in its space."
				% record.label)
	var node_owner := _detach(node)
	if node is Node3D:
		(node as Node3D).transform = record.at
	if not record.params.is_empty():
		node.tree_entered.connect(_on_spawn_entered.bind(id), CONNECT_ONE_SHOT)
	_put_under(node, space.root, node_owner)
	if _records.get(id) != record:
		return false
	if record.state == Record.State.PENDING:
		record.state = Record.State.ACTIVE
	_take_first_state(record)
	_watch_tree(record)
	return true


# The object comes into play with its first state, version 0. A level object's is its level's scene file, which is
# what the clients' copies of the level have (see _take_version_zero): what differs goes as version 1.
func _take_first_state(record: Record) -> void:
	if not record.authored:
		record.values = record.layout.read(record.node, NetLayout.frame_of(record.node, record.space.root))
	# Its parameters and its own _ready() may change it before the tick ends; a level object differs from its file.
	record.dirty = true
	record.changed = _session.get_tick()
	record.entered = record.changed


func _on_spawn_entered(id: int) -> void:
	var record: Record = _records.get(id)
	if record == null:
		return
	for property_path: NodePath in record.params:
		if not record.schema.find_property(property_path).write(record.node, record.params[property_path]):
			push_error("NetWorld: spawn %s: no node for %s." % [record.label, property_path])
	record.params = {}


func _activate_spaces() -> void:
	for space: NetSpace in _spaces.values():
		if space.state != NetSpace.State.PENDING or _spaces.get(space.id) != space or not _is_ready(space.root):
			continue
		if space.root is Node3D and not (space.root as Node3D).global_transform.is_equal_approx(Transform3D.IDENTITY):
			push_error("NetWorld: the root of space %d (%s) must stay at the origin, without rotation or scale."
					% [space.id, space.key])
		space.state = NetSpace.State.ACTIVE
		var batch: Array[int] = []
		for index in space.count:
			var record: Record = _records.get(space.range_start + index)
			if record == null or record.state != Record.State.PENDING:
				continue
			record.state = Record.State.ACTIVE
			_take_first_state(record)
			_watch_tree(record)
			batch.append(record.id)
		for id in batch:
			_notify_spawned(id)
			if _quiet():
				return
		_notifying += 1
		space_activated.emit(space)
		_notifying -= 1
		if _quiet():
			return


func _settle_operations() -> void:
	for operation in _operations.duplicate():
		var reason := _operation_end(operation)
		if not reason.is_empty() or operation._complete_asked:
			_end_operation(operation, reason)
			if _quiet():
				return


# Why [param operation] must be cancelled now; empty if what it was started for still holds.
func _operation_end(operation: NetOperation) -> StringName:
	if operation._cancel_asked:
		return NetOperation.CANCELLED_BY_CALL
	if operation.slot_id != 0 and _session.find_slot(operation.slot_id) == null:
		return NetOperation.SLOT_LEFT
	if operation.object_id != 0:
		var record: Record = _records.get(operation.object_id)
		if record == null or record.state == Record.State.LEAVING:
			return NetOperation.DESPAWNED
		if record.epoch != operation.object_epoch:
			return NetOperation.EPOCH_CHANGED
	if operation.deadline > 0 and _session.get_tick() >= operation.deadline:
		return NetOperation.TIMEOUT
	return &""


# Finishes [param operation], or cancels it for [param reason] if there is one.
func _end_operation(operation: NetOperation, reason: StringName) -> void:
	if operation.state != NetOperation.State.RUNNING:
		return
	_operations.erase(operation)
	_notifying += 1
	if reason.is_empty():
		operation.state = NetOperation.State.FINISHED
		operation.finished.emit()
	else:
		operation.state = NetOperation.State.CANCELLED
		operation.cancel_reason = reason
		operation.cancelled.emit(reason)
	_notifying -= 1
	operation._let_go_listeners()


# --- Notifications ---


func _notify_spawned(id: int) -> void:
	var record: Record = _records.get(id)
	if record == null or record.notified or record.done:
		return
	record.notified = true
	_notifying += 1
	var method := record.schema.spawned_method
	if not method.is_empty() and record.node.has_method(method):
		record.node.call(method, Role.AUTHORITY if record.copy == null else record.copy.role)
	if _records.get(id) == record:
		object_spawned.emit(record.node)
	_notifying -= 1


# [param record] may come from a list taken before the game's code ran: it is heard only if it is still there.
func _notify_despawning(record: Record, reason: StringName) -> void:
	if _records.get(record.id) != record or not record.notified or record.done:
		return
	record.done = true
	_notifying += 1
	var method := record.schema.despawning_method
	if not method.is_empty() and record.node.has_method(method):
		record.node.call(method, reason)
	if _records.get(record.id) == record:
		object_despawning.emit(record.node, reason)
	_notifying -= 1


# --- Records ---


func _add_record(id: int, node: Node, schema: NetSchema, space: NetSpace) -> Record:
	var record := Record.new()
	record.id = id
	record.node = node
	record.node_id = node.get_instance_id()
	record.label = "%s %d" % [node.name, id]
	record.schema = schema
	record.space = space
	record.on_tree_changed = _on_tree_changed.bind(id)
	for method in schema.get_methods():
		if not node.has_method(method):
			push_error("NetWorld: %s has no method %s that its schema names." % [record.label, method])
	var watch := Watch.new()
	watch.name = &"NetWatch"
	watch.on_freed = _on_freed.bind(id)
	node.add_child(watch, false, Node.INTERNAL_MODE_BACK)
	record.watch = watch
	_records[id] = record
	_ids_by_node[record.node_id] = id
	# An adopted node got its own when it was adopted.
	if not node.is_inside_tree():
		_own_resources(schema, node, _side == _Side.CLIENT)
	return record


# The resources on the paths of [param schema]'s properties become [param node]'s own copies: with [param every] the
# paths of all its properties (a copy's), otherwise those of the choices.
static func _own_resources(schema: NetSchema, node: Node, every: bool) -> void:
	var done := {}
	for property in schema.properties:
		if property != null and (every or property.choice):
			property.own_resources(node, done)


func _record_of(node: Node) -> Record:
	if node == null:
		return null
	return _records.get(_ids_by_node.get(node.get_instance_id(), 0))


# The record of [param node] for a change, or null with an error.
func _changeable(node: Node, what: String) -> Record:
	if not _can_change(what):
		return null
	var record := _record_of(node)
	if record == null or record.state == Record.State.LEAVING:
		push_error("NetWorld: %s: %s is not a networked object in play." % [what, node])
		return null
	return record


# Takes the record out of the world. On the server, the players that see it hear it gone for [param reason], and a
# level object of a living level is noted as gone from it.
func _drop(record: Record, reason := &"") -> void:
	_records.erase(record.id)
	_ids_by_node.erase(record.node_id)
	_moved.erase(record.id)
	if _side != _Side.SERVER or _tearing_down:
		return
	_server_stream.object_gone(record, reason)
	var level_state := record.space.state
	if record.authored and (level_state == NetSpace.State.PENDING or level_state == NetSpace.State.ACTIVE):
		record.space.removed_ids.append(record.id)


# The world lets go of a node that stays: no more watching, the watch goes with the node if [param node_goes].
func _release(record: Record, node_goes: bool) -> void:
	if is_instance_valid(record.watch):
		record.watch.on_freed = Callable()
		if not node_goes:
			record.watch.queue_free()
	if record.node.tree_exited.is_connected(record.on_tree_changed):
		record.node.tree_exited.disconnect(record.on_tree_changed)
		record.node.tree_entered.disconnect(record.on_tree_changed)
	if record.adoption != null:
		_park(record.adoption)
		_run_as(record.schema, record.node, NetStateCodec.Run.ITSELF)


# The record's node goes; one the game gave ([method adopt]) stays, parked.
func _free(record: Record) -> void:
	if record.adoption != null:
		_release(record, false)
		return
	_release(record, true)
	if not record.node.is_queued_for_deletion():
		record.node.free()


# From now on the world notes when the object leaves or enters the tree. If it is not where its record says already
# (the game's code moved it before it came into play), it is checked again in the next round.
func _watch_tree(record: Record) -> void:
	if not record.node.tree_exited.is_connected(record.on_tree_changed):
		record.node.tree_exited.connect(record.on_tree_changed)
		record.node.tree_entered.connect(record.on_tree_changed)
	if not record.node.is_inside_tree() or _space_of_node(record.node) != record.space:
		_moved[record.id] = true


func _on_tree_changed(id: int) -> void:
	_moved[id] = true


func _on_freed(id: int) -> void:
	var record: Record = _records.get(id)
	if record == null:
		return
	# When a level root is freed, its children go from the last added: objects added after the root's watch go before
	# it, while the world does not know yet that the level goes. So the warning waits, and a freed level gives one
	# warning, not one per object. An object already leaving needs none.
	if not _tearing_down and record.state != Record.State.LEAVING:
		_freed.append(record)
	_drop(record, FREED)
	# A client asks again for a copy the game freed; a level's copy goes with its level.
	if _side == _Side.CLIENT and not record.authored:
		_client_stream.lost(record)


func _on_space_freed(space_id: int) -> void:
	var space: NetSpace = _spaces.get(space_id)
	if space == null:
		return
	# A root freed after remove_space() was asked, before it was done: the game has said the level goes, and its
	# objects leave at once, without notifications. So does a client's level not in play yet (its load given up, a level
	# host's change ended): none of its copies has been in play.
	var given_up := _side == _Side.CLIENT and space.state == NetSpace.State.PENDING
	if not _tearing_down and OS.is_debug_build() and space.state != NetSpace.State.REMOVING and not given_up:
		push_warning("NetWorld: the root of space %d (%s) was freed without %s; its objects left the play without"
				% [space_id, space.key, "remove_space()" if _side == _Side.SERVER else "release_space()"]
				+ " notifications.")
	# Its players hear the space removed, not each object gone.
	space.state = NetSpace.State.REMOVING
	for index in range(_freed.size() - 1, -1, -1):
		if _freed[index].space == space:
			_freed.remove_at(index)
	for id: int in _records.keys():
		var record: Record = _records[id]
		if record.space != space:
			continue
		_drop(record, SPACE_REMOVED)
		if _side == _Side.CLIENT and not record.authored:
			_client_stream.lost(record)
		if is_instance_valid(record.watch):
			record.watch.on_freed = Callable()
		# The level's nodes go with its root; what the world made and is elsewhere (waiting for its spawn, taken out
		# of the tree) is freed by the world.
		if not record.authored and not space.root.is_ancestor_of(record.node) \
				and not record.node.is_queued_for_deletion():
			record.node.queue_free()
	_space_watches.erase(space_id)
	_forget_space(space)


func _forget_space(space: NetSpace) -> void:
	if _side == _Side.SERVER and not _tearing_down:
		_server_stream.space_gone(space)
	var watch: Watch = _space_watches.get(space.id)
	if watch != null and is_instance_valid(watch):
		watch.on_freed = Callable()
		watch.queue_free()
	_space_watches.erase(space.id)
	_spaces.erase(space.id)
	for root_id: int in _space_by_root.keys():
		if _space_by_root[root_id] == space:
			_space_by_root.erase(root_id)
	space.state = NetSpace.State.REMOVED
	space.placement = Callable()


# --- Adopted nodes ---


# Client: the adopted node that a new copy of [param kind] owned by [param owner] takes, if one waits for it and fits
# the kind's state as the server's [param check] says; null for a new copy of its own.
func _adoption_for(kind: StringName, owner: int, check: int) -> Adoption:
	var adoption: Adoption = _adoptions.get(kind)
	if adoption == null or adoption.released or owner != _session.get_slot_id() or _bound_record(adoption) != null:
		return null
	if not adoption.node.is_inside_tree():
		push_error("NetWorld: the adopted node of %s is not in the tree; the copy is a new one." % kind)
		return null
	var problems := PackedStringArray()
	var layout := NetLayout.of(_kinds.find(kind).schema, adoption.node, problems)
	if layout == null or layout.check != check:
		push_error("NetWorld: the adopted node of %s does not have the kind's state %s; the copy is a new one."
				% [kind, " ".join(problems)])
		return null
	return adoption


# Client: the record whose copy has the node of [param adoption], or null.
func _bound_record(adoption: Adoption) -> Record:
	for record: Record in _records.values():
		if record.adoption == adoption:
			return record
	return null


# Client: the adopted nodes that the game let go of: a copy that has one leaves, and a copy of its own comes.
func _take_releases() -> void:
	for adoption: Adoption in _adoptions.values():
		if not adoption.released:
			continue
		var record := _bound_record(adoption)
		if record != null:
			_client_stream.end_released(record)
			if _quiet():
				return
		_end_adoption(adoption)


# Client: [param adoption] ends: the node gets back what it had.
func _end_adoption(adoption: Adoption) -> void:
	if _adoptions.get(adoption.kind) != adoption:
		return
	_adoptions.erase(adoption.kind)
	adoption.watch.on_freed = Callable()
	adoption.watch.queue_free()
	_unpark(adoption)


func _on_adopted_freed(adoption: Adoption) -> void:
	if _adoptions.get(adoption.kind) == adoption:
		_adoptions.erase(adoption.kind)


# Client: hides the node of [param adoption], stops its processing and takes its collisions away; keeps what it had.
func _park(adoption: Adoption) -> void:
	if adoption.parked:
		return
	adoption.parked = true
	var node := adoption.node
	if node is Node3D:
		adoption.visible = (node as Node3D).visible
		(node as Node3D).visible = false
	adoption.process_mode = node.process_mode
	node.process_mode = Node.PROCESS_MODE_DISABLED
	adoption.layers.clear()
	for body: Node in [node] + node.find_children("*", "CollisionObject3D", true, false):
		if body is CollisionObject3D:
			var collision := body as CollisionObject3D
			adoption.layers.append([node.get_path_to(body), collision.collision_layer, collision.collision_mask])
			collision.collision_layer = 0
			collision.collision_mask = 0


# Client: gives the node of [param adoption] back what it had before it was parked. What the game changed meanwhile is
# overwritten, with a warning: a parked node has one writer, the world.
func _unpark(adoption: Adoption) -> void:
	if not adoption.parked:
		return
	adoption.parked = false
	var node := adoption.node
	var changed := node.process_mode != Node.PROCESS_MODE_DISABLED or node is Node3D and (node as Node3D).visible
	if node is Node3D:
		(node as Node3D).visible = adoption.visible
	node.process_mode = adoption.process_mode
	for entry: Array in adoption.layers:
		var collision := node.get_node_or_null(entry[0]) as CollisionObject3D
		if collision != null:
			changed = changed or collision.collision_layer != 0 or collision.collision_mask != 0
			collision.collision_layer = entry[1]
			collision.collision_mask = entry[2]
	if changed and OS.is_debug_build():
		push_warning("NetWorld: the parked node of %s was changed by the game; the world gives back what it had. Only"
				% adoption.kind + " the world shows, runs and hides an adopted node.")


# --- Helpers ---


func _can_change(what: String) -> bool:
	if _side == _Side.SERVER and not _tearing_down and not _session._is_ending():
		return true
	if _side == _Side.SERVER and OS.is_debug_build():
		print("NetWorld: %s ignored: the session is ending." % what)
	elif _side != _Side.SERVER:
		push_error("NetWorld: %s: only the world of a running server changes objects." % what)
	return false


func _can_enter(schema: NetSchema, space: NetSpace, what: String) -> bool:
	if space == null or space.state != NetSpace.State.ACTIVE or _spaces.get(space.id) != space:
		push_error("NetWorld: %s: the space is not active." % what)
		return false
	if (schema.visibility != NetSchema.Visibility.SPACE) != space.is_global():
		push_error("NetWorld: %s: objects seen by the players of a space go into a level space, objects seen by their"
				% what + " owner or by everyone into the global space.")
		return false
	return true


func _is_slot(slot_id: int, what: String) -> bool:
	if slot_id == 0 or _session.find_slot(slot_id) != null:
		return true
	push_error("NetWorld: %s: there is no slot %d." % [what, slot_id])
	return false


func _request(type: Request.Type, id := 0) -> Request:
	var request := Request.new()
	request.type = type
	request.id = id
	_queue.append(request)
	return request


# The object leaves the play: [method find] misses it from now on, the despawn is done in the next round.
func _leave(record: Record, reason: StringName) -> void:
	record.state = Record.State.LEAVING
	var request := _request(Request.Type.DESPAWN, record.id)
	request.reason = reason


# Whether the notifications still due must not come: the world no longer runs, or the session asked to end (its
# teardown notifies by itself).
func _quiet() -> bool:
	return _side == _Side.NONE or (_session._is_ending() and not _tearing_down)


func _space_of_node(node: Node, including_itself := false) -> NetSpace:
	var current := node if including_itself else node.get_parent()
	while current != null:
		var space: NetSpace = _space_by_root.get(current.get_instance_id())
		if space != null:
			return space
		current = current.get_parent()
	return null


static func _is_ready(root: Node) -> bool:
	return root.is_inside_tree() and root.is_node_ready()


static func _read_state(schema: NetSchema, node: Node) -> Array:
	var values := []
	for property in schema.properties:
		values.append(property.read(node))
	if schema.codec != null:
		values.append(schema.codec.capture(node, Transform3D.IDENTITY))
	return values


# The networked objects of the level [param root] in tree order, with their layouts, and the hash of the list. An
# object whose state cannot be sent is left out with an error.
func _describe_level(root: Node, what: String) -> Manifest:
	var nodes: Array[Node] = []
	var schemas: Array[NetSchema] = []
	_scan(root, root, false, {}, nodes, schemas)
	var manifest := Manifest.new()
	var lines := PackedStringArray()
	for index in nodes.size():
		var path := str(root.get_path_to(nodes[index]))
		var problems := PackedStringArray()
		var layout := NetLayout.of(schemas[index], nodes[index], problems)
		if layout == null:
			push_error("NetWorld: %s: %s is left out: %s" % [what, path, " ".join(problems)])
			continue
		if not _fits_state(layout, nodes[index], "%s: %s" % [what, path]):
			continue
		_check_read_period(schemas[index], "%s: %s" % [what, path])
		manifest.nodes.append(nodes[index])
		manifest.schemas.append(schemas[index])
		manifest.layouts.append(layout)
		manifest.paths.append(path)
		lines.append("%s|%s|%s" % [path, schemas[index].describe(), layout.describe()])
	manifest.hash = _hash_of("\n".join(lines))
	return manifest


# Takes [param root] as the level of [param space]: its objects of [param manifest] get their records, numbered from
# the space's first number.
func _hold_level(space: NetSpace, root: Node, manifest: Manifest) -> void:
	space.root = root
	space.paths = manifest.paths
	_spaces[space.id] = space
	_space_by_root[root.get_instance_id()] = space
	var watch := Watch.new()
	watch.name = &"NetWatch"
	watch.on_freed = _on_space_freed.bind(space.id)
	root.add_child(watch, false, Node.INTERNAL_MODE_BACK)
	_space_watches[space.id] = watch
	var scene := _scene_of(root) if _side == _Side.SERVER else null
	for index in manifest.nodes.size():
		var record := _add_record(space.range_start + index, manifest.nodes[index], manifest.schemas[index], space)
		record.authored = true
		record.layout = manifest.layouts[index]
		if _side == _Side.CLIENT:
			record.copy = NetCopy.new()
			_run_as(record.schema, record.node, NetStateCodec.Run.COPY)
		else:
			_take_version_zero(record, scene.get_node_or_null(manifest.paths[index]) if scene != null else null, scene)
			_run_as(record.schema, record.node, NetStateCodec.Run.ITSELF)
	if scene != null:
		scene.free()


# The codec of [param schema], if it has one, runs [param node] as [param run] from now on
# ([method NetStateCodec.run_as]).
static func _run_as(schema: NetSchema, node: Node, run: NetStateCodec.Run) -> void:
	if schema.codec != null:
		schema.codec.run_as(node, run)


# A new instance of the scene file of the level [param root], outside the tree; null if it has none.
static func _scene_of(root: Node) -> Node:
	if root.scene_file_path.is_empty():
		return null
	var scene := ResourceLoader.load(root.scene_file_path, "PackedScene") as PackedScene
	return scene.instantiate() if scene != null and scene.can_instantiate() else null


# Server: version 0 of the level object [param record] is its node [param authored] in [param scene], the level as
# its file makes it: the clients' copies start from there, and what the game has changed goes as version 1. Without
# such a node the server cannot know what the clients have, so its own values go to every client as version 1.
func _take_version_zero(record: Record, authored: Node, scene: Node) -> void:
	var node := record.node
	var root := record.space.root
	if authored != null:
		node = authored
		root = scene
	else:
		record.version = 1
	record.values = record.layout.read(node, NetLayout.frame_of(node, root))
	record.authored_state = _read_state(record.schema, node)


# The layout of the objects of [param kind], made from [param node], one of them, the first time. Null with an error
# if their state cannot be sent.
func _layout_of_kind(kind: StringName, node: Node) -> NetLayout:
	if _kind_layouts.has(kind):
		return _kind_layouts[kind]
	var problems := PackedStringArray()
	var layout := NetLayout.of(_kinds.find(kind).schema, node, problems)
	if layout == null:
		push_error("NetWorld: the objects of the kind %s cannot be sent: %s" % [kind, " ".join(problems)])
		return null
	_kind_layouts[kind] = layout
	_check_read_period(layout.schema, "the kind %s" % kind)
	return layout


# Client: warns once if the copies of [param schema] blend a value that the server reads every so many ticks, not
# fewer than the copies are shown behind it ([member NetSessionSettings.interpolation_delay]): each next state of the
# value comes after the display has passed the start of its blend, and the copies jump.
func _check_read_period(schema: NetSchema, what: String) -> void:
	var ticks := schema.get_blend_read_ticks()
	if _side != _Side.CLIENT or ticks <= 1 or ticks < _session._delay_ticks or _slow_schemas.has(schema):
		return
	_slow_schemas[schema] = true
	push_warning(("NetWorld: %s: its copies blend a value the server reads every %d ticks, and they are shown %.1f"
			+ " ticks behind the server (interpolation_delay; one tick over a transport in memory): its states come too"
			+ " late to be blended, and the copies jump. Read it more often or show the copies later.")
			% [what, ticks, _session._delay_ticks])


# Whether the state of [param node] with the values it has now, [param params] (values by path) put over them, fits in
# a packet, for its owner's player and for the others. Pushes an error if it does not.
func _fits_state(layout: NetLayout, node: Node, what: String, params := {}) -> bool:
	var values := layout.read(node)
	for index in layout.types.size():
		var property := layout.schema.properties[index]
		if params.has(property.path):
			var type := layout.types[index]
			values[index] = NetCodec.quantize(type, type_convert(params[property.path], type), property.precision)
	var buffer := StreamPeerBuffer.new()
	for owner_view: bool in [true, false]:
		buffer.clear()
		layout.write(buffer, values, owner_view, true)
		if buffer.get_size() > NetLayout.MAX_STATE_BYTES:
			push_error("NetWorld: %s: the state takes %d bytes, more than %d: send fewer or smaller properties."
					% [what, buffer.get_size(), NetLayout.MAX_STATE_BYTES])
			return false
	return true


# A new event of this tick with its arguments written; null with an error if it cannot be sent.
func _event(event_name: StringName, args: Array, lifetime: float, what: String) -> NetEvent:
	var name_bytes := str(event_name).to_utf8_buffer().size()
	if name_bytes == 0 or name_bytes > NetEvent.MAX_NAME_BYTES or args.size() > NetEvent.MAX_ARGS \
			or not is_finite(lifetime) or lifetime < 0.0:
		push_error("NetWorld: %s: an event has a name of 1 to %d bytes, at most %d arguments and a lifetime of 0"
				% [what, NetEvent.MAX_NAME_BYTES, NetEvent.MAX_ARGS] + " seconds or more.")
		return null
	var buffer := StreamPeerBuffer.new()
	NetCodec.put_varuint(buffer, args.size())
	for arg: Variant in args:
		if not NetCodec.write_tagged(buffer, arg):
			push_error("NetWorld: %s: an event's argument of the type %s cannot be sent." % [what,
					type_string(typeof(arg))])
			return null
	if buffer.get_size() > NetEvent.MAX_ARGS_BYTES:
		push_error("NetWorld: %s: the event's arguments take %d bytes, more than %d." % [what, buffer.get_size(),
				NetEvent.MAX_ARGS_BYTES])
		return null
	var event := NetEvent.new()
	event.tick = _session.get_tick()
	event.lifetime = ceili(lifetime * Engine.physics_ticks_per_second)
	event.name = event_name
	event.args = args.duplicate()
	event.data = buffer.data_array
	return event


static func _hash_of(text: String) -> int:
	var hashing := HashingContext.new()
	hashing.start(HashingContext.HASH_SHA256)
	if not text.is_empty():
		hashing.update(text.to_utf8_buffer())
	return hashing.finish().decode_s64(0)


# The level's networked objects under [param node] in tree order; the parts that only the server has are left out.
func _scan(root: Node, node: Node, hidden: bool, server_parts: Dictionary, nodes: Array[Node],
		schemas: Array[NetSchema]) -> void:
	for child in node.get_children():
		if child.is_queued_for_deletion():
			continue
		var inside := hidden or server_parts.has(child.get_instance_id())
		var schema := _schemas.schema_of(child)
		if schema != null:
			if inside:
				push_error("NetWorld: %s is a networked object in a part that only the server has; it is left out."
						% root.get_path_to(child))
			else:
				nodes.append(child)
				schemas.append(schema)
				for part_path in schema.server_only:
					var part := child.get_node_or_null(part_path)
					if part != null:
						server_parts[part.get_instance_id()] = true
		_scan(root, child, inside, server_parts, nodes, schemas)


# Adds a problem for each networked node under [param node] that has no record. An object made during play is one
# object with everything in it.
func _find_unrecorded(root: Node, node: Node, problems: PackedStringArray) -> void:
	for child in node.get_children():
		var record := _record_of(child)
		if _space_by_root.has(child.get_instance_id()) or (record != null and not record.authored):
			continue
		if record == null and not child.is_queued_for_deletion() and _schemas.schema_of(child) != null:
			problems.append("%s in space %d is a networked object without a record." % [root.get_path_to(child),
					_space_by_root[root.get_instance_id()].id])
		_find_unrecorded(root, child, problems)
