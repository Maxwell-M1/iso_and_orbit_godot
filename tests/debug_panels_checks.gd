extends "res://tests/check_suite.gd"
## Debug panels: paths into the data, formats, units and judged colors; places of fixed width that keep the panel's
## size while its values change, in any interface language; a panel that grows for a wider value and keeps that size
## while shown; a hidden panel reads nothing, a shown one reads its data at its rate and draws only when something has
## changed; text sizes in pixels of the screen whatever the scale of the interface, one size setting for every panel of
## the shared style, every size readable on a background unless the style makes it thin or bare; the engine's values;
## the toggle action shared by several panels; warnings about a layout the panel cannot show; graphs, tables and the
## last lines of a log; previews of a layout; a dock that keeps the panels apart in the corners; the scripts of the
## package form no cycle of references.

const TOGGLE := &"debug_panels_check_toggle"
## The folder of the package whose scripts [method _check_no_script_cycles] looks at.
const PACKAGE := "res://addons/iso_orbit/debug_panels/"
const FRAME_TIME := "res://addons/iso_orbit/debug_panels/layouts/frame_time.tres"

# A source of data whose method counts its calls.
const COUNTING_SOURCE := "extends Node\nvar calls := 0\nvar facts := {}\n" \
		+ "func get_facts() -> Dictionary:\n\tcalls += 1\n\treturn facts\n"
# A panel that counts how often it is drawn.
const COUNTING_PANEL := "extends DebugPanel\nvar draws := 0\nfunc _draw() -> void:\n\tdraws += 1\n\tsuper()\n"
# A source of data with two methods that count their calls.
const TWO_METHOD_SOURCE := "extends Node\nvar facts := {}\nvar lines := PackedStringArray()\nvar fact_calls := 0\n" \
		+ "var line_calls := 0\nfunc get_facts() -> Dictionary:\n\tfact_calls += 1\n\treturn facts\n" \
		+ "func get_lines() -> PackedStringArray:\n\tline_calls += 1\n\treturn lines\n"


func _checks() -> Array[Callable]:
	return [_check_paths, _check_formats, _check_tones, _check_stable_width, _check_languages, _check_growth,
			_check_hidden_reads_nothing, _check_draws_on_change, _check_screen_pixels, _check_size_setting,
			_check_engine_values, _check_toggle, _check_warnings, _check_widget_paths, _check_graph, _check_table,
			_check_log, _check_preview, _check_content_corner, _check_columns_line_up, _check_missing_paths,
			_check_dock, _check_no_script_cycles]


func _check_paths() -> void:
	print("Debug panels: paths into the data")
	var node := Node.new()
	node.name = "Probe"
	var data := {"a": {"list": [10, 20, 30]}, "node": node, "text": "x"}
	var read := func(path: String) -> Variant: return DebugPanelCell.read(data, path.split("/", false))
	_expect(read.call("a/list/1") == 20, "a key, then an index")
	_expect(read.call("a/list/-1") == 30, "an index from the end")
	_expect(read.call("a/list/3") == null and read.call("a/list/x") == null, "an index outside or not a number: none")
	_expect(read.call("node/name") == &"Probe", "a property of an object")
	_expect(read.call("node/get_child_count()") == 0, "a method of an object")
	_expect(read.call("node/no_such_method()") == null and read.call("missing/key") == null, "a missing part: none")
	_expect(read.call("text/0") == null, "no parts inside a text")
	_expect(read.call("") == data, "an empty path: the data itself")
	node.free()


func _check_formats() -> void:
	print("Debug panels: formats")
	_expect(DebugPanelValue.get_format_kind("%5.2f") == "n" and DebugPanelValue.get_format_kind("#%d") == "n",
			"formats of numbers")
	_expect(DebugPanelValue.get_format_kind("%s") == "s" and DebugPanelValue.get_format_kind("%d %%") == "n",
			"a format of any value, a percent sign written twice")
	for wrong: String in ["", "abc", "%d/%d", "%q", "%*d"]:
		_expect(DebugPanelValue.get_format_kind(wrong).is_empty(), "not a usable format: \"%s\"" % wrong)
	var value := _value("", "%.1f")
	_expect(value.format_value(12.345) == "12.3" and value.format_value(7) == "7.0", "decimals of a number")
	value.scale = 0.001
	_expect(value.format_value(1534) == "1.5", "a scale before the format")
	value.negative_unknown = true
	_expect(value.format_value(-1) == "?" and value.format_value(null) == "?", "unknown values")
	_expect(value.format_value("CONNECTED") == "CONNECTED", "a text in a format of numbers: as it is")
	value = _value("", "#%d")
	_expect(value.format_value(3.7) == "#3", "a format with text around the number")
	value.format = "%q"
	_expect(value.format_value(5) == "5", "an unusable format: the value as it is")
	var signed := _value("", "%+.2f")
	var tenths := _value("", "%.1f")
	_expect(signed.format_value(-0.001) == "+0.00" and tenths.format_value(-0.04) == "0.0"
			and tenths.format_value(-0.06) == "-0.1" and _value("", "%d").format_value(-3) == "-3",
			"a negative number rounded to zero is written as zero")


