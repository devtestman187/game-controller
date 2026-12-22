## The color rules (board, pair), the span rule and the board-edge half of the fit rule give the issues today's checker records: the same rule, part, message and order. The 18 library puzzles also pass them on the new game's own board colors.
extends "res://tests/case.gd"

const Cases := preload("res://tests/rules_cases.gd")
const Colors := preload("res://scripts/shape/rules/rules_colors.gd")
const Picture := preload("res://scripts/shape/rules/rules_picture.gd")
const RuleIssue := preload("res://scripts/shape/rules/rule_issue.gd")
const Puzzle := preload("res://scripts/shape/shape_puzzle.gd")
const Piece := preload("res://scripts/shape/shape_piece.gd")
const Outline := preload("res://scripts/shape/shape_outline.gd")
const Models := preload("res://scripts/shape/shape_models.gd")
const Loader := preload("res://scripts/shape/shape_loader.gd")
const GROUP: Array[String] = ["board", "pair", "fit", "span"]
## The other half of the fit rule (the tray) is not ported here.
const EDGE_WORDS := "past the board's edge"


func _same(label: String, got: Array[RuleIssue], want: Array[RuleIssue]) -> void:
	eq(got.size(), want.size(), label + " issue count")
	for i in mini(got.size(), want.size()):
		eq(got[i].rule, want[i].rule, "%s issue %d rule" % [label, i])
		eq(got[i].part, want[i].part, "%s issue %d part" % [label, i])
		eq(got[i].message, want[i].message, "%s issue %d message" % [label, i])


## Colors, then the edge, then the span: the order the checker runs them in.
func _issues(puzzle: Puzzle, boards: Dictionary[String, Color]) -> Array[RuleIssue]:
	var out := Colors.check(puzzle, boards)
	out.append_array(Picture.edge(puzzle))
	out.append_array(Picture.span(puzzle))
	return out


func _recorded(cases: Cases, issues: Array) -> Array[RuleIssue]:
	var out: Array[RuleIssue] = []
	for issue in cases.recorded(issues, GROUP):
		if issue.rule != "fit" or issue.message.contains(EDGE_WORDS):
			out.append(issue)
	return out


func _todays_boards(data: Dictionary) -> Dictionary[String, Color]:
	var constants: Dictionary = data["constants"]
	var recorded: Dictionary = constants["boards"]
	var boards: Dictionary[String, Color] = {}
	for name: String in recorded:
		var hex: String = recorded[name]
		boards[name] = Color.html(hex)
	return boards


## One square or rectangle of the given size at "at", in a puzzle "x".
func _puzzle_of(at: Vector2, size: Vector2, color := "#C0392B") -> Puzzle:
	var puzzle := Puzzle.new()
	puzzle.id = "x"
	puzzle.pieces.append(_piece("a", at, size, color))
	return puzzle


func _piece(id: String, at: Vector2, size: Vector2, color: String) -> Piece:
	var piece := Piece.new()
	piece.id = id
	piece.outline = Outline.new(Outline.Kind.RECT, Outline.rect_corners(size.x, size.y))
	piece.color = Color.html(color)
	piece.target = at
	return piece


func test_every_case_gives_the_recorded_look_issues() -> void:
	var cases := Cases.new()
	var data := cases.fixture()
	eq(cases.error, "", "fixture")
	var boards := _todays_boards(data)
	var entries: Array = data["cases"]
	for entry: Dictionary in entries:
		var label := str(entry.get("id", entry.get("name")))
		var puzzle := cases.case_puzzle(entry)
		eq(cases.error, "", label + " loads")
		if puzzle != null:
			_same(label, _issues(puzzle, boards), _recorded(cases, entry["issues"]))


func test_every_library_gives_the_recorded_look_issues() -> void:
	var cases := Cases.new()
	var data := cases.fixture()
	var boards := _todays_boards(data)
	var libraries: Array = data["libraries"]
	for entry: Dictionary in libraries:
		var label: String = entry["name"]
		var names: Array = entry["cases"]
		var got: Array[RuleIssue] = []
		for puzzle: Puzzle in cases.puzzles_named(data, names):
			got.append_array(_issues(puzzle, boards))
		eq(cases.error, "", label + " loads")
		_same(label, got, _recorded(cases, entry["issues"]))


