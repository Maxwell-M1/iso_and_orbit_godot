class_name DemoTravelPolicy
extends Node
## The demo's rules for the levels of a game over the network, on the mechanisms of [NetLevels]: who travels, with
## whom, where a newcomer appears and when a level goes. Put one beside the [NetLevels] of the server's game and of each
## player's game: both register the command of a portal ([constant TRAVEL_COMMAND]) before the session starts.
##
## A player's game asks to travel when its player takes a portal of its level
## ([signal LevelHost.portal_travel_requested]): the command names the portal and the character the player controls in
## it, and runs on the server right after the frame of input the game made last, so the server sees the character where
## the game had it. The server checks that the portal is on the character's level, lets the character travel
## ([method LevelPortal.is_traveller]: on the server too the players' characters must be in the portal's group) and has
## it ([method LevelPortal.has_body]), and starts the travel ([method travel]).
##
## With [member travel_together] one travel takes everyone along, as a game on one computer has one level: the player
## who took the portal is in transit at once, and once the level is in play, everyone on the old level then (a newcomer
## who came meanwhile too) travels there, and newcomers appear there from then on. Off: each player travels alone, and
## newcomers appear on [member LevelSet.initial_level]. A newcomer gets a character of [member character_kind] at a free
## place of the arrival level's "default" spawn point, under its control, or beside the host of the game
## ([member newcomers_near_host]); a player who leaves takes its objects along.
## A level that players have been on and that has none left goes after [member empty_level_delay], unless it is the
## arrival level or a travel goes there; a level the game added itself stays until players have been on it.

## The command a player's game sends to travel by a portal: the portal's path from its level.
const TRAVEL_COMMAND := &"travel"
## The event of a player's character the server sends to that player's game alone when a travel the character asked
## for or made ends with it on the level it set off from: the portal does not let it travel, the character is not in
## it, the travel cannot start or is called off, or it leads to a place on the same level. The game brings its hero
## back, as it dissolves while it waits for the travel.
const STAYS_ON_LEVEL := &"stays_on_level"
## How long [constant STAYS_ON_LEVEL] may take to reach the game, s: the word outlives a short loss of the connection.
## A game that never hears it brings its hero back by itself after a while.
const STAYS_LIFETIME := 10.0
# How often the server looks for levels without players, in physics ticks.
const _LOOK_TICKS := 15

## Server: one travel takes everyone on the level along, and newcomers appear on the level of the others. Off: each
## player travels alone, and newcomers appear on [member LevelSet.initial_level].
@export var travel_together := true
## Server: the kind ([NetKinds]) a newcomer's character is made of. Empty: the game makes the players' characters
## itself.
@export var character_kind := &"hero"
## Server: the group a newcomer's character joins, so that the portals and use zones of the server's levels let it act.
## The players' games keep the group to their own hero: the copies of the others are not in it, and set nothing off.
## Empty: none.
@export var character_group := &"player"
## Server: a newcomer appears beside the host, the player of the server's own process ([member PlayerSlot.is_local]), on
## the host's level, at a free place ([method SpawnPoint.find_free_place_around]). Without a host in play there, while
## the host is in transit, while everyone travels together ([member travel_together]) or with no free place beside it,
## the newcomer appears at the arrival level's spawn point, as with this off. A dedicated server has no host.
@export var newcomers_near_host := true
## Server: how long a level that players have been on stays once none is left, s.
@export_range(0.0, 120.0, 0.5, "suffix:s") var empty_level_delay := 5.0

@export_group("Nodes")
## The session whose levels these are.
@export var session: NetSession
## The levels of the session: on the server its [member NetLevels.level_set], in a player's game its
## [member NetLevels.level_host].
@export var net_levels: NetLevels


# A travel of everyone ([member travel_together]) waits for its level: the one who started it, its travel, the level
# it leaves and the one it goes to.
class _Group:
	var starter: Node
	var operation: NetOperation
	var source: NetSpace
	var path := ""
	var spawn_name := &"default"


var _world: NetWorld
# Server: the arrival level's scene file; the group waiting for its level; the travels this policy started, with the
# file each goes to; the players waiting for the arrival level to be in play; the levels players have been on, and
# the session tick each has had none since, by space number.
var _arrival := ""
var _group: _Group
var _trips := {}
var _waiting: Array[int] = []
var _visited := {}
var _empty_since := {}


