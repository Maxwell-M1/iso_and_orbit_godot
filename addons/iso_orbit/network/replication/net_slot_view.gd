class_name NetSlotView
extends RefCounted
## What one player's client has of the server's world and what is on its way there: the objects it sees with the
## versions it has acknowledged, the entries and events that must arrive, and the packets in flight. It belongs to the
## player's slot and outlives a connection; a player who comes back without its world gets a new one. Made and
## changed only by the [NetWorld].

## An object that the client sees, or saw and must hear has gone.
class Seen:
	var id := 0
	## Grows each time the object comes into this client's view.
	var generation := 0
	## The space of the client's copy, as the client last acknowledged it, or the space it came into view in, and the
	## number of the client's description of that level (0 in the global space). The copy goes with that description:
	## an object of the level is made again as the scene has it, one the client made is gone.
	var space_id := 0
	var hold := 0
	var authored := false
	## When it came into view.
	var appear_tick := 0
	## When its spawn was last sent; −1 if never.
	var spawn_sent := -1
	## The client has it: its spawn was acknowledged. A level object is known from the start.
	var known := false
	var acked_version := -1
	var acked_epoch := 0
	## When its owner, space and epoch were last sent; −1 if never.
	var change_sent := -1
	## When its state was last sent; −1 if never.
	var update_sent := -1


## An object that must be told gone.
class Despawn:
	var id := 0
	var generation := 0
	var tick := 0
	var reason := &""
	var sent := -1


## A space that the client holds and the server has.
class Held:
	var id := 0
	## Which description of the level the client holds ([member NetSpace.hold]).
	var number := 0
	## The objects that were there when the space came into view, which the client must have before it hears that
	## the space is complete: the version each must reach, [constant NEEDS_SPAWN] or [constant NEEDS_DESPAWN].
	var initial := {}
	var synced_sent := -1
	var synced_acked := false


## An event on its way to this client.
class Outgoing:
	var event: NetEvent
	## Sent as an event of its space at its place: the client never had the object.
	var as_space := false
	var sent := -1


## The frames of the player's input for one object it controls ([NetInputSource]), waiting on the server in their
## order.
class InputQueue:
	## The object's epoch the frames are for.
	var epoch := 0
	## The waiting frames' numbers, in order, and their bytes by number.
	var numbers: Array[int] = []
	var frames := {}
	## The last frame taken, and the server tick its input was applied at; 0 before the first.
	var last := 0
	var applied_tick := 0
	## Ticks without a frame since the last one, and the ticks the object waited, saved for a catch-up.
	var idle := 0
	var saved := 0
	## The fewest frames waiting at the start of a tick in this second and its ticks so far; the frames over the reserve
	## that waited all through the last second, which came early and are dropped.
	var smallest := 0
	var window := 0
	var excess := 0
	## The newest of the player's commands for the object that has run or been refused, in any epoch; 0 before the
	## first.
	var done_command := 0


## A command of the player that waits on the server to run or to be refused ([method NetSession.send_command]).
class CommandIn:
	var number := 0
	## The command in the session's table; null if its code is not there.
	var command: NetSession.Command
	## The last frame of input the player's game had made when the player gave it: it runs after that frame.
	var frame := 0
	## The object it is for, with that object's epoch then; 0 for the slot.
	var object := 0
	var epoch := 0
	var arguments := []
	## Why it is refused, found as it came.
	var refusal := NetSession.CommandRefusal.NONE


## [member Held.initial]: the object's spawn must be acknowledged.
const NEEDS_SPAWN := -1
## [member Held.initial]: the object's despawn must be acknowledged.
const NEEDS_DESPAWN := -2

## What an acknowledged packet carried, the first value of each item.
enum Ack {
	SPAWN,
	UPDATE,
	CHANGE,
	DESPAWN,
	SPACE,
	SYNCED,
	REMOVED,
	EVENT,
}

