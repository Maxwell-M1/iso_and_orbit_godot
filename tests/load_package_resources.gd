extends SceneTree
## Runs inside an isolated project. The runner writes the list of resources copied into this project.

func _initialize() -> void:
	var paths := FileAccess.get_file_as_string("res://package_resources.txt").split("\n", false)
	if paths.is_empty():
		push_error("Package check received no resources.")
		quit(1)
		return
	var failures := 0
	for path: String in paths:
		var resource := ResourceLoader.load(path)
		var script := resource as GDScript
		var scene := resource as PackedScene
		if resource == null or (script != null and not script.is_abstract() and not script.can_instantiate()) \
				or (scene != null and not scene.can_instantiate()):
			push_error("Package resource failed to load: " + path)
			failures += 1
	print("Package resources checked: %d" % paths.size())
	quit(1 if failures else 0)
