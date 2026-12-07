extends "res://tests/check_suite.gd"
## What network play needs from the character, without a network: the commands come out in order and give the same
## state again, and each given twice in a tick does what it does once; driven from outside
## (GroundCharacter.SimulationMode.MANUAL) the hero runs tick for tick as it does by itself; a state brought back with
## the ticks after it replayed gives every later state again, the path too; the floor contact comes back with a state;
## floating, a component of the tick, replays with it, and a teleport skips its rise; a state goes into bytes and back
## in each of its parts; a copy (SimulationMode.REPLICA) fed with the hero's states reports the same events.

## The scripted run: from the foot of the staircase east of the platform, a click on the platform, a sprint on the way,
## a jump on the platform, a run north to its edge with the ledge guard, a stop and a teleport back.
const START := Vector3(36, 0, 18)
const TOP := Vector3(26, 1.6, 18)
const TICKS := 220
## The tick whose state a replay starts from: on the stairs, sprinting.
const REPLAY_FROM := 40
## How far two states may differ: they come from the same arithmetic, so only rounding.
const TOLERANCE := 0.0001


func _checks() -> Array[Callable]:
	return [
		_check_commands,
		_check_commands_twice,
		_check_manual_as_automatic,
		_check_replay,
		_check_replayed_floor_signals,
		_check_floor_contact,
		_check_new_body,
		_check_hover_replay,
		_check_fall_override_order,
		_check_fall_order_bytes,
		_check_teleport_skips_rise,
		_check_state_bytes,
		_check_orientation_comparison,
		_check_replica,
		_check_replica_surface_and_monitor,
		_check_monitor_under_character,
		_check_ledge_replay,
	]


## Stationary continuation directions and model turns compare independently, with room for wire rounding and wrap.
func _check_orientation_comparison() -> void:
	var reference := MoverState.new()
	for property: StringName in [&"steer_direction", &"facing", &"heading"]:
		var changed := MoverState.new()
		changed.copy_from(reference)
		changed.set(property, Vector3.RIGHT)
		_expect(not changed.differs_from(reference).is_empty(),
				"a changed continuation %s is detected without a destination or movement" % property)
		changed.set(property, reference.get(property) + Vector3(0.00001, 0.0, 0.0))
		_expect(changed.differs_from(reference).is_empty(), "wire rounding of %s needs no correction" % property)
	var original := CharacterState.new()
	var turned := CharacterState.new()
	turned.model_yaw = PI * 0.5
	_expect(turned.differs_from(original, 0.01) == &"facing", "model orientation alone can require a correction")
	turned.model_yaw = TAU
	_expect(turned.differs_from(original, 0.01).is_empty(), "equivalent model angles across the wrap compare equal")
	turned.model_yaw = 0.00001
	_expect(turned.differs_from(original, 0.01).is_empty(), "wire rounding of model orientation needs no correction")


## Equal-priority fall sources keep their activation order through direct, copied and serialized replay states.
func _check_fall_override_order() -> void:
	for external_wins: bool in [true, false]:
		var body := load("res://gdscript/player/player.tscn").instantiate() as GroundCharacter
		body.position = Vector3(0, 100, 0)
		body.simulation_mode = GroundCharacter.SimulationMode.MANUAL
		var hover := body.get_node("Visual/Hover") as CharacterHover
		hover.enabled = false
		_tree.root.add_child(body)
		var source := RefCounted.new()
		var settings := FallSettings.new()
		settings.gravity_scale = 2.0
		if not external_wins:
			body.set_fall_override(source, settings)
		hover.enabled = true
		hover.snap()
		if external_wins:
			body.set_fall_override(source, settings)
		var saved := body.create_state()
		body.capture_state(saved)
		var copied := body.create_state()
		copied.copy_from(saved)
		var full_buffer := StreamPeerBuffer.new()
		saved.write(full_buffer, CharacterState.Part.FULL)
		full_buffer.seek(0)
		var decoded := body.create_state()
		_expect(decoded.read(full_buffer, CharacterState.Part.FULL), "a state with active fall sources decodes fully")
		var kept := body.create_state()
		kept.copy_from(saved)
		var owner_buffer := StreamPeerBuffer.new()
		saved.write(owner_buffer, CharacterState.Part.OWNER)
		owner_buffer.seek(0)
		_expect(kept.read(owner_buffer, CharacterState.Part.OWNER), "an owner state decodes over kept local history")
		body.simulate(DT)
		var next_velocity := body.velocity
		var states: Array[CharacterState] = [saved, copied, decoded, kept]
		for variant in states.size():
			if external_wins:
				hover.enabled = false
				hover.snap()
				if variant == 0:
					hover.enabled = true
					hover.snap()
			else:
				body.set_fall_override(source, null)
				body.set_fall_override(source, settings)
			body.restore_state(states[variant])
			# Configuration is restored by the game before replay; the component restores its saved rise itself.
			hover.enabled = true
			_expect((body.get_fall_settings() == settings) == external_wins,
					"state variant %d restores both equal-priority source orders" % variant)
			body.simulate(DT)
			_expect(body.velocity.is_equal_approx(next_velocity),
					"state variant %d repeats the same next fall velocity" % variant)
		var newer := RefCounted.new()
		var newer_fall := FallSettings.new()
		newer_fall.gravity_scale = 3.0
		body.set_fall_override(newer, newer_fall)
		body.restore_state(saved)
		_expect(body.get_fall_settings() == newer_fall,
				"a live source activated after the saved state keeps its newer activation")
		var weak_source: WeakRef = weakref(newer)
		var with_newer := body.create_state()
		body.capture_state(with_newer)
		newer = null
		body.restore_state(with_newer)
		_expect(weak_source.get_ref() == null and body.get_fall_settings() != newer_fall,
				"saved activation order neither keeps a source alive nor resurrects a freed source")
		body.queue_free()
		await _ticks(2)


