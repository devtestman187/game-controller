## Touch and mouse on the Shape Race screen, fed as real input events. The round has three 10 x 10 squares.
## At 844x390 the control unit is 390, so Grab is 0.34 * 390 = 132.6 px wide and the stick's travel radius is
## 0.38 * 132.6 = 50.388 px.
extends "res://tests/case.gd"

const Scene := preload("res://scripts/shape/shape_scene.gd")
const Lie := preload("res://scripts/shape/shape_lie.gd")
const Loader := preload("res://scripts/shape/shape_loader.gd")
const Layout := preload("res://scripts/shape/shape_layout.gd")
const Controls := preload("res://scripts/shape/shape_controls.gd")
const Readability := preload("res://tests/readability.gd")
const FakeFile := preload("res://tests/fake_graphics_file.gd")

const PHONE := Vector2i(844, 390)
const RADIUS := 50.388
## One step of 1/16 s: the pointer moves 48 / 16 = 3 units and a piece turns 180 / 16 = 11.25 degrees.
const STEP_S := 0.0625

var scene: Scene
var spots: Layout
var window: SubViewport


func _start(size := PHONE, safe: Variant = null) -> void:
	scene = (load("res://scenes/shape.tscn") as PackedScene).instantiate()
	scene.safe = safe
	# A saved 100%, which RADIUS is for; a new player starts at 200%.
	scene.tuning_file = FakeFile.new('{"stick_size": 1}')
	window = await mount(scene, size)
	scene.set_process(false)
	var piece := '{"id": "p%d", "shape": {"rect": [10, 10]}, "color": "sky", "at": [%d, %d]}'
	scene.start(Loader.new().parse('{"id": "t", "name": "t", "level": "easy", "pieces": [%s, %s, %s]}'
		% [piece % [0, 20, 20], piece % [1, 50, 20], piece % [2, 20, 50]], "t"))
	spots = Layout.of(Vector2(size), Rect2(Vector2.ZERO, Vector2(size)) if safe == null else safe)
	# The pad is given these controls, whose places the numbers here are; a round's own are test_shape_fit.gd's.
	scene.pad.place(spots)


## Piece 0 loose under the pointer, far from every target; the others out of reach.
func _ready_to_pick() -> void:
	for i in 3:
		var lie: Lie = scene.game.board.lies[i]
		lie.state = Lie.State.LOOSE
		lie.pos = Vector2(100, 50) if i == 0 else Vector2(140, 20 + 20 * i)
		lie.angle_deg = 0.0
	scene.game.board.pointer = Vector2(100, 50)


func _touch(index: int, at: Vector2, down: bool, canceled := false) -> void:
	var event := InputEventScreenTouch.new()
	event.index = index
	event.position = at
	event.pressed = down
	event.canceled = canceled
	scene.get_viewport().push_input(event, true)


func _drag(index: int, at: Vector2) -> void:
	var event := InputEventScreenDrag.new()
	event.index = index
	event.position = at
	scene.get_viewport().push_input(event, true)


func _tap_grab() -> void:
	_touch(5, spots.grab.get_center(), true)
	scene._process(STEP_S)
	_touch(5, spots.grab.get_center(), false)
	scene._process(STEP_S)


func _thumb() -> Vector2:
	return spots.stick.position + Vector2(spots.stick.size.x / 2.0, spots.stick.size.y * 0.6)


func _near(got: Vector2, want: Vector2, what: String) -> void:
	check(got.distance_to(want) < 0.002, "%s: got %s, want %s" % [what, got, want])


func _quiet(what: String) -> void:
	var controls := scene.pad.read()
	_near(controls.move, Vector2.ZERO, what + " stick")
	eq(controls.grab, false, what + " grab")
	eq(controls.turn_buttons, 0, what + " turn")
	eq(scene.pad.touch.stick_held(), false, what + " stick held")


func test_the_stick_appears_where_the_thumb_lands() -> void:
	await _start()
	_touch(0, _thumb(), true)
	eq(scene.pad.touch.stick_held(), true, "held")
	_near(scene.pad.touch.stick_center, _thumb(), "center")
	_near(scene.pad.read().move, Vector2.ZERO, "no push on landing")
	check(absf(scene.pad.touch.stick_radius_px - RADIUS) < 0.01, "radius %s" % scene.pad.touch.stick_radius_px)


## The phone's stick today: a round dead zone of 0.1, the rest rescaled, never over 1.
func test_the_stick_maps_like_todays() -> void:
	await _start()
	_touch(0, _thumb(), true)
	_drag(0, _thumb() + Vector2(0.099 * RADIUS, 0))
	_near(scene.pad.read().move, Vector2.ZERO, "inside the dead zone")
	# (0.55 - 0.1) / 0.9 = 0.5
	_drag(0, _thumb() + Vector2(0.55 * RADIUS, 0))
	_near(scene.pad.read().move, Vector2(0.5, 0), "half")
	_drag(0, _thumb() + Vector2(0, -RADIUS))
	_near(scene.pad.read().move, Vector2(0, -1), "full up")
	# 3, 4, 5 triangle far past the rim: the direction stays, the length is 1.
	_drag(0, _thumb() + Vector2(3, 4) * RADIUS)
	_near(scene.pad.read().move, Vector2(0.6, 0.8), "past the rim")


