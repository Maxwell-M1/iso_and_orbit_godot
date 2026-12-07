@tool
class_name LevelHost
extends Node3D
## Holds the current level, the scene of the world: its ground, props, navigation and light. The level changes here
## ([method change_level]), behind a loading screen ([member loading_screen]), while the rest of the game stays: the
## player's character and the interface are siblings of the host, not parts of a level. The level the game starts on
## is a child placed in the editor ([member initial_level]); the host does not announce it, the game sets it up itself
## ([method get_current_level], [method find_spawn_point]).
##
## A change starts in the frame after the request, not inside it (a portal asks from a physics callback, where a level
## must not leave the tree), and goes like this:
## 1. [signal level_change_started]: the game hides what should not be in the picture and takes the controls away.
## 2. The game is paused ([member SceneTree.paused]), unless it already is or [member pause_game] is off, and the
##    loading screen covers it.
## 3. The level scene loads in the background ([method ResourceLoader.load_threaded_request]); the screen shows how far.
## 4. [signal level_built]: the new level is made, not in the tree yet. A held change waits here until
##    [method release_change] ([method change_level]).
## 5. [signal level_leaving]: the old level leaves the tree and is freed, the new one takes its place, and
##    [signal level_loaded] tells the game where to put the character: at the spawn point ([SpawnPoint]) asked for.
## 6. The navigation map takes in the new level ([member navigation_timeout]). Then the pause ends, and behind the
##    screen the first frames are drawn ([member warmup_frames]): shaders compile and the character settles before
##    anyone sees it.
## 7. The screen goes away, and [signal level_change_finished]: the controls come back.
##
## [method cancel_change] ends a change at any of these steps ([signal level_change_cancelled]): before step 5 the old
## level stays, after it the new one. A host that leaves the tree ends its change too, without a signal.
##
## The host ends only the pause it started, and the level changes while the game stands still, even if something let
## the game go on meanwhile. A window that pauses the game (a menu) opens after [signal level_change_finished]: opened
## during the change, it finds the game paused, leaves the pause to the host, and the game goes on behind it. The waits
## of the host go by real time, whatever [member Engine.time_scale] is, and its steps go on
## [signal SceneTree.process_frame], not in its own processing, which stands still in its own pause.
##
## The host connects the portals of the current level ([LevelPortal]), those added to it later too: their request to
## travel changes the level, and their travellers coming and going come out of the host ([signal portal_entered],
## [signal portal_exited]), so the game connects to one node, not to every level. The host knows nothing about the
## player, the camera or the interface: the game connects them to its signals.

## A change of the level to [param path] has started; the old level is still in place.
signal level_change_started(path: String)
## The new [param level] is made, not in the tree yet, and the old one is still in place: a game played over the
## network describes it now. A held change ([method change_level]) waits here for [method release_change]; a cancelled
## one frees it.
signal level_built(level: Node3D)
## [param level], the current one, leaves the tree now for the new level, and is freed at the end of the frame.
signal level_leaving(level: Node3D)
## The new [param level] is in place, and the old one is gone. Put the character at [param spawn]: the [SpawnPoint]
## asked for, or the level itself if it has no spawn point. The loading screen still covers the game.
signal level_loaded(level: Node3D, spawn: Node3D)
## The change is over: the loading screen is gone, and [param level] is the current one.
signal level_change_finished(level: Node3D)
## The level at [param path] could not be loaded or is not a [Node3D] scene: the current level stays.
signal level_change_failed(path: String, error: Error)
## The change to [param path] was cancelled ([method cancel_change]): before [signal level_leaving] the old level stays,
## after it the new one. It comes also for a change cancelled before it started.
signal level_change_cancelled(path: String)
## A traveller has entered [param portal] of the current level.
signal portal_entered(portal: LevelPortal)
## A traveller has left [param portal], or the occupied portal has left the current level.
signal portal_exited(portal: LevelPortal)
## [param portal] of the current level asks to travel ([signal LevelPortal.travel_requested]). With
## [member portals_change_level] the host changes the level for it; without, the game decides.
signal portal_travel_requested(portal: LevelPortal)

