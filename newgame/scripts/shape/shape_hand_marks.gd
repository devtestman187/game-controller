## The signs on one board of a match. Each hand has its own: the outline of the piece it holds in its player's color,
## the fitting sign and the lit target; two hands on one board can have one each. The wrong pieces are marked for all.
## Everything is built with the puzzle and only moved and shown afterwards; the wrong outlines alone are built again,
## and only when a wrong piece comes or goes.
extends Node3D

const Puzzle := preload("res://scripts/shape/shape_puzzle.gd")
const Board := preload("res://scripts/shape/shape_board.gd")
const Lie := preload("res://scripts/shape/shape_lie.gd")
const Hand := preload("res://scripts/shape/shape_hand.gd")
const BoardNode := preload("res://scripts/shape/shape_board_node.gd")
const Marks := preload("res://scripts/shape/shape_marks.gd")
const Shapes := preload("res://scripts/shape/shape_mark_meshes.gd")
const PieceModels := preload("res://scripts/shape/shape_models.gd")
const Models := preload("res://scripts/models.gd")
const Step := preload("res://scripts/town/town_step.gd")
const Same := preload("res://scripts/shape/shape_hand_marks.gd")

## The outline of a held piece lies this far outside its rim, so that the fitting sign on the rim leaves it free.
const HELD_OUT := 1.4
## Its dark edge and the color on it.
const HELD_EDGE := 1.7
const HELD_BAND := 0.9


## The meshes of one puzzle's signs; boards of one match share them.
class Meshes:
	var ready: Array[ArrayMesh] = []
	var held: Array[ArrayMesh] = []
	var hint: Array[ArrayMesh] = []


## By hand: the fitting sign, the lit target and the outline of the piece in hand.
var ready_signs: Array[MeshInstance3D] = []
var lit: Array[MeshInstance3D] = []
var outlines: Array[MeshInstance3D] = []
## One mesh for every wrong piece's outline, and one draw for all badges of a kind.
var wrong := MeshInstance3D.new()
var crosses := MultiMeshInstance3D.new()
var checks := MultiMeshInstance3D.new()
## By piece: the outline it had when it last lay wrong. Worked out again only when it lies somewhere else.
var wrong_parts: Dictionary[int, Models.Mesher] = {}

## By piece: the place (x, y) and angle (z) its outline was worked out for.
var _wrong_at: Dictionary[int, Vector3] = {}
## The pieces marked wrong with their places and angles, the board and its changes() they were found at, and where the
## toys stood when their badges were last placed.
var _wrong := PackedInt32Array()
var _wrong_places := PackedVector3Array()
var _board: Board
var _changes := -1
var _covered: Array[Rect2] = []
var _meshes := Meshes.new()
var _flat: StandardMaterial3D
var _time_s := 0.0


## One color a hand, in seat order; flat is the unlit material the signs share.
func _init(colors: Array[Color], flat: StandardMaterial3D) -> void:
	_flat = flat
	for color in colors:
		var tint: StandardMaterial3D = flat.duplicate()
		tint.albedo_color = color
		outlines.append(_add(MeshInstance3D.new()))
		outlines[-1].material_override = tint
		ready_signs.append(_add(MeshInstance3D.new()))
		lit.append(_add(MeshInstance3D.new()))
	for node: GeometryInstance3D in [wrong, crosses, checks]:
		_add(node)


## The steps that build the meshes of this puzzle's signs; "twins" are the other boards' marks, which share them.
func steps(puzzle: Puzzle, twins: Array[Same] = []) -> Array[Step]:
	var all: Array[Same] = [self]
	all.append_array(twins)
	var count := puzzle.pieces.size()
	var shared := Meshes.new()
	shared.ready.resize(count)
	shared.held.resize(count)
	shared.hint.resize(count)
	for node in all:
		node._meshes = shared
		node.wrong_parts.clear()
		node._wrong_at.clear()
		node._wrong.clear()
		node._wrong_places.clear()
		node.wrong.mesh = null
		node._changes = -1
	var out: Array[Step] = [Step.new("badges", func() -> void: _build_badges(all, count))]
	for i in count:
		out.append(Step.new("signs%d" % i, func() -> void: _build_signs(puzzle, i)))
	return out


## Moves and shows the signs as the board stands. While not playing no hand has a sign; the wrong pieces stay marked.
## "covered" is where the toys stand, which no badge may lie under; "sizes" how large each hand's piece is drawn.
func show_board(board: Board, delta_s: float, playing: bool, covered: Array[Rect2] = [],
		sizes := PackedFloat64Array()) -> void:
	_time_s += delta_s
	_show_wrong(board, covered)
	var fitting := 0
	for i in mini(board.hands.size(), outlines.size()):
		var hand := board.hands[i]
		var held := hand.held if playing else -1
		var slot := board.drop_slot(i) if held >= 0 else -1
		var size := sizes[i] / BoardNode.HELD_SIZE if i < sizes.size() else 1.0
		_show_held(board, i, held, slot >= 0)
		if held >= 0:
			# The meshes are built at the board's own held size: the piece's may be smaller.
			outlines[i].basis = outlines[i].basis.scaled(Vector3(size, 1.0, size))
			ready_signs[i].basis = outlines[i].basis
		if slot >= 0:
			_set_badge(checks, fitting, Marks.badge_at(board, held, covered), _top(board) + Shapes.PART_STEP)
			fitting += 1
		lit[i].visible = playing and hand.hint_slot >= 0
		if lit[i].visible:
			lit[i].mesh = _meshes.hint[hand.hint_slot]
			lit[i].transform = Marks.hint_transform(board, hand.hint_slot, _time_s)
	checks.multimesh.visible_instance_count = fitting


