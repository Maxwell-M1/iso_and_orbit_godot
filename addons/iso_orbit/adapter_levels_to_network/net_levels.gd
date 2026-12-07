@tool
class_name NetLevels
extends Node
## The levels of a game played over the network ([NetSession]). On the server each level of a [LevelSet] is a space
## of the session's world: registered when the level is made, before it enters its world, and taken away when it
## leaves. An object moved into a level ([method NetWorld.move_to_space]) goes into the level itself, as its copy does
## in a player's game, not into the set's container; a level loads once for all who ask for it ([method load_level]);
## and an object travels to the spawn point of a level ([method travel]). The adapter has the mechanisms only: who
## travels, with whom and when, where newcomers arrive and when a level goes are the game's.
##
## The set's levels that are there when the session starts serving, its [member LevelSet.initial_level] among them,
## become spaces then. A session taken out of the tree ends without signals ([NetSession]): its requests and travels
## hear nothing then, as its objects.
##
## In a player's game the level follows the level of the player's objects ([signal NetWorld.space_announced]) on
## [member level_host]: the host loads it in a held change ([method LevelHost.change_level]), the level is described as
## it is made ([method NetWorld.describe_space]), and once everything of it has come the host puts it in place
## ([method get_following] says where this is). A newer level ends the change under way and starts its own. A level
## that cannot be loaded, differs from the server's or does not come complete within [member sync_timeout] ends the
## following: [signal following_failed], and the player leaves the session. While the session runs, the host neither
## pauses the game nor changes the level for a portal ([member LevelHost.pause_game],
## [member LevelHost.portals_change_level]: given back after), and a change the game starts itself is cancelled with
## an error.

## Client: the player's game cannot follow the level of its player, for [param reason] (one of the constants below),
## and leaves the session now.
signal following_failed(reason: StringName)

## Client: where the following of the player's level is ([method get_following]).
enum Following {
	## The player's game is on the level of its player, or no session runs.
	NONE,
	## The host loads the level; once it is made, it is described.
	LOADING,
	## The level is described: the server sends what is on it ([member sync_timeout]).
	WAIT_SYNC,
	## Everything has come: the host puts the level in place.
	SWAPPING,
}

## The level could not be loaded or described, or its change was cancelled by someone else.
const LOAD_FAILED := &"load_failed"
## The level made in the player's game differs from the server's: the two games are not the same version.
const LEVEL_DIFFERS := &"level_differs"
## The level did not come complete within [member sync_timeout].
const SYNC_TIMEOUT := &"sync_timeout"

## Server: how long a travelling object a player controls stays in transit after it has arrived, at most, waiting for
## the player's client to hold its new level complete ([signal NetWorld.slot_space_synced]), s.
@export_range(1.0, 120.0, 0.5, "suffix:s") var arrival_timeout := 30.0
## Client: how long the player's game waits for a level it has described to come complete, counted while it is
## connected (an outage does not use it up), s.
@export_range(1.0, 120.0, 0.5, "suffix:s") var sync_timeout := 15.0

@export_group("Nodes")
## The session whose world the levels are in.
@export var session: NetSession:
	set(value):
		session = value
		update_configuration_warnings()
## Server: the levels.
@export var level_set: LevelSet
## Client: the host of the player's level.
@export var level_host: LevelHost


# A travel under way ([method travel]): the object, the player it belongs to, the operation and the load it waits for,
# the spawn point asked for, and, once the object has arrived, the wait for the player's client.
class _Travel:
	var node: Node
	var node_id := 0
	var slot_id := 0
	var operation: NetOperation
	var request: NetLevelLoad
	var spawn_name := &"default"
	var space: NetSpace
	var arrival: NetOperation


# The loads by scene file: the requests holding the level, whether the adapter added it to the set, and whether
# anything has moved into it since.
class _Load:
	var requests: Array[NetLevelLoad] = []
	var added := false
	var used := false


# Client: the level followed and where that is; the ticks waited for it while connected; whether its change waits for
# the host's change before it to end.
class _Following:
	var space: NetSpace
	var state := Following.LOADING
	var waited := 0
	var waiting := true


