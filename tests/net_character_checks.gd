extends "res://tests/check_suite.gd"
## A ground character over the network ([code]adapter_ground_character_to_network[/code]): the ranger of the island
## walks its patrol on the server by itself, and its copy in the client's game shows it with the same signals, also from
## a state every third tick; a new copy enters the client's world in its place, a copy from the start. A player's
## character runs on the server by the frames of its player's input: frames of another epoch or for another's object
## are not applied, the walker of a player who sends nothing or only frames that cannot be read waits, then idles, and
## one who sends frames faster than the ticks runs no more ticks than the server's and its reserve; the client's
## window of frames keeps its bounds. The player's own hero is a node of its game that the copies take and park
## ([method NetWorld.adopt]). The player's game shows the server's walker here; the prediction suite runs it at once.
## The server and the client each have a world of their own (a SubViewport with its own 3D world), as on two
## computers, and talk over the network inside the game, or over real ENet on 127.0.0.1 ([member _enet]).

const Checks := preload("res://tests/net_world_checks.gd")
const Stream := preload("res://tests/net_stream_checks.gd")
const Fixture := preload("res://tests/net_world_fixture.gd")
const Enet := preload("res://tests/net_enet_checks.gd")
const ISLAND := "res://shared/world/levels/island/island.tscn"
const PATROL := "res://gdscript/npc/island_patrol.tscn"
const PLAYER := "res://gdscript/player/player.tscn"
const SERVER := "10.0.0.1"
const CLIENT := "10.0.0.2"
const PORT := 7000
# Where the client's sensor of the walker's check stands, and where the walker comes.
const SENSOR_AT := Vector3.ZERO
const WALKER_AT := Vector3(6.0, 0.0, 6.0)
const SECOND_AT := Vector3(-6.0, 0.0, 6.0)

var _box: Node
var _network: LoopbackNetwork
var _server: NetSession
var _client: NetSession
var _world: NetWorld
var _copies: NetWorld
# The worlds of the server and of the client, the server's island and its space.
var _server_view: SubViewport
var _client_view: SubViewport
var _island: Node3D
var _space: NetSpace
# The levels the client's game made; those that never entered the tree are freed at the end.
var _client_levels: Array[Node] = []
# Whether the player's game predicts its walker ([member GroundCharacterNetCodec.predict]); whether walkers that lie in
# a level are networked objects too.
var _predict := false
var _level_walkers := false
# Every how many ticks the server reads the ranger's state; whether the walkers count the ticks they run.
var _poll_ticks := 1
var _counted := false
# Whether the next sessions talk over real ENet on 127.0.0.1 rather than over the network inside the game.
var _enet := false


## The walkers' input, counting the ticks it runs.
class CountedInput:
	extends GroundCharacterNetInput
	var ticks := 0

	func run_tick(node: Node, delta: float) -> void:
		ticks += 1
		super(node, delta)


func _checks() -> Array[Callable]:
	return [_check_npc.bind(1), _check_npc.bind(3), _check_copy_enters_in_place, _check_player_input,
			_check_foreign_frames, _check_idle_and_window, _check_damaged_frames, _check_fast_sender,
			_check_adopted_hero, _check_released_hero_mode, _check_parked_hero_on_disposal.bind(false),
			_check_parked_hero_on_disposal.bind(true)]


# --- Setup ---


