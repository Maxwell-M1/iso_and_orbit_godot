class_name NetPackets
extends RefCounted
## The packets of a [NetSession] and the codes of its disconnects: what each carries and how it is written and read.
## Little-endian; the first byte is the [enum Kind]. Every reader checks each length and bound and returns null for a
## damaged or foreign packet, trailing bytes included: a packet from the network may be anything.
##
## A client sends [constant Kind.HELLO] until the server answers with [constant Kind.WELCOME] or [constant Kind.REJECT];
## after that both sides send one [constant Kind.STREAM] packet a tick. A new player is in once the server has its
## client's first stream packet, and the client counts itself in once it has the server's first one. A client that
## leaves over a connection the server may not have bound to its slot yet says so in a hello ([member Hello.leaving]).
## Every packet is unreliable: what must arrive is repeated until it is acknowledged.

## The version of these packets. A client with another version is refused.
const PROTOCOL := 4
## The bits of a hello's flags byte: [member Hello.holds_world] and [member Hello.leaving].
const HELLO_HOLDS_WORLD := 1
const HELLO_LEAVING := 2
## The bytes of a return token.
const TOKEN_SIZE := 16
## The bytes of the random number of a client's run ([member Hello.run]).
const RUN_SIZE := 8
## The most characters of a player's name.
const NAME_MAX_CHARS := 24
## The most bytes of a name in UTF-8.
const NAME_MAX_BYTES := NAME_MAX_CHARS * 4
## A stream packet that says its side leaves: a client leaves the game.
const FLAG_LEAVE := 1
## A stream packet that says the server stops.
const FLAG_STOP := 2
## A server's stream packet that carries the table of players.
const FLAG_TABLE := 4
## The most players in the table.
const TABLE_MAX := 64

## What a packet is: its first byte.
enum Kind {
	## A client asks to join or to come back.
	HELLO = 1,
	## The server takes the client in.
	WELCOME = 2,
	## The server refuses the client.
	REJECT = 3,
	## One tick of a stream of the session.
	STREAM = 4,
}

## The code a peer sends with its disconnect, and the reason of a refusal. What the other end must learn goes into the
## code: a packet that comes with the disconnect is dropped (see [NetHost]).
enum Code {
	## No code: the transport dropped the connection.
	NONE = 0,
	## The client leaves the game.
	LEAVE = 1,
	## The server stops.
	SERVER_STOPPED = 2,
	## A packet could not be read.
	PROTOCOL_ERROR = 3,
	## A client gives up one attempt to reach the server and tries again: not a leave.
	ATTEMPT_ABANDONED = 4,
	## Another version of the game or of these packets.
	REJECT_VERSION = 10,
	## The server has no place for one more player.
	REJECT_FULL = 11,
	## The token is unknown: the time to come back is over.
	REJECT_TOKEN = 12,
	## The slot is played by another game right now.
	REJECT_SLOT_BUSY = 13,
}


## What [constant Kind.HELLO] carries.
class Hello:
	var protocol := PROTOCOL
	## A hash of what both sides must have the same: kinds, schemas, the tick rate.
	var game_hash := 0
	## The number of this attempt of the client: the server binds a slot only to a newer one.
	var attempt := 0
	## The client still has its world: the server continues the stream instead of sending everything again.
	var holds_world := false
	## The client leaves: the server ends the slot of its run, whichever connection the slot has. A leave over a new
	## connection says who leaves, which a bare disconnect of a connection without a slot cannot.
	var leaving := false
	## The token of the slot to come back to, or empty for a new player.
	var token := PackedByteArray()
	## A random number of [constant RUN_SIZE] bytes that the client draws at its start: every attempt of one run of a
	## game has it, so the server knows them as one game's.
	var run := PackedByteArray()
	var name := ""


## What [constant Kind.WELCOME] carries.
class Welcome:
	## The attempt it answers.
	var attempt := 0
	var slot := 0
	var token := PackedByteArray()
	## The server's tick when it was sent.
	var server_tick := 0
	## How long the server waits for a lost player, in its ticks.
	var return_window := 0
	## The number of the server's next stream packet to this client.
	var next_seq := 0
	## The slot's name: the one asked for, made unique.
	var name := ""


## What [constant Kind.REJECT] carries.
class Reject:
	var attempt := 0
	## A [enum Code] from 10.
	var reason := Code.NONE


