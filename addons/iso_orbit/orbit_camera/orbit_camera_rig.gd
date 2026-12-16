@tool
class_name OrbitCameraRig
extends Node3D
## An isometric RPG camera: it hangs above and to the side of the target and follows it.
##
## - Holding the right button and moving the mouse rotates the camera around the target, and with
##   [member mouse_pitch] also changes its pitch. The cursor is hidden meanwhile and then returns to where it was.
## - With [member pan_enabled], move the mouse to look around within [member pan_radius]. The focus returns on
##   horizontal movement, on release, or when the game calls [method recenter].
## - The wheel lowers the camera closer to the target or raises it higher and farther: the distance and the pitch
##   change together, and below the middle the camera flattens out faster so that what lies ahead is visible
##   ([member flatten_start_zoom]). A [member framing] profile sets both as curves over the height instead.
## - The follow: while the target runs, the camera on its own turns behind it ([member follow_movement]), brings its
##   pitch to [member follow_pitch_angle] ([member follow_pitch]) and its height (the zoom) to
##   [member follow_zoom_level] ([member follow_zoom]), each in its own time. Every one of these moves starts and ends
##   smoothly, and the turn is never faster than [member follow_max_turn_speed]. A run that comes at the camera within
##   [member follow_toward_camera_angle] of straight does not turn it, and neither does the run's direction in a sharp
##   turn or a turnaround ([member sharp_turn_speed]): the camera follows where the run goes after it. While the camera
##   is rotated with the mouse, it does not follow, and afterwards it waits until the target stops or a new run starts
##   ([member follow_wait_after_rotate]).
##
## The node is placed in the scene next to the target, not inside it. Its child is a [CameraArm] with a [Camera3D] at
## the end: the node sets the arm length from the zoom, and the arm shortens near obstacles. Without an arm, the child
## must be the [Camera3D] itself, and it is placed directly at that distance. The position updates every frame from
## the interpolated position of the target, so physics interpolation on the camera itself is off: otherwise it would
## smooth what is already smoothed and lag by a tick. The height can follow the target smoothly
## ([member height_follow_time]): on stairs the camera glides instead of jerking up with every stair.

## The camera started ([param rotating] = [code]true[/code]) or stopped rotating with the mouse (cursor capture
## began or ended, including through [method end_rotation], pause or focus loss).
signal rotating_changed(rotating: bool)

## The pan gesture or the availability of [method recenter] changed. See [method is_pan_ready],
## [method is_panning], [method get_pan_anchor] and [method can_recenter].
signal pan_changed

## Only the input gesture changed (ready, dragging or released). A return without input leaves the pointer alone.
signal pan_gesture_changed

## When the camera returns to the target after a drag.
enum PanReturn { ON_MOVEMENT, ON_RELEASE }
enum _Gesture { IDLE, READY, DRAGGING }

const _Pan := preload("res://addons/iso_orbit/orbit_camera/ground_pan.gd")

# The direction of the target's run is smoothed over about this time, s: on stairs the body is put onto every stair at
# once, and the direction would shake the camera.
const _HEADING_SMOOTHING := 0.1
# How fast the direction of the run turns is told two ways, and the larger counts (sharp_turn_speed): its rate in the
# latest ticks, smoothed over about _TURN_RATE_SMOOTHING s, catches a fast turn almost at once (in its first tick at
# 60 ticks a second); its average over the latest _SHARP_TURN_WINDOW s of running catches a turn just faster than
# sharp_turn_speed. The jerks of the direction on stairs or at a door frame stay below both. For the average the
# direction is sampled _TURN_SAMPLES times a window, however short the ticks are (in slow motion too).
const _TURN_RATE_SMOOTHING := 0.02
const _SHARP_TURN_WINDOW := 0.05
const _TURN_SAMPLES := 4
# A run slower than this, m/s, has no direction to tell a turn by.
const _MIN_DIRECTION_SPEED := 0.1
# In about this time, s, the follow turn lets go of the direction from before a sharp turn, and after the turn it takes
# up the new direction: the camera neither stops dead nor starts with the whole angle of the turn at once.
const _SHARP_TURN_FADE := 0.15
# (1 + x)·exp(−x) = 0.05 at x ≈ 4.74: a critically damped spring at rest settles 95% of the way in 4.74 / ω seconds.
const _SETTLE := 4.74
# A spring of the follow is computed in steps of this ω·h or shorter: short enough that it moves alike at any frame
# rate (within about 1%). A very fast spring at a low frame rate takes no more than _SPRING_MAX_STEPS steps a frame,
# and they are longer then.
const _SPRING_STEP := 0.02
const _SPRING_MAX_STEPS := 64
# A press of the rotate button shorter than this, s, during which the mouse moved less than _TAP_MOTION, px, is a tap:
# the camera was not rotated, and the follow does not wait after it (follow_wait_after_rotate).
const _TAP_TIME := 0.2
const _TAP_MOTION := 2.0


## One move of the follow (the turn, the pitch or the height) on a critically damped spring: it starts from rest,
## speeds up, slows down and stops at its goal without going past it.
class _FollowSpring:
	## How fast the followed value moves now, per second.
	var speed := 0.0

	## One frame. The goal is [param error] away; at full pull the spring settles 95% of the way there in
	## [param time] seconds from rest. It pulls with the share [param pull] of its stiffness. [param running] (0 to 1)
	## blends the time constant of its damping from that of [param brake] (how fast a move brakes when the target stops
	## or the follow is paused, 1/s; INF stops it at once) to that of the running spring. The speed stays within
	## [param max_speed] (0: no limit). Returns how far the value moves. The spring is computed in short steps
	## ([constant _SPRING_STEP]), so it moves alike at any frame rate.
	func step(error: float, time: float, pull: float, running: float, brake: float, max_speed: float,
			delta: float) -> float:
		if delta <= 0.0:
			# A frame of zero length (Engine.time_scale 0) moves nothing, and the speed stays: an instant spring or
			# brake (INF) would give INF · 0 below.
			return 0.0
		var omega := _SETTLE / time if time > 0.0 else INF
		if omega * delta > 6.0:
			# Instant, or so fast that it is the same: straight to the goal, or as far as max_speed lets.
			speed = 0.0
			if pull <= 0.0:
				return 0.0
			return clampf(error, -max_speed * delta, max_speed * delta) if max_speed > 0.0 else error
		var steps := clampi(ceili(omega * delta / _SPRING_STEP), 1, _SPRING_MAX_STEPS)
		var h := delta / steps
		# The time constants of the damping blend, not its factors for a step: the damping does not depend on the
		# length of the step then, and an infinite brake (a time constant of 0) blends too: it stops the spring at once
		# only when the follow lets go entirely.
		var time_constant := lerpf(1.0 / brake, 0.5 / omega, running)
		var damping := exp(-h / time_constant) if time_constant > 0.0 else 0.0
		var moved := 0.0
		for i in steps:
			speed = speed * damping + pull * omega * omega * error * h
			if max_speed > 0.0:
				speed = clampf(speed, -max_speed, max_speed)
			moved += speed * h
			error -= speed * h
		return moved

