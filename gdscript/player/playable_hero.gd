@tool
class_name PlayableHero
extends Node3D
## The hero the player controls, assembled and ready: the character (the base scene, which an AI can drive just as
## well), the mouse and the keys that drive it, the camera that follows it, the marker of the clicked point and the line
## of the path. Put it into the game scene once, next to the levels and not into one of them: the levels change, the
## hero stays and moves between them ([method place_at]).
##
## The root stays where it is, no code moves it: the character moves inside it, and the camera follows the character by
## itself.

@export_group("Parts")
## The character: the base scene, which an AI can drive just as well.
@export var character: GroundCharacter:
	set(value):
		character = value
		update_configuration_warnings()
## What leads the character along its paths: the input and the settings talk to it.
@export var mover: NavigationMover
## The mouse and the keys with the camera button.
@export var input: PointClickMoveInput:
	set(value):
		input = value
		update_configuration_warnings()
## Sprint and jump.
@export var actions: CharacterActionInput
## The camera that follows the character; the mouse and the wheel turn and raise it.
@export var camera_rig: OrbitCameraRig:
	set(value):
		camera_rig = value
		update_configuration_warnings()
## The arm that holds the camera away from walls.
@export var camera_arm: CameraArm
## The camera itself.
@export var camera: Camera3D
## The marker of the clicked point.
@export var click_marker: ClickMarker
## The line of the path (hidden unless the settings show it).
@export var path_view: NavigationPathView
## Pointer tracking hoverable [Interactable] objects under the cursor.
@export var interactable_pointer: InteractablePointer
## Adapter leading the hero to clicked [Interactable] targets from afar.
@export var click_to_interact: ClickToInteract
## Optional debug visualization for interactable click volumes and approach points.
@export var interactable_debug: InteractableDebugView

@export_group("Character parts")
## The steps and the other sounds of the character.
@export var sounds: CharacterSounds
## The looks the character can take.
@export var appearance: CharacterAppearance
## Floating above the ground.
@export var hover: CharacterHover
## The outline of the character behind obstacles.
@export var silhouette: OccludedSilhouette

## The player controls the hero: the mouse and the keys move it, sprint and jump work. Off, for a cutscene, a dialog or
## a level change: the press under way is forgotten ([method PointClickMoveInput.cancel]), and the hero takes no input;
## a run to a clicked point goes on, unless the hero is stopped or put elsewhere. The camera stays the player's.
var controls_enabled := true:
	set = set_controls_enabled

## Optional extra suppression predicate from the game shell (for example level transitions or open non-pausing menus).
var interaction_suppress_check: Callable
## Optional pointer styles supplied by the game shell. The camera can capture the mouse without them.
var cursor_controller: CursorController

# How the input nodes processed before the controls were taken away: given back as they were.
var _input_mode := -1
var _actions_mode := Node.PROCESS_MODE_INHERIT
# In the editor: the setup warnings shown now. They compare the camera with the character's settings, which tell the
# hero nothing when they change, so the hero checks them again every frame.
var _setup_warnings := PackedStringArray()


func _ready() -> void:
	if Engine.is_editor_hint():
		return
	set_process(false)
	assert(character != null and mover != null and input != null and camera_rig != null,
			"PlayableHero needs the character, mover, input and camera_rig properties set.")
	for warning in get_setup_warnings():
		push_warning("%s: %s" % [name, warning])
	input.camera_capture_check = _camera_has_mouse
	input.held_cursor_bounds = _held_cursor_bounds
	input.held_cursor_changed.connect(_on_held_cursor_changed)
	camera_rig.rotation_capture_handoff = input.take_mouse_capture
	camera_rig.pan_gesture_changed.connect(_on_pan_gesture_changed)
	# The marker lies on the slope of the clicked ground and goes when the run to it ends. Connected here, not in the
	# scene: the editor does not keep a connection from a node inside the character's scene when it saves the hero.
	if click_marker != null:
		input.destination_picked.connect(_on_destination_picked)
		mover.arrived.connect(click_marker.fade_out)
		mover.destination_cancelled.connect(click_marker.fade_out)
	if click_to_interact != null:
		click_to_interact.suppress_check = _is_interaction_suppressed
		click_to_interact.approach_started.connect(_on_approach_started)
	elif interactable_pointer != null:
		interactable_pointer.suppress_check = _is_interaction_suppressed


func _on_destination_picked(point: Vector3) -> void:
	var surface := character.get_ground_surface(point, 0.5, 1.0)
	var normal := surface.normal if surface != null else Vector3.UP
	click_marker.show_at(point, normal)


func _on_approach_started(_target: Interactable) -> void:
	if click_marker != null:
		click_marker.fade_out()
	if camera_rig != null:
		camera_rig.end_follow_wait()


func _camera_has_mouse() -> bool:
	return camera_rig.is_rotating() or camera_rig.is_panning()