## Where a change is.
enum _Step {
	## No change.
	IDLE,
	## Accepted: it starts in the next frame in the tree.
	STARTING,
	## The loading screen comes over the game.
	OPENING,
	## The level scene loads.
	LOADING,
	## The new level is made; a held change waits.
	BUILT,
	## The old level goes and the new one comes: a cancel waits for the end of it.
	SWAPPING,
	## The navigation map takes in the new level.
	NAVIGATION,
	## The first frames of the new level are drawn behind the screen.
	WARMUP,
	## The screen stays for its shortest time.
	SHOWING,
	## The loading screen goes.
	CLOSING,
}

# How much of the bar each stage fills: the files, the level built, the navigation; the warm-up fills the rest.
const _FILES_SHARE := 0.85
const _BUILT_SHARE := 0.9
const _NAVIGATION_SHARE := 0.95

## The level the game starts on: a child of the host. Not set: the first child that is a [Node3D]. Set it when the host
## has other 3D children (a marker, a light), so that the order of the children does not decide.
@export var initial_level: Node3D:
	set(value):
		initial_level = value
		update_configuration_warnings()

## The screen over the game while a level loads. Without it the level changes in front of the player.
@export var loading_screen: LoadingScreen

## The loading screen stays at least this long, so that a fast load does not flash it.
@export_range(0.0, 5.0, 0.05, "suffix:s") var min_loading_time := 0.6

## How many frames to draw the new level behind the screen before it goes: the shaders of the new level compile then,
## not in front of the player.
@export_range(0, 30, 1) var warmup_frames := 3

## The longest wait for the navigation map to take in the new level, with the game still paused, by the clock: until
## then a path would be searched on the old map, or on none. The wait ends as soon as every navigation region of the
## new level is in its map. 0: do not wait.
@export_range(0.0, 10.0, 0.1, "suffix:s") var navigation_timeout := 2.0

## Pause the game while the level changes ([member SceneTree.paused]), so that nothing moves before the new level is in
## place. Off: the game goes on behind the loading screen, as it must on a network server, and in a game played over
## the network, where the others play on.
@export var pause_game := true

## A portal's request to travel changes the level. Off: the host only reports it ([signal portal_travel_requested]), and
## the game decides: a game played over the network asks its server, and the server changes the level for everyone.
@export var portals_change_level := true

var _level: Node3D
var _step := _Step.IDLE
# Each request and each end of a change has a number of its own: a step that has called the game's code goes on only
# while the number is still its own.
var _run := 0
# Public cleanup callbacks cannot start a replacement while the host is leaving the tree.
var _leaving := false
# The change under way: the level file, the spawn point, the title, whether it is held, the error of a failed load,
# the shortest time of the screen (by the frames' real time, which goes on while the game is paused or slowed down),
# the level made and not in the tree yet, a cancel asked for during the swap, and the frames of the warm-up left.
var _path := ""
var _spawn_name := &"default"
var _title := ""
var _held := false
var _error := OK
var _shortest_time: SceneTreeTimer
var _built: Node3D
var _cancel_asked := false
var _warmup_left := 0
# The actual screen opened by this request, even if the exported assignment changes later.
var _change_screen: LoadingScreen
var _screen_owner: RefCounted
# The host has paused the game for the change under way: it ends only its own pause.
var _paused_here := false
# The level file of the change under way, until its background load is collected.
var _loading_path := ""
# Cancelled requests retain their background loads until collection or deletion of the host.
var _loading_paths: Array[String] = []
# The navigation wait: the map, whether it has changed, the regions of the new level and the deadline by the clock;
# it owns its global callback until it ends or the host leaves.
var _navigation_map := RID()
var _navigation_changed := false
var _regions: Array[NavigationRegion3D] = []
var _navigation_deadline := 0