## The node to follow. A new target starts the follow afresh: the jump to it is not a run.
@export var target: Node3D:
	set(value):
		target = value
		_forget_target_motion()

## The arm with the camera at its end: the node sets its length, and the arm places the camera. If not set, the child
## [CameraArm] is used.
@export var arm: CameraArm:
	set(value):
		arm = value
		update_configuration_warnings()

## The camera that the node places itself when there is no arm. If not set, the first child [Camera3D] is used.
@export var camera: Camera3D:
	set(value):
		camera = value
		update_configuration_warnings()

@export_group("Input")
## The input action that, while held, lets the mouse rotate the camera.
@export var rotate_action := &"camera_rotate":
	set(value):
		rotate_action = value
		update_configuration_warnings()
## The "lower the camera closer" action (wheel up).
@export var zoom_in_action := &"camera_zoom_in":
	set(value):
		zoom_in_action = value
		update_configuration_warnings()
## The "raise the camera farther" action (wheel down).
@export var zoom_out_action := &"camera_zoom_out":
	set(value):
		zoom_out_action = value
		update_configuration_warnings()
## How many degrees of rotation one pixel of mouse movement gives.
@export_range(0.01, 2.0, 0.01, "suffix:°/px") var mouse_sensitivity := 0.25
## Change the camera pitch with vertical mouse movement. Without this, the mouse only rotates the camera around the
## target, and the pitch is set by the wheel (zoom). Turning this off returns the camera to the pitch set by the wheel,
## unless [member follow_pitch] holds the pitch.
@export var mouse_pitch := false:
	set(value):
		mouse_pitch = value
		if not value and not follow_pitch:
			_target_pitch_offset = 0.0
## Invert the vertical mouse axis (with [member mouse_pitch]).
@export var invert_pitch := false
## How much the zoom changes per wheel notch (the full range is 1).
@export_range(0.01, 0.5, 0.01) var zoom_step := 0.1

@export_group("Pan", "pan_")
## Allow a temporary horizontal offset from the target. Turning this off also clears the offset.
@export var pan_enabled := false:
	set(value):
		pan_enabled = value
		if not value and not Engine.is_editor_hint():
			_reset_pan()
		notify_property_list_changed()
		update_configuration_warnings()
## Hold this action to drag directly. Empty disables this gesture.
@export_custom(PROPERTY_HINT_INPUT_NAME, "") var pan_action := &"camera_pan":
	set(value):
		pan_action = value
		update_configuration_warnings()
## Hold this action to pan, with [member pan_drag_action] if [member pan_require_button] is on.
## Leave it empty to disable this gesture.
@export_custom(PROPERTY_HINT_INPUT_NAME, "") var pan_modifier_action := &"camera_pan_modifier":
	set(value):
		pan_modifier_action = value
		notify_property_list_changed()
		update_configuration_warnings()
## Require a drag button while holding [member pan_modifier_action]. This does not affect [member pan_action].
@export var pan_require_button := true:
	set(value):
		var changed := pan_require_button != value
		pan_require_button = value
		if changed and not Engine.is_editor_hint() and is_inside_tree() and _drag_action != pan_action:
			_end_pan()
		notify_property_list_changed()
		update_configuration_warnings()
## Drag button used together with [member pan_modifier_action].
@export_custom(PROPERTY_HINT_INPUT_NAME, "") var pan_drag_action := &"camera_pan_drag":
	set(value):
		pan_drag_action = value
		update_configuration_warnings()
## Maximum distance of the focus from the target on the horizontal plane, in every direction.
@export_range(0.1, 100.0, 0.1, "or_greater", "suffix:m") var pan_radius := 16.0
## Travel relative to the mouse. At 100%, 100 screen pixels move the focus 2.5 m at any zoom or pitch.
@export_range(10.0, 300.0, 5.0, "suffix:%") var pan_speed := 100.0
## Move the camera opposite to the mouse. By default the camera follows the mouse.
@export var pan_inverted := false
## Return when the target moves horizontally, or as soon as the drag ends.
@export var pan_return := PanReturn.ON_MOVEMENT:
	set(value):
		pan_return = value
		if value == PanReturn.ON_RELEASE and not Engine.is_editor_hint() and not is_panning():
			recenter()
## Duration of a smooth return. Zero centres the camera immediately.
@export_range(0.0, 3.0, 0.01, "or_greater", "suffix:s") var pan_return_time := 0.45
## Keep the focus inside [member pan_bounds] as well as inside [member pan_radius].
@export var pan_limit_to_bounds := true:
	set(value):
		pan_limit_to_bounds = value
		notify_property_list_changed()
		update_configuration_warnings()
## Optional footprint of the level, an upright box or cylinder. Set it again when changing levels.
## This limits only the offset. The camera can always return to its target.
@export var pan_bounds: CollisionShape3D:
	set(value):
		pan_bounds = value
		update_configuration_warnings()

@export_group("Framing")
## Where the camera looks: at this height above the target's origin (on a character, roughly the chest).
@export_range(0.0, 5.0, 0.05, "suffix:m") var focus_height := 1.2
## The pitch and the distance as curves over the zoom ([OrbitCameraFraming]). Each curve of the profile replaces the
## settings below for its part: the pitch curve replaces [member near_pitch], [member far_pitch],
## [member flatten_start_zoom] and [member flatten_end_zoom], the distance curve replaces [member near_distance] and
## [member far_distance]. Empty: the settings below frame the camera, also when a game removes the profile while
## playing.
@export var framing: OrbitCameraFraming:
	set(value):
		framing = value
		if is_node_ready() and not Engine.is_editor_hint():
			# The pitch of the wheel changes with the profile: the pitch offset must not take the camera beyond the
			# limits at the new one.
			_set_target_pitch_offset(_target_pitch_offset)
## The distance to the target when the camera is lowered all the way.
@export_range(1.0, 50.0, 0.1, "suffix:m") var near_distance := 5.0:
	set(value):
		near_distance = value
		update_configuration_warnings()
## The distance to the target when the camera is raised all the way.
@export_range(1.0, 100.0, 0.1, "suffix:m") var far_distance := 20.0:
	set(value):
		far_distance = value
		update_configuration_warnings()
## The pitch of the lowered camera: all the way down and already from [member flatten_end_zoom] (negative looks down).
@export_range(-89.0, 0.0, 0.1, "radians_as_degrees") var near_pitch := deg_to_rad(-22.0)
## The pitch of the camera when it is raised all the way.
@export_range(-89.0, 0.0, 0.1, "radians_as_degrees") var far_pitch := deg_to_rad(-55.0)
## Below this zoom, the descending camera flattens out faster: from the pitch here to [member near_pitch] at
## [member flatten_end_zoom], quickly at first and smoothly toward the end. This way, what lies ahead is visible
## already at medium height. Above it, the pitch changes evenly with the zoom, from [member near_pitch] to
## [member far_pitch].
@export_range(0.0, 1.0, 0.01) var flatten_start_zoom := 0.5
## Below this zoom, the camera looks at a shallow angle ([member near_pitch]) and only moves closer.
@export_range(0.0, 1.0, 0.01) var flatten_end_zoom := 0.2
## The pitch limits, including the mouse offset.
@export_range(-89.0, 0.0, 0.1, "radians_as_degrees") var min_pitch := deg_to_rad(-80.0):
	set(value):
		min_pitch = value
		update_configuration_warnings()
