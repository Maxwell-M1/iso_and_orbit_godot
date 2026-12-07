extends "res://tests/check_suite.gd"
## Seeded scenarios on the server's world: players join, leave and lose their connection, while random requests
## come, objects are freed and taken out of the tree by hand, levels are added, removed and freed, the server stops and
## starts again, and part of all this is done from inside notifications. Every tick the world's records agree with the
## tree, every object hears spawned and despawning at most once and in that order (and so do the observers), no apply
## round starts inside a notification and a stop from a notification ends the session in the same tick. After each
## seed no node is left outside the tree and no unexpected error came. A failing seed prints what led to it.

const Fixture := preload("res://tests/net_world_fixture.gd")
const Checks := preload("res://tests/net_world_checks.gd")
const SEEDS := 50
const TICKS := 240
const SERVER := "10.0.0.1"
const PORT := 7000
# How often a notification calls the world, the session or the tree back.
const CALLBACK_CHANCE := 0.12

var _rng := RandomNumberGenerator.new()
var _box: Node
var _network: LoopbackNetwork
var _server: NetSession
var _world: NetWorld
var _kinds: NetKinds
var _schemas: NetSchemaRegistry
var _clients: Array[NetSession] = []
var _next_address := 2
# Level roots made in this seed, and the levels made but not put into the tree yet.
var _level_roots: Array[Node] = []
var _waiting_levels: Array[Node] = []
# Networked nodes to pick from, the level objects among them, and nodes taken out of the tree by hand.
var _objects: Array[Node] = []
var _authored := {}
var _detached: Array[Node] = []
var _operations: Array[NetOperation] = []
# What each object heard, and what the observers heard of it: 1 spawned, 2 despawning; by instance id.
var _heard := {}
var _seen := {}
var _journal_read := 0
var _errors_read := 0
var _problems := PackedStringArray()
var _trace := PackedStringArray()
var _trace_at_problem := 0
var _tick := 0
var _stop_frame := -1
var _closed_frame := -1
var _restart_at := -1
var _in_callback := false


func _checks() -> Array[Callable]:
	return [_check_seeds]


func _check_seeds() -> void:
	print("\n== world: %d seeded scenarios of %d ticks" % [SEEDS, TICKS])
	var schema := NetSchema.of([^":on", ^":count"])
	schema.server_only = [^"Brain"]
	schema.spawned_method = &"net_spawned"
	schema.despawning_method = &"net_despawning"
	var item := NetSchema.of([^":count"], NetSchema.Visibility.OWNER)
	item.spawned_method = &"net_spawned"
	item.despawning_method = &"net_despawning"
	_kinds = NetKinds.new().add(&"thing", Checks._pack(Checks._thing("Thing")), schema) \
			.add(&"item", Checks._pack(Checks._thing("Item")), item)
	_schemas = NetSchemaRegistry.new().add_script(Fixture, schema)
	for seed in range(1, SEEDS + 1):
		await _run_seed(seed)
	Fixture.hook = Callable()


func _run_seed(seed: int) -> void:
	_rng.seed = seed
	_errors_read = _error_count()
	var orphans := {}
	for id: int in Node.get_orphan_node_ids():
		orphans[id] = true
	_begin_seed(seed)
	for tick in TICKS:
		await _tree.physics_frame
		_tick = tick
		_check_tick()
		if _server.get_state() == NetSession.State.SERVING:
			for action in _rng.randi_range(0, 3):
				if _server.get_state() == NetSession.State.SERVING:
					_act()
		elif tick >= _restart_at:
			_restart()
	if _server.get_state() == NetSession.State.SERVING:
		_server.stop()
	# The players' games end too, without waiting to hear of the stop: until then a new copy that waits for its display
	# tick is outside the tree.
	for client in _clients:
		client.leave()
	await _ticks(2)
	_read_journal()
	# What the game took out of the tree and never put back is the game's to free, like levels never added.
	for node: Node in _detached + _waiting_levels:
		if is_instance_valid(node) and not node.is_inside_tree():
			node.free()
	for id: int in Node.get_orphan_node_ids():
		if not orphans.has(id):
			_problem("left outside the tree after the stop: %s" % instance_from_id(id))
	_tree.call(&"take_expected_errors")
	_read_errors()
	Fixture.hook = Callable()
	_box.free()
	_box = null
	# The operations' lambdas hold this suite: a list kept after the seed would keep both alive.
	for list: Array in [_clients, _level_roots, _waiting_levels, _objects, _detached, _operations]:
		list.clear()
	_server = null
	_world = null
	_network = null
	await _ticks(2)
	if not _problems.is_empty():
		print("seed %d failed:\n  %s\noperations before the first problem:\n  %s" % [seed,
				"\n  ".join(_problems.slice(0, 20)),
				"\n  ".join(_trace.slice(maxi(_trace_at_problem - 60, 0), _trace_at_problem))])
	_expect(_problems.is_empty(), "seed %d: the invariants held" % seed)


