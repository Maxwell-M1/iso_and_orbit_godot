class_name DemoBoot
extends Node
## The demo's first scene. With the demo's network part it starts the single game over a local session: the host scene
## ([member host_scene]) that lets nobody else in, the game and its server in one process. Without the network part, or
## when the host scene does not load, it starts the game without the network ([member game_scene]), as before.
##
## The network part is found by the host scene's file, through [method ResourceLoader.exists], which works in an
## exported game too, and by the network addon's global class [code]NetSession[/code]. This scene names no class of
## either, so the demo without them loads it just as well.

## The single game over a local session: a host scene whose root takes [code]single[/code].
@export_file("*.tscn") var host_scene := "res://gdscript/network/net_host.tscn"
## The game without the network.
@export_file("*.tscn") var game_scene := "res://gdscript/main.tscn"
## Optional first-run language prompt shown before switching into the game.
@export var language_prompt: LanguagePrompt


func _ready() -> void:
	if language_prompt != null and language_prompt.prompt_if_needed():
		language_prompt.completed.connect(_on_language_chosen, CONNECT_ONE_SHOT)
		return
	# The tree is still adding this scene: the change waits for the end of the frame.
	_start.call_deferred()


## The scene to start, made from its file: the single game when the network part is there and its scene loads, the game
## without the network otherwise. The caller owns the node.
func make_start_scene() -> Node:
	if ResourceLoader.exists(host_scene) and _has_global_class(&"NetSession"):
		var packed := load(host_scene) as PackedScene
		var host := packed.instantiate() if packed != null else null
		if host != null:
			host.set(&"single", true)
			return host
		push_warning("DemoBoot: the single game's scene %s does not load; the game starts without the network."
				% host_scene)
	return (load(game_scene) as PackedScene).instantiate()


func _start() -> void:
	get_tree().change_scene_to_node(make_start_scene())


func _on_language_chosen(_locale: String) -> void:
	_start.call_deferred()


static func _has_global_class(class_title: StringName) -> bool:
	for entry: Dictionary in ProjectSettings.get_global_class_list():
		if entry.get("class") == class_title:
			return true
	return false
