@tool
class_name NetConnectionOverlay
extends CanvasLayer
## What a player's game shows of its connection to the server: the first connection with a button to give up, a lost
## connection with the time left to come back and a button to leave, and why the player's part ended, with a button to
## go on. Hidden while the game plays connected. Put it in the player's game, give it the [member session], and go to
## the game's menu on [signal finished].
##
## The overlay has no theme of its own: its [member panel] takes the project's theme, or the one the game sets on it.
## Its layer is above a loading screen's; to take clicks and keys while such a screen is up, the [member panel] must be
## registered with the screen (the levels adapter does it with its register_overlay()). It works while the tree is
## paused.
##
## While the connection is lost the game goes on, so the overlay takes no focus then: a key of play never presses
## [b]Leave[/b]. The player clicks it, or moves the focus into it first. The message of the end takes the focus at once:
## play is over then.

## The player's part is over for [param reason]: at once when the player left or the server was stopped here, otherwise
## once the player has read why and pressed the button, unless the session started again before that. Go to the
## game's menu then.
signal finished(reason: NetSession.CloseReason)

# What the overlay shows.
enum _Shown { NONE, CONNECTING, LOST, CLOSED }

## The session of the player's game.
@export var session: NetSession:
	set(value):
		if session == value:
			return
		_unwatch()
		session = value
		if Engine.is_editor_hint():
			return
		_watch()
		if is_node_ready():
			_show_state()

## Show the overlay while the game connects for the first time, with a button to give up. Off: for a game that shows
## its own screen then.
@export var show_while_connecting := true

@export_group("Texts")
## While the game connects for the first time.
@export var connecting_text := "Connecting to the server…"
## While the connection is lost.
@export var lost_text := "Connection lost"
## Under [member lost_text]: a format string with the whole seconds left to come back.
@export var time_left_format := "You can come back for %d s more"
## The end: the connection was lost and the time to come back ran out.
@export var timeout_text := "Could not come back to the game"
## The end: the server no longer keeps the player's place.
@export var token_expired_text := "The time to come back has run out"
## The end: another game on this computer plays as this player right now.
@export var slot_busy_text := "Another game on this computer plays as this player"
## The end: the server runs another version of the game.
@export var version_text := "The server runs another version of the game"
## The end: the server has no place for one more player.
@export var full_text := "The server is full"
## The end: the server did not take the player in.
@export var connect_failed_text := "Could not connect to the server"
## The end: the server stopped.
@export var server_stopped_text := "The server has stopped"
## The end: a packet could not be read.
@export var protocol_error_text := "The connection failed"

@export_group("Nodes")
## What takes clicks: the visible part of the overlay. Register this one with a loading screen.
@export var panel: Control:
	set(value):
		panel = value
		update_configuration_warnings()
## The line of what is going on.
@export var message_label: Label:
	set(value):
		message_label = value
		update_configuration_warnings()
## The time left to come back.
@export var time_label: Label:
	set(value):
		time_label = value
		update_configuration_warnings()
## Leaves the session: gives up the first connection, or leaves while the connection is lost.
@export var leave_button: Button:
	set(value):
		leave_button = value
		update_configuration_warnings()
## Goes on after the message of the end.
@export var confirm_button: Button:
	set(value):
		confirm_button = value
		update_configuration_warnings()

var _shown := _Shown.NONE
# The game's own text for the next end ([method set_close_message]).
var _close_message := ""
# Why the part ended, while its message is shown.
var _end_reason := NetSession.CloseReason.NONE
# The whole seconds the time line shows; −1 to write it again.
var _seconds := -1


func _ready() -> void:
	if Engine.is_editor_hint():
		set_process(false)
		return
	if not _has_nodes():
		push_error("NetConnectionOverlay: assign the panel, the labels and the buttons.")
		return
	# The time line is composed of a translation and a number; it cannot be translated as a whole.
	time_label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	leave_button.pressed.connect(_on_leave_pressed)
	confirm_button.pressed.connect(_on_confirm_pressed)
	_show_state()


## The next end of the session shows [param text] (translated as the other texts are) and waits for the button,
## whatever the reason; an empty text takes it back. A game that ends the player's part for a reason of its own gives
## the reason first: the levels adapter's following_failed comes right before it leaves the session.
func set_close_message(text: String) -> void:
	_close_message = text


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and _shown == _Shown.LOST:
		_seconds = -1
		_show_time()


func _process(_delta: float) -> void:
	if Engine.is_editor_hint():
		return
	_show_time()


