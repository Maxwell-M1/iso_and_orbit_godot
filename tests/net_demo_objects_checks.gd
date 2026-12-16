extends "res://tests/check_suite.gd"
## The demo's networked objects over a [LoopbackNetwork] ([DemoNetGame], [DemoUsePolicy]): a server whose level set
## starts with the meadow or the island, and players' games that follow their players with heroes of their own, both
## sides with the demo's kinds and schemas. A game of another version is refused, the demo's own joins. Near the lever
## the player's game asks to use it: the server pulls it, and both games show the lever on and the brazier lit; from
## afar the game does not ask, a command sent anyway pulls nothing, and one for a path that is no use zone is refused
## with a warning. The server's heroes are in the group of the portals and use zones, their copies in the other games
## are not. The ranger walks on the server and is a copy without its controller that walks along; the boat's copy
## sails round the end of its route without a jump. The player's choices reach the server's hero, and the look also
## the other player's game. Levels load in the background in real time, so the checks wait for them by the clock.

const Levels := preload("res://tests/net_levels_checks.gd")
const ISLAND := Levels.ISLAND
const MEADOW := Levels.MEADOW
const SERVER := "10.0.0.1"
const PORT := 7000
const LEVER := ^"Things/Lever"
const RANGER := ^"NavigationRegion3D/IslandPatrol"
const BOAT := ^"Things/Boat"
# How long a level may take to come, in real time, s.
const LOAD_SECONDS := 60.0


## A player's game: its session, the host and the adapter that follow its player, its use policy and its own hero.
class Game:
	var session: NetSession
	var host: LevelHost
	var follower: NetLevels
	var uses: DemoUsePolicy
	var hero: GroundCharacter


var _box: Node
var _network: LoopbackNetwork
var _server: NetSession
var _world: NetWorld
var _level_set: LevelSet
var _games: Array[Game] = []


func _checks() -> Array[Callable]:
	return [_check_version, _check_lever, _check_distant_click_lever, _check_patrol_and_boat, _check_choices]


# --- Setup ---


# A server whose level set starts with [param level], with the demo's kinds, schemas and policies.
func _begin(title: String, level: String) -> void:
	print("\n== demo objects: %s" % title)
	_box = Node.new()
	_box.name = &"NetDemoObjectsChecks"
	_tree.root.add_child(_box)
	_network = LoopbackNetwork.new()
	_network.latency_msec = 30.0
	_server = _session("Server")
	_level_set = LevelSet.new()
	_level_set.name = &"Levels"
	_level_set.initial_level = level
	_box.add_child(_level_set)
	var net_levels := NetLevels.new()
	net_levels.name = &"ServerLevels"
	net_levels.session = _server
	net_levels.level_set = _level_set
	_box.add_child(net_levels)
	_add_policies(_server, net_levels)
	var transports: Array[NetTransport] = [_network.create_transport(SERVER, PORT)]
	_expect(_server.start_server(transports) == OK, "the server starts")
	_world = _server.world


func _end() -> void:
	for session: NetSession in [_server] + _games.map(func(game: Game) -> NetSession: return game.session):
		if session.get_state() in [NetSession.State.SERVING, NetSession.State.CONNECTED]:
			var problems := session.world.check_records()
			_expect(problems.is_empty(), "the records of %s agree with the tree %s" % [session.name, problems])
	for game in _games:
		if game.session.get_state() not in [NetSession.State.IDLE, NetSession.State.CLOSED]:
			game.session.leave()
	_box.free()
	_games.clear()
	_box = null
	_server = null
	_world = null
	_level_set = null
	await _ticks(2)


# A session of the demo, with the checks' settings.
func _session(session_name: String) -> NetSession:
	var session := NetSession.new()
	session.name = session_name
	session.settings = Levels.Stream._settings()
	DemoNetGame.setup(session)
	_box.add_child(session)
	return session


