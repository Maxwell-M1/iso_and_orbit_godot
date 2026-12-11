extends "res://tests/check_suite.gd"
## The demo's travels over the network ([DemoTravelPolicy] on [NetLevels]): a server whose level set starts with the
## island and players' games that follow their players on hosts of their own, or whose levels the checks make. A
## newcomer gets its character at the arrival level's spawn point. Alone, a player who takes a portal travels and its
## game follows, the other player stays; a command for no portal, for a character not in the portal or not in its group
## is refused with a warning; a travel by a "uid://" path ends on its level; a level players have been on goes once none
## is left, one the game added itself stays until then. Together, the one who took the portal is in transit at once, a
## newcomer during the load appears on the old level and goes along, an object no player controls stays, and newcomers
## then appear on the new level. A target changed during the load, to the level they are on or to one that cannot come,
## keeps everyone there; the level of the dropped travel goes once it comes. The server takes a level away while a
## player's game, hearing nothing, still loads it: the game stays where it is. A player who leaves takes its objects
## along, and nobody travels for one who left during the load; a game that leaves during its host's change ends it at
## once. A walker running into a portal: no frame made before the travel runs after it, and its game shows it where the
## server has it. Over real ENet on 127.0.0.1 a player travels there and back. A player without a connection stands
## with a badge over it in the other player's game ([DemoLostBadges]) until it is back or its time runs out. Levels
## load in the background in real time, so the checks wait for them by the clock.

const Levels := preload("res://tests/net_levels_checks.gd")
const EnetChecks := preload("res://tests/net_enet_checks.gd")
const ISLAND := Levels.ISLAND
const MEADOW := Levels.MEADOW
const MISSING := Levels.MISSING
const SERVER := "10.0.0.1"
const PORT := 7000
# The island's pad to the meadow, from the island.
const HOME_PAD := ^"Travel/HomePad"
# Where an object no player controls stands on the island.
const STRANGER_AT := Vector3(6.0, 0.0, 6.0)
# How long a level may take to come, in real time, s.
const LOAD_SECONDS := 60.0
# The address of the server over ENet.
const ENET_SERVER := "127.0.0.1"
const BADGE := "res://gdscript/network/lost_badge.tscn"


## A player's game: its session and, when it follows its player, its host, its adapter and its policy; what it has
## told since it joined.
class Game:
	var address := ""
	var session: NetSession
	var host: LevelHost
	var follower: NetLevels
	## The level changes its host has started, and the levels it has put in place, by scene file name.
	var changes := 0
	var shown: Array[String] = []
	var failed: Array[StringName] = []
	## The levels the checks made for a game without a host.
	var made: Array[Node] = []


var _box: Node
var _network: LoopbackNetwork
var _kinds: NetKinds
var _settings: NetSessionSettings
var _server: NetSession
var _world: NetWorld
var _level_set: LevelSet
var _net_levels: NetLevels
var _policy: DemoTravelPolicy
var _games: Array[Game] = []
# The port of the server over ENet; 0 while the checks play on the loopback network.
var _enet_port := 0


func _checks() -> Array[Callable]:
	return [_check_alone, _check_group, _check_target_changed, _check_level_removed_while_loading,
			_check_leaving_while_loading, _check_levels_of_the_game, _check_frames_before_travel, _check_over_enet,
			_check_lost_badges]


# --- Setup ---


# A server whose level set starts with the island, played by a NetLevels and the demo's policy: everyone travels
# together or each alone as [param together] says, a level without players goes after [param delay] s.
func _begin(title: String, together: bool, delay: float, settings: NetSessionSettings = null) -> void:
	print("\n== travels: %s" % title)
	_box = Node.new()
	_box.name = &"NetTravelChecks"
	_tree.root.add_child(_box)
	_network = LoopbackNetwork.new()
	_network.latency_msec = 30.0
	_settings = settings if settings != null else Levels.Stream._settings()
	_kinds = _make_kinds()
	_server = _session("Server")
	_level_set = LevelSet.new()
	_level_set.name = &"Levels"
	_level_set.initial_level = ISLAND
	_box.add_child(_level_set)
	_net_levels = NetLevels.new()
	_net_levels.name = &"NetLevels"
	_net_levels.session = _server
	_net_levels.level_set = _level_set
	_box.add_child(_net_levels)
	_policy = DemoTravelPolicy.new()
	_policy.name = &"Travels"
	_policy.travel_together = together
	_policy.character_kind = &"walker"
	_policy.empty_level_delay = delay
	_policy.session = _server
	_policy.net_levels = _net_levels
	_box.add_child(_policy)
	var transports: Array[NetTransport] = [_network.create_transport(SERVER, PORT)]
	if _enet_port != 0:
		transports = [ENetTransport.new(_enet_port, ENET_SERVER)]
	_expect(_server.start_server(transports) == OK, "the server starts")
	_world = _server.world


