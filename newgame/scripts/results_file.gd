## The file that keeps the last speed results on this device. speed_results.gd reads what is in it; tests put a fake in
## its place.
extends RefCounted

var path: String


func _init(file_path: String = "user://speed_results.json") -> void:
	path = file_path


## Empty when there is no file yet or it cannot be read, which means no results.
func read() -> String:
	if not FileAccess.file_exists(path):
		return ""
	return FileAccess.get_file_as_string(path)


func write(text: String) -> void:
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		push_error("cannot save the speed results: " + error_string(FileAccess.get_open_error()))
		return
	file.store_string(text)
