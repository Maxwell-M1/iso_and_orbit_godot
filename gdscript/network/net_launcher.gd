@tool
class_name DemoNetLauncher
extends Control
## The start of the network demo. The local test starts a server without a window and a second player's game beside
## this one on this computer, and this window becomes the first player's game: play in one window and watch it in the
## other. A server elsewhere is joined by its address; a host plays in this window and lets others join it on the port
## ([DemoNetHost]); a server in this window shows who is in the game. A game that
## crashed while its player was in a game can come back to it ([member return_button]): the button shows while the
## return file still allows it, and the player chooses; the game never goes back by itself, since a game that crashes
## while it loads would crash again and again.
##
## From the command line: [code]-- --local-test[/code] starts the local test at once. The server and the second game
## that the local test starts close with the first player's game. The second game keeps a return file of its own
## ([constant SECOND_RETURN_FILE]), so the button always brings back this window's game.

const SERVER_SCENE := "res://gdscript/network/net_server.tscn"
const CLIENT_SCENE := "res://gdscript/network/net_client.tscn"
const HOST_SCENE := "res://gdscript/network/net_host.tscn"
const SETTINGS_SCENE := preload("res://gdscript/ui/settings/settings_screen.tscn")
## How long the local test's server waits without players before it quits, s.
const LOCAL_SERVER_ALONE := 20
## The return file of the local test's second game: the default one ([member return_file]) is this window's game's.
const SECOND_RETURN_FILE := "user://net_return_second.cfg"
## What the local test does; [code]{watch_player}[/code] names the key bound now.
const LOCAL_TEST_HELP := ("Starts a server without a window and a second player's game on the right; this window "
		+ "becomes the first player's game. Play in one window and watch in the other: {watch_player} hands the camera "
		+ "to the next player.")

# The command line's local test starts once: a game that comes back here from it does not start it again.
static var _command_line_read := false

## The return file to look at; empty: the one a session writes by default ([member NetSessionSettings.return_file]).
@export var return_file := ""
@export_group("Nodes")
## The server's address for joining.
@export var address: LineEdit
## The port of the server.
@export var port: SpinBox
## The player's name on the server; a name taken already gets a number there.
@export var player_name: LineEdit
## What the local test does.
@export var local_test_help: Label
@export var local_test_button: Button
@export var join_button: Button
@export var host_button: Button
@export var server_button: Button
## Back to the game of the return file; shown only while the file allows it.
@export var return_button: Button
## Current DTLS encryption status line in the launcher.
@export var encryption_status: Label
## Opens the settings window directly on the Network tab.
@export var network_settings_button: Button
## Hosts modal windows (such as the settings window) over the launcher.
@export var ui_root: UiRoot
## Optional first-run language prompt shown before the encryption prompt.
@export var language_prompt: LanguagePrompt
## First-run modal asking whether to set up DTLS encryption.
@export var prompt_overlay: Control
@export var prompt_yes_button: Button
@export var prompt_no_button: Button
## Error modal shown when certificate setup fails or when DTLS is enabled without a readable certificate.
@export var error_overlay: Control
@export var error_message: Label
@export var error_settings_button: Button
@export var error_ok_button: Button

var _last_tls_error := ""
var _default_player_name := ""


func _ready() -> void:
	if Engine.is_editor_hint():
		return
	if not _has_nodes():
		push_error("DemoNetLauncher: assign the fields and the buttons in the Inspector.")
		return
	if player_name.text.strip_edges().is_empty():
		_default_player_name = tr(DemoNetClient.DEFAULT_NAME)
		player_name.text = _default_player_name
	local_test_help.auto_translate_mode = AUTO_TRANSLATE_MODE_DISABLED
	encryption_status.auto_translate_mode = AUTO_TRANSLATE_MODE_DISABLED
	error_message.auto_translate_mode = AUTO_TRANSLATE_MODE_DISABLED
	_show_help()
	_show_encryption_status()
	local_test_button.pressed.connect(start_local_test)
	join_button.pressed.connect(_on_join_pressed)
	host_button.pressed.connect(_on_host_pressed)
	server_button.pressed.connect(_on_server_pressed)
	return_button.pressed.connect(_on_return_pressed)
	network_settings_button.pressed.connect(open_network_settings)
	prompt_yes_button.pressed.connect(_on_prompt_yes_pressed)
	prompt_no_button.pressed.connect(_on_prompt_no_pressed)
	error_settings_button.pressed.connect(_on_error_settings_pressed)
	error_ok_button.pressed.connect(_on_error_ok_pressed)
	ui_root.screen_closed.connect(_show_encryption_status.unbind(1))
	Settings.changed.connect(_on_setting_changed)
	prompt_overlay.visible = false
	error_overlay.visible = false
	_show_return()
	var auto_local := false
	if not _command_line_read:
		_command_line_read = true
		if OS.get_cmdline_user_args().has("--local-test"):
			auto_local = true
			start_local_test.call_deferred()
	if not auto_local:
		if language_prompt != null and language_prompt.prompt_if_needed():
			language_prompt.completed.connect(_on_language_chosen, CONNECT_ONE_SHOT)
		else:
			_show_dtls_prompt_if_needed()


