extends "res://tests/check_suite.gd"
## The connection overlay of a player's game ([NetConnectionOverlay]) on a [LoopbackNetwork]: it shows the first
## connection, a lost connection with the time left to come back and the end with its reason, and is hidden while the
## game plays connected. The time left keeps a round trip of packets in reserve and so reaches 0 that long before the
## game gives up. «Leave» leaves at once while connecting, lost and coming back, also with the tree paused; a key of
## play never presses it, a key does once the player has put the focus into it. Every reason of an end shows its line
## and waits for the button, which gives [signal NetConnectionOverlay.finished] once; leaving and a stop give it at
## once. Real ends show their lines: a full server, another version, a stopped server, a server that never answers. A
## game's own message wins over its leave and is used once; a game that starts again from [signal
## NetConnectionOverlay.finished] sees the overlay connect again. Deadlines are short, so that the checks take seconds
## of game time.

const Sessions := preload("res://tests/net_session_checks.gd")
const OVERLAY := "res://addons/iso_orbit/network/ui/net_connection_overlay.tscn"
const SERVER := "10.0.0.1"
const PORT := 7000

# The sessions and overlays of a check live here; it is freed at the end of the check.
var _box: Node
var _network: LoopbackNetwork
var _server: NetSession
# The players' addresses given so far in the check.
var _addresses := 0


func _checks() -> Array[Callable]:
	return [_check_shown, _check_time_left, _check_leave, _check_keys, _check_reasons, _check_ends,
			_check_close_message, _check_start_again, _check_paused]


# --- Setup ---


# A server with [param server_settings], the checks' own if null, on a loopback network of [param latency] ms. With
# [param local] its players count as players of its own process.
func _begin(title: String, latency := 30.0, server_settings: NetSessionSettings = null, local := false) -> void:
	print("\n== overlay: %s" % title)
	_box = Node.new()
	_box.name = &"NetOverlayChecks"
	_tree.root.add_child(_box)
	_network = LoopbackNetwork.new()
	_network.latency_msec = latency
	_addresses = 0
	_server = _session(server_settings)
	var listening := _network.create_transport(SERVER, PORT)
	listening.local = local
	var transports: Array[NetTransport] = [listening]
	_expect(_server.start_server(transports) == OK, "the server starts")


func _end() -> void:
	_box.free()
	_box = null
	_server = null
	_network = null
	await _ticks(2)


func _session(settings: NetSessionSettings = null) -> NetSession:
	var session := NetSession.new()
	session.settings = settings if settings != null else Sessions._fast_settings()
	_box.add_child(session)
	return session


# A player's game: a session of [param settings] and its overlay; [param heard] gets each reason of
# [signal NetConnectionOverlay.finished].
func _game(heard: Array, settings: NetSessionSettings = null) -> NetConnectionOverlay:
	var overlay := (load(OVERLAY) as PackedScene).instantiate() as NetConnectionOverlay
	overlay.session = _session(settings)
	overlay.finished.connect(func(reason: NetSession.CloseReason) -> void: heard.append(reason))
	_box.add_child(overlay)
	return overlay


# The next address of a player.
func _address() -> String:
	_addresses += 1
	return "10.0.0.%d" % (_addresses + 1)


# [param overlay]'s game joins from [param address] the server at [param port].
func _start(overlay: NetConnectionOverlay, address: String, port := PORT) -> void:
	overlay.session.start_client(_network.create_transport(address), SERVER, port, "Wanderer")


func _wait_state(session: NetSession, state: NetSession.State, max_ticks: int) -> bool:
	await _wait_until(func() -> bool: return session.get_state() == state, max_ticks)
	return session.get_state() == state


# What [param overlay] shows: "hidden", or its line, then "time" when the time line shows, then its buttons.
static func _shows(overlay: NetConnectionOverlay) -> String:
	if not overlay.visible:
		return "hidden"
	var parts := PackedStringArray([overlay.message_label.text])
	if overlay.time_label.visible:
		parts.append("time")
	if overlay.leave_button.visible:
		parts.append("Leave")
	if overlay.confirm_button.visible:
		parts.append("OK")
	return " | ".join(parts)


