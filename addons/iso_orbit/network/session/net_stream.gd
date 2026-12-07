class_name NetStream
extends RefCounted
## The packet numbers of one connection of a session, one side's view: the numbers of its own packets, which packets
## of the other side came, and how far the other side has acknowledged. It belongs to the player's slot, not to the
## connection, so a player who comes back with its world goes on with the same numbers.
##
## Numbers start from 1 and grow by one a packet; 32 bits last more than two years at 60 packets a second.

## The number of the next packet of this side.
var next_seq := 1
## The newest packet of the other side that came; 0 before the first.
var received_seq := 0
## Bit [code]i[/code]: packet [code]received_seq − 1 − i[/code] of the other side came too.
var received_mask := 0
## The newest packet of this side the other side has acknowledged; 0 before the first.
var acked_seq := 0
## Packets of the other side below this number belong to an earlier connection and are ignored.
var floor_seq := 0


## The number for the packet being sent.
func take_seq() -> int:
	next_seq += 1
	return next_seq - 1


## Notes that the other side's packet [param seq] came. Returns whether it is newer than every packet before it; a
## packet below [member floor_seq] is not noted and is not newer. An older packet is noted (acknowledged) only with
## [param note_older]: a client uses only the newest packets of the server and acknowledges only those.
func receive(seq: int, note_older := true) -> bool:
	if seq < floor_seq or (not note_older and seq <= received_seq):
		return false
	if seq > received_seq:
		var shift := seq - received_seq
		if received_seq == 0 or shift > 32:
			received_mask = 0
		else:
			received_mask = ((received_mask << shift) | (1 << (shift - 1))) & 0xFFFFFFFF
		received_seq = seq
		return true
	var back := received_seq - seq - 1
	if back >= 0 and back < 32:
		received_mask |= 1 << back
	return false


## Whether the other side's acknowledgement [param ack] with [param mask] covers this side's packet [param seq].
static func covers(ack: int, mask: int, seq: int) -> bool:
	var back := ack - 1 - seq
	return seq == ack or (back >= 0 and back < 32 and mask & (1 << back) != 0)


## Takes the other side's acknowledgement [param ack]. Returns whether it acknowledges a packet newer than before.
## An acknowledgement of a packet not sent yet is ignored.
func acknowledge(ack: int) -> bool:
	if ack > acked_seq and ack < next_seq:
		acked_seq = ack
		return true
	return false