func _end() -> void:
	for session: NetSession in [_server] + _games.map(func(game: Game) -> NetSession: return game.session):
		if session.get_state() in [NetSession.State.SERVING, NetSession.State.CONNECTED]:
			var problems := session.world.check_records()
			_expect(problems.is_empty(), "the records of %s agree with the tree %s" % [session.name, problems])
	# The players leave first, as games do: a host's change ends after its world has let the level go.
	for game in _games:
		if game.session.get_state() not in [NetSession.State.IDLE, NetSession.State.CLOSED]:
			game.session.leave()
	_box.free()
	for game in _games:
		for root in game.made:
			if is_instance_valid(root):
				root.free()
	_games.clear()
	_box = null
	_server = null
	_world = null
	_level_set = null
	_net_levels = null
	_policy = null
	_enet_port = 0
	await _ticks(2)


# The kinds of the checks' sessions: the players' walker.
func _make_kinds() -> NetKinds:
	return NetKinds.new().add(&"walker", _walker_scene(), Levels._walker_schema())


# A session of the checks' kinds, the walker's scene as a level object, and the checks' settings.
func _session(session_name: String) -> NetSession:
	var session := NetSession.new()
	session.name = session_name
	session.settings = _settings
	session.kinds = _kinds
	session.schemas = NetSchemaRegistry.new().add_scene(load(Levels.PLAYER), Levels._walker_schema())
	_box.add_child(session)
	return session


# The players' walker, in the group the portals let travel, as the demo's hero is.
static func _walker_scene() -> PackedScene:
	var walker := (load(Levels.PLAYER) as PackedScene).instantiate()
	walker.add_to_group(&"player", true)
	var scene := PackedScene.new()
	scene.pack(walker)
	walker.free()
	return scene


# A world of its own for a level of a player's game.
func _view(view_name: String) -> SubViewport:
	var view := SubViewport.new()
	view.name = view_name
	view.own_world_3d = true
	view.size = Vector2i(64, 64)
	_box.add_child(view)
	return view


# A player's game joins as [param player_name]: with [param following] it follows its player on a host of its own,
# with a NetLevels and the demo's policy; without, the checks make each announced level and put a complete one into a
# world of its own. Returns once its character is on the server and in its game, and a following game shows its
# level; null with a failed expectation otherwise.
func _join(player_name: String, following := true) -> Game:
	var game := Game.new()
	game.address = "10.0.1.%d" % (_games.size() + 1)
	game.session = _session(player_name)
	_games.append(game)
	if following:
		_follow(game)
	else:
		game.session.register_command(DemoTravelPolicy.TRAVEL_COMMAND, [TYPE_STRING], Callable(), true)
		_play(game)
	if _enet_port != 0:
		game.session.start_client(ENetTransport.new(), ENET_SERVER, _enet_port, player_name)
	else:
		game.session.start_client(_network.create_transport(game.address), SERVER, PORT, player_name)
	await _wait_for(func() -> bool:
		if game.session.get_state() != NetSession.State.CONNECTED or _character(game) == null:
			return false
		var copy := _copy(game, _character(game))
		return copy != null and copy.is_inside_tree() and (game.host == null or _settled(game)), 30.0)
	var there := _character(game) != null and _copy(game, _character(game)) != null
	_expect(there, "%s joins and its character is in its game" % player_name)
	return game if there else null


func _follow(game: Game) -> void:
	var view := _view(game.session.name + "World")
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
	game.follower.name = game.session.name + "Levels"
	game.follower.session = game.session
	game.follower.level_host = game.host
	_box.add_child(game.follower)
	var policy := DemoTravelPolicy.new()
	policy.name = game.session.name + "Travels"
	policy.session = game.session
	policy.net_levels = game.follower
	_box.add_child(policy)
	game.host.level_change_started.connect(func(_path: String) -> void: game.changes += 1)
	game.host.level_loaded.connect(func(level: Node3D, _spawn: Node3D) -> void:
		game.shown.append(level.scene_file_path.get_file().get_basename()))
	game.follower.following_failed.connect(func(reason: StringName) -> void: game.failed.append(reason))


func _play(game: Game) -> void:
	var copies := game.session.world
	copies.space_announced.connect(func(space: NetSpace) -> void:
		var root := (load(space.key) as PackedScene).instantiate()
		game.made.append(root)
		copies.describe_space(space, root))
	copies.space_synced.connect(func(space: NetSpace) -> void:
		_view(game.session.name + space.root.name).add_child(space.root))
	copies.space_removed.connect(func(space: NetSpace) -> void:
		if is_instance_valid(space.root) and not space.root.is_queued_for_deletion():
			var view := space.root.get_parent()
			(view if view != null and view.get_parent() == _box else space.root).queue_free())


