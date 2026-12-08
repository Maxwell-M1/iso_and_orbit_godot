extends "res://tests/net_travel_checks.gd"
## Seeded travels of the demo's policy over a poor network. Players join, leave and come back, and their characters
## travel alone or as a group to the island, the meadow or a level that cannot come, while the server's loads and the
## players' hosts are held for a while, packets come late, twice or not at all, and a player's address goes silent.
## Levels players have left go, and the server takes away a level nobody is on, also one a player's game still loads.
## Every tick the records of every world agree with their trees, and each player's item, an object only its owner
## sees, hears its notifications in order. Every so often everything goes quiet. At its end each player's game is
## connected and shows the level the server has its character on, with no change under way and the character out of
## transit, and its copies are exactly what the player sees on the server: the characters on that level and the
## player's own item, kept through every travel. No unexpected error or warning comes, and no node is left outside the
## tree. A failing seed prints its operations.

const Checks := preload("res://tests/net_world_checks.gd")
const Fixture := preload("res://tests/net_world_fixture.gd")
const SEEDS := 30
const TICKS := 750
# Every PERIOD ticks the network and the game go quiet for QUIET ticks; at their end the games must agree.
const PERIOD := 250
const QUIET := 150
const MOST_GAMES := 3

var _rng := RandomNumberGenerator.new()
# The levels stay in the cache while the suite holds them: a load waits only while a check holds it.
var _scenes: Array[PackedScene] = []
var _faults := {}
# The games whose players the checks made leave, by the session's instance id; each player's item, by slot.
var _left := {}
var _items := {}
# How far each item is in its life: 1 spawned, 2 despawning; by instance id.
var _stages := {}
var _journal_read := 0
var _errors_read := 0
var _problems := PackedStringArray()
var _trace := PackedStringArray()
var _trace_at_problem := 0
var _tick := 0
# How many players' games the checks compared with the server after quiet periods in this seed.
var _agreements := 0
# A level the server takes away at a tick: [path, tick], or empty.
var _removal := []


func _checks() -> Array[Callable]:
	return [_check_seeds]


func _make_kinds() -> NetKinds:
	return super().add(&"item", Checks._pack(Checks._thing("Item")), Levels.Stream._schema(NetSchema.Visibility.OWNER))


func _check_seeds() -> void:
	print("\n== travels: %d seeded scenarios of %d ticks, at most %d players" % [SEEDS, TICKS, MOST_GAMES])
	for path: String in [ISLAND, MEADOW]:
		_scenes.append(load(path))
	for seed in range(1, SEEDS + 1):
		await _run_seed(seed)
	_scenes.clear()


func _run_seed(seed: int) -> void:
	_rng.seed = seed
	var orphans := {}
	for id: int in Node.get_orphan_node_ids():
		orphans[id] = true
	_problems.clear()
	_trace.clear()
	_agreements = 0
	_removal = []
	for list: Dictionary in [_left, _items, _stages]:
		list.clear()
	Fixture.journal.clear()
	_journal_read = 0
	await _begin("seed %d" % seed, _rng.randf() < 0.5, _rng.randf_range(0.0, 1.0))
	_errors_read = _error_count()
	_network.set_seed(seed)
	_network.latency_msec = _rng.randf_range(0.0, 60.0)
	_faults = {"jitter_msec": _rng.randf_range(0.0, 40.0), "loss": _rng.randf_range(0.0, 0.08),
			"duplicate": _rng.randf_range(0.0, 0.05), "burst_chance": _rng.randf_range(0.0, 0.01),
			"burst_msec": _rng.randf_range(50.0, 300.0)}
	_set_faults(true)
	for tick in TICKS:
		await _tree.physics_frame
		_tick = tick
		_check_tick()
		var phase := tick % PERIOD
		if phase < PERIOD - QUIET:
			if phase == 0 or _rng.randf() < 0.1:
				_act(phase == 0)
			if not _removal.is_empty() and _tick >= _removal[1]:
				_remove_level(_removal[0])
				_removal = []
		elif phase == PERIOD - QUIET:
			_trace.append("%d: quiet" % _tick)
			_set_faults(false)
			_level_set.set_process(true)
			for game in _games:
				game.host.set_process(true)
		elif phase == PERIOD - 1:
			_check_agreement()
			_set_faults(true)
	await _end()
	_read_journal()
	for id: int in Node.get_orphan_node_ids():
		if not orphans.has(id):
			_problem("left outside the tree after the end: %s" % instance_from_id(id))
	_tree.call(&"take_expected_errors")
	_read_errors()
	var counts := PackedStringArray()
	for part: String in [" joins", " travels to world", " travels to island", " travels to no_such", " leaves", " wait",
			" removes", ": item", ": outage"]:
		var count := 0
		for line in _trace:
			if part in line:
				count += 1
		counts.append("%s %d" % [part.trim_prefix(":").strip_edges(), count])
	print("seed %d: %s; players checked after quiet periods %d" % [seed, ", ".join(counts), _agreements])
	if not _problems.is_empty():
		print("seed %d failed:\n  %s\noperations before the first problem:\n  %s" % [seed,
				"\n  ".join(_problems.slice(0, 20)), "\n  ".join(_trace.slice(maxi(_trace_at_problem - 60, 0),
				_trace_at_problem))])
	_expect(_problems.is_empty(), "seed %d: the invariants held" % seed)


