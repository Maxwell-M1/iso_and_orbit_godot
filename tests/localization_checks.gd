extends "res://tests/check_suite.gd"
## Interface languages: English by default; every interface string has a translation into every project language, on
## every level the portals lead to too, keeping the key tokens, and the translations have no strings the game no longer
## shows; picking a language in the settings window at once changes the texts the code composes too, and the language
## names in the list are not translated; the hints name the keys bound now, in the language chosen.

## Strings that scripts translate with tr(): they cannot be found in the scenes.
const SCRIPT_STRINGS: Array[String] = [
	"Teleport to %s", "Pull the lever",
	"Speed: %.1f m/s", "Speed: %.1f m/s · %.1f m",
	" (%d Hz)",
	# UpdatesPage: release information and request state.
	"Installed version: %s", "Version %s is available", "Released: %s",
	"Release date is unavailable on GitHub.", "Open the Store", "Open GitHub",
	"Checking GitHub and the Store…", "The installed version is not set.",
	"Press the button to check GitHub and the Store.", "Could not check: %s. Try again.",
	"An update is available.", "You have the latest version.",
	# SubtitleDisplay: the name and the line.
	"%s: %s",
	"With V-Sync there are never more frames than the monitor's refresh rate%s, and an FPS limit above it has no "
			+ "effect. The smoothest limits are those that divide this rate evenly.",
	# CharacterMonitor: the character's state and events.
	"jump", "left the ground", "Speed %.1f m/s · blend %.2f", "Forward %+.2f · right %+.2f", "Turning %+.0f°/s",
	"On the ground · slope %.0f°", "In the air %.2f s · vertical %+.1f m/s", "Step %d · %s · cycle %.2f",
	"Stamina %d%%", "exhausted", "Standing", "Running", "Sprinting", "Jumping", "Falling", "step, %s",
	"touched the ground at %.1f m/s", "landing at %.1f m/s", "sprint started", "sprint ended", "%.2f s", "left foot",
	"right foot", "No steps", "stair %+.2f m",
	# The network demo: the launcher's help and default name, the status lines of a player's game and of the server, and
	# the line a game shows when it cannot follow its player's level.
	"Starts a server without a window and a second player's game on the right; this window becomes the first player's "
			+ "game. Play in one window and watch in the other: {watch_player} hands the camera to the next player.",
	"Wanderer", "%s on %s · players: %d on the level, %d in all · round trip ≈ %s ms",
	"%s · watching %s ({watch_player})", "Could not load the level the server plays", "Server on port %d · players: %s",
	"none",
	# NetworkPage and DemoNetTls: DTLS status, setup actions and error messages.
	"Set up encryption", "Recreate certificate",
	"Certificate created. New connections and servers will use DTLS encryption.",
	"Encryption is enabled. Certificate is ready for new connections and servers.",
	"Encryption is enabled, but the certificate file is missing or unreadable. Set it up below or turn encryption off.",
	"Encryption is disabled. A certificate is already saved and can be turned on at any time.",
	"Encryption is disabled. No certificate has been created yet.",
	"Could not set up encryption (%s). Try again here, or see the networking section of the documentation.",
	"Encryption (DTLS): on", "Encryption (DTLS): on (certificate missing)", "Encryption (DTLS): off",
	"Network encryption could not be set up (%s). The demo will continue without encryption. You can try again on the "
			+ "Network tab in Settings; details are described in the networking section of the documentation.",
	"key generation failed", "certificate generation failed", "cannot save certificate: %s",
	"certificate verification failed", "certificate file is missing or unreadable",
	"cannot load trusted certificate: %s",
]

## Key names that the translations name in their language, in the context InputNames.CONTEXT: the engine's name of a
## key and the names of InputNames (the mouse names come from InputNames.get_mouse_names()).
const KEY_NAMES: Array[String] = ["Space", InputNames.UNBOUND, InputNames.LEFT_KEY, InputNames.RIGHT_KEY]

## Optional scenes, each with its catalog entries: the texts of its nodes and those its script shows from its exported
## settings. Without the scene's package the entries still count: shared translation files keep them, so removing a
## package does not require editing a catalog. With it, the list must be what the scene shows.
const OPTIONAL_SCENES := {
	"res://addons/iso_orbit/network/ui/net_connection_overlay.tscn": [
		"Connection lost", "Leave", "OK", "Connecting to the server…", "You can come back for %d s more",
		"Could not come back to the game", "The time to come back has run out",
		"Another game on this computer plays as this player", "The server runs another version of the game",
		"The server is full", "Could not connect to the server", "The server has stopped", "The connection failed",
	],
	"res://gdscript/network/net_launcher.tscn": [
		"Network demo", "Address", "Port", "Name", "Local test", "Join", "Host", "Server", "Return to the game",
		"Network settings", "Network encryption",
		"Set up network encryption (DTLS) now? It protects game traffic and your session token on shared networks. "
				+ "You can change this later on the Network tab in Settings.",
		"Yes, set up", "No", "Could not set up encryption", "Open Network settings", "OK",
		"Choose language", "You can change this later in Settings.",
	],
}

## Strings without letters (numbers, percentages, degrees) need no translation; the letters in "%d", "%.1f" do not
## count.
var _letters := RegEx.create_from_string("\\p{L}")
var _placeholders := RegEx.create_from_string("%[-+ 0#]*\\d*(\\.\\d+)?[a-zA-Z%]")
## The tokens of the keys ({sprint}): their letters do not count either, and a translation keeps them all.
var _tokens := RegEx.create_from_string(InputNames.TOKEN_PATTERN)


func _checks() -> Array[Callable]:
	return [
		_check_default_language,
		_check_every_string_translated,
		_check_language_switch,
		_check_key_names,
		_check_event_names,
		_check_rebound_interface,
		_check_translation_scope,
		_check_action_placeholders,
		_check_action_texts_rules,
		_check_language_prompt,
	]


func _check_default_language() -> void:
	print("\n== the interface language by default")
	var settings: GameSettings = _tree.root.get_node(^"Settings")
	var language: String = settings.get_value(GameSettings.LANGUAGE)
	print("setting \"%s\", locale \"%s\", loaded translations %s" % [
		language, TranslationServer.get_locale(), TranslationServer.get_loaded_locales()])
	_expect(language == "en" and TranslationServer.get_locale() == "en", "the interface is in English by default")
	_expect("ru" in TranslationServer.get_loaded_locales(), "the Russian translation is loaded")


