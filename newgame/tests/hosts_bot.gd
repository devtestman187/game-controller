## Makes one hand of a Shape Race play as a child might: waits, walks to a piece, takes it, turns and carries it to a
## target, now and then to a wrong spot. Its own seeded numbers, so the same bot plays the same match again.
extends RefCounted

const Board := preload("res://scripts/shape/shape_board.gd")
const Hand := preload("res://scripts/shape/shape_hand.gd")
const Lie := preload("res://scripts/shape/shape_lie.gd")
const Outline := preload("res://scripts/shape/shape_outline.gd")
const Controls := preload("res://scripts/shape/shape_controls.gd")

## Seconds of thought before a piece is taken and before it is turned and carried, and the share of drops that miss.
var think_s := Vector2(0.5, 2.0)
var turn_after_s := 1.0
var wrong_share := 0.25
## How far the stick is pushed.
var push := 0.6

var _rng := RandomNumberGenerator.new()
var _wait_s := 0.0
var _piece := -1
var _slot := -1
var _miss := Vector2.ZERO


func _init(seed_value: int) -> void:
	_rng.seed = seed_value


## This step's controls of the hand.
func controls(board: Board, hand: Hand, dt_s: float) -> Controls:
	var out := Controls.new()
	if hand.held < 0:
		_slot = -1
		_reach(board, hand, dt_s, out)
	else:
		_carry(board, hand, dt_s, out)
	return out


func _reach(board: Board, hand: Hand, dt_s: float, out: Controls) -> void:
	_wait_s -= dt_s
	if _wait_s > 0.0:
		return
	if _piece < 0 or board.lies[_piece].state in [Lie.State.LOCKED, Lie.State.HELD]:
		var free: Array[int] = []
		for i in board.lies.size():
			if not board.lies[i].state in [Lie.State.LOCKED, Lie.State.HELD]:
				free.append(i)
		if free.is_empty():
			return
		_piece = free[_rng.randi_range(0, free.size() - 1)]
	var way := board.lies[_piece].pos - hand.pointer
	out.move = way.limit_length() * push
	# The button goes down once: the rules act on the press.
	out.grab = way.length() < 1.0 and not hand.grab_down


func _carry(board: Board, hand: Hand, dt_s: float, out: Controls) -> void:
	if _slot < 0:
		_slot = board.nearest_free_slot(hand.held)
		var missing := _rng.randf() < wrong_share
		_miss = Vector2(_rng.randf_range(8, 14), 0).rotated(_rng.randf_range(0, TAU)) if missing else Vector2.ZERO
		_wait_s = turn_after_s
	_wait_s -= dt_s
	if _wait_s > 0.0 or _slot < 0:
		return
	var lie := board.lies[hand.held]
	var symmetry := board.puzzle.pieces[hand.held].outline.symmetry_deg()
	var turn := 0.0
	if symmetry > 0.0:
		turn = fposmod(board.twins.angle(hand.held, _slot) - lie.angle_deg, symmetry)
		turn = turn - symmetry if turn > symmetry / 2.0 else turn
	if absf(turn) > board.tuning.fit_angle_deg / 2.0:
		out.turn_buttons = int(signf(turn))
		return
	var way := board.target_at(_slot) + _miss - lie.pos
	out.move = way.limit_length() * push
	if way.length() < 0.5 and not hand.grab_down:
		out.grab = true
		_wait_s = _rng.randf_range(think_s.x, think_s.y)
		_piece = -1
