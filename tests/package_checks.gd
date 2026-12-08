extends RefCounted
## Static graph, plus installation and loading in fresh projects with only the declared packages.

const Graph := preload("res://tests/package_graph.gd")
const CheckSuite := preload("res://tests/check_suite.gd")
const PROBE := "res://tests/load_package_resources.gd"
const PROJECT := 'config_version=5\n[application]\nconfig/name="Iso & Orbit package checks"\n'
const BROKEN_SCRIPT := "extends Node\nvar fixture = preload(\"res://missing_package_fixture.gd\")\n"
const LAUNCH_TIMEOUT_MSEC := 60_000
## The demo without its network part: the network package with every package that needs it, plus these parts of the
## demo (its network folder and the network checks). The demo works without them; the check runs in a copy.
const NETWORK_PACKAGE := "network"
const DEMO_NETWORK_PARTS: Array[String] = ["res://gdscript/network/", "res://tests/net_"]
## What the copy of the demo leaves out besides the network part: the documentation. Hidden folders (the import cache,
## version control) and addons other than the framework's are never copied.
const DEMO_LEFT_OUT: Array[String] = ["res://docs/"]
const DEMO_PROBE := "res://tests/load_demo_without_network.gd"
## The copy's own project name: its user folder is not the player's.
const DEMO_NAME := "Iso & Orbit demo without the network (check)"
## The control script of the copy: it names a class of the network package, so it fails to load there.
const NETWORK_FIXTURE := "extends Node\nvar session: NetSession\n"
## Importing and loading the whole demo takes longer than a package.
const DEMO_TIMEOUT_MSEC := 300_000

var _graph := Graph.new()
var _files := {}
var _manifests := {}
var _command := PackedStringArray()


func run(tree: SceneTree) -> int:
	var failures := _check_graph_controls()
	var files := PackedStringArray()
	for id in DirAccess.get_directories_at(Graph.ROOT):
		var folder := Graph.ROOT + id
		_manifests[id] = JSON.parse_string(FileAccess.get_file_as_string(folder.path_join("module.json")))
		_files[id] = _graph.package_files(folder)
		files.append_array(_files[id])
	if _manifests.is_empty():
		push_warning("Package check found no addons at " + Graph.ROOT)
		return failures + 1
	var errors := _graph.validate(_manifests, _graph.source_files(files))
	for problem in errors:
		print("FAIL: ", problem)
	if not errors.is_empty():
		return failures + errors.size()
	print("Package dependency graph: %d manifests" % _manifests.size())

	_command = CheckSuite.godot_command()
	if _command.is_empty():
		print("FAIL: ISO_ORBIT_TEST_GODOT_COMMAND must be a JSON array of an executable and its prefix arguments.")
		return failures + 1
	var scratch := ProjectSettings.globalize_path("res://.godot/package-checks/%d-%d" % [
		OS.get_process_id(), Time.get_ticks_usec(),
	])
	if DirAccess.dir_exists_absolute(scratch):
		print("FAIL: package check needs a fresh directory: ", scratch)
		return failures + 1
	for id: String in _manifests:
		var error := await _check_project(tree, scratch.path_join(id), [id])
		failures += _report(id, error)
		if _manifests[id].get("kind") == "adapter":
			var modules: Array[String] = []
			for dependency: String in _manifests[id]["dependencies"]:
				if _manifests[dependency].get("kind", "standalone") == "standalone":
					modules.append(dependency)
			error = await _check_project(tree, scratch.path_join(id + "-without-adapter"), modules)
			failures += _report("%s without its adapter" % ", ".join(modules), error)
	var controls_dir := scratch.path_join("missing-resource-control")
	var control := await _check_project(tree, controls_dir, [], true)
	if control.contains("missing_package_fixture.gd"):
		print("OK: isolated project rejected a script that preloads a missing resource")
	else:
		failures += _report("missing-resource control", "expected a missing resource error. " + control)
	failures += _report("the demo without its network part",
			await _check_demo_without_network(tree, scratch.path_join("demo-without-network")))
	if failures > 0:
		print("Isolated project logs: ", scratch)
	else:
		# The projects of a passing run are of no more use; a demo copy alone weighs hundreds of megabytes.
		_remove_tree(scratch)
	return failures