@export_range(-89.0, 0.0, 0.1, "radians_as_degrees") var max_pitch := deg_to_rad(-8.0):
	set(value):
		max_pitch = value
		update_configuration_warnings()
## The zoom at start: 0 means the camera is lowered, 1 means it is raised.
@export_range(0.0, 1.0, 0.01) var start_zoom := 0.55
## The rotation of the camera around the target at start.
@export_range(-180.0, 180.0, 0.1, "radians_as_degrees") var start_yaw := deg_to_rad(45.0)

@export_group("Follow")
## Turn on its own toward the target's running direction, gradually moving behind it. Does not turn while the camera
## is rotated with the mouse, after that until the target stops or runs anew ([member follow_wait_after_rotate]), while
## the follow is paused ([method set_follow_paused]) and while the target turns sharply ([member sharp_turn_speed]).
@export var follow_movement := false
## In how many seconds the camera almost finishes a turn behind the run (95% of the angle): the turn starts and ends
## smoothly, without overshooting. 0 is instant.
@export_range(0.0, 20.0, 0.05, "or_greater", "suffix:s") var follow_time := 1.5
## The fastest the camera turns on its own: a long turn goes at this speed in the middle, and an instant one
## ([member follow_time] 0) turns at this speed all the way. 0 is no limit.
@export_range(0.0, 1440.0, 1.0, "radians_as_degrees") var follow_max_turn_speed := 0.0
## A run that comes at the camera straight or within this angle of straight does not turn it: the camera does not whip
## around when the target runs toward it, also when it turns around on the run ([member sharp_turn_speed]). Within
## twice the angle the turn gains strength smoothly; a run farther from straight at the camera turns it fully. 0 turns
## it behind any run.
@export_range(0.0, 60.0, 0.5, "radians_as_degrees") var follow_toward_camera_angle := deg_to_rad(30.0)
## A target that moves faster than this between two physics ticks is taken to have been teleported: the jump is not a
## run, and the follow does not turn toward it.
@export_range(1.0, 1000.0, 1.0, "or_greater", "suffix:m/s") var teleport_speed := 50.0
## A run whose direction turns faster than this makes a sharp turn or a turnaround: its direction is unreliable until
## the turn ends. Meanwhile the follow lets go smoothly of the direction from before the turn, and afterwards it takes
## up the new direction smoothly. This way a turnaround toward the camera does not turn the camera
## ([member follow_toward_camera_angle]) at any frame rate, and a corner does not swing it toward the passing
## directions; slower turns are curves, and the camera follows them as they go. Keep it at half the target's turn
## speed or lower: then a turnaround leaves the camera where it is. Between half and the full turn speed a turnaround
## can still move the camera by up to about 2°. At the target's turn speed or above, its turns are no longer reliably
## sharp, and a turnaround toward the camera turns the camera; [method get_turn_speed_warning] tells that for a given
## turn speed. 0: every turn is followed, also through a turnaround.
@export_range(0.0, 3600.0, 1.0, "radians_as_degrees") var sharp_turn_speed := deg_to_rad(360.0)
## While the target runs, gradually bring the camera pitch to [member follow_pitch_angle], in
## [member follow_pitch_time], in the same cases as the follow turn, also in a sharp turn of the target (the pitch does
## not depend on the direction). Works without [member follow_movement] too. The wheel (and the mouse with
## [member mouse_pitch]) changes the pitch as usual, and while running it is adjusted again.
## Turning this off returns the camera to the pitch of the wheel, unless [member mouse_pitch] is on.
@export var follow_pitch := false:
	set(value):
		follow_pitch = value
		if not value and not mouse_pitch:
			# Only the follow set the pitch offset: without it, the pitch is the wheel's again.
			_target_pitch_offset = 0.0
## The pitch to adjust toward (down is negative, -90° is straight from above). The camera does not pitch beyond
## [member min_pitch] and [member max_pitch].
@export_range(-90.0, 0.0, 0.1, "radians_as_degrees") var follow_pitch_angle := deg_to_rad(-40.0)
## In how many seconds the camera almost reaches [member follow_pitch_angle] (95% of the way), smoothly. 0 is instant.
@export_range(0.0, 20.0, 0.05, "or_greater", "suffix:s") var follow_pitch_time := 1.5
## While the target runs, gradually bring the camera height (the zoom: the distance, and the pitch with it unless
## [member follow_pitch] holds the pitch) to [member follow_zoom_level], in [member follow_zoom_time], in the same
## cases as the follow turn, also in a sharp turn of the target. Works without the turn and the pitch too. The wheel
## changes the height as usual, and while running it is adjusted again.
@export var follow_zoom := false
## The height to adjust toward, as the zoom: 0 is the camera lowered all the way, 1 raised all the way.
@export_range(0.0, 1.0, 0.01) var follow_zoom_level := 0.55
## In how many seconds the camera almost reaches [member follow_zoom_level] (95% of the way), smoothly. 0 is instant.
@export_range(0.0, 20.0, 0.05, "or_greater", "suffix:s") var follow_zoom_time := 1.5
## Below this speed, the camera does not follow the target: standing, starting or turning around on the spot, its
## direction is unreliable (a turn on the run is [member sharp_turn_speed]). From this speed to twice that, the follow
## smoothly gains strength.
@export_range(0.0, 10.0, 0.05, "suffix:m/s") var follow_min_speed := 1.0
## After the camera has been rotated with the mouse, the follow (the turn, the pitch and the height) waits: the camera
## stays where the mouse left it until the target stops (slows below [member follow_min_speed]) or a new run starts
## ([method end_follow_wait]). This way the camera does not swing around while the target brakes after the button is
## released, nor while it runs on to a clicked point. A short tap of the button that does not turn the camera does
## not count; a teleport, [method snap] and a new [member target] end the wait. Whoever drives the target reports new
## runs; without that the follow waits until the target stops, so for a target that never stops, leave this off. Off:
## the follow resumes as soon as the button is released.
@export var follow_wait_after_rotate := false:
	set(value):
		follow_wait_after_rotate = value
		if not value:
			_follow_waiting = false

@export_group("Smoothing")
## How fast the camera catches up with mouse rotation. Higher is sharper; 0 means no smoothing.
@export_range(0.0, 100.0, 0.1) var rotation_sharpness := 30.0
## How fast the camera catches up with the wheel zoom.
@export_range(0.0, 100.0, 0.1) var zoom_sharpness := 10.0
## In how many seconds the camera almost catches up with the target's height (5% of the change remains). A character
## is put onto every stair at once, and the camera glides up and down a flight instead of following each jerk; it also
## rises and falls a little behind the target in a jump. 0 follows the height exactly.
@export_range(0.0, 2.0, 0.01, "suffix:s") var height_follow_time := 0.0

## Optional Callable(origin: Vector2) -> bool. On a normal release of the rotate button, another gesture may
## take the captured pointer without showing it in between. Return true to take responsibility for releasing it.
var rotation_capture_handoff: Callable

