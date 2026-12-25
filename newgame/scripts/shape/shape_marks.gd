## What lies over the pieces: the player's head as the pointer in a ring of their color, the wrong and ready signs
## and the hint. All wrong and ready signs are one mesh, so that they cost one draw however many there are.
extends Node3D

const Round := preload("res://scripts/shape/shape_round.gd")
const Board := preload("res://scripts/shape/shape_board.gd")
const Lie := preload("res://scripts/shape/shape_lie.gd")
const View := preload("res://scripts/shape/shape_view.gd")
const Shapes := preload("res://scripts/shape/shape_mark_meshes.gd")
const PieceModels := preload("res://scripts/shape/shape_models.gd")
const Models := preload("res://scripts/models.gd")
const Kit := preload("res://scripts/speed_kit.gd")
const Cars := preload("res://scripts/speed_cars.gd")
const PlayerColors := preload("res://scripts/player_colors.gd")

## One player: the first color and hat.
const PLAYER := 0
const RING_INNER := 3.0
const RING_OUTER := 4.4
const RING_EDGE := 0.5
const RING_CORNERS := 32
## The head is this many times its size in the car, so that it fits inside the ring.
const HEAD_SCALE := 2.4
## The head's middle in the driver mesh.
const HEAD_AT := Vector3(0, 1.25, 0)
## The pointer floats this far over the piece in hand.
const POINTER_OVER := 6.0
const EDGE_WIDTH := 1.4
## The least from the pointer to a badge's middle, so that the head and its ring never cover it.
const BADGE_CLEAR := RING_OUTER + RING_EDGE + Shapes.BADGE_RADIUS + Shapes.BADGE_RIM
## The hint grows by this share and back once in this time.
const HINT_PULSE := 0.08
const PULSE_S := 1.0
const HINT_WIDTH := 1.5
const HINT_EDGE := 0.7

var ring := MeshInstance3D.new()
var head := MeshInstance3D.new()
var signs := MeshInstance3D.new()
var hint := MeshInstance3D.new()

var _kit := Kit.new()
## Unlit: signs keep their colors, and are drawn once, not again for the shadow light.
var _flat: StandardMaterial3D
## What the two sign meshes were last built from, so that they are built again only on a change.
var _signs_from: Array = []
var _hint_from: Array = []


func _init() -> void:
	_flat = _unlit(_kit)
	for node: MeshInstance3D in [ring, head, signs, hint]:
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(node)
	ring.mesh = _ring_mesh()
	head.mesh = Cars.new(_kit).driver_mesh(PlayerColors.of(PLAYER), Cars.HATS[PLAYER])
	# Tipped back, so that the camera above sees the face, with the hat at the top of the screen.
	head.basis = Basis(Vector3.RIGHT, -PI / 2.0).scaled(Vector3.ONE * HEAD_SCALE)


## One shape of each of the marks' two kinds, for a first draw before the count: unlit as the ring and lit as the
## head, both without a shadow. The caller owns the nodes.
static func warm_up_nodes() -> Array[Node3D]:
	var kit := Kit.new()
	return [_warm_up_box("MarksWarmUp", _unlit(kit)), _warm_up_box("HeadWarmUp", kit.material)]


static func _warm_up_box(node_name: String, material: Material) -> MeshInstance3D:
	var mesher := Models.Mesher.new()
	mesher.box(Vector3.ZERO, Vector3.ONE, Kit.INK)
	var out := MeshInstance3D.new()
	out.name = node_name
	out.mesh = mesher.mesh(material)
	out.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return out


static func _unlit(kit: Kit) -> StandardMaterial3D:
	var out := kit.material.duplicate() as StandardMaterial3D
	out.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return out


func show_round(game: Round, time_s: float) -> void:
	var board := game.board
	var playing := game.phase == Round.Phase.PLAYING
	var height := View.held_height(board.lies.size()) + PieceModels.PIECE_HEIGHT + POINTER_OVER
	ring.visible = playing
	head.visible = playing
	ring.position = View.world_at(board.pointer, height)
	head.position = View.world_at(board.pointer, height + 1.0) - head.basis * HEAD_AT
	_show_signs(board)
	_show_hint(board, game.hint_slot, time_s)


