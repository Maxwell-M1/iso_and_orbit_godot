class_name GroundCharacterNetInput
extends NetInputSource
## The input of a [GroundCharacter] that a player controls ([member NetSchema.input]): the commands the player gives it
## ([signal GroundCharacter.command_given]: a jump, a destination, a direction) and whether a sprint is requested
## ([member GroundCharacter.sprint_requested]). The player's game records them, one frame a tick; the server gives a
## frame's commands to its character in the order they came, then runs the character's tick
## ([method GroundCharacter.simulate], [constant GroundCharacter.SimulationMode.MANUAL]). When frames stop coming, the
## drive stops and the sprint ends ([method neutral]). The player's game that predicts the character gives it the
## frames since the server's again after a correction, then the commands given since the last frame and the sprint the
## player holds ([method give_again]).
##
## A frame is the sprint (a byte), the number of commands, then each command's code (its place among the character's
## commands sorted by name, [method GroundCharacter.get_commands]) and as many vectors as it carries, three floats
## each. A tick keeps at most [constant MAX_COMMANDS] commands, the newest. The vectors are in the world's axes.
##
## The networked object is the character or a node above it ([member character]).

## The most commands of one tick a frame carries; older ones of the same tick are dropped.
const MAX_COMMANDS := 16

## The character, by its path from the networked object; empty: the object itself.
@export var character := NodePath("")

# The commands of each kind of drive, as [names sorted, how many vectors each carries], by the drive's script.
var _tables := {}


## The commands given to one character since its last frame.
class Recording:
	extends RefCounted
	## [name, first vector, second vector] each.
	var commands: Array = []
	## Whether the player held the sprint when a correction began ([method hold_live]).
	var sprint := false

	func take(command: StringName, first: Vector3, second: Vector3) -> void:
		commands.append([command, first, second])


func start_recording(node: Node) -> RefCounted:
	var recording := Recording.new()
	var body := GroundCharacterNetCodec.find_character(node, character)
	if body != null:
		body.command_given.connect(recording.take)
	return recording


func stop_recording(node: Node, recording: RefCounted) -> void:
	var body := GroundCharacterNetCodec.find_character(node, character)
	var taken := recording as Recording
	if body != null and body.command_given.is_connected(taken.take):
		body.command_given.disconnect(taken.take)


func write_frame(node: Node, recording: RefCounted, buffer: StreamPeerBuffer) -> void:
	var taken := recording as Recording
	var body := GroundCharacterNetCodec.find_character(node, character)
	buffer.put_u8(1 if body != null and body.sprint_requested else 0)
	# [code, command] each, of the newest commands of the tick; one the character does not name is not sent.
	var known := []
	var counts := PackedInt32Array()
	if body != null:
		var table := _table_of(body)
		counts = table[1]
		for command: Array in taken.commands.slice(-MAX_COMMANDS):
			var code: int = table[0].find(command[0])
			if code >= 0:
				known.append([code, command])
	buffer.put_u8(known.size())
	for entry: Array in known:
		buffer.put_u8(entry[0])
		for vector_index in counts[entry[0]]:
			var vector: Vector3 = entry[1][1 + vector_index]
			buffer.put_float(vector.x)
			buffer.put_float(vector.y)
			buffer.put_float(vector.z)
	taken.commands.clear()


func apply_frame(node: Node, reader: NetReader) -> bool:
	var body := GroundCharacterNetCodec.find_character(node, character)
	if body == null:
		return false
	var table := _table_of(body)
	var names: Array = table[0]
	var counts: PackedInt32Array = table[1]
	var sprint := reader.u8()
	var count := reader.u8()
	if sprint > 1 or count > MAX_COMMANDS:
		return false
	# [name, first vector, second vector] each, all read and checked before any is given.
	var commands := []
	for index in count:
		var code := reader.u8()
		if code >= names.size():
			return false
		var vectors: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
		for vector_index in counts[code]:
			vectors[vector_index] = Vector3(reader.f32(), reader.f32(), reader.f32())
			if not vectors[vector_index].is_finite():
				return false
		commands.append([names[code], vectors[0], vectors[1]])
	if reader.failed or not reader.is_done():
		return false
	body.sprint_requested = sprint == 1
	for command: Array in commands:
		body.apply_command(command[0], command[1], command[2])
	return true


## Keeps whether the player holds the sprint ([member GroundCharacter.sprint_requested]): the frames given again set it
## as it was then.
func hold_live(node: Node, recording: RefCounted) -> void:
	var body := GroundCharacterNetCodec.find_character(node, character)
	if body != null:
		(recording as Recording).sprint = body.sprint_requested


## The sprint the player holds, then the commands given since the last frame, in their order; they stay recorded once,
## for the next frame.
func give_again(node: Node, recording: RefCounted) -> void:
	var body := GroundCharacterNetCodec.find_character(node, character)
	var taken := recording as Recording
	if body == null:
		return
	var connected := body.command_given.is_connected(taken.take)
	if connected:
		body.command_given.disconnect(taken.take)
	body.sprint_requested = taken.sprint
	for command: Array in taken.commands:
		body.apply_command(command[0], command[1], command[2])
	if connected and is_instance_valid(body):
		body.command_given.connect(taken.take)


## The drive stops smoothly where the character is ([method CharacterDrive.stop]), and the sprint is no longer
## requested.
func neutral(node: Node) -> void:
	var body := GroundCharacterNetCodec.find_character(node, character)
	if body == null:
		return
	if body.drive != null:
		body.drive.stop()
	body.sprint_requested = false


func run_tick(node: Node, delta: float) -> void:
	var body := GroundCharacterNetCodec.find_character(node, character)
	if body == null:
		return
	assert(body.simulation_mode == GroundCharacter.SimulationMode.MANUAL,
			"A character run by its player's input must not run by itself: give its schema the codec too.")
	body.simulate(delta)


func describe() -> String:
	return "%s/%s/%d" % [super(), character, MAX_COMMANDS]


# The commands of [param body]'s drive and the jump: their names sorted, and how many vectors each carries.
func _table_of(body: GroundCharacter) -> Array:
	var key: Variant = body.drive.get_script() if body.drive != null else null
	if not _tables.has(key):
		var commands := body.get_commands()
		var names: Array = commands.keys()
		names.sort_custom(func(first: StringName, second: StringName) -> bool: return str(first) < str(second))
		var counts := PackedInt32Array()
		for command_name: StringName in names:
			counts.append(clampi(commands[command_name], 0, 2))
		_tables[key] = [names, counts]
	return _tables[key]