# The demo's travel and use policies beside [param net_levels]; returns the use policy.
func _add_policies(session: NetSession, net_levels: NetLevels) -> DemoUsePolicy:
	var travels := DemoTravelPolicy.new()
	travels.name = session.name + "Travels"
	travels.session = session
	travels.net_levels = net_levels
	_box.add_child(travels)
	var uses := DemoUsePolicy.new()
	uses.name = session.name + "Uses"
	uses.session = session
	uses.net_levels = net_levels
	_box.add_child(uses)
	return uses


# A player's game joins as [param player_name], in a world of its own: a host and an adapter that follow its player,
# the demo's policies, and a hero of its own in the group of the portals, adopted for the player's hero. Returns once
# its hero is in play on the level its host shows; null with a failed expectation otherwise.
func _join(player_name: String) -> Game:
	var game := Game.new()
	game.session = _session(player_name)
	var view := SubViewport.new()
	view.name = player_name + "World"
	view.own_world_3d = true
	view.size = Vector2i(64, 64)
	_box.add_child(view)
	var screen := (load(Levels.SCREEN) as PackedScene).instantiate() as LoadingScreen
	screen.fade_time = 0.0
	view.add_child(screen)
	game.host = LevelHost.new()
	game.host.name = &"Host"
	game.host.loading_screen = screen
	game.host.min_loading_time = 0.0
	game.host.warmup_frames = 0
	game.host.navigation_timeout = 0.0
	view.add_child(game.host)
	game.follower = NetLevels.new()
	game.follower.name = player_name + "Levels"
	game.follower.session = game.session
	game.follower.level_host = game.host
	_box.add_child(game.follower)
	game.uses = _add_policies(game.session, game.follower)
	game.hero = DemoNetGame.HERO_SCENE.instantiate() as GroundCharacter
	game.hero.name = &"Hero"
	game.hero.add_to_group(&"player", true)
	view.add_child(game.hero)
	_games.append(game)
	game.session.start_client(_network.create_transport("10.0.1.%d" % _games.size()), SERVER, PORT, player_name)
	_expect(game.session.world.adopt(DemoNetGame.HERO, game.hero) == OK, "%s's game adopts its hero" % player_name)
	await _wait_for(func() -> bool:
		return game.session.get_state() == NetSession.State.CONNECTED and _character(game) != null \
				and game.session.world.find(_world.get_id(_character(game))) == game.hero and _settled(game), 30.0)
	var there := _character(game) != null and _settled(game)
	_expect(there, "%s joins and its hero is in play on its level" % player_name)
	return game if there else null


# The server's hero of [param game]'s player; null if it has none.
func _character(game: Game) -> GroundCharacter:
	var slot_id := game.session.get_slot_id()
	if slot_id == 0:
		return null
	var controlled := _world.get_controlled(slot_id)
	return controlled[0] as GroundCharacter if not controlled.is_empty() else null


# The copy of the server's [param node] in [param game]; null if it has none.
func _copy(game: Game, node: Node) -> Node:
	return game.session.world.find(_world.get_id(node)) if is_instance_valid(node) else null


# Whether [param game]'s host shows a level, with no change under way.
func _settled(game: Game) -> bool:
	return not game.host.is_changing() and game.follower.get_following() == NetLevels.Following.NONE \
			and game.host.get_current_level() != null


# The server puts the hero of [param game]'s player at [param at] of its level, and waits until its game has it there.
func _put(game: Game, at: Vector3) -> void:
	var character := _character(game)
	character.teleport(at)
	_world.mark_teleported(character)
	await _wait_until(func() -> bool: return game.hero.global_position.distance_to(at) < 0.3, 120)
	# The areas see the body after a physics step there.
	await _ticks(3)


# Waits for physics ticks until [param condition] holds, at most [param seconds] of real time: a level loads in the
# background by the clock, however fast the ticks run.
func _wait_for(condition: Callable, seconds := LOAD_SECONDS) -> void:
	var deadline := Time.get_ticks_msec() + roundi(seconds * 1000.0)
	while not condition.call() and Time.get_ticks_msec() < deadline:
		await _tree.physics_frame


