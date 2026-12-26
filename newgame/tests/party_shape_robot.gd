## A phone that plays: it reads where the pieces of its board lie and builds the picture with stick, turns and taps,
## one message a picture of 100 ms, as far as the real link carries it.
extends RefCounted

const JoinClient := preload("res://scripts/join/join_client.gd")
const HandInput := preload("res://scripts/join/hand_input.gd")
const HandPace := preload("res://scripts/join/hand_pace.gd")
const Match := preload("res://scripts/shape/shape_match.gd")
const Board := preload("res://scripts/shape/shape_board.gd")
const Lie := preload("res://scripts/shape/shape_lie.gd")
const Outline := preload("res://scripts/shape/shape_outline.gd")

## Field units a hand moves in one picture at full stick.
const UNITS_A_PICTURE := 4.8
const NEAR := 0.5
## Below this the drop fits (15 degrees), also with the few degrees a let-go button still turns.
const TURNED_DEG := 12.0
## Far more pictures than any piece takes.
const MOST_PICTURES := 100

var _phone: JoinClient
var _picture: Callable
var _pace := HandPace.new()


## `picture` runs one picture of the party.
func _init(phone: JoinClient, picture: Callable) -> void:
	_phone = phone
	_picture = picture


## Builds the whole picture on the board of this player (their place in the match); false when a piece would not go.
func build(of_match: Match, player: int) -> bool:
	var board := of_match.board_of(player)
	for piece in board.lies.size():
		if of_match.phase != Match.Phase.PLAYING:
			return false
		_walk(func() -> Vector2: return board.lies[piece].pos - of_match.hand_of(player).pointer)
		_tap()
		if of_match.hand_of(player).held != piece:
			return false
		_turn(board, piece)
		_walk(func() -> Vector2: return board.target_at(piece) - board.lies[piece].pos)
		_tap()
		if board.lies[piece].state != Lie.State.LOCKED:
			return false
	return true


func _walk(left: Callable) -> void:
	for i in MOST_PICTURES:
		var way: Vector2 = left.call()
		if way.length() < NEAR:
			break
		_say(way / UNITS_A_PICTURE)
	_say(Vector2.ZERO)


func _turn(board: Board, piece: int) -> void:
	var symmetry := board.puzzle.pieces[piece].outline.symmetry_deg()
	var want := board.twins.angle(piece, piece)
	for i in MOST_PICTURES:
		var off := Outline.angle_error_deg(board.lies[piece].angle_deg, want, symmetry)
		if off <= TURNED_DEG:
			break
		# Clockwise when going on that way reaches the next fitting angle first.
		var clockwise := fposmod(want - board.lies[piece].angle_deg, symmetry) <= symmetry / 2.0
		var button := HandInput.TURN_RIGHT if clockwise else HandInput.TURN_LEFT
		_pace.press(button)
		_say(Vector2.ZERO)
		_pace.release(button)
		_say(Vector2.ZERO)


func _tap() -> void:
	_pace.press(HandInput.GRAB)
	_phone.send_input(0.0, 0.0, _pace.buttons())
	_pace.release(HandInput.GRAB)
	_say(Vector2.ZERO)


func _say(stick: Vector2) -> void:
	var held := stick.limit_length()
	_phone.send_input(held.x, held.y, _pace.buttons())
	_picture.call()
