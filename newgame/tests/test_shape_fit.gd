## The per-puzzle zoom. u is the control unit (view height, or width * 390 / 844): 295.7346 at 640 x 356. A phone's
## controls are: margin 0.013u = 3.8445 px, stick column 0.2u = 59.147, right column 0.343u = 101.437 (two 0.165u
## Turns, 0.013u apart), Grab 0.245u. So the frames get 640 - 59.147 - 101.437 - 4 margins = 464.038 by
## 356 - 2 margins = 348.311 px.
extends "res://tests/case.gd"

const Fit := preload("res://scripts/shape/shape_fit.gd")
const Layout := preload("res://scripts/shape/shape_layout.gd")
const Deal := preload("res://scripts/shape/shape_deal.gd")
const Touch := preload("res://scripts/shape/shape_touch.gd")
const Loader := preload("res://scripts/shape/shape_loader.gd")
const Puzzle := preload("res://scripts/shape/shape_puzzle.gd")
const Constants := preload("res://scripts/shape/shape_constants.gd")
const Library := preload("res://tools/puzzle_library.gd")

const PHONE := Vector2(640, 356)
## A px is 1/160 inch.
const PX_PER_MM := 160.0 / 25.4
const NEAR := 0.05
## The fit searches for its scale; this is how close it must come.
const NEAR_SCALE := 0.01
## Turned corners and 32-bit rects.
const SLACK := 0.01

## The library and the template, and each one's fit on the narrowest phone, worked once for all tests.
static var _puzzles: Array[Puzzle] = []
static var _fits: Array[Fit] = []


func _load() -> void:
	if not _puzzles.is_empty():
		return
	_puzzles = Library.read("res://data/shape").puzzles
	var template := FileAccess.get_file_as_string("res://data/shape/_template.json")
	_puzzles.append(Loader.new().parse(template, "template"))
	for puzzle in _puzzles:
		_fits.append(_fit(puzzle, PHONE))


func _fit(puzzle: Puzzle, view: Vector2, phone: bool = true) -> Fit:
	return Fit.of(puzzle, view, Rect2(Vector2.ZERO, view), phone)


## One 40 x 20 piece that is never turned, at (40, 36): its picture is x 20..60, y 26..46.
func _plank() -> Puzzle:
	return Loader.new().parse(JSON.stringify({"format": 1, "id": "x", "name": "X", "level": "easy",
		"pieces": [{"id": "plank", "shape": {"rect": [40, 20]}, "color": "blue", "at": [40, 36]}]}), "x")


func _rect(got: Rect2, want: Rect2, what: String) -> void:
	check(got.position.distance_to(want.position) < NEAR and got.size.distance_to(want.size) < NEAR,
		"%s: got %s, want %s" % [what, got, want])


func _smallest_mm(puzzle: Puzzle, px_per_unit: float) -> float:
	var radius := INF
	for piece in puzzle.pieces:
		radius = minf(radius, piece.outline.radius)
	return 2.0 * radius * px_per_unit / PX_PER_MM


## The picture plus 1 unit is 42 x 22, at (16 + 19, 13 + 25). The tray needs the piece and 2 on each side, 44 wide,
## so the two take 86 units: 464.038 / 86 = 5.3958 px per unit. The tray takes the room's height, 348.311 / 5.3958 =
## 64.55 units, around the picture's middle (y = 49).
func test_the_frames_are_the_picture_and_the_tray_beside_it() -> void:
	var fit := _fit(_plank(), PHONE)
	check(absf(fit.layout.px_per_unit - 5.3958) < NEAR_SCALE, "px per unit %f" % fit.layout.px_per_unit)
	_rect(fit.board_frame, Rect2(35, 38, 42, 22), "board frame")
	check(fit.tray_frame.position.distance_to(Vector2(77, 16.72)) < 0.2, "tray at %s" % fit.tray_frame.position)
	check(fit.tray_frame.size.distance_to(Vector2(44, 64.55)) < 0.2, "tray size %s" % fit.tray_frame.size)


## The room starts one stick column and two margins in, x = 66.84, and one margin down.
func test_the_frames_are_placed_in_the_room_between_the_controls() -> void:
	var got := _fit(_plank(), PHONE).layout
	check(absf(got.board.position.x - 66.84) < 0.2, "board x %s" % got.board.position.x)
	check(absf(got.tray.position.y - 3.84) < 0.2, "tray y %s" % got.tray.position.y)
	check(absf(got.tray.end.x - 530.87) < 0.2, "tray right %s" % got.tray.end.x)


