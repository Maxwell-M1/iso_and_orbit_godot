extends "res://tests/net_character_checks.gd"
## A player's character predicted in its player's game ([NetPredictor], [member GroundCharacterNetCodec.predict]): the
## game runs its walker at once by the player's input, and the server's states correct it. Without lag, also over real
## ENet, and with latency, jitter and losses, nothing is corrected; a wall only the server has corrects it, and its
## model glides; a steer and a jump in the tick of a correction are kept and run once, and a correction in the rise of
## floating runs the rise as the server did; frames that come to the server twice run once; after a short pause of the
## player's packets and after a delay longer than the frames kept, one push gives one correction. On a moving lift the
## walker is not predicted and keeps to the lift's copy; off it the prediction comes back. After a long outage of the
## player's packets, a teleport its game does not hear and a turn lost for good, the player's game takes the server's
## state; a walker handed to the player is predicted. A walker in transit runs stopped on the server, which drops its
## frames, and its player's game shows it as the server's; once the flag goes it is predicted again. The setup is the
## character checks'.

## How far the checks push the server's walker aside, m.
const PUSH := Vector3(0.0, 0.0, 0.05)
## The lift's top above its place and how high it rises, m; in how many ticks it goes up and down again.
const LIFT_TOP := 0.2
const RISE := 1.2
const RIDE_TICKS := 180


func _init() -> void:
	_predict = true


func _checks() -> Array[Callable]:
	return [_check_prediction, _check_over_enet, _check_lag, _check_server_wall, _check_steer_in_correction,
			_check_jump_in_correction, _check_rise_in_correction, _check_frames_twice, _check_pause_and_long_delay,
			_check_moving_lift, _check_long_outage, _check_teleport_unheard, _check_lost_turn, _check_handed_over,
			_check_in_transit]


# --- Setup ---


# The sessions know the command that turns floating on or off, as a game's would: the player's game turns its walker's
# floating at once and asks the server to do it right after the same frame.
func _session(session_name: String, kinds: NetKinds, schemas: NetSchemaRegistry,
		settings: NetSessionSettings) -> NetSession:
	var session := super(session_name, kinds, schemas, settings)
	session.register_command(&"float", [TYPE_BOOL], _on_float)
	return session


func _on_float(_slot: PlayerSlot, object: Node, on: bool) -> void:
	(object.get_node(^"Visual/Hover") as CharacterHover).enabled = on


# The kinds have a lift too: a platform 3 m wide, LIFT_TOP high, whose place goes to the players' games.
func _kinds(walker: NetSchema) -> NetKinds:
	var lift := AnimatableBody3D.new()
	lift.name = &"Lift"
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(3.0, LIFT_TOP, 3.0)
	shape.shape = box
	shape.position.y = LIFT_TOP / 2.0
	lift.add_child(shape)
	var schema := NetSchema.of([^":position"], NetSchema.Visibility.SPACE)
	schema.properties[0].display = NetProperty.Display.LINEAR
	return super(walker).add(&"lift", Checks._pack(lift), schema)


# The player's walker at [param at] once its game predicts it: [the server's walker, the player's, its prediction];
# empty, with a failed expectation, if the prediction does not begin.
func _predicted_walker(at := WALKER_AT) -> Array:
	(_island.find_child("IslandPatrol", true, false) as PatrolActor).controller.stop()
	var pair: Array = await _player_walker(at)
	var own := pair[1] as GroundCharacter
	await _wait_until(func() -> bool: return own != null and _copies.get_role(own) == NetWorld.Role.PREDICTED, 120)
	var predictor: NetPredictor = _copies._client_stream.get_predictor(_world.get_id(pair[0])) if own != null else null
	if own == null or predictor == null or predictor.epoch < 0:
		_expect(false, "the player's game predicts its walker")
		return []
	return [pair[0], own, predictor]


# Pushes the server's walker aside and returns how many ticks later its player's game corrects it; −1 if it does not
# within a second.
func _correction_delay(walker: GroundCharacter, predictor: NetPredictor) -> int:
	var corrections := predictor.corrections
	walker.global_position += PUSH
	for tick in 60:
		await _tree.physics_frame
		if predictor.corrections > corrections:
			return tick + 1
	return -1