# --- Checks ---


func _check_version() -> void:
	await _begin("a game of another version is refused; the demo's own joins", ISLAND)
	var other := _session("Other")
	other.game_hash = DemoNetGame.VERSION + 1
	var reasons: Array[NetSession.CloseReason] = []
	other.closed.connect(func(reason: NetSession.CloseReason) -> void: reasons.append(reason))
	other.start_client(_network.create_transport("10.0.2.1"), SERVER, PORT, "Other")
	await _wait_for(func() -> bool: return not reasons.is_empty(), 10.0)
	print("the other version's game closed with %s" % [reasons.map(func(reason: int) -> String:
		return NetSession.CloseReason.keys()[reason])])
	_expect(reasons.size() == 1 and reasons[0] == NetSession.CloseReason.VERSION,
			"a game of another version is refused with the reason VERSION")
	var game := await _join("First")
	_expect(game != null and _character(game).is_in_group(&"player"),
			"the demo's own game joins, and its server's hero is in the group of the portals and use zones")
	await _end()


func _check_lever() -> void:
	await _begin("the lever: used near by the player's game on the server, shown in both games", MEADOW)
	var first := await _join("First")
	var second := await _join("Second") if first != null else null
	if second == null:
		await _end()
		return
	var lever := _level_set.get_level(MEADOW).get_node(LEVER) as DemoLever
	var copy := first.host.get_current_level().get_node(LEVER) as DemoLever
	var seen := second.host.get_current_level().get_node(LEVER) as DemoLever
	await _put(first, lever.global_position + Vector3(-1.0, 0.0, 0.0))
	var asked := first.uses.use(copy.interactable)
	await _wait_for(func() -> bool: return copy.on and copy.brazier.lit and seen.on and seen.brazier.lit, 5.0)
	print("asked %s; on the server on %s lit %s; in the first game %s %s; in the second %s %s" % [asked, lever.on,
			lever.brazier.lit, copy.on, copy.brazier.lit, seen.on, seen.brazier.lit])
	_expect(asked and lever.on and lever.brazier.lit,
			"near the lever the player's game asks, and the server pulls it and lights the brazier")
	_expect(copy.on and copy.brazier.lit and seen.on and seen.brazier.lit,
			"both games show the lever on and the brazier lit")
	first.uses.use(copy.interactable)
	await _wait_for(func() -> bool: return not copy.on and not seen.on and not seen.brazier.lit, 5.0)
	_expect(not lever.on and not lever.brazier.lit and not copy.on and not seen.on and not seen.brazier.lit,
			"a second use puts the lever and the fire out in every game")
	var path := str(first.host.get_current_level().get_path_to(copy.interactable))
	await _put(first, lever.global_position + Vector3(-4.0, 0.0, 0.0))
	var errors_before := _error_count()
	var from_afar := first.uses.use(copy.interactable)
	first.session.send_command(DemoUsePolicy.USE_COMMAND, [path], first.hero)
	await _ticks(30)
	_expect(not from_afar and not lever.on and not copy.on and _error_count() == errors_before,
			"from afar the game does not ask, and a command sent anyway is refused silently without a warning")
	_tree.call(&"expect_error", "which is no interactable")
	first.session.send_command(DemoUsePolicy.USE_COMMAND, ["Things/NoSuchInteractable"], first.hero)
	await _ticks(30)
	_expect((_tree.call(&"take_expected_errors") as Array).is_empty() and not lever.on,
			"a command for a path that is no interactable is refused with a warning and pulls nothing")
	var other := _copy(second, _character(first))
	_expect(other != null and not other.is_in_group(&"player"),
			"the copy of the first player's hero in the second game is not in the group of the portals")
	await _end()


