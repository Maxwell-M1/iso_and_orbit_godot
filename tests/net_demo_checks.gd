extends "res://tests/check_suite.gd"
## The network demo itself: its server scene and players' games ([DemoNetServer], [DemoNetClient]), each game in a world
## of its own, over a [LoopbackNetwork] and once over ENet on this computer. A game joins over ENet: its hero is the
## player's predicted character, its level is the server's (its own built-in level is gone, and with it the patrols of
## its own), its hero runs without a correction, and the settings window takes the controls without pausing the game.
## A second player appears beside the first, with a column of light in the first game and none in its own; Tab hands
## the first game's camera to the second player and back. The first player uses the lever through the game's offer, and
## the server pulls it. The second travels alone: the first game's camera comes back from it, a column shows where it
## vanished, and the counts follow; the knight's line reaches the game on its level only. A lost player has the overlay
## with the time in its game and a badge in the other; it comes back, then leaves by «Leave» while lost. A following
## failure ends the part with the game's own line, a stopped server with its line, each through «OK». The launcher
## shows «Return to the game» for a return file that allows it only, and starts the local test with the right
## arguments.
##
## A host ([DemoNetHost]): the single game lets nobody in, plays the meadow with its hero predicted, stops for the
## settings window and changes the level; in it, two bots of the server on another level find places, stand in a use
## zone and on a pad, and nothing of the player's game hears them (no connection from the server's part to it), while
## the own hero's place is announced; a host with a player of another computer does not stop for a window, keeps
## the guest through a loss, takes it along to another level, and its close ends the guest's game with «The server has
## stopped»; a guest joins a host over ENet too; the two players' and the overlay's scenarios run once more with the
## host's own game as the first player. The boot scene starts the single game, and the game without the network
## when the host scene is missing or does not load. Levels load in the background in real time, so the checks wait for
## them by the clock.

const Levels := preload("res://tests/net_levels_checks.gd")
const EnetChecks := preload("res://tests/net_enet_checks.gd")
const SERVER_SCENE := "res://gdscript/network/net_server.tscn"
const CLIENT_SCENE := "res://gdscript/network/net_client.tscn"
const LAUNCHER_SCENE := "res://gdscript/network/net_launcher.tscn"
const HOST_SCENE := "res://gdscript/network/net_host.tscn"
const BOOT_SCENE := "res://gdscript/boot.tscn"
const GAME_SCENE := "res://gdscript/main.tscn"
const MEADOW := Levels.MEADOW
const SERVER := "10.0.0.1"
const PORT := 7000
const ENET_SERVER := "127.0.0.1"
const LEVER := ^"Things/Lever"
const KNIGHT := ^"NavigationRegion3D/Characters/Knight"
const PAD := ^"Travel/IslandPad"
## The island's pad back to the meadow.
const HOME_PAD := ^"Travel/HomePad"
# How long a level may take to come, in real time, s.
const LOAD_SECONDS := 60.0

var _box: Node
var _network: LoopbackNetwork
var _server: DemoNetServer
var _world: NetWorld
var _clients: Array[DemoNetClient] = []
# The columns of light each player's game has shown.
var _columns := {}
# The port over ENet; 0 while the checks play on the loopback network.
var _enet_port := 0


func _checks() -> Array[Callable]:
	return [_check_join_over_enet, _check_two_players.bind(false), _check_watched_into_loading_level,
			_check_overlay.bind(false), _check_launcher,
			_check_dtls_demo, _check_single_game, _check_isolation, _check_host_with_guest, _check_debug_panel,
			_check_host_over_enet,
			_check_two_players.bind(true), _check_overlay.bind(true), _check_boot,
			_check_window_close_skips_launcher]


# --- Setup ---


# The demo's server, with the checks' settings: on the loopback network, or over ENet with [param enet].
func _begin(title: String, enet := false) -> void:
	print("\n== network demo: %s" % title)
	_box = Node.new()
	_box.name = &"NetDemoChecks"
	_tree.root.add_child(_box)
	_network = LoopbackNetwork.new()
	_network.latency_msec = 30.0
	_enet_port = EnetChecks._free_port() if enet else 0
	_server = (load(SERVER_SCENE) as PackedScene).instantiate() as DemoNetServer
	_server.session.settings = Levels.Stream._settings()
	if _enet_port != 0:
		_server.transports = [ENetTransport.new(_enet_port, ENET_SERVER)]
	else:
		_server.transports = [_network.create_transport(SERVER, PORT)]
	# The time alone runs as in a server of its own, which an embedded server never acts on.
	DemoNetGame.options = {"port": _enet_port if _enet_port != 0 else PORT, "quit-alone": "600"}
	_box.add_child(_server)
	_world = _server.session.world
	_expect(_server.session.get_state() == NetSession.State.SERVING, "the demo's server serves")


func _end() -> void:
	for client in _clients:
		if client.session.get_state() not in [NetSession.State.IDLE, NetSession.State.CLOSED]:
			client.session.leave()
	_box.free()
	_clients.clear()
	_columns.clear()
	_box = null
	_server = null
	_world = null
	_enet_port = 0
	DemoNetGame.options = {}
	await _ticks(2)
	if _tree.paused:
		_expect(false, "the check leaves the tree paused")
		_tree.paused = false


# The demo's host in a world of its own, with the checks' settings: the single game, or one that lets players of other
# computers in, over the loopback network or, with [param enet], over ENet on this computer. Returns once the host's
# own hero is in play; null with a failed expectation otherwise.
func _begin_host(title: String, single: bool, enet := false) -> DemoNetHost:
	print("\n== network demo: %s" % title)
	_box = Node.new()
	_box.name = &"NetDemoChecks"
	_tree.root.add_child(_box)
	_network = LoopbackNetwork.new()
	_network.latency_msec = 30.0
	_enet_port = EnetChecks._free_port() if enet else 0
	var remote: NetTransport = null
	if not single:
		remote = ENetTransport.new(_enet_port, ENET_SERVER) if enet else _network.create_transport(SERVER, PORT)
	var view := SubViewport.new()
	view.name = "HostWorld"
	view.own_world_3d = true
	view.size = Vector2i(1152, 648)
	_box.add_child(view)
	var host := (load(HOST_SCENE) as PackedScene).instantiate() as DemoNetHost
	host.single = single
	host.remote_transport = remote
	host.server.session.settings = Levels.Stream._settings()
	host.client.session.settings = Levels.Stream._settings()
	host.client.launcher_scene = ""
	DemoNetGame.options = {"port": _enet_port if _enet_port != 0 else PORT, "name": "Host"}
	_server = host.server
	_clients.append(host.client)
	_count_columns(host.client)
	view.add_child(host)
	_world = _server.session.world
	await _wait_for(func() -> bool: return _in_play(host.client), 30.0)
	_expect(_in_play(host.client), "the host's own game joins its server, and its hero is in play")
	return host if _in_play(host.client) else null


