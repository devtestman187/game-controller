## The sides' page over the real link: two phones hear of it, trade places and go on to the card.
extends "res://tests/party_link_case.gd"

## 0.5 s of pictures, the page's first moment, and a picture more.
const FRESH_PICTURES := 6


func test_two_phones_trade_places_and_are_ready() -> void:
	open_party_of(["Mia", "Leo"] as Array[String])
	var offered: Array[int] = [Result.Game.SHAPE_RACE]
	hosting.party.offered = offered
	tap(phones[0], "ready")
	tap(phones[1], "ready")
	tap(phones[0], "start")
	eq(hosting.party.phase, Party.Phase.GOAL, "the goal")
	hosting.party.next_step()
	settle(FRESH_PICTURES)
	eq(phones[0].party().phase, "teams", "the phone is told")
	var before: String = phones[0].looks().picks
	var words: Array[String] = ["pick_0", "pick_1"]
	var mine := 0 if before.begins_with("0") else 1
	tap(phones[0], words[1 - mine])
	tap(phones[1], words[mine])
	var traded := "10------" if before == "01------" else "01------"
	eq(phones[0].looks().picks, traded, "the first phone's picks")
	eq(phones[1].looks().picks, traded, "the second phone's picks")
	tap(phones[0], "ready")
	tap(phones[1], "ready")
	eq(hosting.party.phase, Party.Phase.CARD, "all ready")
