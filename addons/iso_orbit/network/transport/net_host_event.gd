class_name NetHostEvent
extends RefCounted
## What [method NetHost.service] found: a peer connected, a peer disconnected (with the code it sent, 0 if none), or
## a packet came. One object is filled again and again, so that servicing a host builds nothing per packet.

enum Type {
	## Nothing happened.
	NONE,
	## [member peer] is connected: a client's own connection is ready, or a server has a new peer.
	CONNECT,
	## [member peer] is gone; [member code] is what it sent with its disconnect, 0 if nothing came.
	DISCONNECT,
	## [member data] came from [member peer].
	RECEIVE,
}

## What happened.
var type := Type.NONE
## The peer it happened to: an id of the host, never reused by it.
var peer := 0
## The code a peer sent when it disconnected.
var code := 0
## The packet that came.
var data := PackedByteArray()


## Empties the event before it is filled again.
func clear() -> void:
	type = Type.NONE
	peer = 0
	code = 0
	data = PackedByteArray()
