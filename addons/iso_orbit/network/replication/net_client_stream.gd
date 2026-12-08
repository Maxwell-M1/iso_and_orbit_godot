class_name NetClientStream
extends RefCounted
## The client's side of the world's stream: reads the server's packets, applies them in a fixed order and shows the
## copies at the display tick; tells the server which level spaces the client holds and which copies the client ended
## or did not make on its own, and sends the frames of the player's input for the objects it controls
## ([NetInputSource]). Part of the client's [NetWorld], which owns the copies' records and their notifications.
##
## A copy is one life of an object, its generation. The client ends a life when the server says so (a despawn of it or
## of a newer life, a spawn of a newer life) or on its own: then it tells the server, which sends the object again if
## the player still sees it.
##
## A packet is read whole before anything of it is used. What it brings is used in the next apply phase, kinds of
## entries in this order whatever their order in the packet: removed spaces, despawns, spawns, changes of owner,
## space and epoch, states, events, announced spaces, completed spaces. Despawns, changes and spawns of copies that are
## in play wait for the display tick to reach their tick; copies of a space that is not in play yet, and the player's
## own controlled objects, do not wait.

## How long a despawned object's number is remembered, so that a late spawn of the same life brings nothing back.
const TOMBSTONE_SECONDS := 10.0
## A copy's [constant NetProperty.Display.SNAP] and [constant NetProperty.Display.HOLD] values are compared with those
## last written once in this many ticks: a walk over the copies looks at a share of them each tick.
const CHECK_TICKS := 15
## The most controlled objects in the owner section.
const MAX_CONTROLLED := 64


class SpaceIn:
	var id := 0
	var key := ""
	var range_start := 0
	var count := 0
	var manifest_hash := 0


class SpawnIn:
	var id := 0
	var generation := 0
	var kind := 0
	var space := 0
	var owner := 0
	var epoch := 0
	var appear := 0
	var tick := 0
	var version := 0
	var jumps := 0
	var flags := 0
	var check := 0
	var carrier := 0
	var state := PackedByteArray()


class UpdateIn:
	var id := 0
	var tick := 0
	var version := 0
	var jumps := 0
	var flags := 0
	var carrier := 0
	var state := PackedByteArray()


class DespawnIn:
	var id := 0
	var generation := 0
	var tick := 0
	var reason := &""


# A frame of the player's input on its way to the server.
class FrameOut:
	var id := 0
	var epoch := 0
	var number := 0
	var tick := 0
	var data := PackedByteArray()


# A command of the player on its way to the server ([method NetSession.send_command]): its number, its code, the last
# frame made before it, its object (0: the slot) with the object's epoch, and its arguments' bytes.
class CommandOut:
	var number := 0
	var code := 0
	var frame := 0
	var object := 0
	var epoch := 0
	var data := PackedByteArray()


class ChangeIn:
	var id := 0
	var tick := 0
	var owner := 0
	var space := 0
	var epoch := 0


var _world: NetWorld
# What came since the last apply phase.
var _controlled_in := {}
var _inputs_in := {}
var _versions_in := {}
var _ran_in := {}
var _transit_in := {}
var _has_controlled_in := false
var _spaces_in: Array[SpaceIn] = []
var _synced_in: Array[Vector2i] = []
var _removed_in: Array[int] = []
var _spawns_in: Array[SpawnIn] = []
var _updates_in: Array[UpdateIn] = []
var _despawns_in: Array[DespawnIn] = []
var _changes_in: Array[ChangeIn] = []
var _events_in: Array[NetEvent] = []
# The controlled objects of this player and their epochs, from the newest packet; and of each, the last frame of input
# the server applied, the server tick it applied it at and how many frames waited there, the version of its state
# then, and the command of the player up to which every one for it is done; and those in transit
# ([method NetWorld.set_in_transit]).
var _controlled := {}
var _inputs := {}
var _versions := {}
var _ran := {}
var _transit := {}
# The number of the last frame of input made, one for all controlled objects; the frames not acknowledged, oldest
# first; the newest frame each packet carried, by its sequence number; and the newest frame acknowledged.
var _frame := 0
var _window: Array[FrameOut] = []
var _told_frames := {}
var _acked_frame := 0
var _frame_buffer := StreamPeerBuffer.new()
# The number of the last command given; the commands not acknowledged, oldest first; the newest command each packet
# carried, by its sequence number; and the newest command acknowledged.
var _command := 0
var _commands: Array[CommandOut] = []
var _told_commands := {}
var _acked_command := 0
var _command_buffer := StreamPeerBuffer.new()
# Despawned numbers: [generation, session tick when forgotten].
var _tombstones := {}
# Event numbers seen, with the session tick when they may be forgotten.
var _event_ids := {}
var _space_events: Array[NetEvent] = []
# Lives the client ended on its own, to tell the server until a packet that told one is acknowledged: by number, the
# generation and the tick it was last told (−1: not yet). What each packet told, by its sequence number: [number,
# generation] each.
var _claims: Dictionary[int, Vector2i] = {}
var _told := {}
# The newest announced space, and whether game code has not heard of it yet.
var _announced := 0
var _announce_due := false
# Spaces the game let go, to leave in the next apply phase.
var _released: Array[int] = []
var _last_hold := 0
# What waits for the display tick, by number: copies with a despawn, with changes, made by the world and not in play
# yet; and copies whose role may have changed. A copy is noted when it gets one and taken out when it has none left.
var _despawning := {}
var _changing := {}
var _entering := {}
var _roles_due := {}
# Copies in play that are shown each tick, by number; the others rest: their last state is shown, no event waits, and
# their place depends on no other node.
var _showing := {}
# The walk that checks the copies for foreign writes: the numbers when it began and how far it went.
var _check_ids: Array = []
var _check_at := 0

## For debugging ([method NetSession.get_debug_facts]): how often the player's predictions were corrected, how far the
## last correction moved its object, m, and why ([member NetPredictor.last_reason]); how many copies were set back after
## a write outside the network; how many states sent again differed from the copy's state of the same version.
var corrections := 0
var last_correction := 0.0
var last_correction_reason := &""
var set_back := 0
var resent_differ := 0


func _init(world: NetWorld) -> void:
	_world = world


# --- Reading ---


## Reads the world's part of a server's packet; nothing of it is used if it cannot be read whole. Returns false then.
func read(reader: NetReader) -> bool:
	var controlled := {}
	var inputs := {}
	var versions := {}
	var ran := {}
	var transit := {}
	for index in reader.varuint(MAX_CONTROLLED):
		var id := reader.varuint()
		controlled[id] = reader.varuint()
		inputs[id] = Vector3i(reader.varuint(), reader.varuint(), reader.varuint())
		versions[id] = reader.varuint()
		ran[id] = reader.varuint()
		if reader.u8() & NetEntries.CONTROLLED_IN_TRANSIT != 0:
			transit[id] = true
	var spaces: Array[SpaceIn] = []
	# [space, hold] each.
	var synced: Array[Vector2i] = []
	var removed: Array[int] = []
	var spawns: Array[SpawnIn] = []
	var updates: Array[UpdateIn] = []
	var despawns: Array[DespawnIn] = []
	var changes: Array[ChangeIn] = []
	var events: Array[NetEvent] = []
	var kinds := _world._kind_names.size()
	var entries := 0
	while not reader.failed and reader.remaining() > 0:
		entries += 1
		if entries > NetEntries.MAX_ENTRIES:
			return false
		match reader.u8():
			NetEntries.Type.SPACE:
				var space := SpaceIn.new()
				space.id = reader.varuint()
				space.key = reader.text(NetEntries.MAX_KEY_BYTES)
				space.range_start = reader.varuint()
				space.count = reader.varuint()
				space.manifest_hash = reader.u64()
				if space.id == NetSpace.GLOBAL:
					return false
				spaces.append(space)
			NetEntries.Type.SYNCED:
				var id := reader.varuint()
				synced.append(Vector2i(id, reader.varuint()))
			NetEntries.Type.REMOVED:
				removed.append(reader.varuint())
			NetEntries.Type.SPAWN:
				var spawn := SpawnIn.new()
				spawn.id = reader.varuint()
				spawn.generation = reader.u8()
				spawn.kind = reader.varuint()
				spawn.space = reader.varuint()
				spawn.owner = reader.varuint()
				spawn.epoch = reader.varuint()
				spawn.appear = reader.u32()
				spawn.tick = reader.u32()
				spawn.version = reader.varuint()
				spawn.jumps = reader.u8()
				spawn.flags = reader.u8()
				spawn.check = reader.u16()
				if spawn.flags & NetEntries.STATE_CARRIED != 0:
					spawn.carrier = reader.varuint()
				spawn.state = reader.bytes(reader.varuint(NetLayout.MAX_STATE_BYTES))
				if spawn.kind >= kinds or spawn.id == 0:
					return false
				spawns.append(spawn)
			NetEntries.Type.UPDATE:
				var update := UpdateIn.new()
				update.id = reader.varuint()
				update.tick = reader.u32()
				update.version = reader.varuint()
				update.jumps = reader.u8()
				update.flags = reader.u8()
				if update.flags & NetEntries.STATE_CARRIED != 0:
					update.carrier = reader.varuint()
				update.state = reader.bytes(reader.varuint(NetLayout.MAX_STATE_BYTES))
				updates.append(update)
			NetEntries.Type.DESPAWN:
				var despawn := DespawnIn.new()
				despawn.id = reader.varuint()
				despawn.generation = reader.u8()
				despawn.tick = reader.u32()
				despawn.reason = StringName(reader.text(NetEntries.MAX_REASON_BYTES))
				despawns.append(despawn)
			NetEntries.Type.CHANGE:
				var change := ChangeIn.new()
				change.id = reader.varuint()
				change.tick = reader.u32()
				change.owner = reader.varuint()
				change.space = reader.varuint()
				change.epoch = reader.varuint()
				changes.append(change)
			NetEntries.Type.EVENT:
				events.append(_read_event(reader))
			_:
				return false
	if reader.failed:
		return false
	_controlled_in = controlled
	_inputs_in = inputs
	_versions_in = versions
	_ran_in = ran
	_transit_in = transit
	_has_controlled_in = true
	_spaces_in.append_array(spaces)
	_synced_in.append_array(synced)
	_removed_in.append_array(removed)
	_spawns_in.append_array(spawns)
	_updates_in.append_array(updates)
	_despawns_in.append_array(despawns)
	_changes_in.append_array(changes)
	_events_in.append_array(events)
	return true


