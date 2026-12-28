## What every phone's news, looks and lot are made of, as it was in the last picture: one reading of the party for all
## phones, compared in place, so that a picture with nothing new asks nothing of any phone. Whatever party_told.gd or
## party_phones.gd comes to read of a party or a player belongs here too. Rules only.
extends RefCounted

const Party := preload("res://scripts/party/party.gd")
const Player := preload("res://scripts/party/party_player.gd")

## The numbers kept of the party, then of each player, and the words kept of each player.
const OF_PARTY := 9
const OF_PLAYER := 10
const WORDS := 4

var _numbers := PackedInt64Array()
var _words := PackedStringArray()


## True when anything differs from the last call, and on the first; what it saw is kept. `colors` is the screen's set.
func changed(party: Party, colors: int) -> bool:
	var count := party.players.size()
	var differs := _numbers.size() != OF_PARTY + count * OF_PLAYER
	if differs:
		_numbers.resize(OF_PARTY + count * OF_PLAYER)
		_words.resize(count * WORDS)
	differs = _keep(0, party.turn) or differs
	differs = _keep(1, party.phase) or differs
	differs = _keep(2, int(party.paused)) or differs
	differs = _keep(3, party.paused_by) or differs
	differs = _keep(4, party.games_played) or differs
	differs = _keep(5, party.length) or differs
	differs = _keep(6, colors) or differs
	differs = _keep(7, party.rewarded.size()) or differs
	# A result is made once and never written again, so which one it is says it all.
	differs = _keep(8, 0 if party.last_result == null else party.last_result.get_instance_id()) or differs
	for i in count:
		var player: Player = party.players[i]
		differs = _keep_player(OF_PARTY + i * OF_PLAYER, player, party) or differs
		differs = _keep_word(i * WORDS, player.name) or differs
		differs = _keep_word(i * WORDS + 1, player.look.hat) or differs
		differs = _keep_word(i * WORDS + 2, player.look.animal) or differs
		differs = _keep_word(i * WORDS + 3, player.look.face) or differs
	return differs


func _keep_player(at: int, player: Player, party: Party) -> bool:
	var number := player.number
	var differs := _keep(at, number)
	differs = _keep(at + 1, player.seat) or differs
	differs = _keep(at + 2, int(player.here) + 2 * int(player.ready) + 4 * int(party.rewarded.has(number))) or differs
	differs = _keep(at + 3, player.points) or differs
	differs = _keep(at + 4, party.gains.get(number, 0)) or differs
	differs = _keep(at + 5, int(party.gains.has(number))) or differs
	differs = _keep(at + 6, party.pick_of.get(number, -1)) or differs
	differs = _keep(at + 7, player.rewards.size()) or differs
	differs = _keep(at + 8, player.entries.size()) or differs
	return _keep(at + 9, player.look.color) or differs


func _keep(at: int, value: int) -> bool:
	if _numbers[at] == value:
		return false
	_numbers[at] = value
	return true


func _keep_word(at: int, value: String) -> bool:
	if _words[at] == value:
		return false
	_words[at] = value
	return true
