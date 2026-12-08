extends "res://tests/check_suite.gd"
## Seeded scenarios of the stream to four clients over a poor network: the server's game spawns, changes (and marks
## the objects whose changed value the server does not read by itself), teleports, moves, hands over among the
## players, puts on carriers and takes off, detaches, frees and despawns objects, emits events and replaces levels,
## while packets come late, twice, or not at all, a client's address goes silent for a while, and a client's game
## crashes and comes back without its world; some seeds give each player a tight budget. The checks play the clients'
## levels. Every tick the records of every world agree with their trees and the stream's lists, every object hears its
## notifications in order, and no object's version grows twice in one tick; every so often the network and the game go
## quiet, and then each client's copies must be exactly the objects its player sees on the server, with the server's
## owner, space, epoch, role, carrier and the values of the player's audience. No player hears an event twice, no
## unexpected error or warning comes (a refresh that differs from the client's state warns), and no node is left
## outside the tree. A failing seed prints its operations and what the stream knew of the objects that disagree.
##
## The clients' games send commands all the while: of the slot, and for the player's hero, which takes frames of input,
## bound to its epoch or not, at times more than the server's rate allows. The server runs or refuses each at most
## once, the commands of a slot in the order of their numbers, each for the slot and object it was sent for; by the end
## of a quiet period each command the server acknowledged has run or has been refused. One client's game runs fast, a
## frame of input more every DRIFT_TICKS ticks; the frames waiting on the server never stay far over input_queue_frames
## for long.
##
## The players turn their heroes now and then, and their games predict them; the server's game moves, teleports and
## carries the heroes too. At the end of a quiet period, in which the players hold still, a player's hero is where the
## server has it, and its prediction has not been corrected for SETTLED ticks.

const Checks := preload("res://tests/net_world_checks.gd")
const Stream := preload("res://tests/net_stream_checks.gd")
const Fixture := preload("res://tests/net_world_fixture.gd")
const HeadingInput := preload("res://tests/net_test_heading_input.gd")
const PredictedCodec := preload("res://tests/net_test_predicted_codec.gd")
const SEEDS := 50
const TICKS := 600
# Every PERIOD ticks the network and the game go quiet for QUIET ticks; at their end the copies must agree.
const PERIOD := 150
const QUIET := 90
# How many ticks at the end of a quiet period a prediction is not corrected.
const SETTLED := 30
# A client's game crashes only this early in a period: its slot is lost and it is back before the quiet period ends.
const CRASH_PHASE := 20
const CLIENTS := 4
# The game of client number seed % CLIENTS runs fast: a frame of input more every DRIFT_TICKS ticks. More than
# QUEUE_SLACK frames over input_queue_frames wait for an object in play for at most QUEUE_TICKS ticks in a row: the
# frames of an outage drain by the ticks it idled, those of the fast clock are dropped within two seconds.
const DRIFT_TICKS := 5
const QUEUE_SLACK := 26
const QUEUE_TICKS := 180
const SERVER := "10.0.0.1"
const PORT := 7000

var _rng := RandomNumberGenerator.new()
var _box: Node
var _network: LoopbackNetwork
var _server: NetSession
var _world: NetWorld
var _kinds: NetKinds
var _schemas: NetSchemaRegistry
# The clients by index, null while one's game is down, their addresses and their players' heroes.
var _clients: Array[NetSession] = []
var _addresses := PackedStringArray()
var _avatars: Array[Node3D] = []
# The client whose game crashed and has not started again (-1 for none), its slot and its return file.
var _crashed := -1
var _crashed_slot := 0
var _return_file: NetReturnFile
var _next_address := 0
# The budget of each player in this seed, B/s.
var _budget := 0
# The server's networked nodes to pick from, those taken out of the tree by hand.
var _objects: Array[Node] = []
var _detached: Array[Node] = []
var _client_levels: Array[Node] = []
var _next_level := 0
var _next_event := 0
# The faults of this seed, set again after each quiet period.
var _faults := {}
# How far each object is in its life: 1 spawned, 2 despawning; by instance id. The client each object is a copy in
# (-1 for the server's objects), by instance id. How often each client heard each event, by "client event".
var _stages := {}
var _hearers := {}
var _heard_events := {}
# Each server object's version at the last tick, by number.
var _versions := {}
# The commands the clients sent, by the id each carries: [instance id of the client's session, number, slot, object
# number (0: the slot), acknowledged]; how often the server ran or refused each, by id; the number of the last command
# of the slot that ran, by the instance id of the client's session.
var _sent := {}
var _outcomes := {}
var _slot_order := {}
var _next_command := 0
# The ticks in a row each object's frames of input have waited over the slack, by object number.
var _queue_high := {}
# SETTLED ticks before the end of a quiet period: for each client, its predictions by object number, with how often
# each was corrected.
var _corrections: Array[Dictionary] = []
var _journal_read := 0
var _errors_read := 0
var _problems := PackedStringArray()
var _trace := PackedStringArray()
var _trace_at_problem := 0
var _tick := 0


func _checks() -> Array[Callable]:
	return [_check_seeds]


