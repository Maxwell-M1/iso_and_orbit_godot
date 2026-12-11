extends "res://tests/check_suite.gd"
## The world's stream from the server to its clients over a [LoopbackNetwork]: values and their codec, the clock and the
## display delay, one tick in memory, what the server sends and sends again, within its budgets and in which order, the
## client's copies and how they show the server's state, a client following its player's level, objects riding on
## others, events, and the table of players.

const Checks := preload("res://tests/net_world_checks.gd")
const Fixture := preload("res://tests/net_world_fixture.gd")
const TestCodec := preload("res://tests/net_test_codec.gd")
const Dial := preload("res://tests/net_test_dial.gd")
const SERVER := "10.0.0.1"
const CLIENT := "10.0.0.2"
const PORT := 7000
# Where a passenger rides on its carrier in the checks of carriers.
const ABOVE := Vector3(0.0, 1.0, 0.0)
# The key of the level with objects kept by a codec ([method _dial_level]) and its scene file while it is made.
const DIAL_LEVEL := "Dials"

static var _dial_level_scene: PackedScene

# What a check makes lives here; it is freed at the end of the check.
var _box: Node
var _network: LoopbackNetwork
var _server: NetSession
var _client: NetSession
# The server's world and the client's.
var _world: NetWorld
var _copies: NetWorld
# What the client's world tells, as short strings in order.
var _log: Array[String] = []
var _kinds: NetKinds
var _schemas: NetSchemaRegistry
# The levels the checks made for clients; those that never entered the tree are freed at the end.
var _client_levels: Array[Node] = []
var _orphans := {}


## Calls [member sample] in each physics tick, after the client's copies are shown.
class Probe:
	extends Node
	var sample := Callable()

	func _physics_process(_delta: float) -> void:
		sample.call()


func _checks() -> Array[Callable]:
	return [_check_codec, _check_limits, _check_clock, _check_round_trip, _check_local_display, _check_updates,
			_check_repeats, _check_short_lives, _check_forgotten_generations, _check_slot_budget, _check_spawn_burst, _check_server_budget,
			_check_large_state,
			_check_refresh, _check_refresh_differs, _check_refresh_unsent, _check_codec_states, _check_codec_riding,
			_check_codec_level, _check_copies, _check_tombstones, _check_display, _check_following,
			_check_moved_between_levels.bind(true), _check_moved_between_levels.bind(false), _check_level_diff,
			_check_level_out_of_play, _check_level_described_again, _check_places, _check_riding,
			_check_boarding, _check_carrier_gone, _check_carrier_spawns, _check_carrier_refused, _check_owner_values,
			_check_adopted_parts, _check_one_version_a_tick, _check_written_once, _check_poll_periods,
			_check_slow_reads, _check_resting_copies, _check_freed_copy, _check_return_without_world, _check_events,
			_check_slot_table, _check_debug_digest]


# --- Setup ---


# A mover every player sees, a sensor with an area, a hero that lives in levels, an item seen by its owner, an object
# too large to send, a keeper with values for its owner and for the others, a hider with values for its owner and for
# its spawn ([method _unsent_schema]), a runner like the mover whose state counts four times when the packets are
# full, a note whose text may grow too large, objects whose state a codec keeps (see [method _codec_schema]); the
# level objects have the hero's schema, the dials of a level a codec's.
func _catalogs() -> void:
	var sensor := Checks._thing("Sensor")
	var area := Area3D.new()
	area.name = &"Area"
	var shape := CollisionShape3D.new()
	shape.shape = SphereShape3D.new()
	area.add_child(shape)
	sensor.add_child(area)
	var blob := Checks._thing("Blob")
	blob.editor_description = "a".repeat(1100)
	var runner := _schema(NetSchema.Visibility.ALL)
	runner.priority = 4.0
	# The place read every 10 ticks, the count only when the object is marked dirty.
	var poller := _schema(NetSchema.Visibility.ALL)
	poller.properties[0].poll_ticks = 10
	poller.properties[2].poll_ticks = 0
	_kinds = NetKinds.new().add(&"mover", Checks._pack(Checks._thing("Mover")), _schema(NetSchema.Visibility.ALL)) \
			.add(&"sensor", Checks._pack(sensor), _schema(NetSchema.Visibility.ALL)) \
			.add(&"hero", Checks._pack(Checks._thing("Hero")), _schema(NetSchema.Visibility.SPACE)) \
			.add(&"item", Checks._pack(Checks._thing("Item")), _schema(NetSchema.Visibility.OWNER)) \
			.add(&"blob", Checks._pack(blob), NetSchema.of([^":editor_description"], NetSchema.Visibility.ALL)) \
			.add(&"keeper", Checks._pack(Checks._thing("Keeper")), _split_schema(NetSchema.Visibility.ALL)) \
			.add(&"hider", Checks._pack(Checks._thing("Hider")), _unsent_schema()) \
			.add(&"runner", Checks._pack(Checks._thing("Runner")), runner) \
			.add(&"poller", Checks._pack(Checks._thing("Poller")), poller) \
			.add(&"note", Checks._pack(Checks._thing("Note")), NetSchema.of([^":editor_description"],
					NetSchema.Visibility.ALL)) \
			.add(&"dial", Checks._pack(Checks._thing("Dial")), _codec_schema(NetSchema.Visibility.ALL, 3)) \
			.add(&"quiet_dial", Checks._pack(Checks._thing("QuietDial")), _codec_schema(NetSchema.Visibility.ALL, 0)) \
			.add(&"rider", Checks._pack(Checks._thing("Rider")), _codec_schema(NetSchema.Visibility.SPACE, 1))
	_schemas = NetSchemaRegistry.new().add_script(Fixture, _schema(NetSchema.Visibility.SPACE)) \
			.add_script(Dial, _codec_schema(NetSchema.Visibility.SPACE, 1))


# A level from a scene file with two dials kept by a codec: Turned at (2, 0, 0), on, count 3, and Still at (0, 0, 3),
# count 1.
static func _dial_level(level_name: String) -> Node3D:
	if _dial_level_scene == null:
		var level := Node3D.new()
		var turned: Node3D = Dial.new()
		turned.name = &"Turned"
		turned.position = Vector3(2.0, 0.0, 0.0)
		turned.set(&"on", true)
		turned.set(&"count", 3)
		level.add_child(turned)
		var still: Node3D = Dial.new()
		still.name = &"Still"
		still.position = Vector3(0.0, 0.0, 3.0)
		still.set(&"count", 1)
		level.add_child(still)
		var path := fixture_path("net-stream-dials.tscn")
		ResourceSaver.save(Checks._pack(level), path)
		_dial_level_scene = ResourceLoader.load(path, "", ResourceLoader.CACHE_MODE_REPLACE)
	var root: Node3D = _dial_level_scene.instantiate()
	root.name = level_name
	return root


# The place, on and count kept by a codec read every [param poll_ticks] ticks ([code]net_test_codec.gd[/code]: on for
# the players other than the owner, count for the owner alone), and the text of the node next to it, a property.
static func _codec_schema(visible: NetSchema.Visibility, poll_ticks: int) -> NetSchema:
	var schema := NetSchema.of([^":editor_description"], visible)
	schema.codec = TestCodec.new()
	schema.codec.poll_ticks = poll_ticks
	return schema


# The position blended, on held, count snapped with notify; every notification of the fixture.
static func _schema(visible: NetSchema.Visibility) -> NetSchema:
	var schema := NetSchema.of([^":position", ^":on", ^":count"], visible)
	schema.properties[0].display = NetProperty.Display.LINEAR
	schema.properties[2].display = NetProperty.Display.SNAP
	schema.properties[2].notify = true
	schema.server_only = [^"Brain"]
	for method: String in ["spawned", "despawning", "changed", "role", "event"]:
		schema.set("%s_method" % method, StringName("net_" + method))
	return schema


# As [method _schema], but on goes to the players other than the owner, and count to the owner alone.
static func _split_schema(visible: NetSchema.Visibility) -> NetSchema:
	var schema := _schema(visible)
	schema.properties[1].audience = NetProperty.Audience.OTHERS
	schema.properties[2].audience = NetProperty.Audience.OWNER
	return schema


# The place for every player, the scale for the owner alone and the count only when the object appears.
static func _unsent_schema() -> NetSchema:
	var schema := NetSchema.of([^":position", ^":scale", ^":count"], NetSchema.Visibility.ALL)
	schema.properties[1].audience = NetProperty.Audience.OWNER
	schema.properties[2].audience = NetProperty.Audience.SPAWN
	schema.server_only = [^"Brain"]
	return schema


static func _settings() -> NetSessionSettings:
	var settings := Checks._fast_settings()
	settings.lost_after = 1.0
	settings.client_lost_after = 1.0
	return settings


# The server starts with [param settings], or the checks' own if null.
func _begin(title: String, latency := 30.0, settings: NetSessionSettings = null) -> void:
	print("\n== stream: %s" % title)
	_orphans = {}
	for id: int in Node.get_orphan_node_ids():
		_orphans[id] = true
	_box = Node.new()
	_box.name = &"NetStreamChecks"
	_tree.root.add_child(_box)
	_network = LoopbackNetwork.new()
	_network.latency_msec = latency
	Fixture.journal.clear()
	Fixture.hook = Callable()
	_catalogs()
	_server = _session()
	if settings != null:
		_server.settings = settings
	var transports: Array[NetTransport] = [_network.create_transport(SERVER, PORT)]
	_expect(_server.start_server(transports) == OK, "the server starts")
	_world = _server.world


func _begin_with_client(title: String, latency := 30.0, settings: NetSessionSettings = null,
		client_settings: NetSessionSettings = null) -> void:
	_begin(title, latency, settings)
	_client = await _join(CLIENT, client_settings)
	_copies = _client.world
	_log = _watch(_copies)


func _end() -> void:
	for node: Node in _box.get_children():
		var session := node as NetSession
		if session != null and session.get_state() in [NetSession.State.SERVING, NetSession.State.CONNECTED]:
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
	await _ticks(2)
	var orphans := []
	for id: int in Node.get_orphan_node_ids():
		if not _orphans.has(id):
			orphans.append(instance_from_id(id))
	_expect(orphans.is_empty(), "no nodes are left outside the tree %s" % [orphans])


func _session() -> NetSession:
	var session := NetSession.new()
	session.settings = _settings()
	session.kinds = _kinds
	session.schemas = _schemas
	_box.add_child(session)
	return session


# A client that has joined, with [param settings] or the checks' own if null.
func _join(address := CLIENT, settings: NetSessionSettings = null) -> NetSession:
	var client := _session()
	if settings != null:
		client.settings = settings
	_play_levels(client.world)
	client.start_client(_network.create_transport(address), SERVER, PORT, "Wanderer")
	await _wait_until(func() -> bool: return client.get_state() == NetSession.State.CONNECTED, 120)
	_expect(client.get_state() == NetSession.State.CONNECTED, "the client at %s joins" % address)
	return client


# The checks play the client's game: an announced level is made and described, a complete one put into the tree, one
# let go freed.
func _play_levels(world: NetWorld) -> void:
	world.space_announced.connect(func(space: NetSpace) -> void:
		var root := _dial_level(space.key) if space.key == DIAL_LEVEL else Checks._scene_level(space.key)
		_client_levels.append(root)
		if world.describe_space(space, root) != OK:
			_expect(false, "the client describes the level %s" % space.key))
	world.space_synced.connect(func(space: NetSpace) -> void: _box.add_child(space.root))
	world.space_removed.connect(func(space: NetSpace) -> void:
		if is_instance_valid(space.root) and not space.root.is_queued_for_deletion():
			space.root.queue_free())


# What [param world] tells, as short strings in order.
static func _watch(world: NetWorld) -> Array[String]:
	var log := Checks._watch(world)
	world.object_event.connect(func(node: Node, event_name: StringName, args: Array) -> void:
		log.append("event:%s:%s:%s" % [node.name, event_name, args]))
	world.space_event.connect(func(space: NetSpace, event_name: StringName, args: Array, at: Variant) -> void:
		log.append("space_event:%d:%s:%s:%s" % [space.id, event_name, args, at]))
	world.space_announced.connect(func(space: NetSpace) -> void: log.append("announced:%d" % space.id))
	world.space_synced.connect(func(space: NetSpace) -> void: log.append("synced:%d" % space.id))
	return log


# A level of the server in the tree, and its active space; [param level_name] is its key too. [param from_scene]
# makes it from a scene file, as a game's levels are; without one it is built by code.
func _level(level_name: String, from_scene := true) -> NetSpace:
	var level := Checks._scene_level(level_name) if from_scene else Checks._level(level_name)
	var space := _world.add_space(level, level_name)
	_box.add_child(level)
	await _ticks(1)
	return space


# A hero of the client's player in [param space], under its control: the client follows that level.
func _spawn_hero(space: NetSpace, at := Vector3.ZERO) -> Node3D:
	var hero := _world.spawn(&"hero", space, Transform3D(Basis(), at), {}, _client.get_slot_id()) as Node3D
	_world.set_controlled(hero)
	return hero


