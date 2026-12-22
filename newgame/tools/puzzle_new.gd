## Makes a new puzzle from the folder's template and lists it in the index (the port of tools/level_new.dart for the
## puzzle kind, with its words). Nothing is written when anything is wrong.
extends RefCounted

const Loader := preload("res://scripts/shape/shape_loader.gd")
const TEMPLATE_FILE := "_template.json"
const ID_PATTERN := "^[a-z0-9][a-z0-9-]*$"


## "Cat Face" from "cat-face": the name when none is given.
static func name_from_id(id: String) -> String:
	var words := PackedStringArray()
	for word in id.split("-", false):
		words.append(word[0].to_upper() + word.substr(1))
	return " ".join(words)


## Writes folder/id.json and the index, and returns "", or returns why not.
static func create(folder: String, id: String, level: String, title: String) -> String:
	var path := folder.path_join(id + ".json")
	var refusal := _refusal(folder, id, level, title)
	if refusal != "":
		return refusal
	var index_path := folder.path_join(Loader.INDEX_FILE)
	var loader := Loader.new()
	var listed := loader.parse_index(FileAccess.get_file_as_string(index_path))
	if loader.error != "":
		return "index.json needs a \"puzzles\" list"
	if listed.has(id):
		return "index.json already lists \"%s\"" % id
	var text := _from_template(FileAccess.get_file_as_string(folder.path_join(TEMPLATE_FILE)),
		{"id": id, "name": title, "level": level})
	if text == "":
		return "The template needs \"id\", \"name\" and \"level\""
	listed.insert(_place(folder, listed, level), id)
	# One line, spaced as the index has always been written.
	var names := PackedStringArray()
	for each in listed:
		names.append(JSON.stringify(each))
	if not _write(path, text) or not _write(index_path, "{\"puzzles\": [%s]}\n" % ", ".join(names)):
		return "Could not write %s or its index" % path
	return ""


static func _refusal(folder: String, id: String, level: String, title: String) -> String:
	if RegEx.create_from_string(ID_PATTERN).search(id) == null:
		return "\"%s\" is not a puzzle id: use lower case letters, digits and hyphens, like \"cat-face\"" % id
	if not Loader.LEVELS.has(level):
		return "\"%s\" is not a level: use %s" % [level, " or ".join(PackedStringArray(Loader.LEVELS))]
	if title.strip_edges() == "":
		return "A puzzle needs a name"
	if FileAccess.file_exists(folder.path_join(id + ".json")):
		return "puzzle %s already exists: %s" % [id, folder.path_join(id + ".json")]
	for needed: String in [TEMPLATE_FILE, Loader.INDEX_FILE]:
		if not FileAccess.file_exists(folder.path_join(needed)):
			return "%s is missing" % folder.path_join(needed)
	return ""


## The template with each key's text replaced and every other line kept, or "" when a key is not written there.
static func _from_template(template: String, wanted: Dictionary[String, String]) -> String:
	var json := JSON.new()
	if json.parse(template) != OK or not json.data is Dictionary:
		return ""
	var data: Dictionary = json.data
	var text := template
	for key: String in wanted:
		var old := "\"%s\": %s" % [key, JSON.stringify(data.get(key))]
		var at := text.find(old)
		if at < 0:
			return ""
		text = text.left(at) + "\"%s\": %s" % [key, JSON.stringify(wanted[key])] + text.substr(at + old.length())
	return text


## Just after the last listed puzzle of the level, else at the end.
static func _place(folder: String, listed: Array[String], level: String) -> int:
	var at := listed.size()
	for i in listed.size():
		var json := JSON.new()
		var path := folder.path_join(listed[i] + ".json")
		if FileAccess.file_exists(path) and json.parse(FileAccess.get_file_as_string(path)) == OK \
				and json.data is Dictionary:
			var data: Dictionary = json.data
			if str(data.get("level")) == level:
				at = i + 1
	return at


static func _write(path: String, text: String) -> bool:
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(text)
	file.close()
	return true
