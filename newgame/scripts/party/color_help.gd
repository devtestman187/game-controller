## "Colorblind mode": which of player_colors.gd's sets this device has chosen, kept in one small file, and which one
## counts now. In somebody's party the host's set counts (follow_host); the device's own choice is saved all the same and is
## used again after follow_own. A host's set is never written to the file.
extends RefCounted

const PlayerColors := preload("res://scripts/player_colors.gd")
const SavedJson := preload("res://scripts/party/saved_json.gd")

const VERSION := 1
const SET_KEY := "set"
## No host's set counts: the device's own does.
const _NO_HOST := -1

## Tests replace it, so none touches the player's choice.
static var default_path := "user://color_help.json"

static var _host_set := _NO_HOST
## The device's own choice as last read or chosen.
static var _own := PlayerColors.EVERYONE


## The device's own choice; EVERYONE when nothing was saved or the file is broken.
static func saved() -> int:
	var held: Variant = SavedJson.read(default_path, VERSION).get(SET_KEY)
	# JSON gives every number as a float.
	if typeof(held) != TYPE_FLOAT:
		return PlayerColors.EVERYONE
	var number: float = held
	if number != floorf(number) or not _is_set(number):
		return PlayerColors.EVERYONE
	return int(number)


## The device's own choice without reading the file, as last applied or chosen: what a host tells its phones.
static func own() -> int:
	return _own


## Saves this device's choice and uses it, unless a host's set counts. A number that is no set changes nothing.
static func choose(set_number: int) -> Error:
	if not _is_set(set_number):
		return ERR_INVALID_PARAMETER
	var error := SavedJson.write(default_path, VERSION, {SET_KEY: set_number})
	_own = set_number
	if _host_set == _NO_HOST:
		PlayerColors.use(set_number)
	return error


## Puts the colors that count in use: at the game's start, and when the device's own counts again.
static func apply_saved() -> void:
	_own = saved()
	PlayerColors.use(_own if _host_set == _NO_HOST else _host_set)


## The host's set counts from now on. A number that is no set means EVERYONE, as player_colors.gd takes it.
static func follow_host(set_number: int) -> void:
	_host_set = set_number if _is_set(set_number) else PlayerColors.EVERYONE
	PlayerColors.use(_host_set)


## Back to the device's own choice.
static func follow_own() -> void:
	_host_set = _NO_HOST
	apply_saved()


static func _is_set(number: float) -> bool:
	return number >= PlayerColors.EVERYONE and number <= PlayerColors.BLUE_YELLOW