func _enter_tree() -> void:
	_leaving = false
	if _step != _Step.IDLE:
		_listen()


func _ready() -> void:
	if Engine.is_editor_hint():
		return
	set_process(false)
	_level = initial_level if initial_level != null else _find_first_level()
	assert(_level == null or _level.get_parent() == self, "Initial Level must be a direct child.")
	if _level != null:
		_connect_portals(_level)
	get_tree().node_added.connect(_on_node_added)


func _exit_tree() -> void:
	if Engine.is_editor_hint():
		return
	_leaving = true
	_disconnect_navigation_wait()
	# Gone in the middle of a change (the game scene changed, for example): the change ends here, and so does the pause
	# of the host. A load that is over is collected; one still going is waited for when the host is freed.
	if _step != _Step.IDLE:
		_end()
		_let_screen_go(true)


func _notification(what: int) -> void:
	# Freed, also as the game quits, while its level still loads: a load left to the loader ends in errors and leaked
	# resources at exit.
	if what == NOTIFICATION_PREDELETE:
		_disconnect_navigation_wait()
		if is_instance_valid(_built) and _built.get_parent() == null:
			_built.free()
		for path in _loading_paths:
			if ResourceLoader.load_threaded_get_status(path) != ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
				ResourceLoader.load_threaded_get(path)
		_loading_paths.clear()


func _process(_delta: float) -> void:
	if Engine.is_editor_hint():
		return
	for path: String in _loading_paths.duplicate():
		if path != _loading_path:
			_collect(path)


## The level the game is on now; [code]null[/code] before the first one.
func get_current_level() -> Node3D:
	return _level


## A change is going on: from the request to [signal level_change_finished], [signal level_change_failed] or
## [signal level_change_cancelled].
func is_changing() -> bool:
	return _step != _Step.IDLE


## Change the level to the scene at [param path] and arrive at the spawn point [param spawn_name]; [param title] is the
## name of the place for the loading screen. [param held]: the change waits once the new level is made
## ([signal level_built]) until [method release_change]. Returns at once: [constant OK] if the request is accepted (its
## steps come after the call, over the next frames; outside the tree it waits for entry), [constant ERR_BUSY] while
## another change or the host's departure goes on, [constant ERR_FILE_NOT_FOUND] if there is no such file,
## [constant ERR_INVALID_PARAMETER] if it is not a scene. A load that fails later keeps the current level and comes as
## [signal level_change_failed].
func change_level(path: String, spawn_name := &"default", title := "", held := false) -> Error:
	if _step != _Step.IDLE or (_leaving and is_inside_tree()):
		return ERR_BUSY
	var file := LevelSet.file_of(path)
	if file.is_empty() or not ResourceLoader.exists(file):
		return ERR_FILE_NOT_FOUND
	if file.get_extension().to_lower() not in ResourceLoader.get_recognized_extensions_for_type("PackedScene"):
		return ERR_INVALID_PARAMETER
	# Reuse an unfinished cancelled load without requesting another reference from the loader.
	if file in _loading_paths:
		_collect(file)
	if file not in _loading_paths:
		var error := ResourceLoader.load_threaded_request(file)
		if error != OK:
			return error
		_loading_paths.append(file)
	_run += 1
	_step = _Step.STARTING
	_path = file
	_spawn_name = spawn_name
	_title = title
	_held = held
	_error = OK
	_cancel_asked = false
	_loading_path = file
	set_process(true)
	_listen()
	return OK


## Let a held change go on ([method change_level]): from [signal level_built] in the next frame, or without a stop if
## it has not got there yet. Returns [constant ERR_DOES_NOT_EXIST] when no held change goes on.
func release_change() -> Error:
	if _step == _Step.IDLE or not _held:
		return ERR_DOES_NOT_EXIST
	_held = false
	return OK