# The server with the island, a client that follows it: its player has a marker there. The sessions take
# [param settings], the checks' own if null.
func _begin(title: String, settings: NetSessionSettings = null) -> void:
	print("\n== character: %s%s" % [title, " (over ENet)" if _enet else ""])
	_box = Node.new()
	_box.name = &"NetCharacterChecks"
	_tree.root.add_child(_box)
	_server_view = _view("ServerWorld")
	_client_view = _view("ClientWorld")
	_network = LoopbackNetwork.new()
	_network.latency_msec = 30.0
	Fixture.journal.clear()
	Fixture.hook = Callable()
	var walker := _walker_schema()
	# The ranger's patrol is the server's: its copies show what the server's ranger does.
	var patrol_codec := GroundCharacterNetCodec.new()
	patrol_codec.character = ^"Character"
	patrol_codec.poll_ticks = _poll_ticks
	var patrol := NetSchema.of([], NetSchema.Visibility.SPACE)
	patrol.codec = patrol_codec
	patrol.server_only = [^"Character/PatrolController"]
	var kinds := _kinds(walker)
	var schemas := NetSchemaRegistry.new().add_scene(load(PATROL), patrol)
	if _level_walkers:
		schemas.add_scene(load(PLAYER), walker)
	_server = _session("Server", kinds, schemas, settings)
	var address := Enet.SERVER if _enet else SERVER
	var port := Enet._free_port() if _enet else PORT
	var transports: Array[NetTransport] = [ENetTransport.new(port, address) if _enet
			else _network.create_transport(SERVER, PORT) as NetTransport]
	_expect(_server.start_server(transports) == OK, "the server starts")
	_world = _server.world
	_island = (load(ISLAND) as PackedScene).instantiate()
	_space = _world.add_space(_island, "Island")
	_server_view.add_child(_island)
	_client = _session("Client", kinds, schemas, settings)
	_copies = _client.world
	_play_levels(_copies)
	var transport: NetTransport = ENetTransport.new() if _enet else _network.create_transport(CLIENT) as NetTransport
	_client.start_client(transport, address, port, "Wanderer")
	await _wait_until(func() -> bool: return _client.get_state() == NetSession.State.CONNECTED, 120)
	_expect(_client.get_state() == NetSession.State.CONNECTED, "the client joins")
	var marker := _world.spawn(&"marker", _space, Transform3D(Basis(), Vector3(0.0, 0.0, -2.0)), {},
			_client.get_slot_id())
	_world.set_controlled(marker)
	await _wait_until(func() -> bool:
		return _client_view.get_child_count() > 0 and _client_view.get_child(0).is_inside_tree(), 300)
	_expect(_client_view.get_child_count() > 0, "the client follows its player to the island")


# The kinds the server makes: the players' markers and walkers, with [param walker] the walkers' schema.
func _kinds(walker: NetSchema) -> NetKinds:
	return NetKinds.new() \
			.add(&"marker", Checks._pack(Checks._thing("Marker")), Stream._schema(NetSchema.Visibility.SPACE)) \
			.add(&"walker", load(PLAYER), walker)


# The schema of the players' walkers.
func _walker_schema() -> NetSchema:
	var walker := NetSchema.of([], NetSchema.Visibility.SPACE)
	var walker_codec := GroundCharacterNetCodec.new()
	walker_codec.predict = _predict
	walker.codec = walker_codec
	walker.input = CountedInput.new() if _counted else GroundCharacterNetInput.new()
	return walker


func _end() -> void:
	for session: NetSession in [_server, _client]:
		if session.get_state() in [NetSession.State.SERVING, NetSession.State.CONNECTED]:
			var problems := session.world.check_records()
			_expect(problems.is_empty(), "the records of %s agree with the tree %s" % [session.name, problems])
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
	_island = null
	_space = null
	await _ticks(2)


# A world of its own for one peer.
func _view(view_name: String) -> SubViewport:
	var view := SubViewport.new()
	view.name = view_name
	view.own_world_3d = true
	view.size = Vector2i(64, 64)
	_box.add_child(view)
	return view


func _session(session_name: String, kinds: NetKinds, schemas: NetSchemaRegistry,
		settings: NetSessionSettings) -> NetSession:
	var session := NetSession.new()
	session.name = session_name
	session.settings = settings if settings != null else Stream._settings()
	session.kinds = kinds
	session.schemas = schemas
	_box.add_child(session)
	return session


# The checks play the client's game: an announced island is made and described, a complete one put into the client's
# world ([param view], the first client's if null), one let go freed.
func _play_levels(world: NetWorld, view: SubViewport = null) -> void:
	world.space_announced.connect(func(space: NetSpace) -> void:
		var root := (load(ISLAND) as PackedScene).instantiate()
		_client_levels.append(root)
		_expect(world.describe_space(space, root) == OK, "the client describes the island"))
	world.space_synced.connect(func(space: NetSpace) -> void:
		(view if view != null else _client_view).add_child(space.root))
	world.space_removed.connect(func(space: NetSpace) -> void:
		if is_instance_valid(space.root) and not space.root.is_queued_for_deletion():
			space.root.queue_free())


# The copy of the server's [param node] in play on the client, or null.
func _copy(node: Node) -> Node:
	return _copies.find(_world.get_id(node))


# Settings under which a client may send nothing for a while and stay: no connection is lost in 3 s.
static func _patient_settings() -> NetSessionSettings:
	var settings := Stream._settings()
	settings.lost_after = 3.0
	settings.client_lost_after = 3.0
	return settings


