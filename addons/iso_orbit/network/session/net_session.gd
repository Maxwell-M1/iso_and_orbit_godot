class_name NetSession
extends Node
## One side of network play: the server, which owns the world and takes players in, or a client, which plays through
## it. A process holds one session per role: a dedicated server or a remote client holds one, a host two (the server's
## and its own client's, over a transport in memory).
##
## The session runs the network part of each physics tick itself, in fixed phases. On [signal SceneTree.physics_frame],
## before any [method Node._physics_process], it takes what came, and the server admits, loses, brings back and drops
## players; at the end of the tick (process priority 1000) it sends one packet to each connection and pushes everything
## out. Its signals come in the first phase only. [method stop] and [method leave] called during a phase, and anything
## that ends the session there, take effect at the end of the tick, where [signal closed] comes; a new start from that
## signal works at once.
##
## Server: [method start_server] with one or more transports, [method open] for another one while it runs,
## [method stop]. Each player gets a [PlayerSlot]: it joins once its game has the welcome (with the game's first stream
## packet), is lost when nothing comes from it, is back when packets come again or when its game reaches the server
## over a new connection with the slot's token, and is gone when the player leaves or its time to come back runs out.
## Other players never notice.
##
## Client: [method start_client], [method leave]. CONNECTING: one connection at a time, a new one when the server has
## not let the last one in within [member NetSessionSettings.attempt_timeout], until the server's first stream packet
## comes (CONNECTED) or [member NetSessionSettings.connect_timeout] runs out. CONNECTED → LOST when nothing comes; back
## to CONNECTED when the old connection works again, or RECONNECTING: one new connection at a time, until the server
## answers or the time to come back runs out. CLOSED ends the player's part, with a [enum CloseReason]: the game goes to
## its menu.
##
## A player acts on the world by commands: its game sends them ([method send_command]), the server runs each once
## ([method register_command]). A command of the slot, or of an object without input, runs in the first phase; one of
## an object that takes frames of input ([NetInputSource]) runs in the input phase (priority 0), after its frame and
## before the next.
## [signal command_refused] comes there too.
##
## The serving session of a process owns the pause ([member SceneTree.paused]): the game asks it for one with
## [method request_pause] and never sets the pause itself. While the tree is paused, the sessions take what comes and
## answer it, but no session tick counts, and the apply, show and input phases do not run.
##
## Taking the session out of the tree ends it at once without signals: a client leaves, a server stops.

## The [enum State] changed.
signal state_changed(state: State)
## The session is over: the server stopped, or the client's part ended for [param reason]. Comes once, at the end of
## a tick or from the call that ended it.
signal closed(reason: CloseReason)
## Server: a new player joined: its game has the welcome, and its first stream packet came.
signal slot_joined(slot: PlayerSlot)
## Server: nothing comes from a player; its slot waits for it to come back.
signal slot_lost(slot: PlayerSlot)
## Server: a player is back, over the old connection or a new one ([member PlayerSlot.epoch] grew).
signal slot_returned(slot: PlayerSlot)
## Server: a player is gone ([member PlayerSlot.left_reason]).
signal slot_left(slot: PlayerSlot)
## The table of players changed ([method get_slots]). On the server it comes after each [signal slot_joined],
## [signal slot_lost], [signal slot_returned] and [signal slot_left]; on a client, when the server's table reaches the
## player's game.
signal slots_changed
## Server: a player's command ([method send_command]) does not run, for [param reason]. Every command that reaches the
## server runs once or is refused once. A player's choice of a property is the command [constant CHOICE_COMMAND].
signal command_refused(slot: PlayerSlot, command: StringName, arguments: Array, reason: CommandRefusal)

## Where the session is.
enum State {
	## Not started.
	IDLE,
	## A server that takes players.
	SERVING,
	## A client that waits for the server to take it in.
	CONNECTING,
	## A client in play.
	CONNECTED,
	## A client that hears nothing from the server, or whose packets the server does not acknowledge.
	LOST,
	## A client that tries new connections to come back.
	RECONNECTING,
	## Over; [method get_close_reason] says why.
	CLOSED,
}

## Why a session is over.
enum CloseReason {
	## Not over.
	NONE,
	## The server was stopped by [method stop].
	STOPPED,
	## The client left by [method leave].
	LEFT,
	## The server stopped.
	SERVER_STOPPED,
	## The server did not take the player in within [member NetSessionSettings.connect_timeout].
	CONNECT_FAILED,
	## The connection was lost and the time to come back ran out.
	TIMEOUT,
	## The server runs another version of the game.
	VERSION,
	## The server has no place for one more player.
	FULL,
	## The server no longer keeps the player's slot.
	TOKEN_EXPIRED,
	## Another game on this computer plays the slot right now.
	SLOT_BUSY,
	## A packet could not be read.
	PROTOCOL_ERROR,
}

## Why the server does not run a player's command.
enum CommandRefusal {
	## Not refused.
	NONE,
	## The command is bound to its object's epoch, and the epoch has changed since the player gave it: the object got
	## another space or another owner.
	OTHER_EPOCH,
	## The object is gone, or is leaving.
	OBJECT_GONE,
	## The object is out of play: the server's game took it out of the tree. A command that waited for its frame of
	## input is refused then too: no frame runs while the object is out.
	NOT_IN_PLAY,
	## The player does not control the object.
	NOT_CONTROLLED,
	## The player sent more than [member NetSessionSettings.commands_per_second] allows.
	TOO_MANY,
	## The command cannot be read: its code is not in the table, or its arguments are not of its types.
	INVALID,
	## The player's game came back without its world: its earlier game's commands that waited for their frames of
	## input do not run.
	RESTARTED,
	## The player left.
	SLOT_LEFT,
}

# The parts of the network work of a tick, as measurements count them: what came and the deadlines, the apply phases,
# the client's copies shown, the server's look at its objects, the packets written and handed to the hosts, the hosts
# pushing them out.
enum _Cost { RECEIVE, APPLY, SHOW, PREPARE, WRITE, FLUSH, INPUT }

## The name a player gets when the one it asked for has nothing left after cleaning.
const DEFAULT_NAME := "Player"
## How many stream packets carry a leave or a stop before the disconnect, in case the disconnect is lost.
const FINAL_PACKETS := 3
## The command that carries a player's choice of a property of an object it controls ([member NetProperty.choice]),
## registered by the session itself.
const CHOICE_COMMAND := &"net_choice"
## How many happenings of the protocol [method get_debug_log] keeps.
const DEBUG_LOG_LINES := 128
## Over how many seconds of physics frames [method get_debug_facts] gives the network time of a frame.
const DEBUG_COST_SECONDS := 5

## The session's settings; read when it starts. Defaults if empty.
@export var settings: NetSessionSettings
## The kinds of objects the server makes during play; read when the session starts. The same on the server and on its
## clients.
@export var kinds: NetKinds
## The schemas of the networked objects that lie in levels; read when the session starts. The same on the server and on
## its clients.
@export var schemas: NetSchemaRegistry
## A number for anything else the server and its clients must have the same (the game's version, for example); a
## client whose number, [member kinds], [member schemas] or tick rate differ from the server's is refused. Set it
## before the start.
var game_hash := 0
## Server: the game's rule for the players' choices ([member NetProperty.choice]), called with the player's
## [PlayerSlot], the object, the property's path ([NodePath]) and the value the property allows; it returns whether
## the object takes the value. Empty: every value the property allows is taken.
var choice_rule := Callable()
## The session's networked objects.
var world: NetWorld:
	get:
		return _world

var _world: NetWorld
var _state := State.IDLE
var _close_reason := CloseReason.NONE
# A close asked for during a phase; done at the end of the tick.
var _requested := CloseReason.NONE
var _in_phase := false
# The session is closing: the world tears down, and the game's code it calls cannot start or end the session.
var _closing := false
# What a hello carries and must match: game_hash, the kinds, the schemas and the tick rate, hashed.
var _hello_hash := 0
# Session ticks: physics ticks while the tree is not paused. Every deadline counts in them.
var _tick := 0
var _event := NetHostEvent.new()
var _crypto := Crypto.new()
# The settings in ticks, taken at the start.
var _lost_ticks := 0
var _client_lost_ticks := 0
var _reconnect_ticks := 0
var _window_ticks := 0
var _attempt_ticks := 0
var _connect_ticks := 0
var _hello_ticks := 0
var _busy_ticks := 0
var _max_players := 0
var _pool := 0
# The client: how far behind the server its copies are shown, in ticks.
var _delay_ticks := 0.0
# The server: the frames of input that may wait before a catch-up, and the idle ticks before an object stops.
var _input_queue_frames := 0
var _input_idle_ticks := 0
# The commands players may send, by name; while the session runs, by code too; how many a second a player may send.
var _commands := {}
var _command_list: Array[Command] = []
var _commands_per_second := 0
# The server: the version of the table of players, grown on every change. The client: the table and the version it
# has.
var _table_version := 0
var _table: Array[PlayerSlot] = []

