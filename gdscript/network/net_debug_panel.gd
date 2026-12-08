class_name DemoNetDebugPanel
extends CanvasLayer
## The network demo's debug panel: what the network does now, from the sessions' debug facts
## ([method NetSession.get_debug_facts]), in monospace on a dark panel that stays readable in a recording. A player's
## game shows its own connection, its copies and its predictions; a server, and a host's game, the table of its
## players. Hidden at first: [constant TOGGLE_ACTION] (F3) shows and hides it, and [code]--net-debug[/code] on the
## command line shows it from the start. Its text is numbers and short fixed labels, and is not translated.

## The input action that shows and hides the panel.
const TOGGLE_ACTION := &"toggle_net_debug"
## The command line switch (after [code]--[/code]) that shows the panel from the start.
const SWITCH := "net-debug"
## How often the text is made again, s.
const REFRESH_SECONDS := 0.25

# A row of the server's table of players: its id, name and state; the round trip, ms; the share of lost packets
# that came and that were sent, %; the bytes sent a second, kB; the share of the player's budget they took ("off" with
# no budget); the objects the player sees and those with something still to send; the input frames queued and
# dropped; the commands run and refused.
const _TABLE := "%2s %-8s %-6s %4s %-9s %5s %6s %-9s %-6s %s"

## The session of the player's game whose connection the panel shows; null for none (a dedicated server).
@export var session: NetSession
## The serving session whose players the panel lists; null for none (a game that joined another computer).
@export var server_session: NetSession
## The label the text goes to.
@export var label: Label

## Whether the panel shows at all. A host turns its server's own panel off: its game's panel lists the players. Set
## before the panel is ready.
var enabled := true

var _wait := 0.0


func _ready() -> void:
	# The panel goes on while a host's game holds the pause.
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = enabled and DemoNetGame.has_switch(SWITCH)
	if label != null:
		label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		label.text = make_text()


func _unhandled_input(event: InputEvent) -> void:
	if enabled and InputMap.has_action(TOGGLE_ACTION) and event.is_action_pressed(TOGGLE_ACTION):
		visible = not visible
		_wait = 0.0
		get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	if not visible or label == null:
		return
	_wait -= delta
	if _wait > 0.0:
		return
	_wait = REFRESH_SECONDS
	label.text = make_text()


## The panel's text now: the player's game first, then the server.
func make_text() -> String:
	var lines := PackedStringArray()
	if session != null:
		lines.append_array(_player_lines(session.get_debug_facts()))
	if server_session != null:
		if not lines.is_empty():
			lines.append("")
		lines.append_array(_server_lines(server_session.get_debug_facts()))
	return "\n".join(lines)


# The player's game: its connection, its copies, its predictions, its commands and its network time.
static func _player_lines(facts: Dictionary) -> PackedStringArray:
	var lines := PackedStringArray()
	if not facts.has("role"):
		lines.append("PLAYER  %s" % facts.get("state", "?"))
		return lines
	var copies: Dictionary = facts.get("copies", {})
	lines.append("PLAYER  %s #%d  %s  tick %d" % [facts.get("name", ""), facts.get("slot", 0), facts.state, facts.tick])
	lines.append("round trip %s   loss in %s  out %s   late %s" % [_ms(facts.round_trip_ms),
			_percent(facts.loss_in_pct), _percent(facts.loss_out_pct), _percent(facts.get("late_in_pct", -1.0))])
	lines.append("in  %3d pk/s %9s   out %3d pk/s %9s" % [facts.packets_in_s, _rate(facts.bytes_in_s),
			facts.packets_out_s, _rate(facts.bytes_out_s)])
	lines.append("buffer %5.1f of %4.1f ticks   level %d" % [facts.buffer_ticks, facts.display_delay_ticks,
			facts.get("followed", 0)])
	lines.append("copies   predicted %d  controlled %d  observed %d" % [copies.get("predicted", 0),
			copies.get("controlled", 0), copies.get("observer", 0)])
	lines.append("corrected %d  last %.3f m %s" % [facts.get("corrections", 0), facts.get("last_correction_m", 0.0),
			facts.get("last_correction_reason", "")])
	lines.append("set back %d   sent again, differs %d" % [facts.get("set_back", 0), facts.get("resent_differ", 0)])
	lines.append("commands %d, waiting %d   frames waiting %d" % [facts.get("commands_sent", 0),
			facts.get("commands_waiting", 0), facts.get("frames_waiting", 0)])
	lines.append(_time_line(facts))
	return lines


# The server: its tick, its objects, its network time and a row for each player.
static func _server_lines(facts: Dictionary) -> PackedStringArray:
	var lines := PackedStringArray()
	if not facts.has("role"):
		lines.append("SERVER  %s" % facts.get("state", "?"))
		return lines
	lines.append("SERVER  tick %d  objects %d  levels %d" % [facts.tick, facts.get("objects", 0),
			facts.get("spaces", []).size() - 1])
	lines.append(_time_line(facts))
	lines.append(_TABLE % ["id", "player", "state", "rtt", "loss i/o", "kB/s", "budget", "seen/wait", "q/drop",
			"run/refused"])
	for slot: Dictionary in facts.get("slots", []):
		var queued := 0
		for frames: int in slot.get("frames_queued", {}).values():
			queued = maxi(queued, frames)
		var budget: float = slot.budget_use_pct
		lines.append(_TABLE % [slot.id, str(slot.name).left(8), slot.state,
				str(slot.round_trip_ms) if slot.round_trip_ms >= 0 else "?",
				"%s/%s" % [_number(slot.loss_in_pct), _number(slot.loss_out_pct)],
				"%.1f" % (slot.bytes_out_s / 1000.0), _number(budget, "%") if budget >= 0.0 else "off",
				"%d/%d" % [slot.get("seen", 0), slot.get("waiting", 0)], "%d/%d" % [queued, slot.dropped_frames],
				"%d/%d" % [slot.commands_run, slot.commands_refused]])
	return lines


static func _time_line(facts: Dictionary) -> String:
	var time: Dictionary = facts.get("net_time_usec", {})
	return "network time per frame  mean %d  p99 %d  max %d µs" % [time.get("mean", 0), time.get("p99", 0),
			time.get("max", 0)]


static func _ms(value: int) -> String:
	return "%d ms" % value if value >= 0 else "? ms"


static func _percent(value: float) -> String:
	return _number(value, " %")


# [param value] with one decimal and [param unit]; "?" for an unknown value (below zero).
static func _number(value: float, unit := "") -> String:
	return "%.1f%s" % [value, unit] if value >= 0.0 else "?"


static func _rate(bytes: int) -> String:
	return "%.1f kB/s" % (bytes / 1000.0) if bytes >= 1000 else "%d B/s" % bytes