func _read_event(reader: NetReader) -> NetEvent:
	var event := NetEvent.new()
	event.id = reader.varuint()
	event.tick = reader.u32()
	event.lifetime = reader.varuint()
	var flags := reader.u8()
	var target := reader.varuint()
	if flags & NetEntries.EVENT_SPACE:
		event.space_id = target
	else:
		event.object_id = target
	if flags & NetEntries.EVENT_PLACE:
		event.has_place = true
		event.place = Vector3(reader.f32(), reader.f32(), reader.f32())
	event.name = StringName(reader.text(NetEvent.MAX_NAME_BYTES))
	for index in reader.varuint(NetEvent.MAX_ARGS):
		event.args.append(NetCodec.read_tagged(reader))
	if flags & ~(NetEntries.EVENT_SPACE | NetEntries.EVENT_PLACE) != 0 or (event.object_id == 0
			and not flags & NetEntries.EVENT_SPACE):
		reader.fail()
	return event


## Writes the client's part of its packet number [param seq]: the level spaces it holds with the numbers of their
## descriptions, the lives it ended on its own, and the frames of input and the commands not acknowledged.
func write(buffer: StreamPeerBuffer, seq: int) -> void:
	var held: Array[NetSpace] = []
	for space in _world.get_spaces():
		if not space.is_global() and space.held:
			held.append(space)
	held = held.slice(0, NetEntries.MAX_HELD)
	NetCodec.put_varuint(buffer, held.size())
	for space in held:
		NetCodec.put_varuint(buffer, space.id)
		NetCodec.put_varuint(buffer, space.hold)
	var tick := _world._session.get_tick()
	var resend := _world._session._clock.get_resend_ticks()
	var told: Array[Vector2i] = []
	for id: int in _claims:
		var claim := _claims[id]
		if told.size() < NetEntries.MAX_CLAIMS and (claim.y < 0 or tick - claim.y >= resend):
			told.append(Vector2i(id, claim.x))
	NetCodec.put_varuint(buffer, told.size())
	for pair in told:
		NetCodec.put_varuint(buffer, pair.x)
		buffer.put_u8(pair.y)
		_claims[pair.x].y = tick
	if not told.is_empty():
		_told[seq] = told
	_write_frames(buffer, seq, tick)
	_write_commands(buffer, seq)


# The frames of the window, by object and epoch, in their order; the window keeps the newest that fit its bounds: a
# frame counts its bytes and 2 more, a group 16 for its object, epoch and count.
func _write_frames(buffer: StreamPeerBuffer, seq: int, tick: int) -> void:
	var oldest := tick - ceili(NetEntries.FRAME_WINDOW_SECONDS * Engine.physics_ticks_per_second)
	var room := NetEntries.FRAME_WINDOW_BYTES
	var keep := _window.size()
	var kept_groups := {}
	while keep > 0 and _window.size() - keep < NetEntries.MAX_FRAMES and _window[keep - 1].tick > oldest:
		var frame := _window[keep - 1]
		var group := Vector2i(frame.id, frame.epoch)
		var size := frame.data.size() + 2 + (0 if kept_groups.has(group) else 16)
		if size > room:
			break
		kept_groups[group] = true
		room -= size
		keep -= 1
	if keep > 0:
		_window = _window.slice(keep)
	# [object, epoch] -> its frames.
	var groups := {}
	for frame in _window:
		var key := Vector2i(frame.id, frame.epoch)
		if not groups.has(key):
			groups[key] = []
		groups[key].append(frame)
	NetCodec.put_varuint(buffer, groups.size())
	for key: Vector2i in groups:
		var frames: Array = groups[key]
		NetCodec.put_varuint(buffer, key.x)
		NetCodec.put_varuint(buffer, key.y)
		NetCodec.put_varuint(buffer, frames.size())
		var number := 0
		for frame: FrameOut in frames:
			NetCodec.put_varuint(buffer, frame.number - number)
			number = frame.number
			NetCodec.put_varuint(buffer, frame.data.size())
			buffer.put_data(frame.data)
	if not _window.is_empty():
		_told_frames[seq] = _window[-1].number


# The commands not acknowledged, oldest first, as many as fit: each packet begins with the oldest, so one acknowledged
# means every command up to its newest has arrived.
func _write_commands(buffer: StreamPeerBuffer, seq: int) -> void:
	var room := mini(NetEntries.COMMAND_PACKET_BYTES, NetHost.MAX_PAYLOAD - buffer.get_size() - 1)
	var written := PackedByteArray()
	var count := 0
	var number := 0
	for command in _commands:
		if count == NetEntries.MAX_COMMANDS:
			break
		_command_buffer.clear()
		NetCodec.put_varuint(_command_buffer, command.number - number)
		NetCodec.put_varuint(_command_buffer, command.code)
		NetCodec.put_varuint(_command_buffer, command.frame)
		NetCodec.put_varuint(_command_buffer, command.object)
		if command.object != 0:
			NetCodec.put_varuint(_command_buffer, command.epoch)
		NetCodec.put_varuint(_command_buffer, command.data.size())
		_command_buffer.put_data(command.data)
		if written.size() + _command_buffer.get_size() > room:
			break
		written.append_array(_command_buffer.data_array)
		number = command.number
		count += 1
	NetCodec.put_varuint(buffer, count)
	buffer.put_data(written)
	if count > 0:
		_told_commands[seq] = number


## Takes the server's acknowledgement [param ack] with [param mask]: the lives told, the frames and the commands in the
## packets it covers have arrived. Lives of packets too old to be covered any more are told again.
func acknowledge(ack: int, mask: int) -> void:
	for seq: int in _told.keys():
		if NetStream.covers(ack, mask, seq):
			for pair: Vector2i in _told[seq]:
				if _claims.has(pair.x) and _claims[pair.x].x == pair.y:
					_claims.erase(pair.x)
			_told.erase(seq)
		elif seq < ack - 32:
			_told.erase(seq)
	_acked_frame = _newest_acked(_told_frames, ack, mask, _acked_frame)
	var acked := 0
	while acked < _window.size() and _window[acked].number <= _acked_frame:
		acked += 1
	if acked > 0:
		_window = _window.slice(acked)
	_acked_command = _newest_acked(_told_commands, ack, mask, _acked_command)
	acked = 0
	while acked < _commands.size() and _commands[acked].number <= _acked_command:
		acked += 1
	if acked > 0:
		_commands = _commands.slice(acked)


# The newest number that the packets in [param told] covered by [param ack] and [param mask] carried, or
# [param acked] if newer; those packets, and those too old to be covered any more, are forgotten.
static func _newest_acked(told: Dictionary, ack: int, mask: int, acked: int) -> int:
	for seq: int in told.keys():
		if NetStream.covers(ack, mask, seq):
			acked = maxi(acked, told[seq])
			told.erase(seq)
		elif seq < ack - 32:
			told.erase(seq)
	return acked


# --- Applying ---


