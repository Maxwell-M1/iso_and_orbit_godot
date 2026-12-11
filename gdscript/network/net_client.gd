@tool
class_name DemoNetClient
extends Node3D
## A player's game of the network demo: the demo game ([member game_scene]) joined to a server. The game is built
## without its own start level, which would run there with its patrols and levers of its own: the level comes from the
## server ([NetLevels]). The hero runs at once by the player's mouse and keys and the server corrects it; the other
## players and the characters of the level are copies of the server's. [constant WATCH_ACTION] (Tab) hands the camera
## to the next player on the level and back.
##
## The game does not stop for a window: the settings window takes the controls away while it is open, and the game goes
## on behind it. A host's game asks its server for the pause instead ([member pause_session]). A pad and a lever ask the
## server ([DemoTravelPolicy], [DemoUsePolicy]). Another player who comes, goes or travels shows a column of light where
## it appears or vanishes while this game stays on its level, and one whose connection is lost a badge over its hero
## ([DemoLostBadges]). The connection overlay ([NetConnectionOverlay]) shows the first connection, a lost connection and
## why the player's part is over; then the game goes back to the launcher ([member launcher_scene]).
##
## Options after [code]--[/code] or from the launcher: [code]--connect[/code] with the server's address (127.0.0.1),
## [code]--port[/code] (7777), [code]--name[/code] (the player's name); with [code]--return[/code] the game comes back
## to the slot of its return file ([NetReturnFile]) instead. [code]--return-file[/code] gives the game a return file of
## its own, for a second game on the same computer, whose return file is the first one's
## ([member NetSessionSettings.return_file]).

## The column of light where a player appears or vanishes.
const TRAVEL_EFFECT := preload("res://gdscript/network/travel_effect.tscn")
## The input action that hands the camera to the next player.
const WATCH_ACTION := &"watch_player"
## The player's name when neither the launcher nor the command line gives one.
const DEFAULT_NAME := "Wanderer"

## The demo game. Its built-in start level is taken out before it enters the tree.
@export var game_scene: PackedScene:
	set(value):
		game_scene = value
		update_configuration_warnings()
## The scene the game goes to once the player's part is over, or when it cannot start. Empty: the game stays, for a
## game that embeds it and listens to the overlay's [signal NetConnectionOverlay.finished].
@export_file("*.tscn") var launcher_scene := "res://gdscript/network/net_launcher.tscn"
@export_group("Nodes")
## The session of the player's game.
@export var session: NetSession:
	set(value):
		session = value
		update_configuration_warnings()
## The levels of the session: the game's level host is given to it when the game is built.
@export var net_levels: NetLevels:
	set(value):
		net_levels = value
		update_configuration_warnings()
## The demo's rule for using things: the game's "use" asks the server through it.
@export var uses: DemoUsePolicy:
	set(value):
		uses = value
		update_configuration_warnings()
## The connection overlay.
@export var overlay: NetConnectionOverlay:
	set(value):
		overlay = value
		update_configuration_warnings()
## The line with the state of the game.
@export var status: Label
## The debug panel ([constant DemoNetDebugPanel.TOGGLE_ACTION]); a host gives it its server's session too.
@export var debug_panel: DemoNetDebugPanel
## The disconnect badges over players whose connection was lost.
@export var badges: DemoLostBadges
## Where the columns of light go.
@export var effects: Node3D

## The transport the game joins over; null: ENet. Set before the game enters the tree (the demo's checks give it a
## loopback network).
var transport: NetTransport
## Whether [method _ready] starts connecting automatically. [DemoNetHost] turns this off when its server cannot start.
var auto_start := true
## The server's session of this process, which the game asks for the pause while a window is open
## ([method NetSession.request_pause]): a host's game. Null: the game goes on behind its windows, as a game that joined
## another computer must.
var pause_session: NetSession

