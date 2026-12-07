extends "res://tests/check_suite.gd"
## The server's world over a [LoopbackNetwork]: kinds and schemas and the hash a client must match, spawns and
## despawns with their notifications, owners and controlled objects, requests made from inside notifications, objects
## freed by hand, a stop from a notification and the teardown, a session taken out of the tree, level spaces with their
## manifest, moves between spaces, who sees what, and long operations.

const Fixture := preload("res://tests/net_world_fixture.gd")
const SERVER := "10.0.0.1"
const PORT := 7000

# The scene of [method _scene_level], saved and loaded once.
static var _level_scene: PackedScene

# What a check makes lives here; it is freed at the end of the check.
var _box: Node
var _network: LoopbackNetwork
var _server: NetSession
var _world: NetWorld
var _log: Array[String] = []
var _schema: NetSchema
var _item_schema: NetSchema
var _kinds: NetKinds
var _schemas: NetSchemaRegistry
var _orphans := {}


func _checks() -> Array[Callable]:
	return [_check_catalogs, _check_hash, _check_spawn, _check_despawn, _check_owner, _check_rounds, _check_freed,
			_check_stop_from_notification, _check_exit_tree, _check_spaces, _check_space_removal, _check_moves,
			_check_visibility, _check_operations]


func _begin(title: String) -> void:
	print("\n== world: %s" % title)
	_orphans = {}
	for id: int in Node.get_orphan_node_ids():
		_orphans[id] = true
	_box = Node.new()
	_box.name = &"NetWorldChecks"
	_tree.root.add_child(_box)
	_network = LoopbackNetwork.new()
	Fixture.journal.clear()
	Fixture.hook = Callable()
	_catalogs()


func _end() -> void:
	if _world != null and _server.get_state() == NetSession.State.SERVING:
		var problems := _world.check_records()
		_expect(problems.is_empty(), "the records agree with the tree %s" % [problems])
	Fixture.hook = Callable()
	_box.free()
	_box = null
	_server = null
	_world = null
	await _ticks(2)
	var orphans := []
	for id: int in Node.get_orphan_node_ids():
		if not _orphans.has(id):
			orphans.append(instance_from_id(id))
	_expect(orphans.is_empty(), "no nodes are left outside the tree %s" % [orphans])


func _catalogs() -> void:
	_schema = NetSchema.of([^":on", ^":count"])
	_schema.server_only = [^"Brain"]
	_schema.spawned_method = &"net_spawned"
	_schema.despawning_method = &"net_despawning"
	_item_schema = NetSchema.of([^":count"], NetSchema.Visibility.OWNER)
	_item_schema.spawned_method = &"net_spawned"
	_item_schema.despawning_method = &"net_despawning"
	_kinds = NetKinds.new().add(&"thing", _pack(_thing("Thing")), _schema) \
			.add(&"item", _pack(_thing("Item")), _item_schema)
	_schemas = NetSchemaRegistry.new().add_script(Fixture, _schema)


static func _fast_settings() -> NetSessionSettings:
	var settings := NetSessionSettings.new()
	settings.lost_after = 0.6
	settings.client_lost_after = 0.4
	settings.reconnect_after = 0.5
	settings.return_window = 6.0
	settings.attempt_timeout = 1.0
	settings.connect_timeout = 2.0
	settings.hello_interval = 0.1
	settings.busy_slot_window = 0.3
	settings.return_file = ""
	return settings


func _session(kinds: NetKinds, schemas: NetSchemaRegistry) -> NetSession:
	var session := NetSession.new()
	session.settings = _fast_settings()
	session.kinds = kinds
	session.schemas = schemas
	_box.add_child(session)
	return session


func _start_server() -> void:
	_server = _session(_kinds, _schemas)
	var transports: Array[NetTransport] = [_network.create_transport(SERVER, PORT)]
	_expect(_server.start_server(transports) == OK, "the server starts")
	_world = _server.world
	_log = _watch(_world)


# A client with the server's catalogs that has joined; null if it did not.
func _join(address: String) -> NetSession:
	var client := _session(_kinds, _schemas)
	client.start_client(_network.create_transport(address), SERVER, PORT, "Wanderer")
	await _wait_until(func() -> bool: return client.get_state() == NetSession.State.CONNECTED, 60)
	return client if client.get_state() == NetSession.State.CONNECTED else null


