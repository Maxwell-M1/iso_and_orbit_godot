# Network Play

[← Documentation index (demo repository)](../../../docs/en/index.md)

Server-authoritative multiplayer for Godot. The server accepts players at any time; a player whose connection drops
has a configurable grace period (60 s by default) to return to the same slot over the same or a new connection—even
after a client crash—while players who leave or time out never disrupt the rest of the session.

Transport runs over ENet (UDP) or an in-process loopback network for automated tests and a local host client. On the
server, `session.world` owns all networked objects (kinds, spaces/levels, ownership, and lifecycles). Each client
receives network replicas of the objects in view, rendered slightly behind the server for smooth motion despite packet
jitter, follows its player across levels, streams per-tick input frames for controlled objects, and sends reliable
commands executed once each on the server.

Part of Iso & Orbit. Tested on Godot 4.7.2 and 4.8. MIT license (see `LICENSE`).

## Contents

| File | Class | Responsibility |
|---|---|---|
| `session/net_session.gd` | `NetSession` (`Node`) | Session endpoint: server (`start_server()`, `open()`, `stop()`) or client (`start_client()`, `start_return()`, `leave()`); joining, connection loss, reconnection, fixed per-tick phases, pause ownership (`request_pause()`), commands (`register_command()`, `send_command()`), and player-choice validation (`choice_rule`) |
| `session/player_slot.gd` | `PlayerSlot` (`RefCounted`) | Server-side player record: slot ID, unique name, local flag, state (`ACTIVE`, `LOST`, `LEFT`), leave reason, and epoch |
| `session/net_session_settings.gd` | `NetSessionSettings` (`Resource`) | Player cap, connection/return timeouts, budgets, interpolation delay, and input-queue tuning |
| `session/net_return_file.gd` | `NetReturnFile` (`RefCounted`) | Persisted session token enabling crash recovery back to the same slot |
| `session/net_packets.gd`, `session/net_stream.gd` | `NetPackets`, `NetStream` (`RefCounted`) | Bounds-checked packet serialization, disconnect codes, sequence numbers, and acknowledgements |
| `session/net_clock.gd` | `NetClock` (`RefCounted`) | Round-trip estimation, estimated server tick, and client display tick for replica interpolation |
| `transport/net_transport.gd`, `transport/net_host.gd`, `transport/net_host_event.gd` | `NetTransport`, `NetHost`, `NetHostEvent` | Transport abstraction: hosts, peers, unreliable packets up to 1200 bytes, and coded disconnects |
| `transport/enet_transport.gd`, `transport/enet_host.gd` | `ENetTransport`, `ENetHost` | UDP transport backed by Godot's `ENetConnection`, with range coder compression (`compression`, on by default) and optional DTLS encryption (`tls_options`, `tls_hostname`) |
| `transport/loopback_network.gd`, `transport/loopback_transport.gd`, `transport/loopback_host.gd` | `LoopbackNetwork`, `LoopbackTransport`, `LoopbackHost` | Deterministic in-process network with ENet-like handshake, latency, jitter, packet loss/duplication, loss bursts, one-way/two-way outages, and address changes repeatable by seed |
| `world/net_world.gd` | `NetWorld` (`Node`) | Authoritative object registry (`session.world`): IDs, owners, spaces, epochs, deferred server requests (`spawn()`, `despawn()`, `set_owner_slot()`, `set_controlled()`, `set_carrier()`, `move_to_space()`, `add_space()`, `remove_space()`, `mark_teleported()`, `mark_dirty()`, `emit_event()`, `emit_space_event()`), lifecycle signals; client replicas, level following (`describe_space()`, `release_space()`), and hero adoption (`adopt()`, `release()`) |
| `world/net_space.gd` | `NetSpace` (`RefCounted`) | Registered level or global space: level object IDs, scene object-list hash, and activation state |
| `world/net_kinds.gd`, `world/net_kind.gd` | `NetKinds`, `NetKind` (`Resource`) | Catalog of runtime-spawnable object kinds (scene plus `NetSchema`) |
| `world/net_schema_registry.gd` | `NetSchemaRegistry` (`Resource`) | Maps pre-placed level objects to `NetSchema` entries by scene or script |
| `world/net_operation.gd` | `NetOperation` (`RefCounted`) | Multi-tick server operation tied to a player and object, auto-cancelled if either disappears or changes epoch |
| `replication/net_schema.gd`, `replication/net_property.gd` | `NetSchema`, `NetProperty` (`Resource`) | Replicated property list, interpolation modes, `server_only` nodes, visibility rules, and lifecycle callback names |
| `replication/net_state_codec.gd` | `NetStateCodec` (`Resource`) | Custom binary state codec for complex objects (such as characters): read, encode, decode, blend, apply, and peer simulation control |
| `prediction/net_input_source.gd` | `NetInputSource` (`Resource`) | Records per-tick player input on the client and feeds it to the authoritative object on the server |
| `prediction/net_predictor.gd` | `NetPredictor` (`RefCounted`) | Client-side prediction engine managed by `NetWorld`: stores input/state history, compares against server states, replays on mismatch, and glides visual corrections |
| `replication/net_codec.gd`, `replication/net_layout.gd`, `replication/net_reader.gd` | `NetCodec`, `NetLayout`, `NetReader` (`RefCounted`) | Bounds-checked wire encoding, precision quantization, interpolation, and per-audience object layouts |
| `replication/net_server_stream.gd`, `replication/net_slot_view.gd` | `NetServerStream`, `NetSlotView` (`RefCounted`) | Server replication stream: per-player visibility, acknowledgement tracking, and retransmission |
| `replication/net_client_stream.gd`, `replication/net_copy.gd` | `NetClientStream`, `NetCopy` (`RefCounted`) | Client replication stream: replica state buffers, events, and interpolation at the display tick |
| `replication/net_entries.gd`, `replication/net_event.gd` | `NetEntries`, `NetEvent` (`RefCounted`) | Stream packet entries and one-shot object/space events |
| `ui/net_connection_overlay.tscn`, `ui/net_connection_overlay.gd` | `NetConnectionOverlay` (`CanvasLayer`) | Ready-made connection status overlay: connecting banner, lost-connection countdown with **Leave**, and disconnect reason with **OK** |

Standalone—requires no other addon.

## Setup

1. Copy this folder to `res://addons/iso_orbit/network/`.
2. On the server (dedicated or hosting game), add a `NetSession` node to your scene tree and start it:

   ```gdscript
   var transports: Array[NetTransport] = [ENetTransport.new(7000)]
   session.start_server(transports)
   ```

   `NetSession` must be inside the scene tree because it runs on physics ticks. Connect `slot_joined`, `slot_lost`,
   `slot_returned`, and `slot_left` to spawn player characters, handle disconnections, and clean up departing players;
   `slots_changed` fires after each transition (and on clients whenever the player list updates). Call
   `open(transport)` to add another transport at runtime (for example, opening a local single-player session to LAN
   clients), and `stop()` to shut down the server and notify all connected clients immediately.
