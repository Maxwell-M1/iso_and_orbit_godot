@abstract
class_name NetHost
extends RefCounted
## One end of the network that a session talks through: a server's listening host with many peers, or one attempt of
## a client to reach a server. Made by a [NetTransport]. Every packet is unreliable and unordered, at most
## [constant MAX_PAYLOAD] bytes: the session numbers its packets and sends again what was not acknowledged, so a
## packet that is late, doubled or lost harms nothing.
##
## A server's [constant NetHostEvent.Type.CONNECT] comes once the client has the server's answer and has confirmed it,
## as in ENet's handshake; a connection that never gets that far is dropped by the transport and tells of nothing.
##
## A peer is an int of this host, never reused by it. [method disconnect_now] and [method reset_peer] forget a peer at
## once and report nothing about it here; [method destroy] forgets every peer and tells none of them. When a peer's
## disconnect comes, what came from it with the disconnect and was not yet taken by [method service] is dropped, as by
## ENet: what the other end must learn goes into the code of the disconnect.

## The most bytes one packet may carry. A larger one is not sent: a transport that split it would send its parts
## reliably, and a reliable part waits for the ones lost before it.
const MAX_PAYLOAD := 1200


## Starts connecting to the server at [param address] and [param port]. Returns the peer, or −1 if the host cannot
## connect. [constant NetHostEvent.Type.CONNECT] comes when the server has answered; if it never answers, nothing
## comes, and the session gives up by its own deadline.
@abstract func connect_to(address: String, port: int) -> int


## Takes the next thing that happened into [param event]. Returns false when nothing more has happened.
@abstract func service(event: NetHostEvent) -> bool


## Sends [param data] to [param peer], unreliable and unordered. Returns an error for an unknown peer or a packet
## over [constant MAX_PAYLOAD].
@abstract func send(peer: int, data: PackedByteArray) -> Error


## Sends at once what [method send] has queued.
@abstract func flush() -> void


## Sends [param code] to [param peer] in a disconnect and forgets the peer at once, without an event here. Queued
## packets are dropped: [method flush] first what must go before it. The disconnect itself may be lost.
@abstract func disconnect_now(peer: int, code: int) -> void


## Forgets [param peer] at once and sends nothing: the other end learns of it only by silence.
@abstract func reset_peer(peer: int) -> void


## Forgets every peer and closes the host. No peer is told.
@abstract func destroy() -> void


## Whether the host is open: made and not destroyed.
@abstract func is_open() -> bool


## How many peers the host has now, connected or connecting.
@abstract func get_peer_count() -> int