func _check_tones() -> void:
	print("Debug panels: judged values")
	var loss := _value("", "%.1f")
	loss.judge = DebugPanelCell.Judge.HIGH_IS_BAD
	loss.warn_at = 5.0
	loss.bad_at = 20.0
	loss.negative_unknown = true
	_expect(loss.get_tone(1.0) == DebugPanelCell.Tone.GOOD and loss.get_tone(5.0) == DebugPanelCell.Tone.WARN
			and loss.get_tone(25) == DebugPanelCell.Tone.BAD, "high is bad: good, warning, bad")
	_expect(loss.get_tone(-1) == DebugPanelCell.Tone.UNKNOWN and loss.get_tone(null) == DebugPanelCell.Tone.UNKNOWN,
			"unknown values")
	_expect(loss.get_tone("text") == DebugPanelCell.Tone.PLAIN, "a text is not judged")
	var fps := _value("", "%.2f")
	fps.judge = DebugPanelCell.Judge.LOW_IS_BAD
	fps.warn_at = 50.0
	fps.bad_at = 30.0
	_expect(fps.get_tone(60.0) == DebugPanelCell.Tone.GOOD and fps.get_tone(40.0) == DebugPanelCell.Tone.WARN
			and fps.get_tone(30.0) == DebugPanelCell.Tone.BAD, "low is bad: good, warning, bad")
	var bar := DebugPanelBar.new()
	bar.max_value = 20.0
	bar.negative_unknown = true
	_expect(is_equal_approx(bar.get_fill(5.0), 0.25) and bar.get_fill(40.0) == 1.0 and bar.get_fill(-3.0) < 0.0,
			"a bar's fill, full past its end, empty for an unknown value")


## Values of every length within their samples, unknown ones, texts in chips: the panel keeps its size.
func _check_stable_width() -> void:
	print("Debug panels: places of a fixed width")
	var panel := _add_panel(_network_layout())
	var sizes: Array[Vector2] = []
	for facts: Dictionary in [
			{"state": "CONNECTED", "name": "Wanderer", "rtt": 9, "loss": 0.0, "kb": 0},
			{"state": "CONNECTING", "name": "W", "rtt": 1234, "loss": 99.9, "kb": 98765},
			{"state": "CLOSED", "name": "Another long name", "rtt": -1, "loss": -1.0, "kb": 5},
			{}]:
		panel.set_data(facts)
		panel.refresh()
		sizes.append(panel.get_combined_minimum_size())
	print("  sizes: ", sizes)
	_expect(sizes[0].x > 0.0 and sizes[0].y > 0.0, "the panel has a size")
	_expect(sizes.count(sizes[0]) == sizes.size(), "the size stays the same for every value")
	panel.free()


## The texts of a panel are not translated: its size and texts stay in another interface language.
func _check_languages() -> void:
	print("Debug panels: another interface language")
	var locale := TranslationServer.get_locale()
	var layout := _network_layout()
	# A label that the interface translates.
	(layout.widgets[1] as DebugPanelSection).rows[0].label = "Settings"
	var panel := _add_panel(layout)
	panel.set_data({"rtt": 12})
	panel.refresh()
	var english := panel.get_combined_minimum_size()
	TranslationServer.set_locale("ru")
	_expect(tr("Settings") != "Settings", "the label has a translation")
	panel.visible = false
	panel.visible = true
	var russian := panel.get_combined_minimum_size()
	TranslationServer.set_locale(locale)
	_expect(russian == english, "the same size in Russian: %s, %s" % [english, russian])
	panel.free()


## A value wider than its place widens the panel, which keeps the width while shown; a clipped value cuts instead.
func _check_growth() -> void:
	print("Debug panels: wider values")
	var panel := _add_panel(_network_layout())
	panel.set_data({"rtt": 12})
	panel.refresh()
	var start := panel.get_combined_minimum_size()
	panel.set_data({"rtt": 123456789})
	panel.refresh()
	var wide := panel.get_combined_minimum_size()
	panel.set_data({"rtt": 12})
	panel.refresh()
	var after := panel.get_combined_minimum_size()
	_expect(wide.x > start.x and wide.y == start.y, "a number wider than its sample widens the panel")
	_expect(after == wide, "a narrower value later does not shrink it")
	panel.visible = false
	panel.visible = true
	_expect(panel.get_combined_minimum_size() == start, "shown again, the panel is as wide as its samples")
	panel.set_data({"name": "A name much longer than its sample"})
	panel.refresh()
	_expect(panel.get_combined_minimum_size() == start, "a clipped text keeps its place")
	panel.free()


## A hidden panel reads nothing; a shown one reads at once and then at its rate.
func _check_hidden_reads_nothing() -> void:
	print("Debug panels: a hidden panel")
	var source := _make_script(COUNTING_SOURCE).new() as Node
	_tree.root.add_child(source)
	var panel := DebugPanel.new()
	panel.visible = false
	panel.layout = _network_layout()
	panel.source_node = source
	panel.source_method = &"get_facts"
	panel.refresh_seconds = 0.05
	_tree.root.add_child(panel)
	await _frames(30)
	_expect(source.get(&"calls") == 0 and not panel.is_processing(), "hidden: no reads, no processing")
	panel.visible = true
	_expect(source.get(&"calls") == 1, "shown: read at once")
	var start := Time.get_ticks_usec()
	while Time.get_ticks_usec() - start < 300_000:
		await _tree.process_frame
	var calls: int = source.get(&"calls")
	print("  reads in 0.3 s at 0.05 s: %d" % calls)
	_expect(calls >= 5 and calls <= 9, "reads at its rate")
	panel.visible = false
	calls = source.get(&"calls")
	await _frames(30)
	_expect(source.get(&"calls") == calls, "hidden again: no more reads")
	panel.free()
	source.free()