# A player's game of the demo joins as [param player_name], in a world of its own, with the launcher's options
# [param own] too; it stays when its part is over. Returns once its hero is in play on its level; null with a failed
# expectation otherwise.
func _join(player_name: String, own := {}) -> DemoNetClient:
	var view := SubViewport.new()
	view.name = player_name + "World"
	view.own_world_3d = true
	view.size = Vector2i(1152, 648)
	_box.add_child(view)
	var client := (load(CLIENT_SCENE) as PackedScene).instantiate() as DemoNetClient
	client.name = player_name
	client.launcher_scene = ""
	client.session.settings = Levels.Stream._settings()
	if _enet_port == 0:
		client.transport = _network.create_transport("10.0.1.%d" % (_clients.size() + 1))
	DemoNetGame.options = {connect = ENET_SERVER if _enet_port != 0 else SERVER,
			port = _enet_port if _enet_port != 0 else PORT, name = player_name}
	DemoNetGame.options.merge(own, true)
	_count_columns(client)
	view.add_child(client)
	_clients.append(client)
	await _wait_for(func() -> bool: return _in_play(client), 30.0)
	_expect(_in_play(client), "%s joins and its hero is in play on its level" % player_name)
	return client if _in_play(client) else null


# Counts the columns of light shown in [param client]'s game ([method _effects]).
func _count_columns(client: DemoNetClient) -> void:
	_columns[client] = 0
	client.effects.child_entered_tree.connect(func(node: Node) -> void:
		if node is DemoTravelEffect:
			_columns[client] += 1)


# The first player's game of a check: its own, or with [param as_host] the game of the host, whose server it is.
func _first_game(title: String, as_host: bool) -> DemoNetClient:
	if as_host:
		var host := await _begin_host(title + " (the first player is the host)", false)
		return host.client if host != null else null
	await _begin(title)
	return await _join("First")


# Whether the hero of [param client] is the copy of its server's hero, on a level its host shows, with no change.
func _in_play(client: DemoNetClient) -> bool:
	var character := _character(client)
	return client.session.get_state() == NetSession.State.CONNECTED and character != null \
			and client.session.world.find(_world.get_id(character)) == _hero_of(client).character and _settled(client)


func _settled(client: DemoNetClient) -> bool:
	var levels := _levels_of(client)
	return not levels.is_changing() and client.net_levels.get_following() == NetLevels.Following.NONE \
			and levels.get_current_level() != null


func _hero_of(client: DemoNetClient) -> PlayableHero:
	return client.get_game().get(&"hero") as PlayableHero


func _levels_of(client: DemoNetClient) -> LevelHost:
	return client.get_game().get(&"levels") as LevelHost


# The server's hero of [param client]'s player; null if it has none.
func _character(client: DemoNetClient) -> GroundCharacter:
	var slot_id := client.session.get_slot_id()
	if slot_id == 0:
		return null
	var controlled := _world.get_controlled(slot_id)
	return controlled[0] as GroundCharacter if not controlled.is_empty() else null


# The server's level of [param path].
func _server_level(path: String) -> Node3D:
	return _server.level_set.get_level(path)


# The server puts [param client]'s hero at [param at] of its level, and waits until the game has it there.
func _put(client: DemoNetClient, at: Vector3) -> void:
	var character := _character(client)
	character.teleport(at)
	_world.mark_teleported(character)
	await _wait_until(func() -> bool: return _hero_of(client).character.global_position.distance_to(at) < 0.3, 120)
	await _ticks(3)


# The columns of light shown in [param client]'s game so far.
func _effects(client: DemoNetClient) -> int:
	return _columns.get(client, 0)


# Presses and lets go of the key [param keycode] in [param client]'s world.
func _press(client: DemoNetClient, keycode: Key) -> void:
	for pressed in [true, false]:
		var event := InputEventKey.new()
		event.keycode = keycode
		event.physical_keycode = keycode
		event.pressed = pressed
		(client.get_viewport() as SubViewport).push_input(event, true)
	await _frames(2)


func _status(client: DemoNetClient) -> String:
	await _tree.create_timer(0.3).timeout
	return client.status.text


func _wait_for(condition: Callable, seconds := LOAD_SECONDS) -> void:
	var deadline := Time.get_ticks_msec() + roundi(seconds * 1000.0)
	while not condition.call() and Time.get_ticks_msec() < deadline:
		await _tree.physics_frame


# --- Checks ---


func _check_join_over_enet() -> void:
	await _begin("a game joins over ENet on this computer and plays the server's level", true)
	var client := await _join("First")
	if client == null:
		await _end()
		return
	var hero := _hero_of(client)
	var levels := _levels_of(client)
	var level_count := levels.get_children().filter(func(node: Node) -> bool: return node is Node3D).size()
	var own_patrols := _tree.get_nodes_in_group(PatrolActor.GROUP).filter(func(node: Node) -> bool:
		return client.is_ancestor_of(node)).size()
	print("level %s (%d in the host); patrols of its own %d; role %s" % [levels.get_current_level().scene_file_path,
			level_count, own_patrols, NetWorld.Role.keys()[client.session.world.get_role(hero.character)]])
	_expect(levels.get_current_level().scene_file_path == MEADOW and level_count == 1 and own_patrols == 0,
			"the game plays the server's meadow; its own built-in level, with its patrols, is gone")
	_expect(client.session.world.get_role(hero.character) == NetWorld.Role.PREDICTED,
			"the hero is the player's character, predicted in its game")
	var predictor: NetPredictor = client.session.world._client_stream.get_predictor(
			_world.get_id(_character(client)))
	var corrections := predictor.corrections if predictor != null else -1
	var target := hero.character.global_position + Vector3(3.0, 0.0, 0.0)
	hero.mover.move_to(target)
	await _ticks(3 * Engine.physics_ticks_per_second)
	var apart := hero.character.global_position.distance_to(_character(client).global_position)
	print("ran to %s: %.2f m from it; %.3f m from the server's hero; corrections %d" % [target,
			hero.character.global_position.distance_to(target), apart, predictor.corrections - corrections])
	_expect(hero.character.global_position.distance_to(target) < 0.5 and apart < 0.05
			and predictor.corrections == corrections, "the hero runs where the player sends it without a correction")
	var status := await _status(client)
	_expect(status.contains("First") and status.contains("1 on the level, 1 in all"),
			"the status line names the player and counts the players: %s" % status)
	var ui := client.get_game().get_node(^"UiRoot") as UiRoot
	ui.open(ui.settings_screen)
	await _frames(2)
	var controls_while_open := hero.controls_enabled
	ui.close_top()
	await _frames(2)
	_expect(not _tree.paused and not controls_while_open and hero.controls_enabled,
			"the settings window takes the controls away without pausing the game, and gives them back")
	# The server counts its players by its own signals: the status and the time alone follow them.
	var server_status := _server.status.text
	_expect(server_status.contains("First") and _server.get(&"_alone_time") < 0.0,
			"the server's status names the player, and the server is not alone: %s" % server_status)
	client.session.leave()
	await _wait_for(func() -> bool: return _server.session.get_slots().is_empty(), 10.0)
	await _frames(2)
	_expect(not _server.status.text.contains("First") and _server.get(&"_alone_time") >= 0.0,
			"once the player has left, the server's status has no players and its time alone runs: %s"
			% _server.status.text)
	await _end()