# The whole seconds the time line of [param overlay] shows; −1 while it shows none.
static func _seconds_shown(overlay: NetConnectionOverlay) -> int:
	if not overlay.visible or not overlay.time_label.visible:
		return -1
	var found := RegEx.create_from_string("\\d+").search(overlay.time_label.text)
	return found.get_string().to_int() if found != null else -1


# A click of the left button in the middle of [param control].
func _click(control: Control) -> void:
	var at := control.get_global_rect().get_center()
	_send_button(MOUSE_BUTTON_LEFT, true, at)
	await _frames(1)
	_send_button(MOUSE_BUTTON_LEFT, false, at)
	await _frames(2)


# The focus owner of the main window, or null.
func _focus() -> Control:
	return _tree.root.gui_get_focus_owner()


# --- Checks ---


func _check_shown() -> void:
	_begin("what the overlay shows follows the session")
	var heard := []
	var overlay := _game(heard)
	var client := overlay.session
	var quiet := _game([])
	quiet.show_while_connecting = false
	await _frames(2)
	var before := _shows(overlay)
	var address := _address()
	_start(overlay, address)
	_start(quiet, _address())
	await _frames(1)
	var connecting := _shows(overlay)
	var quiet_connecting := _shows(quiet)
	await _wait_state(client, NetSession.State.CONNECTED, 60)
	await _wait_state(quiet.session, NetSession.State.CONNECTED, 60)
	var connected := _shows(overlay)
	_network.outage(address, 1500.0)
	await _wait_state(client, NetSession.State.LOST, 60)
	await _frames(1)
	var lost := _shows(overlay)
	var focus := _focus()
	var seconds: Array[int] = []
	var states: Array[String] = []
	await _wait_until(func() -> bool:
		var state: String = NetSession.State.keys()[client.get_state()]
		if states.is_empty() or states.back() != state:
			states.append(state)
		if client.get_state() != NetSession.State.CONNECTED:
			seconds.append(_seconds_shown(overlay))
		return client.get_state() == NetSession.State.CONNECTED, 200)
	await _frames(1)
	var back := _shows(overlay)
	var down := true
	for index in range(1, seconds.size()):
		down = down and seconds[index] <= seconds[index - 1]
	print("before %s; connecting %s (off: %s); connected %s; lost %s, focus %s; states %s; seconds %s .. %s; back %s"
			% [before, connecting, quiet_connecting, connected, lost, focus, states, seconds.front(), seconds.back(),
			back])
	_expect(before == "hidden" and connected == "hidden" and back == "hidden",
			"hidden before the start and while the game plays connected")
	_expect(connecting == overlay.connecting_text + " | Leave" and quiet_connecting == "hidden",
			"the first connection shows with «Leave», unless the game shows its own screen")
	_expect(lost == overlay.lost_text + " | time | Leave"
			and (focus == null or not overlay.panel.is_ancestor_of(focus)),
			"a lost connection shows with the time left and «Leave», and takes no focus")
	_expect(states.has("RECONNECTING") and not seconds.is_empty() and seconds.min() >= 0 and seconds.max() <= 6
			and down, "the time line goes down while the game tries to come back, and never below 0")
	_expect(heard.is_empty(), "nothing is finished")
	await _end()


