## The level and turned rules give the issues today's checker records, and hold at every limit of the rule book.
extends "res://tests/case.gd"

const Cases := preload("res://tests/rules_cases.gd")
const Levels := preload("res://scripts/shape/rules/rules_levels.gd")
const RuleIssue := preload("res://scripts/shape/rules/rule_issue.gd")
const Puzzle := preload("res://scripts/shape/shape_puzzle.gd")
const Piece := preload("res://scripts/shape/shape_piece.gd")
const Outline := preload("res://scripts/shape/shape_outline.gd")

const NOT_STARTING := ": it does not start turned, and every piece of a Hard puzzle that is not a circle does. " \
	+ "Set \"rotated\" on it, or make it a circle."


func _same(label: String, got: Array[RuleIssue], want: Array[RuleIssue]) -> void:
	eq(got.size(), want.size(), label + " issue count")
	for i in mini(got.size(), want.size()):
		eq(got[i].rule, want[i].rule, "%s issue %d rule" % [label, i])
		eq(got[i].part, want[i].part, "%s issue %d part" % [label, i])
		eq(got[i].message, want[i].message, "%s issue %d message" % [label, i])


func test_every_case_gives_the_recorded_level_and_turned_issues() -> void:
	var cases := Cases.new()
	var data := cases.fixture()
	eq(cases.error, "", "fixture")
	var entries: Array = data["cases"]
	for entry: Dictionary in entries:
		var label := str(entry.get("id", entry.get("name")))
		var puzzle := cases.case_puzzle(entry)
		check(puzzle != null, label + " loads: " + cases.error)
		if puzzle == null:
			continue
		var got := Levels.level(puzzle)
		got.append_array(Levels.turned(puzzle))
		_same(label, got, cases.recorded(entry["issues"], ["level", "turned"]))


## A puzzle "p" of rectangles p0, p1, ... of different widths. The first "turned_count" start turned, the first
## "big_count" are big.
func _puzzle(level_name: String, count: int, turned_count: int, big_count: int) -> Puzzle:
	var puzzle := Puzzle.new()
	puzzle.id = "p"
	puzzle.level = level_name
	for i in count:
		var piece := Piece.new()
		piece.id = "p%d" % i
		piece.outline = Outline.new(Outline.Kind.RECT, Outline.rect_corners(10.0 + i, 5.0))
		piece.rotated = i < turned_count
		piece.big = i < big_count
		puzzle.pieces.append(piece)
	return puzzle


## Gives piece "to" the shape of piece "from".
func _copy_shape(puzzle: Puzzle, from: int, to: int) -> void:
	puzzle.pieces[to].outline = puzzle.pieces[from].outline


func _circle(puzzle: Puzzle, index: int) -> void:
	puzzle.pieces[index].outline = Outline.new(Outline.Kind.CIRCLE, PackedVector2Array(), 2.0 + index)


func _messages(puzzle: Puzzle) -> Array[String]:
	var out: Array[String] = []
	for issue: RuleIssue in Levels.level(puzzle):
		out.append(issue.message)
	return out


func _easy_count(count: int) -> String:
	return "p: an Easy puzzle has 4 to 5 pieces, this one has %d. Add or remove a piece, or make it Medium." % count


func _count(name: String, range_text: String, count: int) -> String:
	return "p: %s has %s pieces, this one has %d. Add or remove a piece, or move it to another level." \
		% [name, range_text, count]


func test_easy_allows_four_to_five_pieces() -> void:
	eq(_messages(_puzzle("easy", 3, 0, 0)), [_easy_count(3)] as Array[String], "3 pieces")
	eq(_messages(_puzzle("easy", 4, 0, 0)), [] as Array[String], "4 pieces")
	eq(_messages(_puzzle("easy", 5, 0, 0)), [] as Array[String], "5 pieces")
	eq(_messages(_puzzle("easy", 6, 0, 0)), [_easy_count(6)] as Array[String], "6 pieces")


func test_easy_allows_at_most_two_turned_pieces() -> void:
	eq(_messages(_puzzle("easy", 4, 2, 0)), [] as Array[String], "2 turned")
	eq(_messages(_puzzle("easy", 4, 3, 0)),
		["p: an Easy puzzle starts at most 2 pieces turned, this one starts 3. Clear \"rotated\" on one."] as Array[String],
		"3 turned")


func test_easy_allows_no_repeated_shape() -> void:
	var puzzle := _puzzle("easy", 4, 0, 0)
	_copy_shape(puzzle, 0, 2)
	eq(_messages(puzzle), ["p/p2: \"p0\" and \"p2\" share a shape and size, and an Easy puzzle has at most 0 such pairs. "
		+ "Use another shape, or make one of them bigger or smaller."] as Array[String], "one pair")


func test_medium_allows_eight_to_ten_pieces() -> void:
	var name := "a Medium puzzle"
	eq(_messages(_puzzle("medium", 7, 7, 1)), [_count(name, "8 to 10", 7)] as Array[String], "7 pieces")
	eq(_messages(_puzzle("medium", 8, 8, 1)), [] as Array[String], "8 pieces")
	eq(_messages(_puzzle("medium", 10, 10, 1)), [] as Array[String], "10 pieces")
	eq(_messages(_puzzle("medium", 11, 11, 1)), [_count(name, "8 to 10", 11)] as Array[String], "11 pieces")


