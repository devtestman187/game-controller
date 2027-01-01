## The shelf of one board drawn (shape_shelf.gd): a wooden board with white cells, over it the frame round the cell a
## hand would take and the darker, outlined cell of a piece that is out, and the pieces small in their cells, growing
## as they are pulled out and shrinking as they go back.
extends MeshInstance3D

const Puzzle := preload("res://scripts/shape/shape_puzzle.gd")
const Shelf := preload("res://scripts/shape/shape_shelf.gd")
const Board := preload("res://scripts/shape/shape_board.gd")
const Lie := preload("res://scripts/shape/shape_lie.gd")
const Lines := preload("res://scripts/shape/shape_shelf_lines.gd")
const Shapes := preload("res://scripts/shape/shape_mark_meshes.gd")
const Models := preload("res://scripts/models.gd")
const Kit := preload("res://scripts/speed_kit.gd")

## From the cell to full size, or back.
const GROW_S := 0.2
const EMPTY := Color("#c9b08d")
## The rounded edges of the wood and of a cell, in field units: how wide, how high.
const WOOD_EDGE := Vector2(1.0, 0.3)
const CELL_EDGE := Vector2(0.35, 0.1)
const WOOD_DEPTH := 2.0
## The tops, one over the other, in field units.
const CELL_TOP := 0.1
const EMPTY_TOP := 0.15
## A frame's width as a share of a cell.
const FRAME_SHARE := 0.08

var material: Material
## The outlines on the darker cells of the pieces that are out.
var lines := Lines.new()
## One darker cell round the middle of the shelf's field, built with the round and copied to every cell that is empty.
var dark_cell := Models.Mesher.new()

## The pieces whose way from or to their cell went on in the last show_board(): they are to be settled again.
var moved := PackedInt32Array()

var _board: Board
var _time_s := 0.0
## By piece: 1 in its cell, 0 full size, between on the way; and where it was last drawn outside its cell.
var _in_cell := PackedFloat64Array()
var _outside := PackedVector3Array()
## By piece: the units per board unit of its picture in its cell, and its cell's middle.
var _scales := PackedFloat64Array()
var _homes := PackedVector3Array()
## What the mesh was last built from: by hand the cell it would take and its color, and the empty cells; and the
## board's changes() these were worked out for.
var _takes := PackedInt32Array()
var _inks := PackedColorArray()
var _empty := PackedInt32Array()
var _changes := -1


func _init() -> void:
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(lines)


## The wooden board and its white cells, which stay as they are for the whole round.
static func base_mesh(shelf: Shelf, of_material: Material) -> ArrayMesh:
	var m := Models.Mesher.new()
	_block(m, shelf.rect, Vector2(-WOOD_DEPTH, 0.0), WOOD_EDGE, Kit.WOOD)
	for cell in shelf.cells:
		_block(m, cell, Vector2(0.0, CELL_TOP), CELL_EDGE, Kit.WHITE)
	return m.mesh(of_material)


## Draws the board's shelf and says in `moved` which pieces to settle(). "inks" are the players' colors, by hand.
func show_board(board: Board, inks: PackedColorArray, time_s: float) -> void:
	moved.clear()
	visible = board.frames.shelf != null
	if not visible:
		return
	if board != _board:
		_start(board, time_s)
	var step := maxf(time_s - _time_s, 0.0) / GROW_S
	_time_s = time_s
	for piece in _in_cell.size():
		var goal := 1.0 if board.lies[piece].state == Lie.State.ON_SHELF else 0.0
		if _in_cell[piece] != goal:
			_in_cell[piece] = move_toward(_in_cell[piece], goal, step)
			moved.append(piece)
	_show_marks(board, inks)


## Takes a piece that stands where it lies, in its full size, as far to its cell as it is on the way there.
func settle(board: Board, piece: int, node: MeshInstance3D) -> void:
	# A new round's pieces stand as they lie until its shelf is shown.
	if board != _board:
		return
	var share := _in_cell[piece]
	if board.lies[piece].state == Lie.State.ON_SHELF:
		# From where it was let go to its cell.
		node.position = _outside[piece].lerp(_homes[piece], share) if share < 1.0 else _homes[piece]
	else:
		_outside[piece] = node.position
		node.position = node.position.lerp(_homes[piece], share)
	node.scale *= Vector3.ONE * lerpf(1.0, _scales[piece], share)


