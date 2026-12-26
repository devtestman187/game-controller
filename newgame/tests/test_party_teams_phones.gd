## The picks on the way to the phones: what "picks" in "looks" says where sides are picked, and that a change reaches
## every phone once.
extends "res://tests/party_phones_case.gd"

const FRESH_MS := 500
## Enough pictures for a phone's party news and then its looks, at most one message in 100 ms each.
const PICTURES := 5


## Phones 1, 2... with the colors 0, 1... on the sides' page of a Shape Race, past its first moment.
func _picking(count: int, kind := SHAPE, one_team := false) -> void:
	_room(count)
	var offered: Array[int] = [kind]
	party.offered = offered
	party.one_team = one_team
	_ask(party, Party.SCREEN, Asks.What.START)
	party.step(FRESH_MS)
	_settle()


func _settle() -> void:
	for i in PICTURES:
		_tick()


## What this phone was last told of everybody's picks.
func _picks(number: int) -> String:
	var at := looked_to.rfind(number)
	return "" if at < 0 else looked[at].picks


func _looks_to(number: int) -> int:
	return looked_to.count(number)


func test_every_phone_is_told_where_everybody_stands() -> void:
	_picking(2)
	check(_picks(1) in ["01------", "10------"], "one a side: " + _picks(1))
	eq(_picks(2), _picks(1), "the same for both")


## One against one trades only when both tap, so the first tap changes nothing.
func test_a_change_reaches_the_phones_once() -> void:
	_picking(2)
	var before := _picks(1)
	var other: Array[String] = ["pick_0", "pick_1"]
	var mine := 0 if before.begins_with("0") else 1
	var sent_before := _looks_to(1)
	phones.asked(1, other[1 - mine], party.turn)
	_settle()
	eq(_looks_to(1), sent_before, "a tap that moves nobody sends nothing")
	phones.asked(2, other[mine], party.turn)
	_settle()
	var traded := "10------" if before == "01------" else "01------"
	eq(_picks(1), traded, "1 is told")
	eq(_picks(2), traded, "2 is told")
	eq(_looks_to(1), sent_before + 1, "once")
	_settle()
	eq(_looks_to(1), sent_before + 1, "not again")


func test_one_team_is_told_as_one_side() -> void:
	_picking(3, SHAPE, true)
	eq(party.phase, Party.Phase.CARD, "no page")
	eq(_picks(1), "000-----", "all on one board")


func test_a_rally_has_no_picks() -> void:
	_picking(2, RALLY)
	eq(_picks(1), "--------", "nobody picks")


func test_the_picks_stay_for_the_card_and_go_with_a_new_party() -> void:
	_picking(2)
	var picked := _picks(1)
	check(picked in ["01------", "10------"], "picked: " + picked)
	_ask(party, Party.SCREEN, Asks.What.START)
	_settle()
	eq(_picks(1), picked, "on the card")
	party.step(Party.CARD_MS)
	_settle()
	eq([party.phase, _picks(1)], [Party.Phase.GAME, picked], "while playing")
	_ask(party, Party.SCREEN, Asks.What.END)
	_ask(party, Party.SCREEN, Asks.What.FRESH)
	_settle()
	eq(_picks(1), "--------", "in the new lobby")
