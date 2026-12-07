class_name GroundCharacterNetCodec
extends NetStateCodec
## The network state of a [GroundCharacter] ([member NetSchema.codec]): what every game shows of it
## ([constant CharacterState.Part.VISIBLE]), and for the player who owns the character the owner's part
## ([constant CharacterState.Part.OWNER]) while its game predicts it ([member predict]), or its stamina if not. The
## server reads the character's state; a copy in a player's game shows it with the character's own signals and queries
## ([method GroundCharacter.show_state]), so its animations, sounds and effects work as for a simulated character.
##
## The network runs the character by where it is ([method run_as]): the server's character runs by itself
## ([constant GroundCharacter.SimulationMode.AUTOMATIC]), an NPC by its own controller, which the schema keeps on the
## server ([member NetSchema.server_only]); a character a player controls runs on the server by the player's input
## ([constant GroundCharacter.SimulationMode.MANUAL], [GroundCharacterNetInput]); a copy is a
## [constant GroundCharacter.SimulationMode.REPLICA] from before it enters the tree. A new copy is put in place before
## it enters the tree, so its body never stands at the origin, where it would set off areas.
##
## In its player's game the character runs at once by the player's input ([member predict],
## [constant GroundCharacter.SimulationMode.MANUAL]), and the server's states correct it: a state that differs from the
## one kept after the same frame by more than [member correction_threshold] puts the character into the server's state
## ([method GroundCharacter.restore_state]), and the ticks since then run again with its signals held back
## ([method GroundCharacter.set_replaying], [method GroundCharacter.notify_replayed]). The model
## ([member GroundCharacter.visual]) glides from where it was shown.
##
## The networked object is the character or a node above it ([member character]). Places in a state are relative to
## the frame the network names; the character's velocity and facing turn with it.

const _SAVED_MODE := &"_iso_orbit_net_saved_simulation_mode"

## The character, by its path from the networked object; empty: the object itself.
@export var character := NodePath("")

@export_group("Prediction")
## Whether the player's own game runs the character at once by the player's input, and the server's states correct it
## ([constant NetWorld.Role.PREDICTED]). Off, the player's game shows the server's character as a copy, a round trip
## behind the input ([constant NetWorld.Role.CONTROLLED]), and gets its stamina. The server and its players need the
## same value.
@export var predict := true
## How far the character predicted in its player's game may be from the server's state after the same frame before it
## is corrected, m. Other differences correct it at once: the velocity, the facing, the floor contact, the state, what
## the drive was told ([method CharacterState.differs_from]).
@export_range(0.0, 1.0, 0.001, "suffix:m") var correction_threshold := 0.01

# The owner's part being written.
var _part := StreamPeerBuffer.new()
# The owner's part being read.
var _reading := StreamPeerBuffer.new()


## The server's state for the player who owns the character, as its predicting game gets it ([member predict]): what
## a copy shows, read from the body at once, and the bytes of the whole owner's part, which only the character itself
## can read ([method GroundCharacter.create_state]).
class OwnerState:
	extends CharacterState
	## The owner's part ([constant CharacterState.Part.OWNER]) as it came.
	var part := PackedByteArray()


func capture(node: Node, frame: Transform3D) -> Variant:
	var body := _character_of(node)
	if body == null:
		return null
	var place := frame * _place_in_parent(node, body)
	var state := CharacterState.new()
	if body.is_inside_tree():
		if predict:
			# The whole state: the owner's player gets its owner's part.
			state = body.create_state()
		elif body.stamina != null:
			# Of the states of its parts only the stamina goes, to the owner's player.
			state.stamina = StaminaState.new()
		body.capture_state(state)
		# The character gives its state in the world's axes.
		_move(state, place * body.global_transform.affine_inverse())
	else:
		# Outside the tree (a level's scene file, a copy not inserted yet) the character stands as it was made.
		state.position = place.origin
		state.model_yaw = _yaw(place.basis * _chain(body, body.visual).basis if body.visual != null else place.basis)
	return state


## The visible part; the owner's player gets the owner's part as a block of bytes while its game predicts, and the
## stamina, if the character has one, if not.
func write(buffer: StreamPeerBuffer, state: Variant, owner_view: bool) -> void:
	var character_state := state as CharacterState
	if owner_view and predict:
		var bytes: PackedByteArray
		if state is OwnerState:
			bytes = (state as OwnerState).part
		else:
			_part.clear()
			character_state.write(_part, CharacterState.Part.OWNER)
			bytes = _part.data_array
		NetCodec.put_varuint(buffer, bytes.size())
		buffer.put_data(bytes)
		return
	character_state.write(buffer, CharacterState.Part.VISIBLE)
	if owner_view:
		buffer.put_u8(1 if character_state.stamina != null else 0)
		if character_state.stamina != null:
			character_state.stamina.write(buffer)