# --- Checks ---


func _check_prediction() -> void:
	await _begin("without lag the player's game runs its walker at once, and the server's ends where it does")
	_network.latency_msec = 0.0
	var walker_own: Array = await _predicted_walker()
	if walker_own.is_empty():
		await _end()
		return
	var walker: GroundCharacter = walker_own[0]
	var own: GroundCharacter = walker_own[1]
	var predictor: NetPredictor = walker_own[2]
	var start := own.global_position
	own.sprint_requested = true
	own.apply_command(&"steer", Vector3.RIGHT, Vector3.ZERO)
	# The player's game ran the tick of the frame; the server has the frame and runs it in this tick.
	await _tree.physics_frame
	var at_once := own.global_position.distance_to(start)
	var server_waits := walker.global_position.distance_to(start)
	await _ticks(60)
	own.sprint_requested = false
	own.apply_command(&"halt")
	await _ticks(60)
	var apart := own.global_position.distance_to(walker.global_position)
	print("after one tick the player's walker moved %.3f m, the server's %.3f m; it ran %.2f m;"
			% [at_once, server_waits, walker.global_position.x - start.x]
			+ " %.5f m apart at the end; corrections %d" % [apart, predictor.corrections])
	_expect(own.simulation_mode == GroundCharacter.SimulationMode.MANUAL
			and _copies.get_role(own) == NetWorld.Role.PREDICTED, "the player's game runs its walker's ticks")
	_expect(at_once > 0.0 and server_waits < 0.001, "it runs the walker at once, before the server has the frame")
	_expect(walker.global_position.x - start.x > 3.0 and apart < 0.001,
			"the server's walker ends where the player's game has it")
	_expect(predictor.corrections == 0, "without lag nothing is corrected")
	await _end()


# The same over real ENet, as between two computers on one network.
func _check_over_enet() -> void:
	_enet = true
	await _check_prediction()
	_enet = false


func _check_lag() -> void:
	await _begin("with latency, jitter and losses the walker runs, sprints, jumps and turns; nothing is corrected",
			_patient_settings())
	var walker_own: Array = await _predicted_walker()
	if walker_own.is_empty():
		await _end()
		return
	var walker: GroundCharacter = walker_own[0]
	var own: GroundCharacter = walker_own[1]
	var predictor: NetPredictor = walker_own[2]
	_network.set_seed(7)
	_network.latency_msec = 80.0
	_network.jitter_msec = 40.0
	_network.loss = 1.0 / 7.0
	var server_jumps := _jumps(walker)
	var own_jumps := _jumps(own)
	var waiting := 0
	own.apply_command(&"steer", Vector3.RIGHT, Vector3.ZERO)
	for tick in 150:
		await _tree.physics_frame
		own.sprint_requested = tick > 20 and tick < 80
		if tick == 50:
			own.jump()
		if tick == 100:
			own.apply_command(&"steer", Vector3.BACK, Vector3.ZERO)
		if tick == 120:
			own.apply_command(&"move_to", WALKER_AT, Vector3.ZERO)
		waiting = maxi(waiting, predictor.frames.size())
	_network.latency_msec = 30.0
	_network.jitter_msec = 0.0
	_network.loss = 0.0
	await _ticks(120)
	var apart := own.global_position.distance_to(walker.global_position)
	print("corrections %d (%s); frames unanswered up to %d; jumps %d / %d; %.5f m apart, back %.2f m from the start"
			% [predictor.corrections, predictor.last_reason, waiting, own_jumps[0], server_jumps[0], apart,
			walker.global_position.distance_to(WALKER_AT)])
	_expect(predictor.corrections == 0, "the same frames give the same ticks: nothing is corrected")
	_expect(waiting >= 5, "the latency shows: frames wait for the server's answer")
	_expect(own_jumps[0] == 1 and server_jumps[0] == 1, "the walker jumps once, in its player's game and on the server")
	_expect(apart < 0.001 and walker.global_position.distance_to(WALKER_AT) < 0.5,
			"the walker ends in the same place in its player's game and on the server")
	await _end()


