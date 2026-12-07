class_name DemoTravelEffect
extends Node3D
## A column of light where a player of the network demo appears or vanishes: the column narrows and fades while the ring
## at its foot widens and fades, over [member duration], and then the effect frees itself. Made of primitives, with no
## texture.

## How long the effect lasts.
@export_range(0.1, 3.0, 0.05, "suffix:s") var duration := 0.7
## The column of light.
@export var column: MeshInstance3D
## The ring at the foot of the column.
@export var ring: MeshInstance3D
## How much wider the ring grows by the end.
@export_range(1.0, 5.0, 0.1) var ring_growth := 2.5

# The copy whose arrival the effect waits for, to play where the copy first shows; and how long the effect has played,
# -1 before.
var _target: Node3D
var _time := -1.0


## Plays at [param at] now: where a player vanishes.
func play_at(at: Vector3) -> void:
	global_position = at
	visible = true
	_time = 0.0
	_apply(0.0)


## Plays where [param target] first shows: a copy is shown once it is in the tree and visible, and plays there then.
func play_when_shown(target: Node3D) -> void:
	_target = target
	visible = false


## Whether the effect is playing (it frees itself at the end).
func is_playing() -> bool:
	return _time >= 0.0


func _process(delta: float) -> void:
	if _time < 0.0:
		if _target == null:
			return
		if not is_instance_valid(_target):
			queue_free()
			return
		if not _target.is_inside_tree() or not _target.is_visible_in_tree():
			return
		global_position = _target.global_position
		visible = true
		_time = 0.0
	_time += delta
	var progress := _time / duration
	if progress >= 1.0:
		queue_free()
		return
	_apply(progress)


## The look at [param progress], from 0 (the start) to 1 (the end).
func _apply(progress: float) -> void:
	if column != null:
		column.scale = Vector3(1.0 - 0.8 * progress, 1.0, 1.0 - 0.8 * progress)
		column.transparency = progress
	if ring != null:
		ring.scale = Vector3.ONE * lerpf(1.0, ring_growth, progress)
		ring.transparency = progress