# The server's character of [param game]'s player; null if it has none.
func _character(game: Game) -> GroundCharacter:
	var slot_id := game.session.get_slot_id()
	if slot_id == 0:
		return null
	var controlled := _world.get_controlled(slot_id)
	return controlled[0] as GroundCharacter if not controlled.is_empty() else null


# The copy of the server's [param node] in [param game], in play; null otherwise.
func _copy(game: Game, node: Node) -> Node3D:
	return game.session.world.find(_world.get_id(node)) as Node3D if is_instance_valid(node) else null


# The level the server has [param node] on, by scene file name ("island", "world"); "gone" for one out of play or
# freed, or for a weak reference to one.
func _on(node: Variant) -> String:
	if is_instance_valid(node) and node is WeakRef:
		node = (node as WeakRef).get_ref()
	if not is_instance_valid(node) or _world.get_id(node) == 0:
		return "gone"
	var level := _net_levels.get_level(_world.get_space(node))
	return level.scene_file_path.get_file().get_basename() if level != null else "nowhere"


# The level [param game]'s host shows, by scene file name.
func _shows(game: Game) -> String:
	var level := game.host.get_current_level()
	return level.scene_file_path.get_file().get_basename() if level != null else ""


# Whether [param game]'s host shows the level of its player, with no change under way.
func _settled(game: Game) -> bool:
	return not game.host.is_changing() and game.follower.get_following() == NetLevels.Following.NONE \
			and game.host.get_current_level() != null


# The island's pad in [param game]'s host; null if its host shows no island.
func _pad_of(game: Game) -> LevelPortal:
	var level := game.host.get_current_level()
	return level.get_node_or_null(HOME_PAD) as LevelPortal if level != null and _shows(game) == "island" else null


# The server puts the character of [param game]'s player into the island's pad, and its game has its copy there.
func _to_pad(game: Game) -> void:
	var walker := _character(game)
	var pad := _level_set.get_level(ISLAND).get_node(HOME_PAD) as LevelPortal
	walker.teleport(pad.global_position)
	_world.mark_teleported(walker)
	await _wait_until(func() -> bool:
		var portal := _pad_of(game)
		return pad.has_body(walker) and portal != null and portal.has_body(_copy(game, walker)), 120)
	# A player takes a portal some frames after its game has shown the offer.
	await _ticks(3)


# [param game]'s player takes the island's pad.
func _take_pad(game: Game) -> void:
	_pad_of(game).travel()


# Waits for physics ticks until [param condition] holds, at most [param seconds] of real time: a level loads in the
# background by the clock, however fast the ticks run.
func _wait_for(condition: Callable, seconds := LOAD_SECONDS) -> void:
	var deadline := Time.get_ticks_msec() + roundi(seconds * 1000.0)
	while not condition.call() and Time.get_ticks_msec() < deadline:
		await _tree.physics_frame


# Notes in [param heard] what the set tells of the meadow: "added", "leaving".
func _hear_meadow(heard: Array[String]) -> void:
	_level_set.level_added.connect(func(level: Node3D) -> void:
		if level.scene_file_path == MEADOW:
			heard.append("added"))
	_level_set.level_leaving.connect(func(level: Node3D) -> void:
		if level.scene_file_path == MEADOW:
			heard.append("leaving"))


# --- Checks ---


