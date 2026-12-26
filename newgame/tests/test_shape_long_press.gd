## A finger down for half a second. The engine's iOS view then sends a second press for the same finger, marked as a
## long press, unless the finger made a quick move before. It is no new touch: the finger never left the screen.
## Real input events at 844x390, where the stick's travel is R = 50.388.
extends "res://tests/case.gd"

const Scene := preload("res://scripts/shape/shape_scene.gd")
const Loader := preload("res://scripts/shape/shape_loader.gd")
const Finale := preload("res://scripts/shape/shape_finale.gd")
const Layout := preload("res://scripts/shape/shape_layout.gd")
const Touch := preload("res://scripts/shape/shape_touch.gd")
const FakeFile := preload("res://tests/fake_graphics_file.gd")

const PHONE := Vector2i(844, 390)
const FLOATING := '{"stick_size": 1}'
const FIXED := '{"floating_stick": false, "stick_size": 1}'
const PIECE := '{"id": "p", "shape": {"rect": [10, 10]}, "color": "sky", "at": [20, 20]}'
const AT := Vector2(100, 250)
## Where a fixed stick rests.
const REST := Vector2(60.45, 315.9)
const LEAN := Vector2(40, 0)
## A lean of 40 / R = 0.793839 is a push of (0.793839 - 0.1) / 0.9 = 0.770932.
const PUSH_40 := Vector2(0.770932, 0)

var scene: Scene


func _start(saved: String) -> void:
	scene = (load("res://scenes/shape.tscn") as PackedScene).instantiate()
	scene.tuning_file = FakeFile.new(saved)
	scene.phone = false
	scene.tv = false
	scene.safe = null
	await mount(scene, PHONE)
	scene.set_process(false)
	scene.start(Loader.new().parse('{"id": "t", "name": "t", "level": "easy", "pieces": [%s]}' % PIECE, "t"))
	# shape_layout's controls, whose places the numbers here are.
	scene.pad.place(Layout.of(Vector2(PHONE), Rect2(Vector2.ZERO, Vector2(PHONE)),
		scene.game.board.tuning.stick_size))


func _press(at: Vector2, long := false) -> InputEventScreenTouch:
	var event := InputEventScreenTouch.new()
	event.position = at
	event.pressed = true
	event.long_press = long
	return event


func _send(event: InputEvent) -> void:
	scene.get_viewport().push_input(event, true)


func _drag(at: Vector2) -> void:
	var event := InputEventScreenDrag.new()
	event.position = at
	_send(event)


func _stick(push: Vector2, ring: Vector2, what: String) -> void:
	var got := scene.pad.read().move
	check(got.distance_to(push) < 0.001, "%s push: got %s, want %s" % [what, got, push])
	var center := scene.pad.touch.stick_center
	check(center.distance_to(ring) < 0.001, "%s ring: got %s, want %s" % [what, center, ring])


## The owner's video: the ring jumped under the thumb and the push went to zero, half a second into the touch.
func test_a_long_press_keeps_a_floating_ring_and_its_push() -> void:
	await _start(FLOATING)
	_send(_press(AT))
	_drag(AT + LEAN)
	_stick(PUSH_40, AT, "before")
	_send(_press(AT + LEAN, true))
	_stick(PUSH_40, AT, "after")
	_drag(AT - LEAN)
	_stick(-PUSH_40, AT, "steering on")


## The long press carries the finger's newest place, and no drag is sent for it.
func test_a_long_press_moves_the_stick_to_where_the_finger_is() -> void:
	await _start(FLOATING)
	_send(_press(AT))
	_send(_press(AT + LEAN, true))
	_stick(PUSH_40, AT, "moved")


func test_a_long_press_keeps_a_fixed_stick() -> void:
	await _start(FIXED)
	_send(_press(REST))
	_drag(REST + LEAN)
	_send(_press(REST + LEAN, true))
	_stick(PUSH_40, REST, "fixed")


func test_a_long_press_on_grab_keeps_it_down_and_is_no_second_tap() -> void:
	await _start(FLOATING)
	var at := scene.pad.grab.get_global_rect().get_center()
	_send(_press(at))
	check(scene.pad.read().grab, "down")
	_send(_press(at, true))
	check(scene.pad.read().grab, "still down")
	var lift := _press(at)
	lift.pressed = false
	_send(_press(at, true))
	_send(lift)
	check(not scene.pad.read().grab, "lifted, with no tap left over")


## A finger that was let go because the screen changed has to land again.
func test_a_long_press_presses_nothing_after_all_were_let_go() -> void:
	await _start(FLOATING)
	_send(_press(AT))
	scene.pad.touch.release_all()
	_send(_press(AT, true))
	check(not scene.pad.touch.stick_held(), "the stick")
	var grab := scene.pad.grab.get_global_rect().get_center()
	_send(_press(grab, true))
	check(not scene.pad.touch.is_down(Touch.Role.GRAB), "grab")


func test_a_long_press_does_not_skip_the_ending() -> void:
	check(Finale._skips(_press(AT)), "a tap does")
	check(not Finale._skips(_press(AT, true)), "a finger still down does not")
