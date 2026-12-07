@tool
class_name UpdateChecker
extends Node
## Checks the demo's public release sources on request. It keeps its result while the settings window is closed.
## Requests run while the game is paused because this node belongs to the demo's [UiRoot].

signal changed

const GITHUB_REPOSITORY := "Maxwell-M1/iso_and_orbit_godot"
const GITHUB_API := "https://api.github.com/repos/" + GITHUB_REPOSITORY + "/releases"
const STORE_URL := "https://store.godotengine.org/asset/maxwell-m1/iso-orbit-camera-and-character-controller-template/"
const _GITHUB_HEADERS: Array[String] = [
	"Accept: application/vnd.github+json", "X-GitHub-Api-Version: 2026-03-10", "User-Agent: IsoOrbitDemo",
]

## The two requests are scene nodes: timeouts and response size limits can be inspected and edited.
@export var github_request: HTTPRequest:
	set(value):
		github_request = value
		update_configuration_warnings()
@export var store_request: HTTPRequest:
	set(value):
		store_request = value
		update_configuration_warnings()

var busy := false
var checked := false
## Empty when neither source has offered a newer version; otherwise source, version, tag and date.
var update: Dictionary = {}
## Sources that could not be checked during the most recent attempt.
var failed_sources := PackedStringArray()

var _github_releases: Array[Dictionary] = []
var _store_versions := PackedStringArray()
var _github_done := false
var _store_done := false
var _date_lookup := false


func _ready() -> void:
	if Engine.is_editor_hint():
		return
	assert(github_request != null and store_request != null and github_request != store_request,
			"UpdateChecker: assign two different HTTPRequest nodes.")
	github_request.request_completed.connect(_on_github_completed)
	store_request.request_completed.connect(_on_store_completed)


func get_installed_version() -> String:
	return ProjectSettings.get_setting("application/config/version", "")


## Concurrent clicks share the current attempt. No network request is made in the editor.
func check_for_updates() -> void:
	if Engine.is_editor_hint() or busy:
		return
	busy = true
	checked = false
	failed_sources.clear()
	# Every attempt selects from its own successful responses; an earlier Store offer must not hide a fresh GitHub one.
	_github_releases.clear()
	_store_versions.clear()
	_github_done = false
	_store_done = false
	_date_lookup = false
	changed.emit()
	if ReleaseVersions.normalize(get_installed_version()).is_empty():
		_complete()
		return
	var error := github_request.request(GITHUB_API + "?per_page=100", _GITHUB_HEADERS)
	if error != OK:
		failed_sources.append("GitHub")
		_github_done = true
	error = store_request.request(STORE_URL)
	if error != OK:
		failed_sources.append("Store")
		_store_done = true
	_finish_sources()


## Browser destinations are fixed to the project's release sources; the remote response cannot supply an arbitrary URL.
func get_download_url() -> String:
	if update.is_empty():
		return ""
	if update.source == "store":
		return STORE_URL
	return "https://github.com/" + GITHUB_REPOSITORY + "/releases/tag/" + String(update.tag).uri_encode()


func _on_github_completed(result: int, response_code: int, _headers: PackedStringArray,
		body: PackedByteArray) -> void:
	if Engine.is_editor_hint():
		return
	var data: Variant = JSON.parse_string(body.get_string_from_utf8()) if (
			result == HTTPRequest.RESULT_SUCCESS and response_code == 200) else null
	if _date_lookup:
		# A Store version may be older than the first page of GitHub releases.
		if data is Dictionary:
			var releases := ReleaseVersions.from_github([data])
			if not releases.is_empty() and releases[0].version == update.version:
				_github_releases.append(releases[0])
		_complete()
		return
	if data is Array:
		_github_releases = ReleaseVersions.from_github(data)
	else:
		failed_sources.append("GitHub")
	_github_done = true
	_finish_sources()


func _on_store_completed(result: int, response_code: int, _headers: PackedStringArray,
		body: PackedByteArray) -> void:
	if Engine.is_editor_hint():
		return
	var parsed := ReleaseVersions.from_store(body.get_string_from_utf8()) if (
			result == HTTPRequest.RESULT_SUCCESS and response_code == 200) else {"ok": false}
	if parsed.ok:
		_store_versions = parsed.versions
	else:
		failed_sources.append("Store")
	_store_done = true
	_finish_sources()


func _finish_sources() -> void:
	if not _github_done or not _store_done:
		return
	update = ReleaseVersions.select(get_installed_version(), _github_releases, _store_versions)
	if not update.is_empty() and update.source == "store" and update.date.is_empty() and "GitHub" not in failed_sources:
		_date_lookup = true
		if github_request.request(GITHUB_API + "/tags/" + String(update.tag).uri_encode(), _GITHUB_HEADERS) == OK:
			return
	_complete()


func _complete() -> void:
	update = ReleaseVersions.select(get_installed_version(), _github_releases, _store_versions)
	busy = false
	checked = true
	changed.emit()


func _get_configuration_warnings() -> PackedStringArray:
	var warnings := PackedStringArray()
	if github_request == null:
		warnings.append("Assign the GitHub HTTPRequest node.")
	if store_request == null:
		warnings.append("Assign the Store HTTPRequest node.")
	if github_request != null and github_request == store_request:
		warnings.append("GitHub and the Store need separate HTTPRequest nodes.")
	for request: HTTPRequest in [github_request, store_request]:
		if request != null and (request.timeout <= 0.0 or request.body_size_limit <= 0):
			warnings.append("Set a finite timeout and response size limit on '%s'." % request.name)
	return warnings
