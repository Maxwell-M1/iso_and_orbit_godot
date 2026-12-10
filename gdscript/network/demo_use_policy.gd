class_name DemoUsePolicy
extends Node
## The demo's rule for using interactables over the network: a player's game never activates an [Interactable] locally
## on its replicated level, it asks the server, and the server validates and activates the interactable with the
## player's character. Put one beside the [NetLevels] of the server's game and of each player's game: both register
## [constant USE_COMMAND] before the session starts.
##
## A player's game calls [method use] where it would activate the interactable (the demo's [code]main.gd[/code] does it
## through [code]use_action[/code]): the command carries the interactable's path from its level along with the
## controlled character, right after the last input frame so the server sees the character where the client had it.
## The server finds the interactable on the character's level and validates with
## [method Interactable.get_refusal_reason] and [method Interactable.interact]: an out-of-range mismatch (predicted
## arrival ahead of the server) is ignored silently without logging a warning.

## The command a player's game sends to activate an interactable: its path relative to its level.
const USE_COMMAND := &"use"

@export_group("Nodes")
## The session whose interactables these are.
@export var session: NetSession
## The levels of the session: on the server its [member NetLevels.level_set], in a player's game its
## [member NetLevels.level_host].
@export var net_levels: NetLevels


func _ready() -> void:
	if session == null or net_levels == null:
		push_warning("DemoUsePolicy: no session or no NetLevels is set; using things over the network is off.")
		return
	session.register_command(USE_COMMAND, [TYPE_STRING], _on_use_command, true)


## A player's game: asks the server to activate [param target] with the character the player controls in range.
## Returns whether the command was sent; false outside a session, outside the current level, or when no controlled
## character passes [method Interactable.can_interact].
func use(target: Interactable) -> bool:
	if target == null or session == null or net_levels == null or net_levels.level_host == null \
			or session.get_state() not in [NetSession.State.CONNECTED, NetSession.State.LOST,
					NetSession.State.RECONNECTING]:
		return false
	var level := net_levels.level_host.get_current_level()
	if level == null or not level.is_ancestor_of(target):
		return false
	for node in session.world.get_controlled(session.get_slot_id()):
		var body := node as Node3D
		if body != null and target.can_interact(body):
			return session.send_command(USE_COMMAND, [str(level.get_path_to(target))], body) != 0
	return false


# Server: [param node], the character controlled by [param slot], asks to activate the interactable at
# [param target_path] on its level. Out-of-range mismatches (client predicted arrival slightly ahead of the server)
# return silently without a warning so the client may retry cleanly.
func _on_use_command(slot: PlayerSlot, node: Node, target_path: String) -> void:
	var level := net_levels.get_level(session.world.get_space(node))
	var target: Interactable = level.get_node_or_null(NodePath(target_path)) as Interactable if level != null else null
	if target == null or not level.is_ancestor_of(target) or not node is Node3D:
		push_warning("DemoUsePolicy: the player %s asked to use \"%s\", which is no interactable of the level of %s."
				% [slot.name, target_path, node.name])
		return
	var actor := node as Node3D
	if target.get_refusal_reason(actor) == Interactable.REASON_OUT_OF_RANGE:
		return
	target.interact(actor)
