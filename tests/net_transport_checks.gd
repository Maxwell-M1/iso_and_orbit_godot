extends "res://tests/check_suite.gd"
## The network transport on a [LoopbackNetwork]: delivery, every fault with a fixed seed, the handshake, a full pool of
## peers, disconnect codes, silent resets and destroyed hosts, connections bound to their address. The same contract
## holds for ENet; its own checks are in net_enet_checks.gd.

const SERVER := "10.0.0.1"
const PORT := 7000


func _checks() -> Array[Callable]:
	return [_check_delivery, _check_latency, _check_loss, _check_jitter, _check_duplicates, _check_bursts,
			_check_outages, _check_connect_with_loss, _check_handshake, _check_full_pool, _check_disconnects,
			_check_unflushed, _check_silent_ends, _check_address_binding, _check_limits]


## A server host on [param network] and a client connected to it. Returns {server, client, server_peer, client_peer}
## or an empty dictionary.
func _pair(network: LoopbackNetwork, client_address := "10.0.0.2", max_peers := 4) -> Dictionary:
	var server := network.create_transport(SERVER, PORT).create_host(max_peers, true)
	var client := network.create_transport(client_address).create_host(1, false)
	var client_peer := client.connect_to(SERVER, PORT)
	var events := await _run([server, client], 30, func(found: Dictionary) -> bool:
		return _first(found[server], NetHostEvent.Type.CONNECT) != null \
				and _first(found[client], NetHostEvent.Type.CONNECT) != null)
	var accepted: Variant = _first(events[server], NetHostEvent.Type.CONNECT)
	if accepted == null:
		return {}
	return {server = server, client = client, server_peer = accepted.peer, client_peer = client_peer}


## Services [param hosts] every tick for up to [param max_ticks], until [param until] (given the events so far) is
## true. Returns the events by host: arrays of {type, peer, code, data, tick}.
func _run(hosts: Array, max_ticks: int, until := Callable()) -> Dictionary:
	var found := {}
	for host: NetHost in hosts:
		found[host] = []
	var event := NetHostEvent.new()
	for tick in max_ticks:
		await _tree.physics_frame
		for host: NetHost in hosts:
			while host.service(event):
				found[host].append({type = event.type, peer = event.peer, code = event.code, data = event.data,
						tick = tick})
		if until.is_valid() and until.call(found):
			break
	return found


func _first(events: Array, type: NetHostEvent.Type) -> Variant:
	for event: Dictionary in events:
		if event.type == type:
			return event
	return null


func _count(events: Array, type: NetHostEvent.Type) -> int:
	return events.filter(func(event: Dictionary) -> bool: return event.type == type).size()


func _numbers(events: Array) -> Array[int]:
	var numbers: Array[int] = []
	for event: Dictionary in events:
		if event.type == NetHostEvent.Type.RECEIVE:
			numbers.append(event.data.decode_u32(0))
	return numbers


func _packet(number: int) -> PackedByteArray:
	var data := PackedByteArray()
	data.resize(4)
	data.encode_u32(0, number)
	return data


## Sends [param count] numbered packets from [param host] to [param peer], [param per_tick] in each tick, servicing
## [param hosts]. Returns the events by host.
func _stream(hosts: Array, host: NetHost, peer: int, count: int, per_tick := 1, extra_ticks := 30) -> Dictionary:
	var found := {}
	for each: NetHost in hosts:
		found[each] = []
	var event := NetHostEvent.new()
	var sent := 0
	var tick := 0
	var ticks := ceili(float(count) / per_tick) + extra_ticks
	while sent < count or tick < ticks:
		for index in per_tick:
			if sent < count:
				host.send(peer, _packet(sent))
				sent += 1
		await _tree.physics_frame
		for each: NetHost in hosts:
			while each.service(event):
				found[each].append({type = event.type, peer = event.peer, code = event.code, data = event.data,
						tick = tick})
		tick += 1
	return found


