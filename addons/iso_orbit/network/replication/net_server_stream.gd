class_name NetServerStream
extends RefCounted
## The server's side of the world's stream: what each player's client sees, which states it lacks, and the packet
## that brings them, one per tick. Part of the server's [NetWorld]; each player's part of it is the
## [member PlayerSlot.view].
##
## A player sees the objects of the global space that are seen by all or are its own, and the objects of the level
## spaces its client holds (says it has described). It follows the level of its controlled objects: the one where one
## of them last came into play or moved. The client hears of that level, describes it, and the level's objects come;
## when all it had at that moment have arrived, the client hears the level is complete.
##
## An object goes while the client has acknowledged an older version than the current one; a structural entry or an
## event goes again while it is not acknowledged, at most once a round trip. A packet is filled up to its room (the
## budgets of [NetSessionSettings] may make it smaller than the limit) in a fixed order: the space that is followed,
## removed spaces, completed spaces, despawns, spawns, changes, events, then states. While states wait, the entries
## before them take at most half of the free room, or more if the states need less, and leave room for the first state;
## the first of them goes in any case. States go those of the slot's controlled objects first, then by how long each
## has waited since its state last went, times its schema's [member NetSchema.priority]: none waits for ever. What does
## not fit goes in a later tick.
##
## A packet that has room left once nothing else waits takes, in it, the states of objects the client has that have not
## gone for a while, again, with their version and the current tick: the client compares each with its own state of
## that version, a check of the stream in play.
##
## The placing values of an object that rides on another ([method NetWorld.set_carrier]) are read relative to its
## carrier's root, and its states name the carrier. Its spawn goes once the client has the carrier or the carrier's
## spawn went earlier in the same packet; its states once the client has the carrier.

## The state of an object the client has goes again once it has not gone for this long and up to as long again,
## spread by number.
const REFRESH_SECONDS := 5.0
## The most objects of a player found due to go again that wait for room at once.
const MAX_REFRESH := 16

var _world: NetWorld
# Events emitted since the last packets were made.
var _events: Array[NetEvent] = []
var _next_event := 1
var _entry := StreamPeerBuffer.new()
var _state := StreamPeerBuffer.new()
var _body := StreamPeerBuffer.new()
# The states written in this tick, by object number times two plus one for its owner's player: each goes to every
# player of its audience. Empty for a state too large.
var _written := {}
# The packet being written: its room, where the entries before the states must end, how many of them it has and
# whether one did not fit; how many states wait, and the objects whose state may go again.
var _room := 0
var _structural_end := 0
var _structural := 0
var _cut := false
var _waiting := 0
var _refresh: Array[NetSlotView.Seen] = []
# The objects whose spawn the packet being written carries.
var _spawned := {}
# Objects whose state was too large, reported once each.
var _too_large := {}
# The controlled objects in play by the owner's slot, in the order of the records, as the last prepare() found them.
var _controlled := {}
var _none: Array[NetWorld.Record] = []
# The objects whose view key changed in the last prepare(): each player looks at them again; and those whose version
# grew, the key staying: those who see them lack their state.
var _touched: Array[NetWorld.Record] = []
var _grown: Array[NetWorld.Record] = []


func _init(world: NetWorld) -> void:
	_world = world


## Adds [param event] to go out with the next packets; gives it its number.
func add_event(event: NetEvent) -> void:
	event.id = _next_event
	_next_event += 1
	_events.append(event)


## The world dropped [param record] for [param reason]: each client that had it hears it gone. No object gets its
## number again in a session, so its generation is forgotten: it would never be read.
func object_gone(record: NetWorld.Record, reason: StringName) -> void:
	var tick := _world._session.get_tick()
	for slot in _world._session._slots:
		var view := slot.view
		view.inputs.erase(record.id)
		view.generations.erase(record.id)
		var seen: NetSlotView.Seen = view.seen.get(record.id)
		if seen == null:
			# A level object out of the client's view is still in the client's level.
			if record.authored and view.held.has(record.space.id) \
					and not (reason == NetWorld.SPACE_REMOVED and record.space.state == NetSpace.State.REMOVING):
				view.departed[record.id] = true
				_despawn(view, record.id, 0, tick, reason)
			continue
		view.seen.erase(record.id)
		view.departed[record.id] = seen.known
		if not seen.authored and seen.spawn_sent < 0:
			continue
		# A removed space is told whole: what the client knows to be there goes with it.
		if reason == NetWorld.SPACE_REMOVED and record.space.state == NetSpace.State.REMOVING \
				and (seen.authored or _heard_space(seen, record)):
			continue
		_despawn(view, record.id, seen.generation, tick, reason)


## The world forgot [param space]: each client that holds it hears it removed.
func space_gone(space: NetSpace) -> void:
	for slot in _world._session._slots:
		var view := slot.view
		if view.held.has(space.id):
			view.held.erase(space.id)
			view.removed[space.id] = -1
			view.rescan = true
		if view.followed == space.id:
			view.followed = 0
			view.followed_acked = 0


## What the server's side of the stream knows of [param slot]'s player, for debugging
## ([method NetSession.get_debug_facts]): the objects in its view and those with something to send, the level it
## follows, the frames of input waiting by object, and the digest of the identities of the objects its client must
## have.
func get_slot_facts(slot: PlayerSlot) -> Dictionary:
	var view := slot.view
	var frames := {}
	for id: int in view.inputs:
		var queue: NetSlotView.InputQueue = view.inputs[id]
		frames[str(id)] = queue.numbers.size()
	var identities: Array[PackedInt64Array] = []
	for record: NetWorld.Record in _world._records.values():
		if record.state != NetWorld.Record.State.ACTIVE:
			continue
		var visible := false
		if record.space.is_global():
			visible = not record.detached and (record.schema.visibility == NetSchema.Visibility.ALL
					or record.owner == slot.id)
		else:
			# A level object stays in the client's level while it is out of play on the server.
			visible = view.held.has(record.space.id) and (record.authored or not record.detached)
		if visible:
			identities.append(PackedInt64Array([record.id, record.owner, record.space.id, record.epoch]))
	return {
		"seen": view.seen.size(),
		"waiting": view.pending.size(),
		"followed": view.followed,
		"frames_queued": frames,
		"objects": identities.size(),
		"digest": NetWorld._digest_of(identities),
	}