func _show_signs(board: Board) -> void:
	var from: Array = [board.puzzle, board.held, board.pointer]
	for lie in board.lies:
		from.append_array([lie.state, lie.pos, lie.angle_deg])
	if from == _signs_from:
		return
	_signs_from = from
	var m := Models.Mesher.new()
	var lying := 2 * board.lies.size() * View.LAYER_STEP + PieceModels.PIECE_HEIGHT + 0.2
	for i in board.lies.size():
		if board.lies[i].state == Lie.State.WRONG:
			var corners := _corners_of(board, i, 1.0)
			Shapes.outline(m, corners, Vector2(EDGE_WIDTH, lying), Shapes.WRONG)
			Shapes.cross_badge(m, _badge_at(board, i), lying + Shapes.PART_STEP)
	if board.drop_slot() >= 0:
		var top := View.held_height(board.lies.size()) + PieceModels.PIECE_HEIGHT + 0.2
		var corners := _corners_of(board, board.held, View.HELD_SIZE)
		Shapes.outline(m, corners, Vector2(EDGE_WIDTH, top), Shapes.READY)
		Shapes.check_badge(m, _badge_at(board, board.held), top + Shapes.PART_STEP)
	signs.mesh = m.mesh(_flat) if m.triangles() > 0 else null


## A piece's outline in the field, "size" times as big around its center.
static func _corners_of(board: Board, piece: int, size: float) -> PackedVector2Array:
	var lie := board.lies[piece]
	var turn := Transform2D(deg_to_rad(lie.angle_deg), Vector2.ONE * size, 0.0, lie.pos)
	return turn * PieceModels.rim_of(board.puzzle.pieces[piece].outline)


## The piece's top right corner, pushed away from the pointer when the head is there; never outside the round's field.
static func _badge_at(board: Board, piece: int) -> Vector2:
	var lie := board.lies[piece]
	var box := board.puzzle.pieces[piece].outline.bounds(lie.angle_deg)
	var at := lie.pos + Vector2(box.end.x, box.position.y)
	if at.distance_to(board.pointer) < BADGE_CLEAR:
		var away := at - board.pointer
		# Right on the corner there is no direction: up and to the right.
		at = board.pointer + (Vector2(1, -1) if away.is_zero_approx() else away).normalized() * BADGE_CLEAR
	var margin := Vector2.ONE * (Shapes.BADGE_RADIUS + Shapes.BADGE_RIM)
	return at.clamp(board.frames.field.position + margin, board.frames.field.end - margin)


## A dashed line around the target, pulsing; a dark dash under each light one.
func _show_hint(board: Board, slot: int, time_s: float) -> void:
	hint.visible = slot >= 0
	if slot < 0:
		return
	var piece := board.puzzle.pieces[slot]
	if [board.puzzle, slot] != _hint_from:
		_hint_from = [board.puzzle, slot]
		var m := Models.Mesher.new()
		var corners := PieceModels.rim_of(piece.outline)
		Shapes.dashes(m, corners, Vector2(HINT_WIDTH + HINT_EDGE, 0.0), Shapes.INK)
		Shapes.dashes(m, corners, Vector2(HINT_WIDTH, Shapes.PART_STEP), Shapes.HINT)
		hint.mesh = m.mesh(_flat)
	var size := 1.0 + HINT_PULSE * (0.5 + 0.5 * sin(TAU * time_s / PULSE_S))
	var turn := Basis(Vector3.UP, -deg_to_rad(piece.target_angle_deg)).scaled(Vector3(size, 1.0, size))
	# Over every piece that lies, so that a piece in the way does not hide it.
	var height := 2 * board.lies.size() * View.LAYER_STEP + PieceModels.PIECE_HEIGHT + 0.1
	hint.transform = Transform3D(turn, View.world_at(board.target_at(slot), height))


func _ring_mesh() -> ArrayMesh:
	var m := Models.Mesher.new()
	var bands: Array[Vector3] = [Vector3(RING_OUTER + RING_EDGE, RING_INNER - RING_EDGE, 0.0),
		Vector3(RING_OUTER, RING_INNER, 0.1)]
	for n in bands.size():
		var band := bands[n]
		var color := Shapes.INK if n == 0 else PlayerColors.of(PLAYER)
		for i in RING_CORNERS:
			var a := Vector3(cos(TAU * i / RING_CORNERS), 0, sin(TAU * i / RING_CORNERS))
			var b := Vector3(cos(TAU * (i + 1) / RING_CORNERS), 0, sin(TAU * (i + 1) / RING_CORNERS))
			var up := Vector3(0, band.z, 0)
			m.quad([a * band.x + up, b * band.x + up, b * band.y + up, a * band.y + up], color)
	return m.mesh(_flat)