## Clicking a distant lever on a client walks the predicted hero via NavigationMover and toggles the server lever once.
func _check_distant_click_lever() -> void:
	await _begin("distant click on client walks up and toggles the server lever for everyone once", MEADOW)
	var first := await _join("First")
	var second := await _join("Second") if first != null else null
	if second == null:
		await _end()
		return
	var server_lever := _level_set.get_level(MEADOW).get_node(LEVER) as DemoLever
	var client_lever := first.host.get_current_level().get_node(LEVER) as DemoLever
	var seen_lever := second.host.get_current_level().get_node(LEVER) as DemoLever
	var server_pulls := [0]
	var on_server_pull := func(_on: bool) -> void: server_pulls[0] += 1
	server_lever.pulled.connect(on_server_pull)

	await _put(first, server_lever.global_position + Vector3(-5.0, 0.0, 2.0))
	var mover := first.hero.get_node(^"NavigationMover") as NavigationMover
	var client_world := first.host.get_parent() as SubViewport
	var camera := Camera3D.new()
	camera.position = first.hero.global_position + Vector3(0.0, 8.0, 8.0)
	client_world.add_child(camera)
	camera.look_at(client_lever.global_position)

	var move_input := PointClickMoveInput.new()
	move_input.mover = mover
	move_input.camera = camera
	client_world.add_child(move_input)

	var pointer := InteractablePointer.new()
	pointer.camera = camera
	pointer.change_cursor = false
	client_world.add_child(pointer)

	var click_to_interact := ClickToInteract.new()
	click_to_interact.pointer = pointer
	click_to_interact.move_input = move_input
	click_to_interact.mover = mover
	click_to_interact.actor = first.hero
	click_to_interact.interact_action = func(item: Interactable, _actor: Node3D) -> void:
		first.uses.use(item)
	client_world.add_child(click_to_interact)
	await _ticks(3)

	var started := click_to_interact.request_interact(client_lever.interactable)
	var mutated_early := client_lever.on or server_lever.on
	# The walk and the network both run in ticks: wait for ticks, not for seconds.
	await _wait_until(func() -> bool:
		return client_lever.on and client_lever.brazier.lit and seen_lever.on and seen_lever.brazier.lit, 600)
	await _ticks(30)
	print("started %s, early %s, pulls %d, server %s/%s, first %s/%s, second %s/%s" % [
		started, mutated_early, server_pulls[0], server_lever.on, server_lever.brazier.lit,
		client_lever.on, client_lever.brazier.lit, seen_lever.on, seen_lever.brazier.lit])
	_expect(started and not mutated_early,
			"clicking from afar begins approaching without mutating the replicated lever locally")
	_expect(server_pulls[0] == 1 and server_lever.on and client_lever.on and client_lever.brazier.lit
			and seen_lever.on and seen_lever.brazier.lit,
			"arriving at the lever triggers the server exactly once and lights the brazier in every client")
	server_lever.pulled.disconnect(on_server_pull)
	await _end()


