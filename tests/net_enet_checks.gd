extends "res://tests/check_suite.gd"
## Network sessions over real ENet on 127.0.0.1, in one process: joining, unique names, a full server, another
## version, leaving, stopping, a connection that never says hello, the world's stream to one client and to two, and a
## player's frames of input and commands. Losses, outages, a new address and two processes are checked by a stand
## outside these checks.

const Checks := preload("res://tests/net_world_checks.gd")
const Stream := preload("res://tests/net_stream_checks.gd")
const TestInput := preload("res://tests/net_test_input.gd")
const SERVER := "127.0.0.1"

var _box: Node
var _port := 0
# The kinds of the sessions a check makes; none for the checks of the session alone.
var _kinds: NetKinds
# What the server's handlers ran, in order: [command, argument, the last frame of input the object had taken (-1 for
# the slot)]; the commands it refused.
var _ran := []
var _refused := []


func _checks() -> Array[Callable]:
	return [_check_free_port, _check_join_and_leave, _check_refusals, _check_stop, _check_stranger, _check_stream,
			_check_two_clients, _check_input_and_commands, _check_dtls_session, _check_compression]


## A port another socket holds is found taken without an engine error, so that the checks choosing a port never count
## one; the port is free again once the socket closes.
func _check_free_port() -> void:
	print("\n== ENet: choosing a free port")
	var port := _free_port()
	var holder := PacketPeerUDP.new()
	_expect(holder.bind(port, SERVER) == OK, "a socket takes port %d" % port)
	var errors := _error_count()
	_expect(not _is_port_free(port) and _error_count() == errors, "the taken port is not free, and nothing errs")
	holder.close()
	_expect(_is_port_free(port), "free again once the socket closes")


func _begin(title: String, compression := ENetConnection.COMPRESS_RANGE_CODER) -> NetSession:
	print("\n== ENet: %s" % title)
	_box = Node.new()
	_box.name = &"NetEnetChecks"
	_tree.root.add_child(_box)
	_port = _free_port()
	var server := _session()
	var transport := ENetTransport.new(_port, SERVER)
	transport.compression = compression
	var transports: Array[NetTransport] = [transport]
	_expect(server.start_server(transports) == OK, "the server listens on port %d" % _port)
	return server


func _end() -> void:
	_box.free()
	_box = null
	await _ticks(2)


# A free port on SERVER: another program may hold one, and Windows keeps some for itself. Below Windows' range of
# ports for outgoing connections (from 49152), where it also keeps its reserved ones.
static func _free_port() -> int:
	var random := RandomNumberGenerator.new()
	random.randomize()
	var port := 0
	for attempt in 20:
		port = random.randi_range(40000, 48999)
		if _is_port_free(port):
			break
	return port


# Whether a UDP socket can take [param port] on SERVER: a plain socket that cannot reports no engine error, while an
# ENet host that cannot does, and the checks would count it.
static func _is_port_free(port: int) -> bool:
	var probe := PacketPeerUDP.new()
	var free := probe.bind(port, SERVER) == OK
	probe.close()
	return free


func _session(max_players := 8) -> NetSession:
	var settings := NetSessionSettings.new()
	settings.max_players = max_players
	settings.attempt_timeout = 1.0
	settings.return_file = ""
	var session := NetSession.new()
	session.settings = settings
	session.kinds = _kinds
	# Every session has the checks' commands: use (bound to the object's epoch) and say (of the slot).
	session.register_command(&"use", [TYPE_INT], _on_command.bind(&"use", session), true)
	session.register_command(&"say", [TYPE_STRING], _on_command.bind(&"say", session))
	session.command_refused.connect(func(_slot: PlayerSlot, command: StringName, arguments: Array,
			reason: NetSession.CommandRefusal) -> void: _refused.append([command, arguments, reason]))
	_box.add_child(session)
	return session


func _on_command(slot: PlayerSlot, object: Node, argument: Variant, command: StringName, server: NetSession) -> void:
	var queue: NetSlotView.InputQueue = slot.view.inputs.get(server.world.get_id(object)) if object != null else null
	_ran.append([command, argument, queue.last if queue != null else -1])


func _client(player_name := "Wanderer", game_hash := 0,
		compression := ENetConnection.COMPRESS_RANGE_CODER) -> NetSession:
	var client := _session()
	client.game_hash = game_hash
	var transport := ENetTransport.new()
	transport.compression = compression
	client.start_client(transport, SERVER, _port, player_name)
	return client


