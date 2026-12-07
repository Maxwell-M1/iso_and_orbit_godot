class_name LoopbackNetwork
extends RefCounted
## A network inside one game, without sockets: for checks of network code, to try a poor connection on one computer,
## and for a client that plays in the same process as its server. Each session gets a [LoopbackTransport] at an address
## of this network ([method create_transport]), and its hosts reach one another as ENet hosts do, with the faults set
## here: latency and jitter, lost and doubled packets, bursts of loss, outages of an address one way or both.
##
## As with ENet, a connection is bound to the address and port it came from; a connection that finds the server's pool
## of peers full is ignored without an answer, and the client asks again until its session gives up; the server's side
## opens, with its CONNECT event, only when the client confirms the answer (or its first packet comes), the server
## repeats the answer meanwhile and forgets, telling nobody, a connection the client has not confirmed after
## [constant HALF_OPEN_MSEC]; a disconnect is one packet that may be lost; a reset peer or a destroyed host tells
## nobody. Packets are unordered: jitter changes their order. The faults apply to every packet, to those that connect
## and disconnect too. Unlike ENet, an open connection that falls silent is never dropped here: the session decides that
## by its own deadlines.
##
## Time here is game time, counted in physics ticks, so the same latency is the same number of ticks also when a check
## runs faster than real time ([code]--fixed-fps[/code] without a window). The faults draw from one generator of random
## numbers: [method set_seed] gives the same run every time.

## Which way an outage cuts an address.
enum Direction {
	## Nothing reaches the address, and nothing leaves it.
	BOTH,
	## Nothing reaches the address; what it sends goes.
	IN,
	## Nothing leaves the address; what is sent to it comes.
	OUT,
}

## What a packet on the way carries.
enum PacketKind {
	## Data of a session.
	DATA,
	## A client asks to connect.
	CONNECT,
	## The server's answer to [constant CONNECT].
	VERIFY,
	## A peer disconnects, with a code.
	DISCONNECT,
	## The client has the server's answer: the server's side of the connection opens.
	CONFIRM,
}

## The port of the first client host; each next client host takes the next port.
const FIRST_CLIENT_PORT := 49152
## How often a connecting client asks again until the server answers, and the server answers again until the client
## confirms, ms.
const CONNECT_RETRY_MSEC := 250.0
## How long the server keeps a connection that the client has not confirmed, ms: the shortest time after which ENet
## gives such a connection up.
const HALF_OPEN_MSEC := 5000.0

## How long a packet travels, ms; never less than one physics tick.
var latency_msec := 0.0
## Up to how much longer a packet may travel, ms, at random: packets come unevenly and out of order.
var jitter_msec := 0.0
## The share of packets that never come, from 0 to 1.
var loss := 0.0
## The share of packets that come twice, from 0 to 1. The copy travels on its own, with its own jitter.
var duplicate := 0.0
## The chance of each packet to start a burst of loss on its way from one address to another, from 0 to 1.
var burst_chance := 0.0
## How long a burst of loss lasts, ms: every packet on that way is lost meanwhile.
var burst_msec := 0.0
## Packets handed to the network so far. For checks.
var sent_count := 0
## Packets lost so far: by [member loss], bursts, outages or for want of a host at the address. For checks.
var lost_count := 0
## Packets doubled so far. For checks.
var doubled_count := 0

var _random := RandomNumberGenerator.new()
# The hosts by "address:port", held weakly: a host belongs to its session.
var _hosts := {}
var _next_client_port := FIRST_CLIENT_PORT
# The packets on the way, by the "address:port" they go to.
var _in_flight := {}
# The number of the last packet put on the way: of packets that arrive at once, the one sent first comes first.
var _order := 0
# Until when, ms, an address takes nothing in or sends nothing out (INF: for good).
var _cut_in := {}
var _cut_out := {}
# Until when, ms, a burst of loss lasts on a way "from address>to address".
var _bursts := {}


## A packet on its way.
class Packet:
	var kind := PacketKind.DATA
	var from_address := ""
	var from_endpoint := ""
	var from_peer := 0
	var to_address := ""
	var to_endpoint := ""
	var to_peer := 0
	var code := 0
	var data := PackedByteArray()
	## When it arrives, ms of [method LoopbackNetwork.now].
	var arrival := 0.0
	var order := 0


## The random numbers of the faults start from [param seed]: a check gets the same packets every run.
func set_seed(seed: int) -> void:
	_random.seed = seed


## A transport whose hosts are at [param address]; a listening host takes [param port].
func create_transport(address: String, port := 0) -> LoopbackTransport:
	return LoopbackTransport.new(self, address, port)