func _check_alone() -> void:
	await _begin("each player travels alone: a player's game takes a portal, its character travels and the game"
			+ " follows, the other player stays; a command for no portal or for a character not in the portal's group is"
			+ " refused with a warning, one for a character outside the portal quietly (its game may still see it"
			+ " inside); a travel by a uid:// path ends on its level; the meadow goes once no player is left on it;"
			+ " the player's game alone hears each travel that leaves its character on its level", false, 0.5)
	var first := await _join("First")
	var second := await _join("Second")
	if first == null or second == null:
		await _end()
		return
	var errors := _error_count()
	var walker := _character(first)
	var other := _character(second)
	var second_changes := second.changes
	# How often each game hears that its character stays on its level.
	var stays := {first = 0, second = 0}
	for key: String in stays.keys():
		var game: Game = first if key == "first" else second
		game.session.world.object_event.connect(func(_node: Node, event_name: StringName, _args: Array) -> void:
			if event_name == DemoTravelPolicy.STAYS_ON_LEVEL:
				stays[key] += 1)
	_tree.call(&"expect_error", "which is no portal")
	first.session.send_command(DemoTravelPolicy.TRAVEL_COMMAND, ["Travel"], _copy(first, walker))
	first.session.send_command(DemoTravelPolicy.TRAVEL_COMMAND, [str(HOME_PAD)], _copy(first, walker))
	await _ticks(20)
	var outside := _on(walker) == "island" and not _world.is_in_transit(walker)
	await _to_pad(first)
	# On the server the character is not in the pad's group.
	walker.remove_from_group(&"player")
	_tree.call(&"expect_error", "lets only the bodies")
	_take_pad(first)
	await _ticks(20)
	var not_in_group := _on(walker) == "island" and not _world.is_in_transit(walker)
	await _wait_for(func() -> bool: return stays.first >= 3, 5.0)
	var refused_stays: int = stays.first
	var missed: Array = _tree.call(&"take_expected_errors")
	walker.add_to_group(&"player")
	_take_pad(first)
	await _wait_for(func() -> bool:
		return _on(walker) == "world" and not _world.is_in_transit(walker) and _settled(first))
	var copy := _copy(first, walker)
	var travelled := _on(walker) == "world" and _shows(first) == "world" and copy != null \
			and first.host.get_current_level().is_ancestor_of(copy)
	var stayed := _on(other) == "island" and _shows(second) == "island" and second.changes == second_changes
	var uid := ResourceUID.id_to_text(ResourceLoader.get_resource_uid(ISLAND))
	_policy.travel(walker, uid)
	await _wait_for(func() -> bool:
		return _on(walker) == "island" and not _world.is_in_transit(walker) and _settled(first))
	var back := _on(walker) == "island" and _shows(first) == "island"
	var away_stays: int = stays.first
	# A travel within the level, then one whose level cannot come: the character stays on the island both times.
	_policy.travel(walker, ISLAND)
	await _wait_for(func() -> bool: return stays.first > away_stays and not _world.is_in_transit(walker), 5.0)
	var within: bool = _on(walker) == "island" and _shows(first) == "island" and stays.first == away_stays + 1
	_policy.travel(walker, MISSING)
	await _wait_for(func() -> bool: return stays.first > away_stays + 1 and not _world.is_in_transit(walker), 5.0)
	var not_coming: bool = _on(walker) == "island" and _shows(first) == "island" and stays.first == away_stays + 2
	await _wait_for(func() -> bool: return _level_set.get_level(MEADOW) == null, 5.0)
	var gone := _level_set.get_level(MEADOW) == null and _level_set.get_level(ISLAND) != null
	print(("refused outside the pad %s, not in its group %s, the warnings that did not come %s; travelled %s, its game"
			+ " shows %s, the other stays %s; back by %s %s; the meadow gone %s; staying heard after the refusals %d,"
			+ " after the travels away %d, within %s, to a level that cannot come %s, by the other game %d; errors %d")
			% [outside, not_in_group, missed, travelled, first.shown, stayed, uid, back, gone, refused_stays,
			away_stays, within, not_coming, stays.second, _error_count() - errors])
	_expect(outside and not_in_group and missed.is_empty(),
			"a command for no portal, outside the portal or not in its group is refused, and the server warns")
	_expect(travelled and stayed, "a player who takes a portal travels and its game follows; the other player stays")
	_expect(back, "a travel by a uid:// path ends on its level")
	_expect(refused_stays == 3 and away_stays == 3 and within and not_coming and stays.second == 0,
			"the player's game alone hears each travel that leaves its character on its level: the refused ones, one"
			+ " within the level and one whose level cannot come; not the ones that take it away")
	_expect(gone, "a level players have been on goes once no player is left; the arrival level stays")
	_expect(_error_count() == errors and first.failed.is_empty(), "nothing else warns")
	await _end()


func _check_group() -> void:
	await _begin("everyone travels together: the one who took the portal is in transit at once, a newcomer during the"
			+ " load appears on the old level, and once the level is in play everyone on the old level travels there,"
			+ " the newcomer too, while an object no player controls stays; newcomers then appear there; the old level"
			+ " goes once no player is left; the players' games follow", true, 2.0)
	var first := await _join("First")
	var second := await _join("Second")
	if first == null or second == null:
		await _end()
		return
	var errors := _error_count()
	var walker := _character(first)
	var other := _character(second)
	var stranger := _world.spawn(&"walker", _world.get_space(walker), Transform3D(Basis(), STRANGER_AT))
	await _to_pad(first)
	# The meadow waits until the newcomer is in.
	_level_set.set_process(false)
	_take_pad(first)
	await _wait_until(func() -> bool: return _world.is_in_transit(walker), 120)
	var first_alone := _world.is_in_transit(walker) and not _world.is_in_transit(other)
	var third := await _join("Third", false)
	var newcomer := _character(third) if third != null else null
	var during := _on(newcomer) == "island" and _level_set.is_loading(MEADOW)
	_level_set.set_process(true)
	var players: Array[Node] = [walker, other, newcomer]
	await _wait_for(func() -> bool: return players.all(func(node: Node) -> bool: return _on(node) == "world"))
	var together := players.all(func(node: Node) -> bool: return _on(node) == "world")
	var stays := _on(stranger) == "island"
	var arrival := _policy.get_arrival_level() == _level_set.get_level(MEADOW)
	var fourth := await _join("Fourth", false)
	var late := _on(_character(fourth)) if fourth != null else "none"
	await _wait_for(func() -> bool:
		return _settled(first) and _settled(second) and players.all(func(node: Node) -> bool:
			return not _world.is_in_transit(node)))
	var followed := _shows(first) == "world" and _shows(second) == "world"
	await _wait_for(func() -> bool: return _level_set.get_level(ISLAND) == null, 10.0)
	var gone := _level_set.get_level(ISLAND) == null and _on(stranger) == "gone"
	print(("in transit first alone %s; the newcomer during the load on the island %s; then everyone on the meadow %s,"
			+ " the stranger stays %s, the arrival level the meadow %s, a later newcomer on %s; the games follow %s;"
			+ " the island gone %s; errors %d") % [first_alone, during, together, stays, arrival, late, followed, gone,
			_error_count() - errors])
	_expect(first_alone, "the one who took the portal is in transit at once, the others not yet")
	_expect(during and together and stays,
			"a newcomer during the load appears on the old level, and everyone there travels along; the stranger stays")
	_expect(arrival and late == "world", "newcomers then appear on the new level")
	_expect(followed and gone, "the players' games follow; the old level goes once no player is left")
	_expect(_error_count() == errors and first.failed.is_empty() and second.failed.is_empty(), "nothing warns")
	await _end()