func _ready() -> void:
	if session == null or net_levels == null:
		push_warning("DemoTravelPolicy: no session or no NetLevels is set; the demo's travels are off.")
		return
	session.register_command(TRAVEL_COMMAND, [TYPE_STRING], _on_travel_command, true)
	session.state_changed.connect(_on_state_changed)
	session.slot_joined.connect(_on_slot_joined)
	session.slot_left.connect(_on_slot_left)
	if net_levels.level_host != null:
		net_levels.level_host.portal_travel_requested.connect(_on_portal_travel_requested)
	_on_state_changed(session.get_state())


## Server: [param node] travels to the level of the scene at [param path], to its spawn point [param spawn_name], and
## with [member travel_together] everyone on its level once that level is in play. Returns the travel of [param node]
## ([method NetLevels.travel]); null if it cannot start.
func travel(node: Node, path: String, spawn_name := &"default") -> NetOperation:
	if _world == null:
		push_error("DemoTravelPolicy: travel: the session does not serve.")
		return null
	var source := _world.get_space(node)
	var operation := _start_trip(node, path, spawn_name)
	if operation == null or not travel_together:
		return operation
	var previous := _group
	var group := _Group.new()
	group.starter = node
	group.operation = operation
	group.source = source
	group.path = LevelSet.file_of(path)
	group.spawn_name = spawn_name
	_group = group
	operation.finished.connect(_on_group_ready.bind(group))
	operation.cancelled.connect(_on_group_cancelled.bind(group))
	# The newer travel counts: the one who started the older goes with this one, if it is on the level then.
	if previous != null and previous.starter != node and previous.operation.is_running():
		previous.operation.cancel()
	return operation


## Server: the level newcomers appear on; null while it is not in place.
func get_arrival_level() -> Node3D:
	var level_set: LevelSet = net_levels.level_set if net_levels != null else null
	return level_set.get_level(_arrival) if level_set != null and not _arrival.is_empty() else null


func _on_state_changed(state: NetSession.State) -> void:
	# A session taken out of the tree ends without signals: a new start serves anew.
	if _world != null:
		_forget()
	if state != NetSession.State.SERVING or net_levels.level_set == null:
		return
	_world = session.world
	_world.space_activated.connect(_on_space_activated)
	_world.space_changed.connect(_on_space_changed)
	_arrival = LevelSet.file_of(net_levels.level_set.initial_level)


# The session no longer serves: nothing of it waits any more.
func _forget() -> void:
	if _world != null:
		for connection: Array in [[_world.space_activated, _on_space_activated],
				[_world.space_changed, _on_space_changed]]:
			if (connection[0] as Signal).is_connected(connection[1]):
				(connection[0] as Signal).disconnect(connection[1])
	_world = null
	_arrival = ""
	_group = null
	_trips.clear()
	_waiting.clear()
	_visited.clear()
	_empty_since.clear()


# Server: the levels without players go; the travels that have ended are forgotten.
func _physics_process(_delta: float) -> void:
	if _world == null or session.get_tick() % _LOOK_TICKS != 0:
		return
	var targets := {}
	for operation: NetOperation in _trips.keys():
		if operation.is_running():
			targets[_trips[operation]] = true
		else:
			_trips.erase(operation)
	var players := {}
	for slot in session.get_slots():
		for node in _world.get_controlled(slot.id):
			var space := _world.get_space(node)
			if space != null:
				players[space.id] = true
	var present := {}
	for level in net_levels.level_set.get_levels():
		var space := net_levels.get_space(level)
		if space == null or space.state != NetSpace.State.ACTIVE:
			continue
		present[space.id] = true
		if players.has(space.id):
			_visited[space.id] = true
			_empty_since.erase(space.id)
			continue
		if not _visited.has(space.id) or level.scene_file_path == _arrival or targets.has(level.scene_file_path):
			_empty_since.erase(space.id)
			continue
		var since: int = _empty_since.get(space.id, session.get_tick())
		_empty_since[space.id] = since
		if session.get_tick() - since >= roundi(empty_level_delay * Engine.physics_ticks_per_second):
			net_levels.remove_level(level)
	# What is known of the levels that have gone goes with them.
	for known: Dictionary in [_visited, _empty_since]:
		for id: int in known.keys():
			if not present.has(id):
				known.erase(id)


