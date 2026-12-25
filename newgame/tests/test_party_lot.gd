## What the host tells a phone of its own lot (rewards count and newest four, and every floor, oldest first), when,
## and in what order with the party's news; and the color of the player a party message names.
extends "res://tests/party_phones_case.gd"

const Reward := preload("res://scripts/party/party_reward.gd")
const Entry := preload("res://scripts/party/party_entry.gd")

## "<phone> <type>" of everything the link took, in order.
var order: Array[String] = []


func _send(number: int, message: Message) -> bool:
	if taking:
		order.append("%d %s" % [number, message.type])
	return super(number, message)


## Three pictures: enough for the party's news, a lot and the looks.
func _settle() -> void:
	for i in 3:
		_tick()


func _lots_of(number: int) -> Array:
	var out: Array = []
	for i in lots.size():
		if lots_to[i] == number:
			out.append([lots[i].count, lots[i].won, lots[i].floors])
	return out


func _to(number: int) -> Array:
	return order.filter(func(entry: String) -> bool: return entry.begins_with("%d " % number))


## Start, the card, and a Rally with these places.
func _rally(places: Array[int]) -> void:
	for player in party.players:
		phones.asked(player.number, "ready", party.turn)
	phones.asked(1, "start", party.turn)
	party.step(CARD_MS)
	var result := Result.new()
	result.places = places
	party.game_done(result)


## The moment, which this length of 8 s turns on: "Next" on the results.
func _moment() -> void:
	phones.asked(1, "next", party.turn)


func test_no_lot_is_sent_to_a_player_with_nothing() -> void:
	_room(2)
	_settle()
	eq(lots.size(), 0, "none in the lobby")


## Places 2, 1: player 2 is first with 3 stars, player 1 second with 2.
func test_on_the_results_the_news_goes_first_and_then_every_players_lot() -> void:
	_room(2)
	_settle()
	_rally([2, 1])
	order.clear()
	_settle()
	eq(_to(2).slice(0, 2), ["2 party", "2 lot"], "news, then the lot")
	eq(_lots_of(2), [[1, "cup", "-3"]], "one cup and its floor")
	eq(_lots_of(1), [[0, "", "-2"]], "the other has a floor and no reward")


## The link takes nothing on the results, so the lot and the moment's news are both owed.
func test_in_the_moment_an_owed_lot_goes_before_the_news() -> void:
	_room(2)
	party.reward_length_ms = 8000
	_settle()
	_rally([2, 1])
	taking = false
	_settle()
	_moment()
	taking = true
	order.clear()
	_settle()
	eq(_to(2).slice(0, 2), ["2 lot", "2 party"], "the lot first")


func test_a_phone_that_comes_back_in_the_moment_is_sent_its_lot_before_the_news() -> void:
	_room(2)
	party.reward_length_ms = 8000
	_rally([2, 1])
	_settle()
	_moment()
	phones.gone(2)
	_tick()
	order.clear()
	lots.clear()
	lots_to.clear()
	phones.came(2, 2)
	_settle()
	eq(_to(2), ["2 lot", "2 party", "2 looks"], "order")
	eq(_lots_of(2), [[1, "cup", "-3"]], "the lot again")


## Five rewards in the order cup, car, statue, cup, car: the count is 5 and the newest four drop the first cup.
func test_a_lot_counts_all_and_lists_the_newest_four_oldest_first() -> void:
	_room(1)
	var player := party.player(1)
	for entry: String in ["cup", "car", "statue:house", "cup", "car"]:
		player.rewards.append(Reward.of_text(entry))
	_settle()
	eq(_lots_of(1), [[5, "car,statue:house,cup,car", ""]], "lot")


func test_an_unchanged_lot_is_sent_once() -> void:
	_room(1)
	party.player(1).rewards.append(Reward.of_text("cup"))
	party.player(1).entries.append(Entry.of("", 3))
	for i in 6:
		_tick()
	eq(_lots_of(1), [[1, "cup", "-3"]], "once")


## Twenty pictures with nothing changed: the one look that found the lot new is the only one.
func test_unchanged_pictures_build_no_lot_text() -> void:
	_room(1)
	party.player(1).rewards.append(Reward.of_text("cup"))
	party.player(1).entries.append(Entry.of("", 3))
	for i in 20:
		_tick()
	eq(phones.lots_looked, 1, "built once")


## A game that gave no reward adds an entry only: the number of rewards stays.
func test_an_added_floor_alone_sends_the_lot_again() -> void:
	_room(1)
	var player := party.player(1)
	player.entries.append(Entry.of("", 3))
	_settle()
	player.entries.append(Entry.of("lighthouse", 1, true))
	_settle()
	eq(_lots_of(1), [[0, "", "-3"], [0, "", "-3,lighthouse1x"]], "both floors, oldest first")


func test_a_changed_floor_at_the_same_number_sends_the_lot_again() -> void:
	_room(1)
	var player := party.player(1)
	player.entries.append(Entry.of("", 3))
	_settle()
	player.entries[0] = Entry.of("", 2)
	# Changed by hand: in the game only the party changes a floor, and it raises its turn.
	party.turn += 1
	_settle()
	eq(_lots_of(1), [[0, "", "-3"], [0, "", "-2"]], "compared by text")


## "Play again" and "New party" empty both lists.
func test_a_cleared_lot_is_told_as_empty_and_a_fresh_welcome_is_told_nothing() -> void:
	_room(1)
	party.player(1).rewards.append(Reward.of_text("cup"))
	party.player(1).entries.append(Entry.of("", 3))
	_settle()
	party.player(1).rewards.clear()
	party.player(1).entries.clear()
	_settle()
	eq(_lots_of(1), [[1, "cup", "-3"], [0, "", ""]], "then nothing won")
	phones.gone(1)
	phones.came(1, 1)
	_settle()
	eq(_lots_of(1).size(), 2, "nothing to say to a phone that has nothing")


func test_a_lot_the_link_did_not_take_is_sent_later() -> void:
	_room(1)
	_settle()
	taking = false
	party.player(1).rewards.append(Reward.of_text("cup"))
	_settle()
	taking = true
	_tick()
	eq(_lots_of(1), [[1, "cup", ""]], "once the link takes it")
	taking = false
	party.player(1).entries.append(Entry.of("", 1))
	_settle()
	taking = true
	_tick()
	eq(_lots_of(1), [[1, "cup", ""], [1, "cup", "-1"]], "an added floor too")


## Player 2 wears color 5; a Rally with player 2 first names them, and their color, on every phone.
func test_the_named_player_comes_with_their_color() -> void:
	_room(2)
	party.reward_length_ms = 8000
	phones.looked(2, 5, "bow")
	_settle()
	eq(_told(1).who_color, -1, "nobody is named in the lobby")
	_rally([2, 1])
	_settle()
	eq([party.phase, _told(1).who_color], [Party.Phase.RESULTS, 5], "results")
	_moment()
	_settle()
	eq([party.phase, _told(1).who_color], [Party.Phase.REWARD, 5], "the moment")
