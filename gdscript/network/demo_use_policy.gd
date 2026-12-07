class_name DemoUsePolicy
extends Node
## The demo's rule for using things over the network: a player's game never uses a [UseZone] itself (its zones are
## parts of copies), it asks the server, and the server uses the zone with the player's character. Put one beside the
## [NetLevels] of the server's game and of each player's game: both register the command ([constant USE_COMMAND])
## before the session starts.
##
## A player's game calls [method use] where it would use the zone (the demo's [code]main.gd[/code] does it through its
## [code]use_action[/code]): the command names the zone by its path from its level and goes with the character the
## player controls in it, right after the frame of input the game made last, so the server sees the character where the
## game had it. The server finds the zone on the character's level and uses it there ([method UseZone.use]): the zone
## checks that the character may use it and stands in it, so a command from afar does nothing.

## The command a player's game sends to use a zone: the zone's path from its level.
const USE_COMMAND := &"use"

@export_group("Nodes")
## The session whose zones these are.
@export var session: NetSession
## The levels of the session: on the server its [member NetLevels.level_set], in a player's game its
## [member NetLevels.level_host].
@export var net_levels: NetLevels


func _ready() -> void:
	if session == null or net_levels == null:
		push_warning("DemoUsePolicy: no session or no NetLevels is set; using things over the network is off.")
		return
	session.register_command(USE_COMMAND, [TYPE_STRING], _on_use_command, true)


## A player's game: asks the server to use [param zone] with the character the player controls in it. Returns whether
## the command went; not while the game plays no session, for a zone outside its level, or with none of the player's
## characters in the zone.
func use(zone: UseZone) -> bool:
	if session == null or net_levels == null or net_levels.level_host == null or session.get_state() not in [
			NetSession.State.CONNECTED, NetSession.State.LOST, NetSession.State.RECONNECTING]:
		return false
	var level := net_levels.level_host.get_current_level()
	if level == null or not level.is_ancestor_of(zone):
		return false
	for node in session.world.get_controlled(session.get_slot_id()):
		var body := node as Node3D
		if body != null and zone.has_user(body):
			return session.send_command(USE_COMMAND, [str(level.get_path_to(zone))], body) != 0
	return false


# Server: [param node], the character the player of [param slot] controls, uses the zone at [param zone_path] of its
# level. One that no longer stands in the zone does nothing: the player may have walked away meanwhile.
func _on_use_command(slot: PlayerSlot, node: Node, zone_path: String) -> void:
	var level := net_levels.get_level(session.world.get_space(node))
	var zone: UseZone = level.get_node_or_null(NodePath(zone_path)) as UseZone if level != null else null
	if zone == null or not level.is_ancestor_of(zone) or not node is Node3D:
		push_warning("DemoUsePolicy: the player %s asked to use \"%s\", which is no use zone of the level of %s."
				% [slot.name, zone_path, node.name])
		return
	zone.use(node as Node3D)