# The copy of the server's [param node] in play on a client, or null.
func _copy(node: Node, world := _copies) -> Node3D:
	return world.find(_world.get_id(node)) as Node3D


# The server's slot of the client.
func _slot() -> PlayerSlot:
	return _server.find_slot(_client.get_slot_id())


# The notifications the object with [param instance_id] heard: [what, value] each.
static func _journal(instance_id: int) -> Array:
	var heard := []
	for entry: Array in Fixture.journal:
		if entry[0] == instance_id:
			heard.append([entry[1], entry[2]])
	return heard


# The lines of [param log] that begin with [param prefix].
static func _lines(log: Array[String], prefix: String) -> Array:
	return log.filter(func(line: String) -> bool: return line.begins_with(prefix))


# --- Values and the clock ---


func _check_codec() -> void:
	print("\n== stream: values")
	var values: Array = [true, -123456789012, 1.5, "Странник", &"name", Vector2(1.5, -2.0), Vector2i(3, -4),
			Vector3(1.0, 2.0, 3.0), Vector3i(-1, 0, 7), Vector4(1.0, 2.0, 3.0, 4.0), Color(0.1, 0.2, 0.3, 0.4),
			Quaternion(Vector3.UP, 0.5), Basis(Vector3.UP, 0.7).scaled(Vector3(1.0, 2.0, 3.0)),
			Transform3D(Basis(Vector3.RIGHT, 0.3), Vector3(4.0, 5.0, 6.0)), PackedByteArray([0, 1, 255])]
	var wrong := []
	for value: Variant in values:
		var type := typeof(value)
		var buffer := StreamPeerBuffer.new()
		NetCodec.write(buffer, type, value, 0.0)
		var reader := NetReader.of(buffer.data_array)
		var back: Variant = NetCodec.read(reader, type, 0.0)
		if not reader.is_done() or typeof(back) != type or back != NetCodec.quantize(type, value, 0.0) \
				or not NetCodec.equal(type, back, value):
			wrong.append("%s %s: %s" % [type_string(type), value, back])
	_expect(wrong.is_empty() and values.size() == NetCodec.TYPES.size(),
			"each type reads back as written and as quantize() gives it %s" % [wrong])
	var buffer := StreamPeerBuffer.new()
	NetCodec.write(buffer, TYPE_FLOAT, 1.23456, 0.01)
	var stepped: float = NetCodec.read(NetReader.of(buffer.data_array), TYPE_FLOAT, 0.01)
	_expect(is_equal_approx(stepped, 1.23) and stepped == NetCodec.quantize(TYPE_FLOAT, 1.23456, 0.01)
			and buffer.get_size() == 2,
			"a float with a precision of 0.01 goes as whole steps: 1.23456 as 1.23, 2 bytes")
	var wrapped: float = NetCodec.blend(NetProperty.Display.LINEAR, TYPE_FLOAT, 350.0, 10.0, 0.5, 360.0)
	var straight: float = NetCodec.blend(NetProperty.Display.LINEAR, TYPE_FLOAT, 350.0, 10.0, 0.5, 0.0)
	var angle: float = NetCodec.blend(NetProperty.Display.ANGLE, TYPE_FLOAT, PI - 0.1, -PI + 0.1, 0.5, 0.0)
	_expect(is_zero_approx(fposmod(wrapped + 180.0, 360.0) - 180.0) and is_equal_approx(straight, 180.0)
			and is_equal_approx(absf(angle), PI), "a value with a period and an angle blend the short way round")
	var turned := Basis(Vector3.UP, PI / 2.0).scaled(Vector3(3.0, 3.0, 3.0))
	var half: Basis = NetCodec.blend(NetProperty.Display.BASIS, TYPE_BASIS, Basis.IDENTITY, turned, 0.5, 0.0)
	_expect(half.get_scale().is_equal_approx(Vector3(2.0, 2.0, 2.0))
			and half.get_rotation_quaternion().is_equal_approx(Quaternion(Vector3.UP, PI / 4.0)),
			"a basis blends its turn and its scale apart")
	var node := Checks._thing("Probe")
	var problems := PackedStringArray()
	var layout := NetLayout.of(_schema(NetSchema.Visibility.SPACE), node, problems)
	var state := StreamPeerBuffer.new()
	layout.write(state, layout.read(node), false, true)
	var cut := NetReader.of(state.data_array.slice(0, state.get_size() - 1))
	layout.read_state(cut, false, true)
	var longer := NetReader.of(state.data_array + PackedByteArray([0]))
	layout.read_state(longer, false, true)
	var text := NetReader.of(PackedByteArray([2, 0xC3, 0x28]))
	text.text(16)
	var tagged := NetReader.of(PackedByteArray([TYPE_OBJECT]))
	NetCodec.read_tagged(tagged)
	_expect(cut.failed and not longer.failed and longer.remaining() == 1 and text.failed and tagged.failed,
			"a state cut short fails, one with a byte too many does not end where it should; broken UTF-8 and a type"
			+ " that cannot be sent fail")
	var odd := NetSchema.of([^":visibility_parent", ^":on"])
	odd.properties[1].display = NetProperty.Display.LINEAR
	problems.clear()
	_expect(NetLayout.of(odd, node, problems) == null and problems.size() == 2,
			"a value that cannot be sent and a bool shown LINEAR give no layout %s" % [problems])
	node.free()
	var base := _schema(NetSchema.Visibility.ALL)
	var shown := _schema(NetSchema.Visibility.ALL)
	shown.properties[0].display = NetProperty.Display.SNAP
	var finer := _schema(NetSchema.Visibility.ALL)
	finer.properties[0].precision = 0.01
	_expect(base.describe() == _schema(NetSchema.Visibility.ALL).describe() and base.describe() != shown.describe()
			and base.describe() != finer.describe(),
			"another display or precision changes what the hello's hash covers")
	var global_value := NetProperty.of(^":global_position")
	var held := NetProperty.of(^":on")
	held.period = 1.0
	var spawn_only := NetProperty.of(^":count", NetProperty.Display.SNAP, NetProperty.Audience.SPAWN)
	spawn_only.notify = true
	_expect([global_value, held, spawn_only].all(func(property: NetProperty) -> bool:
			return property.get_problems().size() == 1),
			"the root's global values, a period without LINEAR and notify on a value sent only at the spawn are"
			+ " problems")
	# A value a player is not sent is null in its states: no difference, and nothing to compare.
	var hider := Checks._thing("Hider")
	var unsent := NetLayout.of(_unsent_schema(), hider, problems)
	var states: Array[Array] = []
	for appearing: bool in [true, false, false]:
		if states.size() == 2:
			hider.position.x += 1.0
		var written := StreamPeerBuffer.new()
		unsent.write(written, unsent.read(hider), false, appearing)
		states.append(unsent.read_state(NetReader.of(written.data_array), false, appearing))
	hider.free()
	_expect(NetCodec.equal(TYPE_VECTOR3, null, null) and NetCodec.equal(TYPE_FLOAT, null, null)
			and not NetCodec.equal(TYPE_FLOAT, null, 0.0) and unsent.same(states[0], states[1], false)
			and unsent.same(states[1], states[1].duplicate(), false) and not unsent.same(states[1], states[2], false),
			"values a player is not sent, the owner's and the spawn's, are no difference; a moved place is")


func _check_limits() -> void:
	await _begin_with_client("the size of a state, the spawn's parameters counted")
	_tree.call(&"expect_error", "the state takes 1002 bytes, more than 1000")
	var refused := _world.spawn(&"blob", _world.global_space) == null
	_tree.call(&"expect_error", "more than 1000: send fewer")
	refused = refused and _world.spawn(&"note", _world.global_space, Transform3D.IDENTITY,
			{^":editor_description": "a".repeat(1100)}) == null
	_expect(refused and _tree.call(&"take_expected_errors").is_empty(),
			"an object whose state would take more than 1000 bytes is not spawned, its parameters counted")
	var small := _world.spawn(&"blob", _world.global_space, Transform3D.IDENTITY, {^":editor_description": "small"})
	await _wait_until(func() -> bool: return small != null and _copy(small) != null, 60)
	_expect(small != null and _copy(small) != null and _copy(small).editor_description == "small",
			"a kind too large as its scene has it is spawned when its parameters make it small, and reaches the client")
	await _end()


func _check_clock() -> void:
	print("\n== stream: the clock")
	var server := NetClock.new()
	for now in range(100, 140):
		server.note(now, now + 1000, now - 6, 0)
	server.note(140, 1140, 120, 0)
	server.note(141, 1141, 131, 4)
	_expect(server.get_rtt() == 6 and server.get_resend_ticks() == 8,
			"the round trip is the smallest recent sample, without the time the packet waited; a late one does not"
			+ " count")
	var client := NetClock.new()
	for now in range(10, 100):
		# The server is 500 ticks ahead, and its packets take 3 ticks.
		client.note(now, now + 497, now - 6, 0)
		client.note_server_tick(now, now + 497)
	var settled := client.get_server_tick(100)
	client.note(100, 657, 94, 0)
	client.note_server_tick(100, 657)
	var jumped := client.get_server_tick(100)
	client.note(101, 660, 95, 0)
	client.note_server_tick(101, 660)
	var smoothed := client.get_server_tick(101)
	_expect(absf(settled - 600.0) < 0.01 and absf(jumped - 660.0) < 0.01 and smoothed > 661.0 and smoothed < 664.0,
			"the server's tick is estimated; a jump of a second is taken at once, a smaller one smoothed")
	var stream := NetStream.new()
	var first := stream.receive(10, false)
	var late := stream.receive(8, false)
	var doubled := stream.receive(10, false)
	_expect(first and not late and not doubled and stream.received_seq == 10 and stream.received_mask == 0,
			"a client neither uses nor acknowledges a late or a doubled packet")


func _check_round_trip() -> void:
	_begin("the round trip and the display tick", 50.0)
	var client := _session()
	client.start_client(_network.create_transport(CLIENT), SERVER, PORT, "Wanderer")
	var before := client.get_display_tick()
	await _wait_until(func() -> bool: return client.get_state() == NetSession.State.CONNECTED, 120)
	await _ticks(60)
	var expected := 2 * ceili(0.05 * Engine.physics_ticks_per_second)
	var rtt := client.get_round_trip()
	var server_rtt := _server.get_round_trip(client.get_slot_id())
	var behind := _server.get_tick() - client.get_display_tick()
	print("round trip %d ticks, on the server %d; the display is %.2f ticks behind" % [rtt, server_rtt, behind])
	_expect(before == -1.0 and absi(rtt - expected) <= 1 and absi(server_rtt - expected) <= 1,
			"both sides measure the round trip within a tick of the network's")
	_expect(absf(behind - 0.1 * Engine.physics_ticks_per_second) <= 1.5,
			"the copies show the server's state 0.1 s behind its tick")
	await _end()


func _check_local_display() -> void:
	_begin("a client over a transport in memory shows its copies one tick behind the server, one over a network as"
			+ " its settings say", 0.0)
	var local := _session()
	var own := _network.create_transport("127.0.0.1")
	own.local = true
	_play_levels(local.world)
	local.start_client(own, SERVER, PORT, "Host")
	var guest := await _join(CLIENT)
	await _wait_until(func() -> bool: return local.get_state() == NetSession.State.CONNECTED, 120)
	var mover := _world.spawn(&"mover", _world.global_space)
	var id := _world.get_id(mover)
	await _wait_until(func() -> bool: return local.world.find(id) != null and guest.world.find(id) != null, 60)
	await _ticks(30)
	# It moves 0.1 a tick; how many ticks of its way each copy is behind, sampled as each tick begins.
	var lags := [PackedFloat32Array(), PackedFloat32Array()]
	for index in 40:
		mover.position.x = _server.get_tick() * 0.1
		await _ticks(1)
		for side in 2:
			var copy := ([local, guest][side] as NetSession).world.find(id) as Node3D
			lags[side].append(_server.get_tick() - copy.position.x / 0.1)
	var steady := func(values: PackedFloat32Array, around: float) -> bool:
		return Array(values.slice(10)).all(func(lag: float) -> bool: return absf(lag - around) <= 0.05)
	var delay := 0.1 * Engine.physics_ticks_per_second
	print("behind in ticks: in memory %s, over a network %s" % [lags[0].slice(10, 14), lags[1].slice(10, 14)])
	_expect(absf(_server.get_tick() - local.get_display_tick() - 1.0) <= 0.05 and steady.call(lags[0], 2.0),
			"in memory: the display tick is one behind, and the copy moves a tick behind its object, every tick")
	_expect(absf(_server.get_tick() - guest.get_display_tick() - delay) <= 0.5 and steady.call(lags[1], delay + 1.0),
			"over a network: interpolation_delay behind")
	await _end()


# --- What the server sends ---


