## The pieces of music, read from list.json beside them: each with its file, the game it belongs to, its short name and
## where its loop starts again. With no list there is no music.
extends RefCounted

const Same := preload("res://scripts/sound/music_list.gd")
const LIST_FILE := "list.json"


class Piece:
	var file := ""
	## "rally", "shape", or "both" for the pages' own pieces.
	var game := ""
	var title := ""
	var loop_at_s := 0.0


## Tests replace it, so none needs the music files.
static var default_folder := "res://assets/music"
static var _shared: Same

var folder := ""
var pieces: Array[Piece] = []


## The list of the default folder, read once.
static func shared() -> Same:
	if _shared == null or _shared.folder != default_folder:
		var path := default_folder.path_join(LIST_FILE)
		var text := FileAccess.get_file_as_string(path) if FileAccess.file_exists(path) else ""
		_shared = from_text(text, default_folder)
	return _shared


static func from_text(text: String, in_folder: String) -> Same:
	var out := Same.new()
	out.folder = in_folder
	var json := JSON.new()
	if text == "":
		return out
	if json.parse(text) != OK or not json.data is Array:
		push_warning("the music list is not a list: " + in_folder)
		return out
	var entries: Array = json.data
	for entry: Variant in entries:
		var piece := _piece(entry)
		if piece == null:
			push_warning("a piece without a file in the music list: " + str(entry))
		else:
			out.pieces.append(piece)
	return out


func of_game(game: String) -> Array[Piece]:
	var out: Array[Piece] = []
	for piece in pieces:
		if piece.game == game:
			out.append(piece)
	return out


## Null when the list has no such file.
func by_file(file: String) -> Piece:
	for piece in pieces:
		if piece.file == file:
			return piece
	return null


func path_of(piece: Piece) -> String:
	return folder.path_join(piece.file)


static func _piece(entry: Variant) -> Piece:
	if not entry is Dictionary:
		return null
	var held: Dictionary = entry
	if str(held.get("file", "")) == "":
		return null
	var piece := Piece.new()
	piece.file = str(held["file"])
	piece.game = str(held.get("game", ""))
	piece.title = str(held.get("name", ""))
	# Behind its loop end a file holds a copy of what follows its loop start, so that looping the file's end to the
	# same distance behind the start is the loop that was cut.
	var start := _number(held, "loop_start_s", 0.0)
	var end := _number(held, "loop_end_s", 0.0)
	var length := _number(held, "seconds", 0.0)
	piece.loop_at_s = start + maxf(length - end, 0.0) if end > 0.0 else start
	return piece


static func _number(held: Dictionary, key: String, otherwise: float) -> float:
	var value: Variant = held.get(key)
	if typeof(value) != TYPE_FLOAT:
		return otherwise
	return value