## The same values draw nothing again; a changed one draws once.
func _check_draws_on_change() -> void:
	print("Debug panels: drawing only changes")
	var panel := _make_script(COUNTING_PANEL).new() as DebugPanel
	panel.layout = _network_layout()
	panel.source = DebugPanel.Source.CODE
	_tree.root.add_child(panel)
	panel.set_data({"rtt": 20, "loss": 1.0})
	panel.refresh()
	await _frames(2)
	var draws: int = panel.get(&"draws")
	for index in 5:
		panel.refresh()
		await _frames(1)
	_expect(panel.get(&"draws") == draws, "the same values: not drawn again (%d draws)" % draws)
	panel.set_data({"rtt": 21, "loss": 1.0})
	panel.refresh()
	await _frames(2)
	_expect(panel.get(&"draws") == draws + 1, "a changed value: drawn once")
	panel.set_data({"rtt": 21, "loss": 30.0})
	panel.refresh()
	await _frames(2)
	_expect(panel.get(&"draws") == draws + 2, "a changed color: drawn once")
	panel.free()


## The text is as high on the screen whatever the scale of the interface.
func _check_screen_pixels() -> void:
	print("Debug panels: pixels of the screen")
	var root := _tree.root
	var factor := root.content_scale_factor
	var panel := _add_panel(_network_layout())
	panel.set_data({"rtt": 12})
	var screen := {}
	for scale: float in [1.0, 0.5, 2.0]:
		root.content_scale_factor = scale
		panel.refresh()
		var pixels: float = (root.get_final_transform() * panel.get_global_transform_with_canvas()).get_scale().y
		screen[scale] = panel.get_combined_minimum_size() * pixels
	root.content_scale_factor = factor
	print("  sizes on the screen: ", screen)
	for scale: float in [0.5, 2.0]:
		var ratio: Vector2 = screen[scale] / screen[1.0]
		_expect(absf(ratio.x - 1.0) < 0.08 and absf(ratio.y - 1.0) < 0.08,
				"interface scale %.1f: the same size on the screen (%.3f, %.3f)" % [scale, ratio.x, ratio.y])
	panel.free()


## One change of the shared style resizes every panel without a style of its own. Every size, the smallest too, has
## regular text on the background; a style can make a size thin and bare (text with a shadow over the game).
func _check_size_setting() -> void:
	print("Debug panels: the size setting")
	var shared := load(DebugPanelStyle.DEFAULT_PATH) as DebugPanelStyle
	_expect(shared != null and shared.size == DebugPanelStyle.Size.MEDIUM, "the shared style is medium")
	if shared == null:
		return
	var first := _add_panel(_network_layout())
	var second := _add_panel(_network_layout())
	var heights := {}
	for size: DebugPanelStyle.Size in [DebugPanelStyle.Size.TINY, DebugPanelStyle.Size.SMALL,
			DebugPanelStyle.Size.MEDIUM, DebugPanelStyle.Size.LARGE]:
		shared.size = size
		heights[size] = [first.get_combined_minimum_size().y, second.get_combined_minimum_size().y]
	shared.size = DebugPanelStyle.Size.MEDIUM
	print("  heights by size: ", heights)
	var order: Array = heights.values()
	_expect(order[0][0] < order[1][0] and order[1][0] < order[2][0] and order[2][0] < order[3][0],
			"each size is larger than the one before")
	_expect(order.all(func(pair: Array) -> bool: return pair[0] == pair[1]), "both panels follow the setting")
	var tiny := shared.duplicate() as DebugPanelStyle
	tiny.size = DebugPanelStyle.Size.TINY
	var look := DebugPanel.Look.new(tiny)
	_expect(not look.font is FontVariation and look.background != null and look.shadow_offset == Vector2.ZERO
			and look.font_size == tiny.tiny_px, "tiny: regular text on a background, %d px" % look.font_size)
	tiny.thin_sizes = 1 << DebugPanelStyle.Size.TINY
	tiny.bare_sizes = 1 << DebugPanelStyle.Size.TINY
	look = DebugPanel.Look.new(tiny)
	_expect(look.font is FontVariation and (look.font as FontVariation).variation_embolden < 0.0
			and look.background == null and look.shadow_offset != Vector2.ZERO,
			"tiny made thin and bare by the style: thin text with a shadow, no background")
	look = DebugPanel.Look.new(shared)
	_expect(not look.font is FontVariation and look.background != null, "medium: regular text on a background")
	_expect(look.font_size == shared.medium_px, "medium: %d px" % look.font_size)
	first.free()
	second.free()


