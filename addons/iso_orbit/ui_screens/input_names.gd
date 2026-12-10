class_name InputNames
extends RefCounted
## The names of the keys, mouse buttons and gamepad controls bound to input actions, for the texts on the screen:
## whatever the Input Map holds now, the hints name it.
##
## A key is named by the letter on it in the player's keyboard layout ([code]W[/code] on a QWERTY keyboard and on a
## Russian one, [code]Z[/code] on an AZERTY one), a key that types a sign by the sign ([code][[/code],
## [code];[/code]), a key of the numeric keypad by [constant KEYPAD_KEY], a mouse button by a short name such as
## [code]LMB[/code], a gamepad control by its place ([code]Bottom action[/code], [code]Left stick up[/code]). The names
## that are words go through the translation in the context [constant CONTEXT], so that a game may name them in each
## language: the mouse names of [method get_mouse_names], the gamepad names of [method get_gamepad_names] and engine key
## names such as [code]Space[/code].
##
## [method format] puts the names into a text by tokens: [code]{sprint}[/code] is the name of the action
## [code]sprint[/code]; [code]{camera_zoom_in/camera_zoom_out}[/code] names several actions with a slash between them,
## or [code]Wheel[/code] for the two directions of the wheel; [code]{move_forward+move_left+move_back+move_right}[/code]
## writes the names together when each is a single letter ([code]WASD[/code]), else with slashes. A token has one kind
## of separator. A token of an action that is not in the Input Map stays as it is, so that the gap shows, and so does a
## token with both separators. An action with no events is named [constant UNBOUND], translated.

## A token: action names (a letter or [code]_[/code] first) joined by [code]/[/code] or by [code]+[/code], in braces.
const TOKEN_PATTERN := "\\{([A-Za-z_][A-Za-z0-9_]*(?:(?:/[A-Za-z_][A-Za-z0-9_]*)+|(?:\\+[A-Za-z_][A-Za-z0-9_]*)+)?)\\}"

## The translation context of every name: a key name such as [code]Home[/code] or [code]Back[/code] is not taken for an
## interface text spelled the same way. A catalog entry of a name has it as its [code]msgctxt[/code].
const CONTEXT := &"input"

## The name of the wheel turned both ways, for a pair of actions on it.
const WHEEL := "Wheel"

## The translated name of an action with no assigned input events.
const UNBOUND := "Unbound"

## Formats for physical bindings restricted to one side of the keyboard; the placeholder is the translated key name.
const LEFT_KEY := "Left %s"
const RIGHT_KEY := "Right %s"

## The format of a key of the numeric keypad; the placeholder is its sign or its translated name ([code]Num +[/code],
## [code]Num 5[/code], [code]Num Enter[/code]).
const KEYPAD_KEY := "Num %s"

const _MOUSE_BUTTONS := {
	MOUSE_BUTTON_LEFT: "LMB",
	MOUSE_BUTTON_RIGHT: "RMB",
	MOUSE_BUTTON_MIDDLE: "MMB",
	MOUSE_BUTTON_WHEEL_UP: "Wheel up",
	MOUSE_BUTTON_WHEEL_DOWN: "Wheel down",
	MOUSE_BUTTON_WHEEL_LEFT: "Wheel left",
	MOUSE_BUTTON_WHEEL_RIGHT: "Wheel right",
	MOUSE_BUTTON_XBUTTON1: "Mouse back",
	MOUSE_BUTTON_XBUTTON2: "Mouse forward",
}

