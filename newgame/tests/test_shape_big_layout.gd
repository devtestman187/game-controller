## The big screen's Shape Race geometry, worked by hand: two boards side by side or one, each with its shelf of pieces,
## the words above them and the clock.
extends "res://tests/case.gd"

const Big := preload("res://scripts/shape/shape_big_layout.gd")
const Loader := preload("res://scripts/shape/shape_loader.gd")
const Puzzle := preload("res://scripts/shape/shape_puzzle.gd")

const TV := Vector2(1920, 1080)
const NEAR := 0.1
## One 40 x 20 piece at (40, 36); with one unit around it the picture is 42 x 22 at (35, 38).
const PLANK := "{\"rect\": [40, 20]}"
## The same stood upright: the picture is 22 x 42.
const POST := "{\"rect\": [20, 40]}"


func _puzzle(shape: String) -> Puzzle:
	return Loader.new().parse(("{\"format\": 1, \"id\": \"x\", \"name\": \"X\", \"level\": \"easy\", \"pieces\": " +
		"[{\"id\": \"p\", \"shape\": %s, \"color\": \"blue\", \"at\": [40, 36]}]}") % shape, "x")


func _big(shape: String, sides: int) -> Big:
	return Big.of(_puzzle(shape), TV, Rect2(Vector2.ZERO, TV), sides, false)


func _rect(got: Rect2, want: Rect2, what: String) -> void:
	check(got.position.distance_to(want.position) < NEAR and got.size.distance_to(want.size) < NEAR,
		"%s: got %s, want %s" % [what, got, want])


## The unit is 1920 * 390 / 844 = 887.20, a cell 74/440 of it = 149.21 px and the wood 6/440 = 12.10, so the shelf of
## one piece is 173.41 square. Each half is 960 px, less one character (8.8 units) at the screen's edge and half of one
## between the boards: 960 / (42 + 13.2) = 17.3913 px a unit. The picture is then 730.43 x 382.61; with 8/440 = 16.13
## px under it and the shelf, 572.15 px. Over it half a character, 5.76 units = 100.17 px, under the 5.4 px margin; the
## 396.88 px left over are half above and half below: the boards start at 105.57 + 198.44 = 304.01.
func test_two_boards_have_their_shelves_under_them() -> void:
	var big := _big(PLANK, 2)
	check(absf(big.px_per_unit - 17.3913) < 0.001, "scale %f" % big.px_per_unit)
	if big.boards.size() != 2 or big.shelves.size() != 2:
		check(false, "boards %d, shelves %d" % [big.boards.size(), big.shelves.size()])
		return
	check(big.shelf_below, "below")
	_rect(big.boards[0], Rect2(153.04, 304.01, 730.43, 382.61), "left board")
	_rect(big.boards[1], Rect2(1036.52, 304.01, 730.43, 382.61), "right board")
	_rect(big.shelves[0], Rect2(431.55, 702.75, 173.41, 173.41), "left shelf")
	_rect(big.shelves[1], Rect2(1315.03, 702.75, 173.41, 173.41), "right shelf")
	eq(big.frames.shelf.cells.size(), 1, "one cell")
	check(absf(big.frames.shelf.cell * big.px_per_unit - 149.21) < NEAR, "cell %f" % big.frames.shelf.cell)
	_rect(big.frames.tray_frame, big.frames.shelf.rect, "the shelf is what the tray was")


## Words 0.42 of the height wide (453.6 px) over each board's middle (518.26 and 1401.74); the clock 216 wide in the
## middle.
func test_the_words_are_over_the_boards_and_the_clock_between() -> void:
	var big := _big(PLANK, 2)
	if big.words.size() != 2:
		check(false, "words: %d" % big.words.size())
		return
	_rect(big.words[0], Rect2(291.46, 5.4, 453.6, 70.2), "left words")
	_rect(big.words[1], Rect2(1174.94, 5.4, 453.6, 70.2), "right words")
	_rect(big.clock, Rect2(852, 5.4, 216, 70.2), "clock")


