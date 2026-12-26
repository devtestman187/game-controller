## Where one board's puzzle, its shelf and the controls go (shape_fit.gd). Expected numbers are worked by hand. u is
## the control unit (view height, or width * 390 / 844): 440 at 956 x 440. There the safe area is x 62..894, y 0..419;
## with the margin 0.013u = 5.72 above and below, the room is x 62..894, y 5.72..413.28.
extends "res://tests/case.gd"

const Fit := preload("res://scripts/shape/shape_fit.gd")
const Layout := preload("res://scripts/shape/shape_layout.gd")
const Loader := preload("res://scripts/shape/shape_loader.gd")
const Puzzle := preload("res://scripts/shape/shape_puzzle.gd")
const Library := preload("res://tools/puzzle_library.gd")

const NEAR := 0.1
const SLACK := 0.02
## View, safe insets left, top, right, bottom, and whether it is a phone.
const VIEWS: Array[Array] = [
	[Vector2(956, 440), Vector4(62, 0, 62, 21), true], [Vector2(844, 390), Vector4(47, 0, 47, 21), true],
	[Vector2(667, 375), Vector4.ZERO, true], [Vector2(640, 360), Vector4.ZERO, true],
	[Vector2(1194, 834), Vector4.ZERO, false], [Vector2(1366, 1024), Vector4.ZERO, false],
	[Vector2(1280, 800), Vector4.ZERO, false]]
## Px per unit of each puzzle on the 956 x 440 phone before the shelf (the owner's measured list).
const BEFORE: Dictionary[String, float] = {
	"house": 5.823, "rocket": 7.181, "tree": 5.392, "sun": 5.377, "fish": 5.815, "snowman": 7.409, "boat": 5.183,
	"car": 5.643, "robot": 5.629, "train": 5.749, "castle": 5.149, "butterfly": 5.746, "dragon": 4.923,
	"windmill": 5.279, "lighthouse": 4.900, "dinosaur": 5.580, "tractor": 5.980, "tower": 5.738}

static var _puzzles: Array[Puzzle] = []


func _library() -> Array[Puzzle]:
	if _puzzles.is_empty():
		_puzzles = Library.read("res://data/shape").puzzles
	return _puzzles


func _named(id: String) -> Puzzle:
	return Loader.new().load_puzzle(id)


func _safe(row: Array) -> Rect2:
	var view: Vector2 = row[0]
	var insets: Vector4 = row[1]
	return Rect2(Vector2(insets.x, insets.y), view - Vector2(insets.x + insets.z, insets.y + insets.w))


func _fit(puzzle: Puzzle, row: Array, stick_size: float = 1.0) -> Fit:
	return Fit.of(puzzle, row[0], _safe(row), row[2], stick_size)


## A rect of the field as the layout draws it.
func _on_view(layout: Layout, box: Rect2) -> Rect2:
	return Rect2(layout.at_field(box.position), box.size * layout.px_per_unit)


## Whether the round has a shelf, checked: nothing else can be looked at without one.
func _shelved(fit: Fit, at: String) -> bool:
	check(fit.shelf != null, at + ": no shelf")
	return fit.shelf != null


func _one(size: Array) -> Puzzle:
	return Loader.new().parse(JSON.stringify({"format": 1, "id": "x", "name": "X", "level": "easy",
		"pieces": [{"id": "p", "shape": {"rect": size}, "color": "blue", "at": [40, 36]}]}), "x")


## Every puzzle on every view: the shelf stands at the right of the puzzle's board, never under it; board and shelf
## are inside the safe area; a cell is at least 48 px on the 360 high phone's share of the height (at most 74 of 440).
func test_every_puzzle_has_its_shelf_at_the_right_on_every_view() -> void:
	eq(_library().size(), 18, "puzzles")
	for row in VIEWS:
		var view: Vector2 = row[0]
		var unit := minf(view.y, view.x * 390.0 / 844.0)
		var least := minf(48.0 / 360.0 * view.y, 74.0 / 440.0 * unit)
		for puzzle in _library():
			var fit := _fit(puzzle, row)
			var at := "%s on %s" % [puzzle.id, view]
			if not _shelved(fit, at):
				continue
			var shelf := _on_view(fit.layout, fit.shelf.rect)
			check(shelf.position.x >= fit.layout.board.end.x - SLACK, "%s: shelf %s beside %s" %
				[at, shelf, fit.layout.board])
			var safe := _safe(row).grow(NEAR)
			check(safe.encloses(shelf) and safe.encloses(fit.layout.board), "%s: off the safe area: %s %s" %
				[at, fit.layout.board, shelf])
			var cell := fit.shelf.cell * fit.layout.px_per_unit
			check(cell >= least - NEAR, "%s: cell %.1f under %.1f" % [at, cell, least])


