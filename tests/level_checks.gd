extends "res://tests/check_suite.gd"
## Levels: the meadow's spawn point where the game starts; the teleport pad offers to travel, and walking away hides the
## offer; the key confirms it, with Shift held too, and the change goes behind the loading screen: the name of the
## place, a bar that only grows to the end, at least the shortest time, the game paused and the controls taken away, a
## second request refused, a click and the settings key lost; the old level freed. On the island the hero stands at its
## spawn point facing its way with the camera behind it, runs by a click along the island's navigation, finds a place
## there, keeps its stamina, and the settings still reach it; at the edge, clicks pass the invisible walls and the hero
## does not. A click on the offer brings it back, to the spawn point by the meadow's pad, where the places found before
## stay quiet. A portal added beside the pad, a scene that cannot be a level, a portal that travels by itself with
## nothing to wait for and the navigation ready at once, a change in slow motion, the controls given back as they were,
## and a wrong level file that keeps the level. A set of levels, as a network server holds them, each in a world of its
## own, with a body moved from one to another; free places at a spawn point, and around any point, never inside an area
## that would notice the body; a body standing in a pad. A change held
## once its level is made, a change cancelled at each of its steps, and a control that input reaches through the
## loading screen.

const MEADOW := "res://shared/world/levels/world/world.tscn"
const ISLAND := "res://shared/world/levels/island/island.tscn"

## Supplies an arrival marker for small runtime levels before the ordinary arrival lookup.
class ArrivalHost extends LevelHost:
	## Finds an arrival point, adding one if the fixture level has none.
	func find_spawn_point(spawn_name := &"default", level: Node3D = null) -> SpawnPoint:
		var point := super(spawn_name, level)
		if point == null and level != null:
			point = SpawnPoint.new()
			point.spawn_name = spawn_name
			level.add_child(point)
		return point


## Holds one screen operation until the check releases it, without drawing an interface: until then it neither covers
## the game nor has gone.
class HeldScreen extends LoadingScreen:
	## Releases the operation held by this screen.
	signal released
	## Hold the next opening operation.
	var hold_open := false
	## Hold the next closing operation.
	var hold_close := false
	## An operation is waiting for [signal released].
	var waiting := false
	## The screen is asked to cover the game.
	var shown := false

	func _ready() -> void:
		visible = false
		set_process(false)
		set_process_input(false)

	func open(_title: String) -> void:
		shown = true
		if hold_open:
			hold_open = false
			waiting = true
			await released
			waiting = false

	func close() -> void:
		shown = false
		if hold_close:
			hold_close = false
			waiting = true
			await released
			waiting = false

	func is_covering() -> bool:
		return shown and not waiting

	func is_open() -> bool:
		return shown or waiting


## Tracks the boundaries of the default screen's opening and closing.
class ObservedScreen extends LoadingScreen:
	## Whether the screen is asked to open and does not cover the game yet.
	var opening := false
	## Whether the screen is asked to close and has not gone yet.
	var closing := false

	func _ready() -> void:
		super()
		covered.connect(func() -> void: opening = false)
		gone.connect(func() -> void: closing = false)

	func open(title: String) -> void:
		opening = true
		closing = false
		super(title)

	func close() -> void:
		closing = true
		opening = false
		super()


## Counts the input events that reach the game: first in the tree, it hears them after every other node.
class InputProbe extends Node:
	## The events heard in [method Node._input].
	var seen := 0
	## The events no node and no control took.
	var unhandled := 0

	func _input(_event: InputEvent) -> void:
		seen += 1

	func _unhandled_input(_event: InputEvent) -> void:
		unhandled += 1


## Counts the frames the screen takes, so that a check knows which opening took one.
class CountedCaptureScreen extends LoadingScreen:
	## How many frames the screen has taken.
	var captures := 0

	func _capture() -> Texture2D:
		captures += 1
		return null


## A screen whose public operations can wait independently without calling the base implementation.
class HeldCleanupScreen extends LoadingScreen:
	## Releases an overridden opening operation.
	signal opening_released
	## Releases an overridden closing operation.
	signal closing_released
	## Hold the next opening.
	var hold_open := true
	## Hold the next closing.
	var hold_close := false
	## The number of calls to the public closing override.
	var closes := 0
	## An opening is awaiting its release.
	var opening := false
	## A closing is awaiting its release.
	var closing := false
	## The override currently covers the game.
	var shown := false
	## The latest opening has come up: one held and then superseded does not count when it is released.
	var covering := false
	## An optional synchronous action performed by the closing override.
	var on_close: Callable
	var _opens := 0

	func _ready() -> void:
		visible = false
		set_process(false)
		set_process_input(false)

	func open(_title: String) -> void:
		_opens += 1
		var this_open := _opens
		shown = true
		visible = true
		set_process_input(true)
		if hold_open:
			hold_open = false
			opening = true
			covering = false
			await opening_released
			opening = false
			if this_open == _opens:
				covering = true
			return
		covering = true

	func close() -> void:
		closes += 1
		shown = false
		visible = false
		set_process_input(false)
		if on_close.is_valid():
			on_close.call()
		if hold_close:
			hold_close = false
			closing = true
			await closing_released
			closing = false

	func is_covering() -> bool:
		return shown and covering

	func is_open() -> bool:
		return shown or closing


var _loading: LoadingScreen
var _prompt: ActionPrompt
# The set of levels of the last checks, with the island in it.
var _set: LevelSet


func setup(tree: SceneTree, main: Node3D) -> void:
	super(tree, main)
	_loading = main.get_node("LoadingScreen")
	_prompt = main.get_node("Hud/ActionPrompt")


func _checks() -> Array[Callable]:
	return [
		_check_start,
		_check_prompt,
		_check_travel_by_key,
		_check_island,
		_check_island_edge,
		_check_travel_back_by_click,
		_check_portals_side_by_side,
		_check_failed_change,
		_check_pad_to_nowhere,
		_check_called_off_change,
		_check_unanswered_pad,
		_check_auto_travel,
		_check_slow_motion,
		_check_controls_given_back,
		_check_network_options,
		_check_wrong_level,
		_check_level_set,
		_check_free_places,
		_check_places_around,
		_check_reserved_shapes,
		_check_spawn_parent_basis,
		_check_portal_body,
		_check_freed_while_loading,
		_check_held_change,
		_check_cancelled_changes,
		_check_input_through,
		_check_navigation_wait_cleanup,
		_check_cancelled_deferred_change,
		_check_cancelled_load_ownership,
		_check_reentered_change.bind(MEADOW, true),
		_check_reentered_change.bind(ISLAND, true),
		_check_reentered_change.bind(ISLAND, false),
		_check_signal_cancellation.bind(false),
		_check_signal_cancellation.bind(true),
		_check_warmup_cancellation,
		_check_superseded_screen,
		_check_freed_screen_wait,
		_check_minimum_cancellation,
		_check_portal_cancellation,
		_check_screen_close_reentry,
		_check_screen_departure,
		_check_portal_membership,
		_check_portal_callback_transfer,
		_check_departing_portal_offer,
		_check_retained_loading_screen,
		_check_external_screen_operation,
		_check_external_screen_progress,
		_check_cancelled_screen_capture,
		_check_held_screen_cleanup,
		_check_closing_screen_cleanup,
		_check_cancelled_base_close,
		_check_cancelled_fades,
		_check_freed_frame_wait,
		_check_offtree_change,
		_check_departed_screen,
		_check_replaced_screen_claim,
	]


## Losing an optional screen during either public operation cannot retain the host's request or pause.
func _check_departed_screen() -> void:
	print("\n== optional loading screen departure")
	for scenario: Array in [[false, false, true], [true, false, true], [false, true, true], [true, true, true],
			[false, false, false], [true, false, false]]:
		var during_close: bool = scenario[0]
		var overridden: bool = scenario[1]
		var freed: bool = scenario[2]
		var view := _host_view(ArrivalHost.new())
		var host := view.get_child(0) as LevelHost
		var scene := (load("res://addons/iso_orbit/levels/loading_screen.tscn") as PackedScene).instantiate()
		scene.set_script(HeldCleanupScreen if overridden else ObservedScreen)
		var screen := scene as LoadingScreen
		if overridden:
			screen.set(&"hold_open", not during_close)
			screen.set(&"hold_close", during_close)
		else:
			screen.fade_time = 0.0 if during_close else 1.0
			if during_close:
				host.level_loaded.connect(func(_level: Node3D, _spawn: Node3D) -> void:
					screen.fade_time = 1.0, CONNECT_ONE_SHOT)
		view.add_child(screen)
		host.loading_screen = screen
		var finished: Array[int] = [0]
		host.level_change_finished.connect(func(_level: Node3D) -> void: finished[0] += 1)
		var errors := _error_count()
		var accepted := host.change_level("res://shared/world/props/solid_box.tscn")
		var phase := &"closing" if during_close else &"opening"
		await _host_until(func() -> bool: return bool(screen.get(phase)))
		var reached := bool(screen.get(phase)) and host.is_changing()
		if freed:
			screen.queue_free()
		else:
			view.remove_child(screen)
		await _host_until(func() -> bool: return not host.is_changing())
		_expect(accepted == OK and reached and finished[0] == 1 and not host.is_changing() and not _tree.paused,
				"a freed or retained screen leaves during open or close without retaining its host's change or pause")
		host.loading_screen = null
		var next := host.change_level("res://shared/world/props/barrel/barrel.tscn")
		if next == OK:
			await _host_until(func() -> bool: return not host.is_changing())
		_expect(next == OK and finished[0] == 2 and not host.is_changing() and _error_count() == errors,
				"the surviving host completes another request after losing a default or overridden screen")
		if not freed:
			screen.free()
		view.queue_free()
		await _frames(3)


## A newer claim releases the previous host's held override without letting that host close the new operation.
func _check_replaced_screen_claim() -> void:
	var first_view := _host_view(ArrivalHost.new())
	var second_view := _host_view(ArrivalHost.new())
	var first := first_view.get_child(0) as LevelHost
	var second := second_view.get_child(0) as LevelHost
	var scene := (load("res://addons/iso_orbit/levels/loading_screen.tscn") as PackedScene).instantiate()
	scene.set_script(HeldCleanupScreen)
	var screen := scene as HeldCleanupScreen
	first_view.add_child(screen)
	first.loading_screen = screen
	second.loading_screen = screen
	var completed: Array[int] = [0, 0]
	first.level_change_finished.connect(func(_level: Node3D) -> void: completed[0] += 1)
	second.level_change_finished.connect(func(_level: Node3D) -> void: completed[1] += 1)
	first.change_level("res://shared/world/props/solid_box.tscn")
	await _host_until(func() -> bool: return screen.opening)
	var errors := _error_count()
	second.change_level("res://shared/world/props/barrel/barrel.tscn")
	await _host_until(func() -> bool: return not first.is_changing() and not second.is_changing())
	_expect(completed == [1, 1] and screen.opening and screen.closes == 1 and not screen.shown,
			"a superseded held opening does not block its host or close the newer owner's screen")
	screen.opening_released.emit()
	await _frames(3)
	_expect(completed == [1, 1] and screen.closes == 1 and _error_count() == errors,
			"the late overridden completion cannot finish either request again or close another operation")
	first_view.queue_free()
	second_view.queue_free()
	await _frames(3)


## An accepted request waits for the host's first entry or re-entry; a later departure cancels its queued resume.
func _check_offtree_change() -> void:
	print("\n== accepted level requests outside the tree")
	var first := "res://shared/world/props/solid_box.tscn"
	var second := "res://shared/world/props/barrel/barrel.tscn"
	for variant in 4:
		var view := SubViewport.new()
		view.own_world_3d = true
		_tree.root.add_child(view)
		var host := ArrivalHost.new()
		host.pause_game = false
		host.min_loading_time = 0.0
		host.navigation_timeout = 0.0
		host.warmup_frames = 0
		var initial := Node3D.new()
		host.add_child(initial)
		if variant == 1:
			view.add_child(host)
			view.remove_child(host)
		var started: Array[String] = []
		var finished := [0]
		var ready_at_start := [true]
		host.level_change_started.connect(func(path: String) -> void:
			started.append(path)
			ready_at_start[0] = ready_at_start[0] and host.is_node_ready())
		host.level_change_finished.connect(func(_level: Node3D) -> void: finished[0] += 1)
		var result := host.change_level(first)
		if variant < 2:
			_expect(result == OK and host.is_changing(), "an off-tree host accepts and owns its pending change")
		await _frames(3)
		if variant < 2:
			_expect(host.is_changing() and started.is_empty() and finished[0] == 0,
					"the pending change emits no premature start or completion while its host is absent")
		if variant == 3:
			var errors := _error_count()
			host.free()
			await _frames(2)
			_expect(ResourceLoader.load_threaded_get_status(first) == ResourceLoader.THREAD_LOAD_INVALID_RESOURCE
					and _error_count() == errors, "freeing a host waiting for entry releases its pending load")
			view.free()
			continue
		view.add_child(host)
		if variant == 2:
			view.remove_child(host)
			view.add_child(host)
			result = host.change_level(second)
		await _host_until(func() -> bool: return not host.is_changing())
		var current := host.get_current_level()
		if variant == 2:
			_expect(result == OK and not host.is_changing() and started == [second] and finished[0] == 1
					and current != null and current.scene_file_path == second,
					"departure before the queued resume cancels the old request without reviving it")
		else:
			_expect(not host.is_changing() and ready_at_start[0] and started == [first] and finished[0] == 1
					and current != null and current.scene_file_path == first,
					"entry completes the accepted replacement exactly once")
			result = host.change_level(second)
			_expect(result == OK, "a completed off-tree request leaves the host available for another change")
			if result == OK:
				await _host_until(func() -> bool: return not host.is_changing())
			current = host.get_current_level()
			_expect(not host.is_changing() and started == [first, second] and finished[0] == 2
					and current != null and current.scene_file_path == second,
					"the next ordinary request still completes after the host returns")
		host.free()
		view.free()
		await _frames(2)