func _check_updates() -> void:
	await _begin_with_client("a change goes until it is acknowledged, then costs nothing")
	var mover := _world.spawn(&"mover", _world.global_space, Transform3D(Basis(), Vector3(1.0, 0.0, 0.0)),
			{^":count": 5})
	await _wait_until(func() -> bool: return _copy(mover) != null, 60)
	var view := _slot().view
	var seen: NetSlotView.Seen = view.seen.get(_world.get_id(mover))
	_expect(_copy(mover) != null and _copy(mover).get(&"count") == 5 and seen != null and seen.known
			and seen.acked_version == 0, "the copy comes with the server's state; its spawn is acknowledged")
	_network.outage(SERVER, 300.0, LoopbackNetwork.Direction.IN)
	mover.set(&"count", 6)
	var sends := {}
	for tick in 15:
		await _ticks(1)
		sends[seen.update_sent] = true
	_expect(sends.size() >= 14, "while it is not acknowledged the change goes in every packet")
	await _wait_until(func() -> bool: return seen.acked_version == 1, 60)
	var sent := seen.update_sent
	await _ticks(30)
	_expect(seen.acked_version == 1 and seen.update_sent == sent and _copy(mover).get(&"count") == 6,
			"once it is acknowledged it costs nothing")
	await _end()


func _check_repeats() -> void:
	await _begin_with_client("what must arrive goes again, at most once a round trip", 50.0)
	var mover := _world.spawn(&"mover", _world.global_space)
	await _wait_until(func() -> bool: return _copy(mover) != null, 60)
	var copy := _copy(mover)
	var id := _world.get_id(mover)
	var view := _slot().view
	var resend := _slot().clock.get_resend_ticks()
	_network.outage(CLIENT, 700.0, LoopbackNetwork.Direction.IN)
	_world.despawn(mover)
	var sends: Array[int] = []
	for tick in 42:
		await _ticks(1)
		var despawn: NetSlotView.Despawn = view.despawns.get(id)
		if despawn != null and (sends.is_empty() or sends.back() != despawn.sent):
			sends.append(despawn.sent)
	var gaps := []
	for index in range(1, sends.size()):
		gaps.append(sends[index] - sends[index - 1])
	print("the despawn went at %s; at least %d ticks apart" % [sends, resend])
	_expect(sends.size() >= 4 and gaps.all(func(gap: int) -> bool: return gap >= resend),
			"a lost despawn goes again, not more often than once a round trip")
	await _wait_until(func() -> bool: return not view.despawns.has(id), 120)
	_expect(not is_instance_valid(copy) and _log.has("despawning:Mover:despawned"),
			"after the outage it arrives and is acknowledged")
	await _end()


func _check_short_lives() -> void:
	await _begin_with_client("objects that live shorter than a round trip")
	var view := _slot().view
	var heard := []
	_copies.space_event.connect(func(space: NetSpace, event_name: StringName, args: Array, at: Variant) -> void:
		heard.append([space.id, event_name, args, at]))
	var ghost := _world.spawn(&"mover", _world.global_space, Transform3D(Basis(), Vector3(7.0, 0.0, 0.0)))
	var ghost_id := _world.get_id(ghost)
	_world.emit_event(ghost, &"flash", [3])
	_world.despawn(ghost)
	await _ticks(40)
	_expect(not view.despawns.has(ghost_id) and not view.generations.has(ghost_id)
			and _lines(_log, "spawned:").is_empty(), "an object spawned and despawned in one tick sends nothing")
	_expect(heard == [[NetSpace.GLOBAL, &"flash", [3], Vector3(7.0, 0.0, 0.0)]],
			"its event comes as one of its space, at its place %s" % [heard])
	_network.outage(CLIENT, 200.0, LoopbackNetwork.Direction.IN)
	var brief := _world.spawn(&"mover", _world.global_space)
	var brief_id := _world.get_id(brief)
	await _ticks(2)
	var spawn_went: bool = view.seen.has(brief_id) and view.seen[brief_id].spawn_sent >= 0
	_world.despawn(brief)
	await _ticks(1)
	var despawn_goes := view.despawns.has(brief_id)
	await _wait_until(func() -> bool: return not view.despawns.has(brief_id), 120)
	await _ticks(20)
	_expect(spawn_went and despawn_goes and _copies.find(brief_id) == null and _lines(_log, "spawned:").is_empty(),
			"one whose spawn went and was lost sends only its despawn; the client never shows it")
	await _end()


# --- Priority and budgets ---


func _check_slot_budget() -> void:
	var settings := _settings()
	settings.slot_budget = 16000
	await _begin_with_client("a player's budget: its bytes, the order of the states, the head", 30.0, settings)
	var tight := NetSessionSettings.new()
	tight.slot_budget = 2000
	tight.server_budget = 4000
	_expect(tight.get_problems().size() == 2 and NetSessionSettings.new().get_problems().is_empty(),
			"budgets below %d B/s are problems; the defaults are none" % NetSessionSettings.MIN_BUDGET)
	var movers := _spawn_row(&"mover", 36)
	var runners := _spawn_row(&"runner", 4, 40.0)
	var own := _world.spawn(&"mover", _world.global_space, Transform3D(Basis(), Vector3(0.0, 0.0, 5.0)), {},
			_client.get_slot_id()) as Node3D
	_world.set_controlled(own)
	var nodes: Array[Node3D] = [own]
	nodes.append_array(movers)
	nodes.append_array(runners)
	var view := _slot().view
	# The time measured starts once the server has heard that the client has every object: no state goes before.
	await _wait_until(func() -> bool: return nodes.all(func(node: Node3D) -> bool:
		var seen: NetSlotView.Seen = view.seen.get(_world.get_id(node))
		return _copy(node) != null and seen != null and seen.known), 300)
	var bytes_before: int = _server._sent_bytes.get(_client.get_slot_id(), 0)
	var from := _server.get_tick()
	var sends := _move_and_note(nodes, view)
	await _ticks(10 * Engine.physics_ticks_per_second)
	var to := _server.get_tick()
	var bytes: int = _server._sent_bytes.get(_client.get_slot_id(), 0) - bytes_before
	# The probe notes a send a tick after it.
	await _ticks(2)
	var mover_sends := 0
	var widest := 0
	for mover in movers:
		mover_sends += _sends_between(sends[mover], from, to).size()
		widest = maxi(widest, _widest_gap(sends[mover], from, to))
	var runner_sends := 0
	for runner in runners:
		runner_sends += _sends_between(sends[runner], from, to).size()
	var fair := float(to - from) * movers.size() / maxi(mover_sends, 1)
	var ratio := float(runner_sends) / runners.size() / (float(mover_sends) / movers.size())
	print("%d bytes in 10 s; a mover's state every %.1f ticks on average, at most %d apart; a runner's %.1f times as"
			% [bytes, fair, widest, ratio] + " often; the own object's at most %d apart"
			% _widest_gap(sends[own], from, to))
	_expect(bytes <= 16000 * 10 + NetHost.MAX_PAYLOAD + 100 and bytes >= 16000 * 9,
			"the player's stream takes its budget and no more")
	_expect(widest <= 2.0 * fair + 2.0, "every waiting state goes in time, none much later than the others")
	_expect(_widest_gap(sends[own], from, to) <= 1,
			"the state of the player's controlled object goes first, every tick")
	_expect(ratio >= 2.0, "a schema's priority makes its states go more often")
	var last := _server.get_tick()
	var heard := _client._stream.received_seq
	_slot().budget_left = -1000000.0
	await _ticks(60)
	_expect(_client.get_state() == NetSession.State.CONNECTED and _client._stream.received_seq - heard >= 50
			and view.seen.values().all(func(seen: NetSlotView.Seen) -> bool: return seen.update_sent <= last),
			"with the bucket empty the packets carry their heads only, and the connection holds")
	_slot().budget_left = 0.0
	await _ticks(10)
	_expect(view.seen[_world.get_id(own)].update_sent > last, "states go again as the bucket fills")
	await _end()


func _check_spawn_burst() -> void:
	await _begin_with_client("a burst of spawns does not stop the states of moving objects")
	var movers := _spawn_row(&"mover", 20)
	await _wait_until(func() -> bool: return movers.all(func(node: Node3D) -> bool: return _copy(node) != null), 120)
	var from := _server.get_tick()
	var sends := _move_and_note(movers, _slot().view)
	await _ticks(10)
	var burst := _spawn_row(&"mover", 200, 30.0)
	await _wait_until(func() -> bool: return burst.all(func(node: Node3D) -> bool: return _copy(node) != null), 300)
	var to := _server.get_tick()
	await _ticks(2)
	var widest := 0
	for mover in movers:
		widest = maxi(widest, _widest_gap(sends[mover], from, to))
	print("200 spawns arrived in %d ticks; the moving states went at most %d ticks apart" % [to - from - 10, widest])
	_expect(burst.all(func(node: Node3D) -> bool: return _copy(node) != null) and widest <= 2,
			"the spawns take at most half of the room while states wait; all of them arrive")
	await _end()


func _check_server_budget() -> void:
	var settings := _settings()
	settings.slot_budget = 0
	settings.server_budget = 24000
	await _begin_with_client("the server's budget is shared by its players in turns", 30.0, settings)
	var second := await _join("10.0.0.3")
	var movers := _spawn_row(&"mover", 40)
	await _wait_until(func() -> bool: return movers.all(func(node: Node3D) -> bool:
		return _copy(node) != null and _copy(node, second.world) != null), 300)
	var ids := [_client.get_slot_id(), second.get_slot_id()]
	var before: Array = ids.map(func(id: int) -> int: return _server._sent_bytes.get(id, 0))
	_move_and_note(movers, _slot().view)
	await _ticks(10 * Engine.physics_ticks_per_second)
	var bytes := [_server._sent_bytes.get(ids[0], 0) - before[0], _server._sent_bytes.get(ids[1], 0) - before[1]]
	print("in 10 s the players got %s bytes" % [bytes])
	_expect(bytes[0] + bytes[1] <= 24000 * 10 + NetHost.MAX_PAYLOAD + 200 and bytes[0] + bytes[1] >= 24000 * 9,
			"the streams of all players take the server's budget and no more")
	_expect(mini(bytes[0], bytes[1]) >= 0.8 * maxi(bytes[0], bytes[1]), "the players share it evenly")
	await _end()


func _check_large_state() -> void:
	await _begin_with_client("a state grown too large is left out; the others go")
	var note := _world.spawn(&"note", _world.global_space)
	var mover := _world.spawn(&"mover", _world.global_space)
	await _wait_until(func() -> bool: return _copy(note) != null and _copy(mover) != null, 60)
	_tree.call(&"expect_error", "more than 1000: send fewer")
	note.editor_description = "a".repeat(1100)
	await _ticks(2)
	mover.set(&"count", 9)
	await _wait_until(func() -> bool: return _copy(mover).get(&"count") == 9, 60)
	_expect(_copy(mover).get(&"count") == 9 and _tree.call(&"take_expected_errors").is_empty(),
			"the too large state is reported once and waits; the states of other objects still go")
	await _end()


func _check_refresh() -> void:
	var settings := _settings()
	settings.slot_budget = 16000
	await _begin_with_client("an unchanged object goes again after 5 to 10 s, only when nothing else waits", 30.0,
			settings)
	var still := _world.spawn(&"mover", _world.global_space, Transform3D(Basis(), Vector3(0.0, 0.0, -5.0)),
			{^":count": 4}) as Node3D
	var nodes: Array[Node3D] = [still]
	var movers := _spawn_row(&"mover", 40)
	nodes.append_array(movers)
	await _wait_until(func() -> bool: return nodes.all(func(node: Node3D) -> bool: return _copy(node) != null), 300)
	var seen: NetSlotView.Seen = _slot().view.seen[_world.get_id(still)]
	var sent := seen.update_sent
	_move_and_note(movers, _slot().view)
	await _ticks(12 * Engine.physics_ticks_per_second)
	_expect(seen.update_sent == sent, "while the moving objects fill the budget, the unchanged one costs nothing")
	for node in _box.get_children():
		if node is Probe:
			node.free()
	var quiet := _server.get_tick()
	await _wait_until(func() -> bool: return seen.update_sent > quiet, 60)
	var first := seen.update_sent
	await _wait_until(func() -> bool: return seen.update_sent > first, 11 * Engine.physics_ticks_per_second)
	var period := float(seen.update_sent - first) / Engine.physics_ticks_per_second
	print("sent again %d ticks after the moving objects stopped, then after %.2f s" % [first - quiet, period])
	_expect(first > quiet and period >= 5.0 and period <= 10.0 and seen.acked_version == 0
			and _copy(still).get(&"count") == 4, "once nothing else waits it goes again, then every 5 to 10 s")
	await _end()


