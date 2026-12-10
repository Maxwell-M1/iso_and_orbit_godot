extends SceneTree
## Windowless checks of the demo: running and navigation, the world and the characters in it, the hero look, sprint and
## jump, what the character reports, stairs and slopes, mouse and keys, the camera and its arm, the settings window,
## interface languages, debug panels, levels and the teleport. The check suites are [code]tests/*_checks.gd[/code]
## (the base is [code]tests/check_suite.gd[/code]); they run in the order of [constant SUITES] on the same main scene,
## followed by the available [constant OPTIONAL_SUITES].
##
## Run from the project folder (never saves the player's settings, exit code 1 on failure):
##   godot --headless --fixed-fps 60 --path . --script res://tests/run_checks.gd
## Only some suites: parts of their names after "--":
##   godot --headless --fixed-fps 60 --path . --script res://tests/run_checks.gd -- camera input
##
## Any engine or script error during a check also counts as a failure: a crashed check is interrupted, but the
## others go on, and without this it would pass unnoticed. Only an error a check provokes on purpose and announces
## beforehand ([method expect_error]) does not count.

## The check suites in the order they run.
const SUITES := [
	preload("res://tests/movement_checks.gd"),
	preload("res://tests/world_checks.gd"),
	preload("res://tests/hero_look_checks.gd"),
	preload("res://tests/character_actions_checks.gd"),
	preload("res://tests/character_state_checks.gd"),
	preload("res://tests/replay_checks.gd"),
	preload("res://tests/drive_checks.gd"),
	preload("res://tests/input_checks.gd"),
	preload("res://tests/camera_checks.gd"),
	preload("res://tests/camera_arm_checks.gd"),
	preload("res://tests/settings_window_checks.gd"),
	preload("res://tests/image_settings_checks.gd"),
	preload("res://tests/graphics_settings_checks.gd"),
	preload("res://tests/localization_checks.gd"),
	preload("res://tests/debug_panels_checks.gd"),
	preload("res://tests/updates_checks.gd"),
	preload("res://tests/level_checks.gd"),
	preload("res://tests/level_load_leak_checks.gd"),
	preload("res://tests/things_checks.gd"),
	preload("res://tests/cursors_checks.gd"),
	preload("res://tests/interactables_checks.gd"),
	preload("res://tests/patrol_checks.gd"),
	preload("res://tests/editor_authoring_checks.gd"),
	preload("res://tests/resource_checks.gd"),
]
## Suites of optional packages: loaded when their files are present, after the ordinary suites.
const OPTIONAL_SUITES := [
	"res://tests/net_transport_checks.gd",
	"res://tests/net_session_checks.gd",
	"res://tests/net_enet_checks.gd",
	"res://tests/net_world_checks.gd",
	"res://tests/net_world_random_checks.gd",
	"res://tests/net_stream_checks.gd",
	"res://tests/net_stream_random_checks.gd",
	"res://tests/net_command_checks.gd",
	"res://tests/net_character_checks.gd",
	"res://tests/net_prediction_checks.gd",
	"res://tests/net_choice_checks.gd",
	"res://tests/net_levels_checks.gd",
	"res://tests/net_travel_checks.gd",
	"res://tests/net_travel_random_checks.gd",
	"res://tests/net_overlay_checks.gd",
	"res://tests/net_demo_objects_checks.gd",
	"res://tests/net_demo_checks.gd",
]
const PackageChecks := preload("res://tests/package_checks.gd")
const CheckSuite := preload("res://tests/check_suite.gd")
## If a suite hangs, the run ends in failure after this many seconds of real time. Background loading waits in real
## time too; accelerated game time does not shorten this bound.
const TIMEOUT := 600.0


## Counts engine and script errors, except the expected ones.
class ErrorCounter extends Logger:
	var errors := 0
	## The messages of the counted errors, in the order they came.
	var messages := PackedStringArray()
	## Parts of the messages of the errors the checks expect: each one excuses one error.
	var expected: Array[String] = []

	func _log_error(function: String, file: String, line: int, code: String, rationale: String,
			_editor_notify: bool, _error_type: int, _script_backtraces: Array[ScriptBacktrace]) -> void:
		for part in expected:
			if part in code or part in rationale:
				expected.erase(part)
				return
		errors += 1
		messages.append("%s (%s, %s:%d)" % [rationale if not rationale.is_empty() else code, function, file, line])

var _main: Node3D
# The worker-pool task queued in the previous physics frame ([method _physics_process]), or -1.
var _pool_mark := -1
var _pacing := true
var _failures := 0
var _summary := PackedStringArray()
var _errors := ErrorCounter.new()
var _deadline_msec := 0
var _watched_part := ""


func _initialize() -> void:
	OS.add_logger(_errors)
	_watch("the start")
	_run.call_deferred()


func _process(_delta: float) -> bool:
	if _deadline_msec > 0 and Time.get_ticks_msec() >= _deadline_msec:
		_deadline_msec = 0
		_on_timeout(_watched_part)
	return false