## A cancelled host releases its actual surviving screen, even after the exported assignment changes.
func _check_retained_loading_screen() -> void:
	var view := _host_view()
	var host := view.get_child(0) as LevelHost
	host.min_loading_time = 1.0
	var screen := (
			(load("res://addons/iso_orbit/levels/loading_screen.tscn") as PackedScene).instantiate() as LoadingScreen)
	var other := (
			(load("res://addons/iso_orbit/levels/loading_screen.tscn") as PackedScene).instantiate() as LoadingScreen)
	screen.fade_time = 1.0
	other.fade_time = 0.0
	view.add_child(screen)
	view.add_child(other)
	host.loading_screen = screen
	host.change_level(MEADOW)
	await _host_until(func() -> bool: return screen.is_open())
	var was_open := screen.is_open() and screen.is_processing_input()
	await _open_screen(other, "independent")
	host.loading_screen = other
	view.remove_child(host)
	_expect(was_open and not host.is_changing() and not _tree.paused and not screen.is_open()
			and not screen.visible and not screen.is_processing_input(),
			"cancelling a host immediately releases the input and visibility of its surviving loading screen")
	_expect(other.is_open() and other.visible and other.is_processing_input(),
			"cancellation closes the captured screen rather than a later exported assignment")
	await _close_screen(other)
	var errors := _error_count()
	host.free()
	view.queue_free()
	await _frames(3)
	_expect(_error_count() == errors, "freeing a cancelled host inside a frame signal cannot resume its freed instance")


## Immediate deletion inside an emitting frame cannot resume a cancelled host's warmup continuation.
func _check_freed_frame_wait() -> void:
	var view := _host_view()
	var host := view.get_child(0) as LevelHost
	host.warmup_frames = 100
	var loaded := [false]
	host.level_loaded.connect(func(_level: Node3D, _spawn: Node3D) -> void: loaded[0] = true)
	host.change_level(MEADOW)
	await _host_until(func() -> bool: return loaded[0] and not _tree.paused)
	var errors := _error_count()
	view.remove_child(host)
	host.free()
	await _frames(3)
	_expect(loaded[0] and _error_count() == errors,
			"immediate deletion cannot resume a cancelled host's warmup continuation from the frame signal")
	view.queue_free()
	await _frames(2)


## A direct newer opening owns the base screen independently of the older host change.
func _check_external_screen_operation() -> void:
	var view := _host_view()
	var host := view.get_child(0) as LevelHost
	host.min_loading_time = 1.0
	var screen := (
			(load("res://addons/iso_orbit/levels/loading_screen.tscn") as PackedScene).instantiate() as LoadingScreen)
	screen.fade_time = 0.0
	view.add_child(screen)
	host.loading_screen = screen
	host.change_level(MEADOW)
	await _host_until(func() -> bool: return screen.is_open())
	await _open_screen(screen, "newer")
	view.remove_child(host)
	_expect(screen.is_open() and screen.visible and screen.is_processing_input(),
			"an old host's cancellation cannot close a newer independent screen operation")
	await _close_screen(screen)
	var errors := _error_count()
	host.free()
	view.queue_free()
	await _frames(3)
	_expect(_error_count() == errors, "immediate deletion cannot resume a cancelled host's pending frame continuation")


## A host that lost screen ownership cannot overwrite the progress of the newer operation.
func _check_external_screen_progress() -> void:
	var view := _host_view()
	var host := view.get_child(0) as LevelHost
	host.min_loading_time = 1.0
	var screen := (
			(load("res://addons/iso_orbit/levels/loading_screen.tscn") as PackedScene).instantiate() as LoadingScreen)
	screen.fade_time = 0.0
	view.add_child(screen)
	host.loading_screen = screen
	host.change_level(MEADOW)
	await _host_until(func() -> bool: return screen.is_open())
	await _open_screen(screen, "independent")
	await _host_until(func() -> bool: return not host.is_changing())
	_expect(screen.is_open() and screen.visible and screen.get_shown_progress() == 0.0,
			"an older host cannot update or close a newer independent screen operation")
	await _close_screen(screen)
	view.queue_free()
	await _frames(3)


## A host that leaves while its screen waits for the frame to take lets the screen go at once; the cancelled opening
## never takes its frame, and the next request opens the screen on its own.
func _check_cancelled_screen_capture() -> void:
	var view := _host_view()
	var host := view.get_child(0) as LevelHost
	host.min_loading_time = 1.0
	var scene := (load("res://addons/iso_orbit/levels/loading_screen.tscn") as PackedScene).instantiate()
	scene.set_script(CountedCaptureScreen)
	var screen := scene as CountedCaptureScreen
	screen.fade_time = 0.0
	view.add_child(screen)
	host.loading_screen = screen
	host.change_level(MEADOW)
	await _host_until(func() -> bool: return _is_capturing(screen))
	var capturing := _is_capturing(screen)
	view.remove_child(host)
	_expect(capturing and not screen.visible and not screen.is_open() and not screen.is_processing_input(),
			"host departure releases a screen that has not taken its frame yet")
	await _frames(3)
	var left_alone := screen.captures == 0 and not screen.is_open()
	view.add_child(host)
	host.change_level(ISLAND)
	await _host_until(func() -> bool: return screen.captures == 1)
	await _frames(1)
	_expect(left_alone and host.is_changing() and screen.visible and screen.is_processing_input(),
			"the cancelled opening takes no frame, and the new request's screen comes up")
	await _host_until(func() -> bool: return not host.is_changing())
	_expect(host.get_current_level().scene_file_path == ISLAND and not screen.is_open() and screen.captures == 1,
			"the new request still finishes and closes its own screen after the cancelled opening")
	view.queue_free()
	await _frames(3)


## Cancellation closes through the public override immediately, and its callback cannot restart the departing host.
func _check_held_screen_cleanup() -> void:
	var view := _host_view()
	var host := view.get_child(0) as LevelHost
	var scene := (load("res://addons/iso_orbit/levels/loading_screen.tscn") as PackedScene).instantiate()
	scene.set_script(HeldCleanupScreen)
	var screen := scene as HeldCleanupScreen
	view.add_child(screen)
	host.loading_screen = screen
	var attempted: Array[Error] = []
	screen.on_close = func() -> void: attempted.append(host.change_level(ISLAND))
	host.change_level(MEADOW)
	await _host_until(func() -> bool: return screen.opening)
	view.remove_child(host)
	_expect(screen.opening and screen.closes == 1 and not screen.shown and not screen.is_processing_input(),
			"cancellation calls the public closing override without waiting for its held opening")
	_expect(attempted == [ERR_BUSY] and not host.is_changing(),
			"a closing callback cannot start a replacement while its host is leaving")
	screen.on_close = Callable()
	screen.opening_released.emit()
	await _frames(2)
	host.free()
	view.queue_free()
	await _frames(3)


## A normal close already underway is not repeated, and its late cleanup cannot release a new claim.
func _check_closing_screen_cleanup() -> void:
	var view := _host_view()
	var host := view.get_child(0) as LevelHost
	var scene := (load("res://addons/iso_orbit/levels/loading_screen.tscn") as PackedScene).instantiate()
	scene.set_script(HeldCleanupScreen)
	var screen := scene as HeldCleanupScreen
	screen.hold_open = false
	screen.hold_close = true
	view.add_child(screen)
	host.loading_screen = screen
	host.change_level(MEADOW)
	await _host_until(func() -> bool: return screen.closing)
	view.remove_child(host)
	_expect(screen.closing and screen.closes == 1 and not screen.is_processing_input(),
			"cancellation does not dispatch a public close twice while that close is already waiting")
	view.add_child(host)
	host.min_loading_time = 1.0
	host.change_level(ISLAND)
	await _host_until(func() -> bool: return screen.shown)
	screen.closing_released.emit()
	await _frames(2)
	_expect(host.is_changing() and screen.shown and screen.is_processing_input(),
			"a cancelled close's return cannot release a newer screen claim")
	await _host_until(func() -> bool: return not host.is_changing())
	_expect(screen.closes == 2 and not screen.shown and host.get_current_level().scene_file_path == ISLAND,
			"the new claim receives its own single public close")
	view.queue_free()
	await _frames(3)


## Cancellation releases a default close that is already catching up with progress or fading.
func _check_cancelled_base_close() -> void:
	var view := _host_view()
	var host := view.get_child(0) as LevelHost
	var screen := (
			(load("res://addons/iso_orbit/levels/loading_screen.tscn") as PackedScene).instantiate() as LoadingScreen)
	screen.fade_time = 0.0
	view.add_child(screen)
	host.loading_screen = screen
	host.level_loaded.connect(func(_level: Node3D, _spawn: Node3D) -> void: screen.fade_time = 1.0)
	host.change_level(MEADOW)
	await _host_until(func() -> bool:
		return host.get_current_level().scene_file_path == MEADOW and not _tree.paused)
	var was_closing := host.is_changing() and screen.is_open() and screen.is_processing_input()
	view.remove_child(host)
	_expect(was_closing and not screen.is_open() and not screen.visible and not screen.is_processing_input(),
			"a host departure immediately releases its default close already in progress")
	await _frames(3)
	host.free()
	view.queue_free()
	await _frames(3)


## A closing that comes in the middle of the opening's fade, and an opening in the middle of that closing, each take
## the screen from where it is: the last call wins, and covered and gone come only for what got done.
func _check_cancelled_fades() -> void:
	var screen := (
			(load("res://addons/iso_orbit/levels/loading_screen.tscn") as PackedScene).instantiate() as LoadingScreen)
	screen.fade_time = 1.0
	_tree.root.add_child(screen)
	var heard := [0, 0]
	screen.covered.connect(func() -> void: heard[0] += 1)
	screen.gone.connect(func() -> void: heard[1] += 1)
	screen.open("first")
	await _host_until(func() -> bool: return screen.visible)
	await _frames(2)
	screen.close()
	await _frames(2)
	var going := screen.is_open() and not screen.is_covering() and heard == [0, 0]
	screen.fade_time = 0.0
	screen.open("newest")
	await _frames(2)
	_expect(going and heard == [1, 0] and screen.visible and screen.is_covering() and screen.is_processing_input(),
			"an opening in the middle of a closing fade covers the game again, and the screen was never gone")
	await _close_screen(screen)
	_expect(heard == [1, 1] and not screen.visible and not screen.is_processing_input(),
			"the last closing ends with one gone")
	screen.queue_free()
	await _frames(3)


## Moving a portal between levels transfers its host subscriptions; detached signals belong to neither host.
func _check_portal_membership() -> void:
	var views: Array[SubViewport] = [_host_view(), _host_view()]
	var hosts: Array[LevelHost] = [views[0].get_child(0), views[1].get_child(0)]
	var travel := [0, 0]
	var entered := [0, 0]
	var exited := [0, 0]
	for index in 2:
		hosts[index].portals_change_level = false
		hosts[index].portal_travel_requested.connect(func(_portal: LevelPortal) -> void: travel[index] += 1)
		hosts[index].portal_entered.connect(func(_portal: LevelPortal) -> void: entered[index] += 1)
		hosts[index].portal_exited.connect(func(_portal: LevelPortal) -> void: exited[index] += 1)
	var portal := LevelPortal.new()
	hosts[0].get_current_level().add_child(portal)
	portal.reparent(hosts[1].get_current_level())
	portal.travel()
	portal.traveller_entered.emit(_player)
	portal.traveller_exited.emit(_player)
	_expect(travel == [0, 1] and entered == [0, 1] and exited == [0, 1],
			"a moved portal reports travel and travellers only to its current host")
	hosts[1].get_current_level().remove_child(portal)
	portal.travel()
	portal.traveller_entered.emit(_player)
	portal.traveller_exited.emit(_player)
	_expect(travel == [0, 1] and entered == [0, 1] and exited == [0, 1],
			"a detached portal reports no events to its former hosts")
	_expect(portal.travel_requested.get_connections().is_empty()
			and portal.traveller_entered.get_connections().is_empty()
			and portal.traveller_exited.get_connections().is_empty(),
			"a portal departure releases the host's signal connections")
	hosts[0].get_current_level().add_child(portal)
	portal.travel()
	_expect(travel == [1, 1], "a returned portal has exactly one current host connection")
	for view in views:
		view.queue_free()
	await _ticks(2)


## A public travel callback can transfer the portal before its old host's automatic response.
func _check_portal_callback_transfer() -> void:
	var first_view := _host_view()
	var second_view := _host_view()
	var first := first_view.get_child(0) as LevelHost
	var second := second_view.get_child(0) as LevelHost
	var portal := LevelPortal.new()
	portal.target_level = MEADOW
	first.get_current_level().add_child(portal)
	first.portal_travel_requested.connect(func(moved: LevelPortal) -> void:
		moved.reparent(second.get_current_level()))
	portal.travel()
	_expect(not first.is_changing() and portal.get_parent() == second.get_current_level(),
			"an automatic response cannot change the old host after a public callback transfers its portal")
	first_view.queue_free()
	second_view.queue_free()
	await _ticks(2)