## Objects by number.
var seen := {}
## Seen objects that may have something to send, by number: a spawn, a change or a state the client has not
## acknowledged. Every seen object that has one is here; one with nothing left goes when the stream looks at it.
var pending := {}
## The view must be made again from every object: what the client holds changed, or a seen object was taken out.
var rescan := true
## The walk that finds objects whose state may go again: the numbers of the seen objects when it began, how far it
## went, and the objects found due, by number.
var refresh_ids: Array = []
var refresh_at := 0
var refresh_due := {}
## The newest generation of the objects the client made copies of (not level objects) that left the view and may
## come back, by number. An object the world drops leaves it.
var generations := {}
## Objects to tell gone, by number.
var despawns := {}
## Objects that left the view this tick, by number: whether the client had them. Their events of this tick go as theirs
## if it had, at their place if not.
var departed := {}
## Spaces the client holds, by number.
var held := {}
## The held spaces whose completion the client has acknowledged since the world last told the game
## ([signal NetWorld.slot_space_synced]).
var synced: Array[Held] = []
## The level space the player follows, 0 for none; the one the client acknowledged; when it was last sent.
var followed := 0
var followed_acked := 0
var followed_sent := -1
## Grows each time the followed level changes: the acknowledgement of an earlier announcement of the same level says
## nothing of this one.
var follows := 0
## The frames of the player's input, by the number of the object ([NetSlotView.InputQueue]).
var inputs := {}
## The player's commands: every number up to [member command_floor] has come, and the numbers above it that came; the
## commands that wait, by number. A player's game that comes back without its world counts from 1 in a new view.
var command_floor := 0
var command_numbers := {}
var commands: Array[CommandIn] = []
## Removed spaces to tell the client about, with when each was last sent.
var removed := {}
var events: Array[Outgoing] = []
# Packets in flight by number: what each carried, as arrays [Ack, number, value, entry]. The entry is the very Seen,
# Despawn or Held it was sent for: numbers come again (a new life, a new description of a level), and an
# acknowledgement means nothing for another entry of the same number. A spawn adds its epoch, and a spawn and a change
# the space they named with the number of the client's description of it then.
var _log := {}


## The generation an object gets when it comes into view now.
func next_generation(id: int) -> int:
	return (int(generations.get(id, 0)) + 1) & 0xFF


## The number of the client's description of the level [param space_id] that it holds; 0 if it holds none (the global
## space has no descriptions).
func hold_number(space_id: int) -> int:
	var space: Held = held.get(space_id)
	return space.number if space != null else 0


## Whether the client still holds the description that has the copy of [param object] ([member Seen.hold]).
func has_copy_of(object: Seen) -> bool:
	return object.space_id == NetSpace.GLOBAL or hold_number(object.space_id) == object.hold


## Notes what packet [param seq] carries.
func log_packet(seq: int, items: Array) -> void:
	if not items.is_empty():
		_log[seq] = items


## Takes the client's acknowledgement [param ack] with [param mask]: what the packets it covers carried has arrived.
## Packets too old to be covered any more are forgotten; what they carried is sent again when due.
func acknowledge(ack: int, mask: int) -> void:
	for seq: int in _log.keys():
		if NetStream.covers(ack, mask, seq):
			for item: Array in _log[seq]:
				_arrived(item)
			_log.erase(seq)
		elif seq < ack - 32:
			_log.erase(seq)


func _arrived(item: Array) -> void:
	var id: int = item[1]
	match item[0]:
		Ack.SPAWN, Ack.UPDATE, Ack.CHANGE:
			var object: Seen = item[3]
			if seen.get(id) != object:
				return
			if item[0] == Ack.CHANGE:
				if item[2] > object.acked_epoch:
					_moved_copy(object, item[4], item[5])
				object.acked_epoch = maxi(object.acked_epoch, item[2])
				return
			object.acked_version = maxi(object.acked_version, item[2])
			if item[0] == Ack.SPAWN:
				object.known = true
				if item[4] >= object.acked_epoch:
					_moved_copy(object, item[5], item[6])
				object.acked_epoch = maxi(object.acked_epoch, item[4])
		Ack.DESPAWN:
			if despawns.get(id) == item[3]:
				despawns.erase(id)
		Ack.SPACE:
			if id == followed and item[2] == follows:
				followed_acked = id
		Ack.SYNCED:
			var space: Held = item[3]
			if held.get(id) == space and not space.synced_acked:
				space.synced_acked = true
				synced.append(space)
		Ack.REMOVED:
			removed.erase(id)
		Ack.EVENT:
			for index in events.size():
				if events[index].event.id == id:
					events.remove_at(index)
					break


# The client has the copy of [param object] in the space [param space_id], in its description [param hold]. If it no
# longer holds that one, the copy went with it: the view is made again.
func _moved_copy(object: Seen, space_id: int, hold: int) -> void:
	object.space_id = space_id
	object.hold = hold
	if not has_copy_of(object):
		rescan = true