## Cancel the change going on, at any step: before the old level has gone ([signal level_leaving]) it stays and the
## level made for the change is freed; after, the new level stays and the waits left end at once. The pause the host
## started ends, its loading screen goes, and [signal level_change_cancelled] comes: a new change may start from it. A
## cancel asked for while the two levels are being swapped comes right after [signal level_loaded]. Returns
## [constant ERR_DOES_NOT_EXIST] when no change goes on.
func cancel_change() -> Error:
	if _step == _Step.IDLE:
		return ERR_DOES_NOT_EXIST
	if _step == _Step.SWAPPING:
		_cancel_asked = true
		return OK
	_cancel()
	return OK


## The spawn point named [param spawn_name] on [param level] (the current one if not given), or the "default" one if
## there is none by that name; [code]null[/code] if there is neither.
func find_spawn_point(spawn_name := &"default", level: Node3D = null) -> SpawnPoint:
	return SpawnPoint.find(level if level != null else _level, spawn_name)


func _listen() -> void:
	if is_inside_tree() and not get_tree().process_frame.is_connected(_advance):
		get_tree().process_frame.connect(_advance)


func _stop_listening() -> void:
	if is_inside_tree() and get_tree().process_frame.is_connected(_advance):
		get_tree().process_frame.disconnect(_advance)


## Takes the change as far as it gets in this frame. A step that calls the game's code (a signal, the screen, the pause,
## the tree) goes on only while its run number is still the change's: that code may have ended the change.
func _advance() -> void:
	while _step != _Step.IDLE and _step_once():
		pass


## Does one step; whether the next may go on in the same frame.
func _step_once() -> bool:
	match _step:
		_Step.STARTING:
			return _start()
		_Step.OPENING:
			return _opened()
		_Step.LOADING:
			return _loaded()
		_Step.BUILT:
			return not _held and _swap()
		_Step.NAVIGATION:
			return _navigated()
		_Step.WARMUP:
			return _warmed_up()
		_Step.SHOWING:
			return _shown_long_enough()
		_Step.CLOSING:
			return _closed()
	return false


func _start() -> bool:
	var run := _run
	_shortest_time = get_tree().create_timer(min_loading_time, true, false, true)
	level_change_started.emit(_path)
	if run != _run:
		return false
	_pause()
	if run != _run:
		return false
	if not is_instance_valid(loading_screen) or not loading_screen.is_inside_tree():
		_step = _Step.LOADING
		return true
	_change_screen = loading_screen
	_screen_owner = RefCounted.new()
	_change_screen._claim(_screen_owner)
	_step = _Step.OPENING
	_change_screen.open(_title)
	return run == _run


## The screen covers the game, or is no longer the change's: a screen may leave for good while its public override
## still waits, and the change then goes on without it.
func _opened() -> bool:
	var screen: Variant = _change_screen
	if is_instance_valid(screen) and screen.is_inside_tree() and screen._is_owned(_screen_owner) \
			and not screen.is_covering():
		return false
	_step = _Step.LOADING
	return true


func _loaded() -> bool:
	var run := _run
	var progress := [0.0]
	var status := ResourceLoader.load_threaded_get_status(_path, progress)
	if status == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
		_set_progress(progress[0] * _FILES_SHARE)
		return false
	var level := _build(_path, status)
	if level == null:
		_fail(ERR_CANT_OPEN if status != ResourceLoader.THREAD_LOAD_LOADED else ERR_INVALID_DATA, "could not be loaded")
		return run == _run
	_built = level
	_step = _Step.BUILT
	_set_progress(_BUILT_SHARE)
	if run != _run:
		return false
	level_built.emit(level)
	return run == _run


