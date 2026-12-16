@tool
class_name PointClickMoveInput
extends Node
## Mouse controls familiar from isometric RPGs: a click on the ground runs to that point, a held button runs after
## the cursor, and the camera button held first, then this button too, runs where the camera looks; pressed during a
## run after the cursor, the camera button only turns the camera. The WASD keys also work with the camera button.
##
## The component only translates input into [NavigationMover] commands; it moves nothing itself.
##
## - Click: the point under the cursor at the moment of the press is found by a physics ray from the camera (layers
##   [member ground_mask]), and a path around obstacles is built to it. The character starts running there when the
##   button is released before [member hold_delay]: while it is not clear whether this is a click or a hold, the
##   character keeps doing what it was doing, the cursor stays where it is, and the point marker and the path do not
##   appear. Otherwise, during a hold, it would have time to turn onto the path to the press point, and the path may
##   lead in a completely different direction than the cursor later does.
## - Holding [member move_action] longer than [member hold_delay]: according to [member hold_mode], straight toward
##   the cursor or along a path to the point under the cursor. The camera follows the character, so the cursor always
##   points ahead, and the character runs while the button is held. If the camera turns on its own meanwhile, the
##   cursor stays over the same ground point ([member keep_aim_on_camera_turn]). By default the cursor is hidden
##   during a hold ([member hide_cursor_while_held]).
## - Holding together with [member camera_steer_action] (RMB by default, which rotates the camera), RMB pressed first
##   or before the press becomes a hold: straight where the camera looks; turn the camera, and the character turns
##   too. The left and right keys (A, D) send the run diagonally forward, facing forward or facing the direction of
##   movement ([member keys_with_camera_steer]). When RMB is released first, the run keeps going where the camera
##   looked until the mouse moves, and then the cursor steers it from straight ahead ([member keep_camera_course]): the
##   buttons released one after the other stop the character as if released together.
## - RMB pressed while the hold already runs after the cursor only turns the camera, to look around: the run keeps its
##   course, and afterwards the mouse steers it on from where it aimed ([member look_around_while_held]).
## - Only [member camera_steer_action] and the WASD keys: walk relative to the camera ([member keys_with_camera]),
##   sideways (facing forward: A and D move sideways, S moves backward, back first) or with turning (facing the
##   direction of movement: A and D move left and right, S moves toward the camera). Releasing the keys or RMB stops.
##
## Who drives the character in a tick is decided in one place ([method _physics_process]): the held mouse button,
## otherwise the keys with RMB. So, for example, if LMB is released while RMB and W are held, the character does not
## stop but keeps walking by the keys. What steers a held run (the cursor, the camera or looking around) is told by
## [method get_hold_steer] and [signal hold_steer_changed], for example for a controls hint.
##
## The cursor is adjusted in [method Node._process] after the camera has settled in place this frame, so the
## component's [member Node.process_priority] is 1 by default, higher than the camera's (0).

## The player picked the point where the character will stop: clicked the ground or released the button after a hold
## in the [constant HoldMode.FOLLOW_POINT] mode.
signal destination_picked(point: Vector3)
## The button is held longer than [member hold_delay]: the character runs after the cursor or after the camera.
signal hold_started
## A hold that began with [signal hold_started] ended: the button was released or [method cancel] ended the press.
signal hold_ended
## With [member held_cursor_bounds], draw the captured pointer at [param point] in viewport coordinates.
## When [param visible] is false, remove the image. The camera can take over the mouse during a hold.
signal held_cursor_changed(point: Vector2, visible: bool)
## What steers the held run changed ([method get_hold_steer]): a hold started or ended, [member camera_steer_action]
## was pressed or released during it, or the cursor took over the camera's course. It comes after
## [signal hold_started] and after [signal hold_ended], at the end of the frame, tick or call that made the change.
signal hold_steer_changed(steer: HoldSteer)
## The button was pressed, and it is not yet clear whether this is a click or a hold ([param pending] =
## [code]true[/code]); it became clear: released or held longer than [member hold_delay] ([code]false[/code]).
## Meanwhile the character keeps doing what it was doing, and the cursor stays where the mouse puts it, also while the
## camera turns on its own. Use this signal for feedback about a pending press. Pausing camera follow during the
## press interrupts a turn already under way.
signal hold_pending_changed(pending: bool)
## The player sent the character on a new run: a click to a new point, a press that became a hold, or the keys with
## [member camera_steer_action] that started a walk. Not when the keys take over a hold that has just ended, nor for a
## click at the point the character is already running to. A listener can use this signal to resume camera follow
## when a new run starts.
signal run_requested

## How the keys walk with RMB held ([member keys_with_camera]) and with both buttons held
## ([member keys_with_camera_steer]).
enum KeysMode {
	## The keys do not work.
	OFF,
	## Sideways: the character always faces where the camera looks. With RMB: W is forward, A and D are sideways, S is
	## backward (back first). With both buttons, running where the camera looks: A and D send the run diagonally
	## forward, facing forward.
	SIDESTEP,
	## With turning: the character faces where it walks. With RMB: W is forward, A and D are left and right, S is
	## toward the camera, facing it. With both buttons, running where the camera looks: A and D send the run diagonally
	## forward, facing the direction of movement.
	TURN,
}

## How to run while [member move_action] is held.
enum HoldMode {
	## Straight toward the cursor, without pathfinding. The character slides around obstacles, and the player decides
	## where to run. After the button is released, the character stops smoothly.
	STEER,
	## To the point under the cursor along a navigation path, around obstacles. The path is recomputed while the point
	## moves, so near height changes (a ramp, a platform) it may jump. After the release, the character runs to the
	## last point (or stops, see [member stop_on_release]).
	FOLLOW_POINT,
}

