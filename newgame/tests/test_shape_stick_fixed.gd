## A fixed stick against a floating one, fed as real input events at 844x390, not zoomed: a TV-like round with
## phone off, so shape_layout places it. There u = 390, Grab is 132.6 wide, the travel 50.388, and the stick rests at
## x = (0 + board x 120.9) / 2 = 60.45, y = Grab's middle = 390 - 7.8 - 66.3 = 315.9.
extends "res://tests/case.gd"

const Scene := preload("res://scripts/shape/shape_scene.gd")
const Loader := preload("res://scripts/shape/shape_loader.gd")
const Layout := preload("res://scripts/shape/shape_layout.gd")
const FakeFile := preload("res://tests/fake_graphics_file.gd")

const PHONE := Vector2i(844, 390)
const RADIUS := 50.388
const REST := Vector2(60.45, 315.9)
const FIXED := '{"floating_stick": false}'
const PIECE := '{"id": "p", "shape": {"rect": [10, 10]}, "color": "sky", "at": [20, 20]}'

var scene: Scene


func _start(saved: String, tv := false) -> void:
	scene = (load("res://scenes/shape.tscn") as PackedScene).instantiate()
	scene.tuning_file = FakeFile.new(saved)
	scene.phone = false
	scene.tv = tv
	await mount(scene, PHONE)
	scene.set_process(false)
	_round()


func _round() -> void:
	scene.start(Loader.new().parse('{"id": "t", "name": "t", "level": "easy", "pieces": [%s]}' % PIECE, "t"))


func _touch(at: Vector2, down: bool) -> void:
	var event := InputEventScreenTouch.new()
	event.index = 0
	event.position = at
	event.pressed = down
	scene.get_viewport().push_input(event, true)


func _drag(at: Vector2) -> void:
	var event := InputEventScreenDrag.new()
	event.index = 0
	event.position = at
	scene.get_viewport().push_input(event, true)


func _near(got: Vector2, want: Vector2, what: String) -> void:
	check(got.distance_to(want) < 0.01, "%s: got %s, want %s" % [what, got, want])


func _lands_nowhere(at: Vector2, what: String) -> void:
	_touch(at, true)
	eq(scene.pad.touch.stick_held(), false, what + " held")
	_drag(at + Vector2(RADIUS, 0))
	_near(scene.pad.read().move, Vector2.ZERO, what + " push")
	_touch(at, false)


## 0.55 of the travel is (0.55 - 0.1) / 0.9 = half a push, at once and without a drag.
func test_a_fixed_stick_pushes_at_once_from_its_center() -> void:
	await _start(FIXED)
	_touch(REST + Vector2(0.55 * RADIUS, 0), true)
	_near(scene.pad.touch.stick_center, REST, "center")
	_near(scene.pad.read().move, Vector2(0.5, 0), "push on landing")
	_drag(REST + Vector2(0, -RADIUS))
	_near(scene.pad.read().move, Vector2(0, -1), "follows the finger")


func test_past_the_rim_a_fixed_push_stays_full_while_held() -> void:
	await _start(FIXED)
	_touch(REST + Vector2(RADIUS, 0), true)
	_drag(REST + Vector2(300, 0))
	eq(scene.pad.touch.stick_held(), true, "held")
	_near(scene.pad.read().move, Vector2.RIGHT, "full")
	_touch(REST + Vector2(300, 0), false)
	_near(scene.pad.read().move, Vector2.ZERO, "lifted")


## 1.5 radii are 75.582: 75 up lands, 76 up does not.
func test_a_fixed_stick_takes_a_finger_within_one_and_a_half_radii() -> void:
	await _start(FIXED)
	_touch(REST + Vector2(0, -75), true)
	_near(scene.pad.read().move, Vector2.UP, "just inside")
	_touch(REST + Vector2(0, -75), false)
	_lands_nowhere(REST + Vector2(0, -76), "just past")


## The area ends one margin left of the board, x = 113.1; 114 is within reach of the rest but outside it.
func test_a_fixed_stick_takes_nothing_outside_its_area() -> void:
	await _start(FIXED)
	_lands_nowhere(Vector2(114, REST.y), "right of the area")


## Near Back (which ends at y = 55.8) and at the area's right edge the floating stick stands where the finger is.
func test_a_floating_stick_stands_where_the_finger_lands_near_back_and_the_edge() -> void:
	await _start("")
	for at: Vector2 in [Vector2(30, 58), Vector2(112, 200), Vector2(1, 389)]:
		_touch(at, true)
		_near(scene.pad.touch.stick_center, at, "center")
		_near(scene.pad.read().move, Vector2.ZERO, "no push on landing")
		_touch(at, false)


func test_a_fixed_stick_is_drawn_in_full_and_a_resting_floating_one_faintly() -> void:
	await _start(FIXED)
	eq(scene.pad.stick_alpha(), 1.0, "fixed, resting")
	unmount()
	await _start("")
	check(absf(scene.pad.stick_alpha() - 0.45) < 0.001, "floating, resting %s" % scene.pad.stick_alpha())
	_touch(Vector2(60, 200), true)
	eq(scene.pad.stick_alpha(), 1.0, "floating, held")


func test_a_round_keeps_the_stick_it_started_with() -> void:
	await _start('{"stick_size": 1.5}')
	check(absf(scene.pad.touch.stick_radius_px - 1.5 * RADIUS) < 0.01, "radius %s" % scene.pad.touch.stick_radius_px)
	eq(scene.pad.touch.floating, true, "floating")
	scene.tuning.stick_size = 1.0
	scene.tuning.floating_stick = false
	scene.get_viewport().size_changed.emit()
	check(absf(scene.pad.touch.stick_radius_px - 1.5 * RADIUS) < 0.01, "same round %s" % scene.pad.touch.stick_radius_px)
	eq(scene.pad.touch.floating, true, "same round floating")
	_round()
	check(absf(scene.pad.touch.stick_radius_px - RADIUS) < 0.01, "next round %s" % scene.pad.touch.stick_radius_px)
	eq(scene.pad.touch.floating, false, "next round floating")


## A TV draws no stick, so the size must not move its board.
func test_a_tv_is_not_changed_by_the_stick_size() -> void:
	await _start('{"stick_size": 2}', true)
	var got := scene.fit.layout
	var want := Layout.of(Vector2(PHONE), Rect2(Vector2.ZERO, Vector2(PHONE)))
	eq([got.stick_size, got.board, got.tray, got.stick, got.stick_rest],
		[1.0, want.board, want.tray, want.stick, want.stick_rest], "tv layout")
