## Base of the party's flow tests: parties made to order, and shortcuts to a phase. Players join at seats 1, 2, 3...
## with the numbers 1, 2, 3...
extends "res://tests/case.gd"

const Party := preload("res://scripts/party/party.gd")
const Asks := preload("res://scripts/party/party_asks.gd")
const Player := preload("res://scripts/party/party_player.gd")
const Result := preload("res://scripts/party/party_result.gd")

const RALLY := Result.Game.RALLY
const SHAPE := Result.Game.SHAPE_RACE
## The plan's "CARD lasts 3 s" and "after 30 s away".
const CARD_MS := 3000
const AWAY_LIMIT_MS := 30000
## The spec's "8 s" of the moment after a game: a player who only watches waits this long.
const MOMENT_MS := 8000


func _party(count: int, kinds: Array[int] = [RALLY], chance_seed: int = 1) -> Party:
	var rng := RandomNumberGenerator.new()
	rng.seed = chance_seed
	var party := Party.new(kinds, rng)
	for i in count:
		party.join(i + 1, i + 1)
	return party


## Asks with the turn that is current now.
func _ask(party: Party, actor: int, what: Asks.What) -> bool:
	return Asks.take(party, actor, what, party.turn)


func _at_card(count: int, length: int = 3) -> Party:
	var party := _party(count)
	party.set_length(length)
	_ask(party, Party.SCREEN, Asks.What.START)
	return party


func _at_game(count: int, length: int = 3) -> Party:
	var party := _at_card(count, length)
	party.step(CARD_MS)
	return party


## A Rally that players 1, 2, 3... finish in that order.
func _finish(party: Party) -> bool:
	var result := Result.new()
	var places: Array[int] = []
	for player in party.players:
		places.append(player.number)
	result.places = places
	return party.game_done(result)


## "Next game" at the results, then the moment after the game, watched by somebody who presses nothing.
func _next_and_moment(party: Party) -> void:
	_ask(party, 1, Asks.What.NEXT)
	eq(party.phase, Party.Phase.REWARD, "the moment")
	party.step(MOMENT_MS)


## From a card: the game starts and finishes; the party is then at its results.
func _play(party: Party) -> void:
	party.step(CARD_MS)
	_finish(party)


## From the lobby through every game to the end.
func _at_end(count: int) -> Party:
	var party := _at_card(count)
	for game in 3:
		_play(party)
		_ask(party, Party.SCREEN, Asks.What.NEXT)
		if party.phase == Party.Phase.REWARD:
			party.step(MOMENT_MS)
		if party.phase == Party.Phase.BOARD:
			_ask(party, Party.SCREEN, Asks.What.NEXT)
	return party


func _points(party: Party) -> Array[int]:
	var points: Array[int] = []
	for player in party.players:
		points.append(player.points)
	return points


func _numbers(party: Party) -> Array[int]:
	var numbers: Array[int] = []
	for player in party.players:
		numbers.append(player.number)
	return numbers
