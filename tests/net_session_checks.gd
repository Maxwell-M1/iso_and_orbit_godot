extends "res://tests/check_suite.gd"
## Network sessions over a [LoopbackNetwork]: packets, joining, unique names, a full server, another version, leaving,
## stopping, a short loss over the old connection, a link that works one way, several transports, connections that never
## say hello or send garbage, a stop from a signal and a session taken out of the tree, a first connection through lost
## hellos, lost or late welcomes and lost first packets, a full server with half-open connections in its pool that
## takes back its lost player; the server's table of players; the pause, which belongs to the serving session and
## holds only without players of other processes. Deadlines are short, so that the checks take seconds of game time.

const SERVER := "10.0.0.1"
const PORT := 7000

# The sessions of a check live here; it is freed at the end of the check.
var _box: Node


func _checks() -> Array[Callable]:
	return [_check_packets, _check_clean_names, _check_join, _check_full, _check_version, _check_leave, _check_stop,
			_check_short_loss, _check_one_way, _check_transports, _check_strangers, _check_stop_from_signal,
			_check_exit_tree, _check_new_connection, _check_old_link_first, _check_expiry, _check_attempt_races,
			_check_slot_busy, _check_superseded_world, _check_restart, _check_failed_return,
			_check_dropped_attempt, _check_lost_welcomes, _check_late_welcome, _check_given_up,
			_check_lost_first_packets, _check_back_to_full_server, _check_one_way_expiry, _check_protocol_error,
			_check_leave_while_returning,
			_check_exit_tree_in_phase, _check_server_table, _check_pause, _check_pause_with_remote,
			_check_stream_losses, _check_debug_facts]


func _begin(title: String) -> void:
	print("\n== session: %s" % title)
	_box = Node.new()
	_box.name = &"NetSessionChecks"
	_tree.root.add_child(_box)


func _end() -> void:
	_box.free()
	_box = null
	await _ticks(2)
	if _tree.paused:
		_expect(false, "the check leaves the tree paused")
		_tree.paused = false


static func _fast_settings() -> NetSessionSettings:
	var settings := NetSessionSettings.new()
	settings.lost_after = 0.6
	settings.client_lost_after = 0.4
	settings.reconnect_after = 0.5
	settings.return_window = 6.0
	settings.attempt_timeout = 1.0
	settings.connect_timeout = 2.0
	settings.hello_interval = 0.1
	settings.busy_slot_window = 0.3
	# No return file: a check must never touch the player's own.
	settings.return_file = ""
	return settings


func _session(settings := _fast_settings()) -> NetSession:
	var session := NetSession.new()
	session.settings = settings
	_box.add_child(session)
	return session


## What [param session] tells, as short strings in order: "state:CONNECTED", "joined:1", "left:1:LEFT"...
func _record(session: NetSession) -> Array[String]:
	var log: Array[String] = []
	session.state_changed.connect(func(state: NetSession.State) -> void:
		log.append("state:" + NetSession.State.keys()[state]))
	session.closed.connect(func(reason: NetSession.CloseReason) -> void:
		log.append("closed:" + NetSession.CloseReason.keys()[reason]))
	session.slot_joined.connect(func(slot: PlayerSlot) -> void: log.append("joined:%d" % slot.id))
	session.slot_lost.connect(func(slot: PlayerSlot) -> void: log.append("lost:%d" % slot.id))
	session.slot_returned.connect(func(slot: PlayerSlot) -> void: log.append("returned:%d" % slot.id))
	session.slot_left.connect(func(slot: PlayerSlot) -> void:
		log.append("left:%d:%s" % [slot.id, PlayerSlot.LeftReason.keys()[slot.left_reason]]))
	return log


func _server(network: LoopbackNetwork, settings := _fast_settings()) -> NetSession:
	var server := _session(settings)
	var transports: Array[NetTransport] = [network.create_transport(SERVER, PORT)]
	_expect(server.start_server(transports) == OK, "the server starts")
	return server


func _client(network: LoopbackNetwork, address: String, player_name := "Wanderer") -> NetSession:
	var client := _session()
	client.start_client(network.create_transport(address), SERVER, PORT, player_name)
	return client


# A server that listens in memory, then on [param others] too, and the player of its own process, in: [server, client].
func _local_pair(network: LoopbackNetwork, others: Array[NetTransport] = []) -> Array[NetSession]:
	var server := _session()
	var in_memory := network.create_transport(SERVER, PORT)
	in_memory.local = true
	var transports: Array[NetTransport] = [in_memory]
	transports.append_array(others)
	_expect(server.start_server(transports) == OK, "the server listens in memory")
	var own := network.create_transport("127.0.0.1")
	own.local = true
	var client := _session()
	client.start_client(own, SERVER, PORT, "Host")
	_expect(await _wait_state([client], NetSession.State.CONNECTED, 60), "the player of its process joins")
	return [server, client]


func _wait_state(sessions: Array, state: NetSession.State, max_ticks: int) -> bool:
	await _wait_until(func() -> bool:
		return sessions.all(func(session: NetSession) -> bool: return session.get_state() == state), max_ticks)
	return sessions.all(func(session: NetSession) -> bool: return session.get_state() == state)


func _check_packets() -> void:
	print("\n== session: packets")
	var hello := NetPackets.Hello.new()
	hello.game_hash = 0xDEADBEEF
	hello.attempt = 7
	hello.holds_world = true
	hello.token = Crypto.new().generate_random_bytes(NetPackets.TOKEN_SIZE)
	hello.run = Crypto.new().generate_random_bytes(NetPackets.RUN_SIZE)
	hello.name = "Странник"
	var data := NetPackets.write_hello(hello)
	var back := NetPackets.read_hello(data)
	_expect(back != null and back.game_hash == hello.game_hash and back.attempt == 7 and back.holds_world
			and not back.leaving and back.token == hello.token and back.run == hello.run and back.name == "Странник",
			"a hello reads back as written")
	hello.leaving = true
	var leaving := NetPackets.read_hello(NetPackets.write_hello(hello))
	hello.leaving = false
	_expect(leaving != null and leaving.leaving and leaving.holds_world and leaving.run == hello.run,
			"a hello that says the game leaves reads back as written")
	# The flags byte follows the kind, the protocol, the hash and the attempt.
	var unknown_flag := data.duplicate()
	unknown_flag[11] = 4
	var damaged := {
		"cut short": data.slice(0, data.size() - 1),
		"a byte too many": data + PackedByteArray([0]),
		"another kind": PackedByteArray([NetPackets.Kind.WELCOME]) + data.slice(1),
		"an unknown flag": unknown_flag,
	}
	var bad_name := data.duplicate()
	bad_name[bad_name.size() - 1] = 0xFF
	damaged["broken UTF-8 in the name"] = bad_name
	var short_token := NetPackets.Hello.new()
	short_token.token = PackedByteArray([1, 2, 3])
	short_token.run = hello.run
	damaged["a token of 3 bytes"] = NetPackets.write_hello(short_token)
	var short_run := NetPackets.Hello.new()
	short_run.run = PackedByteArray([1, 2, 3])
	damaged["a run of 3 bytes"] = NetPackets.write_hello(short_run)
	for what: String in damaged:
		_expect(NetPackets.read_hello(damaged[what]) == null, "a hello with %s is refused" % what)
	var welcome := NetPackets.Welcome.new()
	welcome.attempt = 3
	welcome.slot = 300
	welcome.token = hello.token
	welcome.server_tick = 123456
	welcome.return_window = 3600
	welcome.next_seq = 42
	welcome.name = "Wanderer 2"
	var read := NetPackets.read_welcome(NetPackets.write_welcome(welcome))
	_expect(read != null and read.slot == 300 and read.next_seq == 42 and read.name == "Wanderer 2"
			and read.server_tick == 123456, "a welcome reads back, with a slot number of two bytes")
	var buffer := StreamPeerBuffer.new()
	var header := NetPackets.StreamHeader.new()
	header.seq = 5
	header.ack = 4
	header.ack_mask = 0xFFFFFFFF
	header.flags = NetPackets.FLAG_STOP
	header.reason = NetPackets.Code.SERVER_STOPPED
	header.tick = 70000
	header.echo = 69990
	header.wait = 3
	NetPackets.write_stream_header(buffer, header)
	var reader := NetReader.of(buffer.data_array)
	var head := NetPackets.read_stream_header(reader)
	_expect(head != null and head.seq == 5 and head.ack_mask == 0xFFFFFFFF
			and head.reason == NetPackets.Code.SERVER_STOPPED and head.tick == 70000 and head.echo == 69990
			and head.wait == 3 and reader.is_done(), "a stream header reads back with its flag, reason and times")
	header.flags = 0
	buffer.clear()
	NetPackets.write_stream_header(buffer, header)
	_expect(buffer.get_size() == 24, "a header without a leave or a stop has no reason byte")
	var stream := NetStream.new()
	stream.receive(10)
	stream.receive(8)
	stream.receive(12)
	_expect(stream.received_seq == 12 and stream.received_mask == 0b1010 and not stream.receive(9),
			"the stream notes which packets came; an older one is not newer")
	_expect(not stream.acknowledge(1), "an acknowledgement of a packet not sent is ignored")


