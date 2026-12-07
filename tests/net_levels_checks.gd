extends "res://tests/check_suite.gd"
## The levels of a game over the network ([code]adapter_levels_to_network[/code]): on the server each level of a
## [LevelSet] is a space of the session's world, the first one once the session serves, one added later before it
## enters its world; one the game takes out of the set itself loses its space, without a warning, and a server started
## anew has its levels as spaces again. A level loads once for all its requests, which hear it ready with the same
## space, and goes once every request has let it go before anything moved into it. A player's walkers travel to the
## spawn point of another level: in transit at once, they arrive at free places there, upright and facing its way, and
## stay in transit until their player's game holds the level complete. A travel that ends before (by a new travel, by a
## call, by an owner change, to a level that cannot come) lets its load go and ends the transit. Objects that travel
## to a spawn point of their own level face its way at their own size, a parent's included (a walker keeps its body as
## it stands and turns its model), stand apart and clear of a wall, and are out of transit at once. There the player's
## game is the checks' own: it makes each announced level from its scene file and puts a complete one into a world of
## its own.
##
## Then a player's game follows its player on a [LevelHost] with a loading screen: the level is loaded held, described
## as it is made and put in place once everything of it has come, the host neither pausing the game nor changing the
## level for a portal meanwhile. A newer level, while the level loads, while it waits for its objects and while the host
## still closes its screen, ends that change and starts its own (between everything having come and the swap no apply
## phase runs, so no newer level can come then). A level that does not come complete in time while connected, cannot be
## loaded or differs from the server's ends the following, and the player leaves; an outage does not use up the time,
## and neither does a pause of a local session; a change the game starts itself is cancelled. The connection overlay,
## registered through the adapter, takes a click on «Leave» while the loading screen covers the game. Levels load in the
## background in real time, so the checks wait for them by the clock.

const Stream := preload("res://tests/net_stream_checks.gd")
const ISLAND := "res://shared/world/levels/island/island.tscn"
const MEADOW := "res://shared/world/levels/world/world.tscn"
const MISSING := "res://tests/no_such_level.tscn"
const NOT_A_LEVEL := "res://gdscript/ui/action_prompt.tscn"
const OVERLAY := "res://addons/iso_orbit/network/ui/net_connection_overlay.tscn"
const PLAYER := "res://gdscript/player/player.tscn"
const SCREEN := "res://addons/iso_orbit/levels/loading_screen.tscn"
const SERVER := "10.0.0.1"
const CLIENT := "10.0.0.2"
const PORT := 7000
const WALKER_AT := Vector3(6.0, 0.0, 6.0)
const SECOND_AT := Vector3(-6.0, 0.0, 6.0)
# A spawn point of the pose checks, on a floor of their own beside the island; the size of their blocks.
const POSE_AT := Vector3(100.0, 0.0, 0.0)
const BLOCK_SIZE := Vector3(3.0, 1.0, 0.4)
# How long a level may take to come, in real time, s.
const LOAD_SECONDS := 60.0

## How a check plays the player's game.
enum Player {
	## No player.
	NONE,
	## The checks make and describe each announced level themselves.
	PLAYED,
	## A [NetLevels] follows the player's level on a [LevelHost].
	FOLLOWING,
}

var _box: Node
var _network: LoopbackNetwork
var _server: NetSession
var _client: NetSession
var _world: NetWorld
var _copies: NetWorld
var _level_set: LevelSet
var _net_levels: NetLevels
var _island_space: NetSpace
# The levels the player's game has made: those not in the tree are freed at the end.
var _client_levels: Array[Node] = []
# What the set has told of the meadow since the check began, in order: "made with a space" (or "made without"),
# "added", "leaving".
var _meadow_heard: Array[String] = []
# The player's game that follows its player: its host, the host's loading screen and the adapter.
var _host: LevelHost
var _screen: LoadingScreen
var _follower: NetLevels
# What the host and the player's world have told since the check began, each with where the following was then:
# "built island WAIT_SYNC", for example.
var _heard: Array[String] = []


func _checks() -> Array[Callable]:
	return [_check_setup_warnings, _check_spaces, _check_loads, _check_travel, _check_ended_travels, _check_arrival_pose, _check_following,
			_check_following_newer, _check_sync_timeout, _check_outage_while_following, _check_pause_while_following,
			_check_level_that_cannot_come.bind(false), _check_level_that_cannot_come.bind(true),
			_check_own_change_refused, _check_host_leaves_while_following, _check_overlay_during_load]


func _check_setup_warnings() -> void:
	var adapter := NetLevels.new()
	var session := NetSession.new()
	_expect(adapter._get_configuration_warnings().size() == 1, "an empty adapter reports the missing session in the editor")
	adapter.session = session
	_expect(adapter._get_configuration_warnings().is_empty(),
			"the editor accepts a level endpoint supplied in code before ready")
	_tree.call(&"expect_error", "NetLevels: assign Level Set or Level Host")
	_tree.root.add_child(adapter)
	var missing: Array = _tree.call(&"take_expected_errors")
	_expect(missing.is_empty(), "the running adapter reports a missing level endpoint")
	adapter.free()
	session.free()


# --- Setup ---


# A server whose level set starts with the island, its levels played by a NetLevels, and the player's game as
# [param player] says. The sessions take [param settings], the checks' own if null; the loading screen of a following
# game comes and goes in [param fade_time]. A [param local] session: the player's game is of the server's process, over
# transports in memory.
func _begin(title: String, player := Player.NONE, settings: NetSessionSettings = null, fade_time := 0.0,
		local := false) -> void:
	print("\n== levels: %s" % title)
	_box = Node.new()
	_box.name = &"NetLevelsChecks"
	_tree.root.add_child(_box)
	_network = LoopbackNetwork.new()
	_network.latency_msec = 30.0
	_meadow_heard.clear()
	_heard.clear()
	var kinds := NetKinds.new().add(&"walker", load(PLAYER), _walker_schema()) \
			.add(&"block", _block_scene(), NetSchema.of([], NetSchema.Visibility.SPACE))
	_server = _session("Server", kinds, settings)
	_level_set = LevelSet.new()
	_level_set.name = &"Levels"
	_level_set.initial_level = ISLAND
	_box.add_child(_level_set)
	_net_levels = NetLevels.new()
	_net_levels.name = &"NetLevels"
	_net_levels.session = _server
	_net_levels.level_set = _level_set
	_box.add_child(_net_levels)
	# Heard after the adapter: what it has done with the level by then shows.
	_level_set.level_made.connect(_hear_meadow.bind("made"))
	_level_set.level_added.connect(_hear_meadow.bind("added"))
	_level_set.level_leaving.connect(_hear_meadow.bind("leaving"))
	var listening := _network.create_transport(SERVER, PORT)
	listening.local = local
	var transports: Array[NetTransport] = [listening]
	_expect(_server.start_server(transports) == OK, "the server starts")
	_world = _server.world
	_island_space = await _active_space(_level_set.get_level(ISLAND))
	if player == Player.NONE:
		return
	_client = _session("Client", kinds, settings)
	_copies = _client.world
	if player == Player.PLAYED:
		_play_levels()
	else:
		_follow_levels(fade_time)
	var own := _network.create_transport(CLIENT)
	own.local = local
	_client.start_client(own, SERVER, PORT, "Wanderer")
	if player == Player.FOLLOWING:
		_watch_following()
	await _wait_until(func() -> bool: return _client.get_state() == NetSession.State.CONNECTED, 120)
	_expect(_client.get_state() == NetSession.State.CONNECTED, "the client joins")


