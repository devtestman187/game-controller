## A Rally ended by rally_end.gd is, for everything after it, the race driven from the start to the line in that order:
## the result, the points, the prizes and every word but the race's times on every page up to the next game's. Two whole
## races are driven here, which takes about 10 s.
extends "res://tests/party_evening_case.gd"

## So that a driven race is the same one each time.
const RACE_SEED := 5


func _to_the_race(names: Array[String]) -> void:
	await open_big()
	big.host.rng.seed = RACE_SEED
	for wanted in names:
		await add_phone(wanted)
	await start_three_games()
	await to_phase(Party.Phase.GAME)


## What the rules and the pages say of the game that has just ended, up to the board.
func _all_said() -> Dictionary:
	await to_phase(Party.Phase.RESULTS)
	var result := party().last_result
	var out := {"places": result.places.duplicate(), "away": result.away.duplicate(), "kind": result.kind,
		"gains": party().gains.duplicate(), "rewarded": party().rewarded.duplicate(), "results": _words_everywhere()}
	await press(big, "Next")
	await wait_for_town(big, party().players.size())
	pictures(MOMENT_SEEN_PICTURES)
	await heard()
	await wait_for_card("the moment")
	for phone in phones:
		await wait_for_lot(phone)
	out["moment"] = _words_everywhere()
	await go_on_after_moment(big)
	await wait_for_town(big, party().players.size())
	for phone in phones:
		await wait_for_lot(phone)
	out["board"] = _words_everywhere()
	out["players"] = party().players.map(func(player: Party.Player) -> Array:
		return [player.number, player.points, player.entries.map(func(entry: Entry) -> String: return entry.text()),
			player.rewards.map(func(reward: Reward) -> String: return "%s %s" % [reward.kind, reward.puzzle])])
	return out


## Every word in its order, with "a time" for each lap time and gap of the ranking ("0:17.9", "+0.8"): only how long the
## race took is another.
func _words_everywhere() -> Array:
	var time := RegEx.create_from_string("^(\\+|\\d+:)\\d+\\.\\d$")
	return ([big] + phones).map(func(page: Page) -> Array:
		return Array(texts(page)).map(func(said: String) -> String: return "a time" if time.search(said) else said))


func _check_ended_is_driven(names: Array[String]) -> void:
	await _to_the_race(names)
	var driven := await _all_said()
	unmount()
	OS.add_logger(_errors)
	# Else the second party asks whether to go on with the first.
	NetSavedJson.remove(NetHostPage.default_save_path)
	await _to_the_race(names)
	var places: Array[int] = []
	places.assign(driven["places"])
	await finish_race(places)
	var ended := await _all_said()
	check(places.size() >= 2, "a race of cars: %s" % [places])
	for what: String in driven:
		eq(ended[what], driven[what], "%d phones, %s" % [names.size(), what])


func test_two_phones_ended_race_is_the_driven_one() -> void:
	await _check_ended_is_driven(["Leo", "Mia"])


func test_one_phones_ended_race_against_computers_is_the_driven_one() -> void:
	await _check_ended_is_driven(["Leo"])


## Places 1 to 3 give 3, 2 and 1 points, whoever stood in front on the grid.
func test_the_order_is_the_one_asked_for() -> void:
	await _to_the_race(["Leo", "Mia", "Sam"])
	await finish_race([3, 1, 2])
	await to_phase(Party.Phase.RESULTS)
	eq(party().last_result.places, [3, 1, 2] as Array[int], "places")
	eq(party().players.map(func(player: Party.Player) -> int: return player.points), [2, 1, 3], "points by seat")
	var ticks := big.host.party_host.race.session.sim.finish_ticks
	check(ticks["s3"] < ticks["s1"] and ticks["s1"] < ticks["s2"], "each over the line in its own step: %s" % [ticks])


## One phone, and a computer car between it and the winner.
func test_computer_cars_take_the_places_of_the_zeros() -> void:
	await _to_the_race(["Leo"])
	await finish_race([0, 0, 1, 0])
	await to_phase(Party.Phase.RESULTS)
	eq(party().last_result.places, [0, 0, 1, 0] as Array[int], "places")
	eq(party().players[0].points, 1, "third place")