## Removing a portal occupied by the actual hero dismisses its offer and releases the host's subscriptions.
func _check_departing_portal_offer() -> void:
	var level := _levels.get_current_level()
	var original := _player.global_position
	await _teleport(Vector3.ZERO)
	var portal := LevelPortal.new()
	portal.title = "Lonely Isle"
	portal.target_level = ISLAND
	portal.collision_layer = 0
	portal.collision_mask = 2
	var shape := CollisionShape3D.new()
	var cylinder := CylinderShape3D.new()
	cylinder.radius = 1.1
	cylinder.height = 2.0
	shape.shape = cylinder
	shape.position = Vector3(0, 1, 0)
	portal.add_child(shape)
	portal.position = level.to_local(_player.global_position)
	level.add_child(portal)
	await _ticks(3)
	var was_offered := _prompt.get_offer() == portal and portal.has_traveller()
	level.remove_child(portal)
	_expect(was_offered and _prompt.get_offer() != portal,
			"a departing occupied portal dismisses its offer without retaining stale subscriptions")
	portal.free()
	await _teleport(original)


## A request cancelled before its deferred start neither announces nor replaces a level or pauses the game.
func _check_cancelled_deferred_change() -> void:
	var view := _host_view()
	var host := view.get_child(0) as LevelHost
	var initial := host.get_current_level()
	var started: Array[String] = []
	host.level_change_started.connect(func(path: String) -> void: started.append(path))
	var errors := _error_count()
	var accepted := host.change_level(MEADOW)
	view.remove_child(host)
	await _frames(2)
	_expect(accepted == OK and started.is_empty() and not host.is_changing()
			and host.get_current_level() == initial and not _tree.paused and _error_count() == errors,
			"a host removed before the deferred start cancels without signals, replacement, pause or errors")
	host.free()
	view.queue_free()
	await _frames(2)


## Consecutive cancellations retain every load reference, including a path requested again before collection.
func _check_cancelled_load_ownership() -> void:
	var view := _host_view()
	var host := view.get_child(0) as LevelHost
	var accepted: Array[Error] = []
	for path: String in [MEADOW, ISLAND, MEADOW]:
		accepted.append(host.change_level(path))
		view.remove_child(host)
		view.add_child(host)
	host.free()
	await _frames(2)
	_expect(accepted == [OK, OK, OK]
			and ResourceLoader.load_threaded_get_status(MEADOW) == ResourceLoader.THREAD_LOAD_INVALID_RESOURCE
			and ResourceLoader.load_threaded_get_status(ISLAND) == ResourceLoader.THREAD_LOAD_INVALID_RESOURCE,
			"freeing a repeatedly detached host collects all outstanding loads without a duplicate reference")
	# A failed implementation still releases its loader references before the check process exits.
	for path: String in [MEADOW, ISLAND]:
		while ResourceLoader.load_threaded_get_status(path) != ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
			ResourceLoader.load_threaded_get(path)
	view.queue_free()
	await _frames(2)


## A cancelled screen wait cannot resume the old request, even after the host accepts the same path again.
func _check_reentered_change(path: String, during_open: bool) -> void:
	var view := _host_view()
	var host := view.get_child(0) as LevelHost
	var scene := (load("res://addons/iso_orbit/levels/loading_screen.tscn") as PackedScene).instantiate()
	scene.set_script(HeldScreen)
	var screen := scene as HeldScreen
	screen.hold_open = during_open
	screen.hold_close = not during_open
	view.add_child(screen)
	host.loading_screen = screen
	var finished: Array[Node3D] = []
	host.level_change_finished.connect(func(level: Node3D) -> void: finished.append(level))
	host.change_level(MEADOW, &"default", "first")
	await _host_until(func() -> bool: return screen.waiting)
	var reached_wait := screen.waiting
	view.remove_child(host)
	view.add_child(host)
	host.min_loading_time = 1.0
	var accepted := host.change_level(path, &"default", "second")
	await _frames(1)
	screen.released.emit()
	await _frames(2)
	var new_request_alive := host.is_changing() and finished.is_empty()
	await _host_until(func() -> bool: return not host.is_changing())
	var level := host.get_current_level()
	_expect(reached_wait and accepted == OK and new_request_alive and finished == [level]
			and level.scene_file_path == path and not _tree.paused,
			"a cancelled %s wait cannot replace or finish the next level request (%s)"
			% ["open" if during_open else "close", path.get_file()])
	view.queue_free()
	await _frames(3)


## Synchronous lifecycle changes in either public progress signal cancel the emitting request at that boundary.
func _check_signal_cancellation(after_swap: bool) -> void:
	var view := _host_view()
	var host := view.get_child(0) as LevelHost
	var finished: Array[Node3D] = []
	host.level_change_finished.connect(func(level: Node3D) -> void: finished.append(level))
	if after_swap:
		host.level_loaded.connect(func(_level: Node3D, _spawn: Node3D) -> void:
			view.remove_child(host), CONNECT_ONE_SHOT)
	else:
		host.level_change_started.connect(func(_path: String) -> void: view.remove_child(host), CONNECT_ONE_SHOT)
	host.change_level(MEADOW)
	await _host_until(func() -> bool: return not host.is_inside_tree())
	var cancelled := not host.is_inside_tree() and not host.is_changing() and not _tree.paused
	view.add_child(host)
	host.change_level(ISLAND)
	await _host_until(func() -> bool: return not host.is_changing())
	var level := host.get_current_level()
	_expect(cancelled and finished == [level] and level.scene_file_path == ISLAND,
			"cancellation from level_%s leaves the retained host ready for a new change"
			% ["loaded" if after_swap else "change_started"])
	view.queue_free()
	await _frames(3)


## An old warmup continuation cannot finish after a new request has begun on the reattached host.
func _check_warmup_cancellation() -> void:
	var view := _host_view()
	var host := view.get_child(0) as LevelHost
	host.warmup_frames = 6
	var loaded: Array[Node3D] = []
	var finished: Array[Node3D] = []
	host.level_loaded.connect(func(level: Node3D, _spawn: Node3D) -> void: loaded.append(level))
	host.level_change_finished.connect(func(level: Node3D) -> void: finished.append(level))
	host.change_level(MEADOW)
	await _host_until(func() -> bool: return not loaded.is_empty())
	view.remove_child(host)
	view.add_child(host)
	host.min_loading_time = 1.0
	host.change_level(ISLAND)
	await _frames(8)
	var still_changing := host.is_changing() and finished.is_empty()
	await _host_until(func() -> bool: return not host.is_changing())
	_expect(still_changing and finished == [host.get_current_level()]
			and host.get_current_level().scene_file_path == ISLAND,
			"a cancelled warmup cannot finish or clear the next request")
	view.queue_free()
	await _frames(3)


## A request cancelled while its screen waits for the frame to take never takes it, before or after its replacement
## has finished.
func _check_superseded_screen() -> void:
	var view := _host_view()
	var host := view.get_child(0) as LevelHost
	var scene := (load("res://addons/iso_orbit/levels/loading_screen.tscn") as PackedScene).instantiate()
	scene.set_script(CountedCaptureScreen)
	var screen := scene as CountedCaptureScreen
	screen.fade_time = 0.0
	view.add_child(screen)
	host.loading_screen = screen
	host.change_level(MEADOW)
	await _host_until(func() -> bool: return _is_capturing(screen))
	view.remove_child(host)
	view.add_child(host)
	host.change_level(ISLAND)
	await _host_until(func() -> bool: return not host.is_changing())
	var replacement_finished := not screen.visible and not screen.is_open()
	await _frames(3)
	_expect(replacement_finished and screen.captures == 1 and not screen.visible and not screen.is_open()
			and not screen.is_processing(),
			"a superseded opening takes no frame and cannot reopen the screen after the new level change has finished")
	view.queue_free()
	await _frames(3)


## A screen can finish after its host has been freed without resuming a coroutine on the freed host.
func _check_freed_screen_wait() -> void:
	var view := _host_view()
	var host := view.get_child(0) as LevelHost
	var scene := (load("res://addons/iso_orbit/levels/loading_screen.tscn") as PackedScene).instantiate()
	scene.set_script(HeldScreen)
	var screen := scene as HeldScreen
	screen.hold_open = true
	view.add_child(screen)
	host.loading_screen = screen
	host.change_level(MEADOW)
	await _host_until(func() -> bool: return screen.waiting)
	var errors := _error_count()
	host.free()
	screen.released.emit()
	await _frames(2)
	_expect(_error_count() == errors and not _tree.paused,
			"a late screen completion does not resume a freed host or retain its pause")
	view.queue_free()
	await _frames(2)


## An obsolete minimum-duration timer cannot finish a newer change on the same retained host.
func _check_minimum_cancellation() -> void:
	var view := _host_view(ArrivalHost.new())
	var host := view.get_child(0) as LevelHost
	host.min_loading_time = 1.0
	var loaded: Array[Node3D] = []
	var finished: Array[Node3D] = []
	host.level_loaded.connect(func(level: Node3D, _spawn: Node3D) -> void: loaded.append(level))
	host.level_change_finished.connect(func(level: Node3D) -> void: finished.append(level))
	host.change_level("res://shared/world/props/solid_box.tscn")
	await _host_until(func() -> bool: return not loaded.is_empty())
	var first_waiting := host.is_changing() and finished.is_empty()
	view.remove_child(host)
	view.add_child(host)
	host.min_loading_time = 5.0
	host.change_level("res://shared/world/props/barrel/barrel.tscn")
	await _tree.create_timer(1.2, true, false, true).timeout
	var still_changing := first_waiting and host.is_changing() and finished.is_empty()
	await _host_until(func() -> bool: return loaded.size() == 2)
	var deadline := _tree.create_timer(host.min_loading_time + 1.0, true, false, true)
	while host.is_changing() and deadline.time_left > 0.0:
		await _tree.process_frame
	_expect(still_changing and finished == [host.get_current_level()],
			"an obsolete minimum-duration wait cannot finish the next request")
	view.queue_free()
	await _frames(3)


## A portal handler can detach its host without the automatic response starting a new detached request.
func _check_portal_cancellation() -> void:
	var view := _host_view()
	var host := view.get_child(0) as LevelHost
	var portal := LevelPortal.new()
	portal.target_level = MEADOW
	host.get_current_level().add_child(portal)
	host.portal_travel_requested.connect(func(_portal: LevelPortal) -> void: view.remove_child(host))
	portal.travel()
	await _frames(2)
	_expect(not host.is_inside_tree() and not host.is_changing(),
			"the automatic portal response respects a host departure from the request signal")
	host.free()
	view.queue_free()
	await _frames(2)


## A screen opened again while its bar was catching up stays up: the closing it superseded does not hide it.
func _check_screen_close_reentry() -> void:
	var screen := (
			(load("res://addons/iso_orbit/levels/loading_screen.tscn") as PackedScene).instantiate() as LoadingScreen)
	screen.fade_time = 0.0
	_tree.root.add_child(screen)
	await _open_screen(screen, "first")
	screen.set_progress(1.0)
	screen.close()
	var catching_up := screen.is_open() and not screen.is_covering()
	screen.open("second")
	await _frames(3)
	_expect(catching_up and screen.visible and screen.is_covering() and screen.is_processing(),
			"a superseded closing cannot hide the reopened screen")
	screen.queue_free()
	await _frames(2)


## Leaving the tree ends a screen's opening even if the same screen returns before it would take its frame.
func _check_screen_departure() -> void:
	var scene := (load("res://addons/iso_orbit/levels/loading_screen.tscn") as PackedScene).instantiate()
	scene.set_script(CountedCaptureScreen)
	var screen := scene as CountedCaptureScreen
	screen.fade_time = 0.0
	_tree.root.add_child(screen)
	screen.open("cancelled")
	_tree.root.remove_child(screen)
	_tree.root.add_child(screen)
	await _frames(3)
	_expect(screen.captures == 0 and not screen.visible and not screen.is_open() and not screen.is_processing(),
			"an opening ended by departure stays ended after the screen returns")
	screen.queue_free()
	await _frames(2)


## A small independent world with a retained initial level and no navigation wait or loading-time minimum.
func _host_view(host: LevelHost = null) -> SubViewport:
	var view := SubViewport.new()
	view.own_world_3d = true
	_tree.root.add_child(view)
	if host == null:
		host = LevelHost.new()
	host.navigation_timeout = 0.0
	host.min_loading_time = 0.0
	host.warmup_frames = 0
	var initial := Node3D.new()
	host.add_child(initial)
	view.add_child(host)
	return view


## Waits for an asynchronous loading boundary, using a real-time deadline rather than accelerated frame time.
func _host_until(condition: Callable) -> void:
	var deadline := Time.get_ticks_msec() + 5000
	while not condition.call() and Time.get_ticks_msec() < deadline:
		OS.delay_usec(1000)
		await _tree.process_frame


## Opens [param screen] and waits until it covers the game.
func _open_screen(screen: LoadingScreen, title: String) -> void:
	screen.open(title)
	await _host_until(func() -> bool: return screen.is_covering())


## Closes [param screen] and waits until it has gone.
func _close_screen(screen: LoadingScreen) -> void:
	screen.close()
	await _host_until(func() -> bool: return not screen.is_open())


## [param screen] is asked to open and waits for the frame to take: up, and not shown yet.
static func _is_capturing(screen: LoadingScreen) -> bool:
	return screen.is_open() and not screen.visible