func test_on_956_by_440_every_puzzle_is_as_large_as_before_and_40_percent_larger_on_average() -> void:
	var gained := 0.0
	for puzzle in _library():
		var scale := _fit(puzzle, VIEWS[0]).layout.px_per_unit
		check(scale >= BEFORE[puzzle.id] - 0.001, "%s: %.3f, before %.3f" % [puzzle.id, scale, BEFORE[puzzle.id]])
		gained += scale / BEFORE[puzzle.id] - 1.0
		print("shelf fit: %s %.3f before %.3f" % [puzzle.id, scale, BEFORE[puzzle.id]])
	var mean := gained / _library().size()
	print("shelf fit: mean gain %.3f" % mean)
	check(mean >= 0.4, "mean gain %.3f" % mean)


## The controls lie over the picture: the clock under Pause at the left, and no cell of the shelf under it or under
## Back. Everything a finger presses is on the safe area and 48 px or more.
func test_the_clock_is_under_pause_and_over_no_cell() -> void:
	for row in VIEWS:
		for puzzle in _library():
			var fit := _fit(puzzle, row)
			var got := fit.layout
			var at := "%s on %s" % [puzzle.id, row[0]]
			check(absf(got.clock.position.x - got.back.position.x) < NEAR and got.clock.position.y >= got.back.end.y,
				"%s: clock %s under Back %s" % [at, got.clock, got.back])
			if _shelved(fit, at):
				for cell in fit.shelf.cells:
					var box := _on_view(got, cell)
					check(not box.intersects(got.clock) and not box.intersects(got.back), "%s: cell %s" % [at, box])
			var safe := _safe(row).grow(NEAR)
			for part: Rect2 in [got.back, got.clock, got.grab, got.turn_ccw, got.turn_cw, got.stick]:
				check(part.has_area() and safe.encloses(part), "%s: %s off the safe area" % [at, part])
			for part: Rect2 in [got.grab, got.turn_ccw, got.turn_cw, got.stick]:
				check(minf(part.size.x, part.size.y) >= 48.0, "%s: small target %s" % [at, part])


## One 40 x 20 piece: the picture with its margin is 42 x 22, the shelf one cell of 74 in 6 of wood, 86 across, 8 off
## the board. Across: (832 - 86 - 8) / 42 = 17.571; down: 407.56 / 22 = 18.525. Board and shelf then take the whole 832,
## past Grab (x = 894 - 5.72 - 107.8), so they stand against the right: the board at x 62, the shelf at 808 from the
## room's top.
func test_a_group_as_wide_as_the_safe_area_takes_all_of_it() -> void:
	var fit := _fit(_one([40, 20]), VIEWS[0])
	check(absf(fit.layout.px_per_unit - 17.571) < 0.01, "px per unit %f" % fit.layout.px_per_unit)
	check(absf(fit.layout.board.position.x - 62.0) < NEAR, "board x %s" % fit.layout.board.position.x)
	if _shelved(fit, "plank"):
		var shelf := _on_view(fit.layout, fit.shelf.rect)
		check(shelf.position.distance_to(Vector2(808, 5.72)) < NEAR, "shelf at %s" % shelf.position)


## A 20 x 60 piece: the picture is 22 x 62, scale 407.56 / 62 = 6.5735, board 144.6, group 238.6. Grab is at 780.48, so
## the group has 62..772.48 and stands in its middle: x = 62 + (710.48 - 238.6) / 2 = 297.9, clear of the stick.
func test_a_narrow_group_stands_between_the_stick_and_grab() -> void:
	var fit := _fit(_one([20, 60]), VIEWS[0])
	check(absf(fit.layout.board.position.x - 297.9) < 0.2, "board x %s" % fit.layout.board.position.x)