func _check_server_wall() -> void:
	await _begin("a wall only the server has stops the walker: its player's game is corrected, and the model glides")
	var walker_own: Array = await _predicted_walker()
	if walker_own.is_empty():
		await _end()
		return
	var walker: GroundCharacter = walker_own[0]
	var own: GroundCharacter = walker_own[1]
	var predictor: NetPredictor = walker_own[2]
	var wall := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(0.4, 2.0, 4.0)
	shape.shape = box
	wall.add_child(shape)
	wall.position = WALKER_AT + Vector3(2.0, 1.0, 0.0)
	_island.add_child(wall)
	await _ticks(2)
	var model := own.visual
	var largest_model := 0.0
	var largest_body := 0.0
	var last_model := model.global_position
	var last_body := own.global_position
	own.apply_command(&"steer", Vector3.RIGHT, Vector3.ZERO)
	for tick in 180:
		await _tree.physics_frame
		# Pressed against the wall the prediction stays ahead of the server by the frames on the way; stopped, it does
		# not.
		if tick == 120:
			own.apply_command(&"stop")
		largest_model = maxf(largest_model, model.global_position.distance_to(last_model))
		largest_body = maxf(largest_body, own.global_position.distance_to(last_body))
		last_model = model.global_position
		last_body = own.global_position
	var apart := own.global_position.distance_to(walker.global_position)
	print("the server's walker stopped at x %.2f; corrections %d (%s), the last %.3f m; per tick the body moved up to"
			% [walker.global_position.x, predictor.corrections, predictor.last_reason, predictor.last_error]
			+ " %.3f m, the model up to %.3f m; %.5f m apart at the end" % [largest_body, largest_model, apart])
	_expect(walker.global_position.x < wall.position.x - 0.2 and apart < 0.01,
			"the server stops the walker at the wall, and its player's game, stopped, ends where the server has it")
	_expect(predictor.corrections > 0, "the player's game is corrected")
	var facts := _client.get_debug_facts()
	_expect(facts.corrections == predictor.corrections and facts.last_correction_m == snappedf(predictor.last_error,
			0.001) and Array(_client.get_debug_log()).any(func(line: String) -> bool:
				return line.contains("corrected by")), "the debug facts and the log count the corrections")
	_expect(largest_model < 12.0 * DT and predictor.offset.length() < 0.001,
			"the model glides to the corrected place instead of jumping, and comes back onto the walker")
	await _end()


func _check_steer_in_correction() -> void:
	await _begin("the walker steers every tick with a latency, and the server's is pushed once: one correction")
	var walker_own: Array = await _predicted_walker()
	if walker_own.is_empty():
		await _end()
		return
	var walker: GroundCharacter = walker_own[0]
	var own: GroundCharacter = walker_own[1]
	var predictor: NetPredictor = walker_own[2]
	_network.latency_msec = 50.0
	var corrections := predictor.corrections
	# Between the ticks the direction turns, as a held mouse button turns it: west, curving north. Whatever tick the
	# correction comes in, the steer of that tick is given before it, and must stay.
	var angle := PI
	for frame in 160:
		await _tree.process_frame
		angle += 3.0 * DT
		own.apply_command(&"steer", Vector3(cos(angle), 0.0, sin(angle)), Vector3.ZERO)
		if frame == 40:
			walker.global_position += PUSH
	own.apply_command(&"stop")
	await _ticks(60)
	var apart := own.global_position.distance_to(walker.global_position)
	print("corrections after one push: %d (%s); %.5f m apart at the end" % [predictor.corrections - corrections,
			predictor.last_reason, apart])
	_expect(predictor.corrections - corrections == 1 and apart < 0.001,
			"one push, one correction: the steer of the correction's tick is kept, and runs once")
	await _end()


