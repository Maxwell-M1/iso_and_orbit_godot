class_name LoopbackTransport
extends NetTransport
## A transport of a [LoopbackNetwork] at one address, made by [method LoopbackNetwork.create_transport]. A listening
## host takes the transport's [member port]; a client's host gets a new port every time. To move a game to another
## network, change [member address]: the hosts made after that are at the new address, and the connections made before
## stay bound to the old one (cut it with [method LoopbackNetwork.outage]).

## The address of the hosts made from now on.
var address := ""
## The port a listening host takes.
var port := 0
## The transport stands for one in memory: a server marks the players who come over it as local, and a client over it
## shows its copies one tick behind. For the server's own process and its client.
var local := false

var _network: LoopbackNetwork
var _error := ""


func _init(network: LoopbackNetwork, at_address: String, at_port: int) -> void:
	_network = network
	address = at_address
	port = at_port


func create_host(max_peers: int, listen: bool) -> NetHost:
	_error = ""
	if max_peers < 1:
		_error = "A host needs at least one peer."
		return null
	if listen and port <= 0:
		_error = "A listening host needs a port."
		return null
	var host := LoopbackHost.new()
	var endpoint := _network.bind(host, address, port if listen else 0)
	if endpoint.is_empty():
		_error = "Another host is at %s." % LoopbackNetwork.endpoint_of(address, port)
		return null
	host.setup(_network, address, endpoint, max_peers, listen)
	return host


func get_error() -> String:
	return _error


func describe() -> String:
	return "loopback %s" % LoopbackNetwork.endpoint_of(address, port)


func is_local() -> bool:
	return local
