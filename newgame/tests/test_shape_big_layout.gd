## The big screen's Shape Race geometry, worked by hand: two boards side by side or one, their trays, the words above
## them and the clock. Scale alone, without the search.
extends "res://tests/case.gd"

const Big := preload("res://scripts/shape/shape_big_layout.gd")
const Layout := preload("res://scripts/shape/shape_layout.gd")

const TV := Vector2(1920, 1080)
const TABLET := Vector2(1280, 800)
const NEAR := 0.05
## One 40 x 20 piece at (40, 36) with one unit around it.
const PLANK := Rect2(35, 38, 42, 22)


func _big(view: Vector2, sides: int) -> Big:
	return Big.new(view, Rect2(Vector2.ZERO, view), PLANK, sides)


func _rect(got: Rect2, want: Rect2, what: String) -> void:
	check(got.position.distance_to(want.position) < NEAR and got.size.distance_to(want.size) < NEAR,
		"%s: got %s, want %s" % [what, got, want])


## The unit is 1920 * 390 / 844 = 887.20; playing alone leaves 1080 - 0.30 u - 3 * 0.02 u = 760.61 px for 74.4 units.
## On the tablet u = 591.47 and 587.07 px for the same. Two boards are measured against these.
func test_playing_alone_is_as_recorded() -> void:
	for row: Array in [[TV, 10.2233], [TABLET, 7.8907]]:
		var view: Vector2 = row[0]
		var want: float = row[1]
		var got := Layout.of(view, Rect2(Vector2.ZERO, view)).px_per_unit
		check(absf(got - want) < 0.001, "alone at %s: %f, want %f" % [view, got, want])


## At 8 px a unit: the margin is 10.8 px and the words 97.2 px high. Each half is 960 px = 120 units, less a character's
## 8.8 on each side: 102.4. The height is (1080 - 108 - 10.8) / 8 = 120.15 units, the picture takes 22 of them. So the
## tray is 102.4 x 98.15 below the picture, both centered in the half.
func test_two_boards_have_their_trays_below() -> void:
	var big := _big(TV, 2)
	check(big.place(8.0, true), "it fits")
	if big.boards.size() != 2:
		check(false, "boards: %d" % big.boards.size())
		return
	_rect(big.frames.tray_frame, Rect2(4.8, 60, 102.4, 98.15), "tray frame")
	_rect(big.frames.board_frame, PLANK, "board frame")
	_rect(big.frames.field, Rect2(4.8, 38, 102.4, 120.15), "field")
	_rect(big.boards[0], Rect2(312, 108, 336, 176), "left board")
	_rect(big.boards[1], Rect2(1272, 108, 336, 176), "right board")
	_rect(big.trays[0], Rect2(70.4, 284, 819.2, 785.2), "left tray")
	_rect(big.trays[1], Rect2(1030.4, 284, 819.2, 785.2), "right tray")


## Words 0.42 of the height wide (453.6 px) over each board's middle (480 and 1440); the clock 216 wide in the middle.
func test_the_words_are_over_the_boards_and_the_clock_between() -> void:
	var big := _big(TV, 2)
	check(big.place(8.0, true), "it fits")
	if big.words.size() != 2:
		check(false, "words: %d" % big.words.size())
		return
	_rect(big.words[0], Rect2(253.2, 10.8, 453.6, 97.2), "left words")
	_rect(big.words[1], Rect2(1213.2, 10.8, 453.6, 97.2), "right words")
	_rect(big.clock, Rect2(852, 10.8, 216, 97.2), "clock")


## The screen point of the field's (0, 0): the left board's (312, 108) less (35, 38) * 8, the right one 960 further.
func test_each_board_has_its_own_origin() -> void:
	var big := _big(TV, 2)
	check(big.place(8.0, true), "it fits")
	eq(big.origins.size(), 2, "origins")
	if big.origins.size() == 2:
		check(big.origins[0].distance_to(Vector2(32, -196)) < NEAR, "left %s" % big.origins[0])
		check(big.origins[1].distance_to(Vector2(992, -196)) < NEAR, "right %s" % big.origins[1])
		check(big.at_field(1, Vector2(35, 38)).distance_to(Vector2(1272, 108)) < NEAR, "at_field")


## One board beside its tray: the whole 1920 px is one half, 240 - 17.6 = 222.4 units wide, and the tray takes what the
## picture leaves, 180.4, and the whole 120.15 height.
func test_one_board_may_have_its_tray_beside_it() -> void:
	var big := _big(TV, 1)
	check(big.place(8.0, false), "it fits")
	eq(big.boards.size(), 1, "boards")
	if big.boards.size() != 1:
		return
	_rect(big.frames.tray_frame, Rect2(77, big.frames.tray_frame.position.y, 180.4, 120.15), "tray frame")
	check(big.trays[0].position.x >= big.boards[0].end.x - NEAR, "tray right of the board")
	check(not big.words[0].intersects(big.clock), "words and clock apart")


## At 30 px a unit the 42 units of the picture and two characters need 59.6 * 30 = 1788 px of a half's 960.
func test_too_big_a_scale_does_not_fit() -> void:
	check(not _big(TV, 2).place(30.0, true), "no room")
	check(not _big(TV, 2).place(0.0, true), "no scale")
