extends "res://tests/check_suite.gd"
## Stable release selection, transport failures, the Updates page and opt-in checking. Response fixtures use the
## HTTPRequest signals, so the checks need neither internet access nor changes to the player's settings.

const RELEASES := [
	{"tag_name": "v1.4.0", "draft": false, "prerelease": false, "published_at": "2026-04-12T09:00:00Z"},
	{"tag_name": "v1.3.0", "draft": false, "prerelease": false, "published_at": "2026-03-10T10:00:00Z"},
]
const STORE := '<select id="version-dropdown"><option data-version="v1.3.0" data-stable="True"></option></select>'


func _checks() -> Array[Callable]:
	return [_check_versions, _check_store, _check_selection, _check_responses, _check_page, _check_opt_in]


func _check_versions() -> void:
	_expect(ReleaseVersions.normalize("v1.3.0") == "1.3.0"
			and ReleaseVersions.normalize("v.1.3.0") == "1.3.0"
			and ReleaseVersions.normalize("1.3.0+build.2") == "1.3.0", "release tags normalize to stable versions")
	_expect(ReleaseVersions.compare("1.10.0", "1.9.0") > 0
			and ReleaseVersions.compare("2.0.0", "1.99.99") > 0, "version components compare numerically")
	for value in ["1.3", ".1.3.0", "v1.3.0-rc1", "v1000000000.0.0", "not a version"]:
		_expect(ReleaseVersions.normalize(value).is_empty(), "unsupported version '%s' is ignored" % value)
	var releases := ReleaseVersions.from_github(RELEASES + [
		{"tag_name": "v9.0.0", "draft": true, "prerelease": false},
		{"tag_name": "v9.0.0", "draft": false, "prerelease": true},
		{"tag_name": "v9.0.0"}, {"tag_name": 42}, null,
		{"tag_name": "v8.0.0", "draft": 0.0, "prerelease": false},
		{"tag_name": ["invalid"], "draft": false, "prerelease": false},
	])
	_expect(releases.size() == 2, "drafts, prereleases and malformed GitHub entries are excluded")


func _check_store() -> void:
	var html := STORE.replace("</select>", '<option data-version="v9.0.0" data-stable="False"></option></select>')
	html += '<select id="changelog-version-dropdown"><option data-version="v99.0.0" data-stable="True"></option></select>'
	var parsed := ReleaseVersions.from_store(html)
	_expect(parsed.ok and parsed.versions == PackedStringArray(["1.3.0"]),
			"only stable downloadable Store versions count, not the changelog")
	_expect(ReleaseVersions.from_store(STORE.replace('"', "'")).ok, "either HTML attribute quote style is supported")
	_expect(not ReleaseVersions.from_store("<html>unavailable</html>").ok
			and not ReleaseVersions.from_store('<select id="version-dropdown"></select>').ok,
			"an unrecognized Store response is an error, not an up-to-date result")


func _check_selection() -> void:
	var github := ReleaseVersions.from_github(RELEASES)
	var selected := ReleaseVersions.select("1.2.0", github, PackedStringArray(["1.3.0"]))
	_expect(selected.source == "store" and selected.version == "1.3.0", "a newer Store version takes priority over GitHub")
	_expect(selected.date == "2026-03-10", "the selected version uses its matching GitHub date, not the latest date")
	selected = ReleaseVersions.select("1.2.0", github, PackedStringArray(["1.2.0"]))
	_expect(selected.source == "github" and selected.version == "1.4.0", "GitHub is offered when the Store has no update")
	selected = ReleaseVersions.select("1.2.0", github, PackedStringArray(["1.5.0"]))
	_expect(selected.source == "store" and selected.date.is_empty(), "a Store-only version never borrows another release's date")
	_expect(ReleaseVersions.select("1.4.0", github, PackedStringArray(["1.3.0"])).is_empty()
			and ReleaseVersions.select("2.0.0", github, PackedStringArray(["1.3.0"])).is_empty(),
			"the installed or an older release is not offered as an update")