# An operation whose listener holds it, as a game's often does, completed now or left running: a weak reference to it.
func _held_operation(complete: bool) -> WeakRef:
	var operation := _world.start_operation()
	var holder := [operation]
	operation.finished.connect(func() -> void: holder.append(&"finished"))
	if complete:
		operation.complete()
	return weakref(operation)


# What the world's signals tell, as short strings in order.
static func _watch(world: NetWorld) -> Array[String]:
	var log: Array[String] = []
	world.object_spawned.connect(func(node: Node) -> void: log.append("spawned:" + node.name))
	world.object_despawning.connect(func(node: Node, reason: StringName) -> void:
		log.append("despawning:%s:%s" % [node.name, reason]))
	world.owner_changed.connect(func(node: Node, previous: int) -> void:
		log.append("owner:%s:%d" % [node.name, previous]))
	world.space_changed.connect(func(node: Node, previous: NetSpace) -> void:
		log.append("space:%s:%d" % [node.name, previous.id]))
	world.space_activated.connect(func(space: NetSpace) -> void: log.append("activated:%d" % space.id))
	world.space_removed.connect(func(space: NetSpace) -> void: log.append("removed:%d" % space.id))
	return log


# The notifications the object with [param instance_id] heard: "spawned:0", "despawning:despawned"...
static func _heard(instance_id: int) -> Array:
	var heard := []
	for entry: Array in Fixture.journal:
		if entry[0] == instance_id:
			heard.append("%s:%s" % [entry[1], entry[2]])
	return heard


# A fixture object with a part that only the server has.
static func _thing(thing_name: String) -> Node3D:
	var thing: Node3D = Fixture.new()
	thing.name = thing_name
	var brain := Node.new()
	brain.name = &"Brain"
	thing.add_child(brain)
	return thing


static func _pack(root: Node) -> PackedScene:
	for node in root.find_children("*", "", true, false):
		node.owner = root
	var scene := PackedScene.new()
	scene.pack(root)
	root.free()
	return scene


# A level: First (on, count 3) at (1, 0, 0) with Inner inside it, and Second under a plain node.
static func _level(level_name := "Level") -> Node3D:
	var level := Node3D.new()
	level.name = level_name
	var first := _thing("First")
	first.position = Vector3(1.0, 0.0, 0.0)
	first.set(&"on", true)
	first.set(&"count", 3)
	level.add_child(first)
	first.add_child(_thing("Inner"))
	var props := Node3D.new()
	props.name = &"Props"
	level.add_child(props)
	var second := _thing("Second")
	second.position = Vector3(0.0, 0.0, 2.0)
	props.add_child(second)
	return level


# The level of [method _level] made from a scene file, as a game's levels are. The file is gone once it is loaded: the
# scene stays in the cache by its path while this script holds it, and the server reads it from there.
static func _scene_level(level_name := "Level") -> Node3D:
	if _level_scene == null:
		var path := fixture_path("net-world-level.tscn")
		ResourceSaver.save(_pack(_level()), path)
		_level_scene = ResourceLoader.load(path, "", ResourceLoader.CACHE_MODE_REPLACE)
	var level: Node3D = _level_scene.instantiate()
	level.name = level_name
	return level


# A level in the tree and its active space.
func _active_level(level_name := "Level") -> NetSpace:
	var level := _level(level_name)
	var space := _world.add_space(level)
	_box.add_child(level)
	await _ticks(1)
	return space