func _begin_seed(seed: int) -> void:
	_box = Node.new()
	_box.name = &"NetWorldRandomChecks"
	_tree.root.add_child(_box)
	_network = LoopbackNetwork.new()
	_network.set_seed(seed)
	_network.latency_msec = _rng.randf_range(0.0, 40.0)
	_network.loss = _rng.randf_range(0.0, 0.03)
	_problems.clear()
	_trace.clear()
	_authored.clear()
	_heard.clear()
	_seen.clear()
	_next_address = 2
	_stop_frame = -1
	_closed_frame = -1
	_restart_at = -1
	Fixture.journal.clear()
	_journal_read = 0
	Fixture.hook = _on_callback
	_server = _session()
	_world = _server.world
	_world.object_spawned.connect(func(node: Node) -> void:
		_note(_seen, node.get_instance_id(), &"spawned", "the observers")
		_on_callback(null, &"object_spawned"))
	_world.object_despawning.connect(func(node: Node, _reason: StringName) -> void:
		_note(_seen, node.get_instance_id(), &"despawning", "the observers")
		_on_callback(null, &"object_despawning"))
	_world.space_activated.connect(func(_space: NetSpace) -> void: _on_callback(null, &"space_activated"))
	_server.closed.connect(func(_reason: NetSession.CloseReason) -> void: _closed_frame = Engine.get_physics_frames())
	_restart()
	for index in 2:
		_join()


func _session() -> NetSession:
	var session := NetSession.new()
	session.settings = Checks._fast_settings()
	session.kinds = _kinds
	session.schemas = _schemas
	_box.add_child(session)
	return session


# Starts the server, with every level in the tree as a space again.
func _restart() -> void:
	var transports: Array[NetTransport] = [_network.create_transport(SERVER, PORT)]
	if _server.start_server(transports) != OK:
		_problem("the server did not start")
		return
	_trace.append("%d: start" % _tick)
	_read_journal()
	var levels := _level_roots.filter(func(level: Variant) -> bool:
		return is_instance_valid(level) and (level as Node).is_inside_tree())
	_level_roots.clear()
	if levels.is_empty():
		_add_level(true)
		_add_level(true)
	for level: Node in levels:
		_register(level)


func _check_tick() -> void:
	_read_journal()
	_read_errors()
	if _server.get_state() == NetSession.State.SERVING:
		for problem in _world.check_records():
			_problem(problem)
	# A stop asked in this tick's first apply phase ends the session at the end of the tick, after this check.
	if _stop_frame >= 0 and _stop_frame < Engine.get_physics_frames():
		if _closed_frame != _stop_frame:
			_problem("a stop from a notification at frame %d ended the session at %d" % [_stop_frame, _closed_frame])
		_stop_frame = -1


func _read_journal() -> void:
	while _journal_read < Fixture.journal.size():
		var entry: Array = Fixture.journal[_journal_read]
		_note(_heard, entry[0], entry[1], "the object")
		_journal_read += 1


func _read_errors() -> void:
	for message: String in _tree.call(&"get_errors_since", _errors_read):
		_problem("unexpected error: " + message)
	_errors_read = _error_count()


# Spawned may come only first, despawning only after it, each once.
func _note(table: Dictionary, instance_id: int, what: StringName, who: String) -> void:
	var stage: int = table.get(instance_id, 0)
	var expected := 0 if what == &"spawned" else 1
	if stage != expected:
		_problem("%s of object %d heard %s after stage %d" % [who, instance_id, what, stage])
	table[instance_id] = expected + 1


func _problem(text: String) -> void:
	if _problems.is_empty():
		_trace_at_problem = _trace.size()
	_problems.append("tick %d: %s" % [_tick, text])


# --- Actions ---


func _act() -> void:
	var roll := _rng.randf()
	if roll < 0.25:
		_spawn()
	elif roll < 0.30:
		_spawn_item()
	elif roll < 0.42:
		_despawn(_pick())
	elif roll < 0.48:
		_change_owner()
	elif roll < 0.52:
		_control()
	elif roll < 0.58:
		_move()
	elif roll < 0.61:
		_free(_pick())
	elif roll < 0.64:
		_queue_free(_pick())
	elif roll < 0.68:
		_detach_or_return(null)
	elif roll < 0.71:
		_add_level(_rng.randf() < 0.5)
	elif roll < 0.73:
		_remove_space()
	elif roll < 0.74:
		_free_level(null)
	elif roll < 0.80:
		_operation()
	elif roll < 0.84:
		_join()
	elif roll < 0.87:
		_leave()
	elif roll < 0.89:
		_outage()
	elif roll < 0.895:
		_stop()
	elif not _waiting_levels.is_empty():
		var level: Node = _waiting_levels.pop_back()
		_trace.append("%d: level %s into the tree" % [_tick, level.name])
		_box.add_child(level)


