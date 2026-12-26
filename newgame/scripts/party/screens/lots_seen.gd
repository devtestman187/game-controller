## What the lobby's last list of lots was made of, kept value by value: it is asked at every picture, and a picture that
## changes nothing builds nothing.
extends RefCounted

const Party := preload("res://scripts/party/party.gd")
const PlayerColors := preload("res://scripts/player_colors.gd")

var _values: Array = []
var _at := 0
var _differs := false


## Whether anything a list of lots or its room is made from differs from the last call; after forget(), always.
func differs(party: Party, area: Rect2, card: Rect2, screen: Vector2) -> bool:
	_at = 0
	_differs = false
	_note(area)
	_note(card)
	_note(screen)
	_note(PlayerColors.active())
	_note(party.last_result)
	for player in party.players:
		_note(player.seat)
		_note(player.number)
		_note(player.name)
		_note(player.look.color)
		_note(player.look.hat)
		_note(player.look.animal)
		_note(player.look.face)
		_note(player.points)
		_note(player.rewards.size())
		_note(player.here)
		_note(player.ready)
	# Somebody left.
	if _at < _values.size():
		_values.resize(_at)
		_differs = true
	return _differs


func forget() -> void:
	_values.clear()


func _note(value: Variant) -> void:
	if _at == _values.size():
		_values.append(value)
		_differs = true
	elif typeof(_values[_at]) != typeof(value) or _values[_at] != value:
		_values[_at] = value
		_differs = true
	_at += 1
