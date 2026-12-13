extends "res://tests/check_suite.gd"
## Conformance checks for shared assets (`shared/README.md`):
## - no asset under `res://shared/` that nothing outside the tests uses, also through other unused assets
## - no mesh material shadowed by `material_override` or a `surface_material_override/N`
## - no embedded image buffers inside `.glb` models
## - dependency direction: `levels/` -> `props/` -> `materials/` -> `textures/` and `shaders/`; no shared library
##   and nothing outside `shared/world` points into `levels/`; `shared/` never points to `gdscript/` except the
##   exceptions that `docs/en/known-issues.md` records
## - textures: `.webp` only, power of two, `<= 1024` in `props/` and `<= 2048` elsewhere, VRAM compression,
##   mipmaps (cursor images in `ui/cursors/`: lossless, no mipmaps); RGB normal maps use `compress/normal_map=1`,
##   packed RGBA ones never do
## - flat folder size cap on `res://shared/world/materials/` (`<= 30` files)
## - scenes and resources keep only known metadata keys

const SHARED_ASSET_EXTENSIONS := [
	"tscn", "tres", "glb", "gdshader", "gdshaderinc", "webp", "png", "wav", "res",
]
const TEXT_SCAN_EXTENSIONS := [
	"tscn", "tres", "gd", "gdshader", "gdshaderinc", "godot",
]
const MAX_TEXTURE_SIDE := 2048
const MAX_PROP_TEXTURE_SIDE := 1024
const MAX_FLAT_MATERIALS := 30
## The framework's own addon. Other folders under res://addons/ are third-party addons with rules of their own.
const FRAMEWORK_ADDON := "res://addons/iso_orbit/"
## Metadata keys a saved scene or resource may hold: the engine's editor state and the tab titles of a TabContainer.
## Any other key is a tool's working state saved by accident. A key the project needs is added here on purpose.
const KNOWN_METADATA := [
	"_edit_group_", "_edit_lock_", "_edit_pinned_properties_", "_edit_use_anchors_", "_tab_index", "_tab_name",
]
const LEVELS :="res://shared/world/levels/"
# Cursor images: imported lossless and without mipmaps.
const CURSORS := "res://shared/ui/cursors/"
const PROPS := "res://shared/world/props/"
const MATERIALS := "res://shared/world/materials/"
## What the files under each folder must not reference ([code]shared/README.md[/code], "Strict dependency direction").
const FORBIDDEN_TARGETS := {
	"res://shared/world/props/": [LEVELS],
	"res://shared/world/materials/": [LEVELS, PROPS],
	"res://shared/world/textures/": [LEVELS, PROPS, MATERIALS],
	"res://shared/world/shaders/": [LEVELS, PROPS, MATERIALS],
	"res://shared/world/lighting/": [LEVELS, PROPS],
	"res://shared/characters/": [LEVELS],
	"res://shared/audio/": [LEVELS],
	"res://shared/ui/": [LEVELS],
}
const KNOWN_ISSUES := "res://docs/en/known-issues.md"
## Each needs its folder named in the "Project files" section of [constant KNOWN_ISSUES].
const RECORDED_GDSCRIPT_REFS := [
	"res://gdscript/npc/knight_patrol.tscn",
	"res://gdscript/npc/island_patrol.tscn",
	"res://gdscript/things/boat.tscn",
	"res://gdscript/things/brazier.gd",
	"res://gdscript/things/lever.gd",
]


