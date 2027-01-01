## A small text file on this device, such as a set of choices. Who reads it makes sense of what is in it; tests put a
## fake in its place.
extends RefCounted

## Added to the path for the second file, which a new text goes to first: a cut in the middle leaves the old text whole.
const SECOND_SUFFIX := ".new"

var path: String


func _init(file_path: String) -> void:
	path = file_path


## Empty when there is no file yet or it cannot be read, which means the defaults.
func read() -> String:
	if not FileAccess.file_exists(path):
		return ""
	return FileAccess.get_file_as_string(path)


func write(text: String) -> void:
	var failed := put(path, text)
	if failed != OK:
		push_error("cannot save %s: %s" % [path, error_string(failed)])


## Writes the text beside what is there, then takes its place. What is there stays when that fails.
static func put(to: String, text: String) -> Error:
	var file := FileAccess.open(to + SECOND_SUFFIX, FileAccess.WRITE)
	if file == null:
		return FileAccess.get_open_error()
	file.store_string(text)
	var stored := file.get_error()
	file.close()
	if stored != OK:
		return stored
	return DirAccess.rename_absolute(to + SECOND_SUFFIX, to)
