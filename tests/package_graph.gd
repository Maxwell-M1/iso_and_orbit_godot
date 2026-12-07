extends RefCounted
## Validates package manifests and resolves references in the files installed with each addon.

const ROOT := "res://addons/iso_orbit/"
const SOURCE_TYPES := ["gd", "tscn", "tres", "gdshader", "gdshaderinc", "cfg"]

var _script_tokens := RegEx.create_from_string(
		"#[^\\n]*|(?s:\"{3}.*?\"{3}|'{3}.*?'{3})|\"(?:\\\\.|[^\"\\\\\\n])*\"|'(?:\\\\.|[^'\\\\\\n])*'|[A-Za-z_][A-Za-z0-9_]*")
var _resource_tokens := RegEx.create_from_string(
		"(?s:/\\*.*?\\*/)|//[^\\n]*|;[^\\n]*|\"(?:\\\\.|[^\"\\\\\\n])*\"|'(?:\\\\.|[^'\\\\\\n])*'")
var _shader_tokens := RegEx.create_from_string(
		"(?s:/\\*.*?\\*/)|//[^\\n]*|\"(?:\\\\.|[^\"\\\\\\n])*\"|'(?:\\\\.|[^'\\\\\\n])*'")
var _resource_uid := RegEx.create_from_string("(?m)^uid=\"(uid://[a-z0-9]+)\"|^\\[gd_(?:scene|resource) [^\\n]*? uid=\"(uid://[a-z0-9]+)\"")
var _version := RegEx.create_from_string("^[0-9]+\\.[0-9]+\\.[0-9]+$")


func package_files(folder: String) -> PackedStringArray:
	var files := PackedStringArray()
	for name in DirAccess.get_files_at(folder):
		files.append(folder.path_join(name))
	for name in DirAccess.get_directories_at(folder):
		files.append_array(package_files(folder.path_join(name)))
	return files


func source_files(files: PackedStringArray) -> Dictionary:
	var sources := {}
	for path: String in files:
		if path.get_extension() in SOURCE_TYPES or path.ends_with(".uid") or path.ends_with(".import"):
			sources[path] = FileAccess.get_file_as_string(path)
	return sources


func validate(manifests: Dictionary, sources: Dictionary) -> PackedStringArray:
	var problems := PackedStringArray()
	for id: String in manifests:
		_check_manifest(id, manifests, problems)
	if not problems.is_empty():
		return problems
	var state := {}
	for id: String in manifests:
		_visit(id, manifests, state, [], problems)

	var classes := {}
	var uids := {}
	for path: String in sources:
		_index(path, sources[path], classes, uids, problems)
	var observed := {}
	for path: String in sources:
		_scan(path, sources[path], classes, uids, manifests, observed, problems)
	for id: String in manifests:
		for dependency: String in manifests[id].get("dependencies", []):
			if not observed.get(id, {}).has(dependency):
				problems.append("%s/module.json: unused dependency %s" % [ROOT + id, dependency])
	return problems


func _check_manifest(id: String, manifests: Dictionary, problems: PackedStringArray) -> void:
	var file := ROOT + id + "/module.json"
	var manifest: Variant = manifests[id]
	if not manifest is Dictionary or manifest.get("id") != id:
		problems.append("%s: missing or invalid manifest, expected id %s" % [file, id])
		return
	var kind := _kind(id)
	if manifest.get("kind", "standalone") != kind or _version.search(str(manifest.get("version", ""))) == null:
		problems.append("%s: expected kind %s and a major.minor.patch version" % [file, kind])
	var dependencies: Variant = manifest.get("dependencies", [])
	if not dependencies is Array:
		problems.append("%s: dependencies must be an array of package ids" % file)
		return
	var modules: Array[String] = []
	var seen := {}
	for dependency: Variant in dependencies:
		if not dependency is String or not manifests.has(dependency) or seen.has(dependency):
			problems.append("%s: unknown or duplicate dependency %s" % [file, dependency])
			continue
		seen[dependency] = true
		var target_kind := _kind(dependency)
		if kind == "adapter" and target_kind == "standalone":
			modules.append(dependency)
		elif target_kind != "library":
			problems.append("%s: %s cannot depend on %s (%s)" % [file, kind, dependency, target_kind])
	if kind == "adapter" and (modules.size() != 2 or id not in [
		"adapter_%s_to_%s" % [modules[0], modules[1]], "adapter_%s_to_%s" % [modules[1], modules[0]],
	]):
		problems.append("%s: expected exactly the two standalone modules in the adapter name" % file)