var _yaw := 0.0
var _target_yaw := 0.0
var _pitch_offset := 0.0
var _target_pitch_offset := 0.0
var _zoom := 0.0
var _target_zoom := 0.0
var _mouse_motion := Vector2.ZERO
var _rotating := false
var _pan := _Pan.new()
var _last_gesture := _Gesture.IDLE
var _drag_action := &""
## Temporarily block pan input, for example when a menu opens without pausing the game.
var pan_input_paused := false:
	set(value):
		pan_input_paused = value
		if value:
			_end_pan()
		else:
			_sync_pan_gesture()
# Rotation and pan are mutually exclusive. Both restore the same captured pointer.
var _capture_origin := Vector2.ZERO
var _follow_paused := false
# The follow waits after a mouse rotation (follow_wait_after_rotate); how long the rotate button has been held, s, and
# how far the mouse has moved meanwhile, px.
var _follow_waiting := false
var _rotate_time := 0.0
var _rotate_motion := 0.0
# The target's velocity from its movement per physics tick, and the direction of its run, smoothed
# (_HEADING_SMOOTHING).
var _target_velocity := Vector3.ZERO
var _heading := Vector2.ZERO
var _last_target_position := Vector3.ZERO
var _has_target_position := false
# A sharp turn of the target (sharp_turn_speed): whether it is under way; how firmly the follow turn goes by the
# direction of the run, from 0 to 1 (it lets go during a sharp turn and takes it up again after it, in
# _SHARP_TURN_FADE); how fast the direction turned in the latest ticks, rad/s, smoothed; the run in the latest tick;
# the directions sampled for the average over the window and the time of the running they were taken at, back to the
# latest one at least _SHARP_TURN_WINDOW old; and that time.
var _sharp_turn := false
var _heading_trust := 1.0
var _turn_rate := 0.0
var _last_run := Vector2.ZERO
var _turn_samples := PackedVector2Array()
var _turn_sample_times := PackedFloat64Array()
var _run_time := 0.0
# The three moves of the follow.
var _turn := _FollowSpring.new()
var _pitch_follow := _FollowSpring.new()
var _zoom_follow := _FollowSpring.new()
# The target's height that the camera follows (height_follow_time).
var _follow_height := 0.0
var _has_follow_height := false
# In the editor (_preview_in_editor): the rig's transform as loaded, put back for saving, with the position placed by
# hand while there is no target to frame; whether the preview frames a target; the camera the rig places without an
# arm and its transform as loaded; the arm the rig shows its start distance on.
var _authored_transform := Transform3D.IDENTITY
var _authored_transform_known := false
var _framing_target := false
var _preview_camera: Camera3D
var _camera_transform := Transform3D.IDENTITY
var _preview_arm: CameraArm
# The zoom the editor shows the camera at instead of start_zoom (set_editor_preview_zoom); negative: start_zoom.
var _editor_preview_zoom := -1.0


func _ready() -> void:
	if Engine.is_editor_hint():
		_preview_in_editor()
		return
	# Move in _process along the already interpolated target (see the class description); children inherit the mode.
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	if arm == null:
		arm = _find_child(func(child: Node) -> bool: return child is CameraArm) as CameraArm
	if arm == null and camera == null:
		camera = _find_child(func(child: Node) -> bool: return child is Camera3D) as Camera3D
	assert(arm != null or camera != null, "OrbitCameraRig needs a CameraArm or Camera3D child, or the arm property set.")
	for action: StringName in _input_actions():
		if not InputMap.has_action(action):
			push_error("OrbitCameraRig: input action \"%s\" is missing in Project Settings > Input Map." % action)
	_yaw = start_yaw
	_target_yaw = start_yaw
	_zoom = start_zoom
	_target_zoom = start_zoom
	_apply_transform()
	if arm != null:
		arm.snap()


# A mouse drag starts in unhandled input. Listen for release even over UI.
func _input(event: InputEvent) -> void:
	if Engine.is_editor_hint() or not pan_enabled:
		return
	if _has_action(pan_modifier_action) and event.is_action(pan_modifier_action):
		_sync_pan_gesture()
	if not is_panning():
		return
	if _has_action(_drag_action) and event.is_action_released(_drag_action):
		_end_pan()
		get_viewport().set_input_as_handled()
	elif event is InputEventMouseMotion:
		if target != null:
			_pan.move(event.screen_relative, _yaw, -pan_speed if pan_inverted else pan_speed)
			_limit_pan(target.get_global_transform_interpolated().origin)
		get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton and event.pressed:
		# A second button cannot orbit, run, or press a control under a drag.
		if event.button_index not in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN,
				MOUSE_BUTTON_WHEEL_LEFT, MOUSE_BUTTON_WHEEL_RIGHT]:
			get_viewport().set_input_as_handled()


func _unhandled_input(event: InputEvent) -> void:
	if Engine.is_editor_hint():
		return
	if _can_begin_pan():
		if _has_action(pan_modifier_action) and event.is_action_pressed(pan_modifier_action) and _modifier_held():
			_sync_pan_gesture(true)
			get_viewport().set_input_as_handled()
			return
		if _has_action(pan_action) and event.is_action_pressed(pan_action):
			_start_drag(pan_action, event)
		elif pan_require_button and _has_action(pan_drag_action) and event.is_action_pressed(pan_drag_action) \
				and is_pan_ready():
			_start_drag(pan_drag_action, event)
		if is_panning():
			_sync_pan_gesture()
			get_viewport().set_input_as_handled()
			return
	if _has_action(rotate_action) and event.is_action_pressed(rotate_action):
		_begin_rotate()
	elif _has_action(rotate_action) and event.is_action_released(rotate_action):
		_end_rotate(true)
	elif event is InputEventMouseMotion and _rotating:
		# Accumulate: several events can arrive per frame; they are applied at once in _process.
		_mouse_motion += (event as InputEventMouseMotion).screen_relative
		_rotate_motion += (event as InputEventMouseMotion).screen_relative.length()
	elif _has_action(zoom_in_action) and event.is_action_pressed(zoom_in_action):
		_add_zoom(-zoom_step * _get_wheel_factor(event))
	elif _has_action(zoom_out_action) and event.is_action_pressed(zoom_out_action):
		_add_zoom(zoom_step * _get_wheel_factor(event))
	else:
		return
	get_viewport().set_input_as_handled()


## Whether [param action] is set and in the Input Map. A missing action is reported once at the start and then not
## read: the engine would report it again at every event.
static func _has_action(action: StringName) -> bool:
	return action != &"" and InputMap.has_action(action)


func _notification(what: int) -> void:
	if Engine.is_editor_hint():
		# The game places the rig and its camera itself: the scene keeps them as they were loaded.
		if what == NOTIFICATION_EDITOR_PRE_SAVE:
			_restore_authored_state()
		elif what == NOTIFICATION_EDITOR_POST_SAVE:
			_preview_in_editor()
		return
	# A button release may not reach the rig when the window loses focus or the game pauses.
	if what in [NOTIFICATION_WM_WINDOW_FOCUS_OUT, NOTIFICATION_APPLICATION_FOCUS_OUT,
			NOTIFICATION_PAUSED, NOTIFICATION_EXIT_TREE]:
		_end_pan()
		if _rotating:
			_end_rotate()


