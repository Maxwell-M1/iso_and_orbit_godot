extends "res://tests/net_prediction_checks.gd"
## The player's choices ([member NetProperty.choice]): settings of its walker that its game chooses, such as how high it
## jumps or how much faster it sprints. They reach the server and the other games, and another's game cannot choose for
## the walker; damaged choices and values the property does not allow are not taken, and come back; the game's rule
## refuses some, also on the run, where the frames kept replay with the server's value. A choice made on the run is
## taken at the frame of the player's game, also in the tick a correction comes or while one comes, and floating turned
## on inside a correction's window replays at its own frame, as does floating turned off right after a teleport. A
## choice sent only to the owner stays hidden from the others; an adopted hero's own values are its first choices, also
## for a walker the server makes anew; walkers that share a resource get their own. The setup is the prediction
## checks'.

## The places of the walker's choices among its properties, then one value that is no choice.
enum Choice { JUMP, SPRINT, FLOAT, CAN_JUMP, PLAIN }
const LOCOMOTION := "res://gdscript/player/player_locomotion.tres"
## Where a second player's game is.
const OTHER := "10.0.0.3"


func _init() -> void:
	_predict = true
	_level_walkers = true


func _checks() -> Array[Callable]:
	return [_check_choices, _check_bad_choice_bytes, _check_bad_choices, _check_choice_rule, _check_refused_on_the_run,
			_check_choice_on_the_run, _check_choice_in_correction, _check_pending_choice, _check_hidden_choices,
			_check_initial_choices, _check_scene_local_choices, _check_float_in_correction, _check_float_after_teleport,
			_check_remade_walker]


# --- Setup ---


# The walker's choices: how high it jumps, how much faster it sprints and whether it floats, which every game gets;
# whether it can jump, which only its player's game gets; then a value that is no choice.
func _walker_schema() -> NetSchema:
	var walker := super()
	for property_path: NodePath in [^":jump_height", ^"NavigationMover:settings:sprint_speed_multiplier",
			^"Visual/Hover:enabled", ^":can_jump"]:
		var property := NetProperty.of(property_path, NetProperty.Display.HOLD,
				NetProperty.Audience.OWNER if property_path == ^":can_jump" else NetProperty.Audience.ALL)
		property.choice = true
		walker.properties.append(property)
	walker.properties.append(NetProperty.of(^":jump_buffer_time"))
	return walker


static func _settings(body: Node) -> LocomotionSettings:
	return (body.get_node(^"NavigationMover") as NavigationMover).settings


# What [param body] has chosen: the jump height in mm, the sprint bonus in thousandths, whether it floats.
static func _chosen(body: Node) -> Array:
	return [roundi(body.jump_height * 1000.0), roundi(_settings(body).sprint_speed_multiplier * 1000.0),
			(body.get_node(^"Visual/Hover") as CharacterHover).enabled]


# A choice of the property at [param index] as its command carries it: [param value] of [param type].
static func _payload(index: int, type: int, value: Variant) -> PackedByteArray:
	var buffer := StreamPeerBuffer.new()
	NetCodec.put_varuint(buffer, index)
	NetCodec.write(buffer, type, value, 0.0)
	return buffer.data_array


# [param session]'s game sends [param payload] as a choice for the server's [param node] past its own checks, as a
# game that cheats would.
func _send_raw(session: NetSession, node: Node, payload: PackedByteArray) -> void:
	var stream := session.world._client_stream
	var data := StreamPeerBuffer.new()
	NetCodec.write(data, TYPE_PACKED_BYTE_ARRAY, payload, 0.0)
	stream._command += 1
	var command := NetClientStream.CommandOut.new()
	command.number = stream._command
	command.code = session._commands[NetSession.CHOICE_COMMAND].code
	command.frame = stream._frame
	command.object = _world.get_id(node)
	command.epoch = _world.get_epoch(node)
	command.data = data.data_array
	stream._commands.append(command)


