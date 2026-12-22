## The level table in docs/making-a-puzzle.md must carry the same numbers as the rule book (rules_levels.gd).
extends "res://tests/case.gd"


const Rules := preload("res://scripts/shape/rules/rules_levels.gd")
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


func test_repeated_pairs() -> void:
	eq(_cell(PAIRS, EASY), "none", "Easy repeated pairs")
	eq(_numbers(_cell(PAIRS, MEDIUM)), [Rules.MEDIUM_MAX_REPEATED_PAIRS], "Medium repeated pairs")
	eq(_numbers(_cell(PAIRS, HARD)), [Rules.HARD_MAX_REPEATED_PAIRS], "Hard repeated pairs")