## One board, the wide plank. Shelf beside it: (1920 - 16.13 - 173.41) / (42 + 17.6) = 29.0. Under it the width holds
## it, 1920 / (42 + 17.6) = 32.215, as long as the cell gives way: under 32.215 * 27.76 = 894.28 px of picture and half
## a character there are 1069.2 - 16.13 - 894.28 = 158.79 px of shelf, a cell of 134.59 and not the most, 149.21.
func test_one_wide_board_has_its_shelf_below_with_cells_that_give_way() -> void:
	var big := _big(PLANK, 1)
	check(big.shelf_below, "below")
	check(absf(big.px_per_unit - 32.215) < 0.01, "scale %f" % big.px_per_unit)
	var cell := 0.0 if big.frames.shelf == null else big.frames.shelf.cell * big.px_per_unit
	check(absf(cell - 134.59) < NEAR, "cell %f" % cell)


## The upright post: below (879.66 px of height) / (42 + 5.76) = 18.42; beside, the whole height, 1069.2 / 47.76 =
## 22.387.
func test_one_tall_board_has_its_shelf_beside_it() -> void:
	var big := _big(POST, 1)
	check(not big.shelf_below, "beside")
	check(absf(big.px_per_unit - 22.387) < 0.01, "scale %f" % big.px_per_unit)
	if big.boards.size() != 1 or big.shelves.size() != 1:
		check(false, "boards %d, shelves %d" % [big.boards.size(), big.shelves.size()])
		return
	check(big.shelves[0].position.x >= big.boards[0].end.x - NEAR, "shelf right of the board")
	check(absf(big.shelves[0].get_center().y - big.boards[0].get_center().y) < NEAR, "level with its middle")
	check(not big.words[0].intersects(big.clock), "words and clock apart")


## A toy stands about twice as high as a 60 px cell and would bury such a shelf, so with width to spare the cells give
## way to 100 px of a TV's 1080 and no further, though smaller ones would leave the puzzle a little larger. The
## snowman's five pieces have that width.
func test_cells_with_width_to_spare_give_way_to_100_px_and_no_further() -> void:
	var big := Big.of(Loader.new().load_puzzle("snowman"), TV, Rect2(Vector2.ZERO, TV), 2, false)
	var cell := 0.0 if big.frames.shelf == null else big.frames.shelf.cell * big.px_per_unit
	check(cell > 100.0 - NEAR, "cell %f" % cell)


## Eleven 6 x 6 squares in a row, 7 apart from x 4: the picture is 78 units wide and low, so the width holds it, with
## one row of cells or two. Then two rows: the shelf may be 960 * 78 / (78 + 13.2) = 821.05 px wide, so a cell of six
## is (821.05 - 24.20 - 5 * 8.07) / 6 = 126.09 px; eleven in one row would be 65.
func test_two_rows_are_taken_when_they_cost_the_puzzle_nothing() -> void:
	var parts: Array[String] = []
	for i in 11:
		parts.append(("{\"id\": \"p%d\", \"shape\": {\"rect\": [6, 6]}, \"color\": \"blue\", \"at\": [%d, 36]}")
			% [i, 4 + 7 * i])
	var row := Loader.new().parse(("{\"format\": 1, \"id\": \"x\", \"name\": \"X\", \"level\": \"easy\", " +
		"\"pieces\": [%s]}") % ", ".join(parts), "x")
	var big := Big.of(row, TV, Rect2(Vector2.ZERO, TV), 2, false)
	if big.frames.shelf == null:
		check(false, "no shelf")
		return
	var rows: Dictionary[int, bool] = {}
	for cell in big.frames.shelf.cells:
		rows[roundi(cell.position.y * 100.0)] = true
	eq(rows.size(), 2, "rows")
	var cell := big.frames.shelf.cell * big.px_per_unit
	check(absf(cell - 126.09) < NEAR, "cell %f" % cell)
