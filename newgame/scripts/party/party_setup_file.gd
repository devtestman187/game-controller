## The host's last choices for a party, in one small file: read each time, so nothing is kept twice. A broken or missing
## file means the defaults. A further choice is one more key, and writing one keeps the others.
extends RefCounted

const SavedJson := preload("res://scripts/party/saved_json.gd")
const Party := preload("res://scripts/party/party.gd")

const VERSION := 1
const LENGTH_KEY := "length"

## Where a new reader looks; tests replace it, so none touches the player's choices.
static var default_path := "user://party_setup.json"

var path := default_path


## The last length chosen, in games.
func length() -> int:
	var held: Variant = SavedJson.read(path, VERSION).get(LENGTH_KEY)
	for games in Party.LENGTHS:
		# A saved number comes back as a float.
		if typeof(held) == TYPE_FLOAT and held == float(games):
			return games
	return Party.START_LENGTH


func set_length(games: int) -> Error:
	if not Party.LENGTHS.has(games):
		return ERR_INVALID_PARAMETER
	var data := SavedJson.read(path, VERSION)
	data[LENGTH_KEY] = games
	return SavedJson.write(path, VERSION, data)
