class_name NetReader
extends RefCounted
## Reads the bytes of a packet from the network, which may be anything: every read checks that the bytes are there and
## within bounds. A read that fails sets [member failed] and returns a zero value; the caller checks [member failed]
## once at the end of what it reads.

## A read went past the end or out of bounds.
var failed := false
## The bytes being read.
var buffer := StreamPeerBuffer.new()


## A reader of [param data] from its first byte.
static func of(data: PackedByteArray) -> NetReader:
	var reader := NetReader.new()
	reader.buffer.data_array = data
	return reader


## A reader that goes on in [param stream] where it stands.
static func over(stream: StreamPeerBuffer) -> NetReader:
	var reader := NetReader.new()
	reader.buffer = stream
	return reader


## How many bytes are left.
func remaining() -> int:
	return buffer.get_available_bytes()


## Whether everything has been read and nothing failed.
func is_done() -> bool:
	return not failed and buffer.get_available_bytes() == 0


## Marks the read as failed.
func fail() -> void:
	failed = true


func u8() -> int:
	return buffer.get_u8() if _has(1) else 0


func u16() -> int:
	return buffer.get_u16() if _has(2) else 0


func u32() -> int:
	return buffer.get_u32() if _has(4) else 0


func u64() -> int:
	return buffer.get_u64() if _has(8) else 0


func f32() -> float:
	return buffer.get_float() if _has(4) else 0.0


## A number written by [method NetCodec.put_varuint]; fails above [param limit].
func varuint(limit := 0xFFFFFFFF) -> int:
	if failed:
		return 0
	var value := NetCodec.get_varuint(buffer, limit)
	if value < 0:
		failed = true
		return 0
	return value


## A number written by [method NetCodec.put_varint].
func varint() -> int:
	var zigzag := 0
	for index in 10:
		var part := u8()
		if failed:
			return 0
		zigzag |= (part & 0x7F) << (7 * index)
		if part < 0x80:
			if index == 9 and part > 1:
				break
			return ((zigzag >> 1) & 0x7FFFFFFFFFFFFFFF) ^ -(zigzag & 1)
	failed = true
	return 0


## [param count] bytes.
func bytes(count: int) -> PackedByteArray:
	if count < 0 or not _has(count):
		failed = true
		return PackedByteArray()
	return buffer.get_data(count)[1] if count > 0 else PackedByteArray()


## Text written by [method NetCodec.put_text], at most [param max_bytes] bytes of well-formed UTF-8.
func text(max_bytes: int) -> String:
	var size := varuint(max_bytes)
	var data := bytes(size)
	if failed or not NetCodec.is_utf8(data):
		failed = true
		return ""
	return data.get_string_from_utf8()


func _has(count: int) -> bool:
	if failed or buffer.get_available_bytes() < count:
		failed = true
		return false
	return true
