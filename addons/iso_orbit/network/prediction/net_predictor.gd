class_name NetPredictor
extends RefCounted
## The player's game: runs an object its player controls at once by the player's input, before the server answers
## ([constant NetWorld.Role.PREDICTED]), and corrects it by the server's states. The object's codec works on the object
## ([method NetStateCodec.predicts]) and its input source gives the frames ([NetInputSource]); the predictor keeps the
## frames with the object's state after each, compares, replays and glides. Made and run only by the [NetWorld].
##
## It waits for the server's first state after a frame, with the copy shown as the server's; then the object is put into
## that state, the frames made since run again, and from then on each frame runs its tick at once. Each packet of the
## server names the last frame it applied to the object and the version of the object's state after it: once that
## state is here it is compared with the one kept after the same frame ([method NetStateCodec.mismatch]), and on a
## difference the object is put into it ([method NetStateCodec.restore]) and the frames since run again. A state of
## another epoch begins the prediction anew from it.
##
## On a carrier ([method NetWorld.set_carrier]) the object is not predicted: its kinematic support moves only in the
## next physics step, and the support's velocity, which carries a character along, is not in the object's state. While
## the server's state has a carrier, the copy is shown as the server's passenger relative to the carrier's copy
## ([constant NetWorld.Role.CONTROLLED]) and its frames still go; the first state without one begins the prediction
## again, as at its start.

## A frame of the player's input kept for a replay, with the object's state after its tick.
class Frame:
	extends RefCounted
	var number := 0
	var epoch := 0
	var input := PackedByteArray()
	## What [method NetStateCodec.capture] read after the frame's tick; null for a frame made while the prediction
	## waited.
	var state: Variant
	## The player's choices the frame's tick ran with ([member NetLayout.choices]), as the object had them.
	var choices: Array = []


## The epoch of the object the prediction runs in; −1 while it waits for the server's first state.
var epoch := -1
## The frames the server has not confirmed yet, oldest first.
var frames: Array[Frame] = []
## How many frames are kept at most: twice the window of frames ([constant NetEntries.FRAME_WINDOW_SECONDS]). A
## confirmation of a frame kept no more finds nothing to compare with: the object takes the server's state.
var limit := 0
## The last confirmation taken: the frame and the version of the server's state after it.
var confirmed := Vector2i(-1, -1)
## How often the prediction was corrected, how far the last correction moved the object, m, and why
## ([method NetStateCodec.mismatch]; [code]history[/code]: the frame was kept no more).
var corrections := 0
var last_error := 0.0
var last_reason := &""
## Where what the player sees is relative to the object, in the world's axes ([method NetStateCodec.shift_shown]): it
## glides back to zero.
var offset := Vector3.ZERO

var _world: NetWorld
var _id := 0


func _init(world: NetWorld, id: int) -> void:
	_world = world
	_id = id
	limit = ceili(2.0 * NetEntries.FRAME_WINDOW_SECONDS * Engine.physics_ticks_per_second)


## The input phase: the frame [param number] of [param frame_epoch] with [param input] was made for the object. While
## the prediction runs, the object's tick runs by it now, its state is kept, and what the player sees glides on.
func take_frame(number: int, frame_epoch: int, input: PackedByteArray) -> void:
	var frame := Frame.new()
	frame.number = number
	frame.epoch = frame_epoch
	frame.input = input
	frames.append(frame)
	if frames.size() > limit:
		frames = frames.slice(frames.size() - limit)
	var record := _record()
	if record == null:
		return
	frame.choices = _choices_of(record)
	if epoch < 0:
		return
	var delta := _world.get_physics_process_delta_time()
	_call(record.schema.input.run_tick.bind(record.node, delta))
	if not _current(record):
		return
	var state: Variant = _capture(record)
	if not _current(record):
		return
	frame.state = state
	_glide(record, delta)