func _wait_state(sessions: Array, state: NetSession.State, max_ticks: int) -> bool:
	await _wait_until(func() -> bool:
		return sessions.all(func(session: NetSession) -> bool: return session.get_state() == state), max_ticks)
	return sessions.all(func(session: NetSession) -> bool: return session.get_state() == state)


func _check_join_and_leave() -> void:
	var server := _begin("join and leave")
	var left := []
	server.slot_left.connect(func(slot: PlayerSlot) -> void: left.append(slot.left_reason))
	var clients := [_client(), _client()]
	_expect(await _wait_state(clients, NetSession.State.CONNECTED, 120), "two clients join")
	_expect(clients[1].get_player_name() == "Wanderer 2" and server.get_slots().size() == 2,
			"each has its slot and a unique name")
	await _ticks(120)
	_expect(clients.all(func(client: NetSession) -> bool: return client.get_state() == NetSession.State.CONNECTED),
			"two seconds later both still play")
	clients[0].leave()
	await _wait_until(func() -> bool: return not left.is_empty(), 60)
	_expect(left == [PlayerSlot.LeftReason.LEFT] and server.get_slots().size() == 1,
			"the server drops the slot of the player who left at once")
	await _end()


func _check_refusals() -> void:
	var server := _begin("refusals")
	server.settings.max_players = 1
	server.stop()
	var transports: Array[NetTransport] = [ENetTransport.new(_port, SERVER)]
	server.start_server(transports)
	var first := _client()
	await _wait_state([first], NetSession.State.CONNECTED, 120)
	var full := _client()
	var other_version := _client("Wanderer", 99)
	await _wait_state([full, other_version], NetSession.State.CLOSED, 120)
	_expect(full.get_close_reason() == NetSession.CloseReason.FULL, "a full server refuses a new player")
	_expect(other_version.get_close_reason() == NetSession.CloseReason.VERSION,
			"a client of another version is refused, also by a full server")
	await _end()


func _check_stop() -> void:
	var server := _begin("stop")
	var clients := [_client(), _client()]
	await _wait_state(clients, NetSession.State.CONNECTED, 120)
	server.stop()
	_expect(await _wait_state(clients, NetSession.State.CLOSED, 30) and clients.all(func(client: NetSession) -> bool:
		return client.get_close_reason() == NetSession.CloseReason.SERVER_STOPPED),
			"every client learns at once that the server stopped")
	await _end()


func _check_stranger() -> void:
	var server := _begin("a connection that never says hello")
	server.settings.max_players = 1
	server.settings.peers_per_player = 2
	server.stop()
	var transports: Array[NetTransport] = [ENetTransport.new(_port, SERVER)]
	server.start_server(transports)
	var strangers: Array[NetHost] = []
	for index in 2:
		var host := ENetTransport.new().create_host(1, false)
		host.connect_to(SERVER, _port)
		strangers.append(host)
	# The strangers stay serviced all along, so that ENet itself does not drop them first.
	var connected := 0
	for tick in 10:
		connected += await _service(strangers)
	_expect(connected == 2, "two connections fill the server's pool")
	var probe := ENetTransport.new().create_host(1, false)
	probe.connect_to(SERVER, _port)
	var answered := 0
	for tick in 30:
		answered += await _service(strangers + [probe])
	_expect(answered == 0, "a third connection gets no answer: the pool is full")
	# The server drops connections without a hello after attempt_timeout, 1 s of session time. ENet asks again by real
	# time with growing pauses, which these checks outrun: the client starts once the pool is free.
	for tick in 40:
		await _service(strangers + [probe])
	var client := _client()
	var joined := false
	for tick in 120:
		await _service(strangers + [probe])
		if client.get_state() == NetSession.State.CONNECTED:
			joined = true
			break
	_expect(joined, "the server drops connections that say no hello, and its pool frees")
	for host in strangers + [probe]:
		host.destroy()
	await _end()