## Full replay bytes retain complete local source ids, while network parts preserve the receiving peer's history.
func _check_fall_order_bytes() -> void:
	var state := CharacterState.new()
	state.fall_source_order = PackedInt64Array([1 << 40, -(1 << 45)])
	var buffer := StreamPeerBuffer.new()
	state.write(buffer, CharacterState.Part.FULL)
	var whole := buffer.data_array
	buffer.seek(0)
	var decoded := CharacterState.new()
	_expect(decoded.read(buffer, CharacterState.Part.FULL) and decoded.fall_source_order == state.fall_source_order,
			"whole replay bytes retain signed local source ids beyond 32 bits")
	var copy := CharacterState.new()
	copy.copy_from(state)
	copy.fall_source_order.append(1234)
	_expect(copy.fall_source_order.size() == 3 and state.fall_source_order.size() == 2,
			"a copied state's activation order can be edited without changing its source snapshot")
	var kept := CharacterState.new()
	kept.fall_source_order = PackedInt64Array([17, -19])
	buffer.clear()
	state.write(buffer, CharacterState.Part.OWNER)
	var owner_bytes := buffer.data_array
	buffer.seek(0)
	_expect(kept.read(buffer, CharacterState.Part.OWNER) and kept.fall_source_order == PackedInt64Array([17, -19])
			and kept.differs_from(state, 0.01).is_empty(),
			"owner bytes keep local source identity and do not compare another peer's object ids")
	buffer.clear()
	CharacterState.new().write(buffer, CharacterState.Part.OWNER)
	_expect(buffer.data_array == owner_bytes, "local fall source ids add no owner wire bytes")
	buffer.clear()
	state.write(buffer, CharacterState.Part.VISIBLE)
	buffer.seek(0)
	_expect(buffer.data_array.size() == 51 and kept.read(buffer, CharacterState.Part.VISIBLE)
			and kept.fall_source_order == PackedInt64Array([17, -19]),
			"visible bytes carry no fall source ids and leave local history intact")
	var count_at := whole.size() - 20
	for damage in 4:
		var bytes := whole.duplicate()
		match damage:
			0:
				bytes.resize(bytes.size() - 1)
			1:
				bytes.encode_u32(count_at, 0xffffffff)
			2:
				bytes.encode_s64(count_at + 12, state.fall_source_order[0])
			3:
				bytes.encode_s64(count_at + 4, 0)
		buffer.data_array = bytes
		_expect(not CharacterState.new().read(buffer, CharacterState.Part.FULL),
				"damaged activation-order bytes variant %d are refused before use" % damage)


## Floating is a component of the tick ([CharacterHover]): the hero jumps and turns floating on while it rises, so that
## it comes down by the hover's fall. Brought back to a state of the rise before that and replayed with floating set
## as it was in each tick, every later state comes out again, the rise of the hover too.
func _check_hover_replay() -> void:
	print("\n== floating in a replay")
	await _teleport(START)
	_hero.controls_enabled = false
	var hover: CharacterHover = _hero.hover
	var was_enabled := hover.enabled
	hover.enabled = false
	await _ticks(30)
	_player.simulation_mode = GroundCharacter.SimulationMode.MANUAL
	var states: Array[CharacterState] = []
	var floating: Array[bool] = []
	var fastest := 0.0
	for tick in 90:
		await _tree.physics_frame
		floating.append(tick >= 25 and tick < 70)
		hover.enabled = floating[tick]
		if tick == 20:
			_player.jump()
		_player.simulate(DT)
		states.append(_capture())
		if floating[tick]:
			fastest = maxf(fastest, -_player.velocity.y)
	var before := _capture()
	_player.restore_state(states[22])
	_block_signals(true)
	var differences := {}
	var worst := 0.0
	for tick in range(23, 90):
		hover.enabled = floating[tick]
		_player.simulate(DT)
		var state := _capture()
		_compare(states[tick], state, "", differences)
		worst = maxf(worst, states[tick].position.distance_to(state.position))
	_block_signals(false)
	_player.notify_replayed(before)
	_player.simulation_mode = GroundCharacter.SimulationMode.AUTOMATIC
	var risen: CharacterComponentState = states[60].components[0] if not states[60].components.is_empty() else null
	print("replayed 67 ticks: largest distance %.6f m, differing keys %s; the hover's state at tick 60 %s; the fastest "
			% [worst, differences.keys(), risen.to_dictionary() if risen != null else {}]
			+ "fall while floating %.2f m/s" % fastest)
	_expect(risen != null and risen.to_dictionary().floating, "the hover's rise is in the character's state")
	_expect(differences.is_empty() and worst <= TOLERANCE, "the replayed ticks give every state again, floating too")
	_expect(fastest > 1.0 and fastest < 2.01, "while floating the hero falls by the hover's fall")
	hover.enabled = was_enabled
	await _teleport(START)
	_hero.controls_enabled = true