func _check_patrol_and_boat() -> void:
	await _begin("the ranger and the boat: they run on the server, and the copies follow", ISLAND)
	var game := await _join("First")
	if game == null:
		await _end()
		return
	var level := _level_set.get_level(ISLAND)
	var ranger := level.get_node(RANGER) as PatrolActor
	var ranger_copy := game.host.get_current_level().get_node(RANGER) as PatrolActor
	var boat := level.get_node(BOAT) as DemoBoat
	var boat_copy := game.host.get_current_level().get_node(BOAT) as DemoBoat
	_expect(ranger_copy.controller == null and ranger_copy.character.get_node_or_null(^"PatrolController") == null
			and not ranger_copy.is_in_group(PatrolActor.GROUP),
			"the ranger's copy has no controller and is not among the actors the game listens to")
	_expect(boat_copy.get_node_or_null(^"Sailing") == null, "the boat's copy has no sailing part")
	var from := ranger.character.global_position
	var copy_from := ranger_copy.character.global_position
	await _ticks(2 * Engine.physics_ticks_per_second)
	var walked := ranger.character.global_position.distance_to(from)
	var copy_walked := ranger_copy.character.global_position.distance_to(copy_from)
	var apart := ranger.character.global_position.distance_to(ranger_copy.character.global_position)
	print("the ranger walked %.2f m, its copy %.2f m; apart %.2f m" % [walked, copy_walked, apart])
	_expect(walked > 0.5 and copy_walked > 0.5 and apart < 1.0, "the ranger walks on the server and its copy along")
	# A waypoint transition resets the look angle. Stop the controller after checking movement
	# so it cannot overwrite the value before the next network snapshot.
	ranger.controller.stop()
	ranger.look_offset = 0.45
	await _wait_for(func() -> bool: return absf(ranger_copy.look_offset - 0.45) < 0.02, 5.0)
	_expect(absf(ranger_copy.look_offset - 0.45) < 0.02,
			"a patrol's look_offset replicates to its client copy")
	ranger.look_offset = 0.0
	var length := boat.get_route_length()
	boat.progress = length - 2.0 * boat.speed
	await _ticks(roundi(0.4 * Engine.physics_ticks_per_second))
	var samples := PackedFloat32Array()
	for tick in roundi(2.5 * Engine.physics_ticks_per_second):
		samples.append(boat_copy.progress)
		await _tree.physics_frame
	var wrapped := false
	var smooth := true
	var step_limit := boat.speed * 3.0 / Engine.physics_ticks_per_second
	for index in range(1, samples.size()):
		var step := fposmod(samples[index] - samples[index - 1], length)
		wrapped = wrapped or samples[index] < samples[index - 1]
		smooth = smooth and step <= step_limit
	print("route %.2f m; the copy from %.2f to %.2f; wrapped %s, smooth %s" % [length, samples[0], samples[-1],
			wrapped, smooth])
	_expect(wrapped and smooth, "the boat's copy sails round the end of its route without a jump")
	_expect(boat_copy.global_position.distance_to(boat.global_position) < boat.speed * 0.5,
			"the boat's copy stands near the server's boat")
	await _end()


func _check_choices() -> void:
	await _begin("the player's choices: on the server's hero, the look in the other game too", ISLAND)
	var first := await _join("First")
	var second := await _join("Second") if first != null else null
	if second == null:
		await _end()
		return
	var mover := first.hero.get_node(^"NavigationMover") as NavigationMover
	var appearance := first.hero.get_node(^"Appearance") as CharacterAppearance
	var server_hero := _character(first)
	var seen := _copy(second, server_hero) as GroundCharacter
	var scene_jump := seen.jump_height
	first.hero.jump_height = scene_jump + 0.2
	mover.settings.sprint_speed_multiplier = 1.3
	appearance.look = 2
	await _wait_for(func() -> bool:
		return is_equal_approx(server_hero.jump_height, scene_jump + 0.2) \
				and (seen.get_node(^"Appearance") as CharacterAppearance).look == 2, 5.0)
	var server_mover := server_hero.get_node(^"NavigationMover") as NavigationMover
	print("on the server: jump %.2f, sprint %.2f, look %d; in the other game: jump %.2f, look %d" % [
			server_hero.jump_height, server_mover.settings.sprint_speed_multiplier,
			(server_hero.get_node(^"Appearance") as CharacterAppearance).look, seen.jump_height,
			(seen.get_node(^"Appearance") as CharacterAppearance).look])
	_expect(is_equal_approx(server_hero.jump_height, scene_jump + 0.2)
			and is_equal_approx(server_mover.settings.sprint_speed_multiplier, 1.3)
			and (server_hero.get_node(^"Appearance") as CharacterAppearance).look == 2,
			"the server's hero runs with the player's choices")
	_expect(is_equal_approx(seen.jump_height, scene_jump)
			and (seen.get_node(^"Appearance") as CharacterAppearance).look == 2,
			"the other game sees the look but not the jump")
	await _end()
