## Who plays with whom in a Shape Race, as a rule alone: who is on which side, and what a tap on a side does. The deal
## is by luck from the party's seed, and how often the party has played Shape Race turns it on, so that nothing has to
## be saved and partners change each time.
extends RefCounted

const Result := preload("res://scripts/party/party_result.gd")

const LEFT := 0
const RIGHT := 1
const NO_SIDE := -1
## No player has this number.
const NOBODY := 0
## At most this many on a side of 2 to 4 players; more players than twice that make it half of them.
const MOST_A_SIDE := 2
## From this many on the first of the shuffled players stays put while the others turn, which pairs them with each
## of the others in turn; with fewer all turn, which puts each of them alone in turn.
const FIRST_STAYS_FROM := 4

## The players by number, lowest first.
var _numbers: Array[int] = []
var _sides: Dictionary[int, int] = {}
## Those who tapped the other side and could not go, oldest first.
var _waiting: Dictionary[int, bool] = {}
var _one_team := false


## `numbers` are the players, `races_before` the Shape Races the party has played. With `one_team`, and with one player,
## everybody is on one side and nobody changes.
func _init(numbers: Array[int], party_seed: int, races_before: int, one_team := false) -> void:
	_numbers = numbers.duplicate()
	_numbers.sort()
	_one_team = one_team or _numbers.size() < 2
	var order := _numbers if _one_team else _deal_order(_numbers, party_seed, races_before)
	for number in order:
		# Each to the smaller side, Left on a tie.
		_sides[number] = LEFT if _one_team or _count(LEFT) <= _count(RIGHT) else RIGHT


## How many of the games played so far were a Shape Race; `kinds` is the party's list, which takes turns.
static func races_played(kinds: Array[int], games_played: int) -> int:
	var races := 0
	for game in games_played:
		if not kinds.is_empty() and kinds[game % kinds.size()] == Result.Game.SHAPE_RACE:
			races += 1
	return races


func side_of(number: int) -> int:
	return _sides.get(number, NO_SIDE)


## Left's players and Right's, or everybody as the one side; as a result of a game wants them.
func sides() -> Array[PackedInt32Array]:
	var out: Array[PackedInt32Array] = [_members(LEFT)]
	if not _one_team:
		out.append(_members(RIGHT))
	return out


## A player taps a side. They go there if it has room and theirs keeps somebody; two who both asked trade places.
## True when anybody moved.
func tap(number: int, side: int) -> bool:
	if _one_team or not _sides.has(number) or (side != LEFT and side != RIGHT):
		return false
	_waiting.erase(number)
	var own := _sides[number]
	if side == own:
		return false
	var other := _first_waiting_on(side)
	if other != NOBODY:
		_waiting.erase(other)
		_sides[other] = own
		_sides[number] = side
		return true
	if _count(side) < maxi(MOST_A_SIDE, ceili(_numbers.size() / 2.0)) and _count(own) > 1:
		_sides[number] = side
		return true
	_waiting[number] = true
	return false


## Somebody who has gone keeps their side: what they asked for is dropped.
func away(number: int) -> void:
	_waiting.erase(number)


func _first_waiting_on(side: int) -> int:
	for number: int in _waiting:
		if _sides[number] == side:
			return number
	return NOBODY


func _count(side: int) -> int:
	return _sides.values().count(side)


func _members(side: int) -> PackedInt32Array:
	var out := PackedInt32Array()
	for number in _numbers:
		if _sides[number] == side:
			out.append(number)
	return out


## The players in the order they are dealt out: shuffled by the seed, then turned on by the races played.
static func _deal_order(numbers: Array[int], party_seed: int, races_before: int) -> Array[int]:
	var rng := RandomNumberGenerator.new()
	rng.seed = party_seed
	var order: Array[int] = numbers.duplicate()
	for i in range(order.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var held: int = order[i]
		order[i] = order[j]
		order[j] = held
	var stays := 1 if order.size() >= FIRST_STAYS_FROM else 0
	var turning: Array[int] = order.slice(stays)
	var out: Array[int] = order.slice(0, stays)
	for i in turning.size():
		out.append(turning[(i + races_before) % turning.size()])
	return out