func _check_stream() -> void:
	_kinds = NetKinds.new().add(&"mover", Checks._pack(Checks._thing("Mover")),
			Stream._schema(NetSchema.Visibility.ALL))
	var server := _begin("the world's stream")
	var client := _client()
	await _wait_state([client], NetSession.State.CONNECTED, 120)
	var mover := server.world.spawn(&"mover", server.world.global_space,
			Transform3D(Basis(), Vector3(1.0, 0.0, 0.0))) as Node3D
	var id := server.world.get_id(mover)
	await _wait_until(func() -> bool: return client.world.find(id) != null, 120)
	var copy := client.world.find(id) as Node3D
	_expect(copy != null and copy.position.is_equal_approx(Vector3(1.0, 0.0, 0.0)),
			"a spawned object reaches the client in its place")
	mover.position = Vector3(4.0, 0.0, 0.0)
	mover.set(&"count", 7)
	await _wait_until(func() -> bool:
		return is_instance_valid(copy) and copy.position.is_equal_approx(Vector3(4.0, 0.0, 0.0)) \
				and copy.get(&"count") == 7, 120)
	_expect(is_instance_valid(copy) and copy.position.is_equal_approx(Vector3(4.0, 0.0, 0.0))
			and copy.get(&"count") == 7, "its changes follow it")
	server.world.despawn(mover)
	await _wait_until(func() -> bool: return client.world.find(id) == null, 120)
	await _ticks(2)
	_expect(client.world.find(id) == null and not is_instance_valid(copy), "its despawn takes the copy away")
	_kinds = null
	await _end()


func _check_two_clients() -> void:
	_kinds = NetKinds.new().add(&"hero", Checks._pack(Checks._thing("Hero")),
			Stream._schema(NetSchema.Visibility.SPACE)) \
			.add(&"keeper", Checks._pack(Checks._thing("Keeper")), Stream._split_schema(NetSchema.Visibility.ALL))
	var server := _begin("the world's stream to two clients in one level")
	var world := server.world
	var clients := [_client(), _client()]
	# The clients' game: an announced level is made and described, a complete one put into the tree.
	var levels: Array[Node] = []
	for client: NetSession in clients:
		client.world.space_announced.connect(func(space: NetSpace) -> void:
			levels.append(Checks._scene_level(space.key))
			client.world.describe_space(space, levels.back()))
		client.world.space_synced.connect(func(space: NetSpace) -> void: _box.add_child(space.root))
	await _wait_state(clients, NetSession.State.CONNECTED, 120)
	var errors := _error_count()
	var level := Checks._scene_level("Field")
	var field := world.add_space(level, "Field")
	_box.add_child(level)
	await _ticks(1)
	var shown: Array[Node3D] = []
	for client: NetSession in clients:
		shown.append(world.spawn(&"hero", field, Transform3D.IDENTITY, {}, client.get_slot_id()))
		world.set_controlled(shown.back())
	var cart := world.spawn(&"hero", field, Transform3D(Basis(), Vector3(5.0, 0.0, 0.0))) as Node3D
	var crate := world.spawn(&"hero", field, Transform3D(Basis(), Vector3(5.0, 1.0, 0.0))) as Node3D
	_expect(world.set_carrier(crate, cart) == OK, "an object is put on another one")
	var keeper := world.spawn(&"keeper", world.global_space, Transform3D.IDENTITY, {}, clients[0].get_slot_id())
	var movers: Array[Node3D] = []
	for index in 40:
		movers.append(world.spawn(&"keeper", world.global_space, Transform3D(Basis(), Vector3(0.0, 0.0, index))))
	# Everything moves for two seconds; the carrier takes its passenger along, as a game's lift would.
	for tick in 120:
		await _ticks(1)
		for node: Node3D in movers + [cart, crate]:
			node.position.x += 0.05
	keeper.set(&"on", true)
	keeper.set(&"count", 7)
	shown.append_array(movers)
	shown.append(cart)
	var agrees := func(client: NetSession) -> bool:
		for node in shown:
			var copy := client.world.find(world.get_id(node)) as Node3D
			if copy == null or not copy.position.is_equal_approx(node.position):
				return false
		var crate_copy := client.world.find(world.get_id(crate)) as Node3D
		var cart_copy := client.world.find(world.get_id(cart)) as Node3D
		var keeper_copy := client.world.find(world.get_id(keeper))
		var owner: bool = client == clients[0]
		return crate_copy != null and cart_copy != null and client.world.get_carrier(crate_copy) == cart_copy \
				and (crate_copy.position - cart_copy.position).is_equal_approx(Vector3(0.0, 1.0, 0.0)) \
				and keeper_copy != null and keeper_copy.get(&"count") == (7 if owner else 0) \
				and keeper_copy.get(&"on") == (not owner)
	await _wait_until(func() -> bool: return clients.all(agrees), 180)
	_expect(clients.all(agrees), "each client has every object in its place, the passenger on its carrier, and the"
			+ " values its player gets: the owner's to the owner, the others' to the other")
	var problems := []
	for session: NetSession in clients + [server]:
		problems.append_array(session.world.check_records())
	_expect(problems.is_empty() and _error_count() == errors, "the records agree and nothing warned %s" % [problems])
	_kinds = null
	await _end()
	for root in levels:
		if is_instance_valid(root):
			root.free()


