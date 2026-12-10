@tool
class_name GroundCharacter
extends CharacterBody3D
## A character that runs on the ground: this is where gravity, jumping, sprinting, stairs, [method move_and_slide] and
## turning the model toward the running direction live. How it runs on the ground (the horizontal velocity and where it
## faces) comes from its drive ([member drive], a [CharacterDrive]).
##
## It does not matter who gives the commands: the player's input, an AI or a script gives them to the drive,
## calls [method jump] and sets [member sprint_requested] (as [CharacterActionInput] does). So the same scene works for
## both the player and NPCs. [method teleport] puts the character elsewhere at once: at a spawn point, on another level.
##
## The character tells what it is doing, so that animations, sounds, effects and the interface do not compute it
## themselves (the character itself knows nothing about them):
## - signals for moments: [signal state_changed], [signal stepped], [signal jumped], [signal left_floor],
##   [signal touched_floor], [signal landed], [signal sprint_changed], [signal stair_taken], [signal teleported];
## - queries for what changes every tick (read them in [code]_process[/code] or [code]_physics_process[/code]):
##   [method get_state], [method get_move_velocity], [method get_move_speed], [method get_locomotion_blend],
##   [method get_local_movement], [method get_local_acceleration], [method get_turn_rate], [method get_air_time],
##   [method get_step_phase], [method get_gait_cycle], [method get_step_foot], [method get_ground_normal],
##   [method get_ground_angle];
## - the ground around the character: [method get_ground_height], [method get_ground_surface].
## [CharacterMonitor] shows all of this as text; [method get_debug_facts] gives it as data, and [method get_debug_log]
## the latest events, for a debug panel.
##
## Ground: the body walks up slopes up to [member CharacterBody3D.floor_max_angle] (the body's Floor → Max Angle) and
## steps up and down stairs up to [member max_step_height]. Up is +Y: [member CharacterBody3D.up_direction] must stay
## [code]Vector3.UP[/code].
##
## Fall: the rise of a jump slows down with [member gravity_scale], and the way down follows the fall settings
## ([member fall]): how fast the fall gains speed and the fastest fall. A component can put its own fall in their place
## for a while ([method set_fall_override]), as [CharacterHover] does while the character floats;
## [method get_fall_settings] tells which fall is in effect. A component whose state the tick reads in this way takes
## part in the tick ([method add_tick_component]), so that it runs wherever the tick runs.
##
## A mistake in the setup (a component in the wrong place, settings that contradict each other) is printed as a warning
## when the character enters the tree; [method get_setup_warnings] returns the same list.
##
## Network play: [member simulation_mode] tells who runs the tick. A network peer can drive the character itself
## ([constant SimulationMode.MANUAL]): it records the commands ([signal command_given]), runs the ticks
## ([method simulate]), and after a correction brings an earlier state back ([method capture_state],
## [method restore_state], [CharacterState]) and replays the ticks since then. A copy of a character simulated on
## another peer ([constant SimulationMode.REPLICA]) only shows the state it is given ([method show_state]), with the
## same signals and queries, so that animations, sounds and effects work for it as for any character.
##
## A command sets what the character means to do: a jump as soon as it can, a destination, a direction, a facing, a
## stop. Given twice in one tick, it leads the character as given once. A network peer relies on it: a replay puts the
## character back into an earlier state, and the commands given since the last frame are given again on top of it. The
## commands of a drive of your own keep this too ([CharacterDrive]).

## [method get_state] changed: [param state] is the new state, [param previous] the old one. Emitted at the end of the
## physics tick, after the other signals of that tick.
signal state_changed(state: State, previous: State)
## A foot touched the ground; [method get_step_foot] tells which one. Steps come every [member stride_length]
## traveled on the ground, so the faster the run, the more frequent the steps. [param sprinting] tells whether the
## character is sprinting.
signal stepped(sprinting: bool)
## The character started ([param sprinting] = [code]true[/code]) or stopped sprinting.
signal sprint_changed(sprinting: bool)
## The character pushed off the ground. [signal left_floor] follows in the same tick.
signal jumped
## The character left the ground: by a jump or off an edge. Going down a stair does not count (see
## [member max_step_height]): the character stays on the ground.
signal left_floor
## The character is back on the ground after any time in the air (every [signal left_floor] is followed by one).
## [param fall_speed] is the speed it was falling at as it touched the ground, m/s.
signal touched_floor(fall_speed: float)
## A real landing: [signal touched_floor] at a fall speed of at least [member landing_min_speed]. [param impact_speed]
## is that speed, m/s. Stepping off a bump does not count as a landing.
signal landed(impact_speed: float)
## The character stepped onto a stair: up ([param height] > 0) or down ([param height] < 0). [param height] is the
## height of the stair, m: from the ground the character stood on to the ground of the stair. Emitted at the end of the
## physics tick, before [signal state_changed]. Only stairs that the character steps onto count (see
## [member max_step_height]). A stair low enough for the round bottom of a capsule to climb by itself (up to
## [code]radius × (1 − cos floor_max_angle)[/code]) or for the floor snap to take down
## ([member CharacterBody3D.floor_snap_length]) passes without the signal. It is for sounds and animations: the body
## is put onto the stair at once, and smoothing that on screen is up to the model ([CharacterHover]) or the camera.
signal stair_taken(height: float)
## [method teleport] has put the character elsewhere: what follows it (a camera, a trail) should jump there too, not
## travel.
signal teleported
## A command came: [method jump], or a command of the [member drive] ([signal CharacterDrive.command_given]), by its
## name and up to two vectors ([method get_commands]); [method apply_command] gives it again. A network peer records
## the commands of a player's character to send them to the server and to replay them after a correction.
signal command_given(command: StringName, first: Vector3, second: Vector3)

## What the character is doing ([method get_state]).
enum State {
	## Stands on the ground or runs into a wall without moving.
	IDLE,
	## Moves on the ground at any speed, from a first step to a full run.
	RUNNING,
	## Moves on the ground while sprinting.
	SPRINTING,
	## Flies up after a jump, until the top of the jump.
	JUMPING,
	## Is in the air going down: after the top of a jump, or off an edge.
	FALLING,
}

## Which foot touched the ground ([method get_step_foot]).
enum Foot { LEFT, RIGHT }

## Who runs the character's physics tick ([member simulation_mode]).
enum SimulationMode {
	## The character runs its tick itself, every physics tick: in a game on one computer, and an NPC on a network
	## server.
	AUTOMATIC,
	## Someone else calls [method simulate] tick by tick: a network peer that runs a player's character by the player's
	## commands, on the server and in the player's own game, where it also replays the ticks after a correction. The
	## stamina recovers in the character's tick then.
	MANUAL,
	## The character is a copy of one simulated on another peer: it does not move by itself, and a network peer gives
	## it the state every tick ([method show_state]).
	REPLICA,
}

## Below this horizontal speed the character counts as standing: [constant State.IDLE], no steps.
const IDLE_SPEED := 0.1
## Ground counts as standable up to this much steeper than [member CharacterBody3D.floor_max_angle], rad: the engine's
## own floor check of the body has the same margin. [LedgeGuard] uses it too.
const FLOOR_ANGLE_MARGIN := 0.01
# How much farther than the movement of the tick a stair is looked for, m.
const _STAIR_LOOK_AHEAD := 0.05
# The step of the search for a place past a stair edge, m.
const _STAIR_SEARCH_STEP := 0.02
# Minimum reach of the query for the supporting ground, m; a stair may leave the feet up to max_step_height above it.
const _SUPPORT_PROBE := 0.05
# The character's own signals that get_debug_log() hears.
const _DEBUG_LOG_SIGNALS: Array[StringName] = [&"state_changed", &"stepped", &"sprint_changed", &"jumped",
		&"left_floor", &"touched_floor", &"landed", &"stair_taken", &"teleported"]
# What a scene saved before 2.0 is told: its "mover" became the drive.
const _LEGACY_MOVER := ("The property mover was replaced by drive in Iso & Orbit 2.0: add a NavigationMoverDrive "
		+ "(addons/iso_orbit/adapter_click_to_move_to_ground_character/) under the character, give it the "
		+ "NavigationMover and assign it to Drive. See docs/en/migration-2.0.md.")

## The [CharacterDrive] that provides the horizontal velocity and facing of each physics tick.
@export var drive: CharacterDrive:
	set(value):
		drive = value
		update_configuration_warnings()

## The model to turn so that it faces where the [member drive] says ([method CharacterDrive.get_facing]): along the run,
## or elsewhere if the character walks sideways. Its "face" is the −Z direction. It turns relative to its parent, so the
## body may stand turned in the level: the character starts facing along the body's −Z.
@export var visual: Node3D

## How fast the model turns to catch up with the running direction.
@export_range(30.0, 3600.0, 1.0, "radians_as_degrees") var visual_turn_speed := deg_to_rad(1080.0)