func _check_catalogs() -> void:
	print("\n== world: kinds and schemas")
	_catalogs()
	var thing: Node = Fixture.new()
	var derived := GDScript.new()
	derived.source_code = "extends \"res://tests/net_world_fixture.gd\"\n"
	derived.reload()
	var child: Node = derived.new()
	var plain := Node3D.new()
	_expect(_schemas.schema_of(thing) == _schema and _schemas.schema_of(child) == _schema
			and _schemas.schema_of(plain) == null, "a node gets the schema of its script or of the script's base")
	var own := NetSchema.of([^":count"])
	_schemas.add_script(derived, own)
	_expect(_schemas.schema_of(child) == own, "a script's own schema wins over its base's")
	var crate := Node3D.new()
	crate.name = &"Crate"
	var path := fixture_path("net-world-crate.tscn")
	ResourceSaver.save(_pack(crate), path)
	var saved: PackedScene = ResourceLoader.load(path, "", ResourceLoader.CACHE_MODE_REPLACE)
	var crate_schema := NetSchema.of([^":position"])
	var registry := NetSchemaRegistry.new().add_scene(saved, crate_schema)
	var instance := saved.instantiate()
	_expect(registry.schema_of(instance) == crate_schema and registry.schema_of(plain) == null,
			"a node of a scene gets the scene's schema first")
	for node: Node in [thing, child, plain, instance]:
		node.free()
	var bad := NetSchema.of([^":on", ^":on", ^"Child"])
	bad.server_only = [^"Brain:visible"]
	bad.priority = 0.0
	print("schema problems: %s" % [bad.get_problems()])
	_expect(bad.get_problems().size() == 4, "a schema tells of a property twice, a path without a property, a part"
			+ " with a property and a priority of 0")
	var kinds := NetKinds.new().add(&"bad", null, _schema)
	_expect(kinds.get_problems().size() == 1, "a kind without a scene is a problem")
	var owned := NetSchemaRegistry.new().add_script(Fixture, NetSchema.of([^":on"], NetSchema.Visibility.OWNER))
	_expect(owned.get_problems().size() == 1, "a level object seen only by its owner is a problem")
	var scene := _pack(_thing("Thing"))
	var one := NetKinds.new().add(&"a", scene, NetSchema.of([^":on"])).add(&"b", scene, NetSchema.of([^":count"]))
	var same := NetKinds.new().add(&"b", scene, NetSchema.of([^":count"])).add(&"a", scene, NetSchema.of([^":on"]))
	var other := NetKinds.new().add(&"a", scene, NetSchema.of([^":count"])).add(&"b", scene, NetSchema.of([^":count"]))
	_expect(one.describe() == same.describe() and one.describe() != other.describe(),
			"kinds describe themselves the same in any order, differently with another property")


func _check_hash() -> void:
	_begin("the hash a client must match")
	_start_server()
	var same := await _join("10.0.0.2")
	_expect(same != null, "a client with equal kinds and schemas joins")
	var other_kinds := NetKinds.new().add(&"thing", _kinds.find(&"thing").scene, NetSchema.of([^":on"]))
	var other := _session(other_kinds, _schemas)
	other.start_client(_network.create_transport("10.0.0.3"), SERVER, PORT, "Other")
	await _wait_until(func() -> bool: return other.get_state() == NetSession.State.CLOSED, 60)
	_expect(other.get_close_reason() == NetSession.CloseReason.VERSION, "a client with other kinds is refused")
	var broken := _session(NetKinds.new().add(&"bad", null, _schema), _schemas)
	_tree.call(&"expect_error", "the kind bad needs a scene")
	var transports: Array[NetTransport] = [_network.create_transport("10.0.0.9", PORT)]
	_expect(broken.start_server(transports) == ERR_INVALID_DATA and broken.get_state() == NetSession.State.IDLE,
			"a session with broken kinds does not start")
	_expect(_tree.call(&"take_expected_errors").is_empty(), "it says why")
	await _end()


func _check_spawn() -> void:
	_begin("spawn")
	_start_server()
	var space := await _active_level()
	var at := Transform3D(Basis(), Vector3(4.0, 0.0, 5.0))
	var node := _world.spawn(&"thing", space, at, {^":on": true, ":count": 7})
	var id := _world.get_id(node)
	_expect(node != null and not node.is_inside_tree() and id > space.range_start + space.count - 1
			and _world.find(id) == null and _world.find_pending(id) == node, "a spawn gives a number and waits")
	await _ticks(1)
	_expect(_world.find(id) == node and node.get_parent() == space.root and _world.find_pending(id) == null,
			"in the next phase the object is in play under the space's root")
	_expect(node.get(&"position_at_ready").is_equal_approx(at.origin) and node.get(&"on_at_ready")
			and node.get(&"count") == 7, "its transform is set before it enters, its parameters before it is ready")
	_expect(_heard(node.get_instance_id()) == ["spawned:%d" % NetWorld.Role.AUTHORITY] and _log.has("spawned:Thing"),
			"it heard spawned once as the authority, and the world told it")
	var batch: Array[Node] = []
	var all_in := []
	Fixture.hook = func(_object: Node, what: StringName) -> void:
		if what == &"spawned":
			all_in.append(batch.all(func(other: Node) -> bool: return other.is_inside_tree()))
	for index in 3:
		batch.append(_world.spawn(&"thing", space))
	await _ticks(1)
	_expect(all_in == [true, true, true], "every object of a batch is in the tree before any of them hears")
	for case: Array in [[&"ghost", {}, 0, "there is no kind ghost"], [&"thing", {^":lost": 1}, 0, "no property :lost"],
			[&"thing", {}, 42, "there is no slot 42"]]:
		_tree.call(&"expect_error", case[3])
		_expect(_world.spawn(case[0], space, Transform3D.IDENTITY, case[1], case[2]) == null,
				"a spawn is refused: %s" % case[3])
	_expect(_tree.call(&"take_expected_errors").is_empty(), "each refusal says why")
	await _end()