# Server: the listening hosts, whether each is in memory, the players by join order, the new players welcomed but not
# yet in (no stream packet from their game so far), the slots by connection (Vector2i(host index, peer)), the
# connections that have not said hello yet with the physics frame they came in (a game says hello at once, so a pause
# must not keep a stranger's connection in the pool).
var _hosts: Array[NetHost] = []
var _host_local: Array[bool] = []
var _slots: Array[PlayerSlot] = []
var _joining: Array[PlayerSlot] = []
var _slot_by_peer := {}
var _pending := {}
var _next_slot_id := 1
# Server: the budgets in bytes a tick (0 for none), the bytes its own bucket still has, and how far the order of the
# players' packets has turned.
var _slot_budget := 0.0
var _server_budget := 0.0
var _server_left := 0.0
var _turn := 0
# Server: the sources that ask for the pause, by instance id; whether the session paused the tree itself; whether a look
# at the pause waits for the next process frame.
var _pause_sources := {}
var _owns_pause := false
var _pause_queued := false

# Client: where the server is and who the player is.
var _transport: NetTransport
var _address := ""
var _port := 0
var _asked_name := ""
# The random number of this run ([member NetPackets.Hello.run]).
var _run := PackedByteArray()
var _slot_id := 0
var _slot_name := ""
var _token := PackedByteArray()
# The token of the first connection's welcome: the player's once the server's first stream packet comes.
var _welcome_token := PackedByteArray()
# The server's time to come back, in ticks, from its welcome.
var _return_window := 0
var _stream := NetStream.new()
var _clock := NetClock.new()
# The connection in play, and the attempt that tries a new one.
var _link: NetHost
var _link_peer := 0
var _attempt_host: NetHost
var _attempt_peer := 0
var _attempt := 0
var _attempt_connected := false
var _attempt_deadline := 0
# When the first connection gives up.
var _connect_deadline := 0
var _holds_world := false
var _next_hello := 0
# When the server was last heard, its acknowledgements last grew, the connection was lost, and what came since.
var _last_heard := 0
var _last_ack_growth := 0
var _lost_at := 0
var _heard_since_lost := false
var _acked_since_lost := false
# The return file: where it goes, the one this client holds (null if none), and when its next heartbeat is due in
# real time, ms.
var _return_path := ""
var _file: NetReturnFile
var _next_heartbeat := 0
# For measurements, since the start: microseconds by [enum _Cost], and the bytes of the stream packets sent by the slot
# they went to (0: the client's own packets, and the server's last ones).
var _cost_usec := PackedInt64Array()
var _sent_bytes := {}
# For debugging: the network time of each of the last DEBUG_COST_SECONDS of physics frames in microseconds, round from
# the next place to write; the sum of [member _cost_usec] at the end of the last frame.
var _frame_costs := PackedInt32Array()
var _frame_cost_at := 0
var _frame_costs_filled := 0
var _cost_mark := 0
# Client: the newest server tick a stream packet brought; −1 before the first.
var _newest_server_tick := -1
# The last DEBUG_LOG_LINES happenings of the protocol, round from the next place to write ([method get_debug_log]).
var _log_lines := PackedStringArray()
var _log_at := 0


## A node that calls back in the physics process at its priority: a phase of the tick.
class PhaseNode:
	extends Node
	var on_tick: Callable

	func _physics_process(_delta: float) -> void:
		on_tick.call()


## A command of the session's table ([method register_command]).
class Command:
	var name := &""
	## Its number in packets: its place among the names, in order.
	var code := 0
	var argument_types: Array[int] = []
	var handler := Callable()
	var epoch_bound := false


func _init() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var show := PhaseNode.new()
	show.name = &"Show"
	show.process_physics_priority = -500
	show.on_tick = _show_copies
	add_child(show, false, Node.INTERNAL_MODE_BACK)
	var tick_end := PhaseNode.new()
	tick_end.name = &"TickEnd"
	tick_end.process_physics_priority = 1000
	tick_end.on_tick = _end_tick
	add_child(tick_end, false, Node.INTERNAL_MODE_BACK)
	var input := PhaseNode.new()
	input.name = &"Input"
	input.process_physics_priority = 0
	input.on_tick = _run_input
	add_child(input, false, Node.INTERNAL_MODE_BACK)
	_world = NetWorld.new()
	_world.name = &"World"
	_world._bind(self)
	add_child(_world, false, Node.INTERNAL_MODE_BACK)
	register_command(CHOICE_COMMAND, [TYPE_PACKED_BYTE_ARRAY], _world._take_choice)


func _enter_tree() -> void:
	get_tree().physics_frame.connect(_on_physics_frame)


func _exit_tree() -> void:
	get_tree().physics_frame.disconnect(_on_physics_frame)
	if not _is_running():
		return
	var reason := CloseReason.LEFT if _state != State.SERVING else CloseReason.STOPPED
	if not _in_phase:
		_close(reason, false)
		return
	# Out of the tree from a signal of a phase (its handler changes the scene): the rest of the phase stops, as after a
	# stop from a signal, and the session closes without signals once the phase is over. The pause it holds goes now,
	# while the tree is still at hand.
	if _requested == CloseReason.NONE:
		_requested = reason
	if _owns_pause:
		_owns_pause = false
		_set_paused(false)


## Starts a server that listens on each of [param transports]. Returns an error if the session runs, is closing or is
## not in the tree, if [member kinds] or [member schemas] have problems, or if a transport cannot listen (the session
## stays as it was).
func start_server(transports: Array[NetTransport]) -> Error:
	var error := _can_start()
	if error != OK:
		return error
	if transports.is_empty():
		return ERR_UNCONFIGURED
	for command: Command in _commands.values():
		if not command.handler.is_valid():
			push_error("NetSession: the command %s has no handler on the server." % command.name)
			return ERR_INVALID_DATA
	_prepare()
	for transport in transports:
		error = _listen(transport)
		if error != OK:
			for host in _hosts:
				host.destroy()
			_clear()
			return error
	_world._start(true, kinds, schemas)
	_set_state(State.SERVING)
	return OK


## Server: listens on one more transport while the session runs, for example to open a game to players over the
## network.
func open(transport: NetTransport) -> Error:
	if _state != State.SERVING:
		return ERR_UNCONFIGURED
	return _listen(transport)


## Starts a client that joins the server at [param address] and [param port] over [param transport] as
## [param player_name]. Returns an error if the session runs, is closing or is not in the tree, if [member kinds] or
## [member schemas] have problems, or if the transport cannot connect.
func start_client(transport: NetTransport, address: String, port: int, player_name: String) -> Error:
	return _start_client(transport, address, port, player_name, PackedByteArray(), 0, null)


## Starts a client that comes back to its slot after its game crashed, by [param file] (see [NetReturnFile]): the
## server takes it as its player who has lost its world. Returns an error as [method start_client] does.
func start_return(transport: NetTransport, file: NetReturnFile) -> Error:
	return _start_client(transport, file.address, file.port, file.name, file.token, file.attempt, file)


func _start_client(transport: NetTransport, address: String, port: int, player_name: String,
		token: PackedByteArray, last_attempt: int, file: NetReturnFile) -> Error:
	var error := _can_start()
	if error != OK:
		return error
	_prepare()
	_transport = transport
	# In memory nothing comes late, so one tick behind is enough; a longer delay would show the objects the player's
	# own hero touches where they were.
	if transport.is_local():
		_delay_ticks = 1.0
	_address = address
	_port = port
	_asked_name = player_name
	_run = _crypto.generate_random_bytes(NetPackets.RUN_SIZE)
	_token = token
	_attempt = last_attempt
	_file = file if file != null and not file.path.is_empty() else null
	_holds_world = false
	if not _start_attempt():
		_clear()
		return ERR_CANT_CONNECT
	_connect_deadline = _tick + _connect_ticks
	_world._start(false, kinds, schemas)
	_set_state(State.CONNECTING)
	return OK


## Server: stops it. Every player is told and its game ends; the session is CLOSED with
## [constant CloseReason.STOPPED]. Does nothing while the session closes.
func stop() -> void:
	if _state == State.SERVING and not _closing:
		_end(CloseReason.STOPPED)


## Client: leaves the game. The server is told and drops the player's slot; the session is CLOSED with
## [constant CloseReason.LEFT] without waiting. Does nothing while the session closes.
func leave() -> void:
	if _is_running() and _state != State.SERVING and not _closing:
		_end(CloseReason.LEFT)