## Who runs the character's physics tick ([method simulate]): the character itself; a network peer that drives it by a
## player's commands; or nobody, for a copy of a character simulated elsewhere ([method show_state]).
@export var simulation_mode := SimulationMode.AUTOMATIC:
	set(value):
		simulation_mode = value
		_update_stamina_recovery()

@export_group("Ground")
## The highest stair the character steps onto without a jump, and the deepest one it steps down without leaving the
## ground. 0 disables stepping: then the round bottom of the capsule climbs only about
## [code]radius × (1 − cos floor_max_angle)[/code] (0.1 m for the demo's capsule). The slope limit is the body's own
## [member CharacterBody3D.floor_max_angle].
@export_range(0.0, 1.0, 0.01, "suffix:m") var max_step_height := 0.3:
	set(value):
		max_step_height = value
		update_configuration_warnings()
## Keeps the character from walking off cliffs. If not set, the character falls from any height. The guard does not
## hold back a jump.
@export var ledge_guard: LedgeGuard:
	set(value):
		if is_instance_valid(ledge_guard) and ledge_guard.max_drop_changed.is_connected(update_configuration_warnings):
			ledge_guard.max_drop_changed.disconnect(update_configuration_warnings)
		ledge_guard = value
		# A warning compares the guard's max_drop with max_step_height.
		if Engine.is_editor_hint() and ledge_guard != null:
			ledge_guard.max_drop_changed.connect(update_configuration_warnings)
		update_configuration_warnings()

@export_group("Jump and fall")
## Whether the character can jump. When this is disabled, [method jump] does nothing.
@export var can_jump := true:
	set(value):
		can_jump = value
		update_configuration_warnings()
## Jump height (of the feet), taking [member gravity_scale] into account.
@export_range(0.0, 5.0, 0.05, "suffix:m") var jump_height := 1.0:
	set(value):
		jump_height = value
		update_configuration_warnings()
## How long a jump is still possible after stepping off an edge: a jump pressed slightly late is not lost.
@export_range(0.0, 0.5, 0.01, "suffix:s") var coyote_time := 0.1
## How long to remember a jump press in the air: a jump pressed slightly before landing fires on the ground.
@export_range(0.0, 0.5, 0.01, "suffix:s") var jump_buffer_time := 0.12
## How many times stronger gravity is for the character than in the world: on the rise of a jump, and on the way down
## too unless [member fall] sets another. The character in the game runs faster than a human and with normal gravity
## falls "like a feather"; with 3 it drops from 1.6 m in 0.33 s instead of 0.57 s.
@export_range(0.0, 10.0, 0.05) var gravity_scale := 3.0:
	set(value):
		gravity_scale = value
		update_configuration_warnings()
## How the character falls ([FallSettings]): how fast the fall gains speed and the fastest fall. Empty: it falls with
## [member gravity_scale], without a limit. A component can put its own fall in its place for a while
## ([method set_fall_override]), as [CharacterHover] does while the character floats.
@export var fall: FallSettings:
	set(value):
		if fall != null and fall.changed.is_connected(update_configuration_warnings):
			fall.changed.disconnect(update_configuration_warnings)
		fall = value
		# A warning compares the fall's max_speed with landing_min_speed.
		if Engine.is_editor_hint() and fall != null:
			fall.changed.connect(update_configuration_warnings)
		update_configuration_warnings()
## A fall slower than this does not count as a landing ([signal landed]), only as [signal touched_floor].
@export_range(0.0, 20.0, 0.1, "suffix:m/s") var landing_min_speed := 2.5:
	set(value):
		landing_min_speed = value
		update_configuration_warnings()

@export_group("Sprint")
## Whether the character can sprint. If this is disabled mid-run, the character immediately sheds the excess speed by
## braking.
@export var can_sprint := true
## Stamina for sprinting. If not set, the character can sprint indefinitely.
@export var stamina: Stamina:
	set(value):
		if stamina != null and stamina != value and not Engine.is_editor_hint():
			stamina.recovers_by_itself = true
		stamina = value
		_update_stamina_recovery()
## Sprinting is tiring: it spends stamina from [member stamina], and an exhausted character runs normally. When
## disabled, the character can sprint indefinitely.
@export var sprint_tires := true
## How many seconds of sprinting a full stamina reserve lasts.
@export_range(0.5, 60.0, 0.5, "suffix:s") var sprint_duration := 5.0

@export_group("Steps")
## Count steps: [signal stepped] and the step rhythm ([method get_step_phase], [method get_gait_cycle],
## [method get_step_foot]). Off for a character without legs (on wheels, always floating): then there are no steps,
## and the rhythm stands still at its last values, so leg animations should not follow it. When the steps come back,
## they start as from a standstill: the first step comes after [member first_step_distance]. Components can also stop
## the steps for a while without touching this switch ([method set_steps_suppressed]; [CharacterHover] does it while
## the character floats).
@export var steps_enabled := true:
	set(value):
		steps_enabled = value
		_update_counting_steps()
## How far to travel on the ground from one step to the next ([signal stepped]). Steps are counted by the distance
## traveled, not by time, so they are more frequent when sprinting, and there are none against a wall where the
## character stands.
@export_range(0.2, 5.0, 0.05, "suffix:m") var stride_length := 1.5
## How far to travel from a standstill to the first step: the step is heard as soon as the character starts moving.
@export_range(0.0, 5.0, 0.05, "suffix:m") var first_step_distance := 0.3

@export_group("Debug")
## How many of the latest events [method get_debug_log] keeps. 0 keeps none, and the character then does not hear
## its own signals.
@export_range(0, 64) var debug_log_size := 8:
	set(value):
		debug_log_size = value
		_update_debug_log()
## Whether [method get_debug_log] keeps steps and stairs too: there are several a second, and they push the other
## events out.
@export var debug_log_steps := true

## A sprint is requested (the player holds the key). The character sprints only if it can ([member can_sprint]),
## while it is being led and has stamina.
var sprint_requested := false

## Gone since Iso & Orbit 2.0, where [member drive] took its place; always [code]null[/code]. A scene saved before
## still sets it: the value is dropped, and the character says once what to change.
var mover: Node:
	set(_value):
		_report_legacy_mover()

# State.
var _state := State.IDLE
var _turn_rate := 0.0
var _model_yaw := 0.0
# The horizontal velocity the body moved with in the last tick (get_move_speed).
var _move_velocity := Vector3.ZERO
# The horizontal velocity the body was driven with in the last tick and how it changed, per second
# (get_local_acceleration).
var _driven_velocity := Vector3.ZERO
var _acceleration := Vector3.ZERO
# A stair taken in this tick, for stair_taken at its end; the height of the ground at the place found past a stair edge.
var _stair_pending := false
var _stair_height := 0.0
var _place_ground := 0.0
# Jump and floor contact.
var _coyote_left := 0.0
var _jump_buffer_left := 0.0
var _was_on_floor := true
var _jumping := false
var _air_time := 0.0
var _fall_speed := 0.0
# The falls that components put in place of the character's own (set_fall_override), in the order they were put in
# place: {source (a WeakRef: the character does not keep a source alive), settings, priority}.
var _fall_overrides: Array[Dictionary] = []
# Steps: whether they are counted now and who stops them (set_steps_suppressed, held weakly too); the stretch of path
# to the next step, its length (first_step_distance from a standstill, stride_length after that) and the step rhythm
# (get_step_phase) at its start and at its end; at the end it is always a whole number, the moment of the step.
var _counting_steps := true
var _step_suppressors: Array[WeakRef] = []
var _to_next_step := 0.0
var _step_segment := 0.0
var _phase_from := 0.0
var _phase_to := 1.0
var _ray_query := PhysicsRayQueryParameters3D.new()
# What copies of the character on other network peers learn of (capture_state, show_state): how many jumps, landings
# (with the speed of the last one), stairs and teleports there have been.
var _jump_count := 0
var _landing_count := 0
var _landing_speed := 0.0
var _stair_count := 0
var _teleport_count := 0
# A copy: the stamina before a shown state put it elsewhere (show_state).
var _stamina_before: StaminaState
# A copy (SimulationMode.REPLICA): whether it stands on the ground, as it was told.
var _replica_on_ground := true
# Whether the character sprints now (is_sprinting()): its own decision, which the drive is told.
var _sprinting := false
# Ticks are being replayed (set_replaying()).
var _replaying := false
# The latest events for get_debug_log(), oldest first: [time in seconds, kind, value].
var _debug_events: Array[Array] = []
# The components of the tick (add_tick_component()), in the order they came, and the script of each one's state.
var _tick_components: Array[CharacterTickComponent] = []
var _component_states: Array[Script] = []
# The scene or the code still sets "mover", the property of the versions before 2.0.
var _legacy_mover := false
# The physics frame in which the body entered its space, and whether inside a physics frame: the first physics step
# after it comes at the end of that frame, or of the next one (_get_tick_gravity()).
var _space_entered_frame := -1
var _space_entered_in_physics := false


func _notification(what: int) -> void:
	if what == NOTIFICATION_ENTER_WORLD:
		_space_entered_frame = Engine.get_physics_frames()
		_space_entered_in_physics = Engine.is_in_physics_frame()


