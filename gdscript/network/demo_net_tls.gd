class_name DemoNetTls
extends RefCounted
## Optional DTLS encryption helper for the network demo: creates, saves, loads and validates the demo's local
## self-signed certificate and builds [ENetTransport] instances with [TLSOptions] when enabled.
##
## Keeping this logic inside [code]gdscript/network/[/code] lets the base game and [DemoSettingsScreen] run cleanly
## even if the optional network demo or [code]addons/iso_orbit/network/[/code] package is removed.

## Default private key file for the demo's self-signed DTLS certificate.
const DEFAULT_KEY_PATH := "user://net_dtls.key"
## Default X.509 certificate file for the demo's self-signed DTLS certificate.
const DEFAULT_CERT_PATH := "user://net_dtls.crt"
## RSA key length in bits for generated demo certificates.
const RSA_BITS := 2048
## Subject distinguished name written into generated demo certificates.
const SUBJECT := "CN=iso-orbit-demo,O=Iso and Orbit,C=US"

## Active key path (tests may point this at a temporary file so player files stay untouched).
static var key_path := DEFAULT_KEY_PATH
## Active certificate path (tests may point this at a temporary file so player files stay untouched).
static var cert_path := DEFAULT_CERT_PATH
## Optional test stub overriding [method setup_self_signed]; returns [code]{ok: bool, error: String}[/code].
static var setup_override: Callable


## Whether DTLS encryption is enabled for the network demo: command-line switches [code]--no-dtls[/code] and
## [code]--dtls[/code] take precedence over [constant GameSettings.NETWORK_DTLS].
static func is_enabled() -> bool:
	if DemoNetGame.has_switch("no-dtls"):
		return false
	if DemoNetGame.has_switch("dtls"):
		return true
	var settings := _get_settings()
	return bool(settings.get_value(GameSettings.NETWORK_DTLS)) if settings != null else false


## Key file path from [code]--key[/code] or [member key_path].
static func get_key_path() -> String:
	return DemoNetGame.get_option("key", key_path)


## Certificate file path from [code]--cert[/code] or [member cert_path].
static func get_cert_path() -> String:
	return DemoNetGame.get_option("cert", cert_path)


## Optional trusted CA chain path from [code]--ca[/code] for verified client DTLS connections.
static func get_ca_path() -> String:
	return DemoNetGame.get_option("ca", "")


## Whether the configured server key and certificate files exist and load cleanly.
static func has_certificate() -> bool:
	return _load_server_pair().ok


## Generates a new RSA self-signed key and certificate and writes them to [method get_key_path] and
## [method get_cert_path]. Returns [code]{ok: bool, error: String}[/code] with a translated error reason on failure.
static func setup_self_signed() -> Dictionary:
	if setup_override.is_valid():
		return setup_override.call()
	var crypto := Crypto.new()
	var key := crypto.generate_rsa(RSA_BITS)
	if key == null:
		return {ok = false, error = TranslationServer.translate("key generation failed")}
	var now := Time.get_datetime_dict_from_system(true)
	var not_before := "%04d0101000000" % (int(now.get("year", 2026)) - 1)
	var not_after := "%04d0101000000" % (int(now.get("year", 2026)) + 10)
	var cert := crypto.generate_self_signed_certificate(key, SUBJECT, not_before, not_after)
	if cert == null:
		return {ok = false, error = TranslationServer.translate("certificate generation failed")}
	var key_target := get_key_path()
	var cert_target := get_cert_path()
	var key_error := key.save(key_target)
	if key_error != OK:
		var msg := TranslationServer.translate("cannot save certificate: %s") % error_string(key_error)
		return {ok = false, error = msg}
	var cert_error := cert.save(cert_target)
	if cert_error != OK:
		_remove_file(key_target)
		var msg := TranslationServer.translate("cannot save certificate: %s") % error_string(cert_error)
		return {ok = false, error = msg}
	if not _load_server_pair().ok:
		return {ok = false, error = TranslationServer.translate("certificate verification failed")}
	return {ok = true, error = ""}


## Builds server [TLSOptions] from [method get_key_path] and [method get_cert_path].
## Returns [code]{options: TLSOptions, error: String}[/code].
static func make_server_options() -> Dictionary:
	var pair := _load_server_pair()
	if not pair.ok:
		return {options = null, error = pair.error}
	return {options = TLSOptions.server(pair.key as CryptoKey, pair.cert as X509Certificate), error = ""}


## Builds client [TLSOptions]: verified [method TLSOptions.client] when [code]--ca[/code] is given, or
## [method TLSOptions.client_unsafe] for the demo's self-signed server certificates.
## Returns [code]{options: TLSOptions, error: String}[/code].
static func make_client_options() -> Dictionary:
	var ca_path := get_ca_path()
	if not ca_path.is_empty():
		var chain := X509Certificate.new()
		var error := chain.load(ca_path)
		if error != OK:
			return {options = null,
					error = TranslationServer.translate("cannot load trusted certificate: %s") % error_string(error)}
		return {options = TLSOptions.client(chain), error = ""}
	return {options = TLSOptions.client_unsafe(), error = ""}


## Builds an [ENetTransport] for a listening demo server, attaching server DTLS options when [method is_enabled].
## Never silently downgrades to plaintext when encryption is enabled: returns [code]{transport: null, error: ...}[/code]
## if the certificate cannot be loaded.
static func make_server_transport(port: int, bind_address := "*") -> Dictionary:
	var transport := ENetTransport.new(port, bind_address)
	if is_enabled():
		var tls := make_server_options()
		if tls.options == null:
			return {transport = null, error = tls.error}
		transport.tls_options = tls.options
	return {transport = transport, error = ""}


## Builds an [ENetTransport] for a demo client, attaching client DTLS options when [method is_enabled].
static func make_client_transport() -> Dictionary:
	var transport := ENetTransport.new()
	if is_enabled():
		var tls := make_client_options()
		if tls.options == null:
			return {transport = null, error = tls.error}
		transport.tls_options = tls.options
		transport.tls_hostname = DemoNetGame.get_option("tls-hostname", "")
	return {transport = transport, error = ""}


static func _load_server_pair() -> Dictionary:
	var key_target := get_key_path()
	var cert_target := get_cert_path()
	if not FileAccess.file_exists(key_target) or not FileAccess.file_exists(cert_target):
		return {ok = false, key = null, cert = null,
				error = TranslationServer.translate("certificate file is missing or unreadable")}
	var key := CryptoKey.new()
	if key.load(key_target) != OK:
		return {ok = false, key = null, cert = null,
				error = TranslationServer.translate("certificate file is missing or unreadable")}
	var cert := X509Certificate.new()
	if cert.load(cert_target) != OK:
		return {ok = false, key = null, cert = null,
				error = TranslationServer.translate("certificate file is missing or unreadable")}
	return {ok = true, key = key, cert = cert, error = ""}


static func _get_settings() -> GameSettings:
	var loop := Engine.get_main_loop() as SceneTree
	if loop == null or loop.root == null:
		return null
	return loop.root.get_node_or_null(^"Settings") as GameSettings


static func _remove_file(file_path: String) -> void:
	if FileAccess.file_exists(file_path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(file_path))
