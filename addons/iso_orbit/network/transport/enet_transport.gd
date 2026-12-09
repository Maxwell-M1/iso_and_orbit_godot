class_name ENetTransport
extends NetTransport
## A transport over UDP with ENet ([ENetConnection]). A listening host takes [member port] at [member bind_address]; a
## client's host takes any free port. Packets go unsequenced on one channel; a connection is bound to the address and
## port it came from.

## The address a listening host takes: [code]"*"[/code] for every address of the computer.
var bind_address := "*"
## The port a listening host takes.
var port := 0
## How long ENet keeps a silent peer before it drops it, s. Keep it longer than the session's time to come back
## ([member NetSessionSettings.return_window]): the session decides when a player is lost, by its own deadlines.
var peer_timeout := 90.0
## Optional DTLS encryption settings: [method TLSOptions.server] for a listening host, or [method TLSOptions.client] /
## [method TLSOptions.client_unsafe] for a client. When null, ENet sends packets without encryption.
var tls_options: TLSOptions
## Optional host name verified against the server's certificate on a client when [member tls_options] is set. Empty uses
## the address passed to [method NetSession.start_client] (or the return file's address).
var tls_hostname := ""
## How ENet compresses the packets of every connection ([method ENetConnection.compress]): the range coder by default,
## which takes about a third off the bytes on the wire. A server and its players must use the same: ENet sends a packet
## compressed only when that makes it smaller, so with different ones a player's game may join and then lose the
## connection.
var compression := ENetConnection.COMPRESS_RANGE_CODER

var _error := ""


func _init(listen_port := 0, listen_address := "*") -> void:
	port = listen_port
	bind_address = listen_address


func create_host(max_peers: int, listen: bool) -> NetHost:
	_error = ""
	if tls_options != null and not _validate_tls(listen):
		return null
	var connection := ENetConnection.new()
	var error := connection.create_host_bound(bind_address, port, max_peers, 1) if listen \
			else connection.create_host(max_peers, 1)
	if error != OK:
		_error = "ENet cannot make a host%s: %s." % [" at %s:%d" % [bind_address, port] if listen else "",
				error_string(error)]
		return null
	connection.compress(compression)
	if listen and tls_options != null:
		var dtls_error := connection.dtls_server_setup(tls_options)
		if dtls_error != OK:
			connection.destroy()
			_error = "ENet cannot enable DTLS at %s:%d: %s." % [bind_address, port, error_string(dtls_error)]
			return null
	var host := ENetHost.new()
	host.setup(connection, roundi(peer_timeout * 1000.0), null if listen else tls_options,
			"" if listen else tls_hostname)
	return host


func get_error() -> String:
	return _error


func describe() -> String:
	return "ENet %s:%d%s" % [bind_address, port, " (DTLS)" if tls_options != null else ""]


func _validate_tls(listen: bool) -> bool:
	if listen:
		if not tls_options.is_server():
			_error = "ENet DTLS server requires TLSOptions.server()."
			return false
		if tls_options.get_private_key() == null or tls_options.get_own_certificate() == null:
			_error = "ENet DTLS server requires both a private key and a certificate."
			return false
	elif tls_options.is_server():
		_error = "ENet DTLS client requires TLSOptions.client() or TLSOptions.client_unsafe()."
		return false
	return true
