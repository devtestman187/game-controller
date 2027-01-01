## The looks a page's builder last built for: each player's color, hat, animal and face, in the players' order, and the
## color set in use. Asked in every picture, so it compares in place and builds nothing.
extends RefCounted

const Player := preload("res://scripts/party/party_player.gd")
const PlayerColors := preload("res://scripts/player_colors.gd")

## The words kept of each player.
const WORDS := 3

## -1 before take() and after forget(), which is no set.
var _set := -1
var _colors := PackedInt32Array()
var _words := PackedStringArray()


## Whether these players still look as they did at take().
func says(players: Array[Player]) -> bool:
	if _set != PlayerColors.active() or _colors.size() != players.size():
		return false
	for i in players.size():
		var look := players[i].look
		if _colors[i] != look.color or _words[i * WORDS] != look.hat or _words[i * WORDS + 1] != look.animal \
				or _words[i * WORDS + 2] != look.face:
			return false
	return true


func take(players: Array[Player]) -> void:
	_set = PlayerColors.active()
	_colors.clear()
	_words.clear()
	for player in players:
		_colors.append(player.look.color)
		_words.append(player.look.hat)
		_words.append(player.look.animal)
		_words.append(player.look.face)


## Nothing is built any more: says() is false until the next take().
func forget() -> void:
	_set = -1
