## The lot says which group of stars the phone's own floor falls in on the big screen.
extends "res://tests/party_phones_case.gd"

const Entry := preload("res://scripts/party/party_entry.gd")


## The party as at its reward, each player's newest entry of these stars; what each phone's lot then says.
func _groups(stars: Array[int], phase := Party.Phase.REWARD, played := true) -> Array[int]:
	_room(stars.size())
	_tick()
	for i in stars.size():
		party.player(i + 1).entries = [Entry.of("", stars[i])] as Array[Entry]
	party.phase = phase
	party.turn += 1
	party.last_result = Result.new() if played else null
	lots.clear()
	lots_to.clear()
	# Outside the reward the party's news goes first and the lot in the next picture.
	_tick()
	_tick()
	var out: Array[int] = []
	for i in stars.size():
		var at := lots_to.rfind(i + 1)
		out.append(-1 if at < 0 else lots[at].group)
	return out


# The group is the number of lower star counts that somebody has.
func test_each_phone_is_told_its_own_group() -> void:
	eq(_groups([3] as Array[int]), [0] as Array[int], "alone")
	eq(_groups([3, 1] as Array[int]), [1, 0] as Array[int], "no 2 stars: no time for them")
	eq(_groups([3, 2, 1] as Array[int]), [2, 1, 0] as Array[int], "all three")


## The party in its real order: a game, the results page for 4 s, then the reward. What each phone's last lot says.
func _groups_at_the_reward(places: Array[int], kind := RALLY, finished := true) -> Array[int]:
	_room(places.size())
	_tick()
	party.phase = Party.Phase.GAME
	var result := Result.new()
	result.places = places
	result.kind = kind
	result.finished = finished
	result.puzzle = "house" if kind == Result.Game.SHAPE_RACE else ""
	check(party.game_done(result), "the game is done")
	lots.clear()
	lots_to.clear()
	for i in 40:
		_tick()
	var at_results := lots.size()
	party.next_step()
	eq(party.phase, Party.Phase.REWARD, "reward")
	for i in 5:
		_tick()
	eq(lots.size(), at_results, "the lot the phones have from the results still holds")
	var out: Array[int] = []
	for i in places.size():
		var at := lots_to.rfind(i + 1)
		out.append(-1 if at < 0 else lots[at].group)
	return out


# The phone is told its lot on the results page, so the group has to be in that one.
func test_the_group_told_on_the_results_page_is_the_moments() -> void:
	eq(_groups_at_the_reward([1, 2, 3] as Array[int]), [2, 1, 0] as Array[int], "3, 2 and 1 stars")
	eq(_groups_at_the_reward([2, 1] as Array[int]), [0, 1] as Array[int], "2 and 3 stars")
	# A shape nobody finished: 1 star each.
	eq(_groups_at_the_reward([1, 2] as Array[int], Result.Game.SHAPE_RACE, false), [0, 0] as Array[int], "none won")


func test_a_lot_whose_group_alone_changes_is_sent_again() -> void:
	_room(2)
	_tick()
	party.player(1).entries = [Entry.of("", 3)] as Array[Entry]
	party.player(2).entries = [Entry.of("", 1)] as Array[Entry]
	party.last_result = Result.new()
	party.phase = Party.Phase.BOARD
	party.turn += 1
	_tick()
	_tick()
	party.phase = Party.Phase.REWARD
	party.turn += 1
	_tick()
	eq(lots[lots_to.rfind(1)].group, 1, "the same floors, now with their turn")


func test_without_a_moment_the_group_is_0() -> void:
	eq(_groups([3, 1] as Array[int], Party.Phase.BOARD), [0, 0] as Array[int], "not the reward")
	eq(_groups([3, 1] as Array[int], Party.Phase.REWARD, false), [0, 0] as Array[int], "no result, no moment")
