@tool
extends Node3D
## The demo game: puts the levels ([LevelHost]), the hero ([PlayableHero]) and the interface together. The hero starts
## at the spawn point of the start level; nearby actions share one offer ([ActionPrompt]), and the loading screen covers
## the change of the level. A hero who takes a portal dissolves into light first ([member hero_dissolve]), and the level
## changes once it is gone. The places found are remembered for the session: a level loaded again does not announce them
## anew.

## The hero starts to leave by a portal ([param leaving] true), or it stays after all or has arrived (false): see
## [method is_hero_leaving].
signal hero_leaving_changed(leaving: bool)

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
## Optional shortcut back to the hero when the camera stays where the player dragged it.
@export var recenter_button: Button
## Optional controller for the fixed pointer during camera pan. Clear the path to use mouse capture alone.
@export_node_path("CursorController") var cursor_controller_path := ^"CursorController":
	set(value):
		cursor_controller_path = value
		update_configuration_warnings()
## The single offer shared by portals and usable objects, selected by priority and horizontal distance to the hero.
@export var action_prompt: ActionPrompt:
	set(value):
		action_prompt = value
		update_configuration_warnings()
## Where the lines of the characters in a level are shown ([signal PatrolActor.speech_requested]).
@export var subtitles: SubtitleDisplay:
	set(value):
		subtitles = value
		update_configuration_warnings()
## Where the debug panels of the game stand, apart from one another; a game over the network puts its own panels
## there too. It stays on screen while the level changes.
@export var debug_panels: DebugPanelDock
## Dissolves the hero who takes a portal; the portal travels once the hero is gone. Empty: the portal travels at once.
@export var hero_dissolve: DemoHeroDissolve
## How long the hero, gone by a portal, waits for the change of the level before it comes back where it stood. A host
## that leaves the portals to the game ([member LevelHost.portals_change_level] off) may never answer: over the network
## the server's word can be lost with the connection. Long enough for a server that loads the level first.
@export_range(1.0, 120.0, 0.5, "suffix:s") var travel_answer_wait := 20.0

## What activating an interactable the player confirmed does: the one place where interaction becomes an action.
## Empty: the hero activates the interactable directly ([method Interactable.interact]). A game over the network sets
## its own, which asks the server ([DemoUsePolicy]).
var use_action := Callable()
## What else the controls need, beside a level that stays and a hero who does not leave ([method update_controls]):
## returns whether the player may drive the hero now. A game over the network takes them away while a window is open or
## the camera follows another player. Empty: nothing else.
var controls_rule := Callable()
## Whether the game puts the hero at the spawn point of each new level. Off when something else places it: over the
## network the server does.
var places_hero := true

# The places found in this session: the scene file of the level and the path of the place in it.
var _found_places := {}
# The areas and interactables the hero can use, with the most recently entered one at the end.
var _offers_here: Array[Node] = []
var _ui_root: UiRoot
var _highlight_nearby := true
var _nearby_highlighted: Interactable
# The portal the hero leaves by while it dissolves; null otherwise.
var _leaving_portal: LevelPortal
# The hero has dissolved and its portal has asked to travel: the hero waits, hidden, for the level to change.
var _hero_gone := false
# Runs while the hero waits for the change of the level ([member travel_answer_wait]).
var _answer_wait: Timer

const _PROMPT_HIGHLIGHT_SOURCE := &"prompt"