func _check_jump_in_correction() -> void:
	await _begin("a jump given in the tick of a correction: the player's game jumps at once, once, as the server does")
	var walker_own: Array = await _predicted_walker()
	if walker_own.is_empty():
		await _end()
		return
	var walker: GroundCharacter = walker_own[0]
	var own: GroundCharacter = walker_own[1]
	var predictor: NetPredictor = walker_own[2]
	var delay: int = await _correction_delay(walker, predictor)
	await _ticks(30)
	var corrections := predictor.corrections
	var server_jumps := _jumps(walker)
	var own_jumps := _jumps(own)
	walker.global_position += PUSH
	await _ticks(maxi(delay - 1, 0))
	# Between the ticks, right before the tick that brings the server's state with the push.
	await _tree.process_frame
	own.jump()
	var in_tick := false
	var air := [-1, -1]
	for tick in 60:
		await _tree.physics_frame
		if tick == 0:
			in_tick = predictor.corrections == corrections + 1
		if air[0] < 0 and not own.is_on_ground():
			air[0] = tick
		if air[1] < 0 and not walker.is_on_ground():
			air[1] = tick
	await _ticks(30)
	var apart := own.global_position.distance_to(walker.global_position)
	print("a correction %d ticks after a push; in the jump's tick %s; corrections %d; in the air in the player's game"
			% [delay, in_tick, predictor.corrections - corrections] + " at tick %d, on the server at %d; jumps %d / %d;"
			% [air[0], air[1], own_jumps[0], server_jumps[0]] + " %.5f m apart" % apart)
	_expect(delay > 0 and in_tick and predictor.corrections - corrections == 1,
			"the correction comes in the tick of the jump, and no other follows")
	_expect(own_jumps[0] == 1 and server_jumps[0] == 1 and air[0] >= 0 and air[0] <= air[1] and apart < 0.001,
			"the player's game jumps at once, before the server, and once; the server jumps once too")
	await _end()


func _check_rise_in_correction() -> void:
	await _begin("floating turned on by a command; a correction in its rise runs the rise as the server did")
	var walker_own: Array = await _predicted_walker()
	if walker_own.is_empty():
		await _end()
		return
	var walker: GroundCharacter = walker_own[0]
	var own: GroundCharacter = walker_own[1]
	var predictor: NetPredictor = walker_own[2]
	var hover := own.get_node(^"Visual/Hover") as CharacterHover
	var server_hover := walker.get_node(^"Visual/Hover") as CharacterHover
	_network.latency_msec = 100.0
	own.apply_command(&"steer", Vector3.RIGHT, Vector3.ZERO)
	await _ticks(30)
	var corrections := predictor.corrections
	await _tree.process_frame
	hover.enabled = true
	_client.send_command(&"float", [true], own)
	await _wait_until(func() -> bool: return server_hover.enabled, 60)
	# Three ticks into the server's rise, of the 30 it takes.
	await _ticks(3)
	walker.global_position += PUSH
	await _ticks(60)
	own.apply_command(&"stop")
	await _ticks(60)
	var apart := own.global_position.distance_to(walker.global_position)
	print("corrections %d (%s); floating %s / %s; %.5f m apart" % [predictor.corrections - corrections,
			predictor.last_reason, hover.is_floating(), server_hover.is_floating(), apart])
	_expect(predictor.corrections - corrections == 1 and hover.is_floating() and server_hover.is_floating()
			and apart < 0.001, "one push, one correction: the replay runs the rise as the server did")
	await _end()


func _check_frames_twice() -> void:
	await _begin("frames that come to the server twice run once: no correction")
	var walker_own: Array = await _predicted_walker()
	if walker_own.is_empty():
		await _end()
		return
	var walker: GroundCharacter = walker_own[0]
	var own: GroundCharacter = walker_own[1]
	var predictor: NetPredictor = walker_own[2]
	var slot := _server.find_slot(_client.get_slot_id())
	var record: NetWorld.Record = _world._records.get(_world.get_id(walker))
	_network.latency_msec = 100.0
	await _ticks(10)
	own.apply_command(&"steer", Vector3.RIGHT, Vector3.ZERO)
	await _ticks(20)
	# The frames the server has not acknowledged, as the client's next packet carries them, given to the server now.
	var numbers: Array[int] = []
	var frames: Array[PackedByteArray] = []
	for frame: NetClientStream.FrameOut in _copies._client_stream._window:
		numbers.append(frame.number)
		frames.append(frame.data)
	_world._server_stream._take_frames(slot, record.id, record.epoch, numbers, frames)
	_network.latency_msec = 30.0
	await _ticks(30)
	own.apply_command(&"stop")
	await _ticks(60)
	var apart := own.global_position.distance_to(walker.global_position)
	print("%d frames given to the server again; corrections %d; %.5f m apart" % [numbers.size(),
			predictor.corrections, apart])
	# A round trip of 0.2 s holds several frames at any rate of ticks.
	_expect(numbers.size() > Engine.physics_ticks_per_second / 10 and predictor.corrections == 0 and apart < 0.001,
			"frames given again are not applied twice: no correction, and the walkers end in one place")
	await _end()