# The travel of [param node] alone, remembered until it ends: its level does not go meanwhile. If it ends with
# [param node] on the level it sets off from, its player's game hears so ([constant STAYS_ON_LEVEL]). The world moves
# the object and ends its transit only in its next apply phase, so the travel's own facts decide, not the world.
func _start_trip(node: Node, path: String, spawn_name: StringName) -> NetOperation:
	var level := net_levels.get_level(_world.get_space(node))
	var operation := net_levels.travel(node, path, spawn_name)
	if operation != null:
		var file := LevelSet.file_of(path)
		_trips[operation] = file
		var node_id := node.get_instance_id()
		operation.finished.connect(_on_trip_finished.bind(node_id, level != null and level.scene_file_path == file))
		operation.cancelled.connect(_on_trip_cancelled.bind(operation, node_id))
	return operation


# Server: the travel of the object [param node_id] has arrived; one [param within] the level it set off from tells its
# player's game.
func _on_trip_finished(node_id: int, within: bool) -> void:
	if within:
		_tell_stays(instance_from_id(node_id) as Node)


# Server: [param operation], the travel of the object [param node_id], is called off: by a call (its level cannot come,
# a newer travel takes its place) or by its deadline, the object stays where it was, and its player's game hears so;
# a newer travel of the same object tells in its turn. Called off as the object leaves, changes its owner or level, or
# as the session ends, it tells nothing.
func _on_trip_cancelled(reason: StringName, operation: NetOperation, node_id: int) -> void:
	if reason != NetOperation.CANCELLED_BY_CALL and reason != NetOperation.TIMEOUT:
		return
	for other: NetOperation in _trips.keys():
		if other != operation and other.is_running() and other.object_id == operation.object_id:
			return
	_tell_stays(instance_from_id(node_id) as Node)


# The level of [param group] is in play and its starter goes there now: so does everyone on the old level, and newcomers
# appear there from now on.
func _on_group_ready(group: _Group) -> void:
	if _group != group:
		return
	_group = null
	_arrival = group.path
	for slot in session.get_slots():
		for node in _world.get_controlled(slot.id):
			if node != group.starter and _world.get_space(node) == group.source:
				_start_trip(node, group.path, group.spawn_name)


func _on_group_cancelled(_reason: StringName, group: _Group) -> void:
	if _group == group:
		_group = null


# Server: a player's game asks for [param node], the character its player controls, to travel by the portal at
# [param portal_path] on the character's level.
func _on_travel_command(slot: PlayerSlot, node: Node, portal_path: String) -> void:
	var level := net_levels.get_level(_world.get_space(node))
	var portal: LevelPortal = level.get_node_or_null(NodePath(portal_path)) as LevelPortal if level != null else null
	var body := node as Node3D
	if portal == null or body == null or not level.is_ancestor_of(portal):
		push_warning("DemoTravelPolicy: the player %s asked to travel by \"%s\", which is no portal of the level of %s."
				% [slot.name, portal_path, node.name])
		_tell_stays(node)
		return
	if not portal.is_traveller(body):
		push_warning("DemoTravelPolicy: the portal %s lets only the bodies of the group \"%s\" travel; %s is not in it."
				% [portal.name, portal.traveller_group, node.name])
		_tell_stays(node)
		return
	# Not a mistake of the game: at the portal's edge the player's game may still see its predicted character inside
	# while the server's stands just out. The character stays, with no warning, and the game takes it back out.
	if not portal.has_body(body):
		_tell_stays(node)
		return
	# Once started, the travel tells the game itself if it ends on this level.
	if travel(body, portal.target_level, portal.target_spawn) == null:
		_tell_stays(node)


# Server: tells the game of the player of [param node] that it stays on its level ([constant STAYS_ON_LEVEL]).
func _tell_stays(node: Node) -> void:
	if _world != null and is_instance_valid(node) and _world.get_space(node) != null:
		_world.emit_event(node, STAYS_ON_LEVEL, [], NetEvent.Audience.OWNER, STAYS_LIFETIME)


# Server: a newcomer gets its character on the arrival level, once that level is in play.
func _on_slot_joined(slot: PlayerSlot) -> void:
	if _world != null and not character_kind.is_empty():
		_appear(slot.id)


