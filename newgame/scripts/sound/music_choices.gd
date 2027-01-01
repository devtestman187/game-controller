## What this device chose to hear: the music's loudness and each game's piece, the sounds' loudness and the voices,
## kept in its own small file.
extends RefCounted

const Same := preload("res://scripts/sound/music_choices.gd")
const MusicList := preload("res://scripts/sound/music_list.gd")
const SavedJson := preload("res://scripts/party/saved_json.gd")

const VERSION := 1
## The loudness in percent; 0 is Off.
const VOLUMES: Array[int] = [0, 20, 40, 60, 80, 100]
const FIRST_VOLUME := 60
const VOLUME_KEY := "volume"
const SOUNDS_KEY := "sounds"
const VOICES_KEY := "voices"
const OFF := "off"
const OFF_WORDS := "Off"
const ON_WORDS := "On"

## Tests replace it, so none touches the player's choice.
static var default_path := "user://music.json"
static var _current: Same

var path := ""
var volume := FIRST_VOLUME
## The sound effects' loudness, in the music's steps.
var sounds := FIRST_VOLUME
## The two hosts who talk during the games.
var voices := true
## Each a file of the list, OFF, or "" for the list's first piece of that game.
var rally := "":
	set(file):
		picks += int(file != rally)
		rally = file
var shape := "":
	set(file):
		picks += int(file != shape)
		shape = file
## Goes up with every other piece chosen, so that who follows the choices sees it at a glance.
var picks := 0


## The choices of the default file, read once: the rows that change them and the player that follows them share it.
static func current() -> Same:
	if _current == null or _current.path != default_path:
		_current = load_from(default_path)
	return _current


static func load_from(file_path: String) -> Same:
	var out := Same.new()
	out.path = file_path
	var held := SavedJson.read(file_path, VERSION)
	for key: String in [VOLUME_KEY, SOUNDS_KEY]:
		var loudness: Variant = held.get(key)
		if typeof(loudness) == TYPE_FLOAT:
			var percent: float = loudness
			if percent == floorf(percent) and VOLUMES.has(int(percent)):
				out.set(key, int(percent))
	var said: Variant = held.get(VOICES_KEY)
	if typeof(said) == TYPE_BOOL:
		out.voices = said
	for game: String in ["rally", "shape"]:
		var file: Variant = held.get(game)
		if typeof(file) == TYPE_STRING:
			out.set(game, file)
	return out


func save() -> Error:
	return SavedJson.write(path, VERSION,
		{VOLUME_KEY: volume, SOUNDS_KEY: sounds, VOICES_KEY: voices, "rally": rally, "shape": shape})


## The piece that plays in `game`; null for Off, or where the list has none. Asked in every picture: no list is made.
func piece_for(game: String, list: MusicList) -> MusicList.Piece:
	var chosen := rally if game == "rally" else shape
	if chosen == OFF:
		return null
	var first: MusicList.Piece = null
	for piece in list.pieces:
		if piece.game != game:
			continue
		if piece.file == chosen:
			return piece
		if first == null:
			first = piece
	return first


## `key` is "volume", "sounds", "voices", "rally" or "shape": one step on or back, stopping at the ends. Off is the
## lowest loudness and follows the last piece; voices stand at Off or On.
func step(key: String, by: int, list: MusicList) -> void:
	if key == VOICES_KEY:
		voices = by > 0
		return
	if _is_loudness(key):
		set(key, VOLUMES[clampi(VOLUMES.find(_percent(key)) + by, 0, VOLUMES.size() - 1)])
		return
	var pieces := list.of_game(key)
	var at := clampi(_index(key, pieces) + by, 0, pieces.size())
	set(key, pieces[at].file if at < pieces.size() else OFF)


## Whether `key` stands at its lowest (`by` -1) or highest (1).
func at_end(key: String, by: int, list: MusicList) -> bool:
	if key == VOICES_KEY:
		return voices == (by > 0)
	var at := VOLUMES.find(_percent(key))
	var last := VOLUMES.size() - 1
	if not _is_loudness(key):
		var pieces := list.of_game(key)
		at = _index(key, pieces)
		last = pieces.size()
	return at == (0 if by < 0 else last)


## The words of the choice: "60%", "1 Big Beat" or "Off".
func shown(key: String, list: MusicList) -> String:
	if key == VOICES_KEY:
		return ON_WORDS if voices else OFF_WORDS
	if _is_loudness(key):
		return OFF_WORDS if _percent(key) == 0 else "%d%%" % _percent(key)
	var pieces := list.of_game(key)
	var at := _index(key, pieces)
	return OFF_WORDS if at == pieces.size() else "%d %s" % [at + 1, pieces[at].title]


static func _is_loudness(key: String) -> bool:
	return key == VOLUME_KEY or key == SOUNDS_KEY


func _percent(key: String) -> int:
	return sounds if key == SOUNDS_KEY else volume


## Where the choice stands among the pieces; their number for Off. A file that is gone gives the first piece.
func _index(game: String, pieces: Array[MusicList.Piece]) -> int:
	var chosen: String = rally if game == "rally" else shape
	if chosen == OFF:
		return pieces.size()
	for i in pieces.size():
		if pieces[i].file == chosen:
			return i
	return 0
