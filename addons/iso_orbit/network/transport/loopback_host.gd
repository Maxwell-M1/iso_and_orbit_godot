class_name LoopbackHost
extends NetHost
## A host of a [LoopbackNetwork], made by a [LoopbackTransport]. What it sends is queued until [method service] or
## [method flush], as with ENet, so a disconnect drops what was not flushed before it.

var _network: LoopbackNetwork
var _address := ""
var _endpoint := ""
var _max_peers := 0
var _listening := false
var _open := false
# The peers of this host by id.
var _links := {}
var _next_peer := 1
# What happened and was not yet taken by service().
var _events: Array[NetHostEvent] = []


# A connection of this host with a peer of another host.
class Link:
	var remote_address := ""
	var remote_endpoint := ""
	# The peer of the other host; a client learns it from the server's answer.
	var remote_peer := 0
	# The server's side of a connection a client asked for: it opens when the client confirms the answer.
	var incoming := false
	var connected := false
	# When a connecting client asks again, or the server answers again, ms.
	var next_request := -INF
	# When the client's request came, ms.
	var since := 0.0
	var outgoing: Array[PackedByteArray] = []


## Opens the host at [param endpoint]. Called by [LoopbackTransport].
func setup(network: LoopbackNetwork, address: String, endpoint: String, max_peers: int, listen: bool) -> void:
	_network = network
	_address = address
	_endpoint = endpoint
	_max_peers = max_peers
	_listening = listen
	_open = true


func connect_to(address: String, port: int) -> int:
	if not _open or _links.size() >= _max_peers:
		return -1
	var link := Link.new()
	link.remote_address = address
	link.remote_endpoint = LoopbackNetwork.endpoint_of(address, port)
	return _add_link(link)


func service(event: NetHostEvent) -> bool:
	event.clear()
	if not _open:
		return false
	_send_queued()
	for packet in _network.take_arrived(_endpoint):
		_receive(packet)
	if _events.is_empty():
		return false
	var next: NetHostEvent = _events.pop_front()
	event.type = next.type
	event.peer = next.peer
	event.code = next.code
	event.data = next.data
	return true


func send(peer: int, data: PackedByteArray) -> Error:
	if data.size() > MAX_PAYLOAD:
		return ERR_INVALID_PARAMETER
	var link: Link = _links.get(peer)
	if not _open or link == null or not link.connected:
		return ERR_UNCONFIGURED
	link.outgoing.append(data)
	return OK


func flush() -> void:
	if _open:
		_send_queued()


func disconnect_now(peer: int, code: int) -> void:
	var link: Link = _links.get(peer)
	if link == null:
		return
	# A client that has no answer yet does not know the server's peer, and its disconnect would not be taken there.
	if link.connected:
		_post(link, LoopbackNetwork.PacketKind.DISCONNECT, peer, code)
	_forget(peer)


func reset_peer(peer: int) -> void:
	if _links.has(peer):
		_forget(peer)


func destroy() -> void:
	if not _open:
		return
	_open = false
	_links.clear()
	_events.clear()
	_network.unbind(_endpoint)


func is_open() -> bool:
	return _open


func get_peer_count() -> int:
	# A server's connection that has not opened is no peer yet: no event has told of it.
	var count := 0
	for link: Link in _links.values():
		if link.connected or not link.incoming:
			count += 1
	return count


func _add_link(link: Link) -> int:
	var peer := _next_peer
	_next_peer += 1
	_links[peer] = link
	return peer


func _forget(peer: int) -> void:
	_links.erase(peer)
	for index in range(_events.size() - 1, -1, -1):
		if _events[index].peer == peer:
			_events.remove_at(index)


func _send_queued() -> void:
	var time := LoopbackNetwork.now()
	for peer: int in _links.keys():
		var link: Link = _links[peer]
		if not link.connected:
			if link.incoming and time - link.since >= LoopbackNetwork.HALF_OPEN_MSEC:
				_forget(peer)
			elif link.next_request <= time:
				link.next_request = time + LoopbackNetwork.CONNECT_RETRY_MSEC
				_post(link, LoopbackNetwork.PacketKind.VERIFY if link.incoming else LoopbackNetwork.PacketKind.CONNECT,
						peer, 0)
			continue
		for data in link.outgoing:
			var packet := _make_packet(link, LoopbackNetwork.PacketKind.DATA, peer, 0)
			packet.data = data
			_network.post(packet)
		link.outgoing.clear()


func _post(link: Link, kind: LoopbackNetwork.PacketKind, peer: int, code: int) -> void:
	_network.post(_make_packet(link, kind, peer, code))


