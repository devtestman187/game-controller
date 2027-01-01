## The one whole race of the party's pages that is as long as a new player's: five laps at the normal speed, driven from
## the card to the line with a phone that reads along, and its results. The other party tests drive one quick lap.
extends "res://tests/party_whole_case.gd"

const LAPS := 5
const LAPS_SAID: Array[String] = ["1 of 5", "2 of 5", "3 of 5", "4 of 5", "5 of 5"]


func test_a_race_of_five_laps_is_driven_home_and_every_lap_is_said() -> void:
	await open_big()
	whole_races(big.host)
	await add_phone("Mia")
	await start_three_games()
	if not await to_phase(Party.Phase.GAME):
		return
	var session := big.host.party_host.race.session
	eq(session.sim.settings.laps, LAPS, "the race's laps")
	var said := _laps_said_to_the_end()
	eq(said, LAPS_SAID, "the laps on the phone")
	# By their own driving: neither the last call nor the rules' stop ended it.
	for id: String in session.sim.cars:
		eq(session.sim.cars[id].laps_completed, LAPS, "laps of " + id)
		check(session.sim.finish_ticks.has(id), id + " is over the line")
	await to_phase(Party.Phase.RESULTS)
	check(big.results_page.is_visible_in_tree(), "the results on the big screen")
	check(joining(phones[0]).phone.pages.results.is_visible_in_tree(), "and on the phone")


## What the phone's race page said of the lap, each once, until the race was over.
func _laps_said_to_the_end() -> Array[String]:
	var session := big.host.party_host.race.session
	var page := joining(phones[0]).phone.player.race
	var said: Array[String] = []
	for i in WHOLE_RACE_PICTURES:
		if session.race_over():
			break
		tick(FRAME_MS)
		var lap := page.chip_texts()[1]
		if not said.has(lap):
			said.append(lap)
	return said