## Server: asks for the pause of the game ([member SceneTree.paused]) for [param source] while [param on]; with
## [param on] false, takes its request back. The session pauses the tree while any source asks and no player of another
## process is in the game (joined, lost or joining): the single game, or a host nobody has joined. While such players
## are in, the requests wait, and a pause the session did not set is lifted, with a warning; once the last of them is
## gone, the requests count again. Otherwise a pause the session did not set is left as it is. A freed [param source]
## takes its request back. The tree is paused and resumed between ticks, never during one, and resumed when the session
## ends. A client, or a session that does not serve, cannot pause: asking it does nothing (with a warning in a debug
## build).
func request_pause(source: Object, on: bool) -> void:
	if source == null:
		push_error("NetSession: request_pause() needs a source.")
		return
	if _state != State.SERVING or _closing:
		if on and OS.is_debug_build():
			push_warning("NetSession: request_pause() on a session that does not serve does nothing: the pause belongs"
					+ " to the server's session of the process.")
		return
	if on:
		_pause_sources[source.get_instance_id()] = true
	else:
		_pause_sources.erase(source.get_instance_id())
	_queue_pause()


## Where the session is.
func get_state() -> State:
	return _state


## Why the session is over; [constant CloseReason.NONE] while it runs.
func get_close_reason() -> CloseReason:
	return _close_reason


## Session ticks since the start: physics ticks while the tree was not paused.
func get_tick() -> int:
	return _tick


## The players, in the order they joined, those who left excluded. On a client: the server's table of players, which
## follows the server's with the stream's delay ([signal slots_changed]).
func get_slots() -> Array[PlayerSlot]:
	return _slots.duplicate() if _state == State.SERVING else _table.duplicate()


## The player of slot [param id], or null. On a client: from the server's table of players.
func find_slot(id: int) -> PlayerSlot:
	for slot in _slots if _state == State.SERVING else _table:
		if slot.id == id:
			return slot
	return null


## Client: the server tick that the copies of the world show now, between ticks; −1 before the first packet of the
## world. It runs [member NetSessionSettings.interpolation_delay] behind the server's estimated tick, one tick behind
## over a transport in memory ([method NetTransport.is_local]).
func get_display_tick() -> float:
	if _state == State.SERVING or not _clock.has_server_tick():
		return -1.0
	return _clock.get_server_tick(_tick) - _delay_ticks


## The round trip of packets to the server, or on the server to the player of [param slot_id], in ticks; −1 before
## it is known.
func get_round_trip(slot_id := 0) -> int:
	if _state != State.SERVING:
		return _clock.get_rtt()
	var slot := find_slot(slot_id)
	return slot.clock.get_rtt() if slot != null else -1


## Client: the number of the player's slot on the server, 0 before the first welcome.
func get_slot_id() -> int:
	return _slot_id


## Client: the player's name on the server: the one asked for, made unique there.
func get_player_name() -> String:
	return _slot_name


## Client: how many seconds are left to come back while the connection is lost, never below 0; the time to come back
## otherwise. The server counts from the last packet it heard from the player, which the player's game cannot see, so
## the last known round trip of packets is kept in reserve: the time shown is never more than the server still gives.
func get_return_time_left() -> float:
	var left := _return_window
	if _state == State.LOST or _state == State.RECONNECTING:
		left = maxi(_return_window - (_tick - _last_contact()) - maxi(_clock.get_rtt(), 0), 0)
	return float(left) / Engine.physics_ticks_per_second


## Adds [param command] to the actions a player's game asks the server for ([method send_command]): using a lever,
## entering a portal, a line of chat. [param argument_types] are the types of its arguments (of
## [constant NetCodec.TYPES]). The server calls [param handler] with the player's [PlayerSlot], the object the command
## names (null for one of the slot) and the arguments; the handler checks what the game allows. A command
## [param epoch_bound] needs an object and is refused once that object got another space or owner (use, travel);
## one not bound runs then too. Register the same commands on the server and on its clients before they start: a
## client with other commands is refused. A client's handler is never called and may be empty. The name
## [constant CHOICE_COMMAND] is the session's own. Returns an error while the session runs, for a name given twice, or
## for an empty name or a type that cannot be sent.
func register_command(command: StringName, argument_types: Array[int], handler: Callable,
		epoch_bound := false) -> Error:
	if _is_running() or _closing:
		push_error("NetSession: register_command(%s): the session runs; register commands before the start." % command)
		return ERR_ALREADY_IN_USE
	if _commands.has(command):
		push_error("NetSession: register_command(%s): the name is taken." % command)
		return ERR_ALREADY_EXISTS
	var sendable := not command.is_empty()
	for type in argument_types:
		sendable = sendable and NetCodec.is_supported(type)
	if not sendable:
		push_error("NetSession: register_command(%s): an empty name, or a type that cannot be sent." % command)
		return ERR_INVALID_PARAMETER
	var entry := Command.new()
	entry.name = command
	entry.argument_types = argument_types.duplicate()
	entry.handler = handler
	entry.epoch_bound = epoch_bound
	_commands[command] = entry
	return OK


## Client: asks the server to run [param command] ([method register_command]) with [param arguments], for the
## player's controlled [param object], or for the player's slot if null. The server runs it once, in the order the
## player gave it: a command of the slot as it comes, one of an object between the frame of input the player's game
## made last before this call ([NetInputSource]) and the next one, or as it comes if the object runs without input. It
## goes again until the server has it, also over a lost connection. Returns its number, or 0 if it does not go: the
## player does not control the object now, too many commands wait, the client does not run, or the call is wrong (with
## an error).
func send_command(command: StringName, arguments := [], object: Node = null) -> int:
	if _state == State.SERVING:
		push_error("NetSession: send_command(%s) on the server: its game acts on the world itself." % command)
		return 0
	if not _is_running() or _closing:
		return 0
	var entry: Command = _commands.get(command)
	var problem := ""
	if entry == null:
		problem = "no such command."
	elif arguments.size() != entry.argument_types.size():
		problem = "it takes %d arguments, not %d." % [entry.argument_types.size(), arguments.size()]
	elif entry.epoch_bound and object == null:
		problem = "it is bound to an object's epoch, and no object is given."
	else:
		for index in arguments.size():
			if typeof(arguments[index]) != entry.argument_types[index]:
				problem = "argument %d is a %s, not a %s." % [index, type_string(typeof(arguments[index])),
						type_string(entry.argument_types[index])]
				break
	var buffer := StreamPeerBuffer.new()
	if problem.is_empty():
		for index in arguments.size():
			NetCodec.write(buffer, entry.argument_types[index], arguments[index], 0.0)
		if buffer.get_size() > NetEntries.MAX_COMMAND_BYTES:
			problem = "its arguments take %d bytes, more than %d." % [buffer.get_size(), NetEntries.MAX_COMMAND_BYTES]
	if not problem.is_empty():
		push_error("NetSession: send_command(%s): %s" % [command, problem])
		return 0
	return _world._send_command(entry.code, buffer.data_array, object)


## What the session's network does now, for a debug panel or a failed check: plain values only (numbers, strings,
## arrays and dictionaries of them), ready for [method JSON.stringify]. Counted the same over every transport: losses
## from the stream's own packet numbers, bytes of the stream packets without the transport's headers. The keys are
## listed in the network README. While the session does not run, only its state and why it closed.
func get_debug_facts() -> Dictionary:
	if not _is_running():
		return {"state": State.keys()[_state], "close_reason": CloseReason.keys()[_close_reason]}
	var facts := {
		"role": "server" if _state == State.SERVING else "client",
		"state": State.keys()[_state],
		"tick": _tick,
		"tick_rate": Engine.physics_ticks_per_second,
		"paused": get_tree().paused,
		"net_time_usec": _frame_cost_facts(),
	}
	if _state == State.SERVING:
		var slots := []
		for slot in _slots:
			var entry := {
				"id": slot.id,
				"name": slot.name,
				"state": PlayerSlot.State.keys()[slot.state],
				"epoch": slot.epoch,
				"local": slot.is_local,
				"connected": slot.is_connected_now(),
				"round_trip_ms": _ms(slot.clock.get_rtt()),
				"dropped_frames": slot.dropped_frames,
				"commands_run": slot.commands_run,
				"commands_refused": slot.commands_refused,
			}
			entry.merge(_stream_facts(slot.stream))
			# The share of the player's budget its packets took in the last second; −1 without a budget.
			var budget := _slot_budget * Engine.physics_ticks_per_second
			entry["budget_use_pct"] = snappedf(100.0 * entry.bytes_out_s / budget, 0.1) \
					if budget > 0.0 and not slot.is_local else -1.0
			entry.merge(_world._slot_facts(slot))
			slots.append(entry)
		facts["slots"] = slots
		facts["joining"] = _joining.size()
		facts["unknown_connections"] = _pending.size()
	else:
		facts["slot"] = _slot_id
		facts["name"] = _slot_name
		facts["attempt"] = _attempt
		facts["round_trip_ms"] = _ms(_clock.get_rtt())
		facts.merge(_stream_facts(_stream))
		# How far the newest state of the server is ahead of what the copies show: below zero they wait for it.
		var display := get_display_tick()
		facts["buffer_ticks"] = snappedf(_newest_server_tick - display, 0.1) \
				if display >= 0.0 and _newest_server_tick >= 0 else -1.0
		facts["display_delay_ticks"] = snappedf(_delay_ticks, 0.1)
	_world._add_debug_facts(facts)
	return facts