func _check_refresh_differs() -> void:
	await _begin_with_client("a state sent again that differs from the copy's is taken, with a warning")
	var mover := _world.spawn(&"mover", _world.global_space, Transform3D.IDENTITY, {^":count": 5})
	await _wait_until(func() -> bool: return _copy(mover) != null and _copy(mover).get(&"count") == 5, 60)
	# A probe: the copy's state loses the server's count, as if the stream had lost a change.
	var record: NetWorld.Record = _copies._records[_world.get_id(mover)]
	record.copy.states[-1].values[2] = 8
	await _wait_until(func() -> bool: return _copy(mover).get(&"count") == 8, 30)
	var wrong: bool = _copy(mover).get(&"count") == 8
	_tree.call(&"expect_error", "differs from the copy's state of the same version")
	await _wait_until(func() -> bool: return _copy(mover).get(&"count") == 5, 11 * Engine.physics_ticks_per_second)
	_expect(wrong and _copy(mover).get(&"count") == 5 and _tree.call(&"take_expected_errors").is_empty(),
			"the server's state comes again within 10 s; the copy takes it, with a warning")
	_expect(_client.get_debug_facts().resent_differ == 1 and Array(_client.get_debug_log()).any(
			func(line: String) -> bool: return line.contains("sent again differs")),
			"the debug facts and the log count it")
	await _end()


func _check_refresh_unsent() -> void:
	await _begin_with_client("a state sent again is compared in what the player is sent: no warning for the owner's"
			+ " values or the spawn's")
	var hider := _world.spawn(&"hider", _world.global_space, Transform3D(Basis(), Vector3(0.0, 0.0, 2.0)),
			{^":count": 5, ^":scale": Vector3(2.0, 2.0, 2.0)}) as Node3D
	await _wait_until(func() -> bool: return _copy(hider) != null, 60)
	var seen: NetSlotView.Seen = _slot().view.seen[_world.get_id(hider)]
	var first := seen.update_sent
	await _wait_until(func() -> bool: return seen.update_sent > first, 11 * Engine.physics_ticks_per_second)
	await _ticks(10)
	var copy := _copy(hider)
	_expect(seen.update_sent > first and copy.get(&"count") == 5 and copy.scale.is_equal_approx(Vector3.ONE)
			and copy.position.is_equal_approx(Vector3(0.0, 0.0, 2.0)),
			"the unchanged state comes again and is the same; the copy keeps the spawn's count, not the owner's scale")
	await _end()


# --- States kept by a codec ---


func _check_codec_states() -> void:
	await _begin_with_client("a codec's state: the part of each player, blended between sparse states, next to a"
			+ " property, marked dirty, compared when sent again")
	var dial := _world.spawn(&"dial", _world.global_space) as Node3D
	await _wait_until(func() -> bool: return _copy(dial) != null and _copy(dial).is_inside_tree(), 60)
	dial.set(&"on", true)
	dial.set(&"count", 7)
	dial.editor_description = "turned"
	await _ticks(30)
	var copy := _copy(dial)
	_expect(copy.get(&"on") == true and copy.get(&"count") == 0 and copy.editor_description == "turned",
			"a player who does not own the object gets the codec's part for the others and the property next to it")
	# The codec is read every third tick: the copy is blended between its states, not moved in steps.
	var steps: Array[float] = []
	var last := [copy.position.x]
	var probe := Probe.new()
	probe.sample = func() -> void:
		dial.position.x += 0.05
		steps.append(copy.position.x - last[0])
		last[0] = copy.position.x
	_box.add_child(probe)
	await _ticks(60)
	probe.free()
	var moving := steps.slice(20, 50)
	_expect(moving.min() > 0.04 and moving.max() < 0.06, "the copy moves about 0.05 in every tick, from %.3f to %.3f"
			% [moving.min(), moving.max()])
	_world.set_owner_slot(dial, _client.get_slot_id())
	await _ticks(30)
	_expect(copy.get(&"count") == 7 and copy.get(&"on") == true,
			"the new owner gets the owner's part; what it does not get stays as shown")
	# A probe: the copy's state loses the server's count, as if the stream had lost a change.
	var record: NetWorld.Record = _copies._records[_world.get_id(dial)]
	var state: Array = record.copy.states[-1].values[-1].duplicate()
	state[2] = 8
	record.copy.states[-1].values[-1] = state
	# The copy rests: shown again, it takes the probe's state.
	_copies._client_stream._showing[record.id] = true
	await _wait_until(func() -> bool: return copy.get(&"count") == 8, 30)
	var wrong: bool = copy.get(&"count") == 8
	_tree.call(&"expect_error", "differs from the copy's state of the same version")
	await _wait_until(func() -> bool: return copy.get(&"count") == 7, 11 * Engine.physics_ticks_per_second)
	_expect(wrong and copy.get(&"count") == 7 and _tree.call(&"take_expected_errors").is_empty(),
			"a codec's state sent again that differs from the copy's is taken, with a warning")
	var quiet := _world.spawn(&"quiet_dial", _world.global_space, Transform3D.IDENTITY, {}, _client.get_slot_id())
	await _wait_until(func() -> bool: return _copy(quiet) != null, 60)
	quiet.set(&"count", 5)
	await _ticks(30)
	_expect(_copy(quiet).get(&"count") == 0, "a codec's state never read by itself does not go")
	_world.mark_dirty(quiet)
	await _wait_until(func() -> bool: return _copy(quiet).get(&"count") == 5, 60)
	_expect(_copy(quiet).get(&"count") == 5, "it goes once the object is marked dirty")
	await _end()


func _check_codec_riding() -> void:
	await _begin_with_client("a codec's state on a moving carrier keeps to it without lag; a teleport jumps")
	var east := await _level("East")
	_spawn_hero(east)
	var rider := _world.spawn(&"rider", east, Transform3D(Basis(), Vector3(10.0, 0.0, 0.0) + ABOVE)) as Node3D
	var cart := _world.spawn(&"hero", east, Transform3D(Basis(), Vector3(10.0, 0.0, 0.0))) as Node3D
	await _wait_until(func() -> bool: return _copy(rider) != null and _copy(cart) != null, 180)
	_expect(_world.set_carrier(rider, cart) == OK, "an object kept by a codec is put on another one")
	await _wait_until(func() -> bool: return _copies.get_carrier(_copy(rider)) == _copy(cart), 180)
	await _ticks(10)
	var start := _copy(cart).position.x
	var drift: Array[float] = []
	var probe := Probe.new()
	probe.sample = func() -> void:
		cart.position.x += 0.05
		rider.position.x += 0.05
		drift.append((_copy(rider).position - _copy(cart).position - ABOVE).length())
	_box.add_child(probe)
	await _ticks(90)
	probe.free()
	_expect(_copy(cart).position.x > start + 3.0 and drift.max() < 0.001,
			"the copy keeps to its carrier's copy in every tick %s" % [drift.max()])
	var snaps: int = TestCodec.snaps.get(_copy(rider).get_instance_id(), 0)
	_world.set_carrier(rider, null)
	await _ticks(2)
	_world.mark_teleported(rider)
	rider.position = Vector3(-20.0, 0.0, 0.0)
	await _wait_until(func() -> bool: return _copy(rider).position.is_equal_approx(rider.position), 60)
	_expect(TestCodec.snaps.get(_copy(rider).get_instance_id(), 0) > snaps,
			"a teleport shows the codec's state with a snap")
	await _end()


func _check_codec_level() -> void:
	await _begin_with_client("a level object kept by a codec: version 0 from the level's file, what the game changed"
			+ " before adding the level goes as version 1")
	var level := _dial_level(DIAL_LEVEL)
	var turned := level.get_node(^"Turned") as Node3D
	var still := level.get_node(^"Still") as Node3D
	turned.position.x = 4.0
	turned.set(&"on", false)
	turned.set(&"count", 6)
	var space := _world.add_space(level, DIAL_LEVEL)
	_box.add_child(level)
	await _ticks(1)
	_spawn_hero(space)
	await _wait_until(func() -> bool:
		return _copy(turned) != null and is_equal_approx(_copy(turned).position.x, 4.0), 180)
	var authored: Array = _world.get_authored_state(turned)[-1]
	_expect(authored[0].origin.is_equal_approx(Vector3(2.0, 0.0, 0.0)) and authored[1] == true and authored[2] == 3,
			"the authored state holds the codec's state from the level's file %s" % [authored])
	var copy := _copy(turned)
	_expect(copy != null and is_equal_approx(copy.position.x, 4.0) and copy.get(&"on") == false
			and copy.get(&"count") == 3, "the copy gets the game's change for the others; the owner's part stays as in"
			+ " the file")
	await _ticks(30)
	var record: NetWorld.Record = _world._records[_world.get_id(still)]
	_expect(record.version == 0 and _copy(still).position.is_equal_approx(still.position),
			"an unchanged level object stays at version 0: its codec reads one state from the file and the tree")
	_world.set_owner_slot(turned, _client.get_slot_id())
	await _wait_until(func() -> bool: return copy.get(&"count") == 6, 60)
	_expect(copy.get(&"count") == 6, "the new owner gets the owner's part")
	await _end()


# [param count] objects of [param kind] in the global space, in a row from [param from] along x.
func _spawn_row(kind: StringName, count: int, from := 0.0) -> Array[Node3D]:
	var nodes: Array[Node3D] = []
	for index in count:
		nodes.append(_world.spawn(kind, _world.global_space, Transform3D(Basis(), Vector3(from + index, 0.0, 0.0)))
				as Node3D)
	return nodes


# Moves [param nodes] a little every tick from now on, and notes, by node, the ticks their states went to the client
# of [param view].
func _move_and_note(nodes: Array[Node3D], view: NetSlotView) -> Dictionary:
	var sends := {}
	for node in nodes:
		sends[node] = []
	var probe := Probe.new()
	probe.sample = func() -> void:
		for node: Node3D in nodes:
			node.position.x += 0.01
			var seen: NetSlotView.Seen = view.seen.get(_world.get_id(node))
			var went: Array = sends[node]
			if seen != null and seen.update_sent >= 0 and (went.is_empty() or went.back() != seen.update_sent):
				went.append(seen.update_sent)
	_box.add_child(probe)
	return sends


# The ticks of [param went] after [param from] and up to [param to].
static func _sends_between(went: Array, from: int, to: int) -> Array:
	return went.filter(func(tick: int) -> bool: return tick > from and tick <= to)


# The longest time, in ticks, from [param from] to [param to] without one of [param went].
static func _widest_gap(went: Array, from: int, to: int) -> int:
	var widest := 0
	var previous := from
	for tick: int in _sends_between(went, from, to):
		widest = maxi(widest, tick - previous)
		previous = tick
	return maxi(widest, to - previous)


# --- The client's copies ---


func _check_copies() -> void:
	await _begin_with_client("copies: made with the server's state, their roles and notifications")
	var trap := Area3D.new()
	var shape := CollisionShape3D.new()
	shape.shape = SphereShape3D.new()
	trap.add_child(shape)
	var entered := []
	trap.area_entered.connect(func(area: Area3D) -> void: entered.append(area))
	_copies.global_space.root.add_child(trap)
	await _ticks(2)
	var sensor := _world.spawn(&"sensor", _world.global_space, Transform3D(Basis(), Vector3(20.0, 0.0, 0.0)),
			{^":on": true})
	var item := _world.spawn(&"item", _world.global_space, Transform3D(Basis(), Vector3(0.0, 0.0, 30.0)), {},
			_client.get_slot_id())
	_world.set_controlled(item)
	await _wait_until(func() -> bool: return _copy(sensor) != null and _copy(item) != null, 60)
	await _ticks(5)
	var copy := _copy(sensor)
	var item_copy := _copy(item)
	_expect(copy != null and copy.get(&"on_at_ready") and copy.get(&"position_at_ready") == Vector3(20.0, 0.0, 0.0)
			and copy.get_node_or_null(^"Brain") == null and entered.is_empty(),
			"a copy is ready with the server's state and in its place, without the server's parts; no area at the"
			+ " origin noticed it")
	var controlled := _copies.get_controlled(_client.get_slot_id())
	_expect(_journal(item_copy.get_instance_id()) == [[&"spawned", NetWorld.Role.CONTROLLED]]
			and _journal(copy.get_instance_id()) == [[&"spawned", NetWorld.Role.OBSERVER]]
			and _copies.get_role(item_copy) == NetWorld.Role.CONTROLLED and controlled.size() == 1
			and controlled[0] == item_copy and _world.get_role(sensor) == NetWorld.Role.AUTHORITY,
			"the player's controlled object is CONTROLLED on its client, others OBSERVER")
	_expect(item_copy.get_node_or_null(^"Brain") == null and item.get_node_or_null(^"Brain") != null,
			"the server's parts run on the server only, not in the game of the player who controls the object")
	_world.set_controlled(item, false)
	await _wait_until(func() -> bool: return _copies.get_role(item_copy) == NetWorld.Role.OBSERVER, 60)
	await _ticks(2)
	_expect(_journal(item_copy.get_instance_id()).back() == [&"role", NetWorld.Role.OBSERVER],
			"a copy hears that its role changed")
	sensor.set(&"count", 4)
	sensor.set(&"on", false)
	await _wait_until(func() -> bool: return copy.get(&"count") == 4 and not copy.get(&"on"), 60)
	await _ticks(2)
	_expect(_journal(copy.get_instance_id()).slice(1) == [[&"changed", ^":count"]],
			"a change of a property marked notify is heard, of another not")
	await _end()