## What steers the run while [member move_action] is held ([method get_hold_steer]).
enum HoldSteer {
	## No hold: the button is not held, or the press is not a hold yet ([signal hold_pending_changed]).
	NONE,
	## The cursor: the run goes after it ([member hold_mode]), also after looking around has ended.
	CURSOR,
	## The camera: the run goes where the camera looks. [member camera_steer_action] was held first or pressed before
	## the press became a hold (or during the hold with [member look_around_while_held] off). After it is released, the
	## run keeps the camera's course until the mouse moves ([member keep_camera_course]).
	CAMERA,
	## Looking around: [member camera_steer_action] pressed during a run after the cursor only turns the camera, and the
	## run keeps its course ([member look_around_while_held]).
	LOOK_AROUND,
}

## How close to the window edge the confined system cursor may come before it is returned to the center.
const _EDGE_MARGIN := 8.0
## How long after the system cursor is moved mouse positions from before the move may still arrive: in the editor's
## Game view on macOS the cursor moves a frame or two later.
const _LATE_POSITIONS_MSEC := 250
## How far, px, the mouse has to move to take over a run that keeps the camera's course ([member keep_camera_course]),
## or in the FOLLOW_POINT mode the point it went to before looking around ([member look_around_while_held]): a hand
## releasing a button moves the mouse a little.
const _CURSOR_TAKEOVER_DISTANCE := 8.0
## How far ahead of the character, m, the cursor is put when it takes over the camera's course; also the aim when there
## was none, and the farthest an aim off the screen is brought back to after looking around.
const _AIM_AHEAD := 4.0

## What to drive.
@export var mover: NavigationMover:
	set(value):
		mover = value
		update_configuration_warnings()

## The camera to cast the ray from and whose view direction is used. If not set, the window's current camera is used.
@export var camera: Camera3D

## The "run to the cursor" input action.
@export var move_action := &"move_to_cursor":
	set(value):
		move_action = value
		update_configuration_warnings()

## How the character runs while [member move_action] is held.
@export var hold_mode := HoldMode.STEER

## While the button is held (the press has become a hold, [member hold_delay]) and the camera turns on its own
## (following the run), is turned to look around ([member look_around_while_held]) or zooms, move the cursor together
## with the world: it stays over the same ground point, the character runs where it was aimed, and the mouse turns it as
## usual. If turned off, the cursor stays in place on the screen, and a camera turn turns the character: it runs along
## an arc until the cursor is right in front of it. A press that may still be a click leaves the cursor in place either
## way: a click does not move it under the player's hand, and the hold aims from where the cursor is when it starts.
## A free pointer follows the aim via [method Viewport.warp_mouse]. Where the system cannot move it, the cursor
## stays in place, but the running direction is still kept.
@export var keep_aim_on_camera_turn := true

## Hide the cursor while the character runs with [member move_action] held. After release it appears at the aim.
## On macOS a visible cursor can be drawn by the game during capture (see [member held_cursor_bounds]).
@export var hide_cursor_while_held := true

## Use the same input action as camera rotation. Held first,
## or pressed before the press of [member move_action] becomes a hold, it drives the run where the camera looks; pressed
## during a hold that runs after the cursor, it only turns the camera ([member look_around_while_held]). An empty name
## disables both.
@export var camera_steer_action := &"camera_rotate":
	set(value):
		camera_steer_action = value
		update_configuration_warnings()

## When [member camera_steer_action] is pressed while a hold already runs after the cursor, it only turns the camera
## (the action also rotates it), to look around: the run keeps its course, and the cursor stays over the ground spot it
## aimed at, as when the camera turns on its own ([member keep_aim_on_camera_turn]; without that the cursor stays in
## place on the screen, and the camera turn turns the run too). After the action is released, the mouse steers on from
## that spot. In the [constant HoldMode.FOLLOW_POINT] mode the point the run goes to stays where it was relative to the
## character until the mouse moves after the release (as with [member keep_camera_course]): from another side the
## cursor may be over a slope or a platform that point is not on. The keys do nothing meanwhile: the hold drives the
## run. Pressed first, or before the press of [member move_action] becomes a hold, the action still sends the run where
## the camera looks, and so does pressing it again while the run still keeps the camera's course. Off: both buttons run
## where the camera looks in any order.
## For this mode the same action must rotate the camera. While it is held, mouse movement leaves the aim in place.
@export var look_around_while_held := true:
	set(value):
		look_around_while_held = value
		if not value:
			_looking = false
			_look_point = null
			_tell_hold_steer()

## When [member camera_steer_action] is released while both buttons drive the run, keep running where the camera looked
## until the mouse moves; then the cursor takes the run over, put ahead of the character along the run. If
## [member move_action] is released before that, the character stops, as if both buttons had been released together.
## Without this the cursor takes over at once from where it was before the camera was rotated: the character turns
## toward a spot the player no longer means (and in the [constant HoldMode.FOLLOW_POINT] mode runs on there after the
## release).
@export var keep_camera_course := true

## With [member keep_camera_course], and after looking around in the [constant HoldMode.FOLLOW_POINT] mode
## ([member look_around_while_held]): mouse movement in this time after [member camera_steer_action] is released does
## not hand the run to the cursor yet: the hand may still be turning the camera.
@export_range(0.0, 1.0, 0.01, "suffix:s") var cursor_takeover_delay := 0.2

## Physics layers that can be clicked. The character layer must not be included.
@export_flags_3d_physics var ground_mask := 1