func test_the_library_passes_on_the_new_board_colors() -> void:
	var cases := Cases.new()
	var puzzles := cases.library_puzzles(cases.fixture())
	eq(puzzles.size(), 18, "library puzzles")
	eq(Colors.BOARD_COLORS.size(), 2, "board colors")
	for puzzle: Puzzle in puzzles:
		var messages: Array[String] = []
		for issue in _issues(puzzle, Colors.BOARD_COLORS):
			messages.append(issue.message)
		eq(messages, [] as Array[String], puzzle.id + " on the new boards")


func test_the_day_board_color_is_the_one_the_board_draws() -> void:
	eq(Colors.BOARD_COLORS.get("Day"), Color.html("#FFF1D6"), "day board color")
	var mesh := Models.board_mesh(Puzzle.new(), StandardMaterial3D.new())
	var drawn: PackedColorArray = mesh.surface_get_arrays(0)[Mesh.ARRAY_COLOR]
	# An empty puzzle draws only the plate; the mesh keeps 8 bits a channel.
	eq(drawn[0].to_html(false), "fff1d6", "drawn board color")
	eq(Colors.BOARD_COLORS.get("Night"), Color.html("#30297A"), "night stand-in")


## Worked by hand. sRGB red is linear (1, 0, 0), so l, m, s are the first column of the first matrix:
## 0.412221, 0.211903, 0.088302, with cube roots 0.744236, 0.596183, 0.445305. The second matrix gives
## L = 0.627956, a = 0.224865, b = 0.125846. Black is (0, 0, 0): sqrt(0.394329 + 0.050564 + 0.015837) = 0.678771.
## Gray 128 is (128/255 + 0.055) / 1.055 to the 2.4 = 0.215861, cube root 0.599871, with a = b = 0.
func test_the_distance_is_the_oklab_distance() -> void:
	var red := Colors.distance(Color.html("#FF0000"), Color.BLACK)
	check(absf(red - 0.678771) < 0.00001, "red to black: got %f, want 0.678771" % red)
	var gray := Colors.distance(Color.html("#808080"), Color.BLACK)
	check(absf(gray - 0.599871) < 0.00001, "gray to black: got %f, want 0.599871" % gray)


func test_a_piece_of_the_board_color_names_that_board() -> void:
	var boards: Dictionary[String, Color] = {"Dark": Color.BLACK}
	var issues := Colors.check(_puzzle_of(Vector2(40, 36), Vector2(60, 8), "#000000"), boards)
	eq(issues.size(), 1, "issues")
	if issues.size() == 1:
		check(issues[0].message.begins_with("x/a: #000000 is 0.00 from the Dark board; it needs 0.15. Try "),
			"message: " + issues[0].message)


func test_two_alike_colors_on_one_shape_are_no_pair() -> void:
	var puzzle := _puzzle_of(Vector2(20, 20), Vector2(8, 8))
	puzzle.pieces.append(_piece("b", Vector2(60, 40), Vector2(8, 8), "#C0392B"))
	eq(Colors.check(puzzle, {} as Dictionary[String, Color]).size(), 0, "same shape")
	puzzle.pieces[1] = _piece("b", Vector2(60, 40), Vector2(9, 9), "#C0392B")
	eq(Colors.check(puzzle, {} as Dictionary[String, Color]).size(), 1, "other shape")


func test_the_pair_message_says_color() -> void:
	var puzzle := _puzzle_of(Vector2(20, 20), Vector2(8, 8))
	puzzle.pieces.append(_piece("b", Vector2(60, 40), Vector2(9, 9), "#C0392B"))
	var issues := Colors.check(puzzle, {} as Dictionary[String, Color])
	eq(issues.size(), 1, "issues")
	if issues.size() == 1:
		eq(issues[0].message, 'x/a: "red" #C0392B is 0.00 from "red" #C0392B ("b"), and two pieces need 0.08 apart. '
			+ "Give one of them another color.", "message")


