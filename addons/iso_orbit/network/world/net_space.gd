class_name NetSpace
extends RefCounted
## A space of interest of a [NetWorld]: a level, or the global space. Players see the objects of the spaces their own
## objects are in; objects without a place in the world (an inventory item, the state of a quest) live in the global
## space, which every peer has and which never goes away.
##
## A level's space numbers its networked objects in the order of the level's scene tree, from [member range_start]; a
## client checks its own copy of the level against [member manifest_hash]. Made and changed only by the [NetWorld];
## read it, do not write it, except [member placement].

## Where the space is in its life.
enum State {
	## Registered; its root is not in the tree yet, or not ready yet. On a client: announced or described, its objects
	## still coming.
	PENDING,
	## Its objects are in play.
	ACTIVE,
	## Its removal is asked for; nothing new comes into it.
	REMOVING,
	## Gone.
	REMOVED,
}

## The number of the global space.
const GLOBAL := 0

## The number of the space in its world: 0 for the global one, from 1 for levels; never given again in a session.
var id := 0
## The node the space's objects live under; it stays at the origin, without rotation or scale.
var root: Node
## What the space is, for the clients: the scene of the level, for example.
var key := ""
## The number of the first object of the level; the level's objects follow it in tree order.
var range_start := 0
## How many networked objects the level has.
var count := 0
## The paths of the level's networked objects from [member root], in tree order.
var paths := PackedStringArray()
## A hash of the level's networked objects: their paths and schemas in tree order.
var manifest_hash := 0
## Where the space is in its life.
var state := State.PENDING
## Puts an object moved into this space ([method NetWorld.move_to_space]) in its place:
## [code]func(node: Node, space: NetSpace, at: Transform3D)[/code]. Empty: the object is taken out of its parent,
## gets [param at] as its transform and is added under [member root].
var placement: Callable
## The level's own objects that are no longer there, by number: a client's copy of the level drops them.
var removed_ids := PackedInt64Array()
## Client: the level is described ([method NetWorld.describe_space]), so the server sends its objects.
var held := false
## Client: which description of the level the client holds. Each [method NetWorld.describe_space] makes a new copy of
## the level and gets a new number, so that the server tells that copy everything again.
var hold := 0
## Client: everything the level had when the server started sending it has come; it may enter the tree.
var synced := false


## Whether this is the global space.
func is_global() -> bool:
	return id == GLOBAL