## How long to hold the button for a click to become a hold. If it is released earlier, it is a click, and the
## character runs to the press point; while it is unclear, the character keeps doing what it was doing.
@export_range(0.0, 1.0, 0.01, "suffix:s") var hold_delay := 0.2

## In the [constant HoldMode.STEER] mode: if the cursor is closer than this to the character (along the ground), the
## direction does not change: near the character, it is too sensitive to cursor movement.
@export_range(0.0, 3.0, 0.01, "suffix:m") var steer_dead_zone := 0.5

## In the [constant HoldMode.FOLLOW_POINT] mode: after the button is released, stop smoothly right away instead of
## running to the last point under the cursor.
@export var stop_on_release := false

## The length of the ray from the camera.
@export_range(1.0, 5000.0, 1.0, "suffix:m") var ray_length := 1000.0

@export_group("Keys")
## How the WASD keys walk with [member camera_steer_action] held (without [member move_action]).
@export var keys_with_camera := KeysMode.SIDESTEP
## How the left and right keys steer the run with [member move_action] and [member camera_steer_action] held, when it
## goes where the camera looks (not while looking around, [member look_around_while_held]).
@export var keys_with_camera_steer := KeysMode.SIDESTEP
## The "forward" input action (W): where the camera looks.
@export var move_forward_action := &"move_forward":
	set(value):
		move_forward_action = value
		update_configuration_warnings()
## The "back" input action (S): toward the camera.
@export var move_back_action := &"move_back":
	set(value):
		move_back_action = value
		update_configuration_warnings()
## The "left" input action (A).
@export var move_left_action := &"move_left":
	set(value):
		move_left_action = value
		update_configuration_warnings()
## The "right" input action (D).
@export var move_right_action := &"move_right":
	set(value):
		move_right_action = value
		update_configuration_warnings()

## Optional press filter called on [member move_action] presses when [member camera_steer_action] is not held:
## [code]Callable(screen_position: Vector2) -> bool[/code]. Returning [code]true[/code] consumes the press so neither
## click-to-move nor hold steering starts.
var click_filter: Callable

## Optional predicate for a camera that can take over a captured mouse (e.g. to pan as well as rotate).
## Without it, [member camera_steer_action] indicates when the camera takes over.
var camera_capture_check: Callable

## Optional callback returning the viewport rectangle where the game can draw [signal held_cursor_changed].
## On macOS capture keeps the system pointer away from the Dock and the window border. An empty rectangle
## or no callback leaves the visible pointer free.
var held_cursor_bounds: Callable

var _cursor := Vector2.ZERO
var _click_position := Vector2.ZERO
var _click_pending := false
# The ground point under the press, or null. Run there only if the press turns out to be a click.
var _click_point: Variant = null
var _held := false
var _held_time := 0.0
var _holding := false
var _hold_pending := false
# Where the cursor aims during a hold: a ground point relative to the character's feet. Also where the system cursor
# was in the previous frame, to tell mouse movement from a camera turn.
var _aim_offset := Vector3.ZERO
var _has_aim := false
var _mouse_seen := Vector2.ZERO
# We hid the cursor (not the camera or the UI), so showing it again is also up to us.
var _system_cursor_hidden := false
var _drawing_cursor := false
var _cursor_bounds := Rect2()
# On macOS a merely hidden pointer can leave the window between frames and become visible. Warping a confined
# pointer can feed the warp back into the next mouse delta. Capture it instead and move only the aim until release.
var _hidden_mouse_mode := Input.MOUSE_MODE_CAPTURED if OS.has_feature("macos") else Input.MOUSE_MODE_CONFINED_HIDDEN
var _captured_motion := Vector2.ZERO
# After _recenter_system_cursor(): where the system cursor was before the move (and has gone since, by late positions),
# and until when mouse positions from before the move may still arrive (see _mouse_moved()).
var _late_position := Vector2.ZERO
var _late_until_msec := 0
# The keys with RMB drive the character: when they are released, stopping it is also up to us.
var _keys_steering := false
# keep_camera_course: where the hold went with the camera button in its last tick, and where the character faced; after
# the button is released, the run keeps this course until the cursor takes over (ZERO: no course). How long ago the
# button was released, s, and how far the mouse has moved since cursor_takeover_delay, px (also for _look_point).
var _course := Vector3.ZERO
var _course_facing := Vector3.ZERO
var _course_age := 0.0
var _course_drift := Vector2.ZERO
# look_around_while_held: the camera button was pressed while the hold ran after the cursor, and until it is released it
# only turns the camera. Whether it was pressed when last checked, to catch the press. In the FOLLOW_POINT mode, the
# point the run goes to, relative to the character's feet, until the cursor takes over again (null: none).
var _looking := false
var _camera_was_pressed := false
var _look_point: Variant = null
# The hold ended while the camera held the cursor (looking around): the hidden cursor appears where the aim is when the
# camera lets it go, not where the camera puts it back.
var _reveal_pending := false
# What hold_steer_changed told last: the signal comes only on a change.
var _told_hold_steer := HoldSteer.NONE


func _init() -> void:
	# Only in the game: in the editor the value would be saved into the scene.
	if not Engine.is_editor_hint():
		process_priority = 1


func _ready() -> void:
	if Engine.is_editor_hint():
		return
	assert(mover != null, "PointClickMoveInput needs the mover property set.")
	for action: StringName in [move_action, camera_steer_action, move_forward_action, move_back_action,
			move_left_action, move_right_action]:
		if action != &"" and not InputMap.has_action(action):
			push_error("PointClickMoveInput: input action \"%s\" is missing in Project Settings > Input Map." % action)