const PENDING_SCENES := [
	"res://gdscript/things/boat.tscn",
	"res://shared/world/levels/island/island.tscn",
	"res://shared/world/levels/world/ancient_circle/column_stump.tscn",
	"res://shared/world/levels/world/ancient_circle/fractured_column.tscn",
	"res://shared/world/levels/world/ancient_circle/gate_column.tscn",
	"res://shared/world/levels/world/ancient_circle/lantern_shelter.tscn",
	"res://shared/world/levels/world/ancient_circle/sleeping_fox.tscn",
	"res://shared/world/levels/world/ancient_circle/wayside_spring.tscn",
	"res://shared/world/levels/world/beacon_hillside.tscn",
	"res://shared/world/levels/world/brazier/brazier_lever.tscn",
	"res://shared/world/levels/world/brazier/start_brazier.tscn",
	"res://shared/world/levels/world/fern_court/fern_wall.tscn",
	"res://shared/world/levels/world/fern_court/griffin_nest.tscn",
	"res://shared/world/levels/world/larch_fence/larch_braced.tscn",
	"res://shared/world/levels/world/larch_fence/larch_rails.tscn",
	"res://shared/world/levels/world/larch_fence/larch_terminal.tscn",
	"res://shared/world/levels/world/mountain/mountain.tscn",
	"res://shared/world/levels/world/mountain/night_stone.tscn",
	"res://shared/world/levels/world/mountain/star_table.tscn",
	"res://shared/world/levels/world/stone_boundary/stone_perimeter.tscn",
	"res://shared/world/levels/world/stone_boundary/stone_wall_corner.tscn",
	"res://shared/world/levels/world/stone_boundary/stone_wall_long.tscn",
	"res://shared/world/levels/world/stone_boundary/stone_wall_long_alternate.tscn",
	"res://shared/world/levels/world/stone_boundary/stone_wall_short.tscn",
	"res://shared/world/levels/world/stone_boundary/stone_wall_side.tscn",
	"res://shared/world/levels/world/tower/signal_tower.tscn",
	"res://shared/world/levels/world/world.tscn",
	"res://shared/world/props/barrel/barrel.tscn",
	"res://shared/world/props/campfire.tscn",
	"res://shared/world/props/house/house.tscn",
	"res://shared/world/props/plants/buttercups.tscn",
	"res://shared/world/props/plants/meadow_grass.tscn",
	"res://shared/world/props/plants/white_stars.tscn",
	"res://shared/world/props/signal_fire/signal_fire.tscn",
	"res://shared/world/props/stones/bookstone.tscn",
	"res://shared/world/props/stones/fallen_tooth.tscn",
	"res://shared/world/props/stones/keel.tscn",
	"res://shared/world/props/stones/millstone.tscn",
	"res://shared/world/props/stones/riverback.tscn",
	"res://shared/world/props/stones/scree_fan.tscn",
	"res://shared/world/props/stones/shoulder.tscn",
	"res://shared/world/props/stones/split_crown.tscn",
	"res://shared/world/props/stones/tor.tscn",
	"res://shared/world/props/stones/twin_pebbles.tscn",
	"res://shared/world/props/stones/whaleback.tscn",
	"res://shared/world/props/stones/windcut.tscn",
	"res://shared/world/props/teleport_pad/teleport_pad.tscn",
	"res://shared/world/props/tent/tent.tscn",
	"res://shared/world/props/trees/bush.tscn",
	"res://shared/world/props/trees/grove_tree.tscn",
	"res://shared/world/props/trees/oak.tscn",
	"res://shared/world/props/trees/oak_autumn.tscn",
	"res://shared/world/props/trees/pine.tscn",
	"res://shared/world/props/well/well.tscn",
]
const PENDING_MODELS := [
	"res://shared/world/levels/island/tide_ledge.glb",
	"res://shared/world/levels/world/ancient_circle/column_stump.glb",
	"res://shared/world/levels/world/ancient_circle/fractured_column.glb",
	"res://shared/world/levels/world/ancient_circle/gate_column.glb",
	"res://shared/world/levels/world/ancient_circle/lantern_shelter.glb",
	"res://shared/world/levels/world/ancient_circle/sleeping_fox.glb",
	"res://shared/world/levels/world/ancient_circle/wayside_spring.glb",
	"res://shared/world/levels/world/beacon_ridge.glb",
	"res://shared/world/levels/world/brazier/brazier_lever.glb",
	"res://shared/world/levels/world/brazier/start_brazier.glb",
	"res://shared/world/levels/world/fern_court/fern_wall.glb",
	"res://shared/world/levels/world/fern_court/griffin_nest.glb",
	"res://shared/world/levels/world/larch_fence/larch_braced.glb",
	"res://shared/world/levels/world/larch_fence/larch_rails.glb",
	"res://shared/world/levels/world/larch_fence/larch_terminal.glb",
	"res://shared/world/levels/world/mountain/night_stone.glb",
	"res://shared/world/levels/world/mountain/star_table.glb",
	"res://shared/world/levels/world/mountain/windswept_peak.glb",
	"res://shared/world/levels/world/stone_boundary/stone_wall_corner.glb",
	"res://shared/world/levels/world/stone_boundary/stone_wall_long.glb",
	"res://shared/world/levels/world/stone_boundary/stone_wall_long_alternate.glb",
	"res://shared/world/levels/world/stone_boundary/stone_wall_short.glb",
	"res://shared/world/levels/world/tower/signal_tower.glb",
	"res://shared/world/props/barrel/oak_cask.glb",
	"res://shared/world/props/boat/solstice.glb",
	"res://shared/world/props/house/wellstead.glb",
	"res://shared/world/props/plants/buttercups.glb",
	"res://shared/world/props/plants/meadow_grass.glb",
	"res://shared/world/props/plants/white_stars.glb",
	"res://shared/world/props/signal_fire/firepit.glb",
	"res://shared/world/props/signal_fire/signal_fire.glb",
	"res://shared/world/props/stones/bookstone.glb",
	"res://shared/world/props/stones/fallen_tooth.glb",
	"res://shared/world/props/stones/keel.glb",
	"res://shared/world/props/stones/millstone.glb",
	"res://shared/world/props/stones/riverback.glb",
	"res://shared/world/props/stones/scree_fan.glb",
	"res://shared/world/props/stones/shoulder.glb",
	"res://shared/world/props/stones/split_crown.glb",
	"res://shared/world/props/stones/tor.glb",
	"res://shared/world/props/stones/twin_pebbles.glb",
	"res://shared/world/props/stones/whaleback.glb",
	"res://shared/world/props/stones/windcut.glb",
	"res://shared/world/props/teleport_pad/waypoint_teleport.glb",
	"res://shared/world/props/tent/wayfarer.glb",
	"res://shared/world/props/trees/grove_fir.glb",
	"res://shared/world/props/trees/hazel.glb",
	"res://shared/world/props/trees/hill_pine.glb",
	"res://shared/world/props/trees/valley_oak.glb",
	"res://shared/world/props/well/draw_well.glb",
]


