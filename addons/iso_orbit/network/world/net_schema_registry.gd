class_name NetSchemaRegistry
extends Resource
## The schemas of objects that lie in levels: by their scene or by their script. Levels and objects keep no network
## nodes; a level of the game opens and plays without the network as before. The same on the server and on its
## clients ([member NetSession.schemas]).
##
## A node's schema: the one of its scene ([member Node.scene_file_path]) if there is one, else the one of its script or
## of the nearest of the script's bases.

## Schemas by the scene of the object.
@export var scenes: Dictionary[PackedScene, NetSchema] = {}
## Schemas by the script of the object's root; a script that extends it gets the same schema unless it has its own.
@export var scripts: Dictionary[Script, NetSchema] = {}


## Adds a schema for the objects of [param scene]. Returns this resource, so additions can be chained.
func add_scene(scene: PackedScene, schema: NetSchema) -> NetSchemaRegistry:
	scenes[scene] = schema
	return self


## Adds a schema for the objects whose root has [param script] or a script that extends it. Returns this resource, so
## additions can be chained.
func add_script(script: Script, schema: NetSchema) -> NetSchemaRegistry:
	scripts[script] = schema
	return self


## The schema of [param node], or null if it is not a networked object.
func schema_of(node: Node) -> NetSchema:
	if not node.scene_file_path.is_empty():
		for scene: PackedScene in scenes:
			if scene != null and scene.resource_path == node.scene_file_path:
				return scenes[scene]
	var script: Script = node.get_script()
	while script != null:
		var schema: NetSchema = scripts.get(script)
		if schema != null:
			return schema
		script = script.get_base_script()
	return null


## What is wrong with this registry, one line each; empty if nothing.
func get_problems() -> PackedStringArray:
	var problems := PackedStringArray()
	for entries: Dictionary in [scenes, scripts]:
		for key: Resource in entries:
			var schema: NetSchema = entries[key]
			var name := key.resource_path if key != null else "<empty>"
			if key == null or schema == null:
				problems.append("%s needs a schema." % name)
				continue
			if schema.visibility != NetSchema.Visibility.SPACE:
				problems.append("%s: objects of a level are seen by the players of that level (visibility SPACE)."
						% name)
			for problem in schema.get_problems():
				problems.append("%s: %s" % [name, problem])
	return problems


## What the server and its clients must have the same, as text.
func describe() -> String:
	var lines := PackedStringArray()
	for entries: Dictionary in [scenes, scripts]:
		for key: Resource in entries:
			var schema: NetSchema = entries[key]
			if key != null and schema != null:
				lines.append("%s:%s" % [key.resource_path, schema.describe()])
	lines.sort()
	return "\n".join(lines)
