class_name DemoLostBadges
extends Node3D
## The demo's rule for players without a connection, as other players see them: the character of a player whose
## connection the server has lost stands where it was (the server gives it neutral input) with a badge over it, until
## the player comes back or its time to come back runs out. Put one in each player's game beside the [NetSession].
##
## It follows the server's table of players ([method NetSession.get_slots]): a badge stands over each object of a
## player whose slot is lost, the player's own excepted (its game shows the connection overlay). The badges live under
## this node, not under the objects: a copy of the network gets no children of the game.

## The badge over each object of a player without a connection: a scene with a [Node3D] root. Empty: no badges.
@export var badge: PackedScene
## How high over the object's origin the badge stands, m.
@export_range(0.0, 5.0, 0.05, "suffix:m") var height := 2.4

@export_group("Nodes")
## The session of the player's game.
@export var session: NetSession
## Optional camera arm whose proximity fade ([method CameraArm.get_fade]) a badge over the faded character follows.
@export var camera_arm: CameraArm

# The badges shown, by the object each stands over.
var _badges := {}
# The table of players or the objects changed: the badges are looked at again in the next frame.
var _dirty := false


func _ready() -> void:
	if session == null:
		push_warning("DemoLostBadges: no session is set; no badges are shown.")
		set_process(false)
		return
	session.slots_changed.connect(_look_again)
	session.state_changed.connect(_on_state_changed)
	var world := session.world
	world.object_spawned.connect(_look_again.unbind(1))
	world.object_despawning.connect(_look_again.unbind(2))
	world.owner_changed.connect(_look_again.unbind(2))
	_look_again()


## How many badges are shown.
func get_badge_count() -> int:
	return _badges.size()


## The badge over [param node], or null.
func get_badge(node: Node) -> Node3D:
	return _badges.get(node)


func _process(_delta: float) -> void:
	if _dirty:
		_update()
	for node: Variant in _badges:
		var shown: Node3D = _badges[node]
		var target := node as Node3D if is_instance_valid(node) else null
		shown.visible = target != null and target.is_inside_tree()
		if shown.visible:
			shown.global_position = target.global_position + Vector3.UP * height
			_apply_fade(shown, _fade_for(target))


func _fade_for(target: Node3D) -> float:
	if camera_arm == null or camera_arm.fade_target == null:
		return 0.0
	if camera_arm.fade_target == target or target.is_ancestor_of(camera_arm.fade_target):
		return camera_arm.get_fade()
	return 0.0


static func _apply_fade(root: Node3D, fade: float) -> void:
	if root is GeometryInstance3D:
		(root as GeometryInstance3D).transparency = fade
	for mesh: Node in root.find_children("*", "GeometryInstance3D", true, false):
		(mesh as GeometryInstance3D).transparency = fade


func _look_again() -> void:
	_dirty = true


func _on_state_changed(_state: NetSession.State) -> void:
	_look_again()


# Shows a badge over each object of a lost player and takes away the others.
func _update() -> void:
	_dirty = false
	var wanted := {}
	var state := session.get_state()
	var playing := state == NetSession.State.CONNECTED or state == NetSession.State.LOST \
			or state == NetSession.State.RECONNECTING
	if badge != null and playing:
		var own := session.get_slot_id()
		for slot in session.get_slots():
			if slot.state != PlayerSlot.State.LOST or slot.id == own:
				continue
			for node in session.world.get_owned(slot.id):
				if node is Node3D:
					wanted[node] = true
	for node: Variant in _badges.keys():
		if not is_instance_valid(node) or not wanted.has(node):
			(_badges[node] as Node).queue_free()
			_badges.erase(node)
	for node: Node in wanted:
		if not _badges.has(node):
			var made := badge.instantiate()
			var shown := made as Node3D
			if shown == null:
				made.free()
				push_error("DemoLostBadges: the badge scene's root is not a Node3D; no badges are shown.")
				badge = null
				return
			shown.top_level = true
			add_child(shown)
			_badges[node] = shown
