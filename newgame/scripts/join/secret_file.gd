## The file on this device that keeps the secret of the seat had last, with the address of the host that gave it, so
## the app can come back after a restart and no other host is ever sent it. Nothing here is logged.
extends RefCounted

const Codec := preload("res://scripts/join/codec.gd")
const FoundHost := preload("res://scripts/join/found_host.gd")
const TextFile := preload("res://scripts/text_file.gd")
const Values := preload("res://scripts/join/value_checks.gd")

var path: String


func _init(file_path: String = "user://last-secret.txt") -> void:
	path = file_path


## The one spelling of a host's address, as a join sends to it and as the file keeps it.
static func url_of(address: String, port: int) -> String:
	return "ws://%s:%d" % ["[%s]" % address if address.contains(":") else address, port]


## The host the kept secret is for; null when the file holds none that can be tried.
func host() -> FoundHost:
	var lines := _load().split("\n")
	if lines.size() != 2 or not _is_secret(lines[1]):
		return null
	var at := lines[0].trim_prefix("ws://")
	var colon := at.rfind(":")
	var address := at.left(colon).trim_prefix("[").trim_suffix("]")
	var port := at.substr(colon + 1).to_int()
	# Spelling it again refuses a changed line: no scheme, leading zeros, missing brackets.
	if not address.is_valid_ip_address() or port < 1 or port > FoundHost.MAX_PORT or url_of(address, port) != lines[0]:
		return null
	var found := FoundHost.new()
	found.address = address
	found.port = port
	return found


## Empty when the file holds none for this address, or anything that is no secret.
func read(url: String) -> String:
	var lines := _load().split("\n")
	if lines.size() != 2 or lines[0] != url or not _is_secret(lines[1]):
		return ""
	return lines[1]


func write(url: String, secret: String) -> void:
	_store(url + "\n" + secret)


## Only that host's secret: a refusal says nothing about another's. What a cut-off write left beside the file goes too.
func forget(url: String) -> void:
	if read(url) != "":
		_store("")
	_drop_second()


static func _is_secret(text: String) -> bool:
	return Values.is_made_of(text, Codec.SECRET_CHARS, Codec.HEX_DIGITS)


func _load() -> String:
	return TextFile.new(path).read()


func _drop_second() -> void:
	TextFile.new(path).drop_second()


func _store(text: String) -> void:
	var failed := TextFile.new(path).put(text)
	if failed != OK:
		push_error("cannot save the seat: " + error_string(failed))
