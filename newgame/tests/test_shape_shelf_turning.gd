## The shelf's marks while a piece turns and a hand passes: nothing is built anew for a turn, the outline of a piece
## that is out turns with it, and a hand going on to the next cell builds its frame and no more. Measured on the TV:
## building all marks again in each picture of a turn made 8 to 15 pictures in 100 late.
extends "res://tests/shape_big_case.gd"

const Shelf := preload("res://scripts/shape/shape_shelf.gd")
const PieceModels := preload("res://scripts/shape/shape_models.gd")

## The outline's width as a share of a cell, and how high its top lies, in field units.
const LINE_SHARE := 0.02
const LINE_TOP := 0.2
## One frame is four sides, each two triangles. A dark cell is a block with 16 points round, and at each a side and a
## rounded edge of two triangles each and one triangle of the top: 16 x 15.
const FRAME_CORNERS := 24
const DARK_CELL_CORNERS := 240
const PICTURES := 30

var _game: Match
var _view: BigView


## Four players, two a side: player 0 holds the left board's first shelf piece over the board.
func _set_up() -> void:
	var layout := layout_for(TV, 2)
	_game = new_match(layout)
	_view = view_of(_game, layout)
	var board := _game.boards[0]
	var piece := board.frames.shelf.pieces[0]
	give(_game, 0, piece)
	board.lies[piece].pos = board.frames.board_frame.get_center()
	_game.hand_of(0).pointer = board.lies[piece].pos
	_game.hand_of(2).pointer = board.frames.board_frame.get_center()
	_view.show_match(_game, 0.0)


## Every mesh and multimesh the left shelf draws with, by id.
func _resources() -> Array[int]:
	var shelf := _view.boards[0].shelf
	var out: Array[int] = []
	var nodes: Array[Node] = [shelf]
	nodes.append_array(shelf.find_children("*", "GeometryInstance3D", true, false))
	for node in nodes:
		if node is MeshInstance3D and (node as MeshInstance3D).mesh != null:
			out.append((node as MeshInstance3D).mesh.get_instance_id())
		elif node is MultiMeshInstance3D:
			var many := (node as MultiMeshInstance3D).multimesh
			if many != null:
				out.append_array([many.get_instance_id(), many.mesh.get_instance_id()])
	return out


## Adds what was not yet seen to `seen` and returns it.
func _built(seen: Dictionary[int, bool]) -> Array[int]:
	var out: Array[int] = []
	for id in _resources():
		if not seen.has(id):
			seen[id] = true
			out.append(id)
	return out


## The corners, on the field, of every outline triangle that has a size, and in `tops` their heights.
func _outline_corners(tops: Array[float] = []) -> PackedVector2Array:
	var out := PackedVector2Array()
	for node: Node in _view.boards[0].shelf.find_children("*", "MultiMeshInstance3D", true, false):
		var places: Variant = node.get("places")
		if places == null:
			continue
		var unit: PackedVector3Array = (node as MultiMeshInstance3D).multimesh.mesh.surface_get_arrays(0)[
			Mesh.ARRAY_VERTEX]
		for place: Transform3D in places:
			if is_zero_approx(place.basis.determinant()):
				continue
			for point in unit:
				var at := place * point
				out.append(Vector2(at.x, at.z))
				tops.append(at.y)
	return out


## Where the rim's corners of the held piece lie, small on its cell and turned clockwise by `angle_deg`.
func _rim_on_cell(angle_deg: float) -> PackedVector2Array:
	var board := _game.boards[0]
	var shelf := board.frames.shelf
	var piece := shelf.pieces[0]
	var size: float = Shelf.picture_scales(board.puzzle, shelf.cell)[piece]
	var out := PackedVector2Array()
	for point in PieceModels.rim_of(board.puzzle.pieces[piece].outline):
		out.append(shelf.cells[0].get_center() + (point * size).rotated(deg_to_rad(angle_deg)))
	return out


