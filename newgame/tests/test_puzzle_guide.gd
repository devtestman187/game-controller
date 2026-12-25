## docs/making-a-puzzle.md must say what the code does: the level and color tables' numbers, the limits and the words.
extends "res://tests/case.gd"


const Rules := preload("res://scripts/shape/rules/rules_levels.gd")
const Colors := preload("res://scripts/shape/rules/rules_colors.gd")
const Loader := preload("res://scripts/shape/shape_loader.gd")
const Tool := preload("res://tools/puzzle.gd")
const GUIDE := "res://docs/making-a-puzzle.md"
const PIECES := "Pieces"
const TURNED := "Turned pieces (`rotated`, not circles)"
const BIG := "Big pieces (`big`)"
const PAIRS := "Pieces of one shape and size"
## The table's columns: the label, then Easy, Medium and Hard.
const EASY := 2
const MEDIUM := 3
const HARD := 4


## The cells of the guide's table row with this label, or an empty list when there is no such row.
func _row(label: String) -> Array:
	for line: String in FileAccess.get_file_as_string(GUIDE).split("\n"):
		if not line.begins_with("|"):
			continue
		var cells := line.split("|")
		if cells.size() >= 5 and cells[1].strip_edges() == label:
			return cells
	return []


func _cell(label: String, column: int) -> String:
	var cells := _row(label)
	if cells.size() < 5:
		return ""
	var cell: String = cells[column]
	return cell.strip_edges()


## The whole numbers in a cell, in order: "4 to 5" gives [4, 5], "any" gives [].
func _numbers(cell: String) -> Array:
	var out: Array = []
	for m: RegExMatch in RegEx.create_from_string("[0-9]+").search_all(cell):
		out.append(m.get_string().to_int())
	return out


func test_piece_counts() -> void:
	eq(_numbers(_cell(PIECES, EASY)), [Rules.EASY_MIN_PIECES, Rules.EASY_MAX_PIECES], "Easy pieces")
	eq(_numbers(_cell(PIECES, MEDIUM)), [Rules.MEDIUM_MIN_PIECES, Rules.MEDIUM_MAX_PIECES], "Medium pieces")
	eq(_numbers(_cell(PIECES, HARD)), [Rules.HARD_MIN_PIECES, Rules.HARD_MAX_PIECES], "Hard pieces")


func test_turned_counts() -> void:
	eq(_numbers(_cell(TURNED, EASY)), [Rules.EASY_MAX_TURNED_PIECES], "Easy turned pieces")
	eq(_numbers(_cell(TURNED, MEDIUM)), [Rules.MEDIUM_MIN_TURNED_PIECES], "Medium turned pieces")
	eq(_numbers(_cell(TURNED, HARD)), [Rules.HARD_MIN_TURNED_PIECES], "Hard turned pieces")


func test_big_counts() -> void:
	eq(_numbers(_cell(BIG, EASY)), [], "Easy big pieces: any")
	eq(_numbers(_cell(BIG, MEDIUM)), [Rules.MEDIUM_MIN_BIG_PIECES, Rules.MEDIUM_MAX_BIG_PIECES], "Medium big pieces")
	eq(_numbers(_cell(BIG, HARD)), [Rules.HARD_MIN_BIG_PIECES, Rules.HARD_MAX_BIG_PIECES], "Hard big pieces")


func test_the_color_table_carries_the_distances() -> void:
	eq(_cell("Token", 3), "Day", "first look's heading")
	# Worked outside the game from Ottosson's formulas: red is 0.446 from #FFF1D6.
	eq(_cell("`red`", 3), "0.446", "red on the day board")
	for token: String in Loader.COLOR_NAMES:
		var color := Color.html(Loader.COLOR_NAMES[token])
		var label := "`%s`" % token
		eq(_cell(label, 2), Loader.COLOR_NAMES[token], token + " hex")
		eq(_cell(label, 3), "%.3f" % Colors.distance(color, Colors.BOARD_COLORS["Day"]), token + " on Day")
		eq(_cell(label, 4), "%.3f" % Colors.distance(color, Colors.BOARD_COLORS["Night"]), token + " on Night")


func test_the_time_limit_is_one_number() -> void:
	var script := FileAccess.get_file_as_string("res://tools/puzzle.sh")
	var said := "${PUZZLE_LIMIT_S:-%d}" % int(Tool.LIMIT_S)
	check(script.contains(said), "puzzle.sh should default to " + said)
	check(_guide().contains("stops after %d seconds" % int(Tool.LIMIT_S)), "the guide's time limit")


func test_the_two_color_distance_is_stated() -> void:
	var said := "at least %.2f apart" % Colors.PAIR_DISTANCE
	check(_guide().contains(said), "the guide should say two colors keep " + said)


func test_the_finished_model_has_its_part() -> void:
	check(_guide().contains("## The finished model (later)"), "heading")
	check(_guide().contains("data/shape/models/<id>.res"), "where the finished models are")
	check(_guide().contains("res://tools/build_model.gd -- <id>"), "how one is built")


func test_the_look_is_called_day() -> void:
	check(not _guide().contains("Sunny"), "the new game's look is Day, not Sunny")


## Before each puzzle had its own zoom, the floor was one number of units and a new puzzle failed it.
func test_no_size_statement_is_from_before_the_zoom() -> void:
	for stale: String in ["3.354", "15.96", "does not pass"]:
		check(not _guide().contains(stale), "stale: " + stale)


func _guide() -> String:
	return FileAccess.get_file_as_string(GUIDE)


func test_repeated_pairs() -> void:
	eq(_cell(PAIRS, EASY), "none", "Easy repeated pairs")
	eq(_numbers(_cell(PAIRS, MEDIUM)), [Rules.MEDIUM_MAX_REPEATED_PAIRS], "Medium repeated pairs")
	eq(_numbers(_cell(PAIRS, HARD)), [Rules.HARD_MAX_REPEATED_PAIRS], "Hard repeated pairs")