## A teleport skips a rise under way ([method CharacterTickComponent.teleport]): five ticks after floating is turned on,
## the hero is teleported, and its model is at its full height at once. So is the model of a copy
## ([constant GroundCharacter.SimulationMode.REPLICA]) shown a state with one more teleport.
func _check_teleport_skips_rise() -> void:
	print("\n== a teleport skips the rise, of the hero and of a copy")
	await _teleport(START)
	_hero.controls_enabled = false
	var hover: CharacterHover = _hero.hover
	var was_enabled := hover.enabled
	hover.enabled = false
	await _ticks(40)
	hover.enabled = true
	await _ticks(5)
	var rising := hover.get_hover_height()
	_player.teleport(START + Vector3(0.0, 0.0, 1.0))
	var after := hover.get_hover_height()
	var share: float = _capture().components[0].to_dictionary().share
	var copy := (load("res://gdscript/player/player.tscn") as PackedScene).instantiate() as GroundCharacter
	copy.simulation_mode = GroundCharacter.SimulationMode.REPLICA
	# The copy stands where the hero stood: it must not push the hero, nor count as one.
	copy.collision_layer = 0
	copy.collision_mask = 0
	_levels.get_current_level().add_child(copy)
	var copy_hover := copy.get_node("Visual/Hover") as CharacterHover
	var state := _capture()
	copy.show_state(_shown(state), DT, true)
	copy_hover.enabled = true
	for tick in 5:
		await _tree.physics_frame
		copy.show_state(_shown(state), DT)
	var copy_rising := copy_hover.get_hover_height()
	state.teleports += 1
	copy.show_state(_shown(state), DT)
	var copy_after := copy_hover.get_hover_height()
	copy.queue_free()
	print("the hero's model %.3f m over the feet while rising, %.3f m right after the teleport (the rise at %.2f); the "
			% [rising, after, share] + "copy's %.3f m and %.3f m (height %.2f m)" % [copy_rising, copy_after, hover.height])
	var full := func(value: float) -> bool: return absf(value - hover.height) <= hover.bob_height + 0.005
	_expect(rising < 0.5 * hover.height and full.call(after) and share == 1.0,
			"a teleport puts the hero's rising model at its full height at once")
	_expect(copy_rising < 0.5 * hover.height and full.call(copy_after),
			"a teleport the copy shows puts its rising model at its full height at once")
	hover.enabled = was_enabled
	await _teleport(START)
	_hero.controls_enabled = true


## The commands of the mover and the jump come out of the character in the order they were given, and given again
## ([method GroundCharacter.apply_command]) they put the mover in the same state. A teleport is no command.
func _check_commands() -> void:
	print("\n== commands come out in order and give the same state again")
	await _teleport(START)
	_hero.controls_enabled = false
	var commands: Array = []
	var record := func(command: StringName, first: Vector3, second: Vector3) -> void:
		commands.append([command, first, second])
	var start := _capture()
	_player.command_given.connect(record)
	_mover.move_to(TOP)
	_mover.steer(Vector3.LEFT, Vector3.FORWARD)
	_mover.stop()
	_mover.move_to(TOP + Vector3(0, 0, 2))
	_mover.face(Vector3.BACK)
	_player.jump()
	var given := _capture()
	_player.teleport(START)
	_player.command_given.disconnect(record)
	var expected: Array = [[&"move_to", TOP, Vector3.ZERO], [&"steer", Vector3.LEFT, Vector3.FORWARD],
			[&"stop", Vector3.ZERO, Vector3.ZERO], [&"move_to", TOP + Vector3(0, 0, 2), Vector3.ZERO],
			[&"face", Vector3.BACK, Vector3.ZERO], [&"jump", Vector3.ZERO, Vector3.ZERO]]
	_player.restore_state(start)
	_player.set_replaying(true)
	for command: Array in commands:
		_player.apply_command(command[0], command[1], command[2])
	_player.set_replaying(false)
	var replayed := _capture()
	var differences := {}
	_compare(given, replayed, "", differences)
	print("commands %s; given again, differences %s" % [commands, differences.keys()])
	_expect(commands == expected, "the mover's commands and the jump come out in the order they were given")
	_expect(differences.is_empty(), "given again, the commands put the character and the mover in the same state")
	_player.restore_state(start)
	await _teleport(START)
	_hero.controls_enabled = true


## Each command given twice in one tick leads the character as given once: after a correction a network peer gives the
## commands of the tick under way once more ([method NetInputSource.give_again]). From a sprint to the west, each
## command given not at all, once and twice, then three ticks: once and twice give the same state, and not that without
## it.
func _check_commands_twice() -> void:
	print("\n== a command given twice in a tick does what it does once")
	await _teleport(START)
	_hero.controls_enabled = false
	_mover.steer(Vector3.LEFT)
	_player.sprint_requested = true
	await _ticks(20)
	_player.simulation_mode = GroundCharacter.SimulationMode.MANUAL
	var running := _capture()
	var commands: Array = [[&"jump", Vector3.ZERO, Vector3.ZERO], [&"move_to", TOP, Vector3.ZERO],
			[&"steer", Vector3.BACK, Vector3.LEFT], [&"stop", Vector3.ZERO, Vector3.ZERO],
			[&"halt", Vector3.ZERO, Vector3.ZERO], [&"face", Vector3.FORWARD, Vector3.ZERO]]
	var differing := {}
	for command: Array in commands:
		var states: Array[CharacterState] = []
		for times in [0, 1, 2]:
			_player.restore_state(running)
			_block_signals(true)
			for time in times:
				_player.apply_command(command[0], command[1], command[2])
			for tick in 3:
				_player.simulate(DT)
			_block_signals(false)
			states.append(_capture())
		var without := {}
		_compare(states[0], states[1], "", without)
		var twice := {}
		_compare(states[1], states[2], "", twice)
		if without.is_empty() or not twice.is_empty():
			differing[command[0]] = twice.keys() if without.size() > 0 else ["does nothing"]
	print("commands given twice that differ from once: %s" % [differing])
	_expect(differing.is_empty(), "each command given twice in a tick leads the character as given once")
	_player.simulation_mode = GroundCharacter.SimulationMode.AUTOMATIC
	_player.sprint_requested = false
	_player.restore_state(running)
	await _teleport(START)
	_hero.controls_enabled = true