func _check_seeds() -> void:
	print("\n== stream: %d seeded scenarios of %d ticks with %d clients" % [SEEDS, TICKS, CLIENTS])
	# The place read every 5 ticks, less than the copies are shown behind the server (6), the count only when the game
	# marks the object.
	var poller := Stream._split_schema(NetSchema.Visibility.SPACE)
	poller.properties[0].poll_ticks = 5
	poller.properties[2].poll_ticks = 0
	# The heroes walk by their players' frames, and their players' games predict them.
	var hero := Stream._codec_schema(NetSchema.Visibility.SPACE, 1)
	hero.codec = PredictedCodec.new()
	hero.input = HeadingInput.new()
	hero.server_only = [^"Brain"]
	for method: String in ["spawned", "despawning", "changed", "role", "event"]:
		hero.set("%s_method" % method, StringName("net_" + method))
	_kinds = NetKinds.new() \
			.add(&"mover", Checks._pack(Checks._thing("Mover")), Stream._split_schema(NetSchema.Visibility.ALL)) \
			.add(&"thing", Checks._pack(Checks._thing("Thing")), Stream._split_schema(NetSchema.Visibility.SPACE)) \
			.add(&"poller", Checks._pack(Checks._thing("Poller")), poller) \
			.add(&"hero", Checks._pack(Checks._thing("Hero")), hero) \
			.add(&"item", Checks._pack(Checks._thing("Item")), Stream._schema(NetSchema.Visibility.OWNER)) \
			.add(&"dial", Checks._pack(Checks._thing("Dial")), Stream._codec_schema(NetSchema.Visibility.SPACE, 2))
	_schemas = NetSchemaRegistry.new().add_script(Fixture, Stream._split_schema(NetSchema.Visibility.SPACE))
	for seed in range(1, SEEDS + 1):
		await _run_seed(seed)
	Fixture.hook = Callable()


func _run_seed(seed: int) -> void:
	_rng.seed = seed
	_errors_read = _error_count()
	var orphans := {}
	for id: int in Node.get_orphan_node_ids():
		orphans[id] = true
	_begin_seed(seed)
	await _wait_until(func() -> bool:
		return _clients.all(func(client: NetSession) -> bool: return client.get_state() == NetSession.State.CONNECTED),
		120)
	for tick in TICKS:
		await _tree.physics_frame
		_tick = tick
		_check_tick()
		_check_return()
		_check_queues()
		if tick % DRIFT_TICKS == 0:
			_drift(seed % CLIENTS)
		var phase := tick % PERIOD
		if phase < PERIOD - QUIET:
			for action in _rng.randi_range(0, 3):
				_act()
			_send_commands()
			_steer(false)
		elif phase == PERIOD - QUIET:
			_trace.append("%d: quiet" % _tick)
			_set_faults(false)
			_steer(true)
		elif phase == PERIOD - SETTLED:
			_corrections.clear()
			for index in CLIENTS:
				_corrections.append(_predictions(index))
		elif phase == PERIOD - 1:
			for index in CLIENTS:
				_check_agreement(index)
			_check_commands()
			_set_faults(true)
	_server.stop()
	await _ticks(3)
	_read_journal()
	for node: Node in _detached:
		if is_instance_valid(node) and not node.is_inside_tree():
			node.free()
	for root in _client_levels:
		if is_instance_valid(root) and not root.is_inside_tree():
			root.free()
	_box.free()
	await _ticks(2)
	for id: int in Node.get_orphan_node_ids():
		if not orphans.has(id):
			_problem("left outside the tree after the stop: %s" % instance_from_id(id))
	_tree.call(&"take_expected_errors")
	_read_errors()
	for list: Array in [_objects, _detached, _client_levels, _clients, _avatars]:
		list.clear()
	_box = null
	_server = null
	_world = null
	_return_file = null
	if not _problems.is_empty():
		print("seed %d failed (budget %d B/s):\n  %s\noperations before the first problem:\n  %s" % [seed, _budget,
				"\n  ".join(_problems.slice(0, 20)),
				"\n  ".join(_trace.slice(maxi(_trace_at_problem - 60, 0), _trace_at_problem))])
	_expect(_problems.is_empty(), "seed %d: the invariants held" % seed)


func _begin_seed(seed: int) -> void:
	_box = Node.new()
	_box.name = &"NetStreamRandomChecks"
	_tree.root.add_child(_box)
	_network = LoopbackNetwork.new()
	_network.set_seed(seed)
	_network.latency_msec = _rng.randf_range(0.0, 60.0)
	_faults = {"jitter_msec": _rng.randf_range(0.0, 40.0), "loss": _rng.randf_range(0.0, 0.08),
			"duplicate": _rng.randf_range(0.0, 0.05), "burst_chance": _rng.randf_range(0.0, 0.01),
			"burst_msec": _rng.randf_range(50.0, 300.0)}
	var settings := Stream._settings()
	if _rng.randf() < 0.2:
		settings.slot_budget = _rng.randi_range(12, 24) * 1000
	_budget = settings.slot_budget
	settings.commands_per_second = 20
	_problems.clear()
	_trace.clear()
	_stages.clear()
	_hearers.clear()
	_heard_events.clear()
	_versions.clear()
	_sent.clear()
	_outcomes.clear()
	_slot_order.clear()
	_queue_high.clear()
	_corrections.clear()
	_next_command = 0
	Fixture.journal.clear()
	Fixture.hook = func(object: Node, what: StringName) -> void:
		if what == &"spawned" and not _hearers.has(object.get_instance_id()):
			_hearers[object.get_instance_id()] = _client_of(object)
	_journal_read = 0
	_next_level = 0
	_next_event = 0
	_next_address = 0
	_crashed = -1
	_server = _session(settings)
	_world = _server.world
	var transports: Array[NetTransport] = [_network.create_transport(SERVER, PORT)]
	if _server.start_server(transports) != OK:
		_problem("the server did not start")
	_world.space_removed.connect(func(space: NetSpace) -> void:
		if is_instance_valid(space.root):
			space.root.queue_free())
	for index in 2:
		_add_level()
	_addresses.clear()
	for index in CLIENTS:
		_addresses.append("10.0.0.%d" % (index + 2))
		_clients.append(null)
		_avatars.append(null)
		_start_client(index)
	_set_faults(true)


