extends "res://tests/net_stream_checks.gd"
## The players' commands ([method NetSession.send_command]): the table and the calls that make no sense; commands of the
## slot and of objects run once each, in the player's order, over a poor network, an object's between the frame of input
## it follows and the next; refused when a bound command's object got another epoch, the object is gone or no longer the
## player's, the player sends too many, a command cannot be read, the player leaves, or its game comes back without its
## world. The frames of input the commands follow: a delay of the network is caught up, and frames that a game whose
## clock runs fast sends ahead are dropped and counted, so that the object never runs faster than the server's ticks.

const TestInput := preload("res://tests/net_test_input.gd")

# What the server's handlers ran, in order: [command, slot, object or null, argument, the last frame of input the
# object had taken (-1 for an object without input or the slot)]; what the server refused: [command, slot, arguments,
# reason].
var _ran := []
var _refused := []


func _checks() -> Array[Callable]:
	return [_check_command_rules, _check_slot_commands, _check_object_commands, _check_command_epochs,
			_check_command_refusals, _check_commands_restarted, _check_frame_queue]


# A hero that takes frames of input, an item without input; the level objects as in the stream checks.
func _catalogs() -> void:
	var hero := _schema(NetSchema.Visibility.SPACE)
	hero.input = TestInput.new()
	_kinds = NetKinds.new().add(&"hero", Checks._pack(Checks._thing("Hero")), hero) \
			.add(&"item", Checks._pack(Checks._thing("Item")), _schema(NetSchema.Visibility.ALL))
	_schemas = NetSchemaRegistry.new().add_script(Fixture, _schema(NetSchema.Visibility.SPACE))


# Every session has the checks' commands: use (bound to the object's epoch), pick (not bound), say (of the slot).
func _session() -> NetSession:
	var session := super()
	session.register_command(&"use", [TYPE_INT], _on_command.bind(&"use"), true)
	session.register_command(&"pick", [TYPE_INT], _on_command.bind(&"pick"))
	session.register_command(&"say", [TYPE_STRING], _on_command.bind(&"say"))
	session.command_refused.connect(_on_refused)
	return session


func _on_command(slot: PlayerSlot, object: Node, argument: Variant, command: StringName) -> void:
	var queue: NetSlotView.InputQueue = slot.view.inputs.get(_world.get_id(object)) if object != null else null
	_ran.append([command, slot.id, object, argument, queue.last if queue != null else -1])


func _on_refused(slot: PlayerSlot, command: StringName, arguments: Array, reason: NetSession.CommandRefusal) -> void:
	_refused.append([command, slot.id, arguments, reason])


# The last frame of the player's input that the server took for [param node]; 0 before the first.
func _last_frame(node: Node) -> int:
	var queue: NetSlotView.InputQueue = _slot().view.inputs.get(_world.get_id(node))
	return queue.last if queue != null else 0


# Settings under which an outage of a second and a half loses frames but not the connection.
static func _patient() -> NetSessionSettings:
	var settings := _settings()
	settings.lost_after = 3.0
	settings.client_lost_after = 3.0
	return settings


# A hero of the client's player in a level, whose frames reach the server.
func _hero_in(space: NetSpace) -> Node3D:
	var hero := _spawn_hero(space)
	await _wait_until(func() -> bool: return _copy(hero) != null and _last_frame(hero) > 0, 120)
	await _ticks(5)
	_ran.clear()
	_refused.clear()
	return hero


