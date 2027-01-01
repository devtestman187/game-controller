## A Rally ended by rally_end.gd is, for everything after it, the race driven from the start to the line in that order:
## the result, the points, the prizes and every word but the race's times on every page up to the next game's. Each
## comparison drives one whole race.
extends "res://tests/party_evening_trouble_case.gd"

const Result := preload("res://scripts/party/party_result.gd")
## So that a driven race is the same one each time.
const RACE_SEED := 5


## Nobody named is one device alone, which plays here without a phone.
func to_the_race(names: Array[String]) -> void:
	if names.is_empty():
		await _alone_to_the_card()
	else:
		await open_big()
		big.host.rng.seed = RACE_SEED
		for wanted in names:
			await add_phone(wanted)
		await start_three_games()
	await to_phase(Party.Phase.GAME)


func _alone_to_the_card() -> void:
	NameFile.new().keep("Mia")
	big = await _page(Page.Kind.PHONE, PHONE_SIZE)
	await press(big, "Play")
	await press(big, "Done")
	await press(big, "Start")
	big.host.set_process(false)
	big.host.rng.seed = RACE_SEED
	one_quick_lap(big.host)
	await press(big, "Short")
	await press(big, "Start")
	var first: Array[int] = [Result.Game.RALLY, Result.Game.SHAPE_RACE]
	party().kinds = first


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


## With a `leaver`, the last phone goes away in both races and is counted gone before anyone is home.
func check_ended_is_driven(names: Array[String], leaver := false) -> void:
	await to_the_race(names)
	if leaver:
		await leave(phones[-1])
		eq(big.host.party_host.race.session.sim.finish_ticks.size(), 0, "cars home as the phone counts as gone")
	await to_phase(Party.Phase.RESULTS)
	var sim := big.host.party_host.race.session.sim
	for id: String in sim.cars:
		check(sim.finish_ticks.has(id), "%s drove over the line, of %s" % [id, sim.finish_ticks])
	var driven := await _all_said()
	unmount()
	OS.add_logger(_errors)
	# Else the second party asks whether to go on with the first.
	NetSavedJson.remove(NetHostPage.default_save_path)
	await to_the_race(names)
	if leaver:
		await leave(phones[-1])
	var places: Array[int] = []
	places.assign(driven["places"])
	await finish_race(places)
	var ended := await _all_said()
	check(places.size() >= 2, "a race of cars: %s" % [places])
	for what: String in driven:
		eq(ended[what], driven[what], "%d phones, %s" % [names.size(), what])