3. On each client, add a `NetSession` node and connect:

   ```gdscript
   session.start_client(ENetTransport.new(), "192.168.1.20", 7000, "Wanderer")
   ```

   Instance `ui/net_connection_overlay.tscn`, assign its `session`, and return to your menu when the session finishes:

   ```gdscript
   overlay.session = session
   overlay.finished.connect(func(_reason: NetSession.CloseReason) -> void:
       get_tree().change_scene_to_file(MENU))
   ```

   Games building custom connection UI connect `state_changed` and `closed(reason)` instead: `CONNECTED` runs normal
   play; `LOST` and `RECONNECTING` indicate a dropped connection with `get_return_time_left()` and a button calling
   `leave()`; `closed` ends the client session.
4. To support crash recovery, check for a return file at startup:

   ```gdscript
   var file := NetReturnFile.read(settings.return_file)
   if file != null and file.can_return():
       session.start_return(ENetTransport.new(), file)
   ```

Server and clients must agree on the physics tick rate, `kinds`, `schemas`, and `game_hash` (a numeric value covering
anything else that must match, such as game version); mismatches are rejected with `VERSION`.

In the demo repository, `gdscript/network/` wires the full stack: `demo_net_game.gd` configures both roles from one
place, `net_server.tscn` runs a server, `net_client.tscn` runs a client with the overlay, lost-player badges, and crash
return, and `net_launcher.tscn` launches them.

## Joining, connection loss, and reconnection

A connecting client sends hello packets until the server responds. The server assigns a slot with a unique display name:
duplicates receive the lowest unused suffix starting at 2 (`"Wanderer 2"`), comparison is case-insensitive, control
characters and bidirectional marks are stripped, and names are capped at 24 characters. Full servers reject newcomers
with `FULL`, while returning players reclaim their reserved slot.

Once accepted, both sides exchange one packet per physics tick. The player enters play as soon as each side receives the
other's first tick packet: the server emits `slot_joined` on the client's first packet, and the client enters
`CONNECTED` on the server's first packet (until then the slot is hidden from the player table). If an initial attempt is
not admitted within 4 s, the client starts a fresh attempt up to the 10 s `connect_timeout`; every attempt from one
launch shares the same random client token so the server recognizes retries and keeps the same slot and name. If the
client gives up (`CONNECT_FAILED`), the server silently discards the unconfirmed slot 4 s after its last hello.

With default settings:

| Event | Client state | Server and other players |
|---|---|---|
| No server packet or no new acknowledgement for 2 s (detects one-way links) | `LOST` (connection shown as dropped) | — |
| No client packet for 3 s | — | Slot enters `LOST` (`slot_lost`); other players continue uninterrupted |
| Packets resume on the original connection | `CONNECTED` | Slot returns to `ACTIVE` (`slot_returned`, epoch increments) |
| Original connection stays silent for 3 s after loss | `RECONNECTING`: tries one new connection at a time (4 s each) using the slot token; client IP/port changes are supported | Slot migrates to the new connection (`slot_returned`); old connection drops |
| 60 s pass without packets both ways (on the client: without server packets, or without a new acknowledgement) | `CLOSED` (`TIMEOUT`) | Slot removed (`slot_left`, `TIMEOUT`) |
| Client closes on a packet it cannot read | `CLOSED` (`PROTOCOL_ERROR`); the return file is removed | Slot removed at once (`slot_left`, `PROTOCOL_ERROR`) |
| Player calls `leave()` | `CLOSED` (`LEFT`) immediately | Slot removed (`slot_left`, `LEFT`) on disconnect; while reconnecting, the new connection's hello names the leaving launch, so the slot goes at once even before the server has answered |
| Server calls `stop()` | `CLOSED` (`SERVER_STOPPED`) on disconnect | — |

All deadlines count in unpaused physics ticks, so pausing a solo or host session never triggers timeouts. The only
exception is an unknown connection that never sends a hello, which drops after `attempt_timeout` even while paused so
strangers cannot occupy the peer pool. A normal exit removes the return file; a crash leaves it intact so restarting
within `return_window` reconnects to the same slot and name via `start_return()` (rebuilding client world state from
scratch). A second launch on the same machine sees the active return file and joins as a new player; a return from
another launch (told apart by its random client token) to a slot that is currently active is rejected with `SLOT_BUSY`.
Once another launch has taken the slot over, the earlier launch is rejected with `SLOT_BUSY` too if it reconnects with
the world it held (a game that froze and woke up after the player restarted it): the slot follows the newer launch. A
return that never reaches the server (`CONNECT_FAILED`) keeps the return file, so the player can try again while
`return_window` lasts.

`get_return_time_left()` reserves the last measured round-trip time: the server counts from the last packet it received,
which the client cannot see, so the client's countdown never overestimates the server's remaining grace period
(reaching `0` that much before the server gives up). The client counts from the last moment the connection worked both
ways: server packets that keep coming while the server acknowledges nothing new of the client's (a one-way link) give
no more time.

## Pause ownership

In multiplayer, `NetSession` owns scene-tree pausing. Request pauses through the server session's
`request_pause(source, on)` instead of mutating `SceneTree.paused` directly, and disable standalone pausing on other
addons (`LevelHost.pause_game = false` and `UiRoot.pause_game = false`).

The server pauses the tree whenever at least one source requests a pause and no remote player (from another process) is
joined, lost, or joining—such as a local solo session or a host nobody has joined yet. Once any remote player is
present, pause requests stay queued and any external pause is cleared with a warning so one player never freezes the
server. When the last remote player leaves, queued pause requests take effect again. When no remote players are present,
external pauses not created by the session are left untouched.

Freed request sources are released automatically. The tree pauses and resumes only between physics ticks (never
mid-tick) and always unpauses when the server stops. Calling `request_pause()` on a remote client does nothing (and logs
a warning in debug builds). While paused, sessions still pump and answer network traffic so connections stay alive, but
session ticks, RTT sampling, and apply/display/input phases suspend.

## Connection overlay

`NetConnectionOverlay` is a `CanvasLayer` on layer 30 with a top panel. With `session` assigned, it displays:

| Session state | Overlay display |
|---|---|
| `CONNECTING` | "Connecting to the server…" and **Leave** (aborts immediately); set `show_while_connecting` to `false` if your game shows its own connecting screen |
| `CONNECTED` | Hidden |
| `LOST`, `RECONNECTING` | "Connection lost", whole seconds remaining (`get_return_time_left()`), and **Leave** (disconnects immediately) |
| Closed with `LEFT` or server `STOPPED` | Hidden; emits `finished(reason)` immediately |
| Closed for any other reason | Reason message (for example, "Could not come back to the game" for `TIMEOUT`, "The server is full" for `FULL`) and **OK**, which emits `finished(reason)` |

Because gameplay continues during `LOST`/`RECONNECTING`, the overlay does not grab keyboard focus while showing
**Leave**—Space or Enter pressed during play never accidentally disconnects the player. The player must LMB click
**Leave** (or explicitly move focus to it); the closing **OK** button grabs focus immediately. `finished` fires once per
close unless the game restarts the session before **OK** is pressed, and handlers may restart the session directly from
`finished`.

