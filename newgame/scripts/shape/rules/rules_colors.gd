## The color rules of the puzzle checker, board then pair (the port of puzzle_rule_look.dart and of the palette math in
## piece_colors.dart). The messages are the Dart ones, except for American spelling and the guide they name. The board
## colors are passed in as data.
extends RefCounted

const RuleIssue := preload("res://scripts/shape/rules/rule_issue.gd")
const Puzzle := preload("res://scripts/shape/shape_puzzle.gd")
const Piece := preload("res://scripts/shape/shape_piece.gd")
const Loader := preload("res://scripts/shape/shape_loader.gd")
const Kit := preload("res://scripts/speed_kit.gd")

## The least OKLab distance a piece's color keeps from every board color: a light grey body 0.084 from a cream board
## read as part of the board.
const BOARD_DISTANCE := 0.15
## The least OKLab distance between two pieces of one puzzle that have different shapes.
const PAIR_DISTANCE := 0.08
## This game has no night look yet. A stand-in: today's Night board color, so a night look starts with pieces that fit.
const NIGHT_STAND_IN := Color("#30297a")
## The board colors the library is checked against. Day is the color shape_models.gd draws the board's plate in.
const BOARD_COLORS: Dictionary[String, Color] = {"Day": Kit.CREAM, "Night": NIGHT_STAND_IN}


## The board issues of every piece, then the pair issues.
static func check(puzzle: Puzzle, boards: Dictionary[String, Color]) -> Array[RuleIssue]:
	var issues := _board(puzzle, boards)
	issues.append_array(_pairs(puzzle))
	return issues


## How far apart two colors look: the distance in OKLab, 0 for the same color.
static func distance(a: Color, b: Color) -> float:
	var p := _oklab(a)
	var q := _oklab(b)
	return sqrt(pow(p[0] - q[0], 2) + pow(p[1] - q[1], 2) + pow(p[2] - q[2], 2))


static func _board(puzzle: Puzzle, boards: Dictionary[String, Color]) -> Array[RuleIssue]:
	var issues: Array[RuleIssue] = []
	for piece: Piece in puzzle.pieces:
		var look := _nearest_board(piece.color, boards)
		if look == "":
			continue
		var apart := distance(piece.color, boards[look])
		if apart >= BOARD_DISTANCE:
			continue
		issues.append(RuleIssue.new("board", piece.id, "%s/%s: %s is %.2f from the %s board; it needs %.2f. Try %s."
			% [puzzle.id, piece.id, _describe(piece.color), apart, look, BOARD_DISTANCE,
			_alternatives(piece.color, boards)]))
	return issues


static func _pairs(puzzle: Puzzle) -> Array[RuleIssue]:
	var issues: Array[RuleIssue] = []
	for i in puzzle.pieces.size():
		for j in range(i + 1, puzzle.pieces.size()):
			var a := puzzle.pieces[i]
			var b := puzzle.pieces[j]
			if a.outline.key() == b.outline.key():
				continue
			var apart := distance(a.color, b.color)
			if apart >= PAIR_DISTANCE:
				continue
			issues.append(RuleIssue.new("pair", a.id,
				('%s/%s: %s is %.2f from %s ("%s"), and two pieces need %.2f apart. Give one of them another color.')
				% [puzzle.id, a.id, _describe(a.color), apart, _describe(b.color), b.id, PAIR_DISTANCE]))
	return issues


## The name of the board nearest to "color", the first of equals, or "" when there is no board.
static func _nearest_board(color: Color, boards: Dictionary[String, Color]) -> String:
	var nearest := ""
	var least := INF
	for look: String in boards:
		var apart := distance(color, boards[look])
		if apart < least:
			least = apart
			nearest = look
	return nearest


## The color as a message names it: its name and hex, or just the hex when no name has it.
static func _describe(color: Color) -> String:
	var hex := "#" + color.to_html(false).to_upper()
	var color_name: Variant = Loader.COLOR_NAMES.find_key(hex)
	return hex if color_name == null else "\"%s\" %s" % [color_name, hex]


## Up to two named colors it could become: the nearest ones that stand out from every board.
static func _alternatives(color: Color, boards: Dictionary[String, Color]) -> String:
	var safe: Array[String] = []
	var apart: Dictionary[String, float] = {}
	for color_name: String in Loader.COLOR_NAMES:
		var named := Color.html(Loader.COLOR_NAMES[color_name])
		var look := _nearest_board(named, boards)
		if look == "" or distance(named, boards[look]) >= BOARD_DISTANCE:
			safe.append(color_name)
			apart[color_name] = distance(color, named)
	if safe.is_empty():
		return "another color from newgame/docs/making-a-puzzle.md"
	safe.sort_custom(func(a: String, b: String) -> bool: return apart[a] < apart[b])
	var quoted := PackedStringArray()
	for color_name: String in safe.slice(0, 2):
		quoted.append("\"%s\"" % color_name)
	return " or ".join(quoted)


## Björn Ottosson's conversion: lightness, then the two chroma axes. Plain floats keep the Dart checker's precision.
static func _oklab(color: Color) -> PackedFloat64Array:
	var r := _linear(color.r8)
	var g := _linear(color.g8)
	var b := _linear(color.b8)
	var l := pow(0.4122214708 * r + 0.5363325363 * g + 0.0514459929 * b, 1.0 / 3.0)
	var m := pow(0.2119034982 * r + 0.6806995451 * g + 0.1073969566 * b, 1.0 / 3.0)
	var s := pow(0.0883024619 * r + 0.2817188376 * g + 0.6299787005 * b, 1.0 / 3.0)
	return PackedFloat64Array([
		0.2104542553 * l + 0.7936177850 * m - 0.0040720468 * s,
		1.9779984951 * l - 2.4285922050 * m + 0.4505937099 * s,
		0.0259040371 * l + 0.7827717662 * m - 0.8086757660 * s,
	])


## The sRGB curve undone: a channel of 0 to 255 as linear light.
static func _linear(channel: int) -> float:
	var c := channel / 255.0
	return c / 12.92 if c <= 0.04045 else pow((c + 0.055) / 1.055, 2.4)