func _check_pause_and_long_delay() -> void:
	await _begin("after a pause shorter than the round trip, and after a delay longer than the frames kept, one push"
			+ " gives one correction")
	var walker_own: Array = await _predicted_walker()
	if walker_own.is_empty():
		await _end()
		return
	var walker: GroundCharacter = walker_own[0]
	var own: GroundCharacter = walker_own[1]
	var predictor: NetPredictor = walker_own[2]
	_network.latency_msec = 100.0
	await _ticks(30)
	var corrections := predictor.corrections
	# Two ticks of the player's packets lost.
	_network.outage(CLIENT, 2000.0 / Engine.physics_ticks_per_second, LoopbackNetwork.Direction.OUT)
	await _ticks(60)
	walker.global_position += PUSH
	await _ticks(60)
	var after_pause := predictor.corrections - corrections
	var start := own.global_position
	own.apply_command(&"steer", Vector3.FORWARD, Vector3.ZERO)
	await _ticks(10)
	var moved := own.global_position.distance_to(start)
	own.apply_command(&"stop")
	await _ticks(60)
	# A delay longer than the frames kept: the answers name frames kept no more, and the walker takes the server's
	# states; once the delay is short again, the prediction goes on. The frames of 0.4 s are kept: fewer than a round
	# trip of 0.6 s makes, more than one of 0.1 s.
	predictor.limit = ceili(0.4 * Engine.physics_ticks_per_second)
	_network.latency_msec = 300.0
	await _ticks(60)
	var while_long := predictor.last_reason
	_network.latency_msec = 50.0
	await _ticks(60)
	corrections = predictor.corrections
	walker.global_position += PUSH
	await _ticks(60)
	var after_delay := predictor.corrections - corrections
	var apart := own.global_position.distance_to(walker.global_position)
	print("after the pause one push gives %d correction(s), and the walker runs %.2f m in 10 ticks; during the long"
			% [after_pause, moved] + " delay corrected by %s; after it one push gives %d; %.5f m apart"
			% [while_long, after_delay, apart])
	_expect(after_pause == 1 and moved > 0.3, "after a short pause the prediction goes on: one push, one correction")
	_expect(while_long == &"history" and after_delay == 1 and apart < 0.001,
			"after a delay longer than the frames kept the prediction comes back: one push, one correction")
	await _end()


