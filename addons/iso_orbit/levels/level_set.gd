class_name LevelSet
extends Node
## Several levels at once, each in a world of its own: what a network server needs when its players are on different
## levels. Each level goes into a [SubViewport] with its own 3D world ([member Viewport.own_world_3d]): its own physics,
## navigation map and light, so that what is on one level never meets what is on another. Nothing is drawn: the
## viewports update no picture.
##
## [member initial_level] comes at once, when the set is ready. [method add_level] adds another one, loaded in the
## background: [signal level_made] before it enters its world, [signal level_added] when it is in place,
## [signal level_add_failed] if it cannot be. [method remove_level] takes a level away with everything in its world,
## after [signal level_leaving]. A level is known by its scene file ([method file_of]), however the path to it is
## written.
##
## What comes and goes on a level (a player's character) goes into the level's container ([method get_container]),
## beside the level in its world, and from one level to another with [method move_into]: it is put at its place before
## it enters the new world, so that the physics server never has it where it was. The spawn points of a level are found
## as on a [LevelHost] ([method find_spawn_point]); the level a node is on, by [method get_level_of].

## [param level] is made and is about to enter its world, not in the tree yet: a network server registers it now, so
## that its objects are known before they get ready. [signal level_added] follows once it is in place.
signal level_made(level: Node3D)
## [param level] is in place, in a world of its own, with its container ([method get_container]).
signal level_added(level: Node3D)
## [param level] leaves now with its world ([method remove_level]): the set no longer has it, and its nodes are still
## in the tree.
signal level_leaving(level: Node3D)
## The level at [param path] could not be added: no such scene, or one that is not a [Node3D].
signal level_add_failed(path: String, error: Error)

# The name of the node beside each level in its world, for what comes and goes there.
const _CONTAINER := &"Things"

## The level that comes first, at once when the set is ready, so that the game can put its first things on it: its
## scene file. Empty: none.
@export_file("*.tscn", "*.scn") var initial_level := ""

# The levels in place by file, and the files being loaded in the background.
var _levels := {}
var _loading := {}


func _ready() -> void:
	if initial_level.is_empty():
		return
	var file := file_of(initial_level)
	var scene: PackedScene = load(file) if not file.is_empty() and ResourceLoader.exists(file) else null
	_put(initial_level if file.is_empty() else file, scene.instantiate() if scene != null else null,
			ERR_FILE_NOT_FOUND)


func _notification(what: int) -> void:
	# Freed, also as the game quits, while levels still load: a load left to the loader ends in errors and leaked
	# resources at exit.
	if what == NOTIFICATION_PREDELETE:
		for path: String in _loading:
			ResourceLoader.load_threaded_get(path)


func _process(_delta: float) -> void:
	for path: String in _loading.keys():
		var status := ResourceLoader.load_threaded_get_status(path)
		if status == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			continue
		_loading.erase(path)
		_place(path, status)


## Add the level of the scene at [param path], loaded in the background: [signal level_added] when it is in place.
## Returns [constant OK] if the load has started, [constant ERR_ALREADY_EXISTS] if the level is in place already,
## [constant ERR_BUSY] while it is being loaded, [constant ERR_FILE_NOT_FOUND] if there is no such file,
## [constant ERR_INVALID_PARAMETER] if it is not a scene. A load that fails later comes as [signal level_add_failed].
func add_level(path: String) -> Error:
	var file := file_of(path)
	if file.is_empty() or not ResourceLoader.exists(file):
		return ERR_FILE_NOT_FOUND
	if _levels.has(file):
		return ERR_ALREADY_EXISTS
	if _loading.has(file):
		return ERR_BUSY
	if file.get_extension().to_lower() not in ResourceLoader.get_recognized_extensions_for_type("PackedScene"):
		return ERR_INVALID_PARAMETER
	var error := ResourceLoader.load_threaded_request(file)
	if error == OK:
		_loading[file] = true
	return error


## Take [param level] away, with its world and everything in it, its container too: move out first what must stay.
## [signal level_leaving] comes first.
func remove_level(level: Node3D) -> void:
	var view := _view_of(level)
	if view == null:
		return
	_levels.erase(level.scene_file_path)
	level_leaving.emit(level)
	if not is_instance_valid(view):
		return
	# Out of the tree now: the level of the same file may come again in the same frame.
	if view.get_parent() == self:
		remove_child(view)
	view.queue_free()


