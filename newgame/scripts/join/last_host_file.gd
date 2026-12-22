## The file on this device that keeps the address of the host that worked last.
extends RefCounted

const Words := preload("res://scripts/join/finder_words.gd")

var path: String


func _init(file_path: String = "user://last-host.txt") -> void:
	path = file_path


## Empty when there is none, or when the file holds anything but a private address.
func read() -> String:
	if not FileAccess.file_exists(path):
		return ""
	var text := FileAccess.get_file_as_string(path).strip_edges()
	return text if Words.is_private(text) else ""


func write(address: String) -> void:
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		push_error("cannot save the last host: " + error_string(FileAccess.get_open_error()))
		return
	file.store_string(address)