## Every named color is a board color here, so the checker has none to offer and points at the guide.
func test_with_no_named_color_left_the_message_points_at_the_guide() -> void:
	var boards: Dictionary[String, Color] = {}
	for color_name: String in Loader.COLOR_NAMES:
		boards[color_name] = Color.html(Loader.COLOR_NAMES[color_name])
	var issues := Colors.check(_puzzle_of(Vector2(40, 36), Vector2(60, 8), "#C0392B"), boards)
	eq(issues.size(), 1, "issues")
	if issues.size() == 1:
		check(issues[0].message.ends_with("Try another color from newgame/docs/making-a-puzzle.md."),
			"message: " + issues[0].message)
	check(FileAccess.file_exists("res://docs/making-a-puzzle.md"), "the guide is there")


## The board is 80 x 72: a 10 x 10 square touches its left and top edge at (5, 5).
func test_the_edge_allows_one_hundredth_past() -> void:
	eq(Picture.edge(_puzzle_of(Vector2(5, 5), Vector2(10, 10))).size(), 0, "touching")
	eq(Picture.edge(_puzzle_of(Vector2(4.995, 5), Vector2(10, 10))).size(), 0, "0.005 past")
	eq(Picture.edge(_puzzle_of(Vector2(4.98, 5), Vector2(10, 10))).size(), 1, "0.02 past")
	eq(Picture.edge(_puzzle_of(Vector2(75, 67), Vector2(10, 10))).size(), 0, "touching right and bottom")
	eq(Picture.edge(_puzzle_of(Vector2(76, 68), Vector2(10, 10))).size(), 1, "past right and bottom")


## Today's edge is a half-open box from -0.01 to 80.01 by 72.01 in 64-bit floats: 80.01 itself is past it. These
## places and sizes round the other way in the engine's 32-bit vectors.
func test_the_edge_counts_as_todays_does() -> void:
	# 78 + 4.02 / 2 = 80.01, and 75.01 + 5 = 80.01.
	eq(Picture.edge(_puzzle_of(Vector2(78, 36), Vector2(4.02, 10))).size(), 1, "right edge at 80.01")
	var issues := Picture.edge(_puzzle_of(Vector2(75.01, 36), Vector2(10, 10)))
	eq(issues.size(), 1, "right edge at 80.01, wider")
	if issues.size() == 1:
		# Today's list of sides holds only what is beyond 80.01, so it is empty here.
		eq(issues[0].message, "x/a: its outline goes  past the board's edge. Move it inside, or make it smaller.",
			"message at 80.01")
	# 4.99 - 5 is -0.00999999999999979 and 62.01 + 10 is 72.00999999999999: both still on the board.
	eq(Picture.edge(_puzzle_of(Vector2(4.99, 36), Vector2(10, 10))).size(), 0, "left edge at -0.01")
	eq(Picture.edge(_puzzle_of(Vector2(40, 62.01), Vector2(10, 20))).size(), 0, "bottom just under 72.01")


## Worked outside the game from Ottosson's formulas: #C3C3C2 is 0.149983 from the day board #FFF1D6 and #C3C3BC is
## 0.150002 from it.
func test_a_hex_color_just_under_0_15_is_refused_and_just_over_passes() -> void:
	var day: Dictionary[String, Color] = {"Day": Colors.BOARD_COLORS["Day"]}
	eq(Colors.check(_puzzle_of(Vector2(40, 36), Vector2(60, 8), "#C3C3C2"), day).size(), 1, "just under")
	eq(Colors.check(_puzzle_of(Vector2(40, 36), Vector2(60, 8), "#C3C3BC"), day).size(), 0, "just over")


## 60% of the width 80 is 48; of the height 72 it is 43.2.
func test_the_picture_needs_60_percent_of_one_side() -> void:
	eq(Picture.span(_puzzle_of(Vector2(40, 36), Vector2(48, 4))).size(), 0, "width 48")
	eq(Picture.span(_puzzle_of(Vector2(40, 36), Vector2(47, 4))).size(), 1, "width 47")
	eq(Picture.span(_puzzle_of(Vector2(40, 36), Vector2(4, 44))).size(), 0, "height 44")
	eq(Picture.span(_puzzle_of(Vector2(40, 36), Vector2(4, 43))).size(), 1, "height 43")