func _check_delivery() -> void:
	print("\n== loopback: delivery")
	var network := LoopbackNetwork.new()
	var pair := await _pair(network)
	_expect(not pair.is_empty(), "a client connects, and both hosts get CONNECT")
	if pair.is_empty():
		return
	var server: NetHost = pair.server
	var client: NetHost = pair.client
	_expect(server.get_peer_count() == 1 and client.get_peer_count() == 1, "each host has one peer")
	var payload := "hello".to_utf8_buffer()
	_expect(client.send(pair.client_peer, payload) == OK, "the client sends")
	_expect(server.send(pair.server_peer, "welcome".to_utf8_buffer()) == OK, "the server sends")
	var events := await _run([server, client], 5)
	var at_server: Variant = _first(events[server], NetHostEvent.Type.RECEIVE)
	var at_client: Variant = _first(events[client], NetHostEvent.Type.RECEIVE)
	_expect(at_server != null and at_server.data == payload and at_server.peer == pair.server_peer,
			"the server gets the client's packet from its peer")
	_expect(at_client != null and at_client.data.get_string_from_utf8() == "welcome",
			"the client gets the server's packet")
	server.destroy()
	client.destroy()
	_expect(not server.is_open() and server.get_peer_count() == 0, "a destroyed host is closed and has no peers")


func _check_latency() -> void:
	print("\n== loopback: latency")
	var network := LoopbackNetwork.new()
	var pair := await _pair(network)
	if pair.is_empty():
		_expect(false, "a client connects")
		return
	network.latency_msec = 100.0
	var ticks := ceili(100.0 * Engine.physics_ticks_per_second / 1000.0)
	pair.client.send(pair.client_peer, _packet(1))
	var events := await _run([pair.server, pair.client], ticks + 5, func(found: Dictionary) -> bool:
		return _first(found[pair.server], NetHostEvent.Type.RECEIVE) != null)
	# The client sends in the first tick of the run, after the server is serviced: the travel is the tick it came.
	var arrived: Variant = _first(events[pair.server], NetHostEvent.Type.RECEIVE)
	print("latency %d ms: arrived after %s ticks (expected %d)" % [network.latency_msec,
			arrived.tick if arrived != null else "never", ticks])
	_expect(arrived != null and arrived.tick == ticks, "a packet travels for the latency, counted in physics ticks")
	pair.server.destroy()
	pair.client.destroy()


## Loss by seed: [param seed] gives the same packets every run.
func _lossy_run(seed: int, loss: float) -> Array[int]:
	var network := LoopbackNetwork.new()
	network.set_seed(seed)
	var pair := await _pair(network)
	if pair.is_empty():
		return []
	network.loss = loss
	var events := await _stream([pair.server, pair.client], pair.client, pair.client_peer, 600, 4)
	pair.server.destroy()
	pair.client.destroy()
	return _numbers(events[pair.server])


func _check_loss() -> void:
	print("\n== loopback: loss")
	var first := await _lossy_run(11, 0.3)
	var second := await _lossy_run(11, 0.3)
	var other := await _lossy_run(12, 0.3)
	print("loss 0.3: %d of 600 came; again with the same seed %d; another seed %d" % [first.size(), second.size(),
			other.size()])
	_expect(first.size() > 600 * 0.6 and first.size() < 600 * 0.8, "about 30% of the packets are lost")
	_expect(first == second, "the same seed loses the same packets")
	_expect(first != other, "another seed loses other packets")


func _check_jitter() -> void:
	print("\n== loopback: jitter")
	var network := LoopbackNetwork.new()
	network.set_seed(3)
	var pair := await _pair(network)
	if pair.is_empty():
		_expect(false, "a client connects")
		return
	network.latency_msec = 50.0
	network.jitter_msec = 100.0
	var events := await _stream([pair.server, pair.client], pair.client, pair.client_peer, 200, 2)
	var numbers := _numbers(events[pair.server])
	var sorted := numbers.duplicate()
	sorted.sort()
	var out_of_order := 0
	for index in range(1, numbers.size()):
		if numbers[index] < numbers[index - 1]:
			out_of_order += 1
	print("jitter 100 ms: %d of 200 came, %d came after a newer one" % [numbers.size(), out_of_order])
	_expect(Array(sorted) == range(200), "with jitter alone every packet comes once")
	_expect(out_of_order > 10, "jitter changes the order of packets")
	pair.server.destroy()
	pair.client.destroy()