func _ready() -> void:
	if Engine.is_editor_hint():
		return
	assert(drive != null,
			"GroundCharacter needs a CharacterDrive assigned to its drive property.")
	for warning in get_setup_warnings():
		push_warning("%s: %s" % [name, warning])
	_to_next_step = first_step_distance
	_step_segment = first_step_distance
	_ray_query.exclude = [get_rid()]
	# A ray that starts inside something finds no ground: that thing's top is higher than where the ray starts.
	_ray_query.hit_from_inside = true
	_model_yaw = _get_model_yaw()
	drive.command_given.connect(command_given.emit)
	_update_stamina_recovery()
	_update_debug_log()


func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	if simulation_mode == SimulationMode.AUTOMATIC:
		simulate(delta)


## One physics tick of the character, in this order: sprint, horizontal velocity, jump and gravity, the ledge guard,
## [method move_and_slide] with stairs, then what the tick changed: floor contact, the stair, steps, the model's turn,
## the state; when someone else drives the character ([constant SimulationMode.MANUAL]), the stamina's recovery; the
## components of the tick last ([method add_tick_component]). The character calls it itself in
## [constant SimulationMode.AUTOMATIC]; in [constant SimulationMode.MANUAL] whoever drives it calls it once per physics
## tick, or several times in one to replay ticks.
func simulate(delta: float) -> void:
	_update_sprint(delta)
	var planar := drive.compute_velocity(delta)
	velocity.x = planar.x
	velocity.z = planar.z
	var jumping := _try_jump(delta)
	# The take-off tick already has its share of gravity (_try_jump), in coyote time too.
	if not is_on_floor() and not jumping:
		_apply_gravity(delta)
	# A jump is a deliberate move, including off an edge: the ledge guard does not hold it back (it does not work in
	# the air anyway).
	if ledge_guard != null:
		if jumping:
			ledge_guard.reset()
		else:
			velocity = ledge_guard.constrain(velocity, delta)
	_measure_acceleration(delta)
	# After move_and_slide() the floor has already canceled the fall speed, so remember it beforehand: as it is now, so
	# that a fall that slowed down before the ground (FallSettings.braking_time) counts at the speed it touched at.
	_fall_speed = maxf(0.0, -velocity.y)
	_move_body(delta, jumping)
	_update_floor_contact(delta)
	_report_stair()
	_report_steps(delta)
	_turn_visual(delta)
	_update_state()
	if stamina != null and not stamina.recovers_by_itself:
		stamina.advance(delta)
	_advance_components(delta)


## Problems in how the character is set up, one line each; empty if there are none. The same lines are printed as
## warnings when the character enters the tree.
func get_setup_warnings() -> PackedStringArray:
	var warnings := PackedStringArray()
	if ledge_guard != null:
		if ledge_guard.get_parent() != self:
			warnings.append("The ledge guard must be a child of the character: it checks the ground under its parent.")
		elif ledge_guard.max_drop < max_step_height:
			warnings.append(("LedgeGuard.max_drop (%.2f m) is lower than max_step_height (%.2f m): the guard stops the "
					+ "character at stairs down that it could step down.") % [ledge_guard.max_drop, max_step_height])
	if max_step_height > 0.0 and floor_snap_length >= max_step_height:
		warnings.append(("Floor → Snap Length (%.2f m) is not lower than max_step_height (%.2f m): the floor snap "
				+ "takes stairs down by itself, without stair_taken.") % [floor_snap_length, max_step_height])
	if can_jump and (jump_height <= 0.0 or gravity_scale <= 0.0):
		warnings.append("can_jump is on, but jump_height or gravity_scale is 0: a jump would not leave the ground.")
	if fall != null and fall.max_speed > 0.0 and not _is_landing_speed(fall.max_speed):
		warnings.append(("fall.max_speed (%.2f m/s) is lower than landing_min_speed (%.2f m/s): a fall never gains "
				+ "enough speed to land, and landed comes only if the character is thrown down faster.")
				% [fall.max_speed, landing_min_speed])
	if not up_direction.is_equal_approx(Vector3.UP):
		warnings.append("Up Direction is not +Y: the character supports only +Y as up.")
	return warnings


#region Commands

## Jump as soon as the character is on the ground (or right away if it is on the ground or has just stepped off it).
func jump() -> void:
	command_given.emit(&"jump", Vector3.ZERO, Vector3.ZERO)
	if not can_jump:
		return
	_jump_buffer_left = jump_buffer_time if jump_buffer_time > 0.0 else get_physics_process_delta_time()


## Gives a command of [signal command_given] again: [method jump], or one of the [member drive]
## ([method CharacterDrive.apply_command]).
func apply_command(command: StringName, first := Vector3.ZERO, second := Vector3.ZERO) -> void:
	if command == &"jump":
		jump()
	else:
		drive.apply_command(command, first, second)


## The commands of [signal command_given] by their names, with how many vectors each carries: [method jump] and the
## [member drive]'s ([method CharacterDrive.get_commands]). A new dictionary every call: ask once.
func get_commands() -> Dictionary:
	var commands := {&"jump": 0}
	if drive != null:
		commands.merge(drive.get_commands())
	return commands


## Puts the character at [param position] at once (a spawn point, another level) and, if [param facing] is given, turns
## it and the model there (the horizontal part). It stops dead ([method CharacterDrive.reset]), and what follows its
## movement sees no jerk: the speed, the acceleration ([method get_local_acceleration]) and the turn rate are zero, and
## the smoothing between physics ticks starts anew at the new place ([method Node.reset_physics_interpolation]), where a
## floating model ([CharacterHover]) snaps too, as each component of the tick is put in place
## ([method CharacterTickComponent.teleport]). For the physics server the body moves at its next step: until then a
## query finds it where it was, and a character moving there bumps into it. So put a new character where it belongs
## before it enters the tree, rather than teleporting it from where it was made. A jump pressed before is forgotten;
## stamina is kept. Whether the character stands on the ground stays as it was, so put the feet on the ground: above it
## the character falls. Then [signal teleported]. It is no command ([signal command_given]): on a network server the
## game puts the characters where they belong, and the players' games follow the server.
func teleport(position: Vector3, facing := Vector3.ZERO) -> void:
	var flat_facing := Vector3(facing.x, 0.0, facing.z)
	drive.reset(flat_facing)
	_teleport_count += 1
	if not flat_facing.is_zero_approx():
		if visual != null:
			# As in _turn_visual(): the node faces along −Z, turned relative to its parent.
			visual.rotation.y = atan2(-flat_facing.x, -flat_facing.z) - _get_visual_parent_yaw()
	velocity = Vector3.ZERO
	_move_velocity = Vector3.ZERO
	_driven_velocity = Vector3.ZERO
	_acceleration = Vector3.ZERO
	_turn_rate = 0.0
	_jump_buffer_left = 0.0
	if ledge_guard != null:
		ledge_guard.reset()
	global_position = position
	_model_yaw = _get_model_yaw()
	_teleport_components()
	reset_physics_interpolation()
	teleported.emit()


## Stops the steps for [param source] (a component, such as [CharacterHover] while the character floats) while
## [param suppressed] is [code]true[/code], without touching [member steps_enabled]. Steps are counted when
## [member steps_enabled] is on and no source stops them ([method is_counting_steps]), so several sources and the
## game's own switch never undo each other. A source lets the steps go when it no longer needs to stop them, also when
## it leaves the tree, as [CharacterHover] does. The character does not keep a source alive: a source that is freed
## lets the steps go by itself, by the next physics tick.
func set_steps_suppressed(source: Object, suppressed: bool) -> void:
	assert(source != null, "set_steps_suppressed needs a source: the component that stops the steps.")
	var held := _step_suppressors.any(func(ref: WeakRef) -> bool: return ref.get_ref() == source)
	if suppressed and not held:
		_step_suppressors.append(weakref(source))
	elif not suppressed and held:
		_step_suppressors = _step_suppressors.filter(func(ref: WeakRef) -> bool: return ref.get_ref() != source)
	_update_counting_steps()


## Makes the character fall by [param settings] in place of its own [member fall], for [param source] (a component,
## such as [CharacterHover] while the character floats), until the source calls this again with [code]null[/code].
## With several sources, the highest [param priority] counts, and of equal ones the source that put its fall in place
## last; a source that only changes its settings or its priority keeps its place. [member fall] itself is not touched,
## so the game's own settings come back once the sources let go. A source lets go when it no longer needs its fall,
## also when it leaves the tree, as [CharacterHover] does (with priority 0). The character does not keep a source
## alive: a source that is freed lets go by itself.
func set_fall_override(source: Object, settings: FallSettings, priority := 0) -> void:
	assert(source != null, "set_fall_override needs a source: the component that puts its fall in place.")
	_fall_overrides = _fall_overrides.filter(func(entry: Dictionary) -> bool: return entry.source.get_ref() != null)
	for i in _fall_overrides.size():
		if _fall_overrides[i].source.get_ref() == source:
			if settings == null:
				_fall_overrides.remove_at(i)
			else:
				_fall_overrides[i].settings = settings
				_fall_overrides[i].priority = priority
			return
	if settings != null:
		_fall_overrides.append({source = weakref(source), settings = settings, priority = priority})