func _check_input_and_commands() -> void:
	var schema := Stream._schema(NetSchema.Visibility.ALL)
	var input := TestInput.new()
	schema.input = input
	_kinds = NetKinds.new().add(&"hero", Checks._pack(Checks._thing("Hero")), schema)
	var server := _begin("a player's frames of input and commands")
	var client := _client()
	await _wait_state([client], NetSession.State.CONNECTED, 120)
	var errors := _error_count()
	_ran.clear()
	_refused.clear()
	var hero := server.world.spawn(&"hero", server.world.global_space, Transform3D.IDENTITY, {}, client.get_slot_id())
	server.world.set_controlled(hero)
	var id := server.world.get_id(hero)
	var slot := server.find_slot(client.get_slot_id())
	await _wait_until(func() -> bool: return slot.view.inputs.has(id) and slot.view.inputs[id].last > 0, 120)
	var queue: NetSlotView.InputQueue = slot.view.inputs.get(id)
	_expect(queue != null and client.world.find(id) != null, "the server takes the frames of the hero's player")
	if queue == null or client.world.find(id) == null:
		_kinds = null
		await _end()
		return
	var applied := input.applied
	var last := queue.last
	# Two seconds of play: a command of the slot and one of the hero every 12 ticks, each hero's command with the last
	# frame its game had made when it gave it.
	var sent := []
	for tick in 120:
		if tick % 12 == 0:
			sent.append([&"say", "line %d" % tick, -1, client.send_command(&"say", ["line %d" % tick])])
		elif tick % 12 == 6:
			var made: int = client.world._client_stream._frame
			sent.append([&"use", tick, made, client.send_command(&"use", [tick], client.world.find(id))])
		await _ticks(1)
	var taken := queue.last - last
	_expect(taken >= 110 and input.applied - applied == taken and queue.numbers.size() <= 4,
			"the hero takes a frame a tick, none lost: %d taken, %d applied, %d waiting"
			% [taken, input.applied - applied, queue.numbers.size()])
	await _wait_until(func() -> bool: return _ran.size() >= sent.size(), 120)
	var in_order := _ran.size() == sent.size() and sent.all(func(entry: Array) -> bool: return entry[3] > 0)
	for index in mini(_ran.size(), sent.size()):
		var ran: Array = _ran[index]
		in_order = in_order and ran[0] == sent[index][0] and ran[1] == sent[index][1] and ran[2] >= sent[index][2]
	_expect(in_order and _refused.is_empty(), "each command runs once, in the player's order, a hero's one after the"
			+ " frame it follows: %d sent, %d ran, refused %s" % [sent.size(), _ran.size(), _refused])
	var problems := []
	for session: NetSession in [client, server]:
		problems.append_array(session.world.check_records())
	_expect(problems.is_empty() and _error_count() == errors, "the records agree and nothing warned %s" % [problems])
	_kinds = null
	await _end()