## The old level leaves the tree (it is freed at the end of the frame), the new one takes its place.
func _swap() -> bool:
	var run := _run
	var level := _built
	if not is_instance_valid(level) or level.is_inside_tree() or level.get_parent() != null:
		_built = null
		_fail(ERR_INVALID_DATA, "was taken away before it came into place")
		return run == _run
	# Paused again if something let the game go on meanwhile (a window closed): the level changes while it stands still.
	_pause()
	if run != _run:
		return false
	_step = _Step.SWAPPING
	var previous := _level
	var had_navigation := previous != null and _has_navigation(previous)
	if previous != null:
		level_leaving.emit(previous)
		if run != _run:
			return false
		# Its portals report the traveller leaving as the level goes: that is not the traveller walking away.
		_disconnect_portals(previous)
		_level = null
		remove_child(previous)
		if is_instance_valid(previous):
			previous.queue_free()
		if run != _run:
			return false
	_built = null
	_level = level
	add_child(level)
	if run != _run:
		return false
	_connect_portals(level)
	var spawn: Node3D = find_spawn_point(_spawn_name, level)
	if spawn == null or (spawn as SpawnPoint).spawn_name != _spawn_name:
		push_warning("LevelHost: \"%s\" has no spawn point \"%s\"; the character arrives at %s." % [_path, _spawn_name,
				"\"default\"" if spawn != null else "the origin of the level"])
		if spawn == null:
			spawn = level
	_step = _Step.NAVIGATION
	_begin_navigation(had_navigation or _has_navigation(level))
	level_loaded.emit(level, spawn)
	if run != _run:
		return false
	if _cancel_asked:
		_cancel()
		return false
	return true


func _navigated() -> bool:
	if _navigation_deadline != 0 and Time.get_ticks_msec() < _navigation_deadline \
			and not (_navigation_changed and _are_in_maps(_regions)):
		return false
	_disconnect_navigation_wait()
	var run := _run
	_set_progress(_NAVIGATION_SHARE)
	if run != _run:
		return false
	_step = _Step.WARMUP
	_warmup_left = warmup_frames
	_resume()
	return run == _run


func _warmed_up() -> bool:
	if _warmup_left > 0:
		_warmup_left -= 1
		return false
	_step = _Step.SHOWING
	return true


func _shown_long_enough() -> bool:
	if _shortest_time != null and _shortest_time.time_left > 0.0:
		return false
	var run := _run
	_set_progress(1.0)
	if run != _run:
		return false
	_close()
	return run == _run


## The screen of the change has gone, or is no longer the change's: the change is over.
func _closed() -> bool:
	var screen: Variant = _change_screen
	if is_instance_valid(screen) and screen.is_inside_tree() and screen._is_owned(_screen_owner) and screen.is_open():
		return false
	var level := _level
	var path := _path
	var error := _error
	_change_screen = null
	_screen_owner = null
	_run += 1
	_step = _Step.IDLE
	_stop_listening()
	if error != OK:
		level_change_failed.emit(path, error)
	else:
		level_change_finished.emit(level)
	return false


## The new level cannot come: the current one stays, the pause ends, and the change ends when its screen has gone.
func _fail(error: Error, what: String) -> void:
	push_error("LevelHost: the level \"%s\" %s (%s)." % [_path, what, error_string(error)])
	_error = error
	_step = _Step.CLOSING
	var run := _run
	_resume()
	if run == _run:
		_close()


## The last step: the screen the change opened goes away.
func _close() -> void:
	_step = _Step.CLOSING
	var screen: Variant = _change_screen
	if is_instance_valid(screen):
		screen._close_owned(_screen_owner)


## Ends the change for [method cancel_change].
func _cancel() -> void:
	var path := _path
	_end()
	_let_screen_go(false)
	level_change_cancelled.emit(path)


## The change ends here: the level made for it and not in place is freed, its load collected when it is over, the
## waits dropped and the pause of the host ended.
func _end() -> void:
	_run += 1
	_step = _Step.IDLE
	_held = false
	_shortest_time = null
	_stop_listening()
	_disconnect_navigation_wait()
	if is_instance_valid(_built) and _built.get_parent() == null:
		_built.free()
	_built = null
	var path := _loading_path
	_loading_path = ""
	_collect(path)
	_resume()


