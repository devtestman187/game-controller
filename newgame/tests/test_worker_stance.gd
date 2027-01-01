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


## The board is x 16 to 96, its middle 56; the tray is right of it. A toy keeps to the outer side of its piece, so that
## it does not stand on the picture that is being built.
func test_it_stands_toward_the_outside_of_the_board_while_it_fits() -> void:
	# Left of the middle: a piece at 40 ends at 35, and 35 - 4.9 - 4.4 is still inside the room's 16.
	var left := _stance()
	left.board = Rect2(16, 13, 80, 72)
	_hold(left, Vector2(40, 50))
	_on_the_edge(left, _square(Vector2(40, 50)), "left of the middle")
	for glove in left.gloves:
		check(absf(glove.x - 35.0) < NEAR, "left side of the piece: %s" % glove)
	check(left.feet.x <= 35.0 - 4.0 and left.feet.x > 35.0 - 7.0, "beside it: %s" % left.feet)
	check(left.feet.y > 45.0 and left.feet.y < 60.0, "level with it: %s" % left.feet)
	# Right of the middle: a piece at 70 has its toy beyond 75.
	var right := _stance()
	right.board = left.board
	_hold(right, Vector2(70, 50))
	check(right.feet.x >= 75.0 + 4.0, "right of the piece: %s" % right.feet)


func test_at_the_outer_end_of_the_room_it_takes_the_inner_side() -> void:
	# A piece at 24 starts at 19: no 8.8 of toy between it and the room's edge at 16.
	var stance := _stance()
	stance.board = Rect2(16, 13, 80, 72)
	_hold(stance, Vector2(24, 50))
	check(stance.feet.x >= 29.0 + 4.0, "right of the piece: %s" % stance.feet)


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
	# Right of the room's middle 86, so the toy takes the right side.
	_hold(stance, Vector2(96, 50))
	# At 130 the right end is near, but a toy still fits there: 135 + 4.4 + 4.4 < 156.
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
	# A board whose middle is at 30: picked up right of it, so the toy is on the right, and carried on to the right.
	stance.board = Rect2(0, 13, 60, 72)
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
	# Half a toy and 2 more, so that the piece or gap under the pointer is seen.
	check(absf(stance.feet.x - 60.0) >= HALF + 2.0, "beside the pointer: %s" % stance.feet)


func test_with_an_empty_hand_at_the_edge_of_the_room_it_still_is_beside_the_pointer() -> void:
	for x: float in [17.0, 155.0]:
		var stance := _stance()
		_hold(stance, Vector2(86, 50))
		stance.step(Vector2(x, 50), PackedVector2Array(), FRAME_S)
		for i in 20:
			stance.step(Vector2(x, 50), PackedVector2Array(), FRAME_S)
		check(absf(stance.feet.x - x) >= HALF + 2.0, "pointer at %s: toy at %s" % [x, stance.feet])


func test_it_stays_in_the_room_and_half_its_height_over_the_top() -> void:
	# The room begins at y 13: the feet may not go over 13 + 11.5 / 2.
	var stance := _stance()
	_hold(stance, Vector2(86, 14), 30)
	check(stance.feet.y >= 18.74 and stance.feet.y < 24.0, "at the top edge: %s" % stance.feet)
	_on_the_edge(stance, _square(Vector2(86, 14)), "at the top edge")
	var bottom := _stance()
	_hold(bottom, Vector2(154, 84), 30)
	check(bottom.feet.y <= 85.0 and bottom.feet.x <= 156.0 - HALF + NEAR, "in the corner: %s" % bottom.feet)


## Sent away, hopping and with its gloves on a piece; then a new round. It stands at once where its new pointer says,
## as one just made does, in the same room and off the same other toy.
func test_a_new_round_starts_it_as_one_just_made() -> void:
	var others := PackedVector2Array([Vector2(98, 54)])
	var used := _stance(others)
	used.board = Rect2(16, 13, 80, 72)
	_hold(used, Vector2(40, 50), 5)
	used.sent_to = Vector2(140, 60)
	_hold(used, Vector2(40, 50), 3)
	check(used.hopping(), "on its way")
	used.restart()
	check(not used.hopping() and not used.placed and used.gloves.is_empty(), "nothing is left of the last round")
	var made := _stance(others)
	made.board = used.board
	for stance: Stance in [used, made]:
		_hold(stance, Vector2(86, 50), 2)
	eq([used.feet, used.side, used.gloves], [made.feet, made.side, made.gloves], "stands as the new one")
	check(used.feet.x < 86.0, "left of the piece, off the other toy: %s" % used.feet)


func test_with_an_empty_hand_it_makes_room_for_another_toy_once() -> void:
	var stance := _stance()
	var none := PackedVector2Array()
	for i in 60:
		stance.step(Vector2(80, 50), none, FRAME_S)
	var first := stance.side
	stance.others = PackedVector2Array([stance.feet + Vector2(1, 1)])
	var hops := 0
	var before := stance.side
	for i in 60:
		stance.step(Vector2(80, 50), none, FRAME_S)
		hops += int(stance.side != before)
		before = stance.side
	eq([stance.side, hops], [-first, 1], "one hop to the free side")
	check(stance.feet.distance_to(stance.others[0]) >= Stance.CROWD, "clear of the other toy")
	# With somebody on both sides it stays where it is.
	stance.others.append(stance.feet)
	for i in 60:
		stance.step(Vector2(80, 50), none, FRAME_S)
	eq(stance.side, -first, "no way out, no hop")


func test_with_a_piece_it_keeps_its_side_when_another_toy_comes() -> void:
	var stance := _stance()
	_hold(stance, Vector2(80, 50), 60)
	var first := stance.side
	stance.others = PackedVector2Array([stance.feet])
	_hold(stance, Vector2(80, 50), 60)
	eq(stance.side, first, "both gloves stay on the piece")