func _kind(id: String) -> String:
	if id.begins_with("adapter_"):
		return "adapter"
	if id.begins_with("library_"):
		return "library"
	return "standalone"


func _visit(id: String, manifests: Dictionary, state: Dictionary, trail: Array[String],
		problems: PackedStringArray) -> void:
	if state.get(id) == "done":
		return
	if state.get(id) == "open":
		problems.append("Package dependency cycle: " + " -> ".join(trail.slice(trail.find(id)) + [id]))
		return
	state[id] = "open"
	trail.append(id)
	for dependency: String in manifests[id].get("dependencies", []):
		_visit(dependency, manifests, state, trail, problems)
	trail.pop_back()
	state[id] = "done"


func _index(path: String, source: String, classes: Dictionary, uids: Dictionary, problems: PackedStringArray) -> void:
	if path.ends_with(".gd"):
		var name_follows := false
		for token in _script_tokens.search_all(source):
			var text := token.get_string()
			if name_follows:
				_register(classes, text, path, problems)
			name_follows = text == "class_name"
	if path.ends_with(".uid") and source.strip_edges().begins_with("uid://"):
		_register(uids, source.strip_edges(), path.trim_suffix(".uid"), problems)
	elif path.get_extension() in ["tscn", "tres", "import"]:
		var match_uid := _resource_uid.search(source)
		if match_uid != null:
			var key := match_uid.get_string(1) + match_uid.get_string(2)
			_register(uids, key, path.trim_suffix(".import"), problems)


func _register(index: Dictionary, key: String, path: String, problems: PackedStringArray) -> void:
	if index.has(key) and index[key] != path:
		problems.append("%s: %s is already declared by %s" % [path, key, index[key]])
	index[key] = path


func _scan(path: String, source: String, classes: Dictionary, uids: Dictionary, manifests: Dictionary,
		observed: Dictionary, problems: PackedStringArray) -> void:
	var extension := path.get_extension()
	if extension not in SOURCE_TYPES:
		return
	var id := _owner(path)
	var tokens := _script_tokens if extension == "gd" else _resource_tokens
	if extension in ["gdshader", "gdshaderinc"]:
		tokens = _shader_tokens
	for token in tokens.search_all(source):
		var text := token.get_string()
		var target := ""
		if text.begins_with("\"") or text.begins_with("'"):
			var quotes := 3 if text.begins_with("\"\"\"") or text.begins_with("'''") else 1
			var literal := text.substr(quotes, text.length() - 2 * quotes).c_unescape()
			if literal.begins_with("res://") and literal != "res://":
				target = literal.simplify_path()
			elif literal.begins_with("uid://") and literal != "uid://":
				target = uids.get(literal, literal)
		elif extension == "gd" and classes.has(text):
			target = classes[text]
		if target.is_empty():
			continue
		var supplier := _owner(target)
		if supplier == id:
			continue
		var location := "%s:%d" % [path, source.left(token.get_start()).count("\n") + 1]
		if not manifests.has(supplier):
			problems.append("%s: %s resolves outside the packages: %s" % [location, text, target])
			continue
		if not observed.has(id):
			observed[id] = {}
		observed[id][supplier] = true
		if supplier not in manifests[id].get("dependencies", []):
			problems.append("%s: %s uses undeclared dependency %s" % [location, text, supplier])


func _owner(path: String) -> String:
	return path.trim_prefix(ROOT).get_slice("/", 0) if path.begins_with(ROOT) else ""