## The change lets its screen go: at once ([param at_once]: the host leaves), or by the screen's own closing.
func _let_screen_go(at_once: bool) -> void:
	var screen: Variant = _change_screen
	var token := _screen_owner
	_change_screen = null
	_screen_owner = null
	if not is_instance_valid(screen) or token == null:
		return
	if at_once:
		screen._cancel_owned(token)
	else:
		screen._close_owned(token)


## The loaded level scene, built: its root, if it is a [Node3D]; otherwise [code]null[/code].
func _build(path: String, status: ResourceLoader.ThreadLoadStatus) -> Node3D:
	# Collected even when the load has failed: until then the loader keeps the failure, and the next request of the
	# file would fail too, even after the file is mended.
	var scene := _collect(path) as PackedScene
	if status != ResourceLoader.THREAD_LOAD_LOADED or scene == null:
		return null
	var root := scene.instantiate()
	if root != null and not root is Node3D:
		root.free()
		return null
	return root as Node3D


## Takes the result of the background load of [param path] from the loader, if the load is over: the resource, or
## [code]null[/code] if the load has failed. A load still going is left alone.
func _collect(path: String) -> Resource:
	if path not in _loading_paths:
		return null
	var status := ResourceLoader.load_threaded_get_status(path)
	if status == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
		return null
	_loading_paths.erase(path)
	if _loading_paths.is_empty():
		set_process(false)
	if _loading_path == path:
		_loading_path = ""
	if status == ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
		return null
	return ResourceLoader.load_threaded_get(path)


## Pauses the game for the change, unless it is paused already or the host must not pause it ([member pause_game]).
func _pause() -> void:
	if pause_game and not get_tree().paused:
		_paused_here = true
		get_tree().paused = true


## Ends the pause the host has started.
func _resume() -> void:
	if _paused_here:
		_paused_here = false
		get_tree().paused = false


## Starts waiting, if [param wanted], until the navigation map of this world has taken in the new level, but not longer
## than [member navigation_timeout]: until the map has changed since the old level left, and every region of the new
## level is in its map.
func _begin_navigation(wanted: bool) -> void:
	_navigation_deadline = 0
	if not wanted or navigation_timeout <= 0.0:
		return
	_navigation_map = get_world_3d().navigation_map
	_navigation_changed = false
	_regions = _get_regions(_level)
	NavigationServer3D.map_changed.connect(_on_map_changed)
	# By the clock: the navigation server builds the map in threads of its own, whatever the pace of the frames.
	_navigation_deadline = Time.get_ticks_msec() + roundi(navigation_timeout * 1000.0)


func _on_map_changed(map: RID) -> void:
	_navigation_changed = _navigation_changed or map == _navigation_map


## Releases the global signal connection of the navigation wait.
func _disconnect_navigation_wait() -> void:
	if NavigationServer3D.map_changed.is_connected(_on_map_changed):
		NavigationServer3D.map_changed.disconnect(_on_map_changed)
	_regions.clear()
	_navigation_deadline = 0


func _set_progress(value: float) -> void:
	var screen: Variant = _change_screen
	if is_instance_valid(screen) and screen._is_owned(_screen_owner):
		screen.set_progress(value)


func _connect_portals(level: Node3D) -> void:
	for portal in _get_portals(level):
		_connect_portal(portal)


func _connect_portal(portal: LevelPortal) -> void:
	if portal.travel_requested.is_connected(_on_travel_requested):
		return
	portal.travel_requested.connect(_on_travel_requested)
	portal.traveller_entered.connect(_on_traveller_entered.bind(portal))
	portal.traveller_exited.connect(_on_traveller_exited.bind(portal))
	portal.tree_exiting.connect(_on_portal_departing.bind(portal))


func _disconnect_portals(level: Node3D) -> void:
	for portal in _get_portals(level):
		_disconnect_portal(portal)