func _check_tombstones() -> void:
	await _begin_with_client("a despawned copy does not come back", 40.0)
	var mover := _world.spawn(&"mover", _world.global_space)
	await _wait_until(func() -> bool: return _copy(mover) != null, 60)
	var id := _world.get_id(mover)
	var old := _spawn_entry(mover, 1)
	_world.despawn(mover)
	await _wait_until(func() -> bool: return _copies.find(id) == null, 60)
	_copies._client_stream._spawns_in.append(old)
	await _ticks(20)
	_expect(_copies.find(id) == null and _copies.find_pending(id) == null,
			"a spawn of the same life that comes after its despawn brings nothing back")
	_network.jitter_msec = 120.0
	_network.duplicate = 1.0
	var ids: Array[int] = []
	for index in 6:
		var brief := _world.spawn(&"mover", _world.global_space)
		ids.append(_world.get_id(brief))
		await _ticks(index * 2)
		_world.despawn(brief)
		await _ticks(3)
	await _ticks(90)
	var lives := {}
	for entry: Array in Fixture.journal:
		if entry[1] == &"spawned" and entry[2] == NetWorld.Role.OBSERVER:
			lives[entry[0]] = true
	var wrong := lives.keys().filter(func(instance_id: int) -> bool:
		return _journal(instance_id).map(func(heard: Array) -> StringName: return heard[0]) \
				!= [&"spawned", &"despawning"])
	_expect(wrong.is_empty() and ids.all(func(object_id: int) -> bool:
			return _copies.find(object_id) == null and _copies.find_pending(object_id) == null),
			"with late and doubled packets each copy lives once and none is left %s" % [wrong])
	await _end()


# A spawn entry of the server's [param node] as its stream would send it, for the life [param generation].
func _spawn_entry(node: Node, generation: int) -> NetClientStream.SpawnIn:
	var record: NetWorld.Record = _world._records[_world.get_id(node)]
	var spawn := NetClientStream.SpawnIn.new()
	spawn.id = record.id
	spawn.generation = generation
	spawn.kind = _copies._kind_names.find(record.kind)
	spawn.epoch = record.epoch
	spawn.appear = _server.get_tick()
	spawn.tick = _server.get_tick()
	spawn.check = record.layout.check
	var state := StreamPeerBuffer.new()
	record.layout.write(state, record.layout.read(node), false, true)
	spawn.state = state.data_array
	return spawn


func _check_display() -> void:
	await _begin_with_client("copies show the server's state at the display tick")
	var mover := _world.spawn(&"mover", _world.global_space) as Node3D
	await _wait_until(func() -> bool: return _copy(mover) != null, 60)
	var copy := _copy(mover)
	var samples: Array[Vector2] = []
	var probe := Probe.new()
	probe.sample = func() -> void:
		if is_instance_valid(copy):
			samples.append(Vector2(_client.get_display_tick(), copy.position.x))
	_box.add_child(probe)
	# It moves 0.1 a tick, stands for half a second, moves on, then jumps.
	var start := _server.get_tick()
	for index in 30:
		mover.position.x = _server.get_tick() * 0.1
		await _ticks(1)
	var still := _server.get_tick() - 1
	var at_rest := mover.position.x
	await _ticks(30)
	var resumed := _server.get_tick()
	for index in 20:
		mover.position.x = at_rest + (index + 1) * 0.1
		await _ticks(1)
	var before_jump := mover.position.x
	for index in 10:
		mover.position.x = 100.0 + index * 0.1
		if index == 0:
			_world.mark_teleported(mover)
		await _ticks(1)
	await _ticks(20)
	var moving := samples.filter(func(sample: Vector2) -> bool: return sample.x >= start and sample.x <= still)
	var off := moving.filter(func(sample: Vector2) -> bool: return absf(sample.y - sample.x * 0.1) > 0.002)
	var paused := samples.filter(func(sample: Vector2) -> bool: return sample.x >= still and sample.x <= resumed - 1)
	var crept := paused.filter(func(sample: Vector2) -> bool: return absf(sample.y - at_rest) > 0.002)
	var slid := samples.filter(func(sample: Vector2) -> bool:
		return sample.y > before_jump + 0.15 and sample.y < 99.95)
	_expect(moving.size() >= 25 and off.is_empty(),
			"a moving copy is blended between the states around the display tick %s" % [off.slice(0, 5)])
	_expect(paused.size() >= 25 and crept.is_empty(),
			"after a pause it does not creep across it %s" % [crept.slice(0, 5)])
	_expect(slid.is_empty() and samples.back().y >= 100.0, "a teleport puts it in place without sliding %s" % [slid])
	_tree.call(&"expect_error", "was changed outside the network")
	copy.set(&"on", true)
	await _ticks(20)
	_expect(copy.get(&"on") == false and _tree.call(&"take_expected_errors").is_empty(),
			"a value of a copy changed outside the network is set back, with a warning")
	_expect(_client.get_debug_facts().set_back == 1, "the debug facts count it")
	await _end()


# --- Levels ---


func _check_following() -> void:
	await _begin_with_client("the client follows its player's level")
	var server_heard: Array[Vector2i] = []
	_world.slot_space_synced.connect(func(slot: PlayerSlot, space: NetSpace) -> void:
		server_heard.append(Vector2i(slot.id, space.id)))
	var east := await _level("East")
	var west := await _level("West")
	var hero := _spawn_hero(east, Vector3(2.0, 0.0, 0.0))
	await _wait_until(func() -> bool: return _copy(hero) != null, 120)
	var first := _copies.find(east.range_start)
	var announced := _log.find("announced:%d" % east.id)
	var synced := _log.find("synced:%d" % east.id)
	var activated := _log.find("activated:%d" % east.id)
	_expect(announced >= 0 and announced < synced and synced < activated and first != null and first.is_inside_tree()
			and _copies.get_role(_copy(hero)) == NetWorld.Role.CONTROLLED,
			"the client hears of the level, describes it, puts it into the tree when it is complete, and it comes into"
			+ " play %s" % [_log])
	var first_id := first.get_instance_id()
	var heard_at_sync := []
	_copies.space_synced.connect(func(space: NetSpace) -> void:
		if space.id == west.id:
			heard_at_sync.append_array(_journal(first_id)), CONNECT_ONE_SHOT)
	_world.move_to_space(hero, west, Transform3D(Basis(), Vector3(-3.0, 0.0, 0.0)))
	await _wait_until(func() -> bool:
		var space := _copies.find_space(west.id)
		var copy := _copy(hero)
		return space != null and space.state == NetSpace.State.ACTIVE and copy != null \
				and copy.get_parent() == space.root, 180)
	var copy := _copy(hero)
	_expect(heard_at_sync == [[&"spawned", NetWorld.Role.OBSERVER], [&"despawning", NetWorld.SPACE_LEFT]]
			and _copies.find_space(east.id) == null and _log.has("removed:%d" % east.id),
			"when the next level is complete, the copies of the old one have left it %s" % [heard_at_sync])
	_expect(copy != null and copy.position.is_equal_approx(Vector3(-3.0, 0.0, 0.0))
			and _copies.get_role(copy) == NetWorld.Role.CONTROLLED, "the hero is in the new level, under control")
	# The client's acknowledgement of the second level takes a round trip.
	await _ticks(30)
	var slot_id := _slot().id
	_expect(server_heard == [Vector2i(slot_id, east.id), Vector2i(slot_id, west.id)],
			"the server hears once for each level that the player's client has it whole %s" % [server_heard])
	await _end()


# While the client holds the old level and describes the new one, an object goes from the old one into the new one.
# With [param shown] the client's packets wait, so the copy is there before the new level is complete; without, the
# new level is complete while the change still waits for its display tick.
func _check_moved_between_levels(shown: bool) -> void:
	await _begin_with_client("an object that goes into the level being described keeps its copy when the old level is"
			+ " let go (%s)" % ("the change shown first" if shown else "the change still waiting"))
	var east := await _level("East")
	var west := await _level("West")
	var hero := _spawn_hero(east)
	var walker := _world.spawn(&"hero", east, Transform3D(Basis(), Vector3(4.0, 0.0, 0.0)))
	await _wait_until(func() -> bool: return _copy(walker) != null and _copy(walker).is_inside_tree(), 120)
	var before := _copy(walker)
	var before_id := before.get_instance_id()
	var view := _slot().view
	var seen: NetSlotView.Seen = view.seen.get(_world.get_id(walker))
	var heard := Fixture.journal.size()
	_world.move_to_space(hero, west, Transform3D.IDENTITY)
	await _wait_until(func() -> bool: return view.held.has(west.id), 60)
	if shown:
		_network.outage(CLIENT, 900.0, LoopbackNetwork.Direction.OUT)
	_world.move_to_space(walker, west, Transform3D(Basis(), Vector3(-4.0, 0.0, 0.0)))
	if shown:
		await _wait_until(func() -> bool: return _copies.get_space(before) == _copies.find_space(west.id), 50)
		_network.restore(CLIENT)
	await _wait_until(func() -> bool:
		var space := _copies.find_space(west.id)
		return space != null and space.state == NetSpace.State.ACTIVE, 180)
	# The server hears that the old level is let go.
	await _ticks(30)
	var left := Fixture.journal.slice(heard).filter(func(entry: Array) -> bool:
		return entry[0] == before_id and entry[1] == &"despawning")
	_expect(is_instance_valid(before) and _copy(walker) == before
			and before.get_parent() == _copies.find_space(west.id).root and left.is_empty()
			and _copies.find_space(east.id) == null,
			"the copy went into the new level and heard no departure %s" % [_log])
	_expect(view.seen.get(_world.get_id(walker)) == seen and seen.space_id == west.id
			and seen.hold == view.hold_number(west.id), "the server's entry went with it and nothing is sent again")
	await _end()


func _check_level_diff() -> void:
	_begin("a client gets what differs from the level's scene, changes made before add_space included")
	var level := Checks._scene_level("East")
	level.get_node(^"First").set(&"count", 9)
	var east := _world.add_space(level, "East")
	_box.add_child(level)
	await _ticks(1)
	_world.despawn(level.get_node(^"Props/Second"))
	var west := await _level("West", false)
	await _ticks(2)
	_client = await _join()
	_copies = _client.world
	_log = _watch(_copies)
	var hero := _spawn_hero(east)
	await _wait_until(func() -> bool:
		var space := _copies.find_space(east.id)
		return space != null and space.state == NetSpace.State.ACTIVE, 180)
	var view := _slot().view
	var copy := _copies.find_space(east.id).root
	var first: NetSlotView.Seen = view.seen.get(east.range_start)
	var inner: NetSlotView.Seen = view.seen.get(east.range_start + 1)
	_expect(copy.get_node(^"First").get(&"count") == 9 and copy.get_node_or_null(^"Props/Second") == null
			and first != null and first.update_sent >= 0 and inner != null and inner.update_sent == -1
			and _world.get_authored_state(level.get_node(^"First"))[2] == 3,
			"the object the game changed before add_space goes, and the despawn of the removed one; the unchanged one"
			+ " costs nothing")
	_world.move_to_space(hero, west, Transform3D.IDENTITY)
	await _wait_until(func() -> bool:
		var space := _copies.find_space(west.id)
		return space != null and space.state == NetSpace.State.ACTIVE, 180)
	inner = view.seen.get(west.range_start + 1)
	_expect(inner != null and inner.update_sent >= 0, "a level without a scene file sends the state of all its objects")
	await _end()


func _check_level_out_of_play() -> void:
	await _begin_with_client("a level object out of play keeps its copy and comes back with the server's state")
	var east := await _level("East")
	_spawn_hero(east)
	await _wait_until(func() -> bool:
		var space := _copies.find_space(east.id)
		return space != null and space.state == NetSpace.State.ACTIVE, 180)
	var first := east.root.get_node(^"First")
	var copy := _copies.find_space(east.id).root.get_node(^"First")
	var parent := first.get_parent()
	parent.remove_child(first)
	await _ticks(2)
	first.set(&"count", 7)
	await _ticks(20)
	var kept: bool = is_instance_valid(copy) and copy.is_inside_tree() and copy.get(&"count") == 3
	parent.add_child(first)
	await _wait_until(func() -> bool: return copy.get(&"count") == 7, 60)
	_expect(kept and copy.get(&"count") == 7, "the copy stays as it was while the object is out of play and gets the"
			+ " server's state when it is back")
	await _end()


