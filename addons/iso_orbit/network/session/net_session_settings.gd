class_name NetSessionSettings
extends Resource
## Settings of a [NetSession]: how many players, the deadlines of joining, losing the connection and coming back, and
## how many bytes the server's stream may take. Deadlines are in seconds and count in session ticks: a paused tree does
## not run them out, except the server's for a connection that says no hello ([member attempt_timeout]).

## The smallest budget, bytes a second, that leaves the packets room beyond their headers.
const MIN_BUDGET := 8000

## How many players the server takes, a player of the server's own process included. A full server refuses a new
## player; a player who comes back by token keeps its place.
@export_range(1, 64) var max_players := 8

## The server: how long nothing may come from a player before its slot is lost.
## Keep it longer than the longest stall of a client, such as loading a level.
@export_range(0.5, 30.0, 0.1, "suffix:s") var lost_after := 3.0

## The client: how long nothing may come from the server, or the server may acknowledge nothing new, before the
## connection is lost. The second catches a link that works one way only.
@export_range(0.5, 30.0, 0.1, "suffix:s") var client_lost_after := 2.0

## The client: how long to wait for the old connection to come back before trying a new one.
@export_range(0.0, 30.0, 0.1, "suffix:s") var reconnect_after := 3.0

## How long the server keeps a lost player's slot, from its last packet. The client gives up after the same time of its
## own ticks: a side that stood still (a suspended process, a debugger) counts that much less, so a server that stood
## still keeps the slot longer than its player's game waits, and a game that stood still finds its slot gone.
@export_range(5.0, 600.0, 1.0, "suffix:s") var return_window := 60.0

## The client: how long one attempt to connect or to come back may wait for the server's answer, and a first connection
## after the answer for the server's first packet, before a new one starts. The server drops a connection that has sent
## no valid hello for as long, also while the tree is paused (a game says hello at once), and forgets a new player whose
## game has sent nothing for as long.
@export_range(1.0, 30.0, 0.1, "suffix:s") var attempt_timeout := 4.0

## The client: how long the first connection may take, over as many attempts as fit, before the client gives up.
@export_range(1.0, 60.0, 0.5, "suffix:s") var connect_timeout := 10.0

## The client: how often it repeats its hello until the server answers.
@export_range(0.05, 2.0, 0.05, "suffix:s") var hello_interval := 0.25

## The server: another run of a game, without its world, that asks for a slot whose connection was heard from within
## this time is refused: another game on the same computer would otherwise take the slot of a running one.
@export_range(0.1, 10.0, 0.1, "suffix:s") var busy_slot_window := 1.0

## The server: how many bytes a second the stream to each player may take, the headers of its packets included; 0 for
## no limit. A packet goes every tick in any case and keeps the connection; what does not fit in it waits, and the
## states that waited longest go first. A player of the server's own process has no limit.
@export_range(0, 1000000, 1000, "suffix:B/s") var slot_budget := 64000

## The server: how many bytes a second the streams to all players may take together; 0 for no limit. A host at home
## sets it by its upload. The players' packets take from it in turns.
@export_range(0, 10000000, 1000, "suffix:B/s") var server_budget := 0

## The client: how far behind the server its copies of the world are shown, so that they move smoothly however the
## packets come. Longer hides more lateness and loss; shorter shows the world sooner. A value that copies blend and the
## server reads every so many ticks ([member NetProperty.poll_ticks], [member NetStateCodec.poll_ticks]) needs a delay
## longer than that period and the network's latency together, or its copies jump; the client warns when the period
## alone is not shorter. A client over a transport in memory ([method NetTransport.is_local]), where nothing comes late,
## shows its copies one tick behind instead.
@export_range(0.0, 1.0, 0.01, "suffix:s") var interpolation_delay := 0.1

## The server: how many frames of a player's input for one object may wait as a reserve against packets that come late
## at times. While more wait, the object takes two a tick as many times as it waited for a frame before, so a delay is
## caught up. Frames that stayed waiting over the reserve all through a second came early (a game whose clock runs fast
## or that sends ahead, a server that lost ticks): they are dropped, one a tick, and counted
## ([member PlayerSlot.dropped_frames]), so that no game runs its object faster than the server's ticks; the player's
## game is corrected. Longer runs smoother over a jittery network; shorter answers the player sooner.
@export_range(1, 30) var input_queue_frames := 3
## The server: after this long without frames of its player's input an object stops what the input kept going (a run,
## a sprint), as if the player let go, and runs without input; until then it waits for the frames where it is, and
## catches up when they come. 0: at once.
@export_range(0.0, 5.0, 0.05, "suffix:s") var input_idle_time := 0.5
## The server: how many commands a second a player may send ([method NetSession.send_command]), with a burst of as many
## at once; those over it are refused ([constant NetSession.CommandRefusal.TOO_MANY]).
@export_range(1, 240) var commands_per_second := 30
## The client: the file that lets the game come back to its slot after a crash ([NetReturnFile]); empty for none.
@export var return_file := "user://net_return.cfg"

## The size of each listening host's pool of peers, per player. A connection that finds the pool full is ignored
## without an answer, and a player coming back holds a second peer until the old one is dropped; 3 leaves as many
## places again for connections that never send a hello.
@export_range(2, 8) var peers_per_player := 3


## What contradicts itself in these settings, one line each; empty if nothing.
func get_problems() -> PackedStringArray:
	var problems := PackedStringArray()
	if reconnect_after + client_lost_after >= return_window:
		problems.append("client_lost_after + reconnect_after must be shorter than return_window: the client would give"
				+ " up before it tries to come back.")
	if lost_after >= return_window:
		problems.append("lost_after must be shorter than return_window.")
	if busy_slot_window >= lost_after:
		problems.append("busy_slot_window must be shorter than lost_after: a slot lost for a while would still count"
				+ " as busy.")
	if hello_interval >= attempt_timeout:
		problems.append("hello_interval must be shorter than attempt_timeout: an attempt would send one hello.")
	for budget: String in ["slot_budget", "server_budget"]:
		var bytes: int = get(budget)
		if bytes > 0 and bytes < MIN_BUDGET:
			problems.append("%s below %d B/s leaves the packets hardly more than their headers; 0 sets no limit."
					% [budget, MIN_BUDGET])
	return problems
