class_name DemoNetDebugPanel
extends CanvasLayer
## The network demo's debug panels: what the network does now, from the sessions' debug facts
## ([method NetSession.get_debug_facts]) and their logs ([method NetSession.get_debug_log]), laid out by the
## layouts of [member player_panel] and [member server_panel]. Both panels read this node: their layouts' paths start
## with [code]session/[/code] or [code]server_session/[/code]. A player's game shows its own connection, its copies
## and its predictions; a server, and a host's game, the table of its players. Hidden at first: [constant TOGGLE_ACTION]
## (F3) shows and hides them, and [code]--net-debug[/code] on the command line shows them from the start. Their text
## is numbers and short fixed labels, and is not translated.
## [br][br]
## The panels stand in a dock of this scene ([DebugPanelDock]); a player's game moves them into the dock of its game
## ([method move_panels_to]), so that they stand apart from the game's own panels. Shown or hidden, this layer
## shows or hides them wherever they stand.

## The input action that shows and hides the panels.
const TOGGLE_ACTION := &"toggle_net_debug"
## The command line switch (after [code]--[/code]) that shows the panels from the start.
const SWITCH := "net-debug"

## The session of the player's game whose connection the panel shows; null for none (a dedicated server).
@export var session: NetSession:
	set(value):
		session = value
		_show_panels()
## The serving session whose players the panel lists; null for none (a game that joined another computer).
@export var server_session: NetSession:
	set(value):
		server_session = value
		_show_panels()
## The panel that shows [member session]; its source is this node.
@export var player_panel: DebugPanel
## The panel that shows [member server_session]; its source is this node.
@export var server_panel: DebugPanel

## Whether the panels show at all. A host turns its server's own panels off: its game's panels list the players. Set
## before the panels are ready.
var enabled := true


func _ready() -> void:
	# The panels go on while a host's game holds the pause.
	process_mode = Node.PROCESS_MODE_ALWAYS
	visibility_changed.connect(_show_panels)
	visible = enabled and DemoNetGame.has_switch(SWITCH)
	_show_panels()


## Moves the panels into [param dock], where they stand with the other panels of a game; they keep their corners.
func move_panels_to(dock: DebugPanelDock) -> void:
	for panel: DebugPanel in [player_panel, server_panel]:
		if panel != null and panel.get_parent() != dock:
			panel.reparent(dock, false)
	_show_panels()


func _unhandled_input(event: InputEvent) -> void:
	if enabled and InputMap.has_action(TOGGLE_ACTION) and event.is_action_pressed(TOGGLE_ACTION):
		visible = not visible
		get_viewport().set_input_as_handled()


# Shows the panels whose session there is while this layer is shown, also those moved into another dock.
func _show_panels() -> void:
	if not is_node_ready():
		return
	if player_panel != null:
		player_panel.visible = visible and session != null
	if server_panel != null:
		server_panel.visible = visible and server_session != null
