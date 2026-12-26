## A fixed stick against a floating one, fed as real input events at 844x390. The pad is given shape_layout's controls,
## whose numbers these are: u = 390, Grab is 132.6 wide, the travel 50.388, and the stick rests at
## x = (0 + board x 120.9) / 2 = 60.45, y = Grab's middle = 390 - 7.8 - 66.3 = 315.9. Where a round's own screen puts
## them is test_shape_fit.gd's matter.
extends "res://tests/case.gd"

const Scene := preload("res://scripts/shape/shape_scene.gd")
const Loader := preload("res://scripts/shape/shape_loader.gd")
const Layout := preload("res://scripts/shape/shape_layout.gd")
const Fit := preload("res://scripts/shape/shape_fit.gd")
const FakeFile := preload("res://tests/fake_graphics_file.gd")

const PHONE := Vector2i(844, 390)
const RADIUS := 50.388
const REST := Vector2(60.45, 315.9)
## The travel on the round's own screen, not a phone: Grab is 0.21u = 81.9 wide, 0.38 of it is 31.122.
const OWN_RADIUS := 31.122
## A saved 100%, which these numbers are for; a new player starts at 200%.
const FLOATING := '{"stick_size": 1}'
const FIXED := '{"floating_stick": false, "stick_size": 1}'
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
	_place_plain()


func _round() -> void:
	scene.start(Loader.new().parse('{"id": "t", "name": "t", "level": "easy", "pieces": [%s]}' % PIECE, "t"))


## Puts shape_layout's controls on the pad, at the round's stick size.
func _place_plain() -> void:
	var view := Vector2(PHONE)
	scene.pad.place(Layout.of(view, Rect2(Vector2.ZERO, view), scene.game.board.tuning.stick_size))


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


## 150 up is nearly three radii from the rest, still in the thumb's room, as on the direction pad.
func test_a_fixed_stick_takes_a_finger_anywhere_in_its_room() -> void:
	await _start(FIXED)
	_touch(REST + Vector2(0, -150), true)
	_near(scene.pad.read().move, Vector2.UP, "far up")


## The room ends 0.83 * 390 = 323.7 across.
func test_a_fixed_stick_takes_nothing_outside_its_room() -> void:
	await _start(FIXED)
	_lands_nowhere(Vector2(325, REST.y), "right of the room")


## Near Back (which ends at y = 55.8) and at the area's right edge the floating stick stands where the finger is.
func test_a_floating_stick_stands_where_the_finger_lands_near_back_and_the_edge() -> void:
	await _start(FLOATING)
	for at: Vector2 in [Vector2(30, 58), Vector2(112, 200), Vector2(1, 389)]:
		_touch(at, true)
		_near(scene.pad.touch.stick_center, at, "center")
		_near(scene.pad.read().move, Vector2.ZERO, "no push on landing")
		_touch(at, false)


func test_a_round_keeps_the_stick_it_started_with() -> void:
	await _start('{"stick_size": 1.5}')
	_round()
	var big := 1.5 * OWN_RADIUS
	check(absf(scene.pad.touch.stick_radius_px - big) < 0.01, "radius %s" % scene.pad.touch.stick_radius_px)
	eq(scene.pad.touch.floating, true, "floating")
	scene.tuning.stick_size = 1.0
	scene.tuning.floating_stick = false
	scene.get_viewport().size_changed.emit()
	check(absf(scene.pad.touch.stick_radius_px - big) < 0.01, "same round %s" % scene.pad.touch.stick_radius_px)
	eq(scene.pad.touch.floating, true, "same round floating")
	_round()
	check(absf(scene.pad.touch.stick_radius_px - OWN_RADIUS) < 0.01, "next round %s" % scene.pad.touch.stick_radius_px)
	eq(scene.pad.touch.floating, false, "next round floating")


## A TV draws no stick, so the size must not move its board.
func test_a_tv_is_not_changed_by_the_stick_size() -> void:
	await _start('{"stick_size": 2}', true)
	var got := scene.fit.layout
	var view := Vector2(PHONE)
	var want := Fit.of(scene.game.board.puzzle, view, Rect2(Vector2.ZERO, view), false, 1.0).layout
	eq([got.stick_size, got.board, got.tray, got.stick, got.stick_rest],
		[1.0, want.board, want.tray, want.stick, want.stick_rest], "tv layout")