func _check_every_string_translated() -> void:
	print("\n== every interface string has a translation")
	var opened := (await _open_settings()) != null
	# Text → where it was found (for the message about a missing translation).
	var strings := {}
	_collect(_main, strings)
	for place: PointOfInterest in _tree.get_nodes_in_group(PointOfInterest.GROUP):
		_add(strings, place.title, place)
	var toast: DiscoveryToast = _main.get_node("Hud/DiscoveryToast")
	_add(strings, toast.text_format, toast)
	var prompt: ActionPrompt = _main.get_node("Hud/ActionPrompt")
	_add(strings, "Teleport to %s", prompt)
	var loading: LoadingScreen = _main.get_node("LoadingScreen")
	for tip in loading.tips:
		_add(strings, tip, loading)
	var levels := _collect_levels(strings)
	for path: String in OPTIONAL_SCENES:
		var listed: Array = OPTIONAL_SCENES[path]
		if not ResourceLoader.exists(path):
			for text: String in listed:
				_add(strings, text, null)
			continue
		var own := {}
		var scene := (load(path) as PackedScene).instantiate()
		_collect(scene, own)
		for property: Dictionary in scene.get_property_list():
			if property.type == TYPE_STRING and property.usage & PROPERTY_USAGE_SCRIPT_VARIABLE \
					and property.usage & PROPERTY_USAGE_EDITOR:
				_add(own, scene.get(property.name), scene)
		scene.free()
		var differ: Array = own.keys().filter(func(text: String) -> bool: return not text in listed) \
				+ listed.filter(func(text: String) -> bool: return not own.has(text))
		_expect(differ.is_empty(), "the catalog entries of %s are the texts it shows %s" % [path.get_file(), differ])
		strings.merge(own)
	for text in SCRIPT_STRINGS:
		# Listed on purpose, also a text without letters: the way a name and a line are joined.
		if not strings.has(text):
			strings[text] = _where(null)
	for text in KEY_NAMES + Array(InputNames.get_mouse_names()):
		_add(strings, _in_context(text), null)
	await _close_settings()
	print("%d strings with letters in the main scene, %d more levels, the settings window and the scripts" % [
		strings.size(), levels])
	_expect(opened and strings.size() > 90, "the strings are collected from the open settings window too")

	for locale: String in TranslationServer.get_loaded_locales():
		var translation := TranslationServer.get_translation_object(locale)
		var missing := PackedStringArray()
		for text: String in strings:
			if _get_message(translation, text).is_empty():
				missing.append("\"%s\" (%s)" % [text.c_escape(), strings[text]])
		var unused := PackedStringArray()
		for text: String in translation.get_message_list():
			if not strings.has(text):
				unused.append("\"%s\"" % text.c_escape())
		# A token lost or changed in a translation would show as text, or name another key.
		var tokens_lost := PackedStringArray()
		for text: String in strings:
			var translated := _get_message(translation, text)
			if not translated.is_empty() and _get_tokens(translated) != _get_tokens(text):
				tokens_lost.append("\"%s\"" % translated.c_escape())
		print("%s: missing %d%s; unused %d%s; tokens not kept %d%s" % [
			locale, missing.size(), "" if missing.is_empty() else "\n    " + "\n    ".join(missing),
			unused.size(), "" if unused.is_empty() else "\n    " + "\n    ".join(unused),
			tokens_lost.size(), "" if tokens_lost.is_empty() else "\n    " + "\n    ".join(tokens_lost)])
		_expect(missing.is_empty(), "every interface string has a translation to \"%s\"" % locale)
		_expect(unused.is_empty(), "the \"%s\" translation has no strings the game no longer shows" % locale)
		_expect(tokens_lost.is_empty(), "the \"%s\" translation keeps the key tokens of every string" % locale)


func _check_language_switch() -> void:
	print("\n== the language switch in the settings window")
	var settings: GameSettings = _tree.root.get_node(^"Settings")
	var screen := await _open_settings()
	if screen == null:
		_expect(false, "F10 opens the settings window")
		return
	var language := screen.find_child("Language") as OptionButton
	var follow_time := screen.find_child("FollowTime") as HSlider
	var follow_time_text := screen.find_child("FollowTimeValue") as Label
	var vsync_hint := screen.find_child("VsyncHint") as Label
	var toast: DiscoveryToast = _main.get_node("Hud/DiscoveryToast")
	var speed_label: Label = _main.get_node("Hud/Panel/Lines/SpeedLabel")
	follow_time.value = 0.0
	toast.show_discovery("Windswept Peak")
	var names_before := _item_texts(language)
	var shown_before := language.text
	var english := [follow_time_text.text, vsync_hint.text.left(11), toast.text]

	_select(language, "ru")
	await _frames(2)
	var russian := [follow_time_text.text, vsync_hint.text.left(11), toast.text]
	var russian_locale := TranslationServer.get_locale()
	var names_after := _item_texts(language)
	var shown_after := language.text
	var title_translated := tr("Settings")
	await _close_settings()
	await _frames(2)
	var russian_speed := speed_label.text
	print(("English: %s; after picking Russian: locale %s, %s, speed \"%s\", \"Settings\" -> \"%s\"; " +
			"language list %s -> %s, shown \"%s\" -> \"%s\"") % [
		english, russian_locale, russian, russian_speed, title_translated, names_before, names_after,
		shown_before, shown_after])
	_expect(english == ["instant", "With V-Sync", "Discovered: Windswept Peak"],
			"in English the texts the code composes are English")
	_expect(russian_locale == "ru" and settings.get_value(GameSettings.LANGUAGE) == "ru"
			and title_translated == "Настройки", "picking Russian in the list switches the language")
	_expect(russian == ["сразу", "С V-Sync ка", "Открыто место: Вершина ветров"]
			and russian_speed.begins_with("Скорость"),
			"the texts the code composes follow the language at once: slider value, V-Sync hint, place message, speed")
	_expect(names_before == names_after and "English" in names_after and "Русский" in names_after
			and shown_before == "English" and shown_after == "Русский",
			"language names are written in themselves and are not translated")

	screen = await _open_settings()
	(screen.find_child("Reset") as Button).pressed.emit()
	await _frames(2)
	var reset_follow_time := (screen.find_child("FollowTimeValue") as Label).text
	var after_reset := [TranslationServer.get_locale(), reset_follow_time, toast.text]
	await _close_settings()
	print("after reset: ", after_reset)
	_expect(after_reset == ["en", "1.1 s", "Discovered: Windswept Peak"], "reset brings the interface back to English")
	# The check has shown the place caption: wait until it fades out.
	await _wait_until(func() -> bool: return toast.modulate.a == 0.0, 600)