# The server's walker owned and controlled by the client's player at [param at], and its copy in the client's game
# once it is in play (null if it does not come).
func _player_walker(at: Vector3) -> Array:
	var walker := _world.spawn(&"walker", _space, Transform3D(Basis(), at), {}, _client.get_slot_id())
	_world.set_controlled(walker)
	await _wait_until(func() -> bool: return _copy(walker) != null and _copy(walker).is_inside_tree(), 300)
	return [walker, _copy(walker)]


# How often [param body] has jumped since this call, in a list of one number.
static func _jumps(body: GroundCharacter) -> Array[int]:
	var jumps: Array[int] = [0]
	body.jumped.connect(func() -> void: jumps[0] += 1)
	return jumps


# A frame of [GroundCharacterNetInput] for [param body]: a jump, no sprint.
static func _jump_frame(body: GroundCharacter) -> PackedByteArray:
	var names: Array = body.get_commands().keys()
	names.sort_custom(func(first: StringName, second: StringName) -> bool: return str(first) < str(second))
	return PackedByteArray([0, 1, names.find(&"jump")])


# The bytes of the client's window of frames, as it counts them, and the age of its oldest frame in ticks.
func _window() -> Vector2i:
	var window: Array = _copies._client_stream._window
	var bytes := 0
	for frame: NetClientStream.FrameOut in window:
		bytes += frame.data.size() + 2
	return Vector2i(bytes, _client.get_tick() - window[0].tick if not window.is_empty() else 0)


# Notes what [param body] tells, with the tick [param tick] gives at each: [tick, what].
static func _listen(body: GroundCharacter, tick: Callable) -> Array:
	var heard := []
	body.stepped.connect(func(_sprinting: bool) -> void: heard.append([tick.call(), &"stepped"]))
	body.jumped.connect(func() -> void: heard.append([tick.call(), &"jumped"]))
	body.left_floor.connect(func() -> void: heard.append([tick.call(), &"left_floor"]))
	body.touched_floor.connect(func(_speed: float) -> void: heard.append([tick.call(), &"touched_floor"]))
	body.landed.connect(func(_speed: float) -> void: heard.append([tick.call(), &"landed"]))
	body.state_changed.connect(func(state: GroundCharacter.State, _previous: GroundCharacter.State) -> void:
		heard.append([tick.call(), StringName("state %s" % GroundCharacter.State.keys()[state])]))
	return heard


# How often each thing was heard in [param heard] ([method _listen]) from the tick [param from] up to [param to], and
# the states in their order.
static func _counts(heard: Array, from: float, to: float) -> Dictionary:
	var counts := {"stepped": 0, "jumped": 0, "left_floor": 0, "touched_floor": 0, "landed": 0, "states": []}
	for entry: Array in heard:
		if entry[0] < from or entry[0] >= to:
			continue
		var what := String(entry[1])
		if what.begins_with("state "):
			counts["states"].append(what)
		else:
			counts[what] += 1
	return counts


# --- Checks ---