## The apply phase: what came is used, then what waits for the display tick and has reached it.
func apply() -> void:
	var tick := _world._session.get_tick()
	var display := _world._session.get_display_tick()
	_forget_old(tick)
	if _has_controlled_in:
		for id: int in _controlled:
			if not _controlled_in.has(id):
				_roles_due[id] = true
				_stop_recording(_world._records.get(id))
		for id: int in _controlled_in:
			if not _controlled.has(id):
				_roles_due[id] = true
		# A copy in transit makes no frames and shows the server's object; once the flag goes it records again and its
		# prediction begins anew from the server's state.
		for id: int in _transit_in:
			if not _transit.has(id):
				_stop_recording(_world._records.get(id))
		for id: int in _transit:
			if not _transit_in.has(id):
				_roles_due[id] = true
		_controlled = _controlled_in
		_inputs = _inputs_in
		_versions = _versions_in
		_ran = _ran_in
		_transit = _transit_in
		_has_controlled_in = false
	_world._take_releases()
	if _world._quiet():
		return
	for id in _removed_in:
		_space_removed(id)
		if _world._quiet():
			return
	_removed_in.clear()
	for id in _released:
		var released := _world.find_space(id)
		if released != null and not released.held:
			_leave_space(released, NetWorld.SPACE_LEFT)
			if _world._quiet():
				return
	_released.clear()
	for despawn in _despawns_in:
		_take_despawn(despawn, tick)
	_despawns_in.clear()
	for spawn in _spawns_in:
		_take_spawn(spawn, tick)
		if _world._quiet():
			return
	_spawns_in.clear()
	for change in _changes_in:
		var record: NetWorld.Record = _world._records.get(change.id)
		if record != null and change.epoch > record.epoch:
			record.copy.changes.append([change.tick, change.owner, change.space, change.epoch])
			_changing[change.id] = true
	_changes_in.clear()
	for update in _updates_in:
		if not _take_update(update):
			return
	_updates_in.clear()
	for event in _events_in:
		_take_event(event, tick)
	_events_in.clear()
	for space in _spaces_in:
		_take_space(space)
		if _world._quiet():
			return
	_spaces_in.clear()
	for synced in _synced_in:
		_space_synced(synced.x, synced.y)
		if _world._quiet():
			return
	_synced_in.clear()
	_due(display)
	if _world._quiet():
		return
	if _announce_due:
		_announce_due = false
		var space := _world.find_space(_announced)
		if space != null and not space.is_global():
			_world._notifying += 1
			_world.space_announced.emit(space)
			_world._notifying -= 1


func _forget_old(tick: int) -> void:
	for id: int in _tombstones.keys():
		if _tombstones[id][1] <= tick:
			_tombstones.erase(id)
	for id: int in _event_ids.keys():
		if _event_ids[id] <= tick:
			_event_ids.erase(id)


# The client ended the life [param generation] of the object [param id] on its own, or did not make it: the server is
# told, at most once a round trip, until it has heard.
func _claim(id: int, generation: int) -> void:
	_claims[id] = Vector2i(generation, -1)


func _take_despawn(despawn: DespawnIn, tick: int) -> void:
	var record: NetWorld.Record = _world._records.get(despawn.id)
	# The server tells only the last life gone: a newer life's despawn ends an older copy too.
	if record != null and not _is_newer(record.copy.generation, despawn.generation):
		if record.copy.despawn_tick < 0:
			record.copy.despawn_tick = despawn.tick
			record.copy.despawn_reason = despawn.reason
			_despawning[record.id] = true
		if record.copy.generation == despawn.generation:
			return
	_bury(despawn.id, despawn.generation, tick)


func _take_spawn(spawn: SpawnIn, tick: int) -> void:
	var record: NetWorld.Record = _world._records.get(spawn.id)
	if record != null:
		if record.copy.generation == spawn.generation:
			# Sent again before it was acknowledged: its state, owner, space and epoch may be newer.
			if spawn.epoch > record.epoch:
				record.copy.changes.append([spawn.tick, spawn.owner, spawn.space, spawn.epoch])
				_changing[spawn.id] = true
			_add_state(record, spawn.tick, spawn.version, spawn.jumps, spawn.epoch, spawn.flags, spawn.carrier,
					spawn.state, true)
			return
		if not _is_newer(spawn.generation, record.copy.generation):
			return
		# A newer life of the object: the old one ends now.
		_end_copy(record, NetWorld.OUT_OF_VIEW)
		if _world._quiet():
			return
	var buried: Array = _tombstones.get(spawn.id, [])
	if not buried.is_empty() and not _is_newer(spawn.generation, buried[0]):
		return
	var space := _world.find_space(spawn.space)
	if space == null or not (space.is_global() or space.held):
		# The client has let the space go; the server, which sent it there, hears there is no copy.
		_claim(spawn.id, spawn.generation)
		return
	_claims.erase(spawn.id)
	_tombstones.erase(spawn.id)
	var kind_name: StringName = _world._kind_names[spawn.kind]
	var kind := _world._kinds.find(kind_name)
	var adoption := _world._adoption_for(kind_name, spawn.owner, spawn.check)
	var node := adoption.node if adoption != null else kind.scene.instantiate()
	# A new copy loses the parts only the server has before it enters the tree; an adopted node has none
	# ([method NetWorld.adopt]).
	if adoption == null:
		for part_path in kind.schema.server_only:
			var part := node.get_node_or_null(part_path)
			if part != null:
				part.get_parent().remove_child(part)
				part.free()
	NetWorld._run_as(kind.schema, node, NetStateCodec.Run.COPY)
	var layout := _world._layout_of_kind(kind_name, node)
	if layout == null or layout.check != spawn.check:
		node.free()
		push_error("NetWorld: the server's %s differs from this game's: the two games are not the same version."
				% kind_name)
		_world._session._end(NetSession.CloseReason.PROTOCOL_ERROR)
		return
	var created := _world._add_record(spawn.id, node, kind.schema, space)
	created.adoption = adoption
	created.kind = kind_name
	created.layout = layout
	created.owner = spawn.owner
	created.epoch = spawn.epoch
	created.copy = NetCopy.new()
	created.copy.generation = spawn.generation
	created.copy.appear_tick = spawn.appear
	_entering[spawn.id] = true
	_add_state(created, spawn.tick, spawn.version, spawn.jumps, spawn.epoch, spawn.flags, spawn.carrier, spawn.state,
			true)


func _take_update(update: UpdateIn) -> bool:
	var record: NetWorld.Record = _world._records.get(update.id)
	# A life that ended: the server has heard, or will hear, how.
	if record == null:
		return true
	return _add_state(record, update.tick, update.version, update.jumps, record.epoch, update.flags, update.carrier,
			update.state, false)


# Adds a state read from [param data] to the copy's buffer. Returns false, ending the session, if it cannot be read.
func _add_state(record: NetWorld.Record, tick: int, version: int, jumps: int, epoch: int, flags: int, carrier: int,
		data: PackedByteArray, appearing: bool) -> bool:
	var reader := NetReader.of(data)
	var state := NetCopy.State.new()
	state.tick = tick
	state.version = version
	state.carrier = carrier
	state.jumps = jumps
	state.epoch = epoch
	state.values = record.layout.read_state(reader, flags & NetEntries.STATE_OWNER != 0, appearing)
	if not reader.is_done():
		push_error("NetWorld: the state of %s cannot be read: the two games are not the same version." % record.label)
		_world._session._end(NetSession.CloseReason.PROTOCOL_ERROR)
		return false
	var copy := record.copy
	var last: NetCopy.State = null if copy.states.is_empty() else copy.states[-1]
	# The server sends a state the client has again, a check of the stream: it must be the same.
	var again := last != null and version == last.version and tick > last.tick
	if not copy.add_state(state, record.layout):
		return true
	_showing[record.id] = true
	if again and not record.layout.same(last.values, state.values, flags & NetEntries.STATE_OWNER != 0):
		resent_differ += 1
		_world._session._note("the state of %s sent again differs from the copy's" % record.label)
		push_warning("NetWorld: the state of %s sent again differs from the copy's state of the same version; the"
				% record.label + " server's is taken. The stream lost a change: a defect of the network.")
		last.values = state.values
	return true


func _take_event(event: NetEvent, tick: int) -> void:
	if _event_ids.has(event.id):
		return
	_event_ids[event.id] = tick + event.lifetime + ceili(TOMBSTONE_SECONDS * Engine.physics_ticks_per_second)
	if event.object_id == 0:
		# In the order of their ticks, as an object's.
		var index := _space_events.size()
		while index > 0 and _space_events[index - 1].tick > event.tick:
			index -= 1
		_space_events.insert(index, event)
		return
	var record: NetWorld.Record = _world._records.get(event.object_id)
	if record != null:
		record.copy.add_event(event)
		_showing[record.id] = true