func _check_two_players(as_host: bool) -> void:
	var first := await _first_game("two players: beside each other, the camera handed over, the lever, a travel alone"
			+ " and a line", as_host)
	(_server.get_node(^"Travels") as DemoTravelPolicy).travel_together = false
	# The second as the local test starts it: with a return file of its own.
	var second_return_file := fixture_path("net-demo-second-%s.cfg" % ("host" if as_host else "server"))
	var second := await _join("Second", {"return-file": second_return_file}) if first != null else null
	if second == null:
		await _end()
		return
	await _ticks(Engine.physics_ticks_per_second)
	var own_file := NetReturnFile.read(second_return_file)
	_expect(first.session.settings.return_file.is_empty() and own_file != null and own_file.name == "Second"
			and own_file.is_held(), "a game given a return file of its own writes that one while it plays")
	var apart := _character(first).global_position.distance_to(_character(second).global_position)
	print("the heroes stand %.2f m apart; columns in the first game %d, in the second %d" % [apart, _effects(first),
			_effects(second)])
	_expect(apart > 0.6, "the second player appears beside the first, not inside it")
	_expect(_effects(first) == 1 and _effects(second) == 0,
			"a column of light shows in the first game where the second appears, none in the second's own arrival")
	var status := await _status(first)
	_expect(status.contains("2 on the level, 2 in all"), "the first game counts both players: %s" % status)
	var copy := _world.get_id(_character(second))
	await _press(first, KEY_TAB)
	var watched := first.get_watched()
	status = await _status(first)
	_expect(watched != null and watched == first.session.world.find(copy) and not _hero_of(first).controls_enabled
			and status.contains("watching Second"), "Tab hands the first game's camera to the second player")
	await _press(first, KEY_TAB)
	_expect(first.get_watched() == null and _hero_of(first).controls_enabled, "Tab again hands it back to the hero")
	# The first takes a pad the server refuses, and hands the camera to the second while its hero is gone: the hero
	# comes back whole, but the controls wait for the camera to come back too.
	var refusing := _server_level(MEADOW).get_node(PAD) as LevelPortal
	var travellers := refusing.traveller_group
	refusing.traveller_group = &"nobody"
	await _put(first, refusing.global_position)
	_tree.call(&"expect_error", "lets only the bodies")
	first.get_game().call(&"take_portal", _levels_of(first).get_current_level().get_node(PAD) as LevelPortal)
	await _press(first, KEY_TAB)
	await _wait_for(func() -> bool: return not first.get_game().call(&"is_hero_leaving"), 10.0)
	var missed: Array = _tree.call(&"take_expected_errors")
	refusing.traveller_group = travellers
	var back_while_watching: bool = first.get_watched() != null and not first.get_game().call(&"is_hero_leaving") \
			and not _hero_of(first).controls_enabled
	await _press(first, KEY_TAB)
	_expect(missed.is_empty() and back_while_watching and first.get_watched() == null
			and _hero_of(first).controls_enabled,
			"a refused pad brings the hero back while the camera follows another: the controls wait for the camera")
	# The lever, through the game's own offer.
	var lever := _server_level(MEADOW).get_node(LEVER) as DemoLever
	await _put(first, lever.global_position + Vector3(-1.0, 0.0, 0.0))
	var prompt := first.get_game().get_node(^"Hud/ActionPrompt") as ActionPrompt
	var offered := prompt.get_offer() is Interactable
	if offered:
		prompt.confirmed.emit(prompt.get_offer())
	await _wait_for(func() -> bool: return lever.on, 5.0)
	_expect(offered and lever.on, "the game offers the lever, and its use pulls the server's lever")
	# The second travels alone; the first watches it go.
	await _press(first, KEY_TAB)
	var columns := _effects(first)
	var pad := _server_level(MEADOW).get_node(PAD) as LevelPortal
	await _put(second, pad.global_position)
	(_levels_of(second).get_current_level().get_node(PAD) as LevelPortal).travel()
	await _wait_for(func() -> bool: return first.get_others().is_empty(), 20.0)
	await _wait_for(func() -> bool:
		return _settled(second) and _levels_of(second).get_current_level().scene_file_path == Levels.ISLAND, 30.0)
	status = await _status(first)
	print("the first game's camera follows %s; columns %d → %d; %s" % [first.get_watched(), columns, _effects(first),
			status])
	_expect(first.get_watched() == null and _hero_of(first).controls_enabled,
			"the second's copy goes when it travels, and the first game's camera comes back to its hero")
	_expect(_effects(first) > columns, "a column of light shows where the second player vanished")
	_expect(status.contains("1 on the level, 2 in all"), "the first game counts one player here, two in all")
	var knight := _server_level(MEADOW).get_node(KNIGHT) as PatrolActor
	knight.speech_requested.emit("Knight", "Mind the lever.")
	await _wait_for(func() -> bool: return _subtitles_shown(first), 3.0)
	await _ticks(10)
	print("the first game shows \"%s\"; the second \"%s\"" % [_caption(first).text, _caption(second).text])
	_expect(_subtitles_shown(first) and _caption(first).text == "Knight: Mind the lever.",
			"the knight's line reaches the game on its level")
	_expect(not _subtitles_shown(second), "and not the game on the island")
	await _end()
	_expect(not FileAccess.file_exists(second_return_file), "the game that left removes its own return file")


## Each player travels alone. The first takes the pad, and while its game loads the island, Tab hands its camera to the
## second, still on the meadow. Then the second takes the pad too: its copy leaves the first game's meadow before the
## first has the island in play, whether the server takes it out of the view or moves it to the level being loaded,
## where it would wait out of the tree. The camera comes back to the hero at once and never follows a model out of the
## tree; on the island both are there, and Tab finds the second again.
func _check_watched_into_loading_level() -> void:
	await _begin("the camera follows a player who goes to the level this game is loading")
	var first := await _join("First")
	(_server.get_node(^"Travels") as DemoTravelPolicy).travel_together = false
	var second := await _join("Second") if first != null else null
	if second == null:
		await _end()
		return
	var pad := _server_level(MEADOW).get_node(PAD) as LevelPortal
	await _put(first, pad.global_position)
	# A slow screen keeps the island out of play in the first game long enough for the second to follow.
	var screen := _levels_of(first).loading_screen
	var fade_time := screen.fade_time
	screen.fade_time = 3.0
	(_levels_of(first).get_current_level().get_node(PAD) as LevelPortal).travel()
	await _wait_until(func() -> bool: return _levels_of(first).is_changing(), 120)
	await _press(first, KEY_TAB)
	var watched_while_loading := first.get_watched() != null
	var copy_id := first.get_watched().get_instance_id() if watched_while_loading else 0
	var start := Engine.get_physics_frames()
	var happened: Array[String] = []
	first.session.world.space_changed.connect(func(node: Node, _previous: NetSpace) -> void:
		if node.get_instance_id() == copy_id:
			happened.append("%d space changed, in the tree %s" % [Engine.get_physics_frames() - start,
					node.is_inside_tree()]))
	first.session.world.object_despawning.connect(func(node: Node, reason: StringName) -> void:
		if node.get_instance_id() == copy_id:
			happened.append("%d despawning %s" % [Engine.get_physics_frames() - start, reason]))
	_levels_of(first).level_loaded.connect(func(_level: Node3D, _spawn: Node3D) -> void:
		happened.append("%d first game swaps the levels" % [Engine.get_physics_frames() - start]))
	await _put(second, pad.global_position)
	happened.append("%d second takes the pad" % [Engine.get_physics_frames() - start])
	(_levels_of(second).get_current_level().get_node(PAD) as LevelPortal).travel()
	var camera := _hero_of(first).camera_rig
	var outside := 0
	var deadline := Time.get_ticks_msec() + roundi(LOAD_SECONDS * 1000.0)
	while Time.get_ticks_msec() < deadline and not (_settled(first) and _settled(second)
			and _levels_of(first).get_current_level().scene_file_path == Levels.ISLAND
			and _levels_of(second).get_current_level().scene_file_path == Levels.ISLAND):
		if camera.target != null and not camera.target.is_inside_tree():
			outside += 1
		await _tree.physics_frame
	screen.fade_time = fade_time
	await _ticks(Engine.physics_ticks_per_second)
	print("watched while loading: %s; ticks the camera followed a model out of the tree: %d; watched now %s; %s" % [
			watched_while_loading, outside, first.get_watched(), happened])
	_expect(watched_while_loading != null, "Tab hands the camera to the second player while the first game loads")
	_expect(outside == 0 and first.get_watched() == null and camera.target == _hero_of(first).character.visual,
			"when the second's copy waits out of the tree, the camera is back on the hero")
	await _press(first, KEY_TAB)
	_expect(first.get_watched() != null and first.get_others().size() == 1,
			"on the island Tab finds the second player again")
	await _press(first, KEY_TAB)
	await _end()


