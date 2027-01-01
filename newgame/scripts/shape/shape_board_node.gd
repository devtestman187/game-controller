## The board, tray or shelf, and pieces of one board as a node in field units, without camera, light or environment:
## playing alone (shape_view.gd) and the big screen's match (shape_big_view.gd) both draw a board with it.
extends Node3D

const Puzzle := preload("res://scripts/shape/shape_puzzle.gd")
const Models := preload("res://scripts/shape/shape_models.gd")
const Constants := preload("res://scripts/shape/shape_constants.gd")
const Board := preload("res://scripts/shape/shape_board.gd")
const Lie := preload("res://scripts/shape/shape_lie.gd")
const Frames := preload("res://scripts/shape/shape_frames.gd")
const Kit := preload("res://scripts/speed_kit.gd")
const WrongLook := preload("res://scripts/shape/shape_wrong_look.gd")
const ShelfView := preload("res://scripts/shape/shape_shelf_view.gd")
const Step := preload("res://scripts/town/town_step.gd")
const Same := preload("res://scripts/shape/shape_board_node.gd")

## A later piece of the picture lies this much higher, so that it is seen over an earlier one.
const LAYER_STEP := 0.15
## The piece in hand: this much higher, so that its shadow moves away from it, and a little bigger.
const HELD_LIFT := 6.0
const HELD_SIZE := 1.08
## The flat shadow of a piece in hand: how dark, how flat its piece's mesh is pressed, and how far it lies over the
## pieces.
const SHADE_INK := Color(0, 0, 0, 0.22)
const SHADE_FLAT := 0.02
const SHADE_OVER := 0.05

var board := MeshInstance3D.new()
var tray := MeshInstance3D.new()
## The shelf's marks and its small pieces; on the tray's plate, so that they are hidden with it.
var shelf := ShelfView.new()
var pieces: Array[MeshInstance3D] = []
## By piece: the flat shadow of a piece in hand, aside of it.
var shades: Array[MeshInstance3D] = []

var _kit: Kit
## The board whose pieces stand here, and its changes() when they were last all stood; none once one stands elsewhere.
var _stood: Board
var _stood_changes := -1
## By piece: where it lies, and how large it is there.
var _places: Array[Transform3D] = []
var _sizes := PackedFloat64Array()
## By piece: how far it has changed for lying wrong, as it was last painted (shape_wrong_look.gd).
var _gone := PackedFloat64Array()
## The board with its target lines and without.
var _lined: ArrayMesh
var _plain: ArrayMesh
## The lines alone, and their color on the way while they fade; the node over the plain board is there only then.
var _lines: ArrayMesh
var _ink: StandardMaterial3D
var _shade: StandardMaterial3D
var _fading: MeshInstance3D


## Boards that share a kit share their material.
func _init(kit: Kit = null) -> void:
	_kit = Kit.new() if kit == null else kit
	_ink = _kit.material.duplicate()
	_shade = _kit.material.duplicate()
	_shade.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_shade.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_shade.albedo_color = SHADE_INK
	for plate: MeshInstance3D in [board, tray]:
		plate.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(plate)
	shelf.material = _kit.material
	tray.add_child(shelf)


## Builds the puzzle's board and pieces; the pieces stand on their targets until they are placed elsewhere.
func show_puzzle(puzzle: Puzzle, frames: Frames = null) -> void:
	for step in steps(puzzle, frames):
		step.run.call()


## The same building, split: the board, the tray and each piece by itself. "twins" are further nodes of the same
## puzzle and frames, which get the same meshes. The pieces' nodes are there at once, without their meshes.
func steps(puzzle: Puzzle, frames: Frames = null, twins: Array[Same] = []) -> Array[Step]:
	var parts := Frames.new() if frames == null else frames
	var all: Array[Same] = [self]
	all.append_array(twins)
	for node in all:
		node._empty_pieces(puzzle.pieces.size())
	var out: Array[Step] = [
		Step.new("board", func() -> void: _build_board(all, puzzle, parts)),
		Step.new("tray", func() -> void: _build_tray(all, parts))]
	for i in puzzle.pieces.size():
		out.append(Step.new("piece%d" % i, func() -> void: _build_piece(all, puzzle, i)))
	return out


## Stands the pieces where the board has them: all when one came to lie otherwise, else only those in a hand. Placed
## pieces keep the picture's order; the others lie over them, the one put down last on top; the one in hand is lifted
## over all. One that has lain wrong for a while turns see-through and reddish, and after the play no more.
func show_lies(board_state: Board, playing: bool = true) -> void:
	_stand_lies(board_state)
	for i in board_state.lies.size():
		var gone := WrongLook.gone(board_state.lies[i]) if playing else 0.0
		if gone != _gone[i]:
			_gone[i] = gone
			WrongLook.paint(pieces[i], gone)


func _stand_lies(board_state: Board) -> void:
	var now := board_state.changes()
	if board_state != _stood or now != _stood_changes:
		_stood = board_state
		_stood_changes = now
		_stand_all(board_state.lies)
		return
	for i in board_state.lies.size():
		var lie := board_state.lies[i]
		if lie.state == Lie.State.HELD:
			_places[i] = _place_of(lie.pos, lie.angle_deg, held_height(pieces.size()))
			_stand(i)