# The choices refused in [param session]'s game from now on, [path, value] each.
static func _refusals(session: NetSession) -> Array:
	var refused := []
	session.world.choice_refused.connect(func(_node: Node, path: NodePath, value: Variant) -> void:
		refused.append([path, value]))
	return refused


# A second player's game that follows the island too, in a world of its own, and its copy of the server's [param node].
func _second_client(node: Node) -> Array:
	var view := _view("OtherWorld")
	var other := _session("Other", _server.kinds, _server.schemas, _server.settings)
	_play_levels(other.world, view)
	other.start_client(_network.create_transport(OTHER), SERVER, PORT, "Other")
	await _wait_until(func() -> bool: return other.get_state() == NetSession.State.CONNECTED, 120)
	_world.set_controlled(_world.spawn(&"marker", _space, Transform3D(Basis(), Vector3(2.0, 0.0, -2.0)), {},
			other.get_slot_id()))
	var id := _world.get_id(node)
	await _wait_until(func() -> bool:
		return other.world.find(id) != null and other.world.find(id).is_inside_tree(), 300)
	return [other, other.world.find(id)]


# --- Checks ---


func _check_choices() -> void:
	await _begin("the player's choices reach the server and the other games; another's game cannot choose for them")
	var walker_own: Array = await _predicted_walker()
	if walker_own.is_empty():
		await _end()
		return
	var walker: GroundCharacter = walker_own[0]
	var own: GroundCharacter = walker_own[1]
	var other_seen: Array = await _second_client(walker)
	var refused := []
	_server.command_refused.connect(func(_slot: PlayerSlot, command: StringName, _arguments: Array,
			reason: NetSession.CommandRefusal) -> void: refused.append([command, reason]))
	own.jump_height = 0.7
	_settings(own).sprint_speed_multiplier = 2.0
	(own.get_node(^"Visual/Hover") as CharacterHover).enabled = true
	_send_raw(other_seen[0], walker, _payload(Choice.JUMP, TYPE_FLOAT, 1.4))
	await _ticks(40)
	var shared: float = (load(LOCOMOTION) as LocomotionSettings).sprint_speed_multiplier
	print("chosen %s; on the server %s, in the other game %s; refused %s; the scene's resource %.2f" % [_chosen(own),
			_chosen(walker), _chosen(other_seen[1]), refused, shared])
	_expect(_chosen(own) == [700, 2000, true] and _chosen(walker) == _chosen(own)
			and _chosen(other_seen[1]) == _chosen(own), "the choices reach the server and the other game")
	_expect(refused == [[NetSession.CHOICE_COMMAND, NetSession.CommandRefusal.NOT_CONTROLLED]] and shared == 1.5,
			"another's game cannot choose for the walker, and the scene's resource stays as it is")
	await _end()


func _check_bad_choice_bytes() -> void:
	await _begin("damaged choices of the player's game are not taken, and nothing errs")
	var walker_own: Array = await _predicted_walker()
	if walker_own.is_empty():
		await _end()
		return
	var walker: GroundCharacter = walker_own[0]
	var before := _chosen(walker) + [walker.jump_buffer_time]
	var errors := _error_count()
	var jump := _payload(Choice.JUMP, TYPE_FLOAT, 2.0)
	# Nothing; a place out of range; a value that is no choice; a value cut short; a byte left over; an infinite float;
	# a flag that is neither 0 nor 1.
	for payload: PackedByteArray in [PackedByteArray(), PackedByteArray([99]), _payload(Choice.PLAIN, TYPE_FLOAT, 0.3),
			jump.slice(0, 3), jump + PackedByteArray([7]), PackedByteArray([Choice.JUMP, 0, 0, 0x80, 0x7f]),
			PackedByteArray([Choice.FLOAT, 5])]:
		_send_raw(_client, walker, payload)
	await _ticks(30)
	var after := _chosen(walker) + [walker.jump_buffer_time]
	print("before %s, after %s; errors %d" % [before, after, _error_count() - errors])
	_expect(after == before and _error_count() == errors, "damaged choices are not taken, without an error")
	await _end()