func _input(event: InputEvent) -> void:
	# Several motions may arrive before the frame. The aim is in viewport coordinates, like event.relative.
	if not Engine.is_editor_hint() and event is InputEventMouseMotion and _has_steering_capture():
		_captured_motion += event.relative


func _unhandled_input(event: InputEvent) -> void:
	if Engine.is_editor_hint():
		return
	# Only the press: the release is checked by polling in _physics_process, because the UI may intercept it, and then
	# the character would run after the cursor forever.
	if not _has_action(move_action) or not event.is_action_pressed(move_action):
		return
	if not _is_camera_steer_pressed() and click_filter.is_valid():
		var press_event := event as InputEventMouse
		var press_position := press_event.position if press_event != null and not _is_cursor_captured() else _cursor
		if bool(click_filter.call(press_position)):
			get_viewport().set_input_as_handled()
			return
	_held = true
	# A release and this press may both have come between two ticks: the polled release was never seen.
	_end_hold()
	_click_point = null
	_course = Vector3.ZERO
	_looking = false
	_look_point = null
	_reveal_pending = false
	if _is_camera_steer_pressed():
		# The camera button is already held: run after the camera right away, without clicking a point.
		_click_pending = false
		_held_time = hold_delay
	else:
		# Aim the click exactly where the mouse was at the moment of the press. With a captured cursor, the event
		# carries the center of the window, so in that case use the last cursor position before the capture.
		var mouse_event := event as InputEventMouse
		_click_position = mouse_event.position if mouse_event != null and not _is_cursor_captured() else _cursor
		_click_pending = true
		_held_time = 0.0
		_set_hold_pending(true)
	get_viewport().set_input_as_handled()
	_tell_hold_steer()


func _notification(what: int) -> void:
	if Engine.is_editor_hint():
		return
	if what in [NOTIFICATION_WM_WINDOW_FOCUS_OUT, NOTIFICATION_APPLICATION_FOCUS_OUT]:
		# Release without warping into another window. The button-up may never reach us.
		_show_cursor()
		cancel()
	elif what in [NOTIFICATION_PAUSED, NOTIFICATION_EXIT_TREE, NOTIFICATION_DISABLED]:
		_show_cursor(what != NOTIFICATION_EXIT_TREE)
		_reveal_pending = false


func _process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	_follow_mouse(delta)
	_sync_held_cursor()
	_tell_hold_steer()


## The frame's work with the mouse: the cursor's visibility, looking around, the aim kept over its ground spot and the
## cursor taking the run over.
func _follow_mouse(delta: float) -> void:
	_update_cursor_visibility()
	_update_looking()
	var motion := _captured_motion
	_captured_motion = Vector2.ZERO
	if (_looking or _reveal_pending) and keep_aim_on_camera_turn:
		_carry_aim()
		return
	var captured := _has_steering_capture()
	if _is_cursor_captured() and not captured:
		# The camera is being rotated: the cursor is captured and sits in the center of the window. Afterwards the
		# camera returns it where it was, and the aim starts anew from _cursor.
		_has_aim = false
		return
	var mouse := get_viewport().get_mouse_position()
	var on_course := _held and _course != Vector3.ZERO and not _is_camera_steer_pressed()
	if on_course and _course_age == 0.0:
		_aim_ahead(mouse)
		mouse = get_viewport().get_mouse_position()
	var moved := motion if captured else _mouse_moved(mouse)
	# Only a hold keeps the aim. A press that may still be a click leaves the cursor where the mouse puts it, also while
	# the camera turns on its own: a click must not move the cursor under the player's hand. The hold aims from where
	# the cursor is when it starts.
	if _holding and keep_aim_on_camera_turn:
		_keep_aim(mouse, moved)
	else:
		_cursor = _clamp_to_window(_cursor + moved) if captured else mouse
		_late_until_msec = 0
		_has_aim = false
	if on_course or (_look_point != null and not _looking):
		_course_age += delta
		if _course_age > cursor_takeover_delay:
			_course_drift += moved
			if _course_drift.length() > _CURSOR_TAKEOVER_DISTANCE:
				# The player steers with the mouse again: the cursor takes the run over.
				_course = Vector3.ZERO
				_look_point = null


func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	if _click_pending:
		# Take the point right away (the camera and the character are still where they were at the press), but run
		# there on release.
		_click_pending = false
		_click_point = _pick_point(_click_position, false)

	# Before the hold is updated: the camera button pressed in the same tick as the press becomes a hold steers the run.
	_update_looking()
	var was_holding := _holding
	if _held:
		_update_hold(delta)
	if _holding:
		_keys_steering = false
		_steer_while_held()
	else:
		# The mouse button was released in this tick: the keys with RMB pick up the run immediately, without stopping.
		_steer_by_keys(was_holding)
	_tell_hold_steer()


## The cursor is hidden while running with the button held ([member hide_cursor_while_held]).
func is_cursor_hidden() -> bool:
	return _system_cursor_hidden and hide_cursor_while_held


func _needs_system_cursor_hidden() -> bool:
	if not _holding:
		return false
	if hide_cursor_while_held:
		return true
	if _hidden_mouse_mode != Input.MOUSE_MODE_CAPTURED or not held_cursor_bounds.is_valid():
		return false
	_cursor_bounds = held_cursor_bounds.call()
	return _cursor_bounds.has_area()


func _sync_held_cursor() -> void:
	var draw := not hide_cursor_while_held and _has_steering_capture()
	if draw or _drawing_cursor:
		_drawing_cursor = draw
		held_cursor_changed.emit(_cursor, draw)