func _check_despawn() -> void:
	_begin("despawn")
	_start_server()
	var space := await _active_level()
	var node := _world.spawn(&"thing", space)
	var instance := node.get_instance_id()
	await _ticks(1)
	var id := _world.get_id(node)
	_expect(_world.despawn(node, &"picked") == OK and _world.find(id) == null and not _world.get_owned(0).has(node)
			and _world.despawn(node) == OK, "a despawned object is not found at once; a second despawn changes nothing")
	await _ticks(1)
	_expect(not is_instance_valid(node) and _heard(instance) == ["spawned:0", "despawning:picked"]
			and _log.has("despawning:Thing:picked"), "in the next phase it hears despawning once and is freed")
	var pending := _world.spawn(&"thing", space)
	var pending_instance := pending.get_instance_id()
	_expect(_world.get_owned(0).has(pending), "an object whose spawn waits counts as owned")
	_world.despawn(pending)
	await _ticks(1)
	_expect(not is_instance_valid(pending) and _heard(pending_instance).is_empty(),
			"a despawn before the spawn is done frees it without any notification")
	var first := space.root.get_node(^"First")
	var inner := first.get_node(^"Inner")
	var inner_instance := inner.get_instance_id()
	var errors := _error_count()
	_world.despawn(first, &"broken")
	await _ticks(1)
	_expect(not is_instance_valid(inner) and _heard(inner_instance) == ["spawned:0", "despawning:broken"]
			and _error_count() == errors, "a networked object inside a despawned one hears the same and goes with it")
	var stranger := Node3D.new()
	_tree.call(&"expect_error", "is not a networked object")
	_expect(_world.despawn(stranger) == ERR_DOES_NOT_EXIST and _tree.call(&"take_expected_errors").is_empty(),
			"a node that is no networked object is refused")
	stranger.free()
	await _end()


func _check_owner() -> void:
	_begin("owners and controlled objects")
	_start_server()
	var client := await _join("10.0.0.2")
	var slot := client.get_slot_id()
	var space := await _active_level()
	var node := _world.spawn(&"thing", space, Transform3D.IDENTITY, {}, slot)
	_world.set_controlled(node)
	_expect(Array(_world.get_owned(slot)) == [node] and Array(_world.get_controlled(slot)) == [node],
			"a waiting spawn is owned and controlled at once")
	await _ticks(1)
	_expect(_world.get_epoch(node) == 1 and _world.get_owner_slot(node) == slot, "in play with epoch 1")
	_world.set_owner_slot(node, 0)
	_expect(_world.get_owner_slot(node) == slot, "an owner change waits for the apply phase")
	await _ticks(1)
	_expect(_world.get_owner_slot(node) == 0 and _world.get_epoch(node) == 2 and _world.get_controlled(slot).is_empty()
			and _log.has("owner:Thing:%d" % slot), "the new owner grows the epoch and ends the control")
	_tree.call(&"expect_error", "has no owner")
	_world.set_controlled(node)
	await _ticks(1)
	_tree.call(&"expect_error", "there is no slot 99")
	_expect(_world.set_owner_slot(node, 99) == ERR_INVALID_PARAMETER and _world.get_controlled(0).is_empty()
			and _tree.call(&"take_expected_errors").is_empty(), "the server's object is not controlled; no slot 99")
	await _end()


