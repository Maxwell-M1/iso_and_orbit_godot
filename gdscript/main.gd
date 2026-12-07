@tool
extends Node3D
## The demo game: puts the levels ([LevelHost]), the hero ([PlayableHero]) and the interface together. The hero starts
## at the spawn point of the start level; nearby actions share one offer ([ActionPrompt]), and the
## loading screen covers the change of the level. The places found are remembered for the session: a level loaded again
## does not announce them anew.

@export var levels: LevelHost:
	set(value):
		levels = value
		update_configuration_warnings()
@export var hero: PlayableHero:
	set(value):
		hero = value
		update_configuration_warnings()
## The interface over the game: hidden while the level changes, so that the loading screen takes the frame without it.
@export var hud: CanvasLayer:
	set(value):
		hud = value
		update_configuration_warnings()
## The single offer shared by portals and usable objects, with the most recently entered area first.
@export var action_prompt: ActionPrompt:
	set(value):
		action_prompt = value
		update_configuration_warnings()
## Where the lines of the characters in a level are shown ([signal PatrolActor.speech_requested]).
@export var subtitles: SubtitleDisplay:
	set(value):
		subtitles = value
		update_configuration_warnings()

## What using a zone the player confirmed does: the one place where the player's "use" becomes an action. Empty: the
## hero uses the zone at once ([method UseZone.use]). A game over the network sets its own, which asks the server
## ([DemoUsePolicy]).
var use_action := Callable()
## Whether the game puts the hero at the spawn point of each new level. Off when something else places it: over the
## network the server does.
var places_hero := true

# The places found in this session: the scene file of the level and the path of the place in it.
var _found_places := {}
# The areas the hero can use, with the most recently entered one at the end.
var _offers_here: Array[Node] = []


func _ready() -> void:
	if Engine.is_editor_hint():
		return
	levels.portal_entered.connect(_on_portal_entered)
	levels.portal_exited.connect(_on_portal_exited)
	levels.level_change_started.connect(_on_level_change_started)
	levels.level_loaded.connect(_on_level_loaded)
	levels.level_change_finished.connect(_on_level_change_finished)
	levels.level_change_failed.connect(_on_level_change_failed)
	action_prompt.confirmed.connect(_on_action_confirmed)
	get_tree().node_added.connect(_on_node_added)
	if levels.loading_screen != null:
		# The tips name the keys bound now.
		levels.loading_screen.tip_format = InputNames.format
		levels.loading_screen.add_to_group(ActionTexts.GROUP)
	var level := levels.get_current_level()
	if level == null:
		return
	_watch_places(level)
	_watch_patrols(level)
	_watch_uses(level)
	var spawn := levels.find_spawn_point(&"default", level)
	if spawn != null:
		# At the start the camera keeps the angle it is set up with (OrbitCameraRig.start_yaw).
		hero.place_at(spawn, false)


func _on_portal_entered(portal: LevelPortal) -> void:
	if portal.auto_travel:
		return
	_add_offer(portal)


func _on_portal_exited(portal: LevelPortal) -> void:
	_remove_offer(portal)


func _on_action_confirmed(source: Node) -> void:
	if not hero.controls_enabled or levels.is_changing() or not _can_use(source):
		return
	if source is LevelPortal:
		(source as LevelPortal).travel()
	elif source is UseZone and use_action.is_valid():
		use_action.call(source)
	elif source is UseZone:
		(source as UseZone).use(hero.character)


func _on_level_change_started(_path: String) -> void:
	action_prompt.dismiss()
	subtitles.clear()
	hud.visible = false
	hero.controls_enabled = false


func _on_level_loaded(level: Node3D, spawn: Node3D) -> void:
	# The portals of the old level are gone; those of the new one report the hero if it arrives in one.
	_offers_here.clear()
	_watch_places(level)
	_watch_patrols(level)
	_watch_uses(level)
	if places_hero:
		hero.place_at(spawn)
	hud.visible = true


func _on_level_change_finished(_level: Node3D) -> void:
	hero.controls_enabled = true
	_offer_here()