func _check_moving_lift() -> void:
	await _begin("on a moving lift the player's walker is shown as the server's, on the lift's copy; off it the"
			+ " prediction comes back")
	var lift := _world.spawn(&"lift", _space, Transform3D(Basis(), WALKER_AT)) as AnimatableBody3D
	await _wait_until(func() -> bool: return _copy(lift) != null and _copy(lift).is_inside_tree(), 120)
	var walker_own: Array = await _predicted_walker(WALKER_AT + Vector3.UP * LIFT_TOP)
	if walker_own.is_empty():
		await _end()
		return
	var walker: GroundCharacter = walker_own[0]
	var own: GroundCharacter = walker_own[1]
	var predictor: NetPredictor = walker_own[2]
	var lift_copy := _copy(lift) as Node3D
	_expect(_world.set_carrier(walker, lift) == OK, "the server puts the walker on the lift")
	await _wait_until(func() -> bool: return _copies.get_role(own) == NetWorld.Role.CONTROLLED, 60)
	# Each tick, before the lift moves on: how far the player's walker is off its place on the lift's copy, how far the
	# server's walker is off its place on the lift, and whether the player's game shows the server's walker.
	var boarded := walker.global_position - lift.global_position
	var ride := {"tick": 0, "drift": 0.0, "spread": 0.0, "top": 0.0, "shown": true}
	var probe := Stream.Probe.new()
	probe.sample = func() -> void:
		var server := walker.global_position - lift.global_position
		ride["drift"] = maxf(ride["drift"], (own.global_position - lift_copy.global_position - server).length())
		ride["spread"] = maxf(ride["spread"], (server - boarded).length())
		ride["top"] = maxf(ride["top"], lift_copy.position.y - WALKER_AT.y)
		ride["shown"] = ride["shown"] and _copies.get_role(own) == NetWorld.Role.CONTROLLED and predictor.epoch < 0 \
				and own.simulation_mode == GroundCharacter.SimulationMode.REPLICA
		ride["tick"] = mini(ride["tick"] + 1, RIDE_TICKS)
		lift.position.y = WALKER_AT.y + RISE * (1.0 - cos(TAU * ride["tick"] / RIDE_TICKS)) / 2.0
	_box.add_child(probe)
	await _ticks(RIDE_TICKS + 30)
	probe.free()
	# The player walks off the lift; the server takes the walker off it once it is off.
	own.apply_command(&"steer", Vector3.RIGHT, Vector3.ZERO)
	await _wait_until(func() -> bool: return walker.global_position.x > WALKER_AT.x + 2.5, 120)
	var walked := walker.global_position.x > WALKER_AT.x + 2.5
	own.apply_command(&"halt")
	_world.set_carrier(walker, null)
	await _wait_until(func() -> bool: return _copies.get_role(own) == NetWorld.Role.PREDICTED, 120)
	await _ticks(30)
	var start := own.global_position
	own.apply_command(&"steer", Vector3.RIGHT, Vector3.ZERO)
	await _tree.physics_frame
	var at_once := own.global_position.distance_to(start)
	var server_waits := walker.global_position.distance_to(start)
	await _ticks(30)
	own.apply_command(&"halt")
	await _ticks(60)
	var apart := own.global_position.distance_to(walker.global_position)
	print("on the lift: %.5f m off the lift's copy, the server's walker %.5f m off its place, the copy rose %.2f m;"
			% [ride["drift"], ride["spread"], ride["top"]] + " off it: moved %.3f m at once, the server's %.3f m;"
			% [at_once, server_waits] + " %.5f m apart; corrections %d" % [apart, predictor.corrections])
	_expect(ride["shown"], "on the lift the player's game shows the server's walker")
	_expect(ride["drift"] < 0.01 and ride["top"] > RISE - 0.05,
			"the walker keeps to the lift's copy in every tick, as on the server")
	_expect(walked, "its player's input still goes: it walks off the lift")
	_expect(_copies.get_role(own) == NetWorld.Role.PREDICTED and predictor.epoch >= 0 and at_once > 0.0
			and server_waits < 0.001 and _copies.get_carrier(own) == null,
			"off the lift the prediction comes back and runs the input at once; the walker rides on nothing")
	_expect(apart < 0.001 and predictor.corrections == 0,
			"it ends where the server's walker does; nothing is corrected")
	await _end()


func _check_long_outage() -> void:
	await _begin("the player's packets lost for 1.5 s: the server's walker waits, then stops short of its point, and"
			+ " the player's game goes on from the server's state", _patient_settings())
	var walker_own: Array = await _predicted_walker()
	if walker_own.is_empty():
		await _end()
		return
	var walker: GroundCharacter = walker_own[0]
	var own: GroundCharacter = walker_own[1]
	var predictor: NetPredictor = walker_own[2]
	var ticks := Engine.physics_ticks_per_second
	var target := WALKER_AT + Vector3(6.0, 0.0, 0.0)
	own.apply_command(&"move_to", target, Vector3.ZERO)
	await _ticks(ticks / 6)
	# Longer than the frames a game sends again (NetEntries.FRAME_WINDOW_SECONDS): those of the walk are lost for good.
	_network.outage(CLIENT, 1500.0, LoopbackNetwork.Direction.OUT)
	await _ticks(ticks * 2)
	var stopped := walker.global_position
	var speed := walker.get_move_speed()
	await _ticks(ticks)
	var apart := own.global_position.distance_to(walker.global_position)
	print("the server's walker stopped %.2f m short of its point at %.3f m/s; then the player's walker %.5f m from it;"
			% [stopped.distance_to(target), speed, apart] + " corrections %d (%s)" % [predictor.corrections,
			predictor.last_reason])
	_expect(stopped.distance_to(target) > 1.0 and speed < 0.01,
			"the server's walker waits for the frames, then stops short of its point")
	_expect(apart < 0.01 and predictor.corrections > 0,
			"the player's game takes the server's state and goes on from it")
	await _end()


