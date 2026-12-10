class_name LoadingScreen
extends CanvasLayer
## The screen over the whole game while [LevelHost] changes the level: the last frame of the game, blurred, darkened and
## slowly coming closer; the name of the place, a bar of how far the loading has got, and tips that change every few
## seconds. It comes and goes smoothly, by real time whatever [member Engine.time_scale] is, and while it is up no input
## event reaches the game ([Input] still tells which keys are held), except what goes to the controls let through
## ([method let_input_through]).
##
## [method open] and [method close] start the work and return at once; the screen tells how far it has got:
## [method is_covering] once the game is covered ([signal covered]), [method is_open] until it has gone again
## ([signal gone]). A screen that overrides them keeps to this: [LevelHost] waits by these two methods.
##
## The look is in the theme of the screen's root ([code]loading_screen_theme.tres[/code]): the title
## ([code]LoadingTitle[/code]), the bar ([code]LoadingBar[/code]) and the tip ([code]LoadingTip[/code]). A game with a
## look of its own gives the root its own theme, or makes its own screen from a copy of
## [code]loading_screen.tscn[/code]: the nodes may move and change, but the script needs the [Control] [code]Root[/code]
## and, by unique name, the [TextureRect] [code]Background[/code], the [Label]s [code]Title[/code] and [code]Tip[/code]
## and the [ProgressBar] [code]Bar[/code].

## The screen covers the game: what [method open] started is done.
signal covered
## The screen has gone, and the game is seen again: what [method close] started is done.
signal gone

## Where the screen is.
enum _State {
	## Not shown.
	HIDDEN,
	## Waits for a frame drawn without what was hidden for the screen, to take it as the background.
	CAPTURING,
	## Comes over the game.
	COMING,
	## Covers the game.
	SHOWN,
	## Asked to go: the bar catches up with the progress first.
	CATCHING_UP,
	## Goes away.
	GOING,
}

# How many frames after the opening the last frame of the game is taken: what was hidden when the screen was asked to
# open leaves the picture in the next frame drawn.
const _CAPTURE_FRAMES := 2

## Tips shown one after another, in a random order; each is translated as the screen translates its texts (with its
## translation disabled, as written), then passed through [member tip_format].
@export var tips: PackedStringArray

## How long each tip stays.
@export_range(1.0, 30.0, 0.5, "suffix:s") var tip_time := 6.0

## How long the screen takes to come and to go.
@export_range(0.0, 2.0, 0.05, "suffix:s") var fade_time := 0.35

## How much closer the background comes while the screen is up, as a share of its size, over [member zoom_time].
@export_range(0.0, 0.5, 0.01) var zoom := 0.06

## How long the background takes to come [member zoom] closer.
@export_range(1.0, 60.0, 0.5, "suffix:s") var zoom_time := 12.0

## Optional formatter that accepts a translated tip and returns the text to show. Use it to expand input binding
## names or other placeholders. With no formatter, the screen shows the translated text as is.
var tip_format: Callable

var _state := _State.HIDDEN
# The process frame from which the background may be taken.
var _capture_frame := 0
# A host change owns the screen by identity, independently of overridden opening and closing methods.
var _owner: RefCounted
var _closing_owner: RefCounted
var _claimed_open := false
var _claimed_close := false
# The progress set and the part of the bar filled; the bar catches up with the progress, never ahead of it.
var _target := 0.0
var _shown := 0.0
var _tip_index := -1
var _tip_left := 0.0
var _fade_tween: Tween
var _zoom_tween: Tween
# When the last frame began, by the clock: the step of a frame while the game time stands still.
var _frame_usec := 0
# The controls that input goes to while the screen is up, and the mouse buttons pressed on one of them: their release
# and the motion meanwhile go through wherever they happen, so that the control does not stay held.
var _passing: Array = []
var _buttons_through := 0

@onready var _root: Control = $Root
@onready var _background: TextureRect = %Background
@onready var _title: Label = %Title
@onready var _bar: ProgressBar = %Bar
@onready var _tip: Label = %Tip


func _init() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS


func _ready() -> void:
	visible = false
	_root.modulate.a = 0.0
	# The tip is translated before tip_format, not after it.
	_tip.auto_translate_mode = AUTO_TRANSLATE_MODE_DISABLED
	set_process(false)
	set_process_input(false)


func _exit_tree() -> void:
	_hide()
	_claimed_open = false
	_claimed_close = false


