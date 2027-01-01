## The engines through the effects' gate and the real shell: when a party's race is heard, on which screen, and that
## hearing it changes nothing in the race. The loops are made tones that carry their file's name.
extends "res://tests/music_case.gd"

const EffectsGate := preload("res://scripts/party/screens/effects_gate.gd")
const Engines := preload("res://scripts/sound/engine_sounds.gd")
const RaceEngines := preload("res://scripts/party/screens/race_engines.gd")
const EngineTest := preload("res://tests/test_engines.gd")
const RaceSession := preload("res://scripts/race/race_session.gd")
const RaceOptions := preload("res://scripts/race/race_options.gd")
const RacePlayer := preload("res://scripts/race/race_player.gd")
const RallyCar := preload("res://scripts/rally/rally_car.gd")
const NameFile := preload("res://scripts/party/name_file.gd")
const EngineList := preload("res://scripts/sound/engine_list.gd")
const JoinParty := preload("res://scripts/join/join_party.gd")


func _init() -> void:
	super()
	EffectsGate.default_loader = func() -> MusicLoader: return EngineTest.NamedLoader.new()


func _effects() -> EffectsGate:
	return _gate().effects


func _engines() -> Engines:
	return _effects().engines


func _session() -> RaceSession:
	return page.host.party_host.race.session


func _mine(i := 0) -> String:
	return _session().players[i].id


func _on(id: String) -> int:
	return _engines().sounding(id).size()


## Every engine that sounds, whoever's.
func _all() -> int:
	var out := 0
	for id: String in _session().sim.cars:
		out += _on(id)
	return out


## Pictures of 0.1 s, the engines' time passing with them.
func _run_for(pictures: int) -> void:
	for i in pictures:
		page.host.picture(FRAME_MS)
		_engines().step(FRAME_MS / 1000.0)
	await settle()


func _in_race(count := 1, kind := Page.Kind.BIG) -> void:
	players = count
	await _to_card(SCREENS[1], kind)
	_engines().set_process(false)
	await _to_phase(Party.Phase.GAME)
	await _run_for(DRIVING_PICTURES)


func test_the_loops_are_asked_for_with_the_lobby_and_not_on_the_title() -> void:
	await _open_page()
	var loader := _engines().loader as EngineTest.NamedLoader
	eq(loader.asked.size(), 0, "on the title")
	page.title.main.pressed.emit()
	await settle()
	eq(loader.asked.size(), 48, "with the lobby")


# A phone's party has its owner in it from its first picture: their animal's 6 loops come first.
func test_the_engine_of_who_is_there_as_the_party_opens_is_asked_for_first() -> void:
	NameFile.new().keep("Mia")
	_save = HostPage.default_save_path
	HostPage.default_save_path = run_path("engines_first.json")
	# Another animal than the first of the list, whose engine comes first when nobody is there.
	eq(JoinParty.new().wish(5, "none", Callable(), "dino"), OK, "the look kept")
	await _open_page(Page.Kind.PHONE, SCREENS[0])
	await _press(page.title, "Play")
	await _press(page, "Done")
	await settle()
	eq(_party().players.size(), 1, "in the party")
	eq(_party().players[0].look.animal, "dino", "the animal")
	var loader := _engines().loader as EngineTest.NamedLoader
	eq(loader.asked.slice(0, 6), EngineList.paths("jet"), "asked for first")
	eq(loader.asked.size(), 48, "and the rest after them")


func test_each_person_s_car_has_its_engine_from_the_count_on() -> void:
	players = 2
	await _to_card()
	_engines().set_process(false)
	await _to_phase(Party.Phase.GAME)
	check(_session().countdown_left_s() > 0.0, "counting")
	_engines().step(0.0)
	for i in 2:
		var nodes := _engines().sounding(_mine(i))
		eq(nodes.size(), 1, "standing: one loop for player %d" % i)
		if not nodes.is_empty():
			check(nodes[0].stream.resource_name.ends_with("-1"), "the standing loop")
			eq(nodes[0].bus, &"Effects", "the bus")
	await _run_for(DRIVING_PICTURES)
	# Cruising or slowed, never computer cars, and nobody's phone is here: the computer stands in and is heard.
	check(_session().is_away(_mine()), "the computer drives")
	check(_on(_mine(0)) > 0 and _on(_mine(1)) > 0, "heard while it stands in")
	eq(_all(), _on(_mine(0)) + _on(_mine(1)), "no other car")


func _press(on: Control, node_name: String) -> void:
	var button := on.find_child(node_name, true, false) as Button if on != null else null
	check(button != null, "a button " + node_name)
	if button != null:
		button.pressed.emit()
	await settle()