## Take the captured mouse when camera rotation ends, either to resume steering or to reveal the cursor at the aim.
## If rotation began first, [param origin] is the last position before the camera captured the mouse.
func take_mouse_capture(origin: Vector2) -> bool:
	if _hidden_mouse_mode != Input.MOUSE_MODE_CAPTURED:
		return false
	if _reveal_pending:
		# LMB was released first. Let _show_cursor() restore the aim without flashing the window center.
		_reveal_pending = false
	elif not _needs_system_cursor_hidden():
		return false
	elif not _system_cursor_hidden:
		_cursor = _clamp_to_window(origin)
	_system_cursor_hidden = true
	return true


## The button is currently held past [member hold_delay] (between [signal hold_started] and [signal hold_ended]).
func is_holding() -> bool:
	return _holding


## What steers the held run now, as of the component's last frame or tick; [constant HoldSteer.NONE] without a hold.
## The run itself is steered by this answer ([method _steer_while_held]), so the two always agree.
func get_hold_steer() -> HoldSteer:
	if not _holding:
		return HoldSteer.NONE
	if _looking:
		return HoldSteer.LOOK_AROUND
	# The camera button as last read (in this tick before the run is steered), or the course it left.
	if _camera_was_pressed or _course != Vector3.ZERO:
		return HoldSteer.CAMERA
	return HoldSteer.CURSOR


## Forget the press under way: a click not yet released does not run to its point, and a run that the held button or
## the keys with [member camera_steer_action] drive stops smoothly, also in [constant HoldMode.FOLLOW_POINT] mode (it
## does not run on to the last point). A hidden cursor appears where the aim was. A button that stays held counts only
## from its next press; the keys with the camera button are read every tick and walk again at once. For example, before
## the character is put elsewhere or when the controls are taken away. A run to a
## clicked point is the mover's and goes on: [method NavigationMover.halt] stops it too.
func cancel() -> void:
	var driving := _holding or _keys_steering
	_held = false
	_click_pending = false
	_click_point = null
	_course = Vector3.ZERO
	_looking = false
	_look_point = null
	_has_aim = false
	_keys_steering = false
	_set_hold_pending(false)
	if driving:
		mover.stop()
	# A cursor that the camera holds now comes back where the camera puts it.
	_reveal_pending = false
	_show_cursor(true)
	_end_hold()
	_tell_hold_steer()


## The button is held: released means a click or the end of a hold; held longer than [member hold_delay] means a hold.
func _update_hold(delta: float) -> void:
	if not _is_pressed(move_action):
		_release()
		return
	_held_time += delta
	if _held_time >= hold_delay and not _holding:
		_holding = true
		_click_point = null
		_set_hold_pending(false)
		hold_started.emit()
		run_requested.emit()


## Steers the run by what [method get_hold_steer] tells, so a listener of [signal hold_steer_changed] sees the same.
func _steer_while_held() -> void:
	var camera_steers := get_hold_steer() == HoldSteer.CAMERA
	if camera_steers and _camera_was_pressed:
		var strafe := 0.0
		if keys_with_camera_steer != KeysMode.OFF:
			strafe = _get_strength(move_right_action) - _get_strength(move_left_action)
		var facing := _camera_relative(1.0, 0.0) if keys_with_camera_steer == KeysMode.SIDESTEP else Vector3.ZERO
		var direction := _camera_relative(1.0, strafe)
		_steer(direction, facing)
		if keep_camera_course:
			_course = direction
			_course_facing = facing
			_course_age = 0.0
			_course_drift = Vector2.ZERO
	elif camera_steers:
		# The camera button has been released: keep its course until the mouse moves (see _follow_mouse()).
		_steer(_course, _course_facing)
	elif hold_mode == HoldMode.STEER:
		_steer(_get_cursor_direction())
	else:
		var aimed: Variant = _get_aimed_point()
		if aimed != null:
			mover.move_to(aimed)


## The keys with RMB held: walk relative to the camera. When they are released, stop, but only if we were driving: RMB
## alone (to rotate the camera) does not affect a run to a clicked point. [param after_hold]: a hold ended in this tick,
## and the keys only carry its run on.
func _steer_by_keys(after_hold: bool) -> void:
	var keys := _get_keys()
	if keys != Vector2.ZERO:
		if not _keys_steering and not after_hold:
			run_requested.emit()
		_keys_steering = true
		var direction := _camera_relative(keys.y, keys.x)
		# Sideways: face forward, away from the camera (and then backward is back first); with turning: face the
		# direction of movement.
		var facing := _camera_relative(1.0, 0.0) if keys_with_camera == KeysMode.SIDESTEP else Vector3.ZERO
		mover.steer(direction, facing)
	elif _keys_steering:
		_keys_steering = false
		mover.stop()


## The keys with RMB: x is right, y is forward; [constant Vector2.ZERO] if they are not being used to walk now.
func _get_keys() -> Vector2:
	if keys_with_camera == KeysMode.OFF or not _is_camera_steer_pressed():
		return Vector2.ZERO
	for action: StringName in [move_left_action, move_right_action, move_back_action, move_forward_action]:
		if not _has_action(action):
			# Without some of the keys the others still walk.
			return Vector2(_get_strength(move_right_action) - _get_strength(move_left_action),
					_get_strength(move_forward_action) - _get_strength(move_back_action)).limit_length(1.0)
	return Input.get_vector(move_left_action, move_right_action, move_back_action, move_forward_action)


