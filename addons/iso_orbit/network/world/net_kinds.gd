class_name NetKinds
extends Resource
## The kinds of objects that the server can make during play: players' characters, projectiles, dropped items. The
## same on the server and on its clients ([member NetSession.kinds]): a client with others is refused.

## The kinds by name.
@export var kinds: Dictionary[StringName, NetKind] = {}


## Adds the kind [param id] of [param scene] with [param schema]. Returns this resource, so additions can be chained.
func add(id: StringName, scene: PackedScene, schema: NetSchema) -> NetKinds:
	kinds[id] = NetKind.of(scene, schema)
	return self


## The kind [param id], or null.
func find(id: StringName) -> NetKind:
	return kinds.get(id)


## What is wrong with these kinds, one line each; empty if nothing.
func get_problems() -> PackedStringArray:
	var problems := PackedStringArray()
	for id: StringName in kinds:
		var kind: NetKind = kinds[id]
		if id.is_empty():
			problems.append("a kind without a name.")
		if kind == null or kind.scene == null or kind.schema == null:
			problems.append("the kind %s needs a scene and a schema." % id)
			continue
		for problem in kind.schema.get_problems():
			problems.append("the kind %s: %s" % [id, problem])
	return problems


## What the server and its clients must have the same, as text.
func describe() -> String:
	var ids := kinds.keys()
	ids.sort_custom(func(first: StringName, second: StringName) -> bool: return str(first) < str(second))
	var lines := PackedStringArray()
	for id: StringName in ids:
		var kind: NetKind = kinds[id]
		if kind != null and kind.scene != null and kind.schema != null:
			lines.append("%s=%s:%s" % [id, kind.scene.resource_path, kind.schema.describe()])
	return "\n".join(lines)