func _check_npc(poll_ticks: int) -> void:
	_poll_ticks = poll_ticks
	# The copies are shown later than the server reads the ranger's state, at any rate of ticks: they blend each state.
	var settings := Stream._settings()
	settings.interpolation_delay = maxf(settings.interpolation_delay,
			2.0 * poll_ticks / Engine.physics_ticks_per_second)
	await _begin("the ranger walks its patrol on the server by itself, its state read every %d tick(s); its copy shows"
			% poll_ticks + " it with the same signals", settings)
	_poll_ticks = 1
	var actor := _island.find_child("IslandPatrol", true, false) as PatrolActor
	var ranger := actor.character
	await _wait_until(func() -> bool: return _copy(actor) != null and _copy(actor).is_inside_tree(), 300)
	var copy_actor := _copy(actor) as PatrolActor
	if copy_actor == null:
		_expect(false, "the ranger has a copy in the client's island")
		await _end()
		return
	var copy := copy_actor.character
	_expect(ranger.simulation_mode == GroundCharacter.SimulationMode.AUTOMATIC
			and copy.simulation_mode == GroundCharacter.SimulationMode.REPLICA
			and copy.get_node_or_null(^"PatrolController") == null,
			"the server's ranger runs by itself, its copy shows the server's and has no controller")
	# Both hear from the next tick of the server on; the copy shows it later, by the interpolation delay.
	var server_heard := _listen(ranger, func() -> float: return float(_server.get_tick()))
	var copy_heard := _listen(copy, func() -> float: return _client.get_display_tick())
	var from := float(_server.get_tick() + 1)
	# The ranger's place by the server's tick, and how far the copy is from it at the client's display tick: anywhere,
	# and while the ranger walks on the ground (a jump starts between two states read, which the copy blends).
	var places := {}
	var grounded := {}
	var largest_error := [0.0, 0.0]
	var start := copy.global_position
	var moved := [0.0]
	var probe := Stream.Probe.new()
	probe.sample = func() -> void:
		places[_server.get_tick()] = ranger.global_position
		grounded[_server.get_tick()] = ranger.is_on_floor()
		var display := _client.get_display_tick()
		var before: Vector3 = places.get(floori(display), Vector3.INF)
		var after: Vector3 = places.get(floori(display) + 1, Vector3.INF)
		if before.is_finite() and after.is_finite():
			var error := copy.global_position.distance_to(before.lerp(after, display - floorf(display)))
			largest_error[0] = maxf(largest_error[0], error)
			var reads := range(floori(display) - poll_ticks, floori(display) + poll_ticks + 1)
			if reads.all(func(tick: int) -> bool: return grounded.get(tick, false)):
				largest_error[1] = maxf(largest_error[1], error)
		moved[0] = maxf(moved[0], copy.global_position.distance_to(start))
	_box.add_child(probe)
	for tick in 480:
		# The server's game makes the ranger jump now and then.
		if tick == 120 or tick == 300:
			ranger.jump()
		await _tree.physics_frame
	actor.controller.stop()
	await _ticks(90)
	probe.free()
	# The ranger has stood for a while, and the copy shows that time too.
	var to := float(_server.get_tick() - 20)
	var server_counts := _counts(server_heard, from, to)
	var copy_counts := _counts(copy_heard, from, to)
	print("server %s\ncopy   %s\nthe copy moved up to %.2f m; largest distance from the server's ranger at the shown"
			% [server_counts, copy_counts, moved[0]] + " tick %.3f m, on the ground %.3f m" % largest_error)
	_expect(moved[0] > 1.0 and server_counts["jumped"] == 2, "the ranger walks and jumps twice")
	for what: String in ["jumped", "left_floor", "touched_floor", "landed"]:
		_expect(copy_counts[what] == server_counts[what], "the copy reports %s as often as the ranger" % what)
	_expect(absi(copy_counts["stepped"] - server_counts["stepped"]) <= 1,
			"the copy steps as the ranger does, give or take one")
	_expect(copy_counts["states"] == server_counts["states"], "the copy goes through the same states")
	# Off the ground the copy may cut a jump's start short, by up to 2 m/s over the time between two reads.
	var read_period := float(poll_ticks) / Engine.physics_ticks_per_second
	_expect(largest_error[0] < 2.0 * read_period and largest_error[1] < 0.05,
			"the copy shows the server's ranger of the interpolation delay ago")
	await _end()


func _check_copy_enters_in_place() -> void:
	await _begin("a new copy enters the client's world in its place, a copy from the start")
	(_island.find_child("IslandPatrol", true, false) as PatrolActor).controller.stop()
	# A sensor at the origin of the client's island: a walker that came there first would set it off.
	var sensor := Area3D.new()
	sensor.name = &"Sensor"
	sensor.position = SENSOR_AT
	# Characters are on a layer of their own: the sensor watches every layer.
	sensor.collision_mask = 0xFFFFFFFF
	var shape := CollisionShape3D.new()
	var sphere := SphereShape3D.new()
	sphere.radius = 1.5
	shape.shape = sphere
	sensor.add_child(shape)
	var bodies: Array[String] = []
	sensor.body_entered.connect(func(body: Node3D) -> void:
		if body is GroundCharacter and not body.get_parent() is PatrolActor:
			bodies.append(String(body.name)))
	_client_view.get_child(0).add_child(sensor)
	await _ticks(2)
	var entered := []
	_copies.object_spawned.connect(func(node: Node) -> void:
		var body := node as GroundCharacter
		if body != null:
			entered.append([body.global_position, body.simulation_mode]))
	var walker := _world.spawn(&"walker", _space, Transform3D(Basis(), WALKER_AT)) as GroundCharacter
	await _wait_until(func() -> bool: return not entered.is_empty(), 300)
	await _ticks(30)
	_expect(walker.simulation_mode == GroundCharacter.SimulationMode.AUTOMATIC,
			"the server's character runs by itself")
	_expect(entered.size() == 1 and (entered[0][0] as Vector3).distance_to(WALKER_AT) < 0.05
			and entered[0][1] == GroundCharacter.SimulationMode.REPLICA,
			"the copy comes into play in the walker's place, a copy %s" % [entered])
	_expect(bodies.is_empty(), "no character crossed the client's origin %s" % [bodies])
	var copy := _copy(walker) as Node3D
	_expect(copy != null and copy.global_position.distance_to(walker.global_position) < 0.05,
			"the copy stands where the walker stands")
	await _end()


