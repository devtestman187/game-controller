## The two small files of the recorder: the unfinished record and when the last party here ended. Written as
## text_file.gd does. Damage gives nothing, which is no record and so nothing sent.
extends RefCounted

const TextFile := preload("res://scripts/text_file.gd")

const OPEN := "open.json"
const LAST := "last.json"


static func read(folder: String, file: String) -> Dictionary:
	var json := JSON.new()
	var text := TextFile.new(folder.path_join(file)).read()
	if text == "" or json.parse(text) != OK or not json.data is Dictionary:
		return {}
	var held: Dictionary = _whole(json.data)
	return held


static func write(folder: String, file: String, data: Dictionary) -> void:
	DirAccess.make_dir_recursive_absolute(folder)
	TextFile.new(folder.path_join(file)).put(JSON.stringify(data))


static func remove(folder: String, file: String) -> void:
	var path := folder.path_join(file)
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(path)


# A whole number comes back from JSON as a float; the record holds it as it was.
static func _whole(value: Variant) -> Variant:
	if value is float:
		var number: float = value
		return int(number) if number == floorf(number) else number
	if value is Array:
		var list: Array = value
		return list.map(_whole)
	if value is Dictionary:
		var held: Dictionary = value
		var out := {}
		for key: Variant in held:
			out[key] = _whole(held[key])
		return out
	return value
