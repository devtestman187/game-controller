## The controls lie over the picture and its shelf, on the round's own screen (no other layout is put on the pad): a
## press on Grab where it covers a cell is Grab's alone, the character still takes the piece in every covered cell,
## and the controls are drawn over the toy, the pieces and the shelf. 956 x 440 with insets 62, 62 and 21, the train.
extends "res://tests/case.gd"

const Scene := preload("res://scripts/shape/shape_scene.gd")
const Loader := preload("res://scripts/shape/shape_loader.gd")
const Lie := preload("res://scripts/shape/shape_lie.gd")

const VIEW := Vector2i(956, 440)
const SAFE := Rect2(62, 0, 832, 419)
const STEP_S := 0.0625
## Where on the stick's side of the screen the walking thumb lands, as shares of the stick's room.
const THUMB := Vector2(0.5, 0.6)
const STICK_FINGER := 0
const GRAB_FINGER := 1
## More steps than a walk across the screen takes.
const MOST_STEPS := 200
## Field units.
const THERE := 0.05

var scene: Scene


func _start() -> void:
	scene = (load("res://scenes/shape.tscn") as PackedScene).instantiate()
	scene.safe = SAFE
	scene.phone = true
	scene.tv = false
	await mount(scene, VIEW)
	scene.set_process(false)
	scene.start(Loader.new().load_puzzle("train"))


func _touch(index: int, at: Vector2, down: bool) -> void:
	var event := InputEventScreenTouch.new()
	event.index = index
	event.position = at
	event.pressed = down
	scene.get_viewport().push_input(event, true)


## The cells that the round's own Grab lies over: cell -> the middle of the covered part, on the screen.
func _covered() -> Dictionary[int, Vector2]:
	var layout := scene.fit.layout
	var out: Dictionary[int, Vector2] = {}
	for cell in scene.fit.shelf.cells.size():
		var box := scene.fit.shelf.cells[cell]
		var part := Rect2(layout.at_field(box.position), box.size * layout.px_per_unit).intersection(layout.grab)
		if part.has_area():
			out[cell] = part.get_center()
	return out


## Pushes the stick, by real drags, until the pointer is at this place of the screen.
func _walk(to: Vector2) -> void:
	var layout := scene.fit.layout
	var want := (to - layout.origin) / layout.px_per_unit
	var thumb := layout.stick.position + layout.stick.size * THUMB
	var most := scene.game.board.tuning.stick_speed_per_s * STEP_S
	_touch(STICK_FINGER, thumb, true)
	for i in MOST_STEPS:
		var away := want - scene.game.board.pointer
		if away.length() < THERE:
			break
		# The stick's dead zone is 0.1 of its travel; the rest is rescaled.
		var lean := away.normalized() * (0.1 + 0.9 * minf(away.length() / most, 1.0))
		var drag := InputEventScreenDrag.new()
		drag.index = STICK_FINGER
		drag.position = thumb + lean * scene.pad.touch.stick_radius_px
		scene.get_viewport().push_input(drag, true)
		scene._process(STEP_S)
	_touch(STICK_FINGER, thumb, false)
	check(scene.game.board.pointer.distance_to(want) < THERE,
		"the character walks to %s: at %s, want %s" % [to, scene.game.board.pointer, want])


func _tap(at: Vector2) -> void:
	_touch(GRAB_FINGER, at, true)
	scene._process(STEP_S)
	_touch(GRAB_FINGER, at, false)
	scene._process(STEP_S)


func test_a_press_on_grab_over_a_cell_is_grab_s_alone() -> void:
	await _start()
	var covered := _covered()
	check(not covered.is_empty(), "Grab lies over a cell")
	for cell: int in covered:
		var pointer := scene.game.board.pointer
		_touch(GRAB_FINGER, covered[cell], true)
		var controls := scene.pad.read()
		eq(controls.grab, true, "cell %d: Grab" % cell)
		eq(controls.move, Vector2.ZERO, "cell %d: no push" % cell)
		eq(controls.turn_buttons, 0, "cell %d: no turn" % cell)
		eq(scene.pad.touch.stick_held(), false, "cell %d: no stick" % cell)
		scene._process(STEP_S)
		# The character stands on the picture: the finger on the cell takes nothing out of it and moves nobody.
		eq(scene.game.board.held, -1, "cell %d: nothing taken by the finger" % cell)
		eq(scene.game.board.pointer, pointer, "cell %d: nobody moved" % cell)
		_touch(GRAB_FINGER, covered[cell], false)
		scene._process(STEP_S)


func test_the_character_takes_the_piece_in_every_cell_under_grab() -> void:
	await _start()
	var covered := _covered()
	check(not covered.is_empty(), "Grab lies over a cell")
	for cell: int in covered:
		var piece := scene.fit.shelf.pieces[cell]
		_walk(covered[cell])
		_tap(covered[cell])
		eq(scene.game.board.held, piece, "cell %d: its piece in hand" % cell)
		# Let go over the shelf it is back in its cell, for the next walk with an empty hand.
		_tap(covered[cell])
		eq(scene.game.board.lies[piece].state, Lie.State.ON_SHELF, "cell %d: back on the shelf" % cell)


## Godot draws every 2D item over the whole 3D world, so the controls are 2D and what they lie over is 3D, with no 2D
## item of its own that could come up over them.
func test_the_controls_are_drawn_over_the_toy_the_pieces_and_the_shelf() -> void:
	await _start()
	_tap(scene.fit.layout.grab.get_center())
	for control: Node in [scene.pad, scene.pad.grab, scene.pad.turn_ccw, scene.pad.turn_cw, scene.clock,
			scene.back]:
		check(control is CanvasItem, "%s is 2D" % control.name)
	var under: Array[Node] = [scene.marks.toy, scene.view.shelf]
	under.append_array(scene.view.pieces)
	for node in under:
		var drawn := node.find_children("*", "VisualInstance3D", true, false)
		check(node is VisualInstance3D or not drawn.is_empty(), "%s is drawn in 3D" % node.name)
	for world: Node in [scene.view, scene.marks]:
		for type: String in ["CanvasItem", "CanvasLayer"]:
			eq(world.find_children("*", type, true, false).size(), 0, "%s under %s" % [type, world.name])