func _check_dtls_session() -> void:
	print("\n== ENet: DTLS encryption, validation, max payload, mismatch and return")
	_box = Node.new()
	_box.name = &"NetEnetChecks"
	_tree.root.add_child(_box)
	var crypto := Crypto.new()
	var key := crypto.generate_rsa(2048)
	var cert := crypto.generate_self_signed_certificate(key, "CN=iso-orbit-test,O=Iso and Orbit,C=US",
			"20240101000000", "20400101000000")
	_expect(key != null and cert != null, "test RSA key and self-signed certificate are generated")
	if key == null or cert == null:
		await _end()
		return
	var server_tls := TLSOptions.server(key, cert)
	var verified_client_tls := TLSOptions.client(cert, "iso-orbit-test")
	var unsafe_client_tls := TLSOptions.client_unsafe()

	# ENetTransport refuses TLS options of the other role (client options for a server, server options for a client)
	# before it opens a socket.
	var bad_server := ENetTransport.new(_free_port(), SERVER)
	bad_server.tls_options = unsafe_client_tls
	_expect(bad_server.create_host(2, true) == null and not bad_server.get_error().is_empty(),
			"server transport rejects client TLSOptions with a clear error")
	var bad_client := ENetTransport.new()
	bad_client.tls_options = server_tls
	_expect(bad_client.create_host(1, false) == null and not bad_client.get_error().is_empty(),
			"client transport rejects server TLSOptions with a clear error")

	# A real DTLS server, a client that verifies its certificate, a client that does not, and commands between them.
	_port = _free_port()
	var server := _session()
	server.settings.busy_slot_window = 0.2
	var server_transport := ENetTransport.new(_port, SERVER)
	server_transport.tls_options = server_tls
	_expect(server_transport.describe().contains("(DTLS)"), "DTLS transport marks itself in describe()")
	_expect(server.start_server([server_transport] as Array[NetTransport]) == OK,
			"DTLS server listens on port %d" % _port)

	var return_path := fixture_path("net-enet-dtls-return.cfg")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(return_path))
	var verified := _session()
	verified.settings.return_file = return_path
	var verified_transport := ENetTransport.new()
	verified_transport.tls_options = verified_client_tls
	verified_transport.tls_hostname = "iso-orbit-test"
	verified.start_client(verified_transport, SERVER, _port, "Verified")

	var unsafe_client := _session()
	var unsafe_transport := ENetTransport.new()
	unsafe_transport.tls_options = unsafe_client_tls
	unsafe_client.start_client(unsafe_transport, SERVER, _port, "Unsafe")

	_expect(await _wait_state([verified, unsafe_client], NetSession.State.CONNECTED, 180),
			"both a certificate-verified client and an unsafe client connect over DTLS")
	_ran.clear()
	verified.send_command(&"say", ["encrypted-hello"])
	unsafe_client.send_command(&"say", ["encrypted-second"])
	await _wait_until(func() -> bool: return _ran.size() >= 2, 120)
	_expect(_ran.size() == 2, "commands travel cleanly over DTLS (%d ran)" % _ran.size())

	# Mismatch: a plaintext client cannot join a DTLS server.
	var plain := _session()
	plain.settings.connect_timeout = 0.3
	plain.settings.attempt_timeout = 1.0
	_tree.call(&"expect_error", "TLS handshake error")
	plain.start_client(ENetTransport.new(), SERVER, _port, "Plain")
	_expect(await _wait_state([plain], NetSession.State.CLOSED, 60)
			and plain.get_close_reason() == NetSession.CloseReason.CONNECT_FAILED
			and (_tree.call(&"take_expected_errors") as Array).is_empty(),
			"a plaintext client is rejected by timeout against a DTLS server")

	# A return after a crash over DTLS: the verifying client drops out without leaving and comes back by the return
	# file.
	var saved_slot := verified.get_slot_id()
	var saved := NetReturnFile.read(return_path)
	_expect(saved != null and saved.is_held() and not saved.can_return(),
			"connected DTLS client holds its return file")
	if saved != null:
		var verified_host: NetHost = verified.get(&"_link")
		if verified_host != null:
			verified_host.destroy()
		_box.remove_child(verified)
		verified.free()
		saved.write()
		var stale := ConfigFile.new()
		stale.load(saved.path)
		stale.set_value(NetReturnFile.SECTION, "heartbeat", NetReturnFile.now() - 10.0)
		stale.save(saved.path)
		await _ticks(20)
		var return_file := NetReturnFile.read(return_path)
		_expect(return_file != null and return_file.can_return(), "return file is written for a DTLS client")
		if return_file != null:
			var returned := _session()
			returned.settings.return_file = return_path
			var return_transport := ENetTransport.new()
			return_transport.tls_options = verified_client_tls
			return_transport.tls_hostname = "iso-orbit-test"
			_expect(returned.start_return(return_transport, return_file) == OK, "start_return accepts a DTLS transport")
			_expect(await _wait_state([returned], NetSession.State.CONNECTED, 180)
					and returned.get_slot_id() == saved_slot,
					"a crashed client returns to the same slot over DTLS")
			returned.leave()
	unsafe_client.leave()
	await _ticks(5)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(return_path))

	# The largest payload (NetHost.MAX_PAYLOAD, 1200 bytes) between two bare ENetHost peers over DTLS.
	var payload_port := _free_port()
	var raw_srv_t := ENetTransport.new(payload_port, SERVER)
	raw_srv_t.tls_options = server_tls
	var raw_cli_t := ENetTransport.new()
	raw_cli_t.tls_options = unsafe_client_tls
	var raw_srv := raw_srv_t.create_host(2, true)
	var raw_cli := raw_cli_t.create_host(1, false)
	var raw_peer := raw_cli.connect_to(SERVER, payload_port) if raw_cli != null else -1
	var srv_peer := -1
	var cli_connected := false
	var event := NetHostEvent.new()
	for _i in 120:
		await _tree.physics_frame
		while raw_srv != null and raw_srv.service(event):
			if event.type == NetHostEvent.Type.CONNECT:
				srv_peer = event.peer
		while raw_cli != null and raw_cli.service(event):
			if event.type == NetHostEvent.Type.CONNECT:
				cli_connected = true
		if srv_peer >= 0 and cli_connected:
			break
	var big := PackedByteArray()
	big.resize(NetHost.MAX_PAYLOAD)
	for i in big.size():
		big[i] = (i * 37 + 13) & 0xff
	var received := PackedByteArray()
	if srv_peer >= 0 and cli_connected:
		raw_cli.send(raw_peer, big)
		raw_cli.flush()
		for _i in 60:
			await _tree.physics_frame
			while raw_srv.service(event):
				if event.type == NetHostEvent.Type.RECEIVE:
					received = event.data
			if not received.is_empty():
				break
	_expect(received == big, "a full %d-byte packet arrives intact over DTLS" % NetHost.MAX_PAYLOAD)
	if raw_cli != null:
		raw_cli.destroy()
	if raw_srv != null:
		raw_srv.destroy()
	await _end()