## The last [constant DEBUG_LOG_LINES] happenings of the session's protocol, oldest first, each after the session tick
## it happened at: states of the session, attempts, refusals and disconnects, players joining, lost, back and leaving,
## refused commands, levels announced, complete and removed, corrections of predictions, copies set back. Kept across
## the session's starts.
func get_debug_log() -> PackedStringArray:
	if _log_lines.size() < DEBUG_LOG_LINES:
		return _log_lines.duplicate()
	return _log_lines.slice(_log_at) + _log_lines.slice(0, _log_at)


# Notes a happening of the protocol for get_debug_log().
func _note(text: String) -> void:
	var line := "%d %s" % [_tick, text]
	if _log_lines.size() < DEBUG_LOG_LINES:
		_log_lines.append(line)
	else:
		_log_lines[_log_at] = line
		_log_at = (_log_at + 1) % DEBUG_LOG_LINES


# The losses and the traffic of [param stream] for get_debug_facts().
func _stream_facts(stream: NetStream) -> Dictionary:
	var second := stream.get_last_second(_tick)
	return {
		"loss_in_pct": _percent(stream.get_loss_in()),
		"loss_out_pct": _percent(stream.get_loss_out()),
		"late_in_pct": _percent(stream.get_late_in()),
		"packets_out_s": second[0],
		"bytes_out_s": second[1],
		"packets_in_s": second[2],
		"bytes_in_s": second[3],
		"packets_out": stream.packets_out,
		"bytes_out": stream.bytes_out,
		"packets_in": stream.packets_in,
		"bytes_in": stream.bytes_in,
	}


# The network time of the last physics frames: mean, 99th percentile and longest, in microseconds.
func _frame_cost_facts() -> Dictionary:
	if _frame_costs_filled == 0:
		return {"mean": 0, "p99": 0, "max": 0}
	var values := _frame_costs.slice(0, _frame_costs_filled)
	values.sort()
	var total := 0
	for value in values:
		total += value
	return {
		"mean": roundi(float(total) / values.size()),
		"p99": values[ceili(values.size() * 0.99) - 1],
		"max": values[-1],
	}


static func _percent(share: float) -> float:
	return snappedf(share * 100.0, 0.1) if share >= 0.0 else -1.0


# [param ticks] in milliseconds; −1 for −1.
static func _ms(ticks: int) -> int:
	return roundi(ticks * 1000.0 / Engine.physics_ticks_per_second) if ticks >= 0 else -1


func _is_running() -> bool:
	return _state != State.IDLE and _state != State.CLOSED


# Whether the session asked to end at the end of this tick.
func _is_ending() -> bool:
	return _requested != CloseReason.NONE


func _can_start() -> Error:
	if _closing:
		return ERR_BUSY
	if _is_running():
		return ERR_ALREADY_IN_USE
	if not is_inside_tree():
		return ERR_UNCONFIGURED
	var problems := PackedStringArray()
	if kinds != null:
		problems.append_array(kinds.get_problems())
	if schemas != null:
		problems.append_array(schemas.get_problems())
	for problem in problems:
		push_error("NetSession: " + problem)
	return ERR_INVALID_DATA if not problems.is_empty() else OK


func _set_state(state: State) -> void:
	if _state != state:
		_state = state
		_note("state " + State.keys()[state])
		state_changed.emit(state)


func _ticks_of(seconds: float) -> int:
	return ceili(seconds * Engine.physics_ticks_per_second)


func _prepare() -> void:
	_clear()
	var config := settings if settings != null else NetSessionSettings.new()
	for problem in config.get_problems():
		push_warning("NetSession: " + problem)
	_lost_ticks = _ticks_of(config.lost_after)
	_client_lost_ticks = _ticks_of(config.client_lost_after)
	_reconnect_ticks = _ticks_of(config.reconnect_after)
	_window_ticks = _ticks_of(config.return_window)
	_attempt_ticks = _ticks_of(config.attempt_timeout)
	_connect_ticks = _ticks_of(config.connect_timeout)
	_hello_ticks = maxi(_ticks_of(config.hello_interval), 1)
	_busy_ticks = _ticks_of(config.busy_slot_window)
	_max_players = config.max_players
	_pool = config.max_players * config.peers_per_player
	_return_path = config.return_file
	_delay_ticks = config.interpolation_delay * Engine.physics_ticks_per_second
	_input_queue_frames = config.input_queue_frames
	_input_idle_ticks = _ticks_of(config.input_idle_time)
	_commands_per_second = config.commands_per_second
	_slot_budget = float(config.slot_budget) / Engine.physics_ticks_per_second
	_server_budget = float(config.server_budget) / Engine.physics_ticks_per_second
	_server_left = 0.0
	_turn = 0
	_tick = 0
	_close_reason = CloseReason.NONE
	_cost_usec.resize(_Cost.size())
	_cost_usec.fill(0)
	_sent_bytes.clear()
	_frame_costs.resize(DEBUG_COST_SECONDS * Engine.physics_ticks_per_second)
	_frame_costs.fill(0)
	_frame_cost_at = 0
	_frame_costs_filled = 0
	_cost_mark = 0
	_newest_server_tick = -1
	# The commands' codes are their places among the names in order: the same on every side with the same table.
	var names: Array = _commands.keys()
	names.sort_custom(func(first: StringName, second: StringName) -> bool: return str(first) < str(second))
	_command_list.clear()
	var described := PackedStringArray()
	for command_name: StringName in names:
		var command: Command = _commands[command_name]
		command.code = _command_list.size()
		_command_list.append(command)
		described.append("%s:%s:%s" % [command.name, command.argument_types, command.epoch_bound])
	var hashing := HashingContext.new()
	hashing.start(HashingContext.HASH_SHA256)
	hashing.update(("%d\n%d\n%s\n%s\n%s" % [game_hash, Engine.physics_ticks_per_second,
			kinds.describe() if kinds != null else "", schemas.describe() if schemas != null else "",
			"\n".join(described)]).to_utf8_buffer())
	_hello_hash = hashing.finish().decode_u32(0)


func _clear() -> void:
	_requested = CloseReason.NONE
	_in_phase = false
	_hosts.clear()
	_host_local.clear()
	_slots.clear()
	_joining.clear()
	_slot_by_peer.clear()
	_pending.clear()
	_next_slot_id = 1
	_transport = null
	_run = PackedByteArray()
	_slot_id = 0
	_slot_name = ""
	_token = PackedByteArray()
	_welcome_token = PackedByteArray()
	_return_window = 0
	_stream = NetStream.new()
	_clock = NetClock.new()
	_table_version = 0
	_table.clear()
	_link = null
	_link_peer = 0
	_attempt_host = null
	_attempt_peer = 0
	_attempt = 0
	_attempt_connected = false
	_file = null
	_pause_sources.clear()


# Ends the session now, or at the end of the tick during a phase.
func _end(reason: CloseReason) -> void:
	if _in_phase:
		if _requested == CloseReason.NONE:
			_requested = reason
	else:
		_close(reason)


func _close(reason: CloseReason, notify := true) -> void:
	_note("closed: " + CloseReason.keys()[reason])
	_closing = true
	_world._tear_down(notify)
	if _state == State.SERVING:
		for slot in _slots:
			if slot.is_connected_now():
				_send_final(_hosts[slot.host_index], slot.peer, slot.stream, NetPackets.FLAG_STOP,
						NetPackets.Code.SERVER_STOPPED)
		for slot in _joining:
			if slot.is_connected_now():
				_hosts[slot.host_index].disconnect_now(slot.peer, NetPackets.Code.SERVER_STOPPED)
		for key: Vector2i in _pending:
			_hosts[key.x].disconnect_now(key.y, NetPackets.Code.SERVER_STOPPED)
		for host in _hosts:
			host.destroy()
		if _owns_pause:
			_owns_pause = false
			_set_paused(false)
	else:
		var code := NetPackets.Code.NONE
		match reason:
			# A first connection that gives up leaves too: the server may have taken the player in already.
			CloseReason.LEFT, CloseReason.CONNECT_FAILED:
				code = NetPackets.Code.LEAVE
				if _link != null:
					_send_final(_link, _link_peer, _stream, NetPackets.FLAG_LEAVE, code)
					_link.destroy()
					_link = null
				# A new connection the server may not have bound to the slot yet says who leaves: its bare disconnect
				# would leave the slot lost until the time to come back ran out. No disconnect follows: the server would
				# drop the hellos unread with it, as ENet does. The server ends the connection once it reads one, or
				# drops it when it falls silent.
				if reason == CloseReason.LEFT and _attempt_host != null and _attempt_connected:
					var leaving := _hello_packet(true)
					for index in FINAL_PACKETS:
						_attempt_host.send(_attempt_peer, leaving)
					_attempt_host.flush()
					_attempt_host.destroy()
					_attempt_host = null
			CloseReason.PROTOCOL_ERROR:
				code = NetPackets.Code.PROTOCOL_ERROR
			CloseReason.TIMEOUT:
				code = NetPackets.Code.ATTEMPT_ABANDONED
		if _link != null:
			_drop_host(_link, _link_peer, code)
		if _attempt_host != null:
			_drop_host(_attempt_host, _attempt_peer if _attempt_connected else 0, code)
		# The player's part is over: nothing to come back to. A game that came back by its file and has not reached the
		# server keeps it: the slot may still wait, and the player may try again while the file allows it.
		if _file != null and reason != CloseReason.CONNECT_FAILED:
			_file.remove()
	_clear()
	_close_reason = reason
	_state = State.CLOSED
	_closing = false
	if notify:
		state_changed.emit(State.CLOSED)
		closed.emit(reason)