func _check_engine_values() -> void:
	print("Debug panels: the engine's values")
	# Hidden, so that its own refreshes do not start the frames over meanwhile.
	var panel := DebugPanel.new()
	panel.source = DebugPanel.Source.ENGINE
	panel.visible = false
	_tree.root.add_child(panel)
	panel.get_engine_facts()
	await _frames(10)
	var facts := panel.get_engine_facts()
	print("  facts: ", facts)
	_expect(facts.fps > 0.0 and facts.frame_ms > 0.0 and is_equal_approx(facts.fps * facts.frame_ms, 1000.0),
			"frames per second and frame time over the frames since the last read")
	_expect(facts.nodes > 0 and facts.objects > 0 and facts.memory_mib > 0.0, "counts of nodes and objects, memory")
	# The package's layout of the frame rate and time.
	panel.layout = load(FRAME_TIME) as DebugPanelLayout
	_expect(panel.layout != null and panel._get_configuration_warnings().is_empty(),
			"the frame time layout loads and needs nothing more")
	panel.visible = true
	_expect(panel.get_combined_minimum_size().y > 0.0, "it shows")
	# Shown, it times its frames: the longest is at least as long as their mean.
	panel.get_engine_facts()
	await _frames(10)
	facts = panel.get_engine_facts()
	_expect(facts.frame_ms_max >= facts.frame_ms * 0.9,
			"the longest frame, %.2f ms, is no shorter than the mean, %.2f ms" % [facts.frame_ms_max, facts.frame_ms])
	panel.free()


## One action toggles every panel that names it.
func _check_toggle() -> void:
	print("Debug panels: the toggle action")
	InputMap.add_action(TOGGLE)
	var first := _add_panel(_network_layout())
	var second := _add_panel(_network_layout())
	for panel in [first, second]:
		panel.toggle_action = TOGGLE
	second.visible = false
	var press := InputEventAction.new()
	press.action = TOGGLE
	press.pressed = true
	_tree.root.push_input(press)
	_expect(not first.visible and second.visible, "a press toggles both panels")
	_tree.root.push_input(press)
	_expect(first.visible and not second.visible, "the next press toggles them back")
	first.free()
	second.free()
	InputMap.erase_action(TOGGLE)


## A widget's path is its own part of the data: a panel showing a node reads a method of it once a refresh, however
## many widgets read that method.
func _check_widget_paths() -> void:
	print("Debug panels: the data of a widget")
	var source := _make_script(TWO_METHOD_SOURCE).new() as Node
	_tree.root.add_child(source)
	source.set(&"facts", {"link": {"rtt": 12, "loss": 0.5}})
	source.set(&"lines", PackedStringArray(["0 started", "3 joined", "9 left"]))
	var first := _section("", [_row("round trip", [_value("link/rtt", "%d")])])
	first.path = "get_facts()"
	var second := _section("", [_row("loss", [_value("link/loss", "%.1f")])])
	second.path = "get_facts()"
	var tail := DebugPanelLog.new()
	tail.path = "get_lines()"
	tail.lines = 2
	var layout := DebugPanelLayout.new()
	layout.widgets.assign([first, second, tail])
	var panel := DebugPanel.new()
	panel.layout = layout
	panel.source_node = source
	panel.refresh_seconds = 60.0
	_tree.root.add_child(panel)
	_expect(source.get(&"fact_calls") == 1 and source.get(&"line_calls") == 1,
			"each method is called once a refresh: facts %d, lines %d" % [source.get(&"fact_calls"),
			source.get(&"line_calls")])
	panel.refresh()
	_expect(source.get(&"fact_calls") == 2, "and once again at the next refresh")
	panel.free()
	source.free()


## A graph keeps its size while its values change, takes one value a refresh and scales itself to the largest value
## it shows, unknown values breaking its line.
func _check_graph() -> void:
	print("Debug panels: a graph")
	var value := _value("v", "%.1f")
	value.unit = "ms"
	value.sample = "999.9"
	value.negative_unknown = true
	var graph := DebugPanelGraph.new()
	graph.title = "frame"
	graph.value = value
	graph.samples = 4
	var layout := DebugPanelLayout.new()
	layout.widgets.assign([graph])
	var panel := _make_script(COUNTING_PANEL).new() as DebugPanel
	panel.layout = layout
	panel.source = DebugPanel.Source.CODE
	panel.refresh_seconds = 60.0
	_tree.root.add_child(panel)
	await _frames(2)
	var size := panel.get_combined_minimum_size()
	var draws: int = panel.get(&"draws")
	for number: float in [3.0, 50.0, -1.0, 7.0, 4.0, 5.0, 6.0]:
		panel.set_data({"v": number})
		panel.refresh()
		await _frames(1)
	_expect(panel.get_combined_minimum_size() == size, "the size stays")
	_expect(panel.get(&"draws") == draws + 7, "drawn again at each refresh: %d" % (panel.get(&"draws") - draws))
	var view := DebugPanel.GraphView.new(graph)
	var look := DebugPanel.Look.new(load(DebugPanelStyle.DEFAULT_PATH))
	view.measure(look)
	for number: float in [3.0, 50.0, -1.0, 7.0]:
		view.update({"v": number}, look)
	_expect(view.get(&"_top") == 100.0, "the top is a round number above the largest value shown: %.1f"
			% view.get(&"_top"))
	view.update({"v": 4.0}, look)
	view.update({"v": 5.0}, look)
	_expect(view.get(&"_top") == 10.0, "and follows it when it leaves: %.1f" % view.get(&"_top"))
	var rounds := [DebugPanel.GraphView.get_round_above(0.0), DebugPanel.GraphView.get_round_above(33.0 * 1.1),
			DebugPanel.GraphView.get_round_above(922.0 * 1.1), DebugPanel.GraphView.get_round_above(250.0)]
	_expect(rounds == [1.0, 50.0, 2000.0, 250.0], "round tops: %s" % [rounds])
	var shown: PackedFloat32Array = view.get(&"_values")
	_expect(shown.size() == 4 and Array(shown).any(func(number: float) -> bool: return is_nan(number)),
			"four values, an unknown one among them")
	panel.free()


