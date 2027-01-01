## What lies over the pieces when playing alone: the player's toy (shape_hand_look.gd), the wrong and ready signs
## and the hint. The lines around the pieces and the ready badge are one mesh and the X badges (shape_crosses.gd)
## another, so that they cost two draws however many there are. A match has its own for each board
## (shape_hand_marks.gd).
extends Node3D

const Round := preload("res://scripts/shape/shape_round.gd")
const Board := preload("res://scripts/shape/shape_board.gd")
const Lie := preload("res://scripts/shape/shape_lie.gd")
const View := preload("res://scripts/shape/shape_view.gd")
const Shapes := preload("res://scripts/shape/shape_mark_meshes.gd")
const PieceModels := preload("res://scripts/shape/shape_models.gd")
const Piece := preload("res://scripts/shape/shape_piece.gd")
const Models := preload("res://scripts/models.gd")
const Kit := preload("res://scripts/speed_kit.gd")
const HandLook := preload("res://scripts/shape/shape_hand_look.gd")
const PlayerLook := preload("res://scripts/player_look.gd")
const Toy := preload("res://scripts/shape/worker_toy.gd")
const Crosses := preload("res://scripts/shape/shape_crosses.gd")
const Meshes := preload("res://scripts/shape/worker_meshes.gd")

## The one player's side.
const PLAYER := 0
const EDGE_WIDTH := 1.4
## A sign lies this far over the top of every piece it could lie on.
const SIGN_OVER := 0.2
## The lit target lies over the toy, which may stand on it: nothing hides it.
const HINT_HIGH := 26.0
## A stall moves the toy by at most this much time.
const MAX_STEP_S := 0.1
## How far beside a box that covers a corner a badge goes.
const BESIDE := 0.01
## The hint grows by this share and back once in this time.
const HINT_PULSE := 0.08
const PULSE_S := 1.0
const HINT_WIDTH := 1.5
const HINT_EDGE := 0.7

var toy: Toy:
	get:
		return _look.toy
var dot: MeshInstance3D:
	get:
		return _look.dot
var signs := MeshInstance3D.new()
var hint := MeshInstance3D.new()
var crosses := Crosses.new()

var _kit := Kit.new()
## Unlit: signs keep their colors, and are drawn once, not again for the shadow light.
var _flat := HandLook.unlit(_kit)
var _look := HandLook.new(_kit, _flat)
## What the two sign meshes were last built from, so that they are built again only on a change.
var _signs_from: Array = []
var _hint_from: Array = []
## The board on the screen and the time of its last picture.
var _board: Board
var _time_s := 0.0
## Whether the round's end was told: the toy cheers or claps.
var _ended := false
var _player_look: PlayerLook
## One X, of which every wrong piece gets a copy.
var _cross := Crosses.badge()


## The toy is built at once in this look, ahead of the first picture; without one, the first color and hat.
func _init(player_look: PlayerLook = null) -> void:
	_player_look = PlayerLook.of_color(PLAYER) if player_look == null else player_look
	add_child(_look)
	_look.configure(_player_look)
	for node: MeshInstance3D in [signs, hint]:
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(node)
	add_child(crosses)


## One shape of each of the marks' kinds, for a first draw before the count: unlit as the signs, lit as the toy and
## see-through as the ring at its feet and as a wrong piece with its X, all without a shadow. The caller owns the
## nodes.
static func warm_up_nodes() -> Array[Node3D]:
	var kit := Kit.new()
	return [PieceModels.warm_up_box("MarksWarmUp", HandLook.unlit(kit), Kit.INK),
		PieceModels.warm_up_box("HeadWarmUp", Meshes.material(), Kit.INK),
		PieceModels.warm_up_box("RingWarmUp", Meshes.ground_material(), Kit.INK), Crosses.warm_up_node()]


## Once the round is over: the toy of the winning side cheers, another claps; alone the player's side is 0.
func end(winner_side: int) -> void:
	_ended = true
	if winner_side == PLAYER:
		toy.cheer()
	else:
		toy.clap()


func show_round(game: Round, time_s: float) -> void:
	var board := game.board
	var playing := game.phase == Round.Phase.PLAYING
	if board != _board:
		_board = board
		_time_s = time_s
		_ended = false
		crosses.fill(_cross, board.lies.size())
		_signs_from.clear()
		_look.configure(_player_look)
	var delta_s := clampf(time_s - _time_s, 0.0, MAX_STEP_S)
	_time_s = time_s
	_look.visible = playing or _ended
	if _look.visible:
		toy.board = board.frames.board_frame
		# Beside a shelf the toy may also stand on the free screen around board and shelf.
		var frames := board.frames
		toy.room = frames.field if frames.shelf != null else frames.board_frame.merge(frames.tray_frame)
		# The field reaches the screen's top and sides: the whole toy stays inside them.
		if frames.shelf != null:
			toy.ceiling = frames.field.position.y
			toy.walls = Vector2(frames.field.position.x, frames.field.end.x)
		var held := PackedVector2Array()
		if board.held >= 0:
			held = corners_of(board, board.held, View.HELD_SIZE)
		_look.pose(board.hands[0], held, delta_s)
		dot.visible = dot.visible and playing
	signs.visible = playing
	_show_signs(board)
	crosses.fade(board)
	crosses.visible = crosses.visible and playing
	_show_hint(board, game.hint_slot if playing else -1, time_s)