# Disconnects [param peer] of [param host] with [param code] (if both are given) and destroys the host.
func _drop_host(host: NetHost, peer: int, code: NetPackets.Code) -> void:
	if host.is_open() and peer > 0 and code != NetPackets.Code.NONE:
		host.disconnect_now(peer, code)
	host.destroy()


func _on_physics_frame() -> void:
	if not _is_running():
		return
	if not get_tree().paused:
		_tick += 1
	var time := Time.get_ticks_usec()
	_in_phase = true
	if _state == State.SERVING:
		_receive_server()
		if _requested == CloseReason.NONE:
			_check_slots()
	else:
		_receive_client()
		if _requested == CloseReason.NONE:
			_check_client()
	time = _count(_Cost.RECEIVE, time)
	if _requested == CloseReason.NONE and not get_tree().paused:
		_world._run_commands()
		if _requested == CloseReason.NONE:
			_world._apply(false)
	_count(_Cost.APPLY, time)
	_end_phase()


# A phase is over. A session taken out of the tree during it closes now, without signals.
func _end_phase() -> void:
	_in_phase = false
	if not is_inside_tree() and _is_running():
		_close(_requested if _requested != CloseReason.NONE else CloseReason.LEFT, false)


# The client's copies are set to the display tick before the game's nodes run their tick.
func _show_copies() -> void:
	if _is_running() and _state != State.SERVING and _requested == CloseReason.NONE and not get_tree().paused:
		var time := Time.get_ticks_usec()
		_in_phase = true
		_world._show()
		_end_phase()
		_count(_Cost.SHOW, time)


# The input phase, after the game's input nodes (priorities below 0): the server runs the objects its players control
# by their frames, a client makes the frames of its own.
func _run_input() -> void:
	if _is_running() and _requested == CloseReason.NONE and not get_tree().paused:
		var time := Time.get_ticks_usec()
		_in_phase = true
		_world._run_input()
		_end_phase()
		_count(_Cost.INPUT, time)


func _end_tick() -> void:
	if not _is_running():
		return
	var time := Time.get_ticks_usec()
	if _requested == CloseReason.NONE and not get_tree().paused:
		_in_phase = true
		_world._apply(true)
		_end_phase()
		time = _count(_Cost.APPLY, time)
	if _requested == CloseReason.NONE:
		if _state == State.SERVING:
			_world._prepare_send()
			time = _count(_Cost.PREPARE, time)
			_fill_buckets()
			# The players' packets take from the server's budget in turns.
			for index in _slots.size():
				var slot := _slots[(index + _turn) % _slots.size()]
				if slot.is_connected_now():
					_send_stream(_hosts[slot.host_index], slot.peer, slot.stream, slot)
			_turn += 1
		elif _link != null:
			_send_stream(_link, _link_peer, _stream)
		time = _count(_Cost.WRITE, time)
	if _state == State.SERVING:
		for host in _hosts:
			host.flush()
	else:
		for host: NetHost in [_link, _attempt_host]:
			if host != null:
				host.flush()
	_count(_Cost.FLUSH, time)
	_keep_frame_cost()
	if _requested != CloseReason.NONE:
		_close(_requested)
	elif _state == State.SERVING and (_owns_pause or not _pause_sources.is_empty() or get_tree().paused):
		# Players come and go, sources are freed, someone else pauses: the pause is looked at after the tick.
		_queue_pause()


# Keeps the network time of the physics frame that ends now for get_debug_facts(): all the parts counted since the
# last one ended.
func _keep_frame_cost() -> void:
	if _frame_costs.is_empty():
		return
	var total := 0
	for value in _cost_usec:
		total += value
	_frame_costs[_frame_cost_at] = mini(total - _cost_mark, 0x7FFFFFFF)
	_cost_mark = total
	_frame_cost_at = (_frame_cost_at + 1) % _frame_costs.size()
	_frame_costs_filled = mini(_frame_costs_filled + 1, _frame_costs.size())


# Adds the time since [param since] to [param cost]; returns the time now, the start of the next part.
func _count(cost: _Cost, since: int) -> int:
	var now := Time.get_ticks_usec()
	_cost_usec[cost] += now - since
	return now


# The buckets of the budgets get this tick's bytes; each holds one full packet, or one tick's bytes if more.
func _fill_buckets() -> void:
	if _server_budget > 0.0:
		_server_left = minf(_server_left + _server_budget, maxf(NetHost.MAX_PAYLOAD, _server_budget))
	if _slot_budget > 0.0:
		for slot in _slots:
			slot.budget_left = minf(slot.budget_left + _slot_budget, maxf(NetHost.MAX_PAYLOAD, _slot_budget))


# One stream packet: the head, the table of players when the server's [param slot] needs it, and the world's part as
# far as the budgets let; a packet with a leave or a stop carries only the head. The head and the table go in any case
# and take from the budgets too; a player of this process takes nothing from them.
func _send_stream(host: NetHost, peer: int, stream: NetStream, slot: PlayerSlot = null, flags := 0,
		reason := NetPackets.Code.NONE) -> void:
	var budgeted := slot != null and not slot.is_local
	var room := NetHost.MAX_PAYLOAD
	if budgeted and _slot_budget > 0.0:
		room = mini(room, floori(slot.budget_left))
	if budgeted and _server_budget > 0.0:
		room = mini(room, floori(_server_left))
	var clock := slot.clock if slot != null else _clock
	var header := NetPackets.StreamHeader.new()
	header.seq = stream.take_seq()
	header.ack = stream.received_seq
	header.ack_mask = stream.received_mask
	header.flags = flags
	header.reason = reason
	header.tick = _tick
	header.echo = clock.get_echo()
	header.wait = clock.get_wait(_tick)
	var table := slot != null and flags == 0 and slot.table_acked < _table_version \
			and (slot.table_sent < _table_version or _tick - slot.table_sent_tick >= clock.get_resend_ticks())
	if table:
		header.flags |= NetPackets.FLAG_TABLE
		slot.table_sent = _table_version
		slot.table_sent_seq = header.seq
		slot.table_sent_tick = _tick
	var buffer := StreamPeerBuffer.new()
	NetPackets.write_stream_header(buffer, header)
	if table:
		NetPackets.write_table(buffer, _table_version, _slots)
	if flags == 0:
		_world._write_part(slot, buffer, header.seq, room)
	var data := buffer.data_array
	var slot_id := slot.id if slot != null else 0
	_sent_bytes[slot_id] = _sent_bytes.get(slot_id, 0) + data.size()
	stream.count_out(data.size(), _tick)
	if budgeted and _slot_budget > 0.0:
		slot.budget_left -= data.size()
	if budgeted and _server_budget > 0.0:
		_server_left -= data.size()
	host.send(peer, data)


# The last packets of a connection, with a leave or a stop, then the disconnect with the same code.
func _send_final(host: NetHost, peer: int, stream: NetStream, flag: int, code: NetPackets.Code) -> void:
	for index in FINAL_PACKETS:
		_send_stream(host, peer, stream, null, flag, code)
	host.flush()
	host.disconnect_now(peer, code)


# --- Server ---


func _listen(transport: NetTransport) -> Error:
	var host := transport.create_host(_pool, true)
	if host == null:
		push_error("NetSession: cannot listen on %s: %s" % [transport.describe(), transport.get_error()])
		return ERR_CANT_CREATE
	_hosts.append(host)
	_host_local.append(transport.is_local())
	return OK


