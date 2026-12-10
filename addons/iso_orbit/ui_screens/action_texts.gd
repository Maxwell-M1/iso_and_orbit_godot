class_name ActionTexts
extends Node
## Names the bound keys in the texts of the controls under [member root]: a text written with tokens such as
## [code]{sprint} — run faster[/code] shows [code]Shift — run faster[/code], or whatever key the action has now
## ([method InputNames.format] tells the tokens). The texts stay translatable: the translation keeps the tokens, and
## the names are put in after it.
##
## At the start it takes over each control whose [code]text[/code], [code]tooltip_text[/code] or, in an
## [OptionButton], item text holds a token, in the source text or in its translation: it keeps these texts as templates
## and sets them itself, translated as the control translates its texts ([method Node.atr]) and with the names put in.
## It sets them again when the language or the keyboard layout changes and on [method refresh]. The control keeps its
## own translation: its script can still use [method Object.tr], and the text it is given, with the names in, matches no
## message of the translation (if it does, a warning names the control). Controls without tokens stay as they are. A
## control that has translation disabled keeps its literal template, but the key names are localized.
## A control whose text a script sets belongs in [constant IGNORE_GROUP]: a refresh would put the template back.
## The editable text of [LineEdit] and [TextEdit] stays with the user; their tooltips can still contain tokens and
## their static placeholders remain translatable.
##
## After the keys change ([method InputMap.action_erase_events] and the like), refresh all of them:
## [code]get_tree().call_group(ActionTexts.GROUP, &"refresh")[/code].

## Nodes that refresh texts containing input bindings. Custom text controls can join it and implement refresh().
const GROUP := &"action_texts"

## Controls left as they are, with their descendants: texts that a script writes. Such a script names the keys itself
## ([code]InputNames.format(tr(text))[/code]) and joins [constant GROUP] to be refreshed. Put a control in this group
## before the node first sees it, in the scene or before adding it.
const IGNORE_GROUP := &"action_texts_ignore"

const _TEMPLATES := &"_action_texts_templates"

# How often to look whether the player has switched the keyboard layout, in milliseconds: the engine does not report it,
# and the keys bound by their place are named by the layout.
const _LAYOUT_CHECK_MSEC := 500

## The node whose subtree holds the texts; empty: the parent.
@export var root: Node

static var _token: RegEx

# The keyboard layout the texts were set for; -1 in a run without a window.
var _layout := -1
var _layout_check_at := 0


func _init() -> void:
	# The texts of a paused game's windows follow the layout too.
	process_mode = Node.PROCESS_MODE_ALWAYS


func _ready() -> void:
	add_to_group(GROUP)
	set_process(DisplayServer.get_name() != "headless")
	refresh()


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		refresh()


func _process(_delta: float) -> void:
	var now := Time.get_ticks_msec()
	if now < _layout_check_at:
		return
	_layout_check_at = now + _LAYOUT_CHECK_MSEC
	if _get_layout() != _layout:
		# The other members of the group name the keys by the layout too.
		get_tree().call_group(GROUP, &"refresh")


## Set the texts again, with the keys bound now and in the current language. Controls added since then with tokens are
## taken over too.
func refresh() -> void:
	_layout = _get_layout()
	var start := root if root != null else get_parent()
	if start != null:
		_refresh(start)


## The templates of a control taken over, by property: [code]text[/code], [code]tooltip_text[/code] and, for an
## [OptionButton], [code]items[/code] (an array), and [code]placeholder_text[/code] for editable controls; empty for any
## other node. For tools that read the source texts, such as a check that every text is translated.
static func get_templates(node: Node) -> Dictionary:
	return node.get_meta(_TEMPLATES, {})


func _refresh(node: Node) -> void:
	if node.is_in_group(IGNORE_GROUP):
		return
	var control := node as Control
	if control != null:
		if not control.has_meta(_TEMPLATES):
			_take_over(control)
		if control.has_meta(_TEMPLATES):
			_apply(control, get_templates(control))
	for child in node.get_children():
		_refresh(child)


static func _take_over(control: Control) -> void:
	var templates := {}
	var button := control as OptionButton
	# The text of an option button is the text of its chosen item.
	# Editable text belongs to its user, even when a tooltip names an action.
	if &"text" in control and button == null and not (control is LineEdit or control is TextEdit):
		templates[&"text"] = control.get(&"text")
	templates[&"tooltip_text"] = control.tooltip_text
	if button != null:
		var items := PackedStringArray()
		for index in button.item_count:
			items.append(button.get_item_text(index))
		templates[&"items"] = items
	if not _has_token(control, templates):
		return
	if control is LineEdit or control is TextEdit:
		templates[&"placeholder_text"] = control.get(&"placeholder_text")
	control.set_meta(_TEMPLATES, templates)


static func _apply(control: Control, templates: Dictionary) -> void:
	for property: StringName in [&"text", &"tooltip_text", &"placeholder_text"]:
		if templates.has(property):
			control.set(property, _format(control, templates[property]))
	var button := control as OptionButton
	if button != null and templates.has(&"items"):
		var items: PackedStringArray = templates[&"items"]
		for index in mini(items.size(), button.item_count):
			button.set_item_text(index, _format(control, items[index]))


## [param template] as [param control] shows it: translated as the control translates, with the key names put in.
static func _format(control: Control, template: String) -> String:
	if template.is_empty():
		return ""
	var text := InputNames.format(control.atr(template))
	# The control translates the text it is given once more: with the names in, it should match no message.
	if control.atr(text) != text:
		push_warning(("ActionTexts: \"%s\" in %s, with the key names put in, is itself a message of the translation, and "
				+ "the control shows its translation instead. Reword one of the two texts.") % [text, control.get_path()])
	return text


## A token in one of the [param templates] or in its translation for [param control].
static func _has_token(control: Control, templates: Dictionary) -> bool:
	if _token == null:
		_token = RegEx.create_from_string(InputNames.TOKEN_PATTERN)
	for value: Variant in templates.values():
		for text: String in (value if value is PackedStringArray else PackedStringArray([value])):
			if not text.is_empty() and (_token.search(text) != null or _token.search(control.atr(text)) != null):
				return true
	return false


static func _get_layout() -> int:
	return DisplayServer.keyboard_get_current_layout() if DisplayServer.get_name() != "headless" else -1