func _release() -> void:
	_held = false
	_course = Vector3.ZERO
	_looking = false
	_look_point = null
	_set_hold_pending(false)
	if not _holding:
		_run_to_click_point()
		return
	_end_hold()
	# A run in a direction has nowhere to "run to": stop. A run to a point continues to it, unless asked otherwise.
	if stop_on_release or not mover.has_destination():
		mover.stop()
	else:
		destination_picked.emit(mover.get_destination())


## Ends a hold under way with [signal hold_ended]: every way out of a hold goes here, so each [signal hold_started] gets
## its [signal hold_ended].
func _end_hold() -> void:
	if not _holding:
		return
	_holding = false
	hold_ended.emit()


## [signal hold_steer_changed] if [method get_hold_steer] tells something else than last time. Called at the end of
## every frame, tick and call that can change it, after its other signals.
func _tell_hold_steer() -> void:
	var steer := get_hold_steer()
	if steer != _told_hold_steer:
		_told_hold_steer = steer
		hold_steer_changed.emit(steer)


## A short click: run to where the press was.
func _run_to_click_point() -> void:
	if _click_point == null:
		return
	var point: Vector3 = _click_point
	_click_point = null
	var before: Variant = mover.get_destination() if mover.has_destination() else null
	mover.move_to(point)
	# A click at the point the character is already running to changes nothing (NavigationMover.retarget_tolerance).
	if before == null or mover.get_destination() != before:
		run_requested.emit()
	destination_picked.emit(point)


## The cursor stays over the same ground point (relative to the character's feet) however the camera moves, and mouse
## movement moves it as usual. A hidden system cursor only moves to the aim when it is shown again.
func _keep_aim(mouse: Vector2, moved: Vector2) -> void:
	var view := _get_camera()
	if view == null:
		_cursor = _clamp_to_window(_cursor + moved)
		return
	# The feet are where the camera sees them: the camera is placed by the interpolated position.
	var feet := mover.get_body().get_global_transform_interpolated().origin
	# Without an aim (the hold has just started, the camera has just been rotated, the cursor is above the horizon) the
	# cursor moves on the screen.
	var cursor := _cursor + moved
	if _has_aim and not view.is_position_behind(feet + _aim_offset):
		# Where the aim ended up on the screen after the camera moved, plus the mouse movement during the frame.
		cursor = view.unproject_position(feet + _aim_offset) + moved
	cursor = _clamp_to_window(cursor)
	if _is_cursor_confined():
		# The hidden system cursor only measures the mouse movement: keep it away from the window edges, where it would
		# stop or leave the window.
		if not get_viewport().get_visible_rect().grow(-_EDGE_MARGIN).has_point(_mouse_seen):
			_recenter_system_cursor()
	# Do not move it by less than a pixel: the system cursor sits on whole window pixels.
	elif not _is_cursor_captured() and cursor.distance_to(mouse) > 1.0:
		get_viewport().warp_mouse(cursor)
		# Warping rounds to a window pixel (and where it is not supported, the cursor does not move); from now on,
		# count as mouse movement only what moved after the warp.
		_mouse_seen = get_viewport().get_mouse_position()
	_cursor = cursor
	var aim: Variant = _ground_point(cursor, feet.y)
	_has_aim = aim != null
	if _has_aim:
		_aim_offset = (aim as Vector3) - feet


## [member keep_camera_course]: the camera button has just been released, and the cursor is put ahead of the character
## along the course. It is still where it was before the camera was rotated, and when it takes the run over, the
## character would turn toward a spot the player no longer means.
func _aim_ahead(mouse: Vector2) -> void:
	_aim_offset = _course * _AIM_AHEAD
	_has_aim = true
	_mouse_seen = mouse
	if keep_aim_on_camera_turn:
		# _keep_aim() puts the cursor there in this frame.
		return
	var view := _get_camera()
	if view == null:
		return
	var feet := mover.get_body().get_global_transform_interpolated().origin
	_cursor = _clamp_to_window(view.unproject_position(feet + _aim_offset))
	if not _is_cursor_captured():
		get_viewport().warp_mouse(_cursor)
		_mouse_seen = get_viewport().get_mouse_position()


## [member look_around_while_held]: catches the press of the camera button while the hold runs after the cursor (not on
## the camera's course: then the button steers the run again) and its release. Called every frame and every tick, so
## that the press is caught by whichever comes first: in a frame without a tick the aim would otherwise be lost.
func _update_looking() -> void:
	var pressed := _is_camera_steer_pressed()
	if pressed and not _camera_was_pressed and look_around_while_held and _holding and _course == Vector3.ZERO:
		_looking = true
		_keep_look_point()
	elif not pressed and _looking:
		_looking = false
		_end_look()
	_camera_was_pressed = pressed


## [member look_around_while_held] in the [constant HoldMode.FOLLOW_POINT] mode with [member keep_aim_on_camera_turn]:
## the point the run goes to now stays where it is relative to the character's feet. The point under the cursor
## changes as the camera turns, even with the cursor over the same ground spot: from another side the ray from the
## camera may hit a slope or a platform in front of it. With no point (the character has arrived), the run is left as
## it is.
func _keep_look_point() -> void:
	_look_point = null
	if hold_mode == HoldMode.FOLLOW_POINT and keep_aim_on_camera_turn and mover.has_destination():
		_look_point = mover.get_destination() - mover.get_body().global_position