## A table has a row for each element of its array, as tall as the most rows it has shown, the elements past its
## limit counted in a line of their own, and a text of its own when empty.
func _check_table() -> void:
	print("Debug panels: a table")
	var name := DebugPanelColumn.new()
	name.title = "player"
	name.cell = _value("name", "%s")
	(name.cell as DebugPanelValue).sample = "WWWWWWWW"
	(name.cell as DebugPanelValue).clip = true
	var round_trip := DebugPanelColumn.new()
	round_trip.title = "rtt"
	round_trip.cell = _value("rtt", "%d")
	(round_trip.cell as DebugPanelValue).sample = "9999"
	var table := DebugPanelTable.new()
	table.title = "Players"
	table.path = "slots"
	table.columns.assign([name, round_trip])
	table.max_rows = 3
	var panel := _add_panel(DebugPanelLayout.new())
	panel.layout.widgets.assign([table])
	panel.visible = false
	panel.visible = true
	var heights := []
	for count: int in [0, 2, 3, 1, 5]:
		var slots := []
		for index in count:
			slots.append({"name": "Player %d" % index, "rtt": 10 * index})
		panel.set_data({"slots": slots})
		panel.refresh()
		heights.append(panel.get_combined_minimum_size().y)
	print("  heights for 0, 2, 3, 1 and 5 rows: ", heights)
	_expect(heights[1] > heights[0] and heights[2] > heights[1], "rows make it taller")
	_expect(heights[3] == heights[2], "fewer rows leave it as tall")
	_expect(heights[4] > heights[2], "rows past the limit take one line more")
	panel.visible = false
	panel.visible = true
	_expect(panel.get_combined_minimum_size().y == heights[4], "shown again with the same rows, as tall")
	var width := panel.get_combined_minimum_size().x
	panel.set_data({"slots": [{"name": "A name much longer than its sample", "rtt": 1}]})
	panel.refresh()
	_expect(panel.get_combined_minimum_size().x == width, "a clipped name keeps the width")
	(round_trip.cell as DebugPanelValue).format = "%d/%d"
	var graph := DebugPanelGraph.new()
	graph.value = _value("v", "%q")
	panel.layout.widgets.append(graph)
	var warnings := panel._get_configuration_warnings()
	_expect(warnings.size() == 2 and "\"%d/%d\"" in warnings[0] and "\"%q\"" in warnings[1],
			"formats the panel cannot use, in a column and in a graph: %s" % warnings)
	panel.free()


## A log shows the last lines of a list or of a text, in a block of a fixed size.
func _check_log() -> void:
	print("Debug panels: the last lines of a log")
	var tail := DebugPanelLog.new()
	tail.title = "Log"
	tail.lines = 3
	tail.path = "log"
	var panel := _add_panel(DebugPanelLayout.new())
	panel.layout.widgets.assign([tail])
	panel.visible = false
	panel.visible = true
	var size := panel.get_combined_minimum_size()
	panel.set_data({"log": ["1 a", "2 b", "3 c", "4 d", "5 " + "very long ".repeat(40)]})
	panel.refresh()
	_expect(panel.get_combined_minimum_size() == size, "a long line keeps the size")
	var view := DebugPanel.LogView.new(tail)
	var look := DebugPanel.Look.new(load(DebugPanelStyle.DEFAULT_PATH))
	view.measure(look)
	view.update(["1 a", "2 b", "3 c", "4 d"], look)
	_expect(Array(view.get(&"_texts")) == ["2 b", "3 c", "4 d"], "the last lines of a list")
	view.update("x\ny", look)
	_expect(Array(view.get(&"_texts")) == ["", "x", "y"], "the lines of a text, newest at the bottom")
	panel.free()


## A preview shows the samples of the layout: the panel is as large as with values as wide as their samples, three rows
## in a table and a full log; the next refresh shows the data again.
func _check_preview() -> void:
	print("Debug panels: a preview of the layout")
	var layout := _network_layout()
	var round_trip := DebugPanelColumn.new()
	round_trip.title = "rtt"
	round_trip.cell = _value("rtt", "%d")
	(round_trip.cell as DebugPanelValue).sample = "9999"
	var table := DebugPanelTable.new()
	table.path = "slots"
	table.columns.assign([round_trip])
	var tail := DebugPanelLog.new()
	tail.path = "log"
	tail.lines = 2
	layout.widgets.append_array([table, tail])
	var shown := _add_panel(layout)
	var slots := [{"rtt": 9999}, {"rtt": 9999}, {"rtt": 9999}]
	shown.set_data({"state": "CONNECTING", "name": "WWWWWWWW", "rtt": 9999, "loss": 99.9, "kb": 999900,
			"slots": slots, "log": ["log line 1", "log line 2"]})
	shown.refresh()
	var previewed := _add_panel(layout)
	previewed.preview()
	_expect(previewed.get_combined_minimum_size() == shown.get_combined_minimum_size(),
			"as large as the panel with values as wide as their samples: %s" % previewed.get_combined_minimum_size())
	var round_trip_view: Object = previewed.get(&"_views")[1].get(&"_cells")[0][0]
	_expect(round_trip_view.get(&"_text") == "9999", "a value shows its sample")
	previewed.refresh()
	_expect(round_trip_view.get(&"_text") == DebugPanelCell.UNKNOWN_TEXT, "the next refresh shows the data again")
	shown.free()
	previewed.free()