## The same script of commands, once with the hero running its own tick and once driven from outside: every tick gives
## the same state, so a character driven by a network peer moves exactly as one in a game on one computer.
func _check_manual_as_automatic() -> void:
	print("\n== driven from outside, the hero runs as by itself")
	await _teleport(START)
	_hero.controls_enabled = false
	var start := _capture()
	var automatic := await _run_script(false, start)
	var manual := await _run_script(true, start)
	var differences := {}
	var worst := 0.0
	for tick in TICKS:
		_compare(automatic.states[tick], manual.states[tick], "", differences)
		worst = maxf(worst, automatic.states[tick].position.distance_to(manual.states[tick].position))
	var top: Vector3 = manual.states[TICKS - 1].position
	print("by itself and driven: largest distance %.6f m, differing keys %s; jumps %d, stairs %d, end %s" % [worst,
			differences.keys(), manual.states[TICKS - 1].jumps - start.jumps,
			manual.states[TICKS - 1].stairs - start.stairs, top.snapped(Vector3.ONE * 0.01)])
	_expect(differences.is_empty() and worst <= TOLERANCE, "every tick gives the same state both ways")
	_expect(manual.states[TICKS - 1].jumps > start.jumps and manual.states[TICKS - 1].stairs > start.stairs,
			"the script takes stairs and jumps")
	_player.restore_state(start)
	await _teleport(START)
	_hero.controls_enabled = true


## The state after tick [constant REPLAY_FROM] brought back, and the later ticks replayed in one physics frame with the
## recorded commands and the signals blocked: every state comes out as it was, the path too; then
## [method GroundCharacter.notify_replayed] reports only what differs from before the replay.
func _check_replay() -> void:
	print("\n== a replay from an earlier state gives every later state again")
	await _teleport(START)
	_hero.controls_enabled = false
	var start := _capture()
	var run := await _run_script(true, start)
	var states: Array[CharacterState] = run.states
	var frames: Array[Dictionary] = run.frames
	var before := _capture()
	var reported := []
	var on_state := func(state: GroundCharacter.State, _previous: GroundCharacter.State) -> void: reported.append(state)
	_player.state_changed.connect(on_state)
	await _tree.physics_frame
	_player.simulation_mode = GroundCharacter.SimulationMode.MANUAL
	_player.restore_state(states[REPLAY_FROM])
	_block_signals(true)
	var differences := {}
	var worst := 0.0
	for tick in range(REPLAY_FROM + 1, TICKS):
		_player.sprint_requested = frames[tick].sprint
		for command: Array in frames[tick].commands:
			_player.apply_command(command[0], command[1], command[2])
		_player.simulate(DT)
		var state := _capture()
		_compare(states[tick], state, "", differences)
		worst = maxf(worst, states[tick].position.distance_to(state.position))
	_block_signals(false)
	_player.simulation_mode = GroundCharacter.SimulationMode.AUTOMATIC
	_player.notify_replayed(before)
	var quiet := reported.is_empty()
	# Brought back to an earlier state without a replay, the character reports that state, if it differs.
	_player.restore_state(states[REPLAY_FROM])
	_player.notify_replayed(before)
	_player.state_changed.disconnect(on_state)
	var expected: Array = [] if states[REPLAY_FROM].state == before.state else [states[REPLAY_FROM].state]
	print("replayed %d ticks: largest distance %.6f m, differing keys %s; after the same end nothing reported %s, " % [
			TICKS - REPLAY_FROM - 1, worst, differences.keys(), quiet] + "after an earlier state %s" % [reported])
	_expect(differences.is_empty() and worst <= TOLERANCE, "the replayed ticks give every state again, the path too")
	_expect(quiet and reported == expected, "after a replay only a state that differs from before is reported")
	_player.restore_state(start)
	await _teleport(START)
	_hero.controls_enabled = true


## After a replay the floor contact is reported as it now is, so that every left_floor keeps its touched_floor: from the
## ground into the air with more jumps, a jump and leaving the ground; from the air onto the ground, touching it, with a
## landing only if there are more landings.
func _check_replayed_floor_signals() -> void:
	print("\n== the floor contact after a replay")
	await _teleport(START)
	_hero.controls_enabled = false
	var on_ground := _capture()
	_player.jump()
	for i in 12:
		await _tree.physics_frame
	var in_air := _capture()
	await _wait_until(func() -> bool: return _player.is_on_ground(), 120)
	var landed := _capture()
	var results := []
	for pair: Array in [[on_ground, in_air], [in_air, on_ground], [in_air, landed]]:
		var events := _listen(_player)
		# Put into the second state as by a replay, after the game had shown the first one.
		_player.restore_state(pair[1])
		_player.notify_replayed(pair[0])
		results.append(_counts(events).duplicate())
		_unlisten(events)
	print("into the air %s; back on the ground %s; landed %s" % results)
	_expect(results[0].jumped == 1 and results[0].left_floor == 1 and results[0].touched_floor == 0,
			"from the ground into the air: a jump and leaving the ground")
	_expect(results[1].touched_floor == 1 and results[1].landed == 0 and results[1].left_floor == 0,
			"from the air onto the ground: touching it, no landing without one")
	_expect(results[2].touched_floor == 1 and results[2].landed == 1, "onto the ground with a landing: both")
	await _teleport(START)
	_hero.controls_enabled = true