func _check_teleport_unheard() -> void:
	await _begin("the server puts the walker elsewhere while the player's game hears nothing: once it hears again, it"
			+ " takes the new place", _patient_settings())
	var walker_own: Array = await _predicted_walker()
	if walker_own.is_empty():
		await _end()
		return
	var walker: GroundCharacter = walker_own[0]
	var own: GroundCharacter = walker_own[1]
	var predictor: NetPredictor = walker_own[2]
	var ticks := Engine.physics_ticks_per_second
	var corrections := predictor.corrections
	var place := WALKER_AT + Vector3(0.0, 0.0, -2.0)
	_network.outage(CLIENT, 500.0, LoopbackNetwork.Direction.IN)
	await _ticks(ticks / 12)
	walker.teleport(place)
	await _ticks(ticks / 4)
	var unheard := own.global_position.distance_to(WALKER_AT)
	await _ticks(ticks)
	var taken := own.global_position.distance_to(place)
	print("while unheard the player's walker stayed %.5f m from its place; then %.5f m from the new one; corrections %d"
			% [unheard, taken, predictor.corrections - corrections] + " (%s)" % predictor.last_reason)
	_expect(unheard < 0.001, "while the player's game hears nothing its walker stays")
	_expect(taken < 0.01 and predictor.corrections - corrections == 1 and predictor.last_reason == NetStateCodec.PLACED,
			"once it hears again it takes the new place, in one correction")
	await _end()


func _check_lost_turn() -> void:
	await _begin("a turn in place whose frames are lost for good: the player's walker turns back to face as the"
			+ " server's does, without moving", _patient_settings())
	var walker_own: Array = await _predicted_walker()
	if walker_own.is_empty():
		await _end()
		return
	var walker: GroundCharacter = walker_own[0]
	var own: GroundCharacter = walker_own[1]
	var predictor: NetPredictor = walker_own[2]
	var corrections := predictor.corrections
	var start := walker.global_position
	_network.outage(CLIENT, 1500.0, LoopbackNetwork.Direction.OUT)
	own.apply_command(&"face", Vector3.RIGHT, Vector3.ZERO)
	await _ticks(Engine.physics_ticks_per_second * 3)
	var facing := [own.drive.get_facing(), walker.drive.get_facing()]
	var turned := absf(angle_difference(own.visual.rotation.y, walker.visual.rotation.y))
	print("facing %s and the server's %s, the models %.5f rad apart; the server's walker moved %.5f m; corrections %d"
			% [facing[0], facing[1], turned, walker.global_position.distance_to(start), predictor.corrections
			- corrections] + " (%s)" % predictor.last_reason)
	_expect(facing[0].is_equal_approx(facing[1]) and turned < 0.001,
			"the player's walker faces as the server's does, its model too")
	_expect(walker.global_position.distance_to(start) < 0.001 and predictor.corrections > corrections
			and predictor.last_reason == &"facing", "the facing is corrected by itself, while the walker stands")
	await _end()


