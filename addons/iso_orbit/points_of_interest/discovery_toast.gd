class_name DiscoveryToast
extends Label
## A "Discovered: …" caption for a few seconds when the player finds a [PointOfInterest]. It finds the places
## at startup by the group [constant PointOfInterest.GROUP], and those added later too: a level loaded during the game
## ([member watch_added_places]). It announces only the places of its own 3D world ([member own_world_only]).

## How to write it: a format string with the place name. Both the string and the name are translated.
@export var text_format := "Discovered: %s"

## How long the caption stays, not counting fading in and out.
@export_range(0.5, 10.0, 0.1, "suffix:s") var show_time := 3.5

## How long it takes to fade in and to fade out.
@export_range(0.0, 2.0, 0.05, "suffix:s") var fade_time := 0.6

## Announce the places added after startup too: those of a level loaded during the game. Off: only the places there at
## startup are announced.
@export var watch_added_places := true

## Announce only the places in the 3D world this caption is shown over ([method Viewport.find_world_3d]). Where two
## worlds share one tree, such as a game's server and its player's game in one process, each then hears only its own.
## Off: the places of the whole tree. Set it before the caption enters the tree.
@export var own_world_only := true

var _tween: Tween
var _title := ""


func _ready() -> void:
	# The text is composed of two translations; it cannot be translated as a whole.
	auto_translate_mode = AUTO_TRANSLATE_MODE_DISABLED
	modulate.a = 0.0
	for place: Node in get_tree().get_nodes_in_group(PointOfInterest.GROUP):
		_watch(place as PointOfInterest)
	get_tree().node_added.connect(_on_node_added)


## Show the caption about the place [param title].
func show_discovery(title: String) -> void:
	_title = title
	_update_text()
	if _tween != null:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_property(self, "modulate:a", 1.0, fade_time)
	_tween.tween_interval(show_time)
	_tween.tween_property(self, "modulate:a", 0.0, fade_time)


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and not _title.is_empty():
		_update_text()


func _update_text() -> void:
	text = tr(text_format) % tr(_title)


func _on_node_added(node: Node) -> void:
	if watch_added_places and node is PointOfInterest:
		_watch(node)


func _watch(place: PointOfInterest) -> void:
	if own_world_only and not _in_own_world(place):
		return
	# A place that leaves the tree and comes back keeps its connection.
	var announce := _on_discovered.bind(place)
	if not place.discovered.is_connected(announce):
		place.discovered.connect(announce)


# A place watched here may have moved to another world since.
func _on_discovered(title: String, place: PointOfInterest) -> void:
	if not own_world_only or _in_own_world(place):
		show_discovery(title)


func _in_own_world(place: PointOfInterest) -> bool:
	return place.is_inside_tree() and is_inside_tree() and place.get_world_3d() == get_viewport().find_world_3d()