func _end() -> void:
	for session: NetSession in [_server, _client]:
		if session != null and session.get_state() in [NetSession.State.SERVING, NetSession.State.CONNECTED]:
			var problems := session.world.check_records()
			_expect(problems.is_empty(), "the records of %s agree with the tree %s" % [session.name, problems])
	# The player leaves first, as a game does: the host's change ends after its world has let the level go.
	if _client != null and _client.get_state() not in [NetSession.State.IDLE, NetSession.State.CLOSED]:
		_client.leave()
	_box.free()
	for root in _client_levels:
		if is_instance_valid(root):
			root.free()
	_client_levels.clear()
	_box = null
	_server = null
	_client = null
	_world = null
	_copies = null
	_level_set = null
	_net_levels = null
	_island_space = null
	_host = null
	_screen = null
	_follower = null
	await _ticks(2)


# A session with [param settings], the checks' own if null. A walker in a level is an object of the level.
func _session(session_name: String, kinds: NetKinds, settings: NetSessionSettings) -> NetSession:
	var session := NetSession.new()
	session.name = session_name
	session.settings = settings if settings != null else Stream._settings()
	session.kinds = kinds
	session.schemas = NetSchemaRegistry.new().add_scene(load(PLAYER), _walker_schema())
	_box.add_child(session)
	return session


# Settings under which a player hears nothing for a while and stays: no connection is lost in 3 s.
static func _patient_settings() -> NetSessionSettings:
	var settings := Stream._settings()
	settings.lost_after = 3.0
	settings.client_lost_after = 3.0
	return settings


# The schema of the players' walkers.
static func _walker_schema() -> NetSchema:
	var walker := NetSchema.of([], NetSchema.Visibility.SPACE)
	walker.codec = GroundCharacterNetCodec.new()
	walker.input = GroundCharacterNetInput.new()
	return walker


# A block on layer 2 that collides with layer 1 and other blocks: a box of [constant BLOCK_SIZE] standing on its
# origin.
static func _block_scene() -> PackedScene:
	var block := StaticBody3D.new()
	block.name = &"Block"
	block.collision_layer = 2
	block.collision_mask = 1 | 2
	var collider := CollisionShape3D.new()
	collider.name = &"Shape"
	var box := BoxShape3D.new()
	box.size = BLOCK_SIZE
	collider.shape = box
	collider.position.y = BLOCK_SIZE.y / 2.0
	block.add_child(collider)
	collider.owner = block
	var scene := PackedScene.new()
	scene.pack(block)
	block.free()
	return scene


# A solid box of [param size] on layer 1 in [param level], centred at [param at].
static func _solid(level: Node3D, at: Vector3, size: Vector3) -> StaticBody3D:
	var solid := StaticBody3D.new()
	solid.position = at
	var collider := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	collider.shape = box
	solid.add_child(collider)
	level.add_child(solid)
	return solid


# A world of its own for a level of the player's game.
func _view(view_name: String) -> SubViewport:
	var view := SubViewport.new()
	view.name = view_name
	view.own_world_3d = true
	view.size = Vector2i(64, 64)
	_box.add_child(view)
	return view


# The checks play the player's game: an announced level is made from its scene file and described, a complete one goes
# into a world of its own, one let go is freed with that world.
func _play_levels() -> void:
	_copies.space_announced.connect(func(space: NetSpace) -> void:
		var root := (load(space.key) as PackedScene).instantiate()
		_client_levels.append(root)
		_expect(_copies.describe_space(space, root) == OK, "the player's game describes %s" % space.key.get_file()))
	_copies.space_synced.connect(func(space: NetSpace) -> void:
		_view("Client" + space.root.name).add_child(space.root))
	_copies.space_removed.connect(func(space: NetSpace) -> void:
		if not is_instance_valid(space.root) or space.root.is_queued_for_deletion():
			return
		var view := space.root.get_parent()
		(view if view != null and view.get_parent() == _box else space.root).queue_free())


# The player's game follows its player on a host of its own, in a world of its own, with a loading screen that comes
# and goes in [param fade_time]. The host pauses the game and changes the level for a portal, as it does by default.
func _follow_levels(fade_time: float) -> void:
	var view := _view("ClientWorld")
	_screen = (load(SCREEN) as PackedScene).instantiate() as LoadingScreen
	_screen.fade_time = fade_time
	view.add_child(_screen)
	_host = LevelHost.new()
	_host.name = &"Host"
	_host.loading_screen = _screen
	_host.min_loading_time = 0.0
	_host.warmup_frames = 0
	_host.navigation_timeout = 0.0
	view.add_child(_host)
	_follower = NetLevels.new()
	_follower.name = &"ClientLevels"
	_follower.session = _client
	_follower.level_host = _host
	_box.add_child(_follower)


# Notes in [member _heard] what the host and the player's world tell, after the adapter has heard it.
func _watch_following() -> void:
	_host.level_change_started.connect(func(path: String) -> void: _note("started", path))
	# The level may be freed by then: the adapter has failed the following and left.
	_host.level_built.connect(func(level: Variant) -> void:
		_note("built", (level as Node3D).scene_file_path if is_instance_valid(level) else "(freed)"))
	_host.level_loaded.connect(func(level: Node3D, _spawn: Node3D) -> void: _note("loaded", level.scene_file_path))
	_host.level_change_cancelled.connect(func(path: String) -> void: _note("cancelled", path))
	_host.level_change_failed.connect(func(path: String, _error: Error) -> void: _note("failed", path))
	_copies.space_synced.connect(func(space: NetSpace) -> void: _note("synced", space.key))
	_follower.following_failed.connect(func(reason: StringName) -> void: _note("following failed:", reason))


func _note(what: String, about: String) -> void:
	_heard.append("%s %s %s" % [what, about.get_file().get_basename(),
			NetLevels.Following.keys()[_follower.get_following()]])