## A rectangle larger than the contents, as a scene may keep one, holds them on the side the panel grows from.
func _check_content_corner() -> void:
	print("Debug panels: the corner of the contents")
	var panel := _add_panel(_network_layout())
	panel.refresh()
	var content := panel.get_content_rect()
	panel.size = content.size + Vector2(100.0, 40.0)
	var pixel := 1.0 / (_tree.root.get_final_transform() * panel.get_global_transform_with_canvas()).get_scale().y
	for case: Array in [[Control.GROW_DIRECTION_BEGIN, 100.0, "to the left: at the right edge"],
			[Control.GROW_DIRECTION_END, 0.0, "to the right: at the left edge"],
			[Control.GROW_DIRECTION_BOTH, 50.0, "both ways: in the middle"]]:
		panel.grow_horizontal = case[0]
		panel.grow_vertical = case[0]
		var rect := panel.get_content_rect()
		_expect(absf(rect.position.x - case[1]) <= pixel and absf(rect.position.y - case[1] * 0.4) <= pixel,
				"growing %s (%s)" % [case[2], rect.position])
	panel.free()


## The values of a column of a section share the place of their numbers and the room of their units, so that the
## numbers end and the units start at one place, whatever their samples and units.
func _check_columns_line_up() -> void:
	print("Debug panels: values in a column line up")
	var panel := _add_panel(load(FRAME_TIME) as DebugPanelLayout)
	panel.refresh()
	var cells: Array = panel.get(&"_views")[0].get(&"_cells")
	var fps: Object = cells[0][0]
	var frame: Object = cells[1][0]
	_expect(fps.get_place() == frame.get_place() and fps.get_unit_room() == frame.get_unit_room(),
			"frames a second and the frame time: places %.0f and %.0f, unit rooms %.0f and %.0f" % [fps.get_place(),
			frame.get_place(), fps.get_unit_room(), frame.get_unit_room()])
	panel.free()


## A dock stands its panels in their corners without covering one another: down from a top corner and up from a
## bottom one, the two corners of a side sharing columns, a panel that does not fit starting the next column inward;
## hidden panels take no place, a changed corner moves its panel, and the dock lets the mouse through.
func _check_dock() -> void:
	print("Debug panels: the dock")
	var dock := DebugPanelDock.new()
	dock.margin = 10.0
	dock.gap = 5.0
	_tree.root.add_child(dock)
	dock.position = Vector2.ZERO
	dock.size = Vector2(1000.0, 600.0)
	var panels := {}
	for spec: Array in [["A", CORNER_TOP_RIGHT, Vector2(200, 300)],
			["B", CORNER_TOP_RIGHT, Vector2(150, 200)], ["C", CORNER_TOP_RIGHT, Vector2(100, 150)],
			["D", CORNER_BOTTOM_RIGHT, Vector2(120, 60)], ["E", CORNER_BOTTOM_RIGHT, Vector2(80, 100)],
			["F", CORNER_TOP_LEFT, Vector2(100, 50)], ["G", CORNER_TOP_LEFT, Vector2(70, 40)]]:
		var panel := DebugPanel.new()
		panel.name = spec[0]
		panel.source = DebugPanel.Source.CODE
		panel.dock_corner = spec[1]
		panel.custom_minimum_size = spec[2]
		panel.visible = spec[0] != "G"
		dock.add_child(panel)
		panels[spec[0]] = panel
	var label := Label.new()
	dock.add_child(label)
	await _frames(2)
	var places := func() -> Dictionary:
		var found := {}
		for key: String in panels:
			if (panels[key] as Control).visible:
				found[key] = (panels[key] as Control).get_rect()
		return found
	var first: Dictionary = places.call()
	# The right side: A and B from the top and D from the bottom fill the first column (200 wide, 570 of 580 high);
	# C and E do not fit and start the second, 5 to the left of it. F stands alone at the top left.
	var expected := {"A": Rect2(790, 10, 200, 300), "B": Rect2(840, 315, 150, 200), "D": Rect2(870, 530, 120, 60),
			"C": Rect2(685, 10, 100, 150), "E": Rect2(705, 490, 80, 100), "F": Rect2(10, 10, 100, 50)}
	_expect(first == expected, "the panels stand in their corners in columns: %s" % first)
	_expect(not _overlap(first.values()), "no two panels overlap")
	panels["G"].visible = true
	panels["F"].dock_corner = CORNER_BOTTOM_LEFT
	await _frames(2)
	var second: Dictionary = places.call()
	_expect(second["G"] == Rect2(10, 10, 70, 40) and second["F"] == Rect2(10, 540, 100, 50),
			"a shown panel takes its place, a panel moved to another corner stands there: %s, %s"
			% [second["G"], second["F"]])
	panels["B"].visible = false
	await _frames(2)
	var third: Dictionary = places.call()
	_expect(third["C"] == Rect2(890, 315, 100, 150) and third["E"] == Rect2(705, 490, 80, 100)
			and third["D"] == Rect2(870, 530, 120, 60),
			"a hidden panel frees its place: C moves up into the first column, E keeps the second: %s" % third)
	_expect(dock.mouse_filter == Control.MOUSE_FILTER_IGNORE, "the dock lets the mouse through")
	# A panel goes into the first column with room for it: C, now tall at the bottom, starts the second column, and
	# D and E after it still go into the first.
	panels["C"].dock_corner = CORNER_BOTTOM_RIGHT
	panels["C"].custom_minimum_size = Vector2(100, 400)
	for key: String in panels:
		(panels[key] as Control).visible = key in ["A", "C", "D", "E"]
	await _frames(2)
	var fitted: Dictionary = places.call()
	_expect(fitted == {"A": Rect2(790, 10, 200, 300), "C": Rect2(685, 190, 100, 400), "D": Rect2(870, 530, 120, 60),
			"E": Rect2(910, 425, 80, 100)}, "each panel goes into the first column with room for it: %s" % fitted)
	# Out of room: a small dock keeps every panel inside it, a column over the one before it, a tall panel from the top.
	dock.size = Vector2(300.0, 200.0)
	for key: String in panels:
		(panels[key] as Control).visible = key in ["A", "B", "D"]
	await _frames(2)
	var cramped: Dictionary = places.call()
	_expect(cramped["A"].position == Vector2(90, 10) and cramped["B"].position == Vector2(10, 10)
			and cramped["D"].position == Vector2(10, 130),
			"out of room no panel leaves the dock: the second column stands at its left edge, D at the bottom of it: %s"
			% cramped)
	var warnings := dock._get_configuration_warnings()
	_expect(warnings.size() == 1 and warnings[0].contains(label.name), "a control that is no panel is named: %s"
			% warnings)
	dock.free()