## A held change stops once the new level is made: the level is not in the tree, the old one is current and the screen
## covers the game, until release_change(); then the old level hears level_leaving while it is still in place, and the
## change ends as any other. A change released before it is made does not stop; with no held change, release and
## cancel say so.
func _check_held_change() -> void:
	print("\n== a held change")
	var view := _host_view()
	var host := view.get_child(0) as LevelHost
	var screen := (
			(load("res://addons/iso_orbit/levels/loading_screen.tscn") as PackedScene).instantiate() as LoadingScreen)
	screen.fade_time = 0.0
	view.add_child(screen)
	host.loading_screen = screen
	var old := host.get_current_level()
	var old_id := old.get_instance_id()
	var heard: Array[String] = []
	var built: Array[Node3D] = []
	var leaving_in_place := [false]
	host.level_change_started.connect(func(_path: String) -> void: heard.append("started"))
	host.level_built.connect(func(level: Node3D) -> void:
		heard.append("built")
		built.append(level))
	host.level_leaving.connect(func(level: Node3D) -> void:
		heard.append("leaving")
		if level.get_instance_id() == old_id:
			leaving_in_place[0] = level.is_inside_tree() and host.get_current_level() == level)
	host.level_loaded.connect(func(_level: Node3D, _spawn: Node3D) -> void: heard.append("loaded"))
	host.level_change_finished.connect(func(_level: Node3D) -> void: heard.append("finished"))
	var idle := [host.release_change(), host.cancel_change()]
	var accepted := host.change_level(ISLAND, &"default", "", true)
	await _host_until(func() -> bool: return not built.is_empty())
	var made_outside := built.size() == 1 and not built[0].is_inside_tree() and built[0].get_parent() == null
	await _frames(5)
	var waited := host.is_changing() and host.get_current_level() == old and screen.is_covering() \
			and heard == ["started", "built"] and not built[0].is_inside_tree()
	var released := host.release_change()
	await _host_until(func() -> bool: return not host.is_changing())
	var level := host.get_current_level()
	var order := heard.duplicate()
	var swapped: bool = released == OK and level == built[0] and level.is_inside_tree() and leaving_in_place[0] \
			and not is_instance_id_valid(old_id) and order == ["started", "built", "leaving", "loaded", "finished"] \
			and not screen.is_open()
	var not_held := host.change_level(MEADOW)
	var unheld_release := host.release_change()
	await _host_until(func() -> bool: return not host.is_changing())
	heard.clear()
	var early := host.change_level(ISLAND, &"default", "", true)
	var early_release := host.release_change()
	await _host_until(func() -> bool: return not host.is_changing())
	print("idle release and cancel %s; held: accepted %s, made outside the tree %s, waited %s, released %s; %s; " % [
			idle.map(error_string), error_string(accepted), made_outside, waited, error_string(released), order]
			+ "release of a change not held %s (%s), released early %s (%s): %s" % [error_string(unheld_release),
			error_string(not_held), error_string(early_release), error_string(early), heard])
	_expect(idle == [ERR_DOES_NOT_EXIST, ERR_DOES_NOT_EXIST] and unheld_release == ERR_DOES_NOT_EXIST,
			"with no held change, release_change and cancel_change say there is none")
	_expect(accepted == OK and made_outside and waited,
			"a held change waits with the new level made outside the tree, the old one current and the screen up")
	_expect(swapped,
			"released, the change swaps the levels and finishes; the old level hears level_leaving while in place")
	_expect(not_held == OK and early == OK and early_release == OK
			and heard == ["started", "built", "leaving", "loaded", "finished"]
			and host.get_current_level().scene_file_path == ISLAND,
			"a change released before its level is made goes through without stopping")
	view.queue_free()
	await _frames(3)


## A change cancelled at each of its steps ends there: before the old level has gone it stays and the level made for
## the change is freed, after that the new one stays (a cancel during the swap comes right after level_loaded). The
## pause ends, the screen goes, level_change_cancelled comes once and nothing of the change after it, and a new change
## started from that signal goes through.
func _check_cancelled_changes() -> void:
	print("\n== a change cancelled at each step")
	var before_swap := ["started"]
	var after_swap := ["started", "built", "leaving", "loaded"]
	var expected := {
		"requested": [], "started": before_swap, "opening": before_swap, "built": ["started", "built"],
		"leaving": after_swap, "loaded": after_swap, "warmup": after_swap, "closing": after_swap,
	}
	for step: String in expected:
		var view := _host_view(ArrivalHost.new())
		var host := view.get_child(0) as LevelHost
		host.warmup_frames = 30 if step == "warmup" else 0
		var scene := (load("res://addons/iso_orbit/levels/loading_screen.tscn") as PackedScene).instantiate()
		scene.set_script(HeldScreen)
		var screen := scene as HeldScreen
		screen.hold_open = step == "opening"
		screen.hold_close = step == "closing"
		view.add_child(screen)
		host.loading_screen = screen
		var old_id := host.get_current_level().get_instance_id()
		var heard: Array[String] = []
		var built: Array[Node3D] = []
		var results: Array[Error] = []
		var at_cancel := {}
		var swapped := step in ["leaving", "loaded", "warmup", "closing"]
		# Only the first change is cancelled; the one started from level_change_cancelled goes through.
		var cancel := func() -> void:
			if results.is_empty():
				results.append(host.cancel_change())
		host.level_change_started.connect(func(_path: String) -> void:
			heard.append("started")
			if step == "started":
				cancel.call())
		host.level_built.connect(func(level: Node3D) -> void:
			heard.append("built")
			if results.is_empty():
				built.append(level))
		host.level_leaving.connect(func(_level: Node3D) -> void:
			heard.append("leaving")
			if step == "leaving":
				cancel.call())
		host.level_loaded.connect(func(_level: Node3D, _spawn: Node3D) -> void:
			heard.append("loaded")
			if step == "loaded":
				cancel.call())
		host.level_change_finished.connect(func(_level: Node3D) -> void: heard.append("finished"))
		host.level_change_failed.connect(func(_path: String, _error: Error) -> void: heard.append("failed"))
		host.level_change_cancelled.connect(func(_path: String) -> void:
			var level := host.get_current_level()
			var in_place := level != null and (
					level.scene_file_path == ISLAND if swapped else level.get_instance_id() == old_id)
			at_cancel.merge({heard = heard.duplicate(), in_place = in_place, paused = _tree.paused,
					changing = host.is_changing(), shown = screen.shown}, true)
			heard.append("cancelled")
			heard.append(error_string(host.change_level("res://shared/world/props/barrel/barrel.tscn"))))
		var errors := _error_count()
		var accepted := host.change_level(ISLAND, &"default", "", step == "built")
		if step == "requested":
			cancel.call()
		elif step == "opening" or step == "closing":
			await _host_until(func() -> bool: return screen.waiting)
			cancel.call()
			screen.released.emit()
		elif step == "built":
			await _host_until(func() -> bool: return not built.is_empty())
			await _frames(2)
			cancel.call()
		elif step == "warmup":
			await _host_until(func() -> bool: return heard.has("loaded"))
			await _frames(3)
			cancel.call()
		await _host_until(func() -> bool: return heard.has("cancelled") and not host.is_changing())
		var current := host.get_current_level()
		var in_place: bool = at_cancel.get("in_place", false)
		var freed := swapped or built.is_empty() or not is_instance_valid(built[0])
		var tail := heard.slice(heard.find("cancelled"))
		print("%s: cancel %s, heard %s, then %s; the level in place %s, the one made freed %s, paused %s, screen up %s"
				% [step, results.map(error_string), at_cancel.get("heard"), tail, in_place, freed,
				at_cancel.get("paused"), at_cancel.get("shown")])
		_expect(accepted == OK and results == [OK] and at_cancel.get("heard") == expected[step] and in_place and freed
				and not at_cancel.get("paused") and not at_cancel.get("changing") and not at_cancel.get("shown"),
				"a change cancelled at %s ends there, with its level in place, no pause and no screen" % step)
		_expect(tail == ["cancelled", "OK", "started", "built", "leaving", "loaded", "finished"]
				and current.scene_file_path == "res://shared/world/props/barrel/barrel.tscn" and not _tree.paused
				and _error_count() == errors,
				"after a cancel at %s nothing of the old change comes, and a new change goes through" % step)
		view.queue_free()
		await _frames(3)


## A control let through the loading screen gets its clicks and, while the focus is in it, its keys; the game still
## gets nothing: a click beside it and the settings key with the focus in the control are lost. A press on the control
## released beside it does not keep it held, and once it is no longer let through, it gets nothing either.
func _check_input_through() -> void:
	print("\n== input let through the loading screen")
	var layer := CanvasLayer.new()
	layer.layer = _loading.layer + 10
	var button := Button.new()
	button.text = "Leave"
	button.position = Vector2(100, 100)
	button.size = Vector2(200, 60)
	layer.add_child(button)
	_main.add_child(layer)
	var probe := InputProbe.new()
	_main.add_child(probe)
	_main.move_child(probe, 0)
	var presses := [0]
	button.pressed.connect(func() -> void: presses[0] += 1)
	var fade_time := _loading.fade_time
	_loading.fade_time = 0.0
	_loading.let_input_through(button)
	await _open_screen(_loading, "")
	var ui: UiRoot = _main.get_node("UiRoot")
	var on_button := button.position + button.size / 2.0
	var beside := Vector2(700, 450)
	await _click(on_button, on_button)
	var clicked: bool = presses[0] == 1
	await _click(on_button, beside)
	await _click(on_button, on_button)
	var not_held: bool = presses[0] == 2
	var seen := probe.seen
	await _click(beside, beside)
	var lost_click: bool = presses[0] == 2 and probe.seen == seen
	button.grab_focus()
	_send_key(KEY_ENTER)
	await _frames(2)
	var by_key: bool = presses[0] == 3
	_send_key(KEY_F10)
	await _frames(2)
	var settings := ui.has_open_screens()
	_loading.stop_letting_through(button)
	await _click(on_button, on_button)
	_send_key(KEY_ENTER)
	await _frames(2)
	var stopped: bool = presses[0] == 3
	var unhandled := probe.unhandled
	await _close_screen(_loading)
	_loading.fade_time = fade_time
	layer.queue_free()
	probe.queue_free()
	await _frames(2)
	print("clicked %s, a press released beside it not held %s, a click beside it lost %s, by key %s, the settings %s, "
			% [clicked, not_held, lost_click, by_key, settings]
			+ "nothing once stopped %s (%d presses); left unhandled %d" % [stopped, presses[0], unhandled])
	_expect(clicked and not_held and by_key, "a control let through gets its clicks and, with the focus, its keys")
	_expect(lost_click and not settings and unhandled == 0,
			"the game gets nothing: a click beside the control, the settings key, nothing left unhandled")
	_expect(stopped, "once no longer let through, the control gets nothing")


## A click of the left button pressed at [param pressed] and released at [param released], in viewport coordinates.
func _click(pressed: Vector2, released: Vector2) -> void:
	_send_button(MOUSE_BUTTON_LEFT, true, pressed)
	await _frames(1)
	# A button follows the pointer, not the release: it must have seen the pointer leave.
	if released != pressed:
		_send_motion(released, released - pressed)
		await _frames(1)
	_send_button(MOUSE_BUTTON_LEFT, false, released)
	await _frames(2)


## Removing a host while it waits for the navigation map releases its global signal at once.
func _check_navigation_wait_cleanup() -> void:
	var view := _host_view()
	var host := view.get_child(0) as LevelHost
	host.navigation_timeout = 10.0
	var loaded := [false]
	host.level_loaded.connect(func(_level: Node3D, _spawn: Node3D) -> void: loaded[0] = true)
	host.change_level(MEADOW)
	await _host_until(func() -> bool: return loaded[0])
	var callback := host._on_map_changed
	var was_connected: bool = loaded[0] and host.is_changing() and NavigationServer3D.map_changed.is_connected(callback)
	view.remove_child(host)
	var disconnected := not NavigationServer3D.map_changed.is_connected(callback)
	_expect(was_connected and disconnected, "a departing level host releases its unfinished navigation callback")
	# A failing implementation must still let the check process shut down normally after reporting the failure.
	if not disconnected:
		NavigationServer3D.map_changed.disconnect(callback)
	host.free()
	view.queue_free()
	await _ticks(2)


## The meadow is the level the game starts on; its spawn point is where the hero stood before the levels came: at the
## origin, facing north.
func _check_start() -> void:
	print("\n== the start: the meadow and its spawn point")
	var level := _levels.get_current_level()
	var spawn := _levels.find_spawn_point()
	print("level %s, spawn \"%s\" at %s facing %s" % [level.scene_file_path, spawn.spawn_name if spawn else "-",
			spawn.global_position if spawn else Vector3.INF, spawn.get_facing() if spawn else Vector3.ZERO])
	_expect(level.scene_file_path == MEADOW and spawn != null and spawn.global_position.is_zero_approx()
			and spawn.get_facing().is_equal_approx(Vector3.FORWARD),
			"the game starts on the meadow, at the origin facing north")
	# A place found before the travel, for the return (_check_travel_back_by_click); the other suites may have found it.
	var circle := _find_place("Ancient Circle")
	if not circle.is_discovered():
		await _teleport(circle.global_position)
		await _ticks(2)
	var toast: DiscoveryToast = _main.get_node("Hud/DiscoveryToast")
	await _wait_until(func() -> bool: return toast.modulate.a == 0.0, 600)


## Walking onto the pad offers to travel to the island with the E key; walking away hides the offer.
func _check_prompt() -> void:
	print("\n== the teleport pad: walking onto it offers to travel, walking away hides the offer")
	var pad := _get_portal()
	await _teleport(pad.global_position + Vector3(0, 0, 3.5))
	await _settle_camera()
	var hidden_before := not _prompt.visible
	var run := await _run_until_arrived(pad.global_position, 5.0)
	await _ticks(2)
	var shown := _prompt.visible and _prompt.get_offer() == pad
	var key := (_prompt.get_node("%Key") as Label).text
	var text := (_prompt.get_node("%Button") as Button).text
	var focus := (_prompt.get_node("%Button") as Button).focus_mode
	await _run_until_arrived(pad.global_position + Vector3(0, 0, 3.5), 5.0)
	await _ticks(2)
	var hidden_after := not _prompt.visible and _prompt.get_offer() == null
	print(("hidden before %s; on the pad (arrived %s): shown %s, key \"%s\", \"%s\", focus mode %d; walked away: " +
			"hidden %s") % [hidden_before, run.arrived, shown, key, text, focus, hidden_after])
	_expect(hidden_before and shown and key == "E" and text == "Teleport to Lonely Isle",
			"on the pad: \"E\" and \"Teleport to Lonely Isle\"")
	_expect(focus == Control.FOCUS_NONE, "the offer never takes the keyboard focus (Space jumps, it does not confirm)")
	_expect(hidden_after, "walking away hides the offer")


