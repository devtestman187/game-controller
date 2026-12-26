## The stick keeps hold of the thumb: the newest finger has it, a floating ring follows, and there is more room to
## land. Real input events at 844x390, where u = 390, the travel is R = 50.388, a fixed stick rests at
## (60.45, 315.9), the stick's column ends at x = 113.1 and the board starts at (120.9, 77.477).
## The landing room reaches 0.83u = 323.7 across and starts 0.19u = 74.1 down. These are shape_layout's controls, which
## the pad is given; only a "phone" round keeps its own screen's.
extends "res://tests/case.gd"

const Scene := preload("res://scripts/shape/shape_scene.gd")
const Loader := preload("res://scripts/shape/shape_loader.gd")
const Layout := preload("res://scripts/shape/shape_layout.gd")
const FakeFile := preload("res://tests/fake_graphics_file.gd")

const PHONE := Vector2i(844, 390)
const TABLET := Vector2i(1280, 800)
const RADIUS := 50.388
const REST := Vector2(60.45, 315.9)
## Where a floating thumb lands in these tests.
const AT := Vector2(100, 250)
## A saved 100%, which these numbers are for; a new player starts at 200%.
const FLOATING := '{"stick_size": 1}'
const FIXED := '{"floating_stick": false, "stick_size": 1}'
const PIECE := '{"id": "p", "shape": {"rect": [10, 10]}, "color": "sky", "at": [20, 20]}'
## A lean of 40 / R = 0.793839 is a push of (0.793839 - 0.1) / 0.9 = 0.770932.
const PUSH_40 := Vector2(0.770932, 0)
## 44 / R = 0.873224 is (0.873224 - 0.1) / 0.9 = 0.859137.
const PUSH_44 := Vector2(0.859137, 0)
## Two places more than a radius from AT and from each other.
const FAR := Vector2(100, 130)
const FAR_RIGHT := Vector2(250, 250)

var scene: Scene


func _start(saved: String, safe: Variant = null, size := PHONE, phone := false) -> void:
	scene = (load("res://scenes/shape.tscn") as PackedScene).instantiate()
	scene.tuning_file = FakeFile.new(saved)
	scene.phone = phone
	scene.tv = false
	scene.safe = safe
	await mount(scene, size)
	scene.set_process(false)
	scene.start(Loader.new().parse('{"id": "t", "name": "t", "level": "easy", "pieces": [%s]}' % PIECE, "t"))
	if not phone:
		var part: Rect2 = Rect2(Vector2.ZERO, Vector2(size)) if safe == null else safe
		scene.pad.place(Layout.of(Vector2(size), part, scene.game.board.tuning.stick_size))


func _touch(finger: int, at: Vector2, down: bool, canceled := false) -> void:
	var event := InputEventScreenTouch.new()
	event.index = finger
	event.position = at
	event.pressed = down
	event.canceled = canceled
	scene.get_viewport().push_input(event, true)


func _drag(finger: int, at: Vector2) -> void:
	var event := InputEventScreenDrag.new()
	event.index = finger
	event.position = at
	scene.get_viewport().push_input(event, true)


func _near(got: Vector2, want: Vector2, what: String) -> void:
	check(got.distance_to(want) < 0.001, "%s: got %s, want %s" % [what, got, want])


func _push(want: Vector2, what: String) -> void:
	_near(scene.pad.read().move, want, what)


func _takes(at: Vector2, want: bool, what: String) -> void:
	_touch(0, at, true)
	eq(scene.pad.touch.stick_held(), want, what)
	_touch(0, at, false)


## The new contact arrives before the old one lifts.
func _roll(from: Vector2, what: String) -> void:
	_drag(0, from + Vector2(40, 0))
	_push(PUSH_40, what + " before")
	_touch(1, from + Vector2(44, 0), true)
	_near(scene.pad.touch.stick_center, from, what + " center")
	_push(PUSH_44, what + " both down")
	_touch(0, from + Vector2(40, 0), false)
	_push(PUSH_44, what + " old lifted")
	_drag(1, from + Vector2(RADIUS, 0))
	_push(Vector2.RIGHT, what + " the new one steers")


func test_a_rolling_thumb_keeps_a_floating_stick() -> void:
	await _start(FLOATING)
	_touch(0, AT, true)
	_roll(AT, "floating")


func test_a_rolling_thumb_keeps_a_fixed_stick() -> void:
	await _start(FIXED)
	_touch(0, REST, true)
	_roll(REST, "fixed")


