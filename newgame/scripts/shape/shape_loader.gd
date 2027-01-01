## Reads a puzzle data file and checks every field. The format is that of today's Shape Race (puzzle.schema.json).
## A wrong file gives no puzzle, and "error" names the first fault as "field: what is wanted".
extends RefCounted

const Puzzle := preload("res://scripts/shape/shape_puzzle.gd")
const Piece := preload("res://scripts/shape/shape_piece.gd")
const Outline := preload("res://scripts/shape/shape_outline.gd")

## Easy, medium, hard: the order the player is offered them in.
const PUZZLE_IDS: Array[String] = ["house", "boat", "windmill"]
const DATA_DIR := "res://data/shape/"
const INDEX_FILE := "index.json"
## The puzzle file format this build reads.
const FORMAT := 1
## The words of today's Shape Race (level_header.dart) for a file made for a newer app.
const NEWER_FORMAT := "This puzzle is format %d; this build reads format %d. " \
	+ "Update the app, or save the puzzle in format %d."
const LEVELS: Array[String] = ["easy", "medium", "hard"]
const PUZZLE_REQUIRED: Array[String] = ["id", "name", "level", "pieces"]
const PUZZLE_OPTIONAL: Array[String] = ["$schema", "format", "notes"]
const PIECE_REQUIRED: Array[String] = ["id", "shape", "color", "at"]
const PIECE_OPTIONAL: Array[String] = ["kind", "angle", "rotated", "big"]
## The color names a file may use instead of "#RRGGBB"; the values are today's piece colors.
const COLOR_NAMES: Dictionary[String, String] = {
	"red": "#C0392B", "orange": "#E9762B", "yellow": "#F2C200", "green": "#27AE60", "sky": "#85C1E9",
	"blue": "#2E86C1", "purple": "#A66CFF", "brown": "#8E5B3A", "slate": "#546E7A", "silver": "#9FB8CE",
	"steel": "#7EA6C9", "sand": "#B3A285",
}

## Made once: made anew for every piece it was a fifth of the time a puzzle takes to read.
static var _hex_color := RegEx.create_from_string("^#[0-9a-fA-F]{6}$")

var error: String = ""
## The game refuses two pieces with one id. The rules checker turns this on so it can report them instead.
var allow_duplicate_ids: bool = false
## Where the puzzle files are read from; the tests point it at a folder of their own.
var data_dir: String = DATA_DIR


func load_puzzle(id: String) -> Puzzle:
	error = ""
	var path := data_dir + id + ".json"
	if not FileAccess.file_exists(path):
		_fail("file", "cannot read " + path)
		return null
	return parse(FileAccess.get_file_as_string(path), id)


## The puzzle start_id, or when its file cannot be read the next that can, going once round the library in its index's
## order; an id the library does not list is looked for through PUZZLE_IDS from their start. Null when none loads, so
## that a library with no good file ends the search.
func load_next(start_id: String) -> Puzzle:
	var ids := library_ids()
	if not ids.has(start_id):
		ids = PUZZLE_IDS
	var first := maxi(ids.find(start_id), 0)
	for step in ids.size():
		var puzzle := load_puzzle(ids[(first + step) % ids.size()])
		if puzzle != null:
			return puzzle
	return null


## Every puzzle of the library, in the order of its index.
func library_ids() -> Array[String]:
	error = ""
	var path := data_dir + INDEX_FILE
	if not FileAccess.file_exists(path):
		_fail("file", "cannot read " + path)
		return [] as Array[String]
	return parse_index(FileAccess.get_file_as_string(path))


func parse_index(text: String) -> Array[String]:
	error = ""
	var ids: Array[String] = []
	var json := JSON.new()
	if json.parse(text) == OK and json.data is Dictionary:
		var data: Dictionary = json.data
		var value: Variant = data.get("puzzles")
		var list: Array = value if value is Array else []
		if list.all(_is_id):
			ids.assign(list)
	if ids.is_empty():
		_fail("index", "want a list of puzzle ids under \"puzzles\"")
	return ids


func parse(text: String, want_id: String) -> Puzzle:
	error = ""
	var json := JSON.new()
	# JSON.new().parse reports a broken file by its result, without printing an engine error.
	if json.parse(text) != OK or not json.data is Dictionary:
		_fail("file", "not a JSON object")
		return null
	var data: Dictionary = json.data
	var puzzle := _puzzle(data, want_id)
	return puzzle if error == "" else null


## Only the first fault is kept: later ones often follow from it.
func _fail(field: String, what: String) -> void:
	if error == "":
		error = "%s: %s" % [field, what]


func _check_keys(data: Dictionary, required: Array[String], optional: Array[String], prefix: String) -> void:
	for key: String in data:
		if not required.has(key) and not optional.has(key):
			_fail(prefix + key, "unknown field")
	for key in required:
		if not data.has(key):
			_fail(prefix + key, "missing")


func _text(data: Dictionary, key: String, prefix: String) -> String:
	var value: Variant = data[key]
	if value is String and value != "":
		return value
	_fail(prefix + key, "want text")
	return ""


func _flag(data: Dictionary, key: String, prefix: String) -> bool:
	var value: Variant = data.get(key, false)
	if value is bool:
		return value
	_fail(prefix + key, "want true or false")
	return false


static func _is_number(value: Variant) -> bool:
	return value is float or value is int


static func _is_id(value: Variant) -> bool:
	return value is String and value != ""


