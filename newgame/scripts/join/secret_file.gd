## The file on this device that keeps the secret of the seat had last, with the address of the host that gave it, so
## the app can come back after a restart and no other host is ever sent it. Nothing here is logged.
extends RefCounted

const Codec := preload("res://scripts/join/codec.gd")

var path: String


func _init(file_path: String = "user://last-secret.txt") -> void:
	path = file_path


## Empty when the file holds none for this address, or anything that is no secret.
func read(url: String) -> String:
	var lines := _load().split("\n")
	if lines.size() != 2 or lines[0] != url or not _is_secret(lines[1]):
		return ""
	return lines[1]


func write(url: String, secret: String) -> void:
	_store(url + "\n" + secret)


## Only that host's secret: a refusal says nothing about another's.
func forget(url: String) -> void:
	if read(url) != "":
		_store("")


static func _is_secret(text: String) -> bool:
	if text.length() != Codec.SECRET_CHARS:
		return false
	for character in text:
		if not Codec.HEX_DIGITS.contains(character):
			return false
	return true


func _load() -> String:
	return FileAccess.get_file_as_string(path) if FileAccess.file_exists(path) else ""


func _store(text: String) -> void:
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		push_error("cannot save the seat: " + error_string(FileAccess.get_open_error()))
		return
	file.store_string(text)