## Before the packets of a tick: the versions of the objects, what each player follows and sees, and where the new
## events go.
func prepare() -> void:
	var tick := _world._session.get_tick()
	_controlled.clear()
	_touched.clear()
	_grown.clear()
	_written.clear()
	for record: NetWorld.Record in _world._records.values():
		if record.state == NetWorld.Record.State.PENDING:
			continue
		if record.controlled and record.state == NetWorld.Record.State.ACTIVE:
			if not _controlled.has(record.owner):
				_controlled[record.owner] = [] as Array[NetWorld.Record]
			_controlled[record.owner].append(record)
		# What decides who sees an object changes only along with a whole read: the world marks it dirty.
		var whole := record.dirty or record.values.is_empty()
		if not whole and record.carrier == 0 and not record.layout.is_due(tick + record.id):
			continue
		var grew := _read(record, tick)
		var key := _view_key(record) if whole else record.view_key
		if key != record.view_key:
			record.view_key = key
			_touched.append(record)
		elif grew:
			_grown.append(record)
	for slot in _world._session._slots:
		_follow(slot)
		_update_view(slot, tick)
	for event in _events:
		for slot in _world._session._slots:
			_route(slot, event)
	_events.clear()
	for slot in _world._session._slots:
		slot.view.departed.clear()


# Reads the values of [param record] that are due at [param tick], all of them if it is dirty or must be stated again.
# Returns whether its version grew.
func _read(record: NetWorld.Record, tick: int) -> bool:
	if record.detached:
		return false
	var carrier: NetWorld.Record = null
	if record.carrier != 0:
		carrier = _world._records.get(record.carrier)
		# A passenger whose carrier left the play, the tree or its space, or that went with it into the global space,
		# goes on alone, where it is.
		if carrier == null or carrier.state != NetWorld.Record.State.ACTIVE or carrier.detached \
				or carrier.space != record.space or record.space.is_global():
			_world._set_carrier(record, 0)
			carrier = null
	var whole := record.dirty or record.values.is_empty()
	if not whole and not record.layout.is_due(tick + record.id):
		return false
	var frame := NetLayout.frame_of(record.node, record.space.root)
	if carrier != null:
		frame = NetLayout.place_of(carrier.node as Node3D, carrier.space.root).affine_inverse() * frame
	var changed := false
	if whole:
		var values := record.layout.read(record.node, frame)
		changed = record.layout.differs(values, record.values)
		record.values = values
		record.dirty = false
	else:
		changed = record.layout.read_due(record.node, frame, record.values, tick + record.id)
	if changed:
		record.version += 1
		record.changed = tick
	return changed


# What decides which players see [param record] and what they must hear of it besides its values; zero while no one
# can see it.
static func _view_key(record: NetWorld.Record) -> Vector4i:
	var global := record.space.is_global()
	if record.state == NetWorld.Record.State.PENDING or record.detached \
			or (not global and record.space.state == NetSpace.State.PENDING):
		return Vector4i.ZERO
	return Vector4i(1, record.space.id, record.owner if global else 0, record.epoch)


func _controlled_of(slot: PlayerSlot) -> Array[NetWorld.Record]:
	return _controlled.get(slot.id, _none)


# The level the player follows: the one where one of its controlled objects last came into play or moved.
func _follow(slot: PlayerSlot) -> void:
	var view := slot.view
	var latest: NetWorld.Record = null
	for record in _controlled_of(slot):
		if not record.detached and not record.space.is_global() and (latest == null or record.entered > latest.entered):
			latest = record
	if latest != null and latest.space.id != view.followed:
		view.followed = latest.space.id
		view.followed_sent = -1
		view.followed_acked = 0
		view.follows += 1


# What the player sees now and what it lacks: the objects the last prepare() touched or whose version it grew, or every
# object when the view must be made again.
func _update_view(slot: PlayerSlot, tick: int) -> void:
	var view := slot.view
	if not view.rescan:
		for record in _touched:
			_look_at(slot, record, tick)
		for record in _grown:
			if view.seen.has(record.id):
				view.pending[record.id] = true
		return
	view.rescan = false
	for id: int in view.seen.keys():
		var record: NetWorld.Record = _world._records.get(id)
		if record == null:
			_out_of_view(view, view.seen[id], record, tick)
	for record: NetWorld.Record in _world._records.values():
		_look_at(slot, record, tick)


# Whether [param slot]'s player sees [param record], noted in its view with what the client lacks of it.
func _look_at(slot: PlayerSlot, record: NetWorld.Record, tick: int) -> void:
	var view := slot.view
	var seen: NetSlotView.Seen = view.seen.get(record.id)
	if not _sees(slot, record):
		if seen != null:
			_out_of_view(view, seen, record, tick)
		return
	# The copy went with the description of a level that had it, however that one ended (let go and described again
	# within one tick too): the object comes into view again.
	if seen != null and not view.has_copy_of(seen):
		_forget(view, seen)
		seen = null
	if seen == null:
		seen = NetSlotView.Seen.new()
		seen.id = record.id
		seen.space_id = record.space.id
		seen.hold = view.hold_number(record.space.id)
		seen.authored = record.authored
		seen.appear_tick = tick
		if record.authored:
			# The client's level has it as it was authored: version 0, no owner, the first epoch.
			seen.known = true
			seen.acked_version = 0
			seen.acked_epoch = 1 if record.owner == 0 and record.epoch == 1 else 0
		else:
			seen.generation = view.next_generation(record.id)
		view.seen[record.id] = seen
	if _lacks(seen, record):
		view.pending[record.id] = true