func _check_target_changed() -> void:
	await _begin("the target changes while the level loads: a travel to a spawn point of the level they are on puts"
			+ " everyone there and ends their transit, their games staying; one to a level that cannot come keeps them;"
			+ " the level of the dropped travel goes once it comes, and nobody went there", true, 0.0)
	var first := await _join("First")
	var second := await _join("Second")
	if first == null or second == null:
		await _end()
		return
	var errors := _error_count()
	var walker := _character(first)
	var other := _character(second)
	var changes := [first.changes, second.changes]
	var heard: Array[String] = []
	_hear_meadow(heard)
	await _to_pad(first)
	_level_set.set_process(false)
	_take_pad(first)
	await _wait_until(func() -> bool: return _world.is_in_transit(walker), 120)
	var spawn := _level_set.find_spawn_point(_level_set.get_level(ISLAND))
	_policy.travel(walker, ISLAND)
	var players: Array[Node] = [walker, other]
	await _wait_until(func() -> bool:
		return players.all(func(node: Node) -> bool: return not _world.is_in_transit(node)), 120)
	await _ticks(2)
	var nearest := players.map(func(node: Node) -> float:
		return snappedf(_flat_distance((node as Node3D).global_position, spawn.global_position), 0.01))
	var within := players.all(func(node: Node) -> bool:
		return _on(node) == "island" and not _world.is_in_transit(node) \
				and _flat_distance((node as Node3D).global_position, spawn.global_position) < 3.0 * spawn.spacing)
	_policy.travel(walker, MISSING)
	await _ticks(10)
	var kept := players.all(func(node: Node) -> bool:
		return _on(node) == "island" and not _world.is_in_transit(node)) \
			and _policy.get_arrival_level() == _level_set.get_level(ISLAND)
	_level_set.set_process(true)
	await _wait_for(func() -> bool: return heard.has("leaving"))
	await _ticks(5)
	var dropped := heard == ["added", "leaving"] and players.all(func(node: Node) -> bool: return _on(node) == "island")
	var games_stay := [first.changes, second.changes] == changes and _settled(first) and _settled(second) \
			and _shows(first) == "island" and _shows(second) == "island"
	print(("at the island's spawn point %s (%s m from it); kept by a travel to a missing level %s; the meadow %s,"
			+ " nobody went %s; the games stay %s; errors %d") % [within, nearest, kept, heard, dropped, games_stay,
			_error_count() - errors])
	_expect(within, "a travel to a spawn point of the level they are on puts everyone there and ends their transit")
	_expect(kept, "a travel to a level that cannot come keeps them, the arrival level too")
	_expect(dropped and games_stay, "the level of the dropped travel goes once it comes; nobody went there")
	_expect(_error_count() == errors, "nothing warns")
	await _end()