static func _is_newer(format: Variant) -> bool:
	if not _is_number(format):
		return false
	var number := float(format)
	return number > FORMAT and number == floorf(number)


static func _is_pair(value: Variant) -> bool:
	if not value is Array:
		return false
	var list: Array = value
	return list.size() == 2 and _is_number(list[0]) and _is_number(list[1])


static func _vector(pair: Variant) -> Vector2:
	var list: Array = pair
	return Vector2(float(list[0]), float(list[1]))


func _puzzle(data: Dictionary, want_id: String) -> Puzzle:
	var puzzle := Puzzle.new()
	var format: Variant = data.get("format", FORMAT)
	# Judged first: a newer file may hold fields this build does not know.
	if _is_newer(format):
		var number: float = format
		error = NEWER_FORMAT % [int(number), FORMAT, FORMAT]
		return puzzle
	_check_keys(data, PUZZLE_REQUIRED, PUZZLE_OPTIONAL, "")
	if error != "":
		return puzzle
	# The game ignores these two, and the schema lets them be empty.
	for key: String in ["$schema", "notes"]:
		if not data.get(key, "") is String:
			_fail(key, "want text")
	if not _is_number(format) or float(format) != FORMAT:
		_fail("format", "want %d" % FORMAT)
	puzzle.id = _text(data, "id", "")
	if puzzle.id != want_id:
		_fail("id", "want \"%s\"" % want_id)
	puzzle.title = _text(data, "name", "")
	puzzle.level = _text(data, "level", "")
	if not LEVELS.has(puzzle.level):
		_fail("level", "want easy, medium or hard")
	_pieces(data["pieces"], puzzle)
	return puzzle


func _pieces(value: Variant, puzzle: Puzzle) -> void:
	var list: Array = value if value is Array else []
	if list.is_empty():
		_fail("pieces", "want a list of at least 1 piece")
		return
	var ids := PackedStringArray()
	for i in list.size():
		var prefix := "pieces[%d]." % i
		if not list[i] is Dictionary:
			_fail("pieces[%d]" % i, "want an object")
			return
		var data: Dictionary = list[i]
		var piece := _piece(data, prefix)
		if error != "":
			return
		if ids.has(piece.id) and not allow_duplicate_ids:
			_fail(prefix + "id", "already used")
		ids.append(piece.id)
		puzzle.pieces.append(piece)


func _piece(data: Dictionary, prefix: String) -> Piece:
	var piece := Piece.new()
	_check_keys(data, PIECE_REQUIRED, PIECE_OPTIONAL, prefix)
	if error != "":
		return piece
	piece.id = _text(data, "id", prefix)
	piece.kind = _text(data, "kind", prefix) if data.has("kind") else piece.id
	piece.outline = _outline(data["shape"], prefix + "shape")
	piece.color = _color(data["color"], prefix + "color")
	if _is_pair(data["at"]):
		piece.target = _vector(data["at"])
	else:
		_fail(prefix + "at", "want [x, y]")
	var angle: Variant = data.get("angle", 0)
	if _is_number(angle):
		piece.target_angle_deg = float(angle)
	else:
		_fail(prefix + "angle", "want a number")
	piece.rotated = _flag(data, "rotated", prefix)
	piece.big = _flag(data, "big", prefix)
	return piece


func _color(value: Variant, field: String) -> Color:
	if value is String:
		var name: String = value
		var hex: String = COLOR_NAMES.get(name, name)
		if _hex_color.search(hex) != null:
			return Color.html(hex)
	_fail(field, "want a color name or \"#RRGGBB\"")
	return Color.BLACK


func _outline(value: Variant, field: String) -> Outline:
	if value is Dictionary:
		var shape: Dictionary = value
		if shape.size() == 1:
			if shape.has("circle"):
				return _circle(shape["circle"], field + ".circle")
			if shape.has("rect"):
				return _rect(shape["rect"], field + ".rect")
			if shape.has("regular"):
				return _regular(shape["regular"], field + ".regular")
			if shape.has("polygon"):
				return _polygon(shape["polygon"], field + ".polygon")
	_fail(field, "want exactly one of circle, rect, regular or polygon")
	return null


func _circle(value: Variant, field: String) -> Outline:
	if _is_number(value) and float(value) > 0:
		return Outline.new(Outline.Kind.CIRCLE, PackedVector2Array(), float(value))
	_fail(field, "want a radius above 0")
	return null


func _rect(value: Variant, field: String) -> Outline:
	if _is_pair(value):
		var size := _vector(value)
		if size.x > 0 and size.y > 0:
			return Outline.new(Outline.Kind.RECT, Outline.rect_corners(size.x, size.y))
	_fail(field, "want [width, height] above 0")
	return null


func _regular(value: Variant, field: String) -> Outline:
	if _is_pair(value):
		var pair := _vector(value)
		if pair.x >= 3 and pair.x == floorf(pair.x) and pair.y > 0:
			return Outline.regular(int(pair.x), pair.y)
	_fail(field, "want [corners, radius], 3 or more corners and a radius above 0")
	return null


func _polygon(value: Variant, field: String) -> Outline:
	if value is Array:
		var list: Array = value
		if list.size() >= 3 and list.all(_is_pair):
			var corners := PackedVector2Array()
			for pair: Variant in list:
				corners.append(_vector(pair))
			return Outline.new(Outline.Kind.POLYGON, corners)
	_fail(field, "want 3 or more [x, y] corners")
	return null