# Starts the game of client [param index]: a new one, or one that comes back with [param file].
func _start_client(index: int, file: NetReturnFile = null) -> void:
	var client := _session(Stream._settings())
	client.name = "Client%d" % index
	_clients[index] = client
	_play_levels(client.world)
	client.world.space_event.connect(func(_space: NetSpace, event_name: StringName, _args: Array, _at: Variant) -> void:
		_hear_event(index, event_name))
	var transport := _network.create_transport(_addresses[index])
	if file == null:
		client.start_client(transport, SERVER, PORT, "Wanderer%d" % index)
	else:
		client.start_return(transport, file)


func _set_faults(on: bool) -> void:
	for fault: String in _faults:
		_network.set(fault, _faults[fault] if on else 0.0)
	if not on:
		for address in _addresses:
			_network.restore(address)


func _session(settings: NetSessionSettings) -> NetSession:
	var session := NetSession.new()
	session.settings = settings
	session.kinds = _kinds
	session.schemas = _schemas
	session.register_command(&"use", [TYPE_INT], _on_command, true)
	session.register_command(&"pick", [TYPE_INT], _on_command)
	session.register_command(&"say", [TYPE_STRING], _on_command)
	session.command_refused.connect(_on_refused)
	_box.add_child(session)
	return session


func _on_command(slot: PlayerSlot, object: Node, argument: Variant) -> void:
	_note_command(slot, object, argument, true)


func _on_refused(slot: PlayerSlot, _command: StringName, arguments: Array, _reason: NetSession.CommandRefusal) -> void:
	_note_command(slot, null, arguments[0] if not arguments.is_empty() else 0, false)


# The server ran ([param ran]) or refused the command whose id is [param argument], for [param slot] and
# [param object].
func _note_command(slot: PlayerSlot, object: Node, argument: Variant, ran: bool) -> void:
	var id := str(argument).to_int()
	_outcomes[id] = _outcomes.get(id, 0) + 1
	var sent: Array = _sent.get(id, [])
	if sent.is_empty() or _outcomes[id] > 1 or sent[2] != slot.id:
		_problem("command %d %s %d times for slot %d; sent %s" % [id, "ran" if ran else "refused", _outcomes[id],
				slot.id, sent])
	if not ran:
		return
	if (_world.get_id(object) if object != null else 0) != sent[3]:
		_problem("command %d ran for %s, sent for object %d" % [id, object, sent[3]])
	if sent[3] == 0:
		if sent[1] <= _slot_order.get(sent[0], 0):
			_problem("command %d of the slot ran after a later one" % id)
		_slot_order[sent[0]] = sent[1]


# The checks play the client's game: an announced level is made and described, a complete one put into the tree, one
# let go freed.
func _play_levels(world: NetWorld) -> void:
	world.space_announced.connect(func(space: NetSpace) -> void:
		var root := Checks._scene_level(space.key)
		_client_levels.append(root)
		if world.describe_space(space, root) != OK:
			_problem("the client could not describe the level %s" % space.key))
	world.space_synced.connect(func(space: NetSpace) -> void: _box.add_child(space.root))
	world.space_removed.connect(func(space: NetSpace) -> void:
		if is_instance_valid(space.root) and not space.root.is_queued_for_deletion():
			space.root.queue_free())


# The index of the client whose world [param object] is a copy in, -1 for the server's.
func _client_of(object: Node) -> int:
	for index in CLIENTS:
		if _clients[index] != null and _clients[index].world.get_id(object) != 0:
			return index
	return -1


# The client games that are up.
func _running() -> Array[NetSession]:
	var running: Array[NetSession] = []
	for client in _clients:
		if client != null:
			running.append(client)
	return running


# The slots of the players whose games are connected.
func _connected_slots() -> Array[int]:
	var slots: Array[int] = []
	for client in _running():
		if client.get_state() == NetSession.State.CONNECTED:
			slots.append(client.get_slot_id())
	return slots


# --- Checks of every tick ---


func _check_tick() -> void:
	_read_journal()
	_read_errors()
	for session: NetSession in [_server] + _running():
		if session.get_state() in [NetSession.State.SERVING, NetSession.State.CONNECTED]:
			for problem in session.world.check_records():
				_problem("%s: %s" % ["server" if session == _server else session.name, problem])
	for record: NetWorld.Record in _world._records.values():
		var last: int = _versions.get(record.id, record.version)
		if record.version > last + 1:
			_problem("%s: its version grew from %d to %d in one tick" % [record.label, last, record.version])
		_versions[record.id] = record.version
	for id: int in _sent:
		var sent: Array = _sent[id]
		var client := instance_from_id(sent[0]) as NetSession
		if not sent[4] and client != null and client.world._client_stream != null \
				and sent[1] <= client.world._client_stream._acked_command:
			sent[4] = true