func _check_duplicates() -> void:
	print("\n== loopback: duplicates")
	var network := LoopbackNetwork.new()
	network.set_seed(5)
	var pair := await _pair(network)
	if pair.is_empty():
		_expect(false, "a client connects")
		return
	network.duplicate = 0.25
	var events := await _stream([pair.server, pair.client], pair.client, pair.client_peer, 400, 4)
	var numbers := _numbers(events[pair.server])
	var unique := {}
	for number in numbers:
		unique[number] = true
	print("duplicate 0.25: %d packets came for 400 sent, %d different, %d doubled by the network" % [numbers.size(),
			unique.size(), network.doubled_count])
	_expect(unique.size() == 400 and numbers.size() == 400 + network.doubled_count and network.doubled_count > 60,
			"about a quarter of the packets come twice, none is lost")
	pair.server.destroy()
	pair.client.destroy()


func _check_bursts() -> void:
	print("\n== loopback: bursts of loss")
	var network := LoopbackNetwork.new()
	network.set_seed(9)
	var pair := await _pair(network)
	if pair.is_empty():
		_expect(false, "a client connects")
		return
	network.burst_chance = 0.02
	network.burst_msec = 250.0
	var events := await _stream([pair.server, pair.client], pair.client, pair.client_peer, 600)
	var came := {}
	for number in _numbers(events[pair.server]):
		came[number] = true
	var longest := 0
	var run := 0
	for number in 600:
		run = 0 if came.has(number) else run + 1
		longest = maxi(longest, run)
	var burst_ticks := ceili(250.0 * Engine.physics_ticks_per_second / 1000.0)
	print("bursts: %d of 600 came, the longest gap %d packets (a burst is %d ticks)" % [came.size(), longest,
			burst_ticks])
	_expect(longest >= burst_ticks, "a burst loses every packet on its way for its whole length")
	_expect(came.size() < 600 and came.size() > 300, "bursts lose a part of the packets, not all")
	pair.server.destroy()
	pair.client.destroy()


func _check_outages() -> void:
	print("\n== loopback: outages")
	var network := LoopbackNetwork.new()
	var pair := await _pair(network, "10.0.0.2")
	if pair.is_empty():
		_expect(false, "a client connects")
		return
	var server: NetHost = pair.server
	var client: NetHost = pair.client
	var cases := [
		[LoopbackNetwork.Direction.IN, false, true],
		[LoopbackNetwork.Direction.OUT, true, false],
		[LoopbackNetwork.Direction.BOTH, false, false],
	]
	for case: Array in cases:
		network.outage("10.0.0.2", INF, case[0])
		server.send(pair.server_peer, _packet(1))
		client.send(pair.client_peer, _packet(2))
		var events := await _run([server, client], 5)
		var to_client := _count(events[client], NetHostEvent.Type.RECEIVE) == 1
		var to_server := _count(events[server], NetHostEvent.Type.RECEIVE) == 1
		var name: String = LoopbackNetwork.Direction.keys()[case[0]]
		_expect(to_client == case[1] and to_server == case[2],
				"an outage %s of the client: to the client %s, to the server %s" % [name, to_client, to_server])
		network.restore("10.0.0.2")
	network.outage("10.0.0.2", 100.0)
	server.send(pair.server_peer, _packet(3))
	var during := await _run([server, client], 12)
	server.send(pair.server_peer, _packet(4))
	var after := await _run([server, client], 3)
	_expect(_numbers(during[client]).is_empty() and _numbers(after[client]) == [4],
			"a timed outage ends by itself")
	server.destroy()
	client.destroy()


func _check_connect_with_loss() -> void:
	print("\n== loopback: connecting through loss")
	var network := LoopbackNetwork.new()
	network.set_seed(21)
	network.loss = 0.5
	network.latency_msec = 40.0
	var connected := 0
	var longest := 0
	for attempt in 10:
		var server := network.create_transport(SERVER, PORT).create_host(4, true)
		var client := network.create_transport("10.0.1.%d" % attempt).create_host(1, false)
		client.connect_to(SERVER, PORT)
		var events := await _run([server, client], 600, func(found: Dictionary) -> bool:
			return _first(found[client], NetHostEvent.Type.CONNECT) != null)
		var done: Variant = _first(events[client], NetHostEvent.Type.CONNECT)
		if done != null:
			connected += 1
			longest = maxi(longest, done.tick)
		server.destroy()
		client.destroy()
	print("loss 0.5: %d of 10 clients connected, the slowest in %d ticks" % [connected, longest])
	_expect(connected == 10, "a client asks again until the server's answer comes")


