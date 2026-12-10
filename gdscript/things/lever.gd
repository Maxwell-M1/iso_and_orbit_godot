@tool
class_name DemoLever
extends StaticProp
## A lever that turns over when used and lights its assigned brazier. The handle swings visually; [member on] changes
## at once. Setting [member on] only shows the lever that way: a copy of a network game shows the server's lever so, and
## its brazier shows its own state.

## The lever was pulled and is now [param on].
signal pulled(on: bool)

## Whether the lever is on; the handle shows this value without emitting [signal pulled].
@export var on := false:
	set(value):
		if on == value:
			return
		on = value
		if is_node_ready() and not Engine.is_editor_hint():
			_swing()
			if switch_sound != null:
				switch_sound.stream = engage_sound if on else release_sound
				if switch_sound.stream != null:
					switch_sound.play()
## The handle's pivot, which swings around its local Z axis.
@export var handle: Node3D:
	set(value):
		handle = value
		update_configuration_warnings()
## The interactable whose activation pulls this lever.
@export var interactable: Interactable:
	set(value):
		interactable = value
		update_configuration_warnings()
## The optional brazier lit or put out by [signal pulled], assigned by the level.
@export var brazier: DemoBrazier

@export_group("Switch sound")
## The sound source at the pivot. Both directions use this player so only the latest click sounds.
@export var switch_sound: AudioStreamPlayer3D
@export var engage_sound: AudioStream
@export var release_sound: AudioStream

var _swing_tween: Tween


func _ready() -> void:
	super._ready()
	if Engine.is_editor_hint():
		return
	if handle != null:
		handle.rotation.z = _angle()
	if interactable != null:
		interactable.interacted.connect(_on_interacted)
	pulled.connect(_on_pulled)


## Pull the lever and report its new state.
func pull() -> void:
	on = not on
	pulled.emit(on)


func _on_interacted(_actor: Node3D) -> void:
	pull()


func _on_pulled(value: bool) -> void:
	if brazier != null:
		brazier.lit = value


func _angle() -> float:
	return deg_to_rad(35.0 if on else -35.0)


func _swing() -> void:
	if handle == null:
		return
	if _swing_tween != null:
		_swing_tween.kill()
	_swing_tween = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_swing_tween.tween_property(handle, "rotation:z", _angle(), 0.3)


func _get_configuration_warnings() -> PackedStringArray:
	var warnings := super._get_configuration_warnings()
	if handle == null:
		warnings.append("Assign Handle in the Inspector.")
	if interactable == null:
		warnings.append("Assign Interactable in the Inspector.")
	return warnings
