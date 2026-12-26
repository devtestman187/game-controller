## The host's last choices for a party, in one small file: read each time, so nothing is kept twice. A broken or missing
## file means the defaults. A further choice is one more key, and writing one keeps the others.
extends RefCounted

const SavedJson := preload("res://scripts/party/saved_json.gd")
const Party := preload("res://scripts/party/party.gd")

const VERSION := 1
const LENGTH_KEY := "length"
const PUZZLES_KEY := "puzzles"
const PUZZLE_TIME_KEY := "puzzle_time_s"
const GAMES_KEY := "games"
const ONE_TEAM_KEY := "one_team"
## The games a party can be set to; "both" take turns, and is where a new player starts.
const GAMES: Array[String] = ["both", "rally", "shape"]
const GAMES_START := "both"
## The choice with which no Shape Race comes up.
const GAMES_RALLY_ONLY := "rally"
## The puzzle choices, easiest first; "mixed" takes all the levels, and is where a new player starts.
const PUZZLES: Array[String] = ["easy", "mixed", "hard"]
const PUZZLES_START := "mixed"
## The times offered, in seconds, around the round's own limit, which is where a new player starts.
const PUZZLE_TIMES_S: Array[int] = [90, 120, 180]
const PUZZLE_TIME_START_S := 120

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


## The last length chosen, in games, is written here.
func set_length(games: int) -> Error:
	if not Party.LENGTHS.has(games):
		return ERR_INVALID_PARAMETER
	return _keep(LENGTH_KEY, games)


## Which puzzles the next Shape Race takes when playing alone: one of PUZZLES.
func puzzles() -> String:
	var held: Variant = SavedJson.read(path, VERSION).get(PUZZLES_KEY)
	for level in PUZZLES:
		if typeof(held) == TYPE_STRING and held == level:
			return level
	return PUZZLES_START


func set_puzzles(level: String) -> Error:
	if not PUZZLES.has(level):
		return ERR_INVALID_PARAMETER
	return _keep(PUZZLES_KEY, level)


## How long one puzzle of the next Shape Race may take when playing alone, in seconds.
func puzzle_time_s() -> int:
	var held: Variant = SavedJson.read(path, VERSION).get(PUZZLE_TIME_KEY)
	for seconds in PUZZLE_TIMES_S:
		if typeof(held) == TYPE_FLOAT and held == float(seconds):
			return seconds
	return PUZZLE_TIME_START_S


func set_puzzle_time_s(seconds: int) -> Error:
	if not PUZZLE_TIMES_S.has(seconds):
		return ERR_INVALID_PARAMETER
	return _keep(PUZZLE_TIME_KEY, seconds)


## Which games the party plays: one of GAMES. A file from before this choice means both.
func game_choice() -> String:
	var held: Variant = SavedJson.read(path, VERSION).get(GAMES_KEY)
	for choice in GAMES:
		if typeof(held) == TYPE_STRING and held == choice:
			return choice
	return GAMES_START


func set_game_choice(choice: String) -> Error:
	if not GAMES.has(choice):
		return ERR_INVALID_PARAMETER
	return _keep(GAMES_KEY, choice)


## Whether everybody builds on one board in a Shape Race. Off until the host turns it on.
func one_team() -> bool:
	var held: Variant = SavedJson.read(path, VERSION).get(ONE_TEAM_KEY)
	return typeof(held) == TYPE_BOOL and held == true


func set_one_team(on: bool) -> Error:
	return _keep(ONE_TEAM_KEY, on)


func _keep(key: String, value: Variant) -> Error:
	var data := SavedJson.read(path, VERSION)
	data[key] = value
	return SavedJson.write(path, VERSION, data)