func _check_rounds() -> void:
	_begin("requests from notifications")
	_start_server()
	var space := await _active_level()
	var left := [3]
	var frames := []
	Fixture.hook = func(_object: Node, what: StringName) -> void:
		if what == &"spawned":
			frames.append(Engine.get_physics_frames())
			if left[0] > 0:
				left[0] -= 1
				_world.spawn(&"thing", space)
	_world.spawn(&"thing", space)
	await _ticks(1)
	_expect(frames.size() == 4 and frames.all(func(frame: int) -> bool: return frame == frames[0]),
			"a spawn asked from a notification is done in the next round of the same phase")
	frames.clear()
	left[0] = 20
	_tree.call(&"expect_error", "changes kept coming for 16 rounds")
	_world.spawn(&"thing", space)
	await _ticks(2)
	var first := frames.count(frames[0])
	print("spawned per phase: %d, then %d" % [first, frames.size() - first])
	_expect(first == NetWorld.MAX_ROUNDS and frames.size() == 21 and _tree.call(&"take_expected_errors").is_empty(),
			"a chain longer than 16 rounds goes on in the next phase, with an error")
	await _end()


func _check_freed() -> void:
	_begin("objects freed by hand")
	_start_server()
	var space := await _active_level()
	var nodes: Array[Node] = []
	for index in 3:
		nodes.append(_world.spawn(&"thing", space))
	await _ticks(1)
	var ids := nodes.map(func(node: Node) -> int: return _world.get_id(node))
	var instances := nodes.map(func(node: Node) -> int: return node.get_instance_id())
	nodes[0].free()
	_expect(_world.find(ids[0]) == null and _world.check_records().is_empty(),
			"a freed object leaves its record at once")
	_tree.call(&"expect_error", "was freed without despawn()")
	await _ticks(1)
	_expect(_tree.call(&"take_expected_errors").is_empty() and _heard(instances[0]) == ["spawned:0"],
			"the next apply phase warns about it; it hears nothing")
	nodes[1].queue_free()
	await _ticks(1)
	_expect(_world.find(ids[1]) == null and _heard(instances[1]) == ["spawned:0", "despawning:freed"],
			"queue_free() during the tick is a despawn with the reason freed")
	await _tree.process_frame
	_tree.call(&"expect_error", "was freed without despawn()")
	nodes[2].queue_free()
	await _ticks(1)
	_expect(_world.find(ids[2]) == null and _tree.call(&"take_expected_errors").is_empty(),
			"queue_free() between ticks frees the object before any phase: like free()")
	await _end()


func _check_stop_from_notification() -> void:
	_begin("a stop from a notification")
	_start_server()
	var space := await _active_level()
	var first := space.root.get_node(^"First")
	var nodes: Array[Node] = []
	for index in 3:
		nodes.append(_world.spawn(&"thing", space))
	var instances := nodes.map(func(node: Node) -> int: return node.get_instance_id())
	var starts := []
	var frames := []
	Fixture.hook = func(object: Node, what: StringName) -> void:
		if what == &"spawned" and object == nodes[0]:
			_server.stop()
			frames.append(Engine.get_physics_frames())
			_world.spawn(&"thing", space)
		elif what == &"despawning":
			var transports: Array[NetTransport] = [_network.create_transport("10.0.0.8", PORT)]
			starts.append(_server.start_server(transports))
	var closed := []
	_server.closed.connect(func(_reason: NetSession.CloseReason) -> void:
		closed.append(Engine.get_physics_frames())
		var transports: Array[NetTransport] = [_network.create_transport("10.0.0.7", PORT)]
		closed.append(_server.start_server(transports)))
	await _ticks(1)
	_expect(_heard(instances[0]) == ["spawned:0", "despawning:session_ended"] and _heard(instances[1]).is_empty()
			and _heard(instances[2]).is_empty(),
			"after the stop no one else hears spawned; the one that did hears the end")
	_expect(_heard(first.get_instance_id()) == ["spawned:0", "despawning:session_ended"],
			"the level's objects hear the end too")
	_expect(closed.size() == 2 and closed[0] == frames[0], "the session ends at the end of the same tick")
	_expect(starts.size() == 4 and starts.all(func(error: Error) -> bool: return error == ERR_BUSY)
			and closed[1] == OK, "a start during the teardown is busy; a start from closed works")
	await _ticks(1)
	_expect(not nodes.any(is_instance_valid), "what the world made is freed")
	_expect(is_instance_valid(first) and first.get_child_count(true) == first.get_child_count(),
			"the level's objects stay, without their watches")
	_world = _server.world
	_log = _watch(_world)
	_server.stop()
	await _end()


