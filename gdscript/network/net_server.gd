@tool
class_name DemoNetServer
extends Node3D
## The server of the network demo: the levels and every character run here, with no player of its own. Run it without
## a window: [code]godot --headless --path <project> res://gdscript/network/net_server.tscn -- --port 7777[/code]; with
## a window it shows who is in the game.
##
## The levels the players are on run at once, each in a world of its own ([member level_set]). A newcomer gets its hero
## at a free place of the start level's spawn point, travels by the pads and uses the levers (the demo's policies
## beside [member net_levels]); a player whose connection is lost has its hero stand where it is until it comes back or
## its time runs out. The patrols walk here, and what one says goes, as the event [constant DemoNetGame.SPEECH] of the
## patrol, to the players who see it.
##
## Options after [code]--[/code]: [code]--port[/code] (7777); [code]--quit-alone[/code] with seconds: the server quits
## when it has had no players for that long, at the start or after the last one has gone (the launcher's local test
## uses it, so that the server it starts does not stay behind).

@export_group("Nodes")
## The session of the server.
@export var session: NetSession:
	set(value):
		session = value
		update_configuration_warnings()
## The levels the players are on, each in a world of its own.
@export var level_set: LevelSet:
	set(value):
		level_set = value
		update_configuration_warnings()
## The levels of the session; the demo's policies stand beside it.
@export var net_levels: NetLevels:
	set(value):
		net_levels = value
		update_configuration_warnings()
## The line that tells who is in the game, in a server with a window.
@export var status: Label
## The debug panel with the table of players, in a server with a window
## ([constant DemoNetDebugPanel.TOGGLE_ACTION]).
@export var debug_panel: DemoNetDebugPanel

## The transports the server listens on; empty: ENet on the port of the options. Set before the server enters the tree
## (the demo's checks give it a loopback network).
var transports: Array[NetTransport] = []
## Whether [method _ready] starts the session automatically.
## [DemoNetHost] turns this off if its remote DTLS setup fails.
var auto_start := true

var _port := 0
# Seconds without players so far, -1 while there are some; the seconds after which the server quits, -1 for never.
var _alone_time := -1.0
var _quit_alone := -1.0


func _ready() -> void:
	if Engine.is_editor_hint() or not auto_start:
		return
	# The process is this server's own when the server is its main scene.
	var own_process := get_tree().current_scene == self
	if own_process and DisplayServer.get_name() == "headless":
		# Without a window the frames would follow one another as fast as they can.
		Engine.max_fps = Engine.physics_ticks_per_second * 2
	DemoNetGame.setup(session)
	session.slot_joined.connect(_on_slot.bind("came"))
	session.slot_lost.connect(_on_slot.bind("lost the connection"))
	session.slot_returned.connect(_on_slot.bind("is back"))
	session.slot_left.connect(_on_slot.bind("went"))
	session.slots_changed.connect(_count_players)
	_quit_alone = float(DemoNetGame.get_option("quit-alone", "-1"))
	# Nobody yet is alone too: a server whose players never come does not stay.
	_alone_time = 0.0 if _quit_alone >= 0.0 else -1.0
	_port = int(DemoNetGame.get_option("port", str(DemoNetGame.DEFAULT_PORT)))
	if transports.is_empty():
		var made := DemoNetTls.make_server_transport(_port)
		if made.transport == null:
			push_error("DemoNetServer: cannot enable DTLS on port %d (%s)." % [_port, made.error])
			if own_process:
				get_tree().quit(1)
			return
		transports = [made.transport as NetTransport]
	var error := session.start_server(transports)
	if error != OK:
		push_error("DemoNetServer: the server cannot start on port %d (%s)." % [_port, error_string(error)])
		if own_process:
			get_tree().quit(1)
		return
	session.world.space_activated.connect(_on_space_activated)
	var listening := PackedStringArray()
	for transport in transports:
		listening.append(transport.describe())
	# A host's server also listens in memory, and the single game's only there.
	print("Network demo server: listening on %s." % ", ".join(listening))
	_show_status()


func _process(delta: float) -> void:
	if Engine.is_editor_hint() or _quit_alone < 0.0 or _alone_time < 0.0:
		return
	_alone_time += delta
	if _alone_time >= _quit_alone and get_tree().current_scene == self:
		print("Network demo server: no players for %.0f s, quitting." % _quit_alone)
		get_tree().quit()


## The port the server listens on.
func get_port() -> int:
	return _port


func _on_slot(slot: PlayerSlot, what: String) -> void:
	print("Network demo server: %s %s; %d in the game." % [slot.name, what, session.get_slots().size()])


func _count_players() -> void:
	if not session.get_slots().is_empty():
		_alone_time = -1.0
	elif _alone_time < 0.0 and _quit_alone >= 0.0:
		_alone_time = 0.0
	_show_status()


# The patrols of a level now in play speak to the players who see them.
func _on_space_activated(space: NetSpace) -> void:
	var level := net_levels.get_level(space)
	if level == null:
		return
	for actor: PatrolActor in get_tree().get_nodes_in_group(PatrolActor.GROUP):
		if level.is_ancestor_of(actor) and not actor.speech_requested.is_connected(_on_speech):
			actor.speech_requested.connect(_on_speech.bind(actor))


func _on_speech(speaker: String, line: String, actor: PatrolActor) -> void:
	if session.world.get_id(actor) != 0:
		session.world.emit_event(actor, DemoNetGame.SPEECH, [speaker, line])


func _show_status() -> void:
	if status == null:
		return
	var names := PackedStringArray()
	for slot in session.get_slots():
		names.append(slot.name)
	var players := ", ".join(names) if not names.is_empty() else tr("none")
	status.text = tr("Server on port %d · players: %s") % [_port, players]


func _get_configuration_warnings() -> PackedStringArray:
	var warnings := PackedStringArray()
	if session == null:
		warnings.append("Assign Session in the Inspector.")
	if level_set == null:
		warnings.append("Assign Level Set in the Inspector.")
	if net_levels == null:
		warnings.append("Assign Net Levels in the Inspector.")
	return warnings