func test_medium_allows_one_to_two_big_pieces() -> void:
	var text := "p: a Medium puzzle has 1 or 2 big pieces, this one has %d. Mark 1 or 2 pieces \"big\"."
	eq(_messages(_puzzle("medium", 8, 8, 0)), [text % 0] as Array[String], "0 big")
	eq(_messages(_puzzle("medium", 8, 8, 1)), [] as Array[String], "1 big")
	eq(_messages(_puzzle("medium", 8, 8, 2)), [] as Array[String], "2 big")
	eq(_messages(_puzzle("medium", 8, 8, 3)), [text % 3] as Array[String], "3 big")


func test_medium_needs_four_turned_pieces_and_a_circle_does_not_count() -> void:
	var text := "p: a Medium puzzle starts at least 4 pieces turned, this one starts 3. Set \"rotated\" on more pieces."
	eq(_messages(_puzzle("medium", 8, 3, 1)), [text] as Array[String], "3 turned")
	eq(_messages(_puzzle("medium", 8, 4, 1)), [] as Array[String], "4 turned")
	var puzzle := _puzzle("medium", 8, 4, 1)
	_circle(puzzle, 0)
	eq(_messages(puzzle), [text] as Array[String], "4 turned, one a circle")


func test_medium_allows_one_repeated_pair() -> void:
	var puzzle := _puzzle("medium", 8, 8, 1)
	_copy_shape(puzzle, 0, 1)
	eq(_messages(puzzle), [] as Array[String], "one pair")
	_copy_shape(puzzle, 2, 3)
	eq(_messages(puzzle), ["p/p3: \"p2\" and \"p3\" share a shape and size, and a Medium puzzle has at most 1 such pair. "
		+ "Use another shape, or make one of them bigger or smaller."] as Array[String], "two pairs")


func test_hard_allows_ten_to_twelve_pieces() -> void:
	var name := "a Hard puzzle"
	eq(_messages(_puzzle("hard", 9, 9, 3)), [_count(name, "10 to 12", 9)] as Array[String], "9 pieces")
	eq(_messages(_puzzle("hard", 10, 10, 3)), [] as Array[String], "10 pieces")
	eq(_messages(_puzzle("hard", 12, 12, 3)), [] as Array[String], "12 pieces")
	eq(_messages(_puzzle("hard", 13, 13, 3)), [_count(name, "10 to 12", 13)] as Array[String], "13 pieces")


func test_hard_allows_three_to_four_big_pieces() -> void:
	var text := "p: a Hard puzzle has 3 or 4 big pieces, this one has %d. Mark 3 or 4 pieces \"big\"."
	eq(_messages(_puzzle("hard", 10, 10, 2)), [text % 2] as Array[String], "2 big")
	eq(_messages(_puzzle("hard", 10, 10, 3)), [] as Array[String], "3 big")
	eq(_messages(_puzzle("hard", 10, 10, 4)), [] as Array[String], "4 big")
	eq(_messages(_puzzle("hard", 10, 10, 5)), [text % 5] as Array[String], "5 big")


func test_hard_names_every_unturned_piece_that_is_not_a_circle() -> void:
	var puzzle := _puzzle("hard", 10, 8, 3)
	eq(_messages(puzzle), ["p/p8" + NOT_STARTING, "p/p9" + NOT_STARTING] as Array[String], "two unturned")
	_circle(puzzle, 9)
	eq(_messages(puzzle), ["p/p8" + NOT_STARTING] as Array[String], "the circle is left out")


func test_hard_needs_six_turned_pieces() -> void:
	# 10 pieces, the first "turned_count" turned, the rest circles, so only the minimum can fail.
	var puzzle := _puzzle("hard", 10, 5, 3)
	for i in range(5, 10):
		_circle(puzzle, i)
	eq(_messages(puzzle), ["p: a Hard puzzle starts at least 6 pieces turned, this one starts 5. "
		+ "Set \"rotated\" on more pieces."] as Array[String], "5 turned")
	puzzle = _puzzle("hard", 10, 6, 3)
	for i in range(6, 10):
		_circle(puzzle, i)
	eq(_messages(puzzle), [] as Array[String], "6 turned")


func test_hard_allows_two_repeated_pairs() -> void:
	var puzzle := _puzzle("hard", 10, 10, 3)
	_copy_shape(puzzle, 0, 1)
	_copy_shape(puzzle, 2, 3)
	eq(_messages(puzzle), [] as Array[String], "two pairs")
	_copy_shape(puzzle, 4, 5)
	eq(_messages(puzzle), ["p/p5: \"p4\" and \"p5\" share a shape and size, and a Hard puzzle has at most 2 such pairs. "
		+ "Use another shape, or make one of them bigger or smaller."] as Array[String], "three pairs")


func test_every_puzzle_needs_two_turned_pieces_and_a_circle_does_not_count() -> void:
	var text := "p: every puzzle starts at least 2 pieces turned, this one starts 1 (a circle looks the same at any " \
		+ "angle, so it never counts). Set \"rotated\" on a piece that is not a circle."
	var one := Levels.turned(_puzzle("easy", 4, 1, 0))
	eq(one.size(), 1, "1 turned: issue count")
	if one.size() == 1:
		eq([one[0].rule, one[0].part, one[0].message], ["turned", "", text], "1 turned")
	eq(Levels.turned(_puzzle("easy", 4, 2, 0)).size(), 0, "2 turned")
	var puzzle := _puzzle("easy", 4, 2, 0)
	_circle(puzzle, 0)
	var with_circle := Levels.turned(puzzle)
	eq(with_circle.size(), 1, "2 turned, one a circle: issue count")
	if with_circle.size() == 1:
		eq(with_circle[0].message, text, "2 turned, one a circle")
