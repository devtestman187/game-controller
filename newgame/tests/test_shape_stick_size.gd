## The stick's size, 100% to the high end. It takes no room from the field: the ring may lie over the board. The Grab
## button is 0.34u wide beside the field and 0.21u in the band below it (test_shape_layout), 0.245u on a zoomed phone
## (test_shape_fit); the ring's radius is 0.38 of it, times the size. u is the control unit: the view's height, or its
## width * 390 / 844 when that is less.
extends "res://tests/case.gd"

const Fit := preload("res://scripts/shape/shape_fit.gd")
const Layout := preload("res://scripts/shape/shape_layout.gd")
const Puzzle := preload("res://scripts/shape/shape_puzzle.gd")
const Tuning := preload("res://scripts/shape/shape_tuning.gd")
const Loader := preload("res://scripts/shape/shape_loader.gd")
const Library := preload("res://tools/puzzle_library.gd")

## Half of the ring's 3 px edge, which is drawn past its radius.
const EDGE_PX := 1.5
const NEAR := 0.05
const BIG: Array[float] = [1.5, 2.0, 2.5]
## View, safe area, and whether it is a phone. Safe areas as the layout and page tests use them.
const SCREENS: Array[Array] = [
	[Vector2(956, 440), Rect2(0, 0, 956, 440), true], [Vector2(956, 440), Rect2(62, 0, 832, 419), true],
	[Vector2(844, 390), Rect2(0, 0, 844, 390), true], [Vector2(844, 390), Rect2(47, 0, 750, 369), true],
	[Vector2(667, 375), Rect2(0, 0, 667, 375), true],
	[Vector2(1280, 800), Rect2(0, 0, 1280, 800), false], [Vector2(1280, 800), Rect2(0, 60, 1280, 700), false],
	[Vector2(1024, 768), Rect2(0, 0, 1024, 768), false]]


func _high_end() -> float:
	for knob in Tuning.knobs():
		if knob.key == "stick_size":
			eq([knob.word, knob.low, knob.step, knob.suffix], ["Stick size", 100.0, 10.0, "%"], "knob")
			return knob.high
	check(false, "no stick size slider")
	return 0.0


func test_the_slider_ends_at_250_percent() -> void:
	eq(_high_end(), 250.0, "high end")


## u = 390: Grab 0.245u = 95.55 (zoomed), so 100% is 36.309.
func test_ring_and_travel_grow_with_the_size() -> void:
	var puzzle: Puzzle = Library.read("res://data/shape").puzzles[0]
	var view := Vector2(844, 390)
	for pair: Array in [[1.0, 36.309], [1.5, 54.4635], [2.0, 72.618], [2.5, 90.7725]]:
		var size: float = pair[0]
		var want: float = pair[1]
		var got := Fit.of(puzzle, view, Rect2(Vector2.ZERO, view), true, size).layout
		check(absf(got.stick_radius() - want) < NEAR, "radius %s at %s" % [got.stick_radius(), size])


## The ring is a circle of its radius at the resting place.
func _covers(layout: Layout, part: Rect2) -> bool:
	var rest := layout.stick_rest
	return rest.clamp(part.position, part.end).distance_to(rest) < layout.stick_radius() + EDGE_PX - NEAR


## The whole ring at rest: inside the view at the sides, inside the safe part above and below, clear of every control
## and the tray, and inside the landing room.
func _ring(layout: Layout, view: Vector2, safe: Rect2, at: String) -> void:
	var parts: Dictionary[String, Rect2] = {"tray": layout.tray, "Back": layout.back, "Grab": layout.grab,
		"Turn left": layout.turn_ccw, "Turn right": layout.turn_cw}
	for name: String in parts:
		check(not _covers(layout, parts[name]), "%s: ring %s at %s covers %s %s"
			% [at, layout.stick_radius(), layout.stick_rest, name, parts[name]])
	var ring := Rect2(layout.stick_rest, Vector2.ZERO).grow(layout.stick_radius() + EDGE_PX)
	var screen := Rect2(0, safe.position.y, view.x, safe.size.y)
	check(screen.grow(NEAR).encloses(ring), "%s: ring %s outside %s" % [at, ring, screen])
	check(layout.landing.grow(NEAR).encloses(ring), "%s: ring %s outside the landing %s" % [at, ring, layout.landing])


func _screen(puzzle: Puzzle, screen: Array, size: float) -> void:
	var view: Vector2 = screen[0]
	var safe: Rect2 = screen[1]
	var phone: bool = screen[2]
	var small := Fit.of(puzzle, view, safe, phone)
	var got := Fit.of(puzzle, view, safe, phone, size)
	var at := "%s %s %s at %s" % [puzzle.id, view, safe, size]
	_ring(got.layout, view, safe, at)
	# None of these screens is so small that a ring is held back.
	check(absf(got.layout.stick_radius() - size * small.layout.stick_radius()) < NEAR,
		"%s: radius %s" % [at, got.layout.stick_radius()])
	# The picture may stand further right of a bigger ring, but never gets smaller.
	eq([got.layout.board.size, got.layout.tray.size, got.board_frame, got.tray_frame],
		[small.layout.board.size, small.layout.tray.size, small.board_frame, small.tray_frame], at + " board and card")


