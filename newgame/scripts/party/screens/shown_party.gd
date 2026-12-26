## What of a party a page last showed: the turn, the games and each player's number, seat, name, points, gain,
## look (color, hat, animal, face) and whether they are here; and the color set in use, as another one paints all of it anew. Compared in place,
## so that a picture with nothing new builds nothing.
extends RefCounted

const Party := preload("res://scripts/party/party.gd")
const Player := preload("res://scripts/party/party_player.gd")
const PlayerColors := preload("res://scripts/player_colors.gd")

## The numbers kept of the party, then of each player.
const OF_PARTY := 4
const OF_PLAYER := 6

var _numbers := PackedInt32Array()
var _names := PackedStringArray()
var _hats := PackedStringArray()
var _animals := PackedStringArray()
var _faces := PackedStringArray()


## True when anything differs from the last call, and on the first; what it saw is kept.
func changed(party: Party) -> bool:
	var count := party.players.size()
	var differs := _numbers.size() != OF_PARTY + count * OF_PLAYER
	if differs:
		_numbers.resize(OF_PARTY + count * OF_PLAYER)
		_names.resize(count)
		_hats.resize(count)
		_animals.resize(count)
		_faces.resize(count)
	differs = _keep(0, party.turn) or differs
	differs = _keep(1, party.games_played) or differs
	differs = _keep(2, party.length) or differs
	differs = _keep(3, PlayerColors.active()) or differs
	for i in count:
		var player: Player = party.players[i]
		var at := OF_PARTY + i * OF_PLAYER
		differs = _keep(at, player.number) or differs
		differs = _keep(at + 1, player.seat) or differs
		differs = _keep(at + 2, player.points) or differs
		differs = _keep(at + 3, party.gains.get(player.number, 0)) or differs
		differs = _keep(at + 4, int(player.here)) or differs
		differs = _keep(at + 5, player.look.color) or differs
		if _animals[i] != player.look.animal or _faces[i] != player.look.face:
			_animals[i] = player.look.animal
			_faces[i] = player.look.face
			differs = true
		if _hats[i] != player.look.hat:
			_hats[i] = player.look.hat
			differs = true
		if _names[i] != player.name:
			_names[i] = player.name
			differs = true
	return differs


func _keep(at: int, value: int) -> bool:
	if _numbers[at] == value:
		return false
	_numbers[at] = value
	return true
