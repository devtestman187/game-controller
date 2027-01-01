## What a pointer on a board would take: a piece that lies, or one out of its shelf cell. It only looks; the board
## (shape_board.gd) does the taking.
extends RefCounted

const Puzzle := preload("res://scripts/shape/shape_puzzle.gd")
const Lie := preload("res://scripts/shape/shape_lie.gd")
const Hand := preload("res://scripts/shape/shape_hand.gd")
const Shelf := preload("res://scripts/shape/shape_shelf.gd")
const Tuning := preload("res://scripts/shape/shape_tuning.gd")
const Constants := preload("res://scripts/shape/shape_constants.gd")

## The board's own, which stay the same for its whole round; no shelf where the pieces start in a tray.
var _puzzle: Puzzle
var _lies: Array[Lie]
var _hands: Array[Hand]
var _shelf: Shelf
var _tuning: Tuning


func _init(puzzle: Puzzle, lies: Array[Lie], hands: Array[Hand], shelf: Shelf, tuning: Tuning) -> void:
	_puzzle = puzzle
	_lies = lies
	_hands = hands
	_shelf = shelf
	_tuning = tuning


## What a hand here would take, as (loose piece, shelf cell), one of them -1 or both. The top piece the pointer stands
## on wins, else whichever of the nearest outline and the nearest cell is nearer; on a tie the cell. A piece another
## hand holds cannot be taken.
func what(pointer_at: Vector2) -> Vector2i:
	var body := pointer_at - Vector2(0, Constants.BODY_STAND_SHARE * Constants.PICKUP_REACH)
	var best := -1
	var best_on := false
	var best_distance := INF
	for i in _lies.size():
		var lie := _lies[i]
		if lie.state in [Lie.State.LOCKED, Lie.State.ON_SHELF] or _in_a_hand(i):
			continue
		var outline := _puzzle.pieces[i].outline
		var distance := minf(outline.distance_to(pointer_at, lie.pos, lie.angle_deg),
			outline.distance_to(body, lie.pos, lie.angle_deg))
		if distance > Constants.PICKUP_REACH * _tuning.grab_range:
			continue
		var on := outline.contains(pointer_at, lie.pos, lie.angle_deg)
		# Among the pieces stood on, only the layer counts.
		var rank := 0.0 if on else distance
		var higher := best >= 0 and lie.layer > _lies[best].layer
		if best < 0 or (on and not best_on) or (on == best_on and
				(rank < best_distance or (rank == best_distance and higher))):
			best = i
			best_on = on
			best_distance = rank
	if _shelf != null and not best_on:
		var cell := _cell_near(pointer_at, body)
		if cell >= 0 and _cell_distance(cell, pointer_at, body) <= best_distance:
			return Vector2i(-1, cell)
	return Vector2i(best, -1)


## The filled cell that holds the pointer, or with none holding it the nearest filled one within reach, or -1. A hand
## on a cell whose piece a partner holds moves on to the nearest filled one, however far.
func _cell_near(pointer_at: Vector2, body: Vector2) -> int:
	var under := _shelf.cell_at(pointer_at)
	var best_distance := Constants.PICKUP_REACH * _tuning.grab_range
	if under >= 0:
		if _filled(under):
			return under
		if not _in_a_hand(_shelf.pieces[under]):
			return -1
		best_distance = INF
	var best := -1
	for cell in _shelf.cells.size():
		var distance := _cell_distance(cell, pointer_at, body)
		if _filled(cell) and distance <= best_distance:
			best = cell
			best_distance = distance
	return best


func _cell_distance(cell: int, pointer_at: Vector2, body: Vector2) -> float:
	var box := _shelf.cells[cell]
	if box.has_point(pointer_at):
		return 0.0
	return minf(pointer_at.distance_to(pointer_at.clamp(box.position, box.end)),
		body.distance_to(body.clamp(box.position, box.end)))


func _in_a_hand(piece: int) -> bool:
	for hand in _hands:
		if hand.held == piece:
			return true
	return false


func _filled(cell: int) -> bool:
	return _lies[_shelf.pieces[cell]].state == Lie.State.ON_SHELF