# The client no longer has the copy of [param seen]'s object: one that the client made comes with a new generation.
static func _forget(view: NetSlotView, seen: NetSlotView.Seen) -> void:
	view.seen.erase(seen.id)
	if not seen.authored:
		view.generations[seen.id] = seen.generation


# Whether the client lacks something of [param record] that it must have: its spawn, its owner and space, or its
# state.
static func _lacks(seen: NetSlotView.Seen, record: NetWorld.Record) -> bool:
	return not seen.known or record.epoch > seen.acked_epoch or record.version > seen.acked_version


func _sees(slot: PlayerSlot, record: NetWorld.Record) -> bool:
	if record.state == NetWorld.Record.State.PENDING or record.detached:
		return false
	if record.space.is_global():
		return record.schema.visibility == NetSchema.Visibility.ALL or record.owner == slot.id
	return slot.view.held.has(record.space.id) and record.space.state != NetSpace.State.PENDING


func _out_of_view(view: NetSlotView, seen: NetSlotView.Seen, record: NetWorld.Record, tick: int) -> void:
	view.seen.erase(seen.id)
	# Only a living object the client made a copy of may come back; a number the world dropped never does.
	if not seen.authored and record != null:
		view.generations[seen.id] = seen.generation
	else:
		view.generations.erase(seen.id)
	view.departed[seen.id] = seen.known
	# A level object stays in the client's level; a copy the client made goes, unless it goes with a space the client
	# lets go.
	if seen.authored or seen.spawn_sent < 0:
		return
	if record != null and not record.detached and not record.space.is_global() \
			and not view.held.has(record.space.id) and _heard_space(seen, record):
		return
	var detached := record != null and record.detached
	_despawn(view, seen.id, seen.generation, tick, NetWorld.DETACHED if detached else NetWorld.OUT_OF_VIEW)


# Whether the client has heard that [param record] is in the space it is in now, so that its copy goes when the client
# lets that space go or hears it removed. The newest epoch carries the space.
static func _heard_space(seen: NetSlotView.Seen, record: NetWorld.Record) -> bool:
	return seen.known and seen.acked_epoch >= record.epoch


func _despawn(view: NetSlotView, id: int, generation: int, tick: int, reason: StringName) -> void:
	var despawn := NetSlotView.Despawn.new()
	despawn.id = id
	despawn.generation = generation
	despawn.tick = tick
	despawn.reason = reason
	view.despawns[id] = despawn


# Where [param event] goes for [param slot]: as the object's, as its space's at its place, or nowhere. An object the
# client has not learned of (its spawn is not acknowledged), or never will, has its event at its place: the client
# may never have the copy to hear it.
func _route(slot: PlayerSlot, event: NetEvent) -> void:
	var view := slot.view
	var holds := event.space_id == NetSpace.GLOBAL or view.held.has(event.space_id)
	var outgoing := NetSlotView.Outgoing.new()
	outgoing.event = event
	if event.object_id != 0:
		if (event.owner_only or event.audience == NetEvent.Audience.OWNER) and slot.id != event.owner:
			return
		if event.audience == NetEvent.Audience.EXCEPT_OWNER and slot.id == event.owner:
			return
		var seen: NetSlotView.Seen = view.seen.get(event.object_id)
		var known: bool = seen.known if seen != null else view.departed.get(event.object_id, false)
		if not known:
			if not holds or not event.has_place:
				return
			outgoing.as_space = true
	elif not holds:
		return
	view.events.append(outgoing)


# --- Reading ---


## Reads the world's part of [param slot]'s packet and takes the acknowledgements of its [param header]; the spaces the
## client holds are taken only from a [param newer] packet, the frames of input from any. Returns false if it cannot
## be read.
func read(slot: PlayerSlot, reader: NetReader, header: NetPackets.StreamHeader, newer: bool) -> bool:
	# The number of each held space's description, by space.
	var held := {}
	for index in reader.varuint(NetEntries.MAX_HELD):
		var id := reader.varuint()
		held[id] = reader.varuint()
	# [object, generation] each.
	var claims: Array[Vector2i] = []
	for index in reader.varuint(NetEntries.MAX_CLAIMS):
		var id := reader.varuint()
		claims.append(Vector2i(id, reader.u8()))
	# [object, epoch, numbers, frames] each.
	var groups := []
	var count := 0
	for index in reader.varuint(NetEntries.MAX_FRAMES):
		var id := reader.varuint()
		var epoch := reader.varuint()
		var numbers: Array[int] = []
		var frames: Array[PackedByteArray] = []
		var number := 0
		for frame_index in reader.varuint(NetEntries.MAX_FRAMES - count):
			var step := reader.varuint()
			if step == 0:
				reader.fail()
			number += step
			numbers.append(number)
			frames.append(reader.bytes(reader.varuint(NetEntries.MAX_INPUT_BYTES)))
		count += numbers.size()
		groups.append([id, epoch, numbers, frames])
	# [number, code, frame, object, epoch, arguments] each.
	var commands := []
	var command_number := 0
	for index in reader.varuint(NetEntries.MAX_COMMANDS):
		var step := reader.varuint()
		if step == 0:
			reader.fail()
		command_number += step
		var code := reader.varuint()
		var frame := reader.varuint()
		var object := reader.varuint()
		var epoch := reader.varuint() if object != 0 else 0
		commands.append([command_number, code, frame, object, epoch,
				reader.bytes(reader.varuint(NetEntries.MAX_COMMAND_BYTES))])
	if not reader.is_done():
		return false
	slot.view.acknowledge(header.ack, header.ack_mask)
	if newer:
		_take_held(slot, held)
	_take_claims(slot, claims)
	for group: Array in groups:
		_take_frames(slot, group[0], group[1], group[2], group[3])
	_take_commands(slot, commands)
	return true


