## The stick keeps hold of the thumb: the newest finger has it, a floating ring follows, and there is more room to
## land. Real input events at 844x390, where u = 390, the travel is R = 50.388, a fixed stick rests at
## (60.45, 315.9), the stick's column ends at x = 113.1 and the board starts at (120.9, 77.477).
## The landing room reaches 0.83u = 323.7 across and starts 0.19u = 74.1 down.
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
const FIXED := '{"floating_stick": false}'
const PIECE := '{"id": "p", "shape": {"rect": [10, 10]}, "color": "sky", "at": [20, 20]}'
## A lean of 40 / R = 0.793839 is a push of (0.793839 - 0.1) / 0.9 = 0.770932.
const PUSH_40 := Vector2(0.770932, 0)
## 44 / R = 0.873224 is (0.873224 - 0.1) / 0.9 = 0.859137.
const PUSH_44 := Vector2(0.859137, 0)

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
	await _start("")
	_touch(0, AT, true)
	_roll(AT, "floating")


func test_a_rolling_thumb_keeps_a_fixed_stick() -> void:
	await _start(FIXED)
	_touch(0, REST, true)
	_roll(REST, "fixed")


## 100 up is more than one radius from the old finger: a new place, not a roll.
func test_a_second_finger_far_off_puts_a_floating_ring_where_it_lands() -> void:
	await _start("")
	_touch(0, AT, true)
	_drag(0, AT + Vector2(40, 0))
	_touch(1, AT + Vector2(40, -100), true)
	_near(scene.pad.touch.stick_center, AT + Vector2(40, -100), "center")
	_push(Vector2.ZERO, "at its middle")
	_drag(1, AT + Vector2(40, -100 - RADIUS))
	_push(Vector2.UP, "the new one steers")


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
	await _start("")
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
	for saved: String in ["", FIXED]:
		await _start(saved, Rect2(47, 0, 750, 369))
		_takes(Vector2(20, 200), true, "left inset " + saved)
		_takes(Vector2(100, 385), true, "below the safe part " + saved)
		_takes(Vector2(250, 200), true, "over the board " + saved)
		_takes(Vector2(322, 75), true, "the room's corner " + saved)
		_takes(Vector2(325, 200), false, "right of the room " + saved)
		_takes(Vector2(250, 73), false, "above the room " + saved)
		unmount()


func test_a_zoomed_phone_has_the_same_room() -> void:
	await _start("", null, PHONE, true)
	_takes(Vector2(322, 200), true, "over the board")
	_takes(Vector2(325, 200), false, "right of the room")


## 1280x800: the band starts at Grab's top, y = 800 - 40 - 11.829 - 124.209 = 623.96 with this safe part.
func test_a_tablet_room_reaches_the_view_left_and_bottom_edges_only() -> void:
	await _start("", Rect2(40, 0, 1200, 760), TABLET)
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
	await _start("")
	scene.pad.touch.set_holding(true)
	var spots := scene.fit.layout
	_takes(spots.back.get_center(), false, "Back")
	_takes(spots.grab.get_center(), false, "Grab")
	_takes(spots.turn_cw.get_center(), false, "Turn right")
	_takes(spots.turn_ccw.get_center(), false, "Turn left")


func test_a_finger_that_began_on_grab_never_becomes_the_stick() -> void:
	await _start("")
	_touch(1, scene.fit.layout.grab.get_center(), true)
	_drag(1, AT)
	eq(scene.pad.touch.stick_held(), false, "held")
	_touch(0, AT, true)
	_drag(0, AT + Vector2(RADIUS, 0))
	_drag(1, AT - Vector2(RADIUS, 0))
	_touch(0, AT, false)
	eq(scene.pad.touch.stick_held(), false, "not handed to the Grab finger")
	_push(Vector2.ZERO, "no push")


func _alpha(want: float, what: String) -> void:
	check(absf(scene.pad.stick_alpha() - want) < 0.001, "%s: got %s, want %s" % [what, scene.pad.stick_alpha(), want])


## A held stick whose middle lies on the board is drawn see-through, at 0.35 (spec: over the board).
func test_a_held_stick_over_the_board_is_see_through() -> void:
	await _start("")
	var middle := scene.fit.layout.board.get_center()
	_touch(0, middle, true)
	eq(scene.pad.touch.stick_held(), true, "held")
	_alpha(0.35, "over the board")
	_touch(0, middle, false)


## The board's top left corner is at x = 120.9 (the header's 844 x 390 layout). With the ring's middle on the board's
## top edge, the nearest point is that corner, so the ring overlaps while its middle is less than R = 50.388 from it,
## that is from 120.9 - 50.388 = 70.512 on. A middle at 70.4 is 50.5 away (1.0); at 70.6 it is 50.3 away (0.35).
## A pulled ring's middle is R behind the finger, so the finger is at 120.788 and at 120.988.
func test_a_pulled_stick_turns_see_through_at_the_board_edge() -> void:
	await _start("")
	var board := scene.fit.layout.board
	check(absf(board.position.x - 120.9) < 0.01, "board edge: got %s" % board.position.x)
	var top := board.position.y
	_touch(0, Vector2(20, top), true)
	_alpha(1.0, "far off in the column")
	_drag(0, Vector2(120.788, top))
	_near(scene.pad.touch.stick_center, Vector2(70.4, top), "just short")
	_alpha(1.0, "just short of the edge")
	_drag(0, Vector2(120.988, top))
	_near(scene.pad.touch.stick_center, Vector2(70.6, top), "just past")
	_alpha(0.35, "just past the edge")
	_drag(0, Vector2(20, top))
	_alpha(1.0, "backed out of it")
	_touch(0, Vector2(20, top), false)


## The tray takes no landing, so the thumb pulls the ring there: its middle is R behind the finger, inside the tray.
func test_a_pulled_stick_over_the_tray_is_see_through() -> void:
	await _start("")
	_touch(0, Vector2(20, scene.fit.layout.board.position.y), true)
	_drag(0, scene.fit.layout.tray.get_center())
	_alpha(0.35, "pulled onto the tray")
	_touch(0, scene.fit.layout.tray.get_center(), false)


## At rest the ring is in the column, off the board and the tray, so it keeps today's alpha: 0.45 for a floating
## stick nobody touches, 1.0 for a fixed one, at stick sizes 1.0 and 2.0.
func test_a_resting_stick_keeps_its_alpha_at_sizes_one_and_two() -> void:
	for pair: Array in [["", 0.45], [FIXED, 1.0], ['{"stick_size": 2}', 0.45],
			['{"floating_stick": false, "stick_size": 2}', 1.0]]:
		var saved: String = pair[0]
		var want: float = pair[1]
		await _start(saved)
		_alpha(want, "at rest " + saved)
		unmount()