func _check_level_removed_while_loading() -> void:
	await _begin("the server takes a level away while a player's game still loads it: everyone went there and back,"
			+ " and the game, which heard nothing meanwhile, ends that change and stays on its level", true, 0.0,
			Levels._patient_settings())
	var first := await _join("First")
	var second := await _join("Second")
	if first == null or second == null:
		await _end()
		return
	var errors := _error_count()
	var walker := _character(first)
	var other := _character(second)
	await _to_pad(first)
	_take_pad(first)
	await _wait_for(func() -> bool: return second.follower.get_following() != NetLevels.Following.NONE)
	var started: String = NetLevels.Following.keys()[second.follower.get_following()]
	_network.outage(second.address, 1500.0, LoopbackNetwork.Direction.IN)
	await _wait_for(func() -> bool: return _on(walker) == "world" and _on(other) == "world", 10.0)
	_policy.travel(walker, ISLAND)
	await _wait_for(func() -> bool: return _level_set.get_level(MEADOW) == null, 10.0)
	var removed_while := _level_set.get_level(MEADOW) == null \
			and second.follower.get_following() != NetLevels.Following.NONE
	var players: Array[Node] = [walker, other]
	await _wait_for(func() -> bool:
		return _settled(first) and _settled(second) and players.all(func(node: Node) -> bool:
			return _on(node) == "island" and not _world.is_in_transit(node)))
	var stays := _shows(second) == "island" and not second.shown.has("world") and second.failed.is_empty() \
			and _copy(second, other) != null and second.host.get_current_level().is_ancestor_of(_copy(second, other))
	var back := _shows(first) == "island" and first.failed.is_empty()
	print(("the second game began %s; the meadow gone while it loaded %s; it stays on %s (shown %s, failed %s); the"
			+ " first game on %s (shown %s); errors %d") % [started, removed_while, _shows(second), second.shown,
			second.failed, _shows(first), first.shown, _error_count() - errors])
	_expect(removed_while, "the server takes the level away while the player's game still loads it")
	_expect(stays and back, "the game ends that change and stays where its player is")
	_expect(_error_count() == errors, "nothing warns")
	await _end()


func _check_leaving_while_loading() -> void:
	await _begin("a player who leaves takes its objects along: the one who took the portal leaves while the level"
			+ " loads, nobody travels, and that level goes once it comes; a player's game that leaves while its host"
			+ " loads a level ends that change at once and has its host's settings back", true, 0.0)
	var first := await _join("First")
	var second := await _join("Second")
	if first == null or second == null:
		await _end()
		return
	var errors := _error_count()
	var walker := _character(first)
	var other := _character(second)
	var heard: Array[String] = []
	_hear_meadow(heard)
	await _to_pad(first)
	_level_set.set_process(false)
	_take_pad(first)
	await _wait_until(func() -> bool: return _world.is_in_transit(walker), 120)
	first.session.leave()
	var leaver: WeakRef = weakref(walker)
	await _wait_until(func() -> bool: return _on(leaver) == "gone", 120)
	var taken := _on(leaver) == "gone"
	_level_set.set_process(true)
	await _wait_for(func() -> bool: return heard.has("leaving"))
	await _ticks(5)
	var nobody := heard == ["added", "leaving"] and _on(other) == "island" and not _world.is_in_transit(other)
	await _to_pad(second)
	_take_pad(second)
	await _wait_for(func() -> bool: return second.follower.get_following() != NetLevels.Following.NONE)
	var loading: String = NetLevels.Following.keys()[second.follower.get_following()]
	second.session.leave()
	await _ticks(1)
	var at_once := not second.host.is_changing() and second.host.pause_game and second.host.portals_change_level \
			and _shows(second) == "island"
	var second_walker: WeakRef = weakref(other)
	await _wait_until(func() -> bool: return _on(second_walker) == "gone", 120)
	print(("the leaver's walker gone %s; the meadow %s, nobody travelled %s; the second game left while %s: its change"
			+ " ended at once %s; its walker gone %s; errors %d") % [taken, heard, nobody, loading, at_once,
			_on(other) == "gone", _error_count() - errors])
	_expect(taken and nobody, "the one who took the portal leaves during the load: nobody travels, the level goes")
	_expect(at_once and _on(other) == "gone",
			"a game that leaves while its host loads a level ends the change at once; its player's objects go")
	_expect(_error_count() == errors, "nothing warns")
	await _end()


func _check_levels_of_the_game() -> void:
	await _begin("a level the game adds itself stays while no player has been on it, longer than the delay; once a"
			+ " player has been on it and left, it goes", false, 0.5)
	var first := await _join("First", false)
	if first == null:
		await _end()
		return
	var errors := _error_count()
	var walker := _character(first)
	_level_set.add_level(MEADOW)
	await _wait_for(func() -> bool: return _level_set.get_level(MEADOW) != null)
	await _ticks(90)
	var stayed := _level_set.get_level(MEADOW) != null
	_policy.travel(walker, MEADOW, &"from_island")
	await _wait_for(func() -> bool: return _on(walker) == "world")
	var went := _on(walker)
	_policy.travel(walker, ISLAND)
	await _wait_for(func() -> bool: return _on(walker) == "island")
	await _wait_for(func() -> bool: return _level_set.get_level(MEADOW) == null, 5.0)
	var gone := _level_set.get_level(MEADOW) == null
	print("the game's meadow stayed %s; the player went to %s and back; the meadow then gone %s; errors %d"
			% [stayed, went, gone, _error_count() - errors])
	_expect(stayed, "a level the game added stays while no player has been on it")
	_expect(went == "world" and gone, "once a player has been on it and left, it goes")
	_expect(_error_count() == errors, "nothing warns")
	await _end()