func _collect(node: Node, strings: Dictionary) -> void:
	if node is PatrolActor:
		_add(strings, (node as PatrolActor).speaker_name, node)
		_add(strings, (node as PatrolActor).blocked_line, node)
		_add(strings, (node as PatrolActor).greeting_line, node)
	if node is Interactable:
		_add(strings, (node as Interactable).prompt_text, node)
	# A control that names keys (ActionTexts) shows its texts with the names in: the source texts are its templates.
	var templates := ActionTexts.get_templates(node)
	for template: Variant in templates.values():
		for text: String in (template if template is PackedStringArray else PackedStringArray([template])):
			_add(strings, text, node)
	if node.can_auto_translate() and node.can_translate_messages():
		# The text of an option button is its chosen item.
		if node is OptionButton:
			for index in (node as OptionButton).item_count if not templates.has(&"items") else 0:
				_add(strings, (node as OptionButton).get_item_text(index), node)
		elif (node is Label or node is Button or node is Label3D) and not templates.has(&"text"):
			_add(strings, node.get(&"text"), node)
		if node is Control and not templates.has(&"tooltip_text"):
			_add(strings, (node as Control).tooltip_text, node)
		if node is TabContainer:
			for index in (node as TabContainer).get_tab_count():
				_add(strings, (node as TabContainer).get_tab_title(index), node)
	# The settings window sliders: the slider itself translates the units and the text shown instead of zero.
	if node is Slider and node.get(&"value_format") != null:
		_add(strings, node.get(&"value_format"), node)
		_add(strings, node.get(&"zero_text"), node)
	for child in node.get_children():
		_collect(child, strings)


## The levels the portals lead to, from the current one on, built outside the tree: their texts, the names of their
## places and of the places their portals lead to. Returns how many levels there were besides the current one.
func _collect_levels(strings: Dictionary) -> int:
	var current := _levels.get_current_level()
	var seen := {current.scene_file_path: true}
	var queue: Array[Node] = [current]
	var built: Array[Node] = []
	while not queue.is_empty():
		var level: Node = queue.pop_front()
		_collect(level, strings)
		for node in level.find_children("*", "Area3D", true, false):
			if node is PointOfInterest:
				_add(strings, (node as PointOfInterest).title, node)
			elif node is LevelPortal:
				var portal := node as LevelPortal
				_add(strings, portal.title, portal)
				if not seen.has(portal.target_level):
					seen[portal.target_level] = true
					var next := (load(portal.target_level) as PackedScene).instantiate()
					built.append(next)
					queue.append(next)
	for level in built:
		level.free()
	return built.size()


func _add(strings: Dictionary, text: String, where: Node) -> void:
	if _letters.search(_tokens.sub(_placeholders.sub(text, "", true), "", true)) != null and not strings.has(text):
		strings[text] = _where(where)


## A key name as the catalogs list it: in the context of InputNames, which a translation's message list writes before
## the text, with the character 4 between them.
static func _in_context(text: String) -> String:
	return InputNames.CONTEXT + String.chr(4) + text


## The translation of [param text] in [param translation], with its context if it has one ([method _in_context]).
static func _get_message(translation: Translation, text: String) -> String:
	var parts := text.split(String.chr(4))
	return translation.get_message(parts[-1], parts[0] if parts.size() > 1 else &"")


## The key tokens of [param text], sorted, each as often as it occurs.
func _get_tokens(text: String) -> PackedStringArray:
	var tokens := PackedStringArray()
	for found in _tokens.search_all(text):
		tokens.append(found.get_string())
	tokens.sort()
	return tokens


## Where the text was found: the path in the main scene; on a level outside the tree, its file and the path in it.
func _where(node: Node) -> String:
	if node == null:
		return "script"
	if node.is_inside_tree():
		return String(_main.get_path_to(node))
	var level := node
	while level.get_parent() != null:
		level = level.get_parent()
	return "%s:%s" % [level.scene_file_path.get_file(), level.get_path_to(node)]


func _check_key_names() -> void:
	print("\n== the hints name the keys bound now, in the language chosen")
	var settings: GameSettings = _tree.root.get_node(^"Settings")
	var lines := "Hud/Panel/Lines/"
	var click_help: Label = _main.get_node(lines + "ClickHelp")
	var zoom_help: Label = _main.get_node(lines + "ZoomHelp")
	var keys_help: Label = _main.get_node(lines + "KeysHelp")
	var sprint_help: Label = _main.get_node(lines + "SprintHelp")
	var jump_help: Label = _main.get_node(lines + "JumpHelp")
	var loading: LoadingScreen = _main.get_node("LoadingScreen")
	var english := [zoom_help.text, keys_help.text, sprint_help.text, jump_help.text,
			loading.tip_format.call("{sprint} makes the hero run faster")]
	var formats := [InputNames.format("{move_left/move_right}"), InputNames.format("{move_back+jump}"),
			InputNames.format("{no_such_action} and {sprint"), InputNames.of_event(_key_event(KEY_S, true))]

	# Sprint on Ctrl instead of Shift, as a game that lets the player change the keys would do it.
	var sprint_events := InputMap.action_get_events(&"sprint")
	InputMap.action_erase_events(&"sprint")
	InputMap.action_add_event(&"sprint", _key_event(KEY_CTRL, false))
	_tree.call_group(ActionTexts.GROUP, &"refresh")
	var rebound := sprint_help.text
	settings.set_value(GameSettings.LANGUAGE, "ru")
	await _frames(2)
	var screen := await _open_settings()
	var sprint_switch := screen.find_child("Sprint") as CheckButton if screen != null else null
	var keys_mode := screen.find_child("CameraKeys") as OptionButton if screen != null else null
	var russian := [click_help.text, sprint_help.text, jump_help.text,
			sprint_switch.text if sprint_switch != null else "",
			keys_mode.get_item_text(1) if keys_mode != null else "",
			loading.tip_format.call(tr("{sprint} makes the hero run faster for as long as stamina lasts."))]
	await _close_settings()

	InputMap.action_erase_events(&"sprint")
	for event in sprint_events:
		InputMap.action_add_event(&"sprint", event)
	settings.set_value(GameSettings.LANGUAGE, "en")
	await _frames(2)
	var restored := sprint_help.text
	print("English %s; formats %s; sprint on Ctrl: \"%s\"; Russian %s; back: \"%s\"" % [
		english, formats, rebound, russian, restored])
	_expect(english == ["Wheel — lower or raise the camera", "RMB + WASD — move relative to the camera",
			"Shift — run faster", "Space — jump", "Shift makes the hero run faster"],
			"the hints and the loading tips name the bound keys: the wheel, WASD together, Shift, Space")
	_expect(formats == ["A/D", "S/Space", "{no_such_action} and {sprint", "Ctrl+S"],
			"names joined: by a slash, letters only together; a missing action or a broken token stays as it is")
	_expect(rebound == "Ctrl — run faster" and restored == "Shift — run faster",
			"after the keys change, a refresh of the group names the new key, and the old one again")
	_expect(russian == ["ЛКМ по земле — бежать в точку", "Ctrl — бежать быстрее", "Пробел — прыжок",
			"Ускоренный бег (Ctrl)", "Боком: лицом вперёд, S — спиной", "Ctrl ускоряет бег, пока хватает сил."],
			"in Russian the hints, the settings window (also option items) and the tips name the keys in Russian")