func _check_exit_tree() -> void:
	_begin("a session taken out of the tree")
	_start_server()
	var space := await _active_level()
	var node := _world.spawn(&"thing", space)
	var pending := _world.spawn(&"thing", space)
	await _ticks(1)
	var waiting := _world.spawn(&"thing", space)
	var held := _held_operation(false)
	var heard := Fixture.journal.size()
	_box.remove_child(_server)
	_expect(Fixture.journal.size() == heard and _log.count("despawning:Thing:session_ended") == 0,
			"nobody hears anything")
	await _ticks(1)
	_expect(not is_instance_valid(node) and not is_instance_valid(pending) and not is_instance_valid(waiting),
			"what the world made is freed")
	_expect(held.get_ref() == null, "an operation left running lets go of its listeners, which may hold it")
	_server.free()
	_server = null
	_world = null
	await _end()


func _check_spaces() -> void:
	_begin("level spaces")
	_start_server()
	var level := _level()
	var space := _world.add_space(level)
	_expect(space != null and space.state == NetSpace.State.PENDING and space.count == 3
			and space.paths == PackedStringArray(["First", "First/Inner", "Props/Second"]),
			"a level's objects are numbered in tree order, parts only the server has left out")
	var first := level.get_node(^"First")
	_expect(_world.find(space.range_start) == null and _world.find_pending(space.range_start) == first,
			"they wait while the level is not in the tree")
	var twin := _world.add_space(_level())
	var renamed := _level()
	renamed.get_node(^"Props/Second").name = &"Other"
	var other := _world.add_space(renamed)
	_expect(twin.manifest_hash == space.manifest_hash and twin.range_start == space.range_start + 3
			and other.manifest_hash != space.manifest_hash,
			"the same level has the same hash; a renamed object changes it")
	_world.remove_space(twin)
	_world.remove_space(other)
	await _ticks(1)
	_expect(twin.state == NetSpace.State.REMOVED and other.state == NetSpace.State.REMOVED,
			"a level that never came into play can be removed")
	twin.root.free()
	renamed.free()
	_box.add_child(level)
	await _ticks(1)
	_expect(space.state == NetSpace.State.ACTIVE and _world.find(space.range_start) == first
			and _heard(first.get_instance_id()) == ["spawned:0"] and _log.has("activated:%d" % space.id),
			"when the level is in the tree and ready, its objects are in play")
	_expect(_world.get_authored_state(first) == [true, 3], "version 0 holds the values of the level")
	var hidden := _level("Hidden")
	hidden.get_node(^"First/Brain").add_child(_thing("Spy"))
	_tree.call(&"expect_error", "in a part that only the server has")
	var hidden_space := _world.add_space(hidden)
	_expect(hidden_space.count == 3 and _tree.call(&"take_expected_errors").is_empty(),
			"a networked object in a part only the server has is left out, with an error")
	_world.remove_space(hidden_space)
	_tree.call(&"expect_error", "is a space already")
	_expect(_world.add_space(level.get_node(^"Props")) == null, "a space inside a space is refused")
	_tree.call(&"expect_error", "is a space already")
	_expect(_world.add_space(first) == null and _tree.call(&"take_expected_errors").is_empty(),
			"a networked object is no space")
	var moved := _level("Moved")
	moved.position = Vector3(1.0, 0.0, 0.0)
	_world.add_space(moved)
	_box.add_child(moved)
	_tree.call(&"expect_error", "must stay at the origin")
	await _ticks(1)
	_expect(_tree.call(&"take_expected_errors").is_empty(), "a level root away from the origin is an error")
	await _ticks(1)
	hidden.free()
	var second := level.get_node(^"Props/Second")
	var second_id := _world.get_id(second)
	_world.despawn(second)
	await _ticks(1)
	_expect(not is_instance_valid(second) and space.removed_ids.has(second_id),
			"a despawned object of a level is noted as gone from it")
	await _end()


