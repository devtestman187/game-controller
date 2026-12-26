## The checker's tray search (shape_tray_fit.gd) on the narrowest phone. u is the control unit (view height, or
## width * 390 / 844): 295.7346 at 640 x 356, so the frames get 464.038 by 348.311 px.
extends "res://tests/case.gd"

const Fit := preload("res://scripts/shape/shape_tray_fit.gd")
const Deal := preload("res://scripts/shape/shape_deal.gd")
const Loader := preload("res://scripts/shape/shape_loader.gd")
const Puzzle := preload("res://scripts/shape/shape_puzzle.gd")
const Constants := preload("res://scripts/shape/shape_constants.gd")
const Library := preload("res://tools/puzzle_library.gd")

const PHONE := Vector2(640, 356)
## A px is 1/160 inch.
const PX_PER_MM := 160.0 / 25.4
## The fit searches for its scale; this is how close it must come.
const NEAR_SCALE := 0.01
## Turned corners and 32-bit rects.
const SLACK := 0.01

## The library and the template, and each one's fit, worked once for all tests.
static var _puzzles: Array[Puzzle] = []
static var _fits: Array[Fit] = []


func _load() -> void:
	if not _puzzles.is_empty():
		return
	_puzzles = Library.read("res://data/shape").puzzles
	var template := FileAccess.get_file_as_string("res://data/shape/_template.json")
	_puzzles.append(Loader.new().parse(template, "template"))
	for puzzle in _puzzles:
		_fits.append(_fit(puzzle))


func _fit(puzzle: Puzzle) -> Fit:
	return Fit.of(puzzle, PHONE, Rect2(Vector2.ZERO, PHONE))


## One 40 x 20 piece that is never turned, at (40, 36): its picture is x 20..60, y 26..46.
func _plank() -> Puzzle:
	return Loader.new().parse(JSON.stringify({"format": 1, "id": "x", "name": "X", "level": "easy",
		"pieces": [{"id": "plank", "shape": {"rect": [40, 20]}, "color": "blue", "at": [40, 36]}]}), "x")


## The picture plus 1 unit is 42 x 22, at (16 + 19, 13 + 25). The tray needs the piece and 2 on each side, 44 wide,
## so the two take 86 units: 464.038 / 86 = 5.3958 px per unit. The tray takes the room's height, 348.311 / 5.3958 =
## 64.55 units, around the picture's middle (y = 49).
func test_the_frames_are_the_picture_and_the_tray_beside_it() -> void:
	var fit := _fit(_plank())
	check(absf(fit.px_per_unit - 5.3958) < NEAR_SCALE, "px per unit %f" % fit.px_per_unit)
	eq(fit.board_frame, Rect2(35, 38, 42, 22), "board frame")
	check(fit.tray_frame.position.distance_to(Vector2(77, 16.72)) < 0.2, "tray at %s" % fit.tray_frame.position)
	check(fit.tray_frame.size.distance_to(Vector2(44, 64.55)) < 0.2, "tray size %s" % fit.tray_frame.size)


## The outline lines are 0.7 wide, so they reach 0.35 past the piece's own box.
func test_every_picture_outline_is_inside_the_board_frame() -> void:
	_load()
	eq(_puzzles.size(), 19, "18 puzzles and the template")
	for i in _puzzles.size():
		for piece in _puzzles[i].pieces:
			var box := piece.outline.bounds(piece.target_angle_deg)
			box.position += Constants.BOARD.position + piece.target
			check(_fits[i].board_frame.encloses(box.grow(0.35)),
				"%s/%s: %s outside %s" % [_puzzles[i].id, piece.id, box, _fits[i].board_frame])


## The frames stay in the field (160 x 90, below the top 10), and do not cover each other.
func test_the_frames_are_in_the_field_side_by_side() -> void:
	_load()
	var field := Rect2(0, Constants.FIELD_TOP, 160, 90 - Constants.FIELD_TOP).grow(SLACK)
	for fit in _fits:
		check(field.encloses(fit.board_frame) and field.encloses(fit.tray_frame),
			"%s and %s" % [fit.board_frame, fit.tray_frame])
		check(fit.board_frame.end.x <= fit.tray_frame.position.x + SLACK, "tray over the picture")


func test_every_start_from_0_to_199_lies_inside_the_tray_frame() -> void:
	_load()
	for i in _puzzles.size():
		check(_bad_start(_puzzles[i], _fits[i].tray_frame) == -1,
			"%s: start %d" % [_puzzles[i].id, _bad_start(_puzzles[i], _fits[i].tray_frame)])


## The first start whose boxes leave the tray or cover each other, or -1.
func _bad_start(puzzle: Puzzle, tray: Rect2) -> int:
	for start in 200:
		var rng := RandomNumberGenerator.new()
		rng.seed = start
		var lies := Deal.deal(puzzle, rng, tray)
		var boxes: Array[Rect2] = []
		for i in lies.size():
			var box := puzzle.pieces[i].outline.bounds(lies[i].angle_deg)
			box.position += lies[i].pos
			if not tray.grow(SLACK).encloses(box):
				return start
			for other in boxes:
				if other.grow(-SLACK).intersects(box.grow(-SLACK)):
					return start
			boxes.append(box)
	return -1


## The floor is 8.5 mm. The scale is the same at every start, so this covers starts 1 to 21.
func test_every_piece_is_8_and_a_half_mm_on_the_narrowest_phone() -> void:
	_load()
	for i in _puzzles.size():
		var radius := INF
		for piece in _puzzles[i].pieces:
			radius = minf(radius, piece.outline.radius)
		var mm := 2.0 * radius * _fits[i].px_per_unit / PX_PER_MM
		check(mm >= 8.5, "%s: %.2f mm at %.3f px per unit" % [_puzzles[i].id, mm, _fits[i].px_per_unit])
