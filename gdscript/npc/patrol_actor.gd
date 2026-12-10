@tool
class_name PatrolActor
extends Node3D
## A demo character that walks a route of the level: a [GroundCharacter] with a [PatrolController], its model and a
## name over its head. Nothing in it belongs to a level: put an instance into a level and assign [member route], a
## [Path3D] drawn there. Another model ([member model_scene]), name, walking settings or patrol times make another
## character; the knight and the ranger of the island are such variants.
##
## The actor needs no player, camera, settings or interface. What it says is a signal ([signal speech_requested]) that
## the game shows if it wants to. To take the actor into another project, copy this script and patrol_actor.tscn with
## the click_to_move and ground_character folders of the addon, then give it a model scene and a route; the variants
## also need their models.

## The actor says [param line] as [param speaker]: the game shows it, as subtitles for example.
signal speech_requested(speaker: String, line: String)

## The group of the actors in the game: the game finds them in a loaded level by it.
const GROUP := &"patrol_actors"
# Maximum horizontal turn of the model toward a blocking character, rad, and how fast it turns, rad/s.
const _MAX_LOOK_ANGLE := deg_to_rad(45.0)
const _LOOK_TURN_SPEED := deg_to_rad(240.0)

@export_group("Scene Links")
## The character that walks.
@export var character: GroundCharacter:
	set(value):
		character = value
		update_configuration_warnings()
## Its patrol controller: in the game the actor gives it [member route].
@export var controller: PatrolController:
	set(value):
		controller = value
		update_configuration_warnings()
## The label over the head: it shows [member speaker_name]. Its own text is not kept: the scene saves it empty.
@export var title: Label3D:
	set(value):
		title = value
		update_configuration_warnings()
		if is_node_ready():
			_show_name()
## Optional interactable attached to the character so players can talk by clicking or pressing interact.
@export var interactable: Interactable
@export_group("Patrol Route")
## A [Path3D] of the level to walk: drag it here, and edit its points and handles in the 3D viewport. Without a route
## the character stands. A changed curve is read at the next [method PatrolController.restart]. To tune the walk of one
## character, turn on Editable Children and edit Character/PatrolController.
@export var route: Path3D:
	set(value):
		route = value
		_watch_route()
		update_configuration_warnings()
		if is_node_ready() and not Engine.is_editor_hint() and controller != null:
			controller.route = route
			if controller.enabled:
				controller.restart()
@export_group("Appearance")
## The model: a scene whose [Node3D] root faces −Z. It goes under the character's visual node.
@export var model_scene: PackedScene:
	set(value):
		model_scene = value
		if is_node_ready():
			_update_model()
@export_group("Dialogue")
## The name over the head and in [signal speech_requested]. It is translated where it is shown.
@export var speaker_name := "":
	set(value):
		speaker_name = value
		if is_node_ready():
			_show_name()
## What the actor says when another character has stood in its way for [member PatrolController.blocked_delay]
## seconds. Empty: nothing.
@export_multiline var blocked_line := ""
## What the actor says when a player interacts with it directly. Empty: nothing.
@export_multiline var greeting_line := ""

## Horizontal turn offset of the model toward a blocking character, rad (0 when walking normally).
var look_offset := 0.0

var _model: Node3D
# In the editor: the route whose curve the warning reads, and the label that shows the name, emptied for saving.
var _watched_route: Path3D
var _name_label: Label3D


func _ready() -> void:
	# In the editor too: the model and the name show the character as the game will. Neither is saved.
	_update_model()
	_show_name()
	if Engine.is_editor_hint():
		return
	# A network copy has no controller: the server runs its patrol and its lines, so the copy neither patrols nor
	# greets by itself.
	if controller != null:
		controller.route = route
		add_to_group(GROUP)
		controller.state_changed.connect(_on_patrol_state_changed)
		controller.blocked_long_enough.connect(_on_blocked_long_enough)
		if interactable != null:
			interactable.interacted.connect(_on_interacted)


func _physics_process(_delta: float) -> void:
	if Engine.is_editor_hint() or controller == null:
		return
	if controller.get_state() == PatrolController.State.BLOCKED:
		_update_blocker_look()


func _process(delta: float) -> void:
	if Engine.is_editor_hint() or not is_instance_valid(_model):
		return
	if absf(_model.rotation.y - look_offset) > 0.0005:
		_model.rotation.y = rotate_toward(_model.rotation.y, look_offset, _LOOK_TURN_SPEED * delta)