func _caption(client: DemoNetClient) -> Label:
	return client.get_game().get_node(^"Hud/Subtitles/Caption") as Label


func _subtitles_shown(client: DemoNetClient) -> bool:
	return (client.get_game().get_node(^"Hud/Subtitles") as Control).visible


func _check_overlay(as_host: bool) -> void:
	var first := await _first_game("the overlay and the badges: a loss and a return, «Leave», a following failure, a"
			+ " stopped server", as_host)
	var second := await _join("Second") if first != null else null
	var third := await _join("Third") if second != null else null
	if third == null:
		await _end()
		return
	var heard := {}
	for client: DemoNetClient in [first, second, third]:
		var said: Array[NetSession.CloseReason] = []
		heard[client] = said
		client.overlay.finished.connect(func(reason: NetSession.CloseReason) -> void: said.append(reason))
	var badges := first.get_node(^"Badges") as DemoLostBadges
	var address := "10.0.1.2"
	_network.outage(address, INF)
	await _wait_for(func() -> bool:
		return badges.get_badge_count() == 1 and second.overlay.visible and second.overlay.time_label.visible, 10.0)
	print("lost: the second game's overlay %s, its time \"%s\"; badges in the first game %d" % [
			second.overlay.visible, second.overlay.time_label.text, badges.get_badge_count()])
	_expect(second.overlay.visible and second.overlay.message_label.text == second.overlay.lost_text
			and second.overlay.time_label.visible, "the lost player's game shows the overlay with the time left")
	var lost_copy := first.session.world.find(_world.get_id(_character(second))) as GroundCharacter
	var lost_badge := badges.get_badge(lost_copy)
	_expect(lost_badge != null and badges.camera_arm == _hero_of(first).camera_arm,
			"the first game shows a badge over the lost player's hero with the camera arm linked")
	# Watching the lost player switches fade_target and the character's panel, and the badge fades with
	# CameraArm.get_fade().
	first._watch(lost_copy)
	var first_hero := _hero_of(first)
	var first_panel := first.get_game().get_node(^"DebugPanels/Dock/CharacterState") as DebugPanel
	var watched_links := first_hero.camera_arm.fade_target == lost_copy.visual and first_panel.source_node == lost_copy
	var arm := first_hero.camera_arm
	var blocker := StaticBody3D.new()
	var blocker_shape := CollisionShape3D.new()
	var blocker_box := BoxShape3D.new()
	blocker_box.size = Vector3(10.0, 10.0, 20.0)
	blocker_shape.shape = blocker_box
	blocker.add_child(blocker_shape)
	var arm_dir := arm.global_basis.z.normalized()
	blocker.transform = Transform3D(arm.global_basis, arm.global_position + arm_dir * 10.6)
	first.get_game().add_child(blocker)
	await _ticks(2)
	await _frames(3)
	var arm_fade := arm.get_fade()
	var badge_fade := (lost_badge as GeometryInstance3D).transparency if lost_badge is GeometryInstance3D else 0.0
	blocker.free()
	first._watch(null)
	await _ticks(2)
	await _frames(3)
	print("watched badge fade: arm %.2f, badge %.2f" % [arm_fade, badge_fade])
	_expect(watched_links, "watching another player switches CameraArm.fade_target and the character's panel")
	_expect(arm_fade > 0.5 and absf(badge_fade - arm_fade) < 0.01,
			"the disconnect badge over the watched player fades in sync with CameraArm.get_fade")
	_network.restore(address)
	await _wait_for(func() -> bool: return not second.overlay.visible and badges.get_badge_count() == 0, 15.0)
	_expect(not second.overlay.visible and badges.get_badge_count() == 0
			and second.session.get_state() == NetSession.State.CONNECTED,
			"back in time, the overlay and the badge go")
	_network.outage(address, INF)
	await _wait_for(func() -> bool: return second.overlay.leave_button.is_visible_in_tree(), 10.0)
	second.overlay.leave_button.pressed.emit()
	await _ticks(3)
	_expect(second.session.get_state() == NetSession.State.CLOSED and heard[second] == [NetSession.CloseReason.LEFT]
			and not second.overlay.visible, "«Leave» while lost leaves at once, and the game's part is over")
	_network.restore(address)
	first.net_levels.following_failed.emit(&"timeout")
	first.session.leave()
	await _wait_for(func() -> bool: return first.overlay.confirm_button.is_visible_in_tree(), 3.0)
	var line := first.overlay.message_label.text
	first.overlay.confirm_button.pressed.emit()
	await _ticks(2)
	print("following failed: \"%s\", then %s" % [line, heard[first]])
	_expect(line == "Could not load the level the server plays" and heard[first] == [NetSession.CloseReason.LEFT],
			"a following failure ends the part with the game's own line, and «OK» ends it")
	_server.session.stop()
	await _wait_for(func() -> bool: return third.overlay.confirm_button.is_visible_in_tree(), 5.0)
	line = third.overlay.message_label.text
	third.overlay.confirm_button.pressed.emit()
	await _ticks(2)
	_expect(line == third.overlay.server_stopped_text and heard[third] == [NetSession.CloseReason.SERVER_STOPPED],
			"a stopped server shows its line, and «OK» ends the part")
	await _end()