func _check_space_removal() -> void:
	_begin("removing spaces")
	_start_server()
	var space := await _active_level()
	var first := space.root.get_node(^"First")
	var node := _world.spawn(&"thing", space)
	await _ticks(1)
	var waiting := _world.spawn(&"thing", space)
	_world.remove_space(space)
	_tree.call(&"expect_error", "the space is not active")
	_expect(_world.spawn(&"thing", space) == null and _tree.call(&"take_expected_errors").is_empty(),
			"nothing new comes into a space that goes away")
	await _ticks(1)
	_expect(_heard(first.get_instance_id()) == ["spawned:0", "despawning:space_removed"]
			and _heard(node.get_instance_id()) == ["spawned:0", "despawning:space_removed"]
			and _log.back() == "removed:%d" % space.id, "its objects hear despawning, then the space is removed")
	_expect(first.is_inside_tree() and node.is_inside_tree() and not is_instance_valid(waiting)
			and space.state == NetSpace.State.REMOVED and _world.find_space(space.id) == null,
			"the nodes stay with the level; a spawn not done yet is freed")
	space.root.free()
	var freed := await _active_level("Freed")
	var spawned := _world.spawn(&"thing", freed)
	var inside := _world.spawn(&"thing", freed)
	await _ticks(1)
	freed.root.remove_child(spawned)
	await _ticks(1)
	var errors := _error_count()
	_tree.call(&"expect_error", "was freed without remove_space()")
	freed.root.free()
	_expect(_tree.call(&"take_expected_errors").is_empty() and _world.find_space(freed.id) == null
			and _world.get_id(spawned) == 0 and not is_instance_valid(inside),
			"a level root freed by hand takes its space and objects with it")
	await _ticks(1)
	_expect(not is_instance_valid(spawned) and _error_count() == errors,
			"an object the world made that was elsewhere is freed; one warning for the whole level")
	await _end()


func _check_moves() -> void:
	_begin("moves between spaces")
	_start_server()
	var east := await _active_level("East")
	var west := await _active_level("West")
	var node := _world.spawn(&"thing", east)
	await _ticks(1)
	var at := Transform3D(Basis(), Vector3(2.0, 0.0, -3.0))
	_world.move_to_space(node, west, at)
	await _ticks(1)
	_expect(node.get_parent() == west.root and (node as Node3D).position.is_equal_approx(at.origin)
			and _world.get_space(node) == west and _world.get_epoch(node) == 2 and _log.has("space:Thing:%d" % east.id),
			"a move puts the object under the other root at its place and grows the epoch")
	var calls := []
	east.placement = func(object: Node, space: NetSpace, place: Transform3D) -> void:
		calls.append(space.id)
		object.get_parent().remove_child(object)
		(object as Node3D).transform = place
		space.root.add_child(object)
	_world.move_to_space(node, east)
	await _ticks(1)
	_expect(calls == [east.id] and node.get_parent() == east.root, "the space's placement puts it in place")
	_tree.call(&"expect_error", "was moved by hand into space %d" % west.id)
	node.reparent(west.root)
	await _ticks(1)
	_expect(_world.get_space(node) == west and _world.get_epoch(node) == 4
			and _tree.call(&"take_expected_errors").is_empty(), "a move by hand is noticed, warned and recorded")
	west.root.remove_child(node)
	await _ticks(1)
	_expect(_world.is_detached(node) and _world.find(_world.get_id(node)) == node, "out of the tree it is detached")
	_tree.call(&"expect_error", "is in the tree under no space")
	_box.add_child(node)
	await _ticks(1)
	_expect(_world.is_detached(node) and _tree.call(&"take_expected_errors").is_empty(),
			"in the tree under no space it is detached, with a warning")
	node.reparent(west.root)
	await _ticks(1)
	_expect(not _world.is_detached(node) and _world.get_space(node) == west, "back in its space it is in play")
	var outer := _world.spawn(&"thing", east)
	var carried := _world.spawn(&"thing", east)
	outer.name = &"Outer"
	carried.name = &"Carried"
	await _ticks(1)
	var first := east.root.get_node(^"First")
	carried.reparent(outer)
	first.reparent(outer)
	await _ticks(1)
	var errors := _error_count()
	for level_object: String in ["First %d" % east.range_start, "Inner %d" % (east.range_start + 1)]:
		_tree.call(&"expect_error", "%s, an object of space %d, was moved by hand into space %d" % [level_object,
				east.id, west.id])
	_world.move_to_space(outer, west, Transform3D(Basis(), Vector3(-2.0, 0.0, 0.0)))
	await _ticks(1)
	_expect(_world.get_space(carried) == west and _world.get_epoch(carried) == 2
			and _log.has("space:Carried:%d" % east.id) and _error_count() == errors,
			"a networked object made during play inside a moved one moves with it, without a warning")
	_expect(_world.get_space(first) == east and _world.is_detached(first) and _world.get_epoch(first) == 1
			and not _log.has("space:First:%d" % east.id) and _tree.call(&"take_expected_errors").is_empty(),
			"a level object inside it stays an object of its level, out of play elsewhere, with a warning")
	_tree.call(&"expect_error", "an object of a level stays in its level")
	_expect(_world.move_to_space(east.root.get_node(^"Props/Second"), west) == ERR_INVALID_PARAMETER
			and _tree.call(&"take_expected_errors").is_empty(), "a level object cannot be moved to another space")
	await _end()


