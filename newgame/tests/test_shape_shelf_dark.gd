## The darker cell of the shelf is built once a round and copied to every cell that is empty. Measured on the TV:
## building every darker cell again when one emptied or filled took 4.7 to 6.8 ms of a picture, copying 1.5 to 2.2 ms.
extends "res://tests/shape_big_case.gd"

const Models := preload("res://scripts/models.gd")

## A dark cell is a block with 16 points round, and at each a side and a rounded edge of two triangles each and one
## triangle of the top: 16 x 5.
const CELL_TRIANGLES := 80
const DARK := Color("#c9b08d")
## The darker cell's bottom and top over the wood, and its edge's radius and bevel.
const HEIGHTS := Vector2(0.1, 0.15)
const EDGE := Vector2(0.35, 0.1)

var _game: Match
var _view: BigView


## Every hand away, so that no frame is drawn and the shelf's mesh is the darker cells alone.
func _set_up() -> void:
	var layout := layout_for(TV, 2)
	_game = new_match(layout)
	_view = view_of(_game, layout)
	for player in 4:
		_game.hand_of(player).away = true


## Takes the left shelf's pieces of these cells out, and draws a picture.
func _empty(cells: Array[int]) -> void:
	var board := _game.boards[0]
	for cell in board.frames.shelf.cells.size():
		board.lies[board.frames.shelf.pieces[cell]].state = \
			Lie.State.LOCKED if cells.has(cell) else Lie.State.ON_SHELF
	_view.show_match(_game, 0.1)


func _points() -> PackedVector3Array:
	var mesh: Mesh = _view.boards[0].shelf.mesh
	return PackedVector3Array() if mesh == null else mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]


func test_the_dark_cell_is_built_once_a_round() -> void:
	_set_up()
	_empty([0])
	var shelf := _view.boards[0].shelf
	var first := shelf.dark_cell
	eq(first.triangles(), CELL_TRIANGLES, "one dark cell")
	var rounds: Array[Array] = [[0, 1], [1], [], [2, 3, 1]]
	for picked in rounds:
		var cells: Array[int] = []
		cells.assign(picked)
		_empty(cells)
		check(shelf.dark_cell == first, "built again for %s" % [cells])
		eq(_points().size(), cells.size() * CELL_TRIANGLES * 3, "corners for %s" % [cells])


func test_an_empty_cell_is_a_copy_of_the_one_built() -> void:
	_set_up()
	_empty([0])
	var up: Array[Vector3] = [Vector3.UP, Vector3.UP, Vector3.UP]
	# A mark on the one built is seen on every copy made after it.
	_view.boards[0].shelf.dark_cell.tri([Vector3.ZERO, Vector3.RIGHT, Vector3.BACK], DARK, up)
	_empty([0, 1, 2])
	eq(_points().size(), 3 * (CELL_TRIANGLES + 1) * 3, "three copies, each with the mark")


func test_the_copies_are_what_building_each_cell_gave() -> void:
	_set_up()
	_empty([1, 3])
	var shelf := _game.boards[0].frames.shelf
	var built := Models.Mesher.new()
	for cell: int in [1, 3]:
		var box := shelf.cells[cell]
		var middle := box.get_center()
		built.block(Vector3(middle.x, 0, middle.y), box.size, HEIGHTS, EDGE, DARK)
	_same(_view.boards[0].shelf.mesh, built.mesh(null))


func test_a_new_round_builds_its_own() -> void:
	_set_up()
	_empty([0])
	var first := _view.boards[0].shelf.dark_cell
	_game = new_match(layout_for(TV, 2))
	_empty([0])
	check(_view.boards[0].shelf.dark_cell != first, "the last round's cell")
	eq(_view.boards[0].shelf.dark_cell.triangles(), CELL_TRIANGLES, "one dark cell")


## Corner for corner: place, color and the way it faces.
func _same(got: Mesh, want: Mesh) -> void:
	if got == null:
		check(false, "no mesh")
		return
	var a := got.surface_get_arrays(0)
	var b := want.surface_get_arrays(0)
	var points: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var wanted: PackedVector3Array = b[Mesh.ARRAY_VERTEX]
	eq(points.size(), wanted.size(), "corners")
	if points.size() != wanted.size():
		return
	var normals: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
	var wanted_normals: PackedVector3Array = b[Mesh.ARRAY_NORMAL]
	var colors: PackedColorArray = a[Mesh.ARRAY_COLOR]
	var wanted_colors: PackedColorArray = b[Mesh.ARRAY_COLOR]
	var off := 0
	for i in points.size():
		off += int(points[i].distance_to(wanted[i]) > 0.0001 or normals[i].distance_to(wanted_normals[i]) > 0.001
			or colors[i] != wanted_colors[i])
	eq(off, 0, "corners that differ")
