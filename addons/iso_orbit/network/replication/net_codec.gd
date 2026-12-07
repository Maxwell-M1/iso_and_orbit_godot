class_name NetCodec
extends RefCounted
## How values of networked properties and of event arguments are written into packets, read from them and blended
## for display. The types that can be sent are those of [constant TYPES]. A float with a precision is written as a
## whole number of steps; without one, as a 32-bit float. [method quantize] gives the value exactly as the other side
## reads it, so both sides compare the same numbers.

## The value types that can be sent.
const TYPES: Array[int] = [TYPE_BOOL, TYPE_INT, TYPE_FLOAT, TYPE_STRING, TYPE_STRING_NAME, TYPE_VECTOR2, TYPE_VECTOR2I,
		TYPE_VECTOR3, TYPE_VECTOR3I, TYPE_VECTOR4, TYPE_COLOR, TYPE_QUATERNION, TYPE_BASIS, TYPE_TRANSFORM3D,
		TYPE_PACKED_BYTE_ARRAY]
## The most bytes of a text or byte array value.
const MAX_VALUE_BYTES := 1000
## The largest number of precision steps a float may take: the floats of a double stay whole up to it.
const MAX_STEPS := 1 << 53

# Holds one float to round it to 32 bits without allocating each time.
static var _single := PackedFloat32Array([0.0])
# Errors reported once.
static var _reported := {}


## Whether values of [param type] can be sent.
static func is_supported(type: int) -> bool:
	return TYPES.has(type)


## Why a property shown with [param display] cannot hold a value of [param type]; empty if it can.
static func check(display: NetProperty.Display, type: int) -> String:
	if not is_supported(type):
		return "a value of type %s cannot be sent." % type_string(type)
	var allowed: Array[int] = []
	match display:
		NetProperty.Display.LINEAR:
			allowed = [TYPE_FLOAT, TYPE_VECTOR2, TYPE_VECTOR3, TYPE_VECTOR4, TYPE_COLOR]
		NetProperty.Display.ANGLE:
			allowed = [TYPE_FLOAT]
		NetProperty.Display.BASIS:
			allowed = [TYPE_BASIS, TYPE_QUATERNION]
		NetProperty.Display.TRANSFORM:
			allowed = [TYPE_TRANSFORM3D]
		_:
			return ""
	if not allowed.has(type):
		return "display %s does not blend a %s." % [NetProperty.Display.keys()[display], type_string(type)]
	return ""


## [param value] of [param type] as the other side reads it after [method write] with [param precision]. A value of
## another type is converted first.
static func quantize(type: int, value: Variant, precision: float) -> Variant:
	if typeof(value) != type:
		value = type_convert(value, type)
	match type:
		TYPE_FLOAT:
			return _float(value, precision)
		TYPE_VECTOR2:
			return Vector2(_float(value.x, precision), _float(value.y, precision))
		TYPE_VECTOR3:
			return _vector3(value, precision)
		TYPE_VECTOR4:
			return Vector4(_float(value.x, precision), _float(value.y, precision), _float(value.z, precision),
					_float(value.w, precision))
		TYPE_COLOR:
			return Color(_float(value.r, precision), _float(value.g, precision), _float(value.b, precision),
					_float(value.a, precision))
		TYPE_QUATERNION:
			var quaternion := Quaternion(_float(value.x, precision), _float(value.y, precision),
					_float(value.z, precision), _float(value.w, precision))
			return quaternion.normalized() if quaternion.length_squared() > 0.0 else Quaternion()
		TYPE_BASIS:
			return Basis(_vector3(value.x, precision), _vector3(value.y, precision), _vector3(value.z, precision))
		TYPE_TRANSFORM3D:
			return Transform3D(quantize(TYPE_BASIS, value.basis, precision), _vector3(value.origin, precision))
		TYPE_STRING:
			return _cut_text(value)
		TYPE_STRING_NAME:
			return StringName(_cut_text(str(value)))
		TYPE_PACKED_BYTE_ARRAY:
			return value.slice(0, MAX_VALUE_BYTES)
	return value