func _check_level_described_again() -> void:
	await _begin_with_client("a level let go and described again within one tick: what was in the old description is"
			+ " told again")
	var east := await _level("East")
	_spawn_hero(east)
	await _wait_until(func() -> bool:
		var space := _copies.find_space(east.id)
		return space != null and space.state == NetSpace.State.ACTIVE, 180)
	var first := east.root.get_node(^"First")
	var copy := _copies.find_space(east.id).root.get_node(^"First")
	first.set(&"count", 7)
	await _wait_until(func() -> bool: return copy.get(&"count") == 7, 60)
	await _ticks(10)
	var view := _slot().view
	var id := _world.get_id(first)
	var before: NetSlotView.Seen = view.seen.get(id)
	var number := view.hold_number(east.id)
	# Nothing more comes from the client; then two of its packets are read in one tick: the level let go, and a new
	# description of it, whose copy of the object is as the scene has it.
	_network.outage(CLIENT, 200.0, LoopbackNetwork.Direction.OUT)
	await _ticks(5)
	_world._server_stream._take_held(_slot(), {})
	_world._server_stream._take_held(_slot(), {east.id: number + 100})
	await _ticks(1)
	var after: NetSlotView.Seen = view.seen.get(id)
	_expect(before != null and before.acked_version >= 1 and after != null and after != before
			and after.hold == number + 100 and after.acked_version == 0 and view.pending.has(id),
			"the level object comes into view again in the new description and its state waits to go")
	_network.restore(CLIENT)
	await _ticks(60)
	_expect(copy.get(&"count") == 7 and view.seen.has(id) and view.seen[id].hold == number,
			"the client's real description has it again")
	await _end()


func _check_places() -> void:
	await _begin_with_client("places are relative to the space's root; an owner given before the level is in play")
	var level := Checks._scene_level("East")
	var east := _world.add_space(level, "East")
	var first := level.get_node(^"First") as Node3D
	var inner := first.get_node(^"Inner") as Node3D
	_world.set_owner_slot(first, _client.get_slot_id())
	_box.add_child(level)
	await _ticks(1)
	_spawn_hero(east)
	await _wait_until(func() -> bool: return _copy(inner) != null and _copy(inner).is_inside_tree(), 180)
	_expect(_copy(first) != null and _copies.get_owner_slot(_copy(first)) == _client.get_slot_id()
			and _world.get_epoch(first) == 2,
			"a level object given to a player before its level is in play reaches the client with its owner")
	var errors := _error_count()
	first.remove_child(inner)
	level.add_child(inner)
	inner.position = Vector3(5.0, 0.0, 0.0)
	first.position = Vector3(2.0, 0.0, 0.0)
	await _ticks(30)
	var copy := _copy(inner)
	_expect(copy != null and copy.get_parent() == _copy(first)
			and copy.global_position.is_equal_approx(Vector3(5.0, 0.0, 0.0))
			and _copy(first).global_position.is_equal_approx(Vector3(2.0, 0.0, 0.0)) and _error_count() == errors,
			"a level object put elsewhere on the server is in the same place on the client, though its copy stays"
			+ " inside the moving one %s" % [copy.global_position if copy != null else null])
	await _end()


# --- Carriers ---


func _check_riding() -> void:
	await _begin_with_client("a passenger keeps to its moving carrier without lag and costs nothing while it rides")
	var east := await _level("East")
	_spawn_hero(east)
	# The passenger has the lower number and its copy is made first: a client going by numbers would show it before
	# its carrier.
	var crate := _world.spawn(&"hero", east, Transform3D(Basis(), Vector3(10.0, 0.0, 0.0) + ABOVE)) as Node3D
	var cart := _world.spawn(&"hero", east, Transform3D(Basis(), Vector3(10.0, 0.0, 0.0))) as Node3D
	await _wait_until(func() -> bool: return _copy(crate) != null and _copy(cart) != null, 180)
	_expect(_world.set_carrier(crate, cart) == OK, "an object is put on another one")
	await _wait_until(func() -> bool:
		return _copy(crate) != null and _copies.get_carrier(_copy(crate)) == _copy(cart), 180)
	await _ticks(10)
	var seen: NetSlotView.Seen = _slot().view.seen[_world.get_id(crate)]
	var sent := seen.update_sent
	var start := _copy(cart).position.x
	var drift: Array[float] = []
	# The cart carries the crate along, as a game's lift would.
	var probe := Probe.new()
	probe.sample = func() -> void:
		cart.position.x += 0.05
		crate.position.x += 0.05
		if _copy(crate) != null and _copy(cart) != null:
			drift.append((_copy(crate).position - _copy(cart).position - ABOVE).length())
	_box.add_child(probe)
	await _ticks(90)
	probe.free()
	_expect(_world.get_carrier(crate) == cart and _copy(cart).position.x > start + 3.0 and drift.size() >= 85
			and drift.max() < 0.001, "the copy keeps to its carrier's copy in every tick %s" % [drift.max()])
	_expect(seen.update_sent == sent, "while it rides, its state does not go")
	await _end()


func _check_boarding() -> void:
	await _begin_with_client("boarding and leaving: a copy is blended where it is in the space, without a jump")
	var east := await _level("East")
	_spawn_hero(east)
	var crate := _world.spawn(&"hero", east, Transform3D(Basis(), Vector3(10.0, 0.0, 0.0) + ABOVE)) as Node3D
	var cart := _world.spawn(&"hero", east, Transform3D(Basis(), Vector3(10.0, 0.0, 0.0))) as Node3D
	await _wait_until(func() -> bool: return _copy(crate) != null and _copy(cart) != null, 180)
	var drift: Array[float] = []
	var carriers: Array[Node] = [null]
	var together := [true]
	var probe := Probe.new()
	probe.sample = func() -> void:
		cart.position.x += 0.05
		if together[0]:
			crate.position.x += 0.05
		var copy := _copy(crate)
		if together[0]:
			drift.append((copy.position - _copy(cart).position - ABOVE).length())
		if _copies.get_carrier(copy) != carriers.back():
			carriers.append(_copies.get_carrier(copy))
	_box.add_child(probe)
	await _ticks(30)
	_world.set_carrier(crate, cart)
	await _ticks(30)
	_world.set_carrier(crate, null)
	await _ticks(30)
	together[0] = false
	await _ticks(30)
	probe.free()
	# Across a change of carrier the two states are blended where they are in the space: no tick is held.
	var off := drift.filter(func(distance: float) -> bool: return distance > 0.002)
	_expect(drift.size() >= 90 and off.is_empty() and carriers == [null, _copy(cart), null],
			"while they move together the copy stays on the cart's copy, through boarding and leaving %s %s"
			% [off, carriers])
	_expect(_copy(crate).position.distance_to(crate.position) < 0.002 and _world.get_carrier(crate) == null,
			"after it left, the copy goes its own way to the server's place")
	await _end()


func _check_carrier_gone() -> void:
	await _begin_with_client("a passenger stays where it is when its carrier despawns, goes elsewhere or leaves the"
			+ " tree")
	var east := await _level("East")
	var west := await _level("West")
	_spawn_hero(east)
	for way in ["despawn", "space", "tree"]:
		var cart := _world.spawn(&"hero", east, Transform3D(Basis(), Vector3(10.0, 0.0, 0.0))) as Node3D
		var crate := _world.spawn(&"hero", east, Transform3D(Basis(), Vector3(10.0, 0.0, 0.0) + ABOVE)) as Node3D
		_world.set_carrier(crate, cart)
		await _wait_until(func() -> bool:
			return _copy(crate) != null and _copies.get_carrier(_copy(crate)) == _copy(cart), 180)
		for index in 20:
			cart.position.x += 0.05
			crate.position.x += 0.05
			await _ticks(1)
		await _ticks(20)
		var place := crate.position
		var copy := _copy(crate)
		var drift: Array[float] = []
		var probe := Probe.new()
		probe.sample = func() -> void: drift.append((copy.position - place).length())
		_box.add_child(probe)
		match way:
			"despawn":
				_world.despawn(cart)
			"space":
				_world.move_to_space(cart, west, Transform3D(Basis(), Vector3(-5.0, 0.0, 0.0)))
			"tree":
				cart.get_parent().remove_child(cart)
		await _ticks(40)
		probe.free()
		_expect(_world.get_carrier(crate) == null and _copies.get_carrier(copy) == null and crate.position == place
				and drift.size() >= 35 and drift.max() < 0.002,
				"%s: the passenger and its copy stay where they are, on nothing %s" % [way, drift.max()])
		crate.position.x += 2.0
		await _wait_until(func() -> bool: return copy.position.distance_to(crate.position) < 0.002, 60)
		_expect(copy.position.distance_to(crate.position) < 0.002, "%s: then it goes on alone" % way)
		if way == "tree":
			east.root.add_child(cart)
		if way != "despawn":
			_world.despawn(cart)
		_world.despawn(crate)
		await _ticks(10)
	await _end()


func _check_carrier_spawns() -> void:
	var settings := _settings()
	settings.slot_budget = NetSessionSettings.MIN_BUDGET
	_begin("a passenger comes into play with or after its carrier, in its place on it", 30.0, settings)
	# The client's display lags far behind: a passenger seen before its carrier is due there before the carrier is.
	var lagging := _settings()
	lagging.interpolation_delay = 0.5
	_client = await _join(CLIENT, lagging)
	_copies = _client.world
	_log = _watch(_copies)
	var east := await _level("East")
	var hero := _spawn_hero(east)
	await _wait_until(func() -> bool: return _copy(hero) != null, 180)
	# Half the passengers are spawned before their carriers, half after.
	var pairs: Array[Array] = []
	var put := []
	for index in 12:
		var at := Transform3D(Basis(), Vector3(index * 2.0, 0.0, 5.0))
		var first := _world.spawn(&"hero", east, at.translated(ABOVE if index % 2 == 0 else Vector3.ZERO)) as Node3D
		var second := _world.spawn(&"hero", east, at.translated(Vector3.ZERO if index % 2 == 0 else ABOVE)) as Node3D
		var pair: Array[Node3D] = [first, second]
		if index % 2 == 0:
			pair.reverse()
		put.append(_world.set_carrier(pair[1], pair[0]))
		pairs.append(pair)
	_expect(put.all(func(error: Error) -> bool: return error == OK),
			"each passenger is put on a carrier spawned with it")
	var view := _slot().view
	# The tick each object's spawn first went.
	var spawned := {}
	var note_spawns := func() -> void:
		for seen: NetSlotView.Seen in view.seen.values():
			if seen.spawn_sent >= 0 and not spawned.has(seen.id):
				spawned[seen.id] = seen.spawn_sent
	var wrong := []
	var probe := Probe.new()
	probe.sample = func() -> void:
		note_spawns.call()
		for index in pairs.size():
			var pair: Array[Node3D] = pairs[index]
			for node in pair:
				node.position.x += 0.02
			var passenger := _copy(pair[1])
			if passenger == null:
				continue
			var carrier := _copy(pair[0])
			if carrier == null or not carrier.is_inside_tree() \
					or (passenger.position - carrier.position - ABOVE).length() > 0.002:
				wrong.append([index, carrier.position if carrier != null else null, passenger.position])
	_box.add_child(probe)
	await _wait_until(func() -> bool: return pairs.all(func(pair: Array) -> bool: return _copy(pair[1]) != null), 300)
	await _ticks(10)
	probe.free()
	var early := pairs.filter(func(pair: Array) -> bool:
		return spawned.get(_world.get_id(pair[1]), -1) < spawned.get(_world.get_id(pair[0]), 1 << 30))
	_expect(pairs.all(func(pair: Array) -> bool: return _copy(pair[1]) != null) and wrong.is_empty(),
			"no passenger's copy is in play before its carrier's, and each is on its carrier from the first tick %s"
			% [wrong.slice(0, 3)])
	_expect(early.is_empty(), "no passenger's spawn goes in a packet before its carrier's %s" % [early])
	# Passengers seen before their carriers came into view: those not sent yet go on their carriers, and their copies
	# wait for the carriers' copies.
	var waiting: Array[Node3D] = []
	for index in 12:
		waiting.append(_world.spawn(&"hero", east, Transform3D(Basis(), Vector3(index * 2.0, 0.0, -5.0) + ABOVE))
				as Node3D)
	await _ticks(2)
	var boarded := _server.get_tick()
	var carts: Array[Node3D] = []
	for node in waiting:
		carts.append(_world.spawn(&"hero", east, node.transform.translated(-ABOVE)) as Node3D)
		_world.set_carrier(node, carts.back())
	var misplaced := []
	probe = Probe.new()
	probe.sample = func() -> void:
		note_spawns.call()
		for node in waiting:
			var copy := _copy(node)
			if copy != null and copy.position.distance_to(node.position) > 0.002:
				misplaced.append([waiting.find(node), copy.position])
	_box.add_child(probe)
	await _wait_until(func() -> bool: return waiting.all(func(node: Node3D) -> bool:
		return _copy(node) != null and _copies.get_carrier(_copy(node)) != null), 300)
	probe.free()
	var late := range(12).filter(func(index: int) -> bool:
		return spawned.get(_world.get_id(waiting[index]), -1) > boarded)
	early = late.filter(func(index: int) -> bool:
		return spawned[_world.get_id(waiting[index])] < spawned.get(_world.get_id(carts[index]), 1 << 30))
	print("of 12 passengers seen before their carriers, %d went after boarding" % late.size())
	_expect(not late.is_empty() and early.is_empty() and misplaced.is_empty(),
			"a passenger seen before its carrier comes into play in its place; its spawn after boarding never goes"
			+ " before its carrier's %s %s" % [early, misplaced.slice(0, 3)])
	await _end()