# A notification calls back: the world, the session or the tree.
func _on_callback(object: Node, what: StringName) -> void:
	if _in_callback or _rng.randf() >= CALLBACK_CHANCE:
		return
	_in_callback = true
	_trace.append("%d: from %s of %s:" % [_tick, what, object.name if object != null else "-"])
	match _rng.randi_range(0, 9):
		0:
			if _rng.randf() < 0.3:
				_stop()
				_stop_frame = Engine.get_physics_frames()
		1:
			_spawn()
		2:
			_despawn(object if object != null and _rng.randf() < 0.5 else _pick())
		3:
			_change_owner()
		4:
			_move()
		5:
			_remove_space()
		6:
			_free(_pick_apart(object))
		7:
			_detach_or_return(object)
		8:
			_operation()
		9:
			_free_level(object)
	_in_callback = false


# A networked node of the world, or null.
func _pick() -> Node:
	var alive: Array[Node] = []
	for node in _objects:
		if is_instance_valid(node) and _world.get_id(node) != 0:
			alive.append(node)
	_objects = alive
	return alive[_rng.randi_range(0, alive.size() - 1)] if not alive.is_empty() else null


# A networked node that is neither [param object] nor holds it: one that may be freed while [param object] runs.
func _pick_apart(object: Node) -> Node:
	var node := _pick()
	if node == null or (object != null and (node == object or node.is_ancestor_of(object))):
		return null
	return node


func _level_spaces() -> Array[NetSpace]:
	var spaces: Array[NetSpace] = []
	if _server.get_state() == NetSession.State.SERVING:
		for space in _world.get_spaces():
			if not space.is_global() and space.state == NetSpace.State.ACTIVE:
				spaces.append(space)
	return spaces


func _slot() -> int:
	var slots := _server.get_slots()
	return 0 if slots.is_empty() or _rng.randf() < 0.3 else slots[_rng.randi_range(0, slots.size() - 1)].id


func _spawn() -> void:
	var spaces := _level_spaces()
	if spaces.is_empty():
		return
	var space := spaces[_rng.randi_range(0, spaces.size() - 1)]
	var at := Transform3D(Basis(), Vector3(_rng.randf_range(-5.0, 5.0), 0.0, _rng.randf_range(-5.0, 5.0)))
	var node := _world.spawn(&"thing", space, at, {^":count": _rng.randi_range(0, 9)}, _slot())
	if node != null:
		_objects.append(node)
		_trace.append("%d: spawn %s in %d" % [_tick, node.name, space.id])


func _spawn_item() -> void:
	var slot := _slot()
	if slot == 0 or _server.get_state() != NetSession.State.SERVING:
		return
	var node := _world.spawn(&"item", _world.global_space, Transform3D.IDENTITY, {}, slot)
	if node != null:
		_objects.append(node)
		_trace.append("%d: spawn item for %d" % [_tick, slot])


func _despawn(node: Node) -> void:
	if node != null and _world.get_id(node) != 0:
		_trace.append("%d: despawn %s" % [_tick, node.name])
		_world.despawn(node, &"random")


func _changeable() -> Node:
	var node := _pick()
	var id := _world.get_id(node)
	return node if node != null and (_world.find(id) != null or _world.find_pending(id) != null) else null


func _change_owner() -> void:
	var node := _changeable()
	if node != null:
		var slot := _slot()
		_trace.append("%d: owner of %s to %d" % [_tick, node.name, slot])
		_world.set_owner_slot(node, slot)


func _control() -> void:
	var node := _changeable()
	if node == null:
		return
	var on := _rng.randf() < 0.7 and _world.get_owner_slot(node) != 0
	# An owner change asked for in this tick may still take the owner away.
	_tree.call(&"expect_error", "has no owner")
	_trace.append("%d: control %s %s" % [_tick, node.name, on])
	_world.set_controlled(node, on)


func _move() -> void:
	var node := _changeable()
	var spaces := _level_spaces()
	# An object of a level stays in its level.
	if node == null or spaces.is_empty() or _world.get_space(node).is_global() \
			or _authored.has(node.get_instance_id()):
		return
	var space := spaces[_rng.randi_range(0, spaces.size() - 1)]
	# A removal asked for in this tick may take the space away first.
	_tree.call(&"expect_error", "the space is gone")
	_trace.append("%d: move %s to %d" % [_tick, node.name, space.id])
	_world.move_to_space(node, space, Transform3D(Basis(), Vector3(_rng.randf_range(-5.0, 5.0), 0.0, 0.0)))