# Puts the frames of the slot's input for the object [param id] of [param epoch] that are new in its queue. Those for
# an object the player does not control are dropped and counted; those of another epoch the object has left behind
# are not taken.
func _take_frames(slot: PlayerSlot, id: int, epoch: int, numbers: Array[int], frames: Array[PackedByteArray]) -> void:
	var record: NetWorld.Record = _world._records.get(id)
	if record == null or record.state != NetWorld.Record.State.ACTIVE or record.owner != slot.id \
			or not record.controlled or record.schema.input == null:
		slot.dropped_frames += numbers.size()
		return
	if epoch != record.epoch:
		return
	var queue := input_of(slot, record)
	for index in numbers.size():
		var number := numbers[index]
		if number <= queue.last or queue.frames.has(number):
			continue
		queue.frames[number] = frames[index]
		queue.numbers.insert(queue.numbers.bsearch(number), number)
	# Frames of more than a second: the oldest go, as the client's window would drop them.
	while queue.numbers.size() > Engine.physics_ticks_per_second:
		queue.frames.erase(queue.numbers.pop_front())


## The queue of [param slot]'s frames for [param record], one of the slot's controlled objects, for its current epoch:
## a new epoch begins an empty one.
func input_of(slot: PlayerSlot, record: NetWorld.Record) -> NetSlotView.InputQueue:
	var queue: NetSlotView.InputQueue = slot.view.inputs.get(record.id)
	if queue == null or queue.epoch != record.epoch:
		var old := queue
		queue = NetSlotView.InputQueue.new()
		queue.epoch = record.epoch
		# The numbers go on across epochs: a frame of the old one sent again is not taken.
		if old != null:
			queue.last = old.last
			queue.done_command = old.done_command
		slot.view.inputs[record.id] = queue
	return queue


# Takes the commands of the slot's player that are new in its view; each waits to run, or to be refused if it comes
# over the slot's rate or cannot be read.
func _take_commands(slot: PlayerSlot, commands: Array) -> void:
	var view := slot.view
	var session := _world._session
	var tick := session.get_tick()
	for item: Array in commands:
		var number: int = item[0]
		if number <= view.command_floor or view.command_numbers.has(number):
			continue
		view.command_numbers[number] = true
		while view.command_numbers.has(view.command_floor + 1):
			view.command_floor += 1
			view.command_numbers.erase(view.command_floor)
		var command := NetSlotView.CommandIn.new()
		command.number = number
		command.frame = item[2]
		command.object = item[3]
		command.epoch = item[4]
		var code: int = item[1]
		command.command = session._command_list[code] if code < session._command_list.size() else null
		if command.command != null:
			var reader := NetReader.of(item[5])
			for type in command.command.argument_types:
				command.arguments.append(NetCodec.read(reader, type, 0.0))
			if not reader.is_done() or command.command.epoch_bound and command.object == 0:
				command.refusal = NetSession.CommandRefusal.INVALID
				command.arguments = []
		else:
			command.refusal = NetSession.CommandRefusal.INVALID
		# A bucket of one second's commands, filled as the ticks go; every new command takes from it.
		var rate := float(session._commands_per_second)
		slot.command_allowance = rate if slot.command_tick < 0 else minf(slot.command_allowance
				+ (tick - slot.command_tick) * rate / Engine.physics_ticks_per_second, rate)
		slot.command_tick = tick
		if slot.command_allowance < 1.0:
			if command.refusal == NetSession.CommandRefusal.NONE:
				command.refusal = NetSession.CommandRefusal.TOO_MANY
		else:
			slot.command_allowance -= 1.0
		var at := view.commands.size()
		while at > 0 and view.commands[at - 1].number > number:
			at -= 1
		view.commands.insert(at, command)


## Runs or refuses the waiting commands of [param slot]'s player, by number. Without [param record], in the first phase:
## those refused as they came, those of the slot, those of objects without input, and those that can no longer run:
## a command of an object that takes frames waits for its frame only while the object is in play. With it, in the
## input phase: those for [param record] that follow frames up to [param frame].
func run_commands(slot: PlayerSlot, record: NetWorld.Record = null, frame := 0) -> void:
	var view := slot.view
	var index := 0
	while index < view.commands.size():
		var command := view.commands[index]
		if record != null and (command.object != record.id or command.frame > frame):
			index += 1
			continue
		var target: NetWorld.Record = _world._records.get(command.object) if command.object != 0 else null
		var refusal := command.refusal
		if refusal == NetSession.CommandRefusal.NONE and command.object != 0:
			refusal = _refusal(slot, command, target)
			# An object that takes frames runs the command after its frame.
			if refusal == NetSession.CommandRefusal.NONE and record == null and target.schema.input != null:
				index += 1
				continue
		view.commands.remove_at(index)
		_finish(slot, command, target, refusal)
		if _world._quiet():
			return


## The waiting commands of [param slot]'s player are refused for [param reason], in their order.
func end_commands(slot: PlayerSlot, reason: NetSession.CommandRefusal) -> void:
	var commands := slot.view.commands.duplicate()
	slot.view.commands.clear()
	for command: NetSlotView.CommandIn in commands:
		_finish(slot, command, null, reason)
		if _world._quiet():
			return