# Gamepad buttons by their place, as the engine describes them first: the same on every make of gamepad.
const _JOYPAD_BUTTONS := {
	JOY_BUTTON_A: "Bottom action",
	JOY_BUTTON_B: "Right action",
	JOY_BUTTON_X: "Left action",
	JOY_BUTTON_Y: "Top action",
	JOY_BUTTON_BACK: "Back",
	JOY_BUTTON_GUIDE: "Guide",
	JOY_BUTTON_START: "Start",
	JOY_BUTTON_LEFT_STICK: "Left stick press",
	JOY_BUTTON_RIGHT_STICK: "Right stick press",
	JOY_BUTTON_LEFT_SHOULDER: "Left shoulder",
	JOY_BUTTON_RIGHT_SHOULDER: "Right shoulder",
	JOY_BUTTON_DPAD_UP: "D-pad up",
	JOY_BUTTON_DPAD_DOWN: "D-pad down",
	JOY_BUTTON_DPAD_LEFT: "D-pad left",
	JOY_BUTTON_DPAD_RIGHT: "D-pad right",
	JOY_BUTTON_MISC1: "Misc",
	JOY_BUTTON_PADDLE1: "Paddle 1",
	JOY_BUTTON_PADDLE2: "Paddle 2",
	JOY_BUTTON_PADDLE3: "Paddle 3",
	JOY_BUTTON_PADDLE4: "Paddle 4",
	JOY_BUTTON_TOUCHPAD: "Touchpad",
}

# Gamepad axes: the names of the negative and the positive direction (a trigger has only the positive one).
const _JOYPAD_AXES := {
	JOY_AXIS_LEFT_X: ["Left stick left", "Left stick right"],
	JOY_AXIS_LEFT_Y: ["Left stick up", "Left stick down"],
	JOY_AXIS_RIGHT_X: ["Right stick left", "Right stick right"],
	JOY_AXIS_RIGHT_Y: ["Right stick up", "Right stick down"],
	JOY_AXIS_TRIGGER_LEFT: ["Left trigger", "Left trigger"],
	JOY_AXIS_TRIGGER_RIGHT: ["Right trigger", "Right trigger"],
}

# The signs of the keypad keys that the engine names by words.
const _KEYPAD_SIGNS := {"Add": "+", "Subtract": "-", "Multiply": "*", "Divide": "/", "Period": "."}

static var _token: RegEx


## [param text] with each token replaced by the names of its actions (see the class description). Translate the text
## first: the translation keeps the tokens, and the names are translated by themselves.
static func format(text: String) -> String:
	if _token == null:
		_token = RegEx.create_from_string(TOKEN_PATTERN)
	var result := ""
	var start := 0
	for found in _token.search_all(text):
		result += text.substr(start, found.get_start() - start) + _format_token(found.get_string(1), found.get_string())
		start = found.get_end()
	return result + text.substr(start)


## The name of the first key or mouse button of [param action]; for an action with neither, the name of its first event
## ([method of_event]); [constant UNBOUND] translated if it has no events, empty if the action is missing.
static func of_action(action: StringName) -> String:
	if not InputMap.has_action(action):
		return ""
	var event := _get_first_named_event(action)
	if event == null:
		var events := InputMap.action_get_events(action)
		if events.is_empty():
			return _translate(UNBOUND)
		event = events[0]
	return of_event(event)


## The name of [param event]: a key with its modifiers ([code]Ctrl+S[/code]) by the player's keyboard layout, a mouse
## button by its short name, a gamepad button or a direction of a gamepad axis by its place, all translated; anything
## else as the engine writes it.
static func of_event(event: InputEvent) -> String:
	var key := event as InputEventKey
	if key != null:
		var keycode := key.keycode
		var physical := keycode == KEY_NONE and key.physical_keycode != KEY_NONE
		if physical:
			keycode = _get_layout_keycode(key.physical_keycode)
		if keycode == KEY_NONE:
			keycode = key.key_label
		if keycode == KEY_NONE:
			keycode = key.unicode as Key
		var modifiers := _get_modifiers_text(key, keycode)
		var text := _get_key_name(keycode)
		# The engine checks location only for physical bindings; logical keys match either side.
		if physical and key.location == KEY_LOCATION_LEFT:
			text = _translate(LEFT_KEY) % text
		elif physical and key.location == KEY_LOCATION_RIGHT:
			text = _translate(RIGHT_KEY) % text
		return modifiers + text
	var button := event as InputEventMouseButton
	if button != null and _MOUSE_BUTTONS.has(button.button_index):
		return _get_modifiers_text(button) + _translate(_MOUSE_BUTTONS[button.button_index])
	var pad_button := event as InputEventJoypadButton
	if pad_button != null and _JOYPAD_BUTTONS.has(pad_button.button_index):
		return _translate(_JOYPAD_BUTTONS[pad_button.button_index])
	var motion := event as InputEventJoypadMotion
	if motion != null and _JOYPAD_AXES.has(motion.axis):
		return _translate(_JOYPAD_AXES[motion.axis][0 if motion.axis_value < 0.0 else 1])
	return event.as_text()