func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	_track_target_motion(delta)


func _process(delta: float) -> void:
	if Engine.is_editor_hint():
		_preview_in_editor()
		return
	_sync_pan_gesture(true)
	if _rotating:
		_rotate_time += delta
	_apply_mouse_motion()
	_follow_movement(delta)
	_yaw = _smooth(_yaw, _target_yaw, rotation_sharpness, delta)
	_pitch_offset = _smooth(_pitch_offset, _target_pitch_offset, rotation_sharpness, delta)
	_zoom = _smooth(_zoom, _target_zoom, zoom_sharpness, delta)
	# The yaw stays within one turn, so that it keeps its precision in a long game; both values move together.
	var wrapped := wrapf(_target_yaw, -PI, PI)
	_yaw += wrapped - _target_yaw
	_target_yaw = wrapped
	# exp(-3) ≈ 0.05: after height_follow_time, 5% of the change remains, whatever the FPS.
	var height_weight := 1.0 if height_follow_time <= 0.0 else 1.0 - exp(-3.0 * delta / height_follow_time)
	_follow_target_height(height_weight)
	_pan.advance(delta, pan_return_time)
	_apply_transform(height_weight)


## Turn the camera so that it looks along [param direction] (its horizontal part), without smoothing. A follow turn
## under way stops there.
func look_along(direction: Vector3) -> void:
	if Vector2(direction.x, direction.z).is_zero_approx():
		return
	_target_yaw = atan2(-direction.x, -direction.z)
	_yaw = _target_yaw
	_turn.speed = 0.0


## Snap into place instantly, for example after the target teleports or [member target] changes.
func snap() -> void:
	_yaw = _target_yaw
	_pitch_offset = _target_pitch_offset
	_zoom = _target_zoom
	_forget_target_motion()
	_has_follow_height = false
	_apply_transform()
	if arm != null:
		arm.snap()


## The camera is being rotated with the mouse right now (the cursor is captured).
func is_rotating() -> bool:
	return _rotating


## The modifier is held, ready to drag.
func is_pan_ready() -> bool:
	return pan_require_button and _can_begin_pan() and _modifier_held()


func _can_begin_pan() -> bool:
	return pan_enabled and not pan_input_paused and not _rotating and not is_panning() and is_instance_valid(target)


func _modifier_held() -> bool:
	return _has_action(pan_modifier_action) and Input.is_action_pressed(pan_modifier_action) \
			and is_inside_tree() and can_process() and get_viewport().gui_get_focus_owner() == null


## A direct or modified drag is in progress.
func is_panning() -> bool:
	return _drag_action != &""


## The press position in viewport coordinates while [method is_panning], for drawing a fixed pointer.
func get_pan_anchor() -> Vector2:
	return _capture_origin if is_panning() else Vector2.ZERO


## The offset of the focus from the target, in world X and Z.
func get_pan_offset() -> Vector2:
	return _pan.offset


## Whether to offer a button to return to the target.
func can_recenter() -> bool:
	return pan_return == PanReturn.ON_MOVEMENT and not is_panning() and _pan.is_held()


## Smoothly return from the current offset. Grabbing again interrupts the return in place.
func recenter() -> void:
	if not _pan.is_held() or is_panning():
		return
	_pan.start_return(pan_return_time)
	pan_changed.emit()


func _start_drag(action: StringName, event: InputEvent = null) -> void:
	_drag_action = action
	_pan.interrupt_return()
	_capture_mouse(event.position if event is InputEventMouse else get_viewport().get_mouse_position())


# Resume a held key after rotation or a menu, but never recapture the mouse while cancelling a gesture.
func _sync_pan_gesture(resume_key := false) -> void:
	if is_panning() and _drag_action != pan_action and not _modifier_held():
		_finish_drag()
	if resume_key and not pan_require_button and _can_begin_pan() and _modifier_held():
		_start_drag(pan_modifier_action)
	var gesture := _Gesture.IDLE
	if is_panning():
		gesture = _Gesture.DRAGGING
	elif is_pan_ready():
		gesture = _Gesture.READY
	if gesture == _last_gesture:
		return
	_last_gesture = gesture
	pan_gesture_changed.emit()
	pan_changed.emit()


func _end_pan() -> void:
	if is_panning():
		_finish_drag()
	_sync_pan_gesture()


func _finish_drag() -> void:
	_drag_action = &""
	_release_mouse()
	if pan_return == PanReturn.ON_RELEASE and _pan.is_held():
		_pan.start_return(pan_return_time)


func _reset_pan() -> void:
	var had_offset := _pan.offset != Vector2.ZERO
	_pan.clear()
	var previous := _last_gesture
	_end_pan()
	if had_offset and previous == _last_gesture:
		pan_changed.emit()


func _limit_pan(focus: Vector3) -> void:
	if _pan.offset == Vector2.ZERO:
		return
	_pan.limit(focus, pan_radius, pan_bounds if pan_limit_to_bounds else null)
	if not is_panning() and _pan.offset == Vector2.ZERO:
		pan_changed.emit()


## End a mouse rotation under way, as the release of the button does: the cursor is freed where it was. A pause does
## this by itself; a window that opens over a game going on (a game played over the network) calls it.
func end_rotation() -> void:
	_end_rotate()


## The zoom (the camera height) now: 0 is the camera lowered all the way, 1 raised all the way.
func get_zoom() -> float:
	return _zoom


## Pause or resume the follow: the turn, the pitch and the height ([member follow_movement], [member follow_pitch],
## [member follow_zoom]), for example while a dialogue is on the screen. Paused, the follow does not pull, and a move
## under way brakes as fast as the smoothing of the mouse and the wheel settles; resumed, it starts again smoothly. So a
## pause for a moment, such as for every click of the mouse, stops a turn under way, and the turn starts over after it.
func set_follow_paused(paused: bool) -> void:
	_follow_paused = paused


func is_follow_paused() -> bool:
	return _follow_paused


## Ends the wait after a mouse rotation ([member follow_wait_after_rotate]): the follow works again. Call it when a new
## run starts, for example when the input source signals a new run.
func end_follow_wait() -> void:
	_follow_waiting = false


## The follow waits after a mouse rotation ([member follow_wait_after_rotate]).
func is_follow_waiting() -> bool:
	return _follow_waiting


## The target makes a sharp turn or a turnaround now ([member sharp_turn_speed]): the follow does not turn toward its
## run until the turn ends.
func is_target_turning_sharply() -> bool:
	return _sharp_turn


func _begin_rotate() -> void:
	if _rotating or is_panning():
		return
	_rotating = true
	_sync_pan_gesture()
	_rotate_time = 0.0
	_rotate_motion = 0.0
	_mouse_motion = Vector2.ZERO
	_capture_mouse(get_viewport().get_mouse_position())
	rotating_changed.emit(true)