func _receive_server() -> void:
	for index in _hosts.size():
		var host := _hosts[index]
		while _requested == CloseReason.NONE and host.service(_event):
			var key := Vector2i(index, _event.peer)
			match _event.type:
				NetHostEvent.Type.CONNECT:
					_pending[key] = Engine.get_physics_frames()
				NetHostEvent.Type.DISCONNECT:
					_on_disconnected(key, _event.code)
				NetHostEvent.Type.RECEIVE:
					_on_server_packet(key, _event.data)


func _on_disconnected(key: Vector2i, code: int) -> void:
	_pending.erase(key)
	var slot: PlayerSlot = _slot_by_peer.get(key)
	if slot == null:
		return
	_unbind(slot)
	if code == NetPackets.Code.LEAVE:
		_slot_gone(slot, PlayerSlot.LeftReason.LEFT)
	elif code == NetPackets.Code.PROTOCOL_ERROR:
		# The game has closed on a packet it could not read and has let its return file go: it does not come back.
		_slot_gone(slot, PlayerSlot.LeftReason.PROTOCOL_ERROR)
	elif slot.state == PlayerSlot.State.ACTIVE and not _joining.has(slot):
		slot.state = PlayerSlot.State.LOST
		_slot_changed(slot_lost, slot)


func _on_server_packet(key: Vector2i, data: PackedByteArray) -> void:
	if data.size() > NetHost.MAX_PAYLOAD:
		_drop_peer(key)
		return
	match NetPackets.kind_of(data):
		NetPackets.Kind.HELLO:
			var hello := NetPackets.read_hello(data)
			if hello == null:
				_drop_peer(key)
			else:
				_on_hello(key, hello)
		NetPackets.Kind.STREAM:
			var slot: PlayerSlot = _slot_by_peer.get(key)
			# A connection without a slot sends a stream only after its slot moved to a newer one: stale.
			if slot == null:
				return
			slot.stream.count_in(data.size(), _tick)
			var reader := NetReader.of(data)
			var header := NetPackets.read_stream_header(reader)
			if header == null or not _on_slot_stream(slot, header, reader):
				_drop_peer(key)
		_:
			_drop_peer(key)


# A connection sent what cannot be read: it is dropped, and its player with it.
func _drop_peer(key: Vector2i) -> void:
	_note("dropped a connection that sent what cannot be read")
	_hosts[key.x].disconnect_now(key.y, NetPackets.Code.PROTOCOL_ERROR)
	_pending.erase(key)
	var slot: PlayerSlot = _slot_by_peer.get(key)
	if slot != null:
		_unbind(slot)
		_slot_gone(slot, PlayerSlot.LeftReason.PROTOCOL_ERROR)


func _on_hello(key: Vector2i, hello: NetPackets.Hello) -> void:
	if hello.protocol != NetPackets.PROTOCOL or hello.game_hash != _hello_hash:
		_reject(key, hello.attempt, NetPackets.Code.REJECT_VERSION)
		return
	if hello.leaving:
		_on_leaving(key, hello)
		return
	var bound: PlayerSlot = _slot_by_peer.get(key)
	if bound != null:
		# The same attempt again: the welcome was lost.
		bound.last_heard = _tick
		if hello.attempt == bound.attempt:
			_send_welcome(bound)
		return
	# Attempts of one run of a game find their slot by the run, a game started anew finds it by the token.
	var slot := _find_by_run(hello.run)
	if slot == null and not hello.token.is_empty():
		slot = _find_by_token(hello.token)
		if slot == null:
			_reject(key, hello.attempt, NetPackets.Code.REJECT_TOKEN)
			return
	# A game that holds the world of a slot found by the token played it in an earlier run: the slot has gone to a game
	# started anew since, and the server's view of it is that game's, not this world.
	if slot != null and hello.run != slot.run and hello.holds_world:
		_reject(key, hello.attempt, NetPackets.Code.REJECT_SLOT_BUSY)
		return
	if slot == null:
		if _slots.size() + _joining.size() >= _max_players:
			_reject(key, hello.attempt, NetPackets.Code.REJECT_FULL)
			return
		slot = PlayerSlot.new()
		slot.id = _next_slot_id
		_next_slot_id += 1
		slot.name = _unique_name(hello.name)
		slot.token = _crypto.generate_random_bytes(NetPackets.TOKEN_SIZE)
		slot.attempt = hello.attempt
		slot.run = hello.run
		_bind(slot, key)
		# The player is in with its game's first stream packet (_on_slot_stream).
		_joining.append(slot)
		_send_welcome(slot)
		return
	if hello.attempt <= slot.attempt:
		# An older attempt of the same game, which has moved on: free its peer.
		_hosts[key.x].reset_peer(key.y)
		_pending.erase(key)
		return
	if hello.run != slot.run and not hello.holds_world and slot.state == PlayerSlot.State.ACTIVE \
			and _tick - slot.last_heard < _busy_ticks:
		_reject(key, hello.attempt, NetPackets.Code.REJECT_SLOT_BUSY)
		return
	if slot.is_connected_now():
		_hosts[slot.host_index].reset_peer(slot.peer)
		_unbind(slot)
	slot.attempt = hello.attempt
	slot.run = hello.run
	if _joining.has(slot):
		_bind(slot, key)
		_send_welcome(slot)
		return
	slot.epoch += 1
	if not hello.holds_world:
		_world._end_commands(slot, CommandRefusal.RESTARTED)
		slot.stream = NetStream.new()
		slot.view = NetSlotView.new()
		slot.table_acked = 0
		slot.table_sent = 0
	slot.state = PlayerSlot.State.ACTIVE
	_bind(slot, key)
	_send_welcome(slot)
	_slot_changed(slot_returned, slot)


# A game leaves over a connection that may not be its slot's yet ([member NetPackets.Hello.leaving]): the slot of its run
# ends, whichever connection it has, and this connection goes. A run the slot has moved on from finds nothing.
func _on_leaving(key: Vector2i, hello: NetPackets.Hello) -> void:
	var slot := _find_by_run(hello.run)
	if slot != null and slot.is_connected_now():
		_hosts[slot.host_index].reset_peer(slot.peer)
		_unbind(slot)
	_hosts[key.x].reset_peer(key.y)
	_pending.erase(key)
	if slot != null:
		_slot_gone(slot, PlayerSlot.LeftReason.LEFT)


func _reject(key: Vector2i, attempt: int, code: NetPackets.Code) -> void:
	_note("refused attempt %d of a connection: %s" % [attempt, NetPackets.Code.find_key(code)])
	var reject := NetPackets.Reject.new()
	reject.attempt = attempt
	reject.reason = code
	var host := _hosts[key.x]
	host.send(key.y, NetPackets.write_reject(reject))
	host.flush()
	host.disconnect_now(key.y, code)
	_pending.erase(key)


func _send_welcome(slot: PlayerSlot) -> void:
	var welcome := NetPackets.Welcome.new()
	welcome.attempt = slot.attempt
	welcome.slot = slot.id
	welcome.token = slot.token
	welcome.server_tick = _tick
	welcome.return_window = _window_ticks
	welcome.next_seq = slot.stream.next_seq
	welcome.name = slot.name
	_hosts[slot.host_index].send(slot.peer, NetPackets.write_welcome(welcome))


# A stream packet of a player. Returns false if it cannot be read: the connection is dropped.
func _on_slot_stream(slot: PlayerSlot, header: NetPackets.StreamHeader, reader: NetReader) -> bool:
	if header.flags & NetPackets.FLAG_TABLE:
		return false
	if header.flags & NetPackets.FLAG_LEAVE:
		if not reader.is_done():
			return false
		_hosts[slot.host_index].reset_peer(slot.peer)
		_unbind(slot)
		_slot_gone(slot, PlayerSlot.LeftReason.LEFT)
		return true
	if _joining.has(slot):
		# The game has its welcome: the player is in.
		_joining.erase(slot)
		_slots.append(slot)
		_slot_changed(slot_joined, slot)
		if _requested != CloseReason.NONE:
			return true
	var newer := slot.stream.receive(header.seq)
	if not _world._read_part(slot, reader, header, newer):
		return false
	slot.last_heard = _tick
	slot.stream.acknowledge(header.ack, header.ack_mask)
	# A paused tree counts no ticks: a packet then would give a round trip of none.
	if newer and not get_tree().paused:
		slot.clock.note(_tick, header.tick, header.echo, header.wait)
	if NetStream.covers(header.ack, header.ack_mask, slot.table_sent_seq):
		slot.table_acked = maxi(slot.table_acked, slot.table_sent)
	if slot.state == PlayerSlot.State.LOST:
		slot.state = PlayerSlot.State.ACTIVE
		slot.epoch += 1
		_slot_changed(slot_returned, slot)
	return true


