## The checker against what the phone really deals: the puzzle's own zoom (shape_fit.gd) and every start of the tray.
extends "res://tests/case.gd"

const Checker := preload("res://scripts/shape/rules/checker.gd")
const Facts := preload("res://scripts/shape/rules/check_facts.gd")
const Colors := preload("res://scripts/shape/rules/rules_colors.gd")
const RuleIssue := preload("res://scripts/shape/rules/rule_issue.gd")
const Tray := preload("res://scripts/shape/rules/rules_tray.gd")
const Fit := preload("res://scripts/shape/shape_fit.gd")
const Deal := preload("res://scripts/shape/shape_deal.gd")
const Loader := preload("res://scripts/shape/shape_loader.gd")
const Puzzle := preload("res://scripts/shape/shape_puzzle.gd")
const Constants := preload("res://scripts/shape/shape_constants.gd")

const PHONE := Vector2(640, 356)


func _puzzle(pieces: Array) -> Puzzle:
	return Loader.new().parse(JSON.stringify({"format": 1, "id": "x", "name": "X", "level": "easy",
		"pieces": pieces}), "x")


func _piece(id: String, size: Array, at: Array, rotated: bool) -> Dictionary:
	return {"id": id, "shape": {"rect": size}, "color": "blue", "at": at, "rotated": rotated}


## What the tool tells the checker: the new game's board colors and its own screens, starts drawn.
func _facts(puzzle: Puzzle) -> Facts:
	var facts := Facts.new()
	facts.boards = Colors.BOARD_COLORS
	facts.layouts = Checker.new_game_layouts(puzzle)
	return facts


func _messages(puzzle: Puzzle, facts: Facts, rule: String) -> Array[String]:
	var out: Array[String] = []
	for issue: RuleIssue in Checker.check_puzzle(puzzle, facts):
		if issue.rule == rule:
			out.append(issue.message)
	return out


## A zoomed tray is at most 54 wide and keeps 2 from each side: a 52 wide piece needs 2 + 52 + 2 = 56, so no zoom
## holds it and the phone would show the whole board. It does fit the 54 wide tray of tablets (2 + 52 = 54).
func test_a_piece_no_zoom_holds_is_refused() -> void:
	var puzzle := _puzzle([_piece("wide", [52, 20], [40, 36], false)])
	eq(_messages(puzzle, _facts(puzzle), "fit"), [
		"x: on the narrowest phone (640 x 356 px) no zoom holds the picture and every deal at the starts 0 to 199, "
		+ "so the game would draw the whole board. Make a piece smaller, or fewer pieces big."] as Array[String],
		"fit issues")


## 2 + 50 + 2 = 54, the whole tray width. The picture is 50 + 2 margin = 52 wide and the frames get 464.038 px, so
## the zoom is 464.038 / (52 + 53.98, the width less twice the 0.01 slack) = 4.3785 px per unit. The second piece is
## turned, so the starts differ; it is at most 22.4 wide and goes in the next row.
func test_a_puzzle_that_barely_fits_passes_at_every_start_from_0_to_199() -> void:
	var puzzle := _puzzle([_piece("wide", [50, 20], [40, 36], false), _piece("small", [20, 10], [40, 55], true)])
	eq(_messages(puzzle, _facts(puzzle), "fit"), [] as Array[String], "fit issues")
	var fit := Fit.of(puzzle, PHONE, Rect2(Vector2.ZERO, PHONE), true)
	check(absf(fit.layout.px_per_unit - 4.3785) < 0.01, "px per unit %f" % fit.layout.px_per_unit)
	var outside: Array[int] = []
	var angles: Dictionary[float, bool] = {}
	for start in 200:
		var rng := RandomNumberGenerator.new()
		rng.seed = start
		var lies := Deal.deal(puzzle, rng, fit.tray_frame)
		angles[lies[1].angle_deg] = true
		for i in lies.size():
			var box := puzzle.pieces[i].outline.bounds(lies[i].angle_deg)
			box.position += lies[i].pos
			if not fit.tray_frame.grow(0.01).encloses(box):
				outside.append(start)
	eq(outside, [] as Array[int], "starts that leave the tray")
	check(angles.size() > 100, "%d different angles in 200 starts" % angles.size())


## Recorded starts: a 60 x 10 piece upright (10 wide) at every start but 7, where it lies flat: from x = 104 it ends at
## 164, past the tray's 156. Start 1, where the overflow is measured, is fine.
func test_a_puzzle_that_passes_at_start_1_and_fails_later_is_refused() -> void:
	var puzzle := _puzzle([_piece("long", [60, 10], [40, 36], true)])
	var facts := _facts(puzzle)
	for start in Tray.TRAY_START_COUNT:
		facts.starts.append(PackedFloat64Array([0.0 if start == 7 else 90.0]))
	eq(Tray.overflow(puzzle, facts).size(), 0, "overflow at start 1")
	eq(_messages(puzzle, facts, "fit"), [
		"x/long: at start 7 its tray box leaves the tray, and it must fit at every start from 0 to 199. "
		+ "Make it smaller, or fewer pieces big."] as Array[String], "fit issues")