func test_a_second_finger_takes_the_stick_and_gives_it_back() -> void:
	await _start()
	_touch(0, _thumb(), true)
	_drag(0, _thumb() + Vector2(RADIUS, 0))
	_touch(1, _thumb() - Vector2(0, 80), true)
	_drag(1, _thumb() - Vector2(RADIUS, 80))
	_near(scene.pad.touch.stick_center, _thumb() - Vector2(0, 80), "the new one's ring")
	_near(scene.pad.read().move, Vector2(-1, 0), "the new one steers")
	_touch(1, _thumb(), false)
	eq(scene.pad.touch.stick_held(), true, "the first goes on")
	_near(scene.pad.read().move, Vector2(1, 0), "the first one's push as before")
	_near(scene.pad.touch.stick_center, _thumb(), "the first one's ring as before")
	_touch(0, _thumb(), false)
	_quiet("after the lifts")


func test_the_buttons_stay_in_the_safe_part_and_the_stick_takes_the_inset() -> void:
	var safe := Rect2(40, 0, 764, 390)
	await _start(PHONE, safe)
	_touch(0, Vector2(20, 200), true)
	eq(scene.pad.touch.stick_held(), true, "beside the notch")
	for button: Control in [scene.pad.grab, scene.pad.turn_ccw, scene.pad.turn_cw]:
		check(safe.encloses(button.get_global_rect()) and button.size.x >= 48.0,
			"%s at %s" % [button.name, button.get_global_rect()])


func test_stick_and_grab_work_at_the_same_time() -> void:
	await _start()
	_touch(0, _thumb(), true)
	_drag(0, _thumb() + Vector2(RADIUS, 0))
	_touch(1, spots.grab.get_center(), true)
	var controls := scene.pad.read()
	_near(controls.move, Vector2(1, 0), "stick")
	eq(controls.grab, true, "grab")


## Grab and the stick down, and a Turn button too: everything a finger can hold.
func _hold_all() -> void:
	_ready_to_pick()
	_tap_grab()
	_touch(0, _thumb(), true)
	_drag(0, _thumb() + Vector2(RADIUS, 0))
	_touch(1, spots.grab.get_center(), true)
	_touch(2, spots.turn_cw.get_center(), true)


func test_a_cancelled_finger_never_leaves_a_control_stuck() -> void:
	await _start()
	_hold_all()
	eq(scene.pad.touch.stick_held(), true, "held before")
	for index in 3:
		# Android reports a cancel with pressed still unset or set; both must let go.
		_touch(index, Vector2.ZERO, index == 1, true)
	_quiet("after the cancels")


func test_losing_focus_lets_every_control_go() -> void:
	await _start()
	for what: int in [Node.NOTIFICATION_APPLICATION_FOCUS_OUT, Node.NOTIFICATION_WM_WINDOW_FOCUS_OUT,
			Node.NOTIFICATION_APPLICATION_PAUSED]:
		_hold_all()
		scene.pad.notification(what)
		_quiet("after notification %d" % what)


func test_a_finger_number_used_again_lets_its_old_control_go() -> void:
	await _start()
	_touch(0, _thumb(), true)
	_drag(0, _thumb() + Vector2(RADIUS, 0))
	_touch(0, spots.grab.get_center(), true)
	var controls := scene.pad.read()
	_near(controls.move, Vector2.ZERO, "stick let go")
	eq(controls.grab, true, "grab")


func test_a_held_grab_acts_once() -> void:
	await _start()
	_ready_to_pick()
	_touch(1, spots.grab.get_center(), true)
	for i in 4:
		scene._process(STEP_S)
		eq(scene.game.board.held, 0, "still in hand at step %d" % i)


func test_a_tap_shorter_than_a_step_still_counts() -> void:
	await _start()
	_ready_to_pick()
	_touch(1, spots.grab.get_center(), true)
	_touch(1, spots.grab.get_center(), false)
	scene._process(STEP_S)
	eq(scene.game.board.held, 0, "picked up")
	eq(scene.pad.read().grab, false, "once")


func test_turn_shows_only_while_a_piece_is_held() -> void:
	await _start()
	_ready_to_pick()
	scene.show_state()
	check(not scene.pad.turn_ccw.visible and not scene.pad.turn_cw.visible, "hidden with nothing held")
	_touch(2, spots.turn_cw.get_center(), true)
	eq(scene.pad.read().turn_buttons, 0, "a hidden button does nothing")
	_touch(2, spots.turn_cw.get_center(), false)
	_tap_grab()
	check(scene.pad.turn_ccw.visible and scene.pad.turn_cw.visible, "shown while holding")


