## The three puzzle data files load with the right pieces and shapes. Expected numbers are worked out by hand from
## the puzzle files of today's Shape Race.
extends "res://tests/case.gd"

const Loader := preload("res://scripts/shape/shape_loader.gd")
const Puzzle := preload("res://scripts/shape/shape_puzzle.gd")
const Piece := preload("res://scripts/shape/shape_piece.gd")
const Outline := preload("res://scripts/shape/shape_outline.gd")

## A corner worked out by hand may differ from the computed one by float rounding only.
const NEAR_UNITS := 0.001


func _load(id: String, count: int) -> Puzzle:
	var loader := Loader.new()
	var puzzle := loader.load_puzzle(id)
	eq(loader.error, "", id + " error")
	if puzzle == null:
		check(false, id + " did not load")
		return null
	eq(puzzle.pieces.size(), count, id + " piece count")
	return puzzle if puzzle.pieces.size() == count else null


func _piece(puzzle: Puzzle, id: String) -> Piece:
	for piece in puzzle.pieces:
		if piece.id == id:
			return piece
	check(false, "no piece " + id)
	return null


func _corners(outline: Outline, want: Array[Vector2], what: String) -> void:
	eq(outline.points.size(), want.size(), what + " corner count")
	for i in mini(outline.points.size(), want.size()):
		check(outline.points[i].distance_to(want[i]) < NEAR_UNITS,
			"%s corner %d: got %s, want %s" % [what, i, outline.points[i], want[i]])


func _near(got: float, want: float, what: String) -> void:
	check(absf(got - want) < NEAR_UNITS, "%s: got %f, want %f" % [what, got, want])


func test_the_list_is_easy_then_medium_then_hard() -> void:
	var levels: Array[String] = []
	for id in Loader.PUZZLE_IDS:
		var loader := Loader.new()
		var puzzle := loader.load_puzzle(id)
		levels.append("" if puzzle == null else puzzle.level)
	eq(levels, ["easy", "medium", "hard"] as Array[String], "levels in list order")


func test_house_has_4_pieces() -> void:
	var puzzle := _load("house", 4)
	if puzzle == null:
		return
	eq(puzzle.id, "house", "id")
	eq(puzzle.title, "House", "name")
	eq(puzzle.level, "easy", "level")


func test_boat_has_8_pieces() -> void:
	var puzzle := _load("boat", 8)
	if puzzle != null:
		eq(puzzle.title, "Boat", "name")


func test_windmill_has_11_pieces() -> void:
	var puzzle := _load("windmill", 11)
	if puzzle != null:
		eq(puzzle.title, "Windmill", "name")


func test_a_circle_has_its_radius_and_no_corners() -> void:
	var puzzle := _load("house", 4)
	if puzzle == null:
		return
	var sun := _piece(puzzle, "sun")
	eq(sun.outline.kind, Outline.Kind.CIRCLE, "kind")
	_near(sun.outline.radius, 7.0, "radius")
	eq(sun.outline.points.size(), 0, "corners")
	eq(sun.target, Vector2(66, 14), "target")
	eq(sun.color, Color("f2c200"), "the token yellow")


func test_a_rect_is_four_corners_around_the_center() -> void:
	var puzzle := _load("house", 4)
	if puzzle == null:
		return
	# 30 wide, 22 high: half is 15 and 11; farthest corner sqrt(225 + 121) = sqrt(346) = 18.601075.
	var walls := _piece(puzzle, "walls")
	eq(walls.outline.kind, Outline.Kind.RECT, "kind")
	_corners(walls.outline, [Vector2(-15, -11), Vector2(15, -11), Vector2(15, 11), Vector2(-15, 11)], "walls")
	_near(walls.outline.radius, 18.601075, "radius")
	eq(walls.color, Color("e9a23b"), "a hex color")
	eq(walls.big, true, "big")
	eq(walls.rotated, false, "rotated")


func test_a_polygon_keeps_its_corners() -> void:
	var puzzle := _load("house", 4)
	if puzzle == null:
		return
	# Farthest corner of (-19, 9), (0, -9), (19, 9): sqrt(361 + 81) = sqrt(442) = 21.023796.
	var roof := _piece(puzzle, "roof")
	eq(roof.outline.kind, Outline.Kind.POLYGON, "kind")
	_corners(roof.outline, [Vector2(-19, 9), Vector2(0, -9), Vector2(19, 9)], "roof")
	_near(roof.outline.radius, 21.023796, "radius")
	eq(roof.rotated, true, "rotated")


func test_a_regular_shape_starts_straight_up_and_goes_clockwise() -> void:
	var puzzle := _load("windmill", 11)
	if puzzle == null:
		return
	# 3 corners, radius 10, at 0, 120 and 240 degrees: (10 sin a, -10 cos a); 10 sin 120 = 8.660254.
	var cap := _piece(puzzle, "cap")
	eq(cap.outline.kind, Outline.Kind.REGULAR, "kind")
	_corners(cap.outline, [Vector2(0, -10), Vector2(8.660254, 5), Vector2(-8.660254, 5)], "cap")
	_near(cap.outline.radius, 10.0, "radius")


func test_a_piece_keeps_its_target_angle_and_its_own_kind() -> void:
	var puzzle := _load("windmill", 11)
	if puzzle == null:
		return
	var sail := _piece(puzzle, "sail right")
	_near(sail.target_angle_deg, 90.0, "angle")
	eq(sail.kind, "sail right", "kind defaults to the id")
	_near(_piece(puzzle, "tower").target_angle_deg, 0.0, "angle left out")