# A space of the server for [param root], a level of no set, told to the players as [param key], in a world of its
# own, once it is active.
func _manual_space(root: Node3D, key: String) -> NetSpace:
	var space := _world.add_space(root, key)
	_view("Server" + root.name).add_child(root)
	await _wait_until(func() -> bool: return space.state == NetSpace.State.ACTIVE, 30)
	return space


func _hear_meadow(level: Node3D, what: String) -> void:
	if level.scene_file_path != MEADOW:
		return
	if what == "made":
		what += " with a space" if _net_levels.get_space(level) != null and not level.is_inside_tree() else " without"
	_meadow_heard.append(what)


# The space of [param level] once it is active; null if it does not come.
func _active_space(level: Node3D) -> NetSpace:
	await _wait_until(func() -> bool:
		var space := _net_levels.get_space(level)
		return space != null and space.state == NetSpace.State.ACTIVE, 30)
	return _net_levels.get_space(level)


# Waits for physics ticks until [param condition] holds, at most [param seconds] of real time: a level loads in the
# background by the clock, however fast the ticks run.
func _wait_for(condition: Callable, seconds := LOAD_SECONDS) -> void:
	var deadline := Time.get_ticks_msec() + roundi(seconds * 1000.0)
	while not condition.call() and Time.get_ticks_msec() < deadline:
		await _tree.physics_frame


# The server's walker of the player at [param at] on the island, under its control, once its copy is in the player's
# game.
func _player_walker(at: Vector3) -> GroundCharacter:
	var walker := _world.spawn(&"walker", _island_space, Transform3D(Basis(), at), {}, _client.get_slot_id())
	_world.set_controlled(walker)
	await _wait_for(func() -> bool: return _copy(walker) != null and _copy(walker).is_inside_tree())
	return walker as GroundCharacter


# The copy of the server's [param node] in play in the player's game, or null.
func _copy(node: Node) -> Node:
	return _copies.find(_world.get_id(node))


# A request for the level at [param path] whose listeners hold it, as a game's often do: a weak reference to it.
# With [param ends], the request is let go once it is ready or has failed.
func _held_request(path: String, ends := true) -> WeakRef:
	var request := _net_levels.load_level(path)
	var holder := [request]
	request.ready.connect(func(_space: NetSpace) -> void: holder.append(&"ready"))
	request.failed.connect(func(_error: Error) -> void: holder.append(&"failed"))
	if ends:
		await _wait_for(func() -> bool: return request.state != NetLevelLoad.State.LOADING, 10.0)
		request.release()
	return weakref(request)


# --- Checks ---


func _check_spaces() -> void:
	await _begin("the levels of the set are spaces of the world: the first one once the session serves, one added"
			+ " later before it enters its world; one the game takes out of the set itself loses its space without a"
			+ " warning; a server started anew has its levels as spaces again")
	var island := _level_set.get_level(ISLAND)
	var first: bool = _island_space != null and _island_space.key == ISLAND \
			and _net_levels.get_level(_island_space) == island
	var errors := _error_count()
	_expect(_level_set.add_level(MEADOW) == OK, "the meadow loads")
	await _wait_for(func() -> bool: return _meadow_heard.has("added"))
	var meadow := _level_set.get_level(MEADOW)
	var space := await _active_space(meadow)
	var added: bool = _meadow_heard == ["made with a space", "added"] and space != null and space.key == MEADOW \
			and _net_levels.get_level(space) == meadow
	_level_set.remove_level(meadow)
	var at_once: bool = space != null and _net_levels.get_space(meadow) == null and _net_levels.get_level(space) == null
	await _ticks(3)
	var removed: bool = space != null and space.state == NetSpace.State.REMOVED and not _world.get_spaces().has(space)
	# Taken out of the tree, the session ends without signals: a request still loading hears nothing, and holds no one
	# once the adapter hears of a new start.
	var old := _island_space
	var loading: WeakRef = await _held_request(MEADOW, false)
	_box.remove_child(_server)
	_box.add_child(_server)
	var transports: Array[NetTransport] = [_network.create_transport(SERVER, PORT)]
	var restarted := _server.start_server(transports) == OK
	var again := await _active_space(island)
	var anew: bool = restarted and old.state == NetSpace.State.REMOVED and again != null and again != old \
			and _net_levels.get_level(again) == island and loading.get_ref() == null
	print(("the island a space %s; the meadow: %s, active %s; taken out: at once %s, removed %s; started anew %s;"
			+ " errors %d") % [first, _meadow_heard, added, at_once, removed, anew, _error_count() - errors])
	_expect(first, "the first level of the set is a space once the session serves")
	_expect(added, "a level added later is a space before it enters its world")
	_expect(at_once and removed and _error_count() == errors,
			"a level the game takes out of the set itself loses its space, and nothing warns")
	_expect(anew, "a server taken out of the tree and started anew has its levels as spaces again; the requests of the"
			+ " old session hold no one")
	await _end()