func _check_event_names() -> void:
	print("\n== key bindings: modifiers, labels, unbound actions and wheel directions")
	var logical := _key_event(KEY_W, true)
	logical.keycode = KEY_S
	var label := InputEventKey.new()
	label.key_label = 0x0419 as Key
	var unicode_key := InputEventKey.new()
	unicode_key.unicode = 0x00D1
	var shift := _key_event(KEY_SHIFT)
	shift.shift_pressed = true
	_expect(InputNames.of_event(logical) == "Ctrl+S" and InputNames.of_event(label) == "Й"
			and InputNames.of_event(unicode_key) == "Ñ" and InputNames.of_event(shift) == "Shift",
			"logical keys take precedence; label and Unicode bindings have names; Shift is not Shift+Shift")
	shift.location = KEY_LOCATION_LEFT
	var left_shift := InputNames.of_event(shift)
	shift.location = KEY_LOCATION_RIGHT
	shift.ctrl_pressed = true
	var right_shift := InputNames.of_event(shift)
	shift.keycode = KEY_SHIFT
	_expect(left_shift == "Left Shift" and right_shift == "Ctrl+Right Shift" and InputNames.of_event(shift) == "Ctrl+Shift",
			"physical modifier bindings keep their side; logical bindings match either side")

	var action := &"__input_names_unbound"
	InputMap.add_action(action)
	var empty_name := InputNames.of_action(action)
	var empty_text := InputNames.format("[{__input_names_unbound}]")
	InputMap.erase_action(action)
	_expect(empty_name == "Unbound" and empty_text == "[Unbound]"
			and InputNames.of_action(action).is_empty() and InputNames.format("{__input_names_unbound}") == "{__input_names_unbound}",
			"an unassigned action has a visible name; an unknown action keeps its token without errors")

	var zoom_events := InputMap.action_get_events(&"camera_zoom_in")
	var wheel := _mouse_event(MOUSE_BUTTON_WHEEL_UP)
	wheel.ctrl_pressed = true
	_replace_events(&"camera_zoom_in", [wheel])
	_expect(InputNames.format("{camera_zoom_in/camera_zoom_out}") == "Ctrl+Wheel up/Wheel down",
			"wheel directions with different modifiers are named separately")
	_replace_events(&"camera_zoom_in", zoom_events)
	_expect(InputNames.format("{move_left/move_right+jump}") == "{move_left/move_right+jump}",
			"a token with both separators stays as it is")

	var signs := [InputNames.of_event(_key_event(KEY_BRACKETLEFT)), InputNames.of_event(_key_event(KEY_SEMICOLON)),
			InputNames.of_event(_key_event(KEY_KP_ADD)), InputNames.of_event(_key_event(KEY_KP_5)),
			InputNames.of_event(_key_event(KEY_KP_ENTER))]
	_expect(signs == ["[", ";", "Num +", "Num 5", "Num Enter"],
			"a key that types a sign is named by the sign, a keypad key by Num and its sign or name: %s" % [signs])
	var pad_button := InputEventJoypadButton.new()
	pad_button.button_index = JOY_BUTTON_A
	var stick := InputEventJoypadMotion.new()
	stick.axis = JOY_AXIS_LEFT_Y
	stick.axis_value = -1.0
	var pad_action := &"__input_names_pad"
	InputMap.add_action(pad_action)
	InputMap.action_add_event(pad_action, stick)
	var pad_names := [InputNames.of_event(pad_button), InputNames.of_action(pad_action)]
	InputMap.erase_action(pad_action)
	_expect(pad_names == ["Bottom action", "Left stick up"] and InputNames.get_gamepad_names().has("Left trigger"),
			"a gamepad button and a direction of a stick have short names by their place: %s" % [pad_names])

	# A key named like an interface text: the interface translation does not rename the key.
	var fixture := Translation.new()
	fixture.locale = TranslationServer.get_locale()
	fixture.add_message("Home", "Main menu")
	fixture.add_message("Home", "Pos1", InputNames.CONTEXT)
	TranslationServer.add_translation(fixture)
	var home := InputNames.of_event(_key_event(KEY_HOME))
	TranslationServer.remove_translation(fixture)
	_expect(home == "Pos1", "a key name is translated in its own context, apart from an interface text spelled the same")