func _check_clean_names() -> void:
	print("\n== session: cleaning names")
	_expect(NetSession.clean_name("  " + char(0x202E) + "Bad" + char(7) + "name" + char(0x200F) + "  ") == "Badname",
			"control characters and marks of writing direction are removed, spaces at the ends too")
	_expect(NetSession.clean_name(char(1) + "\t " + char(0xFEFF)) == NetSession.DEFAULT_NAME,
			"a name with nothing left gets the default")
	_expect(NetSession.clean_name("A".repeat(30)).length() == NetPackets.NAME_MAX_CHARS, "a long name is cut")


func _check_join() -> void:
	_begin("join and unique names")
	var network := LoopbackNetwork.new()
	network.latency_msec = 30.0
	var server := _server(network)
	var server_log := _record(server)
	var asked := ["Wanderer", " wanderer ", "WANDERER", "ABCDEFGHIJKLMNOPQRSTUVWX", "abcdefghijklmnopqrstuvwx"]
	var clients := []
	for index in asked.size():
		clients.append(_client(network, "10.0.0.%d" % (index + 2), asked[index]))
	_expect(await _wait_state(clients, NetSession.State.CONNECTED, 120), "every client connects")
	var names := clients.map(func(client: NetSession) -> String: return client.get_player_name())
	print("names: %s" % [names])
	_expect(names == ["Wanderer", "wanderer 2", "WANDERER 3", "ABCDEFGHIJKLMNOPQRSTUVWX", "abcdefghijklmnopqrstuv 2"],
			"a repeated name gets the smallest free number, whatever its case, within the length")
	var ids := clients.map(func(client: NetSession) -> int: return client.get_slot_id())
	_expect(ids == [1, 2, 3, 4, 5] and server.get_slots().size() == 5, "each player has its slot on the server")
	_expect(server_log.count("joined:1") == 1 and server_log.size() == 5, "the server tells each join once")
	_expect(server.get_slots().all(func(slot: PlayerSlot) -> bool:
		return slot.token.size() == NetPackets.TOKEN_SIZE and not slot.is_local), "each slot has a token")
	await _ticks(60)
	_expect(clients.all(func(client: NetSession) -> bool: return client.get_state() == NetSession.State.CONNECTED)
			and server_log.size() == 5, "a second later everything still runs, nobody lost")
	await _end()


func _check_full() -> void:
	_begin("a full server")
	var network := LoopbackNetwork.new()
	var settings := _fast_settings()
	settings.max_players = 2
	var server := _server(network, settings)
	var first := [_client(network, "10.0.0.2"), _client(network, "10.0.0.3")]
	_expect(await _wait_state(first, NetSession.State.CONNECTED, 60), "two players join")
	var third := _client(network, "10.0.0.4")
	var log := _record(third)
	await _wait_state([third], NetSession.State.CLOSED, 60)
	_expect(third.get_close_reason() == NetSession.CloseReason.FULL and log.has("closed:FULL"),
			"the third player is refused: the server is full")
	_expect(server.get_slots().size() == 2, "the server keeps its two players")
	await _end()


func _check_version() -> void:
	_begin("another version")
	var network := LoopbackNetwork.new()
	_server(network)
	var client := _session()
	client.game_hash = 5
	client.start_client(network.create_transport("10.0.0.2"), SERVER, PORT, "Wanderer")
	await _wait_state([client], NetSession.State.CLOSED, 60)
	_expect(client.get_close_reason() == NetSession.CloseReason.VERSION, "a client with another game hash is refused")
	await _end()


func _check_leave() -> void:
	_begin("leave")
	var network := LoopbackNetwork.new()
	network.latency_msec = 50.0
	var server := _server(network)
	var server_log := _record(server)
	var client := _client(network, "10.0.0.2")
	var other := _client(network, "10.0.0.3")
	await _wait_state([client, other], NetSession.State.CONNECTED, 60)
	client.leave()
	_expect(client.get_state() == NetSession.State.CLOSED
			and client.get_close_reason() == NetSession.CloseReason.LEFT, "a client that leaves is closed at once")
	await _wait_until(func() -> bool: return server_log.has("left:1:LEFT"), 30)
	_expect(server_log.has("left:1:LEFT") and server.get_slots().size() == 1, "the server drops the slot at once")
	await _ticks(60)
	_expect(other.get_state() == NetSession.State.CONNECTED and not server_log.has("lost:2"),
			"the other player plays on")
	await _end()


func _check_stop() -> void:
	_begin("stop")
	var network := LoopbackNetwork.new()
	network.latency_msec = 50.0
	var server := _server(network)
	var server_log := _record(server)
	var clients := [_client(network, "10.0.0.2"), _client(network, "10.0.0.3")]
	await _wait_state(clients, NetSession.State.CONNECTED, 60)
	server.stop()
	_expect(server.get_state() == NetSession.State.CLOSED and server_log.has("closed:STOPPED"),
			"the server is closed at once")
	var start := Engine.get_physics_frames()
	var closed := await _wait_state(clients, NetSession.State.CLOSED, 30)
	print("clients closed after %d ticks" % (Engine.get_physics_frames() - start))
	_expect(closed and clients.all(func(client: NetSession) -> bool:
		return client.get_close_reason() == NetSession.CloseReason.SERVER_STOPPED),
			"every client learns that the server stopped as soon as the disconnect comes")
	await _end()


func _check_short_loss() -> void:
	_begin("a short loss over the old connection")
	var network := LoopbackNetwork.new()
	network.latency_msec = 30.0
	var server := _server(network)
	var server_log := _record(server)
	var client := _client(network, "10.0.0.2")
	var log := _record(client)
	await _wait_state([client], NetSession.State.CONNECTED, 60)
	network.outage("10.0.0.2", 700.0)
	await _ticks(70)
	print("client: %s; server: %s" % [log, server_log])
	_expect(log == ["state:CONNECTED", "state:LOST", "state:CONNECTED"],
			"the client is lost and back over the same connection, without a new one")
	_expect(server_log == ["joined:1", "lost:1", "returned:1"] and server.find_slot(1).epoch == 1,
			"the server loses the slot and gets it back; its epoch grows")
	await _end()