func _checks() -> Array[Callable]:
	return [
		_check_no_unused_shared_files,
		_check_no_shadowed_materials,
		_check_model_instances,
		_check_glb_materials,
		_check_dependency_direction,
		_check_texture_budget_and_imports,
		_check_flat_folder_limits,
		_check_known_metadata,
	]


## An asset counts as used when a file outside res://shared/ and the tests reaches it, directly or through used shared
## files: a chain of assets that only point at each other is unused as a whole.
func _check_no_unused_shared_files() -> void:
	print("\n== shared assets: no unused files")
	var references := _collect_non_test_references()
	var reached := {}
	var pending: Array[String] = []
	for source: String in references:
		if not source.begins_with("res://shared/"):
			for target: String in references[source]:
				pending.append(target)
	while not pending.is_empty():
		var target: String = pending.pop_back()
		if reached.has(target):
			continue
		reached[target] = true
		for next: String in references.get(target, {}):
			pending.append(next)
	var unused := PackedStringArray()
	for path: String in _list_files("res://shared"):
		var extension := path.get_extension().to_lower()
		var import_script := extension == "gd" and FileAccess.get_file_as_string(path).contains(
				"extends EditorScenePostImport")
		if not (extension in SHARED_ASSET_EXTENSIONS) and not import_script:
			continue
		if not reached.has(path):
			unused.append(path)
	if not unused.is_empty():
		print("  unused shared files: ", ", ".join(unused))
	_expect(unused.is_empty(),
			"every asset in res://shared/ is used outside the tests, directly or through used assets")