## Start covering the game: the screen takes its last frame a couple of frames later (hide beforehand what should not
## be in the picture), then comes up over it with the name of the place [param title], which is translated. On a
## screen that is up or going, the picture stays and the screen comes back from where it is. Returns at once:
## [method is_covering] and [signal covered] tell when the game is covered.
func open(title: String) -> void:
	if not _claimed_open:
		_owner = null
		_closing_owner = null
	_claimed_open = false
	_claimed_close = false
	_kill_fade()
	_title.text = title
	_title.visible = not title.is_empty()
	_target = 0.0
	_shown = 0.0
	_bar.value = 0.0
	_show_tip(false)
	# From now on: the frame is taken a couple of frames later, and the game must not move meanwhile.
	set_process_input(true)
	set_process(true)
	if _state == _State.HIDDEN or _state == _State.CAPTURING:
		_state = _State.CAPTURING
		_capture_frame = Engine.get_process_frames() + _CAPTURE_FRAMES
		return
	_come()


## Set how far the loading has got, from 0 to 1. The bar never goes back: a smaller value than before is ignored (the
## progress of a load can drop when the loader finds more files to load).
func set_progress(value: float) -> void:
	_target = maxf(_target, clampf(value, 0.0, 1.0))


## Start going away: when the bar has caught up with the progress, the screen fades out. Returns at once:
## [method is_open] and [signal gone] tell when the game is seen again.
func close() -> void:
	if not _claimed_close:
		_owner = null
		_closing_owner = null
	_claimed_open = false
	_claimed_close = false
	match _state:
		_State.CAPTURING:
			# Nothing has been shown yet.
			_hide()
			gone.emit()
		_State.COMING, _State.SHOWN:
			_kill_fade()
			_state = _State.CATCHING_UP
			if _shown >= _target:
				_go()


## Let input through to [param control] while the screen is up: a mouse event over it, and any other event while the
## focus is in it, go on to the interface ([method stop_letting_through] ends this). An overlay that must work during a
## load uses it: a lost connection, for example. Such an event also reaches the [method Node._input] of the nodes
## before the screen in the tree (the game takes its controls away while the level changes); what the interface leaves
## of it, the screen stops in its own shortcut and unhandled input, before those nodes get it.
func let_input_through(control: Control) -> void:
	if control != null and not control in _passing:
		_passing.append(control)


## Stop letting input through to [param control] ([method let_input_through]).
func stop_letting_through(control: Control) -> void:
	_passing.erase(control)


## Claims the next opening for one host change, superseding earlier default screen work.
func _claim(token: RefCounted) -> void:
	_owner = token
	_closing_owner = null
	_claimed_open = true
	_claimed_close = false


## Whether a host change still owns this screen's progress and closing operation.
func _is_owned(token: RefCounted) -> bool:
	return _owner == token


## Closes through the public override only while this change still owns the screen.
func _close_owned(token: RefCounted) -> void:
	if _owner != token or _closing_owner == token:
		return
	_closing_owner = token
	_claimed_open = false
	_claimed_close = true
	close()


## Releases a departing host's overlay at once, then closes through the public override, unless that close is under
## way already.
func _cancel_owned(token: RefCounted) -> void:
	if _owner != token:
		return
	var closing := _closing_owner == token
	_hide()
	if not closing:
		_claimed_open = false
		_claimed_close = true
		close()


## The game is covered: the screen is up, and not asked to go.
func is_covering() -> bool:
	return _state == _State.SHOWN


## The screen is up, or coming or going.
func is_open() -> bool:
	return _state != _State.HIDDEN


## How much of the bar is filled now, from 0 to 1.
func get_shown_progress() -> float:
	return _shown


## The tip shown now, as written in [member tips]; empty if there are no tips.
func get_tip() -> String:
	return tips[_tip_index] if _tip_index >= 0 and _tip_index < tips.size() else ""


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		refresh()


## Format the current tip again without changing the tip or restarting its timer or animation.
func refresh() -> void:
	_tip.text = _get_tip_text(get_tip())


func _input(event: InputEvent) -> void:
	# The game gets no input while the screen is up: neither the clicks nor the keys of the interface, except what goes
	# to a control let through.
	if not _goes_through(event):
		get_viewport().set_input_as_handled()


func _shortcut_input(_event: InputEvent) -> void:
	# What a control let through has left of an event goes no further.
	if is_processing_input():
		get_viewport().set_input_as_handled()


func _unhandled_input(_event: InputEvent) -> void:
	if is_processing_input():
		get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	if _state == _State.CAPTURING:
		if Engine.get_process_frames() >= _capture_frame:
			_show_background()
		return
	var step := _get_real_step(delta)
	# Quickly while far behind, at least a little every frame, so that the bar gets to the end.
	_shown = move_toward(_shown, _target, maxf((_target - _shown) * 6.0, 0.5) * step)
	_bar.value = _shown
	if tips.size() > 1:
		_tip_left -= step
		if _tip_left <= 0.0:
			_show_tip(true)
	match _state:
		_State.COMING:
			if _fade_done():
				_state = _State.SHOWN
				covered.emit()
		_State.CATCHING_UP:
			if _shown >= _target:
				_go()
		_State.GOING:
			if _fade_done():
				_hide()
				gone.emit()