# Why [param command] of [param slot]'s player cannot run for [param target], the object it names; NONE if it can.
static func _refusal(slot: PlayerSlot, command: NetSlotView.CommandIn,
		target: NetWorld.Record) -> NetSession.CommandRefusal:
	if target == null or target.state == NetWorld.Record.State.LEAVING:
		return NetSession.CommandRefusal.OBJECT_GONE
	if target.owner != slot.id or not target.controlled:
		return NetSession.CommandRefusal.NOT_CONTROLLED
	if command.command.epoch_bound and command.epoch != target.epoch:
		return NetSession.CommandRefusal.OTHER_EPOCH
	# Out of play an object takes no frames: a command would wait for as long as the game keeps it out.
	if target.state != NetWorld.Record.State.ACTIVE or target.detached or not target.node.is_inside_tree():
		return NetSession.CommandRefusal.NOT_IN_PLAY
	return NetSession.CommandRefusal.NONE


# [param command] of [param slot]'s player runs for [param target] (null: the slot), or is refused for [param refusal].
func _finish(slot: PlayerSlot, command: NetSlotView.CommandIn, target: NetWorld.Record,
		refusal: NetSession.CommandRefusal) -> void:
	var session := _world._session
	_world._notifying += 1
	if refusal != NetSession.CommandRefusal.NONE:
		slot.commands_refused += 1
		var command_name := command.command.name if command.command != null else &""
		session._note("player %d: command %d %s refused: %s" % [slot.id, command.number, command_name,
				NetSession.CommandRefusal.keys()[refusal]])
		session.command_refused.emit(slot, command_name, command.arguments, refusal)
	else:
		slot.commands_run += 1
		command.command.handler.callv([slot, target.node if target != null else null] + command.arguments)
	_world._notifying -= 1
	# The player's game hears in the owner section which commands of an object it controls are done.
	var record: NetWorld.Record = _world._records.get(command.object) if command.object != 0 else null
	if record != null and record.owner == slot.id and record.schema.input != null:
		var queue := input_of(slot, record)
		queue.done_command = maxi(queue.done_command, command.number)


# Takes the spaces the client holds, by number, with the numbers of their descriptions. A new description is a new
# copy of the level on the client: the view is made again, and the objects whose copies were in the old one come into
# view again ([method _look_at]).
func _take_held(slot: PlayerSlot, holds: Dictionary) -> void:
	var view := slot.view
	var tick := _world._session.get_tick()
	for id: int in holds:
		var current: NetSlotView.Held = view.held.get(id)
		if current != null and current.number == holds[id]:
			continue
		var space: NetSpace = _world._spaces.get(id)
		if space == null or space.is_global() or space.state == NetSpace.State.REMOVING:
			# The client holds a level the server no longer has.
			if id != NetSpace.GLOBAL and not view.removed.has(id):
				view.removed[id] = -1
			continue
		if space.state != NetSpace.State.ACTIVE:
			continue
		var held := NetSlotView.Held.new()
		held.id = id
		held.number = holds[id]
		for record: NetWorld.Record in _world._records.values():
			if record.space != space or record.state == NetWorld.Record.State.PENDING or record.detached:
				continue
			if not record.authored:
				held.initial[record.id] = NetSlotView.NEEDS_SPAWN
			elif record.version > 0 or record.owner != 0 or record.epoch > 1:
				held.initial[record.id] = record.version
		for removed_id in space.removed_ids:
			held.initial[removed_id] = NetSlotView.NEEDS_DESPAWN
			_despawn(view, removed_id, 0, tick, NetWorld.DESPAWNED)
		view.held[id] = held
		view.rescan = true
	for id: int in view.held.keys():
		if not holds.has(id):
			view.held.erase(id)
			view.rescan = true
	for id: int in view.removed.keys():
		if not holds.has(id) and view.removed[id] >= 0:
			view.removed.erase(id)


# The client ended these lives of objects on its own, or did not make them. One the player still sees comes into view
# again, with a new generation and a spawn; one of an earlier life says nothing of the current one. A claim is taken
# from any packet, also an older one: it names its life.
func _take_claims(slot: PlayerSlot, claims: Array[Vector2i]) -> void:
	var view := slot.view
	for claim in claims:
		var seen: NetSlotView.Seen = view.seen.get(claim.x)
		if seen != null and not seen.authored and seen.known and seen.generation == claim.y:
			_forget(view, seen)
			view.rescan = true


# --- Writing ---


## Writes the world's part of [param slot]'s packet number [param seq] into [param buffer], the whole packet within
## [param room] bytes. The slot's controlled objects are named in any case.
func write(slot: PlayerSlot, buffer: StreamPeerBuffer, seq: int, room := NetHost.MAX_PAYLOAD) -> void:
	var view := slot.view
	var tick := _world._session.get_tick()
	var resend := slot.clock.get_resend_ticks()
	var items := []
	var controlled := _controlled_of(slot).slice(0, NetClientStream.MAX_CONTROLLED)
	NetCodec.put_varuint(buffer, controlled.size())
	for record in controlled:
		NetCodec.put_varuint(buffer, record.id)
		NetCodec.put_varuint(buffer, record.epoch)
		var queue: NetSlotView.InputQueue = view.inputs.get(record.id)
		var current: bool = queue != null and queue.epoch == record.epoch
		NetCodec.put_varuint(buffer, queue.last if queue != null else 0)
		NetCodec.put_varuint(buffer, queue.applied_tick if queue != null else 0)
		NetCodec.put_varuint(buffer, queue.numbers.size() if current else 0)
		# The state the object has now, after that frame: the player's game compares it with its own after the frame.
		NetCodec.put_varuint(buffer, record.version)
		# Every command of the player for the object up to this one is done, and the state has what it did: one refused
		# as it came is done before those still waiting for their frames.
		var done := queue.done_command if queue != null else 0
		for command in view.commands:
			if command.number > done:
				break
			if command.object == record.id:
				done = command.number - 1
				break
		NetCodec.put_varuint(buffer, done)
		buffer.put_u8(NetEntries.CONTROLLED_IN_TRANSIT if record.in_transit else 0)
	_room = mini(room, NetHost.MAX_PAYLOAD)
	var free := maxi(_room - buffer.get_size(), 0)
	var states := _waiting_states(slot, tick, free)
	var share := free
	if not states.is_empty():
		var needed := 0
		for state: Array in states:
			var data: PackedByteArray = state[2]
			needed += data.size()
		var first: PackedByteArray = states[0][2]
		share = mini(maxi(free - needed, floori(free / 2.0)), free - first.size())
	_structural_end = buffer.get_size() + maxi(share, 0)
	_structural = 0
	_cut = false
	_write_entries(slot, buffer, items, tick, resend)
	var placed := 0
	for state: Array in states:
		var data: PackedByteArray = state[2]
		if buffer.get_size() + data.size() > _room:
			continue
		buffer.put_data(data)
		var seen: NetSlotView.Seen = state[0]
		seen.update_sent = tick
		items.append([NetSlotView.Ack.UPDATE, seen.id, state[1], seen])
		placed += 1
	if placed == _waiting and not _cut:
		_write_refresh(slot, buffer, items, tick)
	view.log_packet(seq, items)


