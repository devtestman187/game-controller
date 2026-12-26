## Where the carrying toy stands and where its gloves are. Positions are field units, y down the screen. The room is
## the board with its tray, x 16 to 156 and y 13 to 85. A toy is 8.8 wide and 11.5 high over its feet.
extends "res://tests/case.gd"

const Stance := preload("res://scripts/shape/worker_stance.gd")

const ROOM := Rect2(16, 13, 140, 72)
const FRAME_S := 1.0 / 60.0
const NEAR := 0.05
## Half a toy's width: nearer than this to the piece's middle, it would cover it.
const HALF := 4.4
## A tenth of a second at the pointer's 48 a second.
const LAG := 4.8


## A square of side 10, its middle at `at`.
static func _square(at: Vector2) -> PackedVector2Array:
	return PackedVector2Array([at + Vector2(-5, -5), at + Vector2(5, -5), at + Vector2(5, 5), at + Vector2(-5, 5)])


func _stance(others := PackedVector2Array()) -> Stance:
	var out := Stance.new()
	out.room = ROOM
	out.others = others
	return out


static func _hold(stance: Stance, at: Vector2, frames := 1) -> void:
	for i in frames:
		stance.step(at, _square(at), FRAME_S)


static func _from_outline(point: Vector2, outline: PackedVector2Array) -> float:
	var best := INF
	for i in outline.size():
		var near := Geometry2D.get_closest_point_to_segment(point, outline[i], outline[(i + 1) % outline.size()])
		best = minf(best, point.distance_to(near))
	return best


func _on_the_edge(stance: Stance, outline: PackedVector2Array, what: String) -> void:
	eq(stance.gloves.size(), 2, what + ": two gloves")
	for glove in stance.gloves:
		check(_from_outline(glove, outline) < NEAR, "%s: glove %s on the outline" % [what, glove])
	if stance.gloves.size() == 2:
		check(stance.gloves[0].distance_to(stance.gloves[1]) > 1.0, what + ": the gloves are apart")


func test_it_stands_at_the_edge_away_from_the_nearer_end() -> void:
	# A piece near the left end: the toy to its right, its gloves on the side at x 61.
	var left := _stance()
	_hold(left, Vector2(56, 50))
	_on_the_edge(left, _square(Vector2(56, 50)), "near the left end")
	for glove in left.gloves:
		check(absf(glove.x - 61.0) < NEAR, "right side of the piece: %s" % glove)
	check(left.feet.x >= 61.0 + 4.0 and left.feet.x < 61.0 + 7.0, "beside it: %s" % left.feet)
	check(left.feet.y > 45.0 and left.feet.y < 60.0, "level with it: %s" % left.feet)
	var right := _stance()
	_hold(right, Vector2(146, 50))
	_on_the_edge(right, _square(Vector2(146, 50)), "near the right end")
	check(right.feet.x <= 141.0 - 4.0, "left of the piece: %s" % right.feet)


func test_it_stands_away_from_the_other_toys() -> void:
	# The piece in the middle of the room: the ends are as far.
	var other_right := _stance(PackedVector2Array([Vector2(98, 54)]))
	_hold(other_right, Vector2(86, 50))
	check(other_right.feet.x < 81.0, "other on the right, so left: %s" % other_right.feet)
	var other_left := _stance(PackedVector2Array([Vector2(74, 54)]))
	_hold(other_left, Vector2(86, 50))
	check(other_left.feet.x > 91.0, "other on the left, so right: %s" % other_left.feet)


