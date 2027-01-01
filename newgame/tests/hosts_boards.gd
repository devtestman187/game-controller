## A Shape Race match of the boat whose facts a test sets by hand: pieces placed, what a hand holds, the clock. No step
## is run. The boat's pieces: hull (a trapezoid), mast 3 by 22, two sails, flag, boom 16 by 3 and two waves.
extends RefCounted

const Match := preload("res://scripts/shape/shape_match.gd")
const Round := preload("res://scripts/shape/shape_round.gd")
const Board := preload("res://scripts/shape/shape_board.gd")
const Hand := preload("res://scripts/shape/shape_hand.gd")
const Lie := preload("res://scripts/shape/shape_lie.gd")
const Loader := preload("res://scripts/shape/shape_loader.gd")

const HULL := 0
const MAST := 1
const BOOM := 5


static func two_teams() -> Match:
	return Match.new(Loader.new().load_puzzle("boat"), 1, PackedInt32Array([0, 1]))


static func two_of_one_team() -> Match:
	return Match.new(Loader.new().load_puzzle("boat"), 1, PackedInt32Array([0, 0]))


static func lone() -> Round:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1
	return Round.new(Loader.new().load_puzzle("boat"), rng)


## Puts that many more pieces of the board in place, by the hand in that seat.
static func place(board: Board, seat: int, count := 1) -> void:
	var left := count
	for i in board.lies.size():
		if left > 0 and board.lies[i].state != Lie.State.LOCKED:
			board.lies[i].state = Lie.State.LOCKED
			board.lies[i].slot = i
			board.placed_order.append(i)
			board.hands[seat].note(Hand.Happening.PLACED)
			left -= 1


static func wrong(board: Board, seat: int) -> void:
	board.hands[seat].note(Hand.Happening.WRONG)


## The hand has held the piece for that long, turned to that angle.
static func hold(board: Board, seat: int, piece: int, held_s: float, angle_deg: float) -> void:
	board.hands[seat].held = piece
	board.hands[seat].held_s = held_s
	board.lies[piece].state = Lie.State.HELD
	board.lies[piece].angle_deg = angle_deg


static func let_go(board: Board, seat: int) -> void:
	var piece := board.hands[seat].held
	board.lies[piece].state = Lie.State.LOOSE
	board.hands[seat].held = -1
	board.hands[seat].held_s = 0.0
