## The host keeps nothing of a phone that has gone and whose player the party let go: hosting lasts for many parties, and
## no number is given twice.
## The store is read by its private name: what it holds is nobody else's business.
extends "res://tests/party_phones_case.gd"


func _kept() -> Array:
	return phones._phones.keys()


func test_phones_that_come_and_lapse_in_the_lobby_are_forgotten() -> void:
	_room(0)
	for number in range(1, 21):
		phones.came(1, number)
		phones.gone(1)
		party.step(Party.LOBBY_AWAY_MS)
		_tick()
	eq(party.players.size(), 0, "players left")
	eq(_kept(), [], "phones kept")


func test_phones_that_lapse_together_are_all_forgotten() -> void:
	_room(3)
	for seat in range(1, 4):
		phones.gone(seat)
	party.step(Party.LOBBY_AWAY_MS)
	for i in 3:
		_tick()
	eq(_kept(), [], "phones kept")


func test_a_phone_whose_player_the_party_still_has_is_kept_and_told_when_it_is_back() -> void:
	_room(2)
	_tick()
	phones.gone(2)
	party.step(Party.LOBBY_AWAY_MS - 1)
	_tick()
	eq(_kept(), [1, 2], "phones kept")
	var before := _count(2)
	phones.came(2, 2)
	_tick()
	eq(_count(2) - before, 1, "told when back")