# Server: the spaces of the set's levels by the level's instance id, and the levels by space number.
var _spaces := {}
var _levels := {}
var _loads := {}
# The levels whose space goes first ([method remove_level]), by space number.
var _removing := {}
# The travels under way, by the instance id of the travelling node.
var _travels := {}
var _world: NetWorld
# Client: the world while the player is in a session, and the level it follows.
var _copies: NetWorld
var _following: _Following
# Client: the host's change under way is the adapter's, from the request to its end; the adapter has asked to cancel
# it.
var _own_change := false
var _dropping := false
# Client: the host's settings before the session.
var _host_pause := true
var _host_portals := true


func _get_configuration_warnings() -> PackedStringArray:
	var warnings := PackedStringArray()
	if session == null:
		warnings.append("Assign Session to connect the levels to the network.")
	return warnings


func _ready() -> void:
	if Engine.is_editor_hint():
		return
	if session == null:
		push_warning("NetLevels: no session is set; the levels are not played over the network.")
		return
	# A game can supply its level endpoint in code before this node enters the tree.
	if level_set == null and level_host == null:
		push_warning("NetLevels: assign Level Set or Level Host before the adapter enters the tree.")
	session.state_changed.connect(_on_state_changed)
	if level_set != null:
		level_set.level_made.connect(_on_level_made)
		level_set.level_added.connect(_on_level_added)
		level_set.level_leaving.connect(_on_level_leaving)
		level_set.level_add_failed.connect(_on_level_add_failed)
	if level_host != null:
		level_host.level_change_started.connect(_on_change_started)
		level_host.level_built.connect(_on_level_built)
		level_host.level_loaded.connect(_on_level_loaded)
		level_host.level_change_finished.connect(_on_change_finished)
		level_host.level_change_failed.connect(_on_change_failed)
		level_host.level_change_cancelled.connect(_on_change_cancelled)
	_on_state_changed(session.get_state())


# Client: the level followed waits complete within its time, counted while the player is connected.
func _physics_process(_delta: float) -> void:
	if Engine.is_editor_hint():
		return
	if _following == null or _following.state != Following.WAIT_SYNC \
			or session.get_state() != NetSession.State.CONNECTED:
		return
	_following.waited += 1
	if _following.waited >= ceili(sync_timeout * Engine.physics_ticks_per_second):
		_fail(SYNC_TIMEOUT)


## Server: the space of [param level], a level of the set; null if it has none.
func get_space(level: Node3D) -> NetSpace:
	return _spaces.get(level.get_instance_id()) if level != null else null


## Server: the level of [param space]; null if it is no level of the set.
func get_level(space: NetSpace) -> Node3D:
	return _levels.get(space.id) if space != null else null


## Server: a request for the level of the scene at [param path]: if the set does not have it and is not loading it,
## the adapter adds it ([method LevelSet.add_level]). The request hears [signal NetLevelLoad.ready] once the level's
## objects are in play, also for a level that is there already, or [signal NetLevelLoad.failed]; null with an error if
## the session does not serve. Let it go with [method NetLevelLoad.release] once it is no longer needed.
func load_level(path: String) -> NetLevelLoad:
	if not _serving("load_level"):
		return null
	var file := LevelSet.file_of(path)
	var request := NetLevelLoad.new()
	request.path = file if not file.is_empty() else path
	request._levels = self
	request._operation = _world.start_operation()
	request._operation.finished.connect(request._on_finished)
	request._operation.cancelled.connect(request._on_cancelled)
	var level := level_set.get_level(request.path)
	var adding := level == null and not level_set.is_loading(request.path)
	var error := OK
	if level != null and get_space(level) == null:
		error = ERR_UNAVAILABLE
	elif adding:
		error = level_set.add_level(request.path)
	if error != OK:
		# A request that fails at once holds nothing.
		_fail_request(request, error)
		return request
	var entry: _Load = _loads.get(request.path)
	if entry == null:
		entry = _Load.new()
		_loads[request.path] = entry
	entry.requests.append(request)
	entry.added = entry.added or adding
	var space := get_space(level)
	if space != null and space.state == NetSpace.State.ACTIVE:
		_ready_request(request, space)
	return request


## Server: takes [param level], a level of the set, away: first its space, whose objects hear their despawning
## ([constant NetWorld.SPACE_REMOVED]) in the next apply phase, then the level from the set
## ([method LevelSet.remove_level]). A level the game takes from the set itself loses its space at once, and its
## objects hear nothing if it is freed before the world's next apply phase.
func remove_level(level: Node3D) -> void:
	var space := get_space(level)
	if space == null or not _serving("remove_level"):
		if level_set != null:
			level_set.remove_level(level)
		return
	_removing[space.id] = level
	_world.remove_space(space)


