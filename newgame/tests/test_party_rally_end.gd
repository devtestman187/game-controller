## The ended Rally against the driven one (party_rally_end_case.gd) for two phones and for one against the computers, and
## that an ended race has the order asked for. Three and four phones are in test_party_rally_end_more.gd.
extends "res://tests/party_rally_end_case.gd"


func test_two_phones_ended_race_is_the_driven_one() -> void:
	await check_ended_is_driven(["Leo", "Mia"])


func test_one_phones_ended_race_against_computers_is_the_driven_one() -> void:
	await check_ended_is_driven(["Leo"])


## Places 1 to 3 give 3, 2 and 1 points, whoever stood in front on the grid.
func test_the_order_is_the_one_asked_for() -> void:
	await to_the_race(["Leo", "Mia", "Sam"])
	await finish_race([3, 1, 2])
	await to_phase(Party.Phase.RESULTS)
	eq(party().last_result.places, [3, 1, 2] as Array[int], "places")
	eq(party().players.map(func(player: Party.Player) -> int: return player.points), [2, 1, 3], "points by seat")
	var ticks := big.host.party_host.race.session.sim.finish_ticks
	check(ticks["s3"] < ticks["s1"] and ticks["s1"] < ticks["s2"], "each over the line in its own step: %s" % [ticks])


## One phone, and a computer car between it and the winner.
func test_computer_cars_take_the_places_of_the_zeros() -> void:
	await to_the_race(["Leo"])
	await finish_race([0, 0, 1, 0])
	await to_phase(Party.Phase.RESULTS)
	eq(party().last_result.places, [0, 0, 1, 0] as Array[int], "places")
	eq(party().players[0].points, 1, "third place")