func _check_handed_over() -> void:
	await _begin("the server hands a standing walker to the player: its state comes before the copy hears of the new"
			+ " epoch, and the player's game predicts it")
	(_island.find_child("IslandPatrol", true, false) as PatrolActor).controller.stop()
	var walker := _world.spawn(&"walker", _space, Transform3D(Basis(), WALKER_AT)) as GroundCharacter
	await _wait_until(func() -> bool: return _copy(walker) != null and _copy(walker).is_inside_tree(), 300)
	await _ticks(30)
	var record: NetWorld.Record = _world._records.get(_world.get_id(walker))
	var version := record.version
	_world.set_owner_slot(walker, _client.get_slot_id())
	_world.set_controlled(walker)
	var own := _copy(walker) as GroundCharacter
	await _wait_until(func() -> bool: return _copies.get_role(own) == NetWorld.Role.PREDICTED, 120)
	var start := own.global_position
	own.apply_command(&"steer", Vector3.RIGHT, Vector3.ZERO)
	await _tree.physics_frame
	var at_once := own.global_position.distance_to(start)
	print("the state's version before %d, once predicted %d; the walker moved %.3f m at once" % [version,
			record.version, at_once])
	_expect(_copies.get_role(own) == NetWorld.Role.PREDICTED and at_once > 0.0,
			"the player's game predicts the walker handed to it, and its input acts at once")
	await _end()


func _check_in_transit() -> void:
	await _begin("a walker in transit: the server runs it stopped at once and drops its frames, the player's game"
			+ " neither records nor predicts it, and predicts it again once the flag goes")
	var walker_own: Array = await _predicted_walker()
	if walker_own.is_empty():
		await _end()
		return
	var walker: GroundCharacter = walker_own[0]
	var own: GroundCharacter = walker_own[1]
	var id := _world.get_id(walker)
	var slot := _server.find_slot(_client.get_slot_id())
	var start := walker.global_position
	own.apply_command(&"steer", Vector3.RIGHT, Vector3.ZERO)
	await _ticks(30)
	var moved := walker.global_position.distance_to(start)
	var dropped := slot.dropped_frames
	_world.set_in_transit(walker)
	await _wait_until(func() -> bool: return _copies.is_in_transit(own), 60)
	var heard := _copies.is_in_transit(own) and _world.is_in_transit(walker)
	var as_copy := _copies.get_role(own) == NetWorld.Role.CONTROLLED \
			and _copies._client_stream.get_predictor(id) == null
	# The player's input goes nowhere meanwhile.
	own.apply_command(&"steer", Vector3.LEFT, Vector3.ZERO)
	await _ticks(60)
	var stopped_at := walker.global_position
	await _ticks(30)
	var still := walker.global_position.distance_to(stopped_at)
	var queue: NetSlotView.InputQueue = slot.view.inputs.get(id)
	var record: NetWorld.Record = _copies._records.get(id)
	var no_frames: bool = record.copy.recording == null and queue.numbers.is_empty() and slot.dropped_frames == dropped
	var shown_apart := own.global_position.distance_to(walker.global_position)
	_world.set_in_transit(walker, false)
	await _wait_until(func() -> bool: return _copies.get_role(own) == NetWorld.Role.PREDICTED, 120)
	var again := _copies.get_role(own) == NetWorld.Role.PREDICTED and not _copies.is_in_transit(own)
	var before := own.global_position
	own.apply_command(&"steer", Vector3.FORWARD, Vector3.ZERO)
	await _tree.physics_frame
	var at_once := own.global_position.distance_to(before)
	await _ticks(30)
	own.apply_command(&"halt")
	await _ticks(60)
	var apart := own.global_position.distance_to(walker.global_position)
	print(("the walker ran %.2f m; in transit: heard %s, shown as the server's %s, stood still within %.5f m, no"
			+ " frames %s, the copy %.5f m from it; then predicted again %s, moved at once %.3f m, %.5f m apart at the"
			+ " end") % [moved, heard, as_copy, still, no_frames, shown_apart, again, at_once, apart])
	_expect(moved > 0.3 and heard and as_copy,
			"in transit the player's game shows its walker as the server's and predicts it no more")
	_expect(still < 0.001 and no_frames and shown_apart < 0.01,
			"the server runs it stopped and takes no frame of the player's; the copy shows where it stands")
	_expect(again and at_once > 0.0 and apart < 0.001,
			"once the flag goes the player's game predicts it again, and the server's walker ends where it does")
	await _end()