## Writes [param value] of [param type] with [param precision]. Text and byte arrays longer than
## [constant MAX_VALUE_BYTES] are cut.
static func write(buffer: StreamPeerBuffer, type: int, value: Variant, precision: float) -> void:
	if typeof(value) != type:
		value = type_convert(value, type)
	match type:
		TYPE_BOOL:
			buffer.put_u8(1 if value else 0)
		TYPE_INT:
			put_varint(buffer, value)
		TYPE_FLOAT:
			_put_float(buffer, value, precision)
		TYPE_VECTOR2:
			for axis: float in [value.x, value.y]:
				_put_float(buffer, axis, precision)
		TYPE_VECTOR2I:
			put_varint(buffer, value.x)
			put_varint(buffer, value.y)
		TYPE_VECTOR3:
			_put_vector3(buffer, value, precision)
		TYPE_VECTOR3I:
			for axis: int in [value.x, value.y, value.z]:
				put_varint(buffer, axis)
		TYPE_VECTOR4, TYPE_QUATERNION:
			for axis: float in [value.x, value.y, value.z, value.w]:
				_put_float(buffer, axis, precision)
		TYPE_COLOR:
			for channel: float in [value.r, value.g, value.b, value.a]:
				_put_float(buffer, channel, precision)
		TYPE_BASIS:
			_put_basis(buffer, value, precision)
		TYPE_TRANSFORM3D:
			_put_basis(buffer, value.basis, precision)
			_put_vector3(buffer, value.origin, precision)
		TYPE_STRING, TYPE_STRING_NAME:
			put_text(buffer, str(value), MAX_VALUE_BYTES)
		TYPE_PACKED_BYTE_ARRAY:
			var data: PackedByteArray = value.slice(0, MAX_VALUE_BYTES)
			put_varuint(buffer, data.size())
			buffer.put_data(data)


## A value of [param type] written with [param precision]; [member NetReader.failed] if it cannot be read.
static func read(reader: NetReader, type: int, precision: float) -> Variant:
	match type:
		TYPE_BOOL:
			var flag := reader.u8()
			if flag > 1:
				reader.fail()
			return flag == 1
		TYPE_INT:
			return reader.varint()
		TYPE_FLOAT:
			return _get_float(reader, precision)
		TYPE_VECTOR2:
			return Vector2(_get_float(reader, precision), _get_float(reader, precision))
		TYPE_VECTOR2I:
			return Vector2i(_get_int32(reader), _get_int32(reader))
		TYPE_VECTOR3:
			return _get_vector3(reader, precision)
		TYPE_VECTOR3I:
			return Vector3i(_get_int32(reader), _get_int32(reader), _get_int32(reader))
		TYPE_VECTOR4:
			return Vector4(_get_float(reader, precision), _get_float(reader, precision), _get_float(reader, precision),
					_get_float(reader, precision))
		TYPE_QUATERNION:
			var quaternion := Quaternion(_get_float(reader, precision), _get_float(reader, precision),
					_get_float(reader, precision), _get_float(reader, precision))
			return quaternion.normalized() if quaternion.length_squared() > 0.0 else Quaternion()
		TYPE_COLOR:
			return Color(_get_float(reader, precision), _get_float(reader, precision), _get_float(reader, precision),
					_get_float(reader, precision))
		TYPE_BASIS:
			return _get_basis(reader, precision)
		TYPE_TRANSFORM3D:
			var basis := _get_basis(reader, precision)
			return Transform3D(basis, _get_vector3(reader, precision))
		TYPE_STRING:
			return reader.text(MAX_VALUE_BYTES)
		TYPE_STRING_NAME:
			return StringName(reader.text(MAX_VALUE_BYTES))
		TYPE_PACKED_BYTE_ARRAY:
			return reader.bytes(reader.varuint(MAX_VALUE_BYTES))
	reader.fail()
	return null


