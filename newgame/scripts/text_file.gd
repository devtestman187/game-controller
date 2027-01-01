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


## Writes the text beside what is there, then takes its place. What is there stays when that fails, and only that.
func put(text: String) -> Error:
	var failed := put_or_leave(text)
	if failed != OK:
		drop_second()
	return failed


## As put(), but a text that could not take its place stays in the second file, for a reader that looks there too.
func put_or_leave(text: String) -> Error:
	var file := _open(path + SECOND_SUFFIX, FileAccess.WRITE)
	if file == null:
		return FileAccess.get_open_error()
	var stored := _fill(file, text)
	file.close()
	if stored != OK:
		return stored
	return DirAccess.rename_absolute(path + SECOND_SUFFIX, path)


## Adds one line at the end, in place, for a file that another app reads and empties. Opened and closed each time.
## Says whether it did; it prints nothing, as the error notes use it.
static func add_line(file_path: String, line: String) -> bool:
	# READ_WRITE keeps what is there, and needs the file to be there.
	var mode := FileAccess.READ_WRITE if FileAccess.file_exists(file_path) else FileAccess.WRITE
	var file := _open(file_path, mode)
	if file == null:
		return false
	file.seek_end()
	file.store_line(line)
	file.close()
	return true


## The one place that opens a file to write.
static func _open(file_path: String, mode: FileAccess.ModeFlags) -> FileAccess:
	return FileAccess.open(file_path, mode)


## Removes what a write that was cut off left beside the file.
func drop_second() -> void:
	if FileAccess.file_exists(path + SECOND_SUFFIX):
		DirAccess.remove_absolute(path + SECOND_SUFFIX)


func _fill(file: FileAccess, text: String) -> Error:
	file.store_string(text)
	return file.get_error()