## As in ENet's handshake: the server's side opens when the client confirms the answer, or with its first packet; the
## server answers again until then, and forgets a connection that is never confirmed.
func _check_handshake() -> void:
	print("\n== loopback: the handshake")
	var network := LoopbackNetwork.new()
	network.latency_msec = 50.0
	var server := network.create_transport(SERVER, PORT).create_host(1, true)
	var client := network.create_transport("10.0.0.2").create_host(1, false)
	network.outage("10.0.0.2", 600.0, LoopbackNetwork.Direction.IN)
	client.connect_to(SERVER, PORT)
	var early := await _run([server, client], 30)
	_expect(early[server].is_empty() and early[client].is_empty() and server.get_peer_count() == 0,
			"while the answer does not reach the client, the server tells of no connection")
	var events := await _run([server, client], 60, func(found: Dictionary) -> bool:
		return _first(found[server], NetHostEvent.Type.CONNECT) != null)
	var at_server: Variant = _first(events[server], NetHostEvent.Type.CONNECT)
	var at_client: Variant = _first(events[client], NetHostEvent.Type.CONNECT)
	_expect(at_server != null and at_client != null and at_client.tick < at_server.tick
			and server.get_peer_count() == 1,
			"the client gets the answer first, and its confirmation opens the server's side")
	server.destroy()
	client.destroy()
	# The confirmation is lost: the client's first packet opens the server's side, or the server answers again.
	for with_packet: bool in [true, false]:
		server = network.create_transport(SERVER, PORT).create_host(1, true)
		client = network.create_transport("10.0.0.2").create_host(1, false)
		var peer := client.connect_to(SERVER, PORT)
		client.flush()
		network.outage("10.0.0.2", 150.0, LoopbackNetwork.Direction.OUT)
		events = await _run([server, client], 12)
		var connected := _first(events[client], NetHostEvent.Type.CONNECT) != null
		var unopened: bool = events[server].is_empty()
		if with_packet:
			client.send(peer, _packet(5))
		var later := await _run([server, client], 30, func(found: Dictionary) -> bool:
			return _first(found[server], NetHostEvent.Type.CONNECT) != null)
		var types: Array = later[server].map(func(event: Dictionary) -> int: return event.type)
		if with_packet:
			_expect(connected and unopened and types == [NetHostEvent.Type.CONNECT, NetHostEvent.Type.RECEIVE]
					and later[server][0].tick == later[server][1].tick,
					"a lost confirmation: the client's first packet opens the server's side and comes")
		else:
			_expect(connected and unopened and types == [NetHostEvent.Type.CONNECT] and later[server][0].tick >= 3,
					"a lost confirmation: the server answers again, and the client confirms again")
		server.destroy()
		client.destroy()
	# A client that never gets the answer holds the server's only peer until the server forgets its connection.
	server = network.create_transport(SERVER, PORT).create_host(1, true)
	var silent := network.create_transport("10.0.0.3").create_host(1, false)
	network.outage("10.0.0.3", INF, LoopbackNetwork.Direction.IN)
	silent.connect_to(SERVER, PORT)
	await _run([server, silent], 5)
	silent.destroy()
	var other := network.create_transport("10.0.0.4").create_host(1, false)
	other.connect_to(SERVER, PORT)
	var limit := ceili(LoopbackNetwork.HALF_OPEN_MSEC / 1000.0 * Engine.physics_ticks_per_second) + 60
	events = await _run([server, other], limit, func(found: Dictionary) -> bool:
		return _first(found[other], NetHostEvent.Type.CONNECT) != null \
				and _first(found[server], NetHostEvent.Type.CONNECT) != null)
	var done: Variant = _first(events[other], NetHostEvent.Type.CONNECT)
	var accepted: Array = events[server].filter(func(event: Dictionary) -> bool:
		return event.type == NetHostEvent.Type.CONNECT)
	print("the unconfirmed connection was forgotten; the next client got the peer after %d ticks"
			% (done.tick if done != null else -1))
	_expect(done != null and done.tick > limit - 120 and accepted.size() == 1,
			"a connection never confirmed is forgotten after HALF_OPEN_MSEC, telling nobody, and the pool frees")
	server.destroy()
	other.destroy()