## 100 up is more than one radius from the old finger: a new place, not a roll. Its ring shows once it pushes.
func test_a_second_finger_far_off_takes_the_stick_with_its_own_ring_once_it_pushes() -> void:
	await _start(FLOATING)
	_touch(0, AT, true)
	_drag(0, AT + Vector2(40, 0))
	_touch(1, AT + Vector2(40, -100), true)
	_stick(PUSH_40, AT, "still waiting")
	_drag(1, AT + Vector2(40, -100 - RADIUS))
	_stick(Vector2.UP, AT + Vector2(40, -100), "the new one steers")


## The push and the place of the ring that is drawn.
func _stick(push: Vector2, ring: Vector2, what: String) -> void:
	_push(push, what)
	_near(scene.pad.touch.stick_center, ring, what + " ring")


func test_a_far_finger_that_only_rests_changes_nothing_under_a_still_thumb() -> void:
	await _start(FLOATING)
	_touch(0, AT, true)
	_touch(1, FAR, true)
	_stick(Vector2.ZERO, AT, "both down")
	_touch(1, FAR, false)
	_stick(Vector2.ZERO, AT, "the far one lifted")


func test_a_far_finger_that_only_rests_changes_nothing_under_a_pushing_thumb() -> void:
	await _start(FLOATING)
	_touch(0, AT, true)
	_drag(0, AT + Vector2(40, 0))
	_touch(1, FAR, true)
	_stick(PUSH_40, AT, "both down")
	_drag(1, FAR)
	_stick(PUSH_40, AT, "resting")
	_touch(1, FAR, false)
	_stick(PUSH_40, AT, "the far one lifted")


## A creep of 0.3R is under the takeover lean of 0.35R. 0.37R is a push of (0.37 - 0.1) / 0.9 = 0.3.
func test_a_far_finger_takes_the_stick_past_the_takeover_lean_and_keeps_it() -> void:
	await _start(FLOATING)
	_touch(0, AT, true)
	_drag(0, AT + Vector2(40, 0))
	_touch(1, FAR, true)
	_drag(1, FAR - Vector2(0, 0.3 * RADIUS))
	_stick(PUSH_40, AT, "a creep")
	_drag(1, FAR - Vector2(0, 0.37 * RADIUS))
	_stick(Vector2(0, -0.3), FAR, "past it, by its whole lean")
	_drag(1, FAR)
	_stick(Vector2.ZERO, FAR, "back at its middle")
	_drag(0, AT + Vector2(40, 0))
	_stick(Vector2.ZERO, FAR, "the older does not steer")
	_touch(1, FAR, false)
	_stick(PUSH_40, AT, "the older again")


## The newest waiting finger is first in line.
func test_a_waiting_finger_has_the_stick_at_once_when_the_holder_lifts() -> void:
	await _start(FLOATING)
	_touch(0, AT, true)
	_drag(0, AT + Vector2(40, 0))
	_touch(1, FAR, true)
	_touch(2, FAR_RIGHT, true)
	_touch(0, AT, false)
	_stick(Vector2.ZERO, FAR_RIGHT, "the newest waiting")
	eq(scene.pad.touch.stick_held(), true, "held")
	_touch(2, FAR_RIGHT, false)
	_stick(Vector2.ZERO, FAR, "the other waiting")


func test_a_cancelled_finger_drops_its_ring() -> void:
	await _start(FLOATING)
	_touch(0, AT, true)
	_drag(0, AT + Vector2(40, 0))
	_touch(1, FAR, true)
	_touch(1, FAR, false, true)
	_stick(PUSH_40, AT, "a waiting one cancelled")
	_touch(1, FAR, true)
	_drag(1, FAR - Vector2(0, RADIUS))
	_touch(1, FAR, false, true)
	_stick(PUSH_40, AT, "the holder cancelled")


## 0.55R is a push of 0.5. A ring kept from the first press, 30 lower, would give a full push.
func test_the_same_number_pressing_again_drops_its_ring() -> void:
	await _start(FLOATING)
	_touch(0, AT, true)
	_drag(0, AT + Vector2(40, 0))
	_touch(1, FAR, true)
	_touch(1, FAR - Vector2(0, 30), true)
	_stick(PUSH_40, AT, "waiting again")
	_drag(1, FAR - Vector2(0, 30 + 0.55 * RADIUS))
	_stick(Vector2(0, -0.5), FAR - Vector2(0, 30), "from its new ring")