func test_the_side_is_kept_while_it_fits_and_changes_with_a_hop_when_not() -> void:
	var stance := _stance()
	_hold(stance, Vector2(56, 50))
	# At 130 the right end is the nearer one, but a toy still fits there: 135 + 4.4 + 4.4 < 156.
	_hold(stance, Vector2(130, 50), 30)
	check(stance.feet.x > 135.0, "still on the right: %s" % stance.feet)
	eq(stance.hopping(), false, "no hop yet")
	# At 146 the piece ends at 151: no room to its right.
	var piece := _square(Vector2(146, 50))
	stance.step(Vector2(146, 50), piece, FRAME_S)
	eq(stance.hopping(), true, "a hop")
	_on_the_edge(stance, piece, "during the hop")
	_hold(stance, Vector2(146, 50), 5)
	check(stance.hop_height() > 1.0, "in the air: %f" % stance.hop_height())
	# 0.2 s is 12 frames.
	_hold(stance, Vector2(146, 50), 8)
	eq(stance.hopping(), false, "landed after 0.2 s")
	check(stance.feet.x <= 141.0 - 4.0, "on the left now: %s" % stance.feet)


func test_it_never_covers_the_middle_of_the_piece() -> void:
	var stance := _stance()
	for x in range(22, 151, 4):
		_hold(stance, Vector2(x, 50), 20)
		check(absf(stance.feet.x - x) >= HALF, "piece at %d, toy at %s" % [x, stance.feet])
	for x in range(150, 21, -4):
		_hold(stance, Vector2(x, 50), 20)
		check(absf(stance.feet.x - x) >= HALF, "back: piece at %d, toy at %s" % [x, stance.feet])


func test_gloves_stay_on_a_turning_piece() -> void:
	var stance := _stance()
	for degrees in range(0, 181, 15):
		var turned := Transform2D(deg_to_rad(degrees), Vector2(70, 50)) * _square(Vector2.ZERO)
		stance.step(Vector2(70, 50), turned, FRAME_S)
		_on_the_edge(stance, turned, "at %d degrees" % degrees)


func test_it_lags_at_most_a_tenth_of_a_second_and_never_lets_go() -> void:
	var stance := _stance()
	_hold(stance, Vector2(40, 50))
	var at := Vector2(40, 50)
	for frame in 90:
		at.x += 48.0 * FRAME_S
		_hold(stance, at)
		# It stands 4.9 beyond the piece's side at x + 5.
		check(absf(stance.feet.x - (at.x + 9.9)) <= LAG, "frame %d: %s for %s" % [frame, stance.feet, at])
		check(absf(stance.gloves[0].x - (at.x + 5.0)) < NEAR, "frame %d: glove %s" % [frame, stance.gloves[0]])


func test_with_an_empty_hand_its_gloves_reach_the_pointer() -> void:
	var stance := _stance()
	stance.step(Vector2(60, 50), PackedVector2Array(), FRAME_S)
	for glove in stance.gloves:
		check(glove.distance_to(Vector2(60, 50)) < 2.0, "glove at the pointer: %s" % glove)
	check(absf(stance.feet.x - 60.0) >= 4.0, "beside the pointer: %s" % stance.feet)


func test_it_stays_in_the_room_and_half_its_height_over_the_top() -> void:
	# The room begins at y 13: the feet may not go over 13 + 11.5 / 2.
	var stance := _stance()
	_hold(stance, Vector2(86, 14), 30)
	check(stance.feet.y >= 18.74 and stance.feet.y < 24.0, "at the top edge: %s" % stance.feet)
	_on_the_edge(stance, _square(Vector2(86, 14)), "at the top edge")
	var bottom := _stance()
	_hold(bottom, Vector2(154, 84), 30)
	check(bottom.feet.y <= 85.0 and bottom.feet.x <= 156.0 - HALF + NEAR, "in the corner: %s" % bottom.feet)


func test_it_says_when_the_room_is_too_small() -> void:
	var stance := _stance()
	eq(stance.too_small(), false, "the board with its tray")
	stance.room = Rect2(0, 0, 8, 40)
	eq(stance.too_small(), true, "narrower than a toy")
	stance.room = Rect2(0, 0, 40, 7)
	eq(stance.too_small(), true, "7 and half a toy over it is less than a toy and its ring")