# Each client game sends a command now and then: of its slot, or for its hero, bound to the hero's epoch or not; at
# times a burst of them over the server's rate.
func _send_commands() -> void:
	for index in CLIENTS:
		var client := _clients[index]
		if client == null or client.get_slot_id() == 0 or _rng.randf() >= 0.15:
			continue
		var avatar := _avatars[index]
		var hero: Node = client.world.find(_world.get_id(avatar)) if is_instance_valid(avatar) else null
		for burst in (8 if _rng.randf() < 0.05 else 1):
			_next_command += 1
			var roll := _rng.randf()
			var command := &"say" if roll < 0.4 or hero == null else (&"use" if roll < 0.7 else &"pick")
			var object: Node = hero if command != &"say" else null
			var number := client.send_command(command, [str(_next_command) if command == &"say" else _next_command],
					object)
			if number > 0:
				_sent[_next_command] = [client.get_instance_id(), number, client.get_slot_id(),
						client.world.get_id(object) if object != null else 0, false]
				_trace.append("%d: client %d sends %s %d (number %d)" % [_tick, index, command, _next_command, number])


# The players turn the heroes they control now and then, or stop them all for the quiet period ([param stop]).
func _steer(stop: bool) -> void:
	for client in _running():
		if client.world._client_stream == null:
			continue
		for id: int in client.world._client_stream._controlled:
			var hero := client.world.find(id)
			if hero != null and (stop or _rng.randf() < 0.05):
				hero.set_meta(&"heading", 0 if stop else _rng.randi_range(0, HeadingInput.HEADINGS.size() - 1))


# By the end of a quiet period each command the server acknowledged has run or has been refused; one that has not is
# printed with what the server knows of it and its object.
func _check_commands() -> void:
	for id: int in _sent:
		var sent: Array = _sent[id]
		if not sent[4] or _outcomes.get(id, 0) == 1:
			continue
		var slot := _server.find_slot(sent[2])
		var waiting: NetSlotView.CommandIn = null
		var queue: NetSlotView.InputQueue = null
		if slot != null:
			queue = slot.view.inputs.get(sent[3])
			for command in slot.view.commands:
				if command.number == sent[1]:
					waiting = command
		var record: NetWorld.Record = _world._records.get(sent[3])
		_problem(("command %d was acknowledged and then ran or was refused %d times; waits after frame %s; its object"
				+ " %s, last frame taken %s") % [id, _outcomes.get(id, 0), waiting.frame if waiting != null else "-",
				"none" if record == null else "%s state %d, in tree %s, detached %s, owner %d, controlled %s" % [
				record.label, record.state, record.node.is_inside_tree(), record.detached, record.owner,
				record.controlled], queue.last if queue != null else "-"])


# The game of client [param index] runs fast: it makes a frame of input more.
func _drift(index: int) -> void:
	var client := _clients[index]
	if client != null and client.get_state() == NetSession.State.CONNECTED:
		client.world._client_stream.gather()


# The frames of input waiting on the server for an object in play do not stay far over input_queue_frames for long,
# also those of the client whose clock runs fast.
func _check_queues() -> void:
	var most := _server.settings.input_queue_frames + QUEUE_SLACK
	var high := {}
	for slot in _server.get_slots():
		for id: int in slot.view.inputs:
			var queue: NetSlotView.InputQueue = slot.view.inputs[id]
			var record: NetWorld.Record = _world._records.get(id)
			if record == null or record.owner != slot.id or queue.epoch != record.epoch \
					or not NetWorld._runs_by_input(record) or queue.numbers.size() <= most:
				continue
			high[id] = _queue_high.get(id, 0) + 1
			if high[id] == QUEUE_TICKS:
				_problem("frames of input for %s waited over %d for %d ticks in a row, %d now" % [record.label, most,
						QUEUE_TICKS, queue.numbers.size()])
	_queue_high = high


# Spawned comes first, despawning last, each once; whatever else an object hears comes between them.
func _read_journal() -> void:
	while _journal_read < Fixture.journal.size():
		var entry: Array = Fixture.journal[_journal_read]
		_journal_read += 1
		var stage: int = _stages.get(entry[0], 0)
		var expected := 0 if entry[1] == &"spawned" else 1
		if stage != expected:
			_problem("object %d heard %s %s at stage %d" % [entry[0], entry[1], entry[2], stage])
		if entry[1] == &"spawned" or entry[1] == &"despawning":
			_stages[entry[0]] = expected + 1
		elif entry[1] == &"event":
			_hear_event(_hearers.get(entry[0], -1), entry[2][0])


func _hear_event(index: int, event_name: StringName) -> void:
	var key := "%d %s" % [index, event_name]
	_heard_events[key] = _heard_events.get(key, 0) + 1
	if _heard_events[key] > 1:
		_problem("client %d heard the event %s %d times" % [index, event_name, _heard_events[key]])


func _read_errors() -> void:
	for message: String in _tree.call(&"get_errors_since", _errors_read):
		_problem("unexpected error: " + message)
	_errors_read = _error_count()


func _problem(text: String) -> void:
	if _problems.is_empty():
		_trace_at_problem = _trace.size()
		# The sessions as they are at the seed's first problem.
		print("  first problem: tick %d: %s" % [_tick, text])
		_print_network()
	_problems.append("tick %d: %s" % [_tick, text])


# The game of the crashed client starts again once the server holds its slot as lost.
func _check_return() -> void:
	if _crashed < 0:
		return
	var slot := _server.find_slot(_crashed_slot)
	if slot == null:
		_problem("the slot %d of the crashed client %d is gone" % [_crashed_slot, _crashed])
		_crashed = -1
		return
	if slot.state != PlayerSlot.State.LOST:
		return
	_next_address += 1
	_addresses[_crashed] = "10.0.1.%d" % _next_address
	_trace.append("%d: client %d comes back at %s" % [_tick, _crashed, _addresses[_crashed]])
	_start_client(_crashed, _return_file)
	_crashed = -1