## Server: [param node], an object made during play, travels to the level of the scene at [param path] and arrives at
## its spawn point [param spawn_name]: it is in transit at once ([method NetWorld.set_in_transit]), the level loads
## ([method load_level]), and once it is in play the operation finishes, in an apply phase, and the object moves there,
## to the nearest free place of the spawn point, facing its way at the size it has in the world (a parent's scale
## included); the level may be the one it is on. An object a player controls stays in transit until the player's client
## holds the level complete, or [member arrival_timeout]. The operation is cancelled if the object
## changes its owner or space, leaves the play or its player leaves before, if [param timeout] (s, 0: none) passes, if
## the level cannot come, or by [method NetOperation.cancel]; the load is let go and the object is no longer in
## transit then. A new travel of the same object cancels the one before. Null with an error if it cannot start.
func travel(node: Node, path: String, spawn_name := &"default", timeout := 0.0) -> NetOperation:
	if not _serving("travel"):
		return null
	var operation := _world.start_operation(_world.get_owner_slot(node), node, timeout)
	if operation == null:
		return null
	var previous: _Travel = _travels.get(node.get_instance_id())
	if previous != null:
		_end_travel(previous)
	var trip := _Travel.new()
	trip.node = node
	trip.node_id = node.get_instance_id()
	trip.slot_id = operation.slot_id
	trip.operation = operation
	trip.spawn_name = spawn_name
	_travels[trip.node_id] = trip
	operation.finished.connect(_arrive.bind(trip))
	operation.cancelled.connect(_on_travel_cancelled.bind(trip))
	_world.set_in_transit(node)
	trip.request = load_level(path)
	trip.request.ready.connect(_on_travel_ready.bind(trip))
	trip.request.failed.connect(_on_travel_failed.bind(trip))
	return operation


## Client: where the following of the player's level is.
func get_following() -> Following:
	return _following.state if _following != null else Following.NONE


## Client: [param control], the game's overlay of the connection (a lost link, a failure), takes clicks and keys while
## the host's loading screen is up ([method LoadingScreen.let_input_through]). Register it once the host has its
## screen.
func register_overlay(control: Control) -> void:
	if level_host != null and level_host.loading_screen != null:
		level_host.loading_screen.let_input_through(control)


func _on_state_changed(state: NetSession.State) -> void:
	# A session taken out of the tree ends without signals: a new start serves anew.
	if _world != null:
		_forget()
	var playing := state in [NetSession.State.CONNECTING, NetSession.State.CONNECTED, NetSession.State.LOST,
			NetSession.State.RECONNECTING]
	if _copies != null and (not playing or state == NetSession.State.CONNECTING):
		_part()
	if playing and _copies == null and level_host != null:
		_join()
	if state != NetSession.State.SERVING:
		return
	_world = session.world
	_connect_world(true)
	if level_set != null:
		for level in level_set.get_levels():
			_add_space(level)


# The session no longer serves: its world has forgotten the spaces, and the operations ended with it.
func _forget() -> void:
	_connect_world(false)
	_world = null
	_spaces.clear()
	_levels.clear()
	_removing.clear()
	_travels.clear()
	# Nothing comes of its requests any more: they hold no one.
	for entry: _Load in _loads.values():
		for request in entry.requests:
			request._levels = null
			request._let_go_listeners()
	_loads.clear()


func _connect_world(on: bool) -> void:
	for connection: Array in [[_world.space_activated, _on_space_activated], [_world.space_removed, _on_space_removed],
			[_world.space_changed, _on_space_changed], [_world.slot_space_synced, _on_slot_space_synced]]:
		var heard := connection[0] as Signal
		if on and not heard.is_connected(connection[1]):
			heard.connect(connection[1])
		elif not on and heard.is_connected(connection[1]):
			heard.disconnect(connection[1])


# A level of the set is made, not in its world yet: it becomes a space now.
func _on_level_made(level: Node3D) -> void:
	if _world != null:
		_add_space(level)