func _check_launcher() -> void:
	print("\n== network demo: the launcher")
	_box = Node.new()
	_box.name = &"NetDemoChecks"
	_tree.root.add_child(_box)
	var return_file := fixture_path("net-demo-launcher-return.cfg")
	var without := await _launcher(return_file)
	_expect(not without.return_button.visible, "without a return file there is no «Return to the game»")
	var file := NetReturnFile.new()
	file.path = return_file
	file.address = "192.168.5.7"
	file.port = 7100
	file.token.resize(NetPackets.TOKEN_SIZE)
	file.token.fill(7)
	file.name = "First"
	file.heard = NetReturnFile.now()
	file.window = 60.0
	file.write()
	var held := await _launcher(return_file)
	_expect(not held.return_button.visible, "a file a running game holds shows no «Return to the game»")
	var config := ConfigFile.new()
	config.load(return_file)
	config.set_value(NetReturnFile.SECTION, "heartbeat", 0.0)
	config.save(return_file)
	var crashed := await _launcher(return_file)
	var read := NetReturnFile.read(return_file)
	print("after a crash: the button %s, the fields %s:%d; the file held %s, can return %s" % [
			crashed.return_button.visible, crashed.address.text, crashed.port.value, read.is_held(), read.can_return()])
	_expect(crashed.return_button.visible and crashed.address.text == "192.168.5.7" and crashed.port.value == 7100,
			"after a crash «Return to the game» shows, with the server of the file")
	config.set_value(NetReturnFile.SECTION, "heard", NetReturnFile.now() - 120.0)
	config.save(return_file)
	var late := await _launcher(return_file)
	_expect(not late.return_button.visible, "once the time to come back is over it does not")
	var server := crashed.get_local_server_arguments(45678)
	var game := crashed.get_second_game_arguments(45678, Vector2i(960, 40), Vector2i(960, 540))
	print("server %s; second game %s; help \"%s\"" % [server, game, crashed.local_test_help.text])
	_expect(server.has("--headless") and server.has(SERVER_SCENE) and server.has("45678")
			and server.has("--quit-alone"),
			"the local test's server runs without a window on the port and quits when alone")
	_expect(game.has(CLIENT_SCENE) and game.has("--connect") and game.has("127.0.0.1") and game.has("45678")
			and game.has("960,40") and game.has("960x540") and game.has("--name") and game.has("--return-file")
			and game.has(DemoNetLauncher.SECOND_RETURN_FILE),
			"the second game joins it in a window on the right, with a return file of its own")
	_expect(not crashed.local_test_help.text.contains("{") and crashed.local_test_help.text.contains("Tab"),
			"the help names the key that hands the camera over")
	_box.free()
	_box = null
	await _ticks(2)


# A new launcher that reads the checks' return file.
func _launcher(return_file: String) -> DemoNetLauncher:
	var launcher := (load(LAUNCHER_SCENE) as PackedScene).instantiate() as DemoNetLauncher
	launcher.return_file = return_file
	_box.add_child(launcher)
	await _frames(1)
	return launcher


func _check_dtls_demo() -> void:
	print("\n== network demo: optional DTLS setup, first-run prompt, error path and encrypted join")
	var settings: GameSettings = _tree.root.get_node(^"Settings")
	var saved_dtls: bool = settings.get_value(GameSettings.NETWORK_DTLS)
	var saved_prompted: bool = settings.get_value(GameSettings.NETWORK_DTLS_PROMPTED)
	var prev_key := DemoNetTls.key_path
	var prev_cert := DemoNetTls.cert_path
	var test_key := fixture_path("net-demo-dtls.key")
	var test_cert := fixture_path("net-demo-dtls.crt")
	var return_file := fixture_path("net-demo-dtls-return.cfg")
	DemoNetTls.key_path = test_key
	DemoNetTls.cert_path = test_cert
	DemoNetTls.setup_override = Callable()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(test_key))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(test_cert))

	_box = Node.new()
	_box.name = &"NetDemoChecks"
	_tree.root.add_child(_box)

	# 1. The first open asks Yes or No; a No is saved, and the question never comes again, even after Reset all.
	settings.set_value(GameSettings.NETWORK_DTLS, false)
	settings.set_value(GameSettings.NETWORK_DTLS_PROMPTED, false)
	var first := await _launcher(return_file)
	_expect(first.prompt_overlay.visible and not first.error_overlay.visible,
			"first launcher open shows the DTLS encryption prompt")
	first.prompt_no_button.pressed.emit()
	await _frames(1)
	_expect(not first.prompt_overlay.visible and settings.get_value(GameSettings.NETWORK_DTLS_PROMPTED)
			and not settings.get_value(GameSettings.NETWORK_DTLS),
			"declining hides the prompt and records that it should not appear again")
	settings.reset_to_defaults()
	_expect(settings.get_value(GameSettings.NETWORK_DTLS_PROMPTED),
			"Reset all preserves the dismissed first-run network prompt")
	var second := await _launcher(return_file)
	_expect(not second.prompt_overlay.visible, "subsequent launcher opens do not re-show the prompt after declining")
	first.free()
	second.free()

	# 2. A Yes whose setup fails says what to do and opens the settings window right on the Network tab.
	settings.set_value(GameSettings.NETWORK_DTLS_PROMPTED, false)
	DemoNetTls.setup_override = func() -> Dictionary:
		return {ok = false, error = "simulated antivirus block"}
	var failing := await _launcher(return_file)
	failing.prompt_yes_button.pressed.emit()
	await _frames(1)
	_expect(failing.error_overlay.visible and not failing.prompt_overlay.visible
			and not settings.get_value(GameSettings.NETWORK_DTLS)
			and settings.get_value(GameSettings.NETWORK_DTLS_PROMPTED)
			and failing.error_message.text.contains("simulated antivirus block")
			and not failing.error_message.text.contains(".md"),
			"setup error keeps encryption off, explains the reason, and avoids hardcoded doc filenames")
	failing.error_settings_button.pressed.emit()
	await _frames(2)
	var opened_settings: DemoSettingsScreen = null
	for child in failing.ui_root.get_children():
		if child is DemoSettingsScreen:
			opened_settings = child as DemoSettingsScreen
			break
	var tabs: TabContainer = opened_settings.get_node(^"Center/Window/Layout/Tabs") if opened_settings != null else null
	_expect(opened_settings != null and tabs != null and tabs.get_current_tab_control().name == &"Network",
			"Open Network settings opens the Settings window directly on the Network tab")

	# 3. Tried again on the Network tab, with the simulated error cleared, the setup makes a real certificate and turns
	# DTLS on.
	DemoNetTls.setup_override = Callable()
	var setup_button: Button = opened_settings.find_child("SetupNetworkEncryption") as Button
	setup_button.pressed.emit()
	await _frames(1)
	_expect(settings.get_value(GameSettings.NETWORK_DTLS) and DemoNetTls.has_certificate(),
			"Network tab generates a self-signed certificate and enables DTLS")
	failing.ui_root.close_top()
	await _frames(1)
	_expect(failing.encryption_status.text == "Encryption (DTLS): on",
			"launcher encryption status updates after closing Network settings")

	# 4. The real server and client transports that DemoNetTls builds connect over DTLS.
	var dtls_port := EnetChecks._free_port()
	var srv_made := DemoNetTls.make_server_transport(dtls_port, ENET_SERVER)
	var cli_made := DemoNetTls.make_client_transport()
	_expect(srv_made.transport != null and cli_made.transport != null
			and (srv_made.transport as NetTransport).describe().contains("(DTLS)"),
			"DemoNetTls creates matching DTLS transports when enabled")
	var srv_session := NetSession.new()
	var cli_session := NetSession.new()
	srv_session.settings = NetSessionSettings.new()
	srv_session.settings.return_file = ""
	cli_session.settings = NetSessionSettings.new()
	cli_session.settings.return_file = ""
	_box.add_child(srv_session)
	_box.add_child(cli_session)
	_expect(srv_session.start_server([srv_made.transport as NetTransport]) == OK, "DemoNetTls server starts")
	_expect(cli_session.start_client(cli_made.transport as NetTransport, ENET_SERVER, dtls_port, "Player") == OK,
			"DemoNetTls client starts")
	await _wait_until(func() -> bool: return cli_session.get_state() == NetSession.State.CONNECTED, 180)
	_expect(cli_session.get_state() == NetSession.State.CONNECTED, "client connects to server over DemoNetTls")
	cli_session.leave()
	srv_session.stop()
	await _ticks(3)

	# 5. With DTLS on and no readable certificate, DemoNetTls builds no transport instead of falling back to plain
	# text, and hosting shows the error dialog.
	DirAccess.remove_absolute(ProjectSettings.globalize_path(test_key))
	var broken := DemoNetTls.make_server_transport(EnetChecks._free_port(), ENET_SERVER)
	_expect(broken.transport == null and not str(broken.error).is_empty(),
			"DemoNetTls refuses to fall back to plaintext when enabled without a readable certificate")
	failing.host_button.pressed.emit()
	await _frames(1)
	_expect(failing.error_overlay.visible, "trying to host without a readable certificate shows the error dialog")

	# Clean up and put back what the check changed.
	_box.free()
	_box = null
	DirAccess.remove_absolute(ProjectSettings.globalize_path(test_key))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(test_cert))
	DemoNetTls.setup_override = Callable()
	DemoNetTls.key_path = prev_key
	DemoNetTls.cert_path = prev_cert
	settings.set_value(GameSettings.NETWORK_DTLS, saved_dtls)
	settings.set_value(GameSettings.NETWORK_DTLS_PROMPTED, saved_prompted)
	await _ticks(2)