func _check_bad_choices() -> void:
	await _begin("values the properties do not allow come back at once; the server takes none, also from a game that"
			+ " cheats")
	var walker_own: Array = await _predicted_walker()
	if walker_own.is_empty():
		await _end()
		return
	var walker: GroundCharacter = walker_own[0]
	var own: GroundCharacter = walker_own[1]
	var refused := _refusals(_client)
	var kept := _chosen(own)
	var errors := _error_count()
	own.jump_height = NAN
	await _ticks(2)
	own.jump_height = 99.0
	await _ticks(2)
	_settings(own).sprint_speed_multiplier = INF
	await _ticks(2)
	_settings(own).sprint_speed_multiplier = 30.0
	await _ticks(2)
	var back := _chosen(own)
	_send_raw(_client, walker, _payload(Choice.JUMP, TYPE_FLOAT, 9.0))
	_send_raw(_client, walker, _payload(Choice.SPRINT, TYPE_FLOAT, 0.5))
	await _ticks(30)
	var paths := refused.map(func(entry: Array) -> NodePath: return entry[0])
	print("back in the player's game %s (it was %s), refused %s; on the server %s; errors %d" % [back, kept, paths,
			_chosen(walker), _error_count() - errors])
	var sprint := ^"NavigationMover:settings:sprint_speed_multiplier"
	_expect(back == kept and paths == [^":jump_height", ^":jump_height", sprint, sprint],
			"each value not allowed comes back at once, refused")
	_expect(_chosen(walker) == kept and _error_count() == errors, "the server takes none of them, without an error")
	await _end()


func _check_choice_rule() -> void:
	await _begin("the game's rule refuses a jump higher than 1.2 m: it comes back to the player's game")
	var walker_own: Array = await _predicted_walker()
	if walker_own.is_empty():
		await _end()
		return
	var walker: GroundCharacter = walker_own[0]
	var own: GroundCharacter = walker_own[1]
	_server.choice_rule = func(_slot: PlayerSlot, _node: Node, path: NodePath, value: Variant) -> bool:
		return path != ^":jump_height" or value <= 1.2
	var refused := _refusals(_client)
	var kept := own.jump_height
	own.jump_height = 1.5
	await _ticks(30)
	var after_refusal := [walker.jump_height, own.jump_height]
	own.jump_height = 1.1
	await _ticks(30)
	print("1.5 m: on the server and back in the player's game %s, refused %s; 1.1 m: %.3f / %.3f" % [after_refusal,
			refused, walker.jump_height, own.jump_height])
	_expect(after_refusal == [kept, kept] and refused == [[^":jump_height", kept]],
			"a choice the rule refuses stays off the server and comes back to the player's game")
	_expect(is_equal_approx(walker.jump_height, 1.1) and is_equal_approx(own.jump_height, 1.1) and refused.size() == 1,
			"a choice the rule lets through is taken")
	await _end()


func _check_refused_on_the_run() -> void:
	await _begin("a sprint bonus the rule refuses, chosen on the run: the frames kept replay with the server's")
	var walker_own: Array = await _predicted_walker()
	if walker_own.is_empty():
		await _end()
		return
	var walker: GroundCharacter = walker_own[0]
	var own: GroundCharacter = walker_own[1]
	_server.choice_rule = func(_slot: PlayerSlot, _node: Node, path: NodePath, value: Variant) -> bool:
		return path != ^"NavigationMover:settings:sprint_speed_multiplier" or value <= 2.0
	var refused := _refusals(_client)
	var bonus := _settings(own).sprint_speed_multiplier
	_network.latency_msec = 50.0
	await _ticks(10)
	own.sprint_requested = true
	own.apply_command(&"steer", Vector3.RIGHT, Vector3.ZERO)
	await _ticks(10)
	_settings(own).sprint_speed_multiplier = 2.5
	await _ticks(25)
	own.apply_command(&"stop")
	own.sprint_requested = false
	await _ticks(40)
	var apart := own.global_position.distance_to(walker.global_position)
	print("the bonus back in the player's game %.2f (it was %.2f), on the server %.2f; refused %d; %.5f m apart" % [
			_settings(own).sprint_speed_multiplier, bonus, _settings(walker).sprint_speed_multiplier, refused.size(),
			apart])
	_expect(_settings(own).sprint_speed_multiplier == bonus and _settings(walker).sprint_speed_multiplier == bonus
			and refused.size() == 1, "the refused bonus comes back to the player's game, once")
	_expect(apart < 0.01, "the frames kept replay with the server's bonus: the walker ends where the server has it")
	await _end()