var _game: Node3D
var _levels: LevelHost
var _hero: PlayableHero
var _character_panel: DebugPanel
var _ui: UiRoot
var _subtitles: SubtitleDisplay
var _address := ""
var _port := 0
# The copies of the other players' heroes on this level, in the order they came, and the one the camera follows (null:
# the hero).
var _others: Array[GroundCharacter] = []
var _watched: GroundCharacter
var _status_wait := 0.0


func _notification(what: int) -> void:
	if Engine.is_editor_hint():
		return
	if what == NOTIFICATION_SCENE_INSTANTIATED:
		_build_game()
	elif what == NOTIFICATION_WM_CLOSE_REQUEST:
		# The player closes the game: leave without returning to the launcher so the window exits cleanly.
		if overlay != null and overlay.finished.is_connected(_on_finished):
			overlay.finished.disconnect(_on_finished)
		if session != null and session.get_state() not in [NetSession.State.IDLE, NetSession.State.CLOSED]:
			session.leave()
		_end_local_test()
	elif what == NOTIFICATION_PREDELETE:
		_end_local_test()


func _ready() -> void:
	if Engine.is_editor_hint() or _game == null:
		return
	_hero = _game.get(&"hero") as PlayableHero
	_character_panel = _game.get_node_or_null(^"DebugPanels/Dock/CharacterState") as DebugPanel
	var dock := _game.get(&"debug_panels") as DebugPanelDock
	if debug_panel != null and dock != null:
		debug_panel.move_panels_to(dock)
	_subtitles = _game.get(&"subtitles") as SubtitleDisplay
	_ui = _game.get_node(^"UiRoot") as UiRoot
	if badges != null and _hero.camera_arm != null:
		badges.camera_arm = _hero.camera_arm
	_levels.pause_game = false
	_ui.pause_game = false
	_game.set(&"places_hero", false)
	_game.set(&"use_action", uses.use)
	_game.set(&"controls_rule", _may_control)
	DemoNetGame.setup(session)
	overlay.session = session
	overlay.finished.connect(_on_finished)
	net_levels.register_overlay(overlay.panel)
	net_levels.following_failed.connect(_on_following_failed)
	_ui.screen_opened.connect(_on_screen_changed)
	_ui.screen_closed.connect(_on_screen_changed)
	session.world.object_spawned.connect(_on_object_spawned)
	session.world.object_despawning.connect(_on_object_despawning)
	session.world.space_changed.connect(_on_space_changed)
	session.world.object_event.connect(_on_object_event)
	if status != null:
		# The line is made of a translation and numbers: it cannot be translated as a whole.
		status.auto_translate_mode = AUTO_TRANSLATE_MODE_DISABLED
	_watch(null)
	if auto_start:
		_start()


func _unhandled_input(event: InputEvent) -> void:
	if Engine.is_editor_hint() or _game == null or not InputMap.has_action(WATCH_ACTION):
		return
	if event.is_action_pressed(WATCH_ACTION) and not _ui.has_open_screens():
		var order: Array[GroundCharacter] = [null]
		order.append_array(_others_here())
		_watch(order[(order.find(_watched) + 1) % order.size()])
		get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	if Engine.is_editor_hint() or _game == null:
		return
	_status_wait -= delta
	if _status_wait <= 0.0:
		_status_wait = 0.25
		_show_status()


## The demo game this client plays; null before it is built.
func get_game() -> Node3D:
	return _game


## The copy of the other player the camera follows; null while it follows the hero.
func get_watched() -> GroundCharacter:
	return _watched


## The copies of the other players' heroes on this level, in the order they came.
func get_others() -> Array[GroundCharacter]:
	return _others_here()