# Deadlines: connections without a hello (in physics frames, paused or not), new players whose game has said nothing
# for as long (it gave up, or its next attempt comes anew), lost players, players whose time to come back ran out.
func _check_slots() -> void:
	var frame := Engine.get_physics_frames()
	for key: Vector2i in _pending.keys():
		if frame - _pending[key] > _attempt_ticks:
			_hosts[key.x].reset_peer(key.y)
			_pending.erase(key)
	for slot: PlayerSlot in _joining.duplicate():
		if _tick - slot.last_heard > _attempt_ticks:
			if slot.is_connected_now():
				_hosts[slot.host_index].reset_peer(slot.peer)
				_unbind(slot)
			_joining.erase(slot)
	for slot: PlayerSlot in _slots.duplicate():
		if _requested != CloseReason.NONE:
			return
		var silent := _tick - slot.last_heard
		if slot.state == PlayerSlot.State.ACTIVE and silent > _lost_ticks:
			slot.state = PlayerSlot.State.LOST
			_slot_changed(slot_lost, slot)
		elif slot.state == PlayerSlot.State.LOST and silent > _window_ticks:
			if slot.is_connected_now():
				_hosts[slot.host_index].disconnect_now(slot.peer, NetPackets.Code.REJECT_TOKEN)
				_unbind(slot)
			_slot_gone(slot, PlayerSlot.LeftReason.TIMEOUT)


func _bind(slot: PlayerSlot, key: Vector2i) -> void:
	slot.host_index = key.x
	slot.peer = key.y
	slot.is_local = _host_local[key.x]
	slot.last_heard = _tick
	_slot_by_peer[key] = slot
	_pending.erase(key)


func _unbind(slot: PlayerSlot) -> void:
	_slot_by_peer.erase(Vector2i(slot.host_index, slot.peer))
	slot.host_index = -1
	slot.peer = 0


func _slot_gone(slot: PlayerSlot, reason: PlayerSlot.LeftReason) -> void:
	slot.state = PlayerSlot.State.LEFT
	slot.left_reason = reason
	if _joining.has(slot):
		# Never in the game: nobody was told of it.
		_joining.erase(slot)
		return
	_slots.erase(slot)
	_world._end_commands(slot, CommandRefusal.SLOT_LEFT)
	_slot_changed(slot_left, slot)


# The table of players changed for [param slot]: its version grows, [param what] comes with the slot, then
# [signal slots_changed], unless the session is to end.
func _slot_changed(what: Signal, slot: PlayerSlot) -> void:
	_note("player %d (%s): %s, epoch %d%s" % [slot.id, slot.name, what.get_name(), slot.epoch,
			", " + PlayerSlot.LeftReason.keys()[slot.left_reason] if slot.state == PlayerSlot.State.LEFT else ""])
	_table_version += 1
	what.emit(slot)
	if _requested == CloseReason.NONE:
		slots_changed.emit()


# Asks for a look at the pause: at once between ticks, at the next process frame during one, so that every session of
# the process sees the same pause for a whole tick.
func _queue_pause() -> void:
	if not Engine.is_in_physics_frame():
		_update_pause()
	elif not _pause_queued:
		_pause_queued = true
		get_tree().process_frame.connect(_update_pause, CONNECT_ONE_SHOT)


# Pauses the tree while a source asks and no player of another process is in; lifts the session's own pause when that
# ends, and anyone's while such a player is in.
func _update_pause() -> void:
	_pause_queued = false
	if _state != State.SERVING or _closing or not is_inside_tree():
		return
	for id: int in _pause_sources.keys():
		if not is_instance_id_valid(id):
			_pause_sources.erase(id)
	var remote := _has_remote_player()
	if not remote and not _pause_sources.is_empty():
		# A pause someone else set stays theirs: the session does not lift it when its requests end.
		if not _owns_pause and not get_tree().paused:
			_owns_pause = true
			get_tree().paused = true
	elif _owns_pause:
		_owns_pause = false
		get_tree().paused = false
	elif remote and get_tree().paused:
		push_warning("NetSession: the game was paused while players of other processes are in it: the pause is lifted."
				+ " Ask the server's session for a pause with request_pause().")
		get_tree().paused = false


# Whether a player of another process has joined, is lost or is joining.
func _has_remote_player() -> bool:
	for slot in _slots + _joining:
		if not slot.is_local:
			return true
	return false


# Sets the pause of the tree at once between ticks, at the next process frame during one; the tree does it then, so
# that a session freed meanwhile still lifts its pause.
func _set_paused(paused: bool) -> void:
	if not is_inside_tree():
		return
	var tree := get_tree()
	if Engine.is_in_physics_frame():
		tree.process_frame.connect(tree.set.bind(&"paused", paused), CONNECT_ONE_SHOT)
	else:
		tree.paused = paused


func _find_by_token(token: PackedByteArray) -> PlayerSlot:
	for slot in _slots:
		if slot.token == token:
			return slot
	return null


# The slot, joined or not yet, whose newest attempt came from the run [param run].
func _find_by_run(run: PackedByteArray) -> PlayerSlot:
	for slot in _slots + _joining:
		if slot.run == run:
			return slot
	return null


## [param asked] without control characters and marks of writing direction, without spaces at the ends and cut to
## [constant NetPackets.NAME_MAX_CHARS]; [constant DEFAULT_NAME] if nothing is left.
static func clean_name(asked: String) -> String:
	var kept := PackedStringArray()
	for index in asked.length():
		var code := asked.unicode_at(index)
		if code < 0x20 or (code >= 0x7F and code < 0xA0) or (code >= 0x200B and code <= 0x200F) \
				or (code >= 0x202A and code <= 0x202E) or (code >= 0x2066 and code <= 0x2069) \
				or code == 0x061C or code == 0xFEFF:
			continue
		kept.append(char(code))
	var name := "".join(kept).strip_edges().left(NetPackets.NAME_MAX_CHARS).strip_edges()
	return name if not name.is_empty() else DEFAULT_NAME


# [param asked], cleaned and unique among the players, those not yet in too: a repeat gets the smallest free number
# from 2. Names compare without regard to case.
func _unique_name(asked: String) -> String:
	var base := clean_name(asked)
	var taken := {}
	for slot in _slots + _joining:
		taken[slot.name.to_lower()] = true
	var name := base
	var number := 2
	while taken.has(name.to_lower()):
		var suffix := " %d" % number
		name = base.left(NetPackets.NAME_MAX_CHARS - suffix.length()).strip_edges() + suffix
		number += 1
	return name


# --- Client ---


# Starts a new connection to the server. Returns false if the transport cannot make one.
func _start_attempt() -> bool:
	_attempt += 1
	_attempt_connected = false
	_attempt_deadline = _tick + _attempt_ticks
	var host := _transport.create_host(1, false)
	if host == null:
		push_warning("NetSession: no connection over %s: %s" % [_transport.describe(), _transport.get_error()])
		return false
	var peer := host.connect_to(_address, _port)
	if peer < 0:
		host.destroy()
		return false
	_note("attempt %d to %s:%d" % [_attempt, _address, _port])
	_attempt_host = host
	_attempt_peer = peer
	# A game that crashes now comes back with a newer attempt than this one.
	if _file != null:
		_write_file()
	return true


func _drop_attempt() -> void:
	if _attempt_host != null:
		_drop_host(_attempt_host, _attempt_peer if _attempt_connected else 0, NetPackets.Code.ATTEMPT_ABANDONED)
		_attempt_host = null


func _receive_client() -> void:
	for host: NetHost in [_link, _attempt_host]:
		while host != null and _requested == CloseReason.NONE and host.is_open() and host.service(_event):
			if host == _link:
				_on_link_event()
			elif host == _attempt_host:
				_on_attempt_event()


func _on_link_event() -> void:
	match _event.type:
		NetHostEvent.Type.DISCONNECT:
			_note("the connection ended, code %d" % _event.code)
			var reason := _reason_of(_event.code)
			if reason != CloseReason.NONE:
				_end(reason)
				return
			# The transport dropped the connection: lost, and a new one will be tried; a first connection tries the
			# next one in this tick's deadlines.
			_link.destroy()
			_link = null
			if _state == State.CONNECTED:
				_lose()
			elif _state == State.CONNECTING:
				_attempt_deadline = _tick
		NetHostEvent.Type.RECEIVE:
			if _event.data.size() > NetHost.MAX_PAYLOAD:
				_end(CloseReason.PROTOCOL_ERROR)
			elif NetPackets.kind_of(_event.data) == NetPackets.Kind.STREAM:
				_on_client_stream(_event.data)


