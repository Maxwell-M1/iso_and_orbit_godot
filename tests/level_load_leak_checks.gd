extends "res://tests/check_suite.gd"
## Every level of the demo loaded in the background, the way a game loads it (a LevelSet adding it, a LevelHost
## changing to it), each in a process of its own (tests/level_load_probe.gd), from nothing loaded: the process must
## end without errors, warnings and leaks. Godot 4.7 leaks at exit when a load on its loader threads loads something
## more for the first time, for example a shader include (godotengine/godot#120661); the demo keeps such resources
## loaded (shared/world/shaders/shader_includes.gd), and these checks find whatever a level still loads that way.
##
## No autoload keeps a static variable either: a script loaded as early as an autoload, whose function reads a static
## variable of its own, leaked at exit in some scenes of the demo ([method _check_autoloads_keep_no_statics]).

const MEADOW := "res://shared/world/levels/world/world.tscn"
const ISLAND := "res://shared/world/levels/island/island.tscn"
const YARD := "res://shared/world/levels/interact_yard/interact_yard.tscn"
const PROBE := "res://tests/level_load_probe.gd"
const BOOT_PROBE := "res://tests/boot_probe.gd"
const LOADED := "level load probe: loaded"
# How long one process may take, by the clock: the start, the load and the exit take a few seconds.
const PROBE_TIMEOUT_MSEC := 60000
const STATIC_VAR := "(?m)^\\s*static\\s+var\\s+(\\w+)"


func _checks() -> Array[Callable]:
	var checks: Array[Callable] = [_check_autoloads_keep_no_statics,
			_check_load.bind(ProjectSettings.get_setting("application/run/main_scene"), "boot")]
	for level: String in [MEADOW, ISLAND, YARD]:
		for way: String in ["set", "host"]:
			checks.append(_check_load.bind(level, way))
	return checks


## A function that reads a static variable of its own script keeps that script in its constants, a cycle that only the
## exit pass of GDScript breaks. In Godot 4.7.2 that pass missed the scripts loaded first in the host's and the boot's
## scenes: a small autoload whose [code]_ready()[/code] wrote its own static variable leaked there at exit, and not in
## [code]main.tscn[/code]. An autoload has one instance, so it keeps its state in instance variables. Every autoload of
## the project settings is looked at, with the scripts it extends.
func _check_autoloads_keep_no_statics() -> void:
	print("\n== autoloads without static variables")
	var pattern := RegEx.create_from_string(STATIC_VAR)
	var found := PackedStringArray()
	var looked := 0
	for property: Dictionary in ProjectSettings.get_property_list():
		var key: String = property.name
		if not key.begins_with("autoload/"):
			continue
		var script := _autoload_script(str(ProjectSettings.get_setting(key)).trim_prefix("*"))
		while script != null:
			looked += 1
			if script.source_code.is_empty():
				found.append("%s: no source to read" % script.resource_path)
			for match: RegExMatch in pattern.search_all(script.source_code):
				found.append("%s: static var %s" % [script.resource_path, match.get_string(1)])
			script = script.get_base_script()
	print("scripts looked at: %d; static variables: %s" % [looked, found])
	_expect(looked > 0 and found.is_empty(), "no autoload keeps a static variable (it would leak at exit)")


# The script of the autoload at [param path]: the file itself, or the script of a scene's root.
static func _autoload_script(path: String) -> Script:
	var loaded := load(path)
	if loaded is PackedScene:
		var state := (loaded as PackedScene).get_state()
		for index in state.get_node_property_count(0):
			if state.get_node_property_name(0, index) == &"script":
				return state.get_node_property_value(0, index) as Script
		return null
	return loaded as Script


func _check_load(level: String, way: String) -> void:
	var by := "a LevelSet" if way == "set" else "a LevelHost"
	if way == "boot":
		by = "the first run of the demo"
	print("\n== level load in a process of its own: %s by %s" % [level.get_file(), by])
	var run := await _run_probe(level, way)
	var output: String = run.output
	var noted := PackedStringArray()
	for line in output.split("\n"):
		if "leaked" in line.to_lower() or line.begins_with("ERROR") or line.begins_with("WARNING") \
				or line.begins_with("SCRIPT ERROR"):
			noted.append(line.strip_edges())
	print("exit code %d; %d lines of output; noted: %s" % [run.code, output.count("\n"), noted])
	_expect(run.code == 0 and ("%s %s" % [LOADED, level]) in output, "%s: loaded by %s" % [level.get_file(), by])
	_expect(noted.is_empty(), "%s by %s: no error, warning or leak, at exit too" % [level.get_file(), by])


## Runs the probe in a process of its own: its exit code (-1 if it ran out of time, -2 if it did not start) and
## everything it printed.
func _run_probe(level: String, way: String) -> Dictionary:
	var command := godot_command()
	if command.is_empty():
		return {code = -2, output = "invalid ISO_ORBIT_TEST_GODOT_COMMAND"}
	var log := ProjectSettings.globalize_path(fixture_path("level-load-%s-%s.log" % [level.get_file(), way]))
	var arguments := command.slice(1)
	arguments.append_array(PackedStringArray(["--headless", "--path", ProjectSettings.globalize_path("res://"),
			"--log-file", log, "--script", BOOT_PROBE if way == "boot" else PROBE]))
	if way != "boot":
		arguments.append_array(PackedStringArray(["--", "level=" + level, "way=" + way]))
	var process := OS.execute_with_pipe(command[0], arguments, false)
	if process.is_empty():
		return {code = -2, output = "could not start %s" % command[0]}
	var pid: int = process.pid
	var pipes: Array[FileAccess] = [process.stdio, process.stderr]
	var output := PackedByteArray()
	var deadline := Time.get_ticks_msec() + PROBE_TIMEOUT_MSEC
	while OS.is_process_running(pid) and Time.get_ticks_msec() < deadline:
		for pipe in pipes:
			output.append_array(_read_all(pipe))
		await _tree.process_frame
	var code := -1
	if OS.is_process_running(pid):
		OS.kill(pid)
	else:
		code = OS.get_process_exit_code(pid)
	for pipe in pipes:
		output.append_array(_read_all(pipe))
		pipe.close()
	return {code = code, output = output.get_string_from_utf8()}


# What has come through [param pipe] so far.
static func _read_all(pipe: FileAccess) -> PackedByteArray:
	var read := PackedByteArray()
	while true:
		var chunk := pipe.get_buffer(65536)
		if chunk.is_empty():
			break
		read.append_array(chunk)
	return read