func _check_one_way() -> void:
	_begin("a link that works one way")
	var network := LoopbackNetwork.new()
	var server := _server(network)
	var server_log := _record(server)
	var client := _client(network, "10.0.0.2")
	var log := _record(client)
	await _wait_state([client], NetSession.State.CONNECTED, 60)
	# The server's packets come; the client's do not.
	network.outage("10.0.0.2", 700.0, LoopbackNetwork.Direction.OUT)
	await _ticks(30)
	_expect(log.has("state:LOST"), "the client sees that the server acknowledges nothing new")
	await _ticks(40)
	_expect(log.back() == "state:CONNECTED" and server_log == ["joined:1", "lost:1", "returned:1"],
			"both are back when the link works again")
	await _end()


func _check_transports() -> void:
	_begin("several transports")
	var local_network := LoopbackNetwork.new()
	var remote_network := LoopbackNetwork.new()
	var later_network := LoopbackNetwork.new()
	var server := _session()
	var in_memory := local_network.create_transport(SERVER, PORT)
	in_memory.local = true
	var transports: Array[NetTransport] = [in_memory, remote_network.create_transport(SERVER, PORT)]
	_expect(server.start_server(transports) == OK, "the server listens on two transports")
	var clients := [_client(local_network, "127.0.0.1", "Host"), _client(remote_network, "10.0.0.2", "Guest")]
	_expect(await _wait_state(clients, NetSession.State.CONNECTED, 60), "a client joins over each")
	_expect(server.find_slot(1).is_local and not server.find_slot(2).is_local,
			"the player over the transport in memory is local")
	_expect(server.open(later_network.create_transport(SERVER, PORT)) == OK, "the server opens a third while it runs")
	var later := _client(later_network, "10.0.0.3", "Late")
	_expect(await _wait_state([later], NetSession.State.CONNECTED, 60) and server.get_slots().size() == 3,
			"a player joins over the third")
	await _end()


func _check_strangers() -> void:
	_begin("connections without a hello")
	var network := LoopbackNetwork.new()
	var settings := _fast_settings()
	settings.max_players = 1
	settings.peers_per_player = 2
	_server(network, settings)
	# Two connections fill the pool and never say hello.
	var strangers: Array[NetHost] = []
	for index in 2:
		var host := network.create_transport("10.0.9.%d" % index).create_host(1, false)
		host.connect_to(SERVER, PORT)
		strangers.append(host)
	await _service(strangers, 5)
	var client := _client(network, "10.0.0.2")
	var start := Engine.get_physics_frames()
	var connected := await _wait_state([client], NetSession.State.CONNECTED, 120)
	var took := Engine.get_physics_frames() - start
	print("the client got a peer after %d ticks" % took)
	_expect(connected and took > 50, "the server drops connections that say no hello, and the pool frees")
	# Garbage from a connection: it is dropped with a code. Another server: this one's pool still holds the client's
	# first attempt, whose request came but whose answer found no one, until the transport forgets it.
	var calm := LoopbackNetwork.new()
	_server(calm)
	var rude := calm.create_transport("10.0.9.9").create_host(1, false)
	var peer := rude.connect_to(SERVER, PORT)
	await _service([rude], 5)
	rude.send(peer, PackedByteArray([99, 1, 2]))
	var events := await _service([rude], 5)
	_expect(events.any(func(event: Array) -> bool:
		return event[0] == NetHostEvent.Type.DISCONNECT and event[1] == NetPackets.Code.PROTOCOL_ERROR),
			"a connection that sends what cannot be read is dropped with a code")
	for host in strangers + [rude]:
		host.destroy()
	await _end()


# Services raw hosts for [param count] ticks. Returns their events as [type, code].
func _service(hosts: Array, count: int) -> Array:
	var events := []
	var event := NetHostEvent.new()
	for tick in count:
		await _tree.physics_frame
		for host: NetHost in hosts:
			while host.service(event):
				events.append([event.type, event.code])
	return events


func _check_stop_from_signal() -> void:
	_begin("a stop from a signal")
	var network := LoopbackNetwork.new()
	var server := _server(network)
	var server_log := _record(server)
	var during := []
	server.slot_joined.connect(func(_slot: PlayerSlot) -> void:
		server.stop()
		during.append(server.get_state())
		during.append(Engine.get_physics_frames()))
	server.closed.connect(func(_reason: NetSession.CloseReason) -> void: during.append(Engine.get_physics_frames()))
	var tables := [0]
	server.slots_changed.connect(func() -> void: tables[0] += 1)
	var client := _client(network, "10.0.0.2")
	await _wait_state([client], NetSession.State.CLOSED, 60)
	_expect(during.size() == 3 and during[0] == NetSession.State.SERVING and during[1] == during[2],
			"a stop from a signal takes effect at the end of the same tick")
	_expect(server_log == ["joined:1", "state:CLOSED", "closed:STOPPED"] and tables[0] == 0,
			"nothing else comes after the stop, not the change of the table either")
	_expect(client.get_close_reason() == NetSession.CloseReason.SERVER_STOPPED, "the client learns of the stop")
	await _end()


func _check_exit_tree() -> void:
	_begin("a session taken out of the tree")
	var network := LoopbackNetwork.new()
	var server := _server(network)
	var server_log := _record(server)
	var client := _client(network, "10.0.0.2")
	await _wait_state([client], NetSession.State.CONNECTED, 60)
	_box.remove_child(server)
	_expect(server.get_state() == NetSession.State.CLOSED and server_log == ["joined:1"],
			"a server out of the tree stops without signals")
	await _wait_state([client], NetSession.State.CLOSED, 30)
	_expect(client.get_close_reason() == NetSession.CloseReason.SERVER_STOPPED, "its clients learn of the stop")
	server.free()
	await _end()


func _check_new_connection() -> void:
	_begin("coming back over a new connection")
	var network := LoopbackNetwork.new()
	network.latency_msec = 30.0
	var server := _server(network)
	var server_log := _record(server)
	var transport := network.create_transport("10.0.0.2")
	var client := _session()
	client.start_client(transport, SERVER, PORT, "Wanderer")
	var log := _record(client)
	await _wait_state([client], NetSession.State.CONNECTED, 60)
	var old_peer := server.find_slot(1).peer
	# The player's game moves to another network: the old address is gone for good.
	network.outage("10.0.0.2", INF)
	transport.address = "10.0.0.5"
	await _wait_until(func() -> bool: return log.size() >= 4, 150)
	print("client: %s; server: %s" % [log, server_log])
	_expect(log == ["state:CONNECTED", "state:LOST", "state:RECONNECTING", "state:CONNECTED"],
			"the client is lost, tries a new connection and is back")
	var slot := server.find_slot(1)
	_expect(server_log == ["joined:1", "lost:1", "returned:1"] and slot.epoch == 1 and slot.peer != old_peer,
			"the server binds the same slot to the new connection")
	_expect(client.get_slot_id() == 1 and client.get_player_name() == "Wanderer", "the player keeps its slot and name")
	await _ticks(60)
	_expect(client.get_state() == NetSession.State.CONNECTED and server_log.size() == 3,
			"a second later the new connection still works")
	await _end()


func _check_old_link_first() -> void:
	_begin("the old connection comes back before a new one")
	var network := LoopbackNetwork.new()
	network.latency_msec = 30.0
	var server := _server(network)
	var server_log := _record(server)
	var transport := network.create_transport("10.0.0.2")
	var client := _session()
	client.start_client(transport, SERVER, PORT, "Wanderer")
	var log := _record(client)
	await _wait_state([client], NetSession.State.CONNECTED, 60)
	# The new address is cut longer than the old one: the attempt cannot say hello before the old link works again.
	network.outage("10.0.0.2", 1000.0)
	transport.address = "10.0.0.5"
	network.outage("10.0.0.5", 2000.0)
	await _ticks(150)
	print("client: %s; server: %s" % [log, server_log])
	_expect(log == ["state:CONNECTED", "state:LOST", "state:RECONNECTING", "state:CONNECTED"],
			"the attempt is dropped when the old connection works again")
	_expect(server_log == ["joined:1", "lost:1", "returned:1"], "the server gets the slot back over the old connection")
	await _end()