func _check_single_game() -> void:
	var host := await _begin_host("the single game: a host that lets nobody in, stops for a window, changes the"
			+ " level after the hero dissolves, and brings the hero back when its server refuses a travel", true)
	if host == null:
		await _end()
		return
	var errors := _error_count()
	var client := host.client
	var slots := _server.session.get_slots()
	var listening: Array = _server.session.get(&"_hosts")
	_expect(slots.size() == 1 and slots[0].is_local and listening.size() == 1,
			"the server listens in memory only, and the host's player is local there")
	_expect(_levels_of(client).get_current_level().scene_file_path == MEADOW
			and client.session.world.get_role(_hero_of(client).character) == NetWorld.Role.PREDICTED,
			"the game plays the meadow, its hero predicted")
	_expect(not _server.status.is_visible_in_tree() and not client.status.is_visible_in_tree()
			and client.session.settings.return_file.is_empty(),
			"neither the server's line nor the game's shows, and the game keeps no return file")
	var ui := client.get_game().get_node(^"UiRoot") as UiRoot
	ui.open(ui.settings_screen)
	await _ticks(2)
	var tick := _server.session.get_tick()
	await _ticks(30)
	var stopped := _tree.paused and _server.session.get_tick() == tick and not _hero_of(client).controls_enabled
	ui.close_top()
	await _ticks(2)
	_expect(stopped and not _tree.paused and _hero_of(client).controls_enabled,
			"the settings window pauses the game through its server, and its close goes on")
	var pad := _server_level(MEADOW).get_node(PAD) as LevelPortal
	await _put(client, pad.global_position)
	var game := client.get_game()
	var hero := _hero_of(client)
	game.call(&"take_portal", _levels_of(client).get_current_level().get_node(PAD) as LevelPortal)
	await _ticks(2)
	var dissolving: bool = game.call(&"is_hero_leaving") and not hero.controls_enabled
	await _wait_for(func() -> bool:
		return _settled(client) and _levels_of(client).get_current_level().scene_file_path == Levels.ISLAND, 30.0)
	var whole: bool = hero.character.visual.visible and not game.call(&"is_hero_leaving") and hero.controls_enabled
	_expect(_in_play(client) and _levels_of(client).get_current_level().scene_file_path == Levels.ISLAND
			and dissolving and whole, "a pad takes the hero to the island: it dissolves there and arrives whole")
	# The server refuses a travel: its island pad lets no body of the players travel now.
	var home_pad := _server_level(Levels.ISLAND).get_node(HOME_PAD) as LevelPortal
	var travellers := home_pad.traveller_group
	home_pad.traveller_group = &"nobody"
	await _put(client, home_pad.global_position)
	_tree.call(&"expect_error", "lets only the bodies")
	game.call(&"take_portal", _levels_of(client).get_current_level().get_node(HOME_PAD) as LevelPortal)
	await _ticks(2)
	var refused_leaving: bool = game.call(&"is_hero_leaving")
	await _wait_for(func() -> bool: return not game.call(&"is_hero_leaving"), 10.0)
	var missed: Array = _tree.call(&"take_expected_errors")
	home_pad.traveller_group = travellers
	_expect(refused_leaving and missed.is_empty() and not game.call(&"is_hero_leaving")
			and hero.character.visual.visible and hero.controls_enabled
			and _levels_of(client).get_current_level().scene_file_path == Levels.ISLAND,
			"a travel the server refuses brings the dissolved hero back on its level, with the controls")
	_expect(_error_count() == errors, "nothing warns")
	# The window is open when the game ends, the hero on the pad: the pause goes with the server, and the pad's offer
	# goes quietly with the hero.
	ui.open(ui.settings_screen)
	await _ticks(2)
	var paused_at_end := _tree.paused
	await _end()
	_expect(paused_at_end and not _tree.paused, "a game that ends paused leaves the tree running")
	_expect(_error_count() == errors, "a game that ends with its hero on a pad goes quietly")