func _sweep(from: int) -> void:
	var puzzles := Library.read("res://data/shape").puzzles
	eq(puzzles.size(), 18, "puzzles")
	for i in range(from, puzzles.size(), 3):
		for screen in SCREENS:
			for size in BIG:
				_screen(puzzles[i], screen, size)


func test_the_size_takes_no_room_first_third() -> void:
	_sweep(0)


func test_the_size_takes_no_room_second_third() -> void:
	_sweep(1)


func test_the_size_takes_no_room_last_third() -> void:
	_sweep(2)


## Before the first round and on a phone no scale can zoom, shape_layout places everything.
func test_the_plain_layout_takes_no_room_either() -> void:
	for screen in SCREENS:
		var view: Vector2 = screen[0]
		var safe: Rect2 = screen[1]
		var small := Layout.of(view, safe)
		for size in BIG:
			var got := Layout.of(view, safe, size)
			var at := "plain %s %s at %s" % [view, safe, size]
			_ring(got, view, safe, at)
			eq([got.board, got.tray], [small.board, small.tray], at + " board and tray")


## The tablet's board as test_shape_layout works it out: k = 7.890741, 80k x 72k at (134.993, 76.891).
func test_a_tablet_keeps_its_board_at_250_percent() -> void:
	var view := Vector2(1280, 800)
	var got := Layout.of(view, Rect2(Vector2.ZERO, view), 2.5).board
	check(got.position.distance_to(Vector2(134.993, 76.891)) < NEAR, "board at %s" % got.position)
	check(got.size.distance_to(Vector2(631.259, 568.133)) < NEAR, "board size %s" % got.size)


## A plank beside its shelf on a 640 x 356 phone: the room is 632.31 wide, the one cell's shelf 57.81, 5.38 off the
## board, and the picture 42 units: 13.55 px per unit, board and shelf across the whole room from x = 3.84.
func test_a_phone_keeps_its_board_at_250_percent() -> void:
	var plank := Loader.new().parse(JSON.stringify({"format": 1, "id": "x", "name": "X", "level": "easy",
		"pieces": [{"id": "plank", "shape": {"rect": [40, 20]}, "color": "blue", "at": [40, 36]}]}), "x")
	var view := Vector2(640, 356)
	var got := Fit.of(plank, view, Rect2(Vector2.ZERO, view), true, 2.5).layout
	check(absf(got.px_per_unit - 13.55) < 0.01, "px per unit %s" % got.px_per_unit)
	check(absf(got.board.position.x - 3.84) < 0.2, "board x %s" % got.board.position.x)


## u = 390, margin 0.02u = 7.8, Grab 132.6. At 200% the ring is 100.776: the column's middle 60.45 is too near the
## edge, so x = 7.8 + 100.776 = 108.576; y = 390 - 108.576 = 281.424, above Grab's middle 315.9.
## At 250% with a notch of 47 and a home bar of 21 the ring is 125.97: x is still from the view's own edge,
## 133.77, and y keeps the safe bottom, 369 - 133.77 = 235.23.
func test_a_big_ring_rests_from_the_views_left_edge_and_above_the_safe_bottom() -> void:
	var view := Vector2(844, 390)
	var two := Layout.of(view, Rect2(Vector2.ZERO, view), 2.0)
	check(two.stick_rest.distance_to(Vector2(108.576, 281.424)) < NEAR, "rest at 200%%: %s" % two.stick_rest)
	var most := Layout.of(view, Rect2(47, 0, 750, 369), 2.5)
	check(most.stick_rest.distance_to(Vector2(133.77, 235.23)) < NEAR, "rest at 250%%: %s" % most.stick_rest)


## A safe part only 250 high. Back ends at (78, 55.8). At 200% the ring with its margin is 108.576, and y is
## 250 - 108.576 = 141.424, 85.624 under Back: x = 78 + sqrt(108.576^2 - 85.624^2) = 144.762.
func test_a_ring_that_would_cover_back_moves_right_only_as_far_as_needed() -> void:
	var view := Vector2(844, 390)
	var safe := Rect2(0, 0, 844, 250)
	var got := Layout.of(view, safe, 2.0)
	check(got.stick_rest.distance_to(Vector2(144.762, 141.424)) < NEAR, "rest %s" % got.stick_rest)
	check(absf(got.stick_radius() - 100.776) < NEAR, "radius %s" % got.stick_radius())
	_ring(got, view, safe, "250 high")


## A safe part only 150 high holds a ring of 150 / 2 - 7.8 = 67.2 at the most, not 125.97, found to 1 px.
func test_a_ring_with_no_place_is_held_at_the_biggest_that_has_one() -> void:
	var view := Vector2(844, 390)
	var safe := Rect2(0, 0, 844, 150)
	var got := Layout.of(view, safe, 2.5)
	check(got.stick_radius() <= 67.2 + NEAR and got.stick_radius() > 66.2 - NEAR, "radius %s" % got.stick_radius())
	_ring(got, view, safe, "150 high")