func _check_full_pool() -> void:
	print("\n== loopback: a full pool of peers")
	var network := LoopbackNetwork.new()
	var pair := await _pair(network, "10.0.0.2", 1)
	if pair.is_empty():
		_expect(false, "a client connects")
		return
	var server: NetHost = pair.server
	var second := network.create_transport("10.0.0.3").create_host(1, false)
	second.connect_to(SERVER, PORT)
	var events := await _run([server, second], 30)
	_expect(events[server].is_empty() and events[second].is_empty() and server.get_peer_count() == 1,
			"a connection that finds the pool full is ignored without an answer")
	server.reset_peer(pair.server_peer)
	events = await _run([server, second], 30, func(found: Dictionary) -> bool:
		return _first(found[second], NetHostEvent.Type.CONNECT) != null \
				and _first(found[server], NetHostEvent.Type.CONNECT) != null)
	var accepted: Variant = _first(events[server], NetHostEvent.Type.CONNECT)
	_expect(_first(events[second], NetHostEvent.Type.CONNECT) != null and accepted != null,
			"when a peer is free, the client's next request gets it")
	_expect(accepted != null and accepted.peer != pair.server_peer, "a host never gives a peer id again")
	server.destroy()
	pair.client.destroy()
	second.destroy()


func _check_disconnects() -> void:
	print("\n== loopback: disconnect codes")
	var network := LoopbackNetwork.new()
	var pair := await _pair(network)
	if pair.is_empty():
		_expect(false, "a client connects")
		return
	pair.client.disconnect_now(pair.client_peer, 7)
	_expect(pair.client.get_peer_count() == 0, "a disconnect forgets the peer at once")
	var events := await _run([pair.server, pair.client], 5)
	var gone: Variant = _first(events[pair.server], NetHostEvent.Type.DISCONNECT)
	_expect(gone != null and gone.code == 7 and gone.peer == pair.server_peer,
			"the server gets DISCONNECT with the client's code")
	_expect(events[pair.client].is_empty(), "the client that disconnected gets no event about it")
	pair.server.destroy()
	pair.client.destroy()
	pair = await _pair(network)
	pair.server.disconnect_now(pair.server_peer, 11)
	events = await _run([pair.server, pair.client], 5)
	gone = _first(events[pair.client], NetHostEvent.Type.DISCONNECT)
	_expect(gone != null and gone.code == 11, "the client gets DISCONNECT with the server's code")
	pair.server.destroy()
	pair.client.destroy()
	pair = await _pair(network)
	network.loss = 1.0
	pair.client.disconnect_now(pair.client_peer, 1)
	events = await _run([pair.server, pair.client], 5)
	network.loss = 0.0
	_expect(events[pair.server].is_empty() and pair.server.get_peer_count() == 1,
			"a lost disconnect leaves the other end waiting: the session decides by its own deadline")
	pair.server.destroy()
	pair.client.destroy()


func _check_unflushed() -> void:
	print("\n== loopback: what a disconnect drops")
	var network := LoopbackNetwork.new()
	var cases := [
		["a disconnect drops the packets not flushed", false, false, [NetHostEvent.Type.DISCONNECT]],
		["a packet that comes together with the disconnect is dropped", true, false, [NetHostEvent.Type.DISCONNECT]],
		["a packet taken before the disconnect came stays", true, true,
				[NetHostEvent.Type.RECEIVE, NetHostEvent.Type.DISCONNECT]],
	]
	for case: Array in cases:
		var pair := await _pair(network)
		if pair.is_empty():
			_expect(false, "a client connects")
			return
		pair.client.send(pair.client_peer, _packet(1))
		if case[1]:
			pair.client.flush()
		var events := {pair.server: []}
		if case[2]:
			events = await _run([pair.server], 1)
		pair.client.disconnect_now(pair.client_peer, 1)
		var later := await _run([pair.server], 5)
		var types: Array = (events[pair.server] + later[pair.server]).map(func(event: Dictionary) -> int:
			return event.type)
		_expect(types == case[3], case[0])
		pair.server.destroy()
		pair.client.destroy()