func _disconnect_portal(portal: LevelPortal) -> void:
	for portal_signal: Signal in [portal.travel_requested, portal.traveller_entered, portal.traveller_exited,
			portal.tree_exiting]:
		for connection: Dictionary in portal_signal.get_connections():
			var callable: Callable = connection.callable
			if callable.get_object() == self:
				portal_signal.disconnect(callable)


func _on_portal_departing(portal: LevelPortal) -> void:
	var offered := _is_current_portal(portal) and portal.has_traveller()
	_disconnect_portal(portal)
	if offered:
		portal_exited.emit(portal)


func _is_current_portal(portal: LevelPortal) -> bool:
	return is_inside_tree() and not _leaving and _level != null and is_instance_valid(portal) \
			and portal.is_inside_tree() and _level.is_ancestor_of(portal)


func _get_portals(level: Node3D) -> Array[LevelPortal]:
	var portals: Array[LevelPortal] = []
	for node in get_tree().get_nodes_in_group(LevelPortal.GROUP):
		if level.is_ancestor_of(node):
			portals.append(node as LevelPortal)
	return portals


func _on_node_added(node: Node) -> void:
	# A portal put into the level while it is in place: one that opens after a quest, for example.
	if node is LevelPortal and _level != null and _level.is_ancestor_of(node):
		_connect_portal(node)


func _on_travel_requested(portal: LevelPortal) -> void:
	if not _is_current_portal(portal):
		return
	var run := _run
	portal_travel_requested.emit(portal)
	if not portals_change_level or run != _run or not _is_current_portal(portal):
		return
	var error := change_level(portal.target_level, portal.target_spawn, portal.title)
	if error != OK and error != ERR_BUSY:
		push_error("LevelHost: the portal \"%s\" leads to \"%s\": %s." % [portal.name, portal.target_level,
				error_string(error)])


func _on_traveller_entered(_body: Node3D, portal: LevelPortal) -> void:
	if _is_current_portal(portal):
		portal_entered.emit(portal)


func _on_traveller_exited(_body: Node3D, portal: LevelPortal) -> void:
	if _is_current_portal(portal):
		portal_exited.emit(portal)


static func _has_navigation(level: Node3D) -> bool:
	return not level.find_children("*", "NavigationRegion3D", true, false).is_empty()


## The navigation regions of [param level] that take part in navigation: on, with a navigation mesh that has polygons.
static func _get_regions(level: Node3D) -> Array[NavigationRegion3D]:
	var regions: Array[NavigationRegion3D] = []
	for node in level.find_children("*", "NavigationRegion3D", true, false):
		var region := node as NavigationRegion3D
		if region.enabled and region.navigation_layers != 0 and region.navigation_mesh != null \
				and region.navigation_mesh.get_polygon_count() > 0:
			regions.append(region)
	return regions


## Every one of [param regions] is in its navigation map: the map's closest point to a point of the region belongs to
## one of them. Before that the map holds what it had before the change, or nothing.
static func _are_in_maps(regions: Array[NavigationRegion3D]) -> bool:
	var ids: Array[RID] = []
	for region in regions:
		ids.append(region.get_rid())
	for region in regions:
		var id := region.get_rid()
		if NavigationServer3D.region_get_iteration_id(id) == 0:
			return false
		var point := NavigationServer3D.region_get_random_point(id, region.navigation_layers, false)
		if NavigationServer3D.map_get_closest_point_owner(region.get_navigation_map(), point) not in ids:
			return false
	return true


func _find_first_level() -> Node3D:
	for child: Node in get_children():
		if child is Node3D:
			return child
	return null


func _get_configuration_warnings() -> PackedStringArray:
	var warnings := PackedStringArray()
	if initial_level != null and initial_level.get_parent() != self:
		warnings.append("Initial Level must be a direct child of this host.")
	elif initial_level == null and get_children().filter(func(child: Node) -> bool: return child is Node3D).size() > 1:
		warnings.append("Several 3D children could be the start level: assign Initial Level.")
	return warnings