## Cuts [param address] for [param duration_msec] ([constant @GDScript.INF] for good), in [param direction]. Packets
## already on the way still come.
func outage(address: String, duration_msec: float, direction := Direction.BOTH) -> void:
	var until := now() + duration_msec
	if direction != Direction.OUT:
		_cut_in[address] = maxf(_cut_in.get(address, -INF), until)
	if direction != Direction.IN:
		_cut_out[address] = maxf(_cut_out.get(address, -INF), until)


## Ends the outages of [param address].
func restore(address: String) -> void:
	_cut_in.erase(address)
	_cut_out.erase(address)


## The time of the network, ms: the physics ticks so far.
static func now() -> float:
	return Engine.get_physics_frames() * 1000.0 / Engine.physics_ticks_per_second


## The key of a host: [code]"address:port"[/code].
static func endpoint_of(address: String, port: int) -> String:
	return "%s:%d" % [address, port]


## Puts [param host] at [param address] and [param port], a new client port if 0. Returns its endpoint, or an empty
## string if another host is there. Used by [LoopbackTransport].
func bind(host: LoopbackHost, address: String, port: int) -> String:
	if port == 0:
		port = _next_client_port
		_next_client_port += 1
	var endpoint := endpoint_of(address, port)
	var bound: WeakRef = _hosts.get(endpoint)
	if bound != null and bound.get_ref() != null:
		return ""
	_hosts[endpoint] = weakref(host)
	# Whatever was on the way to an earlier host there is lost.
	_in_flight.erase(endpoint)
	return endpoint


## Takes the host at [param endpoint] away; the packets on the way to it are lost. Used by [LoopbackHost].
func unbind(endpoint: String) -> void:
	_hosts.erase(endpoint)
	_in_flight.erase(endpoint)


## Puts [param packet] on the way, unless a fault loses it. Used by [LoopbackHost].
func post(packet: Packet) -> void:
	sent_count += 1
	var time := now()
	var target: WeakRef = _hosts.get(packet.to_endpoint)
	if target == null or target.get_ref() == null:
		lost_count += 1
		return
	if _cut_out.get(packet.from_address, -INF) > time or _cut_in.get(packet.to_address, -INF) > time:
		lost_count += 1
		return
	var way := packet.from_address + ">" + packet.to_address
	if _bursts.get(way, -INF) > time:
		lost_count += 1
		return
	if burst_chance > 0.0 and _random.randf() < burst_chance:
		_bursts[way] = time + burst_msec
		lost_count += 1
		return
	if loss > 0.0 and _random.randf() < loss:
		lost_count += 1
		return
	_put(packet, time)
	if duplicate > 0.0 and _random.randf() < duplicate:
		doubled_count += 1
		_put(_copy(packet), time)


## The packets for the host at [param endpoint] that have arrived by now, in the order they arrived. Used by
## [LoopbackHost].
func take_arrived(endpoint: String) -> Array[Packet]:
	var arrived: Array[Packet] = []
	var waiting: Array = _in_flight.get(endpoint, [])
	if waiting.is_empty():
		return arrived
	# The tolerance keeps a packet due at a tick from slipping to the next one by rounding.
	var time := now() + 0.001
	var later: Array[Packet] = []
	for packet: Packet in waiting:
		if packet.arrival <= time:
			arrived.append(packet)
		else:
			later.append(packet)
	_in_flight[endpoint] = later
	arrived.sort_custom(func(first: Packet, second: Packet) -> bool:
		return first.arrival < second.arrival or (first.arrival == second.arrival and first.order < second.order))
	return arrived


func _put(packet: Packet, time: float) -> void:
	_order += 1
	packet.order = _order
	var delay := latency_msec + (_random.randf() * jitter_msec if jitter_msec > 0.0 else 0.0)
	# At least one tick: what comes then does not depend on the order in which the sessions of one process service
	# their hosts.
	packet.arrival = time + maxf(delay, 1000.0 / Engine.physics_ticks_per_second)
	if not _in_flight.has(packet.to_endpoint):
		_in_flight[packet.to_endpoint] = [] as Array[Packet]
	_in_flight[packet.to_endpoint].append(packet)


func _copy(packet: Packet) -> Packet:
	var copy := Packet.new()
	copy.kind = packet.kind
	copy.from_address = packet.from_address
	copy.from_endpoint = packet.from_endpoint
	copy.from_peer = packet.from_peer
	copy.to_address = packet.to_address
	copy.to_endpoint = packet.to_endpoint
	copy.to_peer = packet.to_peer
	copy.code = packet.code
	copy.data = packet.data
	return copy