func _set_faults(on: bool) -> void:
	for fault: String in _faults:
		_network.set(fault, _faults[fault] if on else 0.0)
	if not on:
		for game in _games:
			_network.restore(game.address)


# --- Checks of every tick and after a quiet period ---


func _check_tick() -> void:
	_read_journal()
	_read_errors()
	for session: NetSession in [_server] + _games.map(func(game: Game) -> NetSession: return game.session):
		if session.get_state() in [NetSession.State.SERVING, NetSession.State.CONNECTED]:
			for problem in session.world.check_records():
				_problem("%s: %s" % [session.name, problem])
	for game in _games:
		if not game.failed.is_empty():
			_problem("%s cannot follow its player: %s" % [game.session.name, game.failed])
			game.failed.clear()


# Each player's game whose player the checks did not make leave is connected and shows its character's level, and
# its copies are exactly the objects its player sees on the server.
func _check_agreement() -> void:
	for game in _games:
		if _left.has(game.session.get_instance_id()):
			continue
		var walker := _character(game)
		if game.session.get_state() != NetSession.State.CONNECTED or walker == null:
			_problem("after a quiet period %s is %s (closed for %s), its character %s" % [game.session.name,
					NetSession.State.keys()[game.session.get_state()],
					NetSession.CloseReason.keys()[game.session.get_close_reason()], walker])
			continue
		if not _settled(game) or _shows(game) != _on(walker) or _world.is_in_transit(walker):
			_problem("%s shows %s (following %s, changing %s); its character is on %s, in transit %s" % [
					game.session.name, _shows(game), NetLevels.Following.keys()[game.follower.get_following()],
					game.host.is_changing(), _on(walker), _world.is_in_transit(walker)])
		_agreements += 1
		var slot_id := game.session.get_slot_id()
		var expected := {}
		for record: NetWorld.Record in _world._records.values():
			if record.state != NetWorld.Record.State.ACTIVE or record.detached:
				continue
			if record.space.is_global() and (record.owner == slot_id
					or record.schema.visibility == NetSchema.Visibility.ALL) \
					or record.space == _world.get_space(walker):
				expected[record.id] = record.label
		var actual := {}
		for record: NetWorld.Record in game.session.world._records.values():
			if record.state == NetWorld.Record.State.ACTIVE:
				actual[record.id] = record.label
		for id: int in expected:
			if not actual.has(id):
				_problem("%s has no copy of %s" % [game.session.name, expected[id]])
		for id: int in actual:
			if not expected.has(id):
				_problem("%s has %s, which its player does not see" % [game.session.name, actual[id]])


# An item hears spawned first and despawning last, each once, and whatever else between them.
func _read_journal() -> void:
	while _journal_read < Fixture.journal.size():
		var entry: Array = Fixture.journal[_journal_read]
		_journal_read += 1
		var stage: int = _stages.get(entry[0], 0)
		var expected := 0 if entry[1] == &"spawned" else 1
		if stage != expected:
			_problem("item %d heard %s %s at stage %d" % [entry[0], entry[1], entry[2], stage])
		if entry[1] == &"spawned" or entry[1] == &"despawning":
			_stages[entry[0]] = expected + 1


func _read_errors() -> void:
	for message: String in _tree.call(&"get_errors_since", _errors_read):
		_problem("unexpected error: " + message)
	_errors_read = _error_count()


func _problem(text: String) -> void:
	if _problems.is_empty():
		_trace_at_problem = _trace.size()
		# The sessions as they are at the seed's first problem.
		print("  first problem: tick %d: %s" % [_tick, text])
		_print_network()
	_problems.append("tick %d: %s" % [_tick, text])


# --- Actions ---


# A period starts with a player joining; then the actions come at random.
func _act(first: bool) -> void:
	var roll := 0.0 if first else _rng.randf()
	if roll < 0.12:
		_join_game()
	elif roll < 0.42:
		_travel()
	elif roll < 0.5:
		_leave_game()
	elif roll < 0.62:
		_hold()
	elif roll < 0.72:
		_outage()
	elif roll < 0.8:
		_remove_level()
	else:
		_give_item()


