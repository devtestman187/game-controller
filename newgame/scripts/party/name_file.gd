## The phone's own name, in one small file, so that a child types it once. A broken or missing file, or a name the
## rules refuse, means none. The name is never logged.
extends RefCounted

const SavedJson := preload("res://scripts/party/saved_json.gd")
const Names := preload("res://scripts/party/party_names.gd")

const VERSION := 1
const NAME_KEY := "name"

## Where a new reader looks; tests replace it, so none touches the player's name.
static var default_path := "user://party_name.json"

var path: String


func _init(file_path: String = default_path) -> void:
	path = file_path


## The name kept here, or "" when there is none.
func saved() -> String:
	var held: Variant = SavedJson.read(path, VERSION).get(NAME_KEY)
	if typeof(held) != TYPE_STRING:
		return ""
	var text: String = held
	return Names.clean(text)


## Whether this device has answered for its name, with one or with none. A broken or missing file means never.
func asked() -> bool:
	var held: Variant = SavedJson.read(path, VERSION).get(NAME_KEY)
	if typeof(held) != TYPE_STRING:
		return false
	var text: String = held
	return text == "" or Names.clean(text) != ""


## An empty or blank name is kept as "": the player has none, and has been asked. A refused name changes nothing.
func keep(text: String) -> Error:
	var name := Names.clean(text)
	if name == "" and text.lstrip(" ").rstrip(" ") != "":
		return ERR_INVALID_PARAMETER
	return SavedJson.write(path, VERSION, {NAME_KEY: name})