# The states the client lacks, in the order they go: those of the slot's controlled objects first, then the others by
# how long each has waited since its state last went, times its schema's priority. Each as [Seen, version, entry],
# written until they would fill [param free] bytes; a state too large is reported and left out. Notes the objects
# whose state may go again, no more than could fit.
func _waiting_states(slot: PlayerSlot, tick: int, free: int) -> Array:
	var view := slot.view
	var waiting: Array[NetSlotView.Seen] = []
	# [−rank, number, index in waiting] each, sorted as they are.
	var order := []
	for id: int in view.pending.keys():
		var seen: NetSlotView.Seen = view.seen.get(id)
		var record: NetWorld.Record = _world._records.get(id)
		if seen == null or record == null or not _lacks(seen, record):
			view.pending.erase(id)
			continue
		if not seen.known or record.version <= seen.acked_version:
			continue
		# A passenger's state waits until the client has its carrier.
		if not _carrier_known(view, record, false):
			continue
		var since := maxi(seen.update_sent, maxi(seen.spawn_sent, seen.appear_tick))
		var rank := INF if record.owner == slot.id and record.controlled else (tick - since) * record.schema.priority
		order.append([-rank, id, waiting.size()])
		waiting.append(seen)
	order.sort()
	_waiting = waiting.size()
	_find_refresh(view, tick, free)
	var states := []
	var size := 0
	for item: Array in order:
		if size >= free:
			break
		var seen := waiting[item[2]]
		var record: NetWorld.Record = _world._records[seen.id]
		_begin(NetEntries.Type.UPDATE, seen.id)
		_entry.put_u32(record.changed)
		NetCodec.put_varuint(_entry, record.version)
		_entry.put_u8(record.jumps & 0xFF)
		if _put_state(record, slot, false):
			states.append([seen, record.version, _entry.data_array])
			size += _entry.get_size()
		else:
			_waiting -= 1
	return states


# Notes in [member _refresh] the objects whose state may go again, no more than could fit in [param free] bytes. A walk
# over the objects in view looks at a share of them each tick, all of them within a quarter of the period, and keeps
# up to [constant MAX_REFRESH] of those it finds due until they go or are due no more.
func _find_refresh(view: NetSlotView, tick: int, free: int) -> void:
	_refresh.clear()
	var period := ceili(REFRESH_SECONDS * Engine.physics_ticks_per_second)
	var walk := ceili(period / 4.0)
	for id: int in view.refresh_due.keys():
		var seen: NetSlotView.Seen = view.seen.get(id)
		if seen == null or not _refresh_due(view, seen, tick, period, walk):
			view.refresh_due.erase(id)
		elif _refresh.size() * 10 < free:
			_refresh.append(seen)
	if view.refresh_at >= view.refresh_ids.size():
		view.refresh_ids = view.seen.keys()
		view.refresh_at = 0
	var end := mini(view.refresh_at + ceili(view.refresh_ids.size() / float(walk)), view.refresh_ids.size())
	while view.refresh_at < end and view.refresh_due.size() < MAX_REFRESH:
		var seen: NetSlotView.Seen = view.seen.get(view.refresh_ids[view.refresh_at])
		view.refresh_at += 1
		if seen != null and _refresh_due(view, seen, tick, period, walk):
			view.refresh_due[seen.id] = true
			if _refresh.size() * 10 < free:
				_refresh.append(seen)


# Whether the state of [param seen]'s object may go again: the client has it unchanged and has its carrier, and it has
# not gone for [param period] ticks and up to as long again less [param walk], spread by number. The walk finds it
# within [param walk] ticks more.
func _refresh_due(view: NetSlotView, seen: NetSlotView.Seen, tick: int, period: int, walk: int) -> bool:
	if not seen.known:
		return false
	var record: NetWorld.Record = _world._records.get(seen.id)
	if record == null or record.version > seen.acked_version or not _carrier_known(view, record, false):
		return false
	var since := maxi(seen.update_sent, maxi(seen.spawn_sent, seen.appear_tick))
	return tick - since >= period + (seen.id * 7919) % (period - walk)


# The room left once nothing else waits takes the states of the objects in [member _refresh] again, with the current
# tick, so that the client takes them as newer.
func _write_refresh(slot: PlayerSlot, buffer: StreamPeerBuffer, items: Array, tick: int) -> void:
	for seen in _refresh:
		var record: NetWorld.Record = _world._records[seen.id]
		_begin(NetEntries.Type.UPDATE, seen.id)
		_entry.put_u32(tick)
		NetCodec.put_varuint(_entry, record.version)
		_entry.put_u8(record.jumps & 0xFF)
		if not _put_state(record, slot, false):
			continue
		if buffer.get_size() + _entry.get_size() > _room:
			return
		buffer.put_data(_entry.data_array)
		seen.update_sent = tick
		slot.view.refresh_due.erase(seen.id)
		items.append([NetSlotView.Ack.UPDATE, seen.id, record.version, seen])