# Server: a player who leaves takes its objects along.
func _on_slot_left(slot: PlayerSlot) -> void:
	_waiting.erase(slot.id)
	if _world == null:
		return
	for node in _world.get_owned(slot.id):
		_world.despawn(node)


# A player's character has come to a level: players have been on it, however briefly.
func _on_space_changed(node: Node, _previous: NetSpace) -> void:
	var slot_id := _world.get_owner_slot(node)
	var space := _world.get_space(node)
	if slot_id != 0 and space != null and _world.get_controlled(slot_id).has(node):
		_visited[space.id] = true


func _on_space_activated(space: NetSpace) -> void:
	if _waiting.is_empty() or net_levels.get_level(space) != get_arrival_level():
		return
	var waiting := _waiting.duplicate()
	_waiting.clear()
	for slot_id in waiting:
		if session.find_slot(slot_id) != null:
			_appear(slot_id)


# The character of the player [param slot_id] appears at a free place beside the host or of the arrival level's
# "default" spawn point, facing the point's way, under the player's control.
func _appear(slot_id: int) -> void:
	var host := _host_character(slot_id) if newcomers_near_host else null
	var level := net_levels.get_level(_world.get_space(host)) if host != null else get_arrival_level()
	var space: NetSpace = net_levels.get_space(level) if level != null else null
	if space == null or space.state != NetSpace.State.ACTIVE:
		if not _waiting.has(slot_id):
			_waiting.append(slot_id)
		return
	var spawn := net_levels.level_set.find_spawn_point(level)
	var facing := spawn.get_facing() if spawn != null else Vector3.FORWARD
	var at := Transform3D(Basis.looking_at(facing), spawn.global_position if spawn != null else level.global_position)
	var node := _world.spawn(character_kind, space, level.transform.affine_inverse() * at, {}, slot_id)
	if node == null:
		return
	if not character_group.is_empty():
		node.add_to_group(character_group, true)
	var body := node as CollisionObject3D
	if body != null:
		at.basis = _world.get_placement_basis(body, at.basis)
		var beside := Vector3(NAN, NAN, NAN)
		if host != null:
			var ignored: Array[RID] = []
			# The places beside the host are spaced and kept out of areas as at the level's spawn point.
			beside = SpawnPoint.find_free_place_around(host, host.global_transform, body, at.basis, ignored,
					spawn.spacing if spawn != null else 1.5, spawn.keep_out_of_areas if spawn != null else true)
		if not is_nan(beside.y):
			at.origin = beside
		elif spawn != null:
			at.origin = spawn.find_free_place_with_basis(body, at.basis)
		_world.move_to_space(body, space, level.transform.affine_inverse() * at)
	# A character turns its model, not its body, to face the way: by its teleport, before its first state is read.
	if node is GroundCharacter:
		node.ready.connect((node as GroundCharacter).teleport.bind(at.origin, facing), CONNECT_ONE_SHOT)
	_world.set_controlled(node)


# The character of the host, the player of the server's own process other than [param newcomer], in play on a level
# of the set and not in transit; null if there is none, or while everyone travels together.
func _host_character(newcomer: int) -> Node3D:
	if _group != null:
		return null
	for slot in session.get_slots():
		if not slot.is_local or slot.id == newcomer or slot.state != PlayerSlot.State.ACTIVE:
			continue
		for node in _world.get_controlled(slot.id):
			var space := _world.get_space(node)
			if node is CollisionObject3D and node.is_inside_tree() and space != null \
					and space.state == NetSpace.State.ACTIVE and net_levels.get_level(space) != null \
					and not _world.is_in_transit(node):
				return node as Node3D
	return null


# A player's game: its player takes [param portal]: the server is asked to let the character in it travel.
func _on_portal_travel_requested(portal: LevelPortal) -> void:
	if session.get_state() not in [NetSession.State.CONNECTED, NetSession.State.LOST,
			NetSession.State.RECONNECTING]:
		return
	var level := net_levels.level_host.get_current_level()
	if level == null or not level.is_ancestor_of(portal):
		return
	for node in session.world.get_controlled(session.get_slot_id()):
		var body := node as Node3D
		if body != null and portal.has_body(body) and portal.is_traveller(body):
			session.send_command(TRAVEL_COMMAND, [str(level.get_path_to(portal))], body)
			return
