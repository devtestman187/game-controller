## One player's long piece: held for a while and not turned right, the hosts ask where it goes, at most once a round.
## They never say where.
extends RefCounted

const Talk := preload("res://scripts/sound/hosts_talk.gd")
const Moment := preload("res://scripts/sound/hosts_moment.gd")
const Line := preload("res://scripts/sound/hosts_line.gd")
const Words := preload("res://scripts/party/screens/hosts_shape_words.gd")
const Board := preload("res://scripts/shape/shape_board.gd")
const Hand := preload("res://scripts/shape/shape_hand.gd")
const Outline := preload("res://scripts/shape/shape_outline.gd")

## A long piece: a rectangle at least this many times as long as wide, held this long.
const BAR_TIMES := 3.0
const AFTER_S := 4.0
## Float slack for sums of picture times, and for a bar's sides.
const SLACK := 0.001

var _talk: Talk
var _board: Board
var _hand: Hand
var _color: int
## The piece asked about in this holding, -1 for none; and whether this player was asked about in this round.
var _asked := -1
var _was_asked := false
## The piece last found to need no question, -1 for none, with its angle and the board's placed pieces at the time.
var _fine := -1
var _fine_deg := 0.0
var _fine_placed := 0


func _init(talk: Talk, board: Board, hand: Hand, color: int) -> void:
	_talk = talk
	_board = board
	_hand = hand
	_color = color


## A rectangle at least BAR_TIMES as long as wide, however it is drawn.
static func is_long_bar(outline: Outline) -> bool:
	var corners := outline.points
	if corners.size() != 4:
		return false
	var first := corners[1] - corners[0]
	var second := corners[2] - corners[1]
	var third := corners[3] - corners[2]
	if not is_zero_approx(first.dot(second)) or not (first + third).is_zero_approx():
		return false
	var short_side := minf(first.length(), second.length())
	return short_side * BAR_TIMES <= maxf(first.length(), second.length()) + SLACK


## One picture.
func follow() -> void:
	var piece := _hand.held
	if piece != _asked:
		_asked = -1
	if piece < 0 or _asked == piece or _was_asked or _hand.held_s < AFTER_S - SLACK:
		return
	# Most are held turned right for many pictures: looked up again only once one of these is another.
	var angle_deg := _board.lies[piece].angle_deg
	var placed := _board.placed_order.size()
	if piece == _fine and angle_deg == _fine_deg and placed == _fine_placed:
		return
	if not is_long_bar(_board.puzzle.pieces[piece].outline) or _turned_right(piece):
		_fine = piece
		_fine_deg = angle_deg
		_fine_placed = placed
		return
	_asked = piece
	_tell(piece)


func _tell(piece: int) -> void:
	var holds := func() -> bool: return _hand.held == piece and not _turned_right(piece)
	var moment := Moment.new(Line.new(Words.LONG, _color))
	moment.still = holds
	moment.reply = func() -> Line: return Line.new(Words.SPIN) if holds.call() else null
	moment.said = func() -> void: _was_asked = true
	_talk.say(moment)


# Whether the piece's angle would fit a target no piece has filled yet.
func _turned_right(piece: int) -> bool:
	var symmetry := _board.puzzle.pieces[piece].outline.symmetry_deg()
	for slot in _board.lies.size():
		var angle := _board.twins.angle(piece, slot)
		if is_nan(angle) or _board.lies.any(func(lie: Board.Lie) -> bool: return lie.slot == slot):
			continue
		if Outline.angle_error_deg(_board.lies[piece].angle_deg, angle, symmetry) <= _board.tuning.fit_angle_deg:
			return true
	return false