func _add_space(level: Node3D) -> void:
	if _spaces.has(level.get_instance_id()):
		return
	var space := _world.add_space(level, LevelSet.file_of(level.scene_file_path))
	if space == null:
		return
	space.placement = _place.bind(level)
	_spaces[level.get_instance_id()] = space
	_levels[space.id] = level


# A level the adapter added is in place: if every request let it go meanwhile, it goes again.
func _on_level_added(level: Node3D) -> void:
	var entry: _Load = _loads.get(level.scene_file_path)
	if entry != null and entry.requests.is_empty() and entry.added and not entry.used:
		_loads.erase(level.scene_file_path)
		remove_level(level)


func _on_level_add_failed(path: String, error: Error) -> void:
	var entry: _Load = _loads.get(path)
	if entry == null:
		return
	_loads.erase(path)
	for request in entry.requests:
		_fail_request(request, error)


# A level leaves the set: its space goes now, if it has not gone first ([method remove_level]), and the requests whose
# level has not come into play fail.
func _on_level_leaving(level: Node3D) -> void:
	var space: NetSpace = _spaces.get(level.get_instance_id())
	_spaces.erase(level.get_instance_id())
	var entry: _Load = _loads.get(level.scene_file_path)
	_loads.erase(level.scene_file_path)
	if entry != null:
		for request in entry.requests:
			if request.state == NetLevelLoad.State.LOADING:
				_fail_request(request, ERR_UNAVAILABLE)
	if space == null:
		return
	_levels.erase(space.id)
	_removing.erase(space.id)
	if _world != null and space.state != NetSpace.State.REMOVING and space.state != NetSpace.State.REMOVED:
		_world.remove_space(space)


# The objects of a level are in play: its requests are ready, in this apply phase.
func _on_space_activated(space: NetSpace) -> void:
	var level: Node3D = _levels.get(space.id)
	var entry: _Load = _loads.get(level.scene_file_path) if level != null else null
	if entry == null:
		return
	for request in entry.requests:
		if request.state == NetLevelLoad.State.LOADING:
			_ready_request(request, space)


# A space taken away first ([method remove_level]): now its level leaves the set.
func _on_space_removed(space: NetSpace) -> void:
	var level: Node3D = _removing.get(space.id)
	_removing.erase(space.id)
	if level != null and is_instance_valid(level) and level_set != null:
		level_set.remove_level(level)


func _ready_request(request: NetLevelLoad, space: NetSpace) -> void:
	request.space = space
	request._operation.complete()


func _fail_request(request: NetLevelLoad, error: Error) -> void:
	request.error = error
	request._operation.cancel()


# [param request] is let go ([method NetLevelLoad.release]).
func _release(request: NetLevelLoad) -> void:
	var entry: _Load = _loads.get(request.path)
	if entry == null or not entry.requests.has(request):
		return
	entry.requests.erase(request)
	if not entry.requests.is_empty():
		return
	var level := level_set.get_level(request.path)
	if not entry.added or entry.used:
		_loads.erase(request.path)
	elif level != null:
		# A level still loading goes once it is in place (_on_level_added).
		_loads.erase(request.path)
		remove_level(level)


# The placement of the space of [param level]: an object moved into it goes into the level itself, the root of its
# space, as its copy does in a player's game (not into the set's container, which lies outside the space), placed
# before it enters the level's world.
func _place(node: Node, _space: NetSpace, at: Transform3D, level: Node3D) -> void:
	if not is_instance_valid(level):
		push_error("NetLevels: %s cannot be put into a level that is gone." % node)
		return
	var entry: _Load = _loads.get(level.scene_file_path)
	if entry != null:
		entry.used = true
	# As the world moves a node: an owner left behind would not be above it.
	node.owner = null
	if node.get_parent() != null:
		node.get_parent().remove_child(node)
	if node is Node3D:
		# Nothing in the level's world is above the level: its transform is the global one.
		(node as Node3D).transform = level.transform.affine_inverse() * at
	level.add_child(node)


