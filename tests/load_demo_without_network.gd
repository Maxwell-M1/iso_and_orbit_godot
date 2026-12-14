extends SceneTree
## Runs inside a copy of the demo without its network part (tests/package_checks.gd): loads every script, scene and
## resource of the copy that the runner listed, then starts the game the way the boot scene does, lets it run, and opens
## the settings window, whose Network tab must be hidden. With the user argument "load-only" it only loads the list.

const BOOT_SCENE := "res://gdscript/boot.tscn"
const GAME_SCENE := "res://gdscript/main.tscn"
const HOST_SCENE := "res://gdscript/network/net_host.tscn"
const TABS := ^"Center/Window/Layout/Tabs"
## How many frames the game runs before the settings window opens: the level is loaded and played a little.
const RUN_FRAMES := 120

var _failures := 0


func _initialize() -> void:
	_check.call_deferred()


func _check() -> void:
	var paths := FileAccess.get_file_as_string("res://demo_resources.txt").split("\n", false)
	if paths.is_empty():
		_fail("The demo check received no resources.")
	for path: String in paths:
		var resource := ResourceLoader.load(path)
		var script := resource as GDScript
		var scene := resource as PackedScene
		if resource == null or (script != null and not script.is_abstract() and not script.can_instantiate()) \
				or (scene != null and not scene.can_instantiate()):
			_fail("Demo resource failed to load: " + path)
	if "load-only" in OS.get_cmdline_user_args():
		quit(1 if _failures else 0)
		return

	if _has_global_class(&"NetSession") or ResourceLoader.exists(HOST_SCENE):
		_fail("The copy still holds the network part.")
	# Fresh settings that are never saved: the copy has a project name of its own, so it never reads the player's.
	var settings: GameSettings = root.get_node(^"Settings")
	settings.persistent = false
	settings.reset_to_defaults()
	settings.set_value(GameSettings.LANGUAGE_CHOSEN, true)
	var boot := (load(BOOT_SCENE) as PackedScene).instantiate() as DemoBoot
	var game := boot.make_start_scene()
	boot.free()
	if game.scene_file_path != GAME_SCENE:
		_fail("The boot scene started %s instead of the game without the network." % game.scene_file_path)
	root.add_child(game)
	for frame in RUN_FRAMES:
		await process_frame

	var ui := game.get_node_or_null(^"UiRoot") as UiRoot
	var tab_hidden := false
	if ui == null:
		_fail("The game has no UiRoot.")
	else:
		ui.open(ui.settings_screen)
		for frame in 3:
			await process_frame
		var screen := ui.get_top_screen()
		var tabs := screen.get_node_or_null(TABS) as TabContainer if screen != null else null
		var network := tabs.get_node_or_null(^"Network") as Control if tabs != null else null
		if network == null:
			_fail("The settings window or its Network tab is missing.")
		else:
			tab_hidden = tabs.is_tab_hidden(tabs.get_tab_idx_from_control(network))
			if not tab_hidden:
				_fail("The settings window shows the Network tab without the network part.")
			var last := tabs.get_tab_count() - 1
			if tabs.get_tab_control(last).name != &"Updates" or tabs.is_tab_hidden(last):
				_fail("Updates must remain the last visible tab without the network part.")
		ui.close_top()
	print("Demo without the network checked: %d resources, the game %s, the Network tab hidden %s" % [
			paths.size(), game.scene_file_path, tab_hidden])
	# Sounds still playing hold playbacks in the audio server: the scene goes first, then the game quits.
	game.queue_free()
	await process_frame
	OS.delay_msec(100)
	await process_frame
	quit(1 if _failures else 0)


func _fail(message: String) -> void:
	push_error(message)
	_failures += 1


static func _has_global_class(class_title: StringName) -> bool:
	for entry: Dictionary in ProjectSettings.get_global_class_list():
		if entry.get("class") == class_title:
			return true
	return false
