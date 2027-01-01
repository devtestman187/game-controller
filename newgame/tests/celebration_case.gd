## What the tests of the ending in the game share: a scene brought to a finished picture, and what has to be true of
## the board in the ending and after it.
extends "res://tests/case.gd"

const Scene := preload("res://scripts/shape/shape_scene.gd")
const Flow := preload("res://scripts/shape/shape_flow.gd")
const Constants := preload("res://scripts/shape/shape_constants.gd")
const Reveal := preload("res://scripts/shape/shape_reveal.gd")
const Player := preload("res://tests/shape_player.gd")

const Spy := preload("res://tests/press_spy.gd")

var _reached := 0
## The light and the lined board as the last scene was dealt.
var _day: Array = []
var _lined: Mesh


func _playing(puzzle_id: String, loader := Callable()) -> Player:
	var scene: Scene = (load("res://scenes/shape.tscn") as PackedScene).instantiate()
	await mount(scene, Vector2i(1280, 800))
	scene.set_process(false)
	scene.celebration.job.loader = loader
	var player := Player.new(scene)
	scene.pick(puzzle_id)
	player.wait(48)
	eq(scene.flow.screen, Flow.Screen.PLAY, "playing")
	_day = _light(scene)
	_lined = scene.view.board.mesh
	return player


## The picture is finished and the ending has just begun; the model is built by now.
func _ending(puzzle_id: String) -> Player:
	var player := await _playing(puzzle_id)
	for i in 600:
		if player.scene.celebration.job.ready_data() != null or puzzle_id != "windmill":
			break
		OS.delay_msec(10)
	player.finish()
	eq(player.scene.flow.screen, Flow.Screen.ENDING, "in the ending")
	return player


static func _light(scene: Scene) -> Array:
	var sun := scene.view.sun_light()
	var around := scene.view.surroundings()
	return [sun.light_color, sun.light_energy, around.ambient_light_color, around.ambient_light_energy,
		around.background_color]


func _tap(scene: Scene) -> void:
	var spy := Spy.new()
	scene.get_parent().add_child(spy)
	for down: bool in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.position = Vector2(40, 400)
		event.pressed = down
		scene.get_viewport().push_input(event)
	_reached = spy.reached
	spy.free()


func _no_flat_piece(scene: Scene, what: String) -> void:
	var flat := scene.view.pieces.filter(func(node: MeshInstance3D) -> bool: return node.visible)
	eq(flat.size(), 0, what + ": flat pieces")


func _nothing_left(scene: Scene, day: Array) -> void:
	check(scene.celebration.reveal == null, "no reveal")
	# The shelf's outlines are a multimesh too, and are there all the round.
	var outlines: Node = scene.view.shelf.lines
	eq(scene.find_children("*", "MultiMeshInstance3D", true, false).filter(
		func(node: Node3D) -> bool: return node != outlines and not scene.celebration.warm.has(node) \
			and not scene.celebration.warm.has(node.get_parent()) \
			and not scene.marks.is_ancestor_of(node)).size(), 0, "no fireworks left")
	eq(_light(scene), day, "the day's light to the last number")
	check(not scene.celebration.job.working(), "the task is joined")


## No burst goes past the screen at the view as it is: left, right and top of each, 1.07 x its reach.
func _fireworks_on_the_screen(scene: Scene, what: String) -> void:
	var reveal := scene.celebration.reveal
	if reveal == null:
		check(false, what + ": no reveal")
		return
	var screen := Rect2(Vector2.ZERO, Vector2((scene.get_viewport() as SubViewport).size)).grow(1.0)
	var middle := Constants.BOARD.get_center()
	for place in reveal.fireworks.places:
		for way: Vector2 in [Vector2(-1.07, 0), Vector2(1.07, 0), Vector2(0, 1.07)]:
			# The stage's y is up the screen, the field's down it, both from the board's middle.
			var on := Vector2(place.x, place.y) + way * place.w
			var shown := scene.view.camera.unproject_position(Vector3(middle.x + on.x, 0.0, middle.y - on.y))
			check(screen.has_point(shown), "%s: a firework at %s" % [what, shown])