#endregion


#region State for animations, effects and the interface

## What the character is doing now.
func get_state() -> State:
	return _state


## The actual horizontal velocity, m/s: how the body really moves (a wall stops it), on the ground and in the air.
## Unlike [method CharacterBody3D.get_real_velocity] it also counts a stair up, where the body is put on the stair
## past [method move_and_slide], and in a tick of zero length ([member Engine.time_scale] 0) it keeps its value instead
## of 0 / 0.
func get_move_velocity() -> Vector3:
	return _move_velocity


## The length of [method get_move_velocity], m/s.
func get_move_speed() -> float:
	return _move_velocity.length()


## The speed for a 1D blend of animations: 0 standing, 1 at the running speed of the drive
## ([method CharacterDrive.get_run_speed]), 2 at its full sprint speed; in between, in proportion. Does not depend on
## how the speeds are tuned, so the blend points stay at 0, 1 and 2. Below [constant IDLE_SPEED] it is 0, as the
## character counts as standing.
func get_locomotion_blend() -> float:
	var speed := get_move_speed()
	var run := get_run_speed()
	if speed < IDLE_SPEED or run <= 0.0:
		return 0.0
	if speed <= run:
		return speed / run
	var sprint := drive.get_sprint_speed()
	if sprint <= run:
		return 1.0
	return 1.0 + minf((speed - run) / (sprint - run), 1.0)


## The speed of a normal run, m/s, as the [member drive] runs it ([method CharacterDrive.get_run_speed]); 0 without a
## drive. For what scales with the run: the blends, the swing of a hand ([HandSway]).
func get_run_speed() -> float:
	return drive.get_run_speed() if drive != null else 0.0


## The movement in the model's axes, for a 2D blend: x is to the model's right, y is forward, and the length is
## [method get_locomotion_blend]. A run forward gives (0, 1), a sprint (0, 2), a sidestep to the right (1, 0), backing
## up at the backward speed (0, −0.7). Standing gives (0, 0).
func get_local_movement() -> Vector2:
	if _move_velocity.length() < IDLE_SPEED:
		return Vector2.ZERO
	return _to_model_axes(_move_velocity.normalized()) * get_locomotion_blend()


## How fast the movement speeds up, slows down and turns, m/s², in the model's axes as in
## [method get_local_movement]: x is to the model's right, y is forward. Speeding up forward gives y > 0, braking
## y < 0, a turn to the left x < 0 (the velocity turns to the left). It is how the velocity the body is driven with
## changes (the [member drive]'s, after the [member ledge_guard]), so it is smooth: stairs do not jerk it, and hitting a
## wall does not show in it. For inertia: an item that lags behind ([HandSway]), a model that leans
## ([CharacterHover]).
func get_local_acceleration() -> Vector2:
	return _to_model_axes(_acceleration)


## How fast the model turns, rad/s: positive to the left (counterclockwise seen from above), negative to the right.
func get_turn_rate() -> float:
	return _turn_rate


## How long the character has been in the air, s; 0 on the ground.
func get_air_time() -> float:
	return _air_time


## Step rhythm for animations: how many steps have been taken, as a fraction. A whole value is the moment of a step
## ([signal stepped]); between steps the fractional part grows from 0 to 1 with the distance traveled. While the
## character stands, the value does not change.
func get_step_phase() -> float:
	var progress := clampf(1.0 - _to_next_step / maxf(_step_segment, 0.001), 0.0, 1.0)
	return lerpf(_phase_from, _phase_to, progress)


## Where the character is in the gait cycle (two steps), from 0 to 1: 0 is the moment the left foot touches the
## ground, 0.5 the right one. Driving a looped run animation by it (its length times this value) keeps the feet in
## step with the ground: the cycle follows the distance covered, not time.
func get_gait_cycle() -> float:
	return fposmod(get_step_phase(), 2.0) / 2.0


## The foot of the last step ([signal stepped]). The feet alternate, also across stops: after a stop the next step is
## made by the other foot. The very first step is made by the right foot.
func get_step_foot() -> Foot:
	return Foot.LEFT if posmod(floori(get_step_phase()), 2) == 0 else Foot.RIGHT


## Steps are counted now: [member steps_enabled] is on and no component stops them
## ([method set_steps_suppressed]). Otherwise there is no [signal stepped], and the step rhythm stands still.
func is_counting_steps() -> bool:
	return _counting_steps


## The character is sprinting now.
func is_sprinting() -> bool:
	return _sprinting


## The character stands on the ground: the body's [method CharacterBody3D.is_on_floor] after its last tick, or, for a
## copy of a character simulated elsewhere ([constant SimulationMode.REPLICA]), what it was told. Components that follow
## the character ask this, not the body, so that they work for copies too.
func is_on_ground() -> bool:
	return _replica_on_ground if simulation_mode == SimulationMode.REPLICA else is_on_floor()


## Sprinting is not possible now: sprinting is tiring, and the character is exhausted.
func is_exhausted() -> bool:
	return sprint_tires and stamina != null and not stamina.can_spend()


## Initial jump speed for [member jump_height]: v = √(2·g·h).
func get_jump_speed() -> float:
	return sqrt(2.0 * _get_tick_gravity().length() * gravity_scale * jump_height)


## The fall settings in effect: of the source that counts ([method set_fall_override]: the highest priority, of equal
## ones the latest), otherwise [member fall]. [code]null[/code]: the character falls with [member gravity_scale],
## without a limit.
func get_fall_settings() -> FallSettings:
	var top := {}
	for entry: Dictionary in _fall_overrides:
		if entry.source.get_ref() != null and (top.is_empty() or entry.priority >= top.priority):
			top = entry
	return top.settings if not top.is_empty() else fall


## The surface normal of the ground the character stands on, or [constant Vector3.ZERO] in the air. For a simulated
## character this is the body's floor normal ([method CharacterBody3D.get_floor_normal]); for a copy
## ([constant SimulationMode.REPLICA]), where [method CharacterBody3D.move_and_slide] does not run, it checks the ground
## beneath the feet so slopes work the same on copies too.
func get_ground_normal() -> Vector3:
	if not is_on_ground():
		return Vector3.ZERO
	if simulation_mode != SimulationMode.REPLICA:
		var floor_normal := get_floor_normal()
		if floor_normal != Vector3.ZERO:
			return floor_normal
	var reach := maxf(0.1, max_step_height)
	var hit := _intersect_ground(global_position, reach, reach + 0.15)
	return (hit.normal as Vector3) if not hit.is_empty() else up_direction


## The slope of the ground the character stands on, rad (0 on level ground or in the air). Works for copies
## ([constant SimulationMode.REPLICA]) as well as simulated characters.
func get_ground_angle() -> float:
	var normal := get_ground_normal()
	return normal.angle_to(up_direction) if normal != Vector3.ZERO else 0.0


## The height of the ground under [param point]: of the first surface that a ray going down meets from [param above]
## meters above the point to [param below] meters below it. NAN if there is none, if it is too steep to stand on
## (steeper than [member CharacterBody3D.floor_max_angle]), or if the ray starts inside something (a wall higher than
## [param above]). The ray hits what the body collides with ([member CollisionObject3D.collision_mask]), except the
## body itself. For example, for a model floating over the ground ([CharacterHover]) or for feet that should stand on
## the stairs.
func get_ground_height(point: Vector3, above: float, below: float) -> float:
	var hit := _intersect_ground(point, above, below)
	if hit.is_empty():
		return NAN
	return (hit.position as Vector3).dot(up_direction)


## The standable ground surface under [param point] ([GroundSurface]): its world position, height along
## [member CharacterBody3D.up_direction], normal and collider. [code]null[/code] if there is none, if it is steeper than
## [member CharacterBody3D.floor_max_angle], or if the ray starts inside a shape. Uses the same ray and mask as
## [method get_ground_height]: for footstep materials, landing effects, slope alignment or foot IK, on simulated
## characters and copies ([constant SimulationMode.REPLICA]) alike.
func get_ground_surface(point: Vector3, above: float, below: float) -> GroundSurface:
	var hit := _intersect_ground(point, above, below)
	if hit.is_empty():
		return null
	var surface := GroundSurface.new()
	surface.position = hit.position
	surface.height = surface.position.dot(up_direction)
	surface.normal = hit.normal
	surface.collider = hit.collider
	return surface


func _intersect_ground(point: Vector3, above: float, below: float) -> Dictionary:
	if not is_inside_tree():
		return {}
	_ray_query.from = point + up_direction * above
	_ray_query.to = point - up_direction * below
	_ray_query.collision_mask = collision_mask
	var hit := get_world_3d().direct_space_state.intersect_ray(_ray_query)
	# A ray that starts inside a shape hits it at once, with no normal.
	if hit.is_empty() or hit.normal == Vector3.ZERO or not _is_floor(hit.normal):
		return {}
	return hit