func _check_silent_ends() -> void:
	print("\n== loopback: silent ends")
	var network := LoopbackNetwork.new()
	var pair := await _pair(network)
	if pair.is_empty():
		_expect(false, "a client connects")
		return
	var server: NetHost = pair.server
	var client: NetHost = pair.client
	for number in 3:
		client.send(pair.client_peer, _packet(number))
	client.flush()
	await _tree.physics_frame
	var event := NetHostEvent.new()
	_expect(server.service(event) and event.type == NetHostEvent.Type.RECEIVE, "the first of three packets is taken")
	server.reset_peer(pair.server_peer)
	_expect(not server.service(event), "a reset peer's waiting events are gone")
	client.send(pair.client_peer, _packet(9))
	var events := await _run([server, client], 5)
	_expect(events[server].is_empty() and events[client].is_empty(),
			"a reset tells nobody, and the packets of the old peer are dropped")
	server.destroy()
	client.destroy()
	pair = await _pair(network)
	pair.server.destroy()
	var lost := network.lost_count
	pair.client.send(pair.client_peer, _packet(1))
	events = await _run([pair.client], 5)
	_expect(events[pair.client].is_empty() and network.lost_count == lost + 1,
			"a destroyed host tells nobody, and what is sent to it is lost")
	pair.client.destroy()


func _check_address_binding() -> void:
	print("\n== loopback: connections are bound to their address")
	var network := LoopbackNetwork.new()
	var transport := network.create_transport("10.0.0.2")
	var server := network.create_transport(SERVER, PORT).create_host(4, true)
	var old := transport.create_host(1, false)
	var old_peer := old.connect_to(SERVER, PORT)
	await _run([server, old], 10)
	# The client's game moves to another network: the old address is gone for good.
	network.outage("10.0.0.2", INF)
	transport.address = "10.0.0.3"
	var new := transport.create_host(1, false)
	var new_peer := new.connect_to(SERVER, PORT)
	var events := await _run([server, old, new], 10)
	var accepted: Array = events[server].filter(func(event: Dictionary) -> bool:
		return event.type == NetHostEvent.Type.CONNECT)
	_expect(_first(events[new], NetHostEvent.Type.CONNECT) != null and accepted.size() == 1,
			"a new host at the new address connects as another peer")
	old.send(old_peer, _packet(1))
	new.send(new_peer, _packet(2))
	events = await _run([server, old, new], 5)
	_expect(_numbers(events[server]) == [2], "nothing comes from the old address")
	server.destroy()
	old.destroy()
	new.destroy()


func _check_limits() -> void:
	print("\n== loopback: limits")
	var network := LoopbackNetwork.new()
	var pair := await _pair(network)
	if pair.is_empty():
		_expect(false, "a client connects")
		return
	var big := PackedByteArray()
	big.resize(NetHost.MAX_PAYLOAD)
	_expect(pair.client.send(pair.client_peer, big) == OK, "a packet of MAX_PAYLOAD bytes is sent")
	big.resize(NetHost.MAX_PAYLOAD + 1)
	_expect(pair.client.send(pair.client_peer, big) == ERR_INVALID_PARAMETER, "a larger packet is refused")
	_expect(pair.client.send(pair.client_peer + 1, _packet(1)) != OK, "a packet to an unknown peer is refused")
	var transport := network.create_transport(SERVER, PORT)
	_expect(transport.create_host(4, true) == null and not transport.get_error().is_empty(),
			"a second listening host at the same address and port is refused")
	_expect(pair.client.connect_to(SERVER, PORT) == -1, "a host with a full pool cannot connect")
	pair.server.destroy()
	pair.client.destroy()
	var again := transport.create_host(4, true)
	_expect(again != null, "the port is free again after the host is destroyed")
	if again != null:
		again.destroy()