func _check_loads() -> void:
	await _begin("a level loads once for all its requests, which hear it ready with the same space; it goes once every"
			+ " request has let it go; a level already there is ready at once and stays; one that cannot come fails")
	var errors := _error_count()
	var first := _net_levels.load_level(MEADOW)
	var second := _net_levels.load_level("res://shared/world/levels/../levels/world/world.tscn")
	var island := _net_levels.load_level(ISLAND)
	var missing := _net_levels.load_level(MISSING)
	var heard := []
	for entry: Array in [["first", first], ["second", second], ["island", island]]:
		(entry[1] as NetLevelLoad).ready.connect(func(space: NetSpace) -> void:
			heard.append([entry[0], space, space.state == NetSpace.State.ACTIVE]))
	var failed: Array[Error] = []
	missing.failed.connect(func(error: Error) -> void: failed.append(error))
	var shared: bool = second.path == MEADOW and _level_set.is_loading(MEADOW)
	await _wait_for(func() -> bool: return first.is_ready() and second.is_ready())
	var meadow := _level_set.get_level(MEADOW)
	var space := _net_levels.get_space(meadow)
	if space == null:
		_expect(false, "the meadow comes")
		await _end()
		return
	var names := heard.map(func(entry: Array) -> String: return entry[0])
	var ready: bool = names == ["island", "first", "second"] \
			and heard.all(func(entry: Array) -> bool: return entry[2]) and heard[0][1] == _island_space \
			and heard[1][1] == space and heard[2][1] == space and first.space == space \
			and _meadow_heard == ["made with a space", "added"]
	var cannot: bool = failed == [ERR_FILE_NOT_FOUND] and missing.state == NetLevelLoad.State.FAILED
	island.release()
	first.release()
	await _ticks(10)
	var kept: bool = _level_set.get_level(ISLAND) != null and _level_set.get_level(MEADOW) == meadow \
			and space.state == NetSpace.State.ACTIVE
	second.release()
	await _wait_for(func() -> bool: return _meadow_heard.has("leaving"))
	await _ticks(2)
	var gone: bool = _level_set.get_level(MEADOW) == null and space.state == NetSpace.State.REMOVED
	# A request let go while its level loads: the level comes and goes again.
	_meadow_heard.clear()
	var brief := _net_levels.load_level(MEADOW)
	var brief_ready := [false]
	brief.ready.connect(func(_space: NetSpace) -> void: brief_ready[0] = true)
	brief.release()
	await _wait_for(func() -> bool: return _meadow_heard.has("leaving"))
	await _ticks(2)
	var brief_gone: bool = _meadow_heard == ["made with a space", "added", "leaving"] and not brief_ready[0] \
			and brief.state == NetLevelLoad.State.RELEASED and _level_set.get_level(MEADOW) == null \
			and not _world.get_spaces().any(func(other: NetSpace) -> bool: return other.key == MEADOW)
	# Once nothing more comes of a request, it lets its listeners go, and one that holds it is freed with it.
	var held: Array[WeakRef] = [await _held_request(ISLAND), await _held_request(MISSING)]
	# The frame of the helper that has just returned goes after this one resumes.
	await _ticks(1)
	var left := held.map(func(reference: WeakRef) -> bool: return reference.get_ref() != null)
	var let_go := left == [false, false]
	print(("one load %s; ready %s: %s; the missing one failed %s; the island and the meadow kept while held %s; the"
			+ " meadow gone %s; one let go as it loads %s, %s; held requests left %s; errors %d")
			% [shared, names, ready, failed, kept, gone, brief_gone, _meadow_heard, left, _error_count() - errors])
	_expect(shared and ready, "the requests share one load and hear it ready, in an apply phase, with the same space")
	_expect(cannot, "a request for a level that cannot come fails")
	_expect(kept and gone, "a level the adapter added goes once every request has let it go; one already there stays")
	_expect(brief_gone, "a level whose requests let it go as it loads goes once it is in place")
	_expect(let_go, "a request that is ready or has failed and is let go holds no one, its listeners neither")
	_expect(_error_count() == errors, "nothing warns")
	await _end()


func _check_travel() -> void:
	await _begin("two walkers of a player travel to a spawn point of another level: in transit at once, they arrive"
			+ " at free places of it, upright and facing its way, and stay in transit until the player's game holds"
			+ " the level", Player.PLAYED)
	var walkers: Array[GroundCharacter] = [await _player_walker(WALKER_AT), await _player_walker(SECOND_AT)]
	if walkers.any(func(walker: GroundCharacter) -> bool: return _copy(walker) == null):
		_expect(false, "the walkers have copies in their player's game")
		await _end()
		return
	var errors := _error_count()
	var slot_id := _client.get_slot_id()
	var synced: Array[int] = []
	_world.slot_space_synced.connect(func(slot: PlayerSlot, space: NetSpace) -> void:
		if slot.id == slot_id and space.key == MEADOW:
			synced.append(_server.get_tick()))
	var travels: Array[NetOperation] = []
	for walker in walkers:
		travels.append(_net_levels.travel(walker, MEADOW, &"from_island"))
	await _ticks(2)
	var in_transit := walkers.all(func(walker: GroundCharacter) -> bool: return _world.is_in_transit(walker))
	await _wait_for(func() -> bool:
		return walkers.all(func(walker: GroundCharacter) -> bool: return _world.get_space(walker) != _island_space))
	var meadow := _level_set.get_level(MEADOW)
	var space := _net_levels.get_space(meadow)
	var spawn := _level_set.find_spawn_point(meadow, &"from_island") if meadow != null else null
	var there := walkers.all(func(walker: GroundCharacter) -> bool: return _world.get_space(walker) == space)
	if space == null or spawn == null or not there:
		_expect(false, "the walkers arrive on the meadow")
		await _end()
		return
	var waited := synced.is_empty() and walkers.all(func(walker: GroundCharacter) -> bool:
		return _world.is_in_transit(walker))
	var nearest := INF
	var largest_turn := 0.0
	var upright := true
	for walker in walkers:
		nearest = minf(nearest, _flat_distance(walker.global_position, spawn.global_position))
		largest_turn = maxf(largest_turn, walker.drive.get_facing().angle_to(spawn.get_facing()))
		upright = upright and walker.global_basis.y.is_equal_approx(Vector3.UP) \
				and _level_set.get_level_of(walker) == meadow
	var apart := _flat_distance(walkers[0].global_position, walkers[1].global_position)
	var ended_tick := [0]
	await _wait_for(func() -> bool:
		if walkers.any(func(walker: GroundCharacter) -> bool: return _world.is_in_transit(walker)):
			return false
		ended_tick[0] = _server.get_tick()
		return true)
	var after_sync: bool = not synced.is_empty() and ended_tick[0] >= synced[0]
	await _ticks(30)
	var shown := walkers.all(func(walker: GroundCharacter) -> bool:
		var copy := _copy(walker) as Node3D
		return copy != null and copy.is_inside_tree() and not _copies.is_in_transit(copy) \
				and copy.global_position.distance_to(walker.global_position) < 0.05)
	var finished := travels.all(func(travel: NetOperation) -> bool:
		return travel != null and travel.state == NetOperation.State.FINISHED)
	var stays: bool = _level_set.get_level(MEADOW) == meadow and space.state == NetSpace.State.ACTIVE \
			and _meadow_heard == ["made with a space", "added"]
	print(("in transit at once %s; arrived %.3f m from the point, %.2f m apart, upright on the meadow %s, turned"
			+ " at most %.2f° from its way; waited %s; out of transit after the player's game held it %s (synced %s,"
			+ " ended %d); shown in the player's game %s; finished %s; the meadow stays %s %s; errors %d")
			% [in_transit, nearest, apart, upright, rad_to_deg(largest_turn), waited, after_sync, synced,
			ended_tick[0], shown, finished, stays, _meadow_heard, _error_count() - errors])
	_expect(in_transit, "the walkers are in transit at once")
	_expect(nearest < 0.05 and apart > spawn.spacing - 0.05 and upright and largest_turn < deg_to_rad(1.0),
			"they arrive at free places of the spawn point, upright and facing its way")
	_expect(waited and after_sync, "they stay in transit until their player's game holds the level")
	_expect(shown and finished, "the player's game shows them there; the travels finish")
	_expect(stays, "the level loaded once for both stays once something is in it")
	_expect(_error_count() == errors, "nothing warns")
	await _end()