func _notification(what: int) -> void:
	if not Engine.is_editor_hint() and what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready() and _has_nodes():
		if not _default_player_name.is_empty() and player_name.text == _default_player_name:
			_default_player_name = tr(DemoNetClient.DEFAULT_NAME)
			player_name.text = _default_player_name
		_show_help()
		_show_encryption_status()
		if error_overlay.visible:
			_format_tls_error()


## Starts this game as a local test (headless server + second client + this window as first client).
func start_local_test() -> void:
	if not _ensure_server_tls_ready():
		return
	var on_port := int(port.value)
	var area := DisplayServer.screen_get_usable_rect(get_window().current_screen)
	var width := mini(int(area.size.x / 2.0), 1280)
	var window_size := Vector2i(width, int(width * 9.0 / 16.0))
	var launched := PackedInt32Array()
	launched.append(_launch(get_local_server_arguments(on_port)))
	launched.append(_launch(get_second_game_arguments(on_port, Vector2i(area.position.x + width, area.position.y + 40),
			window_size)))
	get_window().size = window_size
	get_window().position = Vector2i(area.position.x, area.position.y + 40)
	DemoNetGame.options = {connect = "127.0.0.1", port = on_port, name = _name(), launched = launched}
	get_tree().change_scene_to_file(CLIENT_SCENE)


## Opens the demo settings window on the Network tab over this launcher.
func open_network_settings() -> DemoSettingsScreen:
	if ui_root == null:
		return null
	var screen := ui_root.open(SETTINGS_SCENE) as DemoSettingsScreen
	if screen != null:
		screen.select_tab(&"Network")
	return screen


## The arguments of the local test's server on [param on_port].
func get_local_server_arguments(on_port: int) -> PackedStringArray:
	var arguments := PackedStringArray(["--headless", SERVER_SCENE, "--", "--port", str(on_port), "--quit-alone",
			str(LOCAL_SERVER_ALONE)])
	_append_tls_cli_overrides(arguments)
	return arguments


## The arguments of the local test's second game, joining on [param on_port], in a window at [param at] of
## [param window_size].
func get_second_game_arguments(on_port: int, at: Vector2i, window_size: Vector2i) -> PackedStringArray:
	var arguments := PackedStringArray(["--position", "%d,%d" % [at.x, at.y], "--resolution", "%dx%d" % [window_size.x,
			window_size.y], CLIENT_SCENE, "--", "--connect", "127.0.0.1", "--port", str(on_port), "--name", _name(),
			"--return-file", SECOND_RETURN_FILE])
	_append_tls_cli_overrides(arguments)
	# A launcher started with the debug panel shown starts the second game with it too.
	if DemoNetGame.has_switch(DemoNetDebugPanel.SWITCH):
		arguments.append("--" + DemoNetDebugPanel.SWITCH)
	return arguments


func _on_join_pressed() -> void:
	DemoNetGame.options = {connect = address.text.strip_edges(), port = int(port.value), name = _name()}
	get_tree().change_scene_to_file(CLIENT_SCENE)


func _on_host_pressed() -> void:
	if not _ensure_server_tls_ready():
		return
	DemoNetGame.options = {port = int(port.value), name = _name()}
	get_tree().change_scene_to_file(HOST_SCENE)


func _on_server_pressed() -> void:
	if not _ensure_server_tls_ready():
		return
	DemoNetGame.options = {port = int(port.value)}
	get_tree().change_scene_to_file(SERVER_SCENE)


func _on_return_pressed() -> void:
	# The time to come back may have run out since the button showed: then it goes, and the launcher stays.
	_show_return()
	if not return_button.visible:
		return
	DemoNetGame.options = {"return": true}
	get_tree().change_scene_to_file(CLIENT_SCENE)