func _check_visibility() -> void:
	_begin("who sees what")
	_start_server()
	var client := await _join("10.0.0.2")
	var space := await _active_level()
	_tree.call(&"expect_error", "objects seen by the players of a space go into a level space")
	_expect(_world.spawn(&"item", space, Transform3D.IDENTITY, {}, client.get_slot_id()) == null,
			"an object seen only by its owner does not go into a level")
	_tree.call(&"expect_error", "objects seen by the players of a space go into a level space")
	_expect(_world.spawn(&"thing", _world.global_space) == null, "an object seen in its space does not go global")
	var item := _world.spawn(&"item", _world.global_space, Transform3D.IDENTITY, {}, client.get_slot_id())
	await _ticks(1)
	_expect(item != null and _world.get_space(item) == _world.global_space and item.is_inside_tree()
			and item.can_process(), "an item seen by its owner lives in the global space")
	_tree.paused = true
	var paused := item.can_process()
	_tree.paused = false
	_expect(not paused, "the global space stops while the tree is paused, though the session runs")
	_tree.call(&"expect_error", "objects seen by the players of a space go into a level space")
	_expect(_world.move_to_space(item, space) == ERR_INVALID_PARAMETER
			and _tree.call(&"take_expected_errors").is_empty(), "and cannot move into a level")
	await _end()


func _check_operations() -> void:
	_begin("operations")
	_start_server()
	var client := await _join("10.0.0.2")
	var slot := client.get_slot_id()
	var space := await _active_level()
	var node := _world.spawn(&"thing", space, Transform3D.IDENTITY, {}, slot)
	await _ticks(1)
	var ends := {}
	var watch := func(operation: NetOperation, what: String) -> NetOperation:
		ends[what] = []
		operation.finished.connect(func() -> void: ends[what].append("finished"))
		operation.cancelled.connect(func(reason: StringName) -> void: ends[what].append(str(reason)))
		return operation
	var done: NetOperation = watch.call(_world.start_operation(slot, node), "done")
	var called: NetOperation = watch.call(_world.start_operation(0, node), "called")
	var late: NetOperation = watch.call(_world.start_operation(0, null, 0.1), "late")
	done.complete()
	called.cancel()
	called.complete()
	await _ticks(1)
	done.cancel()
	await _ticks(1)
	_expect(ends["done"] == ["finished"] and done.state == NetOperation.State.FINISHED,
			"an operation completed while what it was for holds finishes once")
	_expect(ends["called"] == ["cancelled"], "a cancel wins over a complete in the same phase")
	await _ticks(6)
	_expect(ends["late"] == ["timeout"], "an operation past its deadline is cancelled")
	# Once an operation has ended, it lets its listeners go, and one that holds it is freed with it.
	var held_done := _held_operation(true)
	var held_running := _held_operation(false)
	await _ticks(1)
	var let_go := held_done.get_ref() == null and held_running.get_ref() != null
	var owner: NetOperation = watch.call(_world.start_operation(0, node), "owner")
	var slot_ends: NetOperation = watch.call(_world.start_operation(slot), "slot")
	_world.set_owner_slot(node, 0)
	await _ticks(1)
	_expect(ends["owner"] == ["epoch_changed"], "an owner change cancels it")
	var gone: NetOperation = watch.call(_world.start_operation(0, node), "gone")
	_world.despawn(node)
	await _ticks(1)
	_expect(ends["gone"] == ["despawned"], "a despawn cancels it")
	client.leave()
	await _wait_until(func() -> bool: return not ends["slot"].is_empty(), 30)
	_expect(ends["slot"] == ["slot_left"], "the player leaving cancels it")
	var last: NetOperation = watch.call(_world.start_operation(), "last")
	_server.stop()
	var stopped := [owner, slot_ends, gone, last].all(func(operation: NetOperation) -> bool:
		return not operation.is_running())
	_expect(ends["last"] == ["session_ended"] and stopped, "the end of the session cancels it")
	_expect(let_go and held_running.get_ref() == null,
			"an operation that has ended lets go of its listeners, which may hold it")
	await _end()