func _check_expiry() -> void:
	_begin("the time to come back runs out")
	var network := LoopbackNetwork.new()
	var server := _server(network)
	var server_log := _record(server)
	var client := _client(network, "10.0.0.2")
	await _wait_state([client], NetSession.State.CONNECTED, 60)
	var other := _client(network, "10.0.0.3")
	await _wait_state([other], NetSession.State.CONNECTED, 60)
	network.outage("10.0.0.2", INF)
	var start := Engine.get_physics_frames()
	# A lambda gets a copy of a local int; an array is shared.
	var gone_at := []
	server.slot_left.connect(func(_slot: PlayerSlot) -> void: gone_at.append(Engine.get_physics_frames() - start))
	await _wait_state([client], NetSession.State.CLOSED, 450)
	var closed := Engine.get_physics_frames() - start
	await _wait_until(func() -> bool: return not gone_at.is_empty(), 60)
	var gone: int = gone_at[0] if not gone_at.is_empty() else -1
	var window := 6.0 * Engine.physics_ticks_per_second
	print("client closed after %d ticks, the server dropped the slot after %d (window %d)" % [closed, gone, window])
	_expect(client.get_close_reason() == NetSession.CloseReason.TIMEOUT and absf(closed - window) < 10,
			"the client gives up when the time to come back runs out")
	_expect(server_log.has("left:1:TIMEOUT") and absf(gone - window) < 10, "the server drops the slot at the same time")
	_expect(other.get_state() == NetSession.State.CONNECTED and server.get_slots().size() == 1,
			"the other player plays on")
	await _end()


## Coming back through a poor network: a new address or an outage of random length, overlapping attempts, loss,
## jitter, doubled packets and bursts; 20 seeds. Every run must end with the same player in the same slot.
func _check_attempt_races() -> void:
	_begin("races of attempts, 20 seeds")
	var failed := []
	var slowest := 0
	for seed in 20:
		_box.free()
		_box = Node.new()
		_tree.root.add_child(_box)
		var random := RandomNumberGenerator.new()
		random.seed = seed
		var network := LoopbackNetwork.new()
		network.set_seed(seed)
		network.latency_msec = 40.0
		network.jitter_msec = 80.0
		network.duplicate = 0.1
		var server := _server(network)
		var server_log := _record(server)
		var transport := network.create_transport("10.0.0.2")
		var client := _session()
		client.start_client(transport, SERVER, PORT, "Wanderer")
		if not await _wait_state([client], NetSession.State.CONNECTED, 120):
			failed.append("%d: no first connection" % seed)
			continue
		network.loss = 0.15
		network.burst_chance = 0.005
		network.burst_msec = 300.0
		var outage := random.randf_range(0.3, 3.0) * 1000.0
		if random.randf() < 0.5:
			network.outage("10.0.0.2", INF)
			transport.address = "10.0.1.%d" % seed
			network.outage(transport.address, random.randf_range(0.0, 2.0) * 1000.0)
		else:
			network.outage("10.0.0.2", outage)
		var start := Engine.get_physics_frames()
		await _ticks(ceili(3.2 * Engine.physics_ticks_per_second))
		network.loss = 0.05
		await _wait_state([client], NetSession.State.CONNECTED, 240)
		await _ticks(30)
		slowest = maxi(slowest, Engine.get_physics_frames() - start)
		var slots := server.get_slots()
		var problems := []
		if client.get_state() != NetSession.State.CONNECTED:
			problems.append("client " + NetSession.State.keys()[client.get_state()])
		if slots.size() != 1 or slots[0].state != PlayerSlot.State.ACTIVE or client.get_slot_id() != slots[0].id:
			problems.append("slots %s" % [slots.map(func(slot: PlayerSlot) -> String:
				return "%d:%s" % [slot.id, PlayerSlot.State.keys()[slot.state]])])
		if server_log.any(func(entry: String) -> bool: return entry.begins_with("left")):
			problems.append("a slot left")
		if not problems.is_empty():
			failed.append("%d: %s; server %s" % [seed, ", ".join(problems), server_log])
	print("slowest run %d ticks; failed: %s" % [slowest, failed])
	_expect(failed.is_empty(), "every seed ends with the player back in its slot")
	await _end()


func _check_slot_busy() -> void:
	_begin("a second game with the same token")
	var network := LoopbackNetwork.new()
	var server := _server(network)
	var first := _client(network, "10.0.0.2")
	await _wait_state([first], NetSession.State.CONNECTED, 60)
	var file := NetReturnFile.new()
	file.address = SERVER
	file.port = PORT
	file.token = server.find_slot(1).token
	file.attempt = 1
	file.name = "Wanderer"
	var second := _session()
	second.start_return(network.create_transport("10.0.0.3"), file)
	await _wait_state([second], NetSession.State.CLOSED, 60)
	_expect(second.get_close_reason() == NetSession.CloseReason.SLOT_BUSY,
			"a game without its world cannot take a slot that plays right now")
	await _ticks(30)
	_expect(first.get_state() == NetSession.State.CONNECTED and server.find_slot(1).epoch == 0,
			"the game that plays keeps its slot")
	await _end()


## A game stalls; the player starts it anew, and the new game comes back by the return file and gets the slot. Then the
## old game wakes and comes back with the world it held: that world is no longer the slot's, so the server refuses it as
## busy, and the new game keeps playing.
func _check_superseded_world() -> void:
	_begin("an old game that wakes after a new one took its slot")
	var network := LoopbackNetwork.new()
	var server := _server(network)
	var server_log := _record(server)
	var old := _client(network, "10.0.0.2")
	await _wait_state([old], NetSession.State.CONNECTED, 60)
	network.outage("10.0.0.2", 3000.0)
	await _wait_until(func() -> bool: return server.find_slot(1).state == PlayerSlot.State.LOST, 60)
	var file := NetReturnFile.new()
	file.address = SERVER
	file.port = PORT
	file.token = server.find_slot(1).token
	file.attempt = 1
	file.name = "Wanderer"
	var restarted := _session()
	restarted.start_return(network.create_transport("10.0.0.3"), file)
	await _wait_state([restarted], NetSession.State.CONNECTED, 60)
	await _wait_until(func() -> bool: return old.get_state() == NetSession.State.CLOSED, 8 * 60)
	await _ticks(30)
	print("old game %s (%s); new game %s in slot %d; server %s" % [NetSession.State.keys()[old.get_state()],
			NetSession.CloseReason.keys()[old.get_close_reason()], NetSession.State.keys()[restarted.get_state()],
			restarted.get_slot_id(), server_log])
	_expect(old.get_close_reason() == NetSession.CloseReason.SLOT_BUSY,
			"the old game is refused as busy: the world it holds is no longer the slot's")
	_expect(restarted.get_state() == NetSession.State.CONNECTED and restarted.get_slot_id() == 1
			and server_log == ["joined:1", "lost:1", "returned:1"], "the new game keeps the slot")
	await _end()