func _end_rotate(allow_handoff := false) -> void:
	if not _rotating:
		return
	_rotating = false
	if follow_wait_after_rotate and (_rotate_time >= _TAP_TIME or _rotate_motion >= _TAP_MOTION):
		_follow_waiting = true
	if not (allow_handoff and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED and rotation_capture_handoff.is_valid()
			and rotation_capture_handoff.call(_capture_origin)):
		_release_mouse()
	_sync_pan_gesture()
	rotating_changed.emit(false)


func _capture_mouse(at: Vector2) -> void:
	_capture_origin = at
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _release_mouse() -> void:
	if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		return
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	# Never move the pointer in another window after switching applications.
	if get_window().has_focus():
		get_viewport().warp_mouse(_capture_origin)


func _apply_mouse_motion() -> void:
	if _mouse_motion == Vector2.ZERO:
		return
	var radians_per_pixel := deg_to_rad(mouse_sensitivity)
	# Mouse to the right: the view turns right, so the camera moves clockwise (seen from above).
	_target_yaw -= _mouse_motion.x * radians_per_pixel
	if mouse_pitch:
		# Mouse up: the camera lowers and looks at a shallower angle.
		var pitch_direction := 1.0 if invert_pitch else -1.0
		_set_target_pitch_offset(_target_pitch_offset + pitch_direction * _mouse_motion.y * radians_per_pixel)
	_mouse_motion = Vector2.ZERO


## The target velocity, from its displacement per physics tick, so any [Node3D] works, not only a [CharacterBody3D];
## the direction of the run, smoothed a little, so that it does not shake on a staircase; and a sharp turn
## ([method _track_sharp_turn]). A move faster than [member teleport_speed] is a teleport, not a run. A target too slow
## to have a direction has ended its run: the next one starts afresh.
func _track_target_motion(delta: float) -> void:
	if target == null:
		_forget_target_motion()
		return
	if delta <= 0.0:
		# A tick of zero length (Engine.time_scale 0) moves nothing, and the follow keeps what it knows: the run, the
		# moves under way and a wait after an orbit go on when time goes on.
		return
	var target_position := target.global_position
	if _has_target_position:
		var velocity := (target_position - _last_target_position) / delta
		var run := Vector2(velocity.x, velocity.z)
		if run.length() > teleport_speed:
			_forget_target_motion()
		else:
			_target_velocity = velocity
			if run.length() >= _MIN_DIRECTION_SPEED and can_recenter():
				recenter()
			var was_sharp := _sharp_turn
			_track_sharp_turn(run, delta)
			if run.length() < _MIN_DIRECTION_SPEED:
				# Standing or barely moving: the direction from before is over. Kept, it would pull the camera back when
				# the target goes off another way, along a camera turned meanwhile.
				_heading = Vector2.ZERO
			elif was_sharp and not _sharp_turn:
				# The turn is over: the new direction at once, unsmoothed, so that the smoothing does not drag the
				# passing directions of the turn after it.
				_heading = run
			elif not _sharp_turn:
				_heading = _heading.lerp(run, 1.0 - exp(-delta / _HEADING_SMOOTHING))
			# In a sharp turn the direction from before it stays, and the follow lets go of it smoothly.
	_last_target_position = target_position
	_has_target_position = true


## Whether the target makes a sharp turn ([member sharp_turn_speed]): it starts when the direction of the run turns
## faster than that, in the latest ticks or on average over the latest [constant _SHARP_TURN_WINDOW] seconds of
## running, and ends when it turns at less than half that speed both ways. A target too slow to have a direction makes
## no turn, and what it turned before is forgotten. How firmly the follow goes by the direction fades out during the
## turn and in after it ([constant _SHARP_TURN_FADE]).
func _track_sharp_turn(run: Vector2, delta: float) -> void:
	if sharp_turn_speed <= 0.0 or run.length() < _MIN_DIRECTION_SPEED:
		_forget_turning()
	else:
		var tick_rate := absf(_last_run.angle_to(run)) / delta if _last_run != Vector2.ZERO else 0.0
		_last_run = run
		_turn_rate = lerpf(_turn_rate, tick_rate, 1.0 - exp(-delta / _TURN_RATE_SMOOTHING))
		_run_time += delta
		if _turn_samples.is_empty() or _run_time - _turn_sample_times[-1] >= _SHARP_TURN_WINDOW / _TURN_SAMPLES:
			_turn_samples.append(run)
			_turn_sample_times.append(_run_time)
		# The oldest sample kept is the latest one at least the window old.
		while _turn_samples.size() > 1 and _run_time - _turn_sample_times[1] >= _SHARP_TURN_WINDOW:
			_turn_samples.remove_at(0)
			_turn_sample_times.remove_at(0)
		var span := _run_time - _turn_sample_times[0]
		var average := absf(_turn_samples[0].angle_to(run)) / span if span > 0.0 else 0.0
		var rate := maxf(_turn_rate, average)
		if rate > sharp_turn_speed:
			_sharp_turn = true
		elif rate < 0.5 * sharp_turn_speed:
			_sharp_turn = false
	_heading_trust = move_toward(_heading_trust, 0.0 if _sharp_turn else 1.0, delta / _SHARP_TURN_FADE)


## No sharp turn, and how the direction of the run turned before is forgotten.
func _forget_turning() -> void:
	_sharp_turn = false
	_turn_rate = 0.0
	_last_run = Vector2.ZERO
	_turn_samples.clear()
	_turn_sample_times.clear()


## The follow forgets how the target moved, and its moves stop where they are: after a teleport, a new target or a
## snap. It starts afresh, so a wait after a mouse rotation is over too.
func _forget_target_motion() -> void:
	_reset_pan()
	_has_target_position = false
	_target_velocity = Vector3.ZERO
	_heading = Vector2.ZERO
	_forget_turning()
	_heading_trust = 1.0
	_follow_waiting = false
	for spring: _FollowSpring in [_turn, _pitch_follow, _zoom_follow]:
		spring.speed = 0.0