func test_two_fingers_on_a_fixed_stick_steer_by_its_resting_ring() -> void:
	await _start(FIXED)
	_touch(0, REST + Vector2(RADIUS, 0), true)
	_touch(1, REST - Vector2(0, 100), true)
	_stick(Vector2.UP, REST, "the newer at once")
	_drag(1, REST)
	_stick(Vector2.ZERO, REST, "at the middle")
	_touch(1, REST, false)
	_stick(Vector2.RIGHT, REST, "the older")


## One at AT pushing right, then two far off that push up and right in turn, each 0.5 from its own ring.
func _three_fingers() -> void:
	await _start(FLOATING)
	_touch(0, AT, true)
	_drag(0, AT + Vector2(40, 0))
	_touch(1, FAR, true)
	_drag(1, FAR - Vector2(0, 0.55 * RADIUS))
	_touch(2, FAR_RIGHT, true)
	_drag(2, FAR_RIGHT + Vector2(0.55 * RADIUS, 0))


func test_three_floating_fingers_lifted_newest_first() -> void:
	await _three_fingers()
	_stick(Vector2(0.5, 0), FAR_RIGHT, "the third has it")
	_touch(2, AT, false)
	_stick(Vector2(0, -0.5), FAR, "the second from its ring")
	_touch(1, AT, false)
	_stick(PUSH_40, AT, "the first from its ring")
	_touch(0, AT, false)
	_push(Vector2.ZERO, "all lifted")
	eq(scene.pad.touch.stick_held(), false, "held")


func test_three_floating_fingers_lifted_oldest_first() -> void:
	await _three_fingers()
	_touch(0, AT, false)
	_stick(Vector2(0.5, 0), FAR_RIGHT, "the third keeps it")
	_touch(1, AT, false)
	_stick(Vector2(0.5, 0), FAR_RIGHT, "still the third")
	_touch(2, AT, false)
	_push(Vector2.ZERO, "all lifted")
	eq(scene.pad.touch.stick_held(), false, "held")


func test_a_roll_shares_the_ring_while_a_far_finger_waits() -> void:
	await _start(FLOATING)
	_touch(0, AT, true)
	_drag(0, AT + Vector2(40, 0))
	_touch(1, FAR, true)
	_touch(2, AT + Vector2(44, 0), true)
	_stick(PUSH_44, AT, "the roll has it")
	_drag(0, AT - Vector2(100, 0))
	_stick(PUSH_44, AT, "the older does not pull the ring")
	_touch(0, AT, false)
	_stick(PUSH_44, AT, "old lifted")
	_drag(2, AT + Vector2(RADIUS, 0))
	_stick(Vector2.RIGHT, AT, "the new one steers")


## A palm makes contacts close together: 20 apart, well inside one radius.
func test_two_far_contacts_side_by_side_change_nothing_while_they_rest() -> void:
	await _start(FLOATING)
	_touch(0, AT, true)
	_drag(0, AT + Vector2(40, 0))
	for order: Array in [[1, 2], [2, 1]]:
		var what := "lifted %s" % [order]
		_touch(1, FAR, true)
		_touch(2, FAR + Vector2(20, 0), true)
		_stick(PUSH_40, AT, what + ", both down")
		_drag(1, FAR)
		_drag(2, FAR + Vector2(20, 0))
		_stick(PUSH_40, AT, what + ", resting")
		for finger: int in order:
			_touch(finger, FAR, false)
			_stick(PUSH_40, AT, what + ", one gone %d" % finger)


func test_the_second_of_two_far_contacts_steers_from_its_own_ring_once_it_pushes() -> void:
	await _start(FLOATING)
	_touch(0, AT, true)
	_drag(0, AT + Vector2(40, 0))
	_touch(1, FAR, true)
	_touch(2, FAR + Vector2(20, 0), true)
	_stick(PUSH_40, AT, "both waiting")
	_drag(2, FAR + Vector2(20, -0.55 * RADIUS))
	_stick(Vector2(0, -0.5), FAR + Vector2(20, 0), "the second pushes")


## One thumb, two contacts 10 apart. Both go 150 right, which pulls the newer's ring to 150 + 10 - R = 109.612, then
## back until the newer leans 0.55R, a push of 0.5. The older is then 17.7134 right of that ring:
## (17.7134 / R - 0.1) / 0.9 = 0.279489, the 10 between the contacts short of 0.5.
func test_a_thumbs_other_contact_goes_on_from_the_ring_the_lifted_one_left() -> void:
	await _start(FLOATING)
	_touch(0, AT, true)
	_touch(1, AT + Vector2(10, 0), true)
	_drag(0, AT + Vector2(150, 0))
	_drag(1, AT + Vector2(160, 0))
	var ring := AT + Vector2(160 - RADIUS, 0)
	_drag(0, ring + Vector2(0.55 * RADIUS - 10, 0))
	_drag(1, ring + Vector2(0.55 * RADIUS, 0))
	_stick(Vector2(0.5, 0), ring, "both down")
	_touch(1, AT, false)
	_stick(Vector2(0.279489, 0), ring, "the newer lifted")


