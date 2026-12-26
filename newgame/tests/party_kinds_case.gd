## Base of the tests that need kinds of game nobody has built yet: made-up rows, taken out again after the test.
extends "res://tests/party_case.gd"

const Kinds := preload("res://scripts/party/party_kinds.gd")

## The ids of the made-up kinds, past the real ones.
const BALLOONS := 2
const KITES := 3

var _made: Array[Kinds.Kind] = []


func unmount() -> void:
	for row in _made:
		Kinds.table.erase(row)
	_made.clear()
	super()


## A made-up kind with teams and no places, playable with phones.
func _made_up(id: int, places := false) -> Kinds.Kind:
	var row := Kinds.Kind.new()
	row.id = id
	row.title = "Made up %d" % id
	row.prize = "balloon"
	row.teams = true
	row.places = places
	row.phones = true
	Kinds.table.append(row)
	_made.append(row)
	return row


func _ids(ids: Array) -> Array[int]:
	var out: Array[int] = []
	out.assign(ids)
	return out