func _check_ended_travels() -> void:
	await _begin("travels that end before the level comes, by a new travel, by a call, by an owner change, to a level"
			+ " that cannot come, let the load go and end the transit; the meadow goes once it is in place; a walker no"
			+ " player controls is out of transit as it arrives", Player.PLAYED)
	var first := await _player_walker(WALKER_AT)
	var second := await _player_walker(SECOND_AT)
	var errors := _error_count()
	var reasons := {}
	var replaced := _net_levels.travel(first, MEADOW)
	var again := _net_levels.travel(first, MEADOW, &"from_island")
	var owned := _net_levels.travel(second, MEADOW)
	for entry: Array in [["replaced", replaced], ["again", again], ["owned", owned]]:
		(entry[1] as NetOperation).cancelled.connect(func(reason: StringName) -> void: reasons[entry[0]] = reason)
	await _ticks(2)
	var in_transit := _world.is_in_transit(first) and _world.is_in_transit(second)
	again.cancel()
	_world.set_owner_slot(second, 0)
	await _wait_until(func() -> bool: return not _world.is_in_transit(first) and not _world.is_in_transit(second), 10)
	var ended := not _world.is_in_transit(first) and not _world.is_in_transit(second) \
			and _world.get_space(first) == _island_space and _world.get_controlled(_client.get_slot_id()).has(first)
	await _wait_for(func() -> bool: return _meadow_heard.has("leaving"))
	await _ticks(2)
	var meadow_gone: bool = _meadow_heard == ["made with a space", "added", "leaving"] \
			and _level_set.get_level(MEADOW) == null \
			and not _world.get_spaces().any(func(space: NetSpace) -> bool: return space.key == MEADOW)
	var missing := _net_levels.travel(first, MISSING)
	missing.cancelled.connect(func(reason: StringName) -> void: reasons["missing"] = reason)
	await _wait_until(func() -> bool: return not missing.is_running() and not _world.is_in_transit(first), 10)
	var missing_ended := not missing.is_running() and not _world.is_in_transit(first) \
			and _world.get_space(first) == _island_space
	# The second walker is the server's now: nobody's game waits for it.
	var server_travel := _net_levels.travel(second, MEADOW)
	await _wait_for(func() -> bool: return _world.get_space(second) != _island_space)
	await _wait_until(func() -> bool: return not _world.is_in_transit(second), 10)
	var arrived: bool = _world.get_space(second) == _net_levels.get_space(_level_set.get_level(MEADOW)) \
			and not _world.is_in_transit(second) and server_travel.state == NetOperation.State.FINISHED
	await _ticks(30)
	var stays := _level_set.get_level(MEADOW) != null
	var expected := {"replaced": NetOperation.CANCELLED_BY_CALL, "again": NetOperation.CANCELLED_BY_CALL,
			"owned": NetOperation.EPOCH_CHANGED, "missing": NetOperation.CANCELLED_BY_CALL}
	print(("in transit %s; cancelled %s; transit ended on the island %s; the meadow %s, gone %s; to a missing level"
			+ " ended %s; the server's walker arrived %s, the meadow stays %s; errors %d")
			% [in_transit, reasons, ended, _meadow_heard, meadow_gone, missing_ended, arrived, stays,
			_error_count() - errors])
	_expect(in_transit and reasons == expected and ended,
			"a travel replaced, cancelled or of an object that changed its owner ends its transit")
	_expect(meadow_gone, "the level they loaded goes once it is in place")
	_expect(missing_ended, "a travel to a level that cannot come is cancelled")
	_expect(arrived and stays, "an object no player controls is out of transit as it arrives; the level stays")
	_expect(_error_count() == errors, "nothing warns")
	await _end()


func _check_arrival_pose() -> void:
	await _begin("objects travel to a spawn point of their own level at their own size: two blocks arriving at"
			+ " once face the point's way with their scale, enter their place so and stand apart and clear of a wall;"
			+ " a block under a parent twice its size keeps that size; a walker under a turned parent keeps its body as"
			+ " it stands and turns its model the point's way")
	var island := _level_set.get_level(ISLAND)
	var errors := _error_count()
	var floor_rid := _solid(island, POSE_AT + Vector3(0.0, -0.25, 0.0), Vector3(20.0, 0.5, 20.0)).get_rid()
	# A wall beside the point, in the way of the nearest places.
	_solid(island, POSE_AT + Vector3(0.0, 0.5, 1.0), Vector3(0.5, 1.0, 0.5))
	var marker := SpawnPoint.new()
	marker.spawn_name = &"pose"
	marker.position = POSE_AT
	marker.rotation.y = PI / 2.0
	island.add_child(marker)
	var size := Vector3(1.2, 1.0, 0.7)
	var blocks: Array[StaticBody3D] = []
	for index in 2:
		var at := Transform3D(Basis.from_scale(size), POSE_AT + Vector3(-5.0 - 4.0 * index, 0.0, 8.0))
		blocks.append(_world.spawn(&"block", _island_space, at) as StaticBody3D)
	var big := _world.spawn(&"block", _island_space) as StaticBody3D
	var walker := _world.spawn(&"walker", _island_space) as GroundCharacter
	await _ticks(2)
	var doubled := Node3D.new()
	doubled.position = POSE_AT + Vector3(-7.0, 0.0, -6.0)
	doubled.scale = Vector3.ONE * 2.0
	var turned := Node3D.new()
	turned.position = POSE_AT + Vector3(-2.0, 0.0, -8.0)
	turned.rotation.y = PI / 2.0
	for pivot in [doubled, turned]:
		island.add_child(pivot)
	big.reparent(doubled, false)
	walker.reparent(turned, false)
	await _ticks(3)
	var entered: Array[Basis] = []
	for block in blocks:
		block.tree_entered.connect(func() -> void: entered.append(block.global_basis), CONNECT_ONE_SHOT)
		_net_levels.travel(block, ISLAND, &"pose")
	await _wait_until(func() -> bool: return entered.size() == 2, 30)
	await _ticks(3)
	var expected := Basis(Vector3.UP, PI / 2.0).scaled_local(size)
	var faced := blocks.all(func(block: StaticBody3D) -> bool: return block.global_basis.is_equal_approx(expected)) \
			and entered.size() == 2 and entered.all(func(basis: Basis) -> bool: return basis.is_equal_approx(expected))
	var clear := true
	for block in blocks:
		var collider := block.get_node(^"Shape") as CollisionShape3D
		var query := PhysicsShapeQueryParameters3D.new()
		query.shape = collider.shape
		query.transform = collider.global_transform
		query.transform.origin.y += 0.05
		query.exclude = [floor_rid, block.get_rid()]
		query.collision_mask = 1 | 2
		var hits := block.get_world_3d().direct_space_state.intersect_shape(query)
		clear = clear and hits.is_empty()
	var big_size := big.global_basis.get_scale()
	_net_levels.travel(big, ISLAND, &"pose")
	await _wait_until(func() -> bool: return big.get_parent() == island, 30)
	await _ticks(3)
	var scaled := big.global_basis.get_scale().is_equal_approx(Vector3.ONE * 2.0)
	# Across the block, beyond the half of its depth that an unscaled block would have.
	var ray := PhysicsRayQueryParameters3D.create(big.global_position + Vector3(BLOCK_SIZE.z * 0.75, 3.0, 0.0),
			big.global_position + Vector3(BLOCK_SIZE.z * 0.75, 0.25, 0.0), 2)
	var hit := big.get_world_3d().direct_space_state.intersect_ray(ray)
	scaled = scaled and not hit.is_empty() and hit.collider == big
	var body_basis := walker.global_basis
	_net_levels.travel(walker, ISLAND, &"pose")
	await _wait_until(func() -> bool: return walker.get_parent() == island, 30)
	await _ticks(3)
	var kept_body := walker.global_basis.is_equal_approx(body_basis) \
			and (-walker.visual.global_basis.z).normalized().dot(marker.get_facing()) > 0.999
	var moved: Array[Node] = [blocks[0], blocks[1], big, walker]
	var out := moved.all(func(node: Node) -> bool:
		return not _world.is_in_transit(node) and _world.get_space(node) == _island_space)
	print(("the blocks face the point at their size %s, entered so %s, clear of the wall and of each other %s; the"
			+ " block under a parent of %s arrives at %s, its shape that size %s; the walker keeps its body %s, faces"
			+ " the point %s; none in transit %s; errors %d") % [faced, entered.size(), clear, big_size,
			big.global_basis.get_scale(), scaled, walker.global_basis.is_equal_approx(body_basis), kept_body, out,
			_error_count() - errors])
	_expect(faced and clear, "blocks arriving at once face the point's way at their size, apart and clear of a wall")
	_expect(scaled, "a block keeps the size a parent gave it, its shape in the physics world too")
	_expect(kept_body, "a walker keeps its body as a turned parent stood it and turns its model the point's way")
	_expect(out, "a travel within the object's level ends its transit")
	_expect(_error_count() == errors, "nothing warns")
	await _end()


