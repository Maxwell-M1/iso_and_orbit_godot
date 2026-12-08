class_name PlayerSlot
extends RefCounted
## A player on the server: from its client's first stream packet after the welcome until the player leaves, its time to
## come back runs out or the server stops. Before that first packet the slot is not in the game: the session lists it
## nowhere and tells nothing of it, and forgets it if the client gives up. A lost connection does not end a slot: the
## player comes back to it by its token, over the old connection or a new one. Made and changed only by the
## [NetSession] and its [NetWorld]; read it, do not write it.
##
## On a client, [method NetSession.get_slots] gives the server's table of players as slots that hold only
## [member id], [member name] and [member state].

## How the player is doing.
enum State {
	## Packets come.
	ACTIVE,
	## Nothing has come for a while; the slot waits for the player to come back.
	LOST,
	## The player is gone; [member left_reason] says why.
	LEFT,
}

## Why a player left.
enum LeftReason {
	## Not left.
	NONE,
	## The player left.
	LEFT,
	## The time to come back ran out.
	TIMEOUT,
	## The player's game sent a packet that could not be read.
	PROTOCOL_ERROR,
}

## The number of the slot in its session, from 1; never given again.
var id := 0
## The player's name, unique among the players of the session.
var name := ""
## The player plays in the server's own process, over a transport in memory.
var is_local := false
## How the player is doing.
var state := State.ACTIVE
## Why the player left.
var left_reason := LeftReason.NONE
## Grows every time the slot is bound to a new connection or comes back after a loss: whatever was meant for the
## connection before is stale.
var epoch := 0
## The packet numbers of the slot's stream; they outlive a connection.
var stream := NetStream.new()
## The time across the slot's connection.
var clock := NetClock.new()
## What the player's client has of the world; it outlives a connection, unless the player comes back without its
## world.
var view := NetSlotView.new()
## The token the player comes back with.
var token := PackedByteArray()
## The connection: the index of the session's host, −1 without a connection.
var host_index := -1
## The connection: the peer on that host.
var peer := 0
## The session tick of the last packet from the connection.
var last_heard := 0
## The newest attempt of the player's game that the slot was bound to.
var attempt := 0
## The run of the player's game that made that attempt ([member NetPackets.Hello.run]).
var run := PackedByteArray()
## The newest version of the table of players that the client has acknowledged, the version last sent, in which
## packet and at which tick.
var table_acked := 0
var table_sent := 0
var table_sent_seq := 0
var table_sent_tick := -1
## Frames of the player's input that were dropped: for an object the player does not control, that could not be read
## ([method NetInputSource.apply_frame]), or that came early ([member NetSessionSettings.input_queue_frames]).
var dropped_frames := 0
## The player's commands that ran on the server, and those it refused ([signal NetSession.command_refused]).
var commands_run := 0
var commands_refused := 0
## How many commands the player may still send ([member NetSessionSettings.commands_per_second]), as of the session tick
## [member command_tick]; that tick is −1 before the first command.
var command_allowance := 0.0
var command_tick := -1
## The bytes the slot's stream may still take ([member NetSessionSettings.slot_budget]); below zero after a packet
## that took more than was left.
var budget_left := 0.0


## Whether the slot has a connection now.
func is_connected_now() -> bool:
	return host_index >= 0