func _check_graph_controls() -> int:
	var failures := 0
	var manif := {
		"sample": {"id": "sample", "version": "1.0.0"},
		"supplier": {"id": "supplier", "version": "1.0.0"},
	}
	var supplier_path := Graph.ROOT + "supplier/object.gd"
	var sources := {
		supplier_path: "class_name PackageGraphControlType\nextends Node\n",
		supplier_path + ".uid": "uid://bjo72scngdhxq",
	}
	var invalid := [
		["object.gd", "var target: PackageGraphControlType"],
		["object.gd", 'var target = preload("%s")' % supplier_path],
		["object.tscn", '[ext_resource type="Script" path="%s" id="1"]' % supplier_path],
		["object.tres", '[ext_resource type="Script" uid="uid://bjo72scngdhxq" path="%sfallback.gd" id="1"]'
				% (Graph.ROOT + "sample/")],
	]
	for fixture: Array in invalid:
		var path: String = Graph.ROOT + "sample/" + fixture[0]
		var with_fixture := sources.duplicate()
		with_fixture[path] = " \n" + fixture[1]
		var errors := _graph.validate(manif, with_fixture)
		if errors.size() != 1 or not errors[0].begins_with(path + ":2:") \
				or not errors[0].ends_with("uses undeclared dependency supplier"):
			failures += _report("graph control for " + fixture[1], str(errors))
	var documented := sources.duplicate()
	documented[Graph.ROOT + "sample/object.gd"] = (
			'## [PackageGraphControlType] "%s" "uid://bjo72scngdhxq"\nvar label = "PackageGraphControlType"\n'
			% supplier_path)
	var false_positives := _graph.validate(manif, documented)
	if not false_positives.is_empty():
		failures += _report("comment and string control", str(false_positives))
	if failures == 0:
		print("OK: graph controls detected a foreign class, script preload, scene path and resource UID")
	return failures


func _check_project(tree: SceneTree, folder: String, roots: Array[String], broken := false) -> String:
	var error := DirAccess.make_dir_recursive_absolute(folder)
	if error != OK:
		return "cannot create project: " + error_string(error)
	var selected := roots.duplicate()
	var cursor := 0
	while cursor < selected.size():
		for dependency: String in _manifests[selected[cursor]].get("dependencies", []):
			if dependency not in selected:
				selected.append(dependency)
		cursor += 1
	var paths := PackedStringArray()
	for id: String in selected:
		for source: String in _files[id]:
			var destination := folder.path_join(source.trim_prefix("res://"))
			error = DirAccess.make_dir_recursive_absolute(destination.get_base_dir())
			if error == OK:
				error = DirAccess.copy_absolute(ProjectSettings.globalize_path(source), destination)
			if error != OK:
				return "cannot install %s: %s" % [source, error_string(error)]
			if source.get_extension() in ["gd", "tscn", "tres"]:
				paths.append(source)
	if broken:
		paths.append("res://broken.gd")
		if not _write(folder.path_join("broken.gd"), BROKEN_SCRIPT):
			return "cannot write the failing fixture"
	if not _write(folder.path_join("project.godot"), PROJECT) \
			or not _write(folder.path_join("package_resources.txt"), "\n".join(paths)):
		return "cannot write the minimal project"
	error = DirAccess.copy_absolute(ProjectSettings.globalize_path(PROBE), folder.path_join("load_package_resources.gd"))
	if error != OK:
		return "cannot install the resource loader: " + error_string(error)
	var imported := await _run_godot(tree, folder, "import.log", ["--import"])
	if not imported.is_empty():
		return imported
	return await _run_godot(tree, folder, "load.log", ["--script", "res://load_package_resources.gd"],
			"Package resources checked: %d" % paths.size())