func _check_time_left() -> void:
	_begin("the time left keeps a round trip in reserve: 0 that long before the game gives up", 100.0)
	var heard := []
	var overlay := _game(heard)
	var client := overlay.session
	var address := _address()
	_start(overlay, address)
	await _wait_state(client, NetSession.State.CONNECTED, 60)
	await _ticks(30)
	var round_trip := client.get_round_trip()
	_network.outage(address, INF)
	var samples: Array[float] = []
	await _wait_until(func() -> bool:
		if client.get_state() in [NetSession.State.LOST, NetSession.State.RECONNECTING]:
			samples.append(client.get_return_time_left())
		return client.get_state() == NetSession.State.CLOSED, 500)
	var at_zero := samples.count(0.0)
	var window := 6.0
	await _frames(2)
	var ended := _shows(overlay)
	var focused := overlay.confirm_button.has_focus()
	print("round trip %d ticks; time left from %.3f s, 0 for the last %d ticks; closed %s; shows %s"
			% [round_trip, samples.front() if not samples.is_empty() else -1.0, at_zero,
			NetSession.CloseReason.keys()[client.get_close_reason()], ended])
	_expect(round_trip >= 10 and not samples.is_empty() and samples.min() >= 0.0
			and samples.front() <= window - round_trip / 60.0, "the time left is the window less the round trip")
	_expect(absi(at_zero - round_trip) <= 2, "it reaches 0 a round trip before the game gives up")
	_expect(client.get_close_reason() == NetSession.CloseReason.TIMEOUT
			and ended == overlay.timeout_text + " | OK" and focused,
			"the end shows that the game could not come back, with the focus on the button")
	await _click(overlay.confirm_button)
	_expect(heard == [NetSession.CloseReason.TIMEOUT] and _shows(overlay) == "hidden",
			"the button gives finished once and hides the overlay")
	await _end()


func _check_leave() -> void:
	_begin("«Leave» leaves at once while connecting, lost and coming back")
	# The lost game waits longer before it tries a new connection, so that a click lands while it is lost.
	var patient := Sessions._fast_settings()
	patient.reconnect_after = 2.0
	var cases := {
		NetSession.State.CONNECTING: Sessions._fast_settings(),
		NetSession.State.LOST: patient,
		NetSession.State.RECONNECTING: Sessions._fast_settings(),
	}
	var results: Array[String] = []
	for state: NetSession.State in cases:
		var heard := []
		var overlay := _game(heard, cases[state])
		var client := overlay.session
		var address := _address()
		if state == NetSession.State.CONNECTING:
			# The server never hears the first hello.
			_network.outage(address, INF)
		_start(overlay, address)
		if state != NetSession.State.CONNECTING:
			await _wait_state(client, NetSession.State.CONNECTED, 60)
			_network.outage(address, INF)
		await _wait_state(client, state, 120)
		await _frames(1)
		var shown := _shows(overlay)
		var before := client.get_state()
		await _click(overlay.leave_button)
		results.append("%s: %s, after the click %s %s, finished %s, %s" % [NetSession.State.keys()[state],
				NetSession.State.keys()[before], NetSession.State.keys()[client.get_state()],
				NetSession.CloseReason.keys()[client.get_close_reason()],
				heard.map(func(reason: int) -> String: return NetSession.CloseReason.keys()[reason]), _shows(overlay)])
		_expect(before == state and shown.ends_with("| Leave") and client.get_state() == NetSession.State.CLOSED
				and client.get_close_reason() == NetSession.CloseReason.LEFT
				and heard == [NetSession.CloseReason.LEFT] and _shows(overlay) == "hidden",
				"%s: a click on «Leave» leaves at once and finishes" % NetSession.State.keys()[state])
	print("\n".join(results))
	_expect(_server.get_slots().size() == 2, "the server never took in the game that left while connecting")
	await _end()