func _check_rebound_interface() -> void:
	print("\n== all bindings changed while the settings, travel offer and loading tip are already open")
	var settings: GameSettings = _tree.root.get_node(^"Settings")
	var screen := await _open_settings()
	if screen == null:
		_expect(false, "the settings window opens before rebinding")
		return
	var keys_mode := screen.find_child("CameraKeys") as OptionButton
	var selected := keys_mode.selected
	var extra := Label.new()
	extra.text = "Close"
	extra.tooltip_text = "{jump} — jump"
	screen.add_child(extra)
	var prompt: ActionPrompt = _main.get_node("Hud/ActionPrompt")
	var portal := LevelPortal.new()
	portal.title = "Lonely Isle"
	prompt.show_for(portal, "Teleport to %s", [portal.title])
	var badge: Label = prompt.get_node("%Key")
	var loading: LoadingScreen = _main.get_node("LoadingScreen")
	var tips := loading.tips
	var fade_time := loading.fade_time
	loading.tips = PackedStringArray(["{sprint} makes the hero run faster for as long as stamina lasts."])
	loading.fade_time = 0.0
	loading.open(portal.title)
	var tip: Label = loading.get_node("%Tip")
	_expect(badge.text == "E" and tip.text == "Shift makes the hero run faster for as long as stamina lasts.",
			"the visible travel offer and loading tip initially name the default keys")

	var move := _mouse_event(MOUSE_BUTTON_MIDDLE)
	move.ctrl_pressed = true
	var rotate := _mouse_event(MOUSE_BUTTON_XBUTTON1)
	rotate.alt_pressed = true
	var bindings := {
		&"move_to_cursor": move, &"camera_rotate": rotate,
		&"camera_zoom_in": _key_event(KEY_PAGEUP), &"camera_zoom_out": _key_event(KEY_PAGEDOWN),
		&"move_forward": _key_event(KEY_UP), &"move_left": _key_event(KEY_LEFT),
		&"move_back": _key_event(KEY_DOWN), &"move_right": _key_event(KEY_RIGHT),
		&"sprint": _key_event(KEY_F8), &"jump": _key_event(KEY_J),
		&"interact": _key_event(KEY_F9, true), &"toggle_settings": _key_event(KEY_F6),
	}
	var saved := {}
	for action: StringName in bindings:
		saved[action] = InputMap.action_get_events(action)
		_replace_events(action, [bindings[action]])
	_tree.call_group(ActionTexts.GROUP, &"refresh")
	var lines: Node = _main.get_node("Hud/Panel/Lines")
	var mouse_lines := PackedStringArray()
	for line: String in ["ClickHelp", "HoldHelp", "OrbitHelp", "ZoomHelp", "CameraRunHelp"]:
		mouse_lines.append((lines.get_node(line) as Label).text)
	_expect(mouse_lines == PackedStringArray(["Ctrl+MMB on the ground — run there",
			"Hold Ctrl+MMB — run after the cursor", "Alt+Mouse back + mouse — orbit the camera",
			"PageUp/PageDown — lower or raise the camera",
			"Hold Alt+Mouse back, then Ctrl+MMB — run where the camera looks"]),
			"mouse chords and keyboard zoom replace the default buttons and wheel throughout the HUD")
	_expect((lines.get_node("KeysHelp") as Label).text == "Alt+Mouse back + Up/Left/Down/Right — move relative to the camera"
			and (lines.get_node("StrafeHelp") as Label).text == "Ctrl+MMB + Alt+Mouse back + Left/Right — run diagonally"
			and (lines.get_node("LookHelp") as Label).text == "Hold Ctrl+MMB, then Alt+Mouse back — look around on the run"
			and (lines.get_node("SprintHelp") as Label).text == "F8 — run faster"
			and (lines.get_node("JumpHelp") as Label).text == "J — jump"
			and (lines.get_node("MenuHelp") as Label).text == "F6 — settings",
			"all movement, sprint, jump and settings hints name the current bindings")
	_expect((screen.find_child("Sprint") as CheckButton).text == "Sprint (F8)"
			and keys_mode.get_item_text(1) == "Sidestep: face forward, Down backs up"
			and keys_mode.get_item_text(2) == "Turn: face the way you go, Down toward the camera"
			and keys_mode.selected == selected and keys_mode.text == keys_mode.get_item_text(selected)
			and extra.text == "Close" and extra.tooltip_text == "J — jump",
			"open settings, selected option text and a newly added tooltip refresh without changing the selection")
	_expect(badge.text == "Ctrl+F9" and tip.text == "F8 makes the hero run faster for as long as stamina lasts.",
			"the same refresh updates the visible travel key and loading tip")

	settings.set_value(GameSettings.LANGUAGE, "ru")
	await _frames(2)
	_expect(tip.text == "F8 ускоряет бег, пока хватает сил." and badge.text == "Ctrl+F9"
			and (prompt.get_node("%Button") as Button).text == "Телепорт: Одинокий остров"
			and keys_mode.get_item_text(1) == "Боком: лицом вперёд, Down — спиной"
			and extra.text == "Закрыть" and extra.tooltip_text == "J — прыжок",
			"changing the language also translates already open tips, options and tooltips after rebinding")
	_replace_events(&"jump", [])
	_tree.call_group(ActionTexts.GROUP, &"refresh")
	_expect((lines.get_node("JumpHelp") as Label).text == "Не назначено — прыжок"
			and extra.tooltip_text == "Не назначено — прыжок",
			"clearing a binding displays a translated unassigned label")

	loading.close()
	while loading.is_open():
		await _tree.process_frame
	loading.tips = tips
	loading.fade_time = fade_time
	prompt.dismiss()
	portal.free()
	for action: StringName in saved:
		_replace_events(action, saved[action])
	settings.set_value(GameSettings.LANGUAGE, "en")
	_tree.call_group(ActionTexts.GROUP, &"refresh")
	await _close_settings()
	_expect((lines.get_node("KeysHelp") as Label).text == "RMB + WASD — move relative to the camera"
			and (lines.get_node("JumpHelp") as Label).text == "Space — jump",
			"restoring the bindings restores the original hints from their templates")


