## The outbox of finished party records that wait for a yes to be sent. Only a record whose party began while the answer
## was yes goes in, as shared_part.gd and size_trim.gd leave it. The newest KEEP are kept: age is the order of `add`
## calls, written in an index file beside the records, so it survives a restart and needs no clock. Nothing is sent
## here; the sender reads pending() and removes what it has sent.
extends RefCounted

const TextFile := preload("res://scripts/text_file.gd")
const SharedPart := preload("res://scripts/stats/shared_part.gd")
const SizeTrim := preload("res://scripts/stats/size_trim.gd")

const KEEP := 50
const MAX_ID := 40
const INDEX := "order.index"
const ID_CHARS := "0123456789abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ_-"
## Tests run in a folder under here; the game uses user://stats/out.
const TEST_ROOT := "res://build/probe/"

## Where the records wait. An empty, root or project folder is never emptied or removed from (see may_use).
var folder := "user://stats/out"
## Asked before every add and by the sender; missing, or anything but true, is no.
var allowed: Callable


## Only a folder one level or more below the user or test root. Any other name would mean the project or the user's
## whole storage, so nothing is written to it or removed from it.
static func may_use(path: String) -> bool:
	if path.contains(".."):
		return false
	if path.begins_with("user://"):
		return path.trim_prefix("user://").trim_suffix("/") != ""
	return path.begins_with(TEST_ROOT) and path.trim_prefix(TEST_ROOT).trim_suffix("/") != ""


func add(record: Dictionary, allowed_at_start: Variant) -> void:
	if not _yes_now():
		empty()
		return
	if not _is_true(allowed_at_start) or not may_use(folder):
		return
	var raw: Variant = record.get("id")
	if typeof(raw) != TYPE_STRING or not _valid_id(raw):
		return
	var id: String = raw
	var kept := SizeTrim.trim(SharedPart.of(record))
	if SizeTrim.bytes_of(kept) > SizeTrim.MAX_BYTES:
		return
	DirAccess.make_dir_recursive_absolute(folder)
	if TextFile.new(_path(id)).put(JSON.stringify(kept)) != OK:
		return
	var order := _order()
	order.erase(id)
	order.append(id)
	while order.size() > KEEP:
		_drop(order.pop_front())
	_save(order)


## The kept records' file paths, oldest first. A record whose file is gone is left out.
func pending() -> PackedStringArray:
	var paths := PackedStringArray()
	if not may_use(folder):
		return paths
	for id in _order():
		if FileAccess.file_exists(_path(id)):
			paths.append(_path(id))
	return paths


## Removes one record, and only a file directly in this folder whose name is a valid id with .json.
func remove(path: String) -> void:
	var file := path.get_file()
	if not may_use(folder) or path.get_base_dir() != folder or not file.ends_with(".json"):
		return
	var id := file.trim_suffix(".json")
	if not _valid_id(id):
		return
	_drop(id)
	var order := _order()
	order.erase(id)
	_save(order)


## Removes every record in this folder: for when the answer turns to no.
func empty() -> void:
	if not may_use(folder) or not DirAccess.dir_exists_absolute(folder):
		return
	for file in DirAccess.get_files_at(folder):
		DirAccess.remove_absolute(folder.path_join(file))


func _yes_now() -> bool:
	return allowed.is_valid() and _is_true(allowed.call())


static func _is_true(value: Variant) -> bool:
	return typeof(value) == TYPE_BOOL and value == true


static func _valid_id(id: String) -> bool:
	if id.length() < 1 or id.length() > MAX_ID:
		return false
	for i in id.length():
		if not ID_CHARS.contains(id.substr(i, 1)):
			return false
	return true


func _path(id: String) -> String:
	return folder.path_join(id + ".json")


func _drop(id: String) -> void:
	if FileAccess.file_exists(_path(id)):
		DirAccess.remove_absolute(_path(id))


## The ids in age order, oldest first. Damage or a missing index gives an empty order.
func _order() -> Array[String]:
	var order: Array[String] = []
	var text := TextFile.new(folder.path_join(INDEX)).read()
	if text == "":
		return order
	var parsed: Variant = JSON.parse_string(text)
	if not (parsed is Array):
		return order
	for entry: Variant in parsed:
		if typeof(entry) == TYPE_STRING and _valid_id(entry):
			order.append(entry)
	return order


func _save(order: Array[String]) -> void:
	TextFile.new(folder.path_join(INDEX)).put(JSON.stringify(order))
