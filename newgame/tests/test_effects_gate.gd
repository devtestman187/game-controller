## The gate between the game and the sound effects: which moment of the race plays which sound, on which screen, and
## that listening changes nothing in the race. The sounds are tones made here.
extends "res://tests/music_case.gd"

const EffectsGate := preload("res://scripts/party/screens/effects_gate.gd")
const RaceSession := preload("res://scripts/race/race_session.gd")
const RaceSounds := preload("res://scripts/party/screens/race_sounds_gate.gd")
const RaceOptions := preload("res://scripts/race/race_options.gd")
const RacePlayer := preload("res://scripts/race/race_player.gd")
const RallyCar := preload("res://scripts/rally/rally_car.gd")
const Steer := preload("res://scripts/rally/steer.gd")

## Each sound's kind, in the order the sounds started.
var _told: Array[String] = []


func _init() -> void:
	super()
	EffectsGate.default_loader = func() -> MusicLoader: return FakeLoader.new()


func _effects() -> EffectsGate:
	return _gate().effects


func _listen() -> void:
	_told.clear()
	_effects().player.started.connect(func(kind: StringName, _path: String) -> void: _told.append(String(kind)))


func _times(kind: String) -> int:
	return _told.count(kind)


func _on(kind: StringName) -> int:
	return _effects().player.sounding(kind).size()


func _session() -> RaceSession:
	return page.host.party_host.race.session


## A party of `players` past the race's start count, the sounds heard from the card on.
func _in_race(count := 1) -> void:
	players = count
	await _to_card()
	_listen()
	await _to_phase(Party.Phase.GAME)
	await _to_driving()
	_effects().player.step(1.0)
	_phones_back()


## These players have no phone connected, so the host has the computer drive their cars.
func _phones_back() -> void:
	for player in _session().players:
		_session().set_away(player.id, false)


## The host stands, so what is set on a car stays until the next picture of the screen.
func _set_car(id: String, drifting: bool, on_grass: bool) -> void:
	var car: RallyCar = _session().sim.cars[id]
	# Written here: the rules reach a drift only after many steps of steering.
	car._drift_dir = Steer.Kind.LEFT if drifting else Steer.Kind.NONE
	car.edges.grass_side = 1.0 if on_grass else 0.0


func _calm() -> void:
	for id: String in _session().sim.cars:
		_set_car(id, false, false)
	await settle()
	_effects().player.step(1.0)


## Pictures on, and past the 0.15 s a drift has to hold before it sounds.
func _drift_on() -> void:
	await settle()
	_effects().player.step(0.15)
	await settle()


func _mine() -> String:
	return _session().players[0].id


func _computer() -> String:
	return _session().drivers.keys()[0]


func test_nothing_is_loaded_on_the_title_and_everything_with_the_lobby() -> void:
	await _open_page()
	var loader := _effects().player.loader as FakeLoader
	eq(loader.asked.size(), 0, "on the title")
	page.title.main.pressed.emit()
	await settle()
	# 3 fireworks, 3 tires, 2 gravels, 4 + 6 + 4 + 4 crowds and the race's 11 short ones.
	eq(loader.asked.size(), 37, "with the lobby")
	await settle()
	eq(loader.asked.size(), 37, "asked once")


func test_the_race_s_start_plays_the_opening_crowd_once_and_it_is_gone_after_go() -> void:
	await _to_card()
	_listen()
	await settle()
	eq(_times("crowd_opening"), 0, "the card")
	await _to_phase(Party.Phase.GAME)
	eq(_times("crowd_opening"), 1, "the count")
	check(_session().countdown_left_s() > 0.0, "still counting")
	await _to_driving()
	# The fade takes 0.3 s.
	_effects().player.step(0.31)
	eq(_on(&"crowd_opening"), 0, "gone after GO")
	eq(_times("crowd_opening"), 1, "once")


func test_the_first_car_to_finish_plays_the_finish_crowd_once() -> void:
	await _to_card()
	_listen()
	await _to_phase(Party.Phase.GAME)
	await _to_driving()
	eq(_times("crowd_finish"), 0, "not yet")
	for i in MOST_PICTURES:
		page.host.picture(FRAME_MS)
		_effects().follow(page.host, false, true, 60)
		if _party().phase != Party.Phase.GAME:
			break
	await _pictures(5)
	eq(_party().phase, Party.Phase.RESULTS, "raced to the end")
	eq(_times("crowd_finish"), 1, "once")
	eq(_on(&"tire") + _on(&"gravel"), 0, "the cars are heard no more")