func _check_translation_scope() -> void:
	print("\n== action text translation stays local to the managed control")
	var settings: GameSettings = _tree.root.get_node(^"Settings")
	var panel := Control.new()
	panel.tooltip_text = "{jump} — jump"
	var caption := Label.new()
	caption.text = "Close"
	panel.add_child(caption)
	var managed_caption := Label.new()
	managed_caption.text = "Close"
	managed_caption.tooltip_text = "{jump} — jump"
	panel.add_child(managed_caption)
	var fields: Array[Control] = [LineEdit.new(), TextEdit.new()]
	for field: Control in fields:
		field.set(&"text", "Player")
		field.tooltip_text = "{jump} — jump"
		panel.add_child(field)
	var untranslated := Label.new()
	untranslated.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	untranslated.text = "Close"
	untranslated.tooltip_text = "{jump} — jump"
	panel.add_child(untranslated)
	var texts := ActionTexts.new()
	panel.add_child(texts)
	_tree.root.add_child(panel)
	settings.set_value(GameSettings.LANGUAGE, "ru")
	await _frames(2)
	_expect(panel.tooltip_text == "Пробел — прыжок" and caption.atr(caption.text) == "Закрыть"
			and caption.can_auto_translate(),
			"formatting a parent's tooltip does not disable translation of its ordinary child labels")
	_expect(untranslated.text == "Close" and untranslated.tooltip_text == "Пробел — jump",
			"a control with translation explicitly disabled keeps its literal text while its key names update")
	_expect(managed_caption.text == "Закрыть" and managed_caption.tooltip_text == "Пробел — прыжок",
			"a plain static caption still translates when its own tooltip contains an action token")
	for field: Control in fields:
		field.grab_focus()
		field.call(&"select_all")
		for pressed: bool in [true, false]:
			var event := InputEventKey.new()
			event.keycode = KEY_N
			event.unicode = 110
			event.pressed = pressed
			Input.parse_input_event(event)
		await _frames(1)
		_expect(field.get(&"text") == "n", "an editable field accepts actual keyboard input beside a token tooltip")
		texts.refresh()
		_expect(field.get(&"text") == "n" and field.tooltip_text == "Пробел — прыжок"
				and not ActionTexts.get_templates(field).has(&"text"),
				"refresh updates the editable field's tooltip without taking ownership of its user text")
	var added := Label.new()
	added.text = "Settings"
	panel.add_child(added)
	texts.refresh()
	_expect(added.atr(added.text) == "Настройки", "children added after the first refresh also inherit translation")
	var sided := _key_event(KEY_SHIFT)
	sided.location = KEY_LOCATION_RIGHT
	_expect(InputNames.of_event(sided) == "Правый Shift", "the location of a modifier is translated too")
	settings.set_value(GameSettings.LANGUAGE, "en")
	await _frames(2)
	var preserved := fields.all(func(field: Control) -> bool:
		return field.get(&"text") == "n" and field.tooltip_text == "Space — jump")
	_expect(preserved and managed_caption.text == "Close",
			"a language change preserves both edited values while restoring the static caption and tooltips")
	panel.queue_free()
	await _frames(2)


## Static editable placeholders keep translating beside action tooltips while user input remains unchanged.
func _check_action_placeholders() -> void:
	var original_locale := TranslationServer.get_locale()
	TranslationServer.set_locale("en")
	var translation := Translation.new()
	translation.locale = "fr"
	var source := "Placeholder fixture"
	var translated := "WWWWWWWWWWWWWWWWWWWWWWWWWWWWWWWWWWWWWWWW"
	translation.add_message(source, translated)
	TranslationServer.add_translation(translation)
	var panel := Control.new()
	var fields: Array[Control] = [LineEdit.new(), TextEdit.new(), LineEdit.new(), TextEdit.new()]
	for index in fields.size():
		var field := fields[index]
		field.set(&"placeholder_text", source)
		field.tooltip_text = "{jump}"
		if index >= 2:
			field.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		if field is LineEdit:
			(field as LineEdit).expand_to_text_length = true
			field.add_theme_constant_override("minimum_character_width", 0)
		panel.add_child(field)
	var plain := LineEdit.new()
	plain.placeholder_text = source
	plain.expand_to_text_length = true
	plain.add_theme_constant_override("minimum_character_width", 0)
	panel.add_child(plain)
	var texts := ActionTexts.new()
	panel.add_child(texts)
	_tree.root.add_child(panel)
	await _frames(2)
	var original_width := plain.get_minimum_size().x
	TranslationServer.set_locale("fr")
	await _frames(2)
	_expect(plain.get_minimum_size().x > original_width * 1.5
			and is_equal_approx(fields[0].get_minimum_size().x, plain.get_minimum_size().x),
			"an empty editable field renders the translated placeholder with or without an action tooltip")
	_expect(fields[1].get(&"placeholder_text") == translated,
			"the multiline editable placeholder also translates beside an action tooltip")
	_expect(fields[2].get(&"placeholder_text") == source and fields[3].get(&"placeholder_text") == source,
			"translation-disabled editable placeholders remain literal")
	for field: Control in fields:
		field.set(&"text", "my {jump} value")
	texts.refresh()
	TranslationServer.set_locale("en")
	await _frames(2)
	_expect(fields.all(func(field: Control) -> bool:
		return field.get(&"text") == "my {jump} value" and field.get(&"placeholder_text") == source),
			"placeholder refresh and language changes preserve user input containing a literal action token")
	TranslationServer.set_locale(original_locale)
	TranslationServer.remove_translation(translation)
	panel.queue_free()
	await _frames(2)


## The rules of ActionTexts: a control left out keeps the text a script writes, a control taken over keeps its own
## translation, a token that only a translation has is filled, a text that is itself a message is reported, and a
## switch of the keyboard layout refreshes the group.
func _check_action_texts_rules() -> void:
	print("\n== ActionTexts: controls left out, own translation, tokens of a translation, layout switch")
	var settings: GameSettings = _tree.root.get_node(^"Settings")
	var panel := Control.new()
	var ignored := Control.new()
	ignored.add_to_group(ActionTexts.IGNORE_GROUP)
	var written := Label.new()
	written.text = "{jump} — jump"
	ignored.add_child(written)
	panel.add_child(ignored)
	var managed := Label.new()
	managed.text = "{jump} — jump"
	panel.add_child(managed)
	var tip := Label.new()
	tip.text = "Fixture tip"
	panel.add_child(tip)
	var texts := ActionTexts.new()
	panel.add_child(texts)
	_tree.root.add_child(panel)
	await _frames(1)
	_expect(written.text == "{jump} — jump" and ActionTexts.get_templates(written).is_empty()
			and managed.text == "Space — jump" and ActionTexts.get_templates(tip).is_empty(),
			"a control in the group left out keeps its text; one with a token is taken over, one without stays")

	settings.set_value(GameSettings.LANGUAGE, "ru")
	await _frames(2)
	_expect(managed.text == "Пробел — прыжок" and managed.tr("Settings") == "Настройки"
			and managed.can_translate_messages(), "a control taken over still translates with its own tr()")

	var translation := Translation.new()
	translation.locale = "fr"
	translation.add_message("Fixture tip", "Astuce : {jump}")
	translation.add_message("{jump} — jump", "{jump} — sauter")
	TranslationServer.add_translation(translation)
	TranslationServer.set_locale("fr")
	await _frames(2)
	_expect(tip.text == "Astuce : Space" and managed.text == "Space — sauter",
			"a token that only the translation has is filled in too")
	translation.add_message("Space — sauter", "Collision")
	_tree.call(&"expect_error", "is itself a message of the translation")
	texts.refresh()
	_expect(_tree.call(&"take_expected_errors").is_empty(),
			"a text that, with the names in, is itself a message of the translation is reported")
	translation.erase_message("Space — sauter")

	# The engine does not report a switch of the keyboard layout: the node notices it on its own.
	var jump_events := InputMap.action_get_events(&"jump")
	_replace_events(&"jump", [_key_event(KEY_J)])
	texts.set(&"_layout", 99)
	texts.set(&"_layout_check_at", 0)
	texts.call(&"_process", 0.0)
	var after_switch := managed.text
	_replace_events(&"jump", jump_events)
	_tree.call_group(ActionTexts.GROUP, &"refresh")
	_expect(after_switch == "J — sauter", "a switch of the keyboard layout names the keys again: \"%s\"" % after_switch)

	settings.set_value(GameSettings.LANGUAGE, "en")
	TranslationServer.remove_translation(translation)
	await _frames(2)
	panel.queue_free()
	await _frames(2)