#endregion


#region Debug facts and log


## What the character is doing now, as data for a debug panel or a test: [code]state[/code] (the name of its
## [enum State]), [code]speed[/code] (m/s) and [code]blend[/code] ([method get_move_speed],
## [method get_locomotion_blend]), [code]forward[/code] and [code]right[/code] ([method get_local_movement]),
## [code]turn_deg_s[/code] ([method get_turn_rate] in degrees a second), [code]support[/code]
## ([code]GROUND[/code] or [code]AIR[/code], [method is_on_ground]), [code]slope_deg[/code]
## ([method get_ground_angle] in degrees), [code]air_time_s[/code], [code]vertical_speed[/code] (m/s, up is positive),
## [code]sprinting[/code], [code]counting_steps[/code], [code]step[/code] (whole steps of [method get_step_phase]),
## [code]foot[/code] ([code]LEFT[/code] or [code]RIGHT[/code]), [code]gait_cycle[/code], [code]stamina_pct[/code]
## (−1 without a [member stamina]) and [code]exhausted[/code]. A new dictionary at each call; nothing is computed
## between calls.
func get_debug_facts() -> Dictionary:
	var local := get_local_movement()
	return {
		"state": State.keys()[_state],
		"speed": get_move_speed(),
		"blend": get_locomotion_blend(),
		"forward": local.y,
		"right": local.x,
		"turn_deg_s": rad_to_deg(get_turn_rate()),
		"support": "GROUND" if is_on_ground() else "AIR",
		"slope_deg": rad_to_deg(get_ground_angle()),
		"air_time_s": get_air_time(),
		"vertical_speed": velocity.y,
		"sprinting": is_sprinting(),
		"counting_steps": is_counting_steps(),
		"step": floori(get_step_phase()),
		"foot": Foot.keys()[get_step_foot()],
		"gait_cycle": get_gait_cycle(),
		"stamina_pct": stamina.get_ratio() * 100.0 if stamina != null else -1.0,
		"exhausted": is_exhausted(),
	}


## The latest [member debug_log_size] events of the character, oldest first, in English, each after the time it came,
## in seconds since the start of the game: changes of state, jumps, leaving and touching the ground, landings, sprints
## starting and ending, teleports and, with [member debug_log_steps], steps and stairs. The log hears the character's
## own signals, so it holds what an observer of the signals heard: nothing of ticks replayed while
## [method set_replaying] holds the signals back, and what [method notify_replayed] reports after them.
func get_debug_log() -> PackedStringArray:
	var lines := PackedStringArray()
	for event in _debug_events:
		lines.append("%.2f s  %s" % [event[0], _describe_debug_event(event[1], event[2])])
	return lines


# Listens to the character's own signals while the log keeps events, and drops the events past its size.
func _update_debug_log() -> void:
	if not is_node_ready() or Engine.is_editor_hint():
		return
	for signal_name in _DEBUG_LOG_SIGNALS:
		var handler := Callable(self, "_log_" + signal_name)
		if debug_log_size > 0 and not is_connected(signal_name, handler):
			connect(signal_name, handler)
		elif debug_log_size <= 0 and is_connected(signal_name, handler):
			disconnect(signal_name, handler)
	while _debug_events.size() > maxi(debug_log_size, 0):
		_debug_events.pop_front()


func _log_state_changed(state: State, previous: State) -> void:
	_note_debug_event(&"state", [previous, state])


func _log_stepped(_sprinting_now: bool) -> void:
	if debug_log_steps:
		_note_debug_event(&"step", get_step_foot())


func _log_sprint_changed(sprinting: bool) -> void:
	_note_debug_event(&"sprint", sprinting)


func _log_jumped() -> void:
	_note_debug_event(&"jump", null)


func _log_left_floor() -> void:
	_note_debug_event(&"left", null)


func _log_touched_floor(fall_speed: float) -> void:
	_note_debug_event(&"touched", fall_speed)


func _log_landed(impact_speed: float) -> void:
	_note_debug_event(&"landed", impact_speed)


func _log_stair_taken(height: float) -> void:
	if debug_log_steps:
		_note_debug_event(&"stair", height)


func _log_teleported() -> void:
	_note_debug_event(&"teleported", null)


# Keeps an event for get_debug_log(): its time, its kind and its value. The text is made only when it is asked for.
func _note_debug_event(kind: StringName, value: Variant) -> void:
	_debug_events.append([Time.get_ticks_msec() / 1000.0, kind, value])
	while _debug_events.size() > debug_log_size:
		_debug_events.pop_front()


static func _describe_debug_event(kind: StringName, value: Variant) -> String:
	match kind:
		&"state":
			return "%s → %s" % [String(State.keys()[value[0]]).to_lower(), String(State.keys()[value[1]]).to_lower()]
		&"step":
			return "step, %s foot" % ("left" if value == Foot.LEFT else "right")
		&"sprint":
			return "sprint started" if value else "sprint ended"
		&"jump":
			return "jump"
		&"left":
			return "left the ground"
		&"touched":
			return "touched the ground at %.1f m/s" % value
		&"landed":
			return "landing at %.1f m/s" % value
		&"stair":
			return "stair %+.2f m" % value
		&"teleported":
			return "teleported"
	return String(kind)

#endregion


#region Network play and replays

## A new state of this character, with a state of its [member drive] ([method CharacterDrive.create_state]), of its
## [member stamina] and of each component of its tick ([method add_tick_component]): for [method capture_state], and to
## keep one per tick. Keep it for this character: the drive's state is of its drive's kind. The components of the tick
## may come later than the state (a network peer makes its states as it joins the session, before the components are
## ready): [method capture_state] makes their states then.
func create_state() -> CharacterState:
	var state := CharacterState.new()
	if drive != null:
		state.drive = drive.create_state()
	if stamina != null:
		state.stamina = StaminaState.new()
	for component in _tick_components:
		state.components.append(component.create_state())
	return state


## [param component] takes part in the character's tick: a component whose state the tick reads, such as a fall it puts
## in place or the steps it stops ([CharacterHover]). The character advances it at the end of every tick, also of ticks
## a network peer replays ([method simulate]) and of a copy ([method show_state]), puts it in place at a teleport
## ([method teleport]), holds its signals back with its own ([method set_replaying]) and keeps its state with its own
## ([method create_state]). The components go in the order they came: add them the same way on every peer, from the
## [code]_ready()[/code] of the same scene.
func add_tick_component(component: CharacterTickComponent) -> void:
	if not _tick_components.has(component):
		_tick_components.append(component)
		_component_states.append(component.create_state().get_script())


## [param component] takes part in the tick no more.
func remove_tick_component(component: CharacterTickComponent) -> void:
	var index := _tick_components.find(component)
	if index >= 0:
		_tick_components.remove_at(index)
		_component_states.remove_at(index)


## Puts everything [method simulate] reads and changes from tick to tick into [param into], a state of
## [method create_state]: the body (position, velocity, floor contact), the jump and fall timers, the step rhythm, the
## model's turn, the state, the sprint and its request, how many jumps, landings, stairs and teleports there have been,
## and the states of the [member drive] ([method CharacterDrive.capture_state]), the [member stamina]
## ([method Stamina.capture_state]) and the components of the tick ([method add_tick_component]), with the local
## activation order of fall sources ([method set_fall_override]).
## [method restore_state] brings it back, so that a network peer can replay the ticks since an earlier one; what the
## other peers need of it is its visible part ([enum CharacterState.Part]).
func capture_state(into: CharacterState) -> void:
	into.position = global_position
	into.velocity = velocity
	into.on_floor = is_on_ground()
	into.state = _state
	into.turn_rate = _turn_rate
	into.model_yaw = _model_yaw
	into.visual_yaw = visual.rotation.y if visual != null else 0.0
	into.move_velocity = _move_velocity
	into.driven_velocity = _driven_velocity
	into.acceleration = _acceleration
	into.coyote_left = _coyote_left
	into.jump_buffer_left = _jump_buffer_left
	into.was_on_floor = _was_on_floor
	into.jumping = _jumping
	into.air_time = _air_time
	into.fall_speed = _fall_speed
	into.to_next_step = _to_next_step
	into.step_segment = _step_segment
	into.phase_from = _phase_from
	into.phase_to = _phase_to
	into.sprint_requested = sprint_requested
	into.sprinting = _sprinting
	into.jumps = _jump_count
	into.landings = _landing_count
	into.landing_speed = _landing_speed
	into.stairs = _stair_count
	into.stair_height = _stair_height
	into.teleports = _teleport_count
	into.fall_source_order = PackedInt64Array()
	for entry: Dictionary in _fall_overrides:
		var source: Object = entry.source.get_ref()
		if source != null:
			into.fall_source_order.append(source.get_instance_id())
	if into.drive != null:
		drive.capture_state(into.drive)
	if into.stamina != null and stamina != null:
		stamina.capture_state(into.stamina)
	if not _fits_components(into):
		into.components.clear()
		for component in _tick_components:
			into.components.append(component.create_state())
	for index in _tick_components.size():
		_tick_components[index].capture_state(into.components[index])


