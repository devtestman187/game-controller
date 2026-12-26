## The big screen's boards and shelves for all 18 pictures, two boards and one, on a TV, a tablet and a phone as host:
## big enough, cells a child can see, nothing covered or off the screen.
extends "res://tests/case.gd"

const Big := preload("res://scripts/shape/shape_big_layout.gd")
const Puzzle := preload("res://scripts/shape/shape_puzzle.gd")
const Library := preload("res://tools/puzzle_library.gd")

const SCREENS: Array[Vector2] = [Vector2(1920, 1080), Vector2(1280, 800), Vector2(956, 440)]
const PHONE := 2
## The least cell in px: 90 of a 1080 px high TV's (the tablet has the same share, 66.7), and 48 of 360 parts of a
## phone's height, 58.67 of 440.
const LEAST_CELL: Array[float] = [89.99, 66.66, 58.66]
## Playing alone on the TV and the tablet, in px a unit (the recorded layout of shape_layout.gd). Of it, two boards are
## at least this much and one board all of it.
const ALONE: Array[float] = [10.2233, 7.8907]
const LEAST: Dictionary[int, float] = {2: 0.85, 1: 1.0}
## A character with its hat: 11 % of the 80 x 72 board wide, 16 % of it high.
const CHARACTER := Vector2(8.8, 11.52)
const SLACK := 0.05

static var _puzzles: Array[Puzzle] = []


## Runs "what" on every layout, named for its failures.
func _each(what: Callable) -> void:
	if _puzzles.is_empty():
		_puzzles = Library.read("res://data/shape").puzzles
	eq(_puzzles.size(), 18, "pictures")
	for screen in SCREENS.size():
		var view := SCREENS[screen]
		for puzzle in _puzzles:
			for sides: int in [2, 1]:
				var big := Big.of(puzzle, view, Rect2(Vector2.ZERO, view), sides, screen == PHONE)
				var named := "%s, %d board(s) on %s" % [puzzle.id, sides, view]
				check(big.frames.shelf != null and big.boards.size() == sides, named + ": no layout")
				if big.frames.shelf != null and big.boards.size() == sides:
					what.call(big, screen, puzzle, named)


func test_the_boards_are_big_enough() -> void:
	_each(func(big: Big, screen: int, _puzzle: Puzzle, named: String) -> void:
		if screen != PHONE:
			var share := big.px_per_unit / ALONE[screen]
			check(share >= LEAST[big.boards.size()], "%s: %.3f of playing alone" % [named, share]))


func test_every_cell_is_large_enough_to_see() -> void:
	_each(func(big: Big, screen: int, puzzle: Puzzle, named: String) -> void:
		var shelf := big.frames.shelf
		eq(shelf.cells.size(), puzzle.pieces.size(), named + ": a cell a piece")
		var cell := shelf.cell * big.px_per_unit
		check(cell >= LEAST_CELL[screen], "%s: cell %.2f" % [named, cell])
		for i in shelf.cells.size():
			check(shelf.rect.grow(SLACK).encloses(shelf.cells[i]), named + ": a cell off its shelf")
			for j in range(i + 1, shelf.cells.size()):
				check(not shelf.cells[i].grow(-SLACK).intersects(shelf.cells[j]), named + ": cells on each other"))


func test_nothing_is_covered_or_off_the_screen() -> void:
	_each(func(big: Big, screen: int, _puzzle: Puzzle, named: String) -> void:
		var view := Rect2(Vector2.ZERO, SCREENS[screen]).grow(SLACK)
		var parts: Array[Rect2] = [big.clock]
		parts.append_array(big.words)
		parts.append_array(big.boards)
		parts.append_array(big.shelves)
		for i in parts.size():
			check(view.encloses(parts[i]), "%s: %s is off the screen" % [named, parts[i]])
			for j in range(i + 1, parts.size()):
				check(not parts[i].grow(-SLACK).intersects(parts[j]), "%s: %s covers %s" % [named, parts[i], parts[j]])
		for side in big.origins.size():
			var field := Rect2(big.at_field(side, big.frames.field.position), big.frames.field.size * big.px_per_unit)
			var room := CHARACTER * big.px_per_unit
			# Beside its piece, which stays in the field, a character reaches out sideways; above only half of it does.
			var with_character := field.grow_individual(room.x, room.y / 2.0, room.x, 0)
			check(view.encloses(with_character), "%s: a character is cut off: %s" % [named, with_character])
			check(field.grow(SLACK).encloses(big.boards[side]) and field.grow(SLACK).encloses(big.shelves[side]),
				"%s: board and shelf outside the field" % named))


## A tablet as the big screen has rounded corners and a home bar.
func test_the_safe_part_holds_everything() -> void:
	var free := Rect2(40, 24, 1200, 740)
	var big := Big.of(Library.read("res://data/shape").puzzles[0], Vector2(1280, 800), free, 2, false)
	var parts: Array[Rect2] = [big.clock]
	parts.append_array(big.words)
	parts.append_array(big.boards)
	parts.append_array(big.shelves)
	eq(parts.size(), 7, "parts")
	for part in parts:
		check(free.grow(SLACK).encloses(part), "%s in %s" % [part, free])