func _check_carrier_refused() -> void:
	_begin("a loop, another space, the global space and a chain too long are refused")
	var east := await _level("East")
	var west := await _level("West")
	var made: Array[Node3D] = []
	for index in 7:
		made.append(_world.spawn(&"hero", east, Transform3D(Basis(), Vector3(index, 0.0, 0.0))) as Node3D)
	var elsewhere := _world.spawn(&"hero", west) as Node3D
	var globals := _spawn_row(&"mover", 2)
	await _ticks(1)
	var refused := []
	_tree.call(&"expect_error", "objects of the same level space")
	refused.append(_world.set_carrier(made[0], elsewhere))
	_tree.call(&"expect_error", "objects of the same level space")
	refused.append(_world.set_carrier(globals[0], globals[1]))
	_tree.call(&"expect_error", "is not a networked object in play")
	refused.append(_world.set_carrier(made[0], _box))
	# A chain of four links: made[1] on made[0] and so on up to made[4].
	for index in range(1, 5):
		_world.set_carrier(made[index], made[index - 1])
	await _ticks(1)
	_tree.call(&"expect_error", "the carriers would go round in a loop")
	refused.append(_world.set_carrier(made[1], made[2]))
	_tree.call(&"expect_error", "a chain of carriers has at most 4 links")
	refused.append(_world.set_carrier(made[5], made[4]))
	_tree.call(&"expect_error", "a chain of carriers has at most 4 links")
	refused.append(_world.set_carrier(made[0], made[5]))
	_expect(refused.all(func(error: Error) -> bool: return error == ERR_INVALID_PARAMETER)
			and _world.get_carrier(made[4]) == made[3] and _world.get_carrier(made[0]) == null,
			"each is refused at once with an error %s" % [refused])
	# Two calls that each pass alone but make a loop together: the second one is refused when it is done.
	_tree.call(&"expect_error", "the carriers would go round in a loop")
	_world.set_carrier(made[5], made[6])
	_world.set_carrier(made[6], made[5])
	# A carrier spawned in the same tick may be ridden at once.
	var fresh := _world.spawn(&"hero", east) as Node3D
	var boarded := _world.set_carrier(made[1], fresh)
	await _ticks(1)
	_expect(_world.get_carrier(made[5]) == made[6] and _world.get_carrier(made[6]) == null and boarded == OK
			and _world.get_carrier(made[1]) == fresh and _world.get_carrier(made[2]) == made[1],
			"two links that make a loop together: the second is refused when it is done; a carrier spawned in the"
			+ " same tick is ridden")
	_expect(_tree.call(&"take_expected_errors").is_empty(), "every refusal is reported")
	await _end()


func _check_adopted_parts() -> void:
	await _begin_with_client("the player's game adopts no node with a part only the server has, nor for a kind it does"
			+ " not know; the world takes no part of an adopted node away")
	var node := Checks._thing("Item")
	node.add_child(Node.new())
	_box.add_child(node)
	_tree.call(&"expect_error", "a part only the server has")
	_tree.call(&"expect_error", "there is no kind")
	var refused := [_copies.adopt(&"item", node), _copies.adopt(&"ghost", node)]
	_expect(refused == [ERR_INVALID_PARAMETER, ERR_INVALID_PARAMETER] and node.has_node(^"Brain") and node.visible
			and node.process_mode == Node.PROCESS_MODE_INHERIT,
			"a node with the item's Brain is refused, and so is an unknown kind; the node is left as it was, not"
			+ " parked")
	node.get_node(^"Brain").free()
	var parts := node.get_child_count()
	_expect(_copies.adopt(&"item", node) == OK, "without the Brain the node is adopted")
	var item := _world.spawn(&"item", _world.global_space, Transform3D.IDENTITY, {}, _client.get_slot_id())
	await _wait_until(func() -> bool: return _copy(item) == node and node.is_inside_tree() and node.visible, 180)
	_expect(_copy(item) == node and node.get_child_count() == parts and item.has_node(^"Brain"),
			"the player's copy of the item is the node, with all its parts; the server's item keeps its Brain")
	await _end()


func _check_owner_values() -> void:
	await _begin_with_client("an owner change brings each player the values it gets now")
	var keeper := _world.spawn(&"keeper", _world.global_space)
	await _ticks(1)
	keeper.set(&"on", true)
	keeper.set(&"count", 7)
	await _wait_until(func() -> bool: return _copy(keeper) != null and _copy(keeper).is_inside_tree(), 180)
	await _ticks(30)
	var copy := _copy(keeper)
	_expect(copy.get(&"on") == true and copy.get(&"count") == 0,
			"a player who does not own the object gets the values for the others, not the owner's")
	_world.set_owner_slot(keeper, _client.get_slot_id())
	await _ticks(30)
	_expect(copy.get(&"count") == 7, "the new owner gets the owner's values without a change of them (count %s)"
			% copy.get(&"count"))
	keeper.set(&"on", false)
	await _ticks(30)
	_expect(copy.get(&"on") == true, "the owner does not get the values for the others")
	_world.set_owner_slot(keeper, 0)
	await _ticks(30)
	_expect(copy.get(&"on") == false, "the former owner gets the values for the others without a change of them (on %s)"
			% copy.get(&"on"))
	await _end()


func _check_one_version_a_tick() -> void:
	await _begin_with_client("an owner change and a move in one tick after a pause make one version: the copy does not"
			+ " creep across the pause")
	var keeper := _world.spawn(&"keeper", _world.global_space) as Node3D
	await _wait_until(func() -> bool: return _copy(keeper) != null, 60)
	await _ticks(40)
	var copy := _copy(keeper)
	var samples: Array[Vector2] = []
	var probe := Probe.new()
	probe.sample = func() -> void: samples.append(Vector2(_client.get_display_tick(), copy.position.x))
	_box.add_child(probe)
	var version := _world._records[_world.get_id(keeper)].version as int
	var changed := _server.get_tick()
	_world.set_owner_slot(keeper, _client.get_slot_id())
	for index in 10:
		keeper.position.x += 0.1
		await _ticks(1)
	await _ticks(20)
	var grown: int = _world._records[_world.get_id(keeper)].version - version
	var crept := samples.filter(func(sample: Vector2) -> bool: return sample.x < changed - 1 and sample.y != 0.0)
	_expect(grown == 10 and samples.any(func(sample: Vector2) -> bool: return sample.x < changed - 1)
			and crept.is_empty(), "one version a tick (%d in 10 ticks); before the change the copy stays %s"
			% [grown, crept.slice(0, 3)])
	await _end()


func _check_written_once() -> void:
	await _begin_with_client("a state is written once a tick for its owner's player and once for the others; each"
			+ " player gets the values of its audience")
	var second := await _join("10.0.0.3")
	var third := await _join("10.0.0.4")
	var keeper := _world.spawn(&"keeper", _world.global_space, Transform3D.IDENTITY, {}, _client.get_slot_id())
	var copies := func() -> Array[Node3D]:
		return [_copy(keeper), _copy(keeper, second.world), _copy(keeper, third.world)]
	await _wait_until(func() -> bool: return not copies.call().has(null), 180)
	await _ticks(30)
	var id := _world.get_id(keeper)
	var written: Dictionary = _world._server_stream._written
	var keys := {}
	var probe := Probe.new()
	probe.sample = func() -> void:
		for key: int in written:
			if key / 2 == id:
				keys[key] = true
	_box.add_child(probe)
	keeper.set(&"on", true)
	keeper.set(&"count", 5)
	var shown := copies.call() as Array[Node3D]
	await _wait_until(func() -> bool:
		return shown[0].get(&"count") == 5 and shown[1].get(&"on") and shown[2].get(&"on"), 120)
	await _ticks(2)
	probe.free()
	_expect(shown[0].get(&"count") == 5 and not shown[0].get(&"on") and shown[1].get(&"on")
			and shown[1].get(&"count") == 0 and shown[2].get(&"on") and shown[2].get(&"count") == 0,
			"the owner gets count and not on, the two others on and not count")
	var sorted := keys.keys()
	sorted.sort()
	_expect(sorted == [id * 2, id * 2 + 1], "its state is written once for the owner and once for the two others %s"
			% [sorted])
	# A player who joins while the others get a new state each tick gets a spawn of its own.
	var toggle := Probe.new()
	toggle.sample = func() -> void: keeper.set(&"on", not keeper.get(&"on"))
	_box.add_child(toggle)
	var fourth := await _join("10.0.0.5")
	await _wait_until(func() -> bool: return _copy(keeper, fourth.world) != null, 180)
	toggle.free()
	keeper.set(&"on", true)
	keeper.set(&"count", 7)
	await _wait_until(func() -> bool:
		var late := _copy(keeper, fourth.world)
		return late != null and late.get(&"on") and shown[1].get(&"on") and shown[0].get(&"count") == 7, 120)
	var late := _copy(keeper, fourth.world)
	_expect(late != null and late.get(&"on") and late.get(&"count") == 0,
			"a player who joins while the others get its state each tick gets it whole in its spawn")
	await _end()


func _check_poll_periods() -> void:
	# The copies are shown 15 ticks behind the server, longer than the place's read period and the latency together:
	# they can be blended between its states.
	var shown_later := _settings()
	shown_later.interpolation_delay = 0.25
	await _begin_with_client("a value read every 10 ticks makes a version once in 10 ticks; one never read by itself"
			+ " goes when the object is marked dirty or changes owner", 30.0, null, shown_later)
	var poller := _world.spawn(&"poller", _world.global_space) as Node3D
	await _wait_until(func() -> bool: return _copy(poller) != null, 60)
	await _ticks(20)
	var copy := _copy(poller)
	var record: NetWorld.Record = _world._records[_world.get_id(poller)]
	var version := record.version
	var steps: Array[float] = []
	var last := [copy.position.x]
	var probe := Probe.new()
	probe.sample = func() -> void:
		steps.append(copy.position.x - last[0])
		last[0] = copy.position.x
	_box.add_child(probe)
	for index in 30:
		poller.position.x += 0.1
		await _ticks(1)
	_expect(record.version - version == 3, "the place moved every tick for 30 ticks makes 3 versions (%d)"
			% (record.version - version))
	await _ticks(20)
	probe.free()
	# Without the read period the copy would stand still between the states and jump by 1.0 at each.
	_expect(steps.max() < 0.15, "the copy is blended between states 10 ticks apart, by at most %.3f a tick"
			% steps.max())
	poller.set(&"count", 5)
	await _ticks(30)
	_expect(copy.get(&"count") == 0 and record.values[2] == 0, "a value that is never read by itself does not go")
	_world.mark_dirty(poller)
	await _wait_until(func() -> bool: return copy.get(&"count") == 5, 60)
	_expect(copy.get(&"count") == 5, "it goes once the object is marked dirty")
	poller.set(&"count", 7)
	_world.set_owner_slot(poller, _client.get_slot_id())
	await _wait_until(func() -> bool: return copy.get(&"count") == 7, 60)
	_expect(copy.get(&"count") == 7, "an owner change reads every value")
	var parent := poller.get_parent()
	parent.remove_child(poller)
	poller.set(&"count", 11)
	await _ticks(2)
	parent.add_child(poller)
	# Out of the tree, it went out of view: the copy that comes now is a new one.
	await _wait_until(func() -> bool: return _copy(poller) != null and _copy(poller).get(&"count") == 11, 60)
	_expect(_copy(poller) != null and _copy(poller).get(&"count") == 11, "an object back in the tree is read whole")
	var late := _world.spawn(&"poller", _world.global_space) as Node3D
	_world.object_spawned.connect(func(node: Node) -> void:
		if node == late:
			node.set(&"count", 9))
	await _wait_until(func() -> bool: return _copy(late) != null and _copy(late).get(&"count") == 9, 60)
	_expect(_copy(late) != null and _copy(late).get(&"count") == 9,
			"a value the game sets as the object comes into play goes with it")
	await _end()


