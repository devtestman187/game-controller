## Where the players stand in the game with teams that is coming or on. party_teams.gd deals and judges a tap; this
## holds what it says, in the forms the big screen, the match and the phones read. It also says when the party no longer
## has to wait in the phase in which sides are picked.
extends RefCounted

const Teams := preload("res://scripts/party/party_teams.gd")
const Player := preload("res://scripts/party/party_player.gd")
const Kinds := preload("res://scripts/party/party_kinds.gd")

## In player order, 0 Left, 1 Right; empty for a game without teams.
var in_order := PackedInt32Array()
## The same by player number. It is kept, so that telling the phones builds nothing.
var of_number: Dictionary[int, int] = {}
## Null for a game without teams.
var _teams: Teams
var _numbers: Array[int] = []


## Deals the sides of the next game, kinds[games_played] in turns; nobody stands anywhere for a kind without teams.
## Where there are two sides to pick from, everybody starts there not ready.
func deal(players: Array[Player], kinds: Array[int], games_played: int, party_seed: int, one_team: bool) -> void:
	clear()
	var row := Kinds.row(kinds[games_played % kinds.size()])
	if row == null or not row.teams:
		return
	for player in players:
		_numbers.append(player.number)
	_teams = Teams.new(_numbers, party_seed, Teams.races_played(kinds, games_played), one_team)
	_put()
	if has_choice():
		for player in players:
			player.ready = false


## Whether there are two sides to pick from.
func has_choice() -> bool:
	return _teams != null and _teams.sides().size() > 1


func tap(number: int, side: int) -> void:
	if _teams != null:
		_teams.tap(number, side)
		_put()


## Somebody who has gone keeps their side.
func away(number: int) -> void:
	if _teams != null:
		_teams.away(number)


func clear() -> void:
	_teams = null
	_numbers.clear()
	in_order.clear()
	of_number.clear()


## With one player here there is nobody to trade with; else everybody who is here has to be ready. With nobody here the
## party waits, as the lobby does.
static func settled(players: Array[Player]) -> bool:
	var here := players.filter(func(player: Player) -> bool: return player.here)
	return here.size() == 1 or (not here.is_empty() and here.all(func(player: Player) -> bool: return player.ready))


func _put() -> void:
	in_order.resize(_numbers.size())
	for i in _numbers.size():
		in_order[i] = _teams.side_of(_numbers[i])
		of_number[_numbers[i]] = in_order[i]