func _show_signs(board: Board) -> void:
	var covered: Array[Rect2] = []
	if _look.visible:
		covered = toy.covers()
	var from: Array = [board.puzzle, board.held, board.pointer, toy.piece_scale, covered]
	for lie in board.lies:
		from.append_array([lie.state, lie.pos, lie.angle_deg])
	if from == _signs_from:
		return
	_signs_from = from
	var m := Models.Mesher.new()
	var lying := View.lying_top(board.lies.size()) + SIGN_OVER
	var wrong := PackedInt32Array()
	for i in board.lies.size():
		if board.lies[i].state == Lie.State.WRONG:
			var corners := corners_of(board, i, 1.0)
			Shapes.outline(m, corners, Vector2(EDGE_WIDTH, lying), Shapes.WRONG)
			wrong.append(i)
	crosses.mark(wrong)
	for n in wrong.size():
		crosses.put(n, View.world_at(badge_at(board, wrong[n], covered), lying + Shapes.PART_STEP))
	if board.drop_slot() >= 0:
		var top := View.held_height(board.lies.size()) + PieceModels.PIECE_HEIGHT + SIGN_OVER
		var corners := corners_of(board, board.held, toy.piece_scale)
		Shapes.outline(m, corners, Vector2(EDGE_WIDTH, top), Shapes.READY)
		Shapes.check_badge(m, badge_at(board, board.held, covered), top + Shapes.PART_STEP)
	signs.mesh = m.mesh(_flat) if m.triangles() > 0 else null


## A piece's outline in the field, "size" times as big around its center.
static func corners_of(board: Board, piece: int, size: float) -> PackedVector2Array:
	var lie := board.lies[piece]
	var turn := Transform2D(deg_to_rad(lie.angle_deg), Vector2.ONE * size, 0.0, lie.pos)
	return turn * PieceModels.rim_of(board.puzzle.pieces[piece].outline)


## The piece's top right corner, or the first of its other corners that no toy stands on; with all four covered, the
## nearest place beside a toy. Never outside the round's field.
static func badge_at(board: Board, piece: int, covered: Array[Rect2]) -> Vector2:
	var lie := board.lies[piece]
	var box := board.puzzle.pieces[piece].outline.bounds(lie.angle_deg)
	var margin := Shapes.BADGE_RADIUS + Shapes.BADGE_RIM
	var inside := board.frames.field.grow(-margin)
	var clear: Array[Rect2] = []
	for rect in covered:
		clear.append(rect.grow(margin))
	var corners: Array[Vector2] = [Vector2(box.end.x, box.position.y), box.position, box.end,
		Vector2(box.position.x, box.end.y)]
	for corner in corners:
		var at := (lie.pos + corner).clamp(inside.position, inside.end)
		if _free(at, clear):
			return at
	var first := (lie.pos + corners[0]).clamp(inside.position, inside.end)
	var best := first
	var nearest := INF
	for rect in clear:
		var exits: Array[Vector2] = [Vector2(rect.position.x - BESIDE, first.y), Vector2(rect.end.x, first.y),
			Vector2(first.x, rect.position.y - BESIDE), Vector2(first.x, rect.end.y)]
		for exit in exits:
			var at := exit.clamp(inside.position, inside.end)
			if _free(at, clear) and at.distance_to(first) < nearest:
				nearest = at.distance_to(first)
				best = at
	return best


static func _free(at: Vector2, clear: Array[Rect2]) -> bool:
	return not clear.any(func(rect: Rect2) -> bool: return rect.has_point(at))


## A dashed line around the target, pulsing; a dark dash under each light one.
func _show_hint(board: Board, slot: int, time_s: float) -> void:
	hint.visible = slot >= 0
	if slot < 0:
		return
	var piece := board.puzzle.pieces[slot]
	if [board.puzzle, slot] != _hint_from:
		_hint_from = [board.puzzle, slot]
		hint.mesh = hint_mesh(piece, _flat)
	hint.transform = hint_transform(board, slot, time_s)


## The dashed line of a target around its own middle, unturned.
static func hint_mesh(piece: Piece, material: Material) -> ArrayMesh:
	var m := Models.Mesher.new()
	var corners := PieceModels.rim_of(piece.outline)
	Shapes.dashes(m, corners, Vector2(HINT_WIDTH + HINT_EDGE, 0.0), Shapes.INK)
	Shapes.dashes(m, corners, Vector2(HINT_WIDTH, Shapes.PART_STEP), Shapes.HINT)
	return m.mesh(material)


## Where the line of this slot lies at this time, pulsing.
static func hint_transform(board: Board, slot: int, time_s: float) -> Transform3D:
	var piece := board.puzzle.pieces[slot]
	var size := 1.0 + HINT_PULSE * (0.5 + 0.5 * sin(TAU * time_s / PULSE_S))
	var turn := Basis(Vector3.UP, -deg_to_rad(piece.target_angle_deg)).scaled(Vector3(size, 1.0, size))
	# Over every piece and toy, so that nothing hides it.
	return Transform3D(turn, View.world_at(board.target_at(slot), HINT_HIGH))