func _check_frames_before_travel() -> void:
	await _begin("a player's walker runs into a portal and its player takes it: the server ran the run, and on the new"
			+ " level its walker stands where the travel put it, so no frame made before the travel runs after it; the"
			+ " game never shows its walker at the new level's place on the old one, and predicts it there again",
			false, 5.0)
	(_level_set.get_level(ISLAND).find_child("IslandPatrol", true, false) as PatrolActor).controller.stop()
	var first := await _join("First")
	if first == null:
		await _end()
		return
	var errors := _error_count()
	var walker := _character(first)
	var pad := _level_set.get_level(ISLAND).get_node(HOME_PAD) as LevelPortal
	walker.teleport(pad.global_position + Vector3(0.0, 0.0, 3.0))
	_world.mark_teleported(walker)
	await _wait_until(func() -> bool:
		var copy := _copy(first, walker)
		return copy != null and first.session.world.get_role(copy) == NetWorld.Role.PREDICTED \
				and copy.global_position.distance_to(walker.global_position) < 0.01, 240)
	var own := _copy(first, walker) as GroundCharacter
	var start := walker.global_position
	var transit_at := [Vector3.INF]
	own.apply_command(&"steer", Vector3.FORWARD, Vector3.ZERO)
	await _wait_until(func() -> bool: return _pad_of(first).has_body(own), 120)
	await _ticks(3)
	_take_pad(first)
	own.apply_command(&"halt")
	var arrival_place := [Vector3.INF]
	# The nearest the game shows its walker on the island to the place it arrives at on the meadow.
	var nearest := [INF]
	await _wait_for(func() -> bool:
		if transit_at[0] == Vector3.INF and _world.is_in_transit(walker):
			transit_at[0] = walker.global_position
		var meadow := _level_set.get_level(MEADOW)
		if arrival_place[0] == Vector3.INF and meadow != null:
			var point := _level_set.find_spawn_point(meadow, &"from_island")
			if point != null:
				arrival_place[0] = point.global_position
		# A copy no node of the game is adopted for leaves while its level loads and comes anew on the new one: the one
		# shown now.
		var shown := _copy(first, walker)
		if _shows(first) == "island" and arrival_place[0] != Vector3.INF and shown != null and shown.is_inside_tree():
			nearest[0] = minf(nearest[0], _flat_distance(shown.global_position, arrival_place[0]))
		return _on(walker) == "world" and not _world.is_in_transit(walker) and _settled(first))
	var arrived := walker.global_position
	await _ticks(60)
	var drift := walker.global_position.distance_to(arrived)
	var copy := _copy(first, walker)
	var predicted := copy != null and first.session.world.get_role(copy) == NetWorld.Role.PREDICTED
	var apart := copy.global_position.distance_to(walker.global_position) if copy != null else INF
	var ran := _flat_distance(transit_at[0], start) if transit_at[0] != Vector3.INF else 0.0
	print(("ran %.2f m on the island before the transit; on the meadow drifted %.4f m; shown at least %.2f m from the"
			+ " meadow's arrival place while on the island; predicted again %s, %.4f m from the server's walker;"
			+ " errors %d") % [ran, drift, nearest[0], predicted, apart, _error_count() - errors])
	_expect(ran > 0.5, "the server ran the frames made before the player took the portal on the island")
	_expect(_on(walker) == "world" and drift < 0.01,
			"on the new level the walker stands where the travel put it: no frame made before runs after it")
	_expect(nearest[0] > 2.0, "the game never shows its walker at the new level's place on the old one")
	_expect(predicted and apart < 0.01, "and predicts it there again, where the server has it")
	_expect(_error_count() == errors and first.failed.is_empty(), "nothing warns")
	await _end()


func _check_over_enet() -> void:
	_enet_port = EnetChecks._free_port()
	await _begin("over ENet on %s:%d: a player who takes a portal travels and its game follows, there and back"
			% [ENET_SERVER, _enet_port], false, 0.5)
	var first := await _join("First")
	if first == null:
		await _end()
		return
	var errors := _error_count()
	var walker := _character(first)
	await _to_pad(first)
	_take_pad(first)
	await _wait_for(func() -> bool:
		return _on(walker) == "world" and not _world.is_in_transit(walker) and _settled(first))
	var copy := _copy(first, walker)
	var there := _on(walker) == "world" and _shows(first) == "world" and copy != null \
			and first.host.get_current_level().is_ancestor_of(copy)
	_policy.travel(walker, ISLAND)
	await _wait_for(func() -> bool:
		return _on(walker) == "island" and not _world.is_in_transit(walker) and _settled(first))
	copy = _copy(first, walker)
	var back := _on(walker) == "island" and _shows(first) == "island" and copy != null \
			and first.host.get_current_level().is_ancestor_of(copy)
	print("there %s, back %s, its game showed %s; errors %d" % [there, back, first.shown, _error_count() - errors])
	_expect(there and back, "over ENet a player who takes a portal travels and its game follows, there and back")
	_expect(_error_count() == errors and first.failed.is_empty(), "nothing warns")
	await _end()