func _run_godot(tree: SceneTree, project: String, log_name: String, mode: PackedStringArray,
		success_marker := "", timeout_msec := LAUNCH_TIMEOUT_MSEC) -> String:
	var log := project.path_join(log_name)
	var args := _command.slice(1)
	args.append_array(PackedStringArray(["--headless", "--path", project, "--log-file", log]))
	args.append_array(mode)
	var pid := OS.create_process(_command[0], args)
	if pid < 0:
		return "cannot start %s (see %s)" % [_command[0], log]
	var deadline := Time.get_ticks_msec() + timeout_msec
	while OS.is_process_running(pid):
		if Time.get_ticks_msec() >= deadline:
			OS.kill(pid)
			return "Godot exceeded the package check timeout (see %s)" % log
		OS.delay_msec(20)
		await tree.process_frame
	if not FileAccess.file_exists(log):
		return "Godot left no log (exit %d, expected %s)" % [OS.get_process_exit_code(pid), log]
	var output := FileAccess.get_file_as_string(log)
	var errors := PackedStringArray()
	for line: String in output.split("\n", false):
		if line.begins_with("ERROR:") or line.begins_with("SCRIPT ERROR:"):
			errors.append(line.strip_edges())
	var exit_code := OS.get_process_exit_code(pid)
	if exit_code != 0 or not errors.is_empty() or (not success_marker.is_empty() and not output.contains(success_marker)):
		return "Godot exit %d (see %s)\n%s" % [exit_code, log, "\n".join(errors)]
	return ""


## The demo copied into [param folder] without its network part: it imports, every script, scene and resource loads,
## the boot scene starts the game without the network, and the settings window hides its Network tab. Then the
## control: a script that names a class of the network package fails to load in the copy, so the part is really gone.
func _check_demo_without_network(tree: SceneTree, folder: String) -> String:
	var left_out: Array[String] = []
	left_out.append_array(DEMO_NETWORK_PARTS)
	left_out.append_array(DEMO_LEFT_OUT)
	for id: String in _needing(NETWORK_PACKAGE):
		left_out.append(Graph.ROOT + id + "/")
	var paths := PackedStringArray()
	var error := _copy_demo("res://", folder, left_out, paths)
	if not error.is_empty():
		return error
	# The import cache of this project: unchanged sources are not imported again.
	error = _copy_files(ProjectSettings.globalize_path("res://.godot/imported"), folder.path_join(".godot/imported"))
	if not error.is_empty():
		return error
	if not _write(folder.path_join("project.godot"), _demo_project(FileAccess.get_file_as_string("res://project.godot"))) \
			or not _write(folder.path_join("demo_resources.txt"), "\n".join(paths)):
		return "cannot write the demo copy's project"
	var imported := await _run_godot(tree, folder, "import.log", ["--import"], "", DEMO_TIMEOUT_MSEC)
	if not imported.is_empty():
		return imported
	var checked := await _run_godot(tree, folder, "demo.log", ["--script", DEMO_PROBE],
			"Demo without the network checked: %d resources" % paths.size(), DEMO_TIMEOUT_MSEC)
	if not checked.is_empty():
		return checked
	for line: String in FileAccess.get_file_as_string(folder.path_join("demo.log")).split("\n", false):
		if line.begins_with("Demo without the network checked:"):
			print(line)
	if not _write(folder.path_join("network_fixture.gd"), NETWORK_FIXTURE) \
			or not _write(folder.path_join("demo_resources.txt"), "res://network_fixture.gd"):
		return "cannot write the demo copy's control"
	var control := await _run_godot(tree, folder, "control.log", ["--script", DEMO_PROBE, "--", "load-only"], "",
			DEMO_TIMEOUT_MSEC)
	if not control.contains("network_fixture.gd"):
		return "the control script that names NetSession loaded in the copy: the network part is still there. " + control
	print("OK: in the demo copy a script that names a class of the network package fails to load")
	return ""


## [param id] and every package that needs it, directly or through others.
func _needing(id: String) -> Array[String]:
	var found: Array[String] = [id]
	var grown := true
	while grown:
		grown = false
		for other: String in _manifests:
			if other in found:
				continue
			for dependency: String in _manifests[other].get("dependencies", []):
				if dependency in found:
					found.append(other)
					grown = true
					break
	return found


