@abstract
class_name NetTransport
extends RefCounted
## Where a session's hosts come from: ENet ([ENetTransport]) or a network inside one game ([LoopbackTransport]). A
## server makes one listening host per transport; a client makes a new host for every attempt to reach a server,
## because a connection is bound to the address it came from, and after a change of network the old one never comes
## back.


## Makes a host. With [param listen], it takes connections at the transport's own address and port; otherwise it is a
## client's host on any free port. [param max_peers] is the size of its pool of peers: a connection that finds the pool
## full is ignored without an answer. Returns null if the host cannot be made ([method get_error] says why).
@abstract func create_host(max_peers: int, listen: bool) -> NetHost


## Why the last [method create_host] failed, empty if it did not.
@abstract func get_error() -> String


## A short description for logs: the kind of transport and its address.
@abstract func describe() -> String


## Whether the transport is in memory, inside one process: a server marks the players who come over it as local
## ([member PlayerSlot.is_local]), and a client over it shows its copies one tick behind
## ([method NetSession.get_display_tick]).
func is_local() -> bool:
	return false
