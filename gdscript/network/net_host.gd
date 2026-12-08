@tool
class_name DemoNetHost
extends Node3D
## A host of the network demo: the server ([member server]) and its player's game ([member client]) in one process. The
## player's game joins its server over a transport in memory as a local player ([member PlayerSlot.is_local]) and plays
## as any other player, through the same commands; it shows the others one tick behind. Players of other computers join
## over ENet on the port of the options ([code]--port[/code], 7777); in the single game ([member single]) nobody can,
## and that is what the demo starts by default ([DemoBoot]).
##
## The game stops for a window while no player of another computer is in: it asks its server for the pause
## ([method NetSession.request_pause]). With one in, the game goes on behind the window. The server's line of players
## stays hidden behind the game, and in the single game the game's own line too. The player's game keeps no return file:
## its server goes with it, and there is nothing to come back to. Closing the window, or the end of the player's part,
## which goes to the launcher, ends the server too, and the players of other computers learn that it stopped.

## Where the server listens in memory, for the host's own game only.
const LOCAL_ADDRESS := "127.0.0.1"

## The single game: the server listens in memory only, and nobody else can join. The switch [code]--single[/code] of
## the command line or the launcher's options does the same. Set before the host enters the tree.
@export var single := false

@export_group("Nodes")
## The server.
@export var server: DemoNetServer:
	set(value):
		server = value
		update_configuration_warnings()
## The game of the host's player.
@export var client: DemoNetClient:
	set(value):
		client = value
		update_configuration_warnings()

## The transport the players of other computers join over; null: ENet on the port of the options, none in the single
## game. Set before the host enters the tree (the demo's checks give it a loopback network).
var remote_transport: NetTransport

var _wired := false


# Before the server and the game are ready: each starts in its own _ready(), the server first.
func _enter_tree() -> void:
	if Engine.is_editor_hint() or _wired or server == null or client == null:
		return
	_wired = true
	var port := int(DemoNetGame.get_option("port", str(DemoNetGame.DEFAULT_PORT)))
	var network := LoopbackNetwork.new()
	var in_memory := network.create_transport(LOCAL_ADDRESS, port)
	in_memory.local = true
	var transports: Array[NetTransport] = [in_memory]
	if not is_single():
		if remote_transport != null:
			transports.append(remote_transport)
		else:
			var made := DemoNetTls.make_server_transport(port)
			if made.transport == null:
				push_error("DemoNetHost: cannot enable DTLS on port %d (%s)." % [port, made.error])
				server.auto_start = false
				client.auto_start = false
				return
			transports.append(made.transport as NetTransport)
	server.transports = transports
	var own := network.create_transport(LOCAL_ADDRESS)
	own.local = true
	client.transport = own
	# The game joins the server in memory, whatever the command line names.
	DemoNetGame.options["connect"] = LOCAL_ADDRESS
	DemoNetGame.options["port"] = port
	var settings := client.session.settings if client.session.settings != null else NetSessionSettings.new()
	# A copy without the return file: the settings may be a resource other games share.
	client.session.settings = settings.duplicate() as NetSessionSettings
	client.session.settings.return_file = ""
	client.pause_session = server.session
	# One debug panel shows both: the game's connection and its server's players.
	if client.debug_panel != null:
		client.debug_panel.server_session = server.session
	if server.debug_panel != null:
		server.debug_panel.enabled = false
	DemoNetGame.hide_status(server.status)
	if is_single():
		DemoNetGame.hide_status(client.status)
		client.launcher_scene = ""


func _ready() -> void:
	if Engine.is_editor_hint() or server == null or client == null:
		return
	if server.session.get_state() != NetSession.State.SERVING:
		push_error("DemoNetHost: the server did not start; back to the launcher.")
		if not client.launcher_scene.is_empty():
			get_tree().change_scene_to_file.call_deferred(client.launcher_scene)


func _notification(what: int) -> void:
	if not Engine.is_editor_hint() and what == NOTIFICATION_WM_CLOSE_REQUEST and server != null:
		# The window closes: the players of other computers hear at once that the server stopped.
		server.session.stop()


## Whether this is the single game: nobody else can join ([member single], or the switch [code]--single[/code]).
func is_single() -> bool:
	return single or DemoNetGame.has_switch("single")


func _get_configuration_warnings() -> PackedStringArray:
	if server == null or client == null:
		return PackedStringArray(["Assign the server and the client in the Inspector."])
	return PackedStringArray()