# A packet from [param peer] of this host to the other end of [param link].
func _make_packet(link: Link, kind: LoopbackNetwork.PacketKind, peer: int, code: int) -> LoopbackNetwork.Packet:
	var packet := LoopbackNetwork.Packet.new()
	packet.kind = kind
	packet.from_address = _address
	packet.from_endpoint = _endpoint
	packet.from_peer = peer
	packet.to_address = link.remote_address
	packet.to_endpoint = link.remote_endpoint
	packet.to_peer = link.remote_peer
	packet.code = code
	return packet


func _receive(packet: LoopbackNetwork.Packet) -> void:
	match packet.kind:
		LoopbackNetwork.PacketKind.CONNECT:
			_receive_connect(packet)
		LoopbackNetwork.PacketKind.VERIFY:
			var link: Link = _links.get(packet.to_peer)
			if link == null or link.incoming or link.remote_endpoint != packet.from_endpoint:
				return
			if link.connected:
				# The server answers again: the confirmation was lost.
				if link.remote_peer == packet.from_peer:
					_post(link, LoopbackNetwork.PacketKind.CONFIRM, packet.to_peer, 0)
				return
			link.remote_peer = packet.from_peer
			link.connected = true
			_post(link, LoopbackNetwork.PacketKind.CONFIRM, packet.to_peer, 0)
			_add_event(NetHostEvent.Type.CONNECT, packet.to_peer)
		LoopbackNetwork.PacketKind.CONFIRM:
			_open_incoming(packet)
		LoopbackNetwork.PacketKind.DISCONNECT:
			if _is_half_open(packet):
				# As by ENet: a connection that never opened ends without an event.
				_forget(packet.to_peer)
			elif _is_from_link(packet, true):
				# What came from the peer and was not taken yet is dropped, as by ENet.
				_forget(packet.to_peer)
				_add_event(NetHostEvent.Type.DISCONNECT, packet.to_peer, packet.code)
		LoopbackNetwork.PacketKind.DATA:
			# The client's packet confirms the answer too: ENet sends the confirmation with it.
			_open_incoming(packet)
			if _is_from_link(packet, false):
				_add_event(NetHostEvent.Type.RECEIVE, packet.to_peer, 0, packet.data)


func _receive_connect(packet: LoopbackNetwork.Packet) -> void:
	if not _listening:
		return
	# The client asks again because the answer was lost: answer again.
	for peer: int in _links:
		var known: Link = _links[peer]
		if known.remote_endpoint == packet.from_endpoint and known.remote_peer == packet.from_peer:
			_post(known, LoopbackNetwork.PacketKind.VERIFY, peer, 0)
			return
	# No free peer: ignored without an answer, as by ENet.
	if _links.size() >= _max_peers:
		return
	var link := Link.new()
	link.remote_address = packet.from_address
	link.remote_endpoint = packet.from_endpoint
	link.remote_peer = packet.from_peer
	link.incoming = true
	link.since = LoopbackNetwork.now()
	link.next_request = link.since + LoopbackNetwork.CONNECT_RETRY_MSEC
	_post(link, LoopbackNetwork.PacketKind.VERIFY, _add_link(link), 0)


# Opens the server's connection that [param packet] confirms, with its CONNECT event.
func _open_incoming(packet: LoopbackNetwork.Packet) -> void:
	if _is_half_open(packet):
		var link: Link = _links[packet.to_peer]
		link.connected = true
		_add_event(NetHostEvent.Type.CONNECT, packet.to_peer)


# Whether [param packet] comes from the client of a server's connection that has not opened yet.
func _is_half_open(packet: LoopbackNetwork.Packet) -> bool:
	var link: Link = _links.get(packet.to_peer)
	return link != null and link.incoming and not link.connected and link.remote_endpoint == packet.from_endpoint \
			and link.remote_peer == packet.from_peer


# Whether [param packet] comes from the other end of the link it is addressed to. A disconnect also reaches a client
# that has no answer yet ([param while_connecting]).
func _is_from_link(packet: LoopbackNetwork.Packet, while_connecting: bool) -> bool:
	var link: Link = _links.get(packet.to_peer)
	if link == null or link.remote_endpoint != packet.from_endpoint:
		return false
	if not link.connected:
		return while_connecting and not link.incoming
	return link.remote_peer == packet.from_peer


func _add_event(type: NetHostEvent.Type, peer: int, code := 0, data := PackedByteArray()) -> void:
	var event := NetHostEvent.new()
	event.type = type
	event.peer = peer
	event.code = code
	event.data = data
	_events.append(event)