func _check_choice_on_the_run() -> void:
	await _begin("a sprint bonus changed on the run is taken at the player's frame: nothing is corrected, and another"
			+ " walker keeps its bonus")
	var walker_own: Array = await _predicted_walker()
	if walker_own.is_empty():
		await _end()
		return
	var walker: GroundCharacter = walker_own[0]
	var own: GroundCharacter = walker_own[1]
	var predictor: NetPredictor = walker_own[2]
	var second := _world.spawn(&"walker", _space, Transform3D(Basis(), SECOND_AT))
	await _wait_until(func() -> bool: return _copy(second) != null and _copy(second).is_inside_tree(), 120)
	var bonus := _settings(own).sprint_speed_multiplier
	_network.latency_msec = 50.0
	await _ticks(10)
	own.sprint_requested = true
	own.apply_command(&"steer", Vector3.RIGHT, Vector3.ZERO)
	await _ticks(20)
	_settings(own).sprint_speed_multiplier = 1.2
	await _ticks(25)
	own.apply_command(&"stop")
	own.sprint_requested = false
	await _ticks(30)
	var others := [_settings(second).sprint_speed_multiplier, _settings(_copy(second)).sprint_speed_multiplier,
			(load(LOCOMOTION) as LocomotionSettings).sprint_speed_multiplier]
	print("corrections %d (%s); the bonus on the server %.3f; the other walker's, its copy's, the scene's %s" % [
			predictor.corrections, predictor.last_reason, _settings(walker).sprint_speed_multiplier, others])
	_expect(predictor.corrections == 0 and is_equal_approx(_settings(walker).sprint_speed_multiplier, 1.2),
			"the server takes the bonus at the frame the player's game took it: nothing is corrected")
	_expect(others == [bonus, bonus, bonus], "the choice changes the player's walker only")
	await _end()


func _check_choice_in_correction() -> void:
	await _begin("a sprint bonus changed in the tick the server's walker is pushed: one push, one correction")
	var walker_own: Array = await _predicted_walker()
	if walker_own.is_empty():
		await _end()
		return
	var walker: GroundCharacter = walker_own[0]
	var own: GroundCharacter = walker_own[1]
	var predictor: NetPredictor = walker_own[2]
	_network.latency_msec = 60.0
	own.sprint_requested = true
	own.apply_command(&"steer", Vector3.RIGHT, Vector3.ZERO)
	await _ticks(20)
	var corrections := predictor.corrections
	walker.global_position += PUSH
	_settings(own).sprint_speed_multiplier = 1.2
	await _ticks(25)
	own.apply_command(&"stop")
	own.sprint_requested = false
	await _ticks(40)
	var apart := own.global_position.distance_to(walker.global_position)
	print("corrections after the push %d (%s); %.5f m apart" % [predictor.corrections - corrections,
			predictor.last_reason, apart])
	_expect(predictor.corrections - corrections == 1 and apart < 0.01,
			"the replay gives each frame its own bonus: one push, one correction")
	await _end()