When game code closes a client session for its own reason, call `set_close_message(text)` beforehand so the overlay
displays that message and waits for **OK** regardless of the close reason. For example, with
`adapter_levels_to_network`:

```gdscript
net_levels.following_failed.connect(func(_reason: StringName) -> void:
    overlay.set_close_message("The level could not be loaded"))
```

`NetConnectionOverlay` inherits the project theme (or a custom theme set on its panel). All labels are exported
properties translated through Godot's localization system (the demo's translation catalogs include them). The overlay
continues functioning while the tree is paused. To accept clicks while a loading screen is active, register its panel
with the loading screen (for example, `net_levels.register_overlay(overlay.panel)`).

How other players see a disconnected player is up to game code. On the server, controlled objects receive neutral input
so the character halts in place. In the demo repository, `gdscript/network/demo_lost_badges.gd` (`DemoLostBadges`) reads
`session.get_slots()` to show a status badge over each lost player's objects (configured via its exported `badge` scene;
leave empty to disable).

## Networked objects on the server

A networked object is an ordinary Godot node paired with a `NetSchema` defining its replicated properties, server-only
child nodes, visibility scope, and lifecycle callbacks. Props such as levers, doors, or chests require no networking
boilerplate. Pre-placed level objects match a schema from `session.schemas` (by scene, script, or base script);
runtime-spawned objects come from `session.kinds`:

```gdscript
var lever := NetSchema.of([^":on"])
lever.spawned_method = &"net_spawned"           # net_spawned(role): object entered play
lever.despawning_method = &"net_despawning"     # net_despawning(reason): final callback before exit
session.schemas = NetSchemaRegistry.new().add_script(Lever, lever)
session.kinds = NetKinds.new().add(&"crate", preload("res://things/crate.tscn"), NetSchema.of([^":opened"]))
```

`NetSession` validates both catalogs on startup: missing scenes or schemas, duplicate properties, or invalid property
paths abort startup with `ERR_INVALID_DATA` and report each error.

### Spaces

Each level is registered as a `NetSpace` before entering the scene tree:

```gdscript
var space := session.world.add_space(level)
add_child(level)
```

Level objects receive deterministic IDs in scene-tree order, and the space computes a hash of its object list that
clients verify against their own scene copy of the level. Objects become active in the first apply phase after the level
is ready in the tree (`space_activated`). Calling `remove_space(space)` removes them from play (invoking each object's
despawning callback with `SPACE_REMOVED`, then emitting `space_removed`) while leaving node freeing to the level's
owner. Freeing a level without calling `remove_space()` tears down its space with a single warning.

Because clients instantiate each level from its `.tscn` file, `add_space()` briefly instantiates one out-of-tree copy of
the scene to sample its baseline state and frees it immediately. Any server edits applied before or after `add_space()`
(such as loading saved world state) replicate automatically, while unchanged level objects incur zero bandwidth.
Code-built levels without a scene file replicate full state for all objects.

Objects without a physical level location (such as inventory items or quest state) live in `world.global_space`, which
persists for the entire session and pauses with the tree. Visibility rules:

| `visibility` | Allowed space | Visible to |
|---|---|---|
| `SPACE` (default) | Level space | Players currently following that level (the level where one of their controlled objects last spawned or moved) |
| `OWNER` | Global space | Owning player only |
| `ALL` | Global space | All players |

`spawn()` and `move_to_space()` reject combinations that violate this table; pre-placed level objects must use `SPACE`.

### Requests and notifications

Server game code submits requests to `NetWorld`, which validates them immediately and executes them during the next
apply phase. Each physics tick runs two apply phases: right after receiving incoming network traffic, and at the end of
the tick right before sending outgoing packets.

| Request | Immediate effect | Apply-phase effect |
|---|---|---|
| `spawn(kind, space, at, params, owner)` | Instantiates node out of tree and assigns its ID (`get_id()`, `find_pending()`) | Applies `params` before `_ready()`, adds node at transform `at`, then calls `spawned_method` and emits `object_spawned` (all nodes in a batch enter the tree before any callback fires) |
| `despawn(node, reason)` | Removes node from `find()` immediately | Calls `despawning_method`, emits `object_despawning`, and frees node (nested networked objects follow in order). Pending unspawned objects are freed silently |
| `set_owner_slot(node, slot)` | — | Changes owner, increments epoch, clears control, resends audience-appropriate state, emits `owner_changed` |
| `set_controlled(node, on)` | — | Grants or revokes player input control for the owning slot (a player may control multiple objects; server slot `0` controls none) |
| `set_in_transit(node, on)` | — | Marks a controlled object in transit: applies neutral input once (`NetInputSource.neutral()`), steps without input, drops client frames, runs commands immediately. Client stops generating frames and renders server state until cleared, then predicts again (`is_in_transit()` on both sides). Any other meaning of the flag is up to the game. Changing owner clears the flag |
| `move_to_space(node, space, at)` | — | Moves object via the target space's `placement`, increments epoch, moves nested networked objects along, emits `space_changed`. Pre-placed level objects cannot change spaces (`ERR_INVALID_PARAMETER`) |

Callbacks and signal handlers may freely issue new requests, stop the session, or free nodes—`NetWorld` never runs
callbacks mid-mutation and processes follow-up requests in the next round of the same apply phase (up to
`MAX_ROUNDS = 16` rounds per phase; excess rounds defer to the next phase with an error).

Non-`despawn()` tree mutations on the server:

| Server action | Result |
|---|---|
| `queue_free()` | Treated as `despawn()` with reason `FREED` (callbacks fire before deletion) |
| `free()` | Drops record immediately without callbacks and logs a warning (freeing a whole level logs one warning) |
| Removing from tree | Object remains registered as detached (`is_detached()`) until re-added to its space |
| Parenting outside any space | Treated as detached, with a warning |
| Manual reparenting into another space | Runtime-spawned objects migrate with a warning and incremented epoch; pre-placed level objects become detached with a warning until returned to their own level |
| Reparenting under another node within the same space | Valid; clients see the object at its transform relative to the space root |
| Stopping the session | Calls `despawning_method` with `SESSION_ENDED` on every object, then frees runtime-spawned objects while leaving pre-placed level objects intact. Removing an active `NetSession` from the tree shuts down without callbacks; removed by a handler of one of its signals in the middle of a tick (a scene change on `slot_left`), it skips the rest of that tick, as after a `stop()` from a signal, and shuts down when the current phase ends |

When a player leaves, their objects remain owned by their slot until your `slot_left` handler decides what to do:

```gdscript
func _on_slot_left(slot: PlayerSlot) -> void:
	for node in session.world.get_owned(slot.id):   # includes pending spawns
		session.world.despawn(node, &"left")
```

### Long work