func _check_player_input() -> void:
	await _begin("a player's character runs on the server by its player's frames; its copy follows, stamina too")
	(_island.find_child("IslandPatrol", true, false) as PatrolActor).controller.stop()
	var pair: Array = await _player_walker(WALKER_AT)
	var walker: GroundCharacter = pair[0]
	var copy := pair[1] as GroundCharacter
	if copy == null:
		_expect(false, "the walker has a copy in its player's game")
		await _end()
		return
	_expect(walker.simulation_mode == GroundCharacter.SimulationMode.MANUAL
			and copy.simulation_mode == GroundCharacter.SimulationMode.REPLICA
			and _copies.get_role(copy) == NetWorld.Role.CONTROLLED,
			"the server runs the walker by its player's input; the player's copy shows the server's")
	var server_jumps := _jumps(walker)
	var copy_jumps := _jumps(copy)
	var places := {}
	var largest_error := [0.0]
	var probe := Stream.Probe.new()
	probe.sample = func() -> void:
		places[_server.get_tick()] = walker.global_position
		var display := _client.get_display_tick()
		var before: Vector3 = places.get(floori(display), Vector3.INF)
		var after: Vector3 = places.get(floori(display) + 1, Vector3.INF)
		if before.is_finite() and after.is_finite():
			largest_error[0] = maxf(largest_error[0], copy.global_position.distance_to(
					before.lerp(after, display - floorf(display))))
	_box.add_child(probe)
	# The player's game gives its copy what its input nodes would: a run to +X with a sprint, then a jump.
	copy.sprint_requested = true
	copy.apply_command(&"steer", Vector3.RIGHT, Vector3.ZERO)
	await _ticks(60)
	var sprinting := walker.is_sprinting()
	copy.jump()
	await _ticks(60)
	copy.sprint_requested = false
	copy.apply_command(&"halt")
	await _ticks(40)
	probe.free()
	var status: Vector3i = _copies._client_stream.get_input_status(_world.get_id(walker))
	print("the walker ran %.2f m to +X; jumps %d / %d; stamina %.3f / %.3f; largest distance %.3f m; frame %s"
			% [walker.global_position.x - WALKER_AT.x, server_jumps[0], copy_jumps[0], walker.stamina.get_ratio(),
			copy.stamina.get_ratio(), largest_error[0], status])
	_expect(walker.global_position.x - WALKER_AT.x > 3.0 and sprinting, "the walker runs and sprints by the frames")
	_expect(server_jumps[0] == 1 and copy_jumps[0] == 1, "the walker jumps once by the frames, its copy with it")
	_expect(walker.stamina.get_ratio() < 0.99 and absf(copy.stamina.get_ratio() - walker.stamina.get_ratio()) < 0.05,
			"the player's copy shows the walker's stamina")
	_expect(largest_error[0] < 0.1, "the copy shows the server's walker of the interpolation delay ago")
	_expect(status.x > 0 and status.y > 0, "the server tells the player's game which frame it applied, and when")
	await _end()