# The entries before the states in their order, until one does not fit.
func _write_entries(slot: PlayerSlot, buffer: StreamPeerBuffer, items: Array, tick: int, resend: int) -> void:
	var view := slot.view
	var followed: NetSpace = _world._spaces.get(view.followed)
	if followed != null and view.followed_acked != view.followed and _due(view.followed_sent, tick, resend):
		_begin(NetEntries.Type.SPACE, followed.id)
		NetCodec.put_text(_entry, followed.key, NetEntries.MAX_KEY_BYTES)
		NetCodec.put_varuint(_entry, followed.range_start)
		NetCodec.put_varuint(_entry, followed.count)
		_entry.put_u64(followed.manifest_hash)
		if not _fits(buffer):
			return
		view.followed_sent = tick
		items.append([NetSlotView.Ack.SPACE, followed.id, view.follows, null])
	for id: int in view.removed:
		if _due(view.removed[id], tick, resend):
			_begin(NetEntries.Type.REMOVED, id)
			if not _fits(buffer):
				return
			view.removed[id] = tick
			items.append([NetSlotView.Ack.REMOVED, id, 0, null])
	for held: NetSlotView.Held in view.held.values():
		_check_initial(view, held)
		if held.initial.is_empty() and not held.synced_acked and _due(held.synced_sent, tick, resend):
			_begin(NetEntries.Type.SYNCED, held.id)
			NetCodec.put_varuint(_entry, held.number)
			if not _fits(buffer):
				return
			held.synced_sent = tick
			items.append([NetSlotView.Ack.SYNCED, held.id, 0, held])
	for despawn: NetSlotView.Despawn in view.despawns.values():
		if _due(despawn.sent, tick, resend):
			_begin(NetEntries.Type.DESPAWN, despawn.id)
			_entry.put_u8(despawn.generation)
			_entry.put_u32(despawn.tick)
			NetCodec.put_text(_entry, despawn.reason, NetEntries.MAX_REASON_BYTES)
			if not _fits(buffer):
				return
			despawn.sent = tick
			items.append([NetSlotView.Ack.DESPAWN, despawn.id, 0, despawn])
	_spawned.clear()
	for id: int in view.pending:
		var seen: NetSlotView.Seen = view.seen[id]
		if seen.known or not _due(seen.spawn_sent, tick, resend):
			continue
		var record: NetWorld.Record = _world._records[seen.id]
		# A passenger comes with its carrier or after it, never before. A spawn whose state is too large is reported
		# and left out; the others go.
		if not _carrier_known(view, record, true) or not _write_spawn(slot, seen, record, tick):
			continue
		if not _fits(buffer):
			return
		seen.spawn_sent = tick
		_spawned[seen.id] = true
		items.append([NetSlotView.Ack.SPAWN, seen.id, record.version, seen, record.epoch, record.space.id,
				view.hold_number(record.space.id)])
	for id: int in view.pending:
		var seen: NetSlotView.Seen = view.seen[id]
		var record: NetWorld.Record = _world._records[seen.id]
		if not seen.known or record.epoch <= seen.acked_epoch or not _due(seen.change_sent, tick, resend):
			continue
		_begin(NetEntries.Type.CHANGE, seen.id)
		_entry.put_u32(tick)
		NetCodec.put_varuint(_entry, record.owner)
		NetCodec.put_varuint(_entry, record.space.id)
		NetCodec.put_varuint(_entry, record.epoch)
		if not _fits(buffer):
			return
		seen.change_sent = tick
		items.append([NetSlotView.Ack.CHANGE, seen.id, record.epoch, seen, record.space.id,
				view.hold_number(record.space.id)])
	for index in range(view.events.size() - 1, -1, -1):
		if tick > view.events[index].event.tick + view.events[index].event.lifetime:
			view.events.remove_at(index)
	for outgoing in view.events:
		if _due(outgoing.sent, tick, resend):
			_write_event(outgoing)
			if not _fits(buffer):
				return
			outgoing.sent = tick
			items.append([NetSlotView.Ack.EVENT, outgoing.event.id, 0, null])


static func _due(sent: int, tick: int, resend: int) -> bool:
	return sent < 0 or tick - sent >= resend


# Whether the client of [param view] has the carrier of [param record], if it has one; with [param in_packet], also
# whether the carrier's spawn went earlier in the packet being written.
func _carrier_known(view: NetSlotView, record: NetWorld.Record, in_packet: bool) -> bool:
	if record.carrier == 0:
		return true
	var seen: NetSlotView.Seen = view.seen.get(record.carrier)
	return seen != null and (seen.known or (in_packet and _spawned.has(record.carrier)))


func _begin(type: NetEntries.Type, id: int) -> void:
	_entry.clear()
	_entry.put_u8(type)
	NetCodec.put_varuint(_entry, id)


# Adds the entry being written, one of those before the states, to [param buffer] if it fits: the first within the
# packet's room, the others within their share of it. Returns false if it does not.
func _fits(buffer: StreamPeerBuffer) -> bool:
	var end := _room if _structural == 0 else _structural_end
	if buffer.get_size() + _entry.get_size() > end:
		_cut = true
		return false
	buffer.put_data(_entry.data_array)
	_structural += 1
	return true


func _write_spawn(slot: PlayerSlot, seen: NetSlotView.Seen, record: NetWorld.Record, tick: int) -> bool:
	_begin(NetEntries.Type.SPAWN, seen.id)
	_entry.put_u8(seen.generation)
	NetCodec.put_varuint(_entry, _world._kind_names.find(record.kind))
	NetCodec.put_varuint(_entry, record.space.id)
	NetCodec.put_varuint(_entry, record.owner)
	NetCodec.put_varuint(_entry, record.epoch)
	_entry.put_u32(seen.appear_tick)
	_entry.put_u32(record.changed)
	NetCodec.put_varuint(_entry, record.version)
	_entry.put_u8(record.jumps & 0xFF)
	return _put_state(record, slot, true, record.layout.check)