## A mesh of the scene's own (a sub-resource) or a mesh file (.tres) that carries a material, on a node that overrides
## materials: the mesh's material is never seen.
func _check_no_shadowed_materials() -> void:
	print("\n== scenes: no shadowed mesh materials")
	var shadowed := PackedStringArray()
	var sub_header_re := RegEx.create_from_string("^\\[sub_resource\\s+type=\"([^\"]+)\"\\s+id=\"([^\"]+)\"\\]")
	var ext_header_re := RegEx.create_from_string(
			"^\\[ext_resource\\s[^\\]]*path=\"([^\"]+)\"[^\\]]*id=\"([^\"]+)\"\\]")
	var node_header_re := RegEx.create_from_string("^\\[node\\s+name=\"([^\"]+)\"")
	var mesh_mat_re := RegEx.create_from_string("(?m)^material\\s*=\\s*(?:SubResource|ExtResource)\\(\"([^\"]+)\"\\)")
	var mesh_ref_re := RegEx.create_from_string("(?m)^mesh\\s*=\\s*(SubResource|ExtResource)\\(\"([^\"]+)\"\\)")
	var override_re := RegEx.create_from_string("(?m)^(?:material_override|surface_material_override/\\d+)\\s*=")

	for path: String in _list_files("res://"):
		if path.get_extension().to_lower() != "tscn":
			continue
		if path.begins_with("res://tests/") or not _is_project_file(path):
			continue
		var text := FileAccess.get_file_as_string(path)
		var blocks := text.split("\n[")
		var meshes_with_material := {}
		for block_index in blocks.size():
			var block := blocks[block_index] if block_index == 0 else "[" + blocks[block_index]
			var sub_match := sub_header_re.search(block)
			if sub_match != null and mesh_mat_re.search(block) != null:
				meshes_with_material["SubResource:" + sub_match.get_string(2)] = true
			var ext_match := ext_header_re.search(block)
			if ext_match != null and ext_match.get_string(1).get_extension() == "tres" \
					and mesh_mat_re.search(FileAccess.get_file_as_string(ext_match.get_string(1))) != null:
				meshes_with_material["ExtResource:" + ext_match.get_string(2)] = true
		for block_index in blocks.size():
			var block := blocks[block_index] if block_index == 0 else "[" + blocks[block_index]
			var node_match := node_header_re.search(block)
			if node_match == null:
				continue
			var mesh_match := mesh_ref_re.search(block)
			if mesh_match == null:
				continue
			var mesh_key := "%s:%s" % [mesh_match.get_string(1), mesh_match.get_string(2)]
			if meshes_with_material.has(mesh_key) and override_re.search(block) != null:
				shadowed.append("%s (%s)" % [path, node_match.get_string(1)])

	if not shadowed.is_empty():
		print("  shadowed materials: ", ", ".join(shadowed.slice(0, 12)),
				" (total %d)" % shadowed.size())
	_expect(shadowed.is_empty(), "no MeshInstance3D overrides an already assigned inline mesh material")


func _check_model_instances() -> void:
	print("\n== imported models: no editable children or material changes in scenes")
	var cache := {}
	var issues := {}
	for path: String in _list_files("res://"):
		if path.get_extension() != "tscn" or not _is_project_file(path):
			continue
		var scene := load(path) as PackedScene
		if not scene:
			issues[path] = "unreadable"
			continue
		var roots := _model_roots(scene, cache)
		if roots.is_empty():
			continue
		var state := scene.get_state()
		# Editable paths are only available to scripts in the packed scene's dictionary.
		for editable: NodePath in scene._bundled.editable_instances:
			if _under_model(str(editable).trim_prefix("./"), roots):
				issues[path] = "editable " + str(editable)
				break
		for i in state.get_node_count():
			var node := str(state.get_node_path(i)).trim_prefix("./")
			if i > 0 and _under_model(str(state.get_node_path(i, true)).trim_prefix("./"), roots):
				issues[path] = "child " + node
				break
			for j in state.get_node_property_count(i):
				if state.get_node_property_name(i, j) != &"surface_material" or not state.get_node_property_value(i, j):
					continue
				for model: String in roots:
					if node == "." or model.begins_with(node + "/"):
						issues[path] = "surface_material on " + node
						break
	_check_migration(issues, PENDING_SCENES, "scenes keep imported models intact")


func _under_model(path: String, roots: Dictionary) -> bool:
	while not path.is_empty():
		if roots.has(path):
			return true
		path = path.get_base_dir()
	return roots.has(".")


## A level can edit a model inside another scene. Collect the model paths relative to each scene only once.
func _model_roots(scene: PackedScene, cache: Dictionary) -> Dictionary:
	if cache.has(scene):
		return cache[scene]
	var roots := {}
	cache[scene] = roots
	var state := scene.get_state()
	for i in state.get_node_count():
		var instance := state.get_node_instance(i)
		if not instance:
			continue
		var path := str(state.get_node_path(i)).trim_prefix("./")
		var source := instance.resource_path + ".import"
		if FileAccess.file_exists(source):
			var config := ConfigFile.new()
			if config.load(source) == OK and config.get_value("remap", "importer", "") == "scene":
				roots[path] = true
				continue
		for subpath: String in _model_roots(instance, cache):
			roots[subpath if path == "." else path.path_join(subpath).simplify_path()] = true
	return roots