func test_thirty_pictures_of_a_turn_build_nothing() -> void:
	_set_up()
	var lie := _game.boards[0].lies[_game.boards[0].frames.shelf.pieces[0]]
	# The other hand frames a cell, so that there is a frame and a dark cell which might be built again.
	_game.hand_of(2).pointer = _game.boards[0].frames.shelf.cells[2].get_center()
	_view.show_match(_game, 0.0)
	var seen: Dictionary[int, bool] = {}
	_built(seen)
	var count := 0
	for i in PICTURES:
		lie.angle_deg += 9.0
		_view.show_match(_game, 1.0 / 60.0)
		count += _built(seen).size()
	eq(count, 0, "meshes built in %d pictures of turning" % PICTURES)


func test_the_outline_of_a_piece_that_is_out_turns_with_it() -> void:
	_set_up()
	var shelf := _game.boards[0].frames.shelf
	var lie := _game.boards[0].lies[shelf.pieces[0]]
	var wide := shelf.cell * LINE_SHARE
	for angle: float in [0.0, 30.0, 90.0, 215.0]:
		lie.angle_deg = angle
		_view.show_match(_game, 0.0)
		var tops: Array[float] = []
		var corners := _outline_corners(tops)
		var rim := _rim_on_cell(angle)
		eq(corners.size(), rim.size() * 6, "two triangles a side at %d degrees" % angle)
		if corners.is_empty():
			return
		check(tops.all(func(top: float) -> bool: return absf(top - LINE_TOP) < 0.001), "at %d: the height" % angle)
		for point in rim:
			check(_has_pair_around(corners, point), "at %d degrees no band around %s" % [angle, point])
		for point in corners:
			var off := _to_rim(point, rim)
			check(off > wide / 2.0 - 0.001 and off < wide * 1.5, "at %d degrees %s is %s off" % [angle, point, off])


func test_a_cell_filled_again_has_no_outline_and_a_wrong_piece_keeps_one() -> void:
	_set_up()
	var board := _game.boards[0]
	var shelf := board.frames.shelf
	var piece := shelf.pieces[0]
	board.lies[piece].state = Lie.State.WRONG
	_game.hand_of(0).held = -1
	_view.show_match(_game, 0.0)
	check(not _outline_corners().is_empty(), "the empty cell of a wrong piece is outlined")
	board.lies[piece].state = Lie.State.ON_SHELF
	_view.show_match(_game, 0.0)
	eq(_outline_corners().size(), 0, "and not once the piece is back")


func test_a_hand_going_on_to_the_next_cell_builds_no_outline_with_its_frame() -> void:
	_set_up()
	var cells := _game.boards[0].frames.shelf.cells
	_game.hand_of(2).pointer = cells[1].get_center()
	_view.show_match(_game, 0.0)
	var seen: Dictionary[int, bool] = {}
	_built(seen)
	_game.hand_of(2).pointer = cells[2].get_center()
	_view.show_match(_game, 0.0)
	var fresh := _built(seen)
	eq(fresh.size(), 1, "one mesh for the new cell")
	for id in fresh:
		var mesh := instance_from_id(id) as ArrayMesh
		var points: PackedVector3Array = mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
		eq(points.size(), DARK_CELL_CORNERS + FRAME_CORNERS, "and it is the one dark cell and the one frame")


## Two corners of the outline on opposite sides of this point, as a mitred band has at each corner of its line.
func _has_pair_around(corners: PackedVector2Array, point: Vector2) -> bool:
	for a in corners:
		for b in corners:
			if a.distance_to(b) > 0.001 and ((a + b) / 2.0).distance_to(point) < 0.001:
				return true
	return false


func _to_rim(point: Vector2, rim: PackedVector2Array) -> float:
	var near := INF
	for i in rim.size():
		var on := Geometry2D.get_closest_point_to_segment(point, rim[i], rim[(i + 1) % rim.size()])
		near = minf(near, point.distance_to(on))
	return near
