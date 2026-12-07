class_name StaminaState
extends RefCounted
## Everything a [Stamina] changes from tick to tick: how much is left, the exhaustion and the time since it was last
## spent ([method Stamina.capture_state], [method Stamina.restore_state]).

var value := 0.0
var exhausted := false
var since_spent := INF


func copy_from(other: StaminaState) -> void:
	value = other.value
	exhausted = other.exhausted
	since_spent = other.since_spent


func write(buffer: StreamPeerBuffer) -> void:
	buffer.put_float(value)
	buffer.put_u8(1 if exhausted else 0)
	buffer.put_float(since_spent)


## Reads a state of [method write]; [code]false[/code], with the state unchanged, if [param buffer] ends too early or
## the amount is not a finite number.
func read(buffer: StreamPeerBuffer) -> bool:
	if buffer.get_available_bytes() < 9:
		return false
	var new_value := buffer.get_float()
	var new_exhausted := buffer.get_u8() != 0
	var new_since := buffer.get_float()
	if not is_finite(new_value) or is_nan(new_since):
		return false
	value = new_value
	exhausted = new_exhausted
	since_spent = new_since
	return true


## What this state differs in from [param other] enough to matter: &"stamina" if one is exhausted and the other not,
## or the amounts are more than half a unit apart; empty if nothing.
func differs_from(other: StaminaState) -> StringName:
	if exhausted != other.exhausted or absf(value - other.value) > 0.5:
		return &"stamina"
	return &""


## The state as a dictionary, for checks and diagnostics.
func to_dictionary() -> Dictionary:
	return {value = value, exhausted = exhausted, since_spent = since_spent}