func _check_foreign_frames() -> void:
	await _begin("frames of another epoch or for another's object are not applied; foreign ones are counted",
			_patient_settings())
	var actor := _island.find_child("IslandPatrol", true, false) as PatrolActor
	actor.controller.stop()
	var pair: Array = await _player_walker(WALKER_AT)
	var walker: GroundCharacter = pair[0]
	var slot := _server.find_slot(_client.get_slot_id())
	var record: NetWorld.Record = _world._records.get(_world.get_id(walker))
	var stream := _world._server_stream
	var ticks := Engine.physics_ticks_per_second
	await _ticks(30)
	# The player's own frames stop coming; the checks bring frames into the server as its packets would.
	_network.outage(CLIENT, 1500.0, LoopbackNetwork.Direction.OUT)
	await _ticks(ticks / 3)
	var jumps := _jumps(walker)
	var ranger_jumps := _jumps(actor.character)
	var frame := _jump_frame(walker)
	var dropped := slot.dropped_frames
	var next := stream.input_of(slot, record).last + 1
	stream._take_frames(slot, record.id, record.epoch + 1, [next], [frame])
	stream._take_frames(slot, record.id, record.epoch - 1, [next], [frame])
	await _ticks(ticks / 6)
	_expect(jumps[0] == 0, "a frame of another epoch is not applied")
	stream._take_frames(slot, _world.get_id(actor), 1, [next], [frame])
	stream._take_frames(slot, _world.get_id(walker), record.epoch, [next], [PackedByteArray([9, 9])])
	await _ticks(ticks / 6)
	_expect(ranger_jumps[0] == 0 and jumps[0] == 0, "neither another's frame nor an unreadable one is applied")
	_expect(slot.dropped_frames == dropped + 2, "the foreign frame and the unreadable one are counted (%d)"
			% (slot.dropped_frames - dropped))
	next = stream.input_of(slot, record).last + 1
	stream._take_frames(slot, record.id, record.epoch, [next], [frame])
	await _ticks(ticks / 6)
	_expect(jumps[0] == 1, "a frame of the walker's epoch is applied")
	_network.restore(CLIENT)
	await _end()


func _check_idle_and_window() -> void:
	await _begin("a player who sends nothing waits on the server, then idles; the window of frames keeps 600 B and 1 s",
			_patient_settings())
	(_island.find_child("IslandPatrol", true, false) as PatrolActor).controller.stop()
	var pair: Array = await _player_walker(WALKER_AT)
	var walker: GroundCharacter = pair[0]
	var copy := pair[1] as GroundCharacter
	if copy == null:
		_expect(false, "the walker has a copy in its player's game")
		await _end()
		return
	var ticks := Engine.physics_ticks_per_second
	copy.sprint_requested = true
	copy.apply_command(&"steer", Vector3.RIGHT, Vector3.ZERO)
	await _ticks(ticks * 2 / 3)
	_network.outage(CLIENT, 2500.0, LoopbackNetwork.Direction.OUT)
	# input_idle_time is 0.5 s: the frames on their way and in the server's queue run out, the walker waits for more
	# where it is, then stops what it was told.
	await _ticks(ticks / 6)
	var running := walker.get_move_speed()
	var waiting := walker.global_position
	await _ticks(ticks / 4)
	var waited := walker.global_position.distance_to(waiting)
	await _ticks(ticks * 21 / 20)
	var stopped := walker.get_move_speed()
	var requested := walker.sprint_requested
	var window := _window()
	print("0.2 s into the outage at %.2f m/s, moved %.3f m in the next 0.25 s; 1.5 s in %.2f m/s; window %d B, oldest"
			% [running, waited, stopped, window.x] + " %d ticks" % window.y)
	_expect(running > 1.0 and waited < 0.001, "a walker without frames waits where it is, still told to run")
	_expect(stopped < 0.1 and not requested, "then it stops and its sprint ends: it idles")
	_expect(window.x <= NetEntries.FRAME_WINDOW_BYTES and window.y <= ticks,
			"the window keeps to 1 s of frames: the oldest go")
	# Frames of three steers each, for 0.5 s: the bytes bound the window before its age does.
	for tick in ticks / 2:
		for direction: Vector3 in [Vector3.RIGHT, Vector3.BACK, Vector3.RIGHT if tick % 2 == 0 else Vector3.BACK]:
			copy.apply_command(&"steer", direction, Vector3.ZERO)
		await _tree.physics_frame
	window = _window()
	var count: int = _copies._client_stream._window.size()
	print("with three steers each tick: window %d B in %d frames, oldest %d ticks" % [window.x, count, window.y])
	_expect(window.x <= NetEntries.FRAME_WINDOW_BYTES and window.y < ticks / 2,
			"the window keeps to 600 B: the oldest go")
	_network.restore(CLIENT)
	await _end()


# The player's walker, counting the ticks it runs, its slot on the server and its record there, once its player's own
# frames stop coming for [param seconds]: the checks bring frames into the server as its packets would. A server that
# hears nothing from the client for that long keeps it.
func _counted_walker(title: String, seconds: float) -> Array:
	var settings := _patient_settings()
	settings.lost_after = seconds + 2.0
	settings.return_window = maxf(settings.return_window, settings.lost_after + 5.0)
	_counted = true
	await _begin(title, settings)
	_counted = false
	(_island.find_child("IslandPatrol", true, false) as PatrolActor).controller.stop()
	var walker: GroundCharacter = (await _player_walker(WALKER_AT))[0]
	await _ticks(30)
	_network.outage(CLIENT, seconds * 1000.0, LoopbackNetwork.Direction.OUT)
	return [walker, _server.find_slot(_client.get_slot_id()), _world._records.get(_world.get_id(walker))]