## A state on the ground brought back in the air, and one in the air brought back on the ground: the body's floor
## contact comes back with it, and the body stays exactly where the state put it.
func _check_floor_contact() -> void:
	print("\n== the floor contact comes back with a state")
	await _teleport(START)
	_hero.controls_enabled = false
	var on_ground := _capture()
	_player.jump()
	for i in 12:
		await _tree.physics_frame
	var in_air := _capture()
	var results := []
	for state: CharacterState in [on_ground, in_air, on_ground, in_air]:
		_player.restore_state(state)
		results.append([_player.is_on_floor(), _player.global_position.distance_to(state.position)])
	for i in 60:
		await _tree.physics_frame
	print("in the air after the jump: %s; brought back (on the floor, distance): %s" % [not in_air.on_floor, results])
	_expect(on_ground.on_floor and not in_air.on_floor, "the states differ in the floor contact")
	_expect(results[0][0] and not results[1][0] and results[2][0] and not results[3][0],
			"the floor contact comes back with each state")
	_expect(results.all(func(result: Array) -> bool: return result[1] < TOLERANCE),
			"the body stays where the state puts it")
	await _teleport(START)
	_hero.controls_enabled = true


## A character that has just entered the world takes a state of the hero and runs a tick at once, before a physics step
## has seen its body, as a player's game does when it begins to predict a new copy: in the air it falls as the hero
## does from that state, and on the ground it jumps as the hero does.
func _check_new_body() -> void:
	print("\n== a body new in the world runs its first tick as the hero")
	await _teleport(START)
	_hero.controls_enabled = false
	var on_ground := _capture()
	_player.jump()
	for i in 12:
		await _tree.physics_frame
	var in_air := _capture()
	var mode := _player.simulation_mode
	_player.simulation_mode = GroundCharacter.SimulationMode.MANUAL
	var results := []
	for jumping: bool in [false, true]:
		var start := on_ground if jumping else in_air
		await _tree.physics_frame
		var after: Array[CharacterState] = []
		for new: bool in [false, true]:
			var body := _player
			if new:
				body = (load("res://gdscript/player/player.tscn") as PackedScene).instantiate() as GroundCharacter
				body.simulation_mode = GroundCharacter.SimulationMode.MANUAL
				# The new body stands where the hero stands: neither pushes the other.
				body.collision_layer = 0
				body.collision_mask = _player.collision_mask & ~_player.collision_layer
				_levels.get_current_level().add_child(body)
			body.restore_state(start)
			if jumping:
				body.jump()
			body.simulate(DT)
			var state := body.create_state()
			body.capture_state(state)
			after.append(state)
			if new:
				body.free()
		results.append([after[0].velocity.y - start.velocity.y, after[1].velocity.y - start.velocity.y,
				after[0].position.distance_to(after[1].position)])
	_player.simulation_mode = mode
	print("vertical speed gained by the hero / the new body, and how far apart they end: in the air %s, jumping %s"
			% results)
	_expect(results[0][0] < 0.0 and absf(results[0][1] - results[0][0]) < TOLERANCE and results[0][2] < TOLERANCE,
			"in the air the new body falls as the hero does")
	_expect(results[1][0] > 1.0 and absf(results[1][1] - results[1][0]) < TOLERANCE and results[1][2] < TOLERANCE,
			"on the ground the new body jumps as the hero does")
	await _teleport(START)
	_hero.controls_enabled = true


## A copy of the hero ([constant GroundCharacter.SimulationMode.REPLICA]) fed with the hero's states tick by tick, as a
## network peer feeds it, reports what the hero reported: the jumps, leaving and touching the ground, the landings, the
## stairs, the steps, the sprint, the same changes of state and the teleport; it stands on the ground when the hero
## does.
func _check_replica() -> void:
	print("\n== a copy fed with the states reports the same events")
	await _teleport(START)
	_hero.controls_enabled = false
	var start := _capture()
	var hero_events := _listen(_player)
	var run := await _run_script(true, start)
	_player.teleport(START)
	await _tree.physics_frame
	var states: Array[CharacterState] = run.states.duplicate()
	states.append(_capture())
	_unlisten(hero_events)
	var copy := (load("res://gdscript/player/player.tscn") as PackedScene).instantiate() as GroundCharacter
	copy.simulation_mode = GroundCharacter.SimulationMode.REPLICA
	# The copy stands where the hero stood: it must not push the hero, nor count as one.
	copy.collision_layer = 0
	copy.collision_mask = 0
	_levels.get_current_level().add_child(copy)
	copy.show_state(_shown(start), DT)
	var copy_events := _listen(copy)
	var grounded_as_hero := true
	for state: CharacterState in states:
		await _tree.physics_frame
		copy.show_state(_shown(state), DT)
		grounded_as_hero = grounded_as_hero and copy.is_on_ground() == state.on_floor
	_unlisten(copy_events)
	var copied_at: Vector3 = copy.global_position
	copy.queue_free()
	var hero_counts := _counts(hero_events)
	var copy_counts := _counts(copy_events)
	print("hero %s, states %s\ncopy %s, states %s; on the ground with the hero %s" % [hero_counts,
			hero_events.states, copy_counts, copy_events.states, grounded_as_hero])
	_expect(hero_counts.jumped > 0 and hero_counts.stairs > 0 and hero_counts.teleported == 1,
			"the hero's run jumps, takes stairs and ends with a teleport")
	for key: String in ["jumped", "left_floor", "touched_floor", "landed", "stairs", "sprint", "teleported"]:
		_expect(copy_counts[key] == hero_counts[key], "the copy reports %s as often as the hero" % key)
	_expect(absi(copy_counts.stepped - hero_counts.stepped) <= 1, "the copy steps as the hero does, give or take one")
	_expect(copy_events.states == hero_events.states, "the copy goes through the same states")
	_expect(grounded_as_hero and copied_at.distance_to(START) < 0.01, "the copy stands on the ground when the hero does "
			+ "and ends where the hero was put")
	_player.restore_state(start)
	await _teleport(START)
	_hero.controls_enabled = true


