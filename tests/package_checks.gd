extends RefCounted
## Static graph, plus installation and loading in fresh projects with only the declared packages.

const Graph := preload("res://tests/package_graph.gd")
const CheckSuite := preload("res://tests/check_suite.gd")
const PROBE := "res://tests/load_package_resources.gd"
const PROJECT := 'config_version=5\n[application]\nconfig/name="Iso & Orbit package checks"\n'
const BROKEN_SCRIPT := "extends Node\nvar fixture = preload(\"res://missing_package_fixture.gd\")\n"
const LAUNCH_TIMEOUT_MSEC := 60_000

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
	if failures > 0:
		print("Isolated project logs: ", scratch)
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
		success_marker := "") -> String:
	var log := project.path_join(log_name)
	var args := _command.slice(1)
	args.append_array(PackedStringArray(["--headless", "--path", project, "--log-file", log]))
	args.append_array(mode)
	var pid := OS.create_process(_command[0], args)
	if pid < 0:
		return "cannot start %s (see %s)" % [_command[0], log]
	var deadline := Time.get_ticks_msec() + LAUNCH_TIMEOUT_MSEC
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


func _write(path: String, text: String) -> bool:
	var file := FileAccess.open(path, FileAccess.WRITE)
	return file != null and file.store_string(text)


func _report(name: String, error: String) -> int:
	if error.is_empty():
		print("OK: ", name)
		return 0
	print("FAIL: ", name, ": ", error)
	return 1