func _check_responses() -> void:
	var version: String = ProjectSettings.get_setting("application/config/version", "")
	ProjectSettings.set_setting("application/config/version", "1.2.0")
	var checker := _make_checker()
	checker.busy = true
	checker.check_for_updates()
	_expect(checker.github_request.get_http_client_status() == HTTPClient.STATUS_DISCONNECTED,
			"another click while busy does not start another request")
	_reply(checker, RELEASES, STORE)
	_expect(checker.checked and not checker.busy and checker.update.source == "store"
			and checker.get_download_url() == UpdateChecker.STORE_URL, "both responses finish with the Store destination")
	ProjectSettings.set_setting("application/config/version", "")
	checker.check_for_updates()
	ProjectSettings.set_setting("application/config/version", "1.2.0")
	_reply(checker, RELEASES, "unrecognized page")
	_expect(checker.update.source == "github" and checker.update.version == "1.4.0" and "Store" in checker.failed_sources,
			"a repeated check never prefers a stale Store response over a fresh GitHub offer")
	checker.queue_free()

	checker = _make_checker()
	_reply(checker, RELEASES, "unrecognized page")
	_expect(checker.update.source == "github" and "Store" in checker.failed_sources,
			"a Store failure preserves the GitHub offer and reports the incomplete check")
	_expect(checker.get_download_url().ends_with("/releases/tag/v1.4.0"), "the GitHub destination is the selected release")
	checker.queue_free()

	checker = _make_checker()
	checker.busy = true
	checker.github_request.request_completed.emit(HTTPRequest.RESULT_CANT_CONNECT, 0, PackedStringArray(), PackedByteArray())
	checker.store_request.request_completed.emit(HTTPRequest.RESULT_SUCCESS, 200, PackedStringArray(), STORE.to_utf8_buffer())
	_expect(checker.update.source == "store" and checker.update.date.is_empty() and "GitHub" in checker.failed_sources,
			"the Store offer survives a GitHub failure without inventing a release date")
	checker.queue_free()

	checker = _make_checker()
	_reply(checker, null, "unavailable")
	_expect(checker.checked and not checker.busy and checker.update.is_empty() and checker.failed_sources.size() == 2,
			"failed responses end the attempt with errors, allowing another check")
	checker.queue_free()
	ProjectSettings.set_setting("application/config/version", version)
	await _frames(2)


func _check_page() -> void:
	var version: String = ProjectSettings.get_setting("application/config/version", "")
	ProjectSettings.set_setting("application/config/version", "1.2.0")
	var checker := _make_checker()
	_reply(checker, RELEASES, STORE)
	var screen := await _open_settings()
	if screen == null:
		_expect(false, "the settings window opens for the update check")
	else:
		screen.setup_updates(checker)
		var tabs := screen.find_child("Tabs") as TabContainer
		var page := screen.find_child("Updates") as ScrollContainer
		var index := tabs.get_tab_idx_from_control(page)
		_expect(index == 8 and tabs.get_tab_count() == 10 and not tabs.is_tab_hidden(index),
				"Updates is a separate visible settings tab, the ninth")
		_expect(tabs.current_tab != index and tabs.get_tab_icon(index) != null,
				"the availability badge appears on the tab while another page is selected")
		_expect((screen.find_child("NewVersion") as Label).text == tr("Version %s is available") % "1.3.0"
				and (screen.find_child("ReleaseDate") as Label).text == tr("Released: %s") % "2026-03-10",
				"the page shows the selected version and its GitHub release date")
		_expect((screen.find_child("OpenDownload") as Button).visible
				and (screen.find_child("OpenDownload") as Button).text == tr("Open the Store"),
				"an available release exposes the Store button")
		var tab_bar := tabs.get_tab_bar()
		_expect(tab_bar.get_tab_rect(index).end.x <= tab_bar.size.x,
				"the Updates tab and its badge fit in the visible tab bar")
		var actual: UpdateChecker = _main.get_node("UiRoot/UpdateChecker")
		screen.setup_updates(actual)
		_expect(tabs.get_tab_icon(index) == null and not (screen.find_child("OpenDownload") as Button).visible,
				"a checker without an update clears the badge and download button")
		await _close_settings()
	checker.queue_free()
	ProjectSettings.set_setting("application/config/version", version)
	await _frames(2)