## A network replica (SimulationMode.REPLICA) on the ramp reports its slope through get_ground_normal() and
## get_ground_angle() and in CharacterMonitor; given another character, the monitor stops listening to the old one.
func _check_replica_surface_and_monitor() -> void:
	print("\n== replica ground surface and the character monitor")
	var copy := (load("res://gdscript/player/player.tscn") as PackedScene).instantiate() as GroundCharacter
	copy.simulation_mode = GroundCharacter.SimulationMode.REPLICA
	copy.collision_layer = 0
	_levels.get_current_level().add_child(copy)
	var ramp_state := CharacterState.new()
	ramp_state.position = Vector3(19.0, 0.85, 18.0)
	ramp_state.on_floor = true
	ramp_state.state = GroundCharacter.State.IDLE
	copy.show_state(ramp_state, DT, true)
	var copy_angle := rad_to_deg(copy.get_ground_angle())
	var copy_surface := copy.get_ground_surface(copy.global_position, 0.5, 1.0)
	var monitor := CharacterMonitor.new()
	monitor.character = copy
	_main.add_child(monitor)
	var monitor_text := "\n".join(monitor.get_state_lines())
	# Given the player instead, the monitor stops listening to the copy and listens to the player, once.
	monitor.character = _player
	copy.jumped.emit()
	var after_copy_jump := monitor.get_event_lines().size()
	_player.jumped.emit()
	var after_player_jump := monitor.get_event_lines().size()
	monitor.queue_free()
	copy.queue_free()
	print("replica ramp angle %.1f°, surface collider %s, monitor line \"%s\"; monitor switch %d -> %d" % [
			copy_angle, copy_surface.collider if copy_surface != null else null,
			monitor_text.get_slice("\n", 4), after_copy_jump, after_player_jump])
	_expect(copy_angle > 12.0 and copy_angle < 18.0 and copy_surface != null and copy_surface.collider != null,
			"a REPLICA character reports the ramp slope and surface collider without move_and_slide")
	_expect(not monitor_text.contains("slope 0°") and monitor_text.contains("slope 1"),
			"CharacterMonitor shows the real slope for a REPLICA character")
	_expect(after_copy_jump == 0 and after_player_jump == 1,
			"reassigning CharacterMonitor.character switches its signal subscriptions cleanly")


## A monitor under its character with no character set watches its parent, connected once: no error when it enters the
## tree, and one event line for one signal.
func _check_monitor_under_character() -> void:
	print("\n== a character monitor under its character")
	var body := (load("res://gdscript/player/player.tscn") as PackedScene).instantiate() as GroundCharacter
	body.simulation_mode = GroundCharacter.SimulationMode.REPLICA
	body.collision_layer = 0
	var monitor := CharacterMonitor.new()
	body.add_child(monitor)
	var errors := _error_count()
	_levels.get_current_level().add_child(body)
	var new_errors := _error_count() - errors
	var watched := monitor.character == body
	var lines := monitor.get_event_lines().size()
	body.jumped.emit()
	var added := monitor.get_event_lines().size() - lines
	body.queue_free()
	print("watches its parent %s, new errors %d, event lines for one jump %d" % [watched, new_errors, added])
	_expect(watched and new_errors == 0 and added == 1,
			"a CharacterMonitor under its character watches it, connected once")