func _notification(what: int) -> void:
	if not Engine.is_editor_hint():
		return
	# The name in the label is derived from speaker_name, so the scene keeps the label empty. Emptied rather than
	# set back to a text read earlier: a label read while its scene was being reloaded already held the name.
	if what == NOTIFICATION_EDITOR_PRE_SAVE and is_instance_valid(_name_label):
		_name_label.text = ""
	elif what == NOTIFICATION_EDITOR_POST_SAVE:
		_show_name()


func _show_name() -> void:
	if Engine.is_editor_hint() and title != _name_label:
		# Another label: the previous one is emptied, as its scene keeps it.
		if is_instance_valid(_name_label):
			_name_label.text = ""
		_name_label = title
	if title != null:
		title.text = speaker_name


# The model is made from model_scene under the character's visual node and belongs to no scene: it is never saved. In
# the editor it is an internal child, which a copy of the actor does not copy.
func _update_model() -> void:
	if is_instance_valid(_model):
		if _model.get_parent() != null:
			_model.get_parent().remove_child(_model)
		_model.queue_free()
	_model = null
	var slot: Node3D = character.visual if character != null else null
	if model_scene == null or slot == null:
		return
	var instance := model_scene.instantiate()
	if not instance is Node3D:
		instance.free()
		push_warning("PatrolActor.model_scene needs a Node3D root.")
		return
	_model = instance as Node3D
	_model.name = "Model"
	if not Engine.is_editor_hint():
		_model.rotation.y = look_offset
	slot.add_child(_model, false, Node.INTERNAL_MODE_BACK if Engine.is_editor_hint() else Node.INTERNAL_MODE_DISABLED)


# The warning reads the route's curve, which tells the actor nothing by itself: in the editor the actor listens to it.
func _watch_route() -> void:
	if not Engine.is_editor_hint() or route == _watched_route:
		return
	if is_instance_valid(_watched_route) and _watched_route.curve_changed.is_connected(update_configuration_warnings):
		_watched_route.curve_changed.disconnect(update_configuration_warnings)
	_watched_route = route
	if route != null:
		route.curve_changed.connect(update_configuration_warnings)


func _get_configuration_warnings() -> PackedStringArray:
	var warnings := PackedStringArray()
	if character == null:
		warnings.append("Assign Character in the Inspector.")
	if controller == null:
		warnings.append("Assign Controller in the Inspector.")
	if title == null:
		warnings.append("Assign Title in the Inspector.")
	if not is_instance_valid(route):
		warnings.append("Assign a separate level Path3D to Route to enable this patrol.")
	elif is_ancestor_of(route):
		warnings.append("Keep the route outside this actor: assign a Path3D belonging to the level.")
	elif route.curve == null or route.curve.point_count == 0:
		warnings.append("The assigned Path3D needs curve points. Draw its route in the 3D viewport.")
	return warnings


func _on_patrol_state_changed(state: PatrolController.State, _previous: PatrolController.State) -> void:
	if state == PatrolController.State.BLOCKED:
		_update_blocker_look()
	else:
		look_offset = 0.0


func _update_blocker_look() -> void:
	var blocker := controller.get_blocker()
	if blocker == null or character == null or character.visual == null:
		look_offset = 0.0
		return
	var toward := blocker.global_position - character.global_position
	toward.y = 0.0
	if toward.length_squared() < 0.0001:
		return
	var forward := -character.visual.global_basis.z
	forward.y = 0.0
	if forward.length_squared() < 0.0001:
		return
	var world_angle := atan2(-toward.x, -toward.z)
	var visual_angle := atan2(-forward.x, -forward.z)
	look_offset = clampf(angle_difference(visual_angle, world_angle), -_MAX_LOOK_ANGLE, _MAX_LOOK_ANGLE)


func _on_blocked_long_enough(_blocker: CharacterBody3D) -> void:
	if not blocked_line.is_empty():
		speech_requested.emit(speaker_name, blocked_line)


## Speak [member greeting_line] when interacted with.
func greet() -> void:
	if not greeting_line.is_empty():
		speech_requested.emit(speaker_name, greeting_line)


func _on_interacted(_actor: Node3D) -> void:
	greet()