# "Play here": the race for one on a phone's own screen.
func test_a_phone_that_plays_here_hears_its_own_engine() -> void:
	NameFile.new().keep("Mia")
	_save = HostPage.default_save_path
	HostPage.default_save_path = run_path("engines_alone.json")
	await _open_page(Page.Kind.PHONE, SCREENS[0])
	await _press(page.title, "Play")
	await _press(page, "Done")
	await _press(page.lobby, "Start")
	page.host.set_process(false)
	_engines().set_process(false)
	var rally: Array[int] = [Result.Game.RALLY]
	_party().offered = rally
	page.host.party_host.options.laps = 1
	await _press(page.setup, "Start")
	past_goal(_party())
	await _to_phase(Party.Phase.GAME)
	await _run_for(DRIVING_PICTURES)
	check(_on(_mine()) > 0, "its own")
	for id: String in _session().drivers:
		eq(_on(id), 0, "computer car " + id)


func test_a_pause_is_silent_and_the_count_after_it_stands() -> void:
	await _in_race()
	if not await _paused_by(Party.SCREEN):
		return
	await _run_for(5)
	eq(_all(), 0, "paused")
	check(page.host.party_host.ask(Asks.What.GO_ON, _party().turn), "going on")
	await _run_for(5)
	var nodes := _engines().sounding(_mine())
	eq(nodes.size(), 1, "one loop in the count")
	if not nodes.is_empty():
		check(nodes[0].stream.resource_name.ends_with("-1"), "standing: " + nodes[0].stream.resource_name)


func test_a_joined_phone_and_volume_nothing_are_silent() -> void:
	await _in_race()
	check(_all() > 0, "heard")
	_effects().follow(page.host, true, true, 60)
	eq(_all(), 0, "joined")
	_effects().follow(page.host, false, true, 60)
	_engines().step(0.1)
	check(_all() > 0, "back")
	_effects().follow(page.host, false, true, 0)
	eq(_all(), 0, "volume 0")


func test_the_results_have_no_engine() -> void:
	await _in_race()
	check(_all() > 0, "heard while racing")
	for i in MOST_PICTURES:
		page.host.picture(FRAME_MS)
		_engines().step(FRAME_MS / 1000.0)
		if _party().phase != Party.Phase.GAME:
			break
	await _run_for(5)
	eq(_party().phase, Party.Phase.RESULTS, "raced to the end")
	eq(_all(), 0, "silent 0.5 s into the results")


# A race left for another page: the engines fade over 0.4 s.
func test_the_engines_fade_when_the_race_is_left_without_ending() -> void:
	await _in_race()
	check(_all() > 0, "heard")
	_party().phase = Party.Phase.LOBBY
	_effects().follow(page.host, false, true, 60)
	_engines().step(0.2)
	check(_all() > 0, "fading")
	_engines().step(0.21)
	eq(_all(), 0, "gone")


# With no party left (the title), they stop at once, with no picture in between.
func test_the_engines_stop_at_once_when_the_party_is_gone() -> void:
	await _in_race()
	var ids: Array = _session().sim.cars.keys()
	check(_all() > 0, "heard")
	_effects().follow(null, false, true, 60)
	_engines().step(0.0)
	var left := 0
	for id: String in ids:
		left += _on(id)
	eq(left, 0, "silent")


func test_another_session_in_the_race_takes_the_engines_over() -> void:
	await _in_race()
	page.host.party_host.race.session = RaceSession.new(RaceOptions.new(), 7, _session().players)
	await settle()
	_engines().step(0.0)
	var nodes := _engines().sounding(_mine())
	eq(nodes.size(), 1, "from the count")
	if not nodes.is_empty():
		check(nodes[0].stream.resource_name.ends_with("-1"), "standing: " + nodes[0].stream.resource_name)


# Runs a race of four people at 30 pictures a second with the computer driving, and returns where every car stood.
func _run(engines: Engines, loops_seen: Array[int]) -> Array[Vector3]:
	var options := RaceOptions.new()
	options.laps = 1
	var people: Array[RacePlayer] = []
	for i in 4:
		people.append(RacePlayer.new("p%d" % i, i))
	var session := RaceSession.new(options, 5, people)
	var out: Array[Vector3] = []
	var reader := RaceEngines.new(engines)
	for i in 4:
		session.set_away("p%d" % i, true)
	for picture in 30 * 120:
		if session.race_over():
			break
		session.run_for(1.0 / 30.0)
		if engines != null:
			reader.follow(session, false, 0, false)
			engines.step(1.0 / 30.0)
			loops_seen.append(engines.sounding("p0").size() + engines.sounding("p3").size())
		if picture % 30 == 0:
			for id: String in session.sim.cars:
				var car: RallyCar = session.sim.cars[id]
				out.append(Vector3(car.x, car.y, car.heading))
	return out


func test_a_race_with_and_without_engines_is_the_same_race() -> void:
	var engines := Engines.new()
	engines.loader = EngineTest.NamedLoader.new()
	tree.root.add_child(engines)
	engines.set_process(false)
	engines.set_volume(60)
	engines.load_ahead()
	var loops_seen: Array[int] = []
	var quiet := _run(null, loops_seen)
	var heard := _run(engines, loops_seen)
	check(loops_seen.max() > 0, "the engines were heard")
	check(quiet.size() > 40, "a whole race: %d" % quiet.size())
	eq(heard, quiet, "every car's way")
	tree.root.remove_child(engines)
	engines.free()