static func _overlap(rects: Array) -> bool:
	for first in rects.size():
		for second in range(first + 1, rects.size()):
			if (rects[first] as Rect2).intersects(rects[second]):
				return true
	return false


## A panel names the paths of its layout that find nothing in its data, a table's columns in its first row.
func _check_missing_paths() -> void:
	print("Debug panels: paths that find nothing")
	var layout := _network_layout()
	var wrong := _row("typo", [_value("no_such_fact", "%d")])
	(layout.widgets[1] as DebugPanelSection).rows.append(wrong)
	var round_trip := DebugPanelColumn.new()
	round_trip.cell = _value("rtt", "%d")
	var typo := DebugPanelColumn.new()
	typo.cell = _value("rtt_typo", "%d")
	var table := DebugPanelTable.new()
	table.path = "slots"
	table.columns.assign([round_trip, typo])
	var absent := DebugPanelLog.new()
	absent.path = "no_such_log"
	layout.widgets.append_array([table, absent])
	var panel := _add_panel(layout)
	panel.set_data({"state": "CONNECTED", "name": "Host", "rtt": 33, "loss": 0.5, "kb": 1200,
			"slots": [{"rtt": 33}]})
	var missing := panel.get_missing_paths()
	_expect(missing == PackedStringArray(["no_such_fact", "slots rtt_typo", "no_such_log"]),
			"a value, a column and a widget that find nothing: %s" % missing)
	panel.free()


func _check_warnings() -> void:
	print("Debug panels: warnings")
	var panel := DebugPanel.new()
	var warnings := panel._get_configuration_warnings()
	_expect(warnings.size() == 2, "no layout and no source node: %s" % warnings)
	var layout := _network_layout()
	((layout.widgets[1] as DebugPanelSection).rows[0].cells[0] as DebugPanelValue).format = "%d ms"
	((layout.widgets[1] as DebugPanelSection).rows[1].cells[0] as DebugPanelValue).format = "%d/%d"
	panel.layout = layout
	panel.source = DebugPanel.Source.CODE
	panel.toggle_action = &"no_such_action"
	warnings = panel._get_configuration_warnings()
	_expect(warnings.size() == 2 and "\"%d/%d\"" in warnings[0] and "no_such_action" in warnings[1],
			"a format the panel cannot use and a missing action: %s" % warnings)
	var source := Node.new()
	panel.source = DebugPanel.Source.NODE
	panel.source_node = source
	panel.source_method = &"get_facts"
	panel.toggle_action = &""
	_tree.root.add_child(source)
	_tree.call(&"expect_error", "has no method get_facts")
	_tree.root.add_child(panel)
	panel.refresh()
	panel.refresh()
	_expect(_tree.call(&"take_expected_errors").is_empty(), "a missing method: one warning at run time")
	_expect(panel._get_configuration_warnings().size() == 2, "and a warning in the editor")
	panel.free()
	source.free()