## The head of [constant Kind.STREAM]; the table of players may follow it ([constant FLAG_TABLE]), the world's part
## comes after.
class StreamHeader:
	## The number of this packet; each side counts its own.
	var seq := 0
	## The newest packet of the other side that came.
	var ack := 0
	## Bit [code]i[/code]: packet [code]ack − 1 − i[/code] of the other side came too.
	var ack_mask := 0
	## [constant FLAG_LEAVE], [constant FLAG_STOP], [constant FLAG_TABLE].
	var flags := 0
	## With [constant FLAG_LEAVE] or [constant FLAG_STOP]: a [enum Code].
	var reason := Code.NONE
	## The sender's session tick.
	var tick := 0
	## The tick of the newest packet that came from the other side, 0 for none ([NetClock]).
	var echo := 0
	## How many ticks that packet waited for this one.
	var wait := 0


## One player in the table of players that the server sends to its clients.
class TableEntry:
	var slot := 0
	var name := ""
	var state := PlayerSlot.State.ACTIVE


## The [enum Kind] of [param data], 0 if it is empty.
static func kind_of(data: PackedByteArray) -> int:
	return data[0] if not data.is_empty() else 0


static func write_hello(hello: Hello) -> PackedByteArray:
	var buffer := _start(Kind.HELLO)
	buffer.put_u16(hello.protocol)
	buffer.put_u32(hello.game_hash)
	buffer.put_u32(hello.attempt)
	buffer.put_u8((HELLO_HOLDS_WORLD if hello.holds_world else 0) | (HELLO_LEAVING if hello.leaving else 0))
	_put_bytes(buffer, hello.token)
	_put_bytes(buffer, hello.run)
	_put_name(buffer, hello.name)
	return buffer.data_array


static func read_hello(data: PackedByteArray) -> Hello:
	var buffer := _open(data, Kind.HELLO, 14 + RUN_SIZE)
	if buffer == null:
		return null
	var hello := Hello.new()
	hello.protocol = buffer.get_u16()
	hello.game_hash = buffer.get_u32()
	hello.attempt = buffer.get_u32()
	var flags := buffer.get_u8()
	if flags & ~(HELLO_HOLDS_WORLD | HELLO_LEAVING):
		return null
	hello.holds_world = flags & HELLO_HOLDS_WORLD != 0
	hello.leaving = flags & HELLO_LEAVING != 0
	var token: Variant = _get_bytes(buffer)
	if token == null or (token.size() != 0 and token.size() != TOKEN_SIZE):
		return null
	hello.token = token
	var run: Variant = _get_bytes(buffer)
	if run == null or run.size() != RUN_SIZE:
		return null
	hello.run = run
	var name: Variant = _get_name(buffer)
	if name == null or buffer.get_available_bytes() != 0:
		return null
	hello.name = name
	return hello


static func write_welcome(welcome: Welcome) -> PackedByteArray:
	var buffer := _start(Kind.WELCOME)
	buffer.put_u32(welcome.attempt)
	NetCodec.put_varuint(buffer, welcome.slot)
	buffer.put_data(welcome.token)
	buffer.put_u32(welcome.server_tick)
	buffer.put_u32(welcome.return_window)
	buffer.put_u32(welcome.next_seq)
	_put_name(buffer, welcome.name)
	return buffer.data_array


static func read_welcome(data: PackedByteArray) -> Welcome:
	var buffer := _open(data, Kind.WELCOME, 4)
	if buffer == null:
		return null
	var welcome := Welcome.new()
	welcome.attempt = buffer.get_u32()
	welcome.slot = NetCodec.get_varuint(buffer)
	if welcome.slot <= 0 or buffer.get_available_bytes() < TOKEN_SIZE + 12:
		return null
	welcome.token = buffer.get_data(TOKEN_SIZE)[1]
	welcome.server_tick = buffer.get_u32()
	welcome.return_window = buffer.get_u32()
	welcome.next_seq = buffer.get_u32()
	var name: Variant = _get_name(buffer)
	if name == null or buffer.get_available_bytes() != 0:
		return null
	welcome.name = name
	return welcome


static func write_reject(reject: Reject) -> PackedByteArray:
	var buffer := _start(Kind.REJECT)
	buffer.put_u32(reject.attempt)
	buffer.put_u8(reject.reason)
	return buffer.data_array


static func read_reject(data: PackedByteArray) -> Reject:
	var buffer := _open(data, Kind.REJECT, 5)
	if buffer == null:
		return null
	var reject := Reject.new()
	reject.attempt = buffer.get_u32()
	var reason := buffer.get_u8()
	if reason < Code.REJECT_VERSION or reason > Code.REJECT_SLOT_BUSY or buffer.get_available_bytes() != 0:
		return null
	reject.reason = reason as Code
	return reject