func test_a_watched_car_s_skid_marks_sound_and_a_computer_car_s_do_not() -> void:
	await _in_race()
	await _calm()
	_told.clear()
	_set_car(_computer(), true, false)
	await _drift_on()
	eq(_times("tire"), 0, "a computer car")
	_set_car(_mine(), true, false)
	await _drift_on()
	eq(_times("tire"), 1, "the player's car")
	await _drift_on()
	eq(_times("tire"), 1, "one sound while it lasts")
	_set_car(_mine(), false, false)
	await settle()
	# The fade takes 0.12 s.
	_effects().player.step(0.13)
	eq(_on(&"tire"), 0, "faded out")


func test_a_drift_without_skid_marks_is_not_heard() -> void:
	await _in_race()
	await _calm()
	_told.clear()
	# On the grass there are no skid marks.
	_set_car(_mine(), true, true)
	await _drift_on()
	eq(_times("tire"), 0, "on the grass")


func test_every_player_s_car_drifts_aloud_but_two_sounds_at_most() -> void:
	await _in_race(3)
	await _calm()
	_told.clear()
	for player in _session().players:
		_set_car(player.id, true, false)
	await _drift_on()
	eq(_times("tire"), 2, "three drift")


## The computer drives an away player's car and ends each drift it did not want after one step: nobody steers it, and
## it would stutter.
func test_an_away_player_s_car_is_not_heard_drifting() -> void:
	await _in_race()
	await _calm()
	_told.clear()
	_session().set_away(_mine(), true)
	_set_car(_mine(), true, false)
	await _drift_on()
	eq(_times("tire"), 0, "the computer drives it")
	_session().set_away(_mine(), false)
	await _drift_on()
	eq(_times("tire"), 1, "the player is back")


func test_cars_on_the_gravel_are_one_loop() -> void:
	await _in_race()
	await _calm()
	_told.clear()
	_set_car(_computer(), false, true)
	await settle()
	eq(_times("gravel"), 1, "any car on the whole track's screen")
	_set_car(_mine(), false, true)
	await settle()
	eq(_times("gravel"), 1, "one loop for two")
	await _calm()
	eq(_on(&"gravel"), 0, "off")


## Slower than a tenth of its cruise speed, a car on the grass crunches nothing.
func test_a_car_that_barely_moves_has_no_gravel() -> void:
	await _in_race()
	await _calm()
	_told.clear()
	var car: RallyCar = _session().sim.cars[_mine()]
	car.speed = car.cruise * 0.09
	_set_car(_mine(), false, true)
	await settle()
	eq(_times("gravel"), 0, "at 9 %")
	car.speed = car.cruise * 0.11
	await settle()
	eq(_times("gravel"), 1, "at 11 %")


## A screen that shows the race for one hears its own car only.
func test_the_race_for_one_hears_its_own_car() -> void:
	var session := _lone_session()
	var gate := _gate_alone()
	_told.clear()
	gate.player.started.connect(func(kind: StringName, _path: String) -> void: _told.append(String(kind)))
	var race := RaceSounds.new(gate.player)
	var other: RallyCar = session.sim.cars[session.drivers.keys()[0]]
	other.edges.grass_side = 1.0
	race.picture(session, true, 0)
	eq(_times("gravel"), 0, "another car")
	var mine: RallyCar = session.sim.cars[session.players[0].id]
	mine.edges.grass_side = 1.0
	race.picture(session, true, 0)
	eq(_times("gravel"), 1, "its own")
	tree.root.remove_child(gate)
	gate.free()


func test_a_pause_stops_tires_and_gravel() -> void:
	await _in_race()
	_set_car(_mine(), true, false)
	_set_car(_computer(), false, true)
	await _drift_on()
	check(_on(&"tire") == 1 and _on(&"gravel") == 1, "heard")
	if not await _paused_by(Party.SCREEN):
		return
	eq(_on(&"tire") + _on(&"gravel"), 0, "paused")


func test_the_app_in_the_background_is_silent() -> void:
	await _in_race()
	_effects().play(&"firework")
	_effects().player.notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	var bus := AudioServer.get_bus_index("Effects")
	check(bus >= 0 and AudioServer.is_bus_mute(bus), "muted")
	_effects().player.notification(Node.NOTIFICATION_APPLICATION_RESUMED)
	check(bus >= 0 and not AudioServer.is_bus_mute(bus), "back")


func test_a_phone_that_joined_somebody_plays_nothing() -> void:
	await _open_page(Page.Kind.PHONE)
	_listen()
	page.title.main.pressed.emit()
	await settle()
	check(page.joining.is_open(), "joining")
	_effects().play(&"firework")
	await settle()
	eq(_told.size(), 0, "nothing")
	eq((_effects().player.loader as FakeLoader).asked.size(), 0, "nothing loaded")


