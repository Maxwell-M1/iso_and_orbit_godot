class_name DemoNetGame
extends RefCounted
## What the server and the players' games of the network demo share, so that both sides always agree: the kind of the
## players' heroes, the schemas of the objects that lie in the levels, the version, and the options of the launcher and
## the command line. A session set up by [method setup] on each side starts with one hash of them, and a game of another
## version is refused ([constant NetSession.CloseReason.VERSION]).
##
## The players' heroes are of the kind [constant HERO]: the base character scene, with the player's choices from the
## settings window (jumping and its height, sprinting and its limits, the look). A patrol of a level ([PatrolActor])
## walks on the server and is a copy in the players' games; a lever and a brazier share whether they are on, a boat how
## far along its route it has sailed. None of them has network code: their schemas name what the network carries.

## The version of the network demo; a change of what the two sides share raises it.
const VERSION := 1
## The port a server listens on by default.
const DEFAULT_PORT := 7777
## The kind of the players' heroes.
const HERO := &"hero"
## The scene of the players' heroes on every side: the base character scene, which an AI could drive just as well.
const HERO_SCENE := preload("res://gdscript/player/player.tscn")
## The event of a patrol's line of speech: the speaker's name and the line, both untranslated.
const SPEECH := &"speech"
## The player's choices for its hero, set in the settings window: its game sets them on its hero as without the
## network, and the server runs the hero with them. The look and the hover are seen by everyone, the rest only by the
## player's game.
const CHOICES := {
	^":can_jump": NetProperty.Audience.OWNER,
	^":jump_height": NetProperty.Audience.OWNER,
	^":can_sprint": NetProperty.Audience.OWNER,
	^":sprint_tires": NetProperty.Audience.OWNER,
	^":sprint_duration": NetProperty.Audience.OWNER,
	^"LedgeGuard:enabled": NetProperty.Audience.OWNER,
	^"NavigationMover:settings:sprint_speed_multiplier": NetProperty.Audience.OWNER,
	^"NavigationMover:settings:backward_speed_multiplier": NetProperty.Audience.OWNER,
	^"Visual/Hover:enabled": NetProperty.Audience.ALL,
	^"Appearance:look": NetProperty.Audience.ALL,
}

## Options the launcher gives before it changes the scene; they come before those of the command line
## ([method get_option]).
static var options := {}


## Sets [param session] up for the network demo: the kind of the heroes, the schemas of the levels' objects and the
## version. Call it on the server and in each player's game before the session starts.
static func setup(session: NetSession) -> void:
	session.kinds = NetKinds.new().add(HERO, HERO_SCENE, _hero_schema())
	session.schemas = make_schemas()
	session.game_hash = VERSION


## The schemas of the objects that lie in the demo's levels, by their scripts.
static func make_schemas() -> NetSchemaRegistry:
	var patrol := NetSchema.new()
	var codec := GroundCharacterNetCodec.new()
	codec.character = ^"Character"
	patrol.codec = codec
	# The copies walk as the server's patrol does: its controller stays on the server.
	patrol.server_only = [^"Character/PatrolController"]
	patrol.properties.append(NetProperty.of(^":look_offset", NetProperty.Display.HOLD))
	var boat := NetSchema.of([])
	var progress := NetProperty.of(^":progress", NetProperty.Display.LINEAR)
	progress.period_method = &"get_route_length"
	boat.properties.append(progress)
	boat.server_only = [^"Sailing"]
	return NetSchemaRegistry.new() \
			.add_script(PatrolActor, patrol) \
			.add_script(DemoLever, NetSchema.of([^":on"])) \
			.add_script(DemoBrazier, NetSchema.of([^":lit"])) \
			.add_script(DemoBoat, boat)


## The option [param option] of the launcher or of the command line after [code]--[/code]
## ([code]--port 7777 --connect 192.168.0.5[/code]); [param default] if there is none.
static func get_option(option: String, default := "") -> String:
	if options.has(option):
		return str(options[option])
	var arguments := OS.get_cmdline_user_args()
	var index := arguments.find("--" + option)
	if index >= 0 and index + 1 < arguments.size():
		return arguments[index + 1]
	return default


## Whether the launcher or the command line after [code]--[/code] has the switch [param option]
## ([code]--local-test[/code]).
static func has_switch(option: String) -> bool:
	return options.has(option) or OS.get_cmdline_user_args().has("--" + option)


## Hides a status line, [param line], with the panel and the layer it is drawn on.
static func hide_status(line: CanvasItem) -> void:
	var node: Node = line
	while node != null and not node is CanvasLayer:
		node = node.get_parent()
	if node != null:
		(node as CanvasLayer).visible = false


# The players' heroes: the adapter's codec and input, and the player's choices.
static func _hero_schema() -> NetSchema:
	var hero := NetSchema.new()
	hero.codec = GroundCharacterNetCodec.new()
	hero.input = GroundCharacterNetInput.new()
	for path: NodePath in CHOICES:
		var choice := NetProperty.of(path, NetProperty.Display.HOLD, CHOICES[path])
		choice.choice = true
		hero.properties.append(choice)
	return hero