# A layout like a player's network panel: chips, then a section of rows with values, units and bars.
func _network_layout() -> DebugPanelLayout:
	var state := _value("state", "%s")
	state.sample = "CONNECTING"
	state.colors = {"CONNECTED": Color.GREEN}
	var name := _value("name", "%s")
	name.sample = "WWWWWWWW"
	name.clip = true
	var chips := DebugPanelChips.new()
	chips.chips.assign([state, name])
	var round_trip := _value("rtt", "%d")
	round_trip.unit = "ms"
	round_trip.sample = "9999"
	round_trip.negative_unknown = true
	var loss := _value("loss", "%.1f")
	loss.unit = "%"
	loss.sample = "99.9"
	loss.negative_unknown = true
	loss.judge = DebugPanelCell.Judge.HIGH_IS_BAD
	loss.warn_at = 5.0
	loss.bad_at = 20.0
	var bar := DebugPanelBar.new()
	bar.path = "loss"
	bar.max_value = 20.0
	bar.negative_unknown = true
	var traffic := _value("kb", "%.1f")
	traffic.scale = 0.001
	traffic.unit = "kB/s"
	traffic.sample = "999.9"
	var section := DebugPanelSection.new()
	section.title = "Link"
	section.rows.assign([_row("round trip", [round_trip]), _row("loss in", [loss, bar]), _row("in", [traffic])])
	var layout := DebugPanelLayout.new()
	layout.widgets.assign([chips, section])
	return layout


func _value(path: String, format: String) -> DebugPanelValue:
	var value := DebugPanelValue.new()
	value.path = path
	value.format = format
	return value


func _section(title: String, rows: Array) -> DebugPanelSection:
	var section := DebugPanelSection.new()
	section.title = title
	section.rows.assign(rows)
	return section


func _row(label: String, cells: Array) -> DebugPanelRow:
	var row := DebugPanelRow.new()
	row.label = label
	row.cells.assign(cells)
	return row


# A shown panel of data from code, in the tree.
func _add_panel(layout: DebugPanelLayout) -> DebugPanel:
	var panel := DebugPanel.new()
	panel.layout = layout
	panel.source = DebugPanel.Source.CODE
	_tree.root.add_child(panel)
	return panel


func _make_script(source_code: String) -> GDScript:
	var script := GDScript.new()
	script.source_code = source_code
	script.reload()
	return script


## The scripts of the package refer to one another without a cycle, and none refers to itself: a cycle among scripts
## loaded early outlives the end of the game (Godot 4.7.2 frees such scripts at exit only by a pass that can stop
## before it reaches them).
func _check_no_script_cycles() -> void:
	print("Debug panels: no cycle among the scripts")
	var graph := script_references(PACKAGE)
	print("  scripts: %d" % graph.size())
	_expect(graph.size() >= 10, "the package's scripts are found")
	var cycle := find_cycle(graph)
	_expect(cycle.is_empty(), "no cycle: %s" % " -> ".join(cycle))


## The scripts under [param folder] and the scripts each of them refers to: by its base, by a path in
## [code]preload()[/code], [code]load()[/code] or [code]extends[/code], or by the global class name of a script, its
## own included. Comments and texts in quotes do not count.
static func script_references(folder: String) -> Dictionary:
	var classes := {}
	for entry in ProjectSettings.get_global_class_list():
		classes[entry["class"]] = entry["path"]
	var names := RegEx.create_from_string("[A-Za-z_][A-Za-z0-9_]*")
	var paths := RegEx.create_from_string("(?:preload|load)\\(\\s*\"([^\"]+)\"|^extends\\s+\"([^\"]+)\"")
	var quoted := RegEx.create_from_string("\"(?:[^\"\\\\]|\\\\.)*\"|'(?:[^'\\\\]|\\\\.)*'")
	var graph := {}
	for path in _scripts_under(folder):
		var targets := {}
		for line in FileAccess.get_file_as_string(path).split("\n"):
			if line.strip_edges().begins_with("class_name "):
				continue
			for found in paths.search_all(line):
				var target := found.get_string(1) if not found.get_string(1).is_empty() else found.get_string(2)
				if not target.begins_with("res://"):
					target = path.get_base_dir().path_join(target).simplify_path()
				targets[target] = true
			var code := quoted.sub(line, "\"\"", true)
			code = code.substr(0, code.find("#")) if code.contains("#") else code
			for found in names.search_all(code):
				if classes.has(found.get_string()):
					targets[classes[found.get_string()]] = true
		graph[path] = targets.keys()
	return graph


## A cycle of [param graph] (scripts and the scripts they refer to) as the scripts along it, the first one again at
## the end; empty for none.
static func find_cycle(graph: Dictionary) -> PackedStringArray:
	var state := {}
	for start: String in graph:
		var trail := PackedStringArray()
		var cycle := _visit(start, graph, state, trail)
		if not cycle.is_empty():
			return cycle
	return PackedStringArray()


static func _visit(script: String, graph: Dictionary, state: Dictionary, trail: PackedStringArray) -> PackedStringArray:
	if state.get(script) == "done":
		return PackedStringArray()
	if state.get(script) == "open":
		return trail.slice(trail.find(script)) + PackedStringArray([script])
	state[script] = "open"
	trail.append(script)
	for target: String in graph.get(script, []):
		var cycle := _visit(target, graph, state, trail)
		if not cycle.is_empty():
			return cycle
	trail.remove_at(trail.size() - 1)
	state[script] = "done"
	return PackedStringArray()


static func _scripts_under(folder: String) -> PackedStringArray:
	var found := PackedStringArray()
	for file in DirAccess.get_files_at(folder):
		if file.get_extension() == "gd":
			found.append(folder.path_join(file))
	for directory in DirAccess.get_directories_at(folder):
		found.append_array(_scripts_under(folder.path_join(directory)))
	return found