func _check_command_rules() -> void:
	await _begin_with_client("commands: the same table on both sides, and the calls that make no sense")
	_tree.call(&"expect_error", "register commands before the start")
	_expect(_server.register_command(&"late", [], _on_command) == ERR_ALREADY_IN_USE,
			"no command is added while the session runs")
	var idle := NetSession.new()
	idle.register_command(&"go", [], Callable())
	_tree.call(&"expect_error", "the name is taken")
	_tree.call(&"expect_error", "a type that cannot be sent")
	_expect(idle.register_command(&"go", [], Callable()) == ERR_ALREADY_EXISTS
			and idle.register_command(&"bad", [TYPE_OBJECT], Callable()) == ERR_INVALID_PARAMETER,
			"a name is taken once, and only types that can be sent are taken")
	idle.free()
	var bare := NetSession.new()
	_box.add_child(bare)
	bare.register_command(&"go", [], Callable())
	_tree.call(&"expect_error", "has no handler on the server")
	var transports: Array[NetTransport] = [_network.create_transport(SERVER, PORT + 1)]
	_expect(bare.start_server(transports) == ERR_INVALID_DATA, "a server does not start with a command it cannot run")
	var stranger := NetSession.new()
	stranger.settings = _settings()
	stranger.kinds = _kinds
	stranger.schemas = _schemas
	_box.add_child(stranger)
	stranger.register_command(&"say", [TYPE_STRING_NAME], Callable())
	stranger.start_client(_network.create_transport("10.0.0.3"), SERVER, PORT, "Stranger")
	await _wait_until(func() -> bool: return stranger.get_state() == NetSession.State.CLOSED, 120)
	_expect(stranger.get_close_reason() == NetSession.CloseReason.VERSION, "a client with other commands is refused")
	var space := await _level("Commands")
	var hero := await _hero_in(space)
	var item := _world.spawn(&"item", _world.global_space, Transform3D.IDENTITY, {}, _client.get_slot_id())
	var plain := Node3D.new()
	_box.add_child(plain)
	await _wait_until(func() -> bool: return _copy(item) != null, 60)
	var calls := [
		["on the server", func() -> int: return _server.send_command(&"say", ["hello"])],
		["no such command", func() -> int: return _client.send_command(&"shout", ["hello"])],
		["takes 1 arguments, not 0", func() -> int: return _client.send_command(&"say")],
		["argument 0 is a StringName", func() -> int: return _client.send_command(&"say", [&"hello"])],
		["no object is given", func() -> int: return _client.send_command(&"use", [1])],
		["more than 255", func() -> int: return _client.send_command(&"say", ["a".repeat(300)])],
		["is not a networked object", func() -> int: return _client.send_command(&"pick", [1], plain)],
	]
	var numbers := []
	for call: Array in calls:
		_tree.call(&"expect_error", call[0])
		numbers.append(call[1].call())
	_expect(numbers.all(func(number: int) -> bool: return number == 0)
			and _tree.call(&"take_expected_errors").is_empty(),
			"each call that makes no sense sends nothing and says why")
	_expect(_client.send_command(&"pick", [1], _copy(item)) == 0,
			"no command goes for a copy the player does not control")
	_expect(_client.send_command(&"pick", [1], _copy(hero)) == 1, "the first command that goes has the number 1")
	await _wait_until(func() -> bool: return _ran.size() == 1, 60)
	await _ticks(10)
	_expect(_ran.size() == 1 and _refused.is_empty(), "only that one reaches the server: %s %s" % [_ran, _refused])
	await _end()


func _check_slot_commands() -> void:
	await _begin_with_client("commands of the slot run once each, in the player's order, over a poor network")
	_ran.clear()
	_refused.clear()
	_network.loss = 0.3
	_network.duplicate = 0.2
	_network.jitter_msec = 30.0
	var numbers := []
	var lines := []
	for index in 30:
		lines.append("line %d" % index)
		numbers.append(_client.send_command(&"say", [lines[-1]]))
		if index % 2 == 1:
			await _ticks(1)
	var stream := _client.world._client_stream
	await _wait_until(func() -> bool: return _ran.size() >= 30 and stream._commands.is_empty(), 300)
	_network.loss = 0.0
	_network.duplicate = 0.0
	await _ticks(30)
	_expect(numbers == range(1, 31), "the commands are numbered from 1: %s" % [numbers])
	var said := _ran.map(func(row: Array) -> Variant: return row[3])
	_expect(said == lines and _refused.is_empty()
			and _ran.all(func(row: Array) -> bool: return row[1] == _client.get_slot_id() and row[2] == null),
			"each ran once, in order, for the player's slot: %s" % [said])
	_expect(stream._commands.is_empty(), "every command was acknowledged")
	await _end()