func _ready() -> void:
	if Engine.is_editor_hint():
		set_physics_process(false)
		return
	set_physics_process(false)
	_ui_root = get_node_or_null(^"UiRoot") as UiRoot
	hero.cursor_controller = get_node_or_null(cursor_controller_path) as CursorController
	hero.interaction_suppress_check = _is_interaction_suppressed
	if recenter_button != null:
		recenter_button.pressed.connect(hero.camera_rig.recenter)
		hero.camera_rig.pan_changed.connect(_sync_recenter_button)
		_sync_recenter_button()
	if hero.click_to_interact != null:
		hero.click_to_interact.interact_action = _on_interact_requested
	levels.portal_entered.connect(_on_portal_entered)
	levels.portal_exited.connect(_on_portal_exited)
	levels.level_change_started.connect(_on_level_change_started)
	levels.level_loaded.connect(_on_level_loaded)
	levels.level_change_finished.connect(_on_level_change_finished)
	levels.level_change_failed.connect(_on_level_stayed.unbind(2))
	levels.level_change_cancelled.connect(_on_level_stayed.unbind(1))
	if hero_dissolve != null:
		hero_dissolve.dissolved.connect(_on_hero_dissolved)
	_answer_wait = Timer.new()
	_answer_wait.name = &"TravelAnswerWait"
	_answer_wait.one_shot = true
	_answer_wait.timeout.connect(_on_answer_overdue)
	add_child(_answer_wait, false, INTERNAL_MODE_BACK)
	action_prompt.confirmed.connect(_on_action_confirmed)
	action_prompt.visibility_changed.connect(_sync_nearby_highlight)
	get_tree().node_added.connect(_on_node_added)
	if levels.loading_screen != null:
		# The tips name the keys bound now.
		levels.loading_screen.tip_format = InputNames.format
		levels.loading_screen.add_to_group(ActionTexts.GROUP)
	var level := levels.get_current_level()
	if level == null:
		return
	_set_pan_bounds(level)
	_watch_places(level)
	_watch_patrols(level)
	_watch_interactables(level)
	var spawn := levels.find_spawn_point(&"default", level)
	if spawn != null:
		# At the start the camera keeps the angle it is set up with (OrbitCameraRig.start_yaw).
		hero.place_at(spawn, false)


func _sync_recenter_button() -> void:
	if recenter_button != null:
		recenter_button.visible = hero.controls_enabled and hero.camera_rig.can_recenter()


# Each level marks its own ground shape. A different level may omit the extra limit.
func _set_pan_bounds(level: Node3D) -> void:
	hero.camera_rig.pan_bounds = null
	for node in get_tree().get_nodes_in_group(&"camera_pan_bounds"):
		if node is CollisionShape3D and level.is_ancestor_of(node):
			hero.camera_rig.pan_bounds = node
			break


func _on_portal_entered(portal: LevelPortal) -> void:
	if portal.auto_travel:
		return
	_add_offer(portal)


func _on_portal_exited(portal: LevelPortal) -> void:
	_remove_offer(portal)


func _on_action_confirmed(source: Node) -> void:
	if not action_prompt.enabled or not hero.controls_enabled or levels.is_changing() or not _can_use(source):
		return
	if source is LevelPortal:
		take_portal(source as LevelPortal)
	elif source is Interactable:
		_activate_interactable(source as Interactable, hero.character)


func _on_interact_requested(target: Interactable, actor: Node3D) -> void:
	if not hero.controls_enabled or levels.is_changing() or not target.can_interact(actor):
		return
	if target.proximity_area is LevelPortal:
		var portal := target.proximity_area as LevelPortal
		if _can_use(portal):
			take_portal(portal)
	elif target.get_parent() is LevelPortal:
		var parent_portal := target.get_parent() as LevelPortal
		if _can_use(parent_portal):
			take_portal(parent_portal)
	else:
		_activate_interactable(target, actor)


func _activate_interactable(target: Interactable, actor: Node3D) -> void:
	if use_action.is_valid():
		use_action.call(target)
	else:
		target.interact(actor)


func _is_interaction_suppressed() -> bool:
	return levels.is_changing() or is_hero_leaving() or (_ui_root != null and _ui_root.has_open_screens())


## Whether the hero leaves by a portal: it dissolves, or it has dissolved and waits, hidden, for the level to change.
## The controls are off and nothing is offered meanwhile.
func is_hero_leaving() -> bool:
	return _leaving_portal != null or _hero_gone


## Brings the hero back, whole and in control, when its travel does not take it to another level: a game over the
## network calls it when the server says the hero stays on its level ([constant DemoTravelPolicy.STAYS_ON_LEVEL]).
## Nothing happens while the hero is not leaving.
func cancel_hero_leaving() -> void:
	if not is_hero_leaving():
		return
	_end_leaving()
	update_controls()
	_offer_here()


## Gives the hero the controls when nothing takes them away: the level does not change, the hero does not leave by a
## portal, and [member controls_rule] allows them. The only place that sets them: every change of these calls it, and
## a game with a rule of its own calls it when its part changes.
func update_controls() -> void:
	hero.controls_enabled = not levels.is_changing() and not is_hero_leaving() \
			and (not controls_rule.is_valid() or controls_rule.call() == true)
	_sync_recenter_button()


## The hero takes [param portal], a portal of the level it stands in and may use (the action prompt and a click check
## so before they call this): it dissolves ([member hero_dissolve]) with the controls off, and then the portal travels
## if the hero still stands in it. A second request meanwhile does nothing.
func take_portal(portal: LevelPortal) -> void:
	if hero_dissolve == null:
		portal.travel()
		return
	if is_hero_leaving():
		return
	_leaving_portal = portal
	update_controls()
	hero.mover.stop()
	action_prompt.dismiss()
	_sync_nearby_highlight()
	hero_dissolve.play(hero.character.visual)
	hero_leaving_changed.emit(true)