## Lower right corner at (636.16, 352.16): Grab 72.46, the Turns 48.80 and 0.04u = 11.83 above it, the clock
## 0.12u = 35.49 high at the top of the same column.
func test_a_phone_gets_narrow_controls() -> void:
	var got := _fit(_plank(), PHONE).layout
	_rect(got.grab, Rect2(563.70, 279.70, 72.46, 72.46), "grab")
	_rect(got.turn_cw, Rect2(587.36, 219.07, 48.80, 48.80), "turn cw")
	_rect(got.turn_ccw, Rect2(534.72, 219.07, 48.80, 48.80), "turn ccw")
	_rect(got.clock, Rect2(534.72, 3.84, 101.44, 35.49), "clock")


func test_no_frame_lies_under_a_control_and_every_target_is_48_px() -> void:
	_load()
	for i in _puzzles.size():
		_controls_are_clear(_fits[i].layout, Rect2(Vector2.ZERO, PHONE), _puzzles[i].id)
	# The plank on the other phones: a small one, a wide one and one with a notch and a home bar.
	var plank := _plank()
	for view: Vector2 in [Vector2(640, 360), Vector2(844, 390)]:
		_controls_are_clear(_fit(plank, view).layout, Rect2(Vector2.ZERO, view), "%s" % view)
	var notch := Rect2(47, 0, 750, 369)
	_controls_are_clear(Fit.of(plank, Vector2(844, 390), notch, true).layout, notch, "notch")


func _controls_are_clear(got: Layout, safe: Rect2, at: String) -> void:
	var controls: Array[Rect2] = [got.clock, got.stick, got.grab, got.turn_ccw, got.turn_cw]
	for control in controls:
		check(control.has_area() and safe.grow(NEAR).encloses(control), "%s: control %s" % [at, control])
		check(not control.grow(-NEAR).intersects(got.board) and not control.grow(-NEAR).intersects(got.tray),
			"%s: %s lies on a frame" % [at, control])
	for target: Rect2 in [got.stick, got.grab, got.turn_ccw, got.turn_cw]:
		check(minf(target.size.x, target.size.y) >= 48.0, "%s: target %s" % [at, target])
	check(safe.grow(NEAR).encloses(got.board) and safe.grow(NEAR).encloses(got.tray), "%s: off screen" % at)
	_ring(got, at)


## The stick's ring at rest stays in its column.
func _ring(got: Layout, at: String) -> void:
	var radius := Touch.STICK_RADIUS_SHARE * got.grab.size.x
	check(got.stick_rest.x - radius >= got.stick.position.x and got.stick_rest.x + radius <= got.stick.end.x,
		"%s: ring of %s at %s in %s" % [at, radius, got.stick_rest, got.stick])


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


func test_the_screen_maps_the_frames_at_one_scale() -> void:
	_load()
	for fit in _fits:
		var got := fit.layout
		for pair: Array in [[fit.board_frame, got.board], [fit.tray_frame, got.tray]]:
			var frame: Rect2 = pair[0]
			_rect(pair[1], Rect2(got.at_field(frame.position), frame.size * got.px_per_unit), "frame on screen")


## The frames stay in the field the pointer moves in (160 x 90, below the top 10), and do not cover each other.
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
		var mm := _smallest_mm(_puzzles[i], _fits[i].layout.px_per_unit)
		check(mm >= 8.5, "%s: %.2f mm at %.3f px per unit" % [_puzzles[i].id, mm, _fits[i].layout.px_per_unit])
		print("fit: %s %.3f px/unit, smallest %.2f mm" % [_puzzles[i].id, _fits[i].layout.px_per_unit, mm])


func test_tablets_and_tvs_keep_their_layout() -> void:
	_load()
	for view: Vector2 in [Vector2(1280, 800), Vector2(1920, 1080), Vector2(1024, 768)]:
		var fit := _fit(_puzzles[0], view, false)
		var old := Layout.of(view, Rect2(Vector2.ZERO, view))
		eq(fit.board_frame, Constants.BOARD, "board frame at %s" % view)
		eq(fit.tray_frame, Constants.TRAY, "tray frame at %s" % view)
		eq(fit.layout.px_per_unit, old.px_per_unit, "scale at %s" % view)
		_rect(fit.layout.board, old.board, "board")
		_rect(fit.layout.grab, old.grab, "grab")
