## The ending's calm and its safety: the fireworks stand still on the screen while the view glides home, a second
## begin() leaves the day's light whole, and the press that skips the ending does nothing else.
extends "res://tests/celebration_case.gd"

## 21 steps of 0.0625 s are 1.31 s, just past the 1.2 s from which a press skips.
const SKIP_STEPS := 21


## How often each button of the end card was pressed.
class Pressed:
	var again := 0
	var back := 0


## Counts the touches that nobody used up.
class TouchSpy:
	extends Node
	var seen := 0

	func _unhandled_input(event: InputEvent) -> void:
		if event is InputEventScreenTouch:
			seen += 1


func _count_presses(scene: Scene) -> Pressed:
	var out := Pressed.new()
	scene.ending.again_pressed.connect(func() -> void: out.again += 1)
	scene.ending.back_pressed.connect(func() -> void: out.back += 1)
	return out


## Where each burst's middle and a point one unit to its right are on the screen.
func _on_screen(scene: Scene) -> PackedVector2Array:
	var out := PackedVector2Array()
	var fireworks := scene.celebration.reveal.fireworks
	for place in fireworks.places:
		for right: float in [0.0, 1.0]:
			out.append(scene.view.camera.unproject_position(
				fireworks.global_transform * Vector3(place.x + right, place.y, 0.0)))
	return out


func test_the_fireworks_stand_still_on_the_screen_while_the_view_glides_home() -> void:
	var player := await _ending("boat")
	var scene := player.scene
	# 3.5 s: the view is closest (in by 1.4 s, home from 4.5 s on).
	player.wait(56)
	var close_size := scene.view.camera.size
	var close := _on_screen(scene)
	# 5.25 s: more than half way home, and the golden trails still hang.
	player.wait(28)
	check(scene.view.camera.size > close_size * 1.01, "the view glides: %s to %s" % [close_size, scene.view.camera.size])
	var later := _on_screen(scene)
	for i in close.size():
		check(close[i].distance_to(later[i]) < 0.5, "point %d: %s, then %s" % [i, close[i], later[i]])


func test_a_second_begin_at_dusk_keeps_the_days_light() -> void:
	var player := await _ending("boat")
	var scene := player.scene
	# 3 s: full dusk.
	player.wait(48)
	check(_light(scene) != _day, "dusk")
	scene.celebration.begin(scene.finale.done, scene.game.board.puzzle, scene.view)
	player.wait(48)
	scene.go_back()
	await settle()
	_nothing_left(scene, _day)


## A phone's round of the boat, its ending 1.31 s old.
func _on_a_phone() -> Player:
	var scene: Scene = (load("res://scenes/shape.tscn") as PackedScene).instantiate()
	scene.phone = true
	await mount(scene, Vector2i(956, 440))
	scene.set_process(false)
	var player := Player.new(scene)
	scene.pick("boat")
	player.wait(48)
	player.finish()
	player.wait(SKIP_STEPS)
	eq(scene.flow.screen, Flow.Screen.ENDING, "still in the ending")
	return player


## One finger on Again, as Godot delivers it: first the mouse event it makes from the touch, then the touch.
func _finger(scene: Scene, down: bool) -> void:
	var at := scene.ending.again.get_global_rect().get_center()
	var mouse := InputEventMouseButton.new()
	mouse.device = InputEvent.DEVICE_ID_EMULATION
	mouse.button_index = MOUSE_BUTTON_LEFT
	mouse.position = at
	mouse.pressed = down
	scene.get_viewport().push_input(mouse)
	var touch := InputEventScreenTouch.new()
	touch.position = at
	touch.pressed = down
	scene.get_viewport().push_input(touch)


func _card_untouched(scene: Scene, pressed: Pressed, what: String) -> void:
	eq(scene.flow.screen, Flow.Screen.END, what + ": the card")
	eq([pressed.again, pressed.back], [0, 0], what + ": Again, Back pressed")


func test_a_touch_where_again_will_stand_only_skips() -> void:
	var player := await _on_a_phone()
	var scene := player.scene
	var pressed := _count_presses(scene)
	_finger(scene, true)
	await settle()
	_finger(scene, false)
	_card_untouched(scene, pressed, "touch")
	_finger(scene, true)
	_finger(scene, false)
	eq([pressed.again, pressed.back], [1, 0], "a new touch presses Again")


func test_a_press_whose_touch_never_came_costs_no_later_tap() -> void:
	var player := await _on_a_phone()
	var scene := player.scene
	var pressed := _count_presses(scene)
	for down: bool in [true, false]:
		var mouse := InputEventMouseButton.new()
		mouse.device = InputEvent.DEVICE_ID_EMULATION
		mouse.button_index = MOUSE_BUTTON_LEFT
		mouse.position = scene.ending.again.get_global_rect().get_center()
		mouse.pressed = down
		scene.get_viewport().push_input(mouse)
	await settle()
	_card_untouched(scene, pressed, "no touch")
	var spy := TouchSpy.new()
	scene.add_child(spy)
	var touch := InputEventScreenTouch.new()
	touch.position = Vector2(20, 20)
	touch.pressed = true
	scene.get_viewport().push_input(touch)
	eq(spy.seen, 1, "the next finger's touch gets through")


func _ok_key(scene: Scene, down: bool, echo: bool) -> void:
	var event := InputEventKey.new()
	event.keycode = KEY_ENTER
	event.physical_keycode = KEY_ENTER
	event.pressed = down
	event.echo = echo
	scene.get_viewport().push_input(event)


func test_a_held_ok_with_its_echoes_only_skips() -> void:
	var player := await _on_a_phone()
	var scene := player.scene
	var pressed := _count_presses(scene)
	_ok_key(scene, true, false)
	await settle()
	for i in 5:
		_ok_key(scene, true, true)
		player.wait(1)
	_ok_key(scene, false, false)
	_card_untouched(scene, pressed, "held OK")
	_ok_key(scene, true, false)
	_ok_key(scene, false, false)
	eq([pressed.again, pressed.back], [1, 0], "a new OK presses Again")


func test_a_pads_button_only_skips() -> void:
	var player := await _on_a_phone()
	var scene := player.scene
	var pressed := _count_presses(scene)
	player.button(JOY_BUTTON_A, true)
	await settle()
	player.button(JOY_BUTTON_A, false)
	_card_untouched(scene, pressed, "pad")
	player.press(JOY_BUTTON_A)
	eq([pressed.again, pressed.back], [1, 0], "a new press presses Again")