## E on the pad, with Shift held (the hero sprints onto the pad): first the hero dissolves, with the controls off and
## no offer; once it is gone, the loading screen with the name of the island and a bar that only grows to the end, at
## least the shortest time; meanwhile the game is paused, the hero takes no input, the settings key does not open the
## settings and a second request is refused; the meadow is freed. On the island the hero stands whole at its spawn
## point, faces its way, the camera behind it, and nothing is left from the meadow: no destination, no marker, no
## waiting follow.
func _check_travel_by_key() -> void:
	print("\n== the key on the pad, with Shift held: the island behind the loading screen")
	var pad := _get_portal()
	_player.stamina.refill()
	_player.stamina.spend(_player.stamina.max_value * 0.5)
	await _teleport(pad.global_position)
	await _ticks(2)
	var offered := _prompt.visible
	var meadow: WeakRef = weakref(_levels.get_current_level())
	var orphans_before := Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)
	_send_key(KEY_E, true)
	await _frames(2)
	var dissolve := _main.get(&"hero_dissolve") as DemoHeroDissolve
	var leaving: bool = _main.call(&"is_hero_leaving") and not _hero.controls_enabled and not _prompt.visible \
			and dissolve != null and dissolve.is_playing()
	await _frames(20)
	var amount := _dissolved_part()
	var screen_waits := not _loading.is_open() and amount > 0.0 and amount < 1.0
	var started := await _wait_for_start(ceili(dissolve.duration * 60.0) + 30 if dissolve != null else 10)
	# The hero rests while it dissolves: the stamina is compared from the start of the change.
	var stamina_before := _player.stamina.get_ratio()
	var gone := not _player.visual.visible
	var busy := _levels.change_level(ISLAND)
	var title := (_loading.get_node("%Title") as Label).text
	var hidden := not (_main.get_node("Hud") as CanvasLayer).visible and not _prompt.visible
	var controls_off := not _hero.controls_enabled
	# A click and the settings key while the screen is up: the game must not get them.
	var center := _tree.root.get_visible_rect().size / 2.0
	_send_button(MOUSE_BUTTON_LEFT, true, center)
	await _frames(1)
	_send_button(MOUSE_BUTTON_LEFT, false, center)
	_send_key(KEY_F10)
	var change := await _wait_for_change()
	await _ticks(2)
	var ui: UiRoot = _main.get_node("UiRoot")
	var settings_opened := ui.has_open_screens()
	var island := _levels.get_current_level()
	_expect(is_instance_valid(_rig.pan_bounds) and island.is_ancestor_of(_rig.pan_bounds)
			and _rig.pan_bounds.shape is CylinderShape3D and _rig.get_pan_offset() == Vector2.ZERO,
			"changing levels centres the camera and picks up the island's circular limits")
	var spawn := _levels.find_spawn_point(&"default", island)
	var facing := spawn.get_facing()
	var position_error := _flat_distance(_player.global_position, spawn.global_position)
	var model_angle := _flat_angle(_visual_forward(), facing)
	var camera_angle := _flat_angle(_camera_forward(), facing)
	var orphans_after := Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)
	var stamina_after := _player.stamina.get_ratio()
	print(("offered %s; started %s, a second request: %s; title \"%s\", the interface hidden %s, controls off %s; " +
			"%d frames (%.2f s), bar %s, grew only %s, paused %s; the settings opened %s; on %s: %.3f m from the " +
			"spawn point, model %.1f° and camera %.1f° from its facing, destination %s, marker %s, follow waiting %s, " +
			"paused %s, controls %s, screen open %s; the meadow freed %s, orphans %d -> %d; stamina %.2f -> %.2f") % [
		offered, started, error_string(busy), title, hidden, controls_off, change.frames, change.frames * DT,
		_bar_summary(change.bar), change.grew, change.paused, settings_opened, island.scene_file_path, position_error,
		model_angle, camera_angle, _mover.has_destination(), _marker.visible, _rig.is_follow_waiting(), _tree.paused,
		_hero.controls_enabled, _loading.is_open(), meadow.get_ref() == null, orphans_before, orphans_after,
		stamina_before, stamina_after])
	print("leaving at once %s; after 20 frames %.2f of the model dissolved, the screen waits %s; gone when it came %s"
			% [leaving, amount, screen_waits, gone])
	_expect(offered and leaving and screen_waits,
			"the key on the pad, with Shift held, dissolves the hero first: the controls off, no offer, no screen yet")
	_expect(started and gone and busy == ERR_BUSY,
			"once the hero has dissolved, the change starts with the hero gone; a second request is refused")
	_expect(title == "Lonely Isle" and hidden and controls_off,
			"the loading screen names the island; the interface is hidden and the controls are off")
	_expect(change.paused and change.grew and change.bar[-1] == 1.0 and change.frames * DT >= _levels.min_loading_time,
			"the game is paused meanwhile; the bar only grows, to the end, for at least min_loading_time")
	_expect(island.scene_file_path == ISLAND and meadow.get_ref() == null and orphans_after <= orphans_before,
			"the island is the level now, and the meadow is freed")
	_expect(position_error < 0.05 and model_angle < 1.0 and camera_angle < 1.0,
			"the hero stands at the island's spawn point facing its way, the camera behind it")
	_expect(not _mover.has_destination() and not _marker.visible and not _rig.is_follow_waiting()
			and not settings_opened,
			"the click and the settings key during the change are lost; no destination, no marker, no waiting follow")
	_expect(not _tree.paused and _hero.controls_enabled and not _loading.is_open(),
			"after the change the game runs, the controls are back, the screen is gone")
	_expect(_player.visual.visible and _dissolved_part() == 0.0 and not _main.call(&"is_hero_leaving"),
			"the hero arrives whole")
	_expect(absf(stamina_after - stamina_before) < 0.1, "the stamina is kept")
	_player.stamina.refill()


## On the island: a click runs along the island's navigation; the camp is a place, announced when found; the settings
## still reach the hero.
func _check_island() -> void:
	print("\n== the island: a click run, a place, the settings")
	await _settle_camera()
	var target := _player.global_position + Vector3(-5, 0, -3)
	var screen := _camera.unproject_position(target)
	_send_motion(screen, Vector2.ZERO)
	_send_button(MOUSE_BUTTON_LEFT, true, screen)
	await _tree.physics_frame
	_send_button(MOUSE_BUTTON_LEFT, false, screen)
	for i in 10:
		if not _mover.get_remaining_path().is_empty():
			break
		await _tree.physics_frame
	var path := _mover.get_remaining_path().size()
	var run := await _run_until_arrived(target, 10.0, false)
	var toast: DiscoveryToast = _main.get_node("Hud/DiscoveryToast")
	await _wait_until(func() -> bool: return toast.modulate.a == 0.0, 600)
	var camp := _find_place("Hermit's Camp")
	await _teleport(camp.global_position + Vector3(0, 0, 3))
	await _frames(45)
	var message := toast.text
	var settings: GameSettings = _tree.root.get_node(^"Settings")
	settings.set_value(GameSettings.PATH_LINE, true)
	var path_line := _hero.path_view.visible
	settings.set_value(GameSettings.PATH_LINE, false)
	print("a click run: path points %d, arrived %s, error %.3f m; the camp: discovered %s, message \"%s\"; " % [
		path, run.arrived, run.error, camp.is_discovered(), message] + "the path line setting: %s" % path_line)
	_expect(path > 0 and run.arrived and run.error < 0.05, "a click runs along the island's navigation to the point")
	_expect(camp.is_discovered() and message == "Discovered: Hermit's Camp", "the camp on the island is announced")
	_expect(path_line and not _hero.path_view.visible, "the settings still reach the hero")
	await _wait_until(func() -> bool: return toast.modulate.a == 0.0, 600)


## The island's edge: invisible walls on the bounds layer. A click on the water beyond them lands on no wall (no marker
## in the air), and running at the edge with the ledge guard off, the walls keep the hero on the island.
func _check_island_edge() -> void:
	print("\n== the island's edge: clicks pass the walls, the hero does not")
	var edge: StaticBody3D = _levels.get_current_level().get_node("NavigationRegion3D/Edge")
	# Between the bushes and the boulders of the shore.
	var outward := Vector3(sin(deg_to_rad(74.0)), 0, cos(deg_to_rad(74.0)))
	await _teleport(outward * 9.0)
	_rig.look_along(outward)
	_rig.snap()
	await _settle_camera()
	var water := outward * 17.5 + Vector3(0, -0.6, 0)
	var screen := _camera.unproject_position(water)
	var on_screen := not _camera.is_position_behind(water) and _tree.root.get_visible_rect().has_point(screen)
	var from := _camera.project_ray_origin(screen)
	var to := from + _camera.project_ray_normal(screen) * 100.0
	var space := _camera.get_world_3d().direct_space_state
	var wall_hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(from, to, edge.collision_layer))
	var click_hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(from, to, _input.ground_mask))
	_send_motion(screen, Vector2.ZERO)
	_send_button(MOUSE_BUTTON_LEFT, true, screen)
	await _tree.physics_frame
	_send_button(MOUSE_BUTTON_LEFT, false, screen)
	await _ticks(20)
	var marker_height := _marker.global_position.y if _marker.visible else 0.0
	_mover.stop()
	await _ticks(30)
	var guard_was: bool = _player.ledge_guard.enabled
	_player.ledge_guard.enabled = false
	_mover.steer(outward)
	var farthest := 0.0
	var lowest := 0.0
	for i in 120:
		await _tree.physics_frame
		farthest = maxf(farthest, _flat_distance(_player.global_position, Vector3.ZERO))
		lowest = minf(lowest, _player.global_position.y)
	_mover.stop()
	_player.ledge_guard.enabled = guard_was
	print(("the water on screen %s; the ray crosses the wall %s, the click ray stops at %s; marker %s at %.2f m; " +
			"running out: at most %.2f m from the middle, lowest %.2f m") % [on_screen, wall_hit.get("collider") == edge,
			click_hit.get("collider", "nothing"), _marker.visible, marker_height, farthest, lowest])
	_expect(on_screen and wall_hit.get("collider") == edge and click_hit.get("collider") != edge
			and marker_height < 0.5, "a click on the water beyond the edge passes the wall: no marker in the air")
	_expect(farthest < 14.5 and lowest > -0.1, "the walls keep the hero on the island, even with the ledge guard off")
	await _teleport(Vector3(0, 0, 6.5))


## A click on the offer at the island's pad brings the hero back: to the spawn point beside the meadow's pad, with the
## pad behind it or to the side; the click does not send the hero anywhere. The places found on the meadow before stay
## quiet.
func _check_travel_back_by_click() -> void:
	print("\n== a click on the offer: back to the meadow, by its pad")
	var pad := _get_portal()
	await _teleport(pad.global_position)
	await _ticks(2)
	var button: Button = _prompt.get_node("%Button")
	var text := button.text
	var center := button.get_global_rect().get_center()
	_send_motion(center, Vector2.ZERO)
	_send_button(MOUSE_BUTTON_LEFT, true, center)
	await _frames(1)
	_send_button(MOUSE_BUTTON_LEFT, false, center)
	var started := await _wait_for_start(120)
	var destination := _mover.has_destination()
	await _wait_for_change()
	await _ticks(2)
	var meadow := _levels.get_current_level()
	var spawn := _levels.find_spawn_point(&"from_island", meadow)
	var back_pad := _get_portal()
	var to_pad := (back_pad.global_position - spawn.global_position).normalized()
	var position_error := _flat_distance(_player.global_position, spawn.global_position)
	var facing_angle := _flat_angle(_visual_forward(), spawn.get_facing())
	var pad_ahead := spawn.get_facing().dot(to_pad)
	var circle := _find_place("Ancient Circle")
	var found_before := circle.is_discovered()
	var signals := [0]
	var on_discovered := func(_title: String) -> void: signals[0] += 1
	circle.discovered.connect(on_discovered)
	var toast: DiscoveryToast = _main.get_node("Hud/DiscoveryToast")
	await _teleport(circle.global_position)
	await _frames(45)
	circle.discovered.disconnect(on_discovered)
	print(("\"%s\": started %s, a destination from the click %s; on %s: %.3f m from \"from_island\", facing %.1f° " +
			"from it, the pad ahead of it by %.2f; the Ancient Circle: found before %s, signals %d, message shown " +
			"%s") % [text, started, destination, meadow.scene_file_path, position_error, facing_angle, pad_ahead,
			found_before, signals[0], toast.modulate.a > 0.0])
	_expect(text == "Teleport to Green Vale" and started and not destination,
			"a click on the offer travels and does not send the hero anywhere")
	_expect(meadow.scene_file_path == MEADOW and position_error < 0.05 and facing_angle < 1.0 and pad_ahead <= 0.0,
			"back on the meadow by its pad, with the pad behind or to the side")
	_expect(found_before and signals[0] == 0 and toast.modulate.a == 0.0,
			"a place found before the travel is not announced again")