## The newer one drags the shared thumb's ring 150 right and lifts; the older never moved.
func test_the_older_keeps_its_own_ring_after_a_sharing_finger_pulled_away() -> void:
	await _start(FLOATING)
	_touch(0, AT, true)
	_touch(1, AT + Vector2(10, 0), true)
	_drag(1, AT + Vector2(150, 0))
	_stick(Vector2.RIGHT, AT + Vector2(150 - RADIUS, 0), "the newer pulls")
	_touch(1, AT, false)
	_stick(Vector2.ZERO, AT, "the older")


func test_the_older_finger_goes_on_from_where_it_is_when_the_newer_lifts() -> void:
	await _start(FIXED)
	_touch(0, REST + Vector2(RADIUS, 0), true)
	_touch(1, REST + Vector2(0, -RADIUS), true)
	_push(Vector2.UP, "the newer has it")
	_drag(0, REST + Vector2(0, RADIUS))
	_push(Vector2.UP, "the older does not steer")
	_touch(1, REST, false)
	_push(Vector2.DOWN, "the older, at its new place")
	eq(scene.pad.touch.stick_held(), true, "held")
	_touch(0, REST, false)
	_push(Vector2.ZERO, "all lifted")


func test_three_fingers_leave_in_any_order() -> void:
	await _start(FIXED)
	_touch(0, REST + Vector2(RADIUS, 0), true)
	_touch(1, REST + Vector2(0, -RADIUS), true)
	_touch(2, REST + Vector2(-RADIUS, 0), true)
	_push(Vector2.LEFT, "the third has it")
	_touch(1, REST, false)
	_push(Vector2.LEFT, "the middle one leaving changes nothing")
	_touch(2, REST, false)
	_push(Vector2.RIGHT, "the first again")


func test_a_cancelled_newest_finger_hands_back_to_the_older() -> void:
	await _start(FIXED)
	_touch(0, REST + Vector2(RADIUS, 0), true)
	_touch(1, REST + Vector2(0, -RADIUS), true)
	_touch(1, Vector2.ZERO, false, true)
	_push(Vector2.RIGHT, "the older")
	_touch(0, Vector2.ZERO, false, true)
	_push(Vector2.ZERO, "both gone")
	eq(scene.pad.touch.stick_held(), false, "held")


## The finger ends 150 right of the landing, so the ring is pulled to 150 - R. Going back, the push is none at
## 0.9R of travel and turns left past 1.1R = 55.43.
func test_a_floating_ring_follows_the_thumb_past_its_rim() -> void:
	await _start(FLOATING)
	_touch(0, AT, true)
	_drag(0, AT + Vector2(150, 0))
	_near(scene.pad.touch.stick_center, AT + Vector2(150 - RADIUS, 0), "center pulled along")
	_push(Vector2.RIGHT, "full")
	_drag(0, AT + Vector2(150 - 0.9 * RADIUS, 0))
	_push(Vector2.ZERO, "back at the middle")
	_drag(0, AT + Vector2(150 - 56.4, 0))
	check(scene.pad.read().move.x < 0.0, "56.4 of travel back: got %s" % scene.pad.read().move)


func test_a_fixed_ring_never_moves() -> void:
	await _start(FIXED)
	_touch(0, REST, true)
	_drag(0, REST + Vector2(150, 0))
	_near(scene.pad.touch.stick_center, REST, "center")
	_drag(0, REST + Vector2(56.4, 0))
	_push(Vector2.RIGHT, "still right of the ring")


## The safe part leaves 47 px at the left and 21 px at the bottom.
func test_a_phone_thumb_may_land_outside_the_column() -> void:
	for saved: String in [FLOATING, FIXED]:
		await _start(saved, Rect2(47, 0, 750, 369))
		_takes(Vector2(20, 200), true, "left inset " + saved)
		_takes(Vector2(100, 385), true, "below the safe part " + saved)
		_takes(Vector2(250, 200), true, "over the board " + saved)
		_takes(Vector2(322, 75), true, "the room's corner " + saved)
		_takes(Vector2(325, 200), false, "right of the room " + saved)
		_takes(Vector2(250, 73), false, "above the room " + saved)
		unmount()