## [param from] and [param to] of [param type] blended by [param weight] as [param display] shows them; [param period]
## above 0 makes a LINEAR float go the short way round and stay in [code][0, period)[/code].
static func blend(display: NetProperty.Display, type: int, from: Variant, to: Variant, weight: float,
		period := 0.0) -> Variant:
	match display:
		NetProperty.Display.LINEAR:
			if type == TYPE_FLOAT:
				if period > 0.0:
					var step := fposmod(to - from + period * 0.5, period) - period * 0.5
					return fposmod(from + step * weight, period)
				return lerpf(from, to, weight)
			return from.lerp(to, weight)
		NetProperty.Display.ANGLE:
			return lerp_angle(from, to, weight)
		NetProperty.Display.BASIS:
			if type == TYPE_QUATERNION:
				return (from as Quaternion).slerp(to, weight)
			# Basis.slerp() wants a basis without scale: rotation and scale are blended apart.
			var rotation: Quaternion = from.get_rotation_quaternion().slerp(to.get_rotation_quaternion(), weight)
			return Basis(rotation.normalized()) * Basis.from_scale(from.get_scale().lerp(to.get_scale(), weight))
		NetProperty.Display.TRANSFORM:
			return (from as Transform3D).interpolate_with(to, weight)
	return to if weight >= 1.0 else from


## Whether [param first] and [param second] of [param type] are the same value, floats within a small error: a
## setter may store a value a little differently from how it was given. A value not sent (null) is the same only as
## another one not sent.
static func equal(type: int, first: Variant, second: Variant) -> bool:
	if typeof(first) != typeof(second):
		return false
	if first == null:
		return true
	match type:
		TYPE_FLOAT:
			return is_equal_approx(first, second)
		TYPE_VECTOR2, TYPE_VECTOR3, TYPE_VECTOR4, TYPE_COLOR, TYPE_QUATERNION, TYPE_BASIS, TYPE_TRANSFORM3D:
			return first.is_equal_approx(second)
	return first == second


## Writes [param value] with its type before it, for values without a schema (event arguments). Returns false, writing
## nothing, if its type cannot be sent.
static func write_tagged(buffer: StreamPeerBuffer, value: Variant) -> bool:
	var type := typeof(value)
	if not is_supported(type):
		return false
	buffer.put_u8(type)
	write(buffer, type, value, 0.0)
	return true


## A value written by [method write_tagged].
static func read_tagged(reader: NetReader) -> Variant:
	var type := reader.u8()
	if reader.failed or not is_supported(type):
		reader.fail()
		return null
	return read(reader, type, 0.0)


## Writes a number from 0 below 2⁶³ in 7-bit groups, the low first: 1 byte below 128.
static func put_varuint(buffer: StreamPeerBuffer, value: int) -> void:
	assert(value >= 0)
	while value >= 0x80:
		buffer.put_u8((value & 0x7F) | 0x80)
		value >>= 7
	buffer.put_u8(value)


## A number written by [method put_varuint]; −1 if it is cut short, too long or above [param limit].
static func get_varuint(buffer: StreamPeerBuffer, limit := 0xFFFFFFFF) -> int:
	var value := 0
	for index in 9:
		if buffer.get_available_bytes() < 1:
			return -1
		var part := buffer.get_u8()
		value |= (part & 0x7F) << (7 * index)
		if part < 0x80:
			return value if value >= 0 and value <= limit else -1
	return -1


## Writes any whole number, small ones of either sign in few bytes (zigzag order: 0, −1, 1, −2...).
static func put_varint(buffer: StreamPeerBuffer, value: int) -> void:
	var zigzag := (value << 1) ^ (value >> 63)
	for index in 10:
		var part := zigzag & 0x7F
		# A logical shift: the zigzag number is unsigned.
		zigzag = (zigzag >> 7) & 0x01FFFFFFFFFFFFFF
		if zigzag == 0:
			buffer.put_u8(part)
			return
		buffer.put_u8(part | 0x80)


## Writes [param text] as UTF-8 with its length, cut to at most [param max_bytes] bytes on a whole character.
static func put_text(buffer: StreamPeerBuffer, text: String, max_bytes: int) -> void:
	var data := _utf8_cut(text, max_bytes)
	put_varuint(buffer, data.size())
	buffer.put_data(data)


