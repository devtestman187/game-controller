## The file that keeps a set of choices on this device: the graphics ones (graphics.gd reads what is in it) or, at
## another path, Shape Race's sliders. Tests put a fake in its place.
extends RefCounted

var path: String


func _init(file_path: String = "user://graphics.json") -> void:
	path = file_path


## Empty when there is no file yet or it cannot be read, which means the defaults.
func read() -> String:
	if not FileAccess.file_exists(path):
		return ""
	return FileAccess.get_file_as_string(path)


func write(text: String) -> void:
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		push_error("cannot save the choices in " + path + ": " + error_string(FileAccess.get_open_error()))
		return
	file.store_string(text)
