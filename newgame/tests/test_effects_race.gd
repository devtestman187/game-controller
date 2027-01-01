## The race's short sounds through the gate and the real shell: which moment plays which, whose car is heard, and that
## listening takes nothing from the race. The sounds are tones made here.
extends "res://tests/music_case.gd"

const EffectsGate := preload("res://scripts/party/screens/effects_gate.gd")
const RaceSession := preload("res://scripts/race/race_session.gd")
const RaceSounds := preload("res://scripts/party/screens/race_sounds_gate.gd")
const RaceOptions := preload("res://scripts/race/race_options.gd")
const RacePlayer := preload("res://scripts/race/race_player.gd")
const HostRace := preload("res://scripts/join/host_race.gd")
const RallyCar := preload("res://scripts/rally/rally_car.gd")
const RallySimEvent := preload("res://scripts/rally/rally_sim_event.gd")
const Driver := preload("res://scripts/rally/rally_driver.gd")

const SHORT: Array[String] = ["bump", "hedge", "takeoff", "landing", "boost", "bolt", "count", "go"]

## Each sound's kind, in the order the sounds started.
var _told: Array[String] = []


func _init() -> void:
	super()
	EffectsGate.default_loader = func() -> MusicLoader: return FakeLoader.new()


func _effects() -> EffectsGate:
	return _gate().effects


func _listen() -> void:
	_told.clear()
	_effects().player.set_process(false)
	_effects().player.started.connect(func(kind: StringName, _path: String) -> void: _told.append(String(kind)))


func _session() -> RaceSession:
	return page.host.party_host.race.session


func _short_told() -> Array[String]:
	return _told.filter(func(kind: String) -> bool: return SHORT.has(kind))


## Pictures of 0.1 s, the sounds' time passing with them.
func _run_for(pictures: int) -> void:
	for i in pictures:
		page.host.picture(FRAME_MS)
		_effects().player.step(FRAME_MS / 1000.0)
	await settle()


## A party of `count` past the start count, its players at the wheel, and nothing sounding.
func _in_race(count := 1) -> void:
	players = count
	await _to_card()
	_listen()
	await _to_phase(Party.Phase.GAME)
	await _run_for(DRIVING_PICTURES)
	for player in _session().players:
		_session().set_away(player.id, false)
	_effects().player.stop_all()
	_effects().player.step(1.0)
	_told.clear()


func _mine() -> String:
	return _session().players[0].id


func _computer() -> String:
	return _session().drivers.keys()[0]


## One rule step's event, then a picture; the time before it lets every limit pass.
func _happens(kind: RallyCar.Event, id: String, other := "") -> Array[String]:
	_effects().player.step(1.1)
	_told.clear()
	var event := RallySimEvent.new(id, kind)
	event.other_id = other
	page.host.party_host.race.happened.emit([event] as Array[RallySimEvent])
	await settle()
	# A tire or the gravel of the moving cars is not this file's.
	return _short_told()


func test_each_moment_of_a_watched_car_plays_its_sound_once() -> void:
	await _in_race()
	var wanted: Dictionary[RallyCar.Event, String] = {RallyCar.Event.BUMP: "bump",
		RallyCar.Event.WALL_BUMP: "hedge", RallyCar.Event.TAKEOFF: "takeoff", RallyCar.Event.LANDING: "landing",
		RallyCar.Event.RELEASE_BOOST: "boost", RallyCar.Event.PAD_BOOST: "boost"}
	for kind in wanted:
		eq(await _happens(kind, _mine()), [wanted[kind]] as Array[String], wanted[kind])
	eq(await _happens(RallyCar.Event.DRIFT_TIER_1, _mine()), [] as Array[String], "a drift's tier has none")


func test_a_computer_car_and_a_stand_in_are_not_heard() -> void:
	await _in_race()
	eq(await _happens(RallyCar.Event.LANDING, _computer()), [] as Array[String], "a computer car")
	_session().set_away(_mine(), true)
	eq(await _happens(RallyCar.Event.LANDING, _mine()), [] as Array[String], "the computer stands in")
	_session().set_away(_mine(), false)
	eq(await _happens(RallyCar.Event.LANDING, _mine()), ["landing"] as Array[String], "the player is back")