func _check_damaged_frames() -> void:
	var ticks := Engine.physics_ticks_per_second
	var taken: Array = await _counted_walker("only frames that cannot be read come: the walker in the air waits, then"
			+ " idles and falls, never more than a tick a server tick", 4.0)
	var walker: GroundCharacter = taken[0]
	var slot: PlayerSlot = taken[1]
	var record: NetWorld.Record = taken[2]
	var stream := _world._server_stream
	var input := record.schema.input as CountedInput
	# The frames on their way run out; the walker begins to wait, and is put up in the air.
	await _ticks(ticks / 6)
	walker.teleport(WALKER_AT + Vector3.UP * 5.0)
	var ran := input.ticks
	var start := _server.get_tick()
	var dropped := slot.dropped_frames
	var waiting := 0.0
	for tick in ticks * 3:
		stream._take_frames(slot, record.id, record.epoch, [stream.input_of(slot, record).last + 1],
				[PackedByteArray([9, 9])])
		await _tree.physics_frame
		if tick == ticks / 4:
			waiting = walker.global_position.y - WALKER_AT.y
	ran = input.ticks - ran
	var elapsed := _server.get_tick() - start
	print("0.25 s in %.2f m up; at the end %.3f m up, on the floor %s; ran %d ticks in %d of the server's;"
			% [waiting, walker.global_position.y - WALKER_AT.y, walker.is_on_floor(), ran, elapsed]
			+ " %d frames dropped" % (slot.dropped_frames - dropped))
	_expect(waiting > 4.9, "while frames that cannot be read come the walker waits where it is, as without frames")
	_expect(walker.global_position.y - WALKER_AT.y < 0.1 and walker.is_on_floor(), "then it idles: it falls and lands")
	_expect(ran > 0 and ran <= elapsed + 1, "it runs no more than a tick a server tick")
	_expect(slot.dropped_frames - dropped >= ticks * 3 - 2, "each frame that cannot be read is counted")
	_network.restore(CLIENT)
	await _end()


func _check_fast_sender() -> void:
	var ticks := Engine.physics_ticks_per_second
	var taken: Array = await _counted_walker("a game sends three frames a tick for 4 s: the server runs its walker no"
			+ " more ticks than its own, the ticks it waited and the frames it keeps in reserve", 6.0)
	var slot: PlayerSlot = taken[1]
	var record: NetWorld.Record = taken[2]
	var stream := _world._server_stream
	var input := record.schema.input as CountedInput
	# The walker has waited and idles.
	await _ticks(ticks)
	var ran := input.ticks
	var start := _server.get_tick()
	var next := stream.input_of(slot, record).last
	for tick in ticks * 4:
		var numbers: Array[int] = []
		var frames: Array[PackedByteArray] = []
		for index in 3:
			next += 1
			numbers.append(next)
			frames.append(PackedByteArray([0, 0]))
		stream._take_frames(slot, record.id, record.epoch, numbers, frames)
		await _tree.physics_frame
	ran = input.ticks - ran
	var elapsed := _server.get_tick() - start
	var allowed := elapsed + maxi(_server._input_idle_ticks, 1) + _server.settings.input_queue_frames + 2
	print("sent %d frames in %d ticks; the walker ran %d ticks, %d allowed" % [ticks * 12, elapsed, ran, allowed])
	_expect(ran > elapsed / 2 and ran <= allowed,
			"the server runs no more ticks than its own, the ticks the walker waited and its reserve")
	_network.restore(CLIENT)
	await _end()