## A portal added to the level while it is in place reports the hero too. Side by side with the pad, the offer switches
## to the closer portal inside the overlap, and stepping out of it while still on the pad brings the pad's offer back.
func _check_portals_side_by_side() -> void:
	print("\n== a portal added beside the pad")
	var pad := _get_portal()
	var level := _levels.get_current_level()
	var added := LevelPortal.new()
	added.title = "Lonely Isle"
	added.target_level = ISLAND
	added.collision_layer = 0
	added.collision_mask = 2
	var shape := CollisionShape3D.new()
	var cylinder := CylinderShape3D.new()
	cylinder.radius = 1.1
	cylinder.height = 2.0
	shape.shape = cylinder
	shape.position = Vector3(0, 1, 0)
	added.add_child(shape)
	added.position = level.to_local(pad.global_position + Vector3(1.6, 0, 0))
	level.add_child(added)
	# Which portal is offered at each spot: the pad's, the closer added one in the overlap, back on the pad, or none.
	var offers: Array[String] = []
	for spot: Vector3 in [Vector3(-0.6, 0, 0), Vector3(0.95, 0, 0), Vector3(-0.6, 0, 0), Vector3(0, 0, 3.5)]:
		await _teleport(pad.global_position + spot)
		await _ticks(2)
		var offered := _prompt.get_offer()
		offers.append("pad" if offered == pad else "added" if offered == added else "none" if offered == null else "?")
	added.queue_free()
	await _ticks(2)
	print("offered: on the pad, on both, back on the pad, away: %s" % [offers])
	_expect(offers[0] == "pad" and offers[1] == "added",
			"a portal added later offers too, taking over when closer inside the overlap")
	_expect(offers[2] == "pad" and offers[3] == "none",
			"out of the added portal, still on the pad: the pad's offer is back")


## A scene that is not a level (its root is not a Node3D): the change starts and fails behind the screen, with an error
## reported; the level stays, the game runs, the controls and the interface are back, and on the pad the offer returns.
func _check_failed_change() -> void:
	print("\n== a scene that cannot be a level")
	var pad := _get_portal()
	await _teleport(pad.global_position)
	await _ticks(2)
	var level := _levels.get_current_level()
	var failures := []
	var on_failed := func(_path: String, error: Error) -> void: failures.append(error)
	_levels.level_change_failed.connect(on_failed)
	_tree.call(&"expect_error", "could not be loaded")
	var result := _levels.change_level("res://gdscript/ui/action_prompt.tscn")
	await _wait_for_change()
	await _ticks(2)
	_levels.level_change_failed.disconnect(on_failed)
	var missed: Array = _tree.call(&"take_expected_errors")
	var hud: CanvasLayer = _main.get_node("Hud")
	print(("%s; failed with %s, the error reported %s; the level kept %s, paused %s, controls %s, interface %s, " +
			"screen open %s; the offer %s") % [error_string(result), failures.map(error_string), missed.is_empty(),
			_levels.get_current_level() == level, _tree.paused, _hero.controls_enabled, hud.visible,
			_loading.is_open(), _prompt.get_offer() == pad])
	_expect(result == OK and failures == [ERR_INVALID_DATA] and missed.is_empty(),
			"the change starts and fails with ERR_INVALID_DATA and an error")
	_expect(_levels.get_current_level() == level and not _tree.paused and _hero.controls_enabled and hud.visible
			and not _loading.is_open(), "the level stays; the game runs, the controls and the interface are back")
	_expect(_prompt.visible and _prompt.get_offer() == pad, "the hero still on the pad gets the offer back")
	await _teleport(pad.global_position + Vector3(0, 0, 3.5))


## A portal with auto_travel travels as soon as the hero enters, without an offer. Here there is nothing to wait for:
## no loading screen, no shortest time, no warm-up, and the island scene is loaded already. The change still starts
## after the request, not inside it (the portal asks from a physics callback, where a level must not leave the tree),
## and when it is over, the navigation map has the new level: paths are found there at once. LevelHost.change_level
## goes back the same way.
func _check_auto_travel() -> void:
	print("\n== a portal that travels by itself, with nothing to wait for")
	var screen := _levels.loading_screen
	var shortest := _levels.min_loading_time
	var warmup := _levels.warmup_frames
	_levels.loading_screen = null
	_levels.min_loading_time = 0.0
	_levels.warmup_frames = 0
	var island_scene := load(ISLAND)
	var navigation_ready: Array[bool] = []
	var on_finished := func(level: Node3D) -> void: navigation_ready.append(_has_navigation_of(level))
	_levels.level_change_finished.connect(on_finished)
	var pad := _get_portal()
	pad.auto_travel = true
	var start_events: Array[String] = []
	var on_started_auto := func(path: String) -> void: start_events.append(path)
	_levels.level_change_started.connect(on_started_auto)
	await _teleport(pad.global_position)
	await _ticks(2)
	var started := start_events == [ISLAND]
	var offered := _prompt.visible
	await _wait_for_change()
	_levels.level_change_started.disconnect(on_started_auto)
	var there := _levels.get_current_level().scene_file_path
	var inside := [false]
	var on_started := func(_path: String) -> void: inside[0] = true
	_levels.level_change_started.connect(on_started)
	var back := _levels.change_level(MEADOW, &"from_island", "Green Vale")
	var started_inside: bool = inside[0]
	await _wait_for_change()
	_levels.level_change_started.disconnect(on_started)
	_levels.level_change_finished.disconnect(on_finished)
	var home := _levels.get_current_level().scene_file_path
	_levels.loading_screen = screen
	_levels.min_loading_time = shortest
	_levels.warmup_frames = warmup
	print(("entered: started %s, offered %s; on %s; change_level back: %s, started inside the call %s, on %s; " +
			"the navigation of the new level when the change was over: %s (the island scene held: %s)") % [started,
			offered, there, error_string(back), started_inside, home, navigation_ready, island_scene != null])
	_expect(started and not offered and there == ISLAND, "auto_travel: the portal travels on entering, with no offer")
	_expect(back == OK and not started_inside and home == MEADOW,
			"change_level returns before the change starts, and the change brings the hero back")
	_expect(navigation_ready == [true, true], "when a change is over, paths are found on the new level at once")
	await _teleport(Vector3.ZERO)


## In slow motion (Engine.time_scale 0.05) a change takes no more frames than at full speed: the screen, its bar and
## the waits of the host go by real time. Both scenes are held loaded, so that the load itself takes no frames.
func _check_slow_motion() -> void:
	print("\n== a change in slow motion")
	var scenes := [load(ISLAND), load(MEADOW)]
	var there := _levels.change_level(ISLAND, &"default", "Lonely Isle")
	var at_full_speed: int = (await _wait_for_change()).frames
	Engine.time_scale = 0.05
	var back := _levels.change_level(MEADOW, &"from_island", "Green Vale")
	var slow_change := await _wait_for_change()
	Engine.time_scale = 1.0
	var over := not _levels.is_changing() and not _loading.is_open()
	var home := _levels.get_current_level().scene_file_path
	print("there: %s, %d frames at full speed; back in slow motion: %s, %d frames, over %s, on %s (scenes held %d)" % [
		error_string(there), at_full_speed, error_string(back), slow_change.frames, over, home, scenes.size()])
	_expect(there == OK and back == OK and over and home == MEADOW and slow_change.frames <= at_full_speed * 2 + 30,
			"in slow motion a change takes no longer than at full speed")
	await _teleport(Vector3.ZERO)


## Taking the controls away and giving them back leaves the input nodes processing as they did before.
func _check_controls_given_back() -> void:
	print("\n== the controls given back as they were")
	_input.process_mode = Node.PROCESS_MODE_ALWAYS
	_actions.process_mode = Node.PROCESS_MODE_PAUSABLE
	_hero.controls_enabled = false
	var off := [_input.process_mode, _actions.process_mode]
	_hero.controls_enabled = false
	_hero.controls_enabled = true
	var back := [_input.process_mode, _actions.process_mode]
	_input.process_mode = Node.PROCESS_MODE_INHERIT
	_actions.process_mode = Node.PROCESS_MODE_INHERIT
	print("the input and the actions: off %s, back %s" % [off, back])
	_expect(off == [Node.PROCESS_MODE_DISABLED, Node.PROCESS_MODE_DISABLED]
			and back == [Node.PROCESS_MODE_ALWAYS, Node.PROCESS_MODE_PAUSABLE],
			"off, the input nodes stop; back, they process as they did before, even after a second \"off\"")


## For a game played over the network: with portals_change_level off, a portal's request only comes out of the host
## (portal_travel_requested), and the level stays; with pause_game off, a change keeps the game going behind the
## loading screen: the tree is never paused, and the hero's tick goes on.
func _check_network_options() -> void:
	print("\n== a portal only reported, a change without the pause")
	var requests: Array[LevelPortal] = []
	var on_request := func(portal: LevelPortal) -> void: requests.append(portal)
	_levels.portal_travel_requested.connect(on_request)
	_levels.portals_change_level = false
	var pad := _get_portal()
	pad.travel()
	var started := await _wait_for_start()
	_levels.portals_change_level = true
	_levels.portal_travel_requested.disconnect(on_request)
	_levels.pause_game = false
	var ticks := [0]
	var count_tick := func() -> void: ticks[0] += 1
	_tree.physics_frame.connect(count_tick)
	var there := _levels.change_level(ISLAND, &"default", "Lonely Isle")
	var change := await _wait_for_change()
	var back := _levels.change_level(MEADOW, &"from_island", "Green Vale")
	var change_back := await _wait_for_change()
	_tree.physics_frame.disconnect(count_tick)
	_levels.pause_game = true
	var home := _levels.get_current_level().scene_file_path
	print("the request: reported %s, a change started %s; without the pause: there %s, back %s, paused %s, %d ticks "
			% [requests == [pad], started, error_string(there), error_string(back), change.paused or change_back.paused,
			ticks[0]] + "in %d frames, on %s" % [change.frames + change_back.frames, home])
	_expect(requests == [pad] and not started, "with portals_change_level off the request is reported, and the level stays")
	_expect(there == OK and back == OK and not change.paused and not change_back.paused and home == MEADOW,
			"with pause_game off the level changes there and back, and the game is never paused")
	_expect(ticks[0] > 0, "the physics ticks go on during the change")
	await _teleport(Vector3.ZERO)


## A wrong level file: no such file, or a file that is not a scene. The change does not start, the level stays.
func _check_wrong_level() -> void:
	print("\n== wrong level files")
	var level := _levels.get_current_level()
	var missing := _levels.change_level("res://shared/world/no_such_level.tscn")
	var not_scene := _levels.change_level("res://gdscript/player/player_locomotion.tres")
	await _frames(2)
	print("a missing file: %s; not a scene: %s; changing %s, screen open %s" % [error_string(missing),
			error_string(not_scene), _levels.is_changing(), _loading.is_open()])
	_expect(missing == ERR_FILE_NOT_FOUND and not_scene == ERR_INVALID_PARAMETER,
			"a missing file and a file that is not a scene are refused")
	_expect(not _levels.is_changing() and not _loading.is_open() and _levels.get_current_level() == level,
			"the level stays, and no loading screen comes")


## A pad that leads to no level: the hero dissolves, the host refuses the change with an error, and the hero comes
## back whole, with the controls and the pad's offer.
func _check_pad_to_nowhere() -> void:
	print("\n== a pad that leads nowhere: the hero dissolves and comes back")
	var pad := _get_portal()
	var target := pad.target_level
	pad.target_level = "res://no_such_level.tscn"
	await _teleport(pad.global_position)
	await _ticks(2)
	var dissolve := _main.get(&"hero_dissolve") as DemoHeroDissolve
	_tree.call(&"expect_error", "leads to")
	_send_key(KEY_E)
	await _frames(ceili(dissolve.duration * 60.0) + 10)
	var missed: Array = _tree.call(&"take_expected_errors")
	var back: bool = not _main.call(&"is_hero_leaving") and _player.visual.visible and _dissolved_part() == 0.0 \
			and _hero.controls_enabled
	print("the error reported %s; the hero back whole %s, a change %s, the offer %s" % [missed.is_empty(), back,
			_levels.is_changing(), _prompt.get_offer() == pad])
	_expect(missed.is_empty() and back and not _levels.is_changing() and _prompt.get_offer() == pad,
			"a pad that leads nowhere: an error, and the hero comes back whole, with the controls and the offer")
	pad.target_level = target
	await _teleport(pad.global_position + Vector3(0, 0, 3.5))


## A change called off before the new level takes the old one's place: the level stays, and the interface, the controls
## and the offer of the pad the hero stands on come back, as after a change that fails.
func _check_called_off_change() -> void:
	print("\n== a change called off: the interface, the controls and the offer come back")
	var pad := _get_portal()
	await _teleport(pad.global_position)
	await _ticks(2)
	var level := _levels.get_current_level()
	var result := _levels.change_level(ISLAND)
	var started := await _wait_for_start()
	var cancelled := _levels.cancel_change()
	await _ticks(5)
	var hud: CanvasLayer = _main.get_node("Hud")
	print("%s, started %s, called off %s; the level kept %s, interface %s, controls %s, the offer %s" % [
			error_string(result), started, error_string(cancelled), _levels.get_current_level() == level, hud.visible,
			_hero.controls_enabled, _prompt.get_offer() == pad])
	_expect(result == OK and started and cancelled == OK and _levels.get_current_level() == level
			and not _levels.is_changing(), "the change starts and is called off; the level stays")
	_expect(hud.visible and _hero.controls_enabled and _prompt.visible and _prompt.get_offer() == pad,
			"the interface, the controls and the pad's offer come back")
	await _teleport(pad.global_position + Vector3(0, 0, 3.5))