func _check_object_commands() -> void:
	await _begin_with_client("commands of an object run right after the frame of input they follow", 30.0, _patient(),
			_patient())
	var space := await _level("Commands")
	var hero := await _hero_in(space)
	var stream := _client.world._client_stream
	var frame := stream._frame
	_client.send_command(&"use", [1], _copy(hero))
	await _wait_until(func() -> bool: return _ran.size() == 1, 60)
	_expect(_ran.size() == 1 and _ran[0][0] == &"use" and _ran[0][2] == hero and _ran[0][4] == frame,
			"it runs right after frame %d: %s" % [frame, _ran])
	# The frame the command follows is lost: frames go again for a second only.
	_ran.clear()
	_network.outage(CLIENT, 1500.0, LoopbackNetwork.Direction.OUT)
	await _ticks(1)
	frame = stream._frame
	var before := _last_frame(hero)
	_client.send_command(&"pick", [2], _copy(hero))
	await _wait_until(func() -> bool: return _ran.size() == 1, 240)
	_expect(before < frame and _ran.size() == 1 and _ran[0][4] > frame,
			"with its frame %d lost it runs after the next frame the server takes: %s" % [frame, _ran])
	# An object without input runs its commands as they come.
	var item := _world.spawn(&"item", _world.global_space, Transform3D.IDENTITY, {}, _client.get_slot_id())
	_world.set_controlled(item)
	await _wait_until(func() -> bool: return _copy(item) != null and stream._controlled.has(_world.get_id(item)), 60)
	_ran.clear()
	_client.send_command(&"pick", [3], _copy(item))
	await _wait_until(func() -> bool: return _ran.size() == 1, 60)
	_expect(_ran.size() == 1 and _ran[0][2] == item and _ran[0][4] == -1 and _refused.is_empty(),
			"a command of an object without input runs as it comes: %s %s" % [_ran, _refused])
	await _end()


func _check_command_epochs() -> void:
	await _begin_with_client("a bound command is refused once its object's epoch changed; one not bound runs")
	var first := await _level("Commands")
	var second := await _level("Elsewhere")
	var hero := await _hero_in(first)
	_network.outage(CLIENT, 300.0, LoopbackNetwork.Direction.OUT)
	_client.send_command(&"use", [1], _copy(hero))
	_client.send_command(&"pick", [2], _copy(hero))
	_world.move_to_space(hero, second, Transform3D.IDENTITY)
	await _wait_until(func() -> bool: return _ran.size() + _refused.size() == 2, 240)
	var slot_id := _client.get_slot_id()
	_expect(_refused == [[&"use", slot_id, [1], NetSession.CommandRefusal.OTHER_EPOCH]],
			"the bound one is refused: %s" % [_refused])
	_expect(_ran.size() == 1 and _ran[0][0] == &"pick" and _ran[0][2] == hero, "the other runs: %s" % [_ran])
	# Another owner, or the object gone: its commands are refused.
	await _wait_until(func() -> bool: return _copy(hero) != null, 120)
	var other := await _hero_in(second)
	_network.outage(CLIENT, 300.0, LoopbackNetwork.Direction.OUT)
	_client.send_command(&"pick", [3], _copy(hero))
	_client.send_command(&"pick", [4], _copy(other))
	_world.set_owner_slot(hero, 0)
	_world.despawn(other)
	await _wait_until(func() -> bool: return _refused.size() == 2, 240)
	_expect(_ran.is_empty() and _refused == [[&"pick", slot_id, [3], NetSession.CommandRefusal.NOT_CONTROLLED],
			[&"pick", slot_id, [4], NetSession.CommandRefusal.OBJECT_GONE]],
			"both are refused: %s %s" % [_ran, _refused])
	await _end()