## The demo's rule for a player without a connection ([DemoLostBadges]): its character stands on the server, and the
## other player's game shows a badge over its copy until it is back; its own game, which hears that it is lost, shows
## none over its own character. Without a badge scene there are none. A player whose time to come back runs out takes
## its character, and the badge, along.
func _check_lost_badges() -> void:
	await _begin("a player without a connection stands with a badge over it in the other player's game", false, 5.0)
	var first := await _join("First")
	var second := await _join("Second")
	if first == null or second == null:
		await _end()
		return
	var errors := _error_count()
	var badges := _badges(second)
	var own := _badges(first)
	var walker := _character(first)
	var slot := _server.find_slot(first.session.get_slot_id())
	# Its packets do not reach the server; the server's still reach it, with the table that says it is lost.
	_network.outage(first.address, 2500.0, LoopbackNetwork.Direction.OUT)
	var own_lost := [false]
	await _wait_until(func() -> bool:
		var mine := first.session.find_slot(first.session.get_slot_id())
		own_lost[0] = own_lost[0] or (mine != null and mine.state == PlayerSlot.State.LOST)
		return badges.get_badge_count() == 1, 240)
	var stood_at := walker.global_position
	await _frames(1)
	var copy := _copy(second, walker)
	var badge := badges.get_badge(copy)
	var over := badge != null and badge.global_position.distance_to(copy.global_position
			+ Vector3.UP * badges.height) < 0.01
	await _ticks(30)
	var stands := walker.global_position.distance_to(stood_at) < 0.01
	var own_badges := own.get_badge_count()
	await _wait_until(func() -> bool:
		return slot.state == PlayerSlot.State.ACTIVE and badges.get_badge_count() == 0, 300)
	var gone_when_back := badges.get_badge_count() == 0 and slot.state == PlayerSlot.State.ACTIVE
	print("server %s; a badge over the copy %s; stands %s; its own game heard it is lost %s, its badges %d; back %s"
			% [PlayerSlot.State.keys()[slot.state], over, stands, own_lost[0], own_badges, gone_when_back])
	_expect(over and stands, "the lost player's character stands, with a badge over its copy in the other game")
	_expect(own_lost[0] and own_badges == 0, "its own game shows no badge over its own character")
	_expect(gone_when_back, "the badge goes once the player is back")
	# Without a badge scene.
	badges.badge = null
	_network.outage(first.address, 2500.0, LoopbackNetwork.Direction.OUT)
	await _wait_until(func() -> bool: return second.session.find_slot(slot.id).state == PlayerSlot.State.LOST, 240)
	await _frames(2)
	var none := badges.get_badge_count() == 0 and second.session.find_slot(slot.id).state == PlayerSlot.State.LOST
	await _wait_until(func() -> bool: return slot.state == PlayerSlot.State.ACTIVE, 300)
	_expect(none, "without a badge scene there are no badges")
	# The time to come back runs out.
	badges.badge = load(BADGE)
	var walker_id := _world.get_id(walker)
	_network.outage(first.address, INF)
	await _wait_until(func() -> bool: return badges.get_badge_count() == 1, 240)
	var shown := badges.get_badge_count() == 1
	# The server frees the character as its player goes.
	await _wait_until(func() -> bool:
		return slot.state == PlayerSlot.State.LEFT and second.session.world.find(walker_id) == null \
				and badges.get_badge_count() == 0, 600)
	await _frames(2)
	print("a badge again %s; after the time ran out: slot %s, the copy gone %s, badges %d; errors %d" % [shown,
			PlayerSlot.State.keys()[slot.state], second.session.world.find(walker_id) == null,
			badges.get_badge_count(), _error_count() - errors])
	_expect(shown and slot.state == PlayerSlot.State.LEFT and badges.get_badge_count() == 0
			and second.session.get_state() == NetSession.State.CONNECTED,
			"a player whose time runs out takes its character and the badge along")
	_expect(_error_count() == errors, "nothing warns")
	await _end()


# The demo's badges over players without a connection in [param game]'s world, with the demo's badge.
func _badges(game: Game) -> DemoLostBadges:
	var badges := DemoLostBadges.new()
	badges.name = game.session.name + "Badges"
	badges.badge = load(BADGE)
	badges.session = game.session
	game.host.get_parent().add_child(badges)
	return badges
