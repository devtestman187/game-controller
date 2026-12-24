## The phone's own name, in one small file, so that a child picks it once. A broken or missing file, or a name the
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


## The name kept here, or "" when there is none: this device has not chosen one yet.
func saved() -> String:
	var held: Variant = SavedJson.read(path, VERSION).get(NAME_KEY)
	if typeof(held) != TYPE_STRING:
		return ""
	var text: String = held
	return Names.clean(text)


## The kept name, else one from the list by this generator.
func saved_or_pick(rng: RandomNumberGenerator) -> String:
	var kept := saved()
	return kept if kept != "" else Names.PICKS[rng.randi_range(0, Names.PICKS.size() - 1)]


## A refused name changes nothing.
func keep(text: String) -> Error:
	var name := Names.clean(text)
	if name == "":
		return ERR_INVALID_PARAMETER
	return SavedJson.write(path, VERSION, {NAME_KEY: name})