## The follow: the height, the pitch and the turn move toward their goals, each on its spring ([_FollowSpring]),
## pulled as strongly as the target runs ([method _get_follow_strength]). When the target stops, while the mouse turns
## the camera, while the follow waits after that and while it is paused, they do not pull, and a move under way brakes
## as fast as the smoothing of the mouse and the wheel settles. During a sharp turn of the target
## ([member sharp_turn_speed]) the turn lets go of the direction of the run smoothly and takes it up again after the
## turn.
func _follow_movement(delta: float) -> void:
	var running := _get_follow_strength()
	if running <= 0.0:
		# The target stands (or barely moves): the wait after a mouse rotation is over.
		_follow_waiting = false
	var strength := 0.0 if _rotating or is_panning() or _follow_waiting or _follow_paused else running
	var rotation_brake := _get_brake(rotation_sharpness)
	# A move that is turned off stops where it is; turned on again, it starts from rest.
	if not follow_zoom:
		_zoom_follow.speed = 0.0
	if not follow_pitch:
		_pitch_follow.speed = 0.0
	if not follow_movement:
		_turn.speed = 0.0
	# The follow is smooth by itself: it moves the wanted values and the camera's own together, and the smoothing that
	# follows (rotation_sharpness, zoom_sharpness) is left for the mouse and the wheel.
	if follow_zoom:
		var zoom_before := _target_zoom
		var base_before := _get_base_pitch(_target_zoom)
		_set_target_zoom(_target_zoom + _zoom_follow.step(follow_zoom_level - _target_zoom, follow_zoom_time, strength,
				strength, _get_brake(zoom_sharpness), 0.0, delta))
		_zoom = clampf(_zoom + _target_zoom - zoom_before, 0.0, 1.0)
		if follow_pitch:
			# The height changes the pitch of the zoom; the pitch that the follow holds stays where it is.
			_move_pitch_offset(base_before - _get_base_pitch(_target_zoom))
	if follow_pitch:
		# The pitch is the zoom pitch plus an offset; adjust the offset.
		var wanted := clampf(follow_pitch_angle, min_pitch, max_pitch) - _get_base_pitch(_target_zoom)
		_move_pitch_offset(_pitch_follow.step(wanted - _target_pitch_offset, follow_pitch_time, strength, strength,
				rotation_brake, 0.0, delta))
	if follow_movement:
		var error := 0.0
		var weight := 0.0
		if not _heading.is_zero_approx():
			error = angle_difference(_target_yaw, atan2(-_heading.x, -_heading.y))
			weight = _get_turn_weight(absf(error))
		# In a sharp turn the direction of the run is unreliable: the turn lets go of the direction from before it and,
		# after the turn, takes up the new one, both smoothly (_heading_trust). A turn under way runs out as on the run:
		# a brake would jerk the camera at every corner.
		var pull := strength * weight * smoothstep(0.0, 1.0, _heading_trust)
		var turn := _turn.step(error, follow_time, pull, strength, rotation_brake, follow_max_turn_speed, delta)
		_target_yaw += turn
		_yaw += turn


## 0: the target stands or barely moves; 1: it runs. In between, the follow smoothly gains strength.
func _get_follow_strength() -> float:
	var speed := Vector2(_target_velocity.x, _target_velocity.z).length()
	if follow_min_speed <= 0.0:
		return 1.0 if speed > 0.01 else 0.0
	return clampf(speed / follow_min_speed - 1.0, 0.0, 1.0)


## How strongly the camera turns behind a run at [param angle] from where it looks: not at all for a run that comes
## at the camera within [member follow_toward_camera_angle] of straight, fully for one farther than twice that, and
## smoothly in between.
func _get_turn_weight(angle: float) -> float:
	if follow_toward_camera_angle <= 0.0:
		return 1.0
	return smoothstep(PI - follow_toward_camera_angle, PI - 2.0 * follow_toward_camera_angle, angle)


## How fast a move of the follow brakes when nothing pulls it, 1/s: as fast as the smoothing of the input with
## [param sharpness] settles; without that smoothing, at once.
static func _get_brake(sharpness: float) -> float:
	return sharpness if sharpness > 0.0 else INF


func _add_zoom(amount: float) -> void:
	_set_target_zoom(_target_zoom + amount)


func _set_target_zoom(zoom: float) -> void:
	_target_zoom = clampf(zoom, 0.0, 1.0)
	# The pitch offset must not take the camera beyond the limits at the new zoom.
	_set_target_pitch_offset(_target_pitch_offset)


func _set_target_pitch_offset(offset: float) -> void:
	var base_pitch := _get_base_pitch(_target_zoom)
	_target_pitch_offset = clampf(offset, min_pitch - base_pitch, max_pitch - base_pitch)


## Moves the pitch offset by [param change] for the follow: the wanted one and the camera's own together.
func _move_pitch_offset(change: float) -> void:
	var before := _target_pitch_offset
	_set_target_pitch_offset(_target_pitch_offset + change)
	_pitch_offset += _target_pitch_offset - before


## Follows the height of the target smoothly ([member height_follow_time]), from its interpolated position.
func _follow_target_height(weight: float) -> void:
	if target == null:
		return
	var height := target.get_global_transform_interpolated().origin.y
	_follow_height = lerpf(_follow_height, height, weight) if _has_follow_height else height
	_has_follow_height = true


func _apply_transform(height_weight := 1.0) -> void:
	var focus := Vector3.ZERO
	if target != null:
		focus = target.get_global_transform_interpolated().origin
		if _has_follow_height:
			focus.y = _follow_height
		_limit_pan(focus)
		var point := focus + Vector3(_pan.offset.x, 0.0, _pan.offset.y)
		if arm != null and _pan.offset != Vector2.ZERO:
			point.y = _pan.follow_surface(focus.y, arm.get_surface_height(point), height_weight)
		global_position = point + Vector3.UP * focus_height
	var pitch := clampf(_get_base_pitch(_zoom) + _pitch_offset, min_pitch, max_pitch)
	# The default Node3D rotation order is YXZ: pitch first, then rotation around the vertical. In the world's axes, like
	# the position: the rig may be under a turned node.
	global_rotation = Vector3(pitch, _yaw, 0.0)
	var distance := get_zoom_distance(_zoom)
	if arm != null:
		# The arm is a child of the node and updates after it in the same frame.
		arm.length = distance
		if target != null and _pan.offset != Vector2.ZERO:
			arm.target_offset = focus + Vector3.UP * focus_height - arm.global_position
		else:
			arm.target_offset = Vector3.ZERO
	else:
		camera.transform = Transform3D(Basis.IDENTITY, Vector3(0.0, 0.0, distance))


## The pitch for the zoom [param zoom], without the mouse offset and the adjustment.
func _get_base_pitch(zoom: float) -> float:
	if framing != null and framing.pitch_curve != null:
		return framing.get_pitch(zoom)
	if zoom >= flatten_start_zoom or flatten_start_zoom <= flatten_end_zoom:
		return lerpf(near_pitch, far_pitch, zoom)
	# The share squared: right below flatten_start_zoom the camera flattens out quickly, and it approaches near_pitch
	# smoothly.
	var share := clampf(inverse_lerp(flatten_end_zoom, flatten_start_zoom, zoom), 0.0, 1.0)
	return lerpf(near_pitch, lerpf(near_pitch, far_pitch, flatten_start_zoom), share * share)


## The pitch that the wheel gives at the zoom [param zoom] (0 lowered, 1 raised), in radians: from the [member framing]
## profile or from the settings, before the mouse pitch, the adjustment and the limits.
func get_zoom_pitch(zoom: float) -> float:
	return _get_base_pitch(zoom)


## The distance to the target at the zoom [param zoom] (0 lowered, 1 raised): from the [member framing] profile or
## from the settings.
func get_zoom_distance(zoom: float) -> float:
	if framing != null and framing.distance_curve != null:
		return framing.get_distance(zoom)
	return lerpf(near_distance, far_distance, zoom)


## Editor only: show the camera in the editor at the zoom [param zoom] (0 lowered, 1 raised) instead of
## [member start_zoom], for example while a framing profile is tuned; a negative zoom shows [member start_zoom] again.
## Nothing of it is saved, and the game starts at [member start_zoom] as always.
func set_editor_preview_zoom(zoom: float) -> void:
	_editor_preview_zoom = zoom if zoom < 0.0 else clampf(zoom, 0.0, 1.0)