## A 60 x 40 piece: picture 62 x 42, scale 407.56 / 42 = 9.704, board 601.6, group 695.6. Its middle would be x 69.4,
## over the stick: it goes right as far as the shelf stays left of Grab, 772.48 - 695.6 = 76.9.
func test_a_wide_group_goes_right_as_far_as_grab_lets_it() -> void:
	var fit := _fit(_one([60, 40]), VIEWS[0])
	check(absf(fit.layout.board.position.x - 76.9) < 0.2, "board x %s" % fit.layout.board.position.x)
	if _shelved(fit, "slab"):
		var shelf := _on_view(fit.layout, fit.shelf.rect)
		check(absf(shelf.end.x - 772.48) < 0.2, "shelf right %s" % shelf.end.x)


## The pointer and every piece stay in the field: board, shelf and, around them, the whole safe area.
func test_the_field_holds_the_board_the_shelf_and_the_safe_area() -> void:
	for row in VIEWS:
		for puzzle in _library():
			var fit := _fit(puzzle, row)
			var at := "%s on %s" % [puzzle.id, row[0]]
			if not _shelved(fit, at):
				continue
			var field := fit.field.grow(SLACK)
			check(field.encloses(fit.board_frame) and field.encloses(fit.shelf.rect), at + ": field")
			check(_on_view(fit.layout, field).encloses(_safe(row)), at + ": the safe area")
			eq(fit.tray_frame, fit.shelf.rect, at + ": the toy's room")
			check(fit.board_frame.has_point(fit.start), at + ": start %s" % fit.start)


## A notch that appears mid-round moves and shrinks the picture, but the field units the pieces lie in stay.
func test_a_new_safe_area_keeps_the_rounds_frames() -> void:
	var fit := _fit(_named("train"), VIEWS[3])
	if not _shelved(fit, "train"):
		return
	var before: Array = [fit.board_frame, fit.field, fit.shelf.rect]
	var safe := Rect2(47, 0, 593, 360)
	fit.relay(Vector2(640, 360), safe)
	eq([fit.board_frame, fit.field, fit.shelf.rect], before, "frames")
	var shelf := _on_view(fit.layout, fit.shelf.rect)
	check(safe.grow(NEAR).encloses(shelf) and safe.grow(NEAR).encloses(fit.layout.board), "inside %s %s" %
		[fit.layout.board, shelf])


## The end card stands where the shelf was, at least 0.25u = 110 px wide here, to be read. It lies on the board only
## where the screen right of the board is narrower than that.
func test_the_end_card_stands_at_the_shelf() -> void:
	for puzzle in _library():
		var fit := _fit(puzzle, VIEWS[0])
		var card := fit.layout.tray
		if not _shelved(fit, puzzle.id):
			continue
		var shelf := _on_view(fit.layout, fit.shelf.rect)
		check(card.size.x >= 110.0 - NEAR and card.position.x <= shelf.position.x + NEAR, "%s: card %s" %
			[puzzle.id, card])
		check(_safe(VIEWS[0]).grow(NEAR).encloses(card), "%s: card off %s" % [puzzle.id, card])
		check(card.position.x >= fit.layout.board.end.x - NEAR or card.size.x <= 110.0 + NEAR,
			"%s: card %s on the board %s" % [puzzle.id, card, fit.layout.board])


## A big stick takes no room from the picture, which only stands further right, and keeps clear of Grab and Pause.
func test_the_stick_size_leaves_the_picture_as_large_as_it_is() -> void:
	var small := _fit(_named("house"), VIEWS[0])
	var big := _fit(_named("house"), VIEWS[0], 2.5)
	eq(big.layout.board.size, small.layout.board.size, "board")
	check(big.layout.board.position.x >= small.layout.board.position.x, "board %s" % big.layout.board)
	check(big.layout.stick_radius() > small.layout.stick_radius(), "bigger ring")
	var at := big.layout.stick_rest
	var radius := big.layout.stick_radius()
	for part: Rect2 in [big.layout.grab, big.layout.back, big.layout.turn_ccw]:
		check(at.distance_to(at.clamp(part.position, part.end)) >= radius - NEAR, "ring on %s" % part)
