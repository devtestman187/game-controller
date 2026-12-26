## The shelf drawn (shape_shelf_view.gd) on the real scene at 956 x 440: the pieces small in their cells, the cell a
## hand would take framed in the player's color, an empty cell darker, and a piece growing out in 0.2 s.
extends "res://tests/case.gd"

const Scene := preload("res://scripts/shape/shape_scene.gd")
const Loader := preload("res://scripts/shape/shape_loader.gd")
const Controls := preload("res://scripts/shape/shape_controls.gd")

## The shelf's white cells and the darker wood of an empty one, as in the pictures of the goal.
const WHITE := Color("#ffffff")
const EMPTY := Color("#c9b08d")


func _scene() -> Scene:
	var scene: Scene = (load("res://scenes/shape.tscn") as PackedScene).instantiate()
	scene.phone = true
	scene.tv = false
	await mount(scene, Vector2i(956, 440))
	scene.set_process(false)
	scene.start(Loader.new().load_puzzle("train"))
	return scene


## The box on the field of the piece as drawn.
func _box(node: MeshInstance3D) -> Rect2:
	var points: PackedVector3Array = node.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var first := node.global_transform * points[0]
	var out := Rect2(first.x, first.z, 0, 0)
	for point in points:
		var at := node.global_transform * point
		out = out.expand(Vector2(at.x, at.z))
	return out


## How many vertices of the shelf's meshes have this color inside this field rect.
func _painted(scene: Scene, color: Color, inside: Rect2) -> int:
	var count := 0
	for node: MeshInstance3D in scene.view.tray.find_children("*", "MeshInstance3D", true, false) + [scene.view.tray]:
		if node.mesh == null or not node.is_visible_in_tree():
			continue
		var arrays := node.mesh.surface_get_arrays(0)
		var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var colors: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
		for i in points.size():
			var c := colors[i]
			if Vector3(c.r - color.r, c.g - color.g, c.b - color.b).length() < 0.02 \
					and inside.has_point(Vector2(points[i].x, points[i].z)):
				count += 1
	return count


func _step(scene: Scene, seconds: float, grab: bool) -> void:
	var controls := Controls.new()
	controls.grab = grab
	scene.game.step(seconds, controls)
	scene.time_s += seconds
	scene.show_state()


func test_every_piece_lies_small_inside_its_own_white_cell() -> void:
	var scene: Scene = await _scene()
	var shelf := scene.fit.shelf
	for cell in shelf.cells.size():
		var piece := scene.view.pieces[shelf.pieces[cell]]
		var box := _box(piece)
		check(shelf.cells[cell].grow(0.01).encloses(box), "piece of cell %d: %s in %s" % [cell, box, shelf.cells[cell]])
		check(box.size.x > 0.2 * shelf.cell, "cell %d: too small to see, %s" % [cell, box.size])
		check(_painted(scene, WHITE, shelf.cells[cell].grow(0.01)) > 0, "cell %d is not white" % cell)


func test_the_cell_a_hand_would_take_is_framed_in_the_players_color() -> void:
	var scene: Scene = await _scene()
	var shelf := scene.fit.shelf
	var ink := scene.player_look.ink()
	eq(_painted(scene, ink, shelf.rect), 0, "no frame with the pointer on the board")
	scene.game.board.pointer = shelf.cells[2].get_center()
	scene.show_state()
	check(_painted(scene, ink, shelf.cells[2].grow(shelf.cell * 0.1)) > 0, "frame round cell 2")
	eq(_painted(scene, ink, shelf.cells[5]), 0, "and round no other")
	scene.game.phase = scene.game.Phase.TIME_UP
	scene.show_state()
	eq(_painted(scene, ink, shelf.rect), 0, "no frame once the round is over")


func test_a_pulled_piece_grows_in_a_fifth_of_a_second_and_leaves_its_cell_darker() -> void:
	var scene: Scene = await _scene()
	var shelf := scene.fit.shelf
	var piece := scene.view.pieces[shelf.pieces[0]]
	var small := _box(piece).size.x
	eq(_painted(scene, EMPTY, shelf.cells[0]), 0, "no empty cell yet")
	scene.game.board.pointer = shelf.cells[0].get_center()
	_step(scene, 0.001, true)
	eq(scene.game.board.held, shelf.pieces[0], "taken")
	check(_box(piece).size.x < small * 1.2, "no jump: %s from %s" % [_box(piece).size.x, small])
	_step(scene, 0.1, true)
	var half := _box(piece).size.x
	_step(scene, 0.15, true)
	var full := _box(piece).size.x
	check(half > small * 1.1 and half < full * 0.95, "on the way: %s, %s, %s" % [small, half, full])
	check(_painted(scene, EMPTY, shelf.cells[0].grow(0.01)) > 0, "cell 0 is darker")


func test_a_piece_put_back_shrinks_into_its_cell() -> void:
	var scene: Scene = await _scene()
	var shelf := scene.fit.shelf
	var piece := scene.view.pieces[shelf.pieces[0]]
	var small := _box(piece).size.x
	scene.game.board.pointer = shelf.cells[0].get_center()
	_step(scene, 0.001, true)
	for i in 3:
		_step(scene, 0.1, false)
	_step(scene, 0.001, true)
	eq(scene.game.board.held, -1, "let go over the shelf")
	check(_box(piece).size.x > small * 1.2, "still large at once: %s" % _box(piece).size.x)
	_step(scene, 0.25, false)
	check(absf(_box(piece).size.x - small) < 0.01, "small again: %s, %s" % [_box(piece).size.x, small])