## The line HELD_OUT outside a rim, its corners kept: cut ones would show as teeth where the bands overlap.
static func around(rim: PackedVector2Array) -> Array[PackedVector2Array]:
	return Geometry2D.offset_polygon(rim, HELD_OUT, Geometry2D.JOIN_MITER)


static func _top(board: Board) -> float:
	return BoardNode.held_height(board.lies.size()) + PieceModels.PIECE_HEIGHT + Marks.SIGN_OVER


func _add(node: GeometryInstance3D) -> MeshInstance3D:
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	return node as MeshInstance3D


func _show_held(board: Board, hand: int, piece: int, fits: bool) -> void:
	outlines[hand].visible = piece >= 0
	ready_signs[hand].visible = fits
	if piece < 0:
		return
	var lie := board.lies[piece]
	var turn := Basis(Vector3.UP, -deg_to_rad(lie.angle_deg))
	outlines[hand].mesh = _meshes.held[piece]
	outlines[hand].transform = Transform3D(turn, BoardNode.world_at(lie.pos, _top(board) - Shapes.PART_STEP * 2))
	ready_signs[hand].mesh = _meshes.ready[piece]
	ready_signs[hand].transform = Transform3D(turn, BoardNode.world_at(lie.pos, _top(board)))


func _show_wrong(board: Board, covered: Array[Rect2]) -> void:
	var now := board.changes()
	var same := board == _board and now == _changes
	if same and covered == _covered:
		return
	if not same:
		_board = board
		_changes = now
		_find_wrong(board)
	_covered.assign(covered)
	var high := BoardNode.lying_top(board.lies.size()) + Marks.SIGN_OVER + Shapes.PART_STEP
	for n in _wrong.size():
		_set_badge(crosses, n, Marks.badge_at(board, _wrong[n], covered), high)


## Looks which pieces lie wrong, and builds their outlines if they are others than before or lie elsewhere.
func _find_wrong(board: Board) -> void:
	var found := PackedInt32Array()
	var places := PackedVector3Array()
	for i in board.lies.size():
		var lie := board.lies[i]
		if lie.state == Lie.State.WRONG:
			found.append(i)
			places.append(Vector3(lie.pos.x, lie.pos.y, lie.angle_deg))
	if found == _wrong and places == _wrong_places:
		return
	_wrong = found
	_wrong_places = places
	crosses.multimesh.visible_instance_count = found.size()
	var m := Models.Mesher.new()
	for n in found.size():
		m.add_shifted(_wrong_part(board, found[n], places[n]))
	wrong.mesh = m.mesh(_flat) if m.triangles() > 0 else null


## The outline of one wrong piece: the one it had, while it lies and is turned as it was ("at" is its place and angle).
func _wrong_part(board: Board, piece: int, at: Vector3) -> Models.Mesher:
	if not _wrong_at.has(piece) or _wrong_at[piece] != at:
		_wrong_at[piece] = at
		var part := Models.Mesher.new()
		var high := BoardNode.lying_top(board.lies.size()) + Marks.SIGN_OVER
		Shapes.outline(part, Marks.corners_of(board, piece, 1.0), Vector2(Marks.EDGE_WIDTH, high), Shapes.WRONG)
		wrong_parts[piece] = part
	return wrong_parts[piece]


static func _set_badge(into: MultiMeshInstance3D, index: int, at: Vector2, height: float) -> void:
	into.multimesh.set_instance_transform(index, Transform3D(Basis.IDENTITY, BoardNode.world_at(at, height)))


func _build_badges(all: Array[Same], count: int) -> void:
	var cross := Models.Mesher.new()
	Shapes.cross_badge(cross, Vector2.ZERO, 0.0)
	var check := Models.Mesher.new()
	Shapes.check_badge(check, Vector2.ZERO, 0.0)
	var meshes: Array[ArrayMesh] = [cross.mesh(_flat), check.mesh(_flat)]
	for node in all:
		node.crosses.multimesh = _many(meshes[0], count)
		node.checks.multimesh = _many(meshes[1], count)


static func _many(mesh: ArrayMesh, count: int) -> MultiMesh:
	var out := MultiMesh.new()
	out.transform_format = MultiMesh.TRANSFORM_3D
	out.mesh = mesh
	out.instance_count = count
	out.visible_instance_count = 0
	return out


func _build_signs(puzzle: Puzzle, index: int) -> void:
	var piece := puzzle.pieces[index]
	var rim := Transform2D.IDENTITY.scaled(Vector2.ONE * BoardNode.HELD_SIZE) * PieceModels.rim_of(piece.outline)
	var ready := Models.Mesher.new()
	Shapes.outline(ready, rim, Vector2(Marks.EDGE_WIDTH, 0.0), Shapes.READY)
	_meshes.ready[index] = ready.mesh(_flat)
	var held := Models.Mesher.new()
	for line in around(rim):
		Shapes.outline(held, line, Vector2(HELD_EDGE, 0.0), Shapes.INK)
		Shapes.outline(held, line, Vector2(HELD_BAND, Shapes.PART_STEP), Shapes.WHITE)
	_meshes.held[index] = held.mesh(_flat)
	_meshes.hint[index] = Marks.hint_mesh(piece, _flat)
