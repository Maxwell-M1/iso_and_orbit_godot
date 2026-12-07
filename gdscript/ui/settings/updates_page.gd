@tool
class_name UpdatesPage
extends ScrollContainer
## The Updates tab. Its checker belongs to the demo UI root, so closing this page does not cancel a check.

## A circular exclamation icon shown beside the tab title only when a newer release is available.
@export var notification_icon: Texture2D:
	set(value):
		notification_icon = value
		update_configuration_warnings()

@onready var _tabs: TabContainer = get_parent() as TabContainer
@onready var _installed: Label = %InstalledVersion
@onready var _status: Label = %UpdateStatus
@onready var _new_version: Label = %NewVersion
@onready var _date: Label = %ReleaseDate
@onready var _check: Button = %CheckUpdates
@onready var _download: Button = %OpenDownload

var _checker: UpdateChecker


func _ready() -> void:
	if Engine.is_editor_hint():
		return
	_check.pressed.connect(_on_check_pressed)
	_download.pressed.connect(_on_download_pressed)
	_refresh()


func _notification(what: int) -> void:
	if Engine.is_editor_hint():
		return
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		_refresh()


## Inject the scene's checker after the settings window has opened.
func setup(checker: UpdateChecker) -> void:
	if Engine.is_editor_hint():
		return
	if is_instance_valid(_checker) and _checker.changed.is_connected(_refresh):
		_checker.changed.disconnect(_refresh)
	_checker = checker
	if _checker != null:
		_checker.changed.connect(_refresh)
	_refresh()


func _on_check_pressed() -> void:
	if Engine.is_editor_hint():
		return
	if _checker != null:
		_checker.check_for_updates()


func _on_download_pressed() -> void:
	if Engine.is_editor_hint():
		return
	if _checker != null and not _checker.update.is_empty():
		OS.shell_open(_checker.get_download_url())


func _refresh() -> void:
	if Engine.is_editor_hint():
		return
	var installed: String = ProjectSettings.get_setting("application/config/version", "")
	_installed.text = tr("Installed version: %s") % installed
	var available := _checker != null and not _checker.update.is_empty()
	_check.disabled = _checker == null or _checker.busy
	_new_version.visible = available
	_date.visible = available
	_download.visible = available
	_tabs.set_tab_icon(_tabs.get_tab_idx_from_control(self), notification_icon if available else null)
	if available:
		_new_version.text = tr("Version %s is available") % _checker.update.version
		_date.text = tr("Released: %s") % _checker.update.date if not _checker.update.date.is_empty() else (
				tr("Release date is unavailable on GitHub."))
		_download.text = tr("Open the Store") if _checker.update.source == "store" else tr("Open GitHub")
	if _checker != null and _checker.busy:
		_status.text = tr("Checking GitHub and the Store…")
	elif ReleaseVersions.normalize(installed).is_empty():
		_status.text = tr("The installed version is not set.")
	elif _checker == null or not _checker.checked:
		_status.text = tr("Press the button to check GitHub and the Store.")
	elif not _checker.failed_sources.is_empty():
		_status.text = tr("Could not check: %s. Try again.") % ", ".join(_checker.failed_sources)
	elif available:
		_status.text = tr("An update is available.")
	else:
		_status.text = tr("You have the latest version.")


func _get_configuration_warnings() -> PackedStringArray:
	var warnings := PackedStringArray()
	if not get_parent() is TabContainer:
		warnings.append("Put UpdatesPage directly inside the settings TabContainer.")
	if notification_icon == null:
		warnings.append("Assign the update notification icon.")
	return warnings