func test_a_held_turn_keeps_turning_both_ways() -> void:
	await _start()
	_ready_to_pick()
	_tap_grab()
	_touch(2, spots.turn_cw.get_center(), true)
	for i in 3:
		scene._process(STEP_S)
	# 3 * 11.25
	check(absf(scene.game.board.lies[0].angle_deg - 33.75) < 0.001, "cw %s" % scene.game.board.lies[0].angle_deg)
	_touch(2, spots.turn_cw.get_center(), false)
	_touch(2, spots.turn_ccw.get_center(), true)
	scene._process(STEP_S)
	check(absf(scene.game.board.lies[0].angle_deg - 22.5) < 0.001, "ccw %s" % scene.game.board.lies[0].angle_deg)


func test_a_drop_lets_the_turn_finger_go() -> void:
	await _start()
	_ready_to_pick()
	_tap_grab()
	_touch(2, spots.turn_cw.get_center(), true)
	_tap_grab()
	eq(scene.game.board.held, -1, "dropped")
	eq(scene.pad.read().turn_buttons, 0, "no turn after the drop")
	_tap_grab()
	eq(scene.game.board.held, 0, "picked up again")
	eq(scene.pad.read().turn_buttons, 0, "the old finger does not turn the new hold")


func _mouse(at: Vector2, down: bool, device := 0) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.position = at
	event.pressed = down
	event.device = device
	scene.get_viewport().push_input(event, true)


func _move_mouse(at: Vector2) -> void:
	var event := InputEventMouseMotion.new()
	event.position = at
	event.button_mask = MOUSE_BUTTON_MASK_LEFT
	scene.get_viewport().push_input(event, true)


func test_the_mouse_drives_the_stick_and_grab() -> void:
	await _start()
	_mouse(_thumb(), true)
	_move_mouse(_thumb() + Vector2(RADIUS, 0))
	_near(scene.pad.read().move, Vector2(1, 0), "stick")
	_mouse(_thumb(), false)
	_quiet("after the button")
	_mouse(spots.grab.get_center(), true)
	eq(scene.pad.read().grab, true, "grab")


## A phone also sends a made-up mouse event for every touch: it must not count a second time.
func test_the_mouse_made_from_a_touch_is_ignored() -> void:
	await _start()
	_mouse(spots.grab.get_center(), true, InputEvent.DEVICE_ID_EMULATION)
	_mouse(_thumb(), true, InputEvent.DEVICE_ID_EMULATION)
	_quiet("emulated mouse")


## Piece 0 is carried 8 steps of 3 units right, turned 2 steps of 11.25 degrees and dropped on open board.
func test_scripted_events_pick_up_turn_carry_and_drop() -> void:
	await _start()
	_ready_to_pick()
	scene.game.board.lies[0].pos = Vector2(40, 60)
	scene.game.board.pointer = Vector2(40, 60)
	_tap_grab()
	eq(scene.game.board.held, 0, "picked up")
	_touch(2, spots.turn_cw.get_center(), true)
	scene._process(STEP_S)
	scene._process(STEP_S)
	_touch(2, spots.turn_cw.get_center(), false)
	_touch(0, _thumb(), true)
	_drag(0, _thumb() + Vector2(RADIUS, 0))
	for i in 8:
		scene._process(STEP_S)
	_touch(0, _thumb(), false)
	_tap_grab()
	var lie: Lie = scene.game.board.lies[0]
	_near(lie.pos, Vector2(64, 60), "carried")
	check(absf(lie.angle_deg - 22.5) < 0.001, "turned %s" % lie.angle_deg)
	eq(scene.game.board.held, -1, "dropped")


func test_grab_reads_grab_or_drop_and_is_readable_at_three_sizes() -> void:
	for size: Vector2i in SIZES:
		await _start(size)
		_ready_to_pick()
		# A tablet's screen ends sooner right of this narrow picture than a phone's: the piece lies under the middle.
		scene.game.board.lies[0].pos = Vector2(56, 50)
		scene.game.board.pointer = Vector2(56, 50)
		for word: String in ["Grab", "Drop"]:
			eq(scene.pad.grab.label.text, word, "word at %s" % size)
			await settle()
			var found := Readability.check(scene, Vector2(size))
			eq(found.faults, [] as Array[String], "faults at %s with %s" % [size, word])
			eq(found.seen, 3, "the clock, Grab and Back")
			_tap_grab()
		check(scene.pad.grab.size.x >= 64.0 and scene.pad.turn_cw.size.x >= 64.0, "big at %s" % size)
		unmount()


func test_the_turn_arrows_stand_out_and_point_opposite_ways() -> void:
	await _start()
	eq([scene.pad.turn_ccw.turn, scene.pad.turn_cw.turn], [-1, 1], "arrows")
	for button: Panel in [scene.pad.turn_ccw, scene.pad.turn_cw]:
		var box := button.get_theme_stylebox("panel") as StyleBoxFlat
		# Ink on a white card is far over 4.5 : 1; both are read from the button.
		var icon: Color = button.get("icon_color")
		var back := box.bg_color if box != null else icon
		var ratio := (back.get_luminance() + 0.05) / (icon.get_luminance() + 0.05)
		check(ratio >= 4.5, "arrow contrast %.2f" % ratio)


func test_a_new_size_lets_every_control_go() -> void:
	await _start()
	_hold_all()
	window.size = Vector2i(1280, 800)
	await settle()
	_quiet("after the resize")