func _check_keys() -> void:
	_begin("a key of play never presses «Leave»; a key does once the player has put the focus into it")
	var heard := []
	var patient := Sessions._fast_settings()
	patient.reconnect_after = 2.0
	var overlay := _game(heard, patient)
	var client := overlay.session
	var address := _address()
	_start(overlay, address)
	await _wait_state(client, NetSession.State.CONNECTED, 60)
	_network.outage(address, INF)
	await _wait_state(client, NetSession.State.LOST, 60)
	await _frames(1)
	for key: Key in [KEY_SPACE, KEY_ENTER, KEY_KP_ENTER]:
		_send_key(key)
		await _frames(1)
	var still := client.get_state()
	var finished_before := heard.duplicate()
	overlay.leave_button.grab_focus()
	_send_key(KEY_ENTER)
	await _frames(2)
	print("after Space and Enter %s; with the focus and Enter %s, finished %s" % [NetSession.State.keys()[still],
			NetSession.State.keys()[client.get_state()], heard])
	_expect(still == NetSession.State.LOST and finished_before.is_empty(), "Space and Enter of play do not leave")
	_expect(client.get_state() == NetSession.State.CLOSED and heard == [NetSession.CloseReason.LEFT],
			"Enter leaves once the focus is on «Leave»")
	await _end()


func _check_reasons() -> void:
	_begin("every end shows its reason and waits for the button; leaving and a stop end at once")
	var heard := []
	var overlay := _game(heard)
	await _frames(2)
	var texts := {
		NetSession.CloseReason.TIMEOUT: overlay.timeout_text,
		NetSession.CloseReason.TOKEN_EXPIRED: overlay.token_expired_text,
		NetSession.CloseReason.SLOT_BUSY: overlay.slot_busy_text,
		NetSession.CloseReason.VERSION: overlay.version_text,
		NetSession.CloseReason.FULL: overlay.full_text,
		NetSession.CloseReason.CONNECT_FAILED: overlay.connect_failed_text,
		NetSession.CloseReason.SERVER_STOPPED: overlay.server_stopped_text,
		NetSession.CloseReason.PROTOCOL_ERROR: overlay.protocol_error_text,
	}
	var wrong: Array[String] = []
	for reason: NetSession.CloseReason in NetSession.CloseReason.values():
		if reason == NetSession.CloseReason.NONE:
			continue
		var reason_name: String = NetSession.CloseReason.keys()[reason]
		heard.clear()
		# The session's last word, as a session that ends says it.
		overlay.session.closed.emit(reason)
		await _frames(2)
		if not texts.has(reason):
			if _shows(overlay) != "hidden" or heard != [reason]:
				wrong.append("%s: %s, finished %s" % [reason_name, _shows(overlay), heard])
			continue
		var shown := _shows(overlay)
		var focused := overlay.confirm_button.has_focus()
		var early := heard.duplicate()
		await _click(overlay.confirm_button)
		var after := _shows(overlay)
		await _click(overlay.confirm_button)
		if shown != texts[reason] + " | OK" or not focused or not early.is_empty() or heard != [reason] \
				or after != "hidden":
			wrong.append("%s: %s, focus %s, finished %s before and %s after, then %s" % [reason_name, shown, focused,
					early, heard, after])
	print("wrong: %s" % [wrong])
	_expect(wrong.is_empty(), "each reason shows its line, the button finishes once; LEFT and STOPPED finish at once")
	await _end()


func _check_ends() -> void:
	var full := Sessions._fast_settings()
	full.max_players = 1
	_begin("real ends show their lines: a full server, another version, a server that never answers, a stop", 30.0,
			full)
	var games: Array[NetConnectionOverlay] = []
	for index in 4:
		games.append(_game([]))
	_start(games[0], _address())
	await _wait_state(games[0].session, NetSession.State.CONNECTED, 60)
	games[1].session.game_hash = 1
	_start(games[1], _address())
	_start(games[2], _address())
	# Nobody listens on the next port.
	_start(games[3], _address(), PORT + 1)
	await _wait_until(func() -> bool:
		return games.slice(1).all(func(game: NetConnectionOverlay) -> bool:
			return game.session.get_state() == NetSession.State.CLOSED), 240)
	_server.stop()
	await _wait_state(games[0].session, NetSession.State.CLOSED, 30)
	await _frames(1)
	var shown: Array[String] = []
	for game in games:
		shown.append("%s: %s" % [NetSession.CloseReason.keys()[game.session.get_close_reason()], _shows(game)])
	print("\n".join(shown))
	var expected: Array[String] = [
		"SERVER_STOPPED: %s | OK" % games[0].server_stopped_text,
		"VERSION: %s | OK" % games[1].version_text,
		"FULL: %s | OK" % games[2].full_text,
		"CONNECT_FAILED: %s | OK" % games[3].connect_failed_text,
	]
	_expect(shown == expected, "each end shows its line with the button")
	await _end()


