## One number, one roster: the link numbers the players and the party takes its numbers.
extends "res://tests/party_case.gd"


## Every player as "number seat here", in number order.
func _roster(party: Party) -> Array[String]:
	var out: Array[String] = []
	for player in party.players:
		out.append("%d %d %s" % [player.number, player.seat, "here" if player.here else "away"])
	out.sort()
	return out


func test_the_links_number_is_the_players_number_and_raises_the_highest() -> void:
	var party := _party(0)
	var joiner := party.join(1, 7)
	eq(joiner.number if joiner != null else 0, 7, "number")
	eq(party.highest_number, 7, "highest")


## The link remembers a lapsed player, who comes back with an old number.
func test_a_lower_number_does_not_lower_the_highest() -> void:
	var party := _party(0)
	party.join(1, 7)
	party.join(2, 3)
	eq(party.highest_number, 7, "highest")
	eq(_roster(party), ["3 2 here", "7 1 here"] as Array[String], "players")


func test_a_number_below_1_is_refused() -> void:
	var party := _party(0)
	eq(party.join(1, 0) == null, true, "no number")
	eq(party.players.size(), 0, "players")


func test_a_known_number_is_that_player_back_on_the_given_seat() -> void:
	var party := _party(2)
	party.player(2).points = 3
	party.player(2).ready = true
	party.set_here(2, false)
	party.step(1000)
	var back := party.join(5, 2)
	eq(_roster(party), ["1 1 here", "2 5 here"] as Array[String], "players")
	eq(back == party.player(2), true, "the same player")
	eq([back.points, back.ready, back.away_ms] if back != null else [], [3, true, 0], "kept")


## The link has given an away player's seat to somebody new, so the party's copy of them goes.
func test_an_away_player_on_the_given_seat_is_removed() -> void:
	var party := _party(2)
	party.set_here(2, false)
	party.join(2, 3)
	eq(_roster(party), ["1 1 here", "3 2 here"] as Array[String], "newcomer")


func test_an_away_player_on_the_seat_a_known_player_takes_is_removed() -> void:
	var party := _party(3)
	party.set_here(1, false)
	party.set_here(3, false)
	party.join(1, 3)
	eq(_roster(party), ["2 2 here", "3 1 here"] as Array[String], "moved to seat 1")


func test_a_seat_with_a_player_who_is_here_is_refused_to_a_known_number() -> void:
	var party := _party(2)
	eq(party.join(1, 2) == null, true, "seat 1 is taken")
	eq(_roster(party), ["1 1 here", "2 2 here"] as Array[String], "nothing changed")


func test_outside_the_lobby_no_number_joins_known_or_new() -> void:
	var party := _at_card(2)
	party.set_here(2, false)
	eq(party.join(2, 2) == null, true, "known")
	eq(party.join(3, 3) == null, true, "new")
	eq(_roster(party), ["1 1 here", "2 2 away"] as Array[String], "nothing changed")
