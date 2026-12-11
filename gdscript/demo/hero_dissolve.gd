class_name DemoHeroDissolve
extends Node3D
## A character dissolves into light: its model burns away from the feet up along a glowing edge while sparks rise from
## it ([member sparks]), over [member duration]; then the model is hidden ([signal dissolved]), and [method restore]
## brings it back whole. The demo plays it on the hero who takes a portal.
## [br][br]
## The models of the characters dissolve in their own shader
## ([code]shared/characters/materials/character_lighting.tres[/code] and its transparent twin): [constant AMOUNT] and
## [constant SPAN] are instance parameters of each mesh ([method GeometryInstance3D.set_instance_shader_parameter]), so
## the materials the characters share stay as they are, and a mesh of another material is simply hidden with the model
## at the end.

## The model has dissolved and is hidden now.
signal dissolved

## The instance parameter of the character shader that dissolves a mesh: 0 whole, 1 gone.
const AMOUNT := &"dissolve_amount"
## The instance parameter of the character shader with the world height of the model's lowest point and the model's
## height: the edge climbs over this span.
const SPAN := &"dissolve_span"

## How long the model takes to dissolve.
@export_range(0.2, 5.0, 0.05, "suffix:s") var duration := 1.1
## The sparks that rise from the model while it dissolves; empty for none. They stand at the model's feet.
@export var sparks: GPUParticles3D

# The model that dissolves or has dissolved, its meshes, and how long it has dissolved (-1: it is not dissolving).
var _model: Node3D
var _meshes: Array[GeometryInstance3D] = []
var _time := -1.0


func _ready() -> void:
	set_process(false)
	if sparks != null:
		sparks.emitting = false


## Dissolves [param model], a character's model with its meshes below it. A model that is dissolving or dissolved
## already is brought back first. Without a model in the tree there is nothing to dissolve: [signal dissolved]
## comes in the next frame all the same, so that a caller who waits for it goes on.
func play(model: Node3D) -> void:
	restore()
	if model == null or not model.is_inside_tree():
		dissolved.emit.call_deferred()
		return
	_model = model
	var bottom := INF
	var top := -INF
	for node in model.find_children("*", "GeometryInstance3D", true, false):
		var mesh := node as GeometryInstance3D
		if not mesh.is_inside_tree():
			continue
		_meshes.append(mesh)
		var box := mesh.global_transform * mesh.get_aabb()
		bottom = minf(bottom, box.position.y)
		top = maxf(top, box.end.y)
	if _meshes.is_empty():
		bottom = model.global_position.y
		top = bottom
	var span := Vector2(bottom, maxf(top - bottom, 0.1))
	for mesh in _meshes:
		mesh.set_instance_shader_parameter(SPAN, span)
		mesh.set_instance_shader_parameter(AMOUNT, 0.0)
	global_position = Vector3(model.global_position.x, bottom, model.global_position.z)
	if sparks != null:
		sparks.restart()
		sparks.emitting = true
	_time = 0.0
	set_process(true)


## Whether a model is dissolving now.
func is_playing() -> bool:
	return _time >= 0.0


## Whether the model has dissolved and is hidden, until [method restore].
func is_dissolved() -> bool:
	return _model != null and _time < 0.0


## Brings the model back whole and visible, and stops the sparks; nothing happens without a model.
func restore() -> void:
	set_process(false)
	_time = -1.0
	if sparks != null:
		sparks.emitting = false
	for mesh in _meshes:
		if is_instance_valid(mesh):
			mesh.set_instance_shader_parameter(AMOUNT, 0.0)
	_meshes.clear()
	if is_instance_valid(_model):
		_model.visible = true
	_model = null


func _process(delta: float) -> void:
	# A model freed while it dissolves is gone all the same.
	if not is_instance_valid(_model):
		restore()
		dissolved.emit()
		return
	_time += delta
	var amount := clampf(_time / duration, 0.0, 1.0)
	for mesh in _meshes:
		if is_instance_valid(mesh):
			mesh.set_instance_shader_parameter(AMOUNT, amount)
	if amount < 1.0:
		return
	set_process(false)
	_time = -1.0
	_model.visible = false
	if sparks != null:
		sparks.emitting = false
	dissolved.emit()
