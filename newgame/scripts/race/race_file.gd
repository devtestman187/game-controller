## The file that keeps the race's slider choices on this device. race_sliders.gd reads what is in it; tests put a
## fake in its place. It is written so that a cut leaves the choices before it whole, as party/saved_json.gd does: to a
## second file first, which is then renamed over the first.
extends RefCounted

## Added to the path for the second file.
const SECOND_SUFFIX := ".new"

var path: String


func _init(file_path: String = "user://race.json") -> void:
	path = file_path


## Empty when there is no file yet or it cannot be read, which means the defaults.
func read() -> String:
	if not FileAccess.file_exists(path):
		return ""
	return FileAccess.get_file_as_string(path)


func write(text: String) -> void:
	var failed := _replace(text)
	if failed != OK:
		push_error("cannot save the race sliders: " + error_string(failed))


func _replace(text: String) -> Error:
	var file := FileAccess.open(path + SECOND_SUFFIX, FileAccess.WRITE)
	if file == null:
		return FileAccess.get_open_error()
	var stored := _fill(file, text)
	file.close()
	return stored if stored != OK else DirAccess.rename_absolute(path + SECOND_SUFFIX, path)


func _fill(file: FileAccess, text: String) -> Error:
	file.store_string(text)
	return file.get_error()