# The player follows the level of [param entry] now. The newest such level wins: one still being made for an earlier
# announcement is let go; one the client holds already is not announced again.
func _take_space(entry: SpaceIn) -> void:
	if _announced == entry.id:
		return
	_announced = entry.id
	_world._session._note("level %d (%s) announced" % [entry.id, entry.key])
	var space := _world.find_space(entry.id)
	if space == null:
		space = NetSpace.new()
		space.id = entry.id
		space.key = entry.key
		space.range_start = entry.range_start
		space.count = entry.count
		space.manifest_hash = entry.manifest_hash
		_world._spaces[space.id] = space
	_announce_due = not space.held
	for other: NetSpace in _world.get_spaces():
		if other != space and not other.is_global() and other.state == NetSpace.State.PENDING:
			_leave_space(other, NetWorld.SPACE_LEFT)
			if _world._quiet():
				return


# Everything the description [param hold] of the level [param id] needs has come; one of an older description says
# nothing of this one.
func _space_synced(id: int, hold: int) -> void:
	var space := _world.find_space(id)
	if space == null or not space.held or space.hold != hold or space.synced or space.state != NetSpace.State.PENDING:
		return
	space.synced = true
	_world._session._note("level %d (%s) complete" % [id, space.key])
	# The level the player was in goes as this one comes.
	for other: NetSpace in _world.get_spaces():
		if other != space and not other.is_global() and other.state == NetSpace.State.ACTIVE:
			_leave_space(other, NetWorld.SPACE_LEFT)
			if _world._quiet():
				return
	var display := _world._session.get_display_tick()
	var ids: Array[int] = []
	for index in space.count:
		var record: NetWorld.Record = _world._records.get(space.range_start + index)
		if record != null and record.space == space and not record.copy.states.is_empty():
			ids.append(record.id)
	for object_id in _carriers_first(ids, display):
		var record: NetWorld.Record = _world._records.get(object_id)
		_write(record, _target(record, display), true, false)
		record.node.tree_entered.connect(_on_level_object_entered.bind(record.id), CONNECT_ONE_SHOT)
	_world._notifying += 1
	_world.space_synced.emit(space)
	_world._notifying -= 1


func _on_level_object_entered(id: int) -> void:
	var record: NetWorld.Record = _world._records.get(id)
	if record != null:
		_write(record, _target(record, _world._session.get_display_tick()), false, true)


func _space_removed(id: int) -> void:
	var space := _world.find_space(id)
	if space == null or space.is_global():
		return
	if _announced == id:
		_announced = 0
		_announce_due = false
	_world._session._note("level %d (%s) removed" % [id, space.key])
	_leave_space(space, NetWorld.SPACE_REMOVED)


## The client lets go of [param space]: its copies hear [param reason] and leave, the copies the world made are freed,
## the level's own nodes stay with the level. A copy whose received change takes it into another space goes there now,
## before its display tick, as the next level comes in now.
func _leave_space(space: NetSpace, reason: StringName) -> void:
	var ids: Array[int] = []
	for record: NetWorld.Record in _world._records.values():
		if record.space == space:
			ids.append(record.id)
	for id in ids:
		var record: NetWorld.Record = _world._records.get(id)
		if record == null:
			continue
		if record.copy.changes.any(func(change: Array) -> bool: return change[2] != space.id):
			_apply_changes(record, INF)
			if _world._quiet():
				return
			if _world._records.get(id) != record or record.space != space:
				continue
		_stop_recording(record)
		if _world._records.get(id) != record:
			continue
		_world._notify_despawning(record, reason)
		if _world._quiet():
			return
		if _world._records.get(id) != record:
			continue
		_world._drop(record)
		if record.authored:
			_world._release(record, false)
		else:
			# The server may think the object is somewhere the client still holds.
			_claim(id, record.copy.generation)
			_world._free(record)
	_world._forget_space(space)
	_world._notifying += 1
	_world.space_removed.emit(space)
	_world._notifying -= 1


# What waits for the display tick and has reached it: despawns (with their events first), changes, the activation of
# completed spaces, spawns.
func _due(display: float) -> void:
	for id: int in _despawning.keys():
		var record: NetWorld.Record = _world._records.get(id)
		if record == null or record.copy.despawn_tick < 0:
			_despawning.erase(id)
			continue
		var copy := record.copy
		if record.state == NetWorld.Record.State.ACTIVE and display < copy.despawn_tick:
			continue
		_deliver_events(record, copy.despawn_tick)
		if _world._records.get(id) == record:
			_end_copy(record, copy.despawn_reason)
		if _world._quiet():
			return
	for id: int in _changing.keys():
		var record: NetWorld.Record = _world._records.get(id)
		if record == null or record.copy.changes.is_empty():
			_changing.erase(id)
			continue
		_apply_changes(record, display)
		if _world._quiet():
			return
	for space: NetSpace in _world.get_spaces():
		if space.state == NetSpace.State.PENDING and space.synced and NetWorld._is_ready(space.root):
			_activate(space)
			if _world._quiet():
				return
	var batch: Array[int] = []
	for id: int in _entering.keys():
		var record: NetWorld.Record = _world._records.get(id)
		if record == null or record.state != NetWorld.Record.State.PENDING or record.authored:
			_entering.erase(id)
		elif record.space.state == NetSpace.State.ACTIVE \
				and (display >= record.copy.appear_tick or _controlled.has(record.id)):
			batch.append(record.id)
	_insert_batch(batch)
	if _world._quiet():
		return
	_notify_roles()


func _apply_changes(record: NetWorld.Record, display: float) -> void:
	var copy := record.copy
	while not copy.changes.is_empty():
		var change: Array = copy.changes[0]
		if record.state == NetWorld.Record.State.ACTIVE and display < change[0]:
			return
		copy.changes.pop_front()
		if change[3] <= record.epoch:
			continue
		var space := _world.find_space(change[2])
		if space == null or not (space.is_global() or space.held):
			# It went to a space the client no longer has, and the server tells nothing more of it there.
			_claim(record.id, copy.generation)
			_end_copy(record, NetWorld.OUT_OF_VIEW)
			return
		var previous_owner := record.owner
		var previous_space := record.space
		record.owner = change[1]
		record.epoch = change[3]
		if record.adoption != null and record.owner != _world._session.get_slot_id():
			# The player's own node is not another's object: it is given back, and a copy of its own comes.
			end_released(record)
			return
		if space != record.space:
			record.space = space
			if record.state == NetWorld.Record.State.ACTIVE and record.adoption != null:
				# The game's node stays where it is; it waits parked while its level is not in play.
				if space.state != NetSpace.State.ACTIVE:
					record.state = NetWorld.Record.State.PENDING
					record.copy.codec_frame = -1
					_entering[record.id] = true
					_world._park(record.adoption)
			elif record.state == NetWorld.Record.State.ACTIVE:
				var node_owner := NetWorld._detach(record.node)
				if space.state == NetSpace.State.ACTIVE:
					NetWorld._put_under(record.node, space.root, node_owner)
				else:
					record.state = NetWorld.Record.State.PENDING
					_entering[record.id] = true
		_world._notifying += 1
		if record.owner != previous_owner and record.notified:
			_world.owner_changed.emit(record.node, previous_owner)
		if record.space != previous_space and record.notified and _world._records.get(record.id) == record:
			_world.space_changed.emit(record.node, previous_space)
		_world._notifying -= 1
		if _world._records.get(record.id) != record or _world._quiet():
			return


func _activate(space: NetSpace) -> void:
	if space.root is Node3D and not (space.root as Node3D).global_transform.is_equal_approx(Transform3D.IDENTITY):
		push_error("NetWorld: the root of space %d (%s) must stay at the origin, without rotation or scale."
				% [space.id, space.key])
	space.state = NetSpace.State.ACTIVE
	var batch: Array[int] = []
	for index in space.count:
		var record: NetWorld.Record = _world._records.get(space.range_start + index)
		if record == null or record.space != space or record.state != NetWorld.Record.State.PENDING:
			continue
		record.state = NetWorld.Record.State.ACTIVE
		record.copy.shown = _read_raw(record)
		batch.append(record.id)
	for record: NetWorld.Record in _world._records.values():
		if record.space == space and not record.authored and record.state == NetWorld.Record.State.PENDING:
			batch.append(record.id)
	_insert_batch(batch)
	if _world._quiet():
		return
	_world._notifying += 1
	_world.space_activated.emit(space)
	_world._notifying -= 1


# Puts the copies of [param batch] that are not in the tree yet into it, carriers before their passengers, then each in
# play hears it is spawned. A passenger whose carrier's copy is not in play waits: it comes into play in its place.
func _insert_batch(batch: Array[int]) -> void:
	var inserted: Array[int] = []
	var display := _world._session.get_display_tick()
	for id in _carriers_first(batch, display):
		var record: NetWorld.Record = _world._records.get(id)
		if record == null:
			continue
		if record.state == NetWorld.Record.State.PENDING:
			var target := _target(record, display)
			if target[2] != 0 and _carrier_copy(record, target[2]) == null:
				continue
			_insert(record, target)
			if _world._quiet():
				return
		if _world._records.get(id) == record and record.state == NetWorld.Record.State.ACTIVE:
			inserted.append(id)
			_showing[id] = true
	for id in inserted:
		var record: NetWorld.Record = _world._records.get(id)
		if record != null:
			record.copy.role = _role_of(id)
			_start_recording(record)
			if _world._records.get(id) != record:
				continue
			_world._notify_spawned(id)
			if _world._quiet():
				return