## The piece in hand as its toy lifts it, after show_lies(): this much bigger, and its shadow, in place of the sun's,
## this far aside and over every piece that lies. No offset, no shadow yet.
func lift(index: int, size: float, offset: Vector2) -> void:
	if size != _sizes[index]:
		_sizes[index] = size
		_stand(index)
	pieces[index].cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var shade := shades[index]
	shade.visible = offset != Vector2.ZERO
	shade.mesh = pieces[index].mesh
	var high := lying_top(pieces.size()) + SHADE_OVER
	# The shade is its piece's child, so that it goes where the piece goes from view, and as small into its cell.
	var full := Transform3D(_places[index].basis.scaled_local(Vector3(size, 1.0, size)), _places[index].origin)
	shade.transform = full.affine_inverse() * Transform3D(full.basis * Basis.from_scale(Vector3(1.0, SHADE_FLAT, 1.0)),
		world_at(Vector2(full.origin.x, full.origin.z) + offset, high))


## The shelf: its marks, and its pieces small in their cells. Nothing without a shelf.
func show_shelf(board_state: Board, inks: PackedColorArray, time_s: float) -> void:
	shelf.show_board(board_state, inks, time_s)
	for i in shelf.moved:
		_stand(i)


func _stand_all(lies: Array[Lie]) -> void:
	# Sorted once: going through all pieces again for every piece showed in the TV's time.
	var layers := PackedInt64Array()
	for lie in lies:
		layers.append(lie.layer)
	layers.sort()
	for i in lies.size():
		var lie := lies[i]
		var height := i * LAYER_STEP
		_sizes[i] = 1.0
		if lie.state == Lie.State.HELD:
			height = held_height(lies.size())
			_sizes[i] = HELD_SIZE
		elif lie.state != Lie.State.LOCKED:
			# The rank, not the layer itself: layers grow with every drop.
			height = (lies.size() + layers.bsearch(lie.layer)) * LAYER_STEP
		_places[i] = _place_of(lie.pos, lie.angle_deg, height)
		_stand(i)
		pieces[i].cast_shadow = WrongLook.shadow(_gone[i])
		shades[i].visible = false


## The one place that puts a piece's node where it is seen: where the piece lies, as large as it is there, and from
## there as far to its cell as the shelf has it.
func _stand(index: int) -> void:
	var piece := pieces[index]
	piece.transform = _places[index]
	piece.scale = Vector3(_sizes[index], 1.0, _sizes[index])
	if _stood != null:
		shelf.settle(_stood, index, piece)


## Over the top of every piece that lies, in full size.
static func lying_top(count: int) -> float:
	return 2 * count * LAYER_STEP + Models.PIECE_HEIGHT


## The base of the piece in hand, over every piece that lies.
static func held_height(count: int) -> float:
	return 2 * count * LAYER_STEP + HELD_LIFT


## The board's target lines, shown or left out. Both boards are built with the puzzle, so this builds nothing.
func show_lines(shown: bool) -> void:
	board.mesh = _lined if shown else _plain
	if _fading != null:
		remove_child(_fading)
		_fading.queue_free()
		_fading = null


## gone 0 is the board with its lines, 1 without. In between the lines lie over the plain board as one mesh more, their
## color on the way to the board's. It is the board's own kind of material, so nothing new is compiled.
func fade_lines(gone: float) -> void:
	if gone <= 0.0 or gone >= 1.0:
		show_lines(gone <= 0.0)
		return
	board.mesh = _plain
	if _fading == null:
		_fading = MeshInstance3D.new()
		_fading.mesh = _lines
		_fading.material_override = _ink
		_fading.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(_fading)
	_ink.albedo_color = Kit.INK.lerp(Kit.CREAM, gone)


## at is a field point and the angle is clockwise on screen, as the rules count it.
func place_piece(index: int, at: Vector2, angle_deg: float, height: float = -1.0) -> void:
	# It stands elsewhere than its board has it: the next show_lies() stands all anew.
	_stood = null
	_sizes[index] = 1.0
	_places[index] = _place_of(at, angle_deg, index * LAYER_STEP if height < 0 else height)
	_stand(index)


static func _place_of(at: Vector2, angle_deg: float, height: float) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, -deg_to_rad(angle_deg)), world_at(at, height))


static func world_at(field: Vector2, height: float = 0.0) -> Vector3:
	return Vector3(field.x, height, field.y)


func _empty_pieces(count: int) -> void:
	for old in pieces:
		old.queue_free()
	pieces.clear()
	shades.clear()
	_stood = null
	_places.resize(count)
	_sizes.resize(count)
	_sizes.fill(1.0)
	_gone.resize(count)
	_gone.fill(0.0)
	for i in count:
		pieces.append(_kit.instance(null, "Piece%d" % i, true, self))
		shades.append(_kit.instance(null, "Shade", false, pieces[i]))
		shades[i].material_override = _shade
		shades[i].visible = false


func _build_board(all: Array[Same], puzzle: Puzzle, frames: Frames) -> void:
	var lined := Models.board_mesh(puzzle, _kit.material, Kit.CREAM, frames.board_frame,
		frames.line_width)
	var plain := Models.plate_mesh(_kit.material, Kit.CREAM, frames.board_frame)
	var lines := Models.lines_mesh(puzzle, _kit.material, frames.line_width)
	for node in all:
		node._lined = lined
		node._plain = plain
		node._lines = lines
		node.show_lines(true)


func _build_tray(all: Array[Same], frames: Frames) -> void:
	var mesh := Models.tray_mesh(_kit.material, frames.tray_frame) if frames.shelf == null else \
		ShelfView.base_mesh(frames.shelf, _kit.material)
	for node in all:
		node.tray.mesh = mesh


func _build_piece(all: Array[Same], puzzle: Puzzle, index: int) -> void:
	var piece := puzzle.pieces[index]
	var mesh := Models.piece_mesh(piece, _kit.material)
	for node in all:
		node.pieces[index].mesh = mesh
		node.place_piece(index, Constants.BOARD.position + piece.target, piece.target_angle_deg)