## The head of a stream packet; the table, if any, and the world's part go after it into the same [param buffer].
static func write_stream_header(buffer: StreamPeerBuffer, header: StreamHeader) -> void:
	buffer.put_u8(Kind.STREAM)
	buffer.put_u32(header.seq)
	buffer.put_u32(header.ack)
	buffer.put_u32(header.ack_mask)
	buffer.put_u8(header.flags)
	if header.flags & (FLAG_LEAVE | FLAG_STOP):
		buffer.put_u8(header.reason)
	buffer.put_u32(header.tick)
	buffer.put_u32(header.echo)
	buffer.put_u16(header.wait)


## Reads the head of a stream packet; [param reader] stays at what follows. Null if it is damaged.
static func read_stream_header(reader: NetReader) -> StreamHeader:
	if reader.u8() != Kind.STREAM:
		return null
	var header := StreamHeader.new()
	header.seq = reader.u32()
	header.ack = reader.u32()
	header.ack_mask = reader.u32()
	header.flags = reader.u8()
	if header.flags & (FLAG_LEAVE | FLAG_STOP):
		header.reason = reader.u8() as Code
	header.tick = reader.u32()
	header.echo = reader.u32()
	header.wait = reader.u16()
	if reader.failed or header.seq == 0 or header.flags & ~(FLAG_LEAVE | FLAG_STOP | FLAG_TABLE) != 0:
		return null
	return header


## Writes the table of players: its [param version] and [param slots].
static func write_table(buffer: StreamPeerBuffer, version: int, slots: Array[PlayerSlot]) -> void:
	NetCodec.put_varuint(buffer, version)
	NetCodec.put_varuint(buffer, mini(slots.size(), TABLE_MAX))
	for slot in slots.slice(0, TABLE_MAX):
		NetCodec.put_varuint(buffer, slot.id)
		buffer.put_u8(slot.state)
		NetCodec.put_text(buffer, slot.name, NAME_MAX_BYTES)


## Reads a table written by [method write_table] into [param entries]; returns its version, or −1 if it is damaged.
static func read_table(reader: NetReader, entries: Array[TableEntry]) -> int:
	var version := reader.varuint()
	var count := reader.varuint(TABLE_MAX)
	for index in count:
		var entry := TableEntry.new()
		entry.slot = reader.varuint()
		var state := reader.u8()
		entry.name = reader.text(NAME_MAX_BYTES)
		if reader.failed or entry.slot == 0 or state > PlayerSlot.State.LOST:
			return -1
		entry.state = state as PlayerSlot.State
		entries.append(entry)
	return version if not reader.failed else -1


static func _start(kind: Kind) -> StreamPeerBuffer:
	var buffer := StreamPeerBuffer.new()
	buffer.put_u8(kind)
	return buffer


# A buffer at the byte after the kind, or null if [param data] is of another kind or shorter than the kind and
# [param least] bytes.
static func _open(data: PackedByteArray, kind: Kind, least: int) -> StreamPeerBuffer:
	if data.size() < 1 + least or data[0] != kind:
		return null
	var buffer := StreamPeerBuffer.new()
	buffer.data_array = data
	buffer.seek(1)
	return buffer


static func _put_bytes(buffer: StreamPeerBuffer, bytes: PackedByteArray) -> void:
	buffer.put_u8(bytes.size())
	buffer.put_data(bytes)


static func _get_bytes(buffer: StreamPeerBuffer) -> Variant:
	if buffer.get_available_bytes() < 1:
		return null
	var size := buffer.get_u8()
	if buffer.get_available_bytes() < size:
		return null
	return buffer.get_data(size)[1] if size > 0 else PackedByteArray()


static func _put_name(buffer: StreamPeerBuffer, name: String) -> void:
	var bytes := name.left(NAME_MAX_CHARS).to_utf8_buffer()
	_put_bytes(buffer, bytes)


static func _get_name(buffer: StreamPeerBuffer) -> Variant:
	var bytes: Variant = _get_bytes(buffer)
	# The engine reports broken UTF-8 as an error: a client must not be able to fill the server's log.
	if bytes == null or bytes.size() > NAME_MAX_BYTES or not NetCodec.is_utf8(bytes):
		return null
	var name: String = bytes.get_string_from_utf8()
	if name.length() > NAME_MAX_CHARS:
		return null
	return name