func _watch() -> void:
	if session == null:
		return
	session.state_changed.connect(_on_state_changed)
	session.closed.connect(_on_closed)
	session.tree_exited.connect(_on_session_gone)


func _unwatch() -> void:
	if not is_instance_valid(session) or not session.state_changed.is_connected(_on_state_changed):
		return
	session.state_changed.disconnect(_on_state_changed)
	session.closed.disconnect(_on_closed)
	session.tree_exited.disconnect(_on_session_gone)


# Shows what the session's state asks for; the end of a session that is over already is the game's to know.
func _show_state() -> void:
	if not _has_nodes():
		return
	var state := session.get_state() if session != null else NetSession.State.IDLE
	match state:
		NetSession.State.CONNECTING:
			_show(_Shown.CONNECTING if show_while_connecting else _Shown.NONE)
		NetSession.State.LOST, NetSession.State.RECONNECTING:
			_show(_Shown.LOST)
		_:
			_show(_Shown.NONE)


func _on_state_changed(state: NetSession.State) -> void:
	# The end is shown on [signal NetSession.closed], the session's last word: a game may start it again from there.
	if state != NetSession.State.CLOSED:
		_show_state()


func _on_closed(reason: NetSession.CloseReason) -> void:
	if not _has_nodes():
		return
	var text := _close_message if not _close_message.is_empty() else _reason_text(reason)
	_close_message = ""
	if text.is_empty():
		_show(_Shown.NONE)
		finished.emit(reason)
		return
	_end_reason = reason
	_show(_Shown.CLOSED)
	message_label.text = text
	confirm_button.grab_focus()


func _on_session_gone() -> void:
	# Taken out of the tree, the session ends without a word.
	if _has_nodes() and _shown != _Shown.CLOSED:
		_show(_Shown.NONE)


func _on_leave_pressed() -> void:
	if session != null:
		session.leave()


func _on_confirm_pressed() -> void:
	if _shown != _Shown.CLOSED:
		return
	var reason := _end_reason
	_show(_Shown.NONE)
	finished.emit(reason)


func _show(shown: _Shown) -> void:
	_shown = shown
	visible = shown != _Shown.NONE
	match shown:
		_Shown.CONNECTING:
			message_label.text = connecting_text
		_Shown.LOST:
			message_label.text = lost_text
	time_label.visible = shown == _Shown.LOST
	leave_button.visible = shown == _Shown.CONNECTING or shown == _Shown.LOST
	confirm_button.visible = shown == _Shown.CLOSED
	if shown != _Shown.CLOSED:
		_end_reason = NetSession.CloseReason.NONE
	# The focus stays only where the player put it while the connection is lost; the end's button takes it itself.
	if shown == _Shown.CONNECTING or shown == _Shown.NONE:
		var focus := panel.get_viewport().gui_get_focus_owner() if panel.is_inside_tree() else null
		if focus != null and panel.is_ancestor_of(focus):
			focus.release_focus()
	_seconds = -1
	set_process(shown == _Shown.LOST)
	_show_time()


func _show_time() -> void:
	if _shown != _Shown.LOST or session == null:
		return
	var seconds := ceili(session.get_return_time_left())
	if seconds != _seconds:
		_seconds = seconds
		time_label.text = tr(time_left_format) % seconds


# The text of the end for [param reason]; empty when there is nothing to tell: the player left, or the server was
# stopped here.
func _reason_text(reason: NetSession.CloseReason) -> String:
	match reason:
		NetSession.CloseReason.TIMEOUT:
			return timeout_text
		NetSession.CloseReason.TOKEN_EXPIRED:
			return token_expired_text
		NetSession.CloseReason.SLOT_BUSY:
			return slot_busy_text
		NetSession.CloseReason.VERSION:
			return version_text
		NetSession.CloseReason.FULL:
			return full_text
		NetSession.CloseReason.CONNECT_FAILED:
			return connect_failed_text
		NetSession.CloseReason.SERVER_STOPPED:
			return server_stopped_text
		NetSession.CloseReason.PROTOCOL_ERROR:
			return protocol_error_text
	return ""


func _has_nodes() -> bool:
	return panel != null and message_label != null and time_label != null and leave_button != null \
			and confirm_button != null


func _get_configuration_warnings() -> PackedStringArray:
	var warnings := PackedStringArray()
	if not _has_nodes():
		warnings.append("Assign the panel, the message and time labels and the leave and confirm buttons.")
	return warnings