# The demo game without its start level, under this node and first among its children, so that it is ready before the
# adapter and the policies; the adapter follows the player's level on its host.
func _build_game() -> void:
	if _game != null or game_scene == null:
		return
	_game = game_scene.instantiate() as Node3D
	var language_prompt := _game.get_node_or_null(^"LanguagePrompt") as LanguagePrompt
	if language_prompt != null:
		language_prompt.pause_tree = false
	_levels = _game.get(&"levels") as LevelHost
	var built_in: Node3D = _levels.initial_level
	if built_in == null:
		for child in _levels.get_children():
			if child is Node3D:
				built_in = child as Node3D
				break
	if built_in != null:
		_levels.initial_level = null
		_levels.remove_child(built_in)
		built_in.free()
	add_child(_game)
	move_child(_game, 0)
	net_levels.level_host = _levels


func _start() -> void:
	_address = DemoNetGame.get_option("connect", "127.0.0.1")
	_port = int(DemoNetGame.get_option("port", str(DemoNetGame.DEFAULT_PORT)))
	var own_file := DemoNetGame.get_option("return-file")
	if not own_file.is_empty():
		var settings := session.settings if session.settings != null else NetSessionSettings.new()
		# A copy: the settings may be a resource other games share.
		session.settings = settings.duplicate() as NetSessionSettings
		session.settings.return_file = own_file
	var error := ERR_UNAVAILABLE
	var over: NetTransport = transport
	if over == null:
		var made := DemoNetTls.make_client_transport()
		if made.transport == null:
			push_error("DemoNetClient: cannot configure DTLS (%s)." % made.error)
			if not launcher_scene.is_empty():
				get_tree().change_scene_to_file.call_deferred(launcher_scene)
			return
		over = made.transport as NetTransport
	# The command line's --return is for the game it starts; a game the launcher starts does what its button says.
	var returning: bool = DemoNetGame.options.get("return", false) if not DemoNetGame.options.is_empty() \
			else OS.get_cmdline_user_args().has("--return")
	if returning:
		var file := NetReturnFile.read(_return_path())
		if file != null and file.can_return():
			_address = file.address
			_port = file.port
			error = session.start_return(over, file)
		else:
			push_warning("DemoNetClient: the return file %s no longer lets the game come back." % _return_path())
	else:
		error = session.start_client(over, _address, _port, DemoNetGame.get_option("name", DEFAULT_NAME))
	if error != OK and not (returning and error == ERR_UNAVAILABLE):
		push_error("DemoNetClient: the game cannot join %s:%d (%s)." % [_address, _port, error_string(error)])
	if error != OK:
		if not launcher_scene.is_empty():
			get_tree().change_scene_to_file.call_deferred(launcher_scene)
		return
	session.world.adopt(DemoNetGame.HERO, _hero.character)


func _return_path() -> String:
	return (session.settings if session.settings != null else NetSessionSettings.new()).return_file


func _on_finished(_reason: NetSession.CloseReason) -> void:
	if not launcher_scene.is_empty():
		get_tree().change_scene_to_file(launcher_scene)


func _on_following_failed(_reason: StringName) -> void:
	overlay.set_close_message("Could not load the level the server plays")


func _on_object_spawned(node: Node) -> void:
	if node == _hero.character:
		# The hero is in play where the server has it: the camera starts behind it there.
		_hero.camera_rig.snap()
		_update_controls()
		return
	var body := node as GroundCharacter
	if body == null or session.world.get_owner_slot(body) == 0 or _others.has(body):
		return
	_others.append(body)
	if _is_settled():
		_add_effect().play_when_shown(body)


func _on_object_despawning(node: Node, reason: StringName) -> void:
	var body := node as GroundCharacter
	if body == null or not _others.has(body):
		return
	_others.erase(body)
	if _watched == body:
		_watch(null)
	# The others go with this game's own level, or with its session: no player vanishes there.
	if _is_settled() and reason != NetWorld.SPACE_LEFT and reason != NetWorld.SESSION_ENDED:
		_add_effect().play_at(body.global_position)


# A copy of another player goes to another level without leaving the play: to one this game is still loading, it waits
# there out of the tree. The camera that follows it comes back to the hero.
func _on_space_changed(node: Node, _previous: NetSpace) -> void:
	if node == _watched:
		_watch(null)