## Brings back a state of [method capture_state]. The body is put where the state says, with its floor contact, without
## a move; physics interpolation goes on from where the body was, and smoothing the jump on screen, or
## [method Node.reset_physics_interpolation], is up to the caller. No signals come: nothing has happened, the character
## is only put back. After ticks replayed while [method set_replaying] held the signals back, [method notify_replayed]
## reports what they changed.
func restore_state(from: CharacterState) -> void:
	global_position = from.position
	velocity = from.velocity
	_set_floor_contact(from.on_floor)
	_state = from.state as State
	_turn_rate = from.turn_rate
	_model_yaw = from.model_yaw
	if visual != null:
		visual.rotation.y = from.visual_yaw
	_move_velocity = from.move_velocity
	_driven_velocity = from.driven_velocity
	_acceleration = from.acceleration
	_coyote_left = from.coyote_left
	_jump_buffer_left = from.jump_buffer_left
	_was_on_floor = from.was_on_floor
	_jumping = from.jumping
	_air_time = from.air_time
	_fall_speed = from.fall_speed
	_to_next_step = from.to_next_step
	_step_segment = from.step_segment
	_phase_from = from.phase_from
	_phase_to = from.phase_to
	sprint_requested = from.sprint_requested
	_jump_count = from.jumps
	_landing_count = from.landings
	_landing_speed = from.landing_speed
	_stair_count = from.stairs
	_stair_height = from.stair_height
	_teleport_count = from.teleports
	if from.drive != null:
		drive.restore_state(from.drive)
	_sprinting = from.sprinting
	drive.set_sprinting(_sprinting)
	if from.stamina != null and stamina != null:
		stamina.restore_state(from.stamina)
	for index in mini(_tick_components.size(), from.components.size()):
		if from.components[index].get_script() == _component_states[index]:
			_tick_components[index].restore_state(from.components[index])
	_restore_fall_order(from.fall_source_order)
	if ledge_guard != null:
		ledge_guard.notify_restored()


## Restores relative activation order after components have restored their registrations, retaining newer sources.
func _restore_fall_order(order: PackedInt64Array) -> void:
	var remaining := _fall_overrides
	_fall_overrides = []
	for source_id in order:
		for index in remaining.size():
			var source: Object = remaining[index].source.get_ref()
			if source != null and source.get_instance_id() == source_id:
				_fall_overrides.append(remaining[index])
				remaining.remove_at(index)
				break
	for entry: Dictionary in remaining:
		if entry.source.get_ref() != null:
			_fall_overrides.append(entry)


## After [method restore_state] and ticks replayed while [method set_replaying] held the signals of the character, its
## drive, its stamina, its ledge guard and the components of its tick back: reports what differs from [param before],
## a state of [method capture_state] taken before the replay, as the signals would have, so that animations and the
## interface miss no change: the sprint, the floor contact, what the drive reports
## ([method CharacterDrive.notify_replayed]: the mover's destination and path), the stamina
## ([method Stamina.notify_replayed]), the components of the tick ([method CharacterTickComponent.notify_replayed]),
## the ledge guard ([method LedgeGuard.notify_replayed]) and the state. On the ground before and in the air now:
## [signal jumped] if there are more jumps, then [signal left_floor]; in the air before and on the ground now:
## [signal touched_floor], and [signal landed] if there are more landings. So every [signal left_floor] still has its
## [signal touched_floor]. Steps of the replayed ticks are not reported again: they were, when the ticks first ran. A
## teleport among them (the server has put the character elsewhere) is: the smoothing between physics ticks starts anew,
## and [signal teleported] comes, so that the camera and the hover snap too.
func notify_replayed(before: CharacterState) -> void:
	if before.sprinting != _sprinting:
		sprint_changed.emit(_sprinting)
	var on_ground := is_on_ground()
	if before.on_floor and not on_ground:
		if _jump_count > before.jumps:
			jumped.emit()
		left_floor.emit()
	elif not before.on_floor and on_ground:
		touched_floor.emit(_fall_speed)
		if _landing_count > before.landings:
			landed.emit(_landing_speed)
	if before.drive != null:
		drive.notify_replayed(before.drive)
	if before.stamina != null and stamina != null:
		stamina.notify_replayed(before.stamina)
	for index in mini(_tick_components.size(), before.components.size()):
		if before.components[index].get_script() == _component_states[index]:
			_tick_components[index].notify_replayed(before.components[index])
	if ledge_guard != null:
		ledge_guard.notify_replayed()
	if before.state != _state:
		state_changed.emit(_state, before.state)
	if before.teleports != _teleport_count:
		reset_physics_interpolation()
		teleported.emit()


## While a network peer replays ticks ([param replaying]): the character, its [member drive] with what the drive leads
## it by, its [member stamina], its [member ledge_guard] and the components of its tick hold their signals back
## ([method Object.set_block_signals]), since nothing new happens in ticks run again; afterwards
## [method notify_replayed] reports what they changed.
func set_replaying(replaying: bool) -> void:
	_replaying = replaying
	set_block_signals(replaying)
	if drive != null:
		drive.set_replaying(replaying)
	if stamina != null:
		stamina.set_block_signals(replaying)
	if ledge_guard != null:
		ledge_guard.set_replaying(replaying)
	for component in _tick_components:
		component.set_replaying(replaying)


## Ticks are being replayed now ([method set_replaying]).
func is_replaying() -> bool:
	return _replaying


## The components of the tick advance by [param delta] seconds, in the order they came.
func _advance_components(delta: float) -> void:
	for component in _tick_components:
		component.advance(delta)


## The components of the tick are put in place for a teleport, in the order they came.
func _teleport_components() -> void:
	for component in _tick_components:
		component.teleport()


## Whether [param state] has a state of the right kind for each component of the tick, in their order.
func _fits_components(state: CharacterState) -> bool:
	if state.components.size() != _tick_components.size():
		return false
	for index in _component_states.size():
		if state.components[index].get_script() != _component_states[index]:
			return false
	return true


## Shows [param state], a visible state of a character simulated on another peer, in this tick of [param delta] seconds
## ([constant SimulationMode.REPLICA]; [enum CharacterState.Part]): where it is, how fast it goes (the horizontal
## velocity as the body moved, the vertical one of the body), where the model faces, the floor contact and the fall
## speed, the sprint, the state and the counts of jumps, landings, stairs and teleports. The body and the model are put
## there, and the copy reports what that means as a simulated character does: the sprint, a jump, leaving and touching
## the ground, a landing, a stair, steps by the distance covered on the ground, the turn of the model and the state.
## Jumps, landings, stairs and teleports come by their counts, so none is lost when the state of that very tick is not
## shown. After a teleport the copy, its interpolation and its hover snap into place; with [param snap] the copy snaps
## the same way without a teleport, so it appears at its first state. A state with the stamina in it (the part the
## server tells the player who drives the character) puts the [member stamina] there too, with its signals. The
## components of the tick advance as in [method simulate]. A network peer calls it every physics tick, with a state
## between the server's snapshots ([method CharacterState.interpolate]).
func show_state(state: CharacterState, delta: float, snap := false) -> void:
	assert(simulation_mode == SimulationMode.REPLICA, "show_state() is for a character in SimulationMode.REPLICA.")
	var teleporting := state.teleports != _teleport_count or snap
	_teleport_count = state.teleports
	if ledge_guard != null:
		ledge_guard.reset()
	global_position = state.position
	velocity = Vector3(state.move_velocity.x, state.velocity.y, state.move_velocity.z)
	var planar := state.move_velocity
	_acceleration = (planar - _driven_velocity) / delta if delta > 0.0 and not teleporting else Vector3.ZERO
	_driven_velocity = planar
	_move_velocity = planar
	if state.sprinting != _sprinting:
		_sprinting = state.sprinting
		sprint_changed.emit(_sprinting)
	if state.jumps != _jump_count:
		_jump_count = state.jumps
		if not teleporting:
			_jumping = true
			jumped.emit()
	_replica_on_ground = state.on_floor
	_fall_speed = state.fall_speed
	if teleporting:
		# A teleport is no landing and no step off an edge.
		_was_on_floor = _replica_on_ground
		_air_time = 0.0
	_update_floor_contact(delta)
	if state.landings != _landing_count:
		_landing_count = state.landings
		_landing_speed = state.landing_speed
		if not teleporting:
			landed.emit(_landing_speed)
			# As in _update_floor_contact(): the landing itself counts as a step.
			_start_step_segment(stride_length)
	if state.stairs != _stair_count:
		_stair_count = state.stairs
		_stair_height = state.stair_height
		if not teleporting:
			stair_taken.emit(_stair_height)
	_report_steps(delta)
	if visual != null:
		visual.rotation.y = state.model_yaw - _get_visual_parent_yaw()
	_turn_rate = angle_difference(_model_yaw, state.model_yaw) / delta if delta > 0.0 and not teleporting else 0.0
	_model_yaw = state.model_yaw
	var shown := state.state as State
	if shown != _state:
		var previous := _state
		_state = shown
		state_changed.emit(shown, previous)
	if teleporting:
		_start_step_segment(first_step_distance)
		_teleport_components()
		reset_physics_interpolation()
		teleported.emit()
	if state.stamina != null and stamina != null:
		if _stamina_before == null:
			_stamina_before = StaminaState.new()
		stamina.capture_state(_stamina_before)
		stamina.restore_state(state.stamina)
		stamina.notify_replayed(_stamina_before)
	_advance_components(delta)