## The mouse names that go through the translation, [constant WHEEL] among them: a game that translates its interface
## gives them its own words.
static func get_mouse_names() -> PackedStringArray:
	var names := PackedStringArray(_MOUSE_BUTTONS.values())
	names.append(WHEEL)
	return names


## The gamepad names that go through the translation: the buttons and the directions of the sticks and triggers.
static func get_gamepad_names() -> PackedStringArray:
	var names := PackedStringArray(_JOYPAD_BUTTONS.values())
	for pair: Array in _JOYPAD_AXES.values():
		for name: String in pair:
			if not names.has(name):
				names.append(name)
	return names


static func _translate(text: String) -> String:
	return TranslationServer.translate(text, CONTEXT)


## The name of [param keycode]: the sign it types for a printable key ([code]S[/code], [code]Ñ[/code], [code][[/code]),
## else the engine's name of the key, translated; empty for no key.
static func _get_key_name(keycode: Key) -> String:
	if keycode > KEY_SPACE and keycode < KEY_SPECIAL:
		return String.chr(keycode).to_upper()
	var text := OS.get_keycode_string(keycode)
	if text.is_empty():
		return text
	if text.begins_with("Kp "):
		var rest := text.substr(3)
		return _translate(KEYPAD_KEY) % _KEYPAD_SIGNS.get(rest, _translate(rest))
	return _translate(text)


static func _format_token(body: String, token: String) -> String:
	var together := body.contains("+")
	var actions := body.split("+" if together else "/")
	var names := PackedStringArray()
	for action in actions:
		if not InputMap.has_action(action):
			return token
		names.append(of_action(action))
	if _is_wheel_pair(actions):
		return _translate(WHEEL)
	if together and Array(names).all(func(name: String) -> bool: return name.length() == 1):
		return "".join(names)
	return "/".join(names)


## Two actions on the wheel without modifiers, one up and one down.
static func _is_wheel_pair(actions: PackedStringArray) -> bool:
	if actions.size() != 2:
		return false
	var buttons := []
	for action in actions:
		var button := _get_first_named_event(action) as InputEventMouseButton
		if button == null or button.get_modifiers_mask() != 0:
			return false
		buttons.append(button.button_index)
	buttons.sort()
	return buttons == [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]


static func _get_first_named_event(action: StringName) -> InputEvent:
	for event in InputMap.action_get_events(action):
		if event is InputEventKey or event is InputEventMouseButton:
			return event
	return null


## [code]Ctrl+[/code] and the like, translated, before the name of a key or a button; empty without modifiers.
## The modifier that is itself [param keycode] is omitted, so a recorded Shift press is not named Shift+Shift.
static func _get_modifiers_text(event: InputEventWithModifiers, keycode: Key = KEY_NONE) -> String:
	var text := ""
	for pair: Array in [[event.ctrl_pressed, KEY_CTRL], [event.shift_pressed, KEY_SHIFT],
			[event.alt_pressed, KEY_ALT], [event.meta_pressed, KEY_META]]:
		if pair[0] and pair[1] != keycode:
			text += _translate(OS.get_keycode_string(pair[1])) + "+"
	return text


## The key at the place [param physical] in the player's layout. A run without a window has no layouts (and the engine
## reports every question about them): there the place names the key.
static func _get_layout_keycode(physical: Key) -> Key:
	if DisplayServer.get_name() == "headless":
		return physical
	var keycode := DisplayServer.keyboard_get_keycode_from_physical(physical)
	return keycode if keycode != KEY_NONE else physical