# --- Agreement after a quiet period ---


func _check_agreement(index: int) -> void:
	var client := _clients[index]
	if client == null or client.get_state() != NetSession.State.CONNECTED \
			or _server.get_state() != NetSession.State.SERVING:
		_problem("after a quiet period client %d is %s" % [index,
				"down" if client == null else NetSession.State.keys()[client.get_state()]])
		return
	var copies := client.world
	var slot_id := client.get_slot_id()
	var view := _server.find_slot(slot_id).view
	var held := view.held.keys()
	held.sort()
	var client_held := []
	for space in copies.get_spaces():
		if space.held:
			client_held.append(space.id)
	client_held.sort()
	if held != client_held or (view.followed != 0 and held != [view.followed]):
		_problem("client %d holds %s, the server thinks %s, the player follows %d" % [index, client_held, held,
				view.followed])
	# The player follows the level where one of its controlled objects last came into play or moved; a player given
	# another's hero controls two.
	var latest := -1
	var levels := []
	for record: NetWorld.Record in _world._records.values():
		if record.owner != slot_id or not record.controlled or record.detached or record.space.is_global() \
				or record.state != NetWorld.Record.State.ACTIVE:
			continue
		if record.entered > latest:
			latest = record.entered
			levels.clear()
		if record.entered == latest:
			levels.append(record.space.id)
	if latest >= 0 and not levels.has(view.followed):
		_problem("player %d follows %d, its controlled objects that came into play last are in %s" % [slot_id,
				view.followed, levels])
	var expected := {}
	for record: NetWorld.Record in _world._records.values():
		if record.state != NetWorld.Record.State.ACTIVE:
			continue
		var visible := false
		if record.space.is_global():
			visible = not record.detached and (record.schema.visibility == NetSchema.Visibility.ALL
					or record.owner == slot_id)
		else:
			# A level object stays in the client's level while it is out of play on the server.
			visible = view.held.has(record.space.id) and (record.authored or not record.detached)
		if visible:
			expected[record.id] = record
	var actual := {}
	for record: NetWorld.Record in copies._records.values():
		if record.state == NetWorld.Record.State.ACTIVE:
			actual[record.id] = record
	var controlled := _world.get_controlled(slot_id)
	for id: int in expected:
		var record: NetWorld.Record = expected[id]
		var copy: NetWorld.Record = actual.get(id)
		var wrong := PackedStringArray()
		if copy == null:
			wrong.append("no copy")
		# A level object out of play on the server keeps its last state on the client.
		elif not record.detached:
			if copy.owner != record.owner or copy.epoch != record.epoch or copy.space.id != record.space.id:
				wrong.append("owner %d epoch %d space %d, the copy %d %d %d" % [record.owner, record.epoch,
						record.space.id, copy.owner, copy.epoch, copy.space.id])
			var carrier := _world.get_carrier(record.node)
			# The player's game predicts the hero it controls, and shows it as the server's while it rides.
			var role := NetWorld.Role.OBSERVER
			if controlled.has(record.node):
				role = NetWorld.Role.CONTROLLED if carrier != null else NetWorld.Role.PREDICTED
			if copies.get_role(copy.node) != role:
				wrong.append("role %d, the copy %d" % [role, copies.get_role(copy.node)])
			var settled: Array = _corrections[index].get(id, []) if index < _corrections.size() else []
			var predictor := copies._client_stream.get_predictor(id)
			if predictor != null and not settled.is_empty() and settled[0] == predictor \
					and predictor.corrections != settled[1]:
				wrong.append("its prediction was corrected %d times in the last %d ticks (%s)" % [
						predictor.corrections - settled[1], SETTLED, predictor.last_reason])
			var copy_carrier := copies.get_carrier(copy.node)
			var carrier_id := _world.get_id(carrier) if carrier != null else 0
			var copy_carrier_id := copies.get_id(copy_carrier) if copy_carrier != null else 0
			if carrier_id != copy_carrier_id:
				wrong.append("carrier %d, the copy's %d" % [carrier_id, copy_carrier_id])
			# Places relative to the carrier or the space's root: the copy may be elsewhere in the tree.
			var values := record.layout.read(record.node, _frame(record.node, record.space.root, carrier))
			var shown := copy.layout.read(copy.node, _frame(copy.node, copy.space.root, copy_carrier))
			# Only what the player gets: a value for the owner alone, or for the others alone, may be old; so may a part
			# of the codec's state.
			var owner_view := record.owner == slot_id
			for at in record.layout.types.size():
				if not record.layout.is_sent(at, owner_view, false):
					values[at] = null
					shown[at] = null
			if record.layout.codec != null:
				values[-1] = _as_sent(record.layout.codec, values[-1], owner_view)
				shown[-1] = _as_sent(copy.layout.codec, shown[-1], owner_view)
			if not _agree(values, shown):
				wrong.append("values %s, the copy %s" % [values, shown])
		if not wrong.is_empty():
			_problem("client %d, %s: %s; %s" % [index, record.label, ", ".join(wrong), _stream_of(view, id, copies)])
	for id: int in actual:
		if not expected.has(id):
			_problem("client %d has %s, which its player does not see; %s" % [index, actual[id].label,
					_stream_of(view, id, copies)])
	# The debug facts say the same: the digests of the identities agree, unless a level object out of play on the server
	# got another owner meanwhile; its copy keeps the last it had.
	var kept_apart := false
	for id: int in expected:
		var record: NetWorld.Record = expected[id]
		var copy: NetWorld.Record = actual.get(id)
		if record.detached and copy != null and (copy.owner != record.owner or copy.epoch != record.epoch):
			kept_apart = true
	var mine := client.get_debug_facts()
	var theirs := {}
	for entry: Dictionary in _server.get_debug_facts().slots:
		if entry.id == slot_id:
			theirs = entry
	if mine.get("objects") != theirs.get("objects") or (mine.get("digest") != theirs.get("digest") and not kept_apart):
		_problem("client %d: the debug digest %s of %s objects, its slot's %s of %s" % [index, mine.get("digest"),
				mine.get("objects"), theirs.get("digest"), theirs.get("objects")])