## The server's state after the frame [param number] of [param server_epoch] is the object's version [param version].
## Once that state is here the prediction begins with it, goes on, or is corrected; it waits while that state has a
## carrier.
func reconcile(number: int, version: int, server_epoch: int) -> void:
	if Vector2i(number, version) == confirmed and server_epoch == epoch:
		return
	var record := _record()
	if record == null:
		return
	var server := _state_of(record, version)
	if server == null:
		return
	confirmed = Vector2i(number, version)
	# The frames up to the server's are done; the one of the server's frame holds the state to compare with.
	var kept: Frame = null
	var later := 0
	while later < frames.size() and frames[later].number <= number:
		if frames[later].number == number:
			kept = frames[later]
		later += 1
	# On a carrier the copy shows the server's passenger: the prediction waits.
	if server.carrier != 0:
		frames = frames.slice(later)
		if epoch >= 0:
			_suspend(record)
		return
	var reason := &"history"
	if epoch != server_epoch:
		reason = &"start" if epoch < 0 else &"epoch"
	elif kept != null and kept.state != null:
		reason = _call(record.schema.codec.mismatch.bind(record.node, kept.state, server.values[-1]))
		if not _current(record):
			return
		if reason.is_empty():
			frames = frames.slice(later)
			return
	_correct(record, server, kept, later, reason, server_epoch)


## The player's choice at [param position] of [member NetLayout.choices] is [param value] on the server: it refused
## the player's, or its game changed it. The frames kept run with it if they run again, as the server runs them.
func take_choice(position: int, value: Variant) -> void:
	for frame in frames:
		if position < frame.choices.size():
			frame.choices[position] = value


## The prediction ends: the player no longer controls the object, or it leaves. What the player sees goes back onto
## the object, and the object is shown as the server's again.
func end(record: NetWorld.Record) -> void:
	var running := epoch >= 0
	epoch = -1
	var shift := -offset
	offset = Vector3.ZERO
	if not is_instance_valid(record.node):
		return
	if shift != Vector3.ZERO:
		_call(record.schema.codec.shift_shown.bind(record.node, shift))
	if running and is_instance_valid(record.node):
		_call(record.schema.codec.run_as.bind(record.node, NetStateCodec.Run.COPY))


# The prediction waits while the object rides on a carrier: the copy is shown at once as the server's passenger, the
# frames kept are as made while it waits, and the game hears its role in the next apply phase.
func _suspend(record: NetWorld.Record) -> void:
	end(record)
	if not _current(record):
		return
	record.copy.codec_frame = -1
	for frame in frames:
		frame.state = null
	_world._client_stream._roles_due[_id] = true


# The object is put into the server's state [param server] and the frames after the server's, from [param later] on,
# run again; [param kept] is the frame of the server's, if it is kept. What the player sees glides from where it was.
func _correct(record: NetWorld.Record, server: NetCopy.State, kept: Frame, later: int, reason: StringName,
		server_epoch: int) -> void:
	var codec := record.schema.codec
	var source := record.schema.input
	var node := record.node
	var delta := _world.get_physics_process_delta_time()
	var starting := epoch < 0
	var before: Variant = null if starting else _capture(record)
	if not _current(record):
		return
	var frame := NetLayout.frame_of(node, record.space.root)
	var replay: Variant = _call(codec.begin_replay.bind(node))
	var going := _current(record)
	if going:
		_call(source.hold_live.bind(node, record.copy.recording))
		going = _current(record)
	var restored := false
	if going:
		var kept_state: Variant = kept.state if kept != null else null
		restored = _call(codec.restore.bind(node, server.values[-1], kept_state, frame)) == true
		going = _current(record)
	if going and restored and starting:
		# The prediction begins: from now on the network runs the object's tick.
		_call(codec.run_as.bind(node, NetStateCodec.Run.INPUT))
		going = _current(record)
	# Each frame runs again with the player's choices it ran with; those of now come back after.
	var live := _choices_of(record) if going and restored else []
	var replayed: Array[Frame] = []
	if going and restored:
		for index in range(later, frames.size()):
			var again := frames[index]
			# Frames made for another epoch the server does not apply.
			if again.epoch != server_epoch:
				continue
			going = _put_choices(record, again.choices)
			if going:
				_call(source.apply_frame.bind(node, NetReader.of(again.input)))
				going = _current(record)
			if going:
				_call(source.run_tick.bind(node, delta))
				going = _current(record)
			if going:
				again.state = _capture(record)
				going = _current(record)
			if not going:
				break
			replayed.append(again)
	if going and restored:
		going = _put_choices(record, live)
	if going and restored:
		_call(source.give_again.bind(node, record.copy.recording))
		going = _current(record)
	# The object's signals are held back until the replay ends, whatever happened meanwhile.
	if is_instance_valid(node):
		_call(codec.end_replay.bind(node, replay))
	if not going or not _current(record) or not restored:
		return
	frames = replayed
	epoch = server_epoch
	var after: Variant = _capture(record)
	if not _current(record):
		return
	var moved := Vector3.ZERO
	if before != null and after != null:
		moved = codec.place_of(before) - codec.place_of(after)
		var root := record.space.root as Node3D
		if root != null:
			moved = root.global_basis * moved
	if starting or reason == &"epoch" or reason == NetStateCodec.PLACED or moved.length() > codec.snap_distance:
		_snap(record)
	else:
		offset += moved
		_call(codec.shift_shown.bind(node, moved))
	if starting:
		# The game hears its new role in the next apply phase.
		_world._client_stream._roles_due[_id] = true
		return
	corrections += 1
	last_error = moved.length()
	last_reason = reason
	if _world._client_stream != null:
		_world._client_stream.count_correction(record, last_error, reason)


