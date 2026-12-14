extends SceneTree
## Start the demo and leave when the player can move. Keep this separate from level_load_probe.gd:
## preloading level or camera classes would change the order in which the game loads its scripts.


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var settings: Node = root.get_node(^"Settings")
	settings.persistent = false
	settings.reset_to_defaults()
	settings.set_value(GameSettings.LANGUAGE_CHOSEN, true)
	var first: String = ProjectSettings.get_setting("application/run/main_scene")
	if change_scene_to_file(first) != OK:
		quit(1)
		return
	await scene_changed
	# The boot scene starts either a local host or the game itself when the network package is absent.
	await scene_changed
	var client := current_scene.get_node_or_null(^"Client")
	while true:
		await process_frame
		var game: Node = client.get_game() if client != null else current_scene
		if game != null and game.levels.get_current_level() != null and game.hero.controls_enabled:
			print("level load probe: loaded %s -> %s" % [first, game.levels.get_current_level().scene_file_path])
			quit()
			return
