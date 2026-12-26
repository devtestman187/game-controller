## The big screen's scale and tray places for all 18 pictures, two boards and one, on a TV and a tablet: big enough,
## nothing covered or off the screen, the pieces clear in their tray, the same for a seed, and searched off the main
## thread.
extends "res://tests/case.gd"

const BigFit := preload("res://scripts/shape/shape_big_fit.gd")
const Big := preload("res://scripts/shape/shape_big_layout.gd")
const Lie := preload("res://scripts/shape/shape_lie.gd")
const Puzzle := preload("res://scripts/shape/shape_puzzle.gd")
const Library := preload("res://tools/puzzle_library.gd")

const SCREENS: Array[Vector2] = [Vector2(1920, 1080), Vector2(1280, 800)]
## Playing alone on those screens, in px a unit (worked in test_shape_big_layout.gd).
const ALONE: Array[float] = [10.2233, 7.8907]
## Of playing alone: two boards at least this much, one board all of it.
const LEAST: Dictionary[int, float] = {2: 0.85, 1: 1.0}
## Rounds are dealt from a seed; these stand for them.
const SEEDS: Array[int] = [0, 57, 199]
## A character with its hat: 11 % of the 80 x 72 board wide, 16 % of it high.
const CHARACTER := Vector2(8.8, 11.52)
const SLACK := 0.01
## The longest the search may hold up one picture.
const MOST_MS := 8.0

static var _puzzles: Array[Puzzle] = []
## By "screen number/boards/id/seed".
static var _found: Dictionary[String, Big] = {}


func _load() -> void:
	if _puzzles.is_empty():
		_puzzles = Library.read("res://data/shape").puzzles


func _search(screen: int, sides: int, puzzle: Puzzle, number: int) -> Big:
	var view := SCREENS[screen]
	return BigFit.new().run(puzzle, view, Rect2(Vector2.ZERO, view), sides, number)


func _layout(screen: int, sides: int, puzzle: Puzzle, number: int) -> Big:
	var key := "%d/%d/%s/%d" % [screen, sides, puzzle.id, number]
	if not _found.has(key):
		_found[key] = _search(screen, sides, puzzle, number)
	return _found[key]


## Runs "what" on every found layout, named for its failures.
func _each(sides: int, what: Callable) -> void:
	_load()
	eq(_puzzles.size(), 18, "pictures")
	for screen in SCREENS.size():
		for puzzle in _puzzles:
			for number in SEEDS:
				var big := _layout(screen, sides, puzzle, number)
				var named := "%s, seed %d, %d board(s) on %s" % [puzzle.id, number, sides, SCREENS[screen]]
				check(big != null, named + ": no scale")
				if big != null:
					what.call(big, screen, puzzle, named)


func _big_enough(sides: int) -> void:
	var worst: Array[float] = [INF, INF]
	_each(sides, func(big: Big, screen: int, _puzzle: Puzzle, named: String) -> void:
		var share := big.px_per_unit / ALONE[screen]
		worst[screen] = minf(worst[screen], share)
		check(share >= LEAST[sides], "%s: %.3f of playing alone" % [named, share]))
	print("worst with %d board(s): TV %.3f, tablet %.3f" % [sides, worst[0], worst[1]])


func test_two_boards_are_at_least_085_of_playing_alone() -> void:
	_big_enough(2)


func test_one_board_is_at_least_as_big_as_playing_alone() -> void:
	_big_enough(1)


func _nothing_covered(big: Big, screen: int, _puzzle: Puzzle, named: String) -> void:
	var view := Rect2(Vector2.ZERO, SCREENS[screen]).grow(SLACK)
	var parts: Array[Rect2] = [big.clock]
	parts.append_array(big.words)
	parts.append_array(big.boards)
	parts.append_array(big.trays)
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
		check(field.grow(SLACK).encloses(big.boards[side]) and field.grow(SLACK).encloses(big.trays[side]),
			"%s: board and tray outside the field" % named)


