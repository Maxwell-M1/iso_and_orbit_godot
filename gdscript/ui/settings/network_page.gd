@tool
class_name NetworkPage
extends ScrollContainer
## The Network tab in the settings window: turns optional DTLS encryption on or off and lets the player create or
## recreate the demo's local self-signed certificate.
##
## Loads the optional [code]gdscript/network/demo_net_tls.gd[/code] script dynamically so the settings window keeps
## working without errors when the network demo or network addon is absent; in that case this tab hides itself.

const _TLS_HELPER_PATH := "res://gdscript/network/demo_net_tls.gd"

@onready var _tabs: TabContainer = get_parent() as TabContainer
@onready var _dtls_toggle: CheckButton = %NetworkDtls
@onready var _status: Label = %NetworkStatus
@onready var _setup_button: Button = %SetupNetworkEncryption

var _tls_helper: Script
var _syncing := false
var _last_error := ""
var _just_created := false


## Whether the optional network addon and demo TLS helper are present in this project.
static func is_network_available() -> bool:
	if not ResourceLoader.exists(_TLS_HELPER_PATH):
		return false
	for entry: Dictionary in ProjectSettings.get_global_class_list():
		if entry.get("class") == &"NetSession":
			return true
	return false


func _ready() -> void:
	if Engine.is_editor_hint():
		return
	if not is_network_available():
		if _tabs != null:
			_tabs.set_tab_hidden(_tabs.get_tab_idx_from_control(self), true)
		return
	_tls_helper = load(_TLS_HELPER_PATH) as Script
	_dtls_toggle.toggled.connect(_on_dtls_toggled)
	_setup_button.pressed.connect(_on_setup_pressed)
	Settings.changed.connect(_on_setting_changed)
	_refresh()


func _notification(what: int) -> void:
	if Engine.is_editor_hint():
		return
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready() and _tls_helper != null:
		_refresh()


func _on_setting_changed(key: StringName, _value: Variant) -> void:
	if _syncing or _tls_helper == null:
		return
	if key == GameSettings.NETWORK_DTLS:
		_last_error = ""
		_just_created = false
		_refresh()


func _on_dtls_toggled(pressed: bool) -> void:
	if _syncing or _tls_helper == null:
		return
	_last_error = ""
	_just_created = false
	_syncing = true
	Settings.set_value(GameSettings.NETWORK_DTLS_PROMPTED, true)
	if not pressed:
		Settings.set_value(GameSettings.NETWORK_DTLS, false)
		Settings.save()
		_syncing = false
		_refresh()
		return
	if not _has_certificate():
		var result: Dictionary = _tls_helper.call(&"setup_self_signed")
		if not result.get("ok", false):
			_last_error = str(result.get("error", ""))
			Settings.set_value(GameSettings.NETWORK_DTLS, false)
			Settings.save()
			_syncing = false
			_refresh()
			return
		_just_created = true
	Settings.set_value(GameSettings.NETWORK_DTLS, true)
	Settings.save()
	_syncing = false
	_refresh()


func _on_setup_pressed() -> void:
	if _tls_helper == null:
		return
	_last_error = ""
	_just_created = false
	_syncing = true
	Settings.set_value(GameSettings.NETWORK_DTLS_PROMPTED, true)
	var result: Dictionary = _tls_helper.call(&"setup_self_signed")
	if not result.get("ok", false):
		_last_error = str(result.get("error", ""))
		if not _has_certificate():
			Settings.set_value(GameSettings.NETWORK_DTLS, false)
		Settings.save()
		_syncing = false
		_refresh()
		return
	_just_created = true
	Settings.set_value(GameSettings.NETWORK_DTLS, true)
	Settings.save()
	_syncing = false
	_refresh()


func _has_certificate() -> bool:
	return _tls_helper != null and bool(_tls_helper.call(&"has_certificate"))


func _refresh() -> void:
	if _tls_helper == null:
		return
	var enabled: bool = Settings.get_value(GameSettings.NETWORK_DTLS)
	var has_cert := _has_certificate()
	_syncing = true
	_dtls_toggle.button_pressed = enabled
	_syncing = false
	_setup_button.text = tr("Recreate certificate") if has_cert else tr("Set up encryption")
	if not _last_error.is_empty():
		_status.text = tr("Could not set up encryption (%s). Try again here, or see the networking section of the "
				+ "documentation.") % _last_error
	elif _just_created:
		_status.text = tr("Certificate created. New connections and servers will use DTLS encryption.")
	elif enabled and has_cert:
		_status.text = tr("Encryption is enabled. Certificate is ready for new connections and servers.")
	elif enabled:
		_status.text = tr("Encryption is enabled, but the certificate file is missing or unreadable. Set it up below "
				+ "or turn encryption off.")
	elif has_cert:
		_status.text = tr("Encryption is disabled. A certificate is already saved and can be turned on at any time.")
	else:
		_status.text = tr("Encryption is disabled. No certificate has been created yet.")


func _get_configuration_warnings() -> PackedStringArray:
	var warnings := PackedStringArray()
	if not get_parent() is TabContainer:
		warnings.append("Put NetworkPage directly inside the settings TabContainer.")
	return warnings
