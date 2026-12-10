extends CanvasLayer
## The interface over the game: the subtitles, the stamina bar, the action prompt and the discovery banner. It keeps the
## subtitles near the lower edge, above the indicators shown there. The controls hint and the speed are a debug panel of
## their own ([DemoControlsHint]).

@onready var _subtitles: SubtitleDisplay = $Subtitles
@onready var _indicators: Array[Control] = [$StaminaBar, $ActionPrompt, $DiscoveryToast]
var _subtitle_margin: float
var _subtitle_height: float


func _ready() -> void:
	_subtitle_margin = -_subtitles.offset_bottom
	_subtitle_height = _subtitles.size.y
	for indicator in _indicators:
		indicator.item_rect_changed.connect(_place_subtitles, CONNECT_DEFERRED)
		indicator.visibility_changed.connect(_place_subtitles, CONNECT_DEFERRED)
	_subtitles.visibility_changed.connect(_place_subtitles, CONNECT_DEFERRED)
	_subtitles.minimum_size_changed.connect(_place_subtitles, CONNECT_DEFERRED)
	get_viewport().size_changed.connect(_place_subtitles, CONNECT_DEFERRED)


## Keep the caption near the lower edge, moving it above each occupied row that it reaches.
func _place_subtitles() -> void:
	if not _subtitles.is_visible_in_tree():
		return
	var height := maxf(_subtitle_height, _subtitles.get_combined_minimum_size().y)
	var panel := _subtitles.get_rect()
	panel.size.y = height
	panel.position.y = _subtitles.get_parent_area_size().y - _subtitle_margin - height
	var occupied: Array[Rect2] = []
	for indicator in _indicators:
		if indicator.is_visible_in_tree():
			occupied.append(indicator.get_rect().grow(8.0))
	occupied.sort_custom(func(a: Rect2, b: Rect2) -> bool: return a.position.y > b.position.y)
	for rect in occupied:
		if panel.intersects(rect):
			panel.position.y = rect.position.y - height
	_subtitles.position.y = panel.position.y
	_subtitles.size.y = height