func _on_object_event(node: Node, event_name: StringName, args: Array) -> void:
	# The server refuses the hero's travel by a portal: the hero, dissolved meanwhile, comes back.
	if event_name == DemoTravelPolicy.STAYS_ON_LEVEL and node == _hero.character:
		_game.call(&"cancel_hero_leaving")
		return
	if event_name == DemoNetGame.SPEECH and args.size() == 2 and _subtitles != null:
		_subtitles.show_line(str(args[0]), str(args[1]))


# Whether the game stays on its level: no change and no following of the player's level under way.
func _is_settled() -> bool:
	return not _levels.is_changing() and net_levels.get_following() == NetLevels.Following.NONE


func _add_effect() -> DemoTravelEffect:
	var effect := TRAVEL_EFFECT.instantiate() as DemoTravelEffect
	(effects if effects != null else self).add_child(effect)
	return effect


func _on_screen_changed(_screen: UiScreen) -> void:
	if _ui.has_open_screens():
		_hero.camera_rig.end_rotation()
	if pause_session != null:
		pause_session.request_pause(_ui, _ui.has_open_screens())
	_update_controls()


# The game's rule for the controls ([member controls_rule] of the demo game, which adds the change of the level and the
# hero leaving by a portal): the player drives the hero unless a window is open or the camera follows another player.
func _may_control() -> bool:
	return not _ui.has_open_screens() and _watched == null


func _update_controls() -> void:
	_game.call(&"update_controls")


# The copies of the other players that stand on this level now. A copy may wait out of the tree, with no despawn, for a
# level this game is still loading.
func _others_here() -> Array[GroundCharacter]:
	var here: Array[GroundCharacter] = []
	for body in _others:
		if body.is_inside_tree():
			here.append(body)
	return here


# The camera follows [param body], a copy of another player on this level, or the hero for null; it follows a model,
# which glides over the corrections of the hero.
func _watch(body: GroundCharacter) -> void:
	_watched = body if body != null and _others_here().has(body) else null
	var followed: GroundCharacter = _watched if _watched != null else _hero.character
	var visual: Node3D = followed.visual if followed.visual != null else followed
	_hero.camera_rig.target = visual
	if _hero.camera_arm != null:
		_hero.camera_arm.fade_target = visual
	if _character_panel != null:
		_character_panel.source_node = followed
	_hero.camera_rig.snap()
	_update_controls()


func _show_status() -> void:
	if status == null:
		return
	var server := "%s:%d" % [_address, _port]
	if session.get_state() != NetSession.State.CONNECTED:
		status.text = "%s · %s" % [session.get_player_name(), server]
		return
	var round_trip := session.get_round_trip()
	var line := tr("%s on %s · players: %d on the level, %d in all · round trip ≈ %s ms") % [session.get_player_name(),
			server, _others_here().size() + 1, session.get_slots().size(),
			str(roundi(round_trip * 1000.0 / Engine.physics_ticks_per_second)) if round_trip >= 0 else "?"]
	if _watched != null:
		line = InputNames.format(tr("%s · watching %s ({watch_player})")) % [line, _player_of(_watched)]
	status.text = line


# The name of the player whose hero [param body] is.
func _player_of(body: GroundCharacter) -> String:
	var slot_id := session.world.get_owner_slot(body)
	for slot in session.get_slots():
		if slot.id == slot_id:
			return slot.name
	return "?"


# The server and the second player's game that the launcher's local test started go with this game.
func _end_local_test() -> void:
	for process: int in DemoNetGame.options.get("launched", PackedInt32Array()):
		if OS.is_process_running(process):
			OS.kill(process)
	DemoNetGame.options.erase("launched")


func _get_configuration_warnings() -> PackedStringArray:
	var warnings := PackedStringArray()
	if game_scene == null:
		warnings.append("Assign Game Scene in the Inspector.")
	if session == null or net_levels == null or uses == null or overlay == null:
		warnings.append("Assign the session, the levels, the use policy and the overlay in the Inspector.")
	return warnings