## The ledge guard after a restored state and replayed ticks, in the order of a network correction: a restored state
## brings no signal, and the guard tells nothing until it runs again; then only a change against what it told last
## comes. A replay that ends at the edge again tells nothing, one that reaches the edge after the guard let go tells it
## once.
func _check_ledge_replay() -> void:
	print("\n== the ledge guard after a restored state and a replay")
	var guard := _player.ledge_guard
	await _teleport(Vector3(25, 1.6, 17))
	_hero.controls_enabled = false
	await _tree.physics_frame
	_player.simulation_mode = GroundCharacter.SimulationMode.MANUAL
	var safe_state := _capture()
	_mover.steer(Vector3.FORWARD)
	var ticks := 0
	while not guard.is_constraining() and ticks < 120:
		_player.simulate(DT)
		ticks += 1
	for extra in 3:
		_player.simulate(DT)
	ticks += 3
	var held_back := guard.is_constraining()
	var at_edge := _capture()
	var events: Array[bool] = []
	var on_ledge := func(constraining: bool) -> void: events.append(constraining)
	guard.constraining_changed.connect(on_ledge)
	# A replay from the safe state that ends at the edge again.
	_player.set_replaying(true)
	_player.restore_state(safe_state)
	var unknown_after_restore := not guard.is_constraining()
	_mover.steer(Vector3.FORWARD)
	for tick in ticks:
		_player.simulate(DT)
	_player.set_replaying(false)
	_player.notify_replayed(at_edge)
	var same_end := events.duplicate()
	# The edge state brought back with no replayed tick, then one more tick at the edge.
	_player.set_replaying(true)
	_player.restore_state(at_edge)
	_player.set_replaying(false)
	_player.notify_replayed(at_edge)
	var no_tick := events.duplicate()
	_player.simulate(DT)
	var next_at_edge := events.duplicate()
	# The safe state brought back outside a replay, as a loaded game: quiet; the next tick, standing, lets go.
	_player.restore_state(safe_state)
	var restored_quietly := events == next_at_edge
	_player.simulate(DT)
	var away := events.duplicate()
	# A replay that reaches the edge again after the guard let go.
	var before_replay := _capture()
	_player.set_replaying(true)
	_player.restore_state(safe_state)
	_mover.steer(Vector3.FORWARD)
	for tick in ticks:
		_player.simulate(DT)
	_player.set_replaying(false)
	_player.notify_replayed(before_replay)
	var reached_again := events.duplicate()
	guard.constraining_changed.disconnect(on_ledge)
	_mover.stop()
	_player.simulation_mode = GroundCharacter.SimulationMode.AUTOMATIC
	await _teleport(START)
	_hero.controls_enabled = true
	print(("held back after %d ticks %s; told: replay to the same end %s, no tick %s, next tick at the edge %s, "
			+ "restored quietly %s, standing %s, replay reaching the edge %s") % [ticks, held_back, same_end, no_tick,
			next_at_edge, restored_quietly, away, reached_again])
	_expect(held_back, "the hero steered off the ledge is held back")
	_expect(unknown_after_restore and same_end.is_empty(),
			"a restored state brings no ledge signal, and a replay that ends at the edge again tells nothing")
	_expect(no_tick.is_empty() and next_at_edge.is_empty(),
			"with no replayed tick the guard tells nothing, and the next tick at the edge tells nothing either")
	_expect(restored_quietly and away == [false],
			"a state brought back outside a replay is quiet; the next tick away from the edge tells false once")
	_expect(reached_again == [false, true], "a replay that reaches the edge after the guard let go tells true once")


## Runs [constant TICKS] ticks of the script from [param start], a state of the hero: driven from outside
## ([param manual], the character in SimulationMode.MANUAL) or by itself. Returns the commands of every tick as they
## came out of the character with the sprint ([code]frames[/code]) and the state after every tick ([code]states[/code]).
func _run_script(manual: bool, start: CharacterState) -> Dictionary:
	var frames: Array[Dictionary] = []
	var states: Array[CharacterState] = []
	var commands: Array = []
	var record := func(command: StringName, first: Vector3, second: Vector3) -> void:
		commands.append([command, first, second])
	_player.command_given.connect(record)
	if manual:
		_player.simulation_mode = GroundCharacter.SimulationMode.MANUAL
	for tick in TICKS:
		await _tree.physics_frame
		if tick == 0:
			_player.restore_state(start)
		elif not manual:
			# The character ran its tick after the commands of the last one.
			states.append(_capture())
		_give_commands(tick)
		frames.append({commands = commands.duplicate(true), sprint = _player.sprint_requested})
		commands.clear()
		if manual:
			_player.simulate(DT)
			states.append(_capture())
	if not manual:
		await _tree.physics_frame
		states.append(_capture())
	_player.simulation_mode = GroundCharacter.SimulationMode.AUTOMATIC
	_player.command_given.disconnect(record)
	_player.sprint_requested = false
	return {frames = frames, states = states}


## The script, by tick.
func _give_commands(tick: int) -> void:
	_player.sprint_requested = tick >= 10 and tick < 60
	match tick:
		0:
			_mover.move_to(TOP)
		130:
			_player.jump()
		170:
			_mover.steer(Vector3.FORWARD)
		200:
			_mover.stop()


## The hero's state now, in a state of its own.
func _capture() -> CharacterState:
	var state := _player.create_state()
	_player.capture_state(state)
	return state


## What a network peer gives a copy from a state of [method GroundCharacter.capture_state]: its visible part, through
## bytes as over the network.
static func _shown(state: CharacterState) -> CharacterState:
	var buffer := StreamPeerBuffer.new()
	state.write(buffer, CharacterState.Part.VISIBLE)
	buffer.seek(0)
	var shown := CharacterState.new()
	shown.read(buffer, CharacterState.Part.VISIBLE)
	return shown