func _check_command_refusals() -> void:
	var settings := _settings()
	settings.commands_per_second = 5
	await _begin_with_client("commands over the rate, those that cannot be read and those of a player who leaves are"
			+ " refused", 30.0, settings)
	_ran.clear()
	_refused.clear()
	for index in 8:
		_client.send_command(&"say", [str(index)])
	await _wait_until(func() -> bool: return _ran.size() + _refused.size() == 8, 120)
	_expect(_ran.size() == 5 and _refused.map(func(row: Array) -> Variant: return [row[2], row[3]]) == [
			[["5"], NetSession.CommandRefusal.TOO_MANY], [["6"], NetSession.CommandRefusal.TOO_MANY],
			[["7"], NetSession.CommandRefusal.TOO_MANY]],
			"5 a second run, the rest are refused: %s %s" % [_ran, _refused])
	await _ticks(70)
	# A code not in the table, arguments that are not of the command's types, a bound command without its object.
	_ran.clear()
	_refused.clear()
	var stream := _client.world._client_stream
	var codes: Dictionary = _server._commands
	stream.add_command(9, PackedByteArray(), 0)
	stream.add_command(codes[&"say"].code, PackedByteArray([200]), 0)
	stream.add_command(codes[&"use"].code, PackedByteArray([2]), 0)
	await _wait_until(func() -> bool: return _refused.size() == 3 and stream._commands.is_empty(), 60)
	_expect(_ran.is_empty() and _refused.map(func(row: Array) -> Variant: return [row[0], row[3]]) == [
			[&"", NetSession.CommandRefusal.INVALID], [&"say", NetSession.CommandRefusal.INVALID],
			[&"use", NetSession.CommandRefusal.INVALID]],
			"what cannot be read is refused and acknowledged: %s" % [_refused])
	var mine := _client.get_debug_facts()
	var theirs: Dictionary = _server.get_debug_facts().slots[0]
	_expect(mine.commands_sent == 11 and mine.commands_waiting == 0 and theirs.commands_run == 5
			and theirs.commands_refused == 6, "the debug facts count them: %d sent, %d run, %d refused"
			% [mine.commands_sent, theirs.commands_run, theirs.commands_refused])
	# Commands that wait for a frame the player's game does not send yet: the server's game takes the object out of
	# the tree, then the player leaves.
	var space := await _level("Commands")
	var hero := await _hero_in(space)
	var slot_id := _client.get_slot_id()
	for argument in [5, 6]:
		_client.send_command(&"pick", [argument], _copy(hero))
		stream._commands[-1].frame += 100000
		await _wait_until(func() -> bool: return stream._commands.is_empty(), 60)
		await _ticks(5)
		_expect(_ran.is_empty() and _refused.size() == argument - 5, "it waits on the server for its frame")
		if argument == 5:
			var parent := hero.get_parent()
			parent.remove_child(hero)
			await _wait_until(func() -> bool: return _refused.size() == 1, 60)
			_expect(_refused == [[&"pick", slot_id, [5], NetSession.CommandRefusal.NOT_IN_PLAY]],
					"the object is taken out of the tree: it is refused: %s" % [_refused])
			parent.add_child(hero)
			var id := _world.get_id(hero)
			await _wait_until(func() -> bool: return _copy(hero) != null and stream._controlled.has(id), 120)
	_client.leave()
	await _wait_until(func() -> bool: return _refused.size() == 2, 60)
	_expect(_refused[-1] == [&"pick", slot_id, [6], NetSession.CommandRefusal.SLOT_LEFT],
			"the player leaves: it is refused: %s" % [_refused])
	await _end()