# Frees [param node] by hand: each networked object in it that is not leaving gives a warning.
func _free(node: Node) -> void:
	if node == null:
		return
	for other in _objects:
		var id := _world.get_id(other) if is_instance_valid(other) else 0
		if id != 0 and (other == node or node.is_ancestor_of(other)) \
				and (_world.find(id) != null or _world.find_pending(id) != null):
			_tree.call(&"expect_error", "was freed without despawn()")
	_trace.append("%d: free %s" % [_tick, node.name])
	node.free()


func _queue_free(node: Node) -> void:
	if node != null:
		_trace.append("%d: queue_free %s" % [_tick, node.name])
		node.queue_free()


# Takes a networked node out of the tree, or puts one taken out back into its space.
func _detach_or_return(object: Node) -> void:
	for node in _detached:
		var space := _world.get_space(node) if is_instance_valid(node) else null
		if space != null and space.state == NetSpace.State.ACTIVE and not node.is_inside_tree() \
				and _rng.randf() < 0.5:
			_detached.erase(node)
			_trace.append("%d: return %s" % [_tick, node.name])
			space.root.add_child(node)
			return
	var picked := _pick_apart(object)
	if picked != null and picked.is_inside_tree() and not _world.get_space(picked).is_global():
		_trace.append("%d: take %s out of the tree" % [_tick, picked.name])
		picked.get_parent().remove_child(picked)
		_detached.append(picked)


func _add_level(into_tree: bool) -> void:
	var level := Checks._level("Level%d" % _level_roots.size())
	if _register(level) == null:
		level.free()
		return
	if into_tree:
		_box.add_child(level)
	else:
		_waiting_levels.append(level)


func _register(level: Node) -> NetSpace:
	var space := _world.add_space(level)
	if space != null:
		_level_roots.append(level)
		_trace.append("%d: add space %d for %s" % [_tick, space.id, level.name])
		# A new session is a new life for the level objects, those left in a removed level included: they hear spawned
		# again. A client's copies are new nodes in each session, and those of the old one may still hear their end.
		for path in space.paths:
			var node := level.get_node(path)
			_objects.append(node)
			_authored[node.get_instance_id()] = true
			_heard.erase(node.get_instance_id())
			_seen.erase(node.get_instance_id())
	return space


func _remove_space() -> void:
	var spaces := _level_spaces()
	if not spaces.is_empty():
		var space := spaces[_rng.randi_range(0, spaces.size() - 1)]
		_trace.append("%d: remove space %d" % [_tick, space.id])
		_world.remove_space(space)


func _free_level(object: Node) -> void:
	var levels := _level_roots.filter(func(level: Variant) -> bool:
		return is_instance_valid(level) and (object == null or not (level as Node).is_ancestor_of(object)))
	if levels.is_empty():
		return
	var level: Node = levels[_rng.randi_range(0, levels.size() - 1)]
	if _server.get_state() == NetSession.State.SERVING and _world.get_spaces().any(func(space: NetSpace) -> bool:
			return space.root == level):
		_tree.call(&"expect_error", "was freed without remove_space()")
	_trace.append("%d: free level %s" % [_tick, level.name])
	_waiting_levels.erase(level)
	level.free()


func _operation() -> void:
	if not _operations.is_empty() and _rng.randf() < 0.5:
		var operation: NetOperation = _operations.pop_back()
		if _rng.randf() < 0.7:
			operation.complete()
		else:
			operation.cancel()
		return
	# Only a running server's world starts one: a client's copy may hear its end after the server stopped.
	if _server.get_state() != NetSession.State.SERVING:
		return
	var node := _changeable() if _rng.randf() < 0.6 else null
	var operation := _world.start_operation(_slot(), node, _rng.randf_range(0.0, 1.0))
	if operation != null:
		operation.finished.connect(_on_callback.bind(null, &"finished"))
		operation.cancelled.connect(func(_reason: StringName) -> void: _on_callback(null, &"cancelled"))
		_operations.append(operation)


func _join() -> void:
	var client := _session()
	client.start_client(_network.create_transport("10.0.1.%d" % _next_address), SERVER, PORT, "Wanderer")
	_next_address += 1
	_clients.append(client)


func _leave() -> void:
	for client in _clients:
		if client.get_state() == NetSession.State.CONNECTED:
			_trace.append("%d: client %d leaves" % [_tick, client.get_slot_id()])
			client.leave()
			return


func _outage() -> void:
	if _next_address > 2:
		var address := "10.0.1.%d" % _rng.randi_range(2, _next_address - 1)
		_trace.append("%d: outage of %s" % [_tick, address])
		_network.outage(address, _rng.randf_range(300.0, 1500.0))


func _stop() -> void:
	if _server.get_state() == NetSession.State.SERVING:
		_trace.append("%d: stop" % _tick)
		_restart_at = _tick + _rng.randi_range(5, 20)
		_server.stop()