func _on_hero_dissolved() -> void:
	if _leaving_portal == null:
		return
	var portal: LevelPortal = _leaving_portal if is_instance_valid(_leaving_portal) else null
	_leaving_portal = null
	_hero_gone = true
	# A change that has started meanwhile (over the network the others' travel takes everyone along) brings the hero
	# back on the new level.
	if levels.is_changing():
		return
	if portal == null or not _can_use(portal):
		cancel_hero_leaving()
		return
	portal.travel()
	# A host that changes the level itself has started the change now, or has refused it; one that leaves the portals
	# to the game (over the network the server decides) waits for the change or a refusal, but not for ever.
	if levels.is_changing():
		return
	if levels.portals_change_level:
		cancel_hero_leaving()
	else:
		_answer_wait.start(travel_answer_wait)


# No change of the level has come for the hero gone by a portal: it comes back where it stood.
func _on_answer_overdue() -> void:
	if _hero_gone and not levels.is_changing():
		cancel_hero_leaving()


# The hero is whole and visible again, and no longer leaves.
func _end_leaving() -> void:
	var was_leaving := is_hero_leaving()
	_leaving_portal = null
	_hero_gone = false
	if _answer_wait != null:
		_answer_wait.stop()
	if hero_dissolve != null:
		hero_dissolve.restore()
	if was_leaving:
		hero_leaving_changed.emit(false)


func _on_level_change_started(_path: String) -> void:
	_clear_nearby_highlight()
	action_prompt.dismiss()
	subtitles.clear()
	hud.visible = false
	update_controls()


func _on_level_loaded(level: Node3D, spawn: Node3D) -> void:
	_set_pan_bounds(level)
	# The portals of the old level are gone; those of the new one report the hero if it arrives in one.
	_clear_nearby_highlight()
	_offers_here.clear()
	_watch_places(level)
	_watch_patrols(level)
	_watch_interactables(level)
	# A hero who left by a portal arrives whole, behind the loading screen.
	_end_leaving()
	if places_hero:
		hero.place_at(spawn)
	hud.visible = true


func _on_level_change_finished(_level: Node3D) -> void:
	update_controls()
	_offer_here()


# The change has failed or has been called off: the hero is whole where it stood, or where the new level put it, with
# the interface, the controls and the offer back.
func _on_level_stayed() -> void:
	_end_leaving()
	hud.visible = true
	update_controls()
	_offer_here()


func _physics_process(_delta: float) -> void:
	if Engine.is_editor_hint() or _offers_here.size() <= 1:
		set_physics_process(false)
		return
	_offer_here()


## Offer the best usable area: higher priority first, then closest to the hero (with hysteresis and facing tie-break).
func _offer_here() -> void:
	# Without the hero in the world (the game closing, the scene changing) there is nothing to offer; nor while it
	# leaves by a portal.
	if levels.is_changing() or is_hero_leaving() or not _hero_in_world():
		return
	for index in range(_offers_here.size() - 1, -1, -1):
		var candidate: Variant = _offers_here[index]
		if not is_instance_valid(candidate) or not _can_use(candidate):
			_offers_here.remove_at(index)
	set_physics_process(_offers_here.size() > 1)
	var chosen := _pick_best_offer()
	if chosen == null:
		action_prompt.dismiss()
		_sync_nearby_highlight()
		return
	if action_prompt.get_offer() != chosen:
		if chosen is LevelPortal:
			action_prompt.show_for(chosen, "Teleport to %s", [(chosen as LevelPortal).title])
		else:
			action_prompt.show_for(chosen, (chosen as Interactable).prompt_text)
	_sync_nearby_highlight()


func _pick_best_offer() -> Node:
	var anchors := PackedVector3Array()
	var priorities := PackedInt32Array()
	for offer in _offers_here:
		var item := _interactable_for_offer(offer)
		anchors.append((offer as Interactable).get_range_anchor() if offer is Interactable
				else (offer as Node3D).global_position)
		priorities.append(item.priority if item != null else 0)
	var chosen := Interactable.pick_nearby(anchors, priorities, hero.character.global_position, _hero_forward(),
			_offers_here.find(action_prompt.get_offer()))
	return _offers_here[chosen] if chosen >= 0 else null