# Services raw hosts for one tick. Returns how many connected.
func _service(hosts: Array) -> int:
	await _tree.physics_frame
	var connected := 0
	var event := NetHostEvent.new()
	for host: NetHost in hosts:
		while host.service(event):
			if event.type == NetHostEvent.Type.CONNECT:
				connected += 1
	return connected


# ENet compresses with the range coder by default, on the server and on its players: the stream of moving objects takes
# fewer bytes on the wire than it holds. With the coder off on both sides it takes more (ENet's own headers).
func _check_compression() -> void:
	_kinds = NetKinds.new().add(&"mover", Checks._pack(Checks._thing("Mover")),
			Stream._schema(NetSchema.Visibility.ALL))
	var ratios := {}
	for mode: ENetConnection.CompressionMode in [ENetConnection.COMPRESS_RANGE_CODER, ENetConnection.COMPRESS_NONE]:
		var server := _begin("compression %d: bytes on the wire against the stream's" % mode, mode)
		var client := _client("Wanderer", 0, mode)
		var joined := await _wait_state([client], NetSession.State.CONNECTED, 120)
		var movers: Array[Node3D] = []
		for index in 20:
			movers.append(server.world.spawn(&"mover", server.world.global_space,
					Transform3D(Basis(), Vector3(index, 0.0, 0.0))) as Node3D)
		await _ticks(30)
		var connection: ENetConnection = server._hosts[0].get(&"_connection")
		connection.pop_statistic(ENetConnection.HOST_TOTAL_SENT_DATA)
		var before: int = server.get_debug_facts().slots[0].bytes_out
		for tick in 120:
			for mover in movers:
				mover.position.z += 0.05
			await _ticks(1)
		var wire := connection.pop_statistic(ENetConnection.HOST_TOTAL_SENT_DATA)
		var payload: int = server.get_debug_facts().slots[0].bytes_out - before
		ratios[mode] = wire / maxf(payload, 1.0)
		_expect(joined and payload > 0, "a player with the same compression joins and gets the stream")
		await _end()
	print("bytes on the wire for each byte of the stream: %s" % ratios)
	_expect(ENetTransport.new().compression == ENetConnection.COMPRESS_RANGE_CODER
			and ratios[ENetConnection.COMPRESS_RANGE_CODER] < 0.9 * ratios[ENetConnection.COMPRESS_NONE]
			and ratios[ENetConnection.COMPRESS_NONE] >= 1.0, "the range coder is on by default and takes bytes off")
	_kinds = null