func test_nothing_is_covered_or_off_the_screen() -> void:
	_each(2, _nothing_covered)
	_each(1, _nothing_covered)


## Every piece in its tray, and no two boxes on each other.
func _pieces_clear(big: Big, _screen: int, puzzle: Puzzle, named: String) -> void:
	eq(big.lies.size(), puzzle.pieces.size(), named + ": pieces")
	var tray := big.frames.tray_frame.grow(SLACK)
	var boxes: Array[Rect2] = []
	for i in big.lies.size():
		var box := puzzle.pieces[i].outline.bounds(big.lies[i].angle_deg)
		box.position += big.lies[i].pos
		check(tray.encloses(box), "%s: piece %d leaves the tray" % [named, i])
		var inner := box.grow(-SLACK)
		check(not boxes.any(func(other: Rect2) -> bool: return other.intersects(inner)),
			"%s: piece %d lies on another" % [named, i])
		boxes.append(inner)


func test_tray_pieces_never_lie_on_each_other() -> void:
	_each(2, _pieces_clear)
	_each(1, _pieces_clear)


static func _places(lies: Array[Lie]) -> Array:
	return lies.map(func(lie: Lie) -> Array: return [lie.pos, lie.angle_deg, lie.layer])


func test_the_same_seed_gets_the_same_answer() -> void:
	_load()
	var again := _search(0, 2, _puzzles[0], 57)
	var first := _layout(0, 2, _puzzles[0], 57)
	var other := _layout(0, 2, _puzzles[0], 0)
	eq(again.px_per_unit, first.px_per_unit, "scale")
	eq(again.frames.tray_frame, first.frames.tray_frame, "tray")
	eq(_places(again.lies), _places(first.lies), "places")
	check(_places(other.lies) != _places(first.lies), "another seed, other places")


## The longest of a few pictures with nothing going on: the headless runner paces them itself.
func _idle_ms() -> float:
	var longest := 0.0
	for picture in 20:
		var began := Time.get_ticks_usec()
		await tree.process_frame
		longest = maxf(longest, (Time.get_ticks_usec() - began) / 1000.0)
	return longest


## The pictures go on while it searches, and the search adds little to any of them.
func test_the_search_runs_off_the_main_thread() -> void:
	_load()
	var view := SCREENS[1]
	var fit := BigFit.new()
	var idle_ms: float = await _idle_ms()
	var began := Time.get_ticks_usec()
	fit.start(_puzzles[0], view, Rect2(Vector2.ZERO, view), 2, 0)
	var longest_ms := (Time.get_ticks_usec() - began) / 1000.0
	var pictures := 0
	while not fit.is_done() and pictures < 100000:
		began = Time.get_ticks_usec()
		await tree.process_frame
		longest_ms = maxf(longest_ms, (Time.get_ticks_usec() - began) / 1000.0)
		pictures += 1
	began = Time.get_ticks_usec()
	var got := fit.take()
	longest_ms = maxf(longest_ms, (Time.get_ticks_usec() - began) / 1000.0)
	print("search: %d pictures, longest %.2f ms, idle %.2f ms" % [pictures, longest_ms, idle_ms])
	check(longest_ms - idle_ms <= MOST_MS, "longest picture %.2f ms, idle %.2f ms" % [longest_ms, idle_ms])
	check(got != null, "found")
	if got != null:
		eq(got.px_per_unit, _layout(1, 2, _puzzles[0], 0).px_per_unit, "scale")


func test_a_search_can_be_stopped() -> void:
	_load()
	var view := SCREENS[0]
	var fit := BigFit.new()
	fit.stop()
	eq(fit.run(_puzzles[0], view, Rect2(Vector2.ZERO, view), 2, 0), null, "stopped before it began")
	var running := BigFit.new()
	running.start(_puzzles[0], view, Rect2(Vector2.ZERO, view), 2, 0)
	running.stop()
	check(running.is_done(), "done")
	eq(running.take(), null, "nothing to take")
	running.stop()