func _playing() -> Array[Game]:
	var playing: Array[Game] = []
	for game in _games:
		if game.session.get_state() not in [NetSession.State.IDLE, NetSession.State.CLOSED]:
			playing.append(game)
	return playing


# A player's game joins and follows its player; its character appears on the arrival level.
func _join_game() -> void:
	if _playing().size() >= MOST_GAMES:
		return
	var game := Game.new()
	game.address = "10.0.1.%d" % (_games.size() + 1)
	game.session = _session("Player%d" % _games.size())
	_games.append(game)
	_follow(game)
	_trace.append("%d: %s joins" % [_tick, game.session.name])
	game.session.state_changed.connect(func(state: NetSession.State) -> void:
		_trace.append("%d: %s is %s" % [_tick, game.session.name, NetSession.State.keys()[state]]))
	game.session.start_client(_network.create_transport(game.address), SERVER, PORT, game.session.name)


# A player's character travels: to the island, the meadow, or a level that cannot come.
func _travel() -> void:
	var walkers: Array[Node] = []
	for game in _playing():
		if _character(game) != null:
			walkers.append(_character(game))
	if walkers.is_empty():
		return
	var walker := walkers[_rng.randi_range(0, walkers.size() - 1)]
	var roll := _rng.randf()
	var target := MISSING if roll < 0.08 else (ISLAND if roll < 0.54 else MEADOW)
	_trace.append("%d: %s %d travels to %s" % [_tick, walker.name, _world.get_id(walker), target.get_file()])
	_policy.travel(walker, target)
	# At times the server takes the target away a little later, while the travellers are in transit, or their games load
	# it.
	if target != MISSING and _rng.randf() < 0.3:
		_removal = [target, _tick + _rng.randi_range(1, 20)]


func _leave_game() -> void:
	var connected := _playing().filter(func(game: Game) -> bool:
		return game.session.get_state() == NetSession.State.CONNECTED)
	if connected.is_empty():
		return
	var game: Game = connected[_rng.randi_range(0, connected.size() - 1)]
	_left[game.session.get_instance_id()] = true
	_trace.append("%d: %s leaves" % [_tick, game.session.name])
	game.session.leave()


# The server's loads, or a player's host, wait, or go on.
func _hold() -> void:
	var playing := _playing()
	if _rng.randf() < 0.5 or playing.is_empty():
		_level_set.set_process(not _level_set.is_processing())
		_trace.append("%d: the server's loads %s" % [_tick, "go on" if _level_set.is_processing() else "wait"])
		return
	var game: Game = playing[_rng.randi_range(0, playing.size() - 1)]
	game.host.set_process(not game.host.is_processing())
	_trace.append("%d: the host of %s %s" % [_tick, game.session.name,
			"goes on" if game.host.is_processing() else "waits"])


func _outage() -> void:
	var playing := _playing()
	if playing.is_empty():
		return
	var game: Game = playing[_rng.randi_range(0, playing.size() - 1)]
	var direction: LoopbackNetwork.Direction = [LoopbackNetwork.Direction.BOTH, LoopbackNetwork.Direction.IN,
			LoopbackNetwork.Direction.OUT][_rng.randi_range(0, 2)]
	var duration := _rng.randf_range(100.0, 800.0)
	_trace.append("%d: outage of %s %d ms, direction %d" % [_tick, game.session.name, duration, direction])
	_network.outage(game.address, duration, direction)


# The server takes away a level no player's character is on, other than the arrival level: the one of [param path],
# or one at random.
func _remove_level(path := "") -> void:
	for level in _level_set.get_levels():
		if level == _policy.get_arrival_level() or not path.is_empty() and level.scene_file_path != path:
			continue
		var space := _net_levels.get_space(level)
		var taken := _playing().any(func(game: Game) -> bool:
			return _character(game) != null and _world.get_space(_character(game)) == space)
		if not taken and (not path.is_empty() or _rng.randf() < 0.5):
			_trace.append("%d: the server removes %s" % [_tick, level.scene_file_path.get_file()])
			_net_levels.remove_level(level)
			return


# A connected player without an item gets one in the global space, an object only its owner sees.
func _give_item() -> void:
	for game in _playing():
		var slot_id := game.session.get_slot_id()
		var item: Node = _items.get(slot_id)
		if game.session.get_state() != NetSession.State.CONNECTED or slot_id == 0 \
				or is_instance_valid(item) and _world.get_id(item) != 0:
			continue
		item = _world.spawn(&"item", _world.global_space, Transform3D(), {}, slot_id)
		_items[slot_id] = item
		_trace.append("%d: item %d for %s" % [_tick, _world.get_id(item), game.session.name])
		return