func read(reader: NetReader, owner_view: bool) -> Variant:
	if owner_view and predict:
		var owner_state := OwnerState.new()
		owner_state.part = reader.bytes(reader.varuint(NetLayout.MAX_STATE_BYTES))
		_reading.data_array = owner_state.part
		if reader.failed or not owner_state.read_body(_reading):
			reader.fail()
			return null
		return owner_state
	var state := CharacterState.new()
	var whole := state.read(reader.buffer, CharacterState.Part.VISIBLE)
	if whole and owner_view and reader.u8() == 1:
		state.stamina = StaminaState.new()
		whole = state.stamina.read(reader.buffer)
	if not whole or reader.failed:
		reader.fail()
		return null
	return state


## The visible part between the two, with the stamina of [param from], if it has one.
func interpolate(from: Variant, to: Variant, weight: float) -> Variant:
	var state := CharacterState.new()
	state.interpolate(from, to, weight)
	state.stamina = (from as CharacterState).stamina
	return state


func transformed(state: Variant, by: Transform3D) -> Variant:
	var moved := CharacterState.new()
	moved.copy_from(state)
	# A state is never changed once made: the states of the drive and the stamina, which do not move, are shared.
	moved.drive = (state as CharacterState).drive
	moved.stamina = (state as CharacterState).stamina
	_move(moved, by)
	return moved


## Puts the character where [param state] says, relative to its parent, and turns its model there.
func place_copy(node: Node, state: Variant, frame: Transform3D) -> void:
	var body := _character_of(node)
	if body == null:
		return
	var shown := state as CharacterState
	# Where the character's parent is in the state's frame.
	var parent := frame if body == node else frame * _place_in_parent(node, body.get_parent())
	body.position = parent.affine_inverse() * shown.position
	if body.visual != null:
		var turned := parent.basis * body.basis * _chain(body, body.visual.get_parent()).basis
		body.visual.rotation.y = shown.model_yaw - _yaw(turned)


func show_copy(node: Node, state: Variant, frame: Transform3D, snap: bool) -> void:
	var body := _character_of(node)
	if body == null or body.simulation_mode != GroundCharacter.SimulationMode.REPLICA \
			or not node.is_ancestor_of(body) and body != node:
		return
	if not body.is_inside_tree():
		# The object has just entered the tree and the character below it not yet: it is shown as it enters, before any
		# _ready() of the object.
		body.tree_entered.connect(show_copy.bind(node, state, frame, snap), CONNECT_ONE_SHOT)
		return
	var shown := state as CharacterState
	var to_world := _to_world(node, frame)
	if not to_world.is_equal_approx(Transform3D.IDENTITY):
		shown = transformed(shown, to_world)
	body.show_state(shown, body.get_physics_process_delta_time(), snap)


## The server's character runs by itself ([constant GroundCharacter.SimulationMode.AUTOMATIC]) or by its player's input
## ([constant GroundCharacter.SimulationMode.MANUAL]), on the server and in the player's game that predicts it; a copy
## shows the server's ([constant GroundCharacter.SimulationMode.REPLICA]).
func run_as(node: Node, run: Run) -> void:
	var body := _character_of(node)
	if body == null:
		return
	match run:
		Run.COPY:
			# Only a node already owned by the game needs its original mode back.
			if node.is_inside_tree() and not body.has_meta(_SAVED_MODE):
				body.set_meta(_SAVED_MODE, body.simulation_mode)
			body.simulation_mode = GroundCharacter.SimulationMode.REPLICA
		Run.INPUT:
			body.simulation_mode = GroundCharacter.SimulationMode.MANUAL
		Run.ITSELF:
			if body.has_meta(_SAVED_MODE):
				body.simulation_mode = body.get_meta(_SAVED_MODE)
				body.remove_meta(_SAVED_MODE)
			else:
				body.simulation_mode = GroundCharacter.SimulationMode.AUTOMATIC


## The networked object stays upright, turned as it is now: a character turns its model, not its body.
func placement_basis(node: Node, _at: Basis) -> Basis:
	var node_3d := node as Node3D
	if node_3d == null:
		return Basis.IDENTITY
	return node_3d.global_basis if node_3d.is_inside_tree() else node_3d.basis


## The character arrives by its teleport ([method GroundCharacter.teleport]) where the placement has put it, facing
## along −Z of [param at]: its motion and what its drive was told end there.
func place(node: Node, at: Transform3D) -> void:
	var body := _character_of(node)
	if body != null and body.is_inside_tree():
		body.teleport(body.global_position, -at.basis.z)


## A copy is shown in every tick: the character works out its acceleration, turn and steps from tick to tick.
func shows_every_tick() -> bool:
	return true


func describe() -> String:
	return "%s/%s" % [super(), character]


func predicts() -> bool:
	return predict