func test_a_zoomed_phone_has_the_same_room() -> void:
	await _start(FLOATING,null, PHONE, true)
	_takes(Vector2(322, 200), true, "over the board")
	_takes(Vector2(325, 200), false, "right of the room")


## 1280x800: the band starts at Grab's top, y = 800 - 40 - 11.829 - 124.209 = 623.96 with this safe part.
func test_a_tablet_room_reaches_the_view_left_and_bottom_edges_only() -> void:
	await _start(FLOATING,Rect2(40, 0, 1200, 760), TABLET)
	_takes(Vector2(20, 700), true, "left of the safe part")
	_takes(Vector2(300, 790), true, "below the safe part")
	_takes(Vector2(20, 500), false, "above the band")


## No screen that keeps its controls beside the field is this narrow today, so the layout's rule is asked directly.
## With Turn left at x = 267.9 the room ends one margin (7.8) short of it, at 260.1; from 74.1 down it is 315.9 high.
func test_the_room_stays_left_of_turn_on_a_narrow_screen() -> void:
	var layout := Layout.new()
	layout.turn_ccw = Rect2(267.9, 165.75, 68.25, 68.25)
	layout.place_landing(Vector2(PHONE), 390.0)
	_near(layout.landing.position, Vector2(0, 74.1), "from")
	_near(layout.landing.size, Vector2(260.1, 315.9), "size")


func test_back_grab_and_turn_still_win() -> void:
	await _start(FLOATING)
	scene.pad.touch.set_holding(true)
	var spots := scene.fit.layout
	_takes(spots.back.get_center(), false, "Back")
	_takes(spots.grab.get_center(), false, "Grab")
	_takes(spots.turn_cw.get_center(), false, "Turn right")
	_takes(spots.turn_ccw.get_center(), false, "Turn left")


func test_a_finger_that_began_on_grab_never_becomes_the_stick() -> void:
	await _start(FLOATING)
	_touch(1, scene.fit.layout.grab.get_center(), true)
	_drag(1, AT)
	eq(scene.pad.touch.stick_held(), false, "held")
	_touch(0, AT, true)
	_drag(0, AT + Vector2(RADIUS, 0))
	_drag(1, AT - Vector2(RADIUS, 0))
	_touch(0, AT, false)
	eq(scene.pad.touch.stick_held(), false, "not handed to the Grab finger")
	_push(Vector2.ZERO, "no push")


func _alpha(fill: float, line: float, what: String) -> void:
	var got := Vector2(scene.pad.stick_alpha(true), scene.pad.stick_alpha(false))
	check(got.distance_to(Vector2(fill, line)) < 0.001, "%s: fill and line %s, want %s %s" % [what, got, fill, line])


## See-through everywhere: fill 0.35, edge and knob 0.6. A floating stick nobody touches is 0.8 of those, 0.28 and
## 0.48. A fixed one, held or not, and a held floating one are the same, over the board or off it.
func test_a_fixed_stick_is_see_through_at_rest_and_held() -> void:
	await _start(FIXED)
	_alpha(0.35, 0.6, "fixed, resting")
	_touch(0, REST, true)
	_alpha(0.35, 0.6, "fixed, held")


func test_a_floating_stick_is_fainter_until_it_is_held() -> void:
	await _start(FLOATING)
	_alpha(0.28, 0.48, "floating, resting")
	_touch(0, AT, true)
	_alpha(0.35, 0.6, "floating, held in the column")
	_drag(0, scene.fit.layout.board.get_center())
	_alpha(0.35, 0.6, "floating, held over the board")
	_touch(0, AT, false)
	_alpha(0.28, 0.48, "floating, let go")


## The edge is 3 percent of the ring's radius, and never under 3 px: 0.03 x 200 = 6, and 0.03 x 20 = 0.6 raised to 3.
func test_the_edge_grows_with_the_ring_and_never_goes_under_three_px() -> void:
	await _start(FIXED)
	var big := scene.pad.edge_px(200.0)
	check(absf(big - 6.0) < 0.001, "big ring: got %s, want 6" % big)
	var tiny := scene.pad.edge_px(20.0)
	check(absf(tiny - 3.0) < 0.001, "tiny ring: got %s, want 3" % tiny)


## An untouched floating stick keeps a visible edge: 0.6 x 0.8 = 0.48, which is at least 0.45 of full strength.
func test_an_untouched_floating_stick_has_a_visible_edge() -> void:
	await _start(FLOATING)
	var edge := scene.pad.stick_alpha(false)
	check(edge >= 0.45, "untouched edge alpha: got %s, want at least 0.45" % edge)