## What the shelf is drawn with: itself (the darker cells and the frames) and the outlines.
func parts() -> Array[GeometryInstance3D]:
	return [self, lines]


## A new round's pieces are where they are at once.
func _start(board: Board, time_s: float) -> void:
	_board = board
	_time_s = time_s
	_takes.clear()
	_empty.clear()
	_changes = -1
	mesh = null
	_scales = Shelf.picture_scales(board.puzzle, board.frames.shelf.cell)
	lines.build(board.frames.shelf, board.puzzle, _scales, material)
	# All cells of a shelf have one size.
	dark_cell = Models.Mesher.new()
	_block(dark_cell, Rect2(-board.frames.shelf.cells[0].size / 2.0, board.frames.shelf.cells[0].size),
		Vector2(CELL_TOP, EMPTY_TOP), CELL_EDGE, EMPTY)
	_in_cell.resize(board.lies.size())
	_outside.resize(board.lies.size())
	_homes.resize(board.lies.size())
	for i in board.lies.size():
		_in_cell[i] = 1.0 if board.lies[i].state == Lie.State.ON_SHELF else 0.0
		moved.append(i)
	for cell in board.frames.shelf.cells.size():
		var middle := board.frames.shelf.cells[cell].get_center()
		# Low on its cell, and as flat as it is small, so that its shadow stays close.
		_homes[board.frames.shelf.pieces[cell]] = Vector3(middle.x, CELL_TOP, middle.y)


## The darker cells and the frames are one mesh, built again only when a cell empties or fills or a hand goes to another
## cell. The outlines are only turned (shape_shelf_lines.gd), so that a turning piece builds nothing.
func _show_marks(board: Board, inks: PackedColorArray) -> void:
	var shelf := board.frames.shelf
	var differs := _look_at_cells(board)
	if inks != _inks or _takes.size() != board.hands.size():
		# A copy: the caller's own list would change along with what it is compared to.
		_inks = inks.duplicate()
		_takes.resize(board.hands.size())
		differs = true
	for hand in _takes.size():
		var cell := -1 if hand >= inks.size() or board.hands[hand].away else board.cell_for(hand)
		differs = differs or cell != _takes[hand]
		_takes[hand] = cell
	if not differs:
		return
	var m := Models.Mesher.new()
	for cell in _empty:
		var middle := shelf.cells[cell].get_center()
		m.add_shifted(dark_cell, Vector3(middle.x, 0, middle.y))
	_frame(m, shelf, _takes, inks)
	mesh = m.mesh(material) if m.triangles() > 0 else null


## Turns the outlines on the empty cells; returns whether other cells are empty than in the last picture.
func _look_at_cells(board: Board) -> bool:
	var pieces := board.frames.shelf.pieces
	var now := board.changes()
	if now == _changes:
		# Only a piece in a hand may have turned.
		for cell in _empty:
			lines.show_cell(cell, board.lies[pieces[cell]].angle_deg)
		return false
	_changes = now
	var empty := PackedInt32Array()
	for cell in pieces.size():
		var lie := board.lies[pieces[cell]]
		if lie.state == Lie.State.ON_SHELF:
			lines.show_cell(cell, Lines.HIDDEN_DEG)
		else:
			empty.append(cell)
			lines.show_cell(cell, lie.angle_deg)
	if empty == _empty:
		return false
	_empty = empty
	return true


## Frames on one cell stand one inside the other; more than two share the width of two.
static func _frame(m: Models.Mesher, shelf: Shelf, takes: PackedInt32Array, inks: PackedColorArray) -> void:
	for hand in takes.size():
		if takes[hand] < 0:
			continue
		var width := shelf.cell * FRAME_SHARE * minf(1.0, 2.0 / takes.count(takes[hand]))
		var box := shelf.cells[takes[hand]].grow(-width * takes.slice(0, hand).count(takes[hand]))
		Shapes.outline(m, PackedVector2Array([box.position, Vector2(box.end.x, box.position.y), box.end,
			Vector2(box.position.x, box.end.y)]), Vector2(width, Lines.LINE_TOP), inks[hand])


static func _block(m: Models.Mesher, box: Rect2, heights: Vector2, edge: Vector2, color: Color) -> void:
	var center := box.get_center()
	m.block(Vector3(center.x, 0, center.y), box.size, heights, edge, color)
