## When a phone is told the looks: at every change in the lobby, within its ten messages a second, and not otherwise.
## Hats by their place: none 0, antenna 1, bow 2. Joining gives color 0 and color 1 with no hat: a bear and a cat.
extends "res://tests/party_phones_case.gd"

const Looks := preload("res://scripts/party/party_looks.gd")
const PlayerLook := preload("res://scripts/player_look.gd")
## A party message and a looks, one gap apart.
const BOTH_TICKS := 2


func _settle() -> void:
	for i in BOTH_TICKS:
		_tick()


func _looks_count(number: int) -> int:
	return looked_to.count(number)


## Color, hat, animal and heads of the last looks this phone was told; empty when there is none.
func _look_told(number: int) -> Array:
	var at := looked_to.rfind(number)
	if at < 0:
		return []
	return [looked[at].color, looked[at].hat, looked[at].animal, looked[at].heads]


func test_looks_follow_the_party_message_one_gap_later() -> void:
	_room(1)
	phones.step(10)
	eq([_count(1), _looks_count(1)], [1, 0], "the party first")
	phones.step(99)
	eq(_looks_count(1), 0, "99 ms after")
	phones.step(1)
	eq(_looks_count(1), 1, "100 ms after")


func test_party_and_looks_together_stay_at_ten_a_second() -> void:
	_room(1)
	# A wish in every picture of one second, 100 pictures of 10 ms.
	for i in 100:
		phones.looked(1, i % 2, "bow")
		party.set_length(5 if i % 2 == 0 else 3)
		phones.step(10)
	eq(_count(1) + _looks_count(1), 10, "messages in a second")


func test_a_join_is_told_to_everybody() -> void:
	_room(1)
	_settle()
	eq(_look_told(1), [0, "none", "bear", "0-------"], "alone")
	phones.came(2, 2)
	_settle()
	eq(_look_told(1), [0, "none", "bear", "00------"], "with the second")


func test_leaving_frees_the_color_and_the_rest_are_told() -> void:
	_room(2)
	_settle()
	phones.gone(2)
	_settle()
	eq(_look_told(1), [0, "none", "bear", "00------"], "away is not gone")
	party.step(Party.LOBBY_AWAY_MS)
	_settle()
	eq(_look_told(1), [0, "none", "bear", "0-------"], "removed")
	phones.looked(1, 1, "bow")
	_settle()
	eq(_look_told(1), [1, "bow", "cat", "-2------"], "the color is free to take")


func test_nothing_changed_sends_no_looks_and_makes_none() -> void:
	_room(2)
	_settle()
	var made := phones.made
	for i in 20:
		_tick()
	eq([phones.made - made, _looks_count(1), _looks_count(2)], [0, 1, 1], "quiet")


func test_a_wish_that_changes_nothing_is_still_answered() -> void:
	_room(2)
	_settle()
	phones.looked(1, 0, "none")
	_settle()
	eq([_looks_count(1), _looks_count(2)], [2, 1], "the asker alone")


func test_a_look_the_link_did_not_take_is_tried_again() -> void:
	_room(1)
	_settle()
	phones.looked(1, 3, "bow")
	taking = false
	_tick()
	taking = true
	_tick()
	eq(_look_told(1), [3, "bow", "dog", "---2----"], "told after all")


func test_play_again_keeps_looks_and_new_party_tells_them_again() -> void:
	_room(1)
	phones.looked(1, 3, "bow")
	_settle()
	phones.asked(1, "start", party.turn)
	party.start()
	_settle()
	party.end_party()
	_settle()
	party.start()
	_settle()
	var kept := party.player(1).look
	eq([kept.color, kept.hat, kept.animal], [3, "bow", "dog"], "kept by Play again")
	var told := _looks_count(1)
	party.end_party()
	party.fresh()
	_settle()
	eq(_looks_count(1) - told, 1, "told on the way back to the lobby")
	eq(_look_told(1), [3, "bow", "dog", "---2----"], "as it was")


## "00------": colors 0 and 1 wear no hat. Anything else does not say these two players.
func test_heads_say_the_players_only_when_every_mark_agrees() -> void:
	_room(2)
	var cases := {"00------": true, "01------": false,"0-------": false, "011-----": false, "10------": false,
		"--------": false}
	for heads: String in cases:
		eq(Looks.says(heads, party.players), cases[heads], heads)


## Color, hat and animal of each player, in the players' order.
func _worn() -> Array:
	return party.players.map(func(p: Player) -> Array: return [p.look.color, p.look.hat, p.look.animal])


func test_a_remembered_look_whose_color_is_taken_keeps_the_hat_on_a_free_color() -> void:
	_room(3)
	# The first look after the welcome is the remembered one; color 1 is player 2's.
	phones.looked(3, 1, "party")
	eq(_worn(), [[0, "none", "bear"], [1, "none", "cat"], [2, "party", "cat"]],
		"the joiner's own color, the remembered hat")


func test_a_later_pick_of_a_taken_color_changes_nothing() -> void:
	_room(2)
	# Told the looks: from here on a look is a pick.
	_settle()
	phones.looked(2, 0, "party")
	eq(_worn(), [[0, "none", "bear"], [1, "none", "cat"]], "a pick is refused whole")


func test_a_phone_welcomed_again_says_its_remembered_look_anew() -> void:
	_room(2)
	_settle()
	phones.gone(2)
	phones.came(2, 2)
	phones.looked(2, 0, "cap")
	# The animal is the remembered one too: a look for color 0 is a bear.
	eq(_worn(), [[0, "none", "bear"], [1, "cap", "bear"]], "the hat, on the color they have")
