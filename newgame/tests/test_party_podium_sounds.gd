## A Rally's ending with everything on, from the line to the results: what is heard, in which order and
## when. The times are the ending's clock (6 s, its rockets leave at 1.48, 2.1 and 2.72 s); a picture is 100 ms.
extends "res://tests/party_sounds_case.gd"

const Words := preload("res://scripts/party/screens/hosts_rally_words.gd")

## The pictures that first show each rocket: a burst opens at 2.1, 2.72 and 3.34 s and its rocket climbs 0.62 s.
const ROCKETS: Array[Array] = [["firework", 1500], ["firework_crackle", 2100], ["firework_rain", 2800]]
## An engine fades in 0.4 s; one picture more.
const ENGINES_GONE_MS := 500

## What started since the race was over, as [sound's kind, the ending's clock in ms, -1 after it].
var _after: Array[Array] = []


# A Rally for `count` players up to the picture in which the race is over: `driven` by the computer, or ended by the
# rules for a test of what comes after it.
func _to_the_line(count: int, podium := true, driven := false) -> void:
	var choices := Choices.current()
	choices.sounds = 60
	choices.volume = 60
	choices.voices = true
	players = count
	await _to_card()
	if not podium:
		page.host.party_host.podium_ms = 0
	_listen()
	_party().kinds = [Result.Game.RALLY] as Array[int]
	_party().length = 1
	await _in_phase(Party.Phase.GAME)
	if not driven:
		await _end_race()
	await _until(func() -> bool: return _session().race_over() or (not podium and _party().phase != Party.Phase.GAME),
		"the race is over")
	_after.clear()
	_gate().effects.player.started.connect(
		func(kind: StringName, _path: String) -> void: _after.append([String(kind), _clock_ms()]))


func _clock_ms() -> int:
	var clock := page.host.party_host.podium
	return -1 if clock == null or _party().phase != Party.Phase.GAME else clock.at_ms


func _pictures_on(count: int) -> void:
	for i in count:
		await _picture()


func _fireworks() -> int:
	return _after.filter(func(entry: Array) -> bool: return String(entry[0]).begins_with("firework")).size()


func _engines() -> int:
	var out := 0
	for id: String in _session().sim.cars:
		out += _gate().effects.engines.sounding(id).size()
	return out


func _rally_piece() -> String:
	var piece := Choices.current().piece_for("rally", MusicList.shared())
	return MusicList.shared().path_of(piece)


# A car's tires, a bolt and the rules' events, which the race would be heard by.
func _race_noises() -> void:
	var id: String = _session().players[0].id
	var car: RallyCar = _session().sim.cars[id]
	car.bolts += 1
	car._drift_dir = Steer.Kind.LEFT
	var events: Array[RallySimEvent] = []
	for kind in SENT:
		events.append(RallySimEvent.new(id, kind))
	page.host.party_host.race.happened.emit(events)


func test_from_the_line_to_the_results() -> void:
	await _to_the_line(PLAYERS, true, true)
	var said_at_line := _said.size()
	var engines_at_line := _engines()
	check(engines_at_line > 0, "an engine still runs at the line: it is not cut")
	var late_engines := 0
	var pieces: Dictionary[String, bool] = {}
	var engines: Dictionary[int, int] = {}
	for i in MOST_PICTURES:
		if _party().phase != Party.Phase.GAME:
			break
		if _clock_ms() == 3000:
			_race_noises()
		await _picture()
		var at := _clock_ms()
		if at >= 0:
			engines[at] = _engines()
		if at >= ENGINES_GONE_MS:
			late_engines += _engines()
		if _party().phase == Party.Phase.GAME:
			pieces[_gate().player.playing_path()] = true
	check(engines.get(100, 0) > 0, "the engines fade into the first picture: %s" % [engines.get(100)])
	eq(late_engines, 0, "no engine from 0.5 s on")
	eq(_party().phase, Party.Phase.RESULTS, "the results")
	for i in 20:
		await _picture()
	eq(pieces.keys(), [_rally_piece()], "the race's piece plays on to the podium's end, no gap and no other")
	eq(_gate().player.playing_path().get_file(), "town-1.ogg", "then the results' own (the owner's choice, Jan 1)")
	eq(_after, ROCKETS, "each rocket as it leaves, and nothing of the race")
	eq(_sounds.get(EffectsList.FINISH, 0), 1, "the finish crowd at the line, once")
	eq(_wins(), 1, "one winner's line: %s" % [_said])
	var later: Array = _said.slice(said_at_line).filter(
		func(slug: String) -> bool: return not slug.ends_with("-wins") and slug != Words.WHAT_A_RACE)
	eq(later, [], "no race line once the podium stands")


func test_skipped_before_the_first_rocket_there_is_no_firework() -> void:
	await _to_the_line(PLAYERS)
	await _until(func() -> bool: return _clock_ms() >= 1300, "the ending")
	check(page.host.party_host.podium.press(), "skipped")
	await _in_phase(Party.Phase.RESULTS)
	await _pictures_on(30)
	eq(_fireworks(), 0, "no rocket was seen")


func test_skipped_with_a_rocket_in_the_air_no_other_leaves() -> void:
	await _to_the_line(PLAYERS)
	await _until(func() -> bool: return _clock_ms() >= 1600, "the first rocket")
	check(page.host.party_host.podium.press(), "skipped")
	await _in_phase(Party.Phase.RESULTS)
	await _pictures_on(30)
	eq(_fireworks(), 1, "only the one that had left")


func test_a_pause_holds_the_rockets_and_each_comes_once() -> void:
	await _to_the_line(PLAYERS)
	await _until(func() -> bool: return _clock_ms() >= 1300, "the ending")
	check(Asks.take(_party(), Party.SCREEN, Asks.What.PAUSE, _party().turn), "paused")
	await _pictures_on(40)
	eq(_fireworks(), 0, "paused")
	check(Asks.take(_party(), Party.SCREEN, Asks.What.GO_ON, _party().turn), "on")
	await _in_phase(Party.Phase.RESULTS)
	await _pictures_on(30)
	eq(_fireworks(), 3, "each once")


func test_ended_or_left_before_the_first_rocket_there_is_no_firework() -> void:
	await _to_the_line(PLAYERS)
	await _until(func() -> bool: return _clock_ms() >= 1300, "the ending")
	check(Asks.take(_party(), Party.SCREEN, Asks.What.PAUSE, _party().turn), "paused")
	check(Asks.take(_party(), Party.SCREEN, Asks.What.END, _party().turn), "ended")
	await _pictures_on(30)
	eq(_fireworks(), 0, "the party ended")
	page.go_back()
	await settle()
	check(page.host == null, "on the title")
	eq(_gate().effects.player.sounding(EffectsList.FIREWORK).size(), 0, "nothing left")


## What bursts is heard, a computer car's win too; the results, which then name nobody, add none.
func test_a_computer_car_s_win_has_its_rockets_heard() -> void:
	await _to_the_line(1)
	await _until(func() -> bool: return _clock_ms() >= 500, "the ending")
	var places: Array[int] = _party().ending.places
	places.erase(0)
	places.push_front(0)
	await _in_phase(Party.Phase.RESULTS)
	await _pictures_on(30)
	eq(_fireworks(), 3, "with the bursts")


func test_a_rally_without_an_ending_has_the_firework_at_the_results() -> void:
	await _to_the_line(PLAYERS, false)
	await _in_phase(Party.Phase.RESULTS)
	await _pictures_on(30)
	eq(_sounds.get(EffectsList.FIREWORK, 0), 1, "once, at the results")