## Sets the body's floor contact ([method CharacterBody3D.is_on_floor]) as a restored state says and leaves the body
## where it is: the engine keeps the contact and the floor's normal from the last [method move_and_slide], and the next
## tick reads them before it moves the body. A contact that the body has now is ended by a little move up; then a body
## on the ground is snapped to the ground under it ([method apply_floor_snap]), which gives the contact and the normal
## of that ground. The body is put back where it was.
func _set_floor_contact(on_floor: bool) -> void:
	var place := global_transform
	var kept_velocity := velocity
	if is_on_floor():
		var delta := get_physics_process_delta_time() if Engine.is_in_physics_frame() else get_process_delta_time()
		# 1 cm up in the tick, whatever its length: moving up, the body does not snap to the floor.
		velocity = up_direction * (0.01 / maxf(delta, 0.0001))
		move_and_slide()
		global_transform = place
	if on_floor:
		apply_floor_snap()
	global_transform = place
	velocity = kept_velocity


# The stamina recovers in the character's tick when someone else drives the character: a replayed tick recovers it too.
func _update_stamina_recovery() -> void:
	if stamina != null and not Engine.is_editor_hint():
		stamina.recovers_by_itself = simulation_mode == SimulationMode.AUTOMATIC

#endregion


#region Sprint, jump and fall

func _update_sprint(delta: float) -> void:
	var sprinting := sprint_requested and can_sprint and drive.is_moving() and not is_exhausted()
	if sprinting != _sprinting:
		_sprinting = sprinting
		drive.set_sprinting(sprinting)
		sprint_changed.emit(sprinting)
	if sprinting and sprint_tires and stamina != null:
		stamina.spend(stamina.max_value / sprint_duration * delta)


## Jumps if the jump is pressed and there is ground underfoot or there was a moment ago. Returns whether it jumped.
func _try_jump(delta: float) -> bool:
	_coyote_left = coyote_time if is_on_floor() else _coyote_left - delta
	if _jump_buffer_left <= 0.0:
		return false
	_jump_buffer_left -= delta
	if _coyote_left <= 0.0 and not is_on_floor():
		return false
	_jump_buffer_left = 0.0
	_coyote_left = 0.0
	var speed := get_jump_speed()
	if speed <= 0.0:
		# Nothing to push off with: jump_height or gravity_scale is 0.
		return false
	# Within a tick the body moves at the speed it had at the start of the tick, so a jump at speed v would rise
	# v·dt/2 higher. With v − g·dt/2 on the takeoff tick, the positions on every tick lie exactly on the jump parabola.
	velocity.y = speed - _get_tick_gravity().length() * gravity_scale * delta / 2.0
	_jumping = true
	_jump_count += 1
	jumped.emit()
	return true


## Gravity for a tick in the air. Without fall settings ([method get_fall_settings]) it is the gravity of the place
## times [member gravity_scale], whichever way it pulls. With them the rise of a jump still slows down with
## [member gravity_scale], and the way down follows the settings; gravity along the ground (an area's) pulls as
## without them, and where gravity does not pull down at all, the settings have nothing to shape.
func _apply_gravity(delta: float) -> void:
	var gravity := _get_tick_gravity()
	var settings := get_fall_settings()
	var down := -gravity.dot(up_direction)
	if settings == null or down <= 0.0:
		velocity += gravity * gravity_scale * delta
		return
	velocity += (gravity + up_direction * down) * gravity_scale * delta
	var time := delta
	if velocity.y > 0.0:
		var rise := down * gravity_scale
		if velocity.y >= rise * delta:
			velocity.y -= rise * delta
			return
		# The top of the jump comes within this tick: the rest of the tick is already the fall.
		time -= velocity.y / rise
		velocity.y = 0.0
	velocity.y = -settings.get_next_speed(-velocity.y, down * settings.get_gravity_scale(gravity_scale), time)


# The gravity of the place ([method PhysicsBody3D.get_gravity]) for the tick. GodotPhysics3D works a body's gravity out
# in its physics steps only, and until the first one after the body entered its space it reads zero (Godot 4.7.2): a
# tick before it would neither fall nor jump, unlike the same tick a step later, or with Jolt Physics, which works it
# out as the body enters. Then the space's own gravity stands in; gravity areas count from the first step on. Recheck
# with each engine update.
func _get_tick_gravity() -> Vector3:
	var first_step := _space_entered_frame + (0 if _space_entered_in_physics else 1)
	if Engine.get_physics_frames() > first_step or not is_inside_tree():
		return get_gravity()
	var state := PhysicsServer3D.body_get_direct_state(get_rid())
	if state == null or not state.is_class(&"GodotPhysicsDirectBodyState3D"):
		return get_gravity()
	return _get_space_gravity()


# The gravity of the space's own area at the character's place: what a body there gets outside gravity areas.
func _get_space_gravity() -> Vector3:
	var space := get_world_3d().space
	var strength: float = PhysicsServer3D.area_get_param(space, PhysicsServer3D.AREA_PARAM_GRAVITY)
	var vector: Vector3 = PhysicsServer3D.area_get_param(space, PhysicsServer3D.AREA_PARAM_GRAVITY_VECTOR)
	if not PhysicsServer3D.area_get_param(space, PhysicsServer3D.AREA_PARAM_GRAVITY_IS_POINT):
		return vector * strength
	# A point pulls toward itself, weaker with the square of the distance past its unit distance.
	var toward := vector - global_position
	var unit: float = PhysicsServer3D.area_get_param(space, PhysicsServer3D.AREA_PARAM_GRAVITY_POINT_UNIT_DISTANCE)
	if unit <= 0.0:
		return toward.normalized() * strength
	var squared := toward.length_squared()
	return toward.normalized() * strength * unit * unit / squared if squared > 0.0 else Vector3.ZERO

#endregion


#region Moving the body and stairs

## [method move_and_slide] with stairs: a stair up before it, a stair down after it. Remembers the horizontal velocity
## the body moved with ([method get_move_speed]).
func _move_body(delta: float, jumping: bool) -> void:
	var horizontal := Vector3(velocity.x, 0.0, velocity.z)
	if not jumping and _step_up(horizontal * delta):
		# The stair has taken the movement of this tick: move_and_slide only settles the body on it.
		velocity.x = 0.0
		velocity.z = 0.0
		move_and_slide()
		velocity.x = horizontal.x
		velocity.z = horizontal.z
		_move_velocity = horizontal
		return
	var start := global_transform
	move_and_slide()
	# The real velocity is the movement of the tick divided by its length: a tick of zero length (Engine.time_scale 0)
	# has none (0 / 0), and the body keeps the velocity it moved with.
	if delta > 0.0:
		var real := get_real_velocity()
		_move_velocity = Vector3(real.x, 0.0, real.z)
	if not jumping:
		_step_down(horizontal, start)


## Steps onto a stair: if [param motion] (the horizontal movement of this tick) runs into a wall whose top is ground
## no higher than [member max_step_height], the body is put on the top, carried by [param motion]. A slope the body
## can walk up is left to [method move_and_slide]. Returns whether the body stepped up.
func _step_up(motion: Vector3) -> bool:
	if max_step_height <= 0.0 or not is_on_floor() or velocity.y > 0.0 or motion.length_squared() < 0.000001:
		return false
	# A little farther than this tick goes: stair treads are often narrower than the body, and right after one stair
	# the body would touch the edge of the next one without noticing it.
	var look_ahead := motion + motion.normalized() * _STAIR_LOOK_AHEAD
	var hit := KinematicCollision3D.new()
	if not test_move(global_transform, look_ahead, hit) or _is_floor(hit.get_normal()):
		return false
	var place: Variant = _find_stair_place(max_step_height, motion.normalized(), motion.length())
	if place == null:
		return false
	_note_stair(_get_support_height(global_transform))
	global_position = place
	return true


## Keeps the character on the ground going down a stair: if it stood on the ground before the tick (at [param start])
## and is in the air now without a jump, and there is ground no deeper than [member max_step_height] under it (or a
## little farther along [param horizontal], the velocity of the tick), it is put on that ground.
func _step_down(horizontal: Vector3, start: Transform3D) -> void:
	if max_step_height <= 0.0 or not _was_on_floor or is_on_floor() or velocity.y > 0.0:
		return
	var place: Variant = _find_stair_place(0.0, horizontal.normalized(), 0.0)
	if place != null:
		_note_stair(_get_support_height(start))
		global_position = place
		apply_floor_snap()