func _insert(record: NetWorld.Record, target: Array) -> void:
	if record.adoption != null:
		# The game's node stays where it is, in the tree: it jumps to its place and comes out of its parking.
		_write(record, target, true, true)
		record.state = NetWorld.Record.State.ACTIVE
		_world._unpark(record.adoption)
		return
	_write(record, target, true, false)
	record.node.tree_entered.connect(_on_copy_entered.bind(record.id, target), CONNECT_ONE_SHOT)
	record.space.root.add_child(record.node)
	if _world._records.get(record.id) == record:
		record.state = NetWorld.Record.State.ACTIVE


func _on_copy_entered(id: int, target: Array) -> void:
	var record: NetWorld.Record = _world._records.get(id)
	if record != null:
		_write(record, target, false, true)


# The copy leaves the play: it hears [param reason], then it is freed and its number is remembered. Copies inside it
# stay until the server ends them: its game may have taken them out of this object meanwhile.
func _end_copy(record: NetWorld.Record, reason: StringName) -> void:
	_stop_recording(record)
	if _world._records.get(record.id) != record:
		return
	_world._notify_despawning(record, reason)
	if _world._records.get(record.id) != record:
		return
	for inner in _world._with_inner(record):
		if inner != record:
			_take_out(inner)
	_bury(record.id, record.copy.generation, _world._session.get_tick())
	_world._drop(record)
	_world._free(record)


# Puts the copy [param inner] under the root of its space, where it was.
func _take_out(inner: NetWorld.Record) -> void:
	var node := inner.node
	var frame := NetLayout.frame_of(node, inner.space.root)
	var node_owner := NetWorld._detach(node)
	if node is Node3D:
		(node as Node3D).transform = frame * (node as Node3D).transform
	NetWorld._put_under(node, inner.space.root, node_owner)


func _bury(id: int, generation: int, tick: int) -> void:
	var buried: Array = _tombstones.get(id, [])
	if buried.is_empty() or _is_newer(generation, buried[0]):
		_tombstones[id] = [generation, tick + ceili(TOMBSTONE_SECONDS * Engine.physics_ticks_per_second)]


# Whether generation [param first] is newer than [param second], counting round 256.
static func _is_newer(first: int, second: int) -> bool:
	var step := (first - second) & 0xFF
	return step > 0 and step < 128


func _role_of(id: int) -> NetWorld.Role:
	if not _controlled.has(id):
		return NetWorld.Role.OBSERVER
	var record: NetWorld.Record = _world._records.get(id)
	if record != null and record.copy.predictor != null and record.copy.predictor.epoch >= 0:
		return NetWorld.Role.PREDICTED
	return NetWorld.Role.CONTROLLED


func _notify_roles() -> void:
	for id: int in _roles_due.keys():
		_roles_due.erase(id)
		var record: NetWorld.Record = _world._records.get(id)
		if record == null or not record.notified or record.done:
			continue
		# Also a copy back from a transit, whose role stays.
		_start_recording(record)
		if _world._records.get(id) != record:
			continue
		var role := _role_of(id)
		if role == record.copy.role:
			continue
		record.copy.role = role
		var method := record.schema.role_method
		if not method.is_empty() and record.node.has_method(method):
			_world._notifying += 1
			record.node.call(method, role)
			_world._notifying -= 1
			if _world._quiet():
				return


## The player's controlled objects and their epochs, by number.
func get_controlled() -> Dictionary:
	return _controlled


## Of the player's controlled object number [param id], as the server last told: the last frame of input it applied
## (x), the server tick it applied it at (y) and how many frames waited there (z); zero if none.
func get_input_status(id: int) -> Vector3i:
	return _inputs.get(id, Vector3i.ZERO)


## Whether the player's controlled object number [param id] is in transit, as the server last told
## ([method NetWorld.set_in_transit]).
func is_in_transit(id: int) -> bool:
	return _transit.has(id)


## The prediction of the player's controlled object number [param id] ([NetPredictor]), or null if its game does not
## predict it now.
func get_predictor(id: int) -> NetPredictor:
	var record: NetWorld.Record = _world._records.get(id)
	return record.copy.predictor if record != null and record.copy != null else null


## Counts a correction of the prediction of [param record] that moved it [param error] m, for [param reason].
func count_correction(record: NetWorld.Record, error: float, reason: StringName) -> void:
	corrections += 1
	last_correction = error
	last_correction_reason = reason
	_world._session._note("the prediction of %s corrected by %.3f m: %s" % [record.label, error, reason])


## Adds what the client's side of the stream knows to [param facts] ([method NetSession.get_debug_facts]).
func add_debug_facts(facts: Dictionary) -> void:
	var roles := {"controlled": 0, "predicted": 0, "observer": 0}
	var identities: Array[PackedInt64Array] = []
	for record: NetWorld.Record in _world._records.values():
		if record.state != NetWorld.Record.State.ACTIVE:
			continue
		match _role_of(record.id):
			NetWorld.Role.PREDICTED:
				roles.predicted += 1
			NetWorld.Role.CONTROLLED:
				roles.controlled += 1
			_:
				roles.observer += 1
		identities.append(PackedInt64Array([record.id, record.owner, record.space.id, record.epoch]))
	facts["copies"] = roles
	facts["digest"] = NetWorld._digest_of(identities)
	facts["objects"] = identities.size()
	facts["followed"] = _announced
	facts["corrections"] = corrections
	facts["last_correction_m"] = snappedf(last_correction, 0.001)
	facts["last_correction_reason"] = str(last_correction_reason)
	facts["set_back"] = set_back
	facts["resent_differ"] = resent_differ
	facts["commands_sent"] = _command
	facts["commands_waiting"] = _commands.size()
	facts["frames_waiting"] = _window.size()


## The input phase: a frame of the player's input for each controlled copy in play that records it. The player's
## choices made since the last frame go before it.
func gather() -> void:
	for id: int in _controlled.keys():
		_observe_choices(_world._records.get(id))
		if _world._quiet():
			return
	_frame += 1
	var tick := _world._session.get_tick()
	for id: int in _controlled.keys():
		var record: NetWorld.Record = _world._records.get(id)
		if record == null or record.copy.recording == null or record.state != NetWorld.Record.State.ACTIVE \
				or not record.node.is_inside_tree():
			continue
		_frame_buffer.clear()
		_world._notifying += 1
		record.schema.input.write_frame(record.node, record.copy.recording, _frame_buffer)
		_world._notifying -= 1
		if _world._quiet():
			return
		# A frame goes every tick, also one with nothing given: the server knows the player is there.
		if _world._records.get(id) != record or record.copy.recording == null:
			continue
		if _frame_buffer.get_size() > NetEntries.MAX_INPUT_BYTES:
			push_error("NetWorld: a frame of input of %s takes %d bytes, more than %d; it does not go."
					% [record.label, _frame_buffer.get_size(), NetEntries.MAX_INPUT_BYTES])
			continue
		var frame := FrameOut.new()
		frame.id = id
		frame.epoch = _controlled[id]
		frame.number = _frame
		frame.tick = tick
		frame.data = _frame_buffer.data_array
		_window.append(frame)
		if record.copy.predictor != null:
			record.copy.predictor.take_frame(frame.number, frame.epoch, frame.data)
			if _world._quiet():
				return


## A command of the player ([method NetSession.send_command]): [param code] with the bytes of its arguments, for the
## object number [param id] (0: the slot), after the last frame made. Returns its number, or 0 if it does not go: the
## object is not a copy in play that the player controls, or too many commands wait.
func add_command(code: int, data: PackedByteArray, id: int) -> int:
	var record: NetWorld.Record = _world._records.get(id)
	if id != 0 and (record == null or record.state != NetWorld.Record.State.ACTIVE or not _controlled.has(id)) \
			or _commands.size() >= NetEntries.MAX_WAITING_COMMANDS:
		return 0
	_command += 1
	var command := CommandOut.new()
	command.number = _command
	command.code = code
	command.frame = _frame
	command.object = id
	command.epoch = _controlled.get(id, 0)
	command.data = data
	_commands.append(command)
	return _command