## A game comes back by its return file while the server cannot be reached: it gives up, but keeps the file, since the
## slot may still wait for it; it may try again while the time to come back lasts.
func _check_failed_return() -> void:
	_begin("a return that never reaches the server")
	var path := fixture_path("net-session-failed-return.cfg")
	var settings := _fast_settings()
	settings.return_file = path
	var network := LoopbackNetwork.new()
	var server := _server(network)
	var player := _client(network, "10.0.0.2")
	await _wait_state([player], NetSession.State.CONNECTED, 60)
	var file := NetReturnFile.new()
	file.path = path
	file.address = SERVER
	file.port = PORT
	file.token = server.find_slot(1).token
	file.attempt = 1
	file.name = "Wanderer"
	file.heard = NetReturnFile.now()
	file.window = settings.return_window
	_write_stale(file)
	network.outage("10.0.0.9", INF)
	var returning := _session(settings)
	returning.start_return(network.create_transport("10.0.0.9"), NetReturnFile.read(path))
	await _wait_state([returning], NetSession.State.CLOSED, 4 * 60)
	var kept := NetReturnFile.read(path)
	_expect(returning.get_close_reason() == NetSession.CloseReason.CONNECT_FAILED and kept != null
			and kept.token == file.token, "the game gives up and keeps its return file")
	DirAccess.remove_absolute(path)
	await _end()


func _check_restart() -> void:
	_begin("coming back after a crash, by the return file")
	var path := fixture_path("net-session-return.cfg")
	var settings := _fast_settings()
	settings.return_file = path
	var network := LoopbackNetwork.new()
	network.latency_msec = 30.0
	var server := _server(network)
	var server_log := _record(server)
	var crashed := _session(settings)
	crashed.start_client(network.create_transport("10.0.0.2"), SERVER, PORT, "Wanderer")
	await _wait_state([crashed], NetSession.State.CONNECTED, 60)
	await _ticks(10)
	var saved := NetReturnFile.read(path)
	_expect(saved != null and saved.token == server.find_slot(1).token and saved.is_held() and not saved.can_return(),
			"a playing game holds the file: no other game may come back by it")
	if saved == null:
		await _end()
		return
	# The game crashes: nothing more comes from it, and it cleans nothing up. Leaving would remove the file, so it is
	# written back as the crash left it, with a stale heartbeat.
	network.outage("10.0.0.2", INF)
	_box.remove_child(crashed)
	crashed.free()
	_expect(not FileAccess.file_exists(path), "a game that leaves removes its file")
	_write_stale(saved)
	await _ticks(30)
	var file := NetReturnFile.read(path)
	_expect(file != null and file.can_return(), "after a crash the file lets the game come back")
	var crashed_attempt := file.attempt
	var restarted := _session(settings)
	restarted.start_return(network.create_transport("10.0.0.7"), file)
	await _wait_state([restarted], NetSession.State.CONNECTED, 60)
	print("server: %s" % [server_log])
	_expect(restarted.get_slot_id() == 1 and restarted.get_player_name() == "Wanderer"
			and server_log == ["joined:1", "returned:1"] and server.find_slot(1).epoch == 1,
			"the restarted game gets its slot and name back")
	var held := NetReturnFile.read(path)
	_expect(held != null and held.token == file.token and held.attempt > crashed_attempt and held.is_held(),
			"the restarted game holds the file with a newer attempt")
	# A second game on the same computer joins as a new player and leaves the file to the first.
	var another := _session(settings)
	another.start_client(network.create_transport("10.0.0.8"), SERVER, PORT, "Wanderer")
	await _wait_state([another], NetSession.State.CONNECTED, 60)
	var another_name := another.get_player_name()
	another.leave()
	held = NetReturnFile.read(path)
	_expect(another_name == "Wanderer 2" and held != null and held.token == file.token,
			"a second game does not take a file another running game holds")
	restarted.leave()
	_expect(not FileAccess.file_exists(path), "leaving removes the file")
	await _end()


## Nothing more of the game reaches the server after its first hello, for longer than an attempt may wait: the server
## forgets the player it never had in, and the game goes on with a new attempt, which gets in before connect_timeout.
func _check_dropped_attempt() -> void:
	_begin("a first connection the server stops hearing")
	var network := LoopbackNetwork.new()
	var server := _server(network)
	var server_log := _record(server)
	var client := _client(network, "10.0.0.2")
	# A check resumes after the sessions have taken the tick's packets: the confirmation and the first hello have gone.
	await _wait_until(func() -> bool: return client._attempt_connected, 30)
	network.outage("10.0.0.2", 1300.0, LoopbackNetwork.Direction.OUT)
	await _wait_until(func() -> bool: return client.get_state() != NetSession.State.CONNECTING, 150)
	print("client %s after %d attempts; server: %s" % [NetSession.State.keys()[client.get_state()], client._attempt,
			server_log])
	_expect(client.get_state() == NetSession.State.CONNECTED and client._attempt >= 2,
			"the client tries a new connection and gets in before its time runs out")
	var slots := server.get_slots()
	_expect(server_log.size() == 1 and server_log[0].begins_with("joined:") and slots.size() == 1
			and client.get_slot_id() == slots[0].id, "the server takes the player in once")
	await _end()


## The welcomes are lost for longer than an attempt may wait: the next attempt of the same run of the game gets the
## same slot, and nobody hears of the player before its game is in.
func _check_lost_welcomes() -> void:
	_begin("lost welcomes")
	var network := LoopbackNetwork.new()
	var server := _server(network)
	var server_log := _record(server)
	var settings := _fast_settings()
	settings.connect_timeout = 4.0
	var client := _session(settings)
	client.start_client(network.create_transport("10.0.0.2"), SERVER, PORT, "Wanderer")
	# The first hello is on its way; the welcome will go when it comes.
	await _wait_until(func() -> bool: return client._attempt_connected, 30)
	network.outage("10.0.0.2", 1200.0, LoopbackNetwork.Direction.IN)
	await _ticks(50)
	_expect(server_log.is_empty() and server.get_slots().is_empty(),
			"the server tells of no player whose game is not in yet")
	await _wait_until(func() -> bool: return client.get_state() != NetSession.State.CONNECTING, 200)
	print("client %s after %d attempts; server: %s" % [NetSession.State.keys()[client.get_state()], client._attempt,
			server_log])
	_expect(client.get_state() == NetSession.State.CONNECTED and client._attempt >= 2 and client.get_slot_id() == 1
			and client.get_player_name() == "Wanderer", "a newer attempt of the same game gets the same slot and name")
	_expect(server_log == ["joined:1"] and server.get_slots().size() == 1, "the server takes the player in once")
	await _end()


## The welcome comes shortly before the attempt runs out, and the server's first packet after it: the game waits for
## that packet as long as for an answer and gets in with this attempt, without a new one.
func _check_late_welcome() -> void:
	_begin("a welcome late in the attempt")
	var network := LoopbackNetwork.new()
	network.latency_msec = 150.0
	var server := _server(network)
	var server_log := _record(server)
	var settings := _fast_settings()
	settings.connect_timeout = 4.0
	var client := _session(settings)
	client.start_client(network.create_transport("10.0.0.2"), SERVER, PORT, "Wanderer")
	await _wait_until(func() -> bool: return client._attempt_connected, 60)
	# The welcomes to the hellos are lost until 400 ms before the attempt runs out: the first one that comes is 150 to
	# 250 ms before it, and the server's first packet, a round trip after the welcome, comes after it.
	var left_msec := (client._attempt_deadline - client._tick) * 1000.0 / Engine.physics_ticks_per_second
	network.outage("10.0.0.2", left_msec - 400.0, LoopbackNetwork.Direction.IN)
	await _wait_until(func() -> bool: return client.get_state() != NetSession.State.CONNECTING, 150)
	print("client %s after %d attempts; server: %s" % [NetSession.State.keys()[client.get_state()], client._attempt,
			server_log])
	_expect(client.get_state() == NetSession.State.CONNECTED and client._attempt == 1 and client.get_slot_id() == 1,
			"the game gets in with the attempt that has the welcome")
	_expect(server_log == ["joined:1"], "the server takes the player in once, and nobody hears of a loss")
	await _end()


