class_name NetClock
extends RefCounted
## Time across one connection, in session ticks: how long a packet takes there and back, and, on a client, which tick
## the server is at now and which one its copies show.
##
## Every stream packet carries its side's tick and echoes the tick of the newest packet that came from the other side,
## with how many ticks that one waited for the answer. The round trip is the smallest of the recent samples: a late
## packet only makes one sample longer. Ticks, not clock time: a paused tree does not count, and the checks over a
## loopback, whose time is physics frames, stay the same from run to run.

## How many recent round trips are kept.
const SAMPLES := 16
## The client: a server tick estimate this many seconds off a new sample is replaced at once, not smoothed.
const JUMP_SECONDS := 0.5
## The client: how far each sample moves the estimate of the server tick.
const SMOOTHING := 0.1
## Ticks added to the round trip before sending again what was not acknowledged.
const RESEND_MARGIN := 2
## Ticks to wait for an acknowledgement before the round trip is known.
const RESEND_UNKNOWN := 10

var _heard_tick := 0
var _heard_at := -1
var _samples := PackedInt32Array()
var _next_sample := 0
var _rtt := -1
var _offset := 0.0
var _has_offset := false


## Notes the newest packet of the other side, which came at [param now]: its [param tick], and its echo of one of
## this side's ticks ([param echo], 0 for none) after waiting [param wait] ticks there.
func note(now: int, tick: int, echo: int, wait: int) -> void:
	_heard_tick = tick
	_heard_at = now
	if echo <= 0 or echo > now:
		return
	var sample := maxi(now - echo - wait, 0)
	if _samples.size() < SAMPLES:
		_samples.append(sample)
	else:
		_samples[_next_sample] = sample
		_next_sample = (_next_sample + 1) % SAMPLES
	_rtt = _samples[0]
	for value in _samples:
		_rtt = mini(_rtt, value)


## The tick to echo in a packet: the other side's, from its newest packet; 0 before the first.
func get_echo() -> int:
	return _heard_tick


## How many ticks the newest packet of the other side has waited for the answer by [param now].
func get_wait(now: int) -> int:
	return clampi(now - _heard_at, 0, 0xFFFF) if _heard_at >= 0 else 0


## The round trip in ticks; −1 before the first sample.
func get_rtt() -> int:
	return _rtt


## How many ticks to wait for an acknowledgement before sending again what must arrive: a little longer than the
## round trip.
func get_resend_ticks() -> int:
	return _rtt + RESEND_MARGIN if _rtt >= 0 else RESEND_UNKNOWN


## The client: notes that a packet of the server's tick [param server_tick] came at [param now]. Call it after
## [method note] of the same packet.
func note_server_tick(now: int, server_tick: int) -> void:
	var sample := server_tick + maxi(_rtt, 0) * 0.5 - now
	if not _has_offset or absf(sample - _offset) > JUMP_SECONDS * Engine.physics_ticks_per_second:
		_offset = sample
		_has_offset = true
	else:
		_offset += (sample - _offset) * SMOOTHING


## The client: whether the server's tick is known yet.
func has_server_tick() -> bool:
	return _has_offset


## The client: the server's tick at [param now], estimated; −1 before the first packet.
func get_server_tick(now: int) -> float:
	return now + _offset if _has_offset else -1.0