func _check_adopted_hero() -> void:
	await _begin("the player's own hero: the copies of its kind take it, park it when they leave and take it again")
	(_island.find_child("IslandPatrol", true, false) as PatrolActor).controller.stop()
	var hero := (load(PLAYER) as PackedScene).instantiate() as GroundCharacter
	hero.name = &"Hero"
	_client_view.add_child(hero)
	var layer := hero.collision_layer
	var original_mode := hero.simulation_mode
	_expect(_copies.adopt(&"walker", hero) == OK, "the client's game adopts its hero")
	_expect(not hero.visible and hero.collision_layer == 0 and hero.process_mode == Node.PROCESS_MODE_DISABLED,
			"a hero without a copy is parked: hidden, without collisions, not run")
	var pair: Array = await _player_walker(WALKER_AT)
	var walker: GroundCharacter = pair[0]
	_expect(pair[1] == hero and hero.visible and hero.collision_layer == layer
			and hero.global_position.distance_to(WALKER_AT) < 0.05
			and hero.simulation_mode == GroundCharacter.SimulationMode.REPLICA,
			"the walker's copy is the hero, out of its parking, in the walker's place")
	hero.apply_command(&"steer", Vector3.RIGHT, Vector3.ZERO)
	await _ticks(40)
	_expect(walker.global_position.x - WALKER_AT.x > 1.0, "the hero's input runs the server's walker")
	_world.despawn(walker)
	await _wait_until(func() -> bool: return _copies.get_id(hero) == 0, 120)
	_expect(is_instance_valid(hero) and hero.is_inside_tree() and not hero.visible and hero.collision_layer == 0,
			"when the walker leaves, the hero stays, parked")
	var second := (await _player_walker(SECOND_AT))[0] as GroundCharacter
	_expect(_copy(second) == hero and hero.visible and hero.global_position.distance_to(SECOND_AT) < 0.05,
			"the next walker of the player takes the hero again, in its place")
	# Given to the server, the walker is no longer the player's own: the hero is parked, the walker gets a copy.
	_world.set_owner_slot(second, 0)
	await _wait_until(func() -> bool: return _copy(second) != null and _copy(second) != hero, 120)
	_expect(_copy(second) != null and _copy(second) != hero and not hero.visible and hero.collision_layer == 0,
			"a walker given to another owner gives the hero back to its parking and gets a copy of its own")
	var third := (await _player_walker(WALKER_AT))[0] as GroundCharacter
	_expect(_copy(third) == hero, "the player's next walker takes the hero")
	_expect(_copies.release(&"walker") == OK, "the client's game lets its hero go")
	await _wait_until(func() -> bool: return _copy(third) != null and _copy(third) != hero, 120)
	_expect(_copy(third) != null and _copy(third) != hero and hero.visible and hero.collision_layer == layer
			and hero.process_mode == Node.PROCESS_MODE_INHERIT,
			"a released hero gets back what it had, and the walker gets a copy of its own")
	_expect(hero.simulation_mode == original_mode, "the released hero resumes its own simulation")
	await _end()


func _check_released_hero_mode() -> void:
	await _begin("releasing an adopted character restores its chosen simulation mode")
	var hero := (load(PLAYER) as PackedScene).instantiate() as GroundCharacter
	hero.simulation_mode = GroundCharacter.SimulationMode.MANUAL
	_client_view.add_child(hero)
	_expect(_copies.adopt(&"walker", hero) == OK, "adopt the manually driven character")
	var walker: GroundCharacter = (await _player_walker(WALKER_AT))[0]
	_expect(_copy(walker) == hero and hero.simulation_mode == GroundCharacter.SimulationMode.REPLICA,
			"the client borrows the character's simulation")
	_expect(_copies.release(&"walker") == OK, "release the game-owned character")
	await _wait_until(func() -> bool: return _copy(walker) != null and _copy(walker) != hero, 120)
	_expect(_copy(walker) != null and _copy(walker) != hero
			and hero.simulation_mode == GroundCharacter.SimulationMode.MANUAL,
			"the released character gets its original manual mode back")
	await _end()


func _check_parked_hero_on_disposal(adopt_while_idle: bool) -> void:
	await _begin("disposing of a %s session releases a hero that never received its first copy"
			% ("stopped" if adopt_while_idle else "connected"))
	if adopt_while_idle:
		_client.leave()
	var hero := (load(PLAYER) as PackedScene).instantiate() as GroundCharacter
	_tree.root.add_child(hero)
	hero.process_mode = Node.PROCESS_MODE_PAUSABLE
	var layer := hero.collision_layer
	var mask := hero.collision_mask
	_expect(_copies.adopt(&"walker", hero) == OK and not hero.visible
			and hero.collision_layer == 0 and hero.collision_mask == 0
			and hero.process_mode == Node.PROCESS_MODE_DISABLED,
			"the character is parked while it waits for its first copy")
	await _end()
	_expect(hero.visible and hero.collision_layer == layer and hero.collision_mask == mask
			and hero.process_mode == Node.PROCESS_MODE_PAUSABLE,
			"destroying the session restores the game-owned character's visibility, collisions and processing")
	hero.free()