## Whether [param event] goes to a control let through ([method let_input_through]).
func _goes_through(event: InputEvent) -> bool:
	var button := event as InputEventMouseButton
	var bit := 1 << button.button_index if button != null else 0
	if button != null and not button.pressed and (_buttons_through & bit) != 0:
		_buttons_through &= ~bit
		return true
	if event is InputEventMouseMotion and _buttons_through != 0:
		return true
	for entry: Variant in _passing:
		if is_instance_valid(entry) and _reaches(entry as Control, event):
			if button != null and button.pressed:
				_buttons_through |= bit
			return true
	return false


## Whether [param event] is for [param control]: a mouse event over it, any other while the focus is in it.
func _reaches(control: Control, event: InputEvent) -> bool:
	if not control.is_visible_in_tree() or control.get_viewport() != get_viewport():
		return false
	if event is InputEventMouse or event is InputEventScreenTouch or event is InputEventScreenDrag \
			or event is InputEventGesture:
		var local := control.make_input_local(event)
		return Rect2(Vector2.ZERO, control.size).has_point(local.get(&"position"))
	var focus := get_viewport().gui_get_focus_owner()
	return focus != null and (focus == control or control.is_ancestor_of(focus))


## The frame to come over is there: the background, then the screen comes up.
func _show_background() -> void:
	_background.texture = _capture()
	visible = true
	_frame_usec = Time.get_ticks_usec()
	_start_zoom()
	_come()


func _come() -> void:
	_state = _State.COMING
	_fade(1.0)
	if _fade_done():
		_state = _State.SHOWN
		covered.emit()


func _go() -> void:
	_state = _State.GOING
	_fade(0.0)
	if _fade_done():
		_hide()
		gone.emit()


## Nothing of the screen is left: not shown, no input taken, the picture let go, and no host owns it.
func _hide() -> void:
	_state = _State.HIDDEN
	visible = false
	set_process(false)
	set_process_input(false)
	_buttons_through = 0
	_kill_fade()
	if _zoom_tween != null:
		_zoom_tween.kill()
	_background.texture = null
	_root.modulate.a = 0.0
	_owner = null
	_closing_owner = null


## The step of the frame without [member Engine.time_scale]: the screen keeps its pace in slow motion, and with the game
## time stopped it goes by the clock.
func _get_real_step(delta: float) -> float:
	var now := Time.get_ticks_usec()
	var step := delta / Engine.time_scale if Engine.time_scale > 0.0 else minf((now - _frame_usec) / 1000000.0, 0.1)
	_frame_usec = now
	return step


## The last frame of the game, small: shrunk eight times it is already soft, and the shader blurs it the rest of the
## way. [code]null[/code] where no window draws: a run without a window, a minimized window.
func _capture() -> Texture2D:
	if not DisplayServer.window_can_draw():
		return null
	var image := get_viewport().get_texture().get_image()
	if image == null or image.is_empty():
		return null
	for halving in 3:
		image.shrink_x2()
	return ImageTexture.create_from_image(image)


## Another tip, not the one just shown; [param animated]: the old one fades out and the new one in.
func _show_tip(animated: bool) -> void:
	_tip_left = tip_time
	_tip.visible = not tips.is_empty()
	if tips.is_empty():
		return
	var index := randi() % tips.size()
	if index == _tip_index:
		index = (index + 1) % tips.size()
	_tip_index = index
	if not animated:
		_tip.text = _get_tip_text(tips[index])
		_tip.modulate.a = 1.0
		return
	var tween := create_tween().set_ignore_time_scale()
	tween.tween_property(_tip, ^"modulate:a", 0.0, 0.25)
	tween.tween_callback(func() -> void: _tip.text = _get_tip_text(tips[_tip_index]))
	tween.tween_property(_tip, ^"modulate:a", 1.0, 0.25)


func _get_tip_text(tip: String) -> String:
	var text := atr(tip)
	return tip_format.call(text) if tip_format.is_valid() else text


func _start_zoom() -> void:
	if _zoom_tween != null:
		_zoom_tween.kill()
	_background.pivot_offset = _background.size / 2.0
	_background.scale = Vector2.ONE
	_zoom_tween = create_tween().set_ignore_time_scale()
	_zoom_tween.tween_property(_background, ^"scale", Vector2.ONE * (1.0 + zoom), zoom_time) \
			.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)


## Fades the screen to [param alpha] over [member fade_time]; at once without one, or if it is there already.
func _fade(alpha: float) -> void:
	_kill_fade()
	if fade_time <= 0.0 or is_equal_approx(_root.modulate.a, alpha):
		_root.modulate.a = alpha
		return
	_fade_tween = create_tween().set_ignore_time_scale()
	_fade_tween.tween_property(_root, ^"modulate:a", alpha, fade_time)


func _fade_done() -> bool:
	return _fade_tween == null or not _fade_tween.is_running()


func _kill_fade() -> void:
	if _fade_tween != null:
		_fade_tween.kill()
		_fade_tween = null