func _find_child(is_wanted: Callable) -> Node:
	for child: Node in get_children():
		if is_wanted.call(child):
			return child
	return null


static func _get_wheel_factor(event: InputEvent) -> float:
	# On touchpads and mice with smooth scrolling, the event carries a fraction of a notch.
	var button := event as InputEventMouseButton
	if button != null and button.factor > 0.0:
		return button.factor
	return 1.0


## Exponential smoothing that is the same at any FPS.
static func _smooth(from: float, to: float, sharpness: float, delta: float) -> float:
	if sharpness <= 0.0:
		return to
	return lerpf(from, to, 1.0 - exp(-sharpness * delta))


## Compatibility warning for a target that turns at [param target_turn_speed] radians per second. Returns an empty
## string when the sharp-turn threshold can distinguish the target's turns or the corresponding follow options are off.
func get_turn_speed_warning(target_turn_speed: float) -> String:
	if follow_toward_camera_angle <= 0.0 or sharp_turn_speed <= 0.0 or sharp_turn_speed < target_turn_speed:
		return ""
	return ("%s.sharp_turn_speed (%.0f°/s) is not below the character's turn speed (%.0f°/s): the "
		+ "character's turns are no longer reliably sharp, and a turnaround toward the camera turns the camera. "
		+ "Keep it at half the turn speed or lower.") % [name, rad_to_deg(sharp_turn_speed), rad_to_deg(target_turn_speed)]


func _validate_property(property: Dictionary) -> void:
	var field := String(property.name)
	if (field.begins_with("pan_") and field != "pan_enabled" and not pan_enabled) \
			or (field == "pan_require_button" and pan_modifier_action == &"") \
			or (field == "pan_drag_action" and (pan_modifier_action == &"" or not pan_require_button)) \
			or (field == "pan_bounds" and not pan_limit_to_bounds):
		property.usage &= ~PROPERTY_USAGE_EDITOR


func _input_actions() -> Array[StringName]:
	var actions: Array[StringName] = [rotate_action, zoom_in_action, zoom_out_action]
	if pan_enabled:
		if pan_action != &"":
			actions.append(pan_action)
		if pan_modifier_action != &"":
			actions.append(pan_modifier_action)
			if pan_require_button:
				actions.append(pan_drag_action)
	return actions


func _get_configuration_warnings() -> PackedStringArray:
	var warnings := PackedStringArray()
	if arm == null and camera == null and _find_child(_is_camera_holder) == null:
		warnings.append("Assign an arm/camera or add one as a child.")
	if near_distance > far_distance or min_pitch > max_pitch:
		warnings.append("The near/far distance and min/max pitch ranges must be ordered.")
	# Project settings, not InputMap: in the editor InputMap holds only the editor's own actions.
	if pan_enabled:
		if pan_action == &"" and pan_modifier_action == &"":
			warnings.append("Assign a pan action or a pan modifier action.")
		elif pan_modifier_action != &"" and pan_require_button and pan_drag_action == &"":
			warnings.append("Assign a pan drag action or turn off Require Button.")
		if pan_limit_to_bounds and is_instance_valid(pan_bounds) and not (pan_bounds.shape is BoxShape3D \
				or pan_bounds.shape is CylinderShape3D):
			warnings.append("Pan Bounds needs a box or cylinder.")
	for action: StringName in _input_actions():
		if action != &"" and not ProjectSettings.has_setting("input/" + action):
			warnings.append("Add input action '%s' in Project Settings > Input Map." % action)
	return warnings


static func _is_camera_holder(node: Node) -> bool:
	return node is CameraArm or node is Camera3D


# In the editor, every frame: the rig and its camera where the game starts them (start_zoom, start_yaw, the target's
# position), or at the zoom of set_editor_preview_zoom(). Only what is elsewhere is written: a rig or camera moved by
# hand comes back at once.
func _preview_in_editor() -> void:
	if not is_inside_tree():
		return
	if not _authored_transform_known:
		_authored_transform = transform
		_authored_transform_known = true
	var has_target := is_instance_valid(target) and target.is_inside_tree()
	if has_target != _framing_target:
		_framing_target = has_target
		if has_target:
			# From now on the preview sets the position: the one placed by hand is kept for saving.
			_authored_transform.origin = transform.origin
		else:
			transform.origin = _authored_transform.origin
	var zoom := _editor_preview_zoom if _editor_preview_zoom >= 0.0 else start_zoom
	var placed := global_transform
	var pitch := clampf(_get_base_pitch(zoom), min_pitch, max_pitch)
	var turn := Basis.from_euler(Vector3(pitch, start_yaw, 0.0))
	var local_turn := turn
	var parent := get_parent_node_3d()
	if parent != null and not is_set_as_top_level():
		local_turn = parent.global_basis.inverse() * turn
	# The preview turns in world axes while preserving the rig's scale in its parent's axes.
	placed.basis = turn * Basis.from_scale(_get_kept_scale() / local_turn.get_scale())
	if has_target:
		placed.origin = target.global_position + Vector3.UP * focus_height
	if not placed.is_equal_approx(global_transform):
		global_transform = placed
	var distance := get_zoom_distance(zoom)
	var holder := arm if arm != null else _find_child(func(child: Node) -> bool: return child is CameraArm) as CameraArm
	if holder != null and not (holder.get_script() as Script).is_tool():
		# The arm's script does not run in the editor (it extends CameraArm without @tool): the rig places the camera.
		holder = null
	if holder != _preview_arm:
		if is_instance_valid(_preview_arm):
			_preview_arm.set_preview_length(-1.0)
		_preview_arm = holder
	var view: Camera3D = null
	if holder != null:
		holder.set_preview_length(distance)
	elif camera != null:
		view = camera
	else:
		view = _find_child(func(child: Node) -> bool: return child is Camera3D) as Camera3D
	if view != _preview_camera:
		# Another camera, or none: the previous one gets its own transform back.
		_restore_camera()
		_preview_camera = view
		if view != null:
			_camera_transform = view.transform
	if view != null:
		var at_distance := Transform3D(Basis.IDENTITY, Vector3(0.0, 0.0, distance))
		if not view.transform.is_equal_approx(at_distance):
			view.transform = at_distance


func _restore_authored_state() -> void:
	if _authored_transform_known:
		var restored := _authored_transform
		if not _framing_target:
			restored.origin = transform.origin
		# The preview sets the turn, not the scale: the scale is kept as it is now.
		var turn := Basis(_authored_transform.basis.get_rotation_quaternion())
		restored.basis = turn * Basis.from_scale(_get_kept_scale())
		transform = restored
	_restore_camera()


## The scale of the rig as it is now in the editor. The turn of the preview leaves a scale off by a rounding error,
## which would go into the scene: the scale as loaded stands for it, unless the rig was scaled by hand.
func _get_kept_scale() -> Vector3:
	var scale_now := transform.basis.get_scale()
	var authored := _authored_transform.basis.get_scale()
	return authored if scale_now.is_equal_approx(authored) else scale_now


func _restore_camera() -> void:
	if is_instance_valid(_preview_camera):
		_preview_camera.transform = _camera_transform