## A state goes into bytes and back: whole with the path; the part for the player who drives the character keeps the
## path read before while it leads to the same destination, and drops it for another one; the visible part carries
## what a copy shows. Bytes cut short or with a number that is not finite are refused.
func _check_state_bytes() -> void:
	print("\n== a state in bytes")
	await _teleport(START)
	_hero.controls_enabled = false
	_mover.move_to(TOP)
	for tick in 20:
		await _tree.physics_frame
	var running := _capture()
	var buffer := StreamPeerBuffer.new()
	running.write(buffer, CharacterState.Part.FULL)
	var whole := buffer.data_array
	buffer.seek(0)
	var back := _player.create_state()
	var whole_read := back.read(buffer, CharacterState.Part.FULL)
	var differences := {}
	_compare(running, back, "", differences)
	var path: PackedVector3Array = (running.drive as NavigationMoverDriveState).mover_state.path
	# The player's part over a state with the same destination keeps that state's path; over another one it is dropped.
	buffer.clear()
	running.write(buffer, CharacterState.Part.OWNER)
	var owner_size := buffer.data_array.size()
	var kept := _player.create_state()
	kept.copy_from(running)
	buffer.seek(0)
	var owner_read := kept.read(buffer, CharacterState.Part.OWNER)
	var kept_path: PackedVector3Array = (kept.drive as NavigationMoverDriveState).mover_state.path
	var elsewhere := _player.create_state()
	elsewhere.copy_from(running)
	(elsewhere.drive as NavigationMoverDriveState).mover_state.destination = TOP + Vector3(5, 0, 5)
	buffer.seek(0)
	elsewhere.read(buffer, CharacterState.Part.OWNER)
	var dropped := (elsewhere.drive as NavigationMoverDriveState).mover_state
	var shown := _shown(running)
	var damaged := whole.slice(0, whole.size() - 3)
	var cut_buffer := StreamPeerBuffer.new()
	cut_buffer.data_array = damaged
	var not_finite := whole.duplicate()
	not_finite.encode_float(0, NAN)
	var nan_buffer := StreamPeerBuffer.new()
	nan_buffer.data_array = not_finite
	var refused := not _player.create_state().read(cut_buffer, CharacterState.Part.FULL) \
			and not _player.create_state().read(nan_buffer, CharacterState.Part.FULL)
	print("whole %d bytes, read %s, differences %s, path %d points; the player's part %d bytes, path kept %s; " % [
			whole.size(), whole_read, differences.keys(), path.size(), owner_size, kept_path == path]
			+ "another destination: path %d points, searched anew %s; refused %s" % [dropped.path.size(),
			dropped.path_dirty, refused])
	_expect(whole_read and differences.is_empty() and not path.is_empty(), "a whole state comes back from its bytes, the "
			+ "path too")
	_expect(owner_read and owner_size < whole.size() and kept_path == path, "the part for the player who drives the "
			+ "character leaves the path out, and the player's path stays")
	_expect(dropped.path.is_empty() and dropped.path_dirty, "for another destination the path is dropped and searched "
			+ "anew")
	_expect(shown.position.is_equal_approx(running.position) and shown.jumps == running.jumps
			and shown.state == running.state and is_equal_approx(shown.model_yaw, running.model_yaw),
			"the visible part carries what a copy shows")
	_expect(refused, "bytes cut short or with a number that is not finite are refused")
	_mover.stop()
	await _teleport(START)
	_hero.controls_enabled = true


## Counts the signals of [param character] and keeps its states in order; [method _unlisten] lets go.
func _listen(character: GroundCharacter) -> Dictionary:
	var events := {character = character, counts = {}, states = [], connections = []}
	for name: String in ["jumped", "left_floor", "touched_floor", "landed", "stepped", "teleported"]:
		events.counts[name] = 0
	events.counts.stairs = 0
	events.counts.sprint = 0
	var count := func(name: String) -> void: events.counts[name] += 1
	var connections: Array = [
		[character.jumped, count.bind("jumped")],
		[character.left_floor, count.bind("left_floor")],
		[character.touched_floor, func(_speed: float) -> void: count.call("touched_floor")],
		[character.landed, func(_speed: float) -> void: count.call("landed")],
		[character.stepped, func(_sprinting: bool) -> void: count.call("stepped")],
		[character.teleported, count.bind("teleported")],
		[character.stair_taken, func(_height: float) -> void: count.call("stairs")],
		[character.sprint_changed, func(_sprinting: bool) -> void: count.call("sprint")],
		[character.state_changed, func(state: GroundCharacter.State, _previous: GroundCharacter.State) -> void:
			events.states.append(state)],
	]
	for connection: Array in connections:
		(connection[0] as Signal).connect(connection[1])
	events.connections = connections
	return events


func _unlisten(events: Dictionary) -> void:
	for connection: Array in events.connections:
		(connection[0] as Signal).disconnect(connection[1])
	# The functions keep the events they count: let go of them, or neither is freed.
	events.connections.clear()
	events.erase("character")


static func _counts(events: Dictionary) -> Dictionary:
	return events.counts


## Holds back the signals of the hero, its drive with the mover and its stamina, as a network peer does while it
## replays ticks ([method GroundCharacter.set_replaying]).
func _block_signals(blocked: bool) -> void:
	_player.set_replaying(blocked)


## Adds to [param differences] the keys (with [param prefix]) whose values differ between [param expected] and
## [param actual], states or their dictionaries, by more than [constant TOLERANCE].
static func _compare(expected: Variant, actual: Variant, prefix: String, differences: Dictionary) -> void:
	if expected is CharacterState:
		expected = (expected as CharacterState).to_dictionary()
	if actual is CharacterState:
		actual = (actual as CharacterState).to_dictionary()
	for key: String in expected:
		var a: Variant = expected[key]
		var b: Variant = actual.get(key)
		if a is Dictionary:
			_compare(a, b, prefix + key + ".", differences)
		elif not _same(a, b):
			differences[prefix + key] = [a, b]


static func _same(a: Variant, b: Variant) -> bool:
	if typeof(a) != typeof(b):
		return false
	match typeof(a):
		TYPE_FLOAT:
			# Equal first: INF - INF is NAN.
			return a == b or absf(a - b) <= TOLERANCE
		TYPE_VECTOR3:
			return (a as Vector3).distance_to(b) <= TOLERANCE
		TYPE_PACKED_VECTOR3_ARRAY:
			var left := a as PackedVector3Array
			var right := b as PackedVector3Array
			if left.size() != right.size():
				return false
			for i in left.size():
				if left[i].distance_to(right[i]) > TOLERANCE:
					return false
			return true
	return a == b