func test_sounds_at_nothing_turns_the_effects_off() -> void:
	Choices.current().sounds = 0
	await _to_card()
	_listen()
	await _to_phase(Party.Phase.GAME)
	_effects().play(&"firework")
	eq(_told.size(), 0, "nothing")
	eq((_effects().player.loader as FakeLoader).asked.size(), 0, "nothing loaded")


## 4 dB under the music's 60%: 0.6 * 0.631 = 0.3786.
func test_the_music_makes_room_for_a_crowd_and_comes_back() -> void:
	await _open_page()
	page.title.main.pressed.emit()
	await settle()
	_effects().play(&"crowd_crown")
	_effects().player.step(0.1)
	await settle()
	check(absf(_bus_level() - 0.3786) < 0.001, "down: %f" % _bus_level())
	# The tone is 1 s long, and the way back takes 0.5 s.
	_effects().player.step(1.0)
	_effects().player.step(0.6)
	await settle()
	check(absf(_bus_level() - 0.6) < 0.001, "back: %f" % _bus_level())


func test_the_shape_race_has_none_of_the_race_s_sounds() -> void:
	await _to_card()
	_listen()
	_party().kinds = [Result.Game.SHAPE_RACE] as Array[int]
	eq(_party().kind(), Result.Game.SHAPE_RACE, "the other game")
	await _to_phase(Party.Phase.GAME)
	await _to_driving()
	eq(_told.size(), 0, "nothing: %s" % [_told])


func test_leaving_the_race_fades_the_cars_and_leaving_the_party_stops_everything() -> void:
	await _in_race()
	_set_car(_mine(), true, false)
	await _drift_on()
	_effects().play(&"crowd_finish")
	eq(_on(&"tire"), 1, "drifting")
	check(Asks.take(_party(), Party.SCREEN, Asks.What.PAUSE, _party().turn), "paused")
	check(Asks.take(_party(), Party.SCREEN, Asks.What.END, _party().turn), "ended")
	await _pictures(2)
	_effects().player.step(0.4)
	eq(_on(&"tire") + _on(&"gravel") + _on(&"crowd_opening"), 0, "the race is gone")
	_effects().play(&"crowd_finish")
	page.go_back()
	await settle()
	check(page.host == null, "on the title")
	var left := _effects().player.get_children().filter(
		func(node: Node) -> bool: return not node.is_queued_for_deletion())
	eq(left.size(), 0, "no player left")


## One host lives at a time in the game; a second connection would be an engine error.
func test_a_host_that_comes_back_is_heard_through_one_connection() -> void:
	await _to_card()
	var gate := _gate_alone()
	var other := HostPage.new()
	tree.root.add_child(other)
	other.start()
	other.open_party()
	other.set_process(false)
	for host: HostPage in [page.host, other, page.host]:
		gate.follow(host, false, true, 60)
	var heard := page.host.podium_burst.get_connections().filter(
		func(one: Dictionary) -> bool:
			var callable: Callable = one["callable"]
			return callable.get_object() == gate)
	eq(heard.size(), 1, "connections")
	gate.free()
	other.free()


func _lone_session() -> RaceSession:
	var options := RaceOptions.new()
	options.laps = 1
	return RaceSession.new(options, 5, [RacePlayer.new("you")] as Array[RacePlayer])


# A gate of its own in the tree, its sounds loaded.
func _gate_alone() -> EffectsGate:
	var gate := EffectsGate.new()
	tree.root.add_child(gate)
	gate.player.set_process(false)
	gate.player.set_volume(60)
	gate.player.load_ahead()
	gate.player.step(0.0)
	return gate


# Runs the race to its end at 30 pictures a second and returns where every car stood after each second.
func _run(gate: EffectsGate) -> Array[Vector3]:
	var session := _lone_session()
	session.set_away("you", true)
	var out: Array[Vector3] = []
	var race: RaceSounds = null if gate == null else RaceSounds.new(gate.player)
	for picture in 30 * 120:
		if session.race_over():
			break
		session.run_for(1.0 / 30.0)
		if gate != null:
			race.picture(session, false, 0)
			gate.player.step(1.0 / 30.0)
		if picture % 30 == 0:
			for id: String in session.sim.cars:
				var car: RallyCar = session.sim.cars[id]
				out.append(Vector3(car.x, car.y, car.heading))
	return out


func test_a_race_with_and_without_sound_is_the_same_race() -> void:
	var gate := _gate_alone()
	_told.clear()
	gate.player.started.connect(func(kind: StringName, _path: String) -> void: _told.append(String(kind)))
	var quiet := _run(null)
	var heard := _run(gate)
	check(_times("crowd_opening") == 1 and _times("crowd_finish") == 1, "it was heard: %s" % [_told])
	check(quiet.size() > 40, "a whole race: %d" % quiet.size())
	eq(heard, quiet, "every car's way")
	tree.root.remove_child(gate)
	gate.free()