func _check_pending_choice() -> void:
	await _begin("a new jump height every tick while the server's walker is pushed: the one of the correction's tick"
			+ " stays")
	var walker_own: Array = await _predicted_walker()
	if walker_own.is_empty():
		await _end()
		return
	var walker: GroundCharacter = walker_own[0]
	var own: GroundCharacter = walker_own[1]
	var predictor: NetPredictor = walker_own[2]
	var corrections := predictor.corrections
	walker.global_position += PUSH
	var values: Array[float] = []
	for tick in 30:
		if predictor.corrections > corrections:
			break
		values.append(1.1 + 0.02 * tick)
		own.jump_height = values.back()
		await _tree.physics_frame
	await _ticks(30)
	print("chosen %s; corrections %d; the jump height in the player's game %.3f, on the server %.3f" % [values,
			predictor.corrections - corrections, own.jump_height, walker.jump_height])
	_expect(predictor.corrections - corrections == 1 and values.size() >= 2
			and is_equal_approx(own.jump_height, values.back()) and is_equal_approx(walker.jump_height, values.back()),
			"the choice of the correction's tick stays, in the player's game and on the server")
	await _end()


func _check_hidden_choices() -> void:
	await _begin("a choice sent only to the owner: the player's game and the server have it, another game never does")
	var walker_own: Array = await _predicted_walker()
	if walker_own.is_empty():
		await _end()
		return
	var walker: GroundCharacter = walker_own[0]
	var own: GroundCharacter = walker_own[1]
	var other_seen: Array = await _second_client(walker)
	own.can_jump = false
	await _ticks(30)
	var seen: GroundCharacter = other_seen[1]
	print("can jump: in the player's game %s, on the server %s, in the other game %s" % [own.can_jump, walker.can_jump,
			seen.can_jump])
	_expect(not own.can_jump and not walker.can_jump and seen.can_jump, "the other game never gets the hidden choice")
	await _end()


func _check_initial_choices() -> void:
	await _begin("an adopted hero's own values are the player's first choices; a copy of its own sends none")
	(_island.find_child("IslandPatrol", true, false) as PatrolActor).controller.stop()
	var stream := _copies._client_stream
	var given := stream._command
	await _player_walker(SECOND_AT)
	await _ticks(20)
	var sent := stream._command - given
	var hero := (load(PLAYER) as PackedScene).instantiate() as GroundCharacter
	_client_view.add_child(hero)
	_expect(_copies.adopt(&"walker", hero) == OK, "the client's game adopts its hero")
	var settings := _settings(hero)
	hero.jump_height = 0.8
	settings.sprint_speed_multiplier = 1.3
	var walker := (await _player_walker(WALKER_AT))[0] as GroundCharacter
	await _ticks(30)
	print("choices sent for a copy of its own %d; the hero's resource is the scene's %s; on the server %s, the hero %s"
			% [sent, settings == load(LOCOMOTION), _chosen(walker), _chosen(hero)])
	_expect(sent == 0, "a copy of its own begins with the server's values: no choice goes")
	_expect(settings != load(LOCOMOTION) and _chosen(walker) == [800, 1300, false] and _chosen(hero) == _chosen(walker),
			"the hero's own values, on its own resource, go to the server as the player's first choices")
	await _end()


func _check_scene_local_choices() -> void:
	await _begin("two walkers of one level share a resource local to its scene: each gets its own")
	var level := Node3D.new()
	level.name = &"Pair"
	var shared := LocomotionSettings.new()
	shared.resource_local_to_scene = true
	for index in 2:
		var body := (load(PLAYER) as PackedScene).instantiate()
		body.name = "Walker%d" % index
		level.add_child(body)
		(body.get_node(^"NavigationMover") as NavigationMover).settings = shared
	var first := level.get_node(^"Walker0")
	var second := level.get_node(^"Walker1")
	var space := _world.add_space(level, "Pair")
	var own := space != null and _settings(first) != shared and _settings(first) != _settings(second)
	_settings(first).sprint_speed_multiplier = 2.0
	print("each has its own %s; the second's bonus after the first's changed %.2f" % [own,
			_settings(second).sprint_speed_multiplier])
	_expect(own and _settings(second).sprint_speed_multiplier == 1.5,
			"each walker of the level has its own resource, and a value of one is not the other's")
	if space != null:
		_world.remove_space(space)
	await _ticks(2)
	level.free()
	await _end()