## Remembers the stair for [signal stair_taken]: from the ground at [param from] to the ground of the place just found.
func _note_stair(from: float) -> void:
	if is_nan(from) or absf(_place_ground - from) <= 0.01:
		return
	_stair_pending = true
	_stair_height = _place_ground - from


## The height of the ground that the body placed at [param from] stands on: of the point it touches, the edge of a
## stair too. NAN if the body does not touch the ground there.
func _get_support_height(from: Transform3D) -> float:
	var hit := KinematicCollision3D.new()
	if not test_move(from, -up_direction * maxf(_SUPPORT_PROBE, max_step_height), hit) \
			or not _is_floor(hit.get_normal()):
		return NAN
	return hit.get_position().dot(up_direction)


## Where the body stands on the other side of a stair edge, or [code]null[/code]. The body is lifted by [param lift]
## (as far as a ceiling lets), carried along [param direction] by [param distance] and lowered by up to
## [member max_step_height] below the feet. The place counts if the body stands there on ground no higher or lower than
## [member max_step_height]. The round bottom of a capsule rests on the edge of a stair at an angle, too steep to stand
## on while the body is far from the edge, so the place is searched a little farther, in steps of 2 cm, up to
## [member max_step_height] past [param distance].
func _find_stair_place(lift: float, direction: Vector3, distance: float) -> Variant:
	var hit := KinematicCollision3D.new()
	var start := global_transform
	if lift > 0.0:
		var up := up_direction * lift
		start = start.translated(hit.get_travel() if test_move(start, up, hit) else up)
	var feet := global_position.dot(up_direction)
	var drop := up_direction * ((start.origin - global_position).dot(up_direction) + max_step_height)
	var limit := distance + (max_step_height if direction != Vector3.ZERO else 0.0)
	while distance <= limit + 0.001:
		var ahead := direction * distance
		if test_move(start, ahead, hit):
			return null
		var probe := start.translated(ahead)
		if test_move(probe, -drop, hit) and _is_floor(hit.get_normal()):
			var place := probe.origin + hit.get_travel()
			var height := place.dot(up_direction) - feet
			# Look past the contact when climbing, and inside the supporting tread when descending: a forward ray
			# on a descent can already be beyond the tread's far edge.
			var ground := get_ground_height(hit.get_position() + direction * (0.05 if lift > 0.0 else -0.05), 0.05, 0.1)
			var stair := absf(height) > 0.01 and absf(height) <= max_step_height + 0.01
			if stair and ground - feet <= max_step_height + 0.01:
				_place_ground = ground
				return place
		distance += _STAIR_SEARCH_STEP
	return null


## Whether ground with [param normal] is not too steep to stand on. The engine checks the body's floor with the same
## small margin over [member CharacterBody3D.floor_max_angle].
func _is_floor(normal: Vector3) -> bool:
	return normal.angle_to(up_direction) <= floor_max_angle + FLOOR_ANGLE_MARGIN

#endregion


#region What the tick changed

## Floor contact: [signal left_floor], [signal touched_floor] and [signal landed], the time in the air. A copy
## ([constant SimulationMode.REPLICA]) lands by the count of landings it is shown ([method show_state]).
func _update_floor_contact(delta: float) -> void:
	var on_floor := is_on_ground()
	if on_floor:
		if not _was_on_floor:
			touched_floor.emit(_fall_speed)
			if simulation_mode != SimulationMode.REPLICA and _is_landing_speed(_fall_speed):
				_landing_count += 1
				_landing_speed = _fall_speed
				landed.emit(_fall_speed)
				# The landing itself counts as a step: the next one comes after a full stride.
				_start_step_segment(stride_length)
		_air_time = 0.0
		_jumping = false
	else:
		if _was_on_floor:
			left_floor.emit()
		_air_time += delta
	_was_on_floor = on_floor


## Whether touching the ground at [param speed] is a landing: at least [member landing_min_speed]. A fall limited to
## exactly that speed lands: the body keeps its speed with less precision than the setting.
func _is_landing_speed(speed: float) -> bool:
	return speed >= landing_min_speed or is_equal_approx(speed, landing_min_speed)


## [signal stair_taken], if the body stepped onto a stair in this tick.
func _report_stair() -> void:
	if _stair_pending:
		_stair_pending = false
		_stair_count += 1
		stair_taken.emit(_stair_height)


## Steps follow the distance traveled on the ground: while the character stands (or is pressed against a wall) there
## are no steps, and once it starts moving, the first step comes after [member first_step_distance].
func _report_steps(delta: float) -> void:
	# A source that stopped the steps and was freed lets them go by itself.
	_update_counting_steps()
	if not _counting_steps or not is_on_ground():
		return
	var speed := get_move_speed()
	if speed < IDLE_SPEED:
		# Stopped: from a standstill the first step again comes after first_step_distance.
		_start_step_segment(first_step_distance)
		return
	_to_next_step -= speed * delta
	if _to_next_step <= 0.0:
		_phase_from = _phase_to
		_phase_to += 1.0
		_to_next_step += stride_length
		_step_segment = stride_length
		stepped.emit(is_sprinting())


## Whether steps are counted ([method is_counting_steps]). When they come back, the rhythm starts as from a
## standstill.
func _update_counting_steps() -> void:
	_step_suppressors = _step_suppressors.filter(func(ref: WeakRef) -> bool: return ref.get_ref() != null)
	var counting := steps_enabled and _step_suppressors.is_empty()
	if counting and not _counting_steps and is_node_ready():
		_start_step_segment(first_step_distance)
	_counting_steps = counting


## A new stretch of [param length] to the next step that does not start at a step (from a standstill, after a
## landing): the rhythm continues from the same value without a discontinuity and reaches a whole number at the next
## step.
func _start_step_segment(length: float) -> void:
	_phase_from = get_step_phase()
	_phase_to = floorf(_phase_from) + 1.0
	_to_next_step = length
	_step_segment = length


## Turns the model toward [method CharacterDrive.get_facing] and measures how fast it turns.
func _turn_visual(delta: float) -> void:
	if visual != null:
		var facing := drive.get_facing()
		# The node faces along −Z; rotated by angle a, this direction is (−sin a, 0, −cos a). The facing is the world's,
		# and the node turns relative to its parent: the body may stand turned in the level.
		var target_yaw := atan2(-facing.x, -facing.z) - _get_visual_parent_yaw()
		visual.rotation.y = rotate_toward(visual.rotation.y, target_yaw, visual_turn_speed * delta)
	var yaw := _get_model_yaw()
	_turn_rate = angle_difference(_model_yaw, yaw) / delta if delta > 0.0 else 0.0
	_model_yaw = yaw


## How the parent of [member visual] is turned in the world around the vertical, from −Z: the model turns relative to
## it.
func _get_visual_parent_yaw() -> float:
	var parent := visual.get_parent_node_3d()
	if parent == null:
		return 0.0
	var forward := -parent.global_basis.z
	return atan2(-forward.x, -forward.z)


## Where the model faces, as a turn around the vertical from −Z: the model itself, or without it where the character
## should face.
func _get_model_yaw() -> float:
	var forward := -visual.global_basis.z if visual != null else drive.get_facing()
	return atan2(-forward.x, -forward.z)


## [param vector] (horizontal) in the model's axes: x is to the right, y is forward.
func _to_model_axes(vector: Vector3) -> Vector2:
	var forward := Vector3.FORWARD.rotated(Vector3.UP, _model_yaw)
	var right := forward.cross(Vector3.UP)
	return Vector2(vector.dot(right), vector.dot(forward))


## How the horizontal velocity the body is driven with changed since the last tick ([method get_local_acceleration]).
func _measure_acceleration(delta: float) -> void:
	var driven := Vector3(velocity.x, 0.0, velocity.z)
	_acceleration = (driven - _driven_velocity) / delta if delta > 0.0 else Vector3.ZERO
	_driven_velocity = driven


func _update_state() -> void:
	var state := _compute_state()
	if state == _state:
		return
	var previous := _state
	_state = state
	state_changed.emit(state, previous)


func _compute_state() -> State:
	if not is_on_ground():
		return State.JUMPING if _jumping and velocity.y > 0.0 else State.FALLING
	if get_move_speed() < IDLE_SPEED:
		return State.IDLE
	return State.SPRINTING if is_sprinting() else State.RUNNING

#endregion


## The scene or the code still sets [member mover]: once, an error says what to change (in the editor, a warning).
func _report_legacy_mover() -> void:
	if not _legacy_mover and not Engine.is_editor_hint():
		push_error("%s: %s" % [name, _LEGACY_MOVER])
	_legacy_mover = true
	update_configuration_warnings()


func _get_configuration_warnings() -> PackedStringArray:
	var warnings := PackedStringArray()
	if _legacy_mover:
		warnings.append(_LEGACY_MOVER)
	elif drive == null:
		warnings.append("Assign a CharacterDrive to Drive in the Inspector.")
	warnings.append_array(get_setup_warnings())
	return warnings
