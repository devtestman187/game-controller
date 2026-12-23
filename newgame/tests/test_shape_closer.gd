## The camera of the ending: it comes closer to the board while the evening falls and is at the layout's own place and
## size again before the end card. Steps are 0.0625 s: 48 are 3 s, 96 are the 6 s.
extends "res://tests/celebration_case.gd"

## The plan: the whole board stands in the middle of the safe area and fills about 92 percent of it.
const FILLS := 0.92
const TOLERANCE := 0.005
## A part of the screen the board has to stand in the middle of: a notch at the left, a bar below.
const NOTCH_PX := 60.0
const BAR_PX := 20.0


## [size, x, height, z] of the camera.
static func _camera(scene: Scene) -> Array:
	var camera := scene.view.camera
	return [camera.size, camera.position.x, camera.position.y, camera.position.z]


## The camera at the layout's own place and size: a layout's px is size.y / camera.size.
static func _home(scene: Scene) -> Array:
	var view := Vector2((scene.get_viewport() as SubViewport).size)
	var layout := scene.fit.layout
	var middle := (view / 2.0 - layout.origin) / layout.px_per_unit
	# The camera holds its size in 32 bits.
	return [PackedFloat32Array([view.y / layout.px_per_unit])[0], middle.x, 100.0, middle.y]


## No firework goes past the screen, however close the view.
func _fireworks_on_the_screen(scene: Scene, what: String) -> void:
	var reveal := scene.celebration.reveal
	var box := Reveal.FIREWORKS_BOX
	var at := Vector2(reveal.fireworks.position.x, reveal.fireworks.position.y)
	var screen := Rect2(Vector2.ZERO, Vector2((scene.get_viewport() as SubViewport).size)).grow(1.0)
	for corner: Vector2 in [box.position, box.end]:
		# The stage's y is up the screen, the field's down it, both from the board's middle.
		var on := at + corner * reveal.fireworks.scale.x
		var field := Constants.BOARD.get_center() + Vector2(on.x, -on.y)
		var shown := scene.view.camera.unproject_position(Vector3(field.x, 0.0, field.y))
		check(screen.has_point(shown), "%s: a firework corner at %s" % [what, shown])


func _fills(scene: Scene, safe: Rect2, what: String) -> void:
	var view := Vector2((scene.get_viewport() as SubViewport).size)
	var camera := scene.view.camera
	var board := scene.fit.board_frame
	var px := view.y / camera.size
	var share := maxf(board.size.x * px / safe.size.x, board.size.y * px / safe.size.y)
	check(absf(share - FILLS) <= TOLERANCE, "%s: the board fills %.3f of the safe area" % [what, share])
	var at := view / 2.0 + (board.get_center() - Vector2(camera.position.x, camera.position.z)) * px
	check(at.distance_to(safe.get_center()) < 1.0, "%s: board middle at %s, safe middle %s" % [what, at, safe.get_center()])


func _on(size: Vector2i) -> Player:
	var player := await _ending("windmill")
	(player.scene.get_viewport() as SubViewport).size = size
	player.scene.safe = Rect2(NOTCH_PX, 0, size.x - NOTCH_PX, size.y - BAR_PX)
	await settle()
	player.scene._layout()
	return player


func test_the_board_stands_close_in_the_middle_of_the_safe_area() -> void:
	for size: Vector2i in [Vector2i(956, 440), Vector2i(1280, 800), Vector2i(1920, 1080)]:
		var player := await _on(size)
		var turned := player.scene.view.camera.rotation
		player.wait(48)
		_fills(player.scene, player.scene.safe, str(size))
		_fireworks_on_the_screen(player.scene, str(size))
		eq(player.scene.view.camera.rotation, turned, "nothing turns")
		unmount()


func test_the_view_is_home_to_the_last_number_before_the_card() -> void:
	var player := await _ending("windmill")
	var scene := player.scene
	var home := _home(scene)
	player.wait(48)
	check(_camera(scene) != home, "closer at 3 s: %s" % [_camera(scene)])
	# 93 steps are 5.8125 s.
	player.wait(45)
	eq(scene.flow.screen, Flow.Screen.ENDING, "no card yet")
	eq(_camera(scene), home, "home before the card")
	player.wait(3)
	eq(scene.flow.screen, Flow.Screen.END, "the card")
	eq(_camera(scene), home, "home on the card")


func test_the_view_glides_and_does_not_jump() -> void:
	var player := await _ending("windmill")
	var scene := player.scene
	var sizes: Array[float] = [scene.view.camera.size]
	for i in 95:
		player.wait(1)
		sizes.append(scene.view.camera.size)
	var whole: float = sizes[0] - sizes[48]
	check(whole > 1.0, "it comes closer: %s" % whole)
	var most := 0.0
	for i in range(1, sizes.size()):
		most = maxf(most, absf(sizes[i] - sizes[i - 1]))
	# A smooth step over 1.3 s is at most 1.5 / 1.3 of the way a second: 0.072 of it a step of 0.0625 s.
	check(most <= 0.08 * whole, "most in one step: %s of %s" % [most, whole])


func test_a_skip_brings_the_view_home_within_0_35_s_without_a_jump() -> void:
	var player := await _ending("windmill")
	var scene := player.scene
	var home := _home(scene)
	player.wait(48)
	var close := scene.view.camera.size
	_tap(scene)
	eq(scene.flow.screen, Flow.Screen.END, "the card at once")
	eq(scene.view.camera.size, close, "no jump at the tap")
	player.wait(1)
	var moved: float = (scene.view.camera.size - close) / (home[0] - close)
	check(moved > 0.0 and moved < 0.2, "one step moves %.3f of the way" % moved)
	# Seven steps of 0.05 s are 0.35 s.
	for i in 6:
		scene._process(0.05)
	eq(_camera(scene), home, "home 0.36 s after the skip")


func test_back_again_and_a_new_pick_have_todays_view() -> void:
	for way: String in ["back", "again", "pick"]:
		var player := await _ending("windmill")
		var scene := player.scene
		var home := _home(scene)
		player.wait(48)
		check(_camera(scene) != home, "%s: closer first" % way)
		if way == "back":
			scene.go_back()
		elif way == "again":
			scene._show_card()
			scene.ending.again_pressed.emit()
		else:
			scene.pick("windmill")
		await settle()
		eq(_camera(scene), _home(scene), "%s: today's view" % way)
		unmount()


func test_a_resize_in_the_ending_glides_on_to_the_new_place() -> void:
	var player := await _ending("windmill")
	var scene := player.scene
	player.wait(48)
	(scene.get_viewport() as SubViewport).size = Vector2i(956, 440)
	await settle()
	scene._layout()
	_fills(scene, Rect2(0, 0, 956, 440), "right after the resize")
	player.wait(48)
	eq(_camera(scene), _home(scene), "home on the new screen")