# What the host and the player's world tell as the player's game follows its player to [param level], a scene file
# name, from the start of the change to its level in place.
static func _followed(level: String) -> Array[String]:
	return ["started %s LOADING" % level, "built %s WAIT_SYNC" % level, "synced %s SWAPPING" % level,
			"loaded %s NONE" % level]


func _check_following() -> void:
	await _begin("the player's game follows its player: its host loads the level held, the level is described as it is"
			+ " made and put in place once everything of it has come; meanwhile the host neither pauses the game nor"
			+ " changes the level for a portal and lets the overlay through its screen; it has its settings back after"
			+ " the session", Player.FOLLOWING)
	var errors := _error_count()
	var overlay := Button.new()
	_box.add_child(overlay)
	_follower.register_overlay(overlay)
	var through: bool = _screen._passing.has(overlay)
	var taken := not _host.pause_game and not _host.portals_change_level
	var paused := [false]
	var probe := Stream.Probe.new()
	probe.sample = func() -> void: paused[0] = paused[0] or _tree.paused
	_box.add_child(probe)
	var walker := await _player_walker(WALKER_AT)
	# The change to the island ends: a travel before would end it while its screen closes (_check_following_newer).
	await _wait_until(func() -> bool: return not _host.is_changing(), 120)
	var island := _host.get_current_level()
	var on_island: bool = island != null and island.scene_file_path == ISLAND and _copy(walker) != null \
			and island.is_ancestor_of(_copy(walker))
	var to_island := _heard.duplicate()
	_heard.clear()
	_net_levels.travel(walker, MEADOW, &"from_island")
	await _wait_for(func() -> bool:
		return _world.get_space(walker) != _island_space and not _world.is_in_transit(walker) \
				and not _host.is_changing())
	var meadow := _host.get_current_level()
	var copy := _copy(walker)
	var on_meadow: bool = meadow != null and meadow.scene_file_path == MEADOW and copy != null \
			and meadow.is_ancestor_of(copy) and not is_instance_valid(island)
	var to_meadow := _heard.duplicate()
	probe.free()
	_client.leave()
	var given_back := _host.pause_game and _host.portals_change_level
	print(("the overlay let through %s; the host's settings taken %s, given back %s; paused %s; to the island %s, in"
			+ " place %s; to the meadow %s, in place %s; errors %d") % [through, taken, given_back, paused[0],
			to_island, on_island, to_meadow, on_meadow, _error_count() - errors])
	_expect(through and taken and given_back and not paused[0],
			"in a session the host neither pauses nor changes the level for a portal; the overlay goes through")
	_expect(to_island == _followed("island") and on_island, "the player's game follows its player to its first level")
	_expect(to_meadow == _followed("world") and on_meadow, "and to the next one, where the old level goes")
	_expect(_error_count() == errors, "nothing warns")
	await _end()


func _check_following_newer() -> void:
	await _begin("a newer level ends the change under way and starts its own: while the level loads, while it waits for"
			+ " its objects and while the host still closes its screen", Player.FOLLOWING, null, 2.0)
	var errors := _error_count()
	# A long way between the games: a newer level's announcement, one way, comes before the objects of a described
	# level, which need the description to reach the server first.
	_network.latency_msec = 150.0
	var request := _net_levels.load_level(MEADOW)
	await _wait_for(func() -> bool: return request.is_ready())
	var meadow_space := request.space
	if meadow_space == null:
		_expect(false, "the meadow comes on the server")
		await _end()
		return
	var walker := _world.spawn(&"walker", _island_space, Transform3D(Basis(), WALKER_AT), {}, _client.get_slot_id())
	_world.set_controlled(walker)
	# While the island loads: its screen still comes.
	await _wait_for(func() -> bool: return _heard.has("started island LOADING"))
	_world.move_to_space(walker, meadow_space)
	# While the meadow waits for its objects.
	await _wait_for(func() -> bool: return _follower.get_following() == NetLevels.Following.WAIT_SYNC)
	_world.move_to_space(walker, _island_space, Transform3D(Basis(), WALKER_AT))
	# While the host still closes its screen over the island.
	await _wait_for(func() -> bool: return _heard.has("loaded island NONE"))
	var closing := _host.is_changing()
	_world.move_to_space(walker, meadow_space)
	await _wait_for(func() -> bool: return _heard.has("loaded world NONE") and not _host.is_changing())
	var level := _host.get_current_level()
	var copy := _copy(walker)
	var in_place: bool = level != null and level.scene_file_path == MEADOW and copy != null \
			and level.is_ancestor_of(copy)
	var expected: Array[String] = ["started island LOADING", "cancelled island NONE", "started world LOADING",
			"built world WAIT_SYNC", "cancelled world NONE"]
	expected.append_array(_followed("island"))
	expected.append("cancelled island LOADING")
	expected.append_array(_followed("world"))
	print("heard %s; the host still closing %s; on the meadow %s; errors %d" % [_heard, closing, in_place,
			_error_count() - errors])
	_expect(_heard.slice(0, 2) == expected.slice(0, 2), "a newer level while the level loads ends its change")
	_expect(_heard.slice(2, 5) == expected.slice(2, 5), "a newer level while the level waits for its objects ends it")
	_expect(_heard.slice(5) == expected.slice(5) and closing,
			"a newer level while the host still closes its screen ends the change, and the newest comes")
	_expect(in_place, "the player's game ends on the newest level")
	_expect(_error_count() == errors, "nothing warns")
	request.release()
	await _end()


