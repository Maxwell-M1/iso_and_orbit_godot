class_name ENetHost
extends NetHost
## A host of an [ENetTransport]: one [ENetConnection] and its peers, each under an id of this host.

# The ENet limit of retries before the minimum timeout counts; its default.
const TIMEOUT_LIMIT := 32

var _connection: ENetConnection
var _timeout_msec := 0
var _tls_options: TLSOptions
var _tls_hostname := ""
var _dtls_set := false
var _peers := {}
var _ids := {}
var _next_peer := 1
var _dtls_pending := {}


## Takes [param connection], made by [ENetTransport]; peers are dropped by ENet after [param timeout_msec] of silence.
## On a client host with [param tls_options], [method connect_to] upgrades the socket to DTLS before connecting.
func setup(connection: ENetConnection, timeout_msec: int, tls_options: TLSOptions = null,
		tls_hostname := "") -> void:
	_connection = connection
	_timeout_msec = timeout_msec
	_tls_options = tls_options
	_tls_hostname = tls_hostname
	_dtls_set = false
	_dtls_pending.clear()


func connect_to(address: String, port: int) -> int:
	if _connection == null:
		return -1
	if _tls_options == null:
		var packet_peer := _connection.connect_to_host(address, port, 1)
		if packet_peer == null:
			return -1
		return _add(packet_peer)
	if not _dtls_set:
		var hostname := _tls_hostname if not _tls_hostname.is_empty() else address
		if _connection.dtls_client_setup(hostname, _tls_options) != OK:
			return -1
		_dtls_set = true
	var dtls_peer := _connection.connect_to_host(address, port, 1)
	if dtls_peer == null:
		return -1
	var peer := _next_peer
	_next_peer += 1
	_connection.pop_statistic(ENetConnection.HOST_TOTAL_SENT_DATA)
	_connection.flush()
	if _connection.pop_statistic(ENetConnection.HOST_TOTAL_SENT_DATA) > 0:
		return _register_peer(peer, dtls_peer)
	# Keep ENet's initial CONNECT out of retransmit backoff while DTLS is still handshaking.
	dtls_peer.reset()
	_dtls_pending = {peer = peer, address = address, port = port}
	return peer


func service(event: NetHostEvent) -> bool:
	event.clear()
	if _connection == null:
		return false
	if not _dtls_pending.is_empty():
		return _service_dtls_connect(event)
	while true:
		var result := _connection.service(0)
		var type: int = result[0]
		var packet_peer: ENetPacketPeer = result[1]
		match type:
			ENetConnection.EVENT_CONNECT:
				event.type = NetHostEvent.Type.CONNECT
				event.peer = _ids[packet_peer] if _ids.has(packet_peer) else _add(packet_peer)
				return true
			ENetConnection.EVENT_DISCONNECT:
				if not _ids.has(packet_peer):
					continue
				event.type = NetHostEvent.Type.DISCONNECT
				event.peer = _forget(packet_peer)
				event.code = result[2]
				return true
			ENetConnection.EVENT_RECEIVE:
				var data := packet_peer.get_packet()
				if not _ids.has(packet_peer):
					continue
				event.type = NetHostEvent.Type.RECEIVE
				event.peer = _ids[packet_peer]
				event.data = data
				return true
			_:
				# Nothing more, or an error of the socket: the session services again next tick.
				return false
	return false


func send(peer: int, data: PackedByteArray) -> Error:
	if data.size() > MAX_PAYLOAD:
		return ERR_INVALID_PARAMETER
	var packet_peer: ENetPacketPeer = _peers.get(peer)
	if packet_peer == null or packet_peer.get_state() != ENetPacketPeer.STATE_CONNECTED:
		return ERR_UNCONFIGURED
	return packet_peer.send(0, data, ENetPacketPeer.FLAG_UNSEQUENCED)


func flush() -> void:
	if _connection != null:
		_connection.flush()


func disconnect_now(peer: int, code: int) -> void:
	if not _dtls_pending.is_empty() and int(_dtls_pending.peer) == peer:
		_dtls_pending.clear()
		return
	var packet_peer: ENetPacketPeer = _peers.get(peer)
	if packet_peer != null:
		_forget(packet_peer)
		packet_peer.peer_disconnect_now(code)


func reset_peer(peer: int) -> void:
	if not _dtls_pending.is_empty() and int(_dtls_pending.peer) == peer:
		_dtls_pending.clear()
		return
	var packet_peer: ENetPacketPeer = _peers.get(peer)
	if packet_peer != null:
		_forget(packet_peer)
		packet_peer.reset()


func destroy() -> void:
	if _connection == null:
		return
	_dtls_pending.clear()
	_peers.clear()
	_ids.clear()
	_connection.destroy()
	_connection = null


func is_open() -> bool:
	return _connection != null


func get_peer_count() -> int:
	return _peers.size() + (0 if _dtls_pending.is_empty() else 1)


func _service_dtls_connect(event: NetHostEvent) -> bool:
	var poll := _connection.service(0)
	if int(poll[0]) == ENetConnection.EVENT_ERROR:
		event.type = NetHostEvent.Type.DISCONNECT
		event.peer = int(_dtls_pending.peer)
		_dtls_pending.clear()
		return true
	var packet_peer := _connection.connect_to_host(str(_dtls_pending.address), int(_dtls_pending.port), 1)
	if packet_peer == null:
		event.type = NetHostEvent.Type.DISCONNECT
		event.peer = int(_dtls_pending.peer)
		_dtls_pending.clear()
		return true
	_connection.pop_statistic(ENetConnection.HOST_TOTAL_SENT_DATA)
	_connection.flush()
	if _connection.pop_statistic(ENetConnection.HOST_TOTAL_SENT_DATA) > 0:
		_register_peer(int(_dtls_pending.peer), packet_peer)
		_dtls_pending.clear()
		return false
	packet_peer.reset()
	return false


func _add(packet_peer: ENetPacketPeer) -> int:
	var peer := _next_peer
	_next_peer += 1
	return _register_peer(peer, packet_peer)


func _register_peer(peer: int, packet_peer: ENetPacketPeer) -> int:
	_peers[peer] = packet_peer
	_ids[packet_peer] = peer
	packet_peer.set_timeout(TIMEOUT_LIMIT, _timeout_msec, _timeout_msec)
	return peer


func _forget(packet_peer: ENetPacketPeer) -> int:
	var peer: int = _ids[packet_peer]
	_ids.erase(packet_peer)
	_peers.erase(peer)
	return peer