## Whether [param bytes] are well-formed UTF-8: no overlong forms, no surrogates, nothing above U+10FFFF, no zero. The
## engine reports broken UTF-8 as an error: the other side must not be able to fill the log.
static func is_utf8(bytes: PackedByteArray) -> bool:
	var index := 0
	while index < bytes.size():
		var lead := bytes[index]
		var extra := 0
		var code := 0
		if lead == 0:
			return false
		elif lead < 0x80:
			index += 1
			continue
		elif lead >= 0xC2 and lead <= 0xDF:
			extra = 1
			code = lead & 0x1F
		elif lead >= 0xE0 and lead <= 0xEF:
			extra = 2
			code = lead & 0x0F
		elif lead >= 0xF0 and lead <= 0xF4:
			extra = 3
			code = lead & 0x07
		else:
			return false
		if index + extra >= bytes.size():
			return false
		for offset in range(1, extra + 1):
			var next := bytes[index + offset]
			if next & 0xC0 != 0x80:
				return false
			code = (code << 6) | (next & 0x3F)
		var least: int = [0, 0x80, 0x800, 0x10000][extra]
		if code < least or code > 0x10FFFF or (code >= 0xD800 and code <= 0xDFFF):
			return false
		index += extra + 1
	return true


static func _float(value: float, precision: float) -> float:
	if precision > 0.0:
		return float(_steps(value, precision)) * precision
	if not is_finite(value):
		_report("NetCodec: %s cannot be sent; it is sent as 0." % value)
		return 0.0
	_single[0] = value
	return _single[0]


# [param text] as it is sent: at most [constant MAX_VALUE_BYTES] bytes.
static func _cut_text(text: String) -> String:
	return text if text.length() * 4 <= MAX_VALUE_BYTES else _utf8_cut(text, MAX_VALUE_BYTES).get_string_from_utf8()


static func _utf8_cut(text: String, max_bytes: int) -> PackedByteArray:
	var data := text.to_utf8_buffer()
	if data.size() > max_bytes:
		var end := max_bytes
		while end > 0 and data[end] & 0xC0 == 0x80:
			end -= 1
		data = data.slice(0, end)
	return data


# Reports [param message] once: a value read every tick would repeat it every tick.
static func _report(message: String) -> void:
	if not _reported.has(message):
		_reported[message] = true
		push_error(message)


static func _vector3(value: Vector3, precision: float) -> Vector3:
	return Vector3(_float(value.x, precision), _float(value.y, precision), _float(value.z, precision))


# [param value] in whole steps of [param precision]. A value that is not finite or too large for its steps is an
# error of the game; it is sent as 0.
static func _steps(value: float, precision: float) -> int:
	var steps := roundf(value / precision)
	if not is_finite(steps) or absf(steps) > MAX_STEPS:
		_report("NetCodec: %s cannot be sent in steps of %s; it is sent as 0." % [value, precision])
		return 0
	return int(steps)


static func _put_float(buffer: StreamPeerBuffer, value: float, precision: float) -> void:
	if precision > 0.0:
		put_varint(buffer, _steps(value, precision))
	else:
		buffer.put_float(value if is_finite(value) else 0.0)


static func _get_float(reader: NetReader, precision: float) -> float:
	if precision > 0.0:
		var steps := reader.varint()
		if absi(steps) > MAX_STEPS:
			reader.fail()
		return float(steps) * precision
	var value := reader.f32()
	if not is_finite(value):
		reader.fail()
	return value


static func _get_int32(reader: NetReader) -> int:
	var value := reader.varint()
	if value < -0x80000000 or value > 0x7FFFFFFF:
		reader.fail()
	return value


static func _put_vector3(buffer: StreamPeerBuffer, value: Vector3, precision: float) -> void:
	for axis: float in [value.x, value.y, value.z]:
		_put_float(buffer, axis, precision)


static func _get_vector3(reader: NetReader, precision: float) -> Vector3:
	return Vector3(_get_float(reader, precision), _get_float(reader, precision), _get_float(reader, precision))


static func _put_basis(buffer: StreamPeerBuffer, value: Basis, precision: float) -> void:
	for column: Vector3 in [value.x, value.y, value.z]:
		_put_vector3(buffer, column, precision)


static func _get_basis(reader: NetReader, precision: float) -> Basis:
	var x := _get_vector3(reader, precision)
	var y := _get_vector3(reader, precision)
	return Basis(x, y, _get_vector3(reader, precision))