## [constant NetStateCodec.PLACED] if the server has teleported the character since; otherwise
## [method CharacterState.differs_from] by [member correction_threshold].
func mismatch(node: Node, kept: Variant, server: Variant) -> StringName:
	var body := _character_of(node)
	var taken := _owner_state(body, kept, server)
	if taken == null:
		return &""
	if taken.teleports != (kept as CharacterState).teleports:
		return PLACED
	return (kept as CharacterState).differs_from(taken, correction_threshold)


## The character is put into the server's state ([method GroundCharacter.restore_state]) over [param kept], or over
## its own state now: the path stays the kept one while it leads to the same destination, and so does the local order
## of fall sources.
func restore(node: Node, server: Variant, kept: Variant, frame: Transform3D) -> bool:
	var body := _character_of(node)
	if kept == null and body != null:
		# What the server's state does not hold is the character's own; the rest the server's state overwrites.
		kept = body.create_state()
		body.capture_state(kept)
	var taken := _owner_state(body, kept, server)
	if taken == null:
		return false
	var to_world := _to_world(node, frame)
	if not to_world.is_equal_approx(Transform3D.IDENTITY):
		_move(taken, to_world)
	body.restore_state(taken)
	return true


## The character holds its signals back ([method GroundCharacter.set_replaying]); its state before goes to
## [method end_replay].
func begin_replay(node: Node) -> Variant:
	var body := _character_of(node)
	if body == null:
		return null
	var before := body.create_state()
	body.capture_state(before)
	body.set_replaying(true)
	return before


## The character reports what the replay changed ([method GroundCharacter.notify_replayed]).
func end_replay(node: Node, replay: Variant) -> void:
	var body := _character_of(node)
	if body == null or replay == null:
		return
	body.set_replaying(false)
	body.notify_replayed(replay)


func place_of(state: Variant) -> Vector3:
	return (state as CharacterState).position


## Moves the character's model ([member GroundCharacter.visual]).
func shift_shown(node: Node, by: Vector3) -> void:
	var body := _character_of(node)
	if body == null or body.visual == null:
		return
	var parent := body.visual.get_parent() as Node3D
	body.visual.position += parent.global_basis.inverse() * by if parent != null else by


## The character of the networked object [param node] at [param path] from it (empty: the object itself); null if
## there is none there, or it is below an object that is not 3D.
static func find_character(node: Node, path: NodePath) -> GroundCharacter:
	var body := (node if path.is_empty() else node.get_node_or_null(path)) as GroundCharacter
	if body == null or body != node and not node is Node3D:
		return null
	return body


func _character_of(node: Node) -> GroundCharacter:
	return find_character(node, character)


# The server's state [param server] for [param body]'s player, read whole over a copy of [param kept], a state of the
# character's own kind; null if it cannot be read.
func _owner_state(body: GroundCharacter, kept: Variant, server: Variant) -> CharacterState:
	if body == null or not server is OwnerState or not kept is CharacterState:
		return null
	var taken := body.create_state()
	taken.copy_from(kept)
	_reading.data_array = (server as OwnerState).part
	if not taken.read(_reading, CharacterState.Part.OWNER) or _reading.get_available_bytes() > 0:
		return null
	return taken


# From the state's frame [param frame] to the world, through the parent of the networked object [param node].
static func _to_world(node: Node, frame: Transform3D) -> Transform3D:
	var spatial := node as Node3D
	return spatial.global_transform * spatial.transform.affine_inverse() * frame.affine_inverse()


# Where [param inner], [param node] or a node below it, is relative to the parent of [param node].
static func _place_in_parent(node: Node, inner: Node) -> Transform3D:
	return (node as Node3D).transform * _chain(node, inner)


# Where [param to] is relative to [param from], an ancestor of it or itself: the transforms of the 3D nodes between.
static func _chain(from: Node, to: Node) -> Transform3D:
	var chain := Transform3D.IDENTITY
	var walk := to
	while walk != null and walk != from:
		if walk is Node3D:
			chain = (walk as Node3D).transform * chain
		walk = walk.get_parent()
	return chain


# Turns and moves [param state] by [param by]: its place, its velocities and where the model faces.
static func _move(state: CharacterState, by: Transform3D) -> void:
	if by.is_equal_approx(Transform3D.IDENTITY):
		return
	state.position = by * state.position
	state.velocity = by.basis * state.velocity
	state.move_velocity = by.basis * state.move_velocity
	state.driven_velocity = by.basis * state.driven_velocity
	state.acceleration = by.basis * state.acceleration
	state.model_yaw = wrapf(state.model_yaw + _yaw(by.basis), -PI, PI)


# Where [param basis] faces, as a turn around the vertical from −Z, as the character counts it.
static func _yaw(basis: Basis) -> float:
	return atan2(basis.z.x, basis.z.z)
