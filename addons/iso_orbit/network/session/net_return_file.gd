class_name NetReturnFile
extends RefCounted
## What a client keeps in a file to come back to its slot after its game crashed: the server, the token, the last
## attempt and when the server was last heard. A running game writes a heartbeat into it every second; a fresh
## heartbeat means another running game on this computer holds the file, and a new game must not take its slot.
##
## A [NetSession] writes the file while its client plays ([member NetSessionSettings.return_file]) and removes it when
## the player's part ends, a leave included. So after a crash the file stays: the game reads it at its start
## ([method read]) and, if [method can_return], comes back with [method NetSession.start_return].

## A heartbeat older than this, s, is stale: no running game holds the file.
const STALE_AFTER := 3.0
const SECTION := "return"

## Where the file is.
var path := ""
## The server.
var address := ""
var port := 0
## The token of the slot.
var token := PackedByteArray()
## The newest attempt of the client: a game that comes back uses a newer one.
var attempt := 0
## The player's name on the server.
var name := ""
## Unix time when the server was last heard, s.
var heard := 0.0
## How long the server keeps the slot after that, s.
var window := 0.0
## Unix time of the last heartbeat, s.
var heartbeat := 0.0


## The file at [param file_path], or null if there is none or it is damaged.
static func read(file_path: String) -> NetReturnFile:
	var config := ConfigFile.new()
	if file_path.is_empty() or not FileAccess.file_exists(file_path) or config.load(file_path) != OK:
		return null
	var file := NetReturnFile.new()
	file.path = file_path
	file.address = str(config.get_value(SECTION, "address", ""))
	file.port = int(config.get_value(SECTION, "port", 0))
	file.token = str(config.get_value(SECTION, "token", "")).hex_decode()
	file.attempt = int(config.get_value(SECTION, "attempt", 0))
	file.name = str(config.get_value(SECTION, "name", ""))
	file.heard = float(config.get_value(SECTION, "heard", 0.0))
	file.window = float(config.get_value(SECTION, "window", 0.0))
	file.heartbeat = float(config.get_value(SECTION, "heartbeat", 0.0))
	if file.address.is_empty() or file.port <= 0 or file.token.size() != NetPackets.TOKEN_SIZE:
		return null
	return file


## The time now, as the file counts it: Unix time, s.
static func now() -> float:
	return Time.get_unix_time_from_system()


## Whether a running game holds the file: its heartbeat is fresh.
func is_held() -> bool:
	return now() - heartbeat < STALE_AFTER


## Whether the game can come back with this file: no running game holds it, and the server still keeps the slot.
func can_return() -> bool:
	return not is_held() and now() < heard + window


## Writes the file with a fresh heartbeat.
func write() -> Error:
	var config := ConfigFile.new()
	config.set_value(SECTION, "address", address)
	config.set_value(SECTION, "port", port)
	config.set_value(SECTION, "token", token.hex_encode())
	config.set_value(SECTION, "attempt", attempt)
	config.set_value(SECTION, "name", name)
	config.set_value(SECTION, "heard", heard)
	config.set_value(SECTION, "window", window)
	heartbeat = now()
	config.set_value(SECTION, "heartbeat", heartbeat)
	return config.save(path)


## Removes the file if it is still this one: the same token.
func remove() -> void:
	var current := read(path)
	if current != null and current.token == token:
		DirAccess.remove_absolute(path)