func _check_isolation() -> void:
	var host := await _begin_host("isolation: two bots of the server on another level find its places, stand in its"
			+ " lever's zone and on its pad; the player's game hears none of it, and announces its own hero's place",
			true)
	if host == null:
		await _end()
		return
	var errors := _error_count()
	var client := host.client
	# The meadow stays on the server once the host has left it.
	(_server.get_node(^"Travels") as DemoTravelPolicy).empty_level_delay = 120.0
	var pad := _server_level(MEADOW).get_node(PAD) as LevelPortal
	await _put(client, pad.global_position)
	(_levels_of(client).get_current_level().get_node(PAD) as LevelPortal).travel()
	await _wait_for(func() -> bool:
		return _settled(client) and _levels_of(client).get_current_level().scene_file_path == Levels.ISLAND, 30.0)
	var toast := client.get_game().get_node(^"Hud/DiscoveryToast") as DiscoveryToast
	var prompt := client.get_game().get_node(^"Hud/ActionPrompt") as ActionPrompt
	await _wait_until(func() -> bool: return toast.modulate.a == 0.0, 600)
	var heard := {offers = 0, portals = 0, shown = 0}
	_levels_of(client).portal_entered.connect(func(_portal: LevelPortal) -> void: heard.portals += 1)
	var probe := Levels.Stream.Probe.new()
	probe.sample = func() -> void:
		heard.offers += 1 if prompt.get_offer() != null else 0
		heard.shown += 1 if toast.modulate.a > 0.0 else 0
	_box.add_child(probe)
	var meadow := _server_level(MEADOW)
	# The camp, the hamlet and the ruins, on the ground.
	var places := meadow.get_node(^"Places").get_children()
	var zone := meadow.get_node(LEVER).find_children("*", "Interactable", true, false)[0] as Interactable
	var stops: Array[Vector3] = []
	for place: PointOfInterest in places:
		stops.append(_ground_under(place.get_child(0) as Node3D))
	stops.append(_ground_under(zone))
	stops.append(pad.global_position)
	var bots: Array[GroundCharacter] = []
	for index in 2:
		var bot := _world.spawn(DemoNetGame.HERO, _server.net_levels.get_space(meadow),
				Transform3D(Basis(), Vector3(index * 1.5, 0.0, 0.0))) as GroundCharacter
		bot.add_to_group(&"player")
		bots.append(bot)
	# A spawn comes into play in the world's next apply phase.
	await _wait_until(func() -> bool: return bots.all(func(bot: GroundCharacter) -> bool: return bot.is_inside_tree()),
			30)
	var in_zone := false
	var on_pad := false
	for at in stops:
		for index in bots.size():
			bots[index].teleport(at + Vector3(index * 0.6, 0.0, 0.0))
			_world.mark_teleported(bots[index])
		await _ticks(15)
		in_zone = in_zone or bots.any(func(bot: GroundCharacter) -> bool: return zone.can_interact(bot))
		on_pad = on_pad or pad.has_traveller()
	probe.free()
	var found := places.filter(func(place: PointOfInterest) -> bool: return place.is_discovered()).size()
	var crossing := _crossing_connections(_server, client)
	print("the bots found %d places, stood in the zone %s and on the pad %s; the game heard %s; connections across %s"
			% [found, in_zone, on_pad, heard, crossing])
	_expect(found == places.size() and found > 0 and in_zone and on_pad,
			"the bots find the meadow's places and stand in its lever's zone and on its pad")
	_expect(heard.offers == 0 and heard.portals == 0 and heard.shown == 0
			and _levels_of(client).get_current_level().scene_file_path == Levels.ISLAND,
			"the player's game on the island hears none of it: no offer, no portal, no announcement")
	_expect(crossing.is_empty(), "no node of the server's part is connected to a node of the player's game")
	var own_place := _levels_of(client).get_current_level().find_children("*", "PointOfInterest", true, false)[0] \
			as PointOfInterest
	await _put(client, _ground_under(own_place.get_child(0) as Node3D))
	await _ticks(45)
	_expect(own_place.is_discovered() and toast.text == tr(toast.text_format) % tr(own_place.title)
			and toast.modulate.a > 0.9, "the own hero's place is announced: %s" % toast.text)
	_expect(_error_count() == errors, "nothing warns")
	await _end()


# The point on the ground under [param node]: the level's floor is at the height of its parent.
func _ground_under(node: Node3D) -> Vector3:
	var at := node.global_position
	at.y = node.get_parent_node_3d().global_position.y
	return at


# The connections from a node of [param outside] to a node of [param inside], or to a function of one: "path.signal ->
# target" each.
func _crossing_connections(outside: Node, inside: Node) -> PackedStringArray:
	var found := PackedStringArray()
	var nodes: Array[Node] = [outside]
	nodes.append_array(outside.find_children("*", "", true, false))
	for node in nodes:
		for info: Dictionary in node.get_signal_list():
			for connection: Dictionary in node.get_signal_connection_list(info.name):
				var target := (connection.callable as Callable).get_object() as Node
				if target != null and (target == inside or inside.is_ancestor_of(target)):
					found.append("%s.%s -> %s" % [outside.get_path_to(node), info.name, target.name])
	return found


func _check_host_with_guest() -> void:
	var host := await _begin_host("a host with a player of another computer: beside the host, no pause, a loss, a"
			+ " travel together, the host's travel alone and the end", false)
	var pad := _server_level(MEADOW).get_node(PAD) as LevelPortal
	# The host waits on the pad, far from the meadow's spawn point.
	if host != null:
		await _put(host.client, pad.global_position)
	var guest := await _join("Guest") if host != null else null
	if guest == null:
		await _end()
		return
	var errors := _error_count()
	var client := host.client
	var travels := _server.get_node(^"Travels") as DemoTravelPolicy
	var start := _server.level_set.find_spawn_point(_server_level(MEADOW)).global_position
	var guest_at := _character(guest).global_position
	var host_at := _character(client).global_position
	print("the guest appeared %.2f m from the host, %.2f m from the spawn point; in the pad %s" % [
			guest_at.distance_to(host_at), guest_at.distance_to(start), pad.has_body(_character(guest))])
	_expect(guest_at.distance_to(host_at) < 4.6 and guest_at.distance_to(start) > 6.0
			and not pad.has_body(_character(guest)), "the guest appears beside the host, out of the pad it stands on")
	var host_slot := _server.session.find_slot(client.session.get_slot_id())
	var guest_slot := _server.session.find_slot(guest.session.get_slot_id())
	await _ticks(Engine.physics_ticks_per_second)
	var status := await _status(client)
	_expect(host_slot.is_local and not guest_slot.is_local and client.get_others().size() == 1
			and status.contains("2 on the level, 2 in all"), "the guest joins beside the host: %s" % status)
	var ui := client.get_game().get_node(^"UiRoot") as UiRoot
	ui.open(ui.settings_screen)
	await _ticks(5)
	var running := not _tree.paused and not _hero_of(client).controls_enabled
	ui.close_top()
	await _ticks(2)
	_expect(running, "with the guest in, the settings window takes the host's controls but does not pause")
	var badges := client.get_node(^"Badges") as DemoLostBadges
	var address := "10.0.1.2"
	_network.outage(address, INF)
	await _wait_for(func() -> bool: return badges.get_badge_count() == 1 and guest.overlay.visible, 10.0)
	var lost := badges.get_badge_count() == 1 and guest.overlay.visible and _in_play(client)
	_network.restore(address)
	await _wait_for(func() -> bool:
		return badges.get_badge_count() == 0 and guest.session.get_state() == NetSession.State.CONNECTED, 15.0)
	_expect(lost and badges.get_badge_count() == 0 and guest.session.get_state() == NetSession.State.CONNECTED,
			"the host shows a badge over the lost guest, who comes back")
	await _put(client, pad.global_position)
	(_levels_of(client).get_current_level().get_node(PAD) as LevelPortal).travel()
	await _wait_for(func() -> bool:
		return [client, guest].all(func(game: DemoNetClient) -> bool:
			return _settled(game) and _levels_of(game).get_current_level().scene_file_path == Levels.ISLAND), 40.0)
	_expect([client, guest].all(func(game: DemoNetClient) -> bool:
		return _in_play(game) and _levels_of(game).get_current_level().scene_file_path == Levels.ISLAND),
			"the host's pad takes both to the island")
	# Alone, the host is no place to appear beside while it is in transit; once it is in play again, it is.
	travels.travel_together = false
	var home := _levels_of(client).get_current_level().get_node(^"Travel/HomePad") as LevelPortal
	await _put(client, _server_level(Levels.ISLAND).get_node(^"Travel/HomePad").global_position)
	home.travel()
	var in_transit := [false]
	await _wait_for(func() -> bool:
		if _world.is_in_transit(_character(client)):
			in_transit[0] = in_transit[0] or travels._host_character(-1) == null
		return _settled(client) and _levels_of(client).get_current_level().scene_file_path == MEADOW, 30.0)
	_expect(in_transit[0] and travels._host_character(-1) == _character(client),
			"a host in transit is no place to appear beside; back in play on the meadow it is")
	_expect(_error_count() == errors, "nothing warns")
	var heard: Array[NetSession.CloseReason] = []
	guest.overlay.finished.connect(func(reason: NetSession.CloseReason) -> void: heard.append(reason))
	host.propagate_notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)
	await _wait_for(func() -> bool: return guest.overlay.confirm_button.is_visible_in_tree(), 5.0)
	var line := guest.overlay.message_label.text
	guest.overlay.confirm_button.pressed.emit()
	await _ticks(2)
	_expect(line == guest.overlay.server_stopped_text and heard == [NetSession.CloseReason.SERVER_STOPPED],
			"the host's window closes: the guest's game shows that the server has stopped")
	await _end()