func test_a_bump_counts_for_either_car_and_sounds_once() -> void:
	await _in_race(2)
	var other := _session().players[1].id
	eq(await _happens(RallyCar.Event.BUMP, _mine(), other), ["bump"] as Array[String], "two of ours")
	_session().set_away(other, true)
	eq(await _happens(RallyCar.Event.BUMP, other, _mine()), ["bump"] as Array[String], "ours is bumped")
	eq(await _happens(RallyCar.Event.BUMP, _mine(), other), ["bump"] as Array[String], "ours bumps")
	_session().set_away(_mine(), true)
	eq(await _happens(RallyCar.Event.BUMP, _mine(), other), [] as Array[String], "neither")


func test_a_bolt_collected_by_a_watched_car_sounds_once() -> void:
	await _in_race()
	for id: String in [_computer(), _mine()]:
		_effects().player.step(1.1)
		_told.clear()
		var car: RallyCar = _session().sim.cars[id]
		car.bolts += 1
		await settle()
		eq(_told.count("bolt"), 0 if id == _computer() else 1, id)
		await settle()
		eq(_told.count("bolt"), 0 if id == _computer() else 1, id + " once")


func test_the_race_for_one_hears_its_own_car_only() -> void:
	var options := RaceOptions.new()
	var people: Array[RacePlayer] = [RacePlayer.new("a"), RacePlayer.new("b")]
	var session := RaceSession.new(options, 5, people)
	var gate := EffectsGate.new()
	tree.root.add_child(gate)
	gate.player.set_process(false)
	gate.player.set_volume(60)
	gate.player.load_ahead()
	gate.player.step(0.0)
	_told.clear()
	gate.player.started.connect(func(kind: StringName, _path: String) -> void: _told.append(String(kind)))
	var race := RaceSounds.new(gate.player)
	race.picture(session, true, 0)
	gate.player.step(1.0)
	_told.clear()
	race.hear([RallySimEvent.new("b", RallyCar.Event.LANDING)] as Array[RallySimEvent])
	var other: RallyCar = session.sim.cars["b"]
	other.bolts += 1
	race.picture(session, true, 0)
	eq(_short_told(), [] as Array[String], "the other player's car")
	race.hear([RallySimEvent.new("a", RallyCar.Event.LANDING)] as Array[RallySimEvent])
	var mine: RallyCar = session.sim.cars["a"]
	mine.bolts += 1
	race.picture(session, true, 0)
	eq(_short_told(), ["bolt", "landing"] as Array[String], "its own")
	tree.root.remove_child(gate)
	gate.free()


## The count chip's words (the page's own game pages), read at the picture in which a count or the start sounds.
func _heard_with_words(pictures: int) -> Array[String]:
	var out: Array[String] = []
	for i in pictures:
		var before := _told.size()
		page.host.picture(FRAME_MS)
		_effects().player.step(FRAME_MS / 1000.0)
		for kind: String in _told.slice(before):
			if kind == "count" or kind == "go":
				var chip := page._game.rally.hud.count_chip
				out.append("%s %s %s" % [kind, chip.label.text, chip.visible])
	await settle()
	return out


## As Pause's own button asks: the host then starts the count again.
func _go_on() -> void:
	check(page.host.party_host.ask(Asks.What.GO_ON, _party().turn), "going on")


## From the card into the first picture of the race.
func _into_race() -> void:
	await _to_card()
	_listen()
	for i in MOST_PICTURES:
		if _party().phase == Party.Phase.GAME:
			break
		page.host.picture(FRAME_MS)
		_effects().player.step(FRAME_MS / 1000.0)
	eq(_party().phase, Party.Phase.GAME, "into the race")


func test_the_count_and_go_sound_on_the_pictures_that_show_them() -> void:
	await _to_card()
	_listen()
	var heard := await _heard_with_words(DRIVING_PICTURES)
	eq(heard, ["count 3 true", "count 2 true", "count 1 true", "go Go! true"] as Array[String], "once each")


func test_a_pause_in_the_start_count_counts_again() -> void:
	await _into_race()
	# 1.5 s more: the count shows 2.
	await _run_for(15)
	eq(_told.count("count"), 2, "3 and 2")
	if not await _paused_by(Party.SCREEN):
		return
	_told.clear()
	await _run_for(20)
	eq(_short_told(), [] as Array[String], "held")
	_go_on()
	await _run_for(45)
	eq([_told.count("count"), _told.count("go")], [3, 1], "3, 2, 1 and Go! again")