func _check_slow_reads() -> void:
	await _begin_with_client("copies shown 6 ticks behind the server: a kind and a level object whose blended values"
			+ " are read every 10 ticks are warned of, once each; a value held, not blended, is not")
	_kinds.find(&"mover").schema.properties[1].poll_ticks = 30
	var fixture: Script = Fixture
	_schemas.scripts[fixture].properties[0].poll_ticks = 10
	var errors := _error_count()
	_tree.call(&"expect_error", "the kind poller: its copies blend a value the server reads every 10 ticks")
	var spawned: Array[Node] = [_world.spawn(&"poller", _world.global_space),
			_world.spawn(&"poller", _world.global_space), _world.spawn(&"mover", _world.global_space)]
	await _wait_until(func() -> bool: return spawned.all(func(node: Node) -> bool: return _copy(node) != null), 60)
	_expect(_tree.call(&"take_expected_errors").is_empty() and _error_count() == errors,
			"the client warns once of a kind whose place is read every 10 ticks, not of a held value read every 30")
	_tree.call(&"expect_error", "describe_space: ")
	var hero := _spawn_hero(await _level("Slow"))
	await _wait_until(func() -> bool: return _copy(hero) != null, 120)
	_expect(_copy(hero) != null and _tree.call(&"take_expected_errors").is_empty() and _error_count() == errors,
			"the client warns once of a level whose objects' places are read every 10 ticks")
	await _end()


func _check_resting_copies() -> void:
	await _begin_with_client("copies at rest are not shown each tick; a state or an event shows one again")
	var movers: Array[Node3D] = []
	for index in 10:
		movers.append(_world.spawn(&"mover", _world.global_space, Transform3D(Basis(), Vector3(index, 0.0, 0.0))))
	await _wait_until(func() -> bool: return movers.all(func(mover: Node3D) -> bool: return _copy(mover) != null), 60)
	await _ticks(30)
	var showing: Dictionary = _copies._client_stream._showing
	_expect(movers.all(func(mover: Node3D) -> bool: return not showing.has(_world.get_id(mover))),
			"copies whose last state is shown rest")
	movers[3].position.z = 2.0
	await _wait_until(func() -> bool: return _copy(movers[3]).position.z == 2.0, 60)
	_expect(_copy(movers[3]).position.z == 2.0, "a copy at rest moves when a new state comes")
	await _ticks(30)
	var heard := []
	_copies.object_event.connect(func(node: Node, event_name: StringName, _args: Array) -> void:
		heard.append([node, event_name, _client.get_display_tick()]))
	var emitted := _server.get_tick()
	_world.emit_event(movers[5], &"knock")
	await _wait_until(func() -> bool: return not heard.is_empty(), 60)
	_expect(heard.size() == 1 and heard[0][0] == _copy(movers[5]) and heard[0][1] == &"knock"
			and heard[0][2] >= emitted and heard[0][2] < emitted + 1.5 and not showing.has(_world.get_id(movers[3])),
			"a copy at rest hears its event at its tick %s (%d); the one that moved rests again" % [heard, emitted])
	await _end()


func _check_freed_copy() -> void:
	await _begin_with_client("a copy the player's game frees comes again while the player sees it")
	var mover := _world.spawn(&"mover", _world.global_space, Transform3D.IDENTITY, {^":count": 2})
	await _wait_until(func() -> bool: return _copy(mover) != null, 60)
	await _ticks(10)
	_tree.call(&"expect_error", "was freed by the game")
	_copy(mover).free()
	await _wait_until(func() -> bool: return _copy(mover) != null, 120)
	var seen: NetSlotView.Seen = _slot().view.seen.get(_world.get_id(mover))
	_expect(_copy(mover) != null and _copy(mover).get(&"count") == 2 and seen != null and seen.generation == 2,
			"the server hears of it and sends the object again, as a new life")
	await _end()


## Objects come and go all through a session. The slot's view keeps the generation of an object only while the object
## lives and may come back into view, so the view does not grow with every object the session has ever had.
func _check_forgotten_generations() -> void:
	await _begin_with_client("the view forgets the generations of objects that are gone")
	var view := _slot().view
	var item := _world.spawn(&"item", _world.global_space)
	var item_id := _world.get_id(item)
	_world.set_owner_slot(item, _client.get_slot_id())
	await _wait_until(func() -> bool: return _copy(item) != null, 60)
	_world.set_owner_slot(item, 0)
	await _wait_until(func() -> bool: return _copy(item) == null, 60)
	_world.set_owner_slot(item, _client.get_slot_id())
	await _wait_until(func() -> bool: return _copy(item) != null, 60)
	var seen: NetSlotView.Seen = view.seen.get(item_id)
	_expect(seen != null and seen.generation == 2 and view.generations.has(item_id),
			"an object that leaves the view and comes back is a new life")
	for life in 20:
		var mover := _world.spawn(&"mover", _world.global_space)
		await _wait_until(func() -> bool: return _copy(mover) != null, 60)
		_world.despawn(mover)
		await _ticks(2)
	_world.despawn(item)
	await _ticks(30)
	_expect(view.generations.is_empty(), "objects that are gone leave nothing in the view: %s" % [view.generations])
	await _end()


func _check_return_without_world() -> void:
	await _begin_with_client("a player who comes back without the world gets everything again")
	var mover := _world.spawn(&"mover", _world.global_space, Transform3D.IDENTITY, {^":count": 3})
	await _wait_until(func() -> bool: return _copy(mover) != null, 60)
	var slot := _slot()
	var file := NetReturnFile.new()
	file.address = SERVER
	file.port = PORT
	file.token = slot.token
	file.attempt = 1
	file.name = "Wanderer"
	# The game crashes: nothing more comes from it.
	_network.outage(CLIENT, INF)
	_client.free()
	_client = null
	_copies = null
	await _wait_until(func() -> bool: return slot.state == PlayerSlot.State.LOST, 120)
	var returned := _session()
	_play_levels(returned.world)
	returned.start_return(_network.create_transport("10.0.0.3"), file)
	await _wait_until(func() -> bool: return returned.get_state() == NetSession.State.CONNECTED, 120)
	_client = returned
	_copies = returned.world
	await _wait_until(func() -> bool: return _copy(mover) != null, 60)
	var seen: NetSlotView.Seen = slot.view.seen.get(_world.get_id(mover))
	_expect(returned.get_slot_id() == slot.id and _copy(mover) != null and _copy(mover).get(&"count") == 3
			and seen != null and seen.generation == 1 and seen.known,
			"the slot's view starts anew and the object comes again")
	await _end()


# --- Events and players ---


func _check_events() -> void:
	await _begin_with_client("events: at most once, in time, to whom they are for")
	var other := await _join("10.0.0.3")
	var other_log := _watch(other.world)
	var mover := _world.spawn(&"mover", _world.global_space)
	var item := _world.spawn(&"item", _world.global_space, Transform3D(Basis(), Vector3(4.0, 0.0, 0.0)), {},
			_client.get_slot_id())
	await _wait_until(func() -> bool:
		return _copy(mover) != null and _copy(item) != null and _copy(mover, other.world) != null, 90)
	_network.jitter_msec = 40.0
	_network.duplicate = 0.5
	for index in 20:
		_world.emit_event(mover, StringName("e%d" % index), [index])
		if index % 4 == 0:
			_world.emit_space_event(_world.global_space, StringName("s%d" % index), [], Vector3(index, 0.0, 0.0))
		await _ticks(1)
	_world.emit_event(item, &"mine", [], NetEvent.Audience.OWNER)
	_world.emit_event(item, &"not_mine", [], NetEvent.Audience.EXCEPT_OWNER)
	_world.emit_event(item, &"everyone")
	await _ticks(60)
	var expected := []
	for index in 20:
		expected.append("event:Mover:e%d:[%d]" % [index, index])
	var spaces := []
	for index in range(0, 20, 4):
		spaces.append("space_event:0:s%d:[]:%s" % [index, Vector3(index, 0.0, 0.0)])
	expected.sort()
	spaces.sort()
	# A packet that comes after a newer one is dropped; its events come again a round trip later and are shown at
	# once, so they may come after events of later ticks.
	for log: Array[String] in [_log, other_log]:
		var heard := _lines(log, "event:Mover")
		var heard_spaces := _lines(log, "space_event:")
		heard.sort()
		heard_spaces.sort()
		_expect(heard == expected and heard_spaces == spaces,
				"each event is heard once under late and doubled packets %s" % [_lines(log, "event:")])
	_expect(_lines(_log, "event:Item") == ["event:Item:mine:[]", "event:Item:everyone:[]"]
			and _lines(other_log, "event:Item").is_empty()
			and _lines(other_log, "space_event:").size() == spaces.size(),
			"an event for all but the owner misses the owner; nobody else hears an event of an object only its owner"
			+ " sees")
	_network.jitter_msec = 0.0
	_network.duplicate = 0.0
	_network.outage(CLIENT, 400.0, LoopbackNetwork.Direction.IN)
	_world.emit_event(mover, &"stale", [], NetEvent.Audience.ALL, 0.1)
	_world.emit_event(mover, &"lasting", [], NetEvent.Audience.ALL, 2.0)
	await _ticks(80)
	_expect(_lines(_log, "event:Mover:stale").is_empty() and _lines(_log, "event:Mover:lasting").size() == 1,
			"an event that cannot arrive within its lifetime is dropped; a longer-lived one arrives")
	var copy_id := _copy(mover).get_instance_id()
	_world.emit_event(mover, &"last")
	_world.despawn(mover)
	await _wait_until(func() -> bool: return instance_from_id(copy_id) == null, 60)
	_expect(_journal(copy_id).slice(-2) == [[&"event", [&"last", []]], [&"despawning", NetWorld.DESPAWNED]],
			"a copy hears the events of a tick before its despawn of that tick")
	await _end()


func _check_slot_table() -> void:
	await _begin_with_client("the table of players reaches the client")
	var table := []
	_client.slots_changed.connect(func() -> void: table.append(_table_of(_client)))
	var own := _client.get_slot_id()
	await _wait_until(func() -> bool: return not _client.get_slots().is_empty(), 30)
	_expect(_table_of(_client) == ["%d Wanderer ACTIVE" % own], "the client has the table with its own player")
	_network.outage(CLIENT, 500.0, LoopbackNetwork.Direction.IN)
	var other := await _join("10.0.0.3")
	var other_id := other.get_slot_id()
	var missed := _client.get_slots().size() == 1 and _slot().table_sent > _slot().table_acked
	await _wait_until(func() -> bool: return _client.get_slots().size() == 2, 120)
	_expect(missed and _table_of(_client) == ["%d Wanderer ACTIVE" % own, "%d Wanderer 2 ACTIVE" % other_id],
			"a table that was lost goes again: the new player reaches the client")
	_network.outage("10.0.0.3", INF)
	await _wait_until(func() -> bool: return _table_of(_client).has("%d Wanderer 2 LOST" % other_id), 150)
	_network.restore("10.0.0.3")
	await _wait_until(func() -> bool: return _table_of(_client).has("%d Wanderer 2 ACTIVE" % other_id), 150)
	other.leave()
	await _wait_until(func() -> bool: return _client.get_slots().size() == 1, 120)
	_expect(table.slice(-3) == [["%d Wanderer ACTIVE" % own, "%d Wanderer 2 LOST" % other_id],
			["%d Wanderer ACTIVE" % own, "%d Wanderer 2 ACTIVE" % other_id], ["%d Wanderer ACTIVE" % own]],
			"the loss, return and leave of another player reach the client %s" % [table])
	await _end()


func _check_debug_digest() -> void:
	await _begin_with_client("debug facts: the digest of what a client has is its slot's on the server once quiet")
	var space := await _level("Digest")
	var hero := _spawn_hero(space)
	for index in 3:
		_world.spawn(&"mover", _world.global_space, Transform3D(Basis(), Vector3(index, 0.0, 0.0)))
	# Seen by its owner alone: one of the player's, one of nobody's.
	var item := _world.spawn(&"item", _world.global_space, Transform3D.IDENTITY, {}, _client.get_slot_id())
	_world.spawn(&"item", _world.global_space)
	await _wait_until(func() -> bool: return _copy(item) != null and _copy(hero) != null, 120)
	await _ticks(30)
	var mine := _client.get_debug_facts()
	var theirs: Dictionary = _server.get_debug_facts().slots[0]
	print("client %s %d, server %s %d" % [mine.digest, mine.objects, theirs.digest, theirs.objects])
	# The level's own objects, the hero, three movers and the player's item.
	_expect(mine.digest == theirs.digest and mine.objects == theirs.objects and mine.objects >= 5
			and theirs.followed == space.id and mine.followed == space.id and mine.copies.predicted
			+ mine.copies.controlled == 1, "the client has what its slot sees, and follows the hero's level")
	# A probe: the client's copy of the item thinks another player owns it.
	var record: NetWorld.Record = _copies._records[_world.get_id(item)]
	record.owner += 1
	var differs: bool = _client.get_debug_facts().digest != theirs.digest
	record.owner -= 1
	_expect(differs and _client.get_debug_facts().digest == theirs.digest, "a copy with another owner changes it")
	await _end()


# The client's table of players: "id name STATE" each.
static func _table_of(session: NetSession) -> Array:
	return session.get_slots().map(func(slot: PlayerSlot) -> String:
		return "%d %s %s" % [slot.id, slot.name, PlayerSlot.State.keys()[slot.state]])
