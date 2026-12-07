class_name NetKind
extends Resource
## A kind of object that the server makes during play ([method NetWorld.spawn]): its scene and its [NetSchema].

## The scene of the object.
@export var scene: PackedScene
## What in the object is network state.
@export var schema: NetSchema


## A kind of [param kind_scene] with [param kind_schema].
static func of(kind_scene: PackedScene, kind_schema: NetSchema) -> NetKind:
	var kind := NetKind.new()
	kind.scene = kind_scene
	kind.schema = kind_schema
	return kind