# The predictions of client [param index]'s game by object number, each with how often it was corrected:
# [predictor, corrections].
func _predictions(index: int) -> Dictionary:
	var client := _clients[index]
	var predictions := {}
	if client == null or client.world._client_stream == null:
		return predictions
	for id: int in client.world._client_stream._controlled:
		var predictor := client.world._client_stream.get_predictor(id)
		if predictor != null:
			predictions[id] = [predictor, predictor.corrections]
	return predictions


# Whether the server's [param values] and the copy's [param shown] agree. A copy may be under another parent than the
# server's node or on its carrier's copy: its places, written and read relative to another frame, agree only as far as
# float arithmetic goes.
static func _agree(values: Array, shown: Array) -> bool:
	if values.size() != shown.size():
		return false
	for at in values.size():
		var value: Variant = values[at]
		var other: Variant = shown[at]
		if typeof(value) != typeof(other):
			return false
		if value is float:
			if not is_equal_approx(value, other):
				return false
		elif value is Vector3 or value is Transform3D or value is Basis or value is Quaternion:
			if not value.is_equal_approx(other):
				return false
		elif value is Array:
			if not _agree(value, other):
				return false
		elif value != other:
			return false
	return true


# The codec's [param state] as a player, the owner ([param owner_view]) or another one, gets it: written for the player
# and read back, the parts it does not get null.
static func _as_sent(codec: NetStateCodec, state: Variant, owner_view: bool) -> Variant:
	if state == null:
		return null
	var buffer := StreamPeerBuffer.new()
	codec.write(buffer, state, owner_view)
	return codec.read(NetReader.of(buffer.data_array), owner_view)


# The frame the place of [param node] is read in, as the server reads it: its carrier's place if it rides, else the
# frame of its parent in [param root].
static func _frame(node: Node, root: Node, carrier: Node) -> Transform3D:
	var frame := NetLayout.frame_of(node, root)
	if carrier != null:
		frame = NetLayout.place_of(carrier as Node3D, root).affine_inverse() * frame
	return frame


# What the stream knows of the object [param id]: the server's version, the client's view of it, the copy's buffer.
func _stream_of(view: NetSlotView, id: int, copies: NetWorld) -> String:
	var parts := PackedStringArray()
	var record: NetWorld.Record = _world._records.get(id)
	if record != null:
		parts.append("server version %d changed %d jumps %d carrier %d" % [record.version, record.changed,
				record.jumps, record.carrier])
	var seen: NetSlotView.Seen = view.seen.get(id)
	if seen != null:
		parts.append("seen generation %d known %s acked %d/%d spawn sent %d update sent %d" % [seen.generation,
				seen.known, seen.acked_version, seen.acked_epoch, seen.spawn_sent, seen.update_sent])
	if view.despawns.has(id):
		parts.append("despawn waits")
	var copy: NetWorld.Record = copies._records.get(id)
	if copy != null:
		parts.append("copy generation %d states %s despawn %d" % [copy.copy.generation,
				copy.copy.states.map(func(state: NetCopy.State) -> String:
					return "%d/v%d" % [state.tick, state.version]),
				copy.copy.despawn_tick])
	return "; ".join(parts)


# --- Actions ---


func _act() -> void:
	var roll := _rng.randf()
	if roll < 0.17:
		_spawn()
	elif roll < 0.24:
		_despawn(_pick())
	elif roll < 0.45:
		_change(_pick())
	elif roll < 0.49:
		_jump(_pick())
	elif roll < 0.55:
		_change_owner(_pick())
	elif roll < 0.60:
		_move()
	elif roll < 0.67:
		_emit()
	elif roll < 0.71:
		_detach_or_return()
	elif roll < 0.73:
		_free(_pick())
	elif roll < 0.75:
		_queue_free(_pick())
	elif roll < 0.78:
		_outage()
	elif roll < 0.80:
		_replace_level()
	elif roll < 0.86:
		_ensure_avatar()
	elif roll < 0.93:
		_ride()
	elif roll < 0.95:
		_crash()


# A networked node of the server that is in play or waits for its spawn, or null.
func _pick() -> Node:
	var alive: Array[Node] = []
	for node in _objects:
		var id := _world.get_id(node) if is_instance_valid(node) else 0
		if id != 0 and (_world.find(id) != null or _world.find_pending(id) != null):
			alive.append(node)
	_objects = alive
	return alive[_rng.randi_range(0, alive.size() - 1)] if not alive.is_empty() else null


func _level_spaces() -> Array[NetSpace]:
	var spaces: Array[NetSpace] = []
	for space in _world.get_spaces():
		if not space.is_global() and space.state == NetSpace.State.ACTIVE:
			spaces.append(space)
	return spaces


func _random_place() -> Vector3:
	return Vector3(_rng.randf_range(-8.0, 8.0), 0.0, _rng.randf_range(-8.0, 8.0))