func _check_sync_timeout() -> void:
	await _begin("a level that does not come complete in time while the player is connected ends the following: the"
			+ " player leaves; the host stays where it was and has its settings back", Player.FOLLOWING,
			_patient_settings())
	_follower.sync_timeout = 1.0
	var walker := _world.spawn(&"walker", _island_space, Transform3D(Basis(), WALKER_AT), {}, _client.get_slot_id())
	_world.set_controlled(walker)
	await _wait_for(func() -> bool: return _follower.get_following() == NetLevels.Following.WAIT_SYNC)
	var from := Engine.get_physics_frames()
	_network.outage(CLIENT, INF, LoopbackNetwork.Direction.IN)
	_tree.call(&"expect_error", "cannot follow its player")
	await _wait_until(func() -> bool: return _client.get_state() == NetSession.State.CLOSED, 120)
	var waited := Engine.get_physics_frames() - from
	await _ticks(2)
	var missed: Array = _tree.call(&"take_expected_errors")
	_network.restore(CLIENT)
	var expected: Array[String] = ["started island LOADING", "built island WAIT_SYNC",
			"following failed: sync_timeout NONE", "cancelled island NONE"]
	var ended: bool = _client.get_close_reason() == NetSession.CloseReason.LEFT and not _host.is_changing() \
			and _host.get_current_level() == null and _host.pause_game and _host.portals_change_level
	print("heard %s after %d ticks; left, the host as it was %s; errors not heard %s" % [_heard, waited, ended, missed])
	_expect(_heard == expected and missed.is_empty() and absi(waited - 60) <= 2,
			"the following fails once the level has not come in time")
	_expect(ended, "the player leaves; the host is as it was")
	await _end()


func _check_outage_while_following() -> void:
	await _begin("an outage while the level waits for its objects does not use up the time: the player comes back, and"
			+ " the level comes", Player.FOLLOWING)
	_follower.sync_timeout = 2.0
	var errors := _error_count()
	var states: Array[NetSession.State] = []
	_client.state_changed.connect(func(state: NetSession.State) -> void: states.append(state))
	var walker := _world.spawn(&"walker", _island_space, Transform3D(Basis(), WALKER_AT), {}, _client.get_slot_id())
	_world.set_controlled(walker)
	await _wait_for(func() -> bool: return _follower.get_following() == NetLevels.Following.WAIT_SYNC)
	# 150 ticks of silence, longer than the time to wait: lost after 60 of them.
	_network.outage(CLIENT, 2500.0)
	await _wait_for(func() -> bool:
		return _heard.has("loaded island NONE") or _client.get_state() == NetSession.State.CLOSED)
	await _wait_until(func() -> bool: return not _host.is_changing(), 120)
	var level := _host.get_current_level()
	var copy := _copy(walker)
	var in_place: bool = level != null and level.scene_file_path == ISLAND and copy != null \
			and level.is_ancestor_of(copy)
	print("heard %s; the player's session %s; on the island %s; errors %d" % [_heard,
			states.map(func(state: NetSession.State) -> String: return NetSession.State.keys()[state]), in_place,
			_error_count() - errors])
	_expect(NetSession.State.LOST in states and _client.get_state() == NetSession.State.CONNECTED,
			"the player is lost for a while and comes back")
	_expect(_heard == _followed("island") and in_place, "the level comes after the outage, without a failure")
	_expect(_error_count() == errors, "nothing warns")
	await _end()


func _check_pause_while_following() -> void:
	await _begin("a pause of a local session while the level waits for its objects uses up neither the time to wait nor"
			+ " the connection: the level comes after it", Player.FOLLOWING, null, 0.0, true)
	_follower.sync_timeout = 1.0
	var errors := _error_count()
	var states: Array[NetSession.State] = []
	_client.state_changed.connect(func(state: NetSession.State) -> void: states.append(state))
	var walker := _world.spawn(&"walker", _island_space, Transform3D(Basis(), WALKER_AT), {}, _client.get_slot_id())
	_world.set_controlled(walker)
	await _wait_for(func() -> bool: return _follower.get_following() == NetLevels.Following.WAIT_SYNC)
	# Nothing more of the level comes during the pause, which comes after this tick.
	_network.outage(CLIENT, INF, LoopbackNetwork.Direction.IN)
	var menu := Node.new()
	_box.add_child(menu)
	_server.request_pause(menu, true)
	# Twice the time to wait, and twice the time to lose the connection.
	var settings := _client.settings
	await _ticks(ceili(2.0 * maxf(_follower.sync_timeout, maxf(settings.lost_after, settings.client_lost_after))
			* Engine.physics_ticks_per_second))
	var paused := _tree.paused
	var waiting := _follower.get_following() == NetLevels.Following.WAIT_SYNC
	_network.restore(CLIENT)
	_server.request_pause(menu, false)
	await _wait_for(func() -> bool:
		return _heard.has("loaded island NONE") or _client.get_state() == NetSession.State.CLOSED)
	await _wait_until(func() -> bool: return not _host.is_changing(), 120)
	var level := _host.get_current_level()
	var copy := _copy(walker)
	var in_place: bool = level != null and level.scene_file_path == ISLAND and copy != null \
			and level.is_ancestor_of(copy)
	print("paused %s, still waiting %s; heard %s; the player's session %s; on the island %s; errors %d" % [paused,
			waiting, _heard, states.map(func(state: NetSession.State) -> String: return NetSession.State.keys()[state]),
			in_place, _error_count() - errors])
	_expect(paused and waiting and states.is_empty(), "the pause loses neither the level nor the connection")
	_expect(_heard == _followed("island") and in_place, "the level comes after the pause, without a failure")
	_expect(_error_count() == errors, "nothing warns")
	await _end()