func _check_migration(issues: Dictionary, pending: Array, title: String) -> void:
	var unexpected := PackedStringArray()
	for path: String in issues:
		if path not in pending:
			unexpected.append(path + " (" + issues[path] + ")")
	for path: String in pending:
		if not issues.has(path):
			unexpected.append(path + " (remove from pending list)")
	for message in unexpected:
		print("  model issue: ", message)
	_expect(unexpected.is_empty(), title)


func _model_material_issue(path: String, data: Dictionary) -> String:
	var config := ConfigFile.new()
	if config.load(path + ".import") != OK:
		return "missing import settings"
	var settings: Dictionary = config.get_value("params", "_subresources", {})
	var links: Dictionary = settings.get("materials", {})
	var materials: Array = data.get("materials", [])
	var meshes: Array = data.get("meshes", [])
	var used := {}
	for node: Dictionary in data.get("nodes", []):
		if not node.has("mesh"):
			continue
		var mesh := int(node.mesh)
		if mesh < 0 or mesh >= meshes.size():
			return "invalid mesh"
		for surface: Dictionary in meshes[mesh].get("primitives", []):
			var index := int(surface.get("material", -1))
			if index < 0 or index >= materials.size():
				return "missing material on " + str(node.get("name", mesh))
			var slot: String = materials[index].get("name", "")
			if slot.strip_edges().is_empty():
				return "unnamed material"
			var link: Dictionary = links.get(slot, {})
			var target: String = link.get("use_external/fallback_path", "")
			var uid: String = link.get("use_external/path", "")
			if not link.get("use_external/enabled", false) or target.get_file() != slot + ".tres" \
					or not FileAccess.file_exists(target) or not uid.begins_with("uid://") \
					or ResourceUID.text_to_id(uid) != ResourceLoader.get_resource_uid(target) \
					or not load(target) is Material:
				return "invalid external material for " + slot
			used[index] = true
	if used.size() != materials.size():
		return "unused material"
	return ""


func _check_glb_materials() -> void:
	print("\n== glb models: no embedded textures")
	var embedded := PackedStringArray()
	var issues := {}
	for path: String in _list_files("res://shared"):
		if path.get_extension().to_lower() != "glb":
			continue
		var file := FileAccess.open(path, FileAccess.READ)
		if file == null:
			embedded.append(path + " (unreadable)")
			continue
		var magic := file.get_32()
		var _version := file.get_32()
		var _total_length := file.get_32()
		var chunk_length := file.get_32()
		var chunk_type := file.get_32()
		if magic != 0x46546C67 or chunk_type != 0x4E4F534A:
			embedded.append(path + " (invalid glb header)")
			continue
		var json_bytes := file.get_buffer(chunk_length)
		var parsed: Variant = JSON.parse_string(json_bytes.get_string_from_utf8())
		if not (parsed is Dictionary):
			embedded.append(path + " (invalid json chunk)")
			continue
		var images: Array = (parsed as Dictionary).get("images", [])
		if not images.is_empty():
			embedded.append("%s (%d images)" % [path, images.size()])
		if path.begins_with("res://shared/world/"):
			var issue := _model_material_issue(path, parsed)
			if not issue.is_empty():
				issues[path] = issue
	_check_migration(issues, PENDING_MODELS, "each world model surface uses a named external material")
	if not embedded.is_empty():
		print("  glb with embedded images: ", ", ".join(embedded))
	_expect(embedded.is_empty(), "all .glb models under res://shared/ contain no images")