# A player's slot, or 0 for the server.
func _random_owner() -> int:
	var slots := _connected_slots()
	return slots[_rng.randi_range(0, slots.size() - 1)] if not slots.is_empty() and _rng.randf() < 0.75 else 0


func _spawn() -> void:
	var roll := _rng.randf()
	var params := {^":on": _rng.randf() < 0.5, ^":count": _rng.randi_range(0, 9)}
	var at := Transform3D(Basis(), _random_place())
	var node: Node
	if roll < 0.35:
		node = _world.spawn(&"mover", _world.global_space, at, params)
	elif roll < 0.5:
		node = _world.spawn(&"item", _world.global_space, at, params, _random_owner())
	else:
		var levels := _level_spaces()
		if levels.is_empty():
			return
		var space := levels[_rng.randi_range(0, levels.size() - 1)]
		if roll < 0.62:
			node = _world.spawn(&"poller", space, at, params)
		elif roll < 0.78:
			# Parameters name properties of the schema; the game sets what the codec keeps on the node, and the server
			# reads it as the object comes into play.
			node = _world.spawn(&"dial", space, at)
			if node != null:
				node.set(&"on", params[^":on"])
				node.set(&"count", params[^":count"])
		else:
			node = _world.spawn(&"thing", space, at, params)
	if node != null:
		_objects.append(node)
		_trace.append("%d: spawn %s %d" % [_tick, node.name, _world.get_id(node)])


func _despawn(node: Node) -> void:
	if node != null:
		_trace.append("%d: despawn %s" % [_tick, _label(node)])
		_world.despawn(node, &"random")


# Changes a value of [param node]; the game marks a poller whose count it changed: the server never reads that by
# itself.
func _change(node: Node) -> void:
	if node == null:
		return
	var what := _rng.randi_range(0, 2)
	match what:
		0:
			(node as Node3D).position += Vector3(_rng.randf_range(-0.5, 0.5), 0.0, _rng.randf_range(-0.5, 0.5))
		1:
			node.set(&"on", not node.get(&"on"))
		2:
			node.set(&"count", _rng.randi_range(0, 99))
	var record: NetWorld.Record = _world._records.get(_world.get_id(node))
	var marked := what == 2 and record != null and record.kind == &"poller"
	if marked:
		_world.mark_dirty(node)
	_trace.append("%d: change %s of %s%s" % [_tick, ["position", "on", "count"][what], _label(node),
			", marked" if marked else ""])


func _jump(node: Node) -> void:
	if node == null or _world.find(_world.get_id(node)) == null:
		return
	(node as Node3D).position = _random_place() * 3.0
	_world.mark_teleported(node)
	_trace.append("%d: teleport %s" % [_tick, _label(node)])


func _change_owner(node: Node) -> void:
	if node == null:
		return
	var slot := _random_owner()
	_trace.append("%d: owner of %s to %d" % [_tick, _label(node), slot])
	_world.set_owner_slot(node, slot)
	if _avatars.has(node) and slot != 0:
		_world.set_controlled(node)


# A hero or another object of a level goes to another level.
func _move() -> void:
	var levels := _level_spaces()
	var avatar := _avatars[_rng.randi_range(0, CLIENTS - 1)]
	var node: Node = avatar if is_instance_valid(avatar) and _rng.randf() < 0.6 else _pick()
	if node == null or levels.size() < 2 or _world.get_id(node) == 0 or _world.find(_world.get_id(node)) == null:
		return
	var space := _world.get_space(node)
	if space.is_global() or _world.get_authored_state(node).size() > 0:
		return
	levels.erase(space)
	var target := levels[_rng.randi_range(0, levels.size() - 1)]
	# A removal asked for in this tick may take the space away first.
	_tree.call(&"expect_error", "the space is gone")
	_trace.append("%d: move %s to %d" % [_tick, _label(node), target.id])
	_world.move_to_space(node, target, Transform3D(Basis(), _random_place()))


func _emit() -> void:
	_next_event += 1
	var event_name := StringName("ev%d" % _next_event)
	var node := _pick()
	if _rng.randf() < 0.7 and node != null:
		var audience: NetEvent.Audience = [NetEvent.Audience.ALL, NetEvent.Audience.EXCEPT_OWNER,
				NetEvent.Audience.OWNER][_rng.randi_range(0, 2)]
		_trace.append("%d: event %s of %s for %d" % [_tick, event_name, _label(node), audience])
		_world.emit_event(node, event_name, [_next_event], audience)
	else:
		var spaces := _level_spaces()
		spaces.append(_world.global_space)
		var space := spaces[_rng.randi_range(0, spaces.size() - 1)]
		_trace.append("%d: event %s of space %d" % [_tick, event_name, space.id])
		_world.emit_space_event(space, event_name, [], _random_place() if _rng.randf() < 0.5 else null)


# Takes a networked node out of the tree, or puts one taken out back into its space.
func _detach_or_return() -> void:
	for node in _detached:
		var space := _world.get_space(node) if is_instance_valid(node) else null
		if space != null and space.state == NetSpace.State.ACTIVE and not node.is_inside_tree() \
				and _rng.randf() < 0.6:
			_detached.erase(node)
			_trace.append("%d: return %s" % [_tick, _label(node)])
			space.root.add_child(node)
			return
	var picked := _pick()
	if picked != null and picked.is_inside_tree():
		_trace.append("%d: take %s out of the tree" % [_tick, _label(picked)])
		picked.get_parent().remove_child(picked)
		_detached.append(picked)