## Copies the folder [param source] of this project into [param destination], without hidden files and folders,
## addons other than the framework's, project.godot (written apart) and what begins with a path of [param left_out].
## Adds the copied scripts, scenes and resources to [param paths].
func _copy_demo(source: String, destination: String, left_out: Array[String], paths: PackedStringArray) -> String:
	var dir := DirAccess.open(source)
	if dir == null:
		return "cannot read " + source
	# On Windows "hidden" is a file attribute: names that begin with a dot (the import cache, version control) are left
	# out by name, so the copy, which lies in the import cache, never copies itself.
	dir.include_hidden = false
	var error := DirAccess.make_dir_recursive_absolute(destination)
	if error != OK:
		return "cannot create %s: %s" % [destination, error_string(error)]
	for file_name in dir.get_files():
		var path := source.path_join(file_name)
		if file_name.begins_with(".") or path == "res://project.godot" or _is_left_out(path, left_out):
			continue
		error = DirAccess.copy_absolute(ProjectSettings.globalize_path(path), destination.path_join(file_name))
		if error != OK:
			return "cannot copy %s: %s" % [path, error_string(error)]
		if file_name.get_extension() in ["gd", "tscn", "tres"]:
			paths.append(path)
	for folder_name in dir.get_directories():
		var path := source.path_join(folder_name)
		if folder_name.begins_with(".") or _is_left_out(path + "/", left_out):
			continue
		var copied := _copy_demo(path, destination.path_join(folder_name), left_out, paths)
		if not copied.is_empty():
			return copied
	return ""


static func _is_left_out(path: String, left_out: Array[String]) -> bool:
	if path.begins_with("res://addons/") and path != "res://addons/" and not path.begins_with(Graph.ROOT):
		return true
	for part: String in left_out:
		if path.begins_with(part):
			return true
	return false


## Copies the files of the folder [param source] (not its subfolders) into [param destination].
static func _copy_files(source: String, destination: String) -> String:
	var error := DirAccess.make_dir_recursive_absolute(destination)
	if error != OK:
		return "cannot create %s: %s" % [destination, error_string(error)]
	for file_name in DirAccess.get_files_at(source):
		error = DirAccess.copy_absolute(source.path_join(file_name), destination.path_join(file_name))
		if error != OK:
			return "cannot copy %s: %s" % [source.path_join(file_name), error_string(error)]
	return ""


## The project settings [param text] for the demo copy: a project name of its own, and no autoload or editor plugin
## of an addon that the copy leaves out (addons other than the framework's).
static func _demo_project(text: String) -> String:
	var lines := PackedStringArray()
	var section := ""
	for line: String in text.split("\n"):
		if line.begins_with("["):
			section = line
		if section == "[autoload]" and line.contains("res://addons/") and not line.contains(Graph.ROOT):
			continue
		if section == "[editor_plugins]" and line.begins_with("enabled=PackedStringArray("):
			var kept := PackedStringArray()
			for entry in line.trim_prefix("enabled=PackedStringArray(").trim_suffix(")").split(", ", false):
				if entry.contains(Graph.ROOT):
					kept.append(entry)
			line = "enabled=PackedStringArray(%s)" % ", ".join(kept)
		if section == "[application]" and line.begins_with("config/name="):
			line = "config/name=\"%s\"" % DEMO_NAME
		lines.append(line)
	return "\n".join(lines)


## Removes the folder [param folder] with everything in it.
static func _remove_tree(folder: String) -> void:
	var dir := DirAccess.open(folder)
	if dir == null:
		return
	dir.include_hidden = true
	for file_name in dir.get_files():
		DirAccess.remove_absolute(folder.path_join(file_name))
	for folder_name in dir.get_directories():
		_remove_tree(folder.path_join(folder_name))
	DirAccess.remove_absolute(folder)


func _write(path: String, text: String) -> bool:
	var file := FileAccess.open(path, FileAccess.WRITE)
	return file != null and file.store_string(text)


func _report(name: String, error: String) -> int:
	if error.is_empty():
		print("OK: ", name)
		return 0
	print("FAIL: ", name, ": ", error)
	return 1