func _check_close_message() -> void:
	_begin("a game's own message wins over its leave and is used once")
	var heard := []
	var overlay := _game(heard)
	var client := overlay.session
	_start(overlay, _address())
	await _wait_state(client, NetSession.State.CONNECTED, 60)
	var message := "The level could not be loaded"
	overlay.set_close_message(message)
	client.leave()
	await _frames(2)
	var shown := _shows(overlay)
	var early := heard.duplicate()
	await _click(overlay.confirm_button)
	var after := heard.duplicate()
	_start(overlay, _address())
	await _wait_state(client, NetSession.State.CONNECTED, 60)
	client.leave()
	await _frames(2)
	print("shows %s, finished %s before the button and %s after; the next leave shows %s, finished %s"
			% [shown, early, after, _shows(overlay), heard])
	_expect(shown == message + " | OK" and early.is_empty() and after == [NetSession.CloseReason.LEFT],
			"the game's message shows on its leave and waits for the button")
	_expect(_shows(overlay) == "hidden" and heard == [NetSession.CloseReason.LEFT, NetSession.CloseReason.LEFT],
			"the next leave ends at once")
	await _end()


func _check_start_again() -> void:
	_begin("a game that starts again from finished sees the overlay connect again")
	var heard := []
	var overlay := _game(heard)
	var client := overlay.session
	var address := _address()
	var joins := [0]
	_server.slot_joined.connect(func(_slot: PlayerSlot) -> void: joins[0] += 1)
	overlay.finished.connect(func(_reason: NetSession.CloseReason) -> void:
		if heard.size() == 1:
			_start(overlay, address))
	_start(overlay, address)
	await _wait_state(client, NetSession.State.CONNECTED, 60)
	client.leave()
	await _frames(1)
	var again := _shows(overlay)
	var state := client.get_state()
	await _wait_state(client, NetSession.State.CONNECTED, 60)
	await _frames(1)
	print("after the leave %s %s; then %s, joins %d" % [NetSession.State.keys()[state], again, _shows(overlay),
			joins[0]])
	_expect(state == NetSession.State.CONNECTING and again == overlay.connecting_text + " | Leave",
			"the overlay shows the new connection, not the old end")
	_expect(_shows(overlay) == "hidden" and joins[0] == 2 and heard == [NetSession.CloseReason.LEFT],
			"the game plays again")
	await _end()


func _check_paused() -> void:
	# The player is of the server's own process: a server lifts a pause it did not set while a player of another
	# process is in (NetSession.request_pause()), and here the tree must stay paused.
	_begin("«Leave» works with the tree paused", 30.0, null, true)
	var heard := []
	var patient := Sessions._fast_settings()
	patient.reconnect_after = 2.0
	var overlay := _game(heard, patient)
	var client := overlay.session
	var address := _address()
	_start(overlay, address)
	await _wait_state(client, NetSession.State.CONNECTED, 60)
	_network.outage(address, INF)
	await _wait_state(client, NetSession.State.LOST, 60)
	_tree.paused = true
	await _frames(1)
	await _click(overlay.leave_button)
	var held := _tree.paused
	var state := client.get_state()
	_tree.paused = false
	print("paused %s, after the click %s, finished %s" % [held, NetSession.State.keys()[state], heard])
	_expect(held and state == NetSession.State.CLOSED and heard == [NetSession.CloseReason.LEFT],
			"a click on «Leave» leaves while the tree is paused")
	await _end()