# Frees [param node] by hand: each networked object in it that is not leaving gives a warning.
func _free(node: Node) -> void:
	if node == null or _avatars.has(node):
		return
	for other in _objects:
		var id := _world.get_id(other) if is_instance_valid(other) else 0
		if id != 0 and (other == node or node.is_ancestor_of(other)) \
				and (_world.find(id) != null or _world.find_pending(id) != null):
			_tree.call(&"expect_error", "was freed without despawn()")
	_trace.append("%d: free %s" % [_tick, _label(node)])
	node.free()


func _queue_free(node: Node) -> void:
	if node != null:
		_trace.append("%d: queue_free %s" % [_tick, _label(node)])
		node.queue_free()


func _outage() -> void:
	var index := _rng.randi_range(0, CLIENTS - 1)
	var direction: LoopbackNetwork.Direction = [LoopbackNetwork.Direction.BOTH, LoopbackNetwork.Direction.IN,
			LoopbackNetwork.Direction.OUT][_rng.randi_range(0, 2)]
	var duration := _rng.randf_range(100.0, 800.0)
	_trace.append("%d: outage of client %d %d ms, direction %d" % [_tick, index, duration, direction])
	_network.outage(_addresses[index], duration, direction)


# A level goes away and a new one comes.
func _replace_level() -> void:
	var levels := _level_spaces()
	if levels.is_empty():
		return
	var space := levels[_rng.randi_range(0, levels.size() - 1)]
	_trace.append("%d: remove space %d" % [_tick, space.id])
	_world.remove_space(space)
	_add_level()


func _add_level() -> void:
	var key := "Level%d" % _next_level
	# Every third level has no scene file: the whole state of its objects goes to the clients. The game changes each
	# level before adding it, and the clients' copies, made from the scene, must get that too.
	var level := Checks._level(key) if _next_level % 3 == 2 else Checks._scene_level(key)
	level.get_node(^"First").set(&"count", 10 + _next_level)
	_next_level += 1
	var space := _world.add_space(level, key)
	if space == null:
		level.free()
		return
	_trace.append("%d: add space %d for %s" % [_tick, space.id, key])
	for path in space.paths:
		_objects.append(level.get_node(path))
	_box.add_child(level)


# A player whose game is up gets a hero in a level if it has none in play.
func _ensure_avatar() -> void:
	var index := _rng.randi_range(0, CLIENTS - 1)
	var client := _clients[index]
	var avatar := _avatars[index]
	var id := _world.get_id(avatar) if is_instance_valid(avatar) else 0
	if client == null or client.get_state() != NetSession.State.CONNECTED \
			or (id != 0 and (_world.find(id) != null or _world.find_pending(id) != null)):
		return
	var levels := _level_spaces()
	if levels.is_empty():
		return
	var space := levels[_rng.randi_range(0, levels.size() - 1)]
	avatar = _world.spawn(&"hero", space, Transform3D(Basis(), _random_place()), {}, client.get_slot_id()) as Node3D
	_avatars[index] = avatar
	if avatar != null:
		_world.set_controlled(avatar)
		_objects.append(avatar)
		_trace.append("%d: hero %d of client %d in %d" % [_tick, _world.get_id(avatar), index, space.id])


# An object of a level gets off its carrier, or gets on another object of its level.
func _ride() -> void:
	var node := _pick()
	var record: NetWorld.Record = _world._records.get(_world.get_id(node)) if node != null else null
	if record == null or record.state != NetWorld.Record.State.ACTIVE or record.space.is_global():
		return
	if record.carrier != 0 and _rng.randf() < 0.4:
		_trace.append("%d: %s gets off" % [_tick, _label(node)])
		_world.set_carrier(node, null)
		return
	var carriers: Array[Node] = []
	for other in _objects:
		var ridden: NetWorld.Record = _world._records.get(_world.get_id(other)) if is_instance_valid(other) else null
		if ridden != null and ridden != record and ridden.state == NetWorld.Record.State.ACTIVE \
				and _world._carrier_problem(record, ridden).is_empty():
			carriers.append(other)
	if carriers.is_empty():
		return
	var carrier := carriers[_rng.randi_range(0, carriers.size() - 1)]
	# The carrier may leave its space or the play before the request is done.
	_tree.call(&"expect_error", "set_carrier")
	_trace.append("%d: %s gets on %s" % [_tick, _label(node), _label(carrier)])
	_world.set_carrier(node, carrier)


# The game of a client crashes early in a period: nothing more comes from it, and it starts again, without its world,
# once the server holds its slot as lost.
func _crash() -> void:
	var index := _rng.randi_range(0, CLIENTS - 1)
	var client := _clients[index]
	if _crashed >= 0 or _tick % PERIOD >= CRASH_PHASE or client == null \
			or client.get_state() != NetSession.State.CONNECTED:
		return
	var slot := _server.find_slot(client.get_slot_id())
	if slot == null:
		return
	_return_file = NetReturnFile.new()
	_return_file.address = SERVER
	_return_file.port = PORT
	_return_file.token = slot.token
	# The game keeps its newest attempt in the file; a slot that came back before has a newer one than its first.
	_return_file.attempt = slot.attempt
	_return_file.name = "Wanderer%d" % index
	_trace.append("%d: the game of client %d crashes (slot %d)" % [_tick, index, slot.id])
	_network.outage(_addresses[index], INF)
	client.free()
	_clients[index] = null
	_crashed = index
	_crashed_slot = slot.id


func _label(node: Node) -> String:
	return "%s %d" % [node.name, _world.get_id(node)]