# The recording of the player's input for the copy of [param record] starts if the player controls it, it is not in
# transit and its schema has an input source: as the copy comes into play, the player gets control or the transit
# ends, before the game's code hears of it, so that no input given then is lost.
func _start_recording(record: NetWorld.Record) -> void:
	if record.copy.recording != null or record.schema.input == null or not _controlled.has(record.id) \
			or _transit.has(record.id) or record.state != NetWorld.Record.State.ACTIVE:
		return
	_world._notifying += 1
	var recording := record.schema.input.start_recording(record.node)
	_world._notifying -= 1
	if _world._records.get(record.id) == record:
		record.copy.recording = recording
		# A codec that predicts runs the object at once once the server's first state after a frame is here.
		if record.schema.codec != null and record.schema.codec.predicts():
			record.copy.predictor = NetPredictor.new(_world, record.id)
		_begin_choices(record)


# The recording of the player's input for the copy of [param record] ends, if it has one: the player controls it no
# more, or it leaves. Its prediction ends first: the copy shows the server's object again.
func _stop_recording(record: NetWorld.Record) -> void:
	if record == null or record.copy == null or record.copy.recording == null:
		return
	var predictor := record.copy.predictor
	record.copy.predictor = null
	if predictor != null:
		predictor.end(record)
		_roles_due[record.id] = true
	_end_choices(record)
	var recording := record.copy.recording
	record.copy.recording = null
	_world._notifying += 1
	record.schema.input.stop_recording(record.node, recording)
	_world._notifying -= 1


## Reconciliation, after the apply phase: each controlled copy takes the server's answers to the player's choices, and
## each predicted one compares its prediction with the server's state after the last frame the server applied, once
## that state is here ([NetPredictor]).
func reconcile() -> void:
	for id: int in _controlled.keys():
		_observe_choices(_world._records.get(id))
		_settle_choices(_world._records.get(id))
		if _world._quiet():
			return
		var record: NetWorld.Record = _world._records.get(id)
		if record == null or record.copy.predictor == null or not _inputs.has(id) or not _versions.has(id):
			continue
		var status: Vector3i = _inputs[id]
		record.copy.predictor.reconcile(status.x, _versions[id], _controlled[id])
		if _world._quiet():
			return


# --- Choices ---


# The player chooses for the copy of [param record] from now on ([member NetProperty.choice]): its choices begin as the
# server's newest state has them, and the copy gets them. An adopted node never shown keeps its own: they go to the
# server as the player's first choices.
func _begin_choices(record: NetWorld.Record) -> void:
	var copy := record.copy
	if record.layout.choices.is_empty() or copy.states.is_empty():
		return
	var values := copy.states[-1].values
	if copy.shown.size() < values.size():
		copy.shown.resize(values.size())
	for index in record.layout.choices:
		copy.desired.append(values[index])
		copy.observed.append(null)
		copy.choice_commands.append(0)
	for index in record.layout.choices:
		if record.adoption == null or copy.shown[index] != null:
			copy.shown[index] = values[index]
			_put_choice(record, index, values[index])
			if _world._records.get(record.id) != record or _world._quiet():
				return


# The player no longer chooses for the copy of [param record]: it shows the server's values again.
func _end_choices(record: NetWorld.Record) -> void:
	var copy := record.copy
	if copy.desired.is_empty():
		return
	copy.desired.clear()
	copy.observed.clear()
	copy.choice_commands.clear()
	for index in record.layout.choices:
		if index < copy.shown.size():
			copy.shown[index] = null
	_showing[record.id] = true


# The player's game changed choices of the copy of [param record]: each new value goes to the server as a command after
# the last frame made ([constant NetSession.CHOICE_COMMAND]). A value the property does not allow, or too large for a
# command, comes back at once.
func _observe_choices(record: NetWorld.Record) -> void:
	if record == null or record.copy.desired.is_empty() or record.state != NetWorld.Record.State.ACTIVE \
			or not record.node.is_inside_tree():
		return
	var copy := record.copy
	for position in copy.desired.size():
		var index := record.layout.choices[position]
		var property := record.schema.properties[index]
		var raw: Variant = property.read(record.node)
		if raw == null or typeof(raw) == typeof(copy.observed[position]) and raw == copy.observed[position]:
			continue
		var type := record.layout.types[index]
		var allowed := property.allows(record.node, raw)
		var value: Variant = NetCodec.quantize(type, raw, property.precision) if allowed else null
		if allowed and NetCodec.equal(type, value, copy.desired[position]):
			copy.observed[position] = raw
			continue
		if allowed:
			_command_buffer.clear()
			NetCodec.put_varuint(_command_buffer, index)
			NetCodec.write(_command_buffer, type, value, property.precision)
			var payload := _command_buffer.data_array
			_command_buffer.clear()
			NetCodec.write(_command_buffer, TYPE_PACKED_BYTE_ARRAY, payload, 0.0)
			allowed = _command_buffer.get_size() <= NetEntries.MAX_COMMAND_BYTES
		if allowed:
			var code: int = _world._session._commands[NetSession.CHOICE_COMMAND].code
			var number := add_command(code, _command_buffer.data_array, record.id)
			# With too many commands waiting, the choice goes once fewer wait.
			if number != 0:
				copy.desired[position] = value
				copy.observed[position] = raw
				copy.choice_commands[position] = number
			continue
		_put_choice(record, index, copy.desired[position])
		if _world._records.get(record.id) != record or _world._quiet() or copy.desired.is_empty():
			return
		copy.observed[position] = property.read(record.node)
		_refused(record, property.path, copy.desired[position])
		if _world._records.get(record.id) != record or _world._quiet() or copy.desired.is_empty():
			return


# The server's answers to the player's choices of the copy of [param record], once the copy has the state the owner
# section names: a choice whose command is not done yet waits; one the state has is taken; otherwise the copy gets the
# server's value, and the player hears of the choice refused.
func _settle_choices(record: NetWorld.Record) -> void:
	if record == null or record.copy.desired.is_empty() or record.copy.states.is_empty() \
			or not _versions.has(record.id) or record.copy.states[-1].version < _versions[record.id] \
			or record.state != NetWorld.Record.State.ACTIVE or not record.node.is_inside_tree():
		return
	var copy := record.copy
	var values := copy.states[-1].values
	var ran: int = _ran.get(record.id, 0)
	for position in copy.desired.size():
		var pending := copy.choice_commands[position]
		var index := record.layout.choices[position]
		if pending > ran or values[index] == null:
			continue
		copy.choice_commands[position] = 0
		if NetCodec.equal(record.layout.types[index], values[index], copy.desired[position]):
			continue
		var property := record.schema.properties[index]
		copy.desired[position] = values[index]
		if copy.predictor != null:
			copy.predictor.take_choice(position, values[index])
		_put_choice(record, index, values[index])
		if _world._records.get(record.id) != record or _world._quiet() or copy.desired.is_empty():
			return
		copy.observed[position] = property.read(record.node)
		if pending != 0:
			_refused(record, property.path, values[index])
		elif property.notify and record.node.has_method(record.schema.changed_method):
			_world._notifying += 1
			record.node.call(record.schema.changed_method, property.path)
			_world._notifying -= 1
		if _world._records.get(record.id) != record or _world._quiet() or copy.desired.is_empty():
			return


# Writes [param value] of the choice at [param index] on the copy of [param record], if it has another.
func _put_choice(record: NetWorld.Record, index: int, value: Variant) -> void:
	var property := record.schema.properties[index]
	var now: Variant = property.read(record.node)
	if value != null and not (typeof(now) == typeof(value) and now == value):
		_world._notifying += 1
		property.write(record.node, value)
		_world._notifying -= 1


# The player's choice of [param path] for the copy of [param record] was not taken: it has [param value] again.
func _refused(record: NetWorld.Record, path: NodePath, value: Variant) -> void:
	_world._notifying += 1
	_world.choice_refused.emit(record.node, path, value)
	_world._notifying -= 1


## The session ends: every recording of the player's input ends, while the copies are still there.
func stop_recordings() -> void:
	for record: NetWorld.Record in _world._records.values():
		_stop_recording(record)


## The copy of [param record] gives back the game's node it took ([method NetWorld.adopt]): the game let it go, or the
## object got another owner. The copy leaves, and the server, told the client has no copy, sends a copy of its own.
func end_released(record: NetWorld.Record) -> void:
	_claim(record.id, record.copy.generation)
	_end_copy(record, NetWorld.RELEASED)


## The game let go of the space number [param id]: it is left in the next apply phase.
func release(id: int) -> void:
	if not _released.has(id):
		_released.append(id)


## The game freed the copy of [param record], or the root of its space: the server is told the client does not have
## it.
func lost(record: NetWorld.Record) -> void:
	_claim(record.id, record.copy.generation)


## The level the player follows now, as the server last said; 0 for none.
func get_announced() -> int:
	return _announced


## The number of a new description of a level ([member NetSpace.hold]).
func next_hold() -> int:
	_last_hold += 1
	return _last_hold


# --- Display ---