## [member look_around_while_held] with [member keep_aim_on_camera_turn]: while the camera is turned to look around, the
## aim stays over its ground spot (relative to the character's feet), and the cursor follows it on the screen: the
## mouse turns only the camera. Also after the hold has ended this way, until the cursor is shown.
func _carry_aim() -> void:
	if not _is_cursor_captured():
		# Where the camera does not capture the cursor, it moves with the mouse too: that is not aiming.
		_mouse_seen = get_viewport().get_mouse_position()
	var view := _get_camera()
	if view == null:
		return
	if not _has_aim:
		# There was no aim (the cursor above the horizon): aim ahead along the run.
		_aim_offset = mover.get_heading() * _AIM_AHEAD
		_has_aim = true
	var aim := mover.get_body().get_global_transform_interpolated().origin + _aim_offset
	if _is_on_screen(view, aim):
		_cursor = view.unproject_position(aim)


## [member look_around_while_held]: the camera button is released after looking around, and the mouse steers on from the
## aim. In the [constant HoldMode.FOLLOW_POINT] mode the aim goes under the point the run goes to, as the camera now
## sees it, so that the cursor picks that point again when it takes over. An aim off the screen would stop the cursor
## at the window edge and turn the run toward it, so it comes closer along the same direction.
func _end_look() -> void:
	# The cursor takes the run over from the point (_look_point) after cursor_takeover_delay, counted from now.
	_course_age = 0.0
	_course_drift = Vector2.ZERO
	var view := _get_camera()
	if view == null or not (keep_aim_on_camera_turn and _has_aim):
		return
	var feet := mover.get_body().get_global_transform_interpolated().origin
	if _look_point != null and not view.is_position_behind(feet + (_look_point as Vector3)):
		var under: Variant = _ground_point(view.unproject_position(feet + (_look_point as Vector3)), feet.y)
		if under != null:
			_aim_offset = (under as Vector3) - feet
	var direction := _flat(_aim_offset).normalized()
	var distance := _flat(_aim_offset).length()
	while not _is_on_screen(view, feet + direction * distance) and distance > maxf(steer_dead_zone, 0.1):
		distance = minf(distance * 0.5, _AIM_AHEAD)
	_aim_offset = direction * distance
	# A tick may come before the next frame puts the cursor there.
	if not view.is_position_behind(feet + _aim_offset):
		_cursor = _clamp_to_window(view.unproject_position(feet + _aim_offset))


## Looking around with the aim kept over its ground spot ([member look_around_while_held],
## [member keep_aim_on_camera_turn]).
func _is_looking_with_aim() -> bool:
	return _looking and keep_aim_on_camera_turn and _has_aim


## The mouse movement since the previous frame. After [method _recenter_system_cursor], a position closer to where the
## system cursor was before the move is a late one. Its movement is not counted: the move puts the cursor in the center
## anyway, and that movement is lost; counted, it would turn the aim there and back.
func _mouse_moved(mouse: Vector2) -> Vector2:
	if Time.get_ticks_msec() < _late_until_msec and mouse.distance_to(_late_position) < mouse.distance_to(_mouse_seen):
		_late_position = mouse
		return Vector2.ZERO
	var moved := mouse - _mouse_seen
	_mouse_seen = mouse
	return moved


## The hidden system cursor goes to the center of the window, as far from its edges as possible.
func _recenter_system_cursor() -> void:
	_late_position = _mouse_seen
	_late_until_msec = Time.get_ticks_msec() + _LATE_POSITIONS_MSEC
	get_viewport().warp_mouse((get_viewport().get_visible_rect().size / 2.0).floor())
	_mouse_seen = get_viewport().get_mouse_position()


## A confined pointer still moves inside the window. A captured one stays at the center.
func _is_cursor_confined() -> bool:
	return _system_cursor_hidden and Input.mouse_mode == Input.MOUSE_MODE_CONFINED_HIDDEN


## Both steering and camera gestures can use capture. Only the owner may consume motion or release the mouse.
func _has_steering_capture() -> bool:
	if not _system_cursor_hidden or _hidden_mouse_mode != Input.MOUSE_MODE_CAPTURED or not _is_cursor_captured():
		return false
	if camera_capture_check.is_valid():
		return not bool(camera_capture_check.call())
	return not _is_camera_steer_pressed()


## Only take a free pointer. Camera rotation hands capture back via [method take_mouse_capture].
func _update_cursor_visibility() -> void:
	if not _needs_system_cursor_hidden():
		if _system_cursor_hidden and _is_cursor_captured() and not _has_steering_capture() and keep_aim_on_camera_turn:
			# The camera holds the cursor (looking around): it appears when the camera lets it go.
			_reveal_pending = true
		_show_cursor(true)
	elif Input.mouse_mode == Input.MOUSE_MODE_VISIBLE:
		# Save the free pointer position before capture moves it to the center.
		if _hidden_mouse_mode == Input.MOUSE_MODE_CAPTURED and not _system_cursor_hidden:
			_cursor = _clamp_to_window(get_viewport().get_mouse_position())
		_system_cursor_hidden = true
		Input.mouse_mode = _hidden_mouse_mode
	if _reveal_pending and not _is_cursor_captured():
		_reveal_pending = false
		get_viewport().warp_mouse(_cursor)


func _show_cursor(restore_aim := false) -> void:
	if not _system_cursor_hidden:
		return
	var captured := _has_steering_capture()
	var owns_mouse := captured or _is_cursor_confined()
	_system_cursor_hidden = false
	_sync_held_cursor()
	_captured_motion = Vector2.ZERO
	# If both buttons were released together, the camera may already have freed the mouse.
	if restore_aim and (owns_mouse or Input.mouse_mode == Input.MOUSE_MODE_VISIBLE):
		# macOS ignores warps while captured. Keep the cursor invisible until it reaches the aim.
		if captured:
			Input.mouse_mode = Input.MOUSE_MODE_HIDDEN
		get_viewport().warp_mouse(_cursor)
	if owns_mouse:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _set_hold_pending(pending: bool) -> void:
	if pending != _hold_pending:
		_hold_pending = pending
		hold_pending_changed.emit(pending)