func _check_debug_panel() -> void:
	var host := await _begin_host("the debug panels: F3 shows and hides them, --net-debug shows them from the start, a"
			+ " host shows its game and its server", false)
	var guest := await _join("Guest", {DemoNetDebugPanel.SWITCH: true}) if host != null else null
	if guest == null:
		await _end()
		return
	var panel := host.client.debug_panel
	var hidden := not panel.visible and not host.server.debug_panel.enabled and not host.server.debug_panel.visible
	await _press(host.client, KEY_F3)
	_expect(hidden and panel.visible, "the host's panels are hidden at first, F3 shows them; its server's own stay off")
	_expect(panel.player_panel.is_visible_in_tree() and panel.session == host.client.session
			and panel.server_panel.is_visible_in_tree() and panel.server_session == host.server.session,
			"the host's game shows its own connection and its server's players")
	await _tree.create_timer(1.0).timeout
	var missing := panel.player_panel.get_missing_paths() + panel.server_panel.get_missing_paths()
	_expect(missing.is_empty(), "every value of the layouts is in the running sessions' facts; missing: %s" % missing)
	# The character panel shown beside them: the game's dock places them all. The headless window is too small for the
	# panels to stand apart (the dock's own checks cover that); here none leaves the dock.
	var dock := host.client.get_game().get(&"debug_panels") as DebugPanelDock
	var character_panel := dock.get_node(^"CharacterState") as DebugPanel
	character_panel.show()
	await _tree.process_frame
	var rects: Array[Rect2] = []
	for child in dock.get_children():
		if child is DebugPanel and (child as DebugPanel).visible:
			rects.append((child as DebugPanel).get_rect())
	var inside := true
	for rect in rects:
		inside = inside and rect.position.x >= dock.margin - 0.5 and rect.position.y >= dock.margin - 0.5
	character_panel.hide()
	_expect(panel.player_panel.get_parent() == dock and panel.server_panel.get_parent() == dock and rects.size() >= 3
			and inside, "the network panels stand in the game's dock with its own panels, inside it: %s" % [rects])
	await _press(host.client, KEY_F3)
	_expect(not panel.visible, "F3 again hides them")
	var own := guest.debug_panel
	_expect(own.visible and own.player_panel.is_visible_in_tree() and not own.server_panel.is_visible_in_tree(),
			"the guest's game, started with --net-debug, shows its own connection from the start, and no server")
	await _end()


func _check_host_over_enet() -> void:
	var host := await _begin_host("a guest joins a host over ENet on this computer", false, true)
	var guest := await _join("Guest") if host != null else null
	if guest != null:
		await _wait_for(func() -> bool: return host.client.get_others().size() == 1, 5.0)
		_expect(host.client.get_others().size() == 1 and guest.get_others().size() == 1,
				"over ENet the host and the guest see each other")
	await _end()


func _check_boot() -> void:
	print("\n== network demo: the boot scene")
	var boot := (load(BOOT_SCENE) as PackedScene).instantiate() as DemoBoot
	var started := boot.make_start_scene()
	_expect(started is DemoNetHost and (started as DemoNetHost).single, "the boot starts the single game")
	started.free()
	boot.host_scene = "res://gdscript/network/no_such_host.tscn"
	started = boot.make_start_scene()
	_expect(started.scene_file_path == GAME_SCENE, "without the host scene it starts the game without the network")
	started.free()
	boot.host_scene = "res://gdscript/boot.gd"
	_tree.call(&"expect_error", "does not load")
	started = boot.make_start_scene()
	_expect(started.scene_file_path == GAME_SCENE and (_tree.call(&"take_expected_errors") as Array).is_empty(),
			"with a host scene that does not load, it warns and starts the game without the network")
	started.free()
	boot.free()


func _check_window_close_skips_launcher() -> void:
	print("\n== network demo: window close does not return to the launcher")
	_box = Node.new()
	_box.name = &"NetDemoChecks"
	_tree.root.add_child(_box)
	var view := SubViewport.new()
	view.name = "SingleHostWorld"
	view.own_world_3d = true
	view.size = Vector2i(1152, 648)
	_box.add_child(view)
	var single_host := (load(HOST_SCENE) as PackedScene).instantiate() as DemoNetHost
	single_host.single = true
	single_host.server.session.settings = Levels.Stream._settings()
	single_host.client.session.settings = Levels.Stream._settings()
	DemoNetGame.options = {"port": PORT, "name": "Host"}
	_server = single_host.server
	_clients.append(single_host.client)
	view.add_child(single_host)
	_world = _server.session.world
	await _wait_for(func() -> bool: return _in_play(single_host.client), 30.0)
	_expect(_in_play(single_host.client) and single_host.client.launcher_scene.is_empty(),
			"a single-player host clears launcher_scene on its client")
	await _end()

	var host := await _begin_host("window close does not switch back to the launcher", false)
	var guest := await _join("Guest") if host != null else null
	if guest == null:
		await _end()
		return
	host.client.launcher_scene = LAUNCHER_SCENE
	guest.launcher_scene = LAUNCHER_SCENE
	var before_scene := _tree.current_scene
	guest.propagate_notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)
	await _ticks(3)
	var guest_stayed := _tree.current_scene == before_scene and guest.session.get_state() == NetSession.State.CLOSED
	if _tree.current_scene != before_scene:
		if _tree.current_scene != null:
			_tree.current_scene.free()
		_tree.current_scene = before_scene
	host.propagate_notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)
	await _ticks(3)
	var host_stayed := _tree.current_scene == before_scene \
			and host.client.session.get_state() == NetSession.State.CLOSED \
			and host.server.session.get_state() == NetSession.State.CLOSED
	if _tree.current_scene != before_scene:
		if _tree.current_scene != null:
			_tree.current_scene.free()
		_tree.current_scene = before_scene
	_expect(guest_stayed, "closing a client window leaves the session without loading the launcher")
	_expect(host_stayed, "closing a host window stops the server and leaves without loading the launcher")
	await _end()
