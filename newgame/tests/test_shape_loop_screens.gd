## The play loop's screens for a child of 6: readable at three sizes, buttons big enough, nothing under the notch.
extends "res://tests/case.gd"

const Scene := preload("res://scripts/shape/shape_scene.gd")
const Readability := preload("res://tests/readability.gd")
const DT := 0.0625
## A finger needs 48 px.
const MIN_TOUCH_PX := 48.0


func _scene(size: Vector2i, safe: Variant = null) -> Scene:
	var scene: Scene = (load("res://scenes/shape.tscn") as PackedScene).instantiate()
	scene.safe = safe
	await mount(scene, size)
	scene.set_process(false)
	return scene


func _count(scene: Scene) -> void:
	scene.choice.buttons[0].pressed.emit()


func _end(scene: Scene, finished: bool) -> void:
	_count(scene)
	for i in 48:
		scene._process(DT)
	if scene.game == null:
		return
	if finished:
		for lie in scene.game.board.lies:
			lie.state = preload("res://scripts/shape/shape_lie.gd").State.LOCKED
	else:
		scene.game.time_left_s = DT
	scene._process(DT)
	# A finished picture has its ending before the card.
	scene.finale.skip()


func _readable(scene: Scene, size: Vector2i, texts: int, what: String) -> void:
	await settle()
	var result := Readability.check(scene, Vector2(size))
	eq(result.faults, [] as Array[String], "%s faults at %s" % [what, size])
	eq(result.seen, texts, "%s texts at %s" % [what, size])


func test_every_screen_is_readable_at_three_sizes() -> void:
	for size: Vector2i in SIZES:
		var scene := await _scene(size)
		# The title, three level words, Back and Settings.
		await _readable(scene, size, 6, "choice")
		_count(scene)
		# The number and Back.
		await _readable(scene, size, 2, "count")
		for finished: bool in [true, false]:
			_end(scene, finished)
			await _readable(scene, size, 4, "end, finished %s" % finished)
			scene.choose()
		unmount()


func _fits(control: Control, safe: Rect2, what: String) -> void:
	var box := control.get_global_rect()
	check(safe.grow(0.5).encloses(box), "%s %s outside %s" % [what, box, safe])
	check(box.size.x >= MIN_TOUCH_PX and box.size.y >= MIN_TOUCH_PX, "%s too small: %s" % [what, box.size])


func test_buttons_are_big_and_keep_out_of_the_notch() -> void:
	var views := {Vector2i(844, 390): Rect2(47, 0, 750, 369), Vector2i(1280, 800): Rect2(0, 60, 1280, 700),
		Vector2i(640, 360): Rect2(0, 0, 640, 360)}
	for size: Vector2i in views:
		var safe: Rect2 = views[size]
		var scene := await _scene(size, safe)
		await settle()
		eq(scene.choice.buttons.size(), 3, "choices")
		for button in scene.choice.buttons:
			_fits(button, safe, "choice at %s" % size)
		_end(scene, true)
		await settle()
		_fits(scene.ending.again, safe, "Again at %s" % size)
		_fits(scene.ending.back, safe, "Back at %s" % size)
		unmount()


func test_the_end_card_leaves_the_finished_picture_in_view() -> void:
	var scene := await _scene(Vector2i(844, 390))
	_end(scene, true)
	await settle()
	check(scene.ending.size.x > 0, "card placed")
	var middle := Vector2(844, 390) / 2.0
	var board_px := scene.view.camera.unproject_position(Vector3(56, 0, 49))
	check(not scene.ending.get_global_rect().has_point(board_px), "board middle %s covered" % board_px)
	check(board_px.x < middle.x + 200, "the board is left of the card")
