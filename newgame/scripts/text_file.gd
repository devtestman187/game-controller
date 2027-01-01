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
	var failed := put(text)
	if failed != OK:
		push_error("cannot save %s: %s" % [path, error_string(failed)])


## Writes the text beside what is there, then takes its place. What is there stays when that fails.
func put(text: String) -> Error:
	var file := FileAccess.open(path + SECOND_SUFFIX, FileAccess.WRITE)
	if file == null:
		return FileAccess.get_open_error()
	var stored := _fill(file, text)
	file.close()
	if stored != OK:
		return stored
	return DirAccess.rename_absolute(path + SECOND_SUFFIX, path)


func _fill(file: FileAccess, text: String) -> Error:
	file.store_string(text)
	return file.get_error()