func _check_opt_in() -> void:
	var settings: GameSettings = _tree.root.get_node("Settings")
	var checker: UpdateChecker = _main.get_node("UiRoot/UpdateChecker")
	_expect(GameSettings.DEFAULTS[GameSettings.AUTO_UPDATE_CHECK] == false
			and not settings.get_value(GameSettings.AUTO_UPDATE_CHECK) and not checker.checked and not checker.busy,
			"automatic checking is off by default and the demo starts without a check")
	# An absent installed version completes before requesting either source. This exercises the opt-in wiring offline.
	var version: String = ProjectSettings.get_setting("application/config/version", "")
	ProjectSettings.set_setting("application/config/version", "")
	var starts: Array[bool] = []
	var callback := func(): starts.append(checker.busy)
	checker.changed.connect(callback)
	settings.set_value(GameSettings.AUTO_UPDATE_CHECK, true)
	_expect(starts == [true, false], "enabling automatic checking starts a check immediately")
	settings.set_value(GameSettings.AUTO_UPDATE_CHECK, false)
	_expect(starts.size() == 2, "disabling automatic checking starts no request")
	checker.changed.disconnect(callback)
	# Startup reads the same saved choice, independently of whether the settings window was opened.
	settings.set_value(GameSettings.AUTO_UPDATE_CHECK, true)
	var ui: UiRoot = load("res://gdscript/ui/ui_root.tscn").instantiate()
	var startup: UpdateChecker = ui.get_node("UpdateChecker")
	var startup_states: Array[bool] = []
	startup.changed.connect(func(): startup_states.append(startup.busy))
	_main.add_child(ui)
	_expect(startup_states == [true, false], "a new demo UI checks at startup when the option is enabled")
	ui.queue_free()
	settings.set_value(GameSettings.AUTO_UPDATE_CHECK, false)
	ProjectSettings.set_setting("application/config/version", version)

	var config_path := "res://.godot/update-settings-check.cfg"
	var saved := GameSettings.new()
	saved.path = config_path
	saved.set_value(GameSettings.AUTO_UPDATE_CHECK, true)
	saved.save()
	var restored := GameSettings.new()
	restored.path = config_path
	restored.persistent = false
	_expect(restored.get_value(GameSettings.AUTO_UPDATE_CHECK) == true, "the opt-in choice is restored from saved settings")
	saved.reset_to_defaults()
	saved.save()
	saved.free()
	restored.free()
	await _frames(2)


func _make_checker() -> UpdateChecker:
	var checker := UpdateChecker.new()
	for request_name in ["GitHubRequest", "StoreRequest"]:
		var request := HTTPRequest.new()
		request.name = request_name
		request.timeout = 1.0
		request.body_size_limit = 1048576
		checker.add_child(request)
	checker.github_request = checker.get_node("GitHubRequest")
	checker.store_request = checker.get_node("StoreRequest")
	_main.get_node("UiRoot").add_child(checker)
	return checker


func _reply(checker: UpdateChecker, github: Variant, store: String) -> void:
	checker.busy = true
	checker.github_request.request_completed.emit(HTTPRequest.RESULT_SUCCESS, 200, PackedStringArray(),
			JSON.stringify(github).to_utf8_buffer())
	checker.store_request.request_completed.emit(HTTPRequest.RESULT_SUCCESS, 200, PackedStringArray(), store.to_utf8_buffer())


func _open_settings() -> UiScreen:
	var ui: UiRoot = _main.get_node("UiRoot")
	_send_key(KEY_F10)
	await _frames(2)
	return ui.get_top_screen()


func _close_settings() -> void:
	_send_key(KEY_ESCAPE)
	await _frames(2)