## The level of the scene at [param path], if it is in place; [code]null[/code] otherwise.
func get_level(path: String) -> Node3D:
	return _levels.get(file_of(path))


## The levels in place, in the order they came.
func get_levels() -> Array[Node3D]:
	var levels: Array[Node3D] = []
	levels.assign(_levels.values())
	return levels


## Whether the level of the scene at [param path] is being loaded now ([method add_level]).
func is_loading(path: String) -> bool:
	return _loading.has(file_of(path))


## The level [param node] is on: in its world, the level itself or its container; [code]null[/code] for a node of no
## level of the set.
func get_level_of(node: Node) -> Node3D:
	var view := node
	while view != null and view.get_parent() != self:
		view = view.get_parent()
	if view == null:
		return null
	return _level_in(view)


## The node beside [param level] in its world, for what comes and goes there; [code]null[/code] for a level of no set.
func get_container(level: Node3D) -> Node3D:
	var view := _view_of(level)
	return view.get_node(NodePath(_CONTAINER)) as Node3D if view != null else null


## Put [param node] into the container of [param level] ([method get_container]) with the global transform
## [param at]: out of where it is, placed before it enters the level's world.
func move_into(node: Node3D, level: Node3D, at: Transform3D) -> void:
	var container := get_container(level)
	if container == null:
		push_error("LevelSet: %s is no level of the set." % level.name)
		return
	if node.get_parent() != null:
		node.get_parent().remove_child(node)
	node.transform = container.global_transform.affine_inverse() * at
	container.add_child(node)


## The spawn point named [param spawn_name] on [param level], or its "default" one if there is none by that name;
## [code]null[/code] if there is neither ([method SpawnPoint.find]).
func find_spawn_point(level: Node3D, spawn_name := &"default") -> SpawnPoint:
	return SpawnPoint.find(level, spawn_name)


## The scene file that [param path] names, as a level is known by: a "uid://" path (so the inspector keeps a picked
## file) becomes the file path, and "." and ".." in it go; empty if there is no such resource.
static func file_of(path: String) -> String:
	if not path.begins_with("uid://"):
		return path.simplify_path()
	var id := ResourceUID.text_to_id(path)
	return ResourceUID.get_id_path(id) if ResourceUID.has_id(id) else ""


## The level loaded in the background from [param path] goes into a world of its own, or
## [signal level_add_failed].
func _place(path: String, status: ResourceLoader.ThreadLoadStatus) -> void:
	# Taken from the loader even when the load has failed: until then the loader keeps the failure.
	var scene := ResourceLoader.load_threaded_get(path) as PackedScene
	var loaded := status == ResourceLoader.THREAD_LOAD_LOADED and scene != null
	_put(path, scene.instantiate() if loaded else null, ERR_CANT_OPEN)


## [param root], the level of [param path], goes into a world of its own; without a root, or with one that is no
## [Node3D], [signal level_add_failed] with [param missing] or [constant ERR_INVALID_DATA].
func _put(path: String, root: Node, missing: Error) -> void:
	if not root is Node3D:
		var error := missing if root == null else ERR_INVALID_DATA
		if root != null:
			root.free()
		push_error("LevelSet: the level \"%s\" could not be added (%s)." % [path, error_string(error)])
		level_add_failed.emit(path, error)
		return
	var view := SubViewport.new()
	view.name = path.get_file().get_basename().to_pascal_case()
	view.own_world_3d = true
	view.render_target_update_mode = SubViewport.UPDATE_DISABLED
	view.size = Vector2i(2, 2)
	add_child(view, true)
	var container := Node3D.new()
	container.name = _CONTAINER
	view.add_child(container)
	# Known before it enters the tree: what its nodes ask of the set as they get ready already finds it.
	_levels[path] = root
	level_made.emit(root)
	if not is_instance_valid(root) or root.get_parent() != null or _levels.get(path) != root:
		push_error("LevelSet: the level \"%s\" was taken away before it came into place." % path)
		if _levels.get(path) == root:
			_levels.erase(path)
		remove_child(view)
		view.queue_free()
		return
	view.add_child(root)
	view.move_child(root, 0)
	level_added.emit(root)


func _view_of(level: Node3D) -> SubViewport:
	if level == null or not _levels.has(level.scene_file_path) or _levels[level.scene_file_path] != level:
		return null
	return level.get_parent() as SubViewport


func _level_in(view: Node) -> Node3D:
	for level: Node3D in _levels.values():
		if level.get_parent() == view:
			return level
	return null