## The welcomes are lost for good: the client gives up, and the server, which never had the player in, tells nobody
## and forgets it; its name is free again.
func _check_given_up() -> void:
	_begin("a first connection that gives up")
	var network := LoopbackNetwork.new()
	var server := _server(network)
	var server_log := _record(server)
	var client := _client(network, "10.0.0.2")
	await _wait_until(func() -> bool: return client._attempt_connected, 30)
	network.outage("10.0.0.2", INF, LoopbackNetwork.Direction.IN)
	await _wait_state([client], NetSession.State.CLOSED, 150)
	_expect(client.get_close_reason() == NetSession.CloseReason.CONNECT_FAILED,
			"the client gives up when its time runs out")
	await _ticks(70)
	_expect(server_log.is_empty() and server.get_slots().is_empty() and server._joining.is_empty(),
			"the server tells nobody of the player it never had in, and forgets it")
	var next := _client(network, "10.0.0.3")
	await _wait_state([next], NetSession.State.CONNECTED, 60)
	_expect(next.get_player_name() == "Wanderer", "the name is free for the next player")
	await _end()


## The server has the player in, but its packets to the game are lost, and the old address stays cut: the client goes
## on with a new attempt from a new address, and the server binds the same slot to it.
func _check_lost_first_packets() -> void:
	_begin("the server's first packets lost")
	var network := LoopbackNetwork.new()
	var server := _server(network)
	var server_log := _record(server)
	var transport := network.create_transport("10.0.0.2")
	var move := func(_slot: PlayerSlot) -> void:
		network.outage("10.0.0.2", INF, LoopbackNetwork.Direction.IN)
		transport.address = "10.0.0.5"
	server.slot_joined.connect(move, CONNECT_ONE_SHOT)
	var client := _session()
	client.start_client(transport, SERVER, PORT, "Wanderer")
	await _wait_until(func() -> bool: return client.get_state() != NetSession.State.CONNECTING, 150)
	print("client %s after %d attempts; server: %s" % [NetSession.State.keys()[client.get_state()], client._attempt,
			server_log])
	_expect(client.get_state() == NetSession.State.CONNECTED and client._attempt == 2 and client.get_slot_id() == 1,
			"the client goes on with a new attempt and gets in with its slot")
	_expect(server_log == ["joined:1", "lost:1", "returned:1"] and server.get_slots().size() == 1
			and server.find_slot(1).epoch == 1, "the server binds the same slot to the new attempt")
	await _end()


## A full server whose pool holds half-open connections that never confirm, one peer left free: a newcomer is refused
## because the server is full, and a player who lost its connection comes back over a new one from another address.
func _check_back_to_full_server() -> void:
	_begin("a full server with half-open connections in its pool takes back its lost player")
	var network := LoopbackNetwork.new()
	network.latency_msec = 30.0
	var settings := _fast_settings()
	settings.max_players = 2
	var server := _server(network, settings)
	var server_log := _record(server)
	var transport := network.create_transport("10.0.0.2")
	var client := _session()
	client.start_client(transport, SERVER, PORT, "Wanderer")
	var log := _record(client)
	var other := _client(network, "10.0.0.3", "Other")
	await _wait_state([client, other], NetSession.State.CONNECTED, 60)
	var old_peer := server.find_slot(1).peer
	# Three connections whose confirmations never come back: 2 players and 3 half-open of a pool of 6.
	var strangers: Array[NetHost] = []
	for index in 3:
		var address := "10.0.9.%d" % index
		network.outage(address, INF, LoopbackNetwork.Direction.IN)
		var host := network.create_transport(address).create_host(1, false)
		host.connect_to(SERVER, PORT)
		strangers.append(host)
	await _service(strangers, 5)
	var newcomer := _client(network, "10.0.0.4", "Newcomer")
	await _wait_state([newcomer], NetSession.State.CLOSED, 60)
	# The player's game moves to another network.
	network.outage("10.0.0.2", INF)
	transport.address = "10.0.0.5"
	await _wait_until(func() -> bool: return log.size() >= 4, 150)
	print("newcomer %s; client %s; server %s" % [NetSession.CloseReason.keys()[newcomer.get_close_reason()], log,
			server_log])
	_expect(newcomer.get_close_reason() == NetSession.CloseReason.FULL, "a newcomer is refused: the server is full")
	_expect(log == ["state:CONNECTED", "state:LOST", "state:RECONNECTING", "state:CONNECTED"]
			and server_log == ["joined:1", "joined:2", "lost:1", "returned:1"] and server.find_slot(1).peer != old_peer
			and server.get_slots().size() == 2, "the lost player comes back over a new connection and keeps its slot")
	await _end()


## The game's packets stop reaching the server for good while the server's still come: the time to come back counts
## down all the same, and the game gives up when the server lets the slot go, not a return window later.
func _check_one_way_expiry() -> void:
	_begin("a link that stays one way")
	var network := LoopbackNetwork.new()
	var server := _server(network)
	var ends := {}
	server.slot_left.connect(func(_slot: PlayerSlot) -> void: ends["server"] = Engine.get_physics_frames())
	var client := _client(network, "10.0.0.2")
	client.closed.connect(func(_reason: NetSession.CloseReason) -> void: ends["client"] = Engine.get_physics_frames())
	await _wait_state([client], NetSession.State.CONNECTED, 60)
	network.outage("10.0.0.2", INF, LoopbackNetwork.Direction.OUT)
	await _ticks(60)
	var early := client.get_return_time_left()
	await _ticks(120)
	var later := client.get_return_time_left()
	await _wait_until(func() -> bool: return client.get_state() == NetSession.State.CLOSED, 16 * 60)
	var late := float(ends.get("client", 0) - ends.get("server", 0)) / Engine.physics_ticks_per_second
	print("time to come back %.2f s, two seconds later %.2f s; the client closes %.2f s after the server lets the slot"
			% [early, later, late] + " go (%s)" % NetSession.CloseReason.keys()[client.get_close_reason()])
	_expect(later <= early - 1.5, "the time to come back counts down although the server's packets still come")
	# The server's word that the slot is gone may come first: then the token has expired.
	_expect(client.get_close_reason() in [NetSession.CloseReason.TIMEOUT, NetSession.CloseReason.TOKEN_EXPIRED]
			and ends.has("server") and late < 1.0, "the game gives up when the server lets the slot go")
	await _end()


## A game closes on a packet it cannot read: it lets its return file go and never comes back, so the server ends the
## slot at once instead of keeping it lost for the time to come back.
func _check_protocol_error() -> void:
	_begin("a game that closes on a packet it cannot read")
	var network := LoopbackNetwork.new()
	var server := _server(network)
	var server_log := _record(server)
	var client := _client(network, "10.0.0.2")
	await _wait_state([client], NetSession.State.CONNECTED, 60)
	client._end(NetSession.CloseReason.PROTOCOL_ERROR)
	await _ticks(20)
	_expect(server_log == ["joined:1", "left:1:PROTOCOL_ERROR"] and server.get_slots().is_empty(),
			"the server ends the slot at once: %s" % [server_log])
	await _end()


