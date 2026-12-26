## The picks on the link: the asks pick_0 to pick_3, refused until there is a phase to pick in, and "picks" in "looks".
extends "res://tests/party_case.gd"

const Looks := preload("res://scripts/party/party_looks.gd")
const Message := preload("res://scripts/join/message.gd")

const PICKS: Array[Asks.What] = [Asks.What.PICK_0, Asks.What.PICK_1, Asks.What.PICK_2, Asks.What.PICK_3]


func test_the_words_are_in_the_order_of_what_can_be_asked() -> void:
	for i in PICKS.size():
		eq(Message.WHATS.find("pick_%d" % i), int(PICKS[i]), "pick_%d" % i)


func test_no_pick_is_taken_in_any_phase_there_is() -> void:
	for party: Party in [_party(2), _at_card(2), _at_game(2)]:
		var turn := party.turn
		for what in PICKS:
			for actor: int in [1, Party.SCREEN]:
				check(not _ask(party, actor, what), "pick %d by %d in phase %d" % [what, actor, party.phase])
		eq(party.turn, turn, "nothing happened")


## Three joiners have the colors 0, 1 and 2.
func test_picks_says_each_colors_pick() -> void:
	var party := _party(3)
	var pick_of: Dictionary[int, int] = {1: 0, 3: 3}
	eq(Looks.picks(party.players, pick_of), "0-3-----", "players 1 and 3 picked")
	eq(Looks.picks(party.players, {}), "--------", "nobody picked")


func test_picks_said_are_compared_without_building_them() -> void:
	var party := _party(3)
	var pick_of: Dictionary[int, int] = {1: 0, 3: 3}
	check(Looks.says_picks("0-3-----", party.players, pick_of), "as said")
	for said: String in ["1-3-----", "0-------", "003-----", "0-3----1", ""]:
		check(not Looks.says_picks(said, party.players, pick_of), "not: " + said)
	check(Looks.says_picks("--------", party.players, {}), "nobody")