func _on_level_change_failed(_path: String, _error: Error) -> void:
	hud.visible = true
	hero.controls_enabled = true
	# The hero still stands at the portal: the offer comes back.
	_offer_here()


## Offer the most recently entered area that the hero can still use.
func _offer_here() -> void:
	if levels.is_changing():
		return
	for index in range(_offers_here.size() - 1, -1, -1):
		var candidate: Variant = _offers_here[index]
		if not is_instance_valid(candidate) or not _can_use(candidate):
			_offers_here.remove_at(index)
			continue
		if candidate is LevelPortal:
			action_prompt.show_for(candidate, "Teleport to %s", [candidate.title])
		else:
			action_prompt.show_for(candidate, candidate.text)
		return
	action_prompt.dismiss()


func _can_use(source: Node) -> bool:
	if not is_instance_valid(source):
		return false
	if source is LevelPortal:
		var portal := source as LevelPortal
		return not portal.auto_travel and portal.is_traveller(hero.character) and portal.has_body(hero.character)
	return source is UseZone and (source as UseZone).has_user(hero.character)


func _add_offer(source: Node) -> void:
	_offers_here.erase(source)
	_offers_here.append(source)
	_offer_here()


func _remove_offer(source: Node) -> void:
	_offers_here.erase(source)
	action_prompt.hide_for(source)
	_offer_here()


func _watch_uses(level: Node3D) -> void:
	for zone: UseZone in get_tree().get_nodes_in_group(UseZone.GROUP):
		if level.is_ancestor_of(zone):
			_watch_use(zone)


func _on_node_added(node: Node) -> void:
	if node is UseZone:
		_watch_added_use.call_deferred(node)


func _watch_added_use(node: Variant) -> void:
	if not is_instance_valid(node) or not node is UseZone:
		return
	var level := levels.get_current_level()
	if level != null and level.is_ancestor_of(node):
		_watch_use(node as UseZone)


func _watch_use(zone: UseZone) -> void:
	var entered := _on_use_entered.bind(zone)
	if zone.user_entered.is_connected(entered):
		return
	zone.user_entered.connect(entered)
	zone.user_exited.connect(_on_use_exited.bind(zone))
	zone.tree_exiting.connect(_remove_offer.bind(zone))
	if zone.has_user(hero.character):
		_add_offer(zone)


func _on_use_entered(body: Node3D, zone: UseZone) -> void:
	if body == hero.character:
		_add_offer(zone)


func _on_use_exited(body: Node3D, zone: UseZone) -> void:
	if body == hero.character:
		_remove_offer(zone)


## The places of [param level] found before count as found; the others are remembered when they are found.
func _watch_places(level: Node3D) -> void:
	for node in get_tree().get_nodes_in_group(PointOfInterest.GROUP):
		var place := node as PointOfInterest
		if not level.is_ancestor_of(place):
			continue
		var key := "%s:%s" % [level.scene_file_path, level.get_path_to(place)]
		if _found_places.has(key):
			place.mark_discovered()
		else:
			place.discovered.connect(_on_place_discovered.bind(key), CONNECT_ONE_SHOT)


func _on_place_discovered(_title: String, key: String) -> void:
	_found_places[key] = true


## What the characters of [param level] say is shown in the subtitles.
func _watch_patrols(level: Node3D) -> void:
	for actor: PatrolActor in get_tree().get_nodes_in_group(PatrolActor.GROUP):
		if level.is_ancestor_of(actor) and not actor.speech_requested.is_connected(subtitles.show_line):
			actor.speech_requested.connect(subtitles.show_line)


func _get_configuration_warnings() -> PackedStringArray:
	var warnings := PackedStringArray()
	if levels == null:
		warnings.append("Assign Levels in the Inspector.")
	if hero == null:
		warnings.append("Assign Hero in the Inspector.")
	if hud == null:
		warnings.append("Assign Hud in the Inspector.")
	if action_prompt == null:
		warnings.append("Assign Action Prompt in the Inspector.")
	if subtitles == null:
		warnings.append("Assign Subtitles in the Inspector.")
	return warnings