# The level of [param trip] is in play: the object moves to the nearest free place of the spawn point, facing its
# way, at its own size.
func _arrive(trip: _Travel) -> void:
	var space := trip.request.space
	var level: Node3D = _levels.get(space.id) if space != null else null
	if level == null or not is_instance_valid(trip.node):
		_end_travel(trip)
		return
	var spawn := level_set.find_spawn_point(level, trip.spawn_name)
	var at := Transform3D.IDENTITY
	if spawn != null:
		# The size of the object in the world, a parent's included: it stays as it is.
		var size := Vector3.ONE
		var node_3d := trip.node as Node3D
		if node_3d != null:
			size = (node_3d.global_basis if node_3d.is_inside_tree() else node_3d.basis).get_scale()
		at.basis = Basis.looking_at(spawn.get_facing()).scaled_local(size)
		var body := trip.node as CollisionObject3D
		at.origin = spawn.find_free_place_with_basis(body, _world.get_placement_basis(body, at.basis)) \
				if body != null else spawn.global_position
	else:
		push_warning("NetLevels: the level %s has no spawn point \"%s\" nor a \"default\" one; %s arrives at its"
				% [level.scene_file_path, trip.spawn_name, trip.node] + " origin.")
	trip.space = space
	var within := _world.get_space(trip.node) == space
	if _world.move_to_space(trip.node, space, at) != OK:
		_end_travel(trip)
		return
	# Now something is in the level: it stays when the request goes.
	var entry: _Load = _loads.get(level.scene_file_path)
	if entry != null:
		entry.used = true
	trip.request.release()
	# A travel within the object's level changes no space, and no signal tells of the move: it has arrived now.
	if within:
		_wait_for_client(trip, null)


# An object has moved: a travelling one has arrived, and waits in transit for its player's client, if it has one.
func _on_space_changed(node: Node, _previous: NetSpace) -> void:
	var trip: _Travel = _travels.get(node.get_instance_id())
	if trip != null and trip.space == _world.get_space(node) and trip.arrival == null:
		_wait_for_client(trip, node)


# [param trip] has arrived: an object its player controls stays in transit until the player's client holds the level
# complete. The wait is bound to [param bound]'s epoch, or to the player only if null (the move is still to be done).
func _wait_for_client(trip: _Travel, bound: Node) -> void:
	if trip.slot_id == 0 or not _world.get_controlled(trip.slot_id).has(trip.node) \
			or _world.is_space_synced(trip.slot_id, trip.space):
		_end_travel(trip)
		return
	trip.arrival = _world.start_operation(trip.slot_id, bound, arrival_timeout)
	if trip.arrival == null:
		_end_travel(trip)
		return
	trip.arrival.finished.connect(_end_travel.bind(trip))
	trip.arrival.cancelled.connect(_on_arrival_cancelled.bind(trip))


func _on_slot_space_synced(slot: PlayerSlot, space: NetSpace) -> void:
	for trip: _Travel in _travels.values():
		if trip.arrival != null and trip.slot_id == slot.id and trip.space == space:
			trip.arrival.complete()


func _on_travel_ready(_space: NetSpace, trip: _Travel) -> void:
	trip.operation.complete()


func _on_travel_failed(_error: Error, trip: _Travel) -> void:
	trip.operation.cancel()


func _on_travel_cancelled(_reason: StringName, trip: _Travel) -> void:
	_end_travel(trip)


func _on_arrival_cancelled(_reason: StringName, trip: _Travel) -> void:
	_end_travel(trip)


# [param trip] ends: its load is let go and its object is no longer in transit, unless a newer travel has it.
func _end_travel(trip: _Travel) -> void:
	if trip.request != null:
		trip.request.release()
	if trip.operation.is_running():
		trip.operation.cancel()
	if trip.arrival != null and trip.arrival.is_running():
		trip.arrival.cancel()
	if _travels.get(trip.node_id) != trip:
		return
	_travels.erase(trip.node_id)
	if _world != null and is_instance_valid(trip.node) and _world.is_in_transit(trip.node):
		_world.set_in_transit(trip.node, false)


# --- The player's game ---


# Client: the player is in a session: the host follows the server from now on.
func _join() -> void:
	_copies = session.world
	_host_pause = level_host.pause_game
	_host_portals = level_host.portals_change_level
	level_host.pause_game = false
	level_host.portals_change_level = false
	_copies.space_announced.connect(_on_space_announced)
	_copies.space_synced.connect(_on_space_synced)
	_copies.space_removed.connect(_on_followed_space_removed)


