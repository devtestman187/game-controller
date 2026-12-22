## The stick's size, 100% to the high end. The Grab button is 0.34u wide beside the field and 0.21u in the band
## below it (test_shape_layout), 0.245u on a zoomed phone (test_shape_fit); the ring's radius is 0.38 of it, times the
## size. u is the control unit: the view's height, or its width * 390 / 844 when that is less.
extends "res://tests/case.gd"

const Fit := preload("res://scripts/shape/shape_fit.gd")
const Layout := preload("res://scripts/shape/shape_layout.gd")
const Puzzle := preload("res://scripts/shape/shape_puzzle.gd")
const Tuning := preload("res://scripts/shape/shape_tuning.gd")
const Library := preload("res://tools/puzzle_library.gd")

## The high end of the slider, as a size: 200%.
const HIGH := 2.0
## Half of the ring's 3 px edge, which is drawn past its radius.
const EDGE_PX := 1.5
const NEAR := 0.05
## The share of today's board that must stay.
const BOARD_LEAST := 0.85
## View, safe area, and whether it is a phone. Safe areas as the layout and page tests use them.
const SCREENS: Array[Array] = [
	[Vector2(956, 440), Rect2(0, 0, 956, 440), true], [Vector2(956, 440), Rect2(62, 0, 832, 419), true],
	[Vector2(844, 390), Rect2(0, 0, 844, 390), true], [Vector2(844, 390), Rect2(47, 0, 750, 369), true],
	[Vector2(667, 375), Rect2(0, 0, 667, 375), true],
	[Vector2(1280, 800), Rect2(0, 0, 1280, 800), false], [Vector2(1280, 800), Rect2(0, 60, 1280, 700), false],
	[Vector2(1024, 768), Rect2(0, 0, 1024, 768), false]]


## The knob of this name, or null.
func _end_of_stick_size() -> float:
	for knob in Tuning.knobs():
		if knob.key == "stick_size":
			eq([knob.word, knob.low, knob.step, knob.suffix], ["Stick size", 100.0, 10.0, "%"], "knob")
			return knob.high
	check(false, "no stick size slider")
	return 0.0


func test_the_slider_ends_at_200_percent() -> void:
	eq(_end_of_stick_size(), 200.0, "high end")


## u = 390: Grab 0.245u = 95.55 (zoomed), so 100% is 36.309 and 200% is 72.618.
func test_ring_and_travel_grow_with_the_size() -> void:
	var puzzle: Puzzle = Library.read("res://data/shape").puzzles[0]
	var view := Vector2(844, 390)
	for pair: Array in [[1.0, 36.309], [1.5, 54.4635], [2.0, 72.618]]:
		var size: float = pair[0]
		var want: float = pair[1]
		var got := Fit.of(puzzle, view, Rect2(Vector2.ZERO, view), true, size).layout
		check(absf(got.stick_radius() - want) < NEAR, "radius %s at %s" % [got.stick_radius(), size])


## The ring is a circle of its radius at the resting place.
func _covers(layout: Layout, part: Rect2) -> bool:
	var rest := layout.stick_rest
	var near := Vector2(clampf(rest.x, part.position.x, part.end.x), clampf(rest.y, part.position.y, part.end.y))
	return near.distance_to(rest) < layout.stick_radius() + EDGE_PX - NEAR


func _clear(layout: Layout, safe: Rect2, at: String) -> void:
	var parts: Dictionary[String, Rect2] = {"board": layout.board, "tray": layout.tray, "Back": layout.back,
		"Grab": layout.grab, "Turn left": layout.turn_ccw, "Turn right": layout.turn_cw}
	for name: String in parts:
		check(not _covers(layout, parts[name]), "%s: ring %s at %s covers %s %s"
			% [at, layout.stick_radius(), layout.stick_rest, name, parts[name]])
	var ring := Rect2(layout.stick_rest, Vector2.ZERO).grow(layout.stick_radius() + EDGE_PX)
	check(safe.grow(NEAR).encloses(ring), "%s: ring %s outside %s" % [at, ring, safe])
	check(layout.stick.grow(NEAR).has_point(layout.stick_rest), "%s: rest outside the stick's area" % at)


func _screen(puzzle: Puzzle, screen: Array, size: float) -> void:
	var view: Vector2 = screen[0]
	var safe: Rect2 = screen[1]
	var phone: bool = screen[2]
	var today := Fit.of(puzzle, view, safe, phone)
	var got := Fit.of(puzzle, view, safe, phone, size)
	var at := "%s %s %s at %s" % [puzzle.id, view, safe, size]
	_clear(got.layout, safe, at)
	var share := got.layout.board.size / today.layout.board.size
	check(minf(share.x, share.y) >= BOARD_LEAST - 0.001, "%s: board is %s of today's" % [at, share])
	eq(got.board_frame, today.board_frame, at + " board frame")


func _sweep(from: int) -> void:
	var puzzles := Library.read("res://data/shape").puzzles
	eq(puzzles.size(), 18, "puzzles")
	for i in range(from, puzzles.size(), 3):
		for screen in SCREENS:
			for size: float in [1.5, HIGH]:
				_screen(puzzles[i], screen, size)


func test_no_cover_and_85_percent_of_the_board_first_third() -> void:
	_sweep(0)


func test_no_cover_and_85_percent_of_the_board_second_third() -> void:
	_sweep(1)


func test_no_cover_and_85_percent_of_the_board_last_third() -> void:
	_sweep(2)


## Before the first round and on a phone no scale can zoom, shape_layout places everything.
func test_the_plain_layout_keeps_the_ring_clear_too() -> void:
	for screen in SCREENS:
		var view: Vector2 = screen[0]
		var safe: Rect2 = screen[1]
		for size: float in [1.5, HIGH]:
			_clear(Layout.of(view, safe, size), safe, "plain %s %s at %s" % [view, safe, size])


## u = 390. Stick column 0.27u = 105.3; at 200% the ring is 0.38 * 132.6 * 2 = 100.776, two of them 201.552, so the
## field gives 96.252 to the column: board x = 120.9 + 96.252 = 217.152 or more (it is centered in what is left).
func test_a_big_stick_takes_room_from_the_field_and_moves_its_rest_up() -> void:
	var got := Layout.of(Vector2(844, 390), Rect2(0, 0, 844, 390), 2.0)
	check(got.board.position.x >= 217.152 - NEAR, "board x %s" % got.board.position.x)
	# Margin 0.02u = 7.8: the ring's bottom keeps it, 390 - 7.8 - 100.776 = 281.424.
	check(absf(got.stick_rest.y - 281.424) < NEAR, "rest %s" % got.stick_rest)