func test_a_pause_while_driving_has_the_count_and_no_go() -> void:
	await _in_race()
	if not await _paused_by(Party.SCREEN):
		return
	await _run_for(5)
	eq(_short_told(), [] as Array[String], "held")
	_go_on()
	await _run_for(45)
	eq([_told.count("count"), _told.count("go")], [3, 0], "3, 2, 1")


func test_a_new_race_cuts_what_the_old_one_still_sounds() -> void:
	await _in_race()
	await _happens(RallyCar.Event.PAD_BOOST, _mine())
	eq(_effects().player.sounding(&"boost").size(), 1, "sounding")
	# "Play again" puts another session in the same host race.
	page.host.party_host.race.session = RaceSession.new(RaceOptions.new(), 7, _session().players)
	await settle()
	eq(_effects().player.sounding(&"boost").size(), 0, "nothing left over")


func test_a_finished_race_and_its_results_have_no_new_short_sound() -> void:
	await _in_race()
	for i in MOST_PICTURES:
		page.host.picture(FRAME_MS)
		if _party().phase != Party.Phase.GAME:
			break
	await _pictures(2)
	eq(_party().phase, Party.Phase.RESULTS, "raced to the end")
	eq(await _happens(RallyCar.Event.LANDING, _mine()), [] as Array[String], "a race that is over")


# The signal is a copy: the session's own list, which the picture takes, stays whole.
func test_telling_the_events_takes_none_from_the_race() -> void:
	var race := HostRace.new(func(_seat: int, _message: Object) -> bool: return true)
	race.joined(1, 1)
	var options := RaceOptions.new()
	options.laps = 1
	check(race.start(options, 5), "started")
	var told: Array[RallySimEvent] = []
	race.happened.connect(func(events: Array[RallySimEvent]) -> void: told.append_array(events))
	race.gone(1) # the computer drives every car
	for i in 60 * 120:
		if race.session.race_over():
			break
		race.step(16, 1.0 / 60.0)
	check(told.size() > 5, "a race has events: %d" % told.size())
	eq(race.session.take_events().size(), told.size(), "the picture's list is whole")


# Runs a lone race at 30 pictures a second, telling the gate each step's events, and returns where every car stood.
func _run(gate: EffectsGate) -> Array[Vector3]:
	var options := RaceOptions.new()
	options.laps = 1
	var session := RaceSession.new(options, 5, [RacePlayer.new("you")] as Array[RacePlayer])
	var out: Array[Vector3] = []
	var race: RaceSounds = null if gate == null else RaceSounds.new(gate.player)
	# The computer's driver at the player's arrows, so that the car counts as watched and drifts.
	var driver := Driver.new("you", RaceOptions.DRIVER_STRENGTH_DEFAULT, 100)
	for picture in 30 * 120:
		if session.race_over():
			break
		session.set_input("you", driver.steer(session.sim))
		var events := session.run_for(1.0 / 30.0)
		if gate != null:
			race.hear(events)
			race.picture(session, false, 0)
			gate.player.step(1.0 / 30.0)
		if picture % 30 == 0:
			for id: String in session.sim.cars:
				var car: RallyCar = session.sim.cars[id]
				out.append(Vector3(car.x, car.y, car.heading))
	return out


func test_a_race_with_and_without_the_short_sounds_is_the_same_race() -> void:
	var gate := EffectsGate.new()
	tree.root.add_child(gate)
	gate.player.set_process(false)
	gate.player.set_volume(60)
	gate.player.load_ahead()
	gate.player.step(0.0)
	_told.clear()
	gate.player.started.connect(func(kind: StringName, _path: String) -> void: _told.append(String(kind)))
	var quiet := _run(null)
	var heard := _run(gate)
	check(_told.has("count") and _told.has("go") and _told.has("tire"), "it was heard, a drift too: %s" % [_told])
	check(quiet.size() > 40, "a whole race: %d" % quiet.size())
	eq(heard, quiet, "every car's way")
	tree.root.remove_child(gate)
	gate.free()