`start_operation(slot_id, node, timeout)` tracks multi-tick server workflows such as loading a destination level before
travel. It resolves in an apply phase with exactly one signal—either `finished` (after `complete()` if all preconditions
still hold) or `cancelled(reason)`:

- `SLOT_LEFT`: the player left;
- `DESPAWNED`: the object left play;
- `EPOCH_CHANGED`: the object changed owner or space;
- `TIMEOUT`: the timeout expired;
- explicit `cancel()`; or
- `SESSION_ENDED`: the session stopped.

Long workflows never have to manually re-check whether the player and object still exist.

## Network replicas on clients

Each client holds network replicas of everything its player can see: `ALL` and player-owned `OWNER` objects in the
global space, plus objects in the level the player currently follows (where one of their controlled objects last spawned
or moved; if the player's hero dies, the client stays on that level until the level is removed). Replicas of
runtime-spawned kinds are instantiated from the kind's scene with `server_only` nodes stripped; replicas of pre-placed
level objects are the nodes inside the client's local scene copy of that level.

Every replica receives its initial server state before `_ready()` runs, so `Area3D` nodes never trigger false overlaps
at the world origin. Replicas render `interpolation_delay` (0.1 s by default) behind the estimated server tick
(`session.get_display_tick()`). Over an in-memory loopback transport (the local host client), replicas lag by just one
tick because packets never arrive late and a longer delay would desynchronize contact with the host's hero.

Client `NetWorld` rejects mutating server requests as errors, while read queries work identically on replicas: `find()`,
`get_id()`, `get_owner_slot()`, `get_epoch()`, `get_space()`, `get_role()`, `same_space()`, `get_spaces()`, and
`get_controlled()` (for the local player's slot). `session.get_slots()` exposes the replicated player table alongside
`slots_changed`.

### Following the player's level

Client game code loads level scenes while `NetWorld` dictates which space to follow and when its initial state is
complete:

```gdscript
var world := session.world
world.space_announced.connect(func(space: NetSpace) -> void:
	var level: Node = load(space.key).instantiate()   # space.key matches the key given to add_space()
	world.describe_space(space, level))               # keep out of the scene tree until synced
world.space_synced.connect(func(space: NetSpace) -> void: levels.add_child(space.root))
world.space_removed.connect(func(space: NetSpace) -> void:
	if is_instance_valid(space.root) and not space.root.is_queued_for_deletion():
		space.root.queue_free())
```

| Event | Client behavior |
|---|---|
| Controlled object spawns in or moves to a level | Emits `space_announced(space)`; game instantiates the level scene and calls `describe_space()` |
| `describe_space(space, root)` | Validates the level's object hash against the server (`ERR_INVALID_DATA` on mismatch), strips `server_only` nodes, and signals the server to stream modified level objects, despawns, and runtime-spawned objects |
| Initial sync completes | Old level replicas receive `despawning_method` with `SPACE_LEFT` and leave; emits `space_synced(space)` so game adds `space.root` to the tree, activating its objects (`space_activated`). Objects that moved directly from the old level to the new one transfer without despawning |
| Newer level announced mid-load | Drops the loading space (`space_removed`); newest announcement wins |
| Server removes the level | Replicas receive `SPACE_REMOVED`, then `space_removed` fires |

Call `release_space(space)` to abandon a space before initial sync completes.

On the server, `slot_space_synced(slot, space)` fires once per `describe_space()` when the client acknowledges complete
initial state for that space (`is_space_synced(slot_id, space)` queries the same state). For projects using `LevelSet`
and `LevelHost`, `addons/iso_orbit/adapter_levels_to_network/` automates this entire lifecycle including travel.

### How replicas display state

Each `NetProperty` in a schema chooses how replicas interpolate between two server snapshots:

| `display` | Supported types | Replica interpolation |
|---|---|---|
| `HOLD` (default) | Any supported type | Latest value at or before display tick (for infrequent changes) |
| `SNAP` | Any supported type | Latest value at or before display tick (for frequent discrete changes) |
| `LINEAR` | `float`, vectors, `Color` | Linear interpolation; a `float` with `period` wraps along the shortest path (for cyclic progress) |
| `ANGLE` | `float` (radians) | Shortest-arc angular interpolation |
| `BASIS` | `Basis`, `Quaternion` | Spherical/arc rotation interpolation |
| `TRANSFORM` | `Transform3D` | Arc rotation with linear position and scale interpolation |

Supported Variant types: `bool`, `int`, `float`, `String`, `StringName`, `Vector2`, `Vector2i`, `Vector3`, `Vector3i`,
`Vector4`, `Color`, `Quaternion`, `Basis`, `Transform3D`, and `PackedByteArray` (inferred from the property's value on
the node).

- `audience` controls recipients: `ALL`, `OWNER`, `OTHERS` (everyone except the owner), or `SPAWN` (sent once on
  appearance for immutable visual properties). Changing owners resends every affected player's view.
- `precision` quantizes floats to fixed steps (for example, `0.001` for millimetres; `0` sends full 32-bit floats).
- `notify` invokes `NetSchema.changed_method` whenever the property changes at the display tick.
- Per-object, per-player encoded state cannot exceed 1000 bytes (including `params` at spawn or level registration);
  later growth past 1000 bytes logs once and skips that object without stalling other objects.

```gdscript
var schema := NetSchema.of([^":position", ^":quaternion", ^":health"])
schema.properties[0].display = NetProperty.Display.LINEAR
schema.properties[0].precision = 0.001
schema.properties[1].display = NetProperty.Display.BASIS
schema.properties[2].notify = true             # calls net_changed(^":health") on replicas
schema.changed_method = &"net_changed"
```

Root placement properties (`position`, `rotation`, `quaternion`, `basis`, `scale`, `transform`) replicate relative to
the space root (which sits at the origin on all peers), so reparenting inside the server's space keeps clients aligned.
`mark_teleported(node)` and `move_to_space()` snap replicas immediately instead of interpolating across the gap, and
pauses in updates never cause replicas to drift across the idle interval.

Replicas follow a single-writer rule: if client code overwrites a `HOLD` or `SNAP` property locally, the stream restores
the authoritative value within 15 ticks and logs a warning. Manually freeing a replica on a client logs a warning and
causes the server to recreate it while still in view.

### Codec-managed state

Complex objects whose state does not fit a list of flat properties (such as characters) assign a `NetStateCodec` to
`NetSchema.codec`. The codec reads object state, encodes owner and non-owner views, decodes snapshots, blends states,
applies them to replicas, places new replicas before tree entry, and controls how each peer simulates the object. Any
additional schema properties replicate alongside codec state under the same version, sharing `poll_ticks`,
`mark_dirty()`, carriers, budgets, and resends. A predicting codec lets the owning client step its object immediately
(see [Prediction](#prediction)). `addons/iso_orbit/adapter_ground_character_to_network/` supplies the codec for
`GroundCharacter`.

### Riding on another object

```gdscript
world.set_carrier(crate, cart)    # crate rides on cart
world.set_carrier(crate, null)    # crate dismounts
```

`set_carrier(node, carrier)` replicates `node`'s transform relative to `carrier` so passengers (lifts, moving carts)
stay locked to their carrier's replica every frame. Actual physical movement stays in your game code (reparenting,
physics, or scripts). Both nodes must be networked `Node3D` instances in the same level space, and carrier chains cannot
contain cycles or exceed `MAX_CARRIERS` (4 links); invalid calls are rejected immediately.

Mounting and dismounting blend in world space without snapping. Passengers automatically dismount if their carrier
despawns or leaves the tree, or if either of them changes space, remaining at their current world position. On clients,
a passenger enters play only after its carrier exists; `get_carrier()` returns the carrier active at the replica's
display tick. While riding a carrier, client-side prediction suspends (`CONTROLLED` role) while input continues
streaming, resuming from the server's state once dismounted.

### Budgets and prioritization

Each tick, the server sends each client at most one 1200-byte packet, constrained by `slot_budget` (64000 B/s per player
by default; `0` = unlimited) and optional `server_budget` (total upload across all players, served round-robin). Packet
headers, acknowledgements, and player-table updates always send first. Spawns, despawns, and events use at most half of
the remaining budget while state updates are queued; remaining room goes to states of objects controlled by the player,
followed by other visible objects ordered by accumulated wait time multiplied by `NetSchema.priority` (preventing
starvation).

By default, the server samples object properties every tick. Setting `poll_ticks = N` spreads reads across every `N`
ticks; setting `poll_ticks = 0` reads only when game code calls `world.mark_dirty(node)`. All properties are always
sampled on spawn, space move, owner change, or carrier change. Each changed state is encoded at most once per tick for
its owner and once for non-owners regardless of viewer count.

Any interpolated value (`LINEAR`, `ANGLE`, `BASIS`, `TRANSFORM`, or codec state) polled every `N` ticks requires an
`interpolation_delay` larger than `N` ticks plus network latency—otherwise replicas stutter waiting for the next sample.
Clients log a one-time warning per kind or level object whose poll period alone meets or exceeds `interpolation_delay`.

Unchanged objects re-broadcast opportunistically every 5–10 s when packet space is free. If a replica's comparable state
diverges from the server's (excluding `SPAWN`-only or audience-restricted properties), the client corrects it and logs a
drift warning (treated as a test failure).

### Replica roles and notifications

`get_role()` reports a replica's current role: `CONTROLLED` (owned and controlled by the local player, displaying server
state), `PREDICTED` (locally predicted—see [Prediction](#prediction)), or `OBSERVER` (all other replicas). Replicas
invoke the schema's lifecycle callbacks plus three client-specific hooks:

| Callback | Trigger |
|---|---|
| `spawned_method(role)` | Replica enters play |
| `changed_method(path)` | Property with `notify = true` changes at the display tick |
| `role_method(role)` | Local player gained/lost control, or prediction started/stopped |
| `event_method(name, args)` | Object event arrives at the display tick |
| `despawning_method(reason)` | Replica leaves: server reasons (`DESPAWNED`, `FREED`, `SPACE_REMOVED`), `OUT_OF_VIEW` (the player no longer sees the object), `DETACHED` (taken out of the tree on the server), `SPACE_LEFT` (the player moved to another level), `RELEASED` (the replica gave back an adopted node), or `SESSION_ENDED` |

`NetWorld` also emits its signals on clients, including `object_event`, `space_event`, `space_announced`, and
`space_synced`.

### Events

Events carry transient one-shot effects (sounds, flashes, voice lines). The server emits them, and viewing clients
receive them at the display tick before any same-tick despawn:

```gdscript
world.emit_event(lever, &"creak")                                         # all viewers of lever
world.emit_event(hero, &"hurt", [12], NetEvent.Audience.EXCEPT_OWNER)     # owner already played locally
world.emit_space_event(space, &"thunder", [], Vector3(10.0, 0.0, 4.0))    # everyone in space at position
```

Event names are capped at 32 bytes and arguments at 256 bytes (using supported Variant types). Each event delivers at
most once within its `lifetime` (1 s default). Events for objects that spawned and despawned between packets degrade to
space events at the object's position. Retransmitted events under packet loss may arrive out of emission order—any
persistent change belongs in replicated state rather than events.

## Player input and commands

### Input frames

Objects marked controlled (`set_controlled()`) with a `NetInputSource` in `NetSchema.input` step on the server from
per-tick client input frames. Clients sample input into one frame per tick during the input phase at physics priority
`0`—issue input from input callbacks or a `_physics_process()` with priority below `0` so it lands in the current tick.
Each packet resends all unacknowledged frames up to 600 bytes and 1 s of history (dropping oldest first; max 512 bytes
per frame), making isolated packet loss transparent.

The server applies one frame per tick in sequence while the codec keeps the object from stepping autonomously:

| Condition | Server behavior |
|---|---|
| No frame available this tick | Holds object in place keeping prior input state and banks the tick for catch-up, preserving 1:1 tick stepping |
| No frames for `input_idle_time` (0.5 s) | Calls `NetInputSource.neutral()` once and steps the object without input |
| Queue exceeds `input_queue_frames` (3) with banked ticks | Consumes two frames per tick until banked ticks spend, catching up after latency spikes without dropping frames |
| Queue exceeds `input_queue_frames` continuously for 1 s | Detects fast client clocks, sending ahead, or server stalls; drops one excess frame per tick (counted in `PlayerSlot.dropped_frames`) over ~2 s so no client outruns server time, triggering client reconciliation |
| Queue exceeds 1 s of frames | Drops oldest frames |
| Frame from an older epoch (owner or space changed) | Acknowledged and ignored |
| Frame for an uncontrolled object or malformed payload | Dropped and counted in `PlayerSlot.dropped_frames`; while only malformed frames arrive, the object waits as if no frame came |

### Prediction

When a controlled object's schema provides both a `NetInputSource` and a predicting `NetStateCodec` (`predicts()`
returns `true`, such as `GroundCharacterNetCodec` with `predict = true`), the owning client steps its object locally on
input—yielding zero-latency jumps and turns while keeping the server authoritative (`PREDICTED` role):

1. Before the server's first state acknowledging a player frame arrives, the object renders as a server replica
   (`CONTROLLED`). Upon receiving that state, the client restores it, replays subsequent local frames, and steps each
   new frame locally during the input phase.
2. The client retains up to 2 s of (frame, post-tick state) history. Each server packet tags the last frame applied
   and the resulting state version; once that state arrives, the codec compares it with the stored snapshot via
   `mismatch()`.
3. On mismatch, the client calls `restore()` with the server's state and immediately replays every subsequent frame with
   its recorded choices (`begin_replay()`, `end_replay()`), then reapplies live inputs issued since the last frame via
   `NetInputSource.give_again()`. Visual output glides 95 % of the visual offset in `correction_time` (0.15 s) via
   `shift_shown()`. Corrections exceeding `snap_distance` (3 m) or flagged `PLACED` by the codec snap immediately.
4. States from a new epoch restart prediction from that state. Confirming a frame older than the 2 s history buffer
   triggers a full reconciliation.

Because the server executes frames 1:1 with the client and applies commands and choices between the same frame
boundaries, normal latency, jitter, and transient packet loss cause zero corrections. Corrections occur only when server
state diverges (server-only obstacles or impulses, teleports, permanently lost frames, or dropped fast-clock
frames). Riding a carrier suspends prediction (see [Riding on another object](#riding-on-another-object)).

Custom predicting codecs implement `predicts()`, `mismatch()`, `restore()`, `begin_replay()`, `end_replay()`,
`place_of()`, and `shift_shown()`; custom input sources implement `hold_live()` and `give_again()`. Simulated objects
must replay deterministically from any restored snapshot, and repeating a command within the same tick must be
idempotent because live inputs re-apply after replay.

### Adopting the player's hero

Client scenes often pre-build the local hero with camera, input, and HUD already wired. Calling `adopt(kind, node)`
binds that existing node to the local player's owned replica of `kind` instead of spawning a duplicate:

```gdscript
session.world.adopt(&"hero", $Hero)    # client-only; node must be in the scene tree
```

When the first owned replica of `kind` arrives, it takes over the adopted node in place and teleports it to the server's
transform. The node must not contain `server_only` paths (the world refuses to strip nodes from a game-owned scene) and
`kind` must exist in `session.kinds`. Whenever no matching replica is active (before spawn, after despawn, or during a
level load), `NetWorld` parks the node—hiding it, pausing processing, and disabling collisions—and automatically
reattaches it when the next replica arrives. Modifying a parked node triggers a warning and reverts the change. Call
`release(kind)` to detach the node (the active replica leaves with `RELEASED`, a standard replica replaces it, and the
node's pre-park state is restored). Calling `adopt()` on a server, on an already networked node, or twice for the same
kind returns an error.

### Commands

Commands are reliable one-shot actions requested by clients (pulling a lever, confirming a portal, sending chat). Both
server and clients register identical command tables before starting; handlers execute only on the server:

```gdscript
# Register on both server and clients; client handlers are never invoked.
session.register_command(&"use", [TYPE_INT], _on_use, true)    # bound to object's epoch
session.register_command(&"say", [TYPE_STRING], _on_say)

func _on_use(slot: PlayerSlot, object: Node, lever_id: int) -> void:
	...

# Send from a client:
session.send_command(&"use", [lever_id], hero)    # targeting player's controlled hero
session.send_command(&"say", ["Hello"])           # targeting player's slot
```

`send_command()` returns a command ID and retransmits reliably (even across temporary outages) until the server executes
it exactly once or emits `command_refused`. Slot commands and commands for objects without input execute in order during
the first apply phase; commands for input-driven objects execute between the input frame recorded right before
`send_command()` and the next frame so they act on the exact state the player saw (waiting while input frames wait, or
running immediately if the object is idle). Epoch-bound commands are refused if the target object changed space or owner
in the meantime; commands not bound to the epoch still run.

| Refusal code | Cause |
|---|---|
| `OTHER_EPOCH` | Epoch-bound command arrived after the object changed space or owner |
| `OBJECT_GONE` | Target object despawned or is leaving |
| `NOT_IN_PLAY` | Server removed the object from the tree (also rejects commands waiting on frames) |
| `NOT_CONTROLLED` | Sending player does not control the target object |
| `TOO_MANY` | Exceeded `commands_per_second` (30) plus matching burst allowance |
| `INVALID` | Unknown command code or argument type mismatch |
| `RESTARTED` | Client reconnected after a crash without its prior world state (queued pre-crash frame commands) |
| `SLOT_LEFT` | Player left the session |

Arguments are limited to 255 bytes. Each packet carries up to 16 commands (400 bytes total), and a client queues up to
256 unacknowledged commands. `send_command()` returns `0` without sending if the object is not controlled or the queue
is full, and logs an error on invalid calls (server invocation, unknown name, wrong argument types, or epoch-bound
command without a target object).

### Choices

Player-configurable properties on a controlled object (such as jump height) are marked with `choice = true` on their
`NetProperty`:

```gdscript
var jump := NetProperty.of(^":jump_height")
jump.choice = true
schema.properties.append(jump)

# Server validation hook (runs after range and finiteness checks):
session.choice_rule = func(slot: PlayerSlot, node: Node, path: NodePath, value: Variant) -> bool:
	return path != ^":jump_height" or value <= 1.2
```

Clients mutate choice properties directly as in single-player. Each change transmits via `NetSession.CHOICE_COMMAND`
(subject to `commands_per_second`) and executes between the same input frames on both peers, keeping prediction and
replay aligned. The server accepts finite values within the property's `@export_range` that pass `choice_rule`. Rejected
values, out-of-range values, or values exceeding 255 bytes revert on the client and emit
`world.choice_refused(node, path, value)`. While controlling the object, the owning client displays its own choice
values (and an adopted hero sends its initial local values automatically); other clients—and the owner after losing
control—display the server's values. Choice properties require an input-driven schema, cannot target root placement, and
must have `ALL` or `OWNER` audience.

Any `Resource` along a choice path (for example, `^"NavigationMover:settings:sprint_speed_multiplier"`) is automatically
duplicated on the server object—and resources along every schema property path are duplicated on client replicas before
tree entry (or at `adopt()`)—so editing one instance never mutates a shared scene resource.

## Settings

Defaults in `NetSessionSettings` match both the addon and the demo:

| Setting | Default | Description |
|---|---|---|
| `max_players` | `8` | Maximum simultaneous players, including a local host client |
| `lost_after` | `3.0` s | Server: silence duration before marking a slot `LOST` (keep longer than worst-case client stalls such as level loads) |
| `client_lost_after` | `2.0` s | Client: silence or missing acknowledgements before entering `LOST` |
| `reconnect_after` | `3.0` s | Client: wait time on the original connection after `LOST` before starting new connection attempts |
| `return_window` | `60.0` s | Grace period to reclaim a lost slot (both sides count local ticks so a paused server debugger keeps the slot longer than the client waits) |
| `attempt_timeout` | `4.0` s | Client: lifetime of one join/reconnect attempt (and post-welcome wait); server: timeout for silent connections and unconfirmed slots |
| `connect_timeout` | `10.0` s | Client: total time budget across attempts for an initial connection |
| `hello_interval` | `0.25` s | Client: retry interval for hello packets until answered |
| `busy_slot_window` | `1.0` s | Server: recent activity window used to reject duplicate launches with `SLOT_BUSY` |
| `slot_budget` | `64000` B/s | Server: per-player outgoing bandwidth cap including headers (`0` = unlimited; ignored for local host client) |
| `server_budget` | `0` B/s | Server: aggregate upload cap across all players (`0` = unlimited) |
| `return_file` | `user://net_return.cfg` | Client: path to the crash-recovery token file (empty disables crash return) |
| `peers_per_player` | `3` | ENet peer pool multiplier per `max_players` slot on listening hosts |
| `interpolation_delay` | `0.1` s | Client: replica render delay behind server time (longer absorbs more jitter/loss; shorter reduces latency; must exceed `poll_ticks` + latency for blended properties; forced to 1 tick over in-memory loopback) |
| `input_queue_frames` | `3` | Server: target jitter buffer depth per controlled object before catching up (larger = smoother under jitter; smaller = lower latency) |
| `input_idle_time` | `0.5` s | Server: wait before applying neutral input when frames stop arriving (`0` = immediate) |
| `commands_per_second` | `30` | Server: per-player command rate limit with an equal burst allowance (excess refused with `TOO_MANY`) |

`NetSession` logs warnings at startup for contradictory settings—such as `return_window` shorter than
`client_lost_after + reconnect_after`, or a budget below `8000` B/s (barely larger than packet headers)—and clients warn
once per kind or level object whose blended poll period exceeds `interpolation_delay`.

## Encryption (DTLS)

By default, ENet sends UDP packets in plaintext. On a shared network (public Wi-Fi, LAN, or an untrusted router), anyone
listening to traffic could read packets or capture a player's crash-recovery slot token (`NetReturnFile`) and take over
their slot.

`ENetTransport` supports Godot's built-in **DTLS** (Datagram Transport Layer Security—the UDP equivalent of HTTPS)
through two optional properties:

- `tls_options: TLSOptions` — `null` by default (unencrypted). Pass `TLSOptions.server(key, certificate)` on a listening
  server transport and `TLSOptions.client(trusted_chain)` (or `TLSOptions.client_unsafe()` during local testing) on a
  client transport.
- `tls_hostname: String` — optional certificate host name checked by a verified client. When empty, the transport uses
  the server address passed to `start_client()` (or saved in `NetReturnFile`).

`ENetTransport.create_host()` validates the `TLSOptions` role (server vs. client) and checks that a server has both a
private key and a certificate before enabling DTLS, returning `null` with a clear `get_error()` message on
misconfiguration. Encrypted transports append `(DTLS)` in `describe()`. Both sides must match: a plaintext client cannot
join a DTLS server (the handshake times out with `CONNECT_FAILED`), and `LoopbackNetwork` stays unencrypted in memory.

### What DTLS protects against

Two different certificate setups provide two levels of protection:

| Setup | Protects against eavesdropping and token theft | Protects against active server spoofing (MITM) | Typical use |
|---|---|---|---|
| **Self-signed certificate** (`TLSOptions.client_unsafe()`) | Yes—all UDP packets and slot tokens are encrypted on the wire | No—the client does not verify the server's identity against a trusted authority | Local play, LAN games, and the demo without a domain name |
| **CA-verified certificate** (`TLSOptions.client(ca_chain)`) | Yes—all UDP packets and slot tokens are encrypted on the wire | Yes—the client verifies the server's certificate chain and host name | Production servers with a domain and a trusted certificate |

### Wiring DTLS in your game

```gdscript
# Server: load your private key and X.509 certificate chain.
var key := CryptoKey.new()
key.load("res://certs/server.key")
var cert := X509Certificate.new()
cert.load("res://certs/server.crt")

var server_transport := ENetTransport.new(7777)
server_transport.tls_options = TLSOptions.server(key, cert)
session.start_server([server_transport])

# Client: verify the server certificate against your trusted CA chain (or system CAs if null).
var ca := X509Certificate.new()
ca.load("res://certs/ca.crt")

var client_transport := ENetTransport.new()
client_transport.tls_options = TLSOptions.client(ca)
client_transport.tls_hostname = "game.example.com"
session.start_client(client_transport, "game.example.com", 7777, "Wanderer")
```

### How the demo configures encryption

In the demo repository (`gdscript/network/demo_net_tls.gd`), encryption is optional so players are never forced through
manual certificate setup:

- On the first open of `gdscript/network/net_launcher.tscn`, a one-time dialog asks whether to set up DTLS now. Choosing
  **No** records `network/dtls_prompted` in `user://settings.cfg` (preserved even across **Reset all**) and never asks
  again. Single-player (`gdscript/boot.tscn`) runs in memory and never shows the prompt.
- Choosing **Yes, set up** generates a local 2048-bit RSA key and self-signed certificate using Godot's built-in
  `Crypto` class, saves them to `user://net_dtls.key` and `user://net_dtls.crt`, and enables `network/dtls_enabled`.
- If certificate creation or saving fails (for example, blocked by antivirus software or folder permissions), the demo
  never crashes or blocks play: encryption stays off, an error message directs the player to **Settings (F10) →
  Network** to try again later, and the launcher continues normally.
- When `network/dtls_enabled` is on, servers never silently fall back to plaintext if the certificate file is missing or
  unreadable; the launcher warns the player and offers **Open Network settings** to recreate the certificate or turn
  encryption off.
- Command-line overrides for dedicated servers and testing: `--dtls` / `--no-dtls`, `--cert <path>`, `--key <path>`,
  `--ca <path>` (switches the demo client to verified `TLSOptions.client()`), and `--tls-hostname <name>`.

## Debugging

`NetSession.get_debug_facts()` returns what the session's network is doing right now as plain values (numbers,
strings, and arrays and dictionaries of them, with string keys), ready for `JSON.stringify()`. Losses are counted from
the stream's own packet numbers, and bytes are those of the stream packets without the transport's headers, so the
facts read the same over ENet and the loopback. While the session is not running, only `state` and `close_reason` are
present.

| Key | Side | Meaning |
|---|---|---|
| `role`, `state`, `tick`, `tick_rate`, `paused` | both | `"server"` or `"client"`, the session state, its tick, physics ticks per second, and whether the tree is paused |
| `net_time_usec` | both | `mean`, `p99`, and `max` microseconds of the session's own work per physics frame over the last 5 s |
| `round_trip_ms` | both, per player on the server | Round trip in milliseconds; −1 before the first sample |
| `loss_in_pct`, `loss_out_pct`, `late_in_pct` | both, per player on the server | Share of lost packets among the last 32: of those the other side sent, and of those this side sent (from the acknowledgements); −1 before the first packet. A client uses only the newest packets of the server: one that comes after a newer one is not lost but late (`late_in_pct`, 0 on the server). The client does not acknowledge it, so on the server it counts in `loss_out_pct` |
| `packets_out_s`, `bytes_out_s`, `packets_in_s`, `bytes_in_s` | both, per player on the server | Stream packets and bytes in the last whole second |
| `packets_out`, `bytes_out`, `packets_in`, `bytes_in` | both, per player on the server | Totals since the connection began |
| `spaces` | both | Each space's `id`, `key`, `state`, and number of active `objects` |
| `slots` | server | One entry per player: `id`, `name`, `state`, `epoch`, `local`, `connected`, `dropped_frames`, `commands_run`, `commands_refused`, the stream keys above, and the keys below |
| `budget_use_pct` | server, per player | Share of `slot_budget` the player's packets took in the last second; −1 without a budget or for a local player |
| `seen`, `waiting`, `followed`, `frames_queued` | server, per player | Objects in the player's view, those with something still to send, the level the player follows, and the input frames waiting by object number |
| `objects`, `digest` | server, per player | What the player's game should hold: the number of objects and a digest of their identities |
| `joining`, `unknown_connections`, `objects` | server | Players being welcomed, connections that have not said who they are yet, and all networked objects |
| `slot`, `name`, `attempt` | client | The player's slot, name, and connection attempt |
| `buffer_ticks`, `display_delay_ticks` | client | How far the newest server state is ahead of the display tick (below zero, replicas wait for it), and the delay the display aims at |
| `copies` | client | Replicas by role: `controlled`, `predicted`, and `observer` |
| `objects`, `digest`, `followed` | client | Replicas held, the digest of their identities, and the newest level announced |
| `corrections`, `last_correction_m`, `last_correction_reason` | client | Prediction corrections, the size of the last one in meters, and what differed |
| `set_back`, `resent_differ` | client | Replicas changed outside the network and set back, and states sent again that differed from the replica |
| `commands_sent`, `commands_waiting`, `frames_waiting` | client | Commands given, those not acknowledged yet, and input frames not acknowledged yet |

A digest is the first 12 hexadecimal digits of an MD5 hash over the number, owner, space, and epoch of each object, in
order of number: when a player's `digest` on the server equals the client's, both agree on which objects the player
has and whose they are. A level object that is out of play on the server keeps its last identity in the client's
level, so if its owner or epoch changes while it is out of play, the two digests differ until it is back.

`NetSession.get_debug_log()` returns the last 128 happenings of the session's protocol, oldest first, each after the
session tick it happened at: session states and attempts, refusals and disconnects, players joining, lost, returning
and leaving, refused commands, levels announced, complete and removed, prediction corrections, and replicas set back.
The log is kept across the session's starts.

In the demo repository, a failed check prints the facts and the log of every session in the tree (see
[Testing](../../../docs/en/testing.md)), and the demo shows the facts in a debug panel: **F3** (`toggle_net_debug`) or
`--net-debug` on the command line. A player's game shows its connection, replicas, predictions, and commands; a server,
and a host's game, also lists the players.

## Checks

In the demo repository, all network suites are optional and run automatically via `tests/run_checks.gd` when this addon
is present:

- `tests/net_transport_checks.gd`: seeded loopback faults, handshake packet loss and unconfirmed connections, full peer
  pools, disconnect codes, and silent resets.
- `tests/net_session_checks.gd`: joining, name deduplication, refusals, leaving, stopping, one-way/two-way outages,
  multi-transport servers, reconnect attempt races (20 seeds), timeout expiry, `SLOT_BUSY` (also for an earlier launch
  that wakes after a newer one took its slot), crash recovery via `NetReturnFile` (a failed return keeps the file),
  packet loss during initial join, full-server recovery with half-open peers, the countdown over a one-way link, a
  client's protocol error, a leave in the very tick a reconnection says hello, a session removed from the tree by its
  own signal, player table sync, and pause ownership with and without remote players.
- `tests/net_overlay_checks.gd`: overlay states, RTT-reserved countdown, **Leave** clicks in every state (including
  paused) without accidental Space/Enter activation, close reasons, custom close messages, and restarting from
  `finished`.
- `tests/net_enet_checks.gd`: real ENet transport in-process covering replica lifecycle, two players in one level,
  moving objects, carrier passengers, audience filtering, input frames, commands, and DTLS encryption (role validation,
  verified and self-signed clients, full 1200-byte `NetHost.MAX_PAYLOAD` packets, plaintext/DTLS mismatch rejection, and
  crash-return over DTLS).
- `tests/net_world_checks.gd` and `tests/net_world_random_checks.gd`: catalog validation, hashing, spawning/despawning
  hierarchies, ownership/control, apply rounds, `free()`/`queue_free()`, mid-callback shutdown, spaces, moves,
  visibility, operations, plus 50 seeded 240-tick fuzz scenarios verifying tree/registry consistency every tick, that
  each object hears its spawned and despawning callbacks at most once and in that order, and zero orphan nodes.
- `tests/net_stream_checks.gd`, `tests/net_command_checks.gd`, and `tests/net_stream_random_checks.gd`: quantization,
  clock and 1-tick loopback delay, short-lived objects, tombstones, views that forget objects that are gone, level
  following and hash mismatches, space-relative transforms, crash return without world state, events,
  budgets/priorities, idle resyncs, carriers, `poll_ticks` and `mark_dirty()`, codec state, command ordering/refusals,
  fast-clock frame dropping, plus 50 seeded 600-tick four-client fuzz scenarios under packet loss, reordering,
  duplication, outages, crashes, fast clocks, and tight budgets. After each quiet period every client's replicas are
  exactly the objects its player sees, with the server's owner, space, epoch, role, carrier, and values; no event shows
  twice; and every command ran or was refused exactly once.

## Limits

- ENet compresses packets with its range coder by default (`ENetTransport.compression`), which takes about a third
  off the bytes on the wire. A server and its players must use the same mode: ENet sends a packet compressed only
  when that makes it smaller, so with different modes a player may join and then lose the connection.
- Encryption is opt-in: when `ENetTransport.tls_options` is `null`, ENet sends packets and slot tokens in plaintext.
  With DTLS enabled using a self-signed certificate (`TLSOptions.client_unsafe()`), traffic is protected against
  eavesdropping on shared networks, while preventing active server impersonation (MITM) requires a trusted certificate
  and `TLSOptions.client()`.
- Server and clients must run the same physics tick rate because deadlines and sequences count in ticks.
- Packets arriving alongside a peer disconnect are discarded (matching ENet); convey disconnect reasons through
  `NetPackets.Code`.
- Prediction applies only when a controlled object's codec predicts (`NetStateCodec.predicts()`) and it is not riding a
  carrier; otherwise it displays server state (`CONTROLLED`), delayed by round-trip time plus `interpolation_delay`.
- Stream CPU cost scales with GDScript calls per changed server object and per moving client replica. In a 60 Hz
  release build on a laptop, 4 players with 1000 networked objects (100 moving, polled every 2nd tick) took ~4 ms/tick
  on the server and ~3.3 ms/tick per client. Larger counts benefit from higher `poll_ticks` or lower `priority`.
- At the default 64000 B/s `slot_budget` and 60 ticks/s, a client stream carries roughly 45 moving object states per
  tick (~22 bytes each); higher counts share bandwidth via priority rotation.
- Each client follows one level space at a time.
- `add_space()` instantiates one temporary out-of-tree copy of the level scene on the server to capture baseline values
  (without invoking `_ready()`).
- Nested networked nodes inside runtime-spawned kinds are not tracked as separate networked objects; nested networked
  nodes inside pre-placed level objects are tracked and move/despawn with their parent.
- While the tree is paused, apply phases do not run: requests wait until the first unpaused tick, and operation
  deadlines (counted in session ticks) pause accordingly.

---

*This page matches Iso & Orbit 2.0.0.*