func _held_cursor_bounds() -> Rect2:
	if not is_instance_valid(cursor_controller):
		return Rect2()
	return cursor_controller.get_cursor_bounds(Input.CURSOR_ARROW)


func _on_held_cursor_changed(point: Vector2, visible: bool) -> void:
	if not is_instance_valid(cursor_controller) or camera_rig.is_panning():
		return
	if visible:
		cursor_controller.pin_cursor(Input.CURSOR_ARROW, point)
	else:
		cursor_controller.unpin_cursor()


func _on_pan_gesture_changed() -> void:
	_sync_move_input()
	if interactable_pointer != null and (camera_rig.is_panning() or camera_rig.is_pan_ready()):
		interactable_pointer.clear_hover()
	if camera_rig.is_panning():
		if cursor_controller != null:
			cursor_controller.pin_cursor(Input.CURSOR_CAN_DROP, camera_rig.get_pan_anchor())
		return
	if cursor_controller != null:
		cursor_controller.unpin_cursor()
	if camera_rig.is_pan_ready():
		Input.set_default_cursor_shape(Input.CURSOR_MOVE)
	elif interactable_pointer == null:
		Input.set_default_cursor_shape(Input.CURSOR_ARROW)
	elif interactable_pointer.get_hovered() == null:
		Input.set_default_cursor_shape(interactable_pointer.default_cursor_shape)
		interactable_pointer.mark_dirty()


func _is_interaction_suppressed() -> bool:
	if not controls_enabled or input.is_holding() or input.is_cursor_hidden():
		return true
	if camera_rig != null and (_camera_has_mouse() or camera_rig.is_pan_ready()):
		return true
	if interaction_suppress_check.is_valid() and bool(interaction_suppress_check.call()):
		return true
	return false


## Problems in how the parts of the hero work together, one line each; empty if there are none. The same lines are
## printed as warnings when the hero enters the tree.
func get_setup_warnings() -> PackedStringArray:
	if mover == null or mover.settings == null or camera_rig == null:
		return PackedStringArray()
	var warning := camera_rig.get_turn_speed_warning(mover.settings.turn_speed)
	return PackedStringArray() if warning.is_empty() else PackedStringArray([warning])


func _process(_delta: float) -> void:
	if not Engine.is_editor_hint():
		return
	var warnings := get_setup_warnings()
	if warnings != _setup_warnings:
		_setup_warnings = warnings
		update_configuration_warnings()


# Blocking the mouse event alone still lets the movement controller poll RMB and the movement keys.
# A menu can take over during a drag. Restore the original mode only when both have released the input.
func _sync_move_input() -> void:
	if controls_enabled and not camera_rig.is_panning():
		if _input_mode != -1:
			input.process_mode = _input_mode as Node.ProcessMode
			_input_mode = -1
	elif _input_mode == -1:
		_input_mode = input.process_mode
		input.process_mode = Node.PROCESS_MODE_DISABLED
		input.cancel()


func set_controls_enabled(enabled: bool) -> void:
	if enabled == controls_enabled:
		return
	controls_enabled = enabled
	camera_rig.pan_input_paused = not enabled
	_sync_move_input()
	if enabled:
		if actions != null:
			actions.process_mode = _actions_mode
		if interactable_pointer != null:
			interactable_pointer.mark_dirty()
		return
	if click_to_interact != null:
		click_to_interact.cancel()
	if interactable_pointer != null:
		interactable_pointer.clear_hover()
	# The actions stop updating it: a sprint key held now must not keep the hero sprinting.
	character.sprint_requested = false
	if actions != null:
		_actions_mode = actions.process_mode
		actions.process_mode = Node.PROCESS_MODE_DISABLED


## Put the hero at [param place] at once and turn it to [param facing], if given ([method GroundCharacter.teleport]),
## with the camera looking the same way if [param turn_camera]. The press under way is forgotten, and the camera snaps
## into place and follows the hero from scratch.
func teleport(place: Vector3, facing := Vector3.ZERO, turn_camera := true) -> void:
	input.cancel()
	if click_to_interact != null:
		click_to_interact.cancel()
	character.teleport(place, facing)
	if turn_camera:
		camera_rig.look_along(facing)
	camera_rig.end_follow_wait()
	camera_rig.snap()


## Put the hero at [param marker] (a [SpawnPoint], for example), facing along its −Z, the camera behind it if
## [param turn_camera].
func place_at(marker: Node3D, turn_camera := true) -> void:
	teleport(marker.global_position, -marker.global_basis.z, turn_camera)


func _get_configuration_warnings() -> PackedStringArray:
	var warnings := PackedStringArray()
	if character == null:
		warnings.append("Assign Character in the Inspector.")
	if input == null:
		warnings.append("Assign Input in the Inspector.")
	if camera_rig == null:
		warnings.append("Assign Camera Rig in the Inspector.")
	warnings.append_array(get_setup_warnings())
	return warnings