func _check_dependency_direction() -> void:
	print("\n== shared dependencies: direction and boundaries")
	var res_re := RegEx.create_from_string("res://[^\"'\\[\\]\\)\\s,;]+")
	var reverse_deps := PackedStringArray()
	var unexpected_gdscript := PackedStringArray()

	for path: String in _list_files("res://shared"):
		var forbidden: Array = []
		for prefix: String in FORBIDDEN_TARGETS:
			if path.begins_with(prefix):
				forbidden = FORBIDDEN_TARGETS[prefix]
		for target: String in _references(path, res_re):
			for prefix: String in forbidden:
				if target.begins_with(prefix):
					reverse_deps.append("%s -> %s" % [path, target])
			if target.begins_with("res://gdscript/") and not (target in RECORDED_GDSCRIPT_REFS):
				unexpected_gdscript.append("%s -> %s" % [path, target])

	# The recorded exceptions are the documented ones: each one's folder is named in the known issues.
	var known_issues := FileAccess.get_file_as_string(KNOWN_ISSUES)
	var project_files := known_issues.get_slice("## Project files", 1).get_slice("\n## ", 0)
	var undocumented := PackedStringArray()
	for recorded: String in RECORDED_GDSCRIPT_REFS:
		var folder := recorded.trim_prefix("res://").get_base_dir() + "/"
		if not project_files.contains(folder):
			undocumented.append(recorded)

	if not reverse_deps.is_empty():
		print("  reverse dependencies: ", ", ".join(reverse_deps))
	if not unexpected_gdscript.is_empty():
		print("  unexpected shared -> gdscript refs: ", ", ".join(unexpected_gdscript))
	if not undocumented.is_empty():
		print("  recorded but not documented in %s: %s" % [KNOWN_ISSUES, ", ".join(undocumented)])
	_expect(reverse_deps.is_empty(),
			"shared files reference only in the README's direction: levels, props, materials, textures and shaders")
	_expect(unexpected_gdscript.is_empty(), "res://shared/ has no unrecorded references to res://gdscript/")
	_expect(not project_files.is_empty() and undocumented.is_empty(),
			"every recorded res://gdscript/ exception is named in the known issues' project files")


func _check_texture_budget_and_imports() -> void:
	print("\n== textures: dimensions, power-of-two, compression and normal maps")
	var bad_dims := PackedStringArray()
	var bad_imports := PackedStringArray()
	for path: String in _list_files("res://shared"):
		var extension := path.get_extension().to_lower()
		if not (extension in ["webp", "png", "jpg", "jpeg", "tga", "bmp", "exr", "hdr", "svg"]):
			continue
		if extension != "webp":
			bad_imports.append("%s (not .webp)" % path)
		var image := Image.load_from_file(ProjectSettings.globalize_path(path))
		if image == null or image.is_empty():
			bad_dims.append(path + " (failed to load)")
			continue
		var width := image.get_width()
		var height := image.get_height()
		var limit := MAX_PROP_TEXTURE_SIDE if path.begins_with(PROPS) else MAX_TEXTURE_SIDE
		if not _is_power_of_two(width) or not _is_power_of_two(height):
			bad_dims.append("%s (%dx%d non-POT)" % [path, width, height])
		elif width > limit or height > limit:
			bad_dims.append("%s (%dx%d > %d)" % [path, width, height, limit])

		var import_path := path + ".import"
		var config := ConfigFile.new()
		if config.load(import_path) != OK:
			bad_imports.append(path + " (missing .import)")
			continue
		var compress_mode := int(config.get_value("params", "compress/mode", -1))
		var mipmaps := bool(config.get_value("params", "mipmaps/generate", false))
		var normal_mode := int(config.get_value("params", "compress/normal_map", 0))
		# A hardware cursor takes the texture's pixels as they are: cursor images are lossless, without mipmaps.
		var cursor := path.begins_with(CURSORS)
		if compress_mode != (0 if cursor else 2):
			bad_imports.append("%s (compress/mode=%d)" % [path, compress_mode])
		if mipmaps == cursor:
			bad_imports.append("%s (mipmaps=%s)" % [path, mipmaps])
		# Only pure RGB normal maps use compress/normal_map=1; packed RGBA maps keep extra channels in B/A, which the
		# normal map compression drops.
		if path.get_basename().ends_with("_normal"):
			var packed := _has_alpha_format(image.get_format())
			if not packed and normal_mode != 1:
				bad_imports.append("%s (RGB normal map needs compress/normal_map=1)" % path)
			elif packed and normal_mode == 1:
				bad_imports.append("%s (packed RGBA map must not use compress/normal_map=1)" % path)

	if not bad_dims.is_empty():
		print("  texture dimension issues: ", ", ".join(bad_dims))
	if not bad_imports.is_empty():
		print("  texture import issues: ", ", ".join(bad_imports))
	_expect(bad_dims.is_empty(),
			"all textures in res://shared/ are power-of-two, <= %dpx in props/ and <= %dpx elsewhere"
			% [MAX_PROP_TEXTURE_SIDE, MAX_TEXTURE_SIDE])
	_expect(bad_imports.is_empty(),
			"all textures in res://shared/ are .webp with VRAM compression and mipmaps (cursor images lossless "
			+ "without them) and valid normal flags")


