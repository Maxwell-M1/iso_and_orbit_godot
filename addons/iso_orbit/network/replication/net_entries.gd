class_name NetEntries
extends RefCounted
## The world's part of a stream packet. From the server: the owner section (the client's controlled objects, each with
## its epoch, the last frame of its input applied, the server tick it was applied at, how many frames wait, the version
## of its state now, the player's command up to which every one for it is done, and a byte of flags
## ([constant CONTROLLED_IN_TRANSIT])), then entries, each a [enum Type] byte and its fields, until the end of the
## packet. From a client: the level spaces it holds, each with the number of its description, then the lives of objects
## it ended on its own or did not make, each an object and a generation, then the frames of its input ([NetInputSource])
## in groups: an object, its epoch and the count, then each frame's number (the first whole, the others as the step from
## the one before), length and bytes; then the player's commands not acknowledged, oldest first
## ([method NetSession.send_command]): each its number (the first whole, the others as the step), its code, the frame it
## follows, its object (0: the slot) with that object's epoch, and the length and bytes of its arguments.
##
## [codeblock]
## SPACE    space, key, range start, count, manifest hash
## SYNCED   space, description         everything the space had when it came into view has arrived
## REMOVED  space
## SPAWN    object, generation, kind, space, owner, epoch, appear tick, tick, version, jumps, flags, layout check, state
## UPDATE   object, tick, version, jumps, flags, state
## DESPAWN  object, generation, tick, reason
## CHANGE   object, tick, owner, space, epoch
## EVENT    event, tick, lifetime, flags, object or space, [place], name, arguments
## [/codeblock]

## What an entry is: its first byte.
enum Type {
	SPACE = 1,
	SYNCED,
	REMOVED,
	SPAWN,
	UPDATE,
	DESPAWN,
	CHANGE,
	EVENT,
}

## A state's flag: the fields of the object's owner are in it, not those of the others.
const STATE_OWNER := 1
## A state's flag: the object rides on another one; the carrier's number follows, and the placing values are relative
## to the carrier's root.
const STATE_CARRIED := 2
## A controlled object's flag in the owner section: it is in transit ([method NetWorld.set_in_transit]).
const CONTROLLED_IN_TRANSIT := 1
## An event's flag: it belongs to a space, not to an object.
const EVENT_SPACE := 1
## An event's flag: a place follows.
const EVENT_PLACE := 2
## The most level spaces a client tells it holds.
const MAX_HELD := 8
## The most ended lives a client tells in one packet.
const MAX_CLAIMS := 8
## The most bytes of a despawn's reason.
const MAX_REASON_BYTES := 32
## The most bytes of a space's key.
const MAX_KEY_BYTES := 256
## The most entries a server's packet holds: a bound for a damaged packet.
const MAX_ENTRIES := 1200
## The most bytes of one frame of input.
const MAX_INPUT_BYTES := 512
## The most frames and groups of frames in a client's packet.
const MAX_FRAMES := 256
## A client sends every frame of input the server has not acknowledged, up to this many bytes of them with their
## headers and this old: the oldest go first. The server never runs a frame lost for good.
const FRAME_WINDOW_BYTES := 600
const FRAME_WINDOW_SECONDS := 1.0
## The most commands in a client's packet, and the most bytes they take there.
const MAX_COMMANDS := 16
const COMMAND_PACKET_BYTES := 400
## The most bytes of the arguments of one command.
const MAX_COMMAND_BYTES := 255
## The most commands a client keeps until the server acknowledges them.
const MAX_WAITING_COMMANDS := 256