## The player leaves while its game comes back over a new connection from another address, in the very tick that
## connection's hello goes out, before any answer. The leave names the game's run, and the server ends the slot at once
## instead of keeping it lost until the time to come back runs out.
func _check_leave_while_returning() -> void:
	_begin("a leave in the tick a new connection says hello")
	var network := LoopbackNetwork.new()
	var server := _server(network)
	var server_log := _record(server)
	var transport := network.create_transport("10.0.0.2")
	var client := _session()
	client.start_client(transport, SERVER, PORT, "Wanderer")
	await _wait_state([client], NetSession.State.CONNECTED, 60)
	network.outage("10.0.0.2", INF)
	transport.address = "10.0.0.3"
	var left := false
	for tick in 6 * Engine.physics_ticks_per_second:
		await _tree.physics_frame
		# The old connection goes once the new one's hello is on its way: this tick, before the end of the tick sends it.
		if client.get_state() == NetSession.State.RECONNECTING and client._link == null and client._attempt_connected:
			client.leave()
			left = true
			break
	await _ticks(30)
	print("left in the hello's tick %s; server %s" % [left, server_log])
	_expect(left and client.get_close_reason() == NetSession.CloseReason.LEFT,
			"the player leaves in the tick its new connection says hello")
	_expect(server_log.back() == "left:1:LEFT" and server.get_slots().is_empty(),
			"the server ends the slot at once instead of keeping it lost")
	await _end()


## A handler of a signal that comes in the middle of a tick takes the server out of the tree (a game that changes the
## scene when a player comes): the server stops without signals, as out of the tree at any time, and the rest of the
## tick does nothing more with it. Its own player and the newcomer learn of the stop.
func _check_exit_tree_in_phase() -> void:
	_begin("a session taken out of the tree by a signal of its tick")
	var network := LoopbackNetwork.new()
	var pair := await _local_pair(network, [network.create_transport(SERVER, PORT + 1)])
	var server: NetSession = pair[0]
	var own: NetSession = pair[1]
	var server_log := _record(server)
	server.slot_joined.connect(func(slot: PlayerSlot) -> void:
		if slot.name == "Guest":
			_box.remove_child(server))
	var guest := _session()
	guest.start_client(network.create_transport("10.0.0.5"), SERVER, PORT + 1, "Guest")
	await _wait_state([guest, own], NetSession.State.CLOSED, 60)
	_expect(server.get_state() == NetSession.State.CLOSED and server_log == ["joined:2"],
			"the server stops without signals after the one that took it out: %s" % [server_log])
	_expect(guest.get_close_reason() == NetSession.CloseReason.SERVER_STOPPED
			and own.get_close_reason() == NetSession.CloseReason.SERVER_STOPPED, "its players learn of the stop")
	server.free()
	await _end()


func _check_server_table() -> void:
	_begin("the server's table of players")
	var network := LoopbackNetwork.new()
	network.latency_msec = 30.0
	var server := _server(network)
	var server_log := _record(server)
	server.slots_changed.connect(func() -> void: server_log.append("table:%d" % server.get_slots().size()))
	var client := _client(network, "10.0.0.2")
	await _wait_state([client], NetSession.State.CONNECTED, 60)
	network.outage("10.0.0.2", 700.0)
	await _ticks(70)
	client.leave()
	await _wait_until(func() -> bool: return server.get_slots().is_empty(), 30)
	await _ticks(2)
	print("server: %s" % [server_log])
	_expect(server_log == ["joined:1", "table:1", "lost:1", "table:1", "returned:1", "table:1", "left:1:LEFT",
			"table:0"], "the server tells that its table changed after each join, loss, return and leave")
	await _end()


func _check_pause() -> void:
	_begin("the pause belongs to the serving session")
	var network := LoopbackNetwork.new()
	var settings := _fast_settings()
	var pair := await _local_pair(network)
	var server := pair[0]
	var client := pair[1]
	var server_log := _record(server)
	var log := _record(client)
	await _ticks(30)
	var round_trips := [client.get_round_trip(), server.get_round_trip(1)]
	var menu := Node.new()
	var dialog := Node.new()
	_box.add_child(menu)
	_box.add_child(dialog)
	server.request_pause(menu, true)
	var during_tick := _tree.paused
	await _ticks(1)
	_expect(not during_tick and _tree.paused, "a request pauses the tree after the tick, never during one")
	var ticks := [server.get_tick(), client.get_tick()]
	# Twice the longest time after which a side gives the other up.
	await _ticks(ceili(2.0 * maxf(settings.lost_after, settings.client_lost_after) * Engine.physics_ticks_per_second))
	_expect(_tree.paused and [server.get_tick(), client.get_tick()] == ticks, "no session tick counts while paused")
	_expect(server_log.is_empty() and log.is_empty(), "a pause twice as long as the time to lose a player loses nobody")
	server.request_pause(dialog, true)
	server.request_pause(menu, false)
	await _ticks(2)
	var held := _tree.paused
	dialog.free()
	await _ticks(2)
	_expect(held and not _tree.paused, "the pause lasts while any source asks; a freed source takes its request back")
	_expect(client.get_round_trip() == round_trips[0] and server.get_round_trip(1) == round_trips[1],
			"the round trip after the pause is the one before it %s, not one of no time: %d, %d" % [round_trips,
			client.get_round_trip(), server.get_round_trip(1)])
	# Someone else pauses: the session leaves that pause as it is, its own requests too.
	_tree.paused = true
	server.request_pause(menu, true)
	await _ticks(2)
	server.request_pause(menu, false)
	await _ticks(2)
	var kept := _tree.paused
	_tree.paused = false
	_expect(kept, "a pause the session did not set stays when its requests end")
	_tree.call(&"expect_error", "does not serve")
	client.request_pause(menu, true)
	await _ticks(2)
	_expect((_tree.call(&"take_expected_errors") as Array).is_empty() and not _tree.paused,
			"a client cannot pause: the call warns and does nothing")
	server.request_pause(menu, true)
	await _ticks(2)
	var before_stop := _tree.paused
	server.stop()
	await _ticks(1)
	_expect(before_stop and not _tree.paused, "a server that stops lifts its pause")
	_expect(server_log == ["state:CLOSED", "closed:STOPPED"], "nothing else happened to the player")
	await _end()


func _check_pause_with_remote() -> void:
	_begin("no pause while players of other processes are in")
	var network := LoopbackNetwork.new()
	var remote_network := LoopbackNetwork.new()
	remote_network.latency_msec = 30.0
	var remote: Array[NetTransport] = [remote_network.create_transport(SERVER, PORT)]
	var pair := await _local_pair(network, remote)
	var server := pair[0]
	var menu := Node.new()
	_box.add_child(menu)
	server.request_pause(menu, true)
	await _ticks(2)
	var alone := _tree.paused
	# A connection that never says hello neither lifts the pause nor stays in the pool through it.
	var stranger := remote_network.create_transport("10.0.9.1").create_host(1, false)
	stranger.connect_to(SERVER, PORT)
	await _service([stranger], 10)
	var pending := (server.get(&"_pending") as Dictionary).size()
	await _service([stranger], ceili(_fast_settings().attempt_timeout * Engine.physics_ticks_per_second) + 5)
	_expect(pending == 1 and (server.get(&"_pending") as Dictionary).is_empty() and _tree.paused,
			"a stranger's connection without a hello is dropped in time during the pause, which it does not lift")
	stranger.destroy()
	var guest := _client(remote_network, "10.0.0.2", "Guest")
	await _wait_until(func() -> bool: return not _tree.paused, 30)
	_expect(alone and not _tree.paused, "the host alone pauses; a player of another process who joins lifts the pause")
	_expect(await _wait_state([guest], NetSession.State.CONNECTED, 60), "the guest joins")
	remote_network.outage("10.0.0.2", 1500.0)
	await _wait_until(func() -> bool: return server.find_slot(2).state == PlayerSlot.State.LOST, 90)
	await _ticks(2)
	_expect(server.find_slot(2).state == PlayerSlot.State.LOST and not _tree.paused,
			"the request waits while the guest is in, also while it is lost")
	await _wait_state([guest], NetSession.State.CONNECTED, 120)
	_tree.call(&"expect_error", "players of other processes")
	_tree.paused = true
	await _ticks(3)
	_expect((_tree.call(&"take_expected_errors") as Array).is_empty() and not _tree.paused,
			"a pause set by someone else while the guest is in is lifted, with a warning")
	guest.leave()
	await _wait_until(func() -> bool: return _tree.paused, 30)
	_expect(_tree.paused, "once the guest has left, the request counts again")
	server.request_pause(menu, false)
	await _ticks(2)
	_expect(not _tree.paused, "the request taken back lifts the pause")
	await _end()