func _on_prompt_yes_pressed() -> void:
	Settings.set_value(GameSettings.NETWORK_DTLS_PROMPTED, true)
	prompt_overlay.visible = false
	var result := DemoNetTls.setup_self_signed()
	if result.get("ok", false):
		Settings.set_value(GameSettings.NETWORK_DTLS, true)
		Settings.save()
		_show_encryption_status()
		local_test_button.grab_focus()
		return
	Settings.set_value(GameSettings.NETWORK_DTLS, false)
	Settings.save()
	_show_encryption_status()
	_show_tls_error(str(result.get("error", "")))


func _on_prompt_no_pressed() -> void:
	Settings.set_value(GameSettings.NETWORK_DTLS_PROMPTED, true)
	Settings.set_value(GameSettings.NETWORK_DTLS, false)
	Settings.save()
	prompt_overlay.visible = false
	_show_encryption_status()
	local_test_button.grab_focus()


func _on_language_chosen(_locale: String) -> void:
	_show_dtls_prompt_if_needed()


func _show_dtls_prompt_if_needed() -> void:
	if not Settings.get_value(GameSettings.NETWORK_DTLS_PROMPTED):
		prompt_overlay.visible = true
		prompt_yes_button.grab_focus()


func _on_error_settings_pressed() -> void:
	error_overlay.visible = false
	open_network_settings()


func _on_error_ok_pressed() -> void:
	error_overlay.visible = false
	local_test_button.grab_focus()


func _on_setting_changed(key: StringName, _value: Variant) -> void:
	if key == GameSettings.NETWORK_DTLS and _has_nodes():
		_show_encryption_status()


func _ensure_server_tls_ready() -> bool:
	if not DemoNetTls.is_enabled() or DemoNetTls.has_certificate():
		return true
	_show_tls_error(tr("certificate file is missing or unreadable"))
	return false


func _show_tls_error(reason: String) -> void:
	_last_tls_error = reason
	_format_tls_error()
	error_overlay.visible = true
	error_settings_button.grab_focus()


func _format_tls_error() -> void:
	error_message.text = tr("Network encryption could not be set up (%s). The demo will continue without encryption. "
			+ "You can try again on the Network tab in Settings; details are described in the networking section of "
			+ "the documentation.") % _last_tls_error


func _show_encryption_status() -> void:
	if DemoNetTls.is_enabled():
		encryption_status.text = tr("Encryption (DTLS): on") if DemoNetTls.has_certificate() else (
				tr("Encryption (DTLS): on (certificate missing)"))
	else:
		encryption_status.text = tr("Encryption (DTLS): off")


static func _append_tls_cli_overrides(arguments: PackedStringArray) -> void:
	if DemoNetGame.has_switch("no-dtls"):
		arguments.append("--no-dtls")
	elif DemoNetGame.has_switch("dtls"):
		arguments.append("--dtls")


# The return button shows while the return file allows coming back; the fields then show where it goes.
func _show_return() -> void:
	var file := NetReturnFile.read(return_file if not return_file.is_empty() else NetSessionSettings.new().return_file)
	return_button.visible = file != null and file.can_return()
	if return_button.visible:
		address.text = file.address
		port.value = file.port


func _show_help() -> void:
	local_test_help.text = InputNames.format(tr(LOCAL_TEST_HELP))


func _name() -> String:
	var typed := player_name.text.strip_edges()
	return typed if not typed.is_empty() else tr(DemoNetClient.DEFAULT_NAME)


func _has_nodes() -> bool:
	return address != null and port != null and player_name != null and local_test_help != null \
			and local_test_button != null and join_button != null and host_button != null and server_button != null \
			and return_button != null and encryption_status != null and network_settings_button != null \
			and ui_root != null and prompt_overlay != null and prompt_yes_button != null and prompt_no_button != null \
			and error_overlay != null and error_message != null and error_settings_button != null \
			and error_ok_button != null


## Starts this game again in another process with [param arguments]; returns the process id. From the editor the game is
## the editor's program, which also needs the project's folder.
static func _launch(arguments: PackedStringArray) -> int:
	var all := PackedStringArray()
	if OS.has_feature("editor"):
		all.append_array(["--path", ProjectSettings.globalize_path("res://")])
	all.append_array(arguments)
	return OS.create_process(OS.get_executable_path(), all)


func _get_configuration_warnings() -> PackedStringArray:
	if not _has_nodes():
		return PackedStringArray(["Assign the fields and the buttons in the Inspector."])
	return PackedStringArray()