func _steer(direction: Vector3, facing := Vector3.ZERO) -> void:
	if direction != Vector3.ZERO:
		mover.steer(direction, facing)


## A horizontal direction relative to the camera: [param forward] is forward, where it looks, and [param right] is to
## the right. The length is 1 for any shares: diagonally is not faster than straight.
func _camera_relative(forward: float, right: float) -> Vector3:
	var view := _get_camera()
	if view == null:
		return Vector3.ZERO
	var basis := view.global_basis
	return (_flat(-basis.z).normalized() * forward + _flat(basis.x).normalized() * right).normalized()


## Where the cursor points from the character, horizontally; [constant Vector3.ZERO] if the cursor is right at the
## character. The ray is intersected with a horizontal plane at feet height, not with the geometry: this way the
## direction does not jump when the cursor moves from the ground onto an obstacle and back.
func _get_cursor_direction() -> Vector3:
	var view := _get_camera()
	if view == null:
		return Vector3.ZERO
	if _is_looking_with_aim():
		# Looking around: the aim may be off the screen, where the cursor cannot follow it.
		var aimed := _flat(_aim_offset)
		return aimed.normalized() if aimed.length() >= steer_dead_zone else Vector3.ZERO
	var feet := mover.get_body().global_position
	var hit: Variant = _ground_point(_cursor, feet.y)
	if hit == null:
		# The cursor is above the horizon: run in the direction the ray goes.
		return _flat(view.project_ray_normal(_cursor)).normalized()
	var offset := _flat((hit as Vector3) - feet)
	return offset.normalized() if offset.length() >= steer_dead_zone else Vector3.ZERO


## Where the hold runs in the [constant HoldMode.FOLLOW_POINT] mode: the ground under the cursor, or, while looking
## around and after it until the mouse moves, the point it went to ([method _keep_look_point]); [code]null[/code] while
## looking around without such a point.
func _get_aimed_point() -> Variant:
	if _look_point != null:
		return mover.get_body().global_position + (_look_point as Vector3)
	if _looking and keep_aim_on_camera_turn:
		return null
	return _pick_point(_cursor, true)


## [param point] is in front of the camera and inside the window, away from its edges.
func _is_on_screen(view: Camera3D, point: Vector3) -> bool:
	if view.is_position_behind(point):
		return false
	return get_viewport().get_visible_rect().grow(-_EDGE_MARGIN).has_point(view.unproject_position(point))


## Where the ray from the camera through [param screen_position] intersects the horizontal plane at height
## [param height]; [code]null[/code] if the ray is above the horizon.
func _ground_point(screen_position: Vector2, height: float) -> Variant:
	var view := _get_camera()
	return Plane(Vector3.UP, height).intersects_ray(
			view.project_ray_origin(screen_position), view.project_ray_normal(screen_position))


## The world point under [param screen_position], or [code]null[/code] if there is nothing under the cursor.
## With [param allow_horizon], a ray into the sky is intersected with the horizontal plane at the character's height.
func _pick_point(screen_position: Vector2, allow_horizon: bool) -> Variant:
	var view := _get_camera()
	if view == null:
		return null
	var origin := view.project_ray_origin(screen_position)
	var direction := view.project_ray_normal(screen_position)
	var query := PhysicsRayQueryParameters3D.create(origin, origin + direction * ray_length, ground_mask)
	var hit := view.get_world_3d().direct_space_state.intersect_ray(query)
	if not hit.is_empty():
		return hit.position
	if allow_horizon:
		return _ground_point(screen_position, mover.get_body().global_position.y)
	return null


func _clamp_to_window(screen_position: Vector2) -> Vector2:
	if not hide_cursor_while_held and _system_cursor_hidden and _cursor_bounds.has_area():
		return screen_position.clamp(_cursor_bounds.position, _cursor_bounds.end)
	return screen_position.clamp(Vector2.ZERO, get_viewport().get_visible_rect().size - Vector2.ONE)


func _get_camera() -> Camera3D:
	return camera if camera != null else get_viewport().get_camera_3d()


func _is_camera_steer_pressed() -> bool:
	return _is_pressed(camera_steer_action)


## Whether [param action] is set and in the Input Map. A missing action is reported once at the start and then not
## read: the engine would report it again at every read.
static func _has_action(action: StringName) -> bool:
	return action != &"" and InputMap.has_action(action)


static func _is_pressed(action: StringName) -> bool:
	return _has_action(action) and Input.is_action_pressed(action)


static func _get_strength(action: StringName) -> float:
	return Input.get_action_strength(action) if _has_action(action) else 0.0


func _is_cursor_captured() -> bool:
	return Input.mouse_mode == Input.MOUSE_MODE_CAPTURED


static func _flat(vector: Vector3) -> Vector3:
	return Vector3(vector.x, 0.0, vector.z)


func _get_configuration_warnings() -> PackedStringArray:
	var warnings := PackedStringArray()
	if mover == null:
		warnings.append("Assign Mover in the Inspector.")
	# Project settings, not InputMap: in the editor InputMap holds only the editor's own actions.
	for action: StringName in [move_action, camera_steer_action, move_forward_action, move_back_action,
			move_left_action, move_right_action]:
		if action != &"" and not ProjectSettings.has_setting("input/" + action):
			warnings.append("Add input action '%s' in Project Settings > Input Map." % action)
	return warnings