func _check_float_in_correction() -> void:
	await _begin("floating turned on as the walker falls, in the tick the server's walker is pushed: the replay turns"
			+ " it on at its own frame, one correction")
	var walker_own: Array = await _predicted_walker()
	if walker_own.is_empty():
		await _end()
		return
	var walker: GroundCharacter = walker_own[0]
	var own: GroundCharacter = walker_own[1]
	var predictor: NetPredictor = walker_own[2]
	own.jump_height = 2.0
	_network.latency_msec = 100.0
	await _ticks(60)
	var corrections := predictor.corrections
	own.jump()
	var falling := 0
	for tick in 120:
		await _tree.physics_frame
		if own.velocity.y < 0.0 and not own.is_on_ground():
			falling += 1
			if falling == 6:
				(own.get_node(^"Visual/Hover") as CharacterHover).enabled = true
				walker.global_position += PUSH
	await _ticks(60)
	var server_hover := walker.get_node(^"Visual/Hover") as CharacterHover
	var apart := own.global_position.distance_to(walker.global_position)
	print("corrections %d (%s); floating on the server %s; %.5f m apart" % [predictor.corrections - corrections,
			predictor.last_reason, server_hover.is_floating(), apart])
	_expect(predictor.corrections - corrections == 1 and server_hover.is_floating() and apart < 0.01,
			"the replay turns floating on at its own frame, as the server did: one correction")
	await _end()


func _check_float_after_teleport() -> void:
	await _begin("floating turned off two ticks after the server puts the floating walker elsewhere: the correction"
			+ " brings back the rise as the server had it, the replay settles it from the player's frame")
	var walker_own: Array = await _predicted_walker()
	if walker_own.is_empty():
		await _end()
		return
	var walker: GroundCharacter = walker_own[0]
	var own: GroundCharacter = walker_own[1]
	var predictor: NetPredictor = walker_own[2]
	var ticks := Engine.physics_ticks_per_second
	var hover := own.get_node(^"Visual/Hover") as CharacterHover
	var server_hover := walker.get_node(^"Visual/Hover") as CharacterHover
	hover.enabled = true
	_network.latency_msec = 100.0
	await _ticks(ticks * 2)
	var corrections := predictor.corrections
	walker.teleport(WALKER_AT + Vector3(0.0, 0.0, -2.0))
	await _ticks(2)
	hover.enabled = false
	await _ticks(ticks * 3 / 2)
	var floating := [hover.is_floating(), server_hover.is_floating()]
	var apart := own.global_position.distance_to(walker.global_position)
	print("corrections %d (%s); floating in the player's game and on the server %s; %.5f m apart" % [
			predictor.corrections - corrections, predictor.last_reason, floating, apart])
	_expect(predictor.corrections - corrections == 1 and predictor.last_reason == NetStateCodec.PLACED
			and floating == [false, false] and apart < 0.01,
			"the teleport is one correction, and the rise settles as the server's does")
	await _end()


func _check_remade_walker() -> void:
	await _begin("the server makes the player's walker anew: the adopted hero, taken again, gives the new one its"
			+ " choices")
	(_island.find_child("IslandPatrol", true, false) as PatrolActor).controller.stop()
	var hero := (load(PLAYER) as PackedScene).instantiate() as GroundCharacter
	_client_view.add_child(hero)
	_copies.adopt(&"walker", hero)
	var walker := (await _player_walker(WALKER_AT))[0] as GroundCharacter
	await _ticks(20)
	hero.jump_height = 0.6
	_settings(hero).sprint_speed_multiplier = 1.2
	hero.can_jump = false
	await _ticks(30)
	var chosen := _chosen(walker) + [walker.can_jump]
	_world.despawn(walker)
	await _ticks(10)
	var remade := (await _player_walker(SECOND_AT))[0] as GroundCharacter
	await _ticks(30)
	var taken := _chosen(remade) + [remade.can_jump]
	print("chosen on the first walker %s; the walker made anew takes the hero %s and has %s" % [chosen,
			_copy(remade) == hero, taken])
	_expect(chosen == [600, 1200, false, false], "the hero's choices reach the server")
	_expect(_copy(remade) == hero and taken == chosen, "the walker made anew takes the hero and runs with its choices")
	await _end()