func _on_attempt_event() -> void:
	match _event.type:
		NetHostEvent.Type.CONNECT:
			_attempt_connected = true
			_send_hello()
		NetHostEvent.Type.DISCONNECT:
			var reason := _reason_of(_event.code)
			if reason != CloseReason.NONE:
				_end(reason)
			else:
				# The attempt failed: the next one starts in this tick's deadlines.
				_attempt_host.destroy()
				_attempt_host = null
				_attempt_deadline = _tick
		NetHostEvent.Type.RECEIVE:
			if _event.data.size() > NetHost.MAX_PAYLOAD:
				_end(CloseReason.PROTOCOL_ERROR)
				return
			match NetPackets.kind_of(_event.data):
				NetPackets.Kind.WELCOME:
					var welcome := NetPackets.read_welcome(_event.data)
					# A player's slot never changes; before the player is in, a later attempt may get another one.
					if welcome == null or (not _token.is_empty() and _slot_id != 0 and welcome.slot != _slot_id):
						_end(CloseReason.PROTOCOL_ERROR)
					elif welcome.attempt == _attempt:
						_on_welcome(welcome)
				NetPackets.Kind.REJECT:
					var reject := NetPackets.read_reject(_event.data)
					if reject == null:
						_end(CloseReason.PROTOCOL_ERROR)
					elif reject.attempt == _attempt:
						_end(_reason_of(reject.reason))


func _send_hello() -> void:
	_attempt_host.send(_attempt_peer, _hello_packet(false))
	_next_hello = _tick + _hello_ticks
	# Once a hello has gone, the old connection coming back no longer counts: the server may already have moved the
	# slot to this attempt. It is dropped, and the server frees its peer.
	if _link != null:
		_drop_host(_link, _link_peer, NetPackets.Code.ATTEMPT_ABANDONED)
		_link = null


# The hello of this attempt; with [param leaving], the one that says the game leaves.
func _hello_packet(leaving: bool) -> PackedByteArray:
	var hello := NetPackets.Hello.new()
	hello.game_hash = _hello_hash
	hello.attempt = _attempt
	hello.holds_world = _holds_world
	hello.leaving = leaving
	hello.token = _token
	hello.run = _run
	hello.name = _asked_name
	return NetPackets.write_hello(hello)


func _on_welcome(welcome: NetPackets.Welcome) -> void:
	_note("welcome to slot %d (%s), attempt %d" % [welcome.slot, welcome.name, welcome.attempt])
	_slot_id = welcome.slot
	_slot_name = welcome.name
	_welcome_token = welcome.token
	_return_window = welcome.return_window
	if not _holds_world:
		_stream = NetStream.new()
		_stream.floor_seq = welcome.next_seq
	if _link != null:
		_link.destroy()
	_link = _attempt_host
	_link_peer = _attempt_peer
	_attempt_host = null
	_attempt_connected = false
	_last_heard = _tick
	_last_ack_growth = _tick
	# A first connection is in once the server's first stream packet comes: the server has taken the player in then.
	# It waits for that packet as long as for an answer, as the server waits for the game's first one.
	if _state == State.CONNECTING:
		_attempt_deadline = _tick + _attempt_ticks
	else:
		_enter()


# The player is in: the slot and its token are the player's.
func _enter() -> void:
	_token = _welcome_token
	_last_ack_growth = _tick
	_claim_file()
	_set_state(State.CONNECTED)


# Takes the return file, unless another running game holds it.
func _claim_file() -> void:
	if _file == null and not _return_path.is_empty():
		var current := NetReturnFile.read(_return_path)
		if current != null and current.token != _token and current.is_held():
			return
		_file = NetReturnFile.new()
		_file.path = _return_path
		_file.address = _address
		_file.port = _port
	if _file != null:
		_write_file()


# Writes the heartbeat once a second of real time: a paused tree still holds the file.
func _keep_file() -> void:
	if _file == null or Time.get_ticks_msec() < _next_heartbeat:
		return
	var current := NetReturnFile.read(_file.path)
	if current != null and current.token != _token and current.is_held():
		# Another running game took the file while this one stalled: it is the other's now.
		_file = null
		return
	_write_file()


func _write_file() -> void:
	_file.token = _token
	_file.attempt = _attempt
	_file.name = _slot_name if not _slot_name.is_empty() else _asked_name
	# Before the first welcome of this game the server's time is not known: what the file had stays.
	if _return_window > 0:
		_file.heard = NetReturnFile.now() - float(_tick - _last_contact()) / Engine.physics_ticks_per_second
		_file.window = float(_return_window) / Engine.physics_ticks_per_second
	if _file.write() != OK:
		push_warning("NetSession: cannot write the return file %s." % _file.path)
	_next_heartbeat = Time.get_ticks_msec() + 1000


func _on_client_stream(data: PackedByteArray) -> void:
	var reader := NetReader.of(data)
	var header := NetPackets.read_stream_header(reader)
	if header == null or header.flags & NetPackets.FLAG_LEAVE:
		_end(CloseReason.PROTOCOL_ERROR)
		return
	_stream.count_in(data.size(), _tick)
	if header.seq < _stream.floor_seq:
		return
	_last_heard = _tick
	_heard_since_lost = true
	# Only a packet newer than every one before is used and acknowledged: an older one could bring back what a newer
	# one has taken away.
	var newer := _stream.receive(header.seq, false)
	if _stream.acknowledge(header.ack, header.ack_mask):
		_last_ack_growth = _tick
		_acked_since_lost = true
	if header.flags & NetPackets.FLAG_STOP:
		_end(CloseReason.SERVER_STOPPED)
		return
	if _state == State.CONNECTING:
		# A newer attempt that has said no hello yet is not needed.
		_drop_attempt()
		_enter()
		if _requested != CloseReason.NONE:
			return
	if newer:
		_newest_server_tick = maxi(_newest_server_tick, header.tick)
		# A paused tree counts no ticks: a packet then would give a round trip of none.
		if not get_tree().paused:
			_clock.note(_tick, header.tick, header.echo, header.wait)
			_clock.note_server_tick(_tick, header.tick)
		if (header.flags & NetPackets.FLAG_TABLE and not _read_table(reader)) \
				or not _world._read_part(null, reader, header, true):
			_end(CloseReason.PROTOCOL_ERROR)
			return
	if _heard_since_lost and _acked_since_lost and (_state == State.LOST or _state == State.RECONNECTING):
		# The old connection works again before a new one has said hello.
		_drop_attempt()
		_set_state(State.CONNECTED)


# Takes the server's table of players. Returns false if it cannot be read.
func _read_table(reader: NetReader) -> bool:
	var entries: Array[NetPackets.TableEntry] = []
	var version := NetPackets.read_table(reader, entries)
	if version < 0:
		return false
	if version != _table_version:
		_table_version = version
		_table.clear()
		for entry in entries:
			var slot := PlayerSlot.new()
			slot.id = entry.slot
			slot.name = entry.name
			slot.state = entry.state
			_table.append(slot)
		slots_changed.emit()
	return true


func _check_client() -> void:
	_keep_file()
	match _state:
		State.CONNECTING:
			if _tick >= _connect_deadline:
				_end(CloseReason.CONNECT_FAILED)
			else:
				_keep_attempt()
		State.CONNECTED:
			if _tick - _last_heard > _client_lost_ticks or _tick - _last_ack_growth > _client_lost_ticks:
				_lose()
		State.LOST, State.RECONNECTING:
			if _tick - _last_contact() > _return_window:
				_end(CloseReason.TIMEOUT)
			elif _state == State.LOST:
				if _tick - _lost_at >= _reconnect_ticks:
					_set_state(State.RECONNECTING)
					_holds_world = true
					_start_attempt()
			else:
				_keep_attempt()


# One attempt at a time: a new one when the server has not let this one in within attempt_timeout (it drops such a
# connection by then) of its start or of its welcome, hellos meanwhile.
func _keep_attempt() -> void:
	if _tick >= _attempt_deadline:
		_drop_attempt()
		_start_attempt()
	elif _attempt_connected and _tick >= _next_hello:
		_send_hello()


# Client: the last tick both ways worked, as far as this game knows: the server's packets come and acknowledge this
# game's. The server counts the time to come back from the last packet it heard; packets that only come from it while
# this game's are lost on the way give no more time.
func _last_contact() -> int:
	return mini(_last_heard, _last_ack_growth)


func _lose() -> void:
	_lost_at = _tick
	_heard_since_lost = false
	_acked_since_lost = false
	_set_state(State.LOST)


static func _reason_of(code: int) -> CloseReason:
	match code:
		NetPackets.Code.SERVER_STOPPED:
			return CloseReason.SERVER_STOPPED
		NetPackets.Code.PROTOCOL_ERROR:
			return CloseReason.PROTOCOL_ERROR
		NetPackets.Code.REJECT_VERSION:
			return CloseReason.VERSION
		NetPackets.Code.REJECT_FULL:
			return CloseReason.FULL
		NetPackets.Code.REJECT_TOKEN:
			return CloseReason.TOKEN_EXPIRED
		NetPackets.Code.REJECT_SLOT_BUSY:
			return CloseReason.SLOT_BUSY
	return CloseReason.NONE