## A host that leaves its portals to the game, as over the network, where the server's word can be lost: the hero who
## takes a pad dissolves and waits for a change that never comes, and once the wait is over it comes back whole where
## it stood, with the controls and the offer.
func _check_unanswered_pad() -> void:
	print("\n== a pad nobody answers: the hero comes back after the wait")
	var pad := _get_portal()
	await _teleport(pad.global_position)
	await _ticks(2)
	var wait: Variant = _main.get(&"travel_answer_wait")
	_main.set(&"travel_answer_wait", 1.0)
	_levels.portals_change_level = false
	var dissolve := _main.get(&"hero_dissolve") as DemoHeroDissolve
	_send_key(KEY_E)
	await _frames(ceili(dissolve.duration * 60.0) + 10)
	var waiting: bool = _main.call(&"is_hero_leaving") and not _hero.controls_enabled and not _levels.is_changing()
	await _ticks(90)
	var back: bool = not _main.call(&"is_hero_leaving") and _player.visual.visible and _dissolved_part() == 0.0 \
			and _hero.controls_enabled
	_levels.portals_change_level = true
	_main.set(&"travel_answer_wait", wait)
	print("the hero waits gone %s; back whole after the wait %s; the offer %s" % [waiting, back,
			_prompt.get_offer() == pad])
	_expect(waiting and back and not _levels.is_changing() and _prompt.get_offer() == pad,
			"the hero waits gone for the change, then comes back whole, with the controls and the offer")
	await _teleport(pad.global_position + Vector3(0, 0, 3.5))


## How far the hero's model has dissolved: the value of its first mesh, 0 when none is set.
func _dissolved_part() -> float:
	var meshes := _player.visual.find_children("*", "MeshInstance3D", true, false)
	if meshes.is_empty():
		return 0.0
	var value: Variant = (meshes[0] as MeshInstance3D).get_instance_shader_parameter(DemoHeroDissolve.AMOUNT)
	return float(value) if value != null else 0.0


## Waits until the loading screen opens after the accepted request, no longer than [param max_frames]. Returns
## whether it has opened.
func _wait_for_start(max_frames := 10) -> bool:
	for i in max_frames:
		await _tree.process_frame
		if _loading.is_open():
			return true
	return false


## Waits until the level change is over, no longer than [param max_msec] of real time (without a window the frames run
## much faster than the level loads): how many frames it took, the bar in every frame, whether it only grew and whether
## the game was paused meanwhile.
func _wait_for_change(max_msec := 30000) -> Dictionary:
	var bar := PackedFloat32Array()
	var grew := true
	var paused := false
	var frames := 0
	# The previous value at full precision: the packed array keeps 32-bit floats.
	var previous := 0.0
	var start := Time.get_ticks_msec()
	while _levels.is_changing() and Time.get_ticks_msec() - start < max_msec:
		await _tree.process_frame
		frames += 1
		var shown := _loading.get_shown_progress()
		grew = grew and shown >= previous
		previous = shown
		bar.append(shown)
		paused = paused or _tree.paused
	return {frames = frames, bar = bar, grew = grew, paused = paused}


## A set of levels, as a network server holds them: the meadow comes at once, the island in the background, each in a
## world of its own. A second request for the island, the meadow again (also by a path through ".."), no such file and
## a file that is no scene are refused; a scene that is no level fails, with an error. A level is known by its file
## however its path is written, by "uid://" too. A body on the meadow moved to the island's arrival point is in the
## island's world only, and the set knows the level of a node; a level removed goes with its world.
func _check_level_set() -> void:
	print("\n== a set of levels in worlds of their own")
	_set = LevelSet.new()
	_set.initial_level = MEADOW
	var made: Array[Node3D] = []
	var made_outside := [true]
	_set.level_made.connect(func(level: Node3D) -> void:
		made.append(level)
		made_outside[0] = made_outside[0] and not level.is_inside_tree() and _set.get_level(MEADOW if made.size() == 1
				else ISLAND) == level)
	var leaving_in_place := [false]
	_set.level_leaving.connect(func(level: Node3D) -> void:
		leaving_in_place[0] = level.is_inside_tree() and _set.get_level(MEADOW) == null)
	_tree.root.add_child(_set)
	var meadow := _set.get_level(MEADOW)
	var added: Array[Node3D] = []
	var failed: Array[Error] = []
	_set.level_added.connect(func(level: Node3D) -> void: added.append(level))
	_set.level_add_failed.connect(func(_path: String, error: Error) -> void: failed.append(error))
	var results := [_set.add_level(ISLAND), _set.add_level(ISLAND), _set.add_level(MEADOW),
			_set.add_level("res://shared/world/levels/../levels/world/world.tscn"), _set.add_level("res://no_such_level.tscn"),
			_set.add_level("res://icon.svg")]
	var files := [LevelSet.file_of(ResourceUID.id_to_text(ResourceLoader.get_resource_uid(ISLAND))),
			LevelSet.file_of("res://shared/world/levels/../levels/world/./world.tscn")]
	_tree.call(&"expect_error", "could not be added")
	var not_a_level := _set.add_level("res://gdscript/ui/action_prompt.tscn")
	# The island loads in the background. Without a window the frames run much faster than a level loads, and a busy
	# machine slows the load down: wait by real time, as _wait_for_change() does.
	var start := Time.get_ticks_msec()
	while not (added.size() == 1 and failed.size() == 1) and Time.get_ticks_msec() - start < 30000:
		await _tree.process_frame
	var missed: Array = _tree.call(&"take_expected_errors")
	var island := _set.get_level(ISLAND)
	if island == null:
		_expect(false, "the island is added within 30 s (added %s, failed %s)" % [added, failed.map(error_string)])
		_set.queue_free()
		_set = null
		return
	var body := (load("res://gdscript/player/player.tscn") as PackedScene).instantiate() as GroundCharacter
	_set.move_into(body, meadow, Transform3D.IDENTITY)
	await _ticks(2)
	var arrival := _set.find_spawn_point(island)
	_set.move_into(body, island, Transform3D(Basis.IDENTITY, arrival.global_position))
	await _ticks(2)
	var worlds_apart: bool = meadow != null and island != null \
			and meadow.get_world_3d() != island.get_world_3d() and island.get_world_3d() != _player.get_world_3d()
	var on_island := _found_at(island.get_world_3d(), arrival.global_position, [body.get_rid()])
	var on_meadow := _found_at(meadow.get_world_3d(), Vector3.ZERO, [body.get_rid()])
	var level_of: bool = _set.get_level_of(body) == island and _set.get_level_of(meadow) == meadow \
			and _set.get_level_of(_player) == null and _set.get_container(island).is_ancestor_of(body)
	var made_first: bool = made == [meadow, island] and made_outside[0]
	_set.remove_level(meadow)
	await _tree.process_frame
	print("results %s, not a level %s, added %s, failed %s, the error reported %s; worlds apart %s; the body on the "
			% [results.map(error_string), error_string(not_a_level), added, failed.map(error_string), missed.is_empty(),
			worlds_apart] + "island %s, on the meadow %s; levels of nodes %s; the meadow gone %s, the levels %s" % [
			on_island, on_meadow, level_of, _set.get_level(MEADOW) == null and not is_instance_valid(meadow),
			_set.get_levels()])
	print("the files of the island's uid and of a path through \"..\": %s" % [files])
	_expect(results == [OK, ERR_BUSY, ERR_ALREADY_EXISTS, ERR_ALREADY_EXISTS, ERR_FILE_NOT_FOUND, ERR_INVALID_PARAMETER]
			and not_a_level == OK and failed == [ERR_INVALID_DATA] and missed.is_empty(),
			"the set refuses what it cannot add, and a scene that is no level fails with an error")
	_expect(files == [ISLAND, MEADOW], "a level is known by its file, however its path is written")
	_expect(added == [island] and worlds_apart,
			"the meadow comes at once and the island later, each in a world of its own")
	_expect(on_island and not on_meadow and level_of, "a body moved to the island is in the island's world only")
	_expect(_set.get_level(MEADOW) == null and not is_instance_valid(meadow) and _set.get_levels() == [island],
			"a level removed goes with its world")
	_expect(made_first and leaving_in_place[0],
			"each level is announced made before it enters the tree, and leaving while its nodes are still there")
	body.queue_free()
	await _ticks(2)


## The island of the set of levels that _check_level_set() built, for the checks after it; null, with the failure
## reported for [param check], if the set never got it.
func _set_island(check: String) -> Node3D:
	var island: Node3D = _set.get_level(ISLAND) if _set != null else null
	if island == null:
		_expect(false, "%s: the set of levels has no island" % check)
	return island


## Free places at the island's arrival point, with the ranger out of the way: characters stand on the point and on the
## places beside it, a crate on the place behind it; a newcomer goes to the nearest free place, behind and to the right,
## on the ground, the spacing of the point away from the others. With a body ignored, its place is free.
func _check_free_places() -> void:
	print("\n== free places at a spawn point")
	var island := _set_island("free places at a spawn point")
	if island == null:
		return
	var spawn := _set.find_spawn_point(island)
	var ranger := island.find_child("IslandPatrol", true, false) as PatrolActor
	ranger.controller.stop()
	ranger.character.teleport(ranger.route.global_transform * ranger.route.curve.get_point_position(0))
	var container := _set.get_container(island)
	var others: Array[GroundCharacter] = [_dummy(container, spawn.global_position),
			_dummy(container, _spot(spawn, Vector2(1, 0))), _dummy(container, _spot(spawn, Vector2(-1, 0)))]
	var crate := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3.ONE
	shape.shape = box
	crate.add_child(shape)
	crate.position = _spot(spawn, Vector2(0, 1)) + Vector3.UP * 0.5
	container.add_child(crate)
	# The physics server moves the bodies put there at its next step.
	await _ticks(2)
	var newcomer := (load("res://gdscript/player/player.tscn") as PackedScene).instantiate() as GroundCharacter
	var place := spawn.find_free_place(newcomer)
	var second := spawn.find_free_place(newcomer)
	var on_spawn := spawn.find_free_place(newcomer, [others[0].get_rid()])
	newcomer.free()
	var nearest := INF
	for other in others:
		var apart := place - other.global_position
		nearest = minf(nearest, Vector2(apart.x, apart.z).length())
	var expected := _spot(spawn, Vector2(1, 1))
	print("the newcomer at %s (expected %s), the nearest character %.3f m; the next place given %s; with the character "
			% [place, expected, nearest, second] + "on the point ignored %s (the point %s)" % [on_spawn,
			spawn.global_position])
	_expect(place.distance_to(expected) < 0.01 and nearest >= spawn.spacing - 0.01,
			"a newcomer takes the nearest free place, past characters and a crate, on the ground")
	_expect(second.distance_to(place) > 0.5, "a place given in this physics step is not given again")
	_expect(on_spawn.distance_to(spawn.global_position) < 0.01, "with the character on it ignored, the point is free")
	for other in others:
		other.queue_free()
	crate.queue_free()
	await _ticks(2)


## Free places around any point, as beside a network game's host: the host's own place is taken, a place inside an area
## that sees the body is not free, one that does not see it is; with areas not looked at the area's place is free; with
## no free place the answer is NAN. A spawn point inside an area gives the place beside it.
func _check_places_around() -> void:
	print("\n== free places around a point, out of the areas that would notice the body")
	var fixture := _reservation_world()
	var level: Node3D = fixture.level
	var host := _reservation_capsule(0.35, 1.8)
	level.add_child(host)
	var sees := _area_at(level, Vector3(1.5, 0.0, 0.0), 0.5, 2)
	_area_at(level, Vector3(-1.5, 0.0, 0.0), 0.5, 4)
	await _ticks(2)
	var newcomer := _reservation_capsule(0.35, 1.8)
	var origin := Transform3D.IDENTITY
	var none: Array[RID] = []
	var beside := SpawnPoint.find_free_place_around(level, origin, newcomer, Basis(), none)
	await _ticks(1)
	var into_area := SpawnPoint.find_free_place_around(level, origin, newcomer, Basis(), none, 1.5, false)
	await _ticks(1)
	(sees.get_child(0) as CollisionShape3D).shape.set(&"radius", 40.0)
	var everywhere := SpawnPoint.find_free_place_around(level, origin, newcomer, Basis(), none)
	(sees.get_child(0) as CollisionShape3D).shape.set(&"radius", 0.5)
	await _ticks(1)
	var point := SpawnPoint.new()
	point.position = Vector3(1.5, 0.0, 6.0)
	level.add_child(point)
	_area_at(level, point.position, 0.5, 2)
	await _ticks(2)
	var at_point := point.find_free_place(newcomer)
	print("beside the host %s; with areas not looked at %s; areas everywhere %s; at a point in an area %s" % [beside,
			into_area, everywhere, at_point])
	_expect(beside.distance_to(Vector3(-1.5, 0.0, 0.0)) < 0.01,
			"past the host's own place and an area that sees the body, to an area that does not")
	_expect(into_area.distance_to(Vector3(1.5, 0.0, 0.0)) < 0.01, "with areas not looked at, the area's place is free")
	_expect(is_nan(everywhere.y), "with no free place the answer is NAN")
	_expect(at_point.distance_to(point.position + Vector3(1.5, 0.0, 0.0)) < 0.01,
			"a spawn point inside an area gives the place beside it")
	newcomer.free()
	fixture.view.queue_free()
	await _ticks(2)


## A monitoring area with a sphere of [param radius] at [param at] under [param level], on no layer of its own and
## seeing [param mask], as a portal or a use zone is.
static func _area_at(level: Node3D, at: Vector3, radius: float, mask: int) -> Area3D:
	var area := Area3D.new()
	area.collision_layer = 0
	area.collision_mask = mask
	var collision := CollisionShape3D.new()
	var sphere := SphereShape3D.new()
	sphere.radius = radius
	collision.shape = sphere
	collision.position.y = 0.5
	area.add_child(collision)
	area.position = at
	level.add_child(area)
	return area