# Client: the session is over: the change under way ends, and the host has its settings back.
func _part() -> void:
	_copies.space_announced.disconnect(_on_space_announced)
	_copies.space_synced.disconnect(_on_space_synced)
	_copies.space_removed.disconnect(_on_followed_space_removed)
	_copies = null
	_following = null
	if not is_instance_valid(level_host):
		return
	if _own_change:
		_drop_change()
	level_host.pause_game = _host_pause
	level_host.portals_change_level = _host_portals


# Client: the player's objects are in another level now: the change under way ends, and the level's own starts once
# the host has no other.
func _on_space_announced(space: NetSpace) -> void:
	var following := _Following.new()
	following.space = space
	_following = following
	if level_host.is_changing():
		if _own_change:
			_drop_change()
		else:
			push_error("NetLevels: a change of the level that the game started itself is cancelled: in a session the"
					+ " player's level follows the server's.")
			level_host.cancel_change()
	_start_waiting()


# Client: a change the game starts itself in a session is cancelled.
func _on_change_started(path: String) -> void:
	if _copies == null or _own_change:
		return
	push_error("NetLevels: the change of the level to \"%s\" that the game started itself is cancelled: in a session"
			% path + " the player's level follows the server's.")
	level_host.cancel_change()


# Client: the change of the level followed starts, once the host has no other change.
func _start_waiting() -> void:
	var following := _following
	if following == null or not following.waiting or level_host.is_changing():
		return
	if level_host.change_level(following.space.key, &"default", "", true) != OK:
		_fail(LOAD_FAILED)
		return
	following.waiting = false
	_own_change = true
	_dropping = false


# Client: the level followed is made, not in the tree yet: it is described now, and the server sends what is on it.
func _on_level_built(level: Node3D) -> void:
	var following := _following
	if not _own_change or _dropping or following == null or following.waiting \
			or following.state != Following.LOADING:
		return
	var error := _copies.describe_space(following.space, level)
	if error != OK:
		_fail(LEVEL_DIFFERS if error == ERR_INVALID_DATA else LOAD_FAILED)
		return
	following.state = Following.WAIT_SYNC


# Client: everything of the level followed has come: the host puts it in place.
func _on_space_synced(space: NetSpace) -> void:
	if _following == null or _following.space != space or _following.state != Following.WAIT_SYNC:
		return
	_following.state = Following.SWAPPING
	level_host.release_change()


# Client: the level followed is in place; the host's change goes on to its end by itself.
func _on_level_loaded(level: Node3D, _spawn: Node3D) -> void:
	if _own_change and _following != null and _following.state == Following.SWAPPING \
			and _following.space.root == level:
		_following = null


# Client: the level followed is gone before it came (the server removed it, or the player follows another one now):
# its change ends.
func _on_followed_space_removed(space: NetSpace) -> void:
	if _following == null or _following.space != space:
		return
	_following = null
	if _own_change:
		_drop_change()


func _on_change_finished(_level: Node3D) -> void:
	_own_change = false
	_dropping = false
	_start_waiting()


func _on_change_failed(_path: String, _error: Error) -> void:
	_change_ended()


func _on_change_cancelled(_path: String) -> void:
	_change_ended()


# Client: the host's change ended before it was done: one the level followed needed fails the following, unless the
# adapter itself let it go; a following that waited for the host starts.
func _change_ended() -> void:
	var needed := _own_change and not _dropping and _following != null and not _following.waiting
	_own_change = false
	_dropping = false
	if needed:
		_fail(LOAD_FAILED)
		return
	_start_waiting()


# Client: the adapter's change is no longer needed: cancelled (before the swap the old level stays). A host that has
# left the tree has ended it already, without a signal.
func _drop_change() -> void:
	_dropping = true
	if level_host.cancel_change() != OK:
		_own_change = false
		_dropping = false


# Client: the level followed cannot come: the player leaves the session.
func _fail(reason: StringName) -> void:
	var key := _following.space.key if _following != null else ""
	_following = null
	push_error("NetLevels: the player's game cannot follow its player to the level \"%s\" (%s); it leaves the session."
			% [key, reason])
	following_failed.emit(reason)
	if _copies != null and session.get_state() != NetSession.State.CLOSED:
		session.leave()


func _serving(what: String) -> bool:
	if _world != null and level_set != null:
		return true
	push_error("NetLevels: %s: the session does not serve, or no level set is set." % what)
	return false