func _check_flat_folder_limits() -> void:
	print("\n== folders: shared/world/materials stays curated")
	var material_count := 0
	var dir := DirAccess.open("res://shared/world/materials")
	if dir != null:
		for file_name: String in dir.get_files():
			if file_name.get_extension().to_lower() == "tres":
				material_count += 1
	print("  shared/world/materials/*.tres count: %d (limit %d)" % [material_count, MAX_FLAT_MATERIALS])
	_expect(material_count <= MAX_FLAT_MATERIALS,
			"shared/world/materials/ contains only shared palette materials (<= %d)" % MAX_FLAT_MATERIALS)


## Scenes and resources of the project, the tests included, hold only the metadata keys of [constant KNOWN_METADATA].
func _check_known_metadata() -> void:
	print("\n== scenes and resources: only known metadata")
	var metadata_re := RegEx.create_from_string("(?m)^metadata/([^\\s=]+)\\s*=")
	var unknown := PackedStringArray()
	for path: String in _list_files("res://"):
		if not (path.get_extension().to_lower() in ["tscn", "tres"]) or not _is_project_file(path):
			continue
		for hit: RegExMatch in metadata_re.search_all(FileAccess.get_file_as_string(path)):
			if not (hit.get_string(1) in KNOWN_METADATA):
				unknown.append("%s: %s" % [path, hit.get_string(1)])
	if not unknown.is_empty():
		print("  unknown metadata: ", ", ".join(unknown.slice(0, 12)), " (total %d)" % unknown.size())
	_expect(unknown.is_empty(), "scenes and resources hold only known metadata keys")


## The import settings belong to the model. Only the model can make their dependencies reachable.
func _references(path: String, res_re: RegEx) -> Dictionary:
	var targets := {}
	if path.get_extension().to_lower() == "glb":
		var config := ConfigFile.new()
		if config.load(path + ".import") == OK:
			var settings: Dictionary = config.get_value("params", "_subresources", {})
			var materials: Dictionary = settings.get("materials", {})
			for link: Dictionary in materials.values():
				if link.get("use_external/enabled", false):
					targets[link.get("use_external/fallback_path", "")] = true
			var script: String = config.get_value("params", "import_script/path", "")
			if script.begins_with("uid://") and ResourceUID.has_id(ResourceUID.text_to_id(script)):
				script = ResourceUID.get_id_path(ResourceUID.text_to_id(script))
			if not script.is_empty():
				targets[script] = true
	elif path.get_extension().to_lower() in TEXT_SCAN_EXTENSIONS:
		for hit: RegExMatch in res_re.search_all(FileAccess.get_file_as_string(path)):
			var target := hit.get_string(0).rstrip("\"'.,:;")
			if target != path:
				targets[target] = true
	return targets


func _collect_non_test_references() -> Dictionary:
	var references := {}
	var res_re := RegEx.create_from_string("res://[^\"'\\[\\]\\)\\s,;]+")
	for path: String in _list_files("res://"):
		if path.begins_with("res://tests/") or not _is_project_file(path):
			continue
		var targets := _references(path, res_re)
		if not targets.is_empty():
			references[path] = targets
	return references


## Whether the project's rules cover a file: every file except those of third-party addons.
static func _is_project_file(path: String) -> bool:
	return not path.begins_with("res://addons/") or path.begins_with(FRAMEWORK_ADDON)


func _list_files(root_dir: String) -> PackedStringArray:
	var result := PackedStringArray()
	_walk_dir(root_dir, result)
	return result


func _walk_dir(dir_path: String, out: PackedStringArray) -> void:
	var dir := DirAccess.open(dir_path)
	if dir == null:
		return
	var prefix := dir_path if dir_path.ends_with("/") else dir_path + "/"
	for file_name: String in dir.get_files():
		if not file_name.begins_with("."):
			out.append(prefix + file_name)
	for subdir_name: String in dir.get_directories():
		if subdir_name.begins_with("."):
			continue
		_walk_dir(prefix + subdir_name, out)


static func _is_power_of_two(value: int) -> bool:
	return value > 0 and (value & (value - 1)) == 0


static func _has_alpha_format(format: Image.Format) -> bool:
	return format in [
		Image.FORMAT_LA8,
		Image.FORMAT_RGBA8,
		Image.FORMAT_RGBA4444,
		Image.FORMAT_RGBAF,
		Image.FORMAT_RGBAH,
	]