## With a fixed frame rate the physics frames follow each other at once, often dozens in a millisecond, while the
## worker pool wakes up in about a millisecond. Jolt frees a physics job only when the job's pool task has run, even
## if the main thread has run the job itself, and it has 2048 jobs: a pool a few dozen frames behind runs it out of
## jobs (a warning, a failed run). So each frame waits until the pool has taken the mark of the previous frame, which
## it queued after all tasks of the frame before: at most the jobs of about two frames are left to free.
func _physics_process(_delta: float) -> bool:
	if _pool_mark >= 0:
		WorkerThreadPool.wait_for_task_completion(_pool_mark)
		_pool_mark = -1
	if _pacing:
		_pool_mark = WorkerThreadPool.add_task(_mark_pool, true, "check runner pace")
	return false


func _mark_pool() -> void:
	pass


func _run() -> void:
	# Ignore the player's settings and never save them: the check runs on the default values.
	# The check script is compiled before the autoload names appear, so take the node from the tree.
	var settings: GameSettings = root.get_node(^"Settings")
	settings.persistent = false
	var filters := OS.get_cmdline_user_args()
	if filters.is_empty() or Array(filters).any(func(part: String) -> bool: return part in "package_checks"):
		print("\n######## package_checks")
		_watch("package_checks")
		_pacing = false
		var failed: int = await PackageChecks.new().run(self)
		_failures += failed
		_summary.append("package_checks               failed %d" % failed)
		_pacing = true
	if not filters.is_empty() and Array(filters).all(func(part: String) -> bool: return part in ["package", "package_checks"]):
		await _finish()
		return

	settings.reset_to_defaults()
	# Core checks skip the first-run language prompt; localization_checks exercises first-run behavior explicitly.
	settings.set_value(GameSettings.LANGUAGE_CHOSEN, true)
	_main = load("res://gdscript/main.tscn").instantiate()
	root.add_child(_main)
	# Core checks use stationary fixtures; the patrol suite explicitly starts and exercises the moving NPCs.
	_main.get_node("Levels").level_loaded.connect(func(level: Node3D, _spawn: Node3D): _stop_patrols(level))
	_stop_patrols(_main)
	print("viewport: ", root.get_visible_rect().size, " interpolation: ", physics_interpolation,
			" physics Hz: ", Engine.physics_ticks_per_second)
	for i in 10:
		await physics_frame

	var suites := SUITES.duplicate()
	for path: String in OPTIONAL_SUITES:
		if ResourceLoader.exists(path):
			suites.append(load(path))
	for script: GDScript in suites:
		if script == null or not script.can_instantiate():
			_failures += 1
			continue
		var suite_name := script.resource_path.get_file().get_basename()
		if not filters.is_empty() and not Array(filters).any(func(part: String) -> bool: return part in suite_name):
			continue
		print("\n######## %s" % suite_name)
		_watch(suite_name)
		var suite: CheckSuite = script.new()
		suite.setup(self, _main)
		await suite.run_checks()
		_failures += suite.failures
		_summary.append("%-28s ok %3d, failed %d" % [suite_name, suite.passed, suite.failures])

	await _finish()


func _stop_patrols(level: Node) -> void:
	for actor: PatrolActor in get_nodes_in_group(PatrolActor.GROUP):
		if level.is_ancestor_of(actor):
			actor.controller.stop()


func _finish() -> void:
	_deadline_msec = 0
	OS.remove_logger(_errors)
	print("\n" + "\n".join(_summary))
	print("engine and script errors: %d" % _errors.errors)
	for message in _errors.messages:
		print("  " + message)
	_failures += _errors.errors
	print("FAILURES: %d" % _failures)
	# The pool must have no task left that nobody waits for when the game quits.
	_pacing = false
	if _pool_mark >= 0:
		WorkerThreadPool.wait_for_task_completion(_pool_mark)
		_pool_mark = -1
	# Sounds that are still playing hold playbacks in the audio server. If we quit at once, the engine reports
	# "leaked" AudioStreamPlayback objects on exit (whether there are any depends on the audio thread). So first remove
	# the scene: the players stop, and the audio thread has time to release them.
	if _main != null:
		_main.queue_free()
		await process_frame
		OS.delay_msec(100)
		await process_frame
	quit(1 if _failures > 0 else 0)


## A check is about to provoke an error whose message contains [param part]: it does not count as a failure. The
## check reads [method take_expected_errors] afterwards to see that it came.
func expect_error(part: String) -> void:
	_errors.expected.append(part)


## The expected errors that have not come; from now on they are not expected.
func take_expected_errors() -> Array[String]:
	var left := _errors.expected.duplicate()
	_errors.expected.clear()
	return left


## How many engine and script errors have come so far, except the expected ones: a check compares the count before and
## after what it does.
func get_error_count() -> int:
	return _errors.errors


## The messages of the counted errors after the first [param count] of them.
func get_errors_since(count: int) -> PackedStringArray:
	return _errors.messages.slice(count)


## Gives [param part] of the run [constant TIMEOUT] seconds of real time from now; the part before it is done.
func _watch(part: String) -> void:
	_watched_part = part
	_deadline_msec = Time.get_ticks_msec() + int(TIMEOUT * 1000)


func _on_timeout(part: String) -> void:
	print("\nTIMEOUT: %s did not finish in %d s of real time" % [part, TIMEOUT])
	_failures += 1
	await _finish()