# Writes the flags, the layout check of a spawn ([param check], −1 for none), the carrier and the state of
# [param record] for [param slot]'s player. Returns false, with an error once, if the state is too large. A state other
# than a spawn's is written once a tick for the owner's player and once for the others, and goes so to each of them.
func _put_state(record: NetWorld.Record, slot: PlayerSlot, appearing: bool, check := -1) -> bool:
	var owner_view := record.owner == slot.id
	var key := record.id * 2 + (1 if owner_view else 0)
	if not appearing and _written.has(key):
		var written: PackedByteArray = _written[key]
		_entry.put_data(written)
		return not written.is_empty()
	_body.clear()
	_body.put_u8((NetEntries.STATE_OWNER if owner_view else 0)
			| (NetEntries.STATE_CARRIED if record.carrier != 0 else 0))
	if check >= 0:
		_body.put_u16(check)
	if record.carrier != 0:
		NetCodec.put_varuint(_body, record.carrier)
	_state.clear()
	record.layout.write(_state, record.values, owner_view, appearing)
	var bytes := PackedByteArray()
	if _state.get_size() <= NetLayout.MAX_STATE_BYTES:
		NetCodec.put_varuint(_body, _state.get_size())
		_body.put_data(_state.data_array)
		bytes = _body.data_array
	elif not _too_large.has(record.id):
		_too_large[record.id] = true
		_world._session._note("the state of %s takes %d bytes: it does not go" % [record.label, _state.get_size()])
		push_error("NetWorld: the state of %s takes %d bytes, more than %d: send fewer or smaller properties."
				% [record.label, _state.get_size(), NetLayout.MAX_STATE_BYTES])
	if not appearing:
		_written[key] = bytes
	_entry.put_data(bytes)
	return not bytes.is_empty()


func _write_event(outgoing: NetSlotView.Outgoing) -> void:
	var event := outgoing.event
	_entry.clear()
	_entry.put_u8(NetEntries.Type.EVENT)
	NetCodec.put_varuint(_entry, event.id)
	_entry.put_u32(event.tick)
	NetCodec.put_varuint(_entry, event.lifetime)
	var as_space := outgoing.as_space or event.object_id == 0
	_entry.put_u8((NetEntries.EVENT_SPACE if as_space else 0) | (NetEntries.EVENT_PLACE if event.has_place else 0))
	NetCodec.put_varuint(_entry, event.space_id if as_space else event.object_id)
	if event.has_place:
		for axis: float in [event.place.x, event.place.y, event.place.z]:
			_entry.put_float(axis)
	NetCodec.put_text(_entry, event.name, NetEvent.MAX_NAME_BYTES)
	_entry.put_data(event.data)


# Takes out of [param held]'s initial objects those the client has now.
func _check_initial(view: NetSlotView, held: NetSlotView.Held) -> void:
	for id: int in held.initial.keys():
		var need: int = held.initial[id]
		var seen: NetSlotView.Seen = view.seen.get(id)
		var done := false
		if need == NetSlotView.NEEDS_DESPAWN or seen == null:
			done = not view.despawns.has(id)
		elif need == NetSlotView.NEEDS_SPAWN:
			done = seen.known
		else:
			done = seen.known and seen.acked_version >= need and seen.acked_epoch >= _world._records[id].epoch
		if done:
			held.initial.erase(id)


## What does not agree between the players' views and a full look at every object, one line each: whom each object is
## seen by, and which seen objects wait to go. An object whose view key changed since the last [method prepare] must be
## marked to be read whole, and it and a view to be made again are for the next one to settle; a seen object's copy is
## in a description of a level the client holds. For checks: it walks every object for every player.
func check_views(problems: PackedStringArray) -> void:
	for record: NetWorld.Record in _world._records.values():
		if record.state != NetWorld.Record.State.PENDING and _view_key(record) != record.view_key \
				and not record.dirty and not record.values.is_empty():
			problems.append("object %d: what decides who sees it changed, but it is not marked to be read whole."
					% record.id)
	for slot in _world._session._slots:
		var view := slot.view
		for id: int in view.seen:
			var record: NetWorld.Record = _world._records.get(id)
			if record == null:
				problems.append("player %d sees object %d, which is gone." % [slot.id, id])
			elif record.view_key == _view_key(record) and _lacks(view.seen[id], record) and not view.pending.has(id):
				problems.append("player %d: object %d waits to go but is not pending." % [slot.id, id])
		var number := 0
		for command in view.commands:
			if command.number <= number or command.number > view.command_floor \
					and not view.command_numbers.has(command.number):
				problems.append("player %d: command %d waits out of order, or its number is not taken." % [slot.id,
						command.number])
			number = command.number
		if view.rescan:
			continue
		for seen: NetSlotView.Seen in view.seen.values():
			if not view.has_copy_of(seen):
				problems.append(("player %d sees object %d with its copy in description %d of level %d; the client"
						+ " holds %d.") % [slot.id, seen.id, seen.hold, seen.space_id, view.hold_number(seen.space_id)])
		for record: NetWorld.Record in _world._records.values():
			var sees := _sees(slot, record)
			if record.view_key == _view_key(record) and sees != view.seen.has(record.id):
				problems.append("player %d %s object %d; a full look says the opposite." % [slot.id,
						"does not see" if sees else "sees", record.id])


## Forgets everything of the stream: the session ends.
func clear() -> void:
	_events.clear()
	_next_event = 1
	_too_large.clear()
	_written.clear()