## Sets every copy in play to the display tick and hands out the events whose tick has come.
func show() -> void:
	var display := _world._session.get_display_tick()
	if display < 0.0:
		return
	# A carried copy's place is written relative to its carriers as shown this tick: the carried copies wait for the
	# others, then each for its carriers.
	var carried := {}
	for id: int in _showing.keys():
		var record: NetWorld.Record = _world._records.get(id)
		if record == null or record.state != NetWorld.Record.State.ACTIVE or record.done:
			_showing.erase(id)
			continue
		var pair := record.copy.around(display)
		if (pair[0] != null and pair[0].carrier != 0) or (pair[1] != null and pair[1].carrier != 0):
			carried[id] = pair
			continue
		_show_copy(id, record, _target_at(record, pair, display), display)
		if _world._quiet():
			return
	for turn in NetWorld.MAX_CARRIERS + 1:
		for id: int in carried.keys():
			var pair: Array[NetCopy.State] = carried[id]
			# The last round shows the rest whatever they ride on: copies whose states came at different ticks may
			# ride on each other for a while.
			if turn < NetWorld.MAX_CARRIERS and _waits(pair, carried, id):
				continue
			carried.erase(id)
			var record: NetWorld.Record = _world._records.get(id)
			if record == null or record.state != NetWorld.Record.State.ACTIVE or record.done:
				continue
			_show_copy(id, record, _target_at(record, pair, display), display)
			if _world._quiet():
				return
		if carried.is_empty():
			break
	_check_walk()
	var waiting: Array[NetEvent] = []
	for event in _space_events:
		if event.tick > display:
			waiting.append(event)
			continue
		if display > event.tick + event.lifetime:
			continue
		var space := _world.find_space(event.space_id)
		if space == null or space.state == NetSpace.State.REMOVED:
			continue
		if space.state != NetSpace.State.ACTIVE:
			waiting.append(event)
			continue
		_world._notifying += 1
		_world.space_event.emit(space, event.name, event.args, event.place if event.has_place else null)
		_world._notifying -= 1
		if _world._quiet():
			return
	_space_events = waiting


# Shows [param target] on the copy and hands it its events; a copy left at rest is shown no more until something of it
# changes.
func _show_copy(id: int, record: NetWorld.Record, target: Array, display: float) -> void:
	var copy := record.copy
	if not copy.states.is_empty():
		var changed := _write(record, target, true, true)
		copy.forget_before(display)
		if not changed.is_empty() and record.node.has_method(record.schema.changed_method):
			_world._notifying += 1
			for property_path in changed:
				if _world._records.get(id) != record:
					break
				record.node.call(record.schema.changed_method, property_path)
			_world._notifying -= 1
	if _world._records.get(id) == record:
		_deliver_events(record, display)
	if _world._records.get(id) == record and _at_rest(record, display):
		_showing.erase(id)


# Whether nothing of the copy changes until something comes for it: its last state is shown and none waits for the
# display tick, no event waits, its place depends on no carrier and no other node, and its codec does not show it in
# every tick.
static func _at_rest(record: NetWorld.Record, display: float) -> bool:
	var copy := record.copy
	# A copy its player's game predicts, or may start to, runs by itself.
	if copy.states.size() > 1 or not copy.events.is_empty() or copy.shown_carrier != 0 or copy.predictor != null:
		return false
	if record.layout.codec != null and record.layout.codec.shows_every_tick():
		return false
	if not copy.states.is_empty() and (copy.states[0].tick > display or copy.states[0].carrier != 0):
		return false
	return NetLayout.frame_of(record.node, record.space.root) == Transform3D.IDENTITY


# A walk over the copies in play checks each for foreign writes once in [constant CHECK_TICKS] ticks. A copy at rest
# that the game put under another node is shown each tick again: its place depends on that node now.
func _check_walk() -> void:
	if _check_at >= _check_ids.size():
		_check_ids = _world._records.keys()
		_check_at = 0
	var end := mini(_check_at + ceili(_check_ids.size() / float(CHECK_TICKS)), _check_ids.size())
	while _check_at < end:
		var record: NetWorld.Record = _world._records.get(_check_ids[_check_at])
		_check_at += 1
		if record == null or record.state != NetWorld.Record.State.ACTIVE or record.done:
			continue
		_check_foreign_writes(record)
		if not _showing.has(record.id) \
				and NetLayout.frame_of(record.node, record.space.root) != Transform3D.IDENTITY:
			_showing[record.id] = true


# The values to show at [param display], as [method _target_at] gives them.
func _target(record: NetWorld.Record, display: float) -> Array:
	return _target_at(record, record.copy.around(display), display)


# The values to show at [param display] from [param pair], the states around it: the two blended, or the nearest one;
# [values, jumps, carrier]. Across a change of carrier the two are blended where they are in the space, and the values
# are relative to no carrier.
func _target_at(record: NetWorld.Record, pair: Array[NetCopy.State], display: float) -> Array:
	var before := pair[0]
	var after := pair[1]
	if before == null:
		return [[], -1, 0] if after == null else [after.values, after.jumps, after.carrier]
	if after == null or after.jumps != before.jumps or after.epoch != before.epoch:
		return [before.values, before.jumps, before.carrier]
	var weight := (display - before.tick) / float(after.tick - before.tick)
	if after.carrier == before.carrier:
		return [record.layout.blend(before.values, after.values, weight, record.node), before.jumps, before.carrier]
	var from := _in_space(record, before)
	var to := _in_space(record, after)
	# A carrier's copy is not there: the copy keeps the state before, as at a jump.
	if from.is_empty() or to.is_empty():
		return [before.values, before.jumps, before.carrier]
	return [record.layout.blend(from, to, weight, record.node), before.jumps, 0]


# The values of [param state] with those that place the copy relative to its space ([method NetLayout.frame_of]),
# where its carrier's copy is shown now; empty if that copy is not there.
func _in_space(record: NetWorld.Record, state: NetCopy.State) -> Array:
	if state.carrier == 0:
		return state.values
	var holder := _carrier_copy(record, state.carrier)
	if holder == null:
		return []
	var on := _frame_on(record, holder)
	var plain := NetLayout.frame_of(record.node, record.space.root)
	var values := state.values.duplicate()
	for index in record.layout.types.size():
		var property := record.schema.properties[index]
		if property.is_placing() and values[index] != null:
			values[index] = property.moved(record.node, values[index], on, plain)
	if record.layout.codec != null and values[-1] != null:
		values[-1] = record.layout.codec.transformed(values[-1], plain * on.affine_inverse())
	return values


# Whether the copy whose states around the display tick are [param pair] rides on one of [param others] other than
# itself: the carriers its place is written relative to go first.
static func _waits(pair: Array[NetCopy.State], others: Dictionary, id: int) -> bool:
	for state in pair:
		if state != null and state.carrier != 0 and state.carrier != id and others.has(state.carrier):
			return true
	return false


# [param ids] in an order where a copy comes after the copies it rides on at [param display], when they are among
# them: a passenger's place is written relative to its carriers'.
func _carriers_first(ids: Array[int], display: float) -> Array[int]:
	var left := {}
	for id in ids:
		left[id] = true
	var ordered: Array[int] = []
	var rest := ids
	for _turn in NetWorld.MAX_CARRIERS + 1:
		var later: Array[int] = []
		for id in rest:
			var record: NetWorld.Record = _world._records.get(id)
			if record != null and _waits(record.copy.around(display), left, id):
				later.append(id)
				continue
			left.erase(id)
			ordered.append(id)
		rest = later
		if rest.is_empty():
			break
	ordered.append_array(rest)
	return ordered


# The copy of [param carrier] that a passenger's place is written relative to, null for none. Null too while it is not
# in play yet (a level's own objects are in their places from the start) or not in the passenger's space: the
# passenger's place is not written then, it stays where it was.
func _carrier_copy(record: NetWorld.Record, carrier: int) -> NetWorld.Record:
	if carrier == 0:
		return null
	var holder: NetWorld.Record = _world._records.get(carrier)
	if holder == null or holder.space != record.space or not holder.node is Node3D or not record.node is Node3D \
			or (not holder.authored and holder.state != NetWorld.Record.State.ACTIVE):
		return null
	return holder


# What the values placing the copy are relative to: [method NetLayout.frame_of], or on [param holder], the carrier
# copy's root.
static func _frame_on(record: NetWorld.Record, holder: NetWorld.Record) -> Transform3D:
	var frame := NetLayout.frame_of(record.node, record.space.root)
	if holder != null:
		frame = NetLayout.place_of(holder.node as Node3D, holder.space.root).affine_inverse() * frame
	return frame