static func _replace_events(action: StringName, events: Array) -> void:
	InputMap.action_erase_events(action)
	for event: InputEvent in events:
		InputMap.action_add_event(action, event)


static func _mouse_event(button: MouseButton) -> InputEventMouseButton:
	var event := InputEventMouseButton.new()
	event.button_index = button
	return event


static func _key_event(physical: Key, ctrl := false) -> InputEventKey:
	var event := InputEventKey.new()
	event.physical_keycode = physical
	event.ctrl_pressed = ctrl
	return event


func _open_settings() -> Control:
	var ui: UiRoot = _main.get_node("UiRoot")
	_send_key(KEY_F10)
	await _frames(2)
	return ui.get_top_screen()


func _close_settings() -> void:
	_send_key(KEY_ESCAPE)
	await _frames(2)


static func _item_texts(button: OptionButton) -> PackedStringArray:
	var texts := PackedStringArray()
	for index in button.item_count:
		texts.append(button.get_item_text(index))
	return texts


static func _select(button: OptionButton, locale: String) -> void:
	for index in button.item_count:
		if button.get_item_metadata(index) == locale:
			button.select(index)
			button.item_selected.emit(index)
			return


## The language prompt of the first start: the system locale found on each platform, the prompt put into any scene,
## the boot, main and launcher scenes, and Reset all.
func _check_language_prompt() -> void:
	print("\n== first-run language prompt")
	var locales := GameSettings.get_locales()
	var os_cases := {
		"ru_RU": "ru",
		"en_US": "en",
		"pt_BR": "pt_BR",
		"zh_CN": "zh_CN",
		"zh_Hans_CN": "zh_CN",
		"zh-Hans": "zh_CN",
		"ja_JP": "ja",
		"tr_TR": "tr",
		"es_ES": "es",
		"ru_RU.UTF-8": "ru",
		"pt_BR.UTF-8": "pt_BR",
		"tr_TR.UTF-8@euro": "tr",
		"C": "en",
		"POSIX": "en",
		"": "en",
		"fr_FR.UTF-8": "en",
	}
	var detection_ok := true
	for raw_os: String in os_cases:
		if LanguagePrompt.detect_system_locale(locales, "en", raw_os) != os_cases[raw_os]:
			detection_ok = false
			break
	_expect(detection_ok, "system locale mapping matches Windows, macOS and Linux locales cleanly")

	var settings: GameSettings = _tree.root.get_node(^"Settings")
	var prev_lang: String = settings.get_value(GameSettings.LANGUAGE)
	var prev_chosen: bool = settings.get_value(GameSettings.LANGUAGE_CHOSEN)
	var prev_dtls: bool = settings.get_value(GameSettings.NETWORK_DTLS)
	var prev_dtls_prompted: bool = settings.get_value(GameSettings.NETWORK_DTLS_PROMPTED)
	var prompt_scene := load("res://gdscript/ui/language_prompt.tscn") as PackedScene
	_expect(prompt_scene != null, "language_prompt.tscn loads as a reusable scene")
	if prompt_scene == null:
		return

	# 1. A scene of its own holds the prompt: turned off, the prompt does not open; turned on, it opens and pauses the
	# game, a language is chosen in it, and the choice is remembered.
	settings.set_value(GameSettings.LANGUAGE, "en")
	settings.set_value(GameSettings.LANGUAGE_CHOSEN, false)
	var host_disabled := Node.new()
	var prompt_disabled := prompt_scene.instantiate() as LanguagePrompt
	prompt_disabled.enabled = false
	host_disabled.add_child(prompt_disabled)
	_tree.root.add_child(host_disabled)
	await _frames(1)
	_expect(not prompt_disabled.is_open() and not _tree.paused, "a disabled LanguagePrompt stays closed on entry")
	host_disabled.free()

	var box := Node.new()
	var prompt := prompt_scene.instantiate() as LanguagePrompt
	var picked := []
	prompt.completed.connect(func(locale: String) -> void: picked.append(locale))
	box.add_child(prompt)
	_tree.root.add_child(box)
	await _frames(1)
	var buttons := prompt.get_language_buttons()
	var button_locales := buttons.map(func(btn: Button) -> String: return str(btn.get_meta(&"locale", "")))
	_expect(prompt.is_open() and _tree.paused and button_locales == Array(locales),
			"drop-in LanguagePrompt opens on first launch, pauses the tree and lists every loaded locale")
	var ru_btn := buttons[button_locales.find("ru")]
	ru_btn.pressed.emit()
	await _frames(1)
	_expect(not prompt.is_open() and not _tree.paused and picked == ["ru"]
			and settings.get_value(GameSettings.LANGUAGE) == "ru"
			and settings.get_value(GameSettings.LANGUAGE_CHOSEN),
			"choosing Russian applies the locale, marks it chosen, unpauses and emits completed")
	box.free()

	# 2. Later starts and Reset all keep LANGUAGE_CHOSEN; a language chosen in the settings window marks it too.
	var second_box := Node.new()
	var second_prompt := prompt_scene.instantiate() as LanguagePrompt
	second_box.add_child(second_prompt)
	_tree.root.add_child(second_box)
	await _frames(1)
	_expect(not second_prompt.is_open(), "subsequent launches do not show LanguagePrompt after a choice")
	second_box.free()
	settings.reset_to_defaults()
	_expect(settings.get_value(GameSettings.LANGUAGE) == "en"
			and settings.get_value(GameSettings.LANGUAGE_CHOSEN),
			"Reset all resets the language to English while preserving the one-time prompt flag")
	settings.set_value(GameSettings.LANGUAGE_CHOSEN, false)
	var screen := await _open_settings()
	_select(screen.find_child("Language") as OptionButton, "ru")
	await _frames(1)
	_expect(settings.get_value(GameSettings.LANGUAGE_CHOSEN) and settings.get_value(GameSettings.LANGUAGE) == "ru",
			"selecting a language in Settings also marks the first-run choice complete")
	await _close_settings()

	# 3. At the first start the boot scene waits for the prompt before it goes on; once a language is chosen, it no
	# longer opens the prompt.
	settings.set_value(GameSettings.LANGUAGE, "en")
	settings.set_value(GameSettings.LANGUAGE_CHOSEN, false)
	var boot := (load("res://gdscript/boot.tscn") as PackedScene).instantiate() as DemoBoot
	var boot_prompt := boot.language_prompt
	_expect(boot_prompt != null and boot_prompt.prompt_if_needed() and boot_prompt.is_open(),
			"boot.tscn exposes and opens LanguagePrompt on first launch before switching scenes")
	if boot_prompt != null:
		boot_prompt.choose("ru")
		_expect(not boot_prompt.is_open() and settings.get_value(GameSettings.LANGUAGE) == "ru"
				and not boot_prompt.prompt_if_needed(),
				"after picking a language in boot.tscn, subsequent checks skip the prompt")
	boot.free()

	# 4. main.tscn started on its own opens its LanguagePrompt child at the first start, and not afterwards.
	settings.set_value(GameSettings.LANGUAGE, "en")
	settings.set_value(GameSettings.LANGUAGE_CHOSEN, false)
	var main_first := (load("res://gdscript/main.tscn") as PackedScene).instantiate()
	_tree.root.add_child(main_first)
	await _frames(1)
	var main_prompt := main_first.get_node_or_null(^"LanguagePrompt") as LanguagePrompt
	_expect(main_prompt != null and main_prompt.is_open() and _tree.paused,
			"standalone main.tscn shows LanguagePrompt on first launch and pauses")
	if main_prompt != null:
		main_prompt.choose("ru")
		await _frames(1)
		_expect(not main_prompt.is_open() and not _tree.paused,
				"picking a language on standalone main.tscn closes the prompt and unpauses")
	main_first.free()
	var main_second := (load("res://gdscript/main.tscn") as PackedScene).instantiate()
	_tree.root.add_child(main_second)
	await _frames(1)
	var main_second_prompt := main_second.get_node_or_null(^"LanguagePrompt") as LanguagePrompt
	_expect(main_second_prompt != null and not main_second_prompt.is_open() and not _tree.paused,
			"subsequent standalone main.tscn launches keep LanguagePrompt closed")
	main_second.free()

	# 5. The network launcher shows its LanguagePrompt before its DtlsPrompt, and neither when it opens again.
	var launcher_path := "res://gdscript/network/net_launcher.tscn"
	if ResourceLoader.exists(launcher_path):
		settings.set_value(GameSettings.LANGUAGE, "en")
		settings.set_value(GameSettings.LANGUAGE_CHOSEN, false)
		settings.set_value(GameSettings.NETWORK_DTLS, false)
		settings.set_value(GameSettings.NETWORK_DTLS_PROMPTED, false)
		var launcher_scene := load(launcher_path) as PackedScene
		var first_launcher := launcher_scene.instantiate()
		_tree.root.add_child(first_launcher)
		await _frames(1)
		var first_lang := first_launcher.get(&"language_prompt") as LanguagePrompt
		var first_dtls := first_launcher.get(&"prompt_overlay") as Control
		_expect(first_lang != null and first_lang.is_open() and not first_dtls.visible,
				"network launcher asks for language before showing the DTLS encryption prompt")
		first_lang.choose("ru")
		await _frames(1)
		var dtls_title := first_dtls.get_node(^"Center/Panel/Content/Title") as Label
		var enc_label := first_launcher.get(&"encryption_status") as Label
		_expect(not first_lang.is_open() and first_dtls.visible and enc_label != null
				and TranslationServer.get_locale() == "ru"
				and enc_label.text == TranslationServer.translate("Encryption (DTLS): off")
				and dtls_title.atr(dtls_title.text) == TranslationServer.translate("Network encryption"),
				"after language selection, DtlsPrompt opens already translated into the chosen language")
		(first_launcher.get(&"prompt_no_button") as Button).pressed.emit()
		await _frames(1)
		first_launcher.free()
		var second_launcher := launcher_scene.instantiate()
		_tree.root.add_child(second_launcher)
		await _frames(1)
		var second_lang := second_launcher.get(&"language_prompt") as LanguagePrompt
		var second_dtls := second_launcher.get(&"prompt_overlay") as Control
		_expect(not second_lang.is_open() and not second_dtls.visible,
				"after answering both prompts, reopening the network launcher shows neither")
		second_launcher.free()

	# 6. The choice stays on disk through a save, a reload and Reset all.
	var cfg_path := fixture_path("lang-prompt-settings.cfg")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(cfg_path))
	var saved := GameSettings.new()
	saved.path = cfg_path
	saved.set_value(GameSettings.LANGUAGE_CHOSEN, true)
	saved.set_value(GameSettings.LANGUAGE, "ru")
	saved.save()
	var restored := GameSettings.new()
	restored.path = cfg_path
	restored.persistent = false
	_expect(restored.get_value(GameSettings.LANGUAGE) == "ru"
			and restored.get_value(GameSettings.LANGUAGE_CHOSEN),
			"chosen language and prompt completion persist across GameSettings reload from disk")
	saved.reset_to_defaults()
	saved.save()
	var after_reset := GameSettings.new()
	after_reset.path = cfg_path
	after_reset.persistent = false
	_expect(after_reset.get_value(GameSettings.LANGUAGE) == "en"
			and after_reset.get_value(GameSettings.LANGUAGE_CHOSEN),
			"saved prompt completion survives Reset all across disk reload")
	saved.free()
	restored.free()
	after_reset.free()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(cfg_path))

	settings.set_value(GameSettings.LANGUAGE, prev_lang)
	settings.set_value(GameSettings.LANGUAGE_CHOSEN, prev_chosen)
	settings.set_value(GameSettings.NETWORK_DTLS, prev_dtls)
	settings.set_value(GameSettings.NETWORK_DTLS_PROMPTED, prev_dtls_prompted)
	await _frames(2)
