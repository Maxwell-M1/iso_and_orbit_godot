class_name NetStream
extends RefCounted
## The packet numbers of one connection of a session, one side's view: the numbers of its own packets, which packets
## of the other side came, and how far the other side has acknowledged. It belongs to the player's slot, not to the
## connection, so a player who comes back with its world goes on with the same numbers.
##
## Numbers start from 1 and grow by one a packet; 32 bits last more than two years at 60 packets a second.
##
## It also counts the stream packets each way and their bytes (without the transport's own headers), since it began and
## in the last whole second of session ticks, for debugging ([method NetSession.get_debug_facts]).

## How many packets the losses each way are counted over ([method get_loss_in], [method get_loss_out]): the newest
## that came, and those before it.
const LOSS_WINDOW := 32

## The number of the next packet of this side.
var next_seq := 1
## The newest packet of the other side that came; 0 before the first.
var received_seq := 0
## Bit [code]i[/code]: packet [code]received_seq − 1 − i[/code] of the other side came too.
var received_mask := 0
## Bit [code]i[/code]: packet [code]received_seq − 1 − i[/code] of the other side came after a newer one and was not
## used ([method receive] without [param note_older]).
var late_mask := 0
## The newest packet of this side the other side has acknowledged; 0 before the first.
var acked_seq := 0
## Bit [code]i[/code]: the other side has acknowledged packet [code]acked_seq − 1 − i[/code] of this side too.
var acked_mask := 0
## Packets of the other side below this number belong to an earlier connection and are ignored.
var floor_seq := 0
## Stream packets this side sent and their bytes; those of the other side that came and their bytes, also the stale and
## late ones.
var packets_out := 0
var bytes_out := 0
var packets_in := 0
var bytes_in := 0

# The second of session ticks being counted, the counts of [packets out, bytes out, packets in, bytes in] in it, and
# those of the second before.
var _second := -1
var _counting := PackedInt64Array([0, 0, 0, 0])
var _last_second := PackedInt64Array([0, 0, 0, 0])


## The number for the packet being sent.
func take_seq() -> int:
	next_seq += 1
	return next_seq - 1


## Notes that the other side's packet [param seq] came. Returns whether it is newer than every packet before it; a
## packet below [member floor_seq] is not noted and is not newer. An older packet is noted (acknowledged) only with
## [param note_older]: a client uses only the newest packets of the server and acknowledges only those.
func receive(seq: int, note_older := true) -> bool:
	if seq < floor_seq:
		return false
	var back := received_seq - seq - 1
	if not note_older and seq <= received_seq:
		# It came after a newer one and is not used: late, not lost.
		if back >= 0 and back < 32 and received_mask & (1 << back) == 0:
			late_mask |= 1 << back
		return false
	if seq > received_seq:
		var shift := seq - received_seq
		if received_seq == 0 or shift > 32:
			received_mask = 0
			late_mask = 0
		else:
			received_mask = ((received_mask << shift) | (1 << (shift - 1))) & 0xFFFFFFFF
			late_mask = (late_mask << shift) & 0xFFFFFFFF
		received_seq = seq
		return true
	if back >= 0 and back < 32:
		received_mask |= 1 << back
	return false


## Whether the other side's acknowledgement [param ack] with [param mask] covers this side's packet [param seq].
static func covers(ack: int, mask: int, seq: int) -> bool:
	var back := ack - 1 - seq
	return seq == ack or (back >= 0 and back < 32 and mask & (1 << back) != 0)


## Takes the other side's acknowledgement [param ack] with its [param mask] of earlier packets. Returns whether it
## acknowledges a packet newer than before. An acknowledgement of a packet not sent yet is ignored.
func acknowledge(ack: int, mask := 0) -> bool:
	if ack == acked_seq and ack > 0:
		# Packets that came late are acknowledged later under the same newest one.
		acked_mask |= mask
		return false
	if ack > acked_seq and ack < next_seq:
		acked_seq = ack
		acked_mask = mask
		return true
	return false


## The share of the other side's packets, from 0 to 1, that did not come of the last [constant LOSS_WINDOW] up to the
## newest that came; −1 before the first. A packet that came too late to be used is late ([method get_late_in]), not
## lost. A packet below [member floor_seq] belongs to an earlier connection and does not count.
func get_loss_in() -> float:
	if received_seq == 0:
		return -1.0
	return _loss(received_seq - maxi(floor_seq, 1), received_mask | late_mask)


## The share of the other side's packets, from 0 to 1, that came after a newer one and were not used, of the same
## packets as [method get_loss_in]; −1 before the first. Only a side that uses only the newest packets has them (a
## client: [method receive] without [param note_older]).
func get_late_in() -> float:
	if received_seq == 0:
		return -1.0
	return _loss(received_seq - maxi(floor_seq, 1), ~late_mask & 0xFFFFFFFF)


## The share of this side's packets, from 0 to 1, that the other side has not acknowledged of the last
## [constant LOSS_WINDOW] up to the newest it has acknowledged; −1 before the first acknowledgement.
func get_loss_out() -> float:
	if acked_seq == 0:
		return -1.0
	return _loss(acked_seq - 1, acked_mask)


## Counts a stream packet of [param size] bytes this side sent at session tick [param tick].
func count_out(size: int, tick: int) -> void:
	packets_out += 1
	bytes_out += size
	_roll(tick)
	_counting[0] += 1
	_counting[1] += size


## Counts a stream packet of [param size] bytes of the other side that came at session tick [param tick].
func count_in(size: int, tick: int) -> void:
	packets_in += 1
	bytes_in += size
	_roll(tick)
	_counting[2] += 1
	_counting[3] += size


## The counts of the last whole second of session ticks before [param tick]: packets out, bytes out, packets in, bytes
## in.
func get_last_second(tick: int) -> PackedInt64Array:
	_roll(tick)
	return _last_second.duplicate()


# Moves the counting on to the second of [param tick]: the second just over becomes the last, a gap leaves zeros.
func _roll(tick: int) -> void:
	var second := floori(float(tick) / Engine.physics_ticks_per_second)
	if second == _second:
		return
	_last_second = _counting if second == _second + 1 else PackedInt64Array([0, 0, 0, 0])
	_counting = PackedInt64Array([0, 0, 0, 0])
	_second = second


# The share missing of [param earlier] packets before a packet that came, of which [param mask] holds those that came
# too; only the last LOSS_WINDOW count.
static func _loss(earlier: int, mask: int) -> float:
	var window := clampi(earlier, 0, LOSS_WINDOW - 1)
	var missing := 0
	for bit in window:
		if mask & (1 << bit) == 0:
			missing += 1
	return float(missing) / (window + 1)