# Writes the values of [param target] that differ from those shown: the placing ones with [param placing], the others
# with [param rest]. The codec's state places a copy outside the tree and is shown on one in it, unless its carrier's
# copy is not there. Returns the paths of the changed properties marked notify.
func _write(record: NetWorld.Record, target: Array, placing: bool, rest: bool) -> Array[NodePath]:
	var changed: Array[NodePath] = []
	var values: Array = target[0]
	var copy := record.copy
	if values.is_empty():
		return changed
	if copy.shown.size() != values.size():
		copy.shown.resize(values.size())
	var properties := record.schema.properties
	var jumped: bool = copy.shown_jumps >= 0 and target[1] != copy.shown_jumps
	var carrier: int = target[2]
	var holder := _carrier_copy(record, carrier)
	# A predicted copy runs by itself: only the values that neither place it nor belong to its codec are written.
	var predicted := copy.predictor != null and copy.predictor.epoch >= 0
	placing = placing and not predicted
	# The place of a copy whose carrier is not there stays as it is, and its jump waits for the place.
	var waits := placing and carrier != 0 and holder == null
	placing = placing and not waits
	var frame := _frame_on(record, holder)
	for index in record.layout.types.size():
		var value: Variant = values[index]
		var property := properties[index]
		if value == null or (property.is_placing() and not placing) or (not property.is_placing() and not rest):
			continue
		# The choices of a copy the player controls are the player's once shown; an adopted node keeps its own.
		if property.choice and _controlled.has(record.id) and (record.adoption != null or copy.shown[index] != null):
			continue
		var same: bool = copy.shown[index] != null and typeof(copy.shown[index]) == typeof(value) \
				and copy.shown[index] == value
		# The place of an object inside another node or on a carrier is written again: that one may have moved. So is
		# one shown relative to another carrier before.
		if same and (not property.is_placing() or frame == Transform3D.IDENTITY and carrier == copy.shown_carrier):
			continue
		property.write(record.node, value, frame)
		if not same and copy.shown[index] != null and property.notify:
			changed.append(property.path)
		copy.shown[index] = value
	if waits:
		return changed
	var codec := record.layout.codec
	if codec != null and values[-1] != null and (placing or rest) and not predicted:
		if not record.node.is_inside_tree():
			codec.place_copy(record.node, values[-1], frame)
			copy.shown[-1] = values[-1]
		# Once a tick: a copy that has just entered the tree was shown as it entered.
		elif copy.codec_frame != Engine.get_physics_frames():
			codec.show_copy(record.node, values[-1], frame, jumped or copy.codec_frame < 0)
			copy.codec_frame = Engine.get_physics_frames()
			copy.shown[-1] = values[-1]
	copy.shown_jumps = target[1]
	if placing:
		copy.shown_carrier = carrier
	elif predicted:
		# A predicted copy shows its own state, which rides on nothing ([NetPredictor]).
		copy.shown_carrier = 0
	if jumped and not predicted and record.node.is_inside_tree():
		record.node.reset_physics_interpolation()
	return changed


# The values the object has now, as they are, for the comparison of foreign writes, and its codec's state; the placing
# ones and the codec's state are null while the carrier they are relative to is not there.
func _read_raw(record: NetWorld.Record) -> Array:
	var carrier := record.copy.shown_carrier
	var holder := _carrier_copy(record, carrier)
	var frame := _frame_on(record, holder)
	var lost := carrier != 0 and holder == null
	var values := []
	for property in record.schema.properties:
		values.append(null if lost and property.is_placing() else property.read(record.node, frame))
	if record.layout.codec != null:
		values.append(null if lost else record.layout.codec.capture(record.node, frame))
	return values


# A value of a copy that something other than the stream changed is written back, with a warning: a copy's state
# has one writer, the stream.
func _check_foreign_writes(record: NetWorld.Record) -> void:
	var copy := record.copy
	var holder := _carrier_copy(record, copy.shown_carrier)
	var frame := _frame_on(record, holder)
	var predicted := copy.predictor != null and copy.predictor.epoch >= 0
	for index in mini(copy.shown.size(), record.layout.types.size()):
		var property := record.schema.properties[index]
		var shown: Variant = copy.shown[index]
		if shown == null or (property.display != NetProperty.Display.SNAP
				and property.display != NetProperty.Display.HOLD) or (property.choice and _controlled.has(record.id)):
			continue
		# The place of a predicted copy is its own.
		if property.is_placing() and (predicted or copy.shown_carrier != 0 and holder == null):
			continue
		var value: Variant = property.read(record.node, frame)
		if NetCodec.equal(record.layout.types[index], value, shown):
			continue
		set_back += 1
		_world._session._note("%s of the copy %s was changed outside the network: set back" % [property.path,
				record.label])
		if OS.is_debug_build():
			push_warning("NetWorld: %s of the copy %s was changed outside the network; it is set back. A copy shows the"
					% [property.path, record.label] + " server's state: change it on the server.")
		property.write(record.node, shown, frame)


# Hands the copy's events up to [param tick] to the copy; those whose lifetime has passed are dropped.
func _deliver_events(record: NetWorld.Record, tick: float) -> void:
	var copy := record.copy
	var display := _world._session.get_display_tick()
	while not copy.events.is_empty() and copy.events[0].tick <= tick:
		var event: NetEvent = copy.events.pop_front()
		if display > event.tick + event.lifetime or not record.notified or record.done:
			continue
		_world._notifying += 1
		var method := record.schema.event_method
		if not method.is_empty() and record.node.has_method(method):
			record.node.call(method, event.name, event.args)
		if _world._records.get(record.id) == record:
			_world.object_event.emit(record.node, event.name, event.args)
		_world._notifying -= 1
		if _world._records.get(record.id) != record or _world._quiet():
			return


## What does not agree between the lists of copies that wait for the display tick or are shown each tick and a full
## look at every copy, one line each. For checks: it walks every copy.
func check_copies(problems: PackedStringArray) -> void:
	var display := _world._session.get_display_tick()
	for record: NetWorld.Record in _world._records.values():
		var copy := record.copy
		var what := "copy %d (%s)" % [record.id, record.label]
		if copy.despawn_tick >= 0 and not _despawning.has(record.id):
			problems.append("%s: its despawn waits but it is not listed." % what)
		if not copy.changes.is_empty() and not _changing.has(record.id):
			problems.append("%s: its changes wait but it is not listed." % what)
		if record.state == NetWorld.Record.State.PENDING and not record.authored and not _entering.has(record.id):
			problems.append("%s: it waits to come into play but is not listed." % what)
		if record.notified and not record.done and copy.role != _role_of(record.id) and not _roles_due.has(record.id):
			problems.append("%s: its role changed but it is not listed." % what)
		if record.state != NetWorld.Record.State.ACTIVE or record.done or _showing.has(record.id) or display < 0.0:
			continue
		# A copy at rest: shown now, it would change nothing, and nothing of it waits for a later tick.
		var target := _target(record, display)
		var later := copy.states.any(func(state: NetCopy.State) -> bool: return state.tick > display)
		if later or not copy.events.is_empty() or target[2] != 0 or copy.shown_carrier != 0 \
				or NetLayout.frame_of(record.node, record.space.root) != Transform3D.IDENTITY:
			problems.append("%s: it is not shown each tick, but a state, an event or another node moves it." % what)
			continue
		var values: Array = target[0]
		for index in mini(values.size(), record.layout.types.size()):
			# The choices of a copy the player controls are the player's.
			if record.schema.properties[index].choice and _controlled.has(record.id):
				continue
			if values[index] != null and (index >= copy.shown.size()
					or not NetCodec.equal(record.layout.types[index], values[index], copy.shown[index])):
				problems.append("%s: it rests but shows another %s than its state." % [what,
						record.schema.properties[index].path])
		var codec := record.layout.codec
		if codec != null and values.size() > record.layout.types.size() and values[-1] != null:
			var shown: Variant = copy.shown[-1] if copy.shown.size() == values.size() else null
			var owner_view := record.owner == _world._session.get_slot_id()
			if shown == null or shown != values[-1] and codec.differs_for(values[-1], shown, owner_view):
				problems.append("%s: it rests but shows another state of its codec than its state." % what)


## Forgets everything of the stream: the session ends.
func clear() -> void:
	_controlled_in = {}
	_has_controlled_in = false
	for list: Array in [_spaces_in, _synced_in, _removed_in, _spawns_in, _updates_in, _despawns_in, _changes_in,
			_events_in, _space_events]:
		list.clear()
	_controlled = {}
	_inputs_in = {}
	_inputs = {}
	_versions_in = {}
	_versions = {}
	_ran_in = {}
	_ran = {}
	_transit_in = {}
	_transit = {}
	_frame = 0
	_window.clear()
	_told_frames.clear()
	_acked_frame = 0
	_command = 0
	_commands.clear()
	_told_commands.clear()
	_acked_command = 0
	_tombstones.clear()
	_event_ids.clear()
	_claims.clear()
	_told.clear()
	_released.clear()
	_announced = 0
	_announce_due = false
	_last_hold = 0
	for due: Dictionary in [_despawning, _changing, _entering, _roles_due, _showing]:
		due.clear()
	_check_ids = []
	_check_at = 0
