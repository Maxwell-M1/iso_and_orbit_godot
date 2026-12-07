extends SceneTree
## A process of its own for tests/level_load_leak_checks.gd: one level of the demo loaded in the background as a game
## loads it, by a LevelSet adding it (way=set) or by a LevelHost changing to it (way=host); then the process quits,
## and the suite reads what the engine reports at exit:
##   godot --headless --path . --script res://tests/level_load_probe.gd -- level=<scene file> way=set|host
## Prints [constant LOADED] when the level is in place, and quits with code 1 if it is not.

const LOADED := "level load probe: loaded"

# The level in place, and whether the load has ended either way.
var _placed: Node3D
var _over := false


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var settings: Node = root.get_node(^"Settings")
	settings.persistent = false
	settings.reset_to_defaults()
	var level := _arg("level")
	var holder: Node
	var started := false
	if _arg("way") == "set":
		var levels := LevelSet.new()
		root.add_child(levels)
		holder = levels
		levels.level_added.connect(_on_placed)
		levels.level_add_failed.connect(_on_failed)
		started = levels.add_level(level) == OK
	else:
		var host := LevelHost.new()
		root.add_child(host)
		holder = host
		host.level_change_finished.connect(_on_placed)
		host.level_change_failed.connect(_on_failed)
		started = host.change_level(level) == OK
	while started and not _over:
		await process_frame
	if _placed == null:
		print("level load probe: %s could not be loaded" % level)
		quit(1)
		return
	print("%s %s" % [LOADED, _placed.scene_file_path])
	holder.queue_free()
	for frame in 10:
		await process_frame
	quit()


func _on_placed(level: Node3D) -> void:
	_placed = level
	_over = true


func _on_failed(_path: String, _error: Error) -> void:
	_over = true


func _arg(name: String) -> String:
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with(name + "="):
			return argument.substr(name.length() + 1)
	return ""