# Whether the hero stands in the world: its character and the model the offers read are in the tree. A character that
# leaves the tree takes its children out first, and only then do the areas it stands in hear it go.
func _hero_in_world() -> bool:
	var character := hero.character if hero != null else null
	return character != null and character.is_inside_tree() \
			and (character.visual == null or character.visual.is_inside_tree())


func _hero_forward() -> Vector3:
	if hero == null or hero.character == null:
		return Vector3.ZERO
	if hero.character.visual != null:
		return -hero.character.visual.global_basis.z
	return -hero.character.global_basis.z


## Enables or disables highlighting the currently offered nearby object for key interaction.
func set_highlight_nearby(enabled: bool) -> void:
	if _highlight_nearby == enabled:
		return
	_highlight_nearby = enabled
	_sync_nearby_highlight()


## Whether highlighting the currently offered nearby object for key interaction is enabled.
func is_highlight_nearby_enabled() -> bool:
	return _highlight_nearby


func _sync_nearby_highlight() -> void:
	var desired: Interactable = null
	if _highlight_nearby and is_instance_valid(action_prompt) and action_prompt.enabled \
			and action_prompt.visible and not levels.is_changing():
		desired = _interactable_for_offer(action_prompt.get_offer())
	if desired == _nearby_highlighted:
		return
	_clear_nearby_highlight()
	_nearby_highlighted = desired
	if _nearby_highlighted != null:
		var fallback: Material = hero.interactable_pointer.default_highlight_material \
				if hero != null and hero.interactable_pointer != null else null
		_nearby_highlighted.set_highlight_source(_PROMPT_HIGHLIGHT_SOURCE, true, fallback)


func _clear_nearby_highlight() -> void:
	if is_instance_valid(_nearby_highlighted):
		_nearby_highlighted.set_highlight_source(_PROMPT_HIGHLIGHT_SOURCE, false)
	_nearby_highlighted = null


static func _interactable_for_offer(offer: Node) -> Interactable:
	if not is_instance_valid(offer):
		return null
	if offer is Interactable:
		return offer as Interactable
	for child in offer.get_children():
		if child is Interactable:
			return child as Interactable
	return null


func _can_use(source: Node) -> bool:
	if not is_instance_valid(source) or not source.is_inside_tree():
		return false
	if source is LevelPortal:
		var portal := source as LevelPortal
		return not portal.auto_travel and portal.is_traveller(hero.character) and portal.has_body(hero.character)
	return source is Interactable and (source as Interactable).can_interact(hero.character)


func _add_offer(source: Node) -> void:
	_offers_here.erase(source)
	_offers_here.append(source)
	_offer_here()


func _remove_offer(source: Node) -> void:
	_offers_here.erase(source)
	action_prompt.hide_for(source)
	_offer_here()


func _watch_interactables(level: Node3D) -> void:
	for node in get_tree().get_nodes_in_group(Interactable.GROUP):
		var item := node as Interactable
		if item != null and level.is_ancestor_of(item):
			_watch_interactable(item)


func _on_node_added(node: Node) -> void:
	if node is Interactable:
		_watch_added_interactable.call_deferred(node)


func _watch_added_interactable(node: Variant) -> void:
	if not is_instance_valid(node) or not node is Interactable:
		return
	var level := levels.get_current_level()
	if level != null and level.is_ancestor_of(node):
		_watch_interactable(node as Interactable)


func _watch_interactable(item: Interactable) -> void:
	if not item.track_proximity:
		return
	var entered := _on_interactable_entered.bind(item)
	if item.actor_entered_range.is_connected(entered):
		return
	item.actor_entered_range.connect(entered)
	item.actor_exited_range.connect(_on_interactable_exited.bind(item))
	item.tree_exiting.connect(_remove_offer.bind(item))
	if item.can_interact(hero.character):
		_add_offer(item)


func _on_interactable_entered(body: Node3D, item: Interactable) -> void:
	if body == hero.character:
		_add_offer(item)


func _on_interactable_exited(body: Node3D, item: Interactable) -> void:
	if body == hero.character:
		_remove_offer(item)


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
	if not cursor_controller_path.is_empty() and not get_node_or_null(cursor_controller_path) is CursorController:
		warnings.append("Assign a CursorController or clear Cursor Controller Path.")
	if action_prompt == null:
		warnings.append("Assign Action Prompt in the Inspector.")
	if subtitles == null:
		warnings.append("Assign Subtitles in the Inspector.")
	return warnings