func _check_level_that_cannot_come(differs: bool) -> void:
	await _begin("a level that %s ends the following, and the player leaves; the host stays on its level"
			% ("differs from the server's" if differs else "cannot be loaded"), Player.FOLLOWING)
	var walker := await _player_walker(WALKER_AT)
	await _wait_until(func() -> bool: return not _host.is_changing(), 120)
	var root := Node3D.new()
	root.name = &"OtherIsland" if differs else &"NotALevel"
	if differs:
		# An object of a level that the player's island does not have.
		root.add_child((load(PLAYER) as PackedScene).instantiate())
	var space := await _manual_space(root, ISLAND if differs else NOT_A_LEVEL)
	_heard.clear()
	_tree.call(&"expect_error", "differs from the server's" if differs else "could not be loaded")
	_tree.call(&"expect_error", "cannot follow its player")
	_world.move_to_space(walker, space)
	await _wait_for(func() -> bool: return _client.get_state() == NetSession.State.CLOSED, 30.0)
	await _wait_until(func() -> bool: return not _host.is_changing(), 120)
	var missed: Array = _tree.call(&"take_expected_errors")
	var expected: Array = ["started island LOADING", "following failed: level_differs NONE",
			"cancelled island NONE", "built (freed) NONE"] if differs else ["started action_prompt LOADING",
			"following failed: load_failed NONE", "failed action_prompt NONE"]
	var level := _host.get_current_level()
	var stayed: bool = level != null and level.scene_file_path == ISLAND and _host.pause_game
	print("heard %s; errors not heard %s; the player's session %s; the host stays %s" % [_heard, missed,
			NetSession.State.keys()[_client.get_state()], stayed])
	_expect(_heard == expected and missed.is_empty(), "the following fails")
	_expect(_client.get_close_reason() == NetSession.CloseReason.LEFT and stayed,
			"the player leaves; the host stays on its level")
	await _end()


func _check_own_change_refused() -> void:
	await _begin("a change of the level the game starts itself in a session: the host refuses it while the player's"
			+ " game follows its player, and the adapter cancels it otherwise", Player.FOLLOWING)
	var walker := _world.spawn(&"walker", _island_space, Transform3D(Basis(), WALKER_AT), {}, _client.get_slot_id())
	_world.set_controlled(walker)
	await _wait_for(func() -> bool: return _heard.has("started island LOADING"))
	var busy := _host.change_level(MEADOW)
	await _wait_for(func() -> bool: return _heard.has("loaded island NONE") and not _host.is_changing())
	_heard.clear()
	_tree.call(&"expect_error", "that the game started itself is cancelled")
	var accepted := _host.change_level(MEADOW)
	await _wait_until(func() -> bool: return not _host.is_changing(), 60)
	await _ticks(2)
	var missed: Array = _tree.call(&"take_expected_errors")
	var level := _host.get_current_level()
	var stayed: bool = level != null and level.scene_file_path == ISLAND and _copy(walker) != null \
			and level.is_ancestor_of(_copy(walker))
	print("while following: %s; after: %s, heard %s, errors not heard %s; on the island %s" % [error_string(busy),
			error_string(accepted), _heard, missed, stayed])
	_expect(busy == ERR_BUSY, "the host refuses a change while the player's game follows its player")
	_expect(accepted == OK and _heard == ["cancelled world NONE", "started world NONE"] and missed.is_empty() \
			and stayed, "the adapter cancels a change the game starts itself, with an error; the level stays")
	await _end()


func _check_host_leaves_while_following() -> void:
	await _begin("a host taken out of the tree while its level waits for its objects frees that level, which the"
			+ " player's world lets go quietly; the following then fails in time", Player.FOLLOWING,
			_patient_settings())
	_follower.sync_timeout = 1.0
	var walker := _world.spawn(&"walker", _island_space, Transform3D(Basis(), WALKER_AT), {}, _client.get_slot_id())
	_world.set_controlled(walker)
	await _wait_for(func() -> bool: return _follower.get_following() == NetLevels.Following.WAIT_SYNC)
	_network.outage(CLIENT, INF, LoopbackNetwork.Direction.IN)
	var errors := _error_count()
	var view := _host.get_parent()
	view.remove_child(_host)
	var quiet := _error_count() == errors and not _host.is_changing()
	_tree.call(&"expect_error", "cannot follow its player")
	await _wait_until(func() -> bool: return _client.get_state() == NetSession.State.CLOSED, 120)
	await _ticks(2)
	var missed: Array = _tree.call(&"take_expected_errors")
	_network.restore(CLIENT)
	view.add_child(_host)
	var given_back := _host.pause_game and _host.portals_change_level and not _host.is_changing()
	print("quiet as the host left %s; then %s, errors not heard %s; the host's settings back %s; errors %d" % [quiet,
			_heard, missed, given_back, _error_count() - errors])
	_expect(quiet, "the level the host made is let go quietly as the host leaves")
	_expect(_heard.has("following failed: sync_timeout NONE") and missed.is_empty() and given_back
			and _error_count() == errors, "the following fails in time, and the host has its settings back")
	await _end()


## The connection overlay registered through the adapter takes a click while the host's loading screen covers the
## game: the connection is lost while the level waits for its objects, and «Leave» leaves at once.
func _check_overlay_during_load() -> void:
	await _begin("the connection overlay's «Leave» takes a click through the loading screen", Player.FOLLOWING)
	var view := _screen.get_parent() as SubViewport
	view.size = Vector2i(1152, 648)
	var overlay := (load(OVERLAY) as PackedScene).instantiate() as NetConnectionOverlay
	overlay.session = _client
	var finished := []
	overlay.finished.connect(func(reason: NetSession.CloseReason) -> void: finished.append(reason))
	view.add_child(overlay)
	_follower.register_overlay(overlay.panel)
	var walker := _world.spawn(&"walker", _island_space, Transform3D(Basis(), WALKER_AT), {}, _client.get_slot_id())
	_world.set_controlled(walker)
	await _wait_for(func() -> bool: return _follower.get_following() == NetLevels.Following.WAIT_SYNC)
	_network.outage(CLIENT, INF)
	await _wait_until(func() -> bool:
		return _client.get_state() in [NetSession.State.LOST, NetSession.State.RECONNECTING], 240)
	await _frames(2)
	var covering := _screen.is_covering()
	var shown := overlay.visible and overlay.leave_button.visible
	var at := overlay.leave_button.get_global_rect().get_center()
	for pressed: bool in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = pressed
		event.position = at
		event.global_position = at
		view.push_input(event, true)
		await _frames(1)
	await _frames(1)
	print("the screen covers %s, the overlay shows %s; after the click %s %s, finished %s" % [covering, shown,
			NetSession.State.keys()[_client.get_state()], NetSession.CloseReason.keys()[_client.get_close_reason()],
			finished])
	_expect(covering and shown, "the connection is lost while the loading screen covers the game; the overlay shows")
	_expect(_client.get_state() == NetSession.State.CLOSED and _client.get_close_reason() == NetSession.CloseReason.LEFT
			and finished == [NetSession.CloseReason.LEFT], "a click on «Leave» goes through the screen and leaves")
	await _end()
