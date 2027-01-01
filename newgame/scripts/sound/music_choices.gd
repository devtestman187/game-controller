## What this device chose for the music: the loudness and each game's piece, kept in its own small file.
extends RefCounted

const Same := preload("res://scripts/sound/music_choices.gd")
const MusicList := preload("res://scripts/sound/music_list.gd")
const SavedJson := preload("res://scripts/party/saved_json.gd")

const VERSION := 1
## The loudness in percent; 0 is Off.
const VOLUMES: Array[int] = [0, 20, 40, 60, 80, 100]
const FIRST_VOLUME := 60
const VOLUME_KEY := "volume"
const VOICES_KEY := "voices"
const OFF := "off"
const OFF_WORDS := "Off"

## Tests replace it, so none touches the player's choice.
static var default_path := "user://music.json"
static var _current: Same

var path := ""
var volume := FIRST_VOLUME
## Each a file of the list, OFF, or "" for the list's first piece of that game.
var rally := ""
var shape := ""
## The two hosts who talk during the games.
var voices := true


## The choices of the default file, read once: the rows that change them and the player that follows them share it.
static func current() -> Same:
	if _current == null or _current.path != default_path:
		_current = load_from(default_path)
	return _current


static func load_from(file_path: String) -> Same:
	var out := Same.new()
	out.path = file_path
	var held := SavedJson.read(file_path, VERSION)
	var loudness: Variant = held.get(VOLUME_KEY)
	if typeof(loudness) == TYPE_FLOAT:
		var percent: float = loudness
		if percent == floorf(percent) and VOLUMES.has(int(percent)):
			out.volume = int(percent)
	for game: String in ["rally", "shape"]:
		var file: Variant = held.get(game)
		if typeof(file) == TYPE_STRING:
			out.set(game, file)
	var talk: Variant = held.get(VOICES_KEY)
	if typeof(talk) == TYPE_BOOL:
		out.voices = talk
	return out


func save() -> Error:
	return SavedJson.write(path, VERSION,
		{VOLUME_KEY: volume, "rally": rally, "shape": shape, VOICES_KEY: voices})


## The piece that plays in `game`; null for Off, or where the list has none.
func piece_for(game: String, list: MusicList) -> MusicList.Piece:
	var pieces := list.of_game(game)
	var at := _index(game, pieces)
	return pieces[at] if at < pieces.size() else null


## `key` is "volume", "rally" or "shape": one step on or back, stopping at the ends. Off is the lowest loudness and
## follows the last piece.
func step(key: String, by: int, list: MusicList) -> void:
	if key == VOLUME_KEY:
		volume = VOLUMES[clampi(VOLUMES.find(volume) + by, 0, VOLUMES.size() - 1)]
		return
	var pieces := list.of_game(key)
	var at := clampi(_index(key, pieces) + by, 0, pieces.size())
	set(key, pieces[at].file if at < pieces.size() else OFF)


## Whether `key` stands at its lowest (`by` -1) or highest (1).
func at_end(key: String, by: int, list: MusicList) -> bool:
	var at := VOLUMES.find(volume)
	var last := VOLUMES.size() - 1
	if key != VOLUME_KEY:
		var pieces := list.of_game(key)
		at = _index(key, pieces)
		last = pieces.size()
	return at == (0 if by < 0 else last)


## The words of the choice: "60%", "1 Big Beat" or "Off".
func shown(key: String, list: MusicList) -> String:
	if key == VOLUME_KEY:
		return OFF_WORDS if volume == 0 else "%d%%" % volume
	var pieces := list.of_game(key)
	var at := _index(key, pieces)
	return OFF_WORDS if at == pieces.size() else "%d %s" % [at + 1, pieces[at].title]


## Where the choice stands among the pieces; their number for Off. A file that is gone gives the first piece.
func _index(game: String, pieces: Array[MusicList.Piece]) -> int:
	var chosen: String = rally if game == "rally" else shape
	if chosen == OFF:
		return pieces.size()
	for i in pieces.size():
		if pieces[i].file == chosen:
			return i
	return 0