# What the player sees is put where the object is, at once.
func _snap(record: NetWorld.Record) -> void:
	if offset != Vector3.ZERO:
		_call(record.schema.codec.shift_shown.bind(record.node, -offset))
		offset = Vector3.ZERO
	if _current(record):
		record.node.reset_physics_interpolation()


# What the player sees glides toward the object: 95 % of the way in the codec's correction time.
func _glide(record: NetWorld.Record, delta: float) -> void:
	if offset == Vector3.ZERO:
		return
	var codec := record.schema.codec
	var next := Vector3.ZERO
	if codec.correction_time > 0.0 and offset.length() >= 0.0005:
		next = offset * exp(-3.0 * delta / codec.correction_time)
	_call(codec.shift_shown.bind(record.node, next - offset))
	offset = next


# The player's choices of the object as it has them now ([member NetLayout.choices]).
static func _choices_of(record: NetWorld.Record) -> Array:
	var values := []
	for index in record.layout.choices:
		values.append(record.schema.properties[index].read(record.node))
	return values


# Writes [param values] of the player's choices on the object, those it has another of. Returns whether the
# prediction goes on.
func _put_choices(record: NetWorld.Record, values: Array) -> bool:
	var choices := record.layout.choices
	for position in mini(values.size(), choices.size()):
		var property := record.schema.properties[choices[position]]
		var now: Variant = property.read(record.node)
		if values[position] != null and not (typeof(now) == typeof(values[position]) and now == values[position]):
			_call(property.write.bind(record.node, values[position]))
			if not _current(record):
				return false
	return true


# The object's state now, as its codec reads it, relative to its space.
func _capture(record: NetWorld.Record) -> Variant:
	return _call(record.schema.codec.capture.bind(record.node, NetLayout.frame_of(record.node, record.space.root)))


# The copy's state of [param version], if it has come; null otherwise. A version names one state of the object across
# its epochs, and the copy hears of a new epoch only at its display tick, after the states that came with it.
static func _state_of(record: NetWorld.Record, version: int) -> NetCopy.State:
	var states := record.copy.states
	for index in range(states.size() - 1, -1, -1):
		var state := states[index]
		if state.version == version and not state.values.is_empty() and state.values[-1] != null:
			return state
		if state.version < version:
			break
	return null


# Calls [param work], code of the game's through the codec or the input source, as the world calls the game's code.
func _call(work: Callable) -> Variant:
	_world._notifying += 1
	var result: Variant = work.call()
	_world._notifying -= 1
	return result


# The record of the predicted object, if it is in play and this is still its prediction.
func _record() -> NetWorld.Record:
	var record: NetWorld.Record = _world._records.get(_id)
	return record if record != null and _current(record) else null


# Whether [param record] is still the predicted object in play, with this prediction, and the session goes on.
func _current(record: NetWorld.Record) -> bool:
	return not _world._quiet() and _world._records.get(_id) == record and record.copy != null \
			and record.copy.predictor == self and record.copy.recording != null and is_instance_valid(record.node) \
			and record.node.is_inside_tree() and record.state == NetWorld.Record.State.ACTIVE