func _check_stream_losses() -> void:
	print("\n== session: the losses each way from a stream's packet numbers")
	var stream := NetStream.new()
	_expect(stream.get_loss_in() == -1.0 and stream.get_loss_out() == -1.0, "nothing is known before the first packet")
	# Every fourth of the other side's packets is lost: of the last 32 up to the newest that came, 39, those from 8.
	for seq in range(1, 41):
		if seq % 4 != 0:
			stream.receive(seq)
	_expect(is_equal_approx(stream.get_loss_in(), 8.0 / 32.0),
			"8 of the last 32 packets that should have come did not: %.4f" % stream.get_loss_in())
	# Of this side's packets the other side has 40 and those of 9-39 but every fifth.
	for index in 40:
		stream.take_seq()
	var mask := 0
	for back in 31:
		if (39 - back) % 5 != 0:
			mask |= 1 << back
	stream.acknowledge(40, mask)
	var first := stream.get_loss_out()
	# A late packet, 35, acknowledged later under the same newest one.
	stream.acknowledge(40, 1 << 4)
	_expect(is_equal_approx(first, 6.0 / 32.0) and is_equal_approx(stream.get_loss_out(), 5.0 / 32.0),
			"6 of this side's last 32 packets are unacknowledged, then 5: %.4f, %.4f" % [first, stream.get_loss_out()])
	# Packets of an earlier connection do not count.
	var fresh := NetStream.new()
	fresh.floor_seq = 100
	fresh.receive(100)
	fresh.receive(102)
	_expect(is_equal_approx(fresh.get_loss_in(), 1.0 / 3.0), "only packets from the floor count: %.4f"
			% fresh.get_loss_in())
	# A client uses only the newest packets: 5 comes after 6, late and not acknowledged; 3 never comes; 10 twice.
	var client := NetStream.new()
	for seq: int in [1, 2, 4, 6, 5, 7, 8, 9, 10, 10]:
		client.receive(seq, false)
	_expect(is_equal_approx(client.get_loss_in(), 0.1) and is_equal_approx(client.get_late_in(), 0.1)
			and client.received_mask & (1 << 4) == 0 and fresh.get_late_in() == 0.0,
			"of 10 packets 3 is lost and 5 late, not acknowledged: %.4f, %.4f" % [client.get_loss_in(),
			client.get_late_in()])


func _check_debug_facts() -> void:
	_begin("debug facts: losses, traffic, network time and the protocol log")
	var idle := _session()
	_expect(idle.get_debug_facts() == {"state": "IDLE", "close_reason": "NONE"} and idle.get_debug_log().is_empty(),
			"a session that does not run has only its state")
	var network := LoopbackNetwork.new()
	network.set_seed(5)
	var server := _server(network)
	var client := _client(network, "10.0.0.2")
	await _wait_state([client], NetSession.State.CONNECTED, 60)
	await _ticks(Engine.physics_ticks_per_second * 2)
	var mine := client.get_debug_facts()
	var facts := server.get_debug_facts()
	var theirs: Dictionary = facts.slots[0] if not facts.slots.is_empty() else {}
	var rate := Engine.physics_ticks_per_second
	print("client: %s\nserver: %s" % [JSON.stringify(mine), JSON.stringify(facts)])
	_expect(mine.role == "client" and mine.state == "CONNECTED" and facts.role == "server" and theirs.get("id") == 1
			and theirs.name == "Wanderer" and theirs.state == "ACTIVE", "both name their roles; the server its player")
	_expect(mine.packets_out_s == rate and theirs.packets_out_s == rate and mine.packets_in_s == rate
			and theirs.packets_in_s == rate, "a packet a tick each way in the last second")
	_expect(absi(mine.packets_out - theirs.packets_in) <= 2 and absi(theirs.packets_out - mine.packets_in) <= 2
			and absi(mine.bytes_out - theirs.bytes_in) <= 2 * NetHost.MAX_PAYLOAD and mine.bytes_out > 0,
			"what one side sent the other got, but for the packets on the way")
	_expect(mine.loss_in_pct == 0.0 and mine.loss_out_pct == 0.0 and theirs.loss_in_pct == 0.0
			and theirs.loss_out_pct == 0.0 and theirs.budget_use_pct > 0.0, "nothing is lost; the budget is in use")
	_expect(mine.net_time_usec.mean > 0 and mine.net_time_usec.p99 >= mine.net_time_usec.mean
			and facts.net_time_usec.max >= facts.net_time_usec.p99, "the network time of the frames is kept")
	var json: Variant = JSON.parse_string(JSON.stringify(facts))
	var keys := facts.keys()
	keys.sort()
	_expect(json is Dictionary and json.keys() == keys and json.slots[0].keys().size() == theirs.size(),
			"the facts go into JSON as they are")
	# A tenth of the packets each way is lost: the losses seen, tick by tick, average a tenth.
	network.loss = 0.1
	await _ticks(rate)
	var sums := PackedFloat64Array([0.0, 0.0, 0.0, 0.0])
	var samples := rate * 20
	for tick in samples:
		await _tree.physics_frame
		mine = client.get_debug_facts()
		theirs = server.get_debug_facts().slots[0]
		for index in 4:
			sums[index] += [mine.loss_in_pct, mine.loss_out_pct, theirs.loss_in_pct, theirs.loss_out_pct][index]
	var means := Array(sums).map(func(total: float) -> float: return total / samples)
	print("losses seen, mean %%: client in %.1f out %.1f, server in %.1f out %.1f; lost %d of %d"
			% [means[0], means[1], means[2], means[3], network.lost_count, network.sent_count])
	_expect(means.all(func(mean: float) -> bool: return absf(mean - 10.0) < 3.0),
			"both sides see a tenth of the packets lost each way")
	network.loss = 0.0
	await _ticks(rate)
	# A short loss of the connection is in both logs.
	network.outage("10.0.0.2", 700.0)
	await _ticks(70)
	var server_log := server.get_debug_log()
	var client_log := client.get_debug_log()
	print("server log: %s\nclient log: %s" % [server_log, client_log])
	var has := func(lines: PackedStringArray, text: String) -> bool:
		return Array(lines).any(func(line: String) -> bool: return line.contains(text))
	_expect(has.call(server_log, "player 1 (Wanderer): slot_joined") and has.call(server_log, "slot_lost")
			and has.call(server_log, "slot_returned") and has.call(client_log, "welcome to slot 1")
			and has.call(client_log, "state LOST") and client_log[-1].ends_with("state CONNECTED"),
			"the logs hold the player joining, lost and back")
	for index in 200:
		server._note("line %d" % index)
	server_log = server.get_debug_log()
	_expect(server_log.size() == NetSession.DEBUG_LOG_LINES and server_log[0].ends_with("line 72")
			and server_log[-1].ends_with("line 199"), "the log keeps its last lines, oldest first")
	await _end()


# Writes [param file] back with its heartbeat 10 s old, as a crashed game leaves it.
func _write_stale(file: NetReturnFile) -> void:
	file.write()
	var config := ConfigFile.new()
	config.load(file.path)
	config.set_value(NetReturnFile.SECTION, "heartbeat", NetReturnFile.now() - 10.0)
	config.save(file.path)
