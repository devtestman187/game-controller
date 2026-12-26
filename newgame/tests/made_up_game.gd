## A made-up kind of game with two sides, for the test that one more kind is only a row in the table: odd seats against
## even ones, over after a few pictures of play, and the odd side wins.
extends "res://scripts/party/party_game.gd"

## Its number, past the real kinds.
const KIND := 2
## How many pictures of play it takes.
const PICTURES := 3

## The seats of each start, in every instance, so a test can see that the host started it.
static var starts: Array = []

var _sides: Array[PackedInt32Array] = []
var _left := 0
var _on := false
var _held := false


func start(players: Array[Player], _game_seed: int) -> bool:
	_sides = [PackedInt32Array(), PackedInt32Array()]
	var seats: Array[int] = []
	for player in players:
		seats.append(player.seat)
		_sides[(player.seat + 1) % 2].append(player.number)
	starts.append(seats)
	_left = PICTURES
	_on = true
	return true


func under_way() -> bool:
	return _on


func stop() -> void:
	_on = false


func step(_delta_ms: int, _exact_s: float) -> void:
	if _on and not _held:
		_left = maxi(_left - 1, 0)


func hold(paused: bool, playing: bool) -> void:
	_held = paused or not playing


func result(_players: Array[Player]) -> Result:
	if not is_over():
		return null
	var out := Result.new()
	out.kind = KIND as Result.Game
	out.teams = Result.Teams.SIDES
	out.sides = _sides
	out.winner = 0
	return out


func is_over() -> bool:
	return _on and _left == 0