## A flat private world for checking pending placement geometry without level props or live characters.
func _reservation_world() -> Dictionary:
	var view := SubViewport.new()
	view.own_world_3d = true
	_tree.root.add_child(view)
	var level := Node3D.new()
	view.add_child(level)
	var floor_body := StaticBody3D.new()
	floor_body.position.y = -0.5
	var collision := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(80, 1, 80)
	collision.shape = box
	floor_body.add_child(collision)
	level.add_child(floor_body)
	return {view = view, level = level}


## An unattached capsule whose feet are at its origin and whose shape can be reserved before physics sees it.
static func _reservation_capsule(radius: float, height: float) -> CharacterBody3D:
	var body := CharacterBody3D.new()
	body.collision_layer = 2
	body.collision_mask = 3
	var collision := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = radius
	capsule.height = height
	collision.shape = capsule
	collision.position.y = height * 0.5
	body.add_child(collision)
	return body


## Same-step places account for enabled shapes, local transforms and other points in the same world.
func _check_reserved_shapes() -> void:
	print("\n== pending spawn shapes and independent worlds")
	var fixture := _reservation_world()
	var separate := _reservation_world()
	await _ticks(2)
	var points: Array[SpawnPoint] = []
	var places: Array[Vector3] = []
	for variant in 4:
		var point := SpawnPoint.new()
		point.position.x = -12.0 + variant * 6.0
		point.spacing = 1.5 if variant == 1 else 0.5
		fixture.level.add_child(point)
		points.append(point)
		var first := _reservation_capsule(1.0 if variant == 1 else 0.35, 2.2 if variant == 1 else 1.8)
		var second := _reservation_capsule(1.0 if variant == 1 else 0.35, 2.2 if variant == 1 else 1.8)
		if variant == 2:
			for body in [first, second]:
				var collision := body.get_child(0) as CollisionShape3D
				var box := BoxShape3D.new()
				box.size = Vector3(0.2, 1, 2)
				collision.shape = box
				collision.position.y = 0.5
				body.rotation.y = PI * 0.25
		elif variant == 3:
			(first.get_child(0) as CollisionShape3D).position.x = 0.25
			(second.get_child(0) as CollisionShape3D).position.x = -0.25
			var disabled := CollisionShape3D.new()
			var sphere := SphereShape3D.new()
			sphere.radius = 0.6
			disabled.shape = sphere
			disabled.position.y = 0.9
			disabled.disabled = true
			first.add_child(disabled)
		var at := point.find_free_place(first)
		places.append(at)
		# A reservation keeps its shape alive even if the original, still-unattached body is released.
		first.free()
		var next := point.find_free_place(second)
		if variant < 2:
			var diameter := 2.0 if variant == 1 else 0.7
			_expect(at.distance_to(next) >= diameter - 0.001,
					"same-step capsules do not overlap at small spacing or with larger supported bodies")
		elif variant == 2:
			_expect(next.distance_to(at + Vector3(0.5, 0, 0)) < 0.001,
					"rotated thin shapes use their actual geometry, preserving the nearest free candidate")
		else:
			_expect(next.distance_to(at + Vector3(-0.5, 0, 0)) < 0.001,
					"reservation queries preserve local shape offsets and omit disabled shapes")
		second.free()
	var nearby := SpawnPoint.new()
	nearby.position = places[0] + Vector3(0.2, 0, 0)
	nearby.spacing = 0.5
	fixture.level.add_child(nearby)
	var body := _reservation_capsule(0.35, 1.8)
	var adjacent := nearby.find_free_place(body)
	_expect(adjacent.distance_to(places[0]) >= 0.699,
			"different spawn points in one world respect pending occupied geometry")
	var other := SpawnPoint.new()
	other.position = places[0]
	separate.level.add_child(other)
	_expect(other.find_free_place(body).distance_to(places[0]) < 0.001,
			"matching coordinates in separate worlds have independent reservations")
	await _ticks(2)
	_expect(points[0].find_free_place(body).distance_to(places[0]) < 0.001,
			"the next physics step releases pending places that have no physical occupant")
	var reserved_shape: WeakRef = weakref((body.get_child(0) as CollisionShape3D).shape)
	body.free()
	fixture.view.queue_free()
	separate.view.queue_free()
	await _ticks(2)
	_expect(reserved_shape.get_ref() == null, "unloading the world releases its last reserved spawn shape")


## World geometry and reservations use the same current or explicit future basis, without turning the live body.
func _check_spawn_parent_basis() -> void:
	for variant in 3:
		var attached := variant == 1
		var explicit := variant == 2
		var fixture := _reservation_world()
		var point := SpawnPoint.new()
		point.spacing = 0.5
		fixture.level.add_child(point)
		var blocker := StaticBody3D.new()
		blocker.position = Vector3(0.8, 0.5, 0)
		var obstacle_shape := CollisionShape3D.new()
		var obstacle_box := BoxShape3D.new()
		obstacle_box.size = Vector3(0.25, 1, 0.25)
		obstacle_shape.shape = obstacle_box
		blocker.add_child(obstacle_shape)
		fixture.level.add_child(blocker)
		var pivot := Node3D.new()
		pivot.rotation.y = PI * 0.5
		fixture.level.add_child(pivot)
		var body := CharacterBody3D.new()
		body.collision_mask = 1
		body.position = Vector3(0, 0, 10)
		var collision := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = Vector3(0.2, 1, 2)
		collision.shape = box
		collision.position.y = 0.5
		body.add_child(collision)
		if attached:
			pivot.add_child(body)
		elif not explicit:
			body.rotation.y = PI * 0.5
		await _ticks(3)
		var basis := Basis(Vector3.UP, PI * 0.5) if explicit else (body.global_basis if attached else body.basis)
		var first := point.find_free_place_with_basis(body, basis) if explicit else point.find_free_place(body)
		var query := PhysicsShapeQueryParameters3D.new()
		query.shape = box
		query.transform = Transform3D(basis, first + Vector3.UP * 0.05) * collision.transform
		query.collision_mask = 1
		query.exclude = [body.get_rid()]
		var hits := (fixture.level as Node3D).get_world_3d().direct_space_state.intersect_shape(query)
		_expect(first.distance_to(Vector3(-0.5, 0, 0)) < 0.001 and hits.is_empty(),
				"the nearest spawn position clears the actual shape of an attached or unattached rotated body")
		body.free()
		var newcomer := CharacterBody3D.new()
		newcomer.collision_mask = 1
		if not explicit:
			newcomer.rotation.y = PI * 0.5
		collision = CollisionShape3D.new()
		collision.shape = box
		collision.position.y = 0.5
		newcomer.add_child(collision)
		var next := (point.find_free_place_with_basis(newcomer, basis) if explicit
				else point.find_free_place(newcomer))
		_expect(next.distance_to(Vector3(0, 0, 0.5)) < 0.001,
				"the same world orientation reserves the first shape without blocking a nearer free row")
		if explicit:
			_expect(newcomer.basis.is_equal_approx(Basis.IDENTITY),
					"querying a future basis leaves the body's live collision orientation untouched")
		newcomer.free()
		fixture.view.queue_free()
		await _ticks(2)


## A body in the island's pad, of no traveller group: the pad has it, though it has no traveller; a body beside the pad
## it has not. Two bodies that swap places in one physics frame: the pad has the one now in it at once, and not the one
## that left; nor a body moved into another world, nor any body while the pad does not monitor.
func _check_portal_body() -> void:
	print("\n== a body standing in a pad")
	var island := _set_island("a body standing in a pad")
	if island == null:
		return
	var pad := island.find_children("*", "Area3D", true, false).filter(
			func(node: Node) -> bool: return node is LevelPortal).front() as LevelPortal
	var container := _set.get_container(island)
	var inside := _dummy(container, pad.global_position)
	var beside := _dummy(container, pad.global_position + Vector3(4, 0, 0))
	await _ticks(3)
	var found := [pad.has_body(inside), pad.has_body(beside), pad.has_traveller()]
	# Before the physics server has moved either: a server checks a command right after the frame its body moved in.
	inside.global_position = pad.global_position + Vector3(4, 0, 0)
	beside.global_position = pad.global_position
	beside.rotation.y = PI * 0.5
	var swapped := [pad.has_body(inside), pad.has_body(beside)]
	pad.monitoring = false
	var unwatched := pad.has_body(beside)
	pad.monitoring = true
	# Into another world, as a set of levels moves a character to another level: before the pad's next physics step.
	var other_world := SubViewport.new()
	other_world.own_world_3d = true
	_tree.root.add_child(other_world)
	container.remove_child(beside)
	other_world.add_child(beside)
	var after_move := pad.has_body(beside)
	print("in the pad %s, beside it %s, travellers %s; swapped in one frame %s; not monitoring %s; moved into another"
			% [found[0], found[1], found[2], swapped, unwatched] + " world, in the pad %s" % after_move)
	_expect(found == [true, false, false], "the pad knows a body standing in it, whatever its group")
	_expect(swapped == [false, true], "the pad knows at once a body moved into it and one moved out, in the same frame")
	_expect(not unwatched, "a pad that does not monitor has no body")
	_expect(not after_move, "a body moved into another world is no longer in the pad, at once")
	other_world.queue_free()
	_set.queue_free()
	_set = null
	await _ticks(2)


## A level host freed in the middle of a change, and a set of levels freed while it adds a level, wait for the load and
## take it from the loader, without an error: a load left to the loader ends in errors and leaked resources when the
## game quits.
func _check_freed_while_loading() -> void:
	print("\n== freed while a level loads")
	var errors := _error_count()
	var view := SubViewport.new()
	view.own_world_3d = true
	_tree.root.add_child(view)
	var host := LevelHost.new()
	host.pause_game = false
	var meadow := (load(MEADOW) as PackedScene).instantiate() as Node3D
	host.add_child(meadow)
	host.initial_level = meadow
	view.add_child(host)
	await _tree.process_frame
	host.change_level(ISLAND)
	await _tree.process_frame
	var host_loading := ResourceLoader.load_threaded_get_status(ISLAND) == ResourceLoader.THREAD_LOAD_IN_PROGRESS
	# Freed at the end of the frame, as a game frees it: not while the signal its change awaits is being emitted.
	host.queue_free()
	await _tree.process_frame
	var after_host := ResourceLoader.load_threaded_get_status(ISLAND)
	var level_set := LevelSet.new()
	view.add_child(level_set)
	level_set.add_level(ISLAND)
	await _tree.process_frame
	var set_loading := level_set.is_loading(ISLAND)
	level_set.queue_free()
	await _tree.process_frame
	var after_set := ResourceLoader.load_threaded_get_status(ISLAND)
	view.queue_free()
	await _frames(3)
	print("the host: loading when freed %s, the loader's status then %d; the set: %s, %d; errors %d" % [host_loading,
		after_host, set_loading, after_set, _error_count() - errors])
	_expect(host_loading and set_loading and after_host == ResourceLoader.THREAD_LOAD_INVALID_RESOURCE
			and after_set == ResourceLoader.THREAD_LOAD_INVALID_RESOURCE and _error_count() == errors,
			"a host or a set freed while a level loads takes the load from the loader")


## A character of the player's scene in [param parent], made at [param at].
static func _dummy(parent: Node, at: Vector3) -> GroundCharacter:
	var body := (load("res://gdscript/player/player.tscn") as PackedScene).instantiate() as GroundCharacter
	body.position = at
	parent.add_child(body)
	return body


## Whether a physics query in [param world] finds one of [param bodies] at [param point], 0.9 m above it, in the middle
## of a capsule.
static func _found_at(world: World3D, point: Vector3, bodies: Array[RID]) -> bool:
	var query := PhysicsPointQueryParameters3D.new()
	query.position = point + Vector3.UP * 0.9
	query.collision_mask = 0xffffffff
	for hit: Dictionary in world.direct_space_state.intersect_point(query):
		if hit.rid in bodies:
			return true
	return false


## The place [param spot] of [param spawn]: across it to the right (x) and behind it (y), in its spacing.
static func _spot(spawn: SpawnPoint, spot: Vector2) -> Vector3:
	return spawn.global_position + (spawn.global_basis.x.normalized() * spot.x
			+ spawn.global_basis.z.normalized() * spot.y) * spawn.spacing


## The navigation map has [param level]: the point of the map closest to the hero belongs to a region of the level, and
## a path from the hero to 4 m aside is found.
func _has_navigation_of(level: Node3D) -> bool:
	var map := level.get_world_3d().navigation_map
	var from := _player.global_position
	var regions := level.find_children("*", "NavigationRegion3D", true, false).map(
			func(region: Node) -> RID: return (region as NavigationRegion3D).get_rid())
	var owner := NavigationServer3D.map_get_closest_point_owner(map, from)
	var path := NavigationServer3D.map_get_path(map, from, from + Vector3(4, 0, 0), true)
	return owner in regions and path.size() >= 2


## The portal of the current level.
func _get_portal() -> LevelPortal:
	return _levels.get_current_level().find_children("*", "Area3D", true, false).filter(
			func(node: Node) -> bool: return node is LevelPortal).front()


## The place titled [param title] on the current level.
func _find_place(title: String) -> PointOfInterest:
	for node: Node in _tree.get_nodes_in_group(PointOfInterest.GROUP):
		if (node as PointOfInterest).title == title and _levels.get_current_level().is_ancestor_of(node):
			return node
	return null


## The bar at the start, at a quarter, in the middle and at the end of the change.
static func _bar_summary(bar: PackedFloat32Array) -> String:
	if bar.is_empty():
		return "[]"
	var points := PackedStringArray()
	for share: float in [0.0, 0.25, 0.5, 1.0]:
		points.append("%.2f" % bar[mini(int(share * (bar.size() - 1)), bar.size() - 1)])
	return "[%s]" % ", ".join(points)