func _check_commands_restarted() -> void:
	await _begin_with_client("a game back without its world: its old commands are refused, its new ones count from 1")
	var space := await _level("Commands")
	var hero := await _hero_in(space)
	var stream := _client.world._client_stream
	_client.send_command(&"pick", [1], _copy(hero))
	stream._commands[-1].frame += 100000
	_client.send_command(&"say", ["before"])
	await _wait_until(func() -> bool: return stream._commands.is_empty() and _ran.size() == 1, 60)
	_expect(_ran.size() == 1 and _ran[0][3] == "before", "the slot's command ran, the object's waits: %s" % [_ran])
	var slot := _slot()
	var file := NetReturnFile.new()
	file.address = SERVER
	file.port = PORT
	file.token = slot.token
	file.attempt = 1
	file.name = "Wanderer"
	_network.outage(CLIENT, INF)
	_client.free()
	_client = null
	_copies = null
	await _wait_until(func() -> bool: return slot.state == PlayerSlot.State.LOST, 120)
	var returned := _session()
	_play_levels(returned.world)
	returned.start_return(_network.create_transport("10.0.0.3"), file)
	await _wait_until(func() -> bool: return returned.get_state() == NetSession.State.CONNECTED, 120)
	_client = returned
	_copies = returned.world
	_expect(_refused == [[&"pick", slot.id, [1], NetSession.CommandRefusal.RESTARTED]],
			"the earlier game's waiting command is refused: %s" % [_refused])
	var number := returned.send_command(&"say", ["after"])
	await _wait_until(func() -> bool: return _ran.size() == 2, 60)
	_expect(number == 1 and _ran.size() == 2 and _ran[1][3] == "after",
			"the new game counts from 1, and its command runs: %d %s" % [number, _ran])
	await _end()


func _check_frame_queue() -> void:
	await _begin_with_client("frames of input: a delay is caught up, frames a fast clock sends ahead are dropped", 30.0,
			_patient(), _patient())
	var space := await _level("Queue")
	var hero := await _hero_in(space)
	var stream := _client.world._client_stream
	var input: TestInput = _world._records[_world.get_id(hero)].schema.input
	var slot := _server.find_slot(_client.get_slot_id())
	var target := _server.settings.input_queue_frames
	var applied := input.applied
	var dropped := slot.dropped_frames
	var start := _server.get_tick()
	var last := _last_frame(hero)
	# The client's packets held back for 0.4 s: the hero idles, then takes two frames a tick until it has caught up.
	_network.outage(CLIENT, 400.0, LoopbackNetwork.Direction.OUT)
	await _ticks(120)
	var behind := stream._frame - _last_frame(hero)
	_expect(behind <= target + 5, "after a delay of 0.4 s the hero catches up: %d frames behind" % behind)
	# A clock 10 % fast for 20 s: 120 frames ahead, twice the queue's cap of a second.
	var worst := 0
	for tick in 1200:
		await _tree.physics_frame
		if tick % 10 == 0:
			stream.gather()
		if tick >= 600:
			worst = maxi(worst, stream._frame - _last_frame(hero))
	_expect(worst <= target + 20, "while the clock runs fast the hero stays near its frames: at most %d behind"
			% worst)
	await _ticks(180)
	behind = stream._frame - _last_frame(hero)
	_expect(behind <= target + 5, "when the clock is right again the frames ahead are gone: %d behind" % behind)
	var taken := _last_frame(hero) - last
	var ran := input.applied - applied
	dropped = slot.dropped_frames - dropped
	# The ticks of the server, and those the hero waited during the delay, which it caught up.
	var allowed := _server.get_tick() - start + ceili(0.4 * Engine.physics_ticks_per_second) + 2
	print("%d frames taken: %d applied, %d dropped; %d applied allowed" % [taken, ran, dropped, allowed])
	_expect(dropped > 0 and ran + dropped == taken, "the frames the fast clock sent ahead are dropped and counted, no"
			+ " other frame is lost")
	_expect(ran <= allowed, "the hero runs no more frames than the server's ticks and those it waited")
	await _end()
